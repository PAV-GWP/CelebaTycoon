--!strict

-- 6-плотовый бульвар «Селеба Сити» + тёплое вечернее освещение.
-- Плоты расположены в 2 ряда (z = -56 и z = +56) по 3 штуки (x = -76, 0, +76)
-- и смотрят друг на друга через широкий центральный бульвар (z = 0).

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

local function makeStreetLamp(pos: Vector3, faceZ: number, parent: Instance)
	makePart(
		"LampPole",
		Vector3.new(0.55, 13, 0.55),
		CFrame.new(pos + Vector3.new(0, 6.5, 0)),
		Color3.fromRGB(48, 52, 64),
		Enum.Material.Metal,
		parent
	)
	makePart(
		"LampArm",
		Vector3.new(0.4, 0.4, 3.0),
		CFrame.new(pos + Vector3.new(0, 12.8, faceZ * 1.2)),
		Color3.fromRGB(48, 52, 64),
		Enum.Material.Metal,
		parent,
		false
	)
	local bulb = makePart(
		"LampBulb",
		Vector3.new(1.0, 0.42, 1.6),
		CFrame.new(pos + Vector3.new(0, 12.45, faceZ * 2.1)),
		Color3.fromRGB(255, 224, 162),
		Enum.Material.Neon,
		parent,
		false
	)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 222, 168)
	light.Brightness = 1.5
	light.Range = 28
	light.Parent = bulb
end

