--!strict

-- Задача 1 (Бриф): Расширенный плот 96×72 studs, 3D-будка Кассы (БЕЗ зелёного квадрата на полу!),
-- боковой въезд со шлагбаумом (машина ПЛАВНО заезжает с дороги!) и честная прогрессия Lv.1 -> Lv.5.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Streaming=require(script.Parent.Streaming)
local Grid=require(ReplicatedStorage.Shared.Systems.Placement)
local CarFactory = require(script.Parent.Parent.Systems.CarFactory)
local Visuals = require(script.Parent.Parent.Systems.UpgradeVisuals)
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Localization = require(Shared.Config.Localization)
local CelebConfig = require(Shared.Config.CelebConfig)
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath = require(Shared.Math.EconomyMath)
local AssetHelper = require(Shared.Systems.AssetHelper)
local FanCodexConfig = require(Shared.Config.FanCodexConfig)
local TweenService = game:GetService("TweenService")
local sideScreens: {[Model]: {stage: Model, refresh: (boolean) -> (), clear: () -> ()}} = {}

local Mosaic = require(script.Parent.Parent.Systems.EntranceMosaic)
local Yard = require(script.Parent.Parent.Systems.StarterYard)
local CharacterFactory = require(script.Parent.Parent.Systems.CharacterFactory)

export type PlotHandle = {
	Index: number,
	Model: Model,
	Owner: Player?,
	FloorBase: BasePart?,
	StarterYard: Folder,
	Pallets: Folder,
	Installed: { [string]: Model },
	Frames: { [string]: CFrame },
	Sources: { [string]: Model },
	Arrivals: { [number]: Model },
	GateAngle: number,
	GateRunning: boolean,
	Origin: CFrame,
	CollectPad: BasePart?, -- now refers to TicketBooth counter window anchor!
	RegisterLabel: TextLabel?,
	RegisterGui: BillboardGui?,
	CashStacks: { BasePart },
	CashBurstEmitter: ParticleEmitter?,
	Plaque: Mosaic.Plaque,
	TrashParts: { [string]: BasePart },
	TrashGroups: { [string]: { BasePart } },
	TrashPrompts: { [string]: ProximityPrompt },
	StagePart: BasePart?,
	StageTrim: BasePart?,
	StageTierGroups: { { BasePart } },
	MicGroup: { BasePart },
	LightParts: { BasePart },
	SpotLights: { SpotLight },
	StudioShed: { BasePart },
	StudioLoft: { BasePart },
	StudioDeskParts: { BasePart },
	PromoShed: { BasePart },
	PromoGroup: { BasePart },
	CarTiers: { Model },
	CarTargetCFs: { CFrame },
	CarSpawnCFs: { CFrame },
	LastCarsLvl: number,
	BoomArmPivot: CFrame,
	BoomArm: BasePart?,
	FanBarrier: BasePart?,
	ArtistModels: { [string]: Model },
	ArtistStageCF: CFrame,
	ArtistStudioCF: CFrame,
	ConfettiEmitters: { ParticleEmitter },
	SmokeEmitters: { ParticleEmitter },
	FireEmitters: { ParticleEmitter },
	EncoreEmitters: { ParticleEmitter },
	Spawn: SpawnLocation,
	Playbill: Folder,
	CashStand: Folder,
	Claim: number,
}

local Dusk = require(game:GetService("ReplicatedStorage").Shared.Systems.DuskLighting)
local PlotService = {}
function PlotService.StudioSeat(plot: PlotHandle, slot: number): CFrame
	local studio = plot.Installed.Studio
	local anchor = studio:FindFirstChild("StudioAnchor_" .. slot)
	if anchor and anchor:IsA("BasePart") then return anchor.CFrame end
	local extra = plot.Model:GetAttribute("ExtraSeat")
	return studio:GetPivot() * (if typeof(extra) == "CFrame" then extra else CFrame.new(4,.4,1.35))
end

function PlotService.AccentLights(plot: PlotHandle, profile: any): boolean
	return (tonumber(plot.Model:GetAttribute("LightsLevel")) or 0) > 0
		and profile.Settings.Lights ~= false and profile.Settings.ReducedEffects ~= true
end

local function updateArtistRim(m: Model, id: string, enabled: boolean)
	if id ~= "gloom_lord" and id ~= "bratan" then return end
	local mount = m:FindFirstChild("ConcertRimMount", true)
	if not enabled then
		if mount then mount:Destroy() end
		return
	end
	if mount then return end
	local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return end
	local gloom = id == "gloom_lord"
	local attachment = Instance.new("Attachment")
	attachment.Name = "ConcertRimMount"
	attachment.CFrame = root.CFrame:ToObjectSpace(m:GetPivot())
		* CFrame.lookAt(Vector3.new(0,3.4,3.2),Vector3.zero)
	local rim = Instance.new("SpotLight")
	rim.Name = "ArtistRim"
	rim.Color = Color3.fromHex(if gloom then "AF67FF" else "FFCB55")
	rim.Angle = if gloom then 36 else 66
	rim.Brightness = if gloom then 4.5 else 3.5
	rim.Range = 10
	rim.Shadows = false
	rim.Parent = attachment
	attachment.Parent = root
end
local plots: { PlotHandle } = {}
local plotByPlayer: { [Player]: PlotHandle } = {}
local onTrashPromptFn: ((player: Player, trashId: string) -> ())? = nil
local onFanBuy: ((Player)->(boolean,string?))? = nil
local onPadTouchFn: ((player: Player) -> ())? = nil

function PlotService.BindWorldPromptHandlers(
	onTrash: (player: Player, trashId: string) -> (),
	onPadTouch: (player: Player) -> (),
 buyFans: (Player)->(boolean,string?)
)
 onFanBuy=buyFans
	onTrashPromptFn = onTrash
	onPadTouchFn = onPadTouch
end

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	parent: Instance,
	material: Enum.Material?,
	canCollide: boolean?,
	castShadow: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	if part.Material == Enum.Material.Neon then
		part.Color = Dusk.neon(color)
	end
	part.CanCollide = if canCollide ~= nil then canCollide else true
	part.CastShadow = if castShadow ~= nil then castShadow else false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Existing pickup IDs remain stable for saved profiles. All pieces hide with the case.
local function kitParts(main: BasePart, index: number): { BasePart }
	local parts: { BasePart } = { main }
	local v, cf = Vector3.new, CFrame.new
	local ink, steel = Color3.fromHex("192139"), Color3.fromHex("D8E2F3")
	local accent = (
		{ Color3.fromHex("FFBC47"), Color3.fromHex("35E5D2"), Color3.fromHex("FF683C") }
	)[index]
	local top = main.CFrame * cf(0, 0.9, 0)
	local function piece(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?
	): Part
		local p = makePart(
			main.Name .. "_" .. name,
			size,
			top * offset,
			color,
			main,
			material,
			false,
			false
		)
		p.CanQuery = false
		p.CanTouch = false
		table.insert(parts, p)
		return p
	end
	piece("Foam", v(2.68, 0.1, 2.68), cf(0, 0.05, 0), ink)
	for _, side in { -1, 1 } do
		piece("Edge", v(2.84, 0.2, 0.1), cf(0, 0.1, 1.35 * side), steel, Enum.Material.Metal)
		piece("Edge", v(0.1, 0.2, 2.6), cf(1.35 * side, 0.1, 0), steel, Enum.Material.Metal)
		piece("Latch", v(0.56, 0.46, 0.1), cf(0, -0.21, 1.41 * side), accent, Enum.Material.Neon)
	end
	if index == 1 then
		local axis = CFrame.Angles(0, 0, math.rad(90))
		piece("Stand", v(0.16, 1.3, 1.3), cf(0, 0.2, 0) * axis, steel, Enum.Material.Metal).Shape =
			Enum.PartType.Cylinder
		piece("Handle", v(1.35, 0.32, 0.32), cf(0, 0.95, 0) * axis, accent, Enum.Material.Metal).Shape =
			Enum.PartType.Cylinder
		piece("Grille", v(1.12, 1.22, 1.12), cf(0, 1.96, 0), steel, Enum.Material.Metal).Shape =
			Enum.PartType.Ball
		for _, y in { 1.8, 1.96, 2.12 } do
			piece("Band", v(0.07, 1.13, 1.13), cf(0, y, 0) * axis, ink).Shape =
				Enum.PartType.Cylinder
		end
	elseif index == 2 then
		local face = cf(0, 0.92, 0) * CFrame.Angles(math.rad(-24), 0, 0)
		piece("Tablet", v(2.22, 1.66, 0.2), face, steel, Enum.Material.Metal)
		piece("Display", v(2, 1.44, 0.05), face * cf(0, 0, 0.12), ink)
		for j, h in { 0.35, 0.62, 0.98, 0.48, 0.72 } do
			piece(
				"Meter",
				v(0.16, h, 0.04),
				face * cf((j - 3) * 0.3, 0, 0.16),
				accent,
				Enum.Material.Neon
			)
		end
	else
		for j = 1, 16 do
			local theta = j * math.pi / 8
			piece(
				"Coil",
				v(0.43, 0.24, 0.24),
				CFrame.Angles(0, theta, 0) * cf(0, 0.24, 0.94),
				accent
			)
		end
		piece("Plug", v(1.1, 0.36, 0.36), cf(-0.2, 0.45, 0.35), ink).Shape = Enum.PartType.Cylinder
		piece("Jack", v(0.76, 0.16, 0.16), cf(0.73, 0.45, 0.35), steel, Enum.Material.Metal).Shape =
			Enum.PartType.Cylinder
		piece("Lead", v(0.24, 0.22, 0.7), cf(-0.75, 0.38, 0.61), accent)
	end
	return parts
end
local function makeBillboard(
	parent: BasePart,
	text: string,
	offset: Vector3,
	color: Color3,
	maxDist: number,
	size: UDim2?
): (TextLabel, BillboardGui)
	local gui = Instance.new("BillboardGui")
	gui.Name = "InfoGui"
	gui.Size = size or UDim2.fromOffset(196, 40)
	gui.StudsOffset = offset
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDist

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.08
	label.BackgroundColor3 = Color3.fromHex("#182032")
	label.TextColor3 = color
	label.TextSize = 14
	label.TextWrapped = true
	label.Font = Enum.Font.GothamBold
	label.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = label
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#3B4A68")
 st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 st.Transparency=.25
 st.Thickness = 1.5
	st.Parent = label
	label.Parent = gui
	gui.Parent = parent
	return label, gui
end

local function buildSpeakerTower(cf: CFrame, parent: Instance): { BasePart }
	local list: { BasePart } = {}
	table.insert(
		list,
		makePart(
			"SpeakerSub",
			Vector3.new(4.8, 4.8, 4.2),
			cf * CFrame.new(0, 2.4, 0),
			Color3.fromRGB(28, 28, 34),
			parent,
			Enum.Material.Metal,
			true,
			true
		)
	)
	table.insert(
		list,
		makePart(
			"SpeakerMid",
			Vector3.new(4.2, 4.0, 3.6),
			cf * CFrame.new(0, 6.8, 0),
			Color3.fromRGB(34, 34, 42),
			parent,
			Enum.Material.Metal,
			true,
			true
		)
	)
	table.insert(
		list,
		makePart(
			"SpeakerTop",
			Vector3.new(4.0, 3.2, 3.0),
			cf * CFrame.new(0, 10.4, 0),
			Color3.fromRGB(24, 24, 30),
			parent,
			Enum.Material.Metal,
			true,
			false
		)
	)
	for _, y in { 2.4, 6.8 } do
		local cone = makePart(
			"Cone",
			Vector3.new(0.35, 2.6, 2.6),
			cf * CFrame.new(0, y, 2.1) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(62, 66, 76),
			parent,
			Enum.Material.Fabric,
			false,
			false
		)
		cone.Shape = Enum.PartType.Cylinder
		table.insert(list, cone)
	end
	return list
