--!strict

-- 6-плотовый менеджер с 5 контрастными тирами сцены, тур-автобусом и концертными VFX.
-- Все координаты внутри плота считаются через локальный CFrame (plotCF),
-- поэтому оба ряда плотов (z = -56 и z = +56) идеально смотрят на центральный бульвар.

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
	CollectPad: BasePart?,
	RegisterLabel: TextLabel?,
	OwnerLabel: TextLabel?,
	TrashParts: { [string]: BasePart },
	TrashGroups: { [string]: { BasePart } },
	StagePart: BasePart?,
	StageTrim: BasePart?,
	StageTierGroups: { { BasePart } }, -- [2]..[5] progressive stage visuals
	MicGroup: { BasePart },
	LightParts: { BasePart },
	SpotLights: { SpotLight },
	PromoGroup: { BasePart },
	TourBusGroup: { BasePart },
	CarGroups: { { BasePart } },
	ArtistModels: { [string]: Model },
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
	gui.MaxDistance = 85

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

local function buildSpeakerStack(cf: CFrame, parent: Instance): { BasePart }
	local list: { BasePart } = {}
	table.insert(
		list,
		makePart(
			"SpeakerSub",
			Vector3.new(4.2, 4.0, 3.4),
			cf * CFrame.new(0, 2.0, 0),
			Color3.fromRGB(26, 28, 36),
			parent,
			Enum.Material.Metal
		)
	)
	table.insert(
		list,
		makePart(
			"SpeakerTop",
			Vector3.new(3.8, 3.4, 2.8),
			cf * CFrame.new(0, 5.7, 0),
			Color3.fromRGB(32, 34, 44),
			parent,
			Enum.Material.Metal
		)
	)
	for _, y in { 2.0, 5.7 } do
		local cone = makePart(
			"Cone",
			Vector3.new(0.35, 2.3, 2.3),
			cf * CFrame.new(0, y, 1.72) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(58, 62, 74),
			parent,
			Enum.Material.Fabric,
			false
		)
		cone.Shape = Enum.PartType.Cylinder
		table.insert(list, cone)
	end
	return list
end

local function buildCar(cf: CFrame, bodyColor: Color3, name: string, parent: Instance): { BasePart }
	local parts: { BasePart } = {}
	table.insert(
		parts,
		makePart(
			name,
			Vector3.new(6.2, 1.7, 11.4),
			cf * CFrame.new(0, 1.55, 0),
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
			Vector3.new(5.4, 1.45, 5.8),
			cf * CFrame.new(0, 2.95, -0.4),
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
			Vector3.new(5.6, 0.18, 10.6),
			cf * CFrame.new(0, 0.7, 0),
			bodyColor,
			parent,
			Enum.Material.Neon,
			false
		)
	)
	for _, wx in { -3.05, 3.05 } do
		for _, wz in { -3.4, 3.4 } do
			local wheel = makePart(
				name .. "_Wheel",
				Vector3.new(0.8, 1.65, 1.65),
				cf * CFrame.new(wx, 1.05, wz) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(24, 24, 28),
				parent,
				Enum.Material.Rubber,
				false
			)
			wheel.Shape = Enum.PartType.Cylinder
			table.insert(parts, wheel)
		end
	end
	for _, hx in { -2.0, 2.0 } do
		table.insert(
			parts,
			makePart(
				name .. "_Light",
				Vector3.new(1.1, 0.42, 0.25),
				cf * CFrame.new(hx, 1.6, 5.75),
				Color3.fromRGB(255, 248, 214),
				parent,
				Enum.Material.Neon,
				false
			)
		)
	end
	for _, p in parts do
		p.Transparency = 1
	end
	return parts
end

