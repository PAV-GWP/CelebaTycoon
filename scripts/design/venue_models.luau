local r = require("@lune/roblox")
local fs = require("@lune/fs")
local I, V, C, A, E = r.Instance.new, r.Vector3.new, r.CFrame.new, r.CFrame.Angles, r.Enum
local ink, steel, gold, cyan, pink, wood, blue =
	"19192D", "78869A", "FFB800", "00BCD4", "DF337F", "8E623E", "302958"
local m
local function p(n, x, y, z, w, h, d, c, mat, angle, solid)
	local a = I("Part")
	a.Name = n
	a.Size = V(w, h, d)
	a.CFrame = C(x, y, z) * A(0, 0, angle or 0)
	a.Color = r.Color3.fromHex(c)
	a.Material = E.Material[mat or "SmoothPlastic"]
	a.Anchored = true
	a.CanCollide = solid == true
	a.CanTouch = false
	a.CastShadow = false
	a.TopSurface = E.SurfaceType.Smooth
	a.BottomSurface = E.SurfaceType.Smooth
	a.Parent = m
	return a
end
local function base(w, h, d, c, mat)
	local a = p("Foundation", 0, h / 2, 0, w, h, d, c, mat, 0, true)
	a.PivotOffset = C(0, -h / 2, 0)
	m.PrimaryPart = a
end
local function line(x, y, u, v, z, t, c, mat)
	p(
		"Brace",
		(x + u) / 2,
		(y + v) / 2,
		z,
		math.sqrt((u - x) ^ 2 + (v - y) ^ 2),
		t,
		t,
		c,
		mat or "Metal",
		math.atan2(v - y, u - x)
	)
end
local function screen(n, x, y, z, w, h)
	local a = p(n, x, y, z, w, h, 0.35, ink)
	local g = I("SurfaceGui")
	g.Name = "Display"
	g.Face = E.NormalId.Back
	g.CanvasSize = r.Vector2.new(w * 36, h * 36)
	g.LightInfluence = 0.45
	g.Parent = a
	if n == "ArtistSign" then
		local l = I("TextLabel")
		l.Name = "ArtistName"
		l.Size = r.UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = "CELEBA"
		l.TextScaled = true
		l.Font = E.Font.GothamBold
		l.TextColor3 = r.Color3.fromHex(gold)
		l.Parent = g
	else
		local count = math.floor(w * 1.5)
		for j = 1, count do
			local b = I("Frame")
			b.Name = "Bar_" .. j
			b.AnchorPoint = r.Vector2.new(0.5, 0.5)
			b.Position = r.UDim2.fromScale((j - 0.5) / count, 0.5)
			b.Size = r.UDim2.fromScale(
				0.68 / count,
				0.11 + 0.66 * math.abs(math.sin(j * 0.51)) * math.abs(math.cos(j * 0.31))
			)
			b.BackgroundColor3 =
				r.Color3.fromHex(({ cyan, pink, gold })[1 + math.floor(j * 3 / (count + 1))])
			b.BorderSizePixel = 0
			b.Parent = g
		end
	end
