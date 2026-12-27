--!strict

-- Masterplan «Селеба Сити» (340×400 studs):
--   • 6 плотов (72×56) в 2 ряда по обе стороны центрального бульвара шириной 84 studs
--   • Кольцевая дорога вокруг квартала с переходами и тёплыми кирпичными фасадами
--   • Центральная Spawn Plaza (0,0): золотой монумент-звезда, 4 SpawnLocation, 2 фудтрака
--   • Деревья с тёплыми гирляндами (1 мягкий PointLight на дерево для FPS на телефонах)

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local WorldService = {}

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	canCollide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.Color = color
	p.Material = material
	p.CanCollide = if canCollide ~= nil then canCollide else true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function makeStreetLamp(pos: Vector3, faceDir: Vector3, parent: Instance)
	makePart(
		"LampPole",
		Vector3.new(0.45, 11, 0.45),
		CFrame.new(pos + Vector3.new(0, 5.5, 0)),
		Color3.fromRGB(40, 38, 44),
		Enum.Material.Metal,
		parent
	)
	local bulb = makePart(
		"LampGlobe",
		Vector3.new(1.3, 1.3, 1.3),
		CFrame.new(pos + Vector3.new(0, 11.4, 0) + faceDir * 0.6),
		Color3.fromRGB(255, 224, 156),
		Enum.Material.Neon,
		parent,
		false
	)
	bulb.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 148)
	light.Brightness = 1.6
	light.Range = 28
	light.Parent = bulb
end

local function makeTree(pos: Vector3, scale: number, parent: Instance, withLights: boolean?)
	local model = Instance.new("Model")
	model.Name = "CityTree"

	local trunkH = 6.2 * scale
	makePart(
		"Trunk",
		Vector3.new(1.15 * scale, trunkH, 1.15 * scale),
		CFrame.new(pos + Vector3.new(0, trunkH * 0.5, 0)),
		Color3.fromRGB(96, 68, 46),
		Enum.Material.Wood,
		model
	)

	-- Небольшая каменная клумба у корней
	makePart(
		"Planter",
		Vector3.new(4.2 * scale, 0.6, 4.2 * scale),
		CFrame.new(pos + Vector3.new(0, 0.3, 0)),
		Color3.fromRGB(142, 132, 118),
		Enum.Material.Concrete,
		model
	)

	local leafPalette = {
		Color3.fromRGB(78, 128, 66),
		Color3.fromRGB(92, 142, 74),
		Color3.fromRGB(66, 114, 58),
	}
	local offsets: { { Offset: Vector3, Diameter: number } } = {
		{ Offset = Vector3.new(0, trunkH + 2.4 * scale, 0), Diameter = 5.8 * scale },
		{
			Offset = Vector3.new(1.7 * scale, trunkH + 1.0 * scale, 1.2 * scale),
			Diameter = 4.1 * scale,
		},
		{
			Offset = Vector3.new(-1.7 * scale, trunkH + 1.2 * scale, -1.0 * scale),
			Diameter = 4.3 * scale,
		},
	}
	local mainCrown: Part? = nil
	for i, o in offsets do
		local crown = makePart(
			"Canopy_" .. i,
			Vector3.new(o.Diameter, o.Diameter * 0.88, o.Diameter),
			CFrame.new(pos + o.Offset),
			leafPalette[i],
			Enum.Material.Grass,
			model,
			false
		)
		crown.Shape = Enum.PartType.Ball
		if i == 1 then
			mainCrown = crown
		end
	end

	-- Тёплые точки-гирлянды без отдельных PointLight (экономим FPS на телефонах!)
	if withLights and mainCrown then
		for i = 0, 5 do
			local a = (i / 6) * math.pi * 2
			local b = makePart(
				"FairyBulb",
				Vector3.new(0.45, 0.45, 0.45),
				CFrame.new(
					pos
						+ Vector3.new(
							math.cos(a) * 2.5 * scale,
							trunkH + 1.9 * scale + (if i % 2 == 0 then 0.5 else -0.3),
							math.sin(a) * 2.5 * scale
						)
				),
				Color3.fromRGB(255, 224, 148),
				Enum.Material.Neon,
				model,
				false
			)
			b.Shape = Enum.PartType.Ball
		end
		local softLight = Instance.new("PointLight")
		softLight.Color = Color3.fromRGB(255, 212, 138)
		softLight.Brightness = 0.85
		softLight.Range = 18
		softLight.Parent = mainCrown
	end

	model.Parent = parent