end

local function buildStudioBuildings(
	plotCF: CFrame,
	parent: Instance
): ({ BasePart }, { BasePart }, { BasePart })
	local scf = plotCF * CFrame.new(-35, 0, 4)
	local shed: { BasePart } = {}
	local loft: { BasePart } = {}
	local deskParts: { BasePart } = {}

	-- A modest timber room with a real opening on the courtyard (+X) side.
	local function wall(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		mat: Enum.Material
	): Part
		local p = makePart(name, size, scf * offset, color, parent, mat, true, true)
		table.insert(shed, p)
		return p
	end
	local timber = Color3.fromHex("925F43")
	local trim = Color3.fromHex("44372F")
	local v, cf = Vector3.new, CFrame.new
	local plank = Enum.Material.WoodPlanks
	wall("Floor", v(13, 0.4, 17), cf(0, 0.2, 0), timber, plank)
	wall("Back", v(0.45, 8.5, 17), cf(-6.28, 4.25, 0), timber, plank)
	for _, s in { -1, 1 } do
		wall("Return", v(13, 8.5, 0.45), cf(0, 4.25, s * 8.27), timber, plank)
		wall("Frame", v(0.48, 8.5, 0.48), cf(6.25, 4.25, s * 5.5), trim, Enum.Material.Wood)
	end
	wall("Roof", v(14, 0.55, 18), cf(0, 8.68, 0), trim, plank)
	wall("Apron", v(0.43, 1.6, 17), cf(6.25, 0.8, 0), timber, plank)
	wall("Lintel", v(0.48, 1.25, 17), cf(6.25, 7.88, 0), trim, plank)
	wall(
		"ShedGlass",
		v(0.16, 5.65, 16.55),
		cf(6.22, 4.425, 0),
		Color3.fromHex("C6D5D2"),
		Enum.Material.Glass
	)
	wall("Sill", v(0.88, 0.2, 17), cf(6.25, 1.62, 0), trim, Enum.Material.Wood)
	wall("Workbench", v(3.6, 0.35, 8), cf(1.8, 3.1, 0), timber, Enum.Material.Wood)
	for _, s in { -1, 1 } do
		wall("Cabinet", v(3, 2.8, 1.9), cf(1.8, 1.75, s * 2.8), trim, plank)
		wall("Speaker", v(1, 1.6, 1), cf(1.3, 4.07, s * 2.8), trim, Enum.Material.Metal)
	end
	wall("Monitor", v(0.32, 2.1, 3.6), cf(1, 4.35, 0), trim, Enum.Material.Metal)
	wall(
		"Screen",
		v(0.06, 1.8, 3.3),
		cf(1.19, 4.35, 0),
		Color3.fromHex("EEC384"),
		Enum.Material.SmoothPlastic
	)
	-- Lv.2+: просторная кирпично-стеклянная студия (16×22) с видимым пультом
	table.insert(
		loft,
		makePart(
			"LoftFloor",
			Vector3.new(16, 0.8, 22),
			scf * CFrame.new(0, 0.4, 0),
			Color3.fromRGB(72, 66, 62),
			parent,
			Enum.Material.Concrete,
			true,
			false
		)
	)
	table.insert(
		loft,
		makePart(
			"LoftRoof",
			Vector3.new(16.8, 1.3, 22.8),
			scf * CFrame.new(0, 11.2, 0),
			Color3.fromRGB(46, 40, 38),
			parent,
			Enum.Material.Metal,
			true,
			true
		)
	)
	table.insert(
		loft,
		makePart(
			"LoftSideN",
			Vector3.new(16, 10.6, 0.9),
			scf * CFrame.new(0, 5.7, -10.55),
			Color3.fromRGB(138, 86, 64),
			parent,
			Enum.Material.Brick,
			true,
			true
		)
	)
	table.insert(
		loft,
		makePart(
			"LoftSideS",
			Vector3.new(16, 10.6, 0.9),
			scf * CFrame.new(0, 5.7, 10.55),
			Color3.fromRGB(138, 86, 64),
			parent,
			Enum.Material.Brick,
			true,
			true
		)
	)
	table.insert(
		loft,
		makePart(
			"LoftBack",
			Vector3.new(0.9, 10.6, 21.8),
			scf * CFrame.new(-7.55, 5.7, 0),
			Color3.fromRGB(132, 82, 60),
			parent,
			Enum.Material.Brick,
			true,
			true
		)
	)
	for _, z in { -10.2, 10.2 } do
		table.insert(
			loft,
			makePart(
				"LoftFramePillar",
				Vector3.new(0.9, 10.6, 0.9),
				scf * CFrame.new(7.55, 5.7, z),
				Color3.fromRGB(40, 38, 42),
				parent,
				Enum.Material.Metal,
				true,
				false
			)
		)
	end
	local glass = makePart(
		"LoftGlass",
		Vector3.new(0.35, 10.0, 19.6),
		scf * CFrame.new(7.6, 5.6, 0),
		Color3.fromRGB(186, 224, 246),
		parent,
		Enum.Material.Glass,
		false,
		false
	)
	glass.Transparency = 0.62
	table.insert(loft, glass)

	local ceilingGlow = makePart(
		"LoftCeilingLamp",
		Vector3.new(7, 0.35, 12),
		scf * CFrame.new(0, 10.3, 0),
		Color3.fromRGB(255, 224, 176),
		parent,
		Enum.Material.Neon,
		false,
		false
	)
	local sl = Instance.new("PointLight")
	sl.Color = Color3.fromRGB(255, 214, 162)
	sl.Brightness = 1.35
	sl.Range = 22
	sl.Shadows = false
	sl.Parent = ceilingGlow
	table.insert(loft, ceilingGlow)

	local customDesk = AssetHelper.TryCloneCustomAsset(
		"MixerDesk",
		scf * CFrame.new(-0.8, 0.8, 0) * CFrame.Angles(0, math.rad(-90), 0),
		parent
	)
	if customDesk then
		for _, d in customDesk:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(deskParts, d)
			end
		end
	else
		table.insert(
			deskParts,
			makePart(
				"LoftDeskBase",
				Vector3.new(3.4, 2.2, 10.6),
				scf * CFrame.new(-0.8, 1.9, 0),
				Color3.fromRGB(46, 42, 42),
				parent,
				Enum.Material.Wood,
				false,
				false
			)
		)
		table.insert(
			deskParts,
			makePart(
				"LoftMixer",
				Vector3.new(2.5, 0.4, 7.2),
				scf * CFrame.new(-0.5, 3.15, 0) * CFrame.Angles(0, 0, math.rad(-14)),
				Color3.fromRGB(32, 34, 42),
				parent,
				Enum.Material.Metal,
				false,
				false
			)
		)
		local panel = scf * CFrame.new(-0.5, 3.15, 0) * CFrame.Angles(0, 0, math.rad(-14))
		for ch = 1, 8 do
			local z = (ch - 4.5) * 0.78
			table.insert(
				deskParts,
				makePart(
					"Channel",
					Vector3.new(1.15, 0.04, 0.12),
					panel * CFrame.new(-0.48, 0.21, z),
					Color3.fromHex("7C8593"),
					parent,
					Enum.Material.Metal,
					false,
					false
				)
			)
			table.insert(
				deskParts,
				makePart(
					"Fader",
					Vector3.new(0.21, 0.1, 0.4),
					panel * CFrame.new(-0.48 + 0.39 * math.sin(ch * 2), 0.28, z),
					Color3.fromHex(if ch % 4 == 0 then "FF7955" else "FFE6CB"),
					parent,
					Enum.Material.SmoothPlastic,
					false,
					false
				)
			)
		end
		table.insert(
			deskParts,
			makePart(
				"LoftMonitorL",
				Vector3.new(0.28, 1.7, 2.9),
				scf * CFrame.new(0.4, 4.1, -2.0) * CFrame.Angles(0, math.rad(-12), 0),
				Color3.fromRGB(142, 206, 255),
				parent,
				Enum.Material.Neon,
				false,
				false
			)
		)
		table.insert(
			deskParts,
			makePart(
				"LoftMonitorR",
				Vector3.new(0.28, 1.7, 2.9),
				scf * CFrame.new(0.4, 4.1, 2.0) * CFrame.Angles(0, math.rad(12), 0),
				Color3.fromRGB(168, 224, 255),
				parent,
				Enum.Material.Neon,
				false,
				false
			)
		)
	end

	return shed, loft, deskParts
end

local function buildCarModel(
	bodyColor: Color3,
	length: number,
	name: string,
	parent: Instance
): Model
	local m = Instance.new("Model")
	m.Name = name
	local body = makePart(
		"Body",
		Vector3.new(6.8, 1.9, length),
		CFrame.new(0, 1.6, 0),
		bodyColor,
		m,
		Enum.Material.SmoothPlastic,
		false,
		true
	)
	m.PrimaryPart = body
	body.PivotOffset = CFrame.new(0,-1.45,0) * CFrame.Angles(0,math.pi,0)
	makePart(
		"Cabin",
		Vector3.new(5.8, 1.6, length * 0.52),
		CFrame.new(0, 3.1, -0.4),
		Color3.fromRGB(28, 36, 52),
		m,
		Enum.Material.Glass,
		false,
		false
	)
	makePart(
		"Trim",
		Vector3.new(6.9, 0.22, length * 0.88),
		CFrame.new(0, 1.15, 0),
		Color3.fromRGB(196, 200, 208),
		m,
		Enum.Material.Metal,
		false,
		false
	)
	makePart(
		"Roof",
		Vector3.new(5.86, 0.16, length * 0.53),
		CFrame.new(0, 3.91, -0.4),
		bodyColor,
		m,
		Enum.Material.Metal,
		false,
		false
	)
	for _, side in { -1, 1 } do
		makePart(
			"Pillar",
			Vector3.new(0.16, 1.44, 0.32),
			CFrame.new(side * 2.9, 3.16, -0.65),
			bodyColor,
			m,
			Enum.Material.Metal,
			false,
			false
		)
		makePart(
			"Mirror",
			Vector3.new(0.72, 0.36, 0.4),
			CFrame.new(side * 3.16, 2.78, length * 0.17),
			bodyColor,
			m,
			Enum.Material.Metal,
			false,
			false
		)
	end
	makePart(
		"Intake",
		Vector3.new(2.7, 0.57, 0.12),
		CFrame.new(0, 1.54, length * 0.5),
		Color3.fromHex("241F29"),
		m,
		Enum.Material.Metal,
		false,
		false
	)
	for _, wx in { -3.35, 3.35 } do
		for _, wz in { -length * 0.3, length * 0.3 } do
			local wheel = makePart(
				"Wheel",
				Vector3.new(0.85, 1.7, 1.7),
				CFrame.new(wx, 1.0, wz) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(24, 24, 28),
				m,
				Enum.Material.Rubber,
				false,
				false
			)
			wheel.Shape = Enum.PartType.Cylinder
			local rim = makePart(
				"Rim",
				Vector3.new(0.92, 0.9, 0.9),
				CFrame.new(wx, 1.0, wz) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(186, 190, 198),
				m,
				Enum.Material.Metal,
				false,
				false
			)
			rim.Shape = Enum.PartType.Cylinder
		end
	end
	for _, hx in { -2.2, 2.2 } do
		makePart(
			"Light",
			Vector3.new(1.1, 0.42, 0.25),
			CFrame.new(hx, 1.65, length * 0.5 + 0.05),
			Color3.fromRGB(255, 242, 204),
			m,
			Enum.Material.Neon,
			false,
			false
		)
	end
	m.Parent = parent
	return m
end

