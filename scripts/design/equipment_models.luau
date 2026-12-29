local R = require("@lune/roblox")
local fs = require("@lune/fs")
local I, C, V, A, E = R.Instance.new, R.CFrame.new, R.Vector3.new, R.CFrame.Angles, R.Enum
local ink, black, steel, slate, wood, cream =
	"1D164A", "141423", "858399", "38364E", "9D6041", "FAD5A0"
local amber, cyan, pink, mint = "C58E47", "309FC1", "BE3877", "2FB775"
local gold = "FFB800"
local base = "assets/CustomAssets/Upgrades/"
local m, g, folder
local function obj(k, n, parent)
	local o = I(k)
	o.Name = n
	o.Parent = parent
	return o
end
local function part(n, x, y, z, w, h, d, c, mat, rot)
	local p = obj("Part", n, g)
	p.Size = V(w, h, d)
	p.CFrame = C(x, y, z) * (rot or C())
	p.Color = R.Color3.fromHex(c)
	p.Material = E.Material[mat or "SmoothPlastic"]
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = E.SurfaceType.Smooth
	p.BottomSurface = E.SurfaceType.Smooth
	return p
end
local function attach(p, n, cf)
	local a = obj("Attachment", n, p)
	a.CFrame = cf or C()
	return a
end
local function group(n)
	g = obj("Model", n, m)
end
local function start(branch, n)
	folder = base .. branch .. "/"
	if not fs.isDir(folder) then
		fs.writeDir(folder)
	end
	m = I("Model")
	m.Name = n
	g = m
	local p = part("Root", 0, 0, 0, 0.05, 0.05, 0.05, ink)
	p.Transparency = 1
	m.PrimaryPart = p
end
local function save()
	local bytes = R.serializeModel({ m }, true)
	local t = R.deserializeModel(bytes)[1]
	assert(t.PrimaryPart.CFrame == C())
	local count, lo, hi = 0, V(999, 999, 999), V(-999, -999, -999)
	for _, p in t:GetDescendants() do
		if p:IsA("Part") then
			assert(
				p.Anchored
					and not p.CastShadow
					and not p.CanCollide
					and not p.CanTouch
					and not p.CanQuery
			)
			assert(p.Shape == E.PartType.Block)
			if p.Material == E.Material.Neon then
				assert(math.max(p.Color.R, p.Color.G, p.Color.B) <= 0.78)
			end
			count += 1
			if p ~= t.PrimaryPart then
				for _, x in { -1, 1 } do
					for _, y in { -1, 1 } do
						for _, z in { -1, 1 } do
							local v = p.CFrame * (p.Size * V(x, y, z) * 0.5)
							lo = lo:Min(v)
							hi = hi:Max(v)
						end
					end
				end
			end
		else
			assert(
				table.find(
					{ "Model", "PointLight", "Attachment", "SurfaceGui", "TextLabel" },
					p.ClassName
				),
				p.ClassName
			)
		end
	end
	assert(lo.Y > -0.001, t.Name .. " " .. tostring(lo))
	assert(
		count * 12
			< (if t.Name == "Car_1" then 2000 elseif t.Name == "BarrierGate" then 800 else 2500)
	)
	print(t.Name, count, count * 12, lo, hi)
	fs.writeFile(folder .. m.Name .. ".rbxmx", bytes)
end
local function disc(n, x, y, z, d, t, c, mat)
	for i = 0, 1 do
		part(n, x, y, z, d * 0.765, d * 0.765, t + i * 0.012, c, mat, A(0, 0, i * math.pi / 4))
	end
end
local function speaker(x, y, z, w, h, c)
	part("Cabinet", x, y, z, w, h, 1.8, slate)
	part("Baffle", x, y, z + 0.92, w - 0.16, h - 0.16, 0.09, black)
	local d = math.min(w, h) * 0.88
	disc("Surround", x, y, z + 1, d, 0.09, steel)
	disc("Cone", x, y, z + 1.06, d * 0.88, 0.09, slate)
	disc("Cap", x, y, z + 1.12, d * 0.37, 0.08, black)
	part("Badge", x, y - h * 0.414, z + 1.01, 0.36, 0.1, 0.07, c)