end

local function makeStringLightSpan(a: Vector3, b: Vector3, parent: Instance)
	local attA = Instance.new("Attachment")
	local attB = Instance.new("Attachment")
	local holder = makePart(
		"GarlandAnchor",
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new((a + b) * 0.5),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		parent,
		false
	)
	holder.Transparency = 1
	holder.CanQuery = false
	attA.WorldPosition = a
	attB.WorldPosition = b
	attA.Parent = holder
	attB.Parent = holder

	local beam = Instance.new("Beam")
	beam.Attachment0 = attA
	beam.Attachment1 = attB
	beam.Width0 = 0.16
	beam.Width1 = 0.16
	beam.CurveSize0 = -1.6
	beam.CurveSize1 = 1.6
	beam.Segments = 12
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 224, 148))
	beam.LightEmission = 0.9
	beam.FaceCamera = true
	beam.Parent = holder
end

local function makeBench(pos: Vector3, yawDeg: number, parent: Instance)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	makePart(
		"BenchSeat",
		Vector3.new(5.2, 0.42, 1.7),
		cf * CFrame.new(0, 1.4, 0),
		Color3.fromRGB(134, 92, 54),
		Enum.Material.WoodPlanks,
		parent
	)
	makePart(
		"BenchBack",
		Vector3.new(5.2, 1.4, 0.3),
		cf * CFrame.new(0, 2.45, -0.7) * CFrame.Angles(math.rad(-10), 0, 0),
		Color3.fromRGB(134, 92, 54),
		Enum.Material.WoodPlanks,
		parent
	)
	for _, x in { -2.0, 2.0 } do
		makePart(
			"BenchLeg",
			Vector3.new(0.38, 1.4, 1.5),
			cf * CFrame.new(x, 0.7, 0),
			Color3.fromRGB(44, 42, 48),
			Enum.Material.Metal,
			parent
		)
	end
end

local function makePicnicTable(pos: Vector3, yawDeg: number, parent: Instance)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	makePart(
		"TableTop",
		Vector3.new(6.0, 0.35, 2.8),
		cf * CFrame.new(0, 2.3, 0),
		Color3.fromRGB(154, 108, 66),
		Enum.Material.WoodPlanks,
		parent
	)
	for _, sz in { -2.0, 2.0 } do
		makePart(
			"TableBench",
			Vector3.new(6.0, 0.3, 1.0),
			cf * CFrame.new(0, 1.35, sz),
			Color3.fromRGB(142, 98, 58),
			Enum.Material.WoodPlanks,
			parent
		)
	end
	for _, sx in { -2.2, 2.2 } do
		makePart(
			"TableLeg",
			Vector3.new(0.45, 2.3, 4.2),
			cf * CFrame.new(sx, 1.15, 0),
			Color3.fromRGB(110, 74, 44),
			Enum.Material.Wood,
			parent
		)
	end
end

