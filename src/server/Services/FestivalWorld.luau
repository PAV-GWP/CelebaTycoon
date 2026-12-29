--!strict
local Rep = game:GetService("ReplicatedStorage")
local Decor = require(Rep.Shared.Systems.FestivalDecor)
local Dusk = require(Rep.Shared.Systems.DuskLighting)
local AssetHelper = require(Rep.Shared.Systems.AssetHelper)
local FestivalWorld = {}
local V, F, C, part = Vector3.new, CFrame.new, Color3.fromHex, Decor.part
local neon, metal = Enum.Material.Neon, Enum.Material.Metal
local cream, ink = C("FFDCAF"), C("34323F")

local function mast(parent: Instance, x: number, z: number)
	local base = V(x, 0.1, z)
	local toward = (V(0, 0, z * 0.6) - base).Unit
	local top = base + V(0, 28, 0)
	part(parent, "Mast base", V(2.5, 0.8, 2.5), F(base + V(0, 0.4, 0)), ink, Enum.Material.Concrete)
	for _, dx in { -0.5, 0.5 } do
		for _, dz in { -0.5, 0.5 } do
			local offset = V(dx, 0, dz)
			Decor.rod(parent, base + offset, top + offset, 0.13, ink)
		end
	end
	for i = 1, 7 do
		local y = i * 3.5
		local d = if i % 2 == 0 then 1 else -1
		Decor.rod(parent, base + V(d * 0.5, y, -0.5), base + V(-d * 0.5, y + 3.5, -0.5), 0.11, ink)
	end
	local lampCF = CFrame.lookAt(top, top + toward * 0.65 + V(0, -0.74, 0))
	local lamp = part(parent, "Floodlight", V(2.65, 0.8, 0.55), lampCF, ink, metal)
	part(parent, "Floodlight lens", V(2.35, 0.48, 0.13), lampCF * F(0, 0, -0.3), cream, neon)
	local light = Instance.new("SpotLight")
	light.Angle, light.Range, light.Brightness, light.Shadows = 105, 53, 1.12, false
	light.Color, light.Face, light.Parent = cream, Enum.NormalId.Front, lamp
	local a = Instance.new("Attachment")
	a.Position, a.Parent = V(0, 0, -0.45), lamp
	local target =
		part(parent, "Beam target", V(0.1, 0.1, 0.1), F(top + toward * 14 + V(0, -24, 0)), ink)
	target.Transparency = 1
	local b = Instance.new("Attachment")
	b.Parent = target
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1, beam.FaceCamera = a, b, true
	beam.Width0, beam.Width1, beam.LightEmission = 0.55, 11, 0.30
	beam.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0.78),NumberSequenceKeypoint.new(0.40,0.9),NumberSequenceKeypoint.new(1,1)})
	beam.Color, beam.Parent = ColorSequence.new(cream), lamp
end