end
for l = 1, 5 do
	start("MicSound", "MicSound_" .. l)
	group("MicStand")
	part("Foot", 0, 0.06, 2, 1.16, 0.12, 0.87, black)
	part("Pole", 0, 2.1, 2, 0.105, 4, 0.105, steel, "Metal")
	part("Clutch", 0, 2.6, 2, 0.17, 0.42, 0.17, black)
	part("Mic", 0, 4.14, 2, 0.27, 0.25, 0.84, black, nil, A(0.25, 0, 0))
	part("Grille", 0, 4.27, 1.57, 0.38, 0.38, 0.42, steel, "Metal", A(0.25, 0, 0))
	part("Band", 0, 4.2, 1.82, 0.31, 0.3, 0.1, gold, nil, A(0.25, 0, 0))
	for _, s in { -1, 1 } do
		group(if s < 0 then "Left" else "Right")
		local x = s * 12
		if l < 4 then
			local k = ({ 1, 2, 3 })[l]
			for j = 1, k do
				local y = (j - 0.5) * 3
				speaker(x, y, 3, 3, 3, amber)
				if l == 3 then
					for i = -2, 2 do
						part("Guard", x + i * 0.48, y, 4.21, 0.06, 2.88, 0.08, steel, "Metal")
					end
				end
			end
			for _, u in { -1, 1 } do
				part(
					"Rail",
					x + u * 1.56,
					1.5 * k,
					3,
					0.14,
					3 * k,
					1.95,
					if l == 1 then wood else steel,
					"Metal"
				)
			end
			part("Horn", x, k * 3 + 0.4, 3, 3, 0.8, 1.8, black)
			part("Waveguide", x, k * 3 + 0.4, 3.91, 2.4, 0.32, 0.06, slate)
		else
			part("Mast", s * 13.8, 6, 2, 0.3, 12, 0.36, steel, "Metal")
			part("Cantilever", s * 12, 11.8, 2, 3.9, 0.4, 0.45, steel, "Metal")
			part("Brace", s * 13, 11.1, 2, 0.2, 2.25, 0.25, steel, "Metal", A(0, 0, s * 0.785))
			for a = 1, l - 3 do
				local xx = s * (if l == 4 then 12 else 9.4 + a * 1.62)
				part("Rigging", xx, 11.33, 2, 0.13, 0.8, 0.14, steel, "Metal")
				for j = 1, 5 do
					local p = j - 1
					local z = 2 - 0.065 * p * p
					local y = 10.4 - 1.23 * p
					local rot = A(0.105 * p, 0, 0)
					part(
						"LineArray",
						xx,
						y,
						z,
						if l == 4 then 2.7 else 1.53,
						1.15,
						1.35,
						black,
						nil,
						rot
					)
					part(
						"Mesh",
						xx,
						y + 0.075 * p,
						z - 0.05 + 0.72,
						if l == 4 then 2.45 else 1.31,
						0.86,
						0.12,
						slate,
						"DiamondPlate",
						rot
					)
					part("Pin", xx, y - 0.4 + 0.075 * p, z + 0.88, 0.45, 0.08, 0.08, amber)
				end
			end
			if l == 5 then
				for j = 1, 4 do
					local xx = s * (2.1 + j * 2.65)
					speaker(xx, 1.28, 3.4, 2.65, 2.56, cyan)
					part(
						"PulseLED",
						xx,
						2.49,
						4.43,
						2.53,
						0.1,
						0.13,
						if j % 2 == 0 then amber else cyan,
						"Neon"
					)
				end
			else
				speaker(x, 1.5, 3.5, 3, 3, cyan)
			end
		end
		if l >= 2 then
			for _, xx in { 3, 7 } do
				part("Monitor", s * xx, 0.518, 5.9, 2.1, 0.68, 1.24, black, nil, A(0.32, 0, 0))
				part(
					"MonitorGrille",
					s * xx,
					0.868,
					6,
					1.91,
					0.1,
					1.05,
					slate,
					"DiamondPlate",
					A(0.32, 0, 0)
				)
			end
		end
	end
	if l >= 4 then
		group("DJBooth")
		part("Desk", 0, 1.35, -3, 6, 2.7, 2.2, ink)
		part("Controller", 0, 2.84, -3, 6.4, 0.28, 2.5, black)
		for _, s in { -1, 1 } do
			part("Platter", s * 1.86, 3, -3, 1.7, 0.1, 1.7, slate, nil, A(0, 0.785, 0))
			part("Vinyl", s * 1.86, 3.06, -3, 1.21, 0.08, 1.21, black)
			part("Hub", s * 1.86, 3.13, -3, 0.43, 0.06, 0.43, cyan)
			for i = 1, 3 do
				part("Fader", s * 0.22 * i, 3.07, -3 + 0.24 * (i % 2), 0.15, 0.18, 0.44, cream)
			end
		end
		for i = -5, 5 do
			part(
				"Meter",
				i * 0.44,
				1.3,
				-1.86,
				0.24,
				0.55 + (i + 5) % 4 * 0.38,
				0.1,
				if i % 2 == 0 then cyan else pink,
				"Neon"
			)
		end
	end
	save()