local function makeFoodTruck(pos: Vector3, yawDeg: number, accent: Color3, parent: Instance)
	local truck = Instance.new("Model")
	truck.Name = "FoodTruck"
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)

	makePart(
		"Body",
		Vector3.new(13.5, 6.2, 6.4),
		cf * CFrame.new(0, 4.0, 0),
		Color3.fromRGB(238, 226, 204),
		Enum.Material.SmoothPlastic,
		truck
	)
	makePart(
		"Stripe",
		Vector3.new(13.65, 1.1, 6.52),
		cf * CFrame.new(0, 2.4, 0),
		accent,
		Enum.Material.SmoothPlastic,
		truck,
		false
	)
	makePart(
		"ServingWindow",
		Vector3.new(6.8, 2.6, 0.3),
		cf * CFrame.new(-1.2, 4.3, 3.22),
		Color3.fromRGB(255, 226, 168),
		Enum.Material.Neon,
		truck,
		false
	)
	makePart(
		"Awning",
		Vector3.new(7.4, 0.35, 2.4),
		cf * CFrame.new(-1.2, 5.7, 4.2) * CFrame.Angles(math.rad(16), 0, 0),
		accent,
		Enum.Material.Fabric,
		truck,
		false
	)
	makePart(
		"Windshield",
		Vector3.new(0.3, 2.4, 5.4),
		cf * CFrame.new(6.72, 4.6, 0),
		Color3.fromRGB(58, 72, 92),
		Enum.Material.Glass,
		truck,
		false
	)
	for _, wx in { -4.2, 4.2 } do
		for _, wz in { -3.15, 3.15 } do
			local w = makePart(
				"Wheel",
				Vector3.new(0.85, 2.1, 2.1),
				cf * CFrame.new(wx, 1.05, wz) * CFrame.Angles(0, math.rad(90), 0),
				Color3.fromRGB(28, 28, 32),
				Enum.Material.Rubber,
				truck,
				false
			)
			w.Shape = Enum.PartType.Cylinder
		end
	end

	local wl = Instance.new("PointLight")
	wl.Color = Color3.fromRGB(255, 218, 152)
	wl.Brightness = 1.4
	wl.Range = 18
	wl.Parent = truck:FindFirstChild("ServingWindow")

	truck.Parent = parent
end

local function makeSpawnPlaza(parent: Instance)
	local plaza = Instance.new("Model")
	plaza.Name = "SpawnPlaza"

	-- Круглая приподнятая каменная площадь в центре (0, 0)
	local disc = makePart(
		"PlazaDisc",
		Vector3.new(0.35, 44, 44),
		CFrame.new(0, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(194, 182, 166),
		Enum.Material.Cobblestone,
		plaza
	)
	disc.Shape = Enum.PartType.Cylinder

	local innerRing = makePart(
		"InnerRing",
		Vector3.new(0.4, 18, 18),
		CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(142, 156, 118),
		Enum.Material.Grass,
		plaza,
		false
	)
	innerRing.Shape = Enum.PartType.Cylinder

	-- Золотой монумент-звезда (будущий 3D-лидерборд)
	makePart(
		"PedestalBase",
		Vector3.new(10.5, 1.6, 10.5),
		CFrame.new(0, 1.0, 0),
		Color3.fromRGB(224, 210, 188),
		Enum.Material.Concrete,
		plaza
	)
	makePart(
		"PedestalMid",
		Vector3.new(7.4, 7.2, 7.4),
		CFrame.new(0, 5.4, 0),
		Color3.fromRGB(238, 224, 198),
		Enum.Material.Marble,
		plaza
	)
	for _, side in
		{
			CFrame.new(0, 5.4, 3.8),
			CFrame.new(0, 5.4, -3.8),
			CFrame.new(3.8, 5.4, 0) * CFrame.Angles(0, math.rad(90), 0),
			CFrame.new(-3.8, 5.4, 0) * CFrame.Angles(0, math.rad(90), 0),
		}
	do
		makePart(
			"Plaque",
			Vector3.new(4.2, 4.4, 0.35),
			side,
			Color3.fromRGB(255, 214, 128),
			Enum.Material.Neon,
			plaza,
			false
		)
	end
	makePart(
		"PedestalCap",
		Vector3.new(8.4, 1.2, 8.4),
		CFrame.new(0, 9.5, 0),
		Color3.fromRGB(218, 202, 178),
		Enum.Material.Marble,
		plaza
	)

	-- Стилизованная золотая звезда сверху
	local starCenter = CFrame.new(0, 14.0, 0)
	local starCore = makePart(
		"StarCore",
		Vector3.new(3.4, 3.4, 1.6),
		starCenter,
		Color3.fromRGB(255, 206, 72),
		Enum.Material.Neon,
		plaza,
		false
	)
	for i = 0, 4 do
		local ang = math.rad(i * 72)
		makePart(
			"StarRay_" .. i,
			Vector3.new(1.5, 4.6, 1.1),
			starCenter * CFrame.Angles(0, 0, ang) * CFrame.new(0, 2.2, 0),
			Color3.fromRGB(255, 218, 96),
			Enum.Material.Neon,
			plaza,
			false
		)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 214, 112)
	glow.Brightness = 2.6
	glow.Range = 36
	glow.Parent = starCore

	-- 4 точки появления игроков вокруг центрального монумента
	local spawnOffsets = {
		Vector3.new(0, 0.36, -15),
		Vector3.new(0, 0.36, 15),
		Vector3.new(-15, 0.36, 0),
		Vector3.new(15, 0.36, 0),
	}
	for i, sp in spawnOffsets do
		local sl = Instance.new("SpawnLocation")
		sl.Name = "PlazaSpawn_" .. i
		sl.Size = Vector3.new(6, 0.4, 6)
		sl.CFrame = CFrame.new(sp)
		sl.Anchored = true
		sl.Neutral = true
		sl.CanCollide = true
		sl.Transparency = 0.55
		sl.Color = Color3.fromRGB(96, 165, 250)
		sl.Material = Enum.Material.SmoothPlastic
		local c = Instance.new("CylinderMesh")
		c.Parent = sl
		sl.Parent = plaza
	end

	plaza.Parent = parent
