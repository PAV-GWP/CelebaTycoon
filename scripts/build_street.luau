--!strict
-- Original street furniture. Rebuild with lune run scripts/build_street.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local cf, v, r = rb.CFrame.new, rb.Vector3.new, rb.CFrame.Angles
local ink, brass, wood, leaf = "243C42", "DA995B", "B46840", "33816E"
local function model(name: string, build: (any) -> ())
	local m = rb.Instance.new("Model")
	m.Name = name
	local function part(
		n: string,
		c: any,
		s: any,
		color: string,
		solid: boolean?,
		shape: string?,
		mat: string?
	)
		local p = rb.Instance.new("Part")
		p.Name = n
		p.CFrame = c
		p.Size = s
		p.Color = rb.Color3.fromHex(color)
		p.Shape = rb.Enum.PartType[shape or "Block"]
		p.Material = rb.Enum.Material[mat or "SmoothPlastic"]
		p.Anchored = true
		p.CanCollide = solid or false
		p.CanQuery = solid or false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = m
		return p
	end
	build(part)
	local origin = part("GroundPivot", cf(0, 0.05, 0), v(0.1, 0.1, 0.1), ink)
	origin.Transparency = 1
	m.PrimaryPart = origin
	local bytes = rb.serializeModel({ m }, true)
	local verify = rb.deserializeModel(bytes)[1]
	for _, o in verify:GetDescendants() do
		assert(o:IsA("Part") or o:IsA("PointLight"), "Unexpected object in furniture")
	end
	fs.writeFile("assets/CustomAssets/" .. name .. ".rbxmx", bytes)
	print(name, #verify:GetDescendants())
end
model("Bench", function(part)
	for _, x in { -2.25, 2.25 } do
		for _, z in { -0.7, 0.7 } do
			part("Leg", cf(x, 0.73, z), v(0.26, 1.46, 0.28), ink, true)
		end
		part("Arm", cf(x, 2, 0), v(0.23, 0.18, 2.15), brass)
		part("Rail", cf(x, 1.25, 0), v(0.32, 0.23, 2), ink)
		part("Brace", cf(x, 2.22, -0.92) * r(-0.14, 0, 0), v(0.22, 2.2, 0.22), ink)
		part("Rest", cf(x, 1.68, 0.74), v(0.21, 0.72, 0.21), ink)
	end
	for i = -1, 1 do
		part("Seat", cf(0, 1.46, i * 0.61), v(5.85, 0.19, 0.56), wood, true, nil, "Wood")
		part(
			"Back",
			cf(0, 2.55 + i * 0.52, -0.76 - i * 0.07) * r(-0.14, 0, 0),
			v(5.85, 0.46, 0.17),
			if i == 1 then brass else wood,
			true,
			nil,
			"Wood"
		)
	end
end)
model("Lamp", function(part)
	local function turn(y: number, h: number, w: number, col: string, mat: string?)
		return part(
			"Turned",
			cf(0, y, 0) * r(0, 0, math.pi / 2),
			v(h, w, w),
			col,
			y < 8,
			"Cylinder",
			mat
		)
	end
	turn(0.17, 0.34, 1.65, ink)
	turn(0.98, 1.4, 0.95, ink)
	turn(1.7, 0.2, 1.05, brass)
	turn(5.85, 8.2, 0.36, ink)
	turn(9.7, 0.32, 0.72, brass)
	turn(10, 0.33, 1.55, ink)
	local lens = turn(11, 1.8, 1.31, "FFDA9D", "Neon")
	turn(12, 0.23, 2, ink)
	turn(12.22, 0.28, 1.38, brass)
	turn(12.5, 0.4, 0.45, ink)
	for _, x in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			part("Cage", cf(x, 11, z), v(0.095, 1.85, 0.095), ink)
		end
	end
	local l = rb.Instance.new("PointLight")
	l.Range = 22
	l.Brightness = 1.25
	l.Color = rb.Color3.fromHex("FFE1B1")
	l.Shadows = false
	l.Parent = lens
end)
model("Tree", function(part)
	part("Pot", cf(0, 0.7, 0), v(4.5, 1.4, 4.5), ink, true)
	part("Rim", cf(0, 1.42, 0), v(4.65, 0.18, 4.65), brass)
	part("Hedge", cf(0, 1.78, 0), v(4.32, 0.66, 4.32), leaf)
	part("Trunk", cf(0, 5, 0), v(1.05, 7, 1.05), "79503F", true, nil, "Wood")
	for i = 1, 5 do
		local a = i * math.pi * 0.4
		part(
			"Branch",
			cf(0, 6.8, 0) * r(0, a, 0) * cf(1, 0, 0) * r(0, 0, 0.7),
			v(3.2, 0.51, 0.51),
			"79503F"
		)
		part(
			"Crown",
			cf(math.cos(a) * 2.65, 8.8 + i % 2, -math.sin(a) * 2.65) * r(0.2, a, 0.25),
			v(5.6, 6.4, 5.6),
			if i % 2 == 0 then "57915A" else "39825E",
			false,
			"Ball"
		)
	end
	part("Crown", cf(0, 12, 0), v(7.5, 7.2, 7.5), "7DAB58", false, "Ball")
end)
