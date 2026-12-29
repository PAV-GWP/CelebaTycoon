--!strict

-- Обновлённый Masterplan «Селеба Сити» под просторные плоты 96×72 studs:
--   • Сплошная земля 760×760 (верх ровно Y = 0) + горизонт 1300×1300 — НОЛЬ дыр в пустоту
--   • 6 плотов: West (-78, 0, -120/0/+120, +90°), East (+78, 0, -120/0/+120, -90°)
--   • Центральный бульвар 84 studs (X: -42..+42) + боковые проезды Z = ±60, ±180 для въезда машин через шлагбаум!
--   • Future / Realistic освещение, закатное небо, детализированные дома и CustomAssets (Tree/FoodTruck/Bench)

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AssetHelper = require(ReplicatedStorage.Shared.Systems.AssetHelper)

local WorldService = {}

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	canCollide: boolean?,
	castShadow: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.Color = color
	p.Material = material
	p.CanCollide = if canCollide ~= nil then canCollide else true
	p.CastShadow = if castShadow ~= nil then castShadow else false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function makeStreetLamp(pos: Vector3, faceDir: Vector3, parent: Instance)
	if AssetHelper.TryCloneCustomAsset("Lamp", CFrame.new(pos), parent) then
		return
	end
	local model = Instance.new("Model")
	model.Name = "StreetLamp"
	makePart(
		"LampBase",
		Vector3.new(1.1, 1.2, 1.1),
		CFrame.new(pos + Vector3.new(0, 0.6, 0)),
		Color3.fromRGB(48, 46, 52),
		Enum.Material.Metal,
		model,
		true,
		false
	)
	makePart(
		"LampPole",
		Vector3.new(0.42, 11.2, 0.42),
		CFrame.new(pos + Vector3.new(0, 6.2, 0)),
		Color3.fromRGB(40, 38, 46),
		Enum.Material.Metal,
		model,
		true,
		false
	)
	makePart(
		"LampArm",
		Vector3.new(0.32, 0.32, 1.8),
		CFrame.lookAt(
			pos + Vector3.new(0, 11.6, 0) + faceDir * 0.7,
			pos + Vector3.new(0, 11.6, 0) + faceDir * 2.0
		),
		Color3.fromRGB(40, 38, 46),
		Enum.Material.Metal,
		model,
		false,
		false
	)
	local bulb = makePart(
		"LampGlobe",
		Vector3.new(1.25, 1.25, 1.25),
		CFrame.new(pos + Vector3.new(0, 11.2, 0) + faceDir * 1.45),
		Color3.fromRGB(255, 214, 152),
		Enum.Material.Neon,
		model,
		false,
		false
	)
	bulb.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 210, 145)
	light.Brightness = 1.4
	light.Range = 30
	light.Shadows = false
	light.Parent = bulb
	model.Parent = parent
end