local function makeEmitter(
	parent: Instance,
	colorSeq: ColorSequence,
	sizeSeq: NumberSequence,
	speed: NumberRange,
	lifetime: NumberRange,
	spread: Vector2
): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Enabled = false
	pe.Rate = 0
	pe.Color = colorSeq
	pe.Size = sizeSeq
	pe.Speed = speed
	pe.Lifetime = lifetime
	pe.SpreadAngle = spread
	pe.Acceleration = Vector3.new(0, -12, 0)
	pe.LightEmission = 0.75
	pe.Parent = parent
	return pe
end

-- Полноценная 3D-будка Кассы (Ticket/Cash Booth) у главного входа вместо зелёного квадрата!
local function buildTicketBooth(
	plotCF: CFrame,
	parent: Instance
): (BasePart, TextLabel, BillboardGui, ParticleEmitter)
	local bcf = plotCF * CFrame.new(-15, 0, 33)
	local booth = Instance.new("Model")
	booth.Name = "TicketBooth"

	makePart(
		"BoothBase",
		Vector3.new(7.4, 3.6, 5.6),
		bcf * CFrame.new(0, 1.8, 0),
		Color3.fromRGB(132, 84, 62),
		booth,
		Enum.Material.Brick,
		true,
		true
	)
	makePart(
		"BoothBack",
		Vector3.new(7.0, 4.6, 0.6),
		bcf * CFrame.new(0, 5.9, -2.3),
		Color3.fromRGB(58, 46, 40),
		booth,
		Enum.Material.WoodPlanks,
		true,
		true
	)
	makePart(
		"BoothSideL",
		Vector3.new(0.6, 4.6, 5.2),
		bcf * CFrame.new(-3.2, 5.9, 0),
		Color3.fromRGB(58, 46, 40),
		booth,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		"BoothSideR",
		Vector3.new(0.6, 4.6, 5.2),
		bcf * CFrame.new(3.2, 5.9, 0),
		Color3.fromRGB(58, 46, 40),
		booth,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		"BoothCounter",
		Vector3.new(7.8, 0.45, 2.2),
		bcf * CFrame.new(0, 3.7, 2.6),
		Color3.fromRGB(168, 122, 76),
		booth,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	local windowAnchor = makePart(
		"BoothWindow",
		Vector3.new(5.6, 3.6, 0.3),
		bcf * CFrame.new(0, 5.5, 2.2),
		Color3.fromRGB(255, 228, 174),
		booth,
		Enum.Material.Neon,
		false,
		false
	)
	windowAnchor.Transparency = 0.5
	local fascia = makePart(
		"TicketSign",
		Vector3.new(7.9, 1.1, 0.15),
		bcf * CFrame.new(0, 7.25, 4.82) * CFrame.Angles(math.rad(16), 0, 0),
		Color3.fromHex("50362C"),
		booth,
		Enum.Material.Wood,
		false,
		false
	)
	local sign = Instance.new("SurfaceGui")
	sign.Face = Enum.NormalId.Back
	sign.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sign.PixelsPerStud = 32
	sign.Parent = fascia
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "К А С С А"
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = Color3.fromHex("FFE6B2")
	text.Parent = sign
	makePart(
		"BoothRoof",
		Vector3.new(8.6, 0.9, 7.2),
		bcf * CFrame.new(0, 8.6, 0.3),
		Color3.fromRGB(40, 38, 46),
		booth,
		Enum.Material.Metal,
		true,
		true
	)
	makePart(
		"BoothAwning",
		Vector3.new(8.2, 0.55, 2.4),
		bcf * CFrame.new(0, 7.6, 3.6) * CFrame.Angles(math.rad(16), 0, 0),
		Color3.fromHex("8C5238"),
		booth,
		Enum.Material.Fabric,
		false,
		false
	)

	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 220, 152)
	lamp.Brightness = 1.05
	lamp.Range = 18
	lamp.Shadows = false
	lamp.Parent = windowAnchor

	local label, gui = makeBillboard(
		windowAnchor,
		"$0",
		Vector3.new(0, 4.4, 0),
		Color3.fromRGB(110, 231, 183),
		35,
		UDim2.fromOffset(132, 34)
	)
	gui.Enabled = false

	-- Эффект вылетающих зелёных купюр при сборе!
	local cashBurst = Instance.new("ParticleEmitter")
	cashBurst.Name = "CashBurst"
	cashBurst.Enabled = false
	cashBurst.Rate = 0
	cashBurst.Color = ColorSequence.new(Color3.fromHex("#10B981"), Color3.fromHex("#FDE047"))
	cashBurst.Size = NumberSequence.new(0.65, 0.2)
	cashBurst.Speed = NumberRange.new(10, 18)
	cashBurst.Lifetime = NumberRange.new(0.7, 1.1)
	cashBurst.SpreadAngle = Vector2.new(55, 55)
	cashBurst.Acceleration = Vector3.new(0, -18, 0)
	cashBurst.LightEmission = 0.4
	cashBurst.Parent = windowAnchor

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CollectBoothPrompt"
	prompt.ActionText = "Забрать выручку"
	prompt.ObjectText = "Касса"
	prompt.HoldDuration = 0.15
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = windowAnchor

	local assets = ReplicatedStorage:FindFirstChild("CustomAssets")
	local original = assets and assets:FindFirstChild("WalnutBooth")
	if original and original:IsA("Model") then
		for _, child in booth:GetDescendants() do
			if child:IsA("BasePart") then
				child.Transparency = 1
				child.CanCollide = false
			elseif child:IsA("SurfaceGui") then
				child:SetAttribute("LegacyBoothSign", true)
			end
		end
		local casing = original:Clone()
		for _, part in casing:GetDescendants() do
			if part:IsA("BasePart") then
				part.CFrame = bcf * part.CFrame
			end
		end
		casing.Parent = booth
	end
	booth.Parent = parent
	return windowAnchor, label, gui, cashBurst
end