end

local function makeBrickFacade(
	pos: Vector3,
	size: Vector3,
	brickColor: Color3,
	awningColor: Color3,
	yawDeg: number,
	parent: Instance
)
	local b = Instance.new("Model")
	b.Name = "BrickApartment"
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)

	makePart(
		"Body",
		size,
		cf * CFrame.new(0, size.Y * 0.5, 0),
		brickColor,
		Enum.Material.Brick,
		b,
		false
	)
	makePart(
		"Cornice",
		Vector3.new(size.X + 1.4, 1.8, size.Z + 1.4),
		cf * CFrame.new(0, size.Y + 0.9, 0),
		Color3.fromRGB(92, 68, 56),
		Enum.Material.Concrete,
		b,
		false
	)

	-- Тёплые оконные полосы (SmoothPlastic без пересвета Bloom!)
	local floors = math.clamp(math.floor(size.Y / 11), 2, 4)
	local cols = math.clamp(math.floor(size.X / 11), 2, 5)
	for f = 1, floors do
		local wy = 11 + (f - 1) * ((size.Y - 14) / math.max(1, floors - 1))
		for c = 1, cols do
			local wx = ((c - 0.5) / cols - 0.5) * (size.X - 6)
			local lit = (f + c) % 3 ~= 0
			makePart(
				"Win",
				Vector3.new(4.2, 5.2, 0.35),
				cf * CFrame.new(wx, wy, size.Z * 0.5 + 0.12),
				if lit then Color3.fromRGB(238, 198, 128) else Color3.fromRGB(58, 62, 74),
				Enum.Material.SmoothPlastic,
				b,
				false
			)
		end
	end

	-- Козырёк магазина на 1 этаже
	makePart(
		"Awning",
		Vector3.new(size.X * 0.6, 1.0, 3.2),
		cf * CFrame.new(0, 8.2, size.Z * 0.5 + 1.5) * CFrame.Angles(math.rad(14), 0, 0),
		awningColor,
		Enum.Material.Fabric,
		b,
		false
	)
	b.Parent = parent
end

local function makeCrosswalk(pos: Vector3, vertical: boolean, parent: Instance)
	for i = -3, 3 do
		local offset = if vertical then Vector3.new(0, 0, i * 3.4) else Vector3.new(i * 3.4, 0, 0)
		local sz = if vertical then Vector3.new(12, 0.38, 1.8) else Vector3.new(1.8, 0.38, 12)
		makePart(
			"Crosswalk",
			sz,
			CFrame.new(pos + Vector3.new(0, 0.19, 0) + offset),
			Color3.fromRGB(228, 224, 214),
			Enum.Material.SmoothPlastic,
			parent,
			false
		)
	end
end