end
for l = 1, 5 do
	start("LightsFX", "LightsFX_" .. l)
	group("LightingBar")
	for _, s in { -1, 1 } do
		part("Foot", s * 14.75, 0.12, 6.6, 1.15, 0.24, 1, slate)
		part("Pole", s * 14.75, 4.95, 6.6, 0.24, 9.9, 0.24, steel, "Metal")
		part("BackPole", s * 14.75, 4.6, -4.8, 0.2, 9.2, 0.2, steel, "Metal")
		part("Cord", s * 14.75, 9.2, 0.9, 0.09, 0.09, 11.4, black)
		for j = 0, 5 do
			part("Lantern", s * 14.75, 9.02, j * 2 - 4, 0.24, 0.34, 0.24, amber, "Neon")
		end
	end
	part("Bar", 0, 9.85, 6.6, 29.8, 0.3, 0.34, slate, "Metal")
	for j = -4, 3 do
		local y = 9.18 + 0.16 * math.abs(j + 0.5)
		part(
			"Cord",
			3.68 * (j + 0.5),
			y,
			6.6,
			3.7,
			0.07,
			0.07,
			black,
			nil,
			A(0, 0, if j < 0 then -0.0435 else 0.0435)
		)
		part("Lantern", 3.68 * (j + 0.5), y - 0.16, 6.6, 0.22, 0.29, 0.22, amber, "Neon")
	end
	for i, x in { -8, 0, 8 } do
		part("Bracket", x, 9, 6.6, 0.22, 1.52, 0.23, steel)
		local p = part("PAR", x, 8.05, 6.6, 1.04, 1.04, 1.38, black, "Metal", A(0.54, 0, 0))
		local q = part("Lens", 0, 0, 0, 0.87, 0.87, 0.08, amber, "Neon")
		q.CFrame = p.CFrame * C(0, 0, 0.72)
		attach(q, "PAR_" .. i, C(0, 0, 0.05) * A(0, math.pi, 0))
	end
	if l >= 2 then
		for i, x in { -11, -4, 4, 11 } do
			group("MovingHead_" .. i)
			part("Drop", x, 9.23, 6.6, 0.26, 1.04, 0.3, steel)
			part("Socket", x, 8.72, 6.6, 1.6, 0.38, 0.89, ink)
			for _, s in { -1, 1 } do
				part("Yoke", x + s * 0.71, 8.04, 6.6, 0.21, 1.1, 0.42, slate)
			end
			local p = part("Head", x, 7.63, 6.6, 1.16, 1.19, 1.57, black, "Metal", A(0.26, 0, 0))
			local q =
				part("Lens", 0, 0, 0, 0.95, 0.95, 0.12, if i % 2 == 0 then cyan else pink, "Neon")
			q.CFrame = p.CFrame * C(0, 0, 0.83)
			attach(q, "Beam_" .. i, C(0, 0, 0.07) * A(0, math.pi, 0))
		end
	end
	for k = 3, l do
		local kind = ({ "Smoke", "Spark", "Flame" })[k - 2]
		local c = ({ cyan, amber, pink })[k - 2]
		group(kind .. "Jets")
		for i, x in { -10, -4, 4, 10 } do
			x += 1.02 * (k - 4)
			part("Unit", x, 0.38, 7.39, 0.93, 0.76, 0.98, if k == 3 then slate else black, "Metal")
			part("Status", x, 0.47, 7.9, 0.58, 0.11, 0.08, c, "Neon")
			part("Lip", x, 0.81, 7.39, 0.65, 0.13, 0.65, steel, "Metal")
			local q = part("Nozzle", x, 0.9, 7.39, 0.44, 0.12, 0.44, black)
			attach(q, kind .. "_" .. i, C(0, 0.07, 0))
		end
	end
	if l == 5 then
		for i, s in { -1, 1 } do
			part("Emitter", s * 13, 9.36, 6.98, 1.3, 0.73, 0.77, black)
			local p = part(
				"Slit",
				s * 13,
				9.34,
				7.4,
				0.94,
				0.13,
				0.12,
				if s == 1 then cyan else pink,
				"Neon"
			)
			attach(p, "Laser_" .. i, C(0, 0, 0.08) * A(0, math.pi - s * 0.5, 0))
			part("LaunchCradle", s * 13, 0.29, 7.3, 1, 0.58, 0.96, slate)
			local q = part(
				"Cannon",
				s * 13,
				1.2,
				7.3,
				0.63,
				1.58,
				0.65,
				ink,
				"Metal",
				A(0.26, 0, s * 0.32)
			)
			attach(q, "Confetti_" .. i, C(0, 0.81, 0))
		end
	end
	save()