local function makeTree(pos: Vector3, scale: number, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "CityTree"

	local trunkH = 6.5 * scale
	makePart(
		"Trunk",
		Vector3.new(1.3 * scale, trunkH, 1.3 * scale),
		CFrame.new(pos + Vector3.new(0, trunkH * 0.5, 0)),
		Color3.fromRGB(98, 72, 52),
		Enum.Material.Wood,
		model
	)

	local leafPalette = {
		Color3.fromRGB(72, 148, 86),
		Color3.fromRGB(84, 164, 96),
		Color3.fromRGB(62, 132, 78),
	}
	local offsets: { { Offset: Vector3, Diameter: number } } = {
		{ Offset = Vector3.new(0, trunkH + 2.2 * scale, 0), Diameter = 5.6 * scale },
		{
			Offset = Vector3.new(1.8 * scale, trunkH + 0.9 * scale, 1.2 * scale),
			Diameter = 4.0 * scale,
		},
		{
			Offset = Vector3.new(-1.8 * scale, trunkH + 1.1 * scale, -1.0 * scale),
			Diameter = 4.2 * scale,
		},
	}
	for i, o in offsets do
		local crown = makePart(
			"Canopy_" .. i,
			Vector3.new(o.Diameter, o.Diameter * 0.85, o.Diameter),
			CFrame.new(pos + o.Offset),
			leafPalette[i],
			Enum.Material.Grass,
			model,
			false
		)
		crown.Shape = Enum.PartType.Ball
	end

	model.Parent = parent
end

local function makeBench(pos: Vector3, yawDeg: number, parent: Instance)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	makePart(
		"BenchSeat",
		Vector3.new(5.5, 0.45, 1.8),
		cf * CFrame.new(0, 1.5, 0),
		Color3.fromRGB(132, 92, 58),
		Enum.Material.WoodPlanks,
		parent
	)
	makePart(
		"BenchBack",
		Vector3.new(5.5, 1.6, 0.35),
		cf * CFrame.new(0, 2.6, -0.75) * CFrame.Angles(math.rad(-12), 0, 0),
		Color3.fromRGB(132, 92, 58),
		Enum.Material.WoodPlanks,
		parent
	)
	for _, x in { -2.2, 2.2 } do
		makePart(
			"BenchLeg",
			Vector3.new(0.4, 1.5, 1.6),
			cf * CFrame.new(x, 0.75, 0),
			Color3.fromRGB(48, 52, 64),
			Enum.Material.Metal,
			parent
		)
	end
end

local function makeSkylineBuilding(
	pos: Vector3,
	size: Vector3,
	bodyColor: Color3,
	accent: Color3,
	parent: Instance
)
	local b = Instance.new("Model")
	b.Name = "SkylineBuilding"

	makePart(
		"Body",
		size,
		CFrame.new(pos + Vector3.new(0, size.Y * 0.5, 0)),
		bodyColor,
		Enum.Material.Concrete,
		b,
		false
	)
	makePart(
		"RoofTrim",
		Vector3.new(size.X + 1.2, 1.1, size.Z + 1.2),
		CFrame.new(pos + Vector3.new(0, size.Y + 0.55, 0)),
		accent,
		Enum.Material.Neon,
		b,
		false
	)

	-- Мягкие окна без пересвета Bloom
	local rows = math.min(5, math.floor(size.Y / 14))
	for r = 1, rows do
		local wy = r * (size.Y / (rows + 1))
		makePart(
			"WindowBand_" .. r,
			Vector3.new(size.X + 0.25, 1.35, size.Z + 0.25),
			CFrame.new(pos + Vector3.new(0, wy, 0)),
			Color3.fromRGB(214, 198, 152),
			Enum.Material.SmoothPlastic,
			b,
			false
		)
	end

	b.Parent = parent
end

local function makeBoulevardArch(pos: Vector3, parent: Instance)
	local arch = Instance.new("Model")
	arch.Name = "BoulevardArch"
	for _, z in { -18, 18 } do
		makePart(
			"ArchPost",
			Vector3.new(1.6, 20, 1.6),
			CFrame.new(pos + Vector3.new(0, 10, z)),
			Color3.fromRGB(48, 54, 72),
			Enum.Material.Metal,
			arch
		)
	end
	makePart(
		"ArchBeam",
		Vector3.new(1.8, 2.2, 38),
		CFrame.new(pos + Vector3.new(0, 20, 0)),
		Color3.fromRGB(255, 196, 68),
		Enum.Material.Neon,
		arch,
		false
	)
	arch.Parent = parent
end

local function setupLighting()
	Lighting.ClockTime = 17.6
	Lighting.Brightness = 2.8
	Lighting.Ambient = Color3.fromRGB(132, 126, 152)
	Lighting.OutdoorAmbient = Color3.fromRGB(158, 142, 168)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 218, 186)
	Lighting.EnvironmentDiffuseScale = 0.75
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true

	for _, name in { "CelebaAtmosphere", "CelebaBloom", "CelebaColor" } do
		local old = Lighting:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local atm = Instance.new("Atmosphere")
	atm.Name = "CelebaAtmosphere"
	atm.Density = 0.20
	atm.Offset = 0.25
	atm.Color = Color3.fromRGB(228, 192, 206)
	atm.Decay = Color3.fromRGB(132, 112, 162)
	atm.Glare = 0.08
	atm.Haze = 0.8
	atm.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "CelebaBloom"
	bloom.Intensity = 0.16
	bloom.Size = 18
	bloom.Threshold = 1.9
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "CelebaColor"
	cc.Saturation = 0.08
	cc.Contrast = 0.06
	cc.TintColor = Color3.fromRGB(255, 248, 244)
	cc.Parent = Lighting
end