local function makeTree(pos: Vector3, scale: number, parent: Instance, withLights: boolean?)
	local custom = AssetHelper.TryCloneCustomAsset("Tree", CFrame.new(pos), parent)
	if custom then
		return
	end

	local model = Instance.new("Model")
	model.Name = "CityTree"
	makePart(
		"Planter",
		Vector3.new(4.6 * scale, 0.65, 4.6 * scale),
		CFrame.new(pos + Vector3.new(0, 0.32, 0)),
		Color3.fromRGB(132, 122, 112),
		Enum.Material.Concrete,
		model,
		true,
		false
	)
	makePart(
		"Soil",
		Vector3.new(3.8 * scale, 0.72, 3.8 * scale),
		CFrame.new(pos + Vector3.new(0, 0.36, 0)),
		Color3.fromRGB(82, 62, 46),
		Enum.Material.Ground,
		model,
		false,
		false
	)

	local trunkH = 6.8 * scale
	makePart(
		"Trunk",
		Vector3.new(1.15 * scale, trunkH, 1.15 * scale),
		CFrame.new(pos + Vector3.new(0, trunkH * 0.5, 0)),
		Color3.fromRGB(92, 64, 44),
		Enum.Material.Wood,
		model,
		true,
		true
	)
	for i = 0, 3 do
		local a = (i / 4) * math.pi * 2 + 0.4
		makePart(
			"Root_" .. i,
			Vector3.new(0.65 * scale, 1.2 * scale, 1.5 * scale),
			CFrame.new(pos + Vector3.new(math.cos(a) * 0.8 * scale, 0.9, math.sin(a) * 0.8 * scale))
				* CFrame.Angles(0, -a, math.rad(28)),
			Color3.fromRGB(84, 58, 40),
			Enum.Material.Wood,
			model,
			false,
			false
		)
	end

	local leafPalette = {
		Color3.fromRGB(68, 118, 58),
		Color3.fromRGB(88, 138, 68),
		Color3.fromRGB(58, 102, 50),
		Color3.fromRGB(98, 148, 72),
		Color3.fromRGB(74, 124, 62),
	}
	local offsets: { { Offset: Vector3, Size: Vector3 } } = {
		{
			Offset = Vector3.new(0, trunkH + 2.8 * scale, 0),
			Size = Vector3.new(6.2, 5.2, 6.2) * scale,
		},
		{
			Offset = Vector3.new(1.9 * scale, trunkH + 1.2 * scale, 1.3 * scale),
			Size = Vector3.new(4.2, 3.6, 4.2) * scale,
		},
		{
			Offset = Vector3.new(-1.9 * scale, trunkH + 1.4 * scale, -1.1 * scale),
			Size = Vector3.new(4.5, 3.9, 4.5) * scale,
		},
		{
			Offset = Vector3.new(-1.4 * scale, trunkH + 1.0 * scale, 1.8 * scale),
			Size = Vector3.new(3.8, 3.2, 3.8) * scale,
		},
		{
			Offset = Vector3.new(1.4 * scale, trunkH + 2.4 * scale, -1.5 * scale),
			Size = Vector3.new(4.0, 3.4, 4.0) * scale,
		},
	}
	local mainCrown: Part? = nil
	for i, o in offsets do
		local crown = makePart(
			"Canopy_" .. i,
			o.Size,
			CFrame.new(pos + o.Offset),
			leafPalette[i],
			Enum.Material.Grass,
			model,
			false,
			false
		)
		crown.Shape = Enum.PartType.Ball
		if i == 1 then
			mainCrown = crown
		end
	end

	if withLights and mainCrown then
		for i = 0, 5 do
			local a = (i / 6) * math.pi * 2
			local b = makePart(
				"FairyBulb",
				Vector3.new(0.42, 0.42, 0.42),
				CFrame.new(
					pos
						+ Vector3.new(
							math.cos(a) * 2.8 * scale,
							trunkH + 2.0 * scale + (if i % 2 == 0 then 0.6 else -0.4),
							math.sin(a) * 2.8 * scale
						)
				),
				Color3.fromRGB(255, 220, 148),
				Enum.Material.Neon,
				model,
				false,
				false
			)
			b.Shape = Enum.PartType.Ball
		end
		local softLight = Instance.new("PointLight")
		softLight.Color = Color3.fromRGB(255, 210, 145)
		softLight.Brightness = 0.85
		softLight.Range = 20
		softLight.Shadows = false
		softLight.Parent = mainCrown
	end

	model.Parent = parent
end

local function makeStringLightSpan(a: Vector3, b: Vector3, parent: Instance)
	local holder = makePart(
		"GarlandAnchor",
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new((a + b) * 0.5),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		parent,
		false,
		false
	)
	holder.Transparency = 1
	holder.CanQuery = false
	local attA = Instance.new("Attachment")
	attA.WorldPosition = a
	attA.Parent = holder
	local attB = Instance.new("Attachment")
	attB.WorldPosition = b
	attB.Parent = holder
	local beam = Instance.new("Beam")
	beam.Attachment0 = attA
	beam.Attachment1 = attB
	beam.Width0 = 0.14
	beam.Width1 = 0.14
	beam.CurveSize0 = -1.6
	beam.CurveSize1 = 1.6
	beam.Segments = 12
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 214, 142))
	beam.LightEmission = 0.85
	beam.FaceCamera = true
	beam.Parent = holder
end

