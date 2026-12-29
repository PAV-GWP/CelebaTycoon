--!strict

-- Задача 1 (Бриф): Расширенный плот 96×72 studs, 3D-будка Кассы (БЕЗ зелёного квадрата на полу!),
-- боковой въезд со шлагбаумом (машина ПЛАВНО заезжает с дороги!) и честная прогрессия Lv.1 -> Lv.5.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Visuals = require(script.Parent.Parent.Systems.UpgradeVisuals)
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Localization = require(Shared.Config.Localization)
local CelebConfig = require(Shared.Config.CelebConfig)
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath = require(Shared.Math.EconomyMath)
local AssetHelper = require(Shared.Systems.AssetHelper)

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
	FenceWood: { BasePart },
	FenceBrick: { BasePart },
	CollectPad: BasePart?, -- now refers to TicketBooth counter window anchor!
	RegisterLabel: TextLabel?,
	RegisterGui: BillboardGui?,
	CashStacks: { BasePart },
	CashBurstEmitter: ParticleEmitter?,
	OwnerLabel: TextLabel?,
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
	ConcertPrompt: ProximityPrompt?,
	ArtistModels: { [string]: Model },
	ArtistStageCF: CFrame,
	ArtistStudioCF: CFrame,
	ConfettiEmitters: { ParticleEmitter },
	SmokeEmitters: { ParticleEmitter },
	FireEmitters: { ParticleEmitter },
	EncoreEmitters: { ParticleEmitter },
	SpawnCFrame: CFrame,
}

local Dusk = require(game:GetService("ReplicatedStorage").Shared.Systems.DuskLighting)
local PlotService = {}
local plots: { PlotHandle } = {}
local plotByPlayer: { [Player]: PlotHandle } = {}
local onTrashPromptFn: ((player: Player, trashId: string) -> ())? = nil
local onConcertPromptFn: ((player: Player) -> ())? = nil
local onPadTouchFn: ((player: Player) -> ())? = nil

function PlotService.BindWorldPromptHandlers(
	onTrash: (player: Player, trashId: string) -> (),
	onConcert: (player: Player) -> (),
	onPadTouch: (player: Player) -> ()
)
	onTrashPromptFn = onTrash
	onConcertPromptFn = onConcert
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
	label.BackgroundTransparency = 0.14
	label.BackgroundColor3 = Color3.fromHex("#141824")
	label.TextColor3 = color
	label.TextSize = 14
	label.TextWrapped = true
	label.Font = Enum.Font.GothamBold
	label.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#2C354A")
	st.Thickness = 1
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
	local bcf = plotCF * CFrame.new(-15, 0, 29.5) * CFrame.Angles(0, math.rad(34), 0)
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