end
local function sign(p, name, txt, c)
	local gui = obj("SurfaceGui", "Display", p)
	gui.Face = E.NormalId.Back
	gui.LightInfluence = 0.24
	gui.CanvasSize = R.Vector2.new(p.Size.X * 70, p.Size.Y * 70)
	local label = obj("TextLabel", name, gui)
	label.Size = R.UDim2.fromScale(0.94, 0.88)
	label.Position = R.UDim2.fromScale(0.03, 0.06)
	label.BackgroundTransparency = 1
	label.TextColor3 = R.Color3.fromHex(c)
	label.TextScaled = true
	label.Font = E.Font.GothamBold
	label.Text = txt
end
for l = 1, 5 do
	start("Promo", "Promo_" .. l)
	group("Booth")
	local trim = if l == 1 then wood else ink
	part("Base", 0, 1.75, 0, 7.4, 3.5, 5.6, wood, "WoodPlanks")
	part("Plinth", 0, 0.22, 0, 7.6, 0.44, 5.8, black)
	part("Panel", 0, 1.85, 2.85, 6.6, 2.35, 0.17, trim)
	for i = -4, 4 do
		part("Flute", i * 0.7, 1.85, 2.96, 0.14, 2, 0.1, if l == 1 then cream else steel)
	end
	part("BackWall", 0, 5.52, -2.62, 7.2, 4.1, 0.3, wood, "WoodPlanks")
	for _, s in { -1, 1 } do
		for _, z in { -2.6, 2.55 } do
			part("Post", s * 3.48, 5.5, z, 0.38, 4.22, 0.39, trim)
		end
		part("Window", s * 3.48, 5.52, 0, 0.1, 4, 4.8, "799EB8", "Glass").Transparency = 0.55
		part("Mullion", s * 3.48, 5.5, 0, 0.18, 4, 0.21, trim)
		part("Shelf", s * 2.15, 5, -2.03, 2.5, 0.15, 0.93, cream)
		for j = -1, 1 do
			part(
				"Tickets",
				s * 2.15 + 0.57 * j,
				5.4,
				-2.02,
				0.52,
				0.65,
				0.56,
				({ pink, gold, cyan })[j + 2]
			)
		end
	end
	local counter = part("BoothCounter", 0, 3.7, 2.6, 7.8, 0.45, 2.2, cream, "Wood")
	attach(counter, "CashAnchor", C(0, 0.225, 0))
	part("Cord", 0, 7, 0, 0.09, 1, 0.09, black)
	local lamp = part("Lamp", 0, 6.35, 0, 1, 0.54, 1, amber, "Neon")
	local light = obj("PointLight", "Warm", lamp)
	light.Brightness = 0.8
	light.Range = 8
	light.Shadows = false
	light.Color = R.Color3.fromHex(cream)
	part("Roof", 0, 7.74, 0.22, 8.2, 0.46, 6.45, trim)
	part("Fascia", 0, 7.41, 3.2, 8.25, 1.19, 0.42, ink)
	sign(part("Title", 0, 7.44, 3.46, 5.5, 1.06, 0.14, ink), "TitleLabel", "КАССА", cream)
	if l > 1 then
		part("Visor", 0, 8.1, 2.6, 8.62, 0.28, 2.68, slate)
		part("Edge", 0, 8.11, 3.96, 8.62, 0.18, 0.11, cyan, "Neon")
		for i = -3, 3 do
			part("Downlight", i, 6.8, 3.22, 0.24, 0.14, 0.26, amber, "Neon")
		end
	end
	group("Poster")
	local h = ({ 4, 6, 9, 9, 10 })[l]
	if l == 1 then
		for _, s in { -1, 1 } do
			for _, j in { -1, 1 } do
				part(
					"Leg",
					6 + s * 1.23,
					2,
					1.45 + j * 0.66,
					0.24,
					4.03,
					0.22,
					wood,
					"Wood",
					A(-j * 0.316, 0, 0)
				)
			end
		end
	else
		part("Base", 6, 0.21, 1.76, 3.65, 0.42, 2, slate)
		part("Mast", 6, h * 0.5, 1.76, 1, h, 0.52, black)
	end
	part("Frame", 6, h * 0.55 + 0.25, 1.98, 3.12, h * 0.83, 0.4, trim)
	local screen = part("PosterScreen", 6, h * 0.55 + 0.25, 2.21, 2.78, h * 0.74, 0.1, ink)
	sign(
		screen,
		"ArtistLabel",
		if l == 1
			then "LIVE\n★"
			elseif l == 2 then "LIVE\nСЕГОДНЯ"
			else "LIVE\n★\nУРОВЕНЬ\nХАЙП",
		cream
	)
	if l >= 2 then
		for _, s in { -1, 1 } do
			part(
				"Edge",
				6 + s * 1.49,
				h * 0.55 + 0.25,
				2.22,
				0.14,
				h * 0.83,
				0.09,
				if s == 1 then pink else cyan,
				"Neon"
			)
		end
	end
	if l >= 3 then
		for i = -3, 3 do
			part(
				"EQ",
				6 + i * 0.39,
				h * 0.22,
				2.32,
				0.22,
				0.25 + 0.17 * ((i + 3) % 3),
				0.08,
				mint,
				"Neon"
			)
		end
	end
	if l >= 4 then
		group("Portal")
		local top = if l == 4 then 10 else 13
		for i, s in { -1, 1 } do
			local x = 15 + s * 6
			part("Pier", x, top * 0.5, 0, 1.12, top, 1.66, ink)
			part("Plinth", x, 0.56, 0, 1.76, 1.12, 2.2, slate)
			part("Inlay", x, top * 0.5, 0.88, 0.24, top, 0.11, amber, "Neon")
			part(
				"Knee",
				x - s * 0.98,
				top - 1,
				0,
				0.49,
				2.8,
				0.81,
				steel,
				"Metal",
				A(0, 0, s * 0.785)
			)
			part("FlagPole", x, top + 1.66, 0, 0.13, 3.8, 0.13, steel)
			part(
				"Flag",
				x + s * 1.25,
				top + 2.55,
				0,
				2.5,
				1.74,
				0.12,
				if i == 1 then pink else cyan,
				"Fabric"
			)
			if l == 5 then
				local p =
					part("Mortar", x + s * 1.17, (top + 2) * 0.5, 0, 0.54, top + 2, 0.6, slate)
				attach(p, "Firework_" .. i, C(0, top * 0.5 + 1.1, 0))
				for j = 1, 8 do
					part(
						"Pixel",
						x + s * 0.35,
						1.5 + j * 1.16,
						0.94,
						0.33,
						0.79,
						0.16,
						if j % 2 == 0 then cyan else pink,
						"Neon"
					)
				end
			end
		end
		local h2 = if l == 4 then 1.65 else 4
		local marquee = part("Marquee", 15, top, 0, 13.3, h2, 2, ink)
		sign(
			marquee,
			"PortalLabel",
			if l == 4 then "★   VIP   ★" else "★  FESTIVAL  ★",
			cream
		)
		for _, s in { -1, 1 } do
			part(
				"Trim",
				15,
				top + s * h2 * 0.5,
				1,
				13.35,
				0.18,
				0.21,
				if l == 4 then amber else cyan,
				"Neon"
			)
		end
	end
	save()