local function buildCarGate(plotCF: CFrame, parent: Instance): (CFrame, BasePart)
	-- Шлагбаум на боковом въезде в зону парковки (local X = +47.5, Z = -4..+18)
	makePart(
		"BoomPost",
		Vector3.new(1.6, 4.4, 1.6),
		plotCF * CFrame.new(47.2, 2.2, -3.5),
		Color3.fromRGB(48, 52, 62),
		parent,
		Enum.Material.Metal,
		true,
		false
	)
	makePart(
		"BoomBeacon",
		Vector3.new(0.8, 0.6, 0.8),
		plotCF * CFrame.new(47.2, 4.7, -3.5),
		Color3.fromRGB(245, 158, 11),
		parent,
		Enum.Material.Neon,
		false,
		false
	)
	local boomPivot = plotCF * CFrame.new(47.2, 3.6, -2.5)
	local boomArm = makePart(
		"BoomArm",
		Vector3.new(0.45, 0.45, 18.5),
		boomPivot * CFrame.new(0, 0, 9.25),
		Color3.fromRGB(248, 250, 252),
		parent,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	makePart(
		"BoomTip",
		Vector3.new(0.5, 0.5, 3.0),
		boomArm.CFrame * CFrame.new(0, 0, 7.6),
		Color3.fromRGB(239, 68, 68),
		boomArm,
		Enum.Material.Neon,
		false,
		false
	)
	local tip = boomArm:FindFirstChild("BoomTip") :: BasePart
	local w = Instance.new("WeldConstraint")
	w.Part0 = boomArm
	w.Part1 = tip
	w.Parent = tip
	tip.Anchored = false

	return boomPivot, boomArm
end

local function gateAngle(plot: PlotHandle, angle: number)
	local pivot = plot.BoomArmPivot * CFrame.Angles(-angle, 0, 0)
	local arm = plot.BoomArm
	if arm then
		arm.CFrame = pivot * CFrame.new(0, 0, 9.25)
	end
	local gate = plot.Installed.Gate
	local boom = gate and gate:FindFirstChild("BoomArm")
	if boom and boom:IsA("Model") then
		boom:PivotTo(pivot)
	end
	plot.GateAngle = angle
end

-- One gate clock per plot, including simultaneous unlocks and release mid-drive.
local function park(car: Model, solid: boolean)
	for _, part in car:GetDescendants() do
		if
			part:IsA("BasePart")
			and (part.Name == "Body" or part.Name == "Cabin" or part.Name == "Chassis")
		then
			part.CanCollide = solid
			part.CanQuery = solid
		end
	end
end
local function animateCarEntry(plot: PlotHandle, tier: number, car: Model)
	local arrivals = plot.Arrivals
	local running = plot.GateRunning
	arrivals[tier] = car
	park(car, false)
	car:PivotTo(plot.CarSpawnCFs[tier])
	if not running then
		plot.GateRunning = true
		task.spawn(function()
			local open = plot.GateAngle / math.rad(80)
			repeat
				local dt = RunService.Heartbeat:Wait()
				if plot.Arrivals ~= arrivals then
					return
				end
				if next(arrivals) then
					open = math.min(1, open + dt / 0.48)
				else
					open = math.max(0, open - dt / 0.54)
				end
				gateAngle(plot, math.rad(80) * math.sin(open * math.pi / 2))
			until open <= 0
			plot.GateRunning = false
		end)
	end
	task.spawn(function()
		local t = 0
		repeat
			local dt = RunService.Heartbeat:Wait()
			if plot.Arrivals ~= arrivals or arrivals[tier] ~= car then
				return
			end
			if not car.Parent then
				arrivals[tier] = nil
				return
			end
			t = math.min(1, t + dt / 1.85)
			car:PivotTo(plot.CarSpawnCFs[tier]:Lerp(plot.CarTargetCFs[tier], t * t * (3 - 2 * t)))
		until t == 1
		park(car, true)
		arrivals[tier] = nil
	end)
end

local function setModelPartsVisible(m: Model, visible: boolean)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "HumanoidRootPart" then
				d.Transparency = 1
			else
				d.Transparency = if visible then 0 else 1
			end
		end
	end
end

local function buildPlot(index: number, plotCF: CFrame, parent: Folder): PlotHandle
	local starterYard = Yard.build(plotCF)
	local model = Instance.new("Model")
	model.Name = "Plot_" .. tostring(index)

	local floorBase = makePart(
		"FloorBase",
		Vector3.new(96, 2, 72),
		plotCF * CFrame.new(0, -1, 0),
		Color3.fromRGB(122, 116, 84),
		model,
		Enum.Material.Grass,
		true,
		false
	)
	model.PrimaryPart = floorBase

	local boomPivot, boomArm = buildCarGate(plotCF, model)

	-- Благоустроенная асфальтовая парковка справа с выездом прямо на дорогу!
	makePart(
		"ParkingApron",
		Vector3.new(26, 0.08, 30),
		plotCF * CFrame.new(35, 0.04, 7),
		Color3.fromRGB(68, 66, 72),
		model,
		Enum.Material.Asphalt,
		false,
		false
	)
	for _, lz in { -3.6, 4.2, 12, 19.8 } do
		makePart(
			"ParkLine",
			Vector3.new(18, 0.1, 0.4),
			plotCF * CFrame.new(33, 0.05, lz),
			Color3.fromRGB(224, 218, 208),
			model,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end

	-- Stage (32×16, center (0, 0, -22))
	local stagePart = makePart(
		"Stage",
		Vector3.new(32, 2.2, 16),
		plotCF * CFrame.new(0, 1.1, -22),
		Color3.fromRGB(124, 88, 56),
		model,
		Enum.Material.WoodPlanks,
		true,
		true
	)
	local stageTrim = makePart(
		"StageTrim",
		Vector3.new(32.4, 0.35, 16.4),
		plotCF * CFrame.new(0, 2.15, -22),
		Color3.fromRGB(245, 182, 66),
		model,
		Enum.Material.Neon,
		false,
		false
	)
	makePart(
		"StageStep",
		Vector3.new(12, 1.1, 2.6),
		plotCF * CFrame.new(0, 0.55, -12.7),
		Color3.fromRGB(72, 68, 72),
		model,
		Enum.Material.Concrete,
		true,
		false
	)

	local stageTierGroups: { { BasePart } } = { {}, {}, {}, {}, {} }
	table.insert(
		stageTierGroups[2],
		makePart(
			"BackdropWall",
			Vector3.new(30, 12.6, 0.8),
			plotCF * CFrame.new(0, 8.5, -29.6),
			Color3.fromRGB(26, 26, 36),
			model,
			Enum.Material.Glass,
			true,
			true
		)
	)
	for _, x in { -16.2, 16.2 } do
		for _, z in { -29.6, -14.2 } do
			table.insert(
				stageTierGroups[3],
				makePart(
					"TrussPost",
					Vector3.new(1.0, 15.2, 1.0),
					plotCF * CFrame.new(x, 9.7, z),
					Color3.fromRGB(168, 174, 184),
					model,
					Enum.Material.Metal,
					true,
					false
				)
			)
		end
	end
	table.insert(
		stageTierGroups[3],
		makePart(
			"TrussRoof",
			Vector3.new(34, 1.0, 17.6),
			plotCF * CFrame.new(0, 17.5, -21.9),
			Color3.fromRGB(34, 34, 40),
			model,
			Enum.Material.Fabric,
			false,
			true
		)
	)
	table.insert(
		stageTierGroups[4],
		makePart(
			"ArenaLed",
			Vector3.new(26, 10.2, 0.5),
			plotCF * CFrame.new(0, 8.4, -29.0),
			Color3.fromRGB(255, 206, 124),
			model,
			Enum.Material.Neon,
			false,
			false
		)
	)
	for _, side in { -1, 1 } do
		table.insert(
			stageTierGroups[4],
			makePart(
				"GoldTower",
				Vector3.new(1.2, 17.5, 1.2),
				plotCF * CFrame.new(side * 18.0, 9.8, -26),
				Color3.fromRGB(245, 186, 66),
				model,
				Enum.Material.Neon,
				false,
				false
			)
		)
	end
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		table.insert(
			stageTierGroups[5],
			makePart(
				"HaloSeg_" .. i,
				Vector3.new(6.2, 0.85, 1.0),
				plotCF
					* CFrame.new(math.cos(a) * 12, 22.8, -22 + math.sin(a) * 5.8)
					* CFrame.Angles(0, -a + math.pi * 0.5, 0),
				Color3.fromRGB(255, 214, 92),
				model,
				Enum.Material.Neon,
				false,
				false
			)
		)
	end

	local micGroup: { BasePart } = {}
	for _, p in buildSpeakerTower(plotCF * CFrame.new(-20, 0, -22), model) do
		table.insert(micGroup, p)
	end
	for _, p in buildSpeakerTower(plotCF * CFrame.new(20, 0, -22), model) do
		table.insert(micGroup, p)
	end

	local studioShed, studioLoft, studioDeskParts = buildStudioBuildings(plotCF, model)

	local promoShed: { BasePart } = {
		makePart(
			"AFrameL",
			Vector3.new(4.2, 4.6, 0.3),
			plotCF * CFrame.new(31, 2.2, 27.4) * CFrame.Angles(math.rad(-10), 0, 0),
			Color3.fromRGB(142, 102, 62),
			model,
			Enum.Material.WoodPlanks,
			false,
			false
		),
		makePart(
			"AFrameCard",
			Vector3.new(3.4, 3.6, 0.35),
			plotCF * CFrame.new(31, 2.4, 27.45) * CFrame.Angles(math.rad(-10), 0, 0),
			Color3.fromRGB(242, 232, 212),
			model,
			Enum.Material.SmoothPlastic,
			false,
			false
		),
	}
	local poster = Instance.new("SurfaceGui")
	poster.Face = Enum.NormalId.Back
	poster.Parent = promoShed[2]
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundColor3 = Color3.fromHex("693E31")
	title.TextColor3 = Color3.fromHex("FFE6BD")
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.Text = "ПРОМО\nLIVE"
	title.Parent = poster
	local promoGroup: { BasePart } = {
		makePart(
			"PromoStand",
			Vector3.new(1.0, 2.0, 1.0),
			plotCF * CFrame.new(31, 1.0, 27),
			Color3.fromRGB(48, 46, 52),
			model,
			Enum.Material.Metal,
			false,
			false
		),
		makePart(
			"PromoBoard",
			Vector3.new(5.2, 7.6, 0.65),
			plotCF * CFrame.new(31, 5.2, 27),
			Color3.fromRGB(255, 214, 128),
			model,
			Enum.Material.Neon,
			false,
			false
		),
		makePart(
			"PromoFrame",
			Vector3.new(6.0, 8.4, 0.45),
			plotCF * CFrame.new(31, 5.2, 26.8),
			Color3.fromRGB(58, 44, 34),
			model,
			Enum.Material.Metal,
			false,
			false
		),
	}

	-- 3 модели машин (заезжают с дороги через шлагбаум в слоты!)
	local carTiers: { Model } = {}
	local carTargetCFs: { CFrame } = {}
	local carSpawnCFs: { CFrame } = {}
	local slotZ = { 0.3, 8.1, 15.9, 23.7 }
	local cols =
		{ Color3.fromRGB(186, 68, 72), Color3.fromRGB(68, 122, 204), Color3.fromRGB(24, 24, 30) }
	local lens = { 11.4, 12.8, 14.8 }
	for t = 1, 3 do
		local customCar = if t == 3
			then AssetHelper.TryCloneCustomAsset(
				"LuxuryCar",
				plotCF * CFrame.new(33, 0, slotZ[t]) * CFrame.Angles(0, math.rad(90), 0),
				model
			)
			else nil
		local m = customCar or buildCarModel(cols[t], lens[t], "Car_T" .. t, model)
		local targetCF = plotCF
			* CFrame.new(33, 0, slotZ[t])
			* CFrame.Angles(0, math.rad(90), 0)
		local spawnCF = plotCF * CFrame.new(68, 0, slotZ[t]) * CFrame.Angles(0, math.rad(90), 0)
		m:PivotTo(targetCF)
		setModelPartsVisible(m, false)
		table.insert(carTiers, m)
		table.insert(carTargetCFs, targetCF)
		table.insert(carSpawnCFs, spawnCF)
	end

	for t = 4,8 do
  local z=slotZ[(t-1)%4+1]
  local cf=plotCF*CFrame.new(33,if t==4 then .105 else 7.46,z)*CFrame.Angles(0,math.pi/2,0)
  carTargetCFs[t]=cf
  -- Gallery cars roll out from the back of the display; avoid driving through the fence.
  carSpawnCFs[t]=plotCF*CFrame.new(43,if t==4 then 5.6 else 10.1,z)*CFrame.Angles(0,math.pi/2,0)
 end
 local fanBarrier = makePart(
		"FanBarrier",
		Vector3.new(32, 2.4, 0.45),
		plotCF * CFrame.new(0, 1.2, -10.5),
		Color3.fromRGB(78, 82, 92),
		model,
		Enum.Material.Metal,
		false,
		false
	)

	local confettiEmitters: { ParticleEmitter } = {}
	local smokeEmitters: { ParticleEmitter } = {}
	local fireEmitters: { ParticleEmitter } = {}
	local encoreEmitters: { ParticleEmitter } = {}
	local vfxTop = makePart(
		"VfxTop",
		Vector3.new(24, 0.5, 2),
		plotCF * CFrame.new(0, 16.5, -19),
		Color3.new(1, 1, 1),
		model,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	vfxTop.Transparency = 1
	vfxTop.CanQuery = false
	table.insert(
		confettiEmitters,
		makeEmitter(
			vfxTop,
			ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#FDE047")),
				ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FB923C")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("#38BDF8")),
			}),
			NumberSequence.new(0.45, 0.15),
			NumberRange.new(10, 22),
			NumberRange.new(1.8, 3.0),
			Vector2.new(65, 65)
		)
	)
	table.insert(
		encoreEmitters,
		makeEmitter(
			vfxTop,
			ColorSequence.new(Color3.fromHex("#FDE047"), Color3.fromHex("#FFFFFF")),
			NumberSequence.new(0.7, 0.0),
			NumberRange.new(14, 28),
			NumberRange.new(1.2, 2.2),
			Vector2.new(90, 90)
		)
	)
	for _, sx in { -12, -6, 6, 12 } do
		local jet = makePart(
			"VfxJet",
			Vector3.new(1, 0.5, 1),
			plotCF * CFrame.new(sx, 2.4, -14.8),
			Color3.new(1, 1, 1),
			model,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		jet.Transparency = 1
		jet.CanQuery = false
		local sm = makeEmitter(
			jet,
			ColorSequence.new(Color3.fromHex("#E0F2FE"), Color3.fromHex("#FFFFFF")),
			NumberSequence.new(1.2, 3.2),
			NumberRange.new(10, 18),
			NumberRange.new(1.0, 1.8),
			Vector2.new(18, 18)
		)
		sm.Acceleration = Vector3.new(0, 4, 0)
		table.insert(smokeEmitters, sm)
		local fr = makeEmitter(
			jet,
			ColorSequence.new(Color3.fromHex("#FDE047"), Color3.fromHex("#EA580C")),
			NumberSequence.new(1.2, 0.15),
			NumberRange.new(14, 22),
			NumberRange.new(0.45, 0.85),
			Vector2.new(8, 8)
		)
		fr.Acceleration = Vector3.new(0, 8, 0)
		fr.LightEmission = 1
		table.insert(fireEmitters, fr)
	end

	local lightParts: { BasePart } = {}
	local spotLights: { SpotLight } = {}
	for i, x in { -12, 0, 12 } do
		local lp = makePart(
			"Light_" .. i,
			Vector3.new(1.3, 1.3, 1.3),
			plotCF * CFrame.new(x, 16.2, -27.2),
			Color3.fromRGB(255, 210, 145),
			model,
			Enum.Material.Neon,
			false,
			false
		)
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Angle = 55
		sl.Brightness = 1.15
		sl.Range = 46
		sl.Enabled = false
		sl.Shadows = false
		sl.Color = Color3.fromRGB(255, 210, 145)
		sl.Parent = lp
		table.insert(lightParts, lp)
		table.insert(spotLights, sl)
	end

	-- 3D-будка Кассы вместо зелёного светящегося квадрата!
	local boothWindow, registerLabel, registerGui, cashBurst = buildTicketBooth(plotCF, model)
	local cashStacks: { BasePart } = {}
	for i = 1, 12 do
		local tower, layer = math.floor((i - 1) / 4), (i - 1) % 4
		local note = makePart(
			"CashBundle",
			Vector3.new(0.82, 0.13, 0.52),
			boothWindow.CFrame
				* CFrame.new((tower - 1) * 1.05, -1.32 + layer * 0.14, 1.38)
				* CFrame.Angles(0, tower * 0.08, 0),
			if i % 2 == 0 then Color3.fromHex("8BB6A0") else Color3.fromHex("A7C9B0"),
			model,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		note.Transparency, note.CanTouch, note.CanQuery = 1, false, false
		table.insert(cashStacks, note)
	end

	local plaque = Mosaic.build(model, plotCF)
	local entry = Instance.new("SpawnLocation")
	entry.Name = "PlotSpawn"
	entry.Size = Vector3.new(4, 0.15, 2)
	entry.CFrame = plotCF * CFrame.new(0, 0.504, 44)
	entry.Enabled = true
	entry.Neutral = false
	entry.AllowTeamChangeOnTouch = false
	entry.Duration = 0
	entry.Anchored = true
	entry.Transparency = 1
	entry.CanCollide = false
	entry.CanTouch = false
	entry.CanQuery = false
	entry.CastShadow = false
	entry.Parent = model

	local kitNames =
		{ "Старый микрофон", "Планшет", "Сценический кабель" }
	local trashParts: { [string]: BasePart } = {}
	local trashGroups: { [string]: { BasePart } } = {}
	local trashPrompts: { [string]: ProximityPrompt } = {}
	local stops = { Vector3.new(-4.45, 0, 21), Vector3.new(4, 0, 15), Vector3.new(-4, 0, 8) }
	for i, trashId in EconomyConfig.TrashIds do
		local tcf = plotCF * CFrame.new(stops[i])
		local main = makePart(
			trashId,
			Vector3.new(2.8, 1.8, 2.8),
			tcf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, math.rad(15), 0),
			Color3.fromHex("F2AB4A"),
			model,
			Enum.Material.WoodPlanks,
			true,
			false
		)
		local group = kitParts(main, i)
		for _, side in { -1, 1 } do
			local band = makePart(
				"CaseBand",
				Vector3.new(0.18, 1.86, 2.84),
				main.CFrame * CFrame.new(side * 1.05, 0, 0),
				Color3.fromHex("58493D"),
				main,
				Enum.Material.CorrodedMetal,
				false,
				false
			)
			table.insert(group, band)
		end

		local pp = Instance.new("ProximityPrompt")
		pp.Name = "ClearTrashPrompt"
		pp.ActionText = "Забрать (+$" .. EconomyConfig.TrashRewardCash .. ")"
		pp.ObjectText = kitNames[i]
		pp.UIOffset = Vector2.new(0, -68)
		pp.HoldDuration = 0

		pp.MaxActivationDistance = 10
		pp.RequiresLineOfSight = false
		pp.Enabled = false
		pp.Parent = main
		trashParts[trashId] = main
		trashGroups[trashId] = group
		trashPrompts[trashId] = pp
	end

	-- Якоря R15 артистов (на сцене и в студии за пультом)
	local artistStageCF = plotCF * CFrame.new(0, 2.2, -21.0) * CFrame.Angles(0, math.pi, 0)
	local artistStudioCF = plotCF
		* CFrame.new(-38.0, 0.8, 4.0)
		* CFrame.Angles(0, -math.pi * 0.5, 0)
	local stageAnchor = makePart(
		"ArtistAnchor",
		Vector3.new(1, 0.2, 1),
		artistStageCF,
		Color3.new(1, 1, 1),
		model,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	stageAnchor.Transparency = 1
	stageAnchor.CanQuery = false
	local studioAnchor = makePart(
		"StudioArtistAnchor",
		Vector3.new(1, 0.2, 1),
		artistStudioCF,
		Color3.new(1, 1, 1),
		model,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	studioAnchor.Transparency = 1
	studioAnchor.CanQuery = false

	local artistsFolder = Instance.new("Folder")
	artistsFolder.Name = "StageArtists"
	artistsFolder.Parent = model
	local artistModels: { [string]: Model } = {}
	-- AudioBounds (resized per stage) + строгие серверные атрибуты
	local zone = makePart(
		"AudioBounds",
		Vector3.new(96, 32, 72),
		plotCF * CFrame.new(0, 15, 0),
		Color3.new(1, 1, 1),
		model,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	zone.Transparency = 1
	zone.CanQuery = false
	model:SetAttribute("ConcertSessionId", 0)
	model:SetAttribute("IsConcertActive", false)
	model:SetAttribute("ConcertEndTime", 0)
	model:SetAttribute("ActiveArtistId", "")
	model:SetAttribute("StageLevel", 1)

	model.Parent = parent

	local handle: PlotHandle = {
		Index = index,
		Model = model,
		Owner = nil,
		FloorBase = floorBase,
		StarterYard = starterYard,
		Pallets = starterYard:FindFirstChild("Pallets") :: Folder,
		Installed = {},
		Sources = {},
		Frames = {},
		Arrivals = {},
		GateAngle = 0,
		GateRunning = false,
		Origin = plotCF,
		CollectPad = boothWindow,
		RegisterLabel = registerLabel,
		RegisterGui = registerGui,
		CashStacks = cashStacks,
		CashBurstEmitter = cashBurst,
		Plaque = plaque,
		TrashParts = trashParts,
		TrashGroups = trashGroups,
		TrashPrompts = trashPrompts,
		StagePart = stagePart,
		StageTrim = stageTrim,
		StageTierGroups = stageTierGroups,
		MicGroup = micGroup,
		LightParts = lightParts,
		SpotLights = spotLights,
		StudioShed = studioShed,
		StudioLoft = studioLoft,
		StudioDeskParts = studioDeskParts,
		PromoShed = promoShed,
		PromoGroup = promoGroup,
		CarTiers = carTiers,
		CarTargetCFs = carTargetCFs,
		CarSpawnCFs = carSpawnCFs,
		LastCarsLvl = 0,
		BoomArmPivot = boomPivot,
		BoomArm = boomArm,
		FanBarrier = fanBarrier,
		ArtistModels = artistModels,
		ArtistStageCF = artistStageCF,
		ArtistStudioCF = artistStudioCF,
		ConfettiEmitters = confettiEmitters,
		SmokeEmitters = smokeEmitters,
		FireEmitters = fireEmitters,
		EncoreEmitters = encoreEmitters,
		Spawn = entry,
		Claim = 0,
		Playbill = starterYard:FindFirstChild("Playbill") :: Folder,
		CashStand = starterYard:FindFirstChild("CashStand") :: Folder,
	}

	for trashId, pp in trashPrompts do
		pp.Triggered:Connect(function(player: Player)
			if handle.Owner == player and onTrashPromptFn then
				onTrashPromptFn(player, trashId)
			end
		end)
	end
	local boothPrompt = boothWindow:FindFirstChildOfClass("ProximityPrompt")
	if boothPrompt then
		boothPrompt.Triggered:Connect(function(player: Player)
			local cb = onPadTouchFn
			if handle.Owner == player and cb then
				cb(player)
			end
		end)
	end

	return handle
end

local function applyVisualLevels(
	plot: PlotHandle,
	stageLvl: number,
	micLvl: number,
	lightsLvl: number,
	promoLvl: number,
	carsLvl: number,
	accentColor: Color3,
	hasStudioArtist: boolean,
	releasedTracks: number,
	animateCars: boolean
)
	local upgraded = stageLvl >= 2
	local studioTier=Streaming.tier(stageLvl,releasedTracks)
 Yard.resize(plot, stageLvl, promoLvl, carsLvl, studioTier)
	local set, recording, sound, fx, ad =
		Visuals.apply(plot, stageLvl, studioTier, micLvl, lightsLvl, promoLvl, carsLvl)
	plot.Model:SetAttribute("LightsLevel", lightsLvl)
	if fx or lightsLvl == 0 then
		for _, em in plot.ConfettiEmitters do
			em.Enabled = false
		end
	end
	local showLoft = studioTier == 2 and not recording
	local showShed = studioTier == 1 and not recording
	plot.Model:SetAttribute("StudioArtTier", studioTier)
	local rig = plot.Model:FindFirstChild("FieldRecorder")
	if rig then
		for _, part in rig:GetChildren() do
			if part:IsA("BasePart") then
				part.Transparency = if not recording
						and hasStudioArtist
						and studioTier == 0
					then 0
					else 1
			end
		end
	end
	if set then
		local deck = set:FindFirstChild("Deck")
		local anchor = plot.Model:FindFirstChild("ArtistAnchor")
		if deck and deck:IsA("BasePart") and anchor and anchor:IsA("BasePart") then
			local height = plot.Origin:PointToObjectSpace(deck.CFrame.Position).Y + deck.Size.Y / 2
			plot.ArtistStageCF = plot.Origin
				* CFrame.new(0, height, if stageLvl>=8 then -63 elseif stageLvl==7 then -44 elseif stageLvl==6 then -31 elseif upgraded then -21 else -4)
				* CFrame.Angles(0, math.pi, 0)
			local stand = sound and sound:FindFirstChild("MicStand",true)
   local pole=stand and (stand:FindFirstChild("Pole",true) or stand:FindFirstChild("Foot",true) or stand)
   if pole and pole:IsA("PVInstance") then
    local pt=plot.Origin:PointToObjectSpace(pole:GetPivot().Position)
    plot.ArtistStageCF=plot.Origin*CFrame.new(pt.X,height,pt.Z-1.92)*CFrame.Angles(0,math.pi,0)
   end
   anchor.CFrame = plot.ArtistStageCF
		end
	end
	local seats=Grid.studioSeats(studioTier,plot.Model:GetAttribute("VIPStudio")==true)
 plot.Model:SetAttribute("ExtraSeat",seats[#seats])
 local origin=if recording then recording:GetPivot() else plot.Origin*CFrame.new(-13,0,10)
 plot.ArtistStudioCF=origin*seats[1]
 plot.Model:SetAttribute("StudioSlots",#seats)
 local studioAnchor = plot.Model:FindFirstChild("StudioArtistAnchor")
	if studioAnchor and studioAnchor:IsA("BasePart") then
		studioAnchor.CFrame = plot.ArtistStudioCF
	end
	local fullBooth = promoLvl >= 1
	plot.Model:SetAttribute("BoxOfficeOpen", fullBooth)
	plot.CashStand.Parent = if fullBooth then nil else plot.Model
	plot.Playbill.Parent = if promoLvl == 1 then plot.Model else nil
	local legacyBooth = fullBooth and not ad
	local booth = plot.Model:FindFirstChild("TicketBooth")
	if booth then
		for _, part in booth:GetDescendants() do
			if part:IsA("BasePart") then
				local styleAlpha = part:GetAttribute("StyleAlpha")
				if styleAlpha == nil then
					styleAlpha = part.Transparency
					part:SetAttribute("StyleAlpha", styleAlpha)
				end
				local solid = part:GetAttribute("WasSolid")
				if solid == nil then
					solid = part.CanCollide
					part:SetAttribute("WasSolid", solid)
				end
				part.CanCollide = legacyBooth and solid == true
				part.Transparency = if legacyBooth and typeof(styleAlpha) == "number"
					then styleAlpha
					else 1
			elseif part:IsA("Light") then
				part.Enabled = legacyBooth
			elseif part:IsA("SurfaceGui") then
				part.Enabled = legacyBooth and part:GetAttribute("LegacyBoothSign") ~= true
			end
		end
	end
	if plot.FloorBase then
		plot.FloorBase.Material = ({
			Enum.Material.Ground,
			Enum.Material.Cobblestone,
			Enum.Material.Slate,
			Enum.Material.Pavement,
			Enum.Material.Concrete,
		})[math.min(stageLvl,5)]
		plot.FloorBase.Color =
			Color3.fromHex(({ "A18A6B", "A89886", "6A647D", "706883", "464961","474167","805E49","433265","342B50","2C3856","423648","2C2C47","192D50","645C7F","201B42" })[stageLvl])
	end
	for _, p in plot.StudioShed do
		p.Transparency = if not showShed then 1 elseif p.Name == "ShedGlass" then 0.76 else 0
		p.CanCollide = showShed
	end
	for _, p in plot.StudioLoft do
		p.Transparency = if showLoft then (if p.Name == "LoftGlass" then 0.62 else 0) else 1
		p.CanCollide = showLoft and p.Name ~= "LoftCeilingLamp"
		local lamp = p:FindFirstChildOfClass("PointLight")
		if lamp then
			lamp.Enabled = showLoft
		end
	end
	for _, p in plot.StudioDeskParts do
		p.Transparency = if showLoft then 0 else 1
		p.CanCollide = false
	end
	if plot.StagePart then
		plot.StagePart.Color = if upgraded
			then Color3.fromRGB(36, 36, 44)
			else Color3.fromRGB(124, 88, 56)
		plot.StagePart.Material = if upgraded then Enum.Material.Metal else Enum.Material.WoodPlanks
	end
	if plot.StageTrim then
		plot.StageTrim.Color = Dusk.neon(accentColor)
		plot.StageTrim.Transparency = if not set and upgraded then 0 else 1
	end
	for tier = 2, 5 do
		local visible = not set and stageLvl >= tier
		for _, p in plot.StageTierGroups[tier] do
			p.Transparency = if visible then 0 else 1
			p.CanCollide = visible and (p.Name == "TrussPost" or p.Name == "BackdropWall")
		end
	end
	if plot.FanBarrier then
		plot.FanBarrier.Transparency = if not set and stageLvl >= 4 then 0 else 1
	end
	for _, p in plot.MicGroup do
		p.Transparency = if not sound and micLvl >= 1 then 0 else 1
		p.CanCollide = not sound and micLvl >= 1 and p.Name ~= "Cone"
	end
	for idx, lp in plot.LightParts do
		lp.Transparency = if not fx and lightsLvl >= 1 then 0 else 1
		lp.Color = Dusk.neon(accentColor)
		local sl = plot.SpotLights[idx]
		if sl then
			sl.Enabled = not fx and lightsLvl >= 1
			sl.Color = accentColor
		end
	end
	for _, p in plot.PromoShed do
		local poster = p:FindFirstChildOfClass("SurfaceGui")
		if poster then
			poster.Enabled = stageLvl >= 3 and promoLvl < 1
		end
		p.Transparency = if stageLvl < 3 or promoLvl >= 1 then 1 else 0
	end
	for _, p in plot.PromoGroup do
		p.Transparency = if not ad and promoLvl >= 1 then 0 else 1
	end

	-- Плавный заезд машины с дороги через поднимающийся шлагбаум при покупке/улучшении Cars!
	CarFactory.deck(plot.Model,plot.Origin,carsLvl)
 for t = 1, 8 do
		local unlocked = carsLvl >= t
		local wasLocked = plot.LastCarsLvl < t
		local installed = Visuals.install(
			plot,
			"Car" .. t,
			"Cars",
			if unlocked then "Car_" .. t else nil,
			plot.CarTargetCFs[t]
		)
		local car = installed or plot.CarTiers[t]
		if plot.CarTiers[t] then
   setModelPartsVisible(plot.CarTiers[t], unlocked and not installed)
   park(plot.CarTiers[t], false)
  end
  if unlocked and car then
			if animateCars and wasLocked then
				animateCarEntry(plot, t, car)
			elseif plot.Arrivals[t] ~= car then
				car:PivotTo(plot.CarTargetCFs[t])
				park(car, true)
			end
		end
	end
	plot.LastCarsLvl = carsLvl
end

local function resetPlotToEmpty(plot: PlotHandle)
	plot.Arrivals = {}
	plot.GateRunning = false
	gateAngle(plot, 0)
	plot.LastCarsLvl = 0
	plot.Model:SetAttribute("ArenaStyle","Auto")
 plot.Model:SetAttribute("VisualStage",1)
 plot.Model:SetAttribute("VIPStudio",false)
	applyVisualLevels(plot, 1, 0, 0, 0, 0, Color3.fromRGB(245, 182, 66), false, 0, false)
	Mosaic.update(plot.Plaque, nil, 1)
	if plot.RegisterGui then
		plot.RegisterGui.Enabled = false
	end
	for _, bundle in plot.CashStacks do
		bundle.Transparency = 1
	end
	for id, pp in plot.TrashPrompts do
		pp.Enabled = false
		for i, p in plot.TrashGroups[id] do
			p.Transparency = 0
			p.CanCollide = i == 1
		end
	end
end

function PlotService.Init()
	if #plots > 0 then
		return
	end
	local existingFolder = Workspace:FindFirstChild("Plots")
	local plotsFolder: Folder
	if existingFolder and existingFolder:IsA("Folder") then
		plotsFolder = existingFolder
	else
		local created = Instance.new("Folder")
		created.Name = "Plots"
		created.Parent = Workspace
		plotsFolder = created
	end

	-- Расширенная сетка 96×72: центральный бульвар 84 studs + боковые проезды Z = ±60, ±180
	local layout = {
		{ X = -84, Z = -128, Yaw = 90 },
		{ X = -84, Z = 0, Yaw = 90 },
		{ X = -84, Z = 128, Yaw = 90 },
		{ X = 84, Z = -128, Yaw = -90 },
		{ X = 84, Z = 0, Yaw = -90 },
		{ X = 84, Z = 128, Yaw = -90 },
	}
	for i = 1, math.min(EconomyConfig.PlotCount, #layout) do
		local slot = layout[i]
		local plotCF = CFrame.new(slot.X, 0, slot.Z) * CFrame.Angles(0, math.rad(slot.Yaw), 0)
		local p = buildPlot(i, plotCF, plotsFolder)
		for _, name in { "CashStand", "FieldRecorder", "Playbill" } do
			local asset = p.StarterYard:FindFirstChild(name)
			if asset then
				asset.Parent = p.Model
			end
		end
		resetPlotToEmpty(p)
		table.insert(plots, p)
	end
end

local function buildCapacity(plot:PlotHandle)
 local base=plot.Origin*CFrame.new(-22.8,0,37.55)*CFrame.Angles(0,.15,0)
 local board=Instance.new("Model");board.Name="FanCapacityBoard"
 local function part(n:string,w:number,h:number,d:number,y:number,color:string,solid:boolean)
  return makePart(n,Vector3.new(w,h,d),base*CFrame.new(0,y,0),Color3.fromHex(color),board,Enum.Material.Metal,solid,false)
 end
 part("Foot",5.4,.46,2.4,.27,"263350",true)
 part("Stripe",5.15,.11,2.2,.53,"78FFCD",false).Material=Enum.Material.Neon
 part("Pillar",1.1,2.1,.7,1.5,"172236",true)
 part("Trim",6.4,4.4,.51,4.65,"33DBB6",false)
 for _,side in {-1,1} do
  local clip=part("Mount",.32,.68,.28,2.62,"33DBB6",false)
  clip.CFrame=base*CFrame.new(side*2.34,2.62,0)
 end
 local screen=part("Screen",6.2,4.2,.65,4.65,"101D32",true)
 for _,face in {Enum.NormalId.Back,Enum.NormalId.Front} do
  local gui=Instance.new("SurfaceGui")
  gui.Name="Capacity"..face.Name;gui.Face=face;gui.LightInfluence=.5
  gui.CanvasSize=Vector2.new(720,500);gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;gui.Parent=screen
  for i,key in {"Title","Capacity","Price","Action","Split"} do
   local l=Instance.new("TextLabel");l.Name=key;l.Font=Enum.Font.GothamBlack;l.TextScaled=true
   l.Size=UDim2.fromScale(.94,if i==5 then .122 elseif i==1 then .15 else .158)
   l.Position=UDim2.fromScale(.03,({.023,.211,.551,.806,.397})[i])
   l.Text=if i==1 then "ВМЕСТИМОСТЬ" elseif i==4 then "[E] Добавить места" else ""
   l.TextColor3=Color3.fromHex(({"75FFDA","FFFFFF","FFDA61","102135","86F8FF"})[i])
   l.BackgroundTransparency=if i==4 then 0 else 1;l.BackgroundColor3=Color3.fromHex("64F7C8")
   l.Parent=gui
  end
 end
 local e=Instance.new("ParticleEmitter");e.Enabled=false;e.Name="Pop";e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.SpreadAngle=Vector2.new(80,80)
 e.Speed=NumberRange.new(4,8);e.Lifetime=NumberRange.new(.45,.7);e.LightEmission=1;e.Color=ColorSequence.new(Color3.fromHex("76FFD9"),Color3.fromHex("FFD464"));e.Parent=screen
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name="ExpandFans"
 prompt.ActionText="Добавить места"
 prompt.KeyboardKeyCode=Enum.KeyCode.E
 prompt.HoldDuration=0
 prompt.MaxActivationDistance=8
 prompt.RequiresLineOfSight=false
 prompt.UIOffset=Vector2.new(0,-110)
 prompt.Parent=screen
 local stamp=0
 prompt.Triggered:Connect(function(player)
  local buy=onFanBuy
  if plot.Owner~=player or not buy or not board.Parent then return end
  local ok,reason=buy(player)
  stamp+=1
  local now=stamp
  if ok then player:SetAttribute("FansBought", (player:GetAttribute("FansBought") or 0)+1);e:Emit(24) end
  local prior=screen:FindFirstChild("FanReceipt")
  if prior then prior:Destroy() end
  local gui=Instance.new("BillboardGui");gui.Name="FanReceipt";gui.Size=UDim2.fromOffset(245,42);gui.StudsOffsetWorldSpace=Vector3.new(0,3.8,0);gui.MaxDistance=44;gui.AlwaysOnTop=true;gui.Parent=screen
  local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Font=Enum.Font.GothamBlack;text.TextStrokeTransparency=.12;text.TextColor3=Color3.fromHex(if ok then "8DFFD3" else "FFAB80");text.TextSize=20
  local en=plot.Model:GetAttribute("BoardLanguage")=="EN"
  text.Text=if ok then (if en then "Seats added!" else "Места добавлены!") elseif reason=="InsufficientCash" then (if en then "Not enough cash" else "Не хватает денег") else (if en then "Unavailable" else "Пока недоступно")
  text.Parent=gui
  game:GetService("TweenService"):Create(gui,TweenInfo.new(.7),{StudsOffsetWorldSpace=Vector3.new(0,6,0)}):Play()
  task.delay(.84,function() if now==stamp then gui:Destroy() end end)
 end)
 board.Parent=plot.Model
 return board
end
function PlotService.UpdateFans(player:Player,profile:any)
 local plot=plotByPlayer[player]
 if not plot or plot.Owner~=player then return end
 local b=plot.Model:FindFirstChild("FanCapacityBoard") or buildCapacity(plot)
 local screen=b:FindFirstChild("Screen") :: BasePart
 local n=profile.Upgrades.FanCapacity or 0
 local cap=EconomyMath.capacity(profile.Upgrades.Stage,n)
 local nextCap=EconomyMath.capacity(profile.Upgrades.Stage,n+1)
 local demand=tonumber(plot.Model:GetAttribute("FanDemand")) or 0
 local price=EconomyMath.fanPrice(n)
 plot.Model:SetAttribute("FanCapacity",cap)
 local fmt=EconomyMath.formatNumber
 local cost=if EconomyMath.isFinite(price) then "$"..fmt(price,2) else "MAX"
 local prompt=screen:FindFirstChild("ExpandFans") :: ProximityPrompt
 local en=profile.Settings.Language=="EN"
 prompt.ActionText=if en then "Add seats" else "Добавить места"
 local delta=tonumber(plot.Model:GetAttribute("GateDelta")) or 0
 local hint=if demand>0 then EconomyMath.demandHint(demand,cap,en) else ""
 local revenue=if delta>0 then "+$"..fmt(delta) else (if en then "Demand met" else "Спрос покрыт")
 prompt.ObjectText=cost.." · "..cap.." → "..nextCap.." · "..revenue
 local showCap=(if en then "Capacity: " else "Вместимость зала: ")..cap..(if en then " seats" else " мест")
 for _,g in screen:GetChildren() do
  if g:IsA("SurfaceGui") then
   local heading=g:FindFirstChild("Title") :: TextLabel
   heading.Text=if demand>0 then (if en then "Demand: "..demand.." fans" else "Спрос: "..demand.." фанатов") else (if en then "SEATING" else "ВМЕСТИМОСТЬ")
   local action=g:FindFirstChild("Action") :: TextLabel
   action.Text="[E] "..prompt.ActionText
   local capacity=g:FindFirstChild("Capacity") :: TextLabel
   capacity.Text=showCap.." → "..nextCap.."  •  Lv."..n
   local label=g:FindFirstChild("Price") :: TextLabel
   label.Text=cost.."  •  "..revenue..(if delta>0 then (if en then " / Cash show" else " / шоу «Касса»") else "")
   local ground=math.min(80,cap)
   local split=g:FindFirstChild("Split") :: TextLabel
   split.Text=if hint~="" then hint else ground..(if en then " arena seats" else " на арене")..(if cap>80 then " + VIP "..(cap-ground) else "")
   split.TextColor3=Color3.fromHex(if demand>cap then "75FFDA" elseif hint~="" then "FFDA61" else "86F8FF")
  end
 end
end

function PlotService.AssignPlot(player: Player): PlotHandle?
	if plotByPlayer[player] then
		return plotByPlayer[player]
	end
	for _, plot in plots do
		if plot.Owner == nil then
			plot.Claim += 1
			plot.Owner = player
			player.TeamColor = plot.Spawn.TeamColor
			player.RespawnLocation = plot.Spawn
			plotByPlayer[player] = plot
			plot.Model:SetAttribute("OwnerUserId", player.UserId)
			plot.Model:SetAttribute(
				"OwnerDisplayName",
				if player.DisplayName:match("%S") then player.DisplayName else player.Name
			)
			Mosaic.update(plot.Plaque, player, 1)
			return plot
		end
	end
	return nil
end

function PlotService.GetPlot(player: Player): PlotHandle?
	return plotByPlayer[player]
end

function PlotService.ReleasePlot(player: Player)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plot.Claim += 1
	player.RespawnLocation = nil :: any
	plot.Model:SetAttribute("FanCapacity",nil)
 plot.Model:SetAttribute("ShowAttendance",nil)
 for _, n in { "VenueExtras", "VIP", "FanCapacityBoard" } do
		local m = plot.Model:FindFirstChild(n)
		if m then
			m:Destroy()
		end
	end
	plot.Owner = nil
	local board = plot.Model:FindFirstChild("BillArtist", true)
	if board and board:IsA("TextLabel") then
		board.Text = "СКОРО ШОУ"
	end
	plotByPlayer[player] = nil
	plot.Model:SetAttribute("IsConcertActive", false)
	plot.Model:SetAttribute("ConcertActive", false)
	plot.Model:SetAttribute("OwnerUserId", nil)
	plot.Model:SetAttribute("OwnerDisplayName", nil)
	local screens = sideScreens[plot.Model]
	if screens then screens.clear() end
	local marks = plot.Model:FindFirstChild("CodexMarks")
	if marks then marks:Destroy() end
	plot.Model:SetAttribute("ConcertEndTime", 0)
	plot.Model:SetAttribute("ActiveArtistId", "")
	plot.Model:SetAttribute("StageLevel", 1)
	if plot.RegisterLabel then
		plot.RegisterLabel.Text = "$0"
	end
	for _, m in plot.ArtistModels do
		m:SetAttribute("VisibleOnStage", false)
		m:SetAttribute("ArtistMode", "Hidden")
		CharacterFactory.SetModelVisible(m, false)
	end
	resetPlotToEmpty(plot)
end

local function artistPortrait(panel: Frame, rig: Model?, id: string)
	local head = if rig then rig:FindFirstChild("Head", true) else nil
	local portrait: GuiObject
	if head and head:IsA("BasePart") and head.Archivable then
		local view = Instance.new("ViewportFrame")
		local origin = head.CFrame
		local function copyPart(part: BasePart)
			if not part.Archivable then return end
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("SurfaceAppearance")) then
					child:Destroy()
				end
			end
			copy.Anchored, copy.CanCollide, copy.Transparency = true, false, 0
			copy.CFrame = origin:ToObjectSpace(part.CFrame)
			copy.Parent = view
		end
		copyPart(head)
		if rig then
			for _, accessory in rig:GetChildren() do
				if not accessory:IsA("Accessory") then continue end
				local handle = accessory:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") and (handle.Position - head.Position).Magnitude < 2 then
					copyPart(handle)
				end
			end
		end
		view:SetAttribute("PortraitDepth",math.max(head.Size.X,head.Size.Y)*2.2)
        view:AddTag("CareerPortrait")
        view.Ambient = Color3.fromRGB(205, 205, 220)
		portrait = view
	else
		local def: any = CelebConfig.ById[id]
		local uid = (rig and rig:GetAttribute("AvatarUserId")) or (def and def.AvatarUserId)
		if type(uid) ~= "number" or uid <= 0 or uid % 1 ~= 0 then return end
		local image = Instance.new("ImageLabel")
		image.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=150&h=150"
		image.ScaleType = Enum.ScaleType.Fit
		portrait = image
	end
	portrait.Name, portrait.BackgroundTransparency = "Portrait", 1
	portrait.Size, portrait.Parent = UDim2.fromScale(0.44, 1), panel
end

local function bindSideScreens(plot: PlotHandle)
	local root, stage = plot.Model, plot.Installed.Stage
	local previous = sideScreens[root]
	if previous and previous.stage == stage then previous.refresh(false) return end
	if previous then previous.clear() end
	if not stage then return end
	local panels: {Frame} = {}
	local hidden: {TextLabel} = {}
	local draws: {() -> ()} = {}
	local pulses: {TextLabel} = {}
	for _, gui in stage:GetDescendants() do
		local part = gui.Parent
		if not gui:IsA("SurfaceGui") or not part or not part:IsA("BasePart") or part.Name ~= "SideScreen" then continue end
		for _, label in gui:GetDescendants() do
			if label:IsA("TextLabel") and label.Visible then
				local text = string.upper(label.Text):gsub("%s+", "")
				if text:find("MUSICLIVE", 1, true) or text:find("MUSICFEST", 1, true) then
					label.Visible = false
					table.insert(hidden, label)
				end
			end
		end
		local panel = Instance.new("Frame")
		panel.Name, panel.Size = "ConcertPanel", UDim2.fromScale(1, 1)
		panel.BackgroundColor3, panel.BorderSizePixel = Color3.fromRGB(20, 12, 45), 0
		panel.Parent = gui
		table.insert(panels, panel)
		local function caption(y: number, color: Color3): TextLabel
			local label = Instance.new("TextLabel")
			label.Position, label.Size = UDim2.fromScale(0.44, y), UDim2.fromScale(0.53, 0.32)
			label.BackgroundTransparency, label.TextScaled = 1, true
			label.Font, label.TextColor3, label.Parent = Enum.Font.GothamBold, color, panel
			return label
		end
		local heart = caption(0.05, Color3.fromRGB(255, 95, 162))
		local sold = caption(0.39, Color3.new(1, 1, 1))
		table.insert(pulses, heart)
		local track = Instance.new("Frame")
		track.Position, track.Size = UDim2.fromScale(0.46, 0.78), UDim2.fromScale(0.49, 0.1)
		track.BorderSizePixel, track.BackgroundColor3, track.Parent = 0, Color3.fromRGB(67, 52, 97), panel
		local bar = Instance.new("Frame")
		bar.BorderSizePixel, bar.BackgroundColor3, bar.Parent = 0, Color3.fromRGB(91, 243, 211), track
		local lastId, lastRig = "", nil :: Model?
		table.insert(draws, function()
			local id = tostring(root:GetAttribute("ActiveArtistId") or "")
			local rig = plot.ArtistModels[id]
			if id ~= lastId or rig ~= lastRig then
				local old = panel:FindFirstChild("Portrait")
				if old then old:Destroy() end
				if id ~= "" then artistPortrait(panel, rig, id) end
				lastId, lastRig = id, rig
			end
			local live = root:GetAttribute("IsConcertActive") == true
			local fill = if live then math.clamp(tonumber(root:GetAttribute("AudienceFill")) or 0, 0, 1) else 0
			sold.Text = if live then string.format("Sold Out %d%%", math.floor(fill * 100)) else "Music City"
			bar.Size = UDim2.fromScale(fill, 1)
			heart.Text = if live then string.rep("♥", math.max(1, math.ceil(fill * 3))) else "♫"
		end)
	end
	local function refresh(pulse: boolean)
		for _, draw in draws do draw() end
		if pulse and root:GetAttribute("IsConcertActive") == true then
			for _, heart in pulses do
				heart.TextTransparency = 0
				TweenService:Create(heart, TweenInfo.new(0.45), {TextTransparency = 0.35}):Play()
			end
		end
	end
	local connection = root.AttributeChanged:Connect(function(name)
		if name == "ActiveArtistId" or name == "IsConcertActive" or name == "AudienceFill" then
			refresh(name == "AudienceFill")
		end
	end)
	sideScreens[root] = {stage = stage, refresh = refresh, clear = function()
		connection:Disconnect()
		for _, panel in panels do panel:Destroy() end
		for _, label in hidden do if label.Parent then label.Visible = true end end
		sideScreens[root] = nil
	end}
	refresh(false)
end

function PlotService.UpdateCodexMarks(player: Player, profile: any)
	local plot = plotByPlayer[player]
	if not plot then return end
	local collections = FanCodexConfig.Collections(profile.ClaimedCodexRewards)
	local tier = 0
	for _, set in collections do
		if set.Total > 0 and set.Count >= set.Total then tier += 1 end
	end
	local folder = plot.Model:FindFirstChild("CodexMarks")
	if tier == 0 then
		if folder then folder:Destroy() end
		return
	end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name, folder.Parent = "CodexMarks", plot.Model
	end
	local gold = Color3.fromRGB(255, 192, 55)
	local function mark(name: string, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material): Part
		local existing = (folder :: Instance):FindFirstChild(name)
		local p = if existing and existing:IsA("Part") then existing else Instance.new("Part")
		p.Name, p.Anchored, p.CastShadow = name, true, false
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.Size, p.CFrame, p.Color, p.Material, p.Parent = size, cf, color, material, folder
		return p
	end
	local stage = plot.ArtistStageCF
	local banner = plot.Origin * CFrame.new(-7.3, 5.2, 36.3)
    mark("GoldBanner", banner, Vector3.new(2.4, 3.6, 0.12), gold, Enum.Material.Metal)
	mark("BannerRail", banner * CFrame.new(0, 1.8, 0), Vector3.new(3, 0.18, 0.22), gold, Enum.Material.Neon)
	if tier < 2 then return end
	local stands = stage * CFrame.new(0, 2, -12)
	local record = stage * CFrame.new(7, 4, 0) * CFrame.Angles(0, math.pi / 2, 0)
	local depth = 0.12
	for slot, installed in plot.Installed do
		local key = string.lower(slot)
		if key:find("stand") or key:find("tribune") or key:find("seat") then
			local cf, size = installed:GetBoundingBox()
			stands = cf * CFrame.new(0, size.Y / 2 + 0.15, 0)
		elseif tier >= 3 and key:find("studio") then
			local cf, size = installed:GetBoundingBox()
			record = cf * CFrame.new(0, 0, -size.Z / 2 - 0.1) * CFrame.Angles(0, math.pi / 2, 0)
			for _, glass in installed:GetDescendants() do
				if glass:IsA("BasePart") and (glass.Material == Enum.Material.Glass or string.lower(glass.Name):find("glass")) then
					record = glass.CFrame * CFrame.Angles(0, if glass.Size.X < glass.Size.Z then 0 else math.pi / 2, 0)
					depth = math.min(glass.Size.X, glass.Size.Z) + 0.08
					break
				end
			end
		end
	end
	for _, sign in {-1, 1} do
		mark("StandAccent" .. sign, stands * CFrame.new(sign * 3, 0, 0), Vector3.new(5, 0.25, 0.3), Color3.fromRGB(96, 238, 255), Enum.Material.Neon)
	end
	if tier < 3 then return end
	mark("PlatinumRecord", record, Vector3.new(depth, 2.5, 2.5), Color3.fromRGB(215, 235, 255), Enum.Material.Metal).Shape = Enum.PartType.Cylinder
	mark("RecordCenter", record, Vector3.new(depth + 0.04, 0.8, 0.8), Color3.fromRGB(65, 42, 105), Enum.Material.Metal).Shape = Enum.PartType.Cylinder
	if tier < 4 then return end
	local crown = stage * CFrame.new(0, 8, 1)
	mark("CrownBase", crown, Vector3.new(3.2, 0.35, 0.3), gold, Enum.Material.Metal)
	for i = -1, 1 do
		local tip = crown * CFrame.new(i * 1.25, 0.7, 0) * CFrame.Angles(0, 0, -i * 0.3)
		mark("CrownTip" .. i, tip, Vector3.new(0.35, 1.4, 0.3), gold, Enum.Material.Metal)
		mark("CrownSpark" .. i, tip * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(0.48, 0.48, 0.32), gold, Enum.Material.Neon)
	end
end

function PlotService.EmitCashBurst(player: Player)
	local plot = plotByPlayer[player]
	if plot and plot.CashBurstEmitter then
		plot.CashBurstEmitter:Emit(18)
	end
end

function PlotService.ApplyProfileVisuals(player: Player, profile: any)
 PlotService.UpdateFans(player,profile)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	for trashId, grp in plot.TrashGroups do
		local cleared = profile.TrashCleared[trashId] == true
		for i, p in grp do
			p.Transparency = if cleared then 1 else 0
			p.CanCollide = (not cleared) and (i == 1)
		end
		local pp = plot.TrashPrompts[trashId]
		if pp then
			pp.Enabled = not cleared
		end
	end

	local preset = CustomizationConfig.ColorPresets[profile.Customization.ColorPreset]
		or CustomizationConfig.ColorPresets[CustomizationConfig.DefaultColorPreset]
	local accentColor = Color3.fromRGB(preset.Color[1], preset.Color[2], preset.Color[3])

	local hasStudioArtist = false
	local releasedTracks = 0
	for _, owned in profile.OwnedCelebs do
		hasStudioArtist = hasStudioArtist or owned.State == "Studio"
		releasedTracks += owned.TracksReleased
	end

	local stage=profile.Upgrades.Stage or 1
 local style=profile.ArenaStyle or "Auto"
 local n=tonumber(string.match(style,"^Stage_(%d+)$"))
 if style=="MegaArena" and not profile.Passes.MegaArena then style="Auto" end
 if n and (n<1 or n>stage) then n=nil;style="Auto" end
 plot.Model:SetAttribute("ArenaStyle",style)
 plot.Model:SetAttribute("VisualStage",n or stage)
 plot.Model:SetAttribute("VIPStudio",profile.Passes~=nil and profile.Passes.VIP==true)
	applyVisualLevels(
		plot,
		profile.Upgrades.Stage or 1,
		profile.Upgrades.MicSound or 0,
		profile.Upgrades.LightsFX or 0,
		profile.Upgrades.Promo or 0,
		profile.Upgrades.Cars or 0,
		accentColor,
		hasStudioArtist,
		releasedTracks,
		true
	)

	local stageArtists=plot.Model:FindFirstChild("StageArtists")
 if stageArtists then
  local ads=0
  local shown={}
  for _,def in CelebConfig.List do
    local id=def.Id
    local owned=profile.OwnedCelebs[id]
    local campaign=owned and profile.Career and profile.Career.Campaigns[id]
    if owned and (profile.ActiveStageCeleb==id or owned.State=="Studio" or (campaign and ads<Streaming.adCapacity(profile.Upgrades.Stage))) then
      if campaign then ads+=1 end
      shown[id]=true
      if not plot.ArtistModels[id] then plot.ArtistModels[id]=CharacterFactory.CreateArtist(id,plot.ArtistStageCF,stageArtists,true) end
    end
  end
  for id,m in plot.ArtistModels do if not shown[id] then m:Destroy();plot.ArtistModels[id]=nil end end
 end
 local activeId = profile.ActiveStageCeleb or ""
	if not profile.OwnedCelebs[activeId] then
		activeId = ""
	end
	plot.Model:SetAttribute("ActiveArtistId", activeId)
	plot.Model:SetAttribute("StageLevel", profile.Upgrades.Stage or 1)
	Mosaic.update(plot.Plaque, player, profile.Upgrades.Stage or 1)
	PlotService.UpdateCodexMarks(player, profile)
	bindSideScreens(plot)
	local artist = CelebConfig.ById[activeId]
	local title = if artist then Localization.Get("EN", artist.NameKey) else "Скоро шоу"
	local board = plot.Model:FindFirstChild("BillArtist", true)
	if board and board:IsA("TextLabel") then
		board.Text = title
	end
	for _, slot in { "Stage", "Promo" } do
		local display = plot.Installed[slot]
		if display then
			for _, name in { "ArtistName", "ArtistLabel", "PortalLabel" } do
				local label = display:FindFirstChild(name, true)
				if label and label:IsA("TextLabel") then
					label.Text = title
				end
			end
		end
	end

	local promoPlaced = 0
 local spots=Streaming.adCapacity(profile.Upgrades.Stage)
	for celebId, m in plot.ArtistModels do
		local owned = profile.OwnedCelebs[celebId]
		local footOffset = (m:GetAttribute("FootOffset") :: number?) or 3.0
		m:SetAttribute("StudioSlot",nil)
  m:SetAttribute("ArtistMode","Idle")
  if activeId == celebId then
			m:PivotTo(plot.ArtistStageCF * CFrame.new(0, footOffset, 0))
			m:SetAttribute("VisibleOnStage", true)
			m:SetAttribute("ArtistMode", "OnStage")
			CharacterFactory.SetModelVisible(m, true)
		elseif
			owned
			and owned.State == "Studio"
			and owned.StudioSlot and plot.Installed.Studio
  then
   local slot=owned.StudioSlot
			local seat = PlotService.StudioSeat(plot, slot)
   m:SetAttribute("StudioSlot",slot)
   m:PivotTo(seat * CFrame.new(0, footOffset, 0))
			m:SetAttribute("VisibleOnStage", true)
			m:SetAttribute("ArtistMode", "Studio")
			CharacterFactory.SetModelVisible(m, true)
		elseif
			owned
			and profile.Career
			and profile.Career.Campaigns[celebId]
			and promoPlaced < spots
		then
			local frame = Grid.adFrame(plot.Origin,promoPlaced+1,spots)
			local window = plot.CollectPad
			if profile.Career.Campaigns[celebId].Goal == "Teaser" and window then
				local pos = plot.Origin:PointToObjectSpace(window.Position)
				local floorY = plot.Origin:PointToObjectSpace(frame.Position).Y
				frame = plot.Origin * CFrame.new(pos.X + (if pos.X > 0 then -3.5 else 3.5),floorY,pos.Z)
			end
			m:PivotTo(frame * CFrame.new(0,footOffset,0))
   promoPlaced += 1
			m:SetAttribute("VisibleOnStage", true)
			m:SetAttribute("ArtistMode", "Promo")
			CharacterFactory.SetModelVisible(m, true)
		else
			m:SetAttribute("VisibleOnStage", false)
			m:SetAttribute("ArtistMode", "Hidden")
			CharacterFactory.SetModelVisible(m, false)
		end
		updateArtistRim(m,celebId,m:GetAttribute("ArtistMode") == "OnStage"
			and PlotService.AccentLights(plot,profile))
	end

	PlotService.UpdateRegister(player, profile.RegisterCash)
end

function PlotService.UpdateRegister(player: Player, cash: number)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	local cashInReg = math.floor(cash)
	local fullBooth = plot.Model:GetAttribute("BoxOfficeOpen") == true
	local bundles = if fullBooth and cashInReg > 0
		then math.clamp(math.floor(math.log10(cashInReg + 1) * 2.4) + 1, 1, 12)
		else 0
	for i, bundle in plot.CashStacks do
		local alpha = if i <= bundles then 0 else 1
		if bundle.Transparency ~= alpha then
			bundle.Transparency = alpha
		end
	end
	if plot.RegisterLabel and plot.RegisterGui then
		plot.RegisterGui.Enabled = cashInReg >= 1
		plot.RegisterLabel.Text = "$" .. EconomyMath.formatNumber(cashInReg)
	end
end

function PlotService.SetConcertActive(
	player: Player,
	active: boolean,
	endTime: number?,
	artistId: string?,
	showId: number?,
	fill: number?
)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	if active and plot.Model:GetAttribute("IsConcertActive") ~= true then
		plot.Model:SetAttribute(
			"ConcertSessionId",
			((plot.Model:GetAttribute("ConcertSessionId") :: number?) or 0) + 1
		)
		plot.Model:SetAttribute("ShowId", showId)
		plot.Model:SetAttribute("AudienceFill", fill or 1)
		plot.Model:SetAttribute("FanRoster", "")
		plot.Model:SetAttribute("MagnetId", "")
	end
 plot.Model:SetAttribute("ConcertActive", active)
	plot.Model:SetAttribute("IsConcertActive", active)
	plot.Model:SetAttribute("ConcertEndTime", if active then (endTime or 0) else 0)
	if artistId ~= nil then
		plot.Model:SetAttribute("ActiveArtistId", artistId)
	end
	for _, sl in plot.SpotLights do
		sl.Brightness = if active then 2.0 else 1.15
	end
	for _, ce in plot.ConfettiEmitters do
		ce.Enabled = active
			and not plot.Installed.LightsFX
			and (plot.Model:GetAttribute("LightsLevel") or 0) >= 5
		ce.Rate = if active then 22 else 0
	end
end

function PlotService.PulseConcertLights(player: Player, kind: string)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	local screens = sideScreens[plot.Model]
	if screens then screens.refresh(true) end
	if plot.Installed.LightsFX or plot.Model:GetAttribute("LightsLevel") == 0 then
		return
	end
	local flashColor = Color3.fromRGB(255, 214, 128)
	if kind == "SMOKE" then
		flashColor = Color3.fromRGB(168, 224, 255)
		for _, em in plot.SmokeEmitters do
			em:Emit(24)
		end
	elseif kind == "FIRE" then
		flashColor = Color3.fromRGB(255, 118, 56)
		for _, em in plot.FireEmitters do
			em:Emit(28)
		end
	elseif kind == "ENCORE" then
		flashColor = Color3.fromRGB(255, 198, 92)
		for _, em in plot.EncoreEmitters do
			em:Emit(36)
		end
		for _, em in plot.ConfettiEmitters do
			em:Emit(30)
		end
	else
		for _, em in plot.ConfettiEmitters do
			em:Emit(18)
		end
	end
	for idx, lp in plot.LightParts do
		lp.Transparency = 0
		lp.Color = Dusk.neon(flashColor)
		local sl = plot.SpotLights[idx]
		if sl then
			sl.Enabled = true
			sl.Color = flashColor
			sl.Brightness = 2.2
		end
	end
	if plot.StageTrim then
		plot.StageTrim.Color = Dusk.neon(flashColor)
	end
end

function PlotService.TeleportToPlot(player: Player, character: Model)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	player.RespawnLocation = plot.Spawn
	local claim = plot.Claim
	task.defer(function()
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if
			not root
			or not root:IsA("BasePart")
			or not player.Parent
			or not character.Parent
			or player.Character ~= character
			or plotByPlayer[player] ~= plot
			or plot.Claim ~= claim
			or plot.Owner ~= player
			or player.RespawnLocation ~= plot.Spawn
		then
			return
		end
		local target = plot.Spawn.CFrame * CFrame.new(0, 3, 0)
		local distance = (root.Position - target.Position).Magnitude
		if
			distance > 15 or (distance < 7 and root.CFrame.LookVector:Dot(target.LookVector) < 0.6)
		then
			character:PivotTo(target)
		end
	end)
end
return PlotService