local function makeBench(pos: Vector3, yawDeg: number, parent: Instance)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	if AssetHelper.TryCloneCustomAsset("Bench", cf, parent) then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Bench"
	for _, zOff in { -0.55, 0, 0.55 } do
		makePart(
			"SeatSlat",
			Vector3.new(5.4, 0.22, 0.45),
			cf * CFrame.new(0, 1.45, zOff),
			Color3.fromRGB(138, 92, 54),
			Enum.Material.WoodPlanks,
			m,
			true,
			false
		)
	end
	for _, yOff in { 2.2, 2.8 } do
		makePart(
			"BackSlat",
			Vector3.new(5.4, 0.42, 0.2),
			cf * CFrame.new(0, yOff, -0.78) * CFrame.Angles(math.rad(-10), 0, 0),
			Color3.fromRGB(132, 88, 50),
			Enum.Material.WoodPlanks,
			m,
			false,
			false
		)
	end
	for _, x in { -2.2, 2.2 } do
		makePart(
			"IronLeg",
			Vector3.new(0.32, 1.45, 1.6),
			cf * CFrame.new(x, 0.72, 0),
			Color3.fromRGB(40, 38, 46),
			Enum.Material.Metal,
			m,
			true,
			false
		)
		makePart(
			"ArmRest",
			Vector3.new(0.28, 0.2, 1.5),
			cf * CFrame.new(x, 2.05, 0.05),
			Color3.fromRGB(40, 38, 46),
			Enum.Material.Metal,
			m,
			false,
			false
		)
	end
	m.Parent = parent
end

local function makePicnicTable(pos: Vector3, yawDeg: number, parent: Instance)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local m = Instance.new("Model")
	m.Name = "PicnicTable"
	makePart(
		"TableTop",
		Vector3.new(6.2, 0.32, 2.9),
		cf * CFrame.new(0, 2.3, 0),
		Color3.fromRGB(152, 106, 62),
		Enum.Material.WoodPlanks,
		m,
		true,
		false
	)
	for _, sz in { -2.1, 2.1 } do
		makePart(
			"TableBench",
			Vector3.new(6.2, 0.28, 1.05),
			cf * CFrame.new(0, 1.35, sz),
			Color3.fromRGB(138, 94, 54),
			Enum.Material.WoodPlanks,
			m,
			true,
			false
		)
	end
	for _, sx in { -2.2, 2.2 } do
		makePart(
			"TableLeg",
			Vector3.new(0.4, 2.3, 4.4),
			cf * CFrame.new(sx, 1.15, 0),
			Color3.fromRGB(98, 66, 40),
			Enum.Material.Wood,
			m,
			true,
			false
		)
	end
	m.Parent = parent
end