-- Забор 96×72 с открытым главным входом (+Z, 18 studs) И боковым въездом со шлагбаумом (+X, зона парковки!)
local function buildFenceWithCarGate(
	plotCF: CFrame,
	parent: Instance
): ({ BasePart }, { BasePart }, CFrame, BasePart)
	local wood: { BasePart } = {}
	local brick: { BasePart } = {}

	local segments = {
		{ Pos = Vector3.new(0, 0, -35.5), Size = Vector3.new(96, 1, 1) }, -- задняя стена
		{ Pos = Vector3.new(-47.5, 0, 0), Size = Vector3.new(1, 1, 72) }, -- левая стена
		-- Правая стена: оставляем широкий проезд Z = -4..+18 (22 studs!) прямо к дороге!
		{ Pos = Vector3.new(47.5, 0, -20), Size = Vector3.new(1, 1, 32) },
		{ Pos = Vector3.new(47.5, 0, 27), Size = Vector3.new(1, 1, 18) },
		-- Передняя стена (главный вход -9..+9 = 18 studs)
		{ Pos = Vector3.new(-28.5, 0, 35.5), Size = Vector3.new(39, 1, 1) },
		{ Pos = Vector3.new(28.5, 0, 35.5), Size = Vector3.new(39, 1, 1) },
	}
	for _, s in segments do
		table.insert(
			wood,
			makePart(
				"WoodFence",
				Vector3.new(s.Size.X, 4.2, s.Size.Z),
				plotCF * CFrame.new(s.Pos + Vector3.new(0, 2.1, 0)),
				Color3.fromRGB(128, 88, 54),
				parent,
				Enum.Material.WoodPlanks,
				true,
				false
			)
		)
		table.insert(
			brick,
			makePart(
				"BrickBase",
				Vector3.new(s.Size.X, 1.8, s.Size.Z + 0.4),
				plotCF * CFrame.new(s.Pos + Vector3.new(0, 0.9, 0)),
				Color3.fromRGB(144, 86, 64),
				parent,
				Enum.Material.Brick,
				true,
				false
			)
		)
		table.insert(
			brick,
			makePart(
				"IronTop",
				Vector3.new(s.Size.X, 2.6, 0.28),
				plotCF * CFrame.new(s.Pos + Vector3.new(0, 3.1, 0)),
				Color3.fromRGB(36, 36, 42),
				parent,
				Enum.Material.Metal,
				false,
				false
			)
		)
	end

	-- Кирпичные столбы с фонарями у главного входа
	for _, sx in { -10, 10 } do
		table.insert(
			brick,
			makePart(
				"GatePillar",
				Vector3.new(2.2, 5.2, 2.2),
				plotCF * CFrame.new(sx, 2.6, 35.5),
				Color3.fromRGB(144, 86, 64),
				parent,
				Enum.Material.Brick,
				true,
				false
			)
		)
		local g = makePart(
			"GateLamp",
			Vector3.new(1.1, 1.1, 1.1),
			plotCF * CFrame.new(sx, 5.8, 35.5),
			Color3.fromRGB(255, 214, 148),
			parent,
			Enum.Material.Neon,
			false,
			false
		)
		g.Shape = Enum.PartType.Ball
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 210, 145)
		l.Brightness = 0.85
		l.Range = 16
		l.Shadows = false
		l.Parent = g
		table.insert(brick, g)
	end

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

	return wood, brick, boomPivot, boomArm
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
local function animateCarEntry(plot: PlotHandle, tier: number, car: Model)
	local arrivals = plot.Arrivals
	local running = plot.GateRunning
	arrivals[tier] = car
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

	local fenceWood, fenceBrick, boomPivot, boomArm = buildFenceWithCarGate(plotCF, model)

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
	for _, lz in { -4, 7, 18 } do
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
	local slotZ = { 0.1, 7.3, 14.5 }
	local cols =
		{ Color3.fromRGB(186, 68, 72), Color3.fromRGB(68, 122, 204), Color3.fromRGB(24, 24, 30) }
	local lens = { 11.4, 12.8, 14.8 }
	for t = 1, 3 do
		local customCar = if t == 3
			then AssetHelper.TryCloneCustomAsset(
				"LuxuryCar",
				plotCF * CFrame.new(33, 0.08, slotZ[t]) * CFrame.Angles(0, math.rad(-90), 0),
				model
			)
			else nil
		local m = customCar or buildCarModel(cols[t], lens[t], "Car_T" .. t, model)
		local targetCF = plotCF
			* CFrame.new(33, 0.08, slotZ[t])
			* CFrame.Angles(0, math.rad(-90), 0)
		local spawnCF = plotCF * CFrame.new(68, 0.08, slotZ[t]) * CFrame.Angles(0, math.rad(-90), 0)
		m:PivotTo(targetCF)
		setModelPartsVisible(m, false)
		table.insert(carTiers, m)
		table.insert(carTargetCFs, targetCF)
		table.insert(carSpawnCFs, spawnCF)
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

	local djDesk = makePart(
		"DJDesk",
		Vector3.new(4.2, 2.8, 2.2),
		plotCF * CFrame.new(-12.5, 1.4, -10.8),
		Color3.fromRGB(36, 40, 52),
		model,
		Enum.Material.Metal,
		true,
		false
	)
	makePart(
		"DJPanel",
		Vector3.new(3.6, 0.3, 1.6),
		plotCF * CFrame.new(-12.5, 2.9, -10.8),
		Color3.fromHex("D5A679"),
		model,
		Enum.Material.Neon,
		false,
		false
	)
	local concertPrompt = Instance.new("ProximityPrompt")
	concertPrompt.Name = "StartConcertPrompt"
	concertPrompt.ActionText = "Начать шоу"
	concertPrompt.ObjectText = "Пульт сцены"
	concertPrompt.HoldDuration = 0.25
	concertPrompt.MaxActivationDistance = 12
	concertPrompt.RequiresLineOfSight = false
	concertPrompt.Enabled = false
	concertPrompt.Parent = djDesk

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

	local signPart = makePart(
		"OwnerSign",
		Vector3.new(8.6, 3.2, 0.65),
		plotCF * CFrame.new(14, 3.2, 34.4),
		Color3.fromRGB(36, 38, 52),
		model,
		Enum.Material.Metal,
		true,
		false
	)
	local ownerLabel = makeBillboard(
		signPart,
		"Свободная площадка — Занять",
		Vector3.new(0, 2.8, 0),
		Color3.new(1, 1, 1),
		45,
		UDim2.fromOffset(230, 40)
	)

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
	for _, celebDef in CelebConfig.List do
		artistModels[celebDef.Id] =
			CharacterFactory.CreateArtist(celebDef.Id, artistStageCF, artistsFolder, true)
	end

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
		FenceWood = fenceWood,
		FenceBrick = fenceBrick,
		CollectPad = boothWindow,
		RegisterLabel = registerLabel,
		RegisterGui = registerGui,
		CashStacks = cashStacks,
		CashBurstEmitter = cashBurst,
		OwnerLabel = ownerLabel,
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
		ConcertPrompt = concertPrompt,
		ArtistModels = artistModels,
		ArtistStageCF = artistStageCF,
		ArtistStudioCF = artistStudioCF,
		ConfettiEmitters = confettiEmitters,
		SmokeEmitters = smokeEmitters,
		FireEmitters = fireEmitters,
		EncoreEmitters = encoreEmitters,
		SpawnCFrame = plotCF * CFrame.new(0, 4.5, 29),
	}

	for trashId, pp in trashPrompts do
		pp.Triggered:Connect(function(player: Player)
			if handle.Owner == player and onTrashPromptFn then
				onTrashPromptFn(player, trashId)
			end
		end)
	end
	concertPrompt.Triggered:Connect(function(player: Player)
		if handle.Owner == player and onConcertPromptFn then
			onConcertPromptFn(player)
		end
	end)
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
	Yard.resize(plot, stageLvl, promoLvl, carsLvl)
	-- The stage sets the footprint. Recording milestones set studio tier; Promo unlocks the booth.
	local studioTier = if upgraded and releasedTracks >= 3
		then 2
		elseif upgraded and releasedTracks > 0 then 1
		else 0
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
			local height = plot.Origin:PointToObjectSpace(deck.Position).Y + deck.Size.Y / 2
			plot.ArtistStageCF = plot.Origin
				* CFrame.new(0, height, if upgraded then -21 else -4)
				* CFrame.Angles(0, math.pi, 0)
			anchor.CFrame = plot.ArtistStageCF
		end
	end
	plot.ArtistStudioCF = plot.Origin
		* (if studioTier == 0 then CFrame.new(-15, 0, 9) else CFrame.new(-38, 0.8, 4))
		* CFrame.Angles(0, -math.pi / 2, 0)
	if recording and studioTier > 0 then
		plot.ArtistStudioCF = recording:GetPivot()
			* (if studioTier == 2 then CFrame.new(5, 0.4, -1) else CFrame.new(0, 0.4, 0.4))
	end
	local studioAnchor = plot.Model:FindFirstChild("StudioArtistAnchor")
	if studioAnchor and studioAnchor:IsA("BasePart") then
		studioAnchor.CFrame = plot.ArtistStudioCF
	end
	local fullBooth = promoLvl >= 1
	plot.Model:SetAttribute("BoxOfficeOpen", fullBooth)
	local cash = plot.Model:FindFirstChild("CashStand")
	if cash then
		for _, part in cash:GetChildren() do
			if part:IsA("BasePart") then
				local solid = part:GetAttribute("WasSolid")
				if solid == nil then
					solid = part.CanCollide
					part:SetAttribute("WasSolid", solid)
				end
				part.Transparency = if fullBooth then 1 else 0
				part.CanCollide = not fullBooth and solid == true
			end
		end
	end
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
		plot.FloorBase.Material = if upgraded
			then Enum.Material.Cobblestone
			else Enum.Material.Ground
		plot.FloorBase.Color = if upgraded
			then Color3.fromRGB(168, 152, 134)
			else Color3.fromHex("A18A6B")
	end
	for _, p in plot.FenceWood do
		p.Transparency = 1
		p.CanCollide = false
	end
	for _, p in plot.FenceBrick do
		p.Transparency = if stageLvl == 5 then 0 else 1
		p.CanCollide = stageLvl == 5 and p.Name ~= "GateLamp"
		local lamp = p:FindFirstChildOfClass("PointLight")
		if lamp then
			lamp.Enabled = stageLvl == 5
		end
	end
	for _, p in plot.StudioShed do
		p.Transparency = if not showShed then 1 elseif p.Name == "ShedGlass" then 0.76 else 0
		p.CanCollide = showShed
	end
	for _, p in plot.StudioLoft do
		p.Transparency = if showLoft then (if p.Name == "LoftGlass" then 0.62 else 0) else 1
		p.CanCollide = showLoft and p.Name ~= "LoftGlass" and p.Name ~= "LoftCeilingLamp"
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
	for t = 1, 3 do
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
		setModelPartsVisible(plot.CarTiers[t], unlocked and not installed)
		if unlocked then
			if animateCars and wasLocked then
				animateCarEntry(plot, t, car)
			elseif plot.Arrivals[t] ~= car then
				car:PivotTo(plot.CarTargetCFs[t])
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
	applyVisualLevels(plot, 1, 0, 0, 0, 0, Color3.fromRGB(245, 182, 66), false, 0, false)
	if plot.OwnerLabel then
		plot.OwnerLabel.Text = "Свободная площадка — Занять"
	end
	if plot.RegisterGui then
		plot.RegisterGui.Enabled = false
	end
	for _, bundle in plot.CashStacks do
		bundle.Transparency = 1
	end
	if plot.ConcertPrompt then
		plot.ConcertPrompt.Enabled = false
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
		{ X = -78, Z = -120, Yaw = 90 },
		{ X = -78, Z = 0, Yaw = 90 },
		{ X = -78, Z = 120, Yaw = 90 },
		{ X = 78, Z = -120, Yaw = -90 },
		{ X = 78, Z = 0, Yaw = -90 },
		{ X = 78, Z = 120, Yaw = -90 },
	}
	for i = 1, math.min(EconomyConfig.PlotCount, #layout) do
		local slot = layout[i]
		local plotCF = CFrame.new(slot.X, 0, slot.Z) * CFrame.Angles(0, math.rad(slot.Yaw), 0)
		local p = buildPlot(i, plotCF, plotsFolder)
		for _, name in { "CashStand", "FieldRecorder" } do
			local asset = p.StarterYard:FindFirstChild(name)
			if asset then
				asset.Parent = p.Model
			end
		end
		resetPlotToEmpty(p)
		table.insert(plots, p)
	end
end

function PlotService.AssignPlot(player: Player): PlotHandle?
	if plotByPlayer[player] then
		return plotByPlayer[player]
	end
	for _, plot in plots do
		if plot.Owner == nil then
			plot.Owner = player
			plotByPlayer[player] = plot
			plot.Model:SetAttribute("OwnerUserId", player.UserId)
			if plot.OwnerLabel then
				plot.OwnerLabel.Text = player.DisplayName
			end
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
	plot.Owner = nil
	plotByPlayer[player] = nil
	plot.Model:SetAttribute("OwnerUserId", nil)
	plot.Model:SetAttribute("IsConcertActive", false)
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

function PlotService.EmitCashBurst(player: Player)
	local plot = plotByPlayer[player]
	if plot and plot.CashBurstEmitter then
		plot.CashBurstEmitter:Emit(18)
	end
end

function PlotService.ApplyProfileVisuals(player: Player, profile: any)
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

	plot.Model:SetAttribute("ActiveArtistId", profile.ActiveStageCeleb or "")
	plot.Model:SetAttribute("StageLevel", profile.Upgrades.Stage or 1)
	local artist = CelebConfig.ById[profile.ActiveStageCeleb or ""]
	local title = if artist then Localization.Get("EN", artist.NameKey) else "CELEBA"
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
	if plot.ConcertPrompt then
		plot.ConcertPrompt.Enabled = profile.ActiveStageCeleb ~= nil
			and not plot.Model:GetAttribute("IsConcertActive")
	end

	local studioPlaced = false
	for celebId, m in plot.ArtistModels do
		local owned = profile.OwnedCelebs[celebId]
		local footOffset = (m:GetAttribute("FootOffset") :: number?) or 3.0
		if profile.ActiveStageCeleb == celebId then
			m:PivotTo(plot.ArtistStageCF * CFrame.new(0, footOffset, 0))
			m:SetAttribute("VisibleOnStage", true)
			m:SetAttribute("ArtistMode", "OnStage")
			CharacterFactory.SetModelVisible(m, true)
		elseif owned and owned.State == "Studio" and not studioPlaced then
			studioPlaced = true
			m:PivotTo(plot.ArtistStudioCF * CFrame.new(0, footOffset, 0))
			m:SetAttribute("VisibleOnStage", true)
			m:SetAttribute("ArtistMode", "Studio")
			CharacterFactory.SetModelVisible(m, true)
		else
			m:SetAttribute("VisibleOnStage", false)
			m:SetAttribute("ArtistMode", "Hidden")
			CharacterFactory.SetModelVisible(m, false)
		end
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
	artistId: string?
)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plot.Model:SetAttribute("ConcertActive", active)
	plot.Model:SetAttribute("IsConcertActive", active)
	plot.Model:SetAttribute("ConcertEndTime", if active then (endTime or 0) else 0)
	if artistId ~= nil then
		plot.Model:SetAttribute("ActiveArtistId", artistId)
	end
	if plot.ConcertPrompt then
		plot.ConcertPrompt.Enabled = not active
	end
	for _, sl in plot.SpotLights do
		sl.Brightness = if active then 2.0 else 1.15
	end
	for _, ce in plot.ConfettiEmitters do
		ce.Enabled = active
			and not plot.Installed.LightsFX
			and plot.Model:GetAttribute("LightsLevel") == 5
		ce.Rate = if active then 22 else 0
	end
end

function PlotService.PulseConcertLights(player: Player, kind: string)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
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
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root and root:IsA("BasePart") then
		character:PivotTo(plot.SpawnCFrame)
	end
end

return PlotService
