--!strict

-- Задача 1 (Бриф): Расширенный плот 96×72 studs, 3D-будка Кассы (БЕЗ зелёного квадрата на полу!),
-- боковой въезд со шлагбаумом (машина ПЛАВНО заезжает с дороги!) и честная прогрессия Lv.1 -> Lv.5.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath = require(Shared.Math.EconomyMath)
local AssetHelper = require(Shared.Systems.AssetHelper)

local CharacterFactory = require(script.Parent.Parent.Systems.CharacterFactory)

export type PlotHandle = {
	Index: number,
	Model: Model,
	Owner: Player?,
	FloorBase: BasePart?,
	FenceWood: { BasePart },
	FenceBrick: { BasePart },
	CollectPad: BasePart?, -- now refers to TicketBooth counter window anchor!
	RegisterLabel: TextLabel?,
	RegisterGui: BillboardGui?,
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
	part.CanCollide = if canCollide ~= nil then canCollide else true
	part.CastShadow = if castShadow ~= nil then castShadow else false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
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

	-- Lv.1: скромная деревянная будка студии
	table.insert(
		shed,
		makePart(
			"ShedBody",
			Vector3.new(13, 8.6, 17),
			scf * CFrame.new(0, 4.3, 0),
			Color3.fromRGB(128, 88, 54),
			parent,
			Enum.Material.WoodPlanks,
			true,
			true
		)
	)
	table.insert(
		shed,
		makePart(
			"ShedRoofL",
			Vector3.new(8.2, 0.8, 18.6),
			scf * CFrame.new(-3.2, 9.8, 0) * CFrame.Angles(0, 0, math.rad(24)),
			Color3.fromRGB(92, 62, 40),
			parent,
			Enum.Material.WoodPlanks,
			false,
			false
		)
	)
	table.insert(
		shed,
		makePart(
			"ShedRoofR",
			Vector3.new(8.2, 0.8, 18.6),
			scf * CFrame.new(3.2, 9.8, 0) * CFrame.Angles(0, 0, math.rad(-24)),
			Color3.fromRGB(92, 62, 40),
			parent,
			Enum.Material.WoodPlanks,
			false,
			false
		)
	)
	table.insert(
		shed,
		makePart(
			"ShedDoor",
			Vector3.new(0.4, 6.4, 3.8),
			scf * CFrame.new(6.55, 3.2, 0),
			Color3.fromRGB(74, 48, 32),
			parent,
			Enum.Material.Wood,
			false,
			false
		)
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
	local bcf = plotCF * CFrame.new(-15, 0, 29.5)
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
	windowAnchor.Transparency = 0.25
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
		Color3.fromRGB(16, 185, 129),
		booth,
		Enum.Material.Fabric,
		false,
		false
	)

	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 220, 152)
	lamp.Brightness = 1.2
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