local function makeFoodTruck(pos: Vector3, yawDeg: number, accent: Color3, parent: Instance)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	if AssetHelper.TryCloneCustomAsset("FoodTruck", cf, parent) then
		return
	end
	local truck = Instance.new("Model")
	truck.Name = "FoodTruck"
	makePart(
		"Chassis",
		Vector3.new(14.2, 0.7, 6.4),
		cf * CFrame.new(0, 1.2, 0),
		Color3.fromRGB(48, 46, 52),
		Enum.Material.Metal,
		truck,
		true,
		false
	)
	makePart(
		"Body",
		Vector3.new(11.4, 6.1, 6.5),
		cf * CFrame.new(-1.2, 4.5, 0),
		Color3.fromRGB(240, 228, 208),
		Enum.Material.SmoothPlastic,
		truck,
		true,
		true
	)
	makePart(
		"Cab",
		Vector3.new(3.4, 4.8, 6.2),
		cf * CFrame.new(5.8, 3.85, 0),
		Color3.fromRGB(240, 228, 208),
		Enum.Material.SmoothPlastic,
		truck,
		true,
		true
	)
	makePart(
		"Stripe",
		Vector3.new(14.6, 1.15, 6.62),
		cf * CFrame.new(0.2, 2.55, 0),
		accent,
		Enum.Material.SmoothPlastic,
		truck,
		false,
		false
	)
	makePart(
		"RoofCap",
		Vector3.new(11.7, 0.45, 6.8),
		cf * CFrame.new(-1.2, 7.7, 0),
		Color3.fromRGB(218, 208, 192),
		Enum.Material.Metal,
		truck,
		false,
		false
	)
	makePart(
		"MenuSignFrame",
		Vector3.new(5.8, 1.7, 0.35),
		cf * CFrame.new(-1.2, 8.75, 2.1),
		Color3.fromRGB(44, 40, 48),
		Enum.Material.Metal,
		truck,
		false,
		false
	)
	makePart(
		"MenuSignFace",
		Vector3.new(5.2, 1.2, 0.4),
		cf * CFrame.new(-1.2, 8.75, 2.15),
		Color3.fromRGB(255, 218, 148),
		Enum.Material.Neon,
		truck,
		false,
		false
	)
	makePart(
		"ServingFrame",
		Vector3.new(7.2, 3.0, 0.35),
		cf * CFrame.new(-1.2, 4.6, 3.22),
		Color3.fromRGB(48, 42, 38),
		Enum.Material.Metal,
		truck,
		false,
		false
	)
	local glowWin = makePart(
		"ServingWindow",
		Vector3.new(6.6, 2.4, 0.25),
		cf * CFrame.new(-1.2, 4.6, 3.30),
		Color3.fromRGB(255, 224, 166),
		Enum.Material.Neon,
		truck,
		false,
		false
	)
	makePart(
		"Counter",
		Vector3.new(7.6, 0.28, 1.15),
		cf * CFrame.new(-1.2, 3.3, 3.8),
		Color3.fromRGB(168, 122, 76),
		Enum.Material.WoodPlanks,
		truck,
		false,
		false
	)
	for s = -2, 2 do
		makePart(
			"AwningStripe_" .. s,
			Vector3.new(1.48, 0.32, 2.4),
			cf * CFrame.new(-1.2 + s * 1.48, 6.0, 4.25) * CFrame.Angles(math.rad(16), 0, 0),
			if s % 2 == 0 then accent else Color3.fromRGB(248, 240, 226),
			Enum.Material.Fabric,
			truck,
			false,
			false
		)
	end
	makePart(
		"Windshield",
		Vector3.new(0.28, 2.1, 5.2),
		cf * CFrame.new(7.5, 4.9, 0),
		Color3.fromRGB(64, 78, 98),
		Enum.Material.Glass,
		truck,
		false,
		false
	)
	for _, hz in { -2.2, 2.2 } do
		makePart(
			"Headlight",
			Vector3.new(0.2, 0.55, 0.9),
			cf * CFrame.new(7.54, 2.4, hz),
			Color3.fromRGB(255, 242, 198),
			Enum.Material.Neon,
			truck,
			false,
			false
		)
	end
	for _, wx in { -4.4, 4.4 } do
		for _, wz in { -3.25, 3.25 } do
			local w = makePart(
				"Wheel",
				Vector3.new(0.85, 2.2, 2.2),
				cf * CFrame.new(wx, 1.1, wz) * CFrame.Angles(0, math.rad(90), 0),
				Color3.fromRGB(26, 26, 30),
				Enum.Material.Rubber,
				truck,
				false,
				false
			)
			w.Shape = Enum.PartType.Cylinder
			local rim = makePart(
				"Rim",
				Vector3.new(0.92, 1.1, 1.1),
				cf * CFrame.new(wx, 1.1, wz) * CFrame.Angles(0, math.rad(90), 0),
				Color3.fromRGB(186, 190, 198),
				Enum.Material.Metal,
				truck,
				false,
				false
			)
			rim.Shape = Enum.PartType.Cylinder
		end
	end
	local wl = Instance.new("PointLight")
	wl.Color = Color3.fromRGB(255, 212, 148)
	wl.Brightness = 1.35
	wl.Range = 20
	wl.Shadows = false
	wl.Parent = glowWin
	truck.Parent = parent
end

