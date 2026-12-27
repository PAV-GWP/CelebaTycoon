--!strict

-- Masterplan PlotTemplate (72×56 studs, Pivot в центре (0, 0, 0), вход +Z к бульвару):
--   Plot_1..3: (-70, 0, -96/0/+96), Yaw +90° (лицом на восток)
--   Plot_4..6: (+70, 0, -96/0/+96), Yaw -90° (лицом на запад)
--   Внутри каждого плота: Stage (28×14, Lv.1..5), MicSound L/R, LightsFX + VFX,
--   здание Studio (14×18, сарай -> стеклянный лофт), Cars (14×20, 1 растущая VIP-тачка),
--   Promo (11×5), FanZone (32×24), CollectPad, Trash_1..3, StageArtists, AudioZone (75×30×59).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath = require(Shared.Math.EconomyMath)

export type PlotHandle = {
	Index: number,
	Model: Model,
	Owner: Player?,
	FloorBase: BasePart?,
	FenceWood: { BasePart },
	FenceBrick: { BasePart },
	CollectPad: BasePart?,
	RegisterLabel: TextLabel?,
	OwnerLabel: TextLabel?,
	TrashParts: { [string]: BasePart },
	TrashGroups: { [string]: { BasePart } },
	StagePart: BasePart?,
	StageTrim: BasePart?,
	StageTierGroups: { { BasePart } },
	MicGroup: { BasePart },
	LightParts: { BasePart },
	SpotLights: { SpotLight },
	StudioShed: { BasePart },
	StudioLoft: { BasePart },
	PromoGroup: { BasePart },
	CarTiers: { { BasePart } },
	ArtistModels: { [string]: Model },
	DemoCrowd: { Model },
	ConfettiEmitters: { ParticleEmitter },
	SmokeEmitters: { ParticleEmitter },
	FireEmitters: { ParticleEmitter },
	EncoreEmitters: { ParticleEmitter },
	SpawnCFrame: CFrame,
}

local PlotService = {}
local plots: { PlotHandle } = {}
local plotByPlayer: { [Player]: PlotHandle } = {}

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	parent: Instance,
	material: Enum.Material?,
	canCollide: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = if canCollide ~= nil then canCollide else true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeBillboard(
	parent: BasePart,
	text: string,
	offset: Vector3,
	color: Color3
): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "InfoGui"
	gui.Size = UDim2.fromOffset(180, 48)
	gui.StudsOffset = offset
	gui.AlwaysOnTop = false
	gui.MaxDistance = 95

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.25
	label.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	label.Parent = gui

	gui.Parent = parent
	return label
end

-- Оригинальные стилизованные фигурки 5 вымышленных артистов
local ARTIST_LOOKS: {
	[string]: {
		Outfit: Color3,
		Accent: Color3,
		Skin: Color3,
		Hair: Color3,
		Prop: "Guitar" | "Mic" | "Shades",
	},
} =
	{
		twelve_twelve = {
			Outfit = Color3.fromRGB(46, 48, 60),
			Accent = Color3.fromRGB(132, 168, 255),
			Skin = Color3.fromRGB(240, 206, 180),
			Hair = Color3.fromRGB(36, 32, 34),
			Prop = "Guitar",
		},
		gloom_lord = {
			Outfit = Color3.fromRGB(30, 26, 40),
			Accent = Color3.fromRGB(172, 92, 255),
			Skin = Color3.fromRGB(232, 204, 184),
			Hair = Color3.fromRGB(20, 18, 26),
			Prop = "Shades",
		},
		crazy_k1d = {
			Outfit = Color3.fromRGB(218, 68, 92),
			Accent = Color3.fromRGB(255, 224, 92),
			Skin = Color3.fromRGB(245, 212, 184),
			Hair = Color3.fromRGB(224, 194, 96),
			Prop = "Mic",
		},
		igor_kryp = {
			Outfit = Color3.fromRGB(236, 238, 246),
			Accent = Color3.fromRGB(92, 214, 255),
			Skin = Color3.fromRGB(236, 198, 168),
			Hair = Color3.fromRGB(76, 54, 38),
			Prop = "Mic",
		},
		bratan = {
			Outfit = Color3.fromRGB(32, 34, 42),
			Accent = Color3.fromRGB(255, 182, 72),
			Skin = Color3.fromRGB(224, 184, 152),
			Hair = Color3.fromRGB(42, 34, 28),
			Prop = "Shades",
		},
	}