local function setupLighting()
	-- Тёплый золотой вечер (как на рендере пользователя!)
	Lighting.ClockTime = 17.5
	Lighting.Brightness = 2.9
	Lighting.Ambient = Color3.fromRGB(134, 120, 124)
	Lighting.OutdoorAmbient = Color3.fromRGB(168, 142, 134)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 214, 168)
	Lighting.EnvironmentDiffuseScale = 0.78
	Lighting.EnvironmentSpecularScale = 0.38
	Lighting.GlobalShadows = true

	for _, name in { "CelebaAtmosphere", "CelebaBloom", "CelebaColor" } do
		local old = Lighting:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local atm = Instance.new("Atmosphere")
	atm.Name = "CelebaAtmosphere"
	atm.Density = 0.18
	atm.Offset = 0.25
	atm.Color = Color3.fromRGB(242, 208, 182)
	atm.Decay = Color3.fromRGB(132, 108, 118)
	atm.Glare = 0.10
	atm.Haze = 0.65
	atm.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "CelebaBloom"
	bloom.Intensity = 0.15
	bloom.Size = 16
	bloom.Threshold = 1.9
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "CelebaColor"
	cc.Saturation = 0.06
	cc.Contrast = 0.06
	cc.TintColor = Color3.fromRGB(255, 246, 236)
	cc.Parent = Lighting
end