local function makeSpawnPlaza(parent: Instance)
	local plaza = Instance.new("Model")
	plaza.Name = "SpawnPlaza"
	local disc = makePart(
		"PlazaDisc",
		Vector3.new(0.35, 44, 44),
		CFrame.new(0, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(194, 182, 166),
		Enum.Material.Cobblestone,
		plaza,
		true,
		false
	)
	disc.Shape = Enum.PartType.Cylinder
	local innerRing = makePart(
		"InnerRing",
		Vector3.new(0.4, 18, 18),
		CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(132, 152, 108),
		Enum.Material.Grass,
		plaza,
		false,
		false
	)
	innerRing.Shape = Enum.PartType.Cylinder

	makePart(
		"PedestalBase",
		Vector3.new(10.5, 1.6, 10.5),
		CFrame.new(0, 1.0, 0),
		Color3.fromRGB(218, 204, 184),
		Enum.Material.Concrete,
		plaza,
		true,
		true
	)
	makePart(
		"PedestalMid",
		Vector3.new(7.4, 7.2, 7.4),
		CFrame.new(0, 5.4, 0),
		Color3.fromRGB(236, 222, 196),
		Enum.Material.Marble,
		plaza,
		true,
		true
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
			false,
			false
		)
	end
	makePart(
		"PedestalCap",
		Vector3.new(8.4, 1.2, 8.4),
		CFrame.new(0, 9.5, 0),
		Color3.fromRGB(214, 198, 174),
		Enum.Material.Marble,
		plaza,
		true,
		false
	)

	for i = 0, 15 do
		local angle = i * math.pi / 8
		makePart(
			"BrassInlay",
			Vector3.new(0.42, 0.12, 3),
			CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.55, 17),
			Color3.fromHex("EFBA78"),
			Enum.Material.Metal,
			plaza,
			false,
			false
		)
	end
	local starCenter = CFrame.new(0, 14.0, 0)
	local starCore = makePart(
		"StarCore",
		Vector3.new(3.4, 3.4, 1.6),
		starCenter,
		Color3.fromRGB(255, 206, 72),
		Enum.Material.Neon,
		plaza,
		false,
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
			false,
			false
		)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 210, 145)
	glow.Brightness = 2.2
	glow.Range = 36
	glow.Shadows = false
	glow.Parent = starCore

	for i, sp in
		{
			Vector3.new(0, 0.36, -15),
			Vector3.new(0, 0.36, 15),
			Vector3.new(-15, 0.36, 0),
			Vector3.new(15, 0.36, 0),
		}
	do
		local sl = Instance.new("SpawnLocation")
		sl.Name = "PlazaSpawn_" .. i
		sl.Size = Vector3.new(6, 0.4, 6)
		sl.CFrame = CFrame.new(sp)
		sl.Anchored = true
		sl.Neutral = true
		sl.CanCollide = true
		sl.Transparency = 0.72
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
	local plinthH = 9.5
	makePart(
		"Plinth",
		Vector3.new(size.X + 0.6, plinthH, size.Z + 0.6),
		cf * CFrame.new(0, plinthH * 0.5, 0),
		Color3.fromRGB(116, 108, 102),
		Enum.Material.Concrete,
		b,
		false,
		true
	)
	local upperH = math.max(12, size.Y - plinthH)
	makePart(
		"Body",
		Vector3.new(size.X, upperH, size.Z),
		cf * CFrame.new(0, plinthH + upperH * 0.5, 0),
		brickColor,
		Enum.Material.Brick,
		b,
		false,
		true
	)
	makePart(
		"MidLedge",
		Vector3.new(size.X + 1.2, 0.9, size.Z + 1.2),
		cf * CFrame.new(0, plinthH + 0.2, 0),
		Color3.fromRGB(142, 134, 126),
		Enum.Material.Concrete,
		b,
		false,
		false
	)
	makePart(
		"Cornice",
		Vector3.new(size.X + 1.8, 1.4, size.Z + 1.8),
		cf * CFrame.new(0, size.Y + 0.7, 0),
		Color3.fromRGB(92, 74, 64),
		Enum.Material.Concrete,
		b,
		false,
		false
	)
	makePart(
		"Parapet",
		Vector3.new(size.X + 0.6, 2.2, size.Z + 0.6),
		cf * CFrame.new(0, size.Y + 2.2, 0),
		brickColor,
		Enum.Material.Brick,
		b,
		false,
		false
	)
	makePart(
		"RoofVent1",
		Vector3.new(6.0, 2.8, 5.2),
		cf * CFrame.new(-size.X * 0.22, size.Y + 4.4, -2),
		Color3.fromRGB(108, 110, 116),
		Enum.Material.Metal,
		b,
		false,
		false
	)
	makePart(
		"RoofVent2",
		Vector3.new(4.2, 2.2, 4.0),
		cf * CFrame.new(size.X * 0.24, size.Y + 4.1, 3),
		Color3.fromRGB(94, 96, 102),
		Enum.Material.Metal,
		b,
		false,
		false
	)

	local floors = math.clamp(math.floor(upperH / 10), 2, 4)
	local cols = math.clamp(math.floor(size.X / 11), 3, 5)
	for f = 1, floors do
		local wy = plinthH + 5.5 + (f - 1) * ((upperH - 9) / math.max(1, floors - 1))
		for c = 1, cols do
			local wx = ((c - 0.5) / cols - 0.5) * (size.X - 6)
			local lit = (f * 3 + c) % 4 ~= 0
			makePart(
				"WinFrame",
				Vector3.new(5.0, 6.0, 0.55),
				cf * CFrame.new(wx, wy, size.Z * 0.5 + 0.08),
				Color3.fromRGB(52, 46, 44),
				Enum.Material.Metal,
				b,
				false,
				false
			)
			makePart(
				"WinGlass",
				Vector3.new(4.1, 4.9, 0.25),
				cf * CFrame.new(wx, wy, size.Z * 0.5 + 0.42),
				if lit then Color3.fromRGB(224, 186, 128) else Color3.fromRGB(48, 56, 72),
				Enum.Material.SmoothPlastic,
				b,
				false,
				false
			)
			makePart(
				"WinSill",
				Vector3.new(5.4, 0.45, 0.9),
				cf * CFrame.new(wx, wy - 3.1, size.Z * 0.5 + 0.35),
				Color3.fromRGB(142, 134, 126),
				Enum.Material.Concrete,
				b,
				false,
				false
			)
		end
	end
	for _, sx in { -size.X * 0.26, size.X * 0.26 } do
		makePart(
			"ShopFrame",
			Vector3.new(size.X * 0.34, 5.4, 0.45),
			cf * CFrame.new(sx, 3.6, size.Z * 0.5 + 0.25),
			Color3.fromRGB(44, 38, 36),
			Enum.Material.Metal,
			b,
			false,
			false
		)
		makePart(
			"ShopGlass",
			Vector3.new(size.X * 0.30, 4.6, 0.25),
			cf * CFrame.new(sx, 3.6, size.Z * 0.5 + 0.55),
			Color3.fromRGB(232, 198, 146),
			Enum.Material.SmoothPlastic,
			b,
			false,
			false
		)
	end
	makePart(
		"Awning",
		Vector3.new(size.X * 0.78, 0.75, 3.4),
		cf * CFrame.new(0, 7.6, size.Z * 0.5 + 1.55) * CFrame.Angles(math.rad(16), 0, 0),
		awningColor,
		Enum.Material.Fabric,
		b,
		false,
		false
	)
	b.Parent = parent