end
local function stage(k)
	local first = k == 1
	base(32, 0.3, 16, first and wood or ink, first and "WoodPlanks" or "Metal")
	for i = -3, 3 do
		p(
			"Stringer",
			i * 5,
			1.09,
			0,
			0.8,
			1.58,
			15.8,
			first and "68412D" or steel,
			first and "Wood" or "Metal"
		)
	end
	for i = 1, 8 do
		p(
			"Deck",
			0,
			2.04,
			i * 2 - 9,
			32,
			0.32,
			1.98,
			first and wood or "28293C",
			first and "WoodPlanks" or "Metal",
			0,
			true
		)
	end
	for i = 1, 3 do
		p(
			"Step",
			0,
			i * 0.275,
			8 + (0.5 * (4 - i)),
			8,
			i * 0.55,
			4 - i,
			first and wood or ink,
			first and "WoodPlanks" or "Metal",
			0,
			true
		)
	end
	if first then
		for _, s in { -1, 1 } do
			for j = 0, 7 do
				p("Picket", s * 15.8, 3.55, j * 1.3 - 7, 0.24, 2.7, 1.1, wood, "Wood")
			end
			for _, h in { 2.8, 4.35 } do
				p("Rail", s * 15.6, h, -2.45, 0.24, 0.24, 10.6, "67422B", "Wood")
			end
		end
		return
	end
	p("Backdrop", 0, 7, -7.7, 30, 9.6, 0.5, ink, "Fabric")
	for _, s in { -1, 1 } do
		p("Apron", 10 * s, 1.1, 7.91, 12, 1.56, 0.16, ink, "Metal")
		p("Edge", 10 * s, 1.67, 8.02, 11.9, 0.12, 0.1, k == 2 and steel or gold)
		for j = 0, 5 do
			line(s * (4 + j * 2), 0.4, s * (6 + j * 2), 1.77, 8.04, 0.11, steel)
		end
		if k == 2 then
			for i = 0, 4 do
				p("Flute", s * (10 + i), 6.95, -7.32, 0.42, 9, 0.26, blue)
			end
		else
			local x = 14 * s
			for _, dx in { -1, 1 } do
				p("Upright", x + dx, 8.2, 5, 0.29, 12, 0.32, steel, "Metal")
			end
			for i = 0, 5 do
				for _, dir in { -1, 1 } do
					line(x - dir, 2.2 + i * 2, x + dir, 4.2 + i * 2, 5, 0.15, steel)
				end
			end
			p("RearSupport", x, 8.2, -6, 0.6, 12, 0.6, steel, "Metal")
			if k >= 4 then
				screen("SideScreen", s > 0 and 10.8 or -10.8, 8, -6.8, 4, 9)
				for _, h in { 0.35, 3.3 } do
					p("CrowdRail", 10 * s, h, 12, 11, 0.23, 0.3, k == 5 and gold or steel, "Metal")
				end
				for i = 0, 10 do
					p("Baluster", s * (5 + i), 1.75, 12, 0.17, 3.3, 0.17, steel, "Metal")
				end
				for _, i in { 5, 15 } do
					p("Foot", i * s, 0.1, 12, 1, 0.2, 1.6, ink)
				end
			end
			if k == 5 then
				p("Pylon", x, 8.2, 3.8, 2.6, 12, 1.8, blue, "Metal")
				p("Ribbon", x, 8.2, 5.46, 0.27, 12, 0.15, gold, "Neon")
				for j = 0, 4 do
					p("Collar", x, 2.5 + j * 2.83, 4.2, 3, 0.4, 2.8, ink)
				end
			end
		end
	end
	if k >= 3 then
		p("Canopy", 0, 14.5, -0.5, 32, 0.6, 15, ink, "Metal")
		for _, h in { 12.5, 14.1 } do
			p("Chord", 0, h, 5, 28, 0.21, 0.26, steel, "Metal")
		end
		for i = -7, 6 do
			line(i * 2, 12.5, (i + 1) * 2, 14.1, 5, 0.14, steel)
			line(i * 2, 14.1, (i + 1) * 2, 12.5, 5, 0.14, steel)
		end
	end
	if k >= 4 then
		screen("LEDWall", 0, 7.7, -7, 16.6, 9)
	end
	if k == 5 then
		for i = -8, 7 do
			local a, b = i * math.pi / 16, (i + 1) * math.pi / 16
			for _, d in { 0, 0.48 } do
				line(
					15 * math.sin(a),
					14.7 + 6 * math.cos(a) + d,
					15 * math.sin(b),
					14.7 + 6 * math.cos(b) + d,
					5.6,
					0.56,
					d == 0 and blue or cyan,
					d == 0 and "Metal" or "Neon"
				)
			end
		end
		screen("ArtistSign", 0, 18.85, 5.92, 12, 3.2)
	end