local function animateCarEntry(plot: PlotHandle, tierIdx: number)
	local car = plot.CarTiers[tierIdx]
	if not car then
		return
	end
	local spawnCF = plot.CarSpawnCFs[tierIdx]
	local targetCF = plot.CarTargetCFs[tierIdx]

	-- Поднимаем шлагбаум -> машина плавно въезжает с дороги -> опускаем шлагбаум!
	local arm = plot.BoomArm
	local pivot = plot.BoomArmPivot
	if arm then
		task.spawn(function()
			local upGoal =
				{ CFrame = pivot * CFrame.Angles(math.rad(-72), 0, 0) * CFrame.new(0, 0, 9.25) }
			TweenService:Create(
				arm,
				TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				upGoal
			):Play()
			car:PivotTo(spawnCF)
			local steps = 30
			for s = 1, steps do
				local alpha = 1 - (1 - s / steps) ^ 2
				car:PivotTo(spawnCF:Lerp(targetCF, alpha))
				task.wait(0.03)
			end
			car:PivotTo(targetCF)
			task.wait(0.35)
			local downGoal = { CFrame = pivot * CFrame.new(0, 0, 9.25) }
			TweenService:Create(
				arm,
				TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
				downGoal
			):Play()
		end)
	else
		car:PivotTo(targetCF)
	end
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
		Vector3.new(28, 0.08, 30),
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
			plotCF * CFrame.new(22, 2.2, 29.4) * CFrame.Angles(math.rad(-10), 0, 0),
			Color3.fromRGB(142, 102, 62),
			model,
			Enum.Material.WoodPlanks,
			false,
			false
		),
		makePart(
			"AFrameCard",
			Vector3.new(3.4, 3.6, 0.35),
			plotCF * CFrame.new(22, 2.4, 29.45) * CFrame.Angles(math.rad(-10), 0, 0),
			Color3.fromRGB(242, 232, 212),
			model,
			Enum.Material.SmoothPlastic,
			false,
			false
		),
	}
	local promoGroup: { BasePart } = {
		makePart(
			"PromoStand",
			Vector3.new(1.0, 2.0, 1.0),
			plotCF * CFrame.new(22, 1.0, 29),
			Color3.fromRGB(48, 46, 52),
			model,
			Enum.Material.Metal,
			false,
			false
		),
		makePart(
			"PromoBoard",
			Vector3.new(5.2, 7.6, 0.65),
			plotCF * CFrame.new(22, 5.2, 29),
			Color3.fromRGB(255, 214, 128),
			model,
			Enum.Material.Neon,
			false,
			false
		),
		makePart(
			"PromoFrame",
			Vector3.new(6.0, 8.4, 0.45),
			plotCF * CFrame.new(22, 5.2, 28.8),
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
	local slotZ = { 1.5, 12.5, 12.5 }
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
		Color3.fromRGB(96, 165, 250),
		model,
		Enum.Material.Neon,
		false,
		false
	)
	local concertPrompt = Instance.new("ProximityPrompt")
	concertPrompt.Name = "StartConcertPrompt"
	concertPrompt.ActionText = "Начать шоу [C]"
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
		sl.Brightness = 3.0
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

	-- Стартовые ящики хлама (0.5с hold -> +$50 +20 XP)
	local trashParts: { [string]: BasePart } = {}
	local trashGroups: { [string]: { BasePart } } = {}
	local trashPrompts: { [string]: ProximityPrompt } = {}
	for i, trashId in EconomyConfig.TrashIds do
		local tcf = plotCF * CFrame.new((i - 2) * 9.0, 0.0, 21.0)
		local main = makePart(
			trashId,
			Vector3.new(2.8, 1.8, 2.8),
			tcf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, math.rad(i * 22), 0),
			Color3.fromRGB(196, 156, 86),
			model,
			Enum.Material.WoodPlanks,
			true,
			false
		)
		local scrap = makePart(
			trashId .. "_Cable",
			Vector3.new(1.5, 0.6, 1.5),
			tcf * CFrame.new(1.1, 0.3, 0.8) * CFrame.Angles(0, math.rad(-18), 0),
			Color3.fromRGB(58, 62, 72),
			model,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "ClearTrashPrompt"
		pp.ActionText = "Разобрать (+$50)"
		pp.ObjectText = "Старый ящик"
		pp.HoldDuration = 0.5
		pp.MaxActivationDistance = 12
		pp.RequiresLineOfSight = false
		pp.Enabled = false
		pp.Parent = main
		trashParts[trashId] = main
		trashGroups[trashId] = { main, scrap }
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

	-- AudioBounds (99×32×75) + строгие серверные атрибуты
	local zone = makePart(
		"AudioBounds",
		Vector3.new(99, 32, 75),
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
		FenceWood = fenceWood,
		FenceBrick = fenceBrick,
		CollectPad = boothWindow,
		RegisterLabel = registerLabel,
		RegisterGui = registerGui,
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
				cashBurst:Emit(18)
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
	forceLoft: boolean,
	animateCars: boolean
)
	local upgraded = stageLvl >= 2
	local showLoft = upgraded or forceLoft
	if plot.FloorBase then
		plot.FloorBase.Material = if upgraded
			then Enum.Material.Cobblestone
			else Enum.Material.Ground
		plot.FloorBase.Color = if upgraded
			then Color3.fromRGB(168, 152, 134)
			else Color3.fromRGB(122, 114, 82)
	end
	for _, p in plot.FenceWood do
		p.Transparency = if upgraded then 1 else 0
		p.CanCollide = not upgraded
	end
	for _, p in plot.FenceBrick do
		p.Transparency = if upgraded then 0 else 1
		p.CanCollide = upgraded and p.Name ~= "IronTop" and p.Name ~= "GateLamp"
	end
	for _, p in plot.StudioShed do
		p.Transparency = if showLoft then 1 else 0
		p.CanCollide = not showLoft
	end
	for _, p in plot.StudioLoft do
		p.Transparency = if showLoft then (if p.Name == "LoftGlass" then 0.62 else 0) else 1
		p.CanCollide = showLoft and p.Name ~= "LoftGlass" and p.Name ~= "LoftCeilingLamp"
	end
	for _, p in plot.StudioDeskParts do
		p.Transparency = if showLoft then 0 else 1
	end
	if plot.StagePart then
		plot.StagePart.Color = if upgraded
			then Color3.fromRGB(36, 36, 44)
			else Color3.fromRGB(124, 88, 56)
		plot.StagePart.Material = if upgraded then Enum.Material.Metal else Enum.Material.WoodPlanks
	end
	if plot.StageTrim then
		plot.StageTrim.Color = accentColor
		plot.StageTrim.Transparency = if upgraded then 0 else 1
	end
	for tier = 2, 5 do
		local visible = stageLvl >= tier
		for _, p in plot.StageTierGroups[tier] do
			p.Transparency = if visible then 0 else 1
		end
	end
	if plot.FanBarrier then
		plot.FanBarrier.Transparency = if stageLvl >= 4 then 0 else 1
	end
	for _, p in plot.MicGroup do
		p.Transparency = if micLvl >= 1 then 0 else 1
	end
	for idx, lp in plot.LightParts do
		lp.Transparency = if lightsLvl >= 1 then 0 else 1
		lp.Color = accentColor
		local sl = plot.SpotLights[idx]
		if sl then
			sl.Enabled = lightsLvl >= 1
			sl.Color = accentColor
		end
	end
	for _, p in plot.PromoShed do
		p.Transparency = if promoLvl >= 1 then 1 else 0
	end
	for _, p in plot.PromoGroup do
		p.Transparency = if promoLvl >= 1 then 0 else 1
	end

	-- Плавный заезд машины с дороги через поднимающийся шлагбаум при покупке/улучшении Cars!
	for t = 1, 3 do
		local unlocked = carsLvl >= t
		local wasLocked = plot.LastCarsLvl < t
		setModelPartsVisible(plot.CarTiers[t], unlocked)
		if unlocked then
			if animateCars and wasLocked then
				animateCarEntry(plot, t)
			else
				plot.CarTiers[t]:PivotTo(plot.CarTargetCFs[t])
			end
		end
	end
	plot.LastCarsLvl = carsLvl
end

local function resetPlotToEmpty(plot: PlotHandle)
	plot.LastCarsLvl = 0
	applyVisualLevels(plot, 1, 0, 0, 0, 0, Color3.fromRGB(245, 182, 66), false, false)
	if plot.OwnerLabel then
		plot.OwnerLabel.Text = "Свободная площадка — Занять"
	end
	if plot.RegisterGui then
		plot.RegisterGui.Enabled = false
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
	for _, owned in profile.OwnedCelebs do
		if owned.State == "Studio" then
			hasStudioArtist = true
			break
		end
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
		true
	)

	plot.Model:SetAttribute("ActiveArtistId", profile.ActiveStageCeleb or "")
	plot.Model:SetAttribute("StageLevel", profile.Upgrades.Stage or 1)
	if plot.ConcertPrompt then
		plot.ConcertPrompt.Enabled = profile.ActiveStageCeleb ~= nil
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

	local cashInReg = math.floor(profile.RegisterCash or 0)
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
		sl.Brightness = if active then 5.5 else 3.0
	end
	for _, ce in plot.ConfettiEmitters do
		ce.Enabled = active
		ce.Rate = if active then 22 else 0
	end
end

function PlotService.PulseConcertLights(player: Player, kind: string)
	local plot = plotByPlayer[player]
	if not plot then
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
		lp.Color = flashColor
		local sl = plot.SpotLights[idx]
		if sl then
			sl.Enabled = true
			sl.Color = flashColor
			sl.Brightness = 6.5
		end
	end
	if plot.StageTrim then
		plot.StageTrim.Color = flashColor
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