end

local function makeCrosswalk(pos: Vector3, vertical: boolean, parent: Instance)
	for i = -3, 3 do
		local offset = if vertical then Vector3.new(0, 0, i * 3.4) else Vector3.new(i * 3.4, 0, 0)
		local sz = if vertical then Vector3.new(12, 0.36, 1.8) else Vector3.new(1.8, 0.36, 12)
		makePart(
			"Crosswalk",
			sz,
			CFrame.new(pos + Vector3.new(0, 0.18, 0) + offset),
			Color3.fromRGB(224, 218, 206),
			Enum.Material.SmoothPlastic,
			parent,
			false,
			false
		)
	end
end

local function setupLighting()
	pcall(function()
		local lt = (Enum :: any).LightingTechnology
		if lt and lt.Future then
			(Lighting :: any).Technology = lt.Future
		end
	end)
	pcall(function()
		(Lighting :: any).LightingStyle = Enum.LightingStyle.Realistic
	end)

	Lighting.ClockTime = 17.8
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(95, 88, 112)
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 118, 138)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 195, 145)
	Lighting.EnvironmentDiffuseScale = 0.75
	Lighting.EnvironmentSpecularScale = 0.42
	Lighting.GlobalShadows = true

	for _, name in
		{ "CelebaAtmosphere", "CelebaBloom", "CelebaColor", "CelebaSunRays", "CelebaSunsetSky" }
	do
		local old = Lighting:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local sky = Instance.new("Sky")
	sky.Name = "CelebaSunsetSky"
	sky.CelestialBodiesShown = true
	sky.StarCount = 1200
	sky.SunAngularSize = 18
	sky.MoonAngularSize = 8
	sky.Parent = Lighting

	local atm = Instance.new("Atmosphere")
	atm.Name = "CelebaAtmosphere"
	atm.Density = 0.28
	atm.Offset = 0.15
	atm.Color = Color3.fromRGB(225, 185, 160)
	atm.Decay = Color3.fromRGB(110, 88, 125)
	atm.Glare = 0.25
	atm.Haze = 1.4
	atm.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "CelebaColor"
	cc.Brightness = 0.03
	cc.Contrast = 0.08
	cc.Saturation = 0.12
	cc.TintColor = Color3.fromRGB(255, 246, 238)
	cc.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "CelebaBloom"
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.35
	bloom.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Name = "CelebaSunRays"
	sunRays.Intensity = 0.08
	sunRays.Spread = 0.6
	sunRays.Parent = Lighting