end
for l = 1, 3 do
	start("Cars", "Car_" .. l)
	local paint = ({ "202131", "98285C", "14667F" })[l]
	local len = ({ 12.6, 11.4, 12 })[l]
	local roof = ({ 3.84, 3.34, 2.95 })[l]
	local glass = "354661"
	local z = len * 0.5
	local wh = if l == 3 then 6.42 else 6
	part("Chassis", 0, 0.92, 0, wh - 0.48, 0.81, len - 0.45, black)
	part("Body", 0, 1.52, 0, wh, 1.17, len - 0.78, paint, "Metal")
	part("Hood", 0, 1.83, z - 1.72, wh - 0.63, 0.44, 2.95, paint, "Metal", A(0.12, 0, 0))
	part("Deck", 0, 1.93, -z + 1.45, wh - 0.45, 0.47, 2.4, paint, "Metal")
	local h = roof - 2
	local cabin = if l == 1 then 4.7 else 3.38
	part("Cabin", 0, 2 + h * 0.5, -0.52, wh - 1, h, cabin, glass)
	part("Roof", 0, roof, -0.52, wh - 0.87, 0.19, cabin + 0.24, paint, "Metal")
	for _, s in { -1, 1 } do
		local slope = if s == 1 then 1.89 else 1.48
		local mid = -0.52 + s * (cabin + slope) * 0.5
		local rot = A(-s * math.atan(slope / h), 0, 0)
		local diag = math.sqrt(h * h + slope * slope)
		part("Windshield", 0, 2 + h * 0.5, mid, wh - 1, 0.0 + diag, 0.16, glass, nil, rot)
		for _, j in { -1, 1 } do
			part(
				"Pillar",
				j * (wh * 0.5 - 0.49),
				2 + h * 0.5,
				mid,
				0.16,
				diag + 0.12,
				0.23,
				paint,
				nil,
				rot
			)
			for k = 1, 4 do
				local dz = slope * (k - 0.5) * 0.25
				local hh = h * (1 - (k - 1) * 0.25)
				part(
					"QuarterGlass",
					j * (wh * 0.5 - 0.56),
					2 + hh * 0.5,
					-0.52 + s * (cabin * 0.5 + dz),
					0.13,
					hh,
					slope * 0.25,
					glass
				)
			end
		end
		local x = s * (wh * 0.5 - 0.03)
		part("Sill", x, 0.68, 0, 0.24, 0.32, 5.5, paint)
		part("Mirror", x + s * 0.18, 2.28, 1.75, 0.65, 0.31, 0.52, paint)
		part("BPost", x - s * 0.45, 2 + h * 0.5, -0.46, 0.17, h, 0.26, black)
		part("Handle", x, 1.89, -0.29, 0.15, 0.11, 0.73, steel)
		if l == 1 then
			part("RearHandle", x, 1.89, -2.61, 0.14, 0.11, 0.71, steel)
		else
			part("UnderGlow", x, 0.51, 0, 0.17, 0.13, 5.55, if l == 2 then pink else cyan, "Neon")
		end
		for _, j in { -1, 1 } do
			local wz = j * (z - 2.27)
			for k = 0, 1 do
				part(
					"Tire",
					x,
					0.99,
					wz,
					0.69 + k * 0.012,
					1.4,
					1.4,
					black,
					nil,
					A(k * 0.785398, 0, 0)
				)
				part(
					"Alloy",
					x + s * 0.363,
					0.99,
					wz,
					0.09 + k * 0.01,
					0.98,
					0.98,
					if l == 2 then pink else steel,
					if l == 2 then "Neon" else "Metal",
					A(k * 0.785398, 0, 0)
				)
			end
			for k = 0, 2 do
				part(
					"Spoke",
					x + s * 0.427,
					0.99,
					wz,
					0.08,
					0.19,
					1.08,
					black,
					nil,
					A(k * 1.047, 0, 0)
				)
			end
			part("Hub", x + s * 0.49, 0.99, wz, 0.09, 0.31, 0.31, gold)
		end
		for _, j in { -1, 1 } do
			part(
				"Corner",
				x * 0.84,
				1.32,
				j * (z - 0.5),
				0.65,
				0.91,
				0.68,
				paint,
				nil,
				A(0, 0.785, 0)
			)
			part(
				if j == 1 then "Headlamp" else "TailLamp",
				x * 0.68,
				1.55,
				j * (z - 0.17),
				1.27,
				0.25,
				0.24,
				if j == 1 then amber else "C22239",
				"Neon",
				A(0, 0, s * l * 0.048)
			)
		end
		if l == 3 then
			part("WingMount", x * 0.62, 2.45, -z + 1, 0.22, 0.85, 0.39, black)
			part("Intake", x, 1.32, -1.7, 0.17, 0.66, 1.18, black, nil, A(-0.25, 0, 0))
			part("Fin", x, 2.82, -z + 1, 0.17, 0.58, 1.1, paint)
		end
	end
	if l == 3 then
		part("Wing", 0, 2.86, -z + 1, wh, 0.16, 1.01, black, nil, A(0.12, 0, 0))
	end
	for _, s in { -1, 1 } do
		part("Bumper", 0, 1.27, s * (z - 0.29), wh - 0.82, 1, 0.48, paint)
		part("Splitter", 0, 0.76, s * (z - 0.33), wh - 0.56, 0.17, 0.66, black)
	end
	part("Grille", 0, 1.3, z - 0.02, 2.52, 0.68, 0.12, black)
	for i = -3, 3 do
		part("Slat", i * 0.32, 1.3, z + 0.05, 0.08, 0.56, 0.06, slate)
	end
	part("Plate", 0, 1.29, -z, 0.98, 0.4, 0.12, cream)
	save()
end
start("Cars", "BarrierGate")
part("Base", 0, 0.16, 0, 1.79, 0.32, 2, slate)
part("BoomPost", 0, 2.22, 0, 1.4, 4, 1.57, gold)
part("Cap", 0, 4.27, 0, 1.55, 0.25, 1.69, black)
part("Beacon", 0, 4.6, 0, 0.69, 0.52, 0.7, amber, "Neon")
part("Reader", 0.72, 2.55, 0, 0.16, 0.95, 0.77, black)
part("Status", 0.82, 2.8, 0, 0.09, 0.15, 0.55, mint, "Neon")
group("BoomArm")
g.PrimaryPart = part("Hinge", 0, 3.6, 1, 1.08, 0.88, 0.97, black)
part("Rail", 0, 3.6, 10.25, 0.42, 0.51, 18.5, gold)
for i = 1, 12 do
	part("Stripe", 0, 3.6, 1.5 + i * 1.43, 0.45, 0.52, 0.64, black)
end
part("Tip", 0, 3.6, 19.37, 0.48, 0.56, 0.31, "C22239", "Neon")
save()