-- Стилизованный тур-автобус фанатов (вдохновлено успехом механики автобуса у конкурентов)
local function buildTourBus(cf: CFrame, parent: Instance): { BasePart }
	local parts: { BasePart } = {}
	table.insert(
		parts,
		makePart(
			"TourBusBody",
			Vector3.new(7.4, 6.2, 16.0),
			cf * CFrame.new(0, 3.9, 0),
			Color3.fromRGB(244, 246, 252),
			parent,
			Enum.Material.SmoothPlastic,
			false
		)
	)
	table.insert(
		parts,
		makePart(
			"TourBusStripe",
			Vector3.new(7.55, 1.2, 16.1),
			cf * CFrame.new(0, 2.7, 0),
			Color3.fromRGB(37, 104, 232),
			parent,
			Enum.Material.Neon,
			false
		)
	)
	table.insert(
		parts,
		makePart(
			"TourBusWindows",
			Vector3.new(7.52, 2.0, 13.6),
			cf * CFrame.new(0, 5.1, 0),
			Color3.fromRGB(26, 36, 54),
			parent,
			Enum.Material.Glass,
			false
		)
	)
	for _, wx in { -3.55, 3.55 } do
		for _, wz in { -4.8, 4.8 } do
			local w = makePart(
				"BusWheel",
				Vector3.new(0.9, 2.1, 2.1),
				cf * CFrame.new(wx, 1.1, wz) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(22, 22, 26),
				parent,
				Enum.Material.Rubber,
				false
			)
			w.Shape = Enum.PartType.Cylinder
			table.insert(parts, w)
		end
	end
	for _, p in parts do
		p.Transparency = 1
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