function WorldService.Init()
	setupLighting()

	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Size = Vector3.new(600, 16, 600)
		baseplate.Color = Color3.fromRGB(58, 72, 66)
		baseplate.Material = Enum.Material.Grass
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

	-- Центральный бульвар (z = 0), соединяющий все 6 плотов
	makePart(
		"BoulevardRoad",
		Vector3.new(320, 0.35, 26),
		CFrame.new(Vector3.new(0, 0.18, 0)),
		Color3.fromRGB(48, 50, 58),
		Enum.Material.Asphalt,
		decor
	)
	for i = -7, 7 do
		makePart(
			"RoadStripe_" .. i,
			Vector3.new(9, 0.38, 0.8),
			CFrame.new(Vector3.new(i * 20, 0.2, 0)),
			Color3.fromRGB(235, 224, 180),
			Enum.Material.SmoothPlastic,
			decor,
			false
		)
	end

	-- Тротуары по обе стороны бульвара
	for _, z in { -18, 18 } do
		makePart(
			"Sidewalk_" .. z,
			Vector3.new(320, 0.5, 10),
			CFrame.new(Vector3.new(0, 0.25, z)),
			Color3.fromRGB(168, 170, 178),
			Enum.Material.Concrete,
			decor
		)
	end

	-- Фонари и лавочки вдоль обоих тротуаров
	for _, x in { -114, -38, 38, 114 } do
		makeStreetLamp(Vector3.new(x, 0.4, -17), 1, decor)
		makeStreetLamp(Vector3.new(x, 0.4, 17), -1, decor)
	end
	for _, x in { -76, 0, 76 } do
		makeBench(Vector3.new(x - 20, 0.45, -19), 0, decor)
		makeBench(Vector3.new(x + 20, 0.45, 19), 180, decor)
	end

	-- Входные световые арки «Селеба Сити» по краям бульвара
	makeBoulevardArch(Vector3.new(-126, 0, 0), decor)
	makeBoulevardArch(Vector3.new(126, 0, 0), decor)

	-- Деревья между плотами и по внешнему периметру
	for _, x in { -118, -38, 38, 118 } do
		makeTree(Vector3.new(x, 0, -56), 1.08, decor)
		makeTree(Vector3.new(x, 0, 56), 1.08, decor)
	end

	-- Городской силуэт вокруг всей 6-плотовой улицы
	local buildings = {
		{
			Pos = Vector3.new(-110, 0, -126),
			Size = Vector3.new(38, 74, 28),
			Col = Color3.fromRGB(58, 62, 86),
			Acc = Color3.fromRGB(162, 112, 255),
		},
		{
			Pos = Vector3.new(-52, 0, -132),
			Size = Vector3.new(42, 98, 28),
			Col = Color3.fromRGB(48, 56, 78),
			Acc = Color3.fromRGB(92, 206, 255),
		},
		{
			Pos = Vector3.new(8, 0, -138),
			Size = Vector3.new(46, 116, 30),
			Col = Color3.fromRGB(66, 60, 88),
			Acc = Color3.fromRGB(255, 134, 198),
		},
		{
			Pos = Vector3.new(66, 0, -130),
			Size = Vector3.new(38, 86, 26),
			Col = Color3.fromRGB(52, 62, 84),
			Acc = Color3.fromRGB(255, 196, 92),
		},
		{
			Pos = Vector3.new(120, 0, -124),
			Size = Vector3.new(38, 72, 28),
			Col = Color3.fromRGB(60, 58, 82),
			Acc = Color3.fromRGB(112, 232, 192),
		},

		{
			Pos = Vector3.new(-108, 0, 128),
			Size = Vector3.new(40, 78, 28),
			Col = Color3.fromRGB(56, 60, 84),
			Acc = Color3.fromRGB(92, 206, 255),
		},
		{
			Pos = Vector3.new(-44, 0, 134),
			Size = Vector3.new(44, 102, 30),
			Col = Color3.fromRGB(64, 58, 86),
			Acc = Color3.fromRGB(255, 168, 112),
		},
		{
			Pos = Vector3.new(16, 0, 136),
			Size = Vector3.new(42, 92, 28),
			Col = Color3.fromRGB(52, 62, 86),
			Acc = Color3.fromRGB(162, 112, 255),
		},
		{
			Pos = Vector3.new(76, 0, 130),
			Size = Vector3.new(42, 82, 28),
			Col = Color3.fromRGB(62, 64, 88),
			Acc = Color3.fromRGB(255, 134, 198),
		},
		{
			Pos = Vector3.new(128, 0, 126),
			Size = Vector3.new(36, 70, 26),
			Col = Color3.fromRGB(54, 62, 82),
			Acc = Color3.fromRGB(112, 232, 192),
		},
	}
	for _, b in buildings do
		makeSkylineBuilding(b.Pos, b.Size, b.Col, b.Acc, decor)
	end
end

return WorldService