local function buildArtistModel(celebId: string, worldCF: CFrame, parent: Instance): Model
	local look = ARTIST_LOOKS[celebId]
		or {
			Outfit = Color3.fromRGB(80, 90, 130),
			Accent = Color3.fromRGB(255, 220, 90),
			Skin = Color3.fromRGB(240, 204, 176),
			Hair = Color3.fromRGB(36, 30, 26),
			Prop = "Mic" :: "Mic",
		}
	local model = Instance.new("Model")
	model.Name = "Artist_" .. celebId
	model:SetAttribute("VisibleOnStage", false)

	local cf = worldCF * CFrame.Angles(0, math.pi, 0) -- лицом к зрителям (+Z локально)
	local torso = makePart(
		"Torso",
		Vector3.new(2.0, 2.3, 1.1),
		cf * CFrame.new(0, 3.2, 0),
		look.Outfit,
		model,
		Enum.Material.Fabric,
		false
	)
	model.PrimaryPart = torso

	makePart(
		"HoodTrim",
		Vector3.new(2.08, 0.35, 1.16),
		cf * CFrame.new(0, 2.25, 0),
		look.Accent,
		model,
		Enum.Material.Neon,
		false
	)
	makePart(
		"LeftLeg",
		Vector3.new(0.85, 2.0, 0.9),
		cf * CFrame.new(-0.5, 1.0, 0),
		Color3.fromRGB(28, 30, 38),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	makePart(
		"RightLeg",
		Vector3.new(0.85, 2.0, 0.9),
		cf * CFrame.new(0.5, 1.0, 0),
		Color3.fromRGB(28, 30, 38),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	makePart(
		"LeftArm",
		Vector3.new(0.65, 1.9, 0.7),
		cf * CFrame.new(-1.35, 3.1, -0.15) * CFrame.Angles(math.rad(-20), 0, math.rad(12)),
		look.Outfit,
		model,
		Enum.Material.Fabric,
		false
	)
	makePart(
		"RightArm",
		Vector3.new(0.65, 1.9, 0.7),
		cf * CFrame.new(1.35, 3.4, -0.35) * CFrame.Angles(math.rad(-55), 0, math.rad(-10)),
		look.Outfit,
		model,
		Enum.Material.Fabric,
		false
	)
	local head = makePart(
		"Head",
		Vector3.new(1.38, 1.38, 1.38),
		cf * CFrame.new(0, 5.05, 0),
		look.Skin,
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	head.Shape = Enum.PartType.Ball
	makePart(
		"Hair",
		Vector3.new(1.48, 0.65, 1.48),
		cf * CFrame.new(0, 5.55, 0.08),
		look.Hair,
		model,
		Enum.Material.SmoothPlastic,
		false
	)

	if look.Prop == "Shades" then
		makePart(
			"Sunglasses",
			Vector3.new(1.18, 0.34, 0.25),
			cf * CFrame.new(0, 5.1, -0.68),
			Color3.fromRGB(16, 16, 22),
			model,
			Enum.Material.Glass,
			false
		)
	elseif look.Prop == "Guitar" then
		makePart(
			"GuitarBody",
			Vector3.new(1.3, 1.9, 0.38),
			cf * CFrame.new(-0.35, 2.8, -0.82) * CFrame.Angles(0, 0, math.rad(-32)),
			look.Accent,
			model,
			Enum.Material.SmoothPlastic,
			false
		)
		makePart(
			"GuitarNeck",
			Vector3.new(0.28, 2.4, 0.22),
			cf * CFrame.new(0.65, 3.6, -0.82) * CFrame.Angles(0, 0, math.rad(-32)),
			Color3.fromRGB(64, 48, 36),
			model,
			Enum.Material.Wood,
			false
		)
	else
		makePart(
			"HandMic",
			Vector3.new(0.28, 0.85, 0.28),
			cf * CFrame.new(1.15, 4.35, -0.85),
			Color3.fromRGB(36, 38, 46),
			model,
			Enum.Material.Metal,
			false
		)
		local cap = makePart(
			"HandMicCap",
			Vector3.new(0.42, 0.42, 0.42),
			cf * CFrame.new(1.15, 4.82, -0.85),
			look.Accent,
			model,
			Enum.Material.Metal,
			false
		)
		cap.Shape = Enum.PartType.Ball
	end

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1
		end
	end
	model.Parent = parent
	return model
end

local function buildDemoFan(cf: CFrame, shirt: Color3, skin: Color3, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "DemoFan"
	local torso = makePart(
		"Torso",
		Vector3.new(1.4, 1.7, 0.8),
		cf * CFrame.new(0, 2.4, 0),
		shirt,
		m,
		Enum.Material.SmoothPlastic,
		false
	)
	m.PrimaryPart = torso
	makePart(
		"Legs",
		Vector3.new(1.2, 1.5, 0.7),
		cf * CFrame.new(0, 0.75, 0),
		Color3.fromRGB(38, 42, 52),
		m,
		Enum.Material.SmoothPlastic,
		false
	)
	local h = makePart(
		"Head",
		Vector3.new(1.0, 1.0, 1.0),
		cf * CFrame.new(0, 3.85, 0),
		skin,
		m,
		Enum.Material.SmoothPlastic,
		false
	)
	h.Shape = Enum.PartType.Ball
	makePart(
		"LArm",
		Vector3.new(0.42, 1.4, 0.42),
		cf * CFrame.new(-0.95, 3.4, 0) * CFrame.Angles(math.rad(-20), 0, math.rad(18)),
		shirt,
		m,
		Enum.Material.SmoothPlastic,
		false
	)
	makePart(
		"RArm",
		Vector3.new(0.42, 1.4, 0.42),
		cf * CFrame.new(0.95, 3.4, 0) * CFrame.Angles(math.rad(-20), 0, math.rad(-18)),
		shirt,
		m,
		Enum.Material.SmoothPlastic,
		false
	)
	m.Parent = parent
	return m
end

local function buildSpeakerTower(cf: CFrame, parent: Instance): { BasePart }
	local list: { BasePart } = {}
	table.insert(
		list,
		makePart(
			"SpeakerSub",
			Vector3.new(4.4, 4.4, 3.8),
			cf * CFrame.new(0, 2.2, 0),
			Color3.fromRGB(28, 28, 34),
			parent,
			Enum.Material.Metal
		)
	)
	table.insert(
		list,
		makePart(
			"SpeakerMid",
			Vector3.new(4.0, 3.8, 3.2),
			cf * CFrame.new(0, 6.4, 0),
			Color3.fromRGB(34, 34, 42),
			parent,
			Enum.Material.Metal
		)
	)
	table.insert(
		list,
		makePart(
			"SpeakerTop",
			Vector3.new(3.8, 3.0, 2.8),
			cf * CFrame.new(0, 9.8, 0),
			Color3.fromRGB(24, 24, 30),
			parent,
			Enum.Material.Metal
		)
	)
	for _, y in { 2.2, 6.4 } do
		local cone = makePart(
			"Cone",
			Vector3.new(0.35, 2.5, 2.5),
			cf * CFrame.new(0, y, 1.9) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(62, 66, 76),
			parent,
			Enum.Material.Fabric,
			false
		)
		cone.Shape = Enum.PartType.Cylinder
		table.insert(list, cone)
	end
	return list
end

-- Здание студии (14×18, локально (-27, 0, +1)): сарай -> стеклянный лофт
local function buildStudioBuildings(plotCF: CFrame, parent: Instance): ({ BasePart }, { BasePart })
	local scf = plotCF * CFrame.new(-27, 0, 1)
	local shed: { BasePart } = {}
	local loft: { BasePart } = {}

	-- Сарай (Lv.1)
	table.insert(
		shed,
		makePart(
			"ShedBody",
			Vector3.new(12, 8.2, 15),
			scf * CFrame.new(0, 4.1, 0),
			Color3.fromRGB(132, 92, 58),
			parent,
			Enum.Material.WoodPlanks
		)
	)
	table.insert(
		shed,
		makePart(
			"ShedRoofL",
			Vector3.new(7.4, 0.8, 16.4),
			scf * CFrame.new(-2.9, 9.3, 0) * CFrame.Angles(0, 0, math.rad(24)),
			Color3.fromRGB(98, 66, 42),
			parent,
			Enum.Material.WoodPlanks
		)
	)
	table.insert(
		shed,
		makePart(
			"ShedRoofR",
			Vector3.new(7.4, 0.8, 16.4),
			scf * CFrame.new(2.9, 9.3, 0) * CFrame.Angles(0, 0, math.rad(-24)),
			Color3.fromRGB(98, 66, 42),
			parent,
			Enum.Material.WoodPlanks
		)
	)
	table.insert(
		shed,
		makePart(
			"ShedDoor",
			Vector3.new(0.4, 6.2, 3.6),
			scf * CFrame.new(6.05, 3.1, 0),
			Color3.fromRGB(78, 52, 34),
			parent,
			Enum.Material.Wood,
			false
		)
	)

	-- Стеклянный лофт (Lv.2+)
	table.insert(
		loft,
		makePart(
			"LoftFloor",
			Vector3.new(14, 0.8, 18),
			scf * CFrame.new(0, 0.4, 0),
			Color3.fromRGB(68, 62, 58),
			parent,
			Enum.Material.Concrete
		)
	)
	table.insert(
		loft,
		makePart(
			"LoftRoof",
			Vector3.new(14.4, 1.2, 18.4),
			scf * CFrame.new(0, 10.2, 0),
			Color3.fromRGB(48, 42, 38),
			parent,
			Enum.Material.Metal
		)
	)
	for _, x in { -6.5, 6.5 } do
		for _, z in { -8.5, 8.5 } do
			table.insert(
				loft,
				makePart(
					"LoftPillar",
					Vector3.new(1.0, 9.8, 1.0),
					scf * CFrame.new(x, 5.2, z),
					Color3.fromRGB(42, 38, 36),
					parent,
					Enum.Material.Metal
				)
			)
		end
	end
	table.insert(
		loft,
		makePart(
			"LoftBack",
			Vector3.new(0.8, 9.6, 17.6),
			scf * CFrame.new(-6.6, 5.2, 0),
			Color3.fromRGB(142, 96, 62),
			parent,
			Enum.Material.WoodPlanks
		)
	)
	local glass = makePart(
		"LoftGlass",
		Vector3.new(0.4, 9.2, 16.4),
		scf * CFrame.new(6.6, 5.0, 0),
		Color3.fromRGB(178, 224, 248),
		parent,
		Enum.Material.Glass,
		false
	)
	glass.Transparency = 0.55
	table.insert(loft, glass)
	-- Стол звукорежиссёра с тёплым экраном внутри лофта
	table.insert(
		loft,
		makePart(
			"LoftDesk",
			Vector3.new(3.6, 2.4, 9.2),
			scf * CFrame.new(-1.8, 1.8, 0),
			Color3.fromRGB(48, 42, 40),
			parent,
			Enum.Material.Wood,
			false
		)
	)
	table.insert(
		loft,
		makePart(
			"LoftGlow",
			Vector3.new(0.35, 1.8, 6.2),
			scf * CFrame.new(-2.8, 3.8, 0),
			Color3.fromRGB(168, 214, 255),
			parent,
			Enum.Material.Neon,
			false
		)
	)

	return shed, loft
end

local function buildCar(
	cf: CFrame,
	bodyColor: Color3,
	length: number,
	name: string,
	parent: Instance
): { BasePart }
	local parts: { BasePart } = {}
	table.insert(
		parts,
		makePart(
			name,
			Vector3.new(6.6, 1.9, length),
			cf * CFrame.new(0, 1.6, 0),
			bodyColor,
			parent,
			Enum.Material.SmoothPlastic,
			false
		)
	)
	table.insert(
		parts,
		makePart(
			name .. "_Cabin",
			Vector3.new(5.8, 1.6, length * 0.52),
			cf * CFrame.new(0, 3.1, -0.4),
			Color3.fromRGB(28, 36, 52),
			parent,
			Enum.Material.Glass,
			false
		)
	)
	table.insert(
		parts,
		makePart(
			name .. "_Underglow",
			Vector3.new(6.0, 0.2, length - 0.8),
			cf * CFrame.new(0, 0.65, 0),
			bodyColor,
			parent,
			Enum.Material.Neon,
			false
		)
	)
	for _, wx in { -3.25, 3.25 } do
		for _, wz in { -length * 0.3, length * 0.3 } do
			local wheel = makePart(
				name .. "_Wheel",
				Vector3.new(0.85, 1.7, 1.7),
				cf * CFrame.new(wx, 1.0, wz) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(24, 24, 28),
				parent,
				Enum.Material.Rubber,
				false
			)
			wheel.Shape = Enum.PartType.Cylinder
			table.insert(parts, wheel)
		end
	end
	for _, hx in { -2.2, 2.2 } do
		table.insert(
			parts,
			makePart(
				name .. "_Light",
				Vector3.new(1.1, 0.45, 0.25),
				cf * CFrame.new(hx, 1.65, length * 0.5 + 0.05),
				Color3.fromRGB(255, 244, 206),
				parent,
				Enum.Material.Neon,
				false
			)
		)
	end
	return parts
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
	pe.LightEmission = 0.65
	pe.Parent = parent
	return pe
end

local function buildFence(plotCF: CFrame, parent: Instance): ({ BasePart }, { BasePart })
	local wood: { BasePart } = {}
	local brick: { BasePart } = {}

	-- Сегменты по периметру 72×56 с проходом 16 studs по центру спереди (+Z = +28)
	local segments = {
		{ Pos = Vector3.new(0, 0, -27.5), Size = Vector3.new(72, 1, 1) }, -- задняя стена
		{ Pos = Vector3.new(-35.5, 0, 0), Size = Vector3.new(1, 1, 56) }, -- левая
		{ Pos = Vector3.new(35.5, 0, 0), Size = Vector3.new(1, 1, 56) }, -- правая
		{ Pos = Vector3.new(-22, 0, 27.5), Size = Vector3.new(28, 1, 1) }, -- передняя левая (оставляет вход -8..+8!)
		{ Pos = Vector3.new(22, 0, 27.5), Size = Vector3.new(28, 1, 1) }, -- передняя правая
	}
	for _, s in segments do
		table.insert(
			wood,
			makePart(
				"WoodFence",
				Vector3.new(s.Size.X, 4.2, s.Size.Z),
				plotCF * CFrame.new(s.Pos + Vector3.new(0, 2.1, 0)),
				Color3.fromRGB(132, 92, 58),
				parent,
				Enum.Material.WoodPlanks
			)
		)
		table.insert(
			brick,
			makePart(
				"BrickBase",
				Vector3.new(s.Size.X, 1.8, s.Size.Z + 0.4),
				plotCF * CFrame.new(s.Pos + Vector3.new(0, 0.9, 0)),
				Color3.fromRGB(146, 88, 66),
				parent,
				Enum.Material.Brick
			)
		)
		table.insert(
			brick,
			makePart(
				"IronTop",
				Vector3.new(s.Size.X, 2.6, 0.3),
				plotCF * CFrame.new(s.Pos + Vector3.new(0, 3.1, 0)),
				Color3.fromRGB(38, 38, 44),
				parent,
				Enum.Material.Metal,
				false
			)
		)
	end
	-- Кирпичные столбы + фонари у входа 16 studs
	for _, sx in { -9, 9 } do
		table.insert(
			brick,
			makePart(
				"GatePillar",
				Vector3.new(2.2, 5.2, 2.2),
				plotCF * CFrame.new(sx, 2.6, 27.5),
				Color3.fromRGB(146, 88, 66),
				parent,
				Enum.Material.Brick
			)
		)
		local g = makePart(
			"GateLamp",
			Vector3.new(1.1, 1.1, 1.1),
			plotCF * CFrame.new(sx, 5.8, 27.5),
			Color3.fromRGB(255, 224, 148),
			parent,
			Enum.Material.Neon,
			false
		)
		g.Shape = Enum.PartType.Ball
		table.insert(brick, g)
	end
	return wood, brick
end

local function buildPlot(index: number, plotCF: CFrame, parent: Folder): PlotHandle
	local model = Instance.new("Model")
	model.Name = "Plot_" .. tostring(index)

	-- PrimaryPart = FloorBase (72×2×56, поверхность ровно на Y = 0!)
	local floorBase = makePart(
		"FloorBase",
		Vector3.new(72, 2, 56),
		plotCF * CFrame.new(0, -1, 0),
		Color3.fromRGB(168, 152, 134),
		model,
		Enum.Material.Cobblestone
	)
	model.PrimaryPart = floorBase

	-- Деревянный и кирпичный заборы (меняются по тиру!)
	local fenceWood, fenceBrick = buildFence(plotCF, model)

	-- Парковочный карман Cars (14×20, локально (+27, 0, +4))
	makePart(
		"CarBay",
		Vector3.new(12.5, 0.08, 19),
		plotCF * CFrame.new(27, 0.04, 4),
		Color3.fromRGB(78, 76, 80),
		model,
		Enum.Material.Asphalt,
		false
	)
	makePart(
		"CarLineL",
		Vector3.new(0.4, 0.1, 19),
		plotCF * CFrame.new(20.9, 0.05, 4),
		Color3.fromRGB(228, 224, 214),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	makePart(
		"CarLineR",
		Vector3.new(0.4, 0.1, 19),
		plotCF * CFrame.new(33.1, 0.05, 4),
		Color3.fromRGB(228, 224, 214),
		model,
		Enum.Material.SmoothPlastic,
		false
	)

	-- === STAGE (28×14, Pos: (0, 0, -17)) — 5 контрастных тиров ===
	local stagePart = makePart(
		"Stage",
		Vector3.new(28, 2.2, 14),
		plotCF * CFrame.new(0, 1.1, -17),
		Color3.fromRGB(118, 86, 56),
		model,
		Enum.Material.WoodPlanks
	)
	local stageTrim = makePart(
		"StageTrim",
		Vector3.new(28.4, 0.35, 14.4),
		plotCF * CFrame.new(0, 2.15, -17),
		Color3.fromRGB(245, 182, 66),
		model,
		Enum.Material.Neon,
		false
	)
	makePart(
		"StageStep",
		Vector3.new(10, 1.1, 2.4),
		plotCF * CFrame.new(0, 0.55, -8.8),
		Color3.fromRGB(72, 68, 72),
		model,
		Enum.Material.Concrete
	)

	local stageTierGroups: { { BasePart } } = { {}, {}, {}, {}, {} }

	-- TIER 2 (Club): LED-задник
	table.insert(
		stageTierGroups[2],
		makePart(
			"BackdropWall",
			Vector3.new(26, 12, 0.8),
			plotCF * CFrame.new(0, 8.2, -23.6),
			Color3.fromRGB(26, 26, 36),
			model,
			Enum.Material.Glass
		)
	)

	-- TIER 3 (Loft/Festival): алюминиевая ферма + чёрная крыша (30×16)
	for _, x in { -14.2, 14.2 } do
		for _, z in { -23.6, -10.2 } do
			table.insert(
				stageTierGroups[3],
				makePart(
					"TrussPost",
					Vector3.new(1.0, 14.2, 1.0),
					plotCF * CFrame.new(x, 9.2, z),
					Color3.fromRGB(168, 174, 184),
					model,
					Enum.Material.Metal
				)
			)
		end
	end
	table.insert(
		stageTierGroups[3],
		makePart(
			"TrussRoof",
			Vector3.new(30, 1.0, 15.6),
			plotCF * CFrame.new(0, 16.5, -16.9),
			Color3.fromRGB(34, 34, 40),
			model,
			Enum.Material.Fabric
		)
	)

	-- TIER 4 (Arena): боковые золотые башни + тёплая LED-панель
	table.insert(
		stageTierGroups[4],
		makePart(
			"ArenaLed",
			Vector3.new(23, 9.5, 0.5),
			plotCF * CFrame.new(0, 8.0, -23.0),
			Color3.fromRGB(255, 206, 118),
			model,
			Enum.Material.Neon,
			false
		)
	)
	for _, side in { -1, 1 } do
		table.insert(
			stageTierGroups[4],
			makePart(
				"GoldTower",
				Vector3.new(1.2, 16.5, 1.2),
				plotCF * CFrame.new(side * 15.8, 9.2, -21),
				Color3.fromRGB(245, 186, 66),
				model,
				Enum.Material.Neon,
				false
			)
		)
	end

	-- TIER 5 (Mega Star Dome): парящее золотое кольцо над сценой
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		table.insert(
			stageTierGroups[5],
			makePart(
				"HaloSeg_" .. i,
				Vector3.new(5.8, 0.85, 1.0),
				plotCF
					* CFrame.new(math.cos(a) * 11, 21.8, -17 + math.sin(a) * 5.2)
					* CFrame.Angles(0, -a + math.pi * 0.5, 0),
				Color3.fromRGB(255, 214, 92),
				model,
				Enum.Material.Neon,
				false
			)
		)
	end

	-- Башни звука L/R (MicSound, ±17, 0, -18)
	local micGroup: { BasePart } = {}
	for _, p in buildSpeakerTower(plotCF * CFrame.new(-17, 0, -18), model) do
		table.insert(micGroup, p)
	end
	for _, p in buildSpeakerTower(plotCF * CFrame.new(17, 0, -18), model) do
		table.insert(micGroup, p)
	end

	-- Здание Studio (14×18, локально (-27, 0, +1))
	local studioShed, studioLoft = buildStudioBuildings(plotCF, model)

	-- Promo стенд (11×5, локально (+26, 0, +21))
	local promoGroup: { BasePart } = {
		makePart(
			"PromoStand",
			Vector3.new(1.0, 2.0, 1.0),
			plotCF * CFrame.new(26, 1.0, 21),
			Color3.fromRGB(48, 46, 52),
			model,
			Enum.Material.Metal
		),
		makePart(
			"PromoBoard",
			Vector3.new(5.2, 7.6, 0.65),
			plotCF * CFrame.new(26, 5.2, 21),
			Color3.fromRGB(255, 214, 128),
			model,
			Enum.Material.Neon,
			false
		),
		makePart(
			"PromoFrame",
			Vector3.new(6.0, 8.4, 0.45),
			plotCF * CFrame.new(26, 5.2, 20.8),
			Color3.fromRGB(58, 44, 34),
			model,
			Enum.Material.Metal,
			false
		),
	}

	-- Cars (1 слот 14×20 -> 3 тира визуала VIP-тачки)
	local carTiers: { { BasePart } } = {
		buildCar(plotCF * CFrame.new(27, 0, 4), Color3.fromRGB(196, 68, 72), 11.4, "Car_T1", model),
		buildCar(
			plotCF * CFrame.new(27, 0, 4),
			Color3.fromRGB(68, 128, 214),
			12.8,
			"Car_T2",
			model
		),
		buildCar(plotCF * CFrame.new(27, 0, 4), Color3.fromRGB(28, 28, 34), 14.8, "Car_T3", model),
	}

	-- Ограждение фан-зоны перед сценой
	makePart(
		"FanBarrier",
		Vector3.new(26, 2.4, 0.5),
		plotCF * CFrame.new(0, 1.2, -5.8),
		Color3.fromRGB(78, 82, 92),
		model,
		Enum.Material.Metal,
		false
	)

	-- === Concert VFX anchors (4 передних эмиттера на кромке сцены) ===
	local confettiEmitters: { ParticleEmitter } = {}
	local smokeEmitters: { ParticleEmitter } = {}
	local fireEmitters: { ParticleEmitter } = {}
	local encoreEmitters: { ParticleEmitter } = {}

	local vfxTop = makePart(
		"VfxTop",
		Vector3.new(22, 0.5, 2),
		plotCF * CFrame.new(0, 15.8, -15),
		Color3.new(1, 1, 1),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	vfxTop.Transparency = 1
	vfxTop.CanQuery = false
	table.insert(
		confettiEmitters,
		makeEmitter(
			vfxTop,
			ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#FF4D8D")),
				ColorSequenceKeypoint.new(0.5, Color3.fromHex("#F5A623")),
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

	for _, sx in { -10.5, -5.2, 5.2, 10.5 } do
		local jet = makePart(
			"VfxJet",
			Vector3.new(1, 0.5, 1),
			plotCF * CFrame.new(sx, 2.4, -10.8),
			Color3.new(1, 1, 1),
			model,
			Enum.Material.SmoothPlastic,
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
			NumberSequence.new(1.4, 0.2),
			NumberRange.new(14, 22),
			NumberRange.new(0.4, 0.8),
			Vector2.new(8, 8)
		)
		fr.Acceleration = Vector3.new(0, 8, 0)
		fr.LightEmission = 1
		table.insert(fireEmitters, fr)
	end

	-- SpotLights на ферме
	local lightParts: { BasePart } = {}
	local spotLights: { SpotLight } = {}
	for i, x in { -10.5, 0, 10.5 } do
		local lp = makePart(
			"Light_" .. i,
			Vector3.new(1.3, 1.3, 1.3),
			plotCF * CFrame.new(x, 15.2, -21.8),
			Color3.fromRGB(255, 214, 118),
			model,
			Enum.Material.Neon,
			false
		)
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Angle = 55
		sl.Brightness = 3.2
		sl.Range = 42
		sl.Enabled = false
		sl.Color = Color3.fromRGB(255, 214, 118)
		sl.Parent = lp
		table.insert(lightParts, lp)
		table.insert(spotLights, sl)
	end

	-- CollectPad (у самого входа 16 studs)
	local collectPad = makePart(
		"CollectPad",
		Vector3.new(6.8, 0.4, 6.8),
		plotCF * CFrame.new(-12, 0.22, 22),
		Color3.fromRGB(48, 168, 98),
		model,
		Enum.Material.SmoothPlastic
	)
	makePart(
		"CollectPadRim",
		Vector3.new(7.3, 0.22, 7.3),
		plotCF * CFrame.new(-12, 0.12, 22),
		Color3.fromRGB(92, 238, 152),
		model,
		Enum.Material.Neon,
		false
	)
	local registerLabel =
		makeBillboard(collectPad, "$0", Vector3.new(0, 4.0, 0), Color3.fromRGB(128, 255, 172))

	-- OwnerSign
	local signPart = makePart(
		"OwnerSign",
		Vector3.new(8.2, 3.2, 0.65),
		plotCF * CFrame.new(13, 3.2, 26.2),
		Color3.fromRGB(36, 38, 52),
		model,
		Enum.Material.Metal
	)
	local ownerLabel = makeBillboard(
		signPart,
		"Свободный плот",
		Vector3.new(0, 3.0, 0),
		Color3.new(1, 1, 1)
	)

	-- Trash_1..3 (в начале двора перед FanZone)
	local trashParts: { [string]: BasePart } = {}
	local trashGroups: { [string]: { BasePart } } = {}
	for i, trashId in EconomyConfig.TrashIds do
		local tcf = plotCF * CFrame.new((i - 2) * 7.5, 0.0, 17.5)
		local main = makePart(
			trashId,
			Vector3.new(2.6, 1.5, 2.6),
			tcf * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, math.rad(i * 22), 0),
			Color3.fromRGB(218, 178, 86),
			model,
			Enum.Material.Cardboard
		)
		local scrap = makePart(
			trashId .. "_Scrap",
			Vector3.new(1.4, 0.85, 1.4),
			tcf * CFrame.new(1.0, 0.42, 0.6) * CFrame.Angles(0, math.rad(-18), 0),
			Color3.fromRGB(234, 228, 212),
			model,
			Enum.Material.SmoothPlastic,
			false
		)
		trashParts[trashId] = main
		trashGroups[trashId] = { main, scrap }
	end

	-- 5 оригинальных фигурок артистов на ArtistAnchor (0, 2.2, -16.5)
	local artistsFolder = Instance.new("Folder")
	artistsFolder.Name = "StageArtists"
	artistsFolder.Parent = model
	local artistModels: { [string]: Model } = {}
	for celebId in ARTIST_LOOKS do
		artistModels[celebId] =
			buildArtistModel(celebId, plotCF * CFrame.new(0, 2.2, -16.5), artistsFolder)
	end

	-- Демо-зрители (видны только пока плот свободен в качестве превью сцены Lv.3 / Lv.5!)
	local demoCrowd: { Model } = {}
	local fanShirts = {
		Color3.fromRGB(68, 118, 212),
		Color3.fromRGB(202, 82, 104),
		Color3.fromRGB(62, 162, 128),
		Color3.fromRGB(214, 158, 62),
		Color3.fromRGB(138, 92, 204),
	}
	local fanSkins = {
		Color3.fromRGB(245, 208, 178),
		Color3.fromRGB(214, 172, 138),
		Color3.fromRGB(168, 122, 92),
	}
	for fi = 1, 10 do
		local col = (fi - 1) % 5
		local row = math.floor((fi - 1) / 5)
		local fanCF = plotCF
			* CFrame.new((col - 2) * 5.0, 0, 1.5 + row * 5.4)
			* CFrame.Angles(0, math.pi, 0)
		local f = buildDemoFan(
			fanCF,
			fanShirts[(fi % #fanShirts) + 1],
			fanSkins[(fi % #fanSkins) + 1],
			model
		)
		table.insert(demoCrowd, f)
	end

	-- AudioZone (75×30×59 — exact Masterplan AudioBounds!)
	local zone = makePart(
		"AudioZone",
		Vector3.new(75, 30, 59),
		plotCF * CFrame.new(0, 14, 0),
		Color3.new(1, 1, 1),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	zone.Transparency = 1
	zone.CanQuery = false

	model.Parent = parent

	return {
		Index = index,
		Model = model,
		Owner = nil,
		FloorBase = floorBase,
		FenceWood = fenceWood,
		FenceBrick = fenceBrick,
		CollectPad = collectPad,
		RegisterLabel = registerLabel,
		OwnerLabel = ownerLabel,
		TrashParts = trashParts,
		TrashGroups = trashGroups,
		StagePart = stagePart,
		StageTrim = stageTrim,
		StageTierGroups = stageTierGroups,
		MicGroup = micGroup,
		LightParts = lightParts,
		SpotLights = spotLights,
		StudioShed = studioShed,
		StudioLoft = studioLoft,
		PromoGroup = promoGroup,
		CarTiers = carTiers,
		ArtistModels = artistModels,
		DemoCrowd = demoCrowd,
		ConfettiEmitters = confettiEmitters,
		SmokeEmitters = smokeEmitters,
		FireEmitters = fireEmitters,
		EncoreEmitters = encoreEmitters,
		SpawnCFrame = plotCF * CFrame.new(0, 4.5, 22),
	}
end

local function applyVisualLevels(
	plot: PlotHandle,
	stageLvl: number,
	micLvl: number,
	lightsLvl: number,
	promoLvl: number,
	carsLvl: number,
	accentColor: Color3,
	showDemoCrowd: boolean
)
	local upgraded = stageLvl >= 2
	if plot.FloorBase then
		plot.FloorBase.Material = if upgraded
			then Enum.Material.Cobblestone
			else Enum.Material.Ground
		plot.FloorBase.Color = if upgraded
			then Color3.fromRGB(168, 152, 134)
			else Color3.fromRGB(142, 122, 92)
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
		p.Transparency = if upgraded then 1 else 0
		p.CanCollide = not upgraded
	end
	for _, p in plot.StudioLoft do
		if p.Name == "LoftGlass" then
			p.Transparency = if upgraded then 0.55 else 1
		else
			p.Transparency = if upgraded then 0 else 1
		end
		p.CanCollide = upgraded
			and p.Name ~= "LoftGlass"
			and p.Name ~= "LoftDesk"
			and p.Name ~= "LoftGlow"
	end

	if plot.StagePart then
		plot.StagePart.Color = if upgraded
			then Color3.fromRGB(36, 36, 44)
			else Color3.fromRGB(122, 88, 56)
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
	for _, p in plot.PromoGroup do
		p.Transparency = if promoLvl >= 1 then 0 else 1
	end
	local carTierShow = if carsLvl >= 3
		then 3
		elseif carsLvl >= 2 then 2
		elseif carsLvl >= 1 then 1
		else 0
	for t = 1, 3 do
		for _, p in plot.CarTiers[t] do
			p.Transparency = if t == carTierShow then 0 else 1
		end
	end
	for _, fan in plot.DemoCrowd do
		for _, d in fan:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = if showDemoCrowd then 0 else 1
			end
		end
	end
end

local function applyDemoShowcase(plot: PlotHandle)
	-- Витрина эволюции прямо как на рендере:
	-- Plot_1/4 = Lv.1 (старт), Plot_2/5 = Lv.3 (лофт), Plot_3/6 = Lv.5 (арена!)
	local tier = if plot.Index == 1 or plot.Index == 4
		then 1
		elseif plot.Index == 2 or plot.Index == 5 then 3
		else 5
	if tier == 1 then
		applyVisualLevels(plot, 1, 0, 0, 0, 0, Color3.fromRGB(245, 182, 66), false)
		if plot.OwnerLabel then
			plot.OwnerLabel.Text = "Свободный (Lv.1)"
		end
	elseif tier == 3 then
		applyVisualLevels(plot, 3, 2, 1, 0, 0, Color3.fromRGB(255, 204, 112), true)
		if plot.OwnerLabel then
			plot.OwnerLabel.Text = "Превью: Lv.3 Лофт"
		end
	else
		applyVisualLevels(plot, 5, 3, 3, 2, 3, Color3.fromRGB(255, 214, 92), true)
		if plot.OwnerLabel then
			plot.OwnerLabel.Text = "Превью: Lv.5 Арена"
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

	-- Exact Masterplan coordinates (X: ±70, Z: -96/0/+96, Yaw: ±90° facing central boulevard!)
	local layout = {
		{ X = -70, Z = -96, Yaw = 90 }, -- Plot_1 (East)
		{ X = -70, Z = 0, Yaw = 90 }, -- Plot_2 (East)
		{ X = -70, Z = 96, Yaw = 90 }, -- Plot_3 (East)
		{ X = 70, Z = -96, Yaw = -90 }, -- Plot_4 (West)
		{ X = 70, Z = 0, Yaw = -90 }, -- Plot_5 (West)
		{ X = 70, Z = 96, Yaw = -90 }, -- Plot_6 (West)
	}
	for i = 1, math.min(EconomyConfig.PlotCount, #layout) do
		local slot = layout[i]
		local plotCF = CFrame.new(slot.X, 0, slot.Z) * CFrame.Angles(0, math.rad(slot.Yaw), 0)
		local p = buildPlot(i, plotCF, plotsFolder)
		applyDemoShowcase(p)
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
	if plot.RegisterLabel then
		plot.RegisterLabel.Text = "$0"
	end
	for _, grp in plot.TrashGroups do
		for i, p in grp do
			p.Transparency = 0
			p.CanCollide = i == 1
		end
	end
	for _, m in plot.ArtistModels do
		m:SetAttribute("VisibleOnStage", false)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = 1
			end
		end
	end
	applyDemoShowcase(plot)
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
	end

	local preset = CustomizationConfig.ColorPresets[profile.Customization.ColorPreset]
		or CustomizationConfig.ColorPresets[CustomizationConfig.DefaultColorPreset]
	local accentColor = Color3.fromRGB(preset.Color[1], preset.Color[2], preset.Color[3])

	applyVisualLevels(
		plot,
		profile.Upgrades.Stage or 1,
		profile.Upgrades.MicSound or 0,
		profile.Upgrades.LightsFX or 0,
		profile.Upgrades.Promo or 0,
		profile.Upgrades.Cars or 0,
		accentColor,
		false
	)

	for celebId, m in plot.ArtistModels do
		local show = profile.ActiveStageCeleb == celebId
		m:SetAttribute("VisibleOnStage", show)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = if show then 0 else 1
			end
		end
	end

	if plot.RegisterLabel then
		plot.RegisterLabel.Text = "$" .. EconomyMath.formatNumber(math.floor(profile.RegisterCash))
	end
end

function PlotService.SetConcertActive(player: Player, active: boolean)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plot.Model:SetAttribute("ConcertActive", active)
	for _, sl in plot.SpotLights do
		sl.Brightness = if active then 5.5 else 3.2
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
	local flashColor = Color3.fromRGB(255, 224, 96)
	if kind == "SMOKE" then
		flashColor = Color3.fromRGB(160, 220, 255)
		for _, em in plot.SmokeEmitters do
			em:Emit(24)
		end
	elseif kind == "FIRE" then
		flashColor = Color3.fromRGB(255, 92, 48)
		for _, em in plot.FireEmitters do
			em:Emit(28)
		end
	elseif kind == "ENCORE" then
		flashColor = Color3.fromRGB(255, 102, 220)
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
			sl.Brightness = 7.0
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