local function truck(parent: Instance, place: CFrame, accent: Color3, title: string)
	if AssetHelper.TryCloneCustomAsset("FoodTruck", place, parent) then
		return
	end
	local model = Instance.new("Model")
	model.Name, model.Parent = title, parent
	local function p(
		name: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		col: Color3,
		mat: Enum.Material?,
		tilt: number?
	): Part
		return part(
			model,
			name,
			V(sx, sy, sz),
			place * F(x, y, z) * CFrame.Angles(tilt or 0, 0, 0),
			col,
			mat
		)
	end
	p("Chassis", 0, 1.08, 0, 14.4, 0.65, 5.9, ink, metal)
	p("Lower enamel", -0.6, 2.1, 0, 12.4, 1.6, 5.8, accent)
	p("Floor", -1.45, 3.05, 0, 9.3, 0.32, 5.8, cream)
	p("Back shell", -1.45, 4.6, -2.77, 9.5, 3.3, 0.25, cream)
	p("Rear shell", -5.99, 4.65, 0, 0.35, 3.2, 5.6, cream)
	p("Galley divider", 3.1, 4.55, 0, 0.28, 3.05, 5.7, cream)
	p("Roof", -1.43, 6.21, 0, 9.6, 0.43, 5.85, cream)
	p("Roof cap", -1.43, 6.46, 0, 9.15, 0.18, 5.48, cream)
	p("Cab hood", 5.04, 3.15, 0, 4.05, 1.22, 5.55, accent)
	p("Cab glass", 4.34, 4.69, 0, 2.44, 1.84, 5.2, C("45516B"), Enum.Material.Glass)
	p("Cab top", 4.21, 5.78, 0, 2.72, 0.24, 5.45, cream)
	p("Counter", -1.45, 3.16, 2.88, 8.15, 0.35, 1.16, C("845743"), Enum.Material.Wood)
	p("Galley light", -1.45, 5.92, 1.85, 7.3, 0.08, 0.1, cream, neon)
	for i = 1, 10 do
		p(
			"Awning stripe",
			-5.73 + (i - 1) * 0.94,
			5.72,
			3.65,
			0.945,
			0.12,
			2.13,
			if i % 2 == 0 then cream else accent,
			nil,
			0.20
		)
	end
	for _, z in { -2.89, 2.89 } do
		for _, x in { -4.38, 4.59 } do
			local tire = p("Rubber tire", x, 1.03, z, 0.57, 2.06, 2.06, ink, Enum.Material.Rubber)
			tire.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
			tire.Shape = Enum.PartType.Cylinder
			local hub = p(
				"Wheel hub",
				x,
				1.03,
				z + math.sign(z) * 0.31,
				0.12,
				0.89,
				0.89,
				C("C4B9A5"),
				metal
			)
			hub.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
			hub.Shape = Enum.PartType.Cylinder
		end
		p("Head lamp", 7.09, 2.87, z * 0.81, 0.08, 0.30, 0.52, cream, neon)
		p("Tail lamp", -7.23, 1.96, z * 0.81, 0.08, 0.25, 0.48, C("FF466B"), neon)
	end
	local sign = p("Menu name", -1.45, 6.99, 1.7, 5.8, 0.92, 0.18, ink)
	Decor.sign(sign, title, cream)
	for i = 1, 4 do
		p(
			"Cup",
			-3.3 + i * 0.38,
			3.46,
			2.93,
			0.21,
			0.29,
			0.21,
			if i % 2 == 0 then cream else C("D3A274")
		)
	end
	p("Espresso machine", 1.33, 3.84, -1.95, 1.35, 1.22, 0.95, C("554A51"), metal)
	p("Espresso trim", 1.33, 4.12, -1.43, 1.29, 0.18, 0.1, C("DBC8B3"), metal)
end

function FestivalWorld.start(city: Instance)
	if city:FindFirstChild("FestivalGroundworks") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "FestivalGroundworks", city
	local ground = part(
		folder,
		"Foundation",
		V(800, 2.9, 800),
		F(0, -1.5, 0),
		C("777583"),
		Enum.Material.Concrete
	)
	ground.CanCollide, ground.CanQuery = true, true
	for _, x in { -39, 39 } do
		for _, z in { -152, -64, 64, 152 } do
			mast(folder, x, z)
		end
	end
	truck(folder, F(11, 0, -103) * CFrame.Angles(0, math.rad(166), 0), C("C45572"), "ENCORE CAFE")
	truck(folder, F(-11, 0, 103) * CFrame.Angles(0, math.rad(-14), 0), C("5E9AA8"), "SODA CLUB")
	for _, old in city:GetChildren() do
		if old:IsA("SpawnLocation") then
			old.Enabled = false
		end
	end
	for i, point in { V(11, 0.2, 11), V(-11, 0.2, 11), V(11, 0.2, -11), V(-11, 0.2, -11) } do
		local pad = Instance.new("SpawnLocation")
		pad.Name, pad.Size, pad.CFrame = "FestivalSpawn_" .. i, V(5.5, 0.25, 5.5), F(point)
		pad.Transparency, pad.Anchored, pad.CanCollide, pad.CastShadow = 1, true, false, false
		pad.Neutral, pad.Duration, pad.Parent = true, 0, folder
	end
	for _, d in city:GetDescendants() do
		Dusk.tune(d)
		if d:IsA("BasePart") then
			d.CastShadow = false
			if
				d:FindFirstAncestor("SkylineLandmarks")
				or d:FindFirstAncestor("SkyTraffic")
				or d.Name:lower():find("foliage")
				or d.Name:lower():find("garland")
			then
				d.CanCollide, d.CanTouch, d.CanQuery = false, false, false
			end
		end
		if d:IsA("Light") then
			d.Shadows = false
		end
	end
	local material = game:GetService("MaterialService")
	-- The flag is not writable at runtime in some Studio versions.
	pcall(function()
		(material :: any).Use2022Materials = true
	end)
end
return FestivalWorld