function WorldService.Init()
	setupLighting()

	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Size = Vector3.new(520, 16, 560)
		baseplate.Position = Vector3.new(0, -8, 0)
		baseplate.Color = Color3.fromRGB(138, 128, 118)
		baseplate.Material = Enum.Material.Concrete
	end

	local strayPart = Workspace:FindFirstChild("Part")
	if strayPart and strayPart:IsA("BasePart") and strayPart.Size == Vector3.new(4, 1, 2) then
		strayPart:Destroy()
	end

	local existing = Workspace:FindFirstChild("CelebaCityDecor")
	if existing then
		existing:Destroy()
	end

	local decor = Instance.new("Folder")
	decor.Name = "CelebaCityDecor"
	decor.Parent = Workspace

	-- Центральный пешеходный бульвар (ширина 84 studs: X = -42..+42)
	makePart(
		"CentralBoulevard",
		Vector3.new(84, 0.32, 286),
		CFrame.new(0, 0.16, 0),
		Color3.fromRGB(172, 154, 134),
		Enum.Material.Cobblestone,
		decor
	)

	-- Кольцевая дорога вокруг квартала (340×400 граница зданий)
	local roadCol = Color3.fromRGB(62, 60, 62)
	makePart(
		"RoadNorth",
		Vector3.new(266, 0.32, 26),
		CFrame.new(0, 0.16, -150),
		roadCol,
		Enum.Material.Asphalt,
		decor
	)
	makePart(
		"RoadSouth",
		Vector3.new(266, 0.32, 26),
		CFrame.new(0, 0.16, 150),
		roadCol,
		Enum.Material.Asphalt,
		decor
	)
	makePart(
		"RoadWest",
		Vector3.new(26, 0.32, 326),
		CFrame.new(-120, 0.16, 0),
		roadCol,
		Enum.Material.Asphalt,
		decor
	)
	makePart(
		"RoadEast",
		Vector3.new(26, 0.32, 326),
		CFrame.new(120, 0.16, 0),
		roadCol,
		Enum.Material.Asphalt,
		decor
	)

	-- Пешеходные переходы
	makeCrosswalk(Vector3.new(0, 0, -150), false, decor)
	makeCrosswalk(Vector3.new(0, 0, 150), false, decor)
	makeCrosswalk(Vector3.new(-120, 0, 0), true, decor)
	makeCrosswalk(Vector3.new(120, 0, 0), true, decor)

	-- Центральная Spawn Plaza + золотая звезда-монумент
	makeSpawnPlaza(decor)

	-- 2 уютных фудтрака и столики для пикника (север и юг бульвара)
	makeFoodTruck(Vector3.new(0, 0.15, -88), 18, Color3.fromRGB(204, 118, 62), decor)
	makePicnicTable(Vector3.new(-12, 0.15, -68), -12, decor)
	makePicnicTable(Vector3.new(12, 0.15, -68), 10, decor)

	makeFoodTruck(Vector3.new(0, 0.15, 88), 165, Color3.fromRGB(78, 134, 112), decor)
	makePicnicTable(Vector3.new(-12, 0.15, 68), 14, decor)
	makePicnicTable(Vector3.new(12, 0.15, 68), -10, decor)

	-- Аллея деревьев с тёплыми гирляндами вдоль обоих краёв бульвара
	local treeZList = { -116, -78, -42, 42, 78, 116 }
	for _, z in treeZList do
		makeTree(Vector3.new(-28, 0.15, z), 1.0, decor, true)
		makeTree(Vector3.new(28, 0.15, z), 1.0, decor, true)
	end
	-- Гирлянды поперёк бульвара между парами деревьев
	for _, z in { -116, -78, 78, 116 } do
		makeStringLightSpan(Vector3.new(-28, 9.2, z), Vector3.new(28, 9.2, z), decor)
	end
	-- Деревья-разделители между соседними плотами (зазор 24 studs)
	for _, z in { -48, 48 } do
		makeTree(Vector3.new(-58, 0.15, z), 0.9, decor, true)
		makeTree(Vector3.new(-82, 0.15, z), 0.9, decor, false)
		makeTree(Vector3.new(58, 0.15, z), 0.9, decor, true)
		makeTree(Vector3.new(82, 0.15, z), 0.9, decor, false)
	end

	-- Лавочки и фонари вдоль бульвара
	for _, z in { -96, -24, 24, 96 } do
		makeBench(Vector3.new(-35, 0.16, z), 90, decor)
		makeBench(Vector3.new(35, 0.16, z), -90, decor)
		makeStreetLamp(Vector3.new(-35, 0.16, z + 10), Vector3.new(1, 0, 0), decor)
		makeStreetLamp(Vector3.new(35, 0.16, z - 10), Vector3.new(-1, 0, 0), decor)
	end

	-- Кирпичный городской периметр (полые блоки с окнами и козырьками)
	local brickPalette = {
		Color3.fromRGB(152, 92, 68),
		Color3.fromRGB(138, 86, 66),
		Color3.fromRGB(164, 108, 82),
		Color3.fromRGB(122, 78, 62),
	}
	local awningPalette = {
		Color3.fromRGB(148, 48, 48),
		Color3.fromRGB(48, 104, 72),
		Color3.fromRGB(196, 152, 72),
		Color3.fromRGB(58, 72, 114),
	}

	-- Северная и южная стены домов
	for i, x in { -140, -84, -28, 28, 84, 140 } do
		local hN = 40 + (i % 3) * 8
		makeBrickFacade(
			Vector3.new(x, 0, -182),
			Vector3.new(48, hN, 26),
			brickPalette[((i - 1) % #brickPalette) + 1],
			awningPalette[((i - 1) % #awningPalette) + 1],
			0,
			decor
		)
		local hS = 42 + ((i + 1) % 3) * 8
		makeBrickFacade(
			Vector3.new(x, 0, 182),
			Vector3.new(48, hS, 26),
			brickPalette[(i % #brickPalette) + 1],
			awningPalette[(i % #awningPalette) + 1],
			180,
			decor
		)
	end
	-- Западная и восточная стены домов
	for i, z in { -126, -64, 0, 64, 126 } do
		local hW = 38 + (i % 3) * 9
		makeBrickFacade(
			Vector3.new(-156, 0, z),
			Vector3.new(54, hW, 26),
			brickPalette[((i + 1) % #brickPalette) + 1],
			awningPalette[((i + 1) % #awningPalette) + 1],
			90,
			decor
		)
		local hE = 40 + ((i + 2) % 3) * 8
		makeBrickFacade(
			Vector3.new(156, 0, z),
			Vector3.new(54, hE, 26),
			brickPalette[((i + 2) % #brickPalette) + 1],
			awningPalette[((i + 2) % #awningPalette) + 1],
			-90,
			decor
		)
	end
end

return WorldService