local function buildPlot(index: number, plotCF: CFrame, parent: Folder): PlotHandle
	local model = Instance.new("Model")
	model.Name = "Plot_" .. tostring(index)

	local base = makePart(
		"Base",
		Vector3.new(58, 1, 58),
		plotCF * CFrame.new(0, 0.5, 0),
		Color3.fromRGB(54, 58, 70),
		model,
		Enum.Material.Concrete
	)
	model.PrimaryPart = base

	makePart(
		"Walkway",
		Vector3.new(14, 1.06, 30),
		plotCF * CFrame.new(0, 0.53, 14),
		Color3.fromRGB(76, 80, 96),
		model,
		Enum.Material.Pavement,
		false
	)
	for _, sx in { -28.6, 28.6 } do
		makePart(
			"CurbSide",
			Vector3.new(0.8, 1.35, 58),
			plotCF * CFrame.new(sx, 0.68, 0),
			Color3.fromRGB(142, 146, 158),
			model,
			Enum.Material.Concrete
		)
	end

	-- === TIER 1 (always visible): compact street stage ===
	local stagePart = makePart(
		"Stage",
		Vector3.new(26, 2.2, 14),
		plotCF * CFrame.new(0, 2.1, -16),
		Color3.fromRGB(46, 50, 66),
		model,
		Enum.Material.WoodPlanks
	)
	local stageTrim = makePart(
		"StageTrim",
		Vector3.new(26.4, 0.35, 14.4),
		plotCF * CFrame.new(0, 3.15, -16),
		Color3.fromRGB(155, 89, 255),
		model,
		Enum.Material.Neon,
		false
	)
	makePart(
		"StageStep",
		Vector3.new(10, 1.1, 2.4),
		plotCF * CFrame.new(0, 1.55, -7.8),
		Color3.fromRGB(58, 62, 78),
		model,
		Enum.Material.Concrete
	)

	-- Progressive Stage Tiers [2..5]
	local stageTierGroups: { { BasePart } } = { {}, {}, {}, {}, {} }

	-- TIER 2 (Club): LED backdrop + dual speaker stacks
	table.insert(
		stageTierGroups[2],
		makePart(
			"BackdropWall",
			Vector3.new(24, 11.5, 0.8),
			plotCF * CFrame.new(0, 8.8, -22.5),
			Color3.fromRGB(22, 24, 38),
			model,
			Enum.Material.Glass
		)
	)
	for _, p in buildSpeakerStack(plotCF * CFrame.new(-15.5, 1.0, -16), model) do
		table.insert(stageTierGroups[2], p)
	end
	for _, p in buildSpeakerStack(plotCF * CFrame.new(15.5, 1.0, -16), model) do
		table.insert(stageTierGroups[2], p)
	end

	-- TIER 3 (Festival): Full aluminum truss archway
	for _, x in { -12.6, 12.6 } do
		table.insert(
			stageTierGroups[3],
			makePart(
				"TrussPost",
				Vector3.new(1.1, 13.5, 1.1),
				plotCF * CFrame.new(x, 9.6, -22.5),
				Color3.fromRGB(168, 174, 186),
				model,
				Enum.Material.Metal
			)
		)
	end
	table.insert(
		stageTierGroups[3],
		makePart(
			"TrussBeam",
			Vector3.new(26.8, 1.0, 1.1),
			plotCF * CFrame.new(0, 16.2, -22.5),
			Color3.fromRGB(168, 174, 186),
			model,
			Enum.Material.Metal
		)
	)

	-- TIER 4 (Arena): Angled side LED wing screens + gold corner pillars
	for _, side in { -1, 1 } do
		table.insert(
			stageTierGroups[4],
			makePart(
				"ArenaWing",
				Vector3.new(6.8, 9.2, 0.7),
				plotCF
					* CFrame.new(side * 16.2, 8.2, -20.5)
					* CFrame.Angles(0, side * math.rad(-26), 0),
				Color3.fromRGB(28, 36, 62),
				model,
				Enum.Material.Glass,
				false
			)
		)
		table.insert(
			stageTierGroups[4],
			makePart(
				"GoldTower",
				Vector3.new(1.2, 16.5, 1.2),
				plotCF * CFrame.new(side * 19.6, 9.2, -18.5),
				Color3.fromRGB(245, 182, 66),
				model,
				Enum.Material.Neon,
				false
			)
		)
	end

	-- TIER 5 (Mega Star Dome): Floating glowing halo ring overhead
	local haloParts = {}
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local hp = makePart(
			"HaloSeg_" .. i,
			Vector3.new(5.6, 0.9, 1.1),
			plotCF
				* CFrame.new(math.cos(a) * 10.5, 22.5, -16 + math.sin(a) * 5.2)
				* CFrame.Angles(0, -a + math.pi * 0.5, 0),
			Color3.fromRGB(255, 212, 88),
			model,
			Enum.Material.Neon,
			false
		)
		table.insert(haloParts, hp)
	end
	for _, hp in haloParts do
		table.insert(stageTierGroups[5], hp)
	end

	for tier = 2, 5 do
		for _, p in stageTierGroups[tier] do
			p.Transparency = 1
		end
	end

	-- === Concert VFX anchors (confetti / smoke / fire / encore) ===
	local confettiEmitters: { ParticleEmitter } = {}
	local smokeEmitters: { ParticleEmitter } = {}
	local fireEmitters: { ParticleEmitter } = {}
	local encoreEmitters: { ParticleEmitter } = {}

	local vfxTop = makePart(
		"VfxTop",
		Vector3.new(20, 0.5, 2),
		plotCF * CFrame.new(0, 16.5, -14),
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

	for _, sx in { -9.5, 9.5 } do
		local jet = makePart(
			"VfxJet",
			Vector3.new(1, 0.5, 1),
			plotCF * CFrame.new(sx, 3.4, -11.5),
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
			NumberRange.new(16, 26),
			NumberRange.new(0.4, 0.8),
			Vector2.new(8, 8)
		)
		fr.Acceleration = Vector3.new(0, 8, 0)
		fr.LightEmission = 1
		table.insert(fireEmitters, fr)
	end

	-- Mic stand (MicSound)
	local micGroup: { BasePart } = {}
	table.insert(
		micGroup,
		makePart(
			"MicSound",
			Vector3.new(1.4, 0.25, 1.4),
			plotCF * CFrame.new(0, 3.35, -11.5),
			Color3.fromRGB(48, 50, 58),
			model,
			Enum.Material.Metal,
			false
		)
	)
	table.insert(
		micGroup,
		makePart(
			"MicPole",
			Vector3.new(0.22, 4.4, 0.22),
			plotCF * CFrame.new(0, 5.55, -11.5),
			Color3.fromRGB(196, 200, 212),
			model,
			Enum.Material.Metal,
			false
		)
	)
	local micHead = makePart(
		"MicHead",
		Vector3.new(0.55, 0.55, 0.55),
		plotCF * CFrame.new(0, 7.85, -11.5),
		Color3.fromRGB(38, 42, 52),
		model,
		Enum.Material.Metal,
		false
	)
	micHead.Shape = Enum.PartType.Ball
	table.insert(micGroup, micHead)
	for _, p in micGroup do
		p.Transparency = 1
	end

	-- LightsFX Spotlights
	local lightParts: { BasePart } = {}
	local spotLights: { SpotLight } = {}
	for i, x in { -10.5, 0, 10.5 } do
		local lp = makePart(
			"Light_" .. i,
			Vector3.new(1.3, 1.3, 1.3),
			plotCF * CFrame.new(x, 15.1, -21.2),
			Color3.fromRGB(155, 89, 255),
			model,
			Enum.Material.Neon,
			false
		)
		lp.Transparency = 1
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Angle = 55
		sl.Brightness = 3.2
		sl.Range = 38
		sl.Enabled = false
		sl.Color = Color3.fromRGB(155, 89, 255)
		sl.Parent = lp
		table.insert(lightParts, lp)
		table.insert(spotLights, sl)
	end

	-- Promo Billboard + Tour Bus
	local promoGroup: { BasePart } = {}
	table.insert(
		promoGroup,
		makePart(
			"PromoPole",
			Vector3.new(0.8, 6.0, 0.8),
			plotCF * CFrame.new(-21, 3.8, -8),
			Color3.fromRGB(58, 62, 74),
			model,
			Enum.Material.Metal,
			false
		)
	)
	table.insert(
		promoGroup,
		makePart(
			"Promo",
			Vector3.new(11, 5.8, 0.7),
			plotCF * CFrame.new(-21, 8.2, -8) * CFrame.Angles(0, math.rad(28), 0),
			Color3.fromRGB(255, 196, 61),
			model,
			Enum.Material.Neon,
			false
		)
	)
	for _, p in promoGroup do
		p.Transparency = 1
	end
	local tourBusGroup = buildTourBus(plotCF * CFrame.new(-21, 0.5, 14), model)

	-- 3 Sport Cars
	local carColors = {
		Color3.fromRGB(235, 76, 92),
		Color3.fromRGB(78, 168, 255),
		Color3.fromRGB(255, 196, 64),
	}
	local carGroups: { { BasePart } } = {}
	for i = 1, 3 do
		table.insert(
			carGroups,
			buildCar(
				plotCF * CFrame.new(21, 0.5, -10 + (i - 1) * 14),
				carColors[i],
				"Car_" .. i,
				model
			)
		)
	end

	-- CollectPad (emerald pad + thin neon rim)
	local collectPad = makePart(
		"CollectPad",
		Vector3.new(7.5, 0.45, 7.5),
		plotCF * CFrame.new(-15, 1.22, 16),
		Color3.fromRGB(54, 178, 102),
		model,
		Enum.Material.SmoothPlastic
	)
	makePart(
		"CollectPadRim",
		Vector3.new(8.0, 0.25, 8.0),
		plotCF * CFrame.new(-15, 1.12, 16),
		Color3.fromRGB(92, 238, 152),
		model,
		Enum.Material.Neon,
		false
	)
	local registerLabel =
		makeBillboard(collectPad, "$0", Vector3.new(0, 4.2, 0), Color3.fromRGB(128, 255, 172))

	-- OwnerSign
	local signPart = makePart(
		"OwnerSign",
		Vector3.new(8.5, 3.6, 0.7),
		plotCF * CFrame.new(14, 3.2, 24),
		Color3.fromRGB(36, 38, 52),
		model,
		Enum.Material.Metal
	)
	local ownerLabel = makeBillboard(
		signPart,
		"Свободный плот",
		Vector3.new(0, 3.2, 0),
		Color3.new(1, 1, 1)
	)

	-- 3 onboarding trash piles
	local trashParts: { [string]: BasePart } = {}
	local trashGroups: { [string]: { BasePart } } = {}
	for i, trashId in EconomyConfig.TrashIds do
		local tcf = plotCF * CFrame.new((i - 2) * 8.5, 1.0, 6)
		local main = makePart(
			trashId,
			Vector3.new(2.8, 1.6, 2.8),
			tcf * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, math.rad(i * 22), 0),
			Color3.fromRGB(224, 186, 86),
			model,
			Enum.Material.Cardboard
		)
		local scrap = makePart(
			trashId .. "_Scrap",
			Vector3.new(1.5, 0.9, 1.5),
			tcf * CFrame.new(1.1, 0.45, 0.7) * CFrame.Angles(0, math.rad(-18), 0),
			Color3.fromRGB(238, 232, 214),
			model,
			Enum.Material.SmoothPlastic,
			false
		)
		trashParts[trashId] = main
		trashGroups[trashId] = { main, scrap }
	end

	-- 5 original artist figures on stage
	local artistsFolder = Instance.new("Folder")
	artistsFolder.Name = "StageArtists"
	artistsFolder.Parent = model
	local artistModels: { [string]: Model } = {}
	for celebId in ARTIST_LOOKS do
		artistModels[celebId] =
			buildArtistModel(celebId, plotCF * CFrame.new(0, 3.2, -16), artistsFolder)
	end

	-- AudioZone
	local zone = makePart(
		"AudioZone",
		Vector3.new(58, 22, 58),
		plotCF * CFrame.new(0, 11, 0),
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
		PromoGroup = promoGroup,
		TourBusGroup = tourBusGroup,
		CarGroups = carGroups,
		ArtistModels = artistModels,
		ConfettiEmitters = confettiEmitters,
		SmokeEmitters = smokeEmitters,
		FireEmitters = fireEmitters,
		EncoreEmitters = encoreEmitters,
		SpawnCFrame = plotCF * CFrame.new(0, 5, 21) * CFrame.Angles(0, 0, 0),
	}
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

	for i = 1, EconomyConfig.PlotCount do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		local x = (col - 1) * 76
		local z = if row == 0 then -56 else 56
		local rotY = if row == 0 then 0 else math.pi
		local plotCF = CFrame.new(x, 0, z) * CFrame.Angles(0, rotY, 0)
		table.insert(plots, buildPlot(i, plotCF, plotsFolder))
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
	if plot.OwnerLabel then
		plot.OwnerLabel.Text = "Свободный плот"
	end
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
end