end
local function studio(k)
	if k == 0 then
		base(3, 0.14, 2, wood, "Wood")
		for _, s in { -1, 1 } do
			line(s * 1.25, 0.14, 0, 2.7, 0.2, 0.18, steel)
			p("Capsule", s * 0.44, 4.05, 0, 0.38, 0.84, 0.55, steel, "Metal", s * -0.48)
		end
		p("Post", 0, 1.42, -0.42, 0.2, 2.6, 0.22, ink)
		p("Recorder", 0, 3.2, 0, 1.55, 1.25, 1.1, ink)
		p("Meter", 0, 3.4, 0.57, 1.2, 0.44, 0.05, cyan)
		for i = -1, 1 do
			p("Key", i * 0.42, 2.93, 0.58, 0.26, 0.2, 0.09, i == 0 and pink or steel)
		end
		return
	end
	local shed = k == 1
	local c = shed and wood or blue
	local mat = shed and "WoodPlanks" or "Metal"
	base(17, 0.4, 13, c, mat)
	p("Back", 0, 4.65, -6.3, 17, 8.5, 0.4, c, mat, 0, true)
	for _, s in { -1, 1 } do
		p("Wall", 8.3 * s, 4.65, 0, 0.4, 8.5, 12.4, c, mat, 0, true)
		for _, x in { 2.5, 8.25 } do
			p("Mullion", x * s, 4.65, 6.2, 0.45, 8.5, 0.45, ink, mat, 0, true)
		end
		p(
			"Window",
			5.4 * s,
			shed and 5 or 4.45,
			6.2,
			5.4,
			shed and 4 or 8,
			0.14,
			"589CB4",
			"Glass",
			0,
			true
		).Transparency =
			0.68
		if shed then
			for _, v in { { 1.7, 2.6 }, { 7.95, 1.9 } } do
				p("Siding", 5.4 * s, v[1], 6.2, 5.4, v[2], 0.38, wood, mat, 0, true)
			end
			p("Sill", 5.4 * s, 3, 6.25, 5.8, 0.24, 0.7, "53382E")
			p("Frame", 5.4 * s, 5, 6.3, 0.16, 4, 0.22, ink)
			line(0, 11, 9 * s, 8.8, 0, 0.45, ink)
			p("Pitch", 4.45 * s, 9.9, 0, 9.25, 0.48, 14.2, "563941", mat, -s * 0.242)
		else
			for j = 1, 6 do
				p(
					"Foam",
					s * (j + 1.4),
					5,
					-5.9,
					0.8,
					5,
					0.38,
					j % 2 == 0 and ink or "484069",
					"Fabric"
				)
			end
		end
	end
	p("Lintel", 0, 8.5, 6.2, 17, 0.8, 0.5, c, mat)
	p("Ceiling", 0, 9, 0, 17.5, 0.36, 13.5, ink)
	local a = p("Lamp", 0, 8.7, -1, 4, 0.22, 1, "FFC678", "Neon")
	local l = I("PointLight")
	l.Color = a.Color
	l.Range = 11
	l.Brightness = 0.7
	l.Shadows = false
	l.Parent = a
	local x = shed and 0 or -3
	p("MixerDesk", x, 3, -3, 8, 0.35, 3, "AF7953", "Wood")
	for _, s in { -1, 1 } do
		p("Leg", x + s * 3.5, 1.65, -3, 0.3, 2.5, 2.6, ink)
		p("Monitor", x + s * 3, 4.3, -3.7, 1.55, 2.25, 1.5, ink)
		for _, y in { 3.92, 4.93 } do
			p(
				"Driver",
				x + s * 3,
				y,
				-2.91,
				y == 3.92 and 0.85 or 0.39,
				y == 3.92 and 0.85 or 0.39,
				0.1,
				gold,
				nil,
				0.785
			)
		end
	end
	p("Console", x, 3.35, -2.8, 4, 0.35, 2.4, ink)
	for j = -4, 4 do
		p("Fader", x + j * 0.4, 3.55, -2.6, 0.08, 0.06, 1.4, steel)
		p(
			"Slider",
			x + j * 0.4,
			3.65,
			-2.6 + 0.45 * math.sin(j),
			0.26,
			0.15,
			0.21,
			j % 2 == 0 and cyan or pink
		)
	end
	if shed then
		return
	end
	p("Cornice", 0, 9.5, 0, 18, 0.65, 14, blue)
	p("Trim", 0, 9.42, 7.04, 17, 0.15, 0.1, cyan, "Neon")
	p("ChairPost", x, 1.2, 0, 0.45, 1.6, 0.45, steel)
	p("Seat", x, 2, 0, 2.6, 0.48, 2.4, ink, "Fabric")
	p("ChairBack", x, 3.37, 1, 2.6, 3, 0.45, blue, "Fabric")
	p("Booth", 2, 4.5, -3, 0.2, 8.2, 6, "5491B1", "Glass", 0, true).Transparency = 0.55
	p("BoothHeader", 5, 8, -0.1, 6, 0.8, 0.45, ink)
	p("MicBase", 5, 0.55, -3, 1.7, 0.3, 1.7, ink)
	p("Stand", 5, 2.8, -3, 0.15, 4.2, 0.15, steel)
	p("Mic", 5, 5, -3, 0.56, 1, 0.6, gold, "Metal", 0.3)
end
for name, fn in { Stage = stage, Studio = studio } do
	for i = name == "Stage" and 1 or 0, name == "Stage" and 5 or 2 do
		m = I("Model")
		m.Name = name .. "_" .. i
		fn(i)
		local path = "assets/CustomAssets/Upgrades/" .. name .. "/" .. m.Name .. ".rbxmx"
		fs.writeFile(path, r.serializeModel({ m }, true))
		local b = r.deserializeModel(fs.readFile(path))[1]
		assert(
			b.Name == m.Name
				and b.PrimaryPart
				and (b.PrimaryPart.CFrame * b.PrimaryPart.PivotOffset).Position.Magnitude < 0.001
		)
		local n = 0
		for _, a in b:GetDescendants() do
			if a.ClassName == "Part" then
				assert(a.Anchored and not a.CastShadow and a.Shape == E.PartType.Block)
				n += 12
			else
				assert(
					({ SurfaceGui = true, Frame = true, PointLight = true, TextLabel = true })[a.ClassName]
				)
			end
		end
		print(b.Name, n)
		assert(n < 2500)
	end
end