end

function WorldService.Init()
	setupLighting()

	-- Сплошная земля 760×760 (верх Y = 0) + дальний горизонт 1300×1300 — НОЛЬ дыр!
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Size = Vector3.new(760, 3, 760)
		baseplate.CFrame = CFrame.new(0, -1.5, 0)
		baseplate.Anchored = true
		baseplate.CanCollide = true
		baseplate.Color = Color3.fromRGB(98, 92, 86)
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

	makePart(
		"SolidCityFoundation",
		Vector3.new(760, 3, 760),
		CFrame.new(0, -1.52, 0),
		Color3.fromRGB(94, 88, 82),
		Enum.Material.Concrete,
		decor,
		true,
		false
	)
	makePart(
		"OuterHorizonApron",
		Vector3.new(1300, 2, 1300),
		CFrame.new(0, -3.4, 0),
		Color3.fromRGB(68, 66, 72),
		Enum.Material.Slate,
		decor,
		true,
		false
	)

	-- Центральный брусчатый бульвар (ширина 84 studs: X = -42..+42)
	makePart(
		"CentralBoulevard",
		Vector3.new(84, 0.34, 344),
		CFrame.new(0, 0.17, 0),
		Color3.fromRGB(168, 152, 134),
		Enum.Material.Cobblestone,
		decor,
		true,
		false
	)

	-- Кольцевая дорога + боковые проезды (Z = ±60, ±180) прямо к боковым шлагбаумам парковок!
	local roadCol = Color3.fromRGB(58, 56, 60)
	makePart(
		"RoadNorth",
		Vector3.new(290, 0.32, 24),
		CFrame.new(0, 0.16, -180),
		roadCol,
		Enum.Material.Asphalt,
		decor,
		true,
		false
	)
	makePart(
		"RoadSouth",
		Vector3.new(290, 0.32, 24),
		CFrame.new(0, 0.16, 180),
		roadCol,
		Enum.Material.Asphalt,
		decor,
		true,
		false
	)
	makePart(
		"RoadWest",
		Vector3.new(24, 0.32, 384),
		CFrame.new(-126, 0.16, 0),
		roadCol,
		Enum.Material.Asphalt,
		decor,
		true,
		false
	)
	makePart(
		"RoadEast",
		Vector3.new(24, 0.32, 384),
		CFrame.new(126, 0.16, 0),
		roadCol,
		Enum.Material.Asphalt,
		decor,
		true,
		false
	)

	-- Асфальтовые проезды между плотами (для логичного заезда машин через боковой шлагбаум!)
	for _, z in { -60, 60 } do
		makePart(
			"SideDriveWest_" .. z,
			Vector3.new(78, 0.28, 22),
			CFrame.new(-80, 0.14, z),
			roadCol,
			Enum.Material.Asphalt,
			decor,
			true,
			false
		)
		makePart(
			"SideDriveEast_" .. z,
			Vector3.new(78, 0.28, 22),
			CFrame.new(80, 0.14, z),
			roadCol,
			Enum.Material.Asphalt,
			decor,
			true,
			false
		)
	end

	makeCrosswalk(Vector3.new(0, 0, -180), false, decor)
	makeCrosswalk(Vector3.new(0, 0, 180), false, decor)
	makeCrosswalk(Vector3.new(-126, 0, 0), true, decor)
	makeCrosswalk(Vector3.new(126, 0, 0), true, decor)

	makeSpawnPlaza(decor)
	require(script.Parent.Parent.Systems.SessionKit).street(
		decor,
		CFrame.new(-19, 0.34, -137) * CFrame.Angles(0, math.rad(38), 0)
	)

	-- 2 проработанных фудтрака и столики для пикника
	makeFoodTruck(Vector3.new(0, 0.16, -108), 18, Color3.fromRGB(204, 118, 62), decor)
	makePicnicTable(Vector3.new(-12, 0.16, -86), -12, decor)
	makePicnicTable(Vector3.new(12, 0.16, -86), 10, decor)

	makeFoodTruck(Vector3.new(0, 0.16, 108), 165, Color3.fromRGB(78, 134, 112), decor)
	makePicnicTable(Vector3.new(-12, 0.16, 86), 14, decor)
	makePicnicTable(Vector3.new(12, 0.16, 86), -10, decor)

	-- Деревья вдоль бульвара + гирлянды
	for _, z in { -140, -96, -46, 46, 96, 140 } do
		makeTree(Vector3.new(-28, 0.15, z), 1.0, decor, true)
		makeTree(Vector3.new(28, 0.15, z), 1.0, decor, true)
	end
	for _, z in { -140, -96, 96, 140 } do
		makeStringLightSpan(Vector3.new(-28, 9.6, z), Vector3.new(28, 9.6, z), decor)
	end

	-- Лавочки и фонари вдоль бульвара
	for _, z in { -118, -28, 28, 118 } do
		makeBench(Vector3.new(-35, 0.16, z), 90, decor)
		makeBench(Vector3.new(35, 0.16, z), -90, decor)
		makeStreetLamp(Vector3.new(-35, 0.16, z + 10), Vector3.new(1, 0, 0), decor)
		makeStreetLamp(Vector3.new(35, 0.16, z - 10), Vector3.new(-1, 0, 0), decor)
	end

	-- Проработанные кирпичные дома по всему внешнему периметру (вне дорог)
	local brickPalette = {
		Color3.fromRGB(148, 88, 66),
		Color3.fromRGB(134, 82, 64),
		Color3.fromRGB(160, 102, 78),
		Color3.fromRGB(120, 76, 60),
	}
	local awningPalette = {
		Color3.fromRGB(142, 46, 46),
		Color3.fromRGB(46, 98, 68),
		Color3.fromRGB(184, 142, 66),
		Color3.fromRGB(52, 68, 108),
	}
	for i, x in { -160, -104, -48, 8, 64, 120, 176 } do
		makeBrickFacade(
			Vector3.new(x, 0, -214),
			Vector3.new(48, 40 + (i % 3) * 8, 26),
			brickPalette[((i - 1) % #brickPalette) + 1],
			awningPalette[((i - 1) % #awningPalette) + 1],
			0,
			decor
		)
		makeBrickFacade(
			Vector3.new(x, 0, 214),
			Vector3.new(48, 42 + ((i + 1) % 3) * 8, 26),
			brickPalette[(i % #brickPalette) + 1],
			awningPalette[(i % #awningPalette) + 1],
			180,
			decor
		)
	end
	for i, z in { -152, -90, -28, 34, 96, 158 } do
		makeBrickFacade(
			Vector3.new(-168, 0, z),
			Vector3.new(54, 38 + (i % 3) * 9, 26),
			brickPalette[((i + 1) % #brickPalette) + 1],
			awningPalette[((i + 1) % #awningPalette) + 1],
			90,
			decor
		)
		makeBrickFacade(
			Vector3.new(168, 0, z),
			Vector3.new(54, 40 + ((i + 2) % 3) * 8, 26),
			brickPalette[((i + 2) % #brickPalette) + 1],
			awningPalette[((i + 2) % #awningPalette) + 1],
			-90,
			decor
		)
	end
end

return WorldService