function PlotService.ApplyProfileVisuals(player: Player, profile: any)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end

	-- Trash
	for trashId, grp in plot.TrashGroups do
		local cleared = profile.TrashCleared[trashId] == true
		for i, p in grp do
			p.Transparency = if cleared then 1 else 0
			p.CanCollide = (not cleared) and (i == 1)
		end
	end

	-- Progressive Stage Tiers (1 -> 5)
	local stageLvl = profile.Upgrades.Stage or 1
	for tier = 2, 5 do
		local visible = stageLvl >= tier
		for _, p in plot.StageTierGroups[tier] do
			p.Transparency = if visible then 0 else 1
		end
	end

	-- Mic stand
	local hasMic = profile.Upgrades.MicSound >= 1
	for _, p in plot.MicGroup do
		p.Transparency = if hasMic then 0 else 1
	end

	local preset = CustomizationConfig.ColorPresets[profile.Customization.ColorPreset]
		or CustomizationConfig.ColorPresets[CustomizationConfig.DefaultColorPreset]
	local accentColor = Color3.fromRGB(preset.Color[1], preset.Color[2], preset.Color[3])

	if plot.StageTrim then
		plot.StageTrim.Color = accentColor
	end

	-- Lights
	local hasLights = profile.Upgrades.LightsFX >= 1
	for idx, lp in plot.LightParts do
		lp.Transparency = if hasLights then 0 else 1
		lp.Color = accentColor
		local sl = plot.SpotLights[idx]
		if sl then
			sl.Enabled = hasLights
			sl.Color = accentColor
		end
	end

	-- Promo billboard + Tour Bus
	local hasPromo = profile.Upgrades.Promo >= 1
	for _, p in plot.PromoGroup do
		p.Transparency = if hasPromo then 0 else 1
	end
	for _, p in plot.TourBusGroup do
		p.Transparency = if hasPromo then 0 else 1
	end

	-- Cars (3 slots)
	for idx, grp in plot.CarGroups do
		local unlocked = profile.Upgrades.Cars >= idx
		for _, p in grp do
			p.Transparency = if unlocked then 0 else 1
		end
	end

	-- Active artist figure on stage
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
