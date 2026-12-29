--!strict
-- Original portable set. Local +Z faces the street. All trim is non-interactive.
local Kit = {}
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local ink, green, cream, copper, coral = "241F29", "185155", "FFDFAD", "B36C46", "FF7955"
local function piece(
	parent: Instance,
	name: string,
	frame: CFrame,
	size: Vector3,
	color: string,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = frame
	p.Anchored = true
	p.CanTouch = false
	p.CanQuery = false
	p.CanCollide = false
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = Color3.fromHex(color)
	p.Parent = parent
	return p
end
local function disc(parent: Instance, at: CFrame, r: number, color: string)
	piece(parent, "Vinyl", at * rot(0, math.pi / 2, 0), v(0.09, r, r), color).Shape =
		Enum.PartType.Cylinder
end
local function sign(parent: Instance, at: CFrame, width: number, height: number, text: string)
	local plate = piece(parent, "Marquee", at, v(width, height, 0.22), ink)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 28
	gui.LightInfluence = 0
	gui.MaxDistance = 135
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.92, 0.8)
	label.Position = UDim2.fromScale(0.04, 0.1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromHex(cream)
	label.Text = text
	label.Parent = gui
end
local function cabinet(parent: Instance, at: CFrame)
	piece(parent, "Cabinet", at, v(2.5, 4.6, 2), copper, Enum.Material.Wood)
	piece(parent, "Grille", at * cf(0, 0, 1), v(2.3, 4.4, 0.15), ink)
	for _, y in { -1, 1 } do
		local face = at * cf(0, y, 1.11)
		disc(parent, face, 1.8, "584450")
		disc(parent, face * cf(0, 0, 0.07), 1.53, ink)
		disc(parent, face * cf(0, 0, 0.14), 0.52, coral)
	end
end
local function canopy(parent: Instance, at: CFrame, w: number)
	for i = -4, 4 do
		local tone = if i % 2 == 0 then green else cream
		local rib = at * cf(i * w / 9, 0, 0)
		piece(
			parent,
			"Canvas",
			rib * rot(0.18, 0, 0),
			v(w / 9, 0.16, 3.8),
			tone,
			Enum.Material.Fabric
		)
		piece(parent, "Fringe", rib * cf(0, -0.58, 1.82), v(w / 9, 0.56, 0.14), tone)
	end
end
function Kit.yard(parent: Instance, at: CFrame, index: number)
	local back = at * cf(0, 0, -9.6)
	piece(parent, "StudioWall", back * cf(0, 5, 0), v(17, 10, 0.5), green)
	for _, side in { -1, 1 } do
		for j = 0, 5 do
			piece(
				parent,
				"AcousticFin",
				back * cf(side * (5.2 + 0.55 * j), 5, 0.35),
				v(0.3, 9.85, 0.42),
				if j % 2 == 1 then copper else "965037",
				Enum.Material.Wood
			)
		end
		cabinet(parent, at * cf(side * 5, 3.75, -6.8) * rot(0, -side * 0.22, 0))
	end
	disc(parent, back * cf(0, 5.6, 0.33), 7.3, coral)
	disc(parent, back * cf(0, 5.6, 0.42), 6.6, ink)
	disc(parent, back * cf(0, 5.6, 0.51), 3, cream)
	disc(parent, back * cf(0, 5.6, 0.60), 0.6, ink)
	sign(
		parent,
		back * cf(0, 10.1, 0.62),
		10,
		1.55,
		string.format("S I D E   A    /    %02d", index)
	)
	for j = -6, 6 do
		local h = 1.1 - 0.018 * j * j
		piece(parent, "Festoon", back * cf(j * 1.35, 12.4 - h, 0.75), v(1.38, 0.06, 0.06), ink)
		piece(
			parent,
			"Bulb",
			back * cf(j * 1.35, 12.16 - h, 0.75),
			v(0.29, 0.38, 0.29),
			cream,
			Enum.Material.Neon
		).Shape =
			Enum.PartType.Ball
	end
	for _, side in { -1, 1 } do
		piece(parent, "Mast", back * cf(side * 8.15, 10.55, 0.65), v(0.12, 2.7, 0.12), ink)
	end
	for j, word in { "LIVE", "STEREO", "TOUR" } do
		local frame = at * cf(19, 3.8, 1 + j * 5.2) * rot(0, -math.pi / 2, 0)
		piece(parent, "Poster", frame, v(4.6, 6.6, 0.18), ({ green, coral, ink })[j])
		disc(parent, frame * cf(0, 0.8, 0.16), 3.7, cream)
		disc(parent, frame * cf(0, 0.8, 0.26), 3, ink)
		disc(parent, frame * cf(0, 0.8, 0.38), 1, coral)
		sign(parent, frame * cf(0, -1.85, 0.21), 4.3, 1.34, word)
	end
	local desk = at * cf(-15, 0, 29.5) * rot(0, math.rad(34), 0)
	for _, x in { -2.6, 2.6 } do
		piece(parent, "Upright", desk * cf(x, 3.6, 1), v(0.18, 7.2, 0.18), green)
	end
	canopy(parent, desk * cf(0, 7.3, 1), 6.6)
	sign(parent, desk * cf(0, 5.55, 2.9), 5, 1.2, "TICKETS")
	local studio = at * cf(-18.5, 0, 9) * rot(0, math.pi / 2, 0)
	piece(parent, "Baffle", studio * cf(0, 3.6, 0), v(7, 7.2, 0.35), ink)
	sign(parent, studio * cf(0, 6.45, 0.28), 6, 1.3, string.format("REC   /   %02d", index))
	for i = -3, 3 do
		piece(
			parent,
			"Wave",
			studio * cf(0.8 * i, 3, 0.29),
			v(0.45, 1 + (i * i + 1) % 4, 0.18),
			if i == 0 then coral else green
		)
	end
end
function Kit.club(parent: Instance, at: CFrame)
	local atWall = at * cf(0, 8.5, -28.42)
	for i = -12, 12 do
		local h = 2 + 6 * math.abs(math.cos(i * 0.47)) * math.abs(math.sin(i * 0.62))
		piece(
			parent,
			"Spectrum",
			atWall * cf(i * 1.08, 0, 0),
			v(0.75, h, 0.2),
			if i % 3 == 0 then coral elseif i % 3 == 1 then green else cream
		)
	end
	disc(parent, atWall * cf(0, 0, 0.26), 9.2, green)
	disc(parent, atWall * cf(0, 0, 0.38), 8.65, ink)
	disc(parent, atWall * cf(0, 0, 0.5), 4.3, coral)
	sign(parent, atWall * cf(0, 0, 0.62), 10, 1.95, "S I D E   B")
end
function Kit.street(parent: Instance, at: CFrame)
	local shop = Instance.new("Model")
	shop.Name = "SideARecords"
	shop.Parent = parent
	local wall =
		piece(shop, "Kiosk", at * cf(0, 4.5, -2.5), v(12, 9, 5), green, Enum.Material.WoodPlanks)
	wall.CanCollide = true
	wall.CanQuery = true
	piece(shop, "Window", at * cf(0, 4, 0.12), v(11, 5, 0.25), ink)
	piece(shop, "Counter", at * cf(0, 2.7, 0.3), v(12, 0.3, 1.4), copper, Enum.Material.Wood)
	for i = -2, 2 do
		local cover = at * cf(i * 2.1, 4.15, 0.36)
		piece(
			shop,
			"Sleeve",
			cover,
			v(1.95, 2.1, 0.1),
			({ cream, green, coral, copper, cream })[i + 3]
		)
		disc(shop, cover * cf(0, 0, 0.11), 1.63, ink)
		disc(shop, cover * cf(0, 0, 0.2), 0.62, coral)
	end
	canopy(shop, at * cf(0, 7, 0.98), 13)
	sign(shop, at * cf(0, 8.75, 0), 12.5, 2, "SIDE A   •   RECORDS")
	for _, x in { -5.6, 5.6 } do
		piece(shop, "Tube", at * cf(x, 3.7, 0.3), v(0.11, 5.8, 0.11), cream, Enum.Material.Neon)
	end
end
function Kit.award(parent: Instance, at: CFrame)
	local stand =
		piece(parent, "Spindle", at * cf(0, -3.5, 0), v(1.1, 1.5, 0.8), copper, Enum.Material.Metal)
	disc(parent, at, 7.8, "D59956")
	for _, dir in { 0, math.pi } do
		local face = at * rot(0, dir, 0)
		disc(parent, face * cf(0, 0, 0.08), 7.42, ink)
		disc(parent, face * cf(0, 0, 0.15), 6.48, "44384B")
		disc(parent, face * cf(0, 0, 0.22), 6.29, ink)
		disc(parent, face * cf(0, 0, 0.29), 3, coral)
		disc(parent, face * cf(0, 0, 0.36), 0.64, cream)
	end
	for i = 0, 3 do
		sign(
			parent,
			at * rot(0, i * math.pi / 2, 0) * cf(0, -8.6, 4.04),
			5.6,
			1.6,
			"GOLD   •   01"
		)
	end
	return stand
end
return Kit
