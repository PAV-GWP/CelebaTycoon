--!strict
local Rep = game:GetService("ReplicatedStorage")
local Decor = require(Rep.Shared.Systems.FestivalDecor)
local Dusk = require(Rep.Shared.Systems.DuskLighting)

local FestivalWorld = {}
local V, F, C, part = Vector3.new, CFrame.new, Color3.fromHex, Decor.part
local neon, metal = Enum.Material.Neon, Enum.Material.Metal
local cream, ink = C("FFDCAF"), C("34323F")

local function mast(parent: Instance, x: number, z: number)
	local base = V(x, 0.1, z)
	local post = part(parent, "MastCollider", V(1.25, 28, 1.25), F(base + V(0, 14, 0)), ink)
	post.Transparency = 1
	post.CanQuery = true
	post.CanCollide = true
	local toward = (V(0, 0, z * 0.6) - base).Unit
	local top = base + V(0, 28, 0)
	local shoe = part(
		parent,
		"Mast base",
		V(2.5, 0.8, 2.5),
		F(base + V(0, 0.4, 0)),
		ink,
		Enum.Material.Concrete
	)
	shoe.CanQuery = true
	shoe.CanCollide = true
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
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.78),
		NumberSequenceKeypoint.new(0.40, 0.9),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Color, beam.Parent = ColorSequence.new(cream), lamp
end

local function truck(parent: Instance, place: CFrame, accent: Color3, title: string)
	local assets = Rep:FindFirstChild("CustomAssets")
	local env = assets and assets:FindFirstChild("Environment")
	local template = env
		and env:FindFirstChild(
			if title == "КОФЕ И БАСЫ" then "FoodTruck_1" else "FoodTruck_2"
		)
	if template and template:IsA("Model") then
		local copy = template:Clone()
		for _, d in copy:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("AudioPlayer") then
				d:Destroy()
			end
		end
		copy.Name = title
		copy.Parent = parent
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
	local soda = title == "БУРГЕР-БИТ"
	local glass, chrome, dark = C("294058"), C("CBC4B2"), C("201E30")
	local function label(board: Part, face: Enum.NormalId, text: string)
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = Vector2.new(board.Size.X * 80, board.Size.Y * 80)
		gui.LightInfluence = 0.15
		gui.Parent = board
		local line = Instance.new("TextLabel")
		line.Size = UDim2.fromScale(0.92, 0.78)
		line.Position = UDim2.fromScale(0.04, 0.11)
		line.BackgroundTransparency = 1
		line.Font = Enum.Font.GothamBlack
		line.TextScaled = true
		line.TextColor3 = cream
		line.Text = text
		line.Parent = gui
	end
	-- Service side +Z. The sill and two jambs leave a clear aperture.
	for _, box in
		{
			p("CollisionBox", -1.8, 3, 0, 8.4, 5.9, 5, ink),
			p("CabCollider", 4.22, 2.7, 0, 3.64, 5.3, 4.78, ink),
		}
	do
		box.Transparency = 1
		box.CanQuery = true
		box.CanCollide = true
	end
	p("Frame", 0, 1.13, 0, 11.8, 0.48, 4.55, dark, metal)
	p("Enamel", -1.8, 2.2, 0, 8.4, 1.94, 5, accent)
	p("Galley floor", -1.8, 3.15, 0, 8.34, 0.14, 4.96, chrome)
	p("Back wall", -1.8, 4.45, -2.38, 8.4, 2.64, 0.24, accent)
	for _, x in { -5.82, 2.22 } do
		p("Jamb", x, 4.48, 0, 0.36, 2.66, 5, accent)
	end
	p("Roof", -1.8, 5.86, 0, 8.45, 0.32, 4.55, cream)
	p("Vent", -3, 6.18, -0.75, 2.15, 0.38, 1.3, ink)
	for i = -2, 2 do
		p("Vent fin", -3 + i * 0.39, 6.39, -0.75, 0.18, 0.08, 1.15, chrome)
	end
	p("Cab", 4.22, 2.24, 0, 3.64, 2.02, 4.78, accent)
	p("Cab windows", 3.64, 4.19, 0, 2.42, 1.9, 4.56, glass)
	p("Windscreen", 5.17, 4.17, 0, 0.17, 2.1, 4.57, glass).CFrame *= CFrame.Angles(0, 0, 0.36)
	p("Cab roof", 3.7, 5.21, 0, 2.77, 0.26, 4.6, cream)
	p("Bonnet", 5.51, 3.25, 0, 1.2, 0.28, 4.69, accent)
	p("Grille", 6.06, 2.35, 0, 0.14, 0.86, 2.3, dark)
	for i = -1, 1 do
		p("Grille fin", 6.15, 2.35 + i * 0.23, 0, 0.07, 0.07, 2.14, chrome)
	end
	for _, s in { -1, 1 } do
		p("Shoulder", -1.8, 5.75, s * 2.34, 8.44, 0.23, 0.55, cream, nil, s * 0.75)
		p("Bumper", s * 6.07, 1.32, 0, 0.37, 0.34, 5, chrome, metal)
		p("Headlight", 6.08, 2.54, s * 1.75, 0.17, 0.5, 0.77, cream, neon)
		p("Pillar", 5.17, 4.17, s * 2.28, 0.2, 2.1, 0.18, cream).CFrame *= CFrame.Angles(0, 0, 0.36)
		for k = 1, 3 do
			p(
				"Quarter glass",
				4.79 + k * 0.21,
				3.24 + (5.12 - k * 0.57 - 3.24) * 0.5,
				s * 2.25,
				0.21,
				5.12 - k * 0.57 - 3.24,
				0.08,
				glass
			)
		end
		p("Door", 3.68, 2.52, s * 2.41, 2.32, 1.51, 0.1, accent)
		p("Handle", 2.97, 2.99, s * 2.49, 0.49, 0.1, 0.09, chrome)
		p("Quarter pillar", 4.28, 4.19, s * 2.29, 0.09, 1.9, 0.09, ink)
		p("Mirror arm", 4.84, 3.74, s * 2.56, 0.1, 0.1, 0.62, ink)
		p("Mirror", 4.84, 4, s * 2.89, 0.24, 0.68, 0.38, dark)
		p("Pinstripe", -1.8, 2.72, s * 2.52, 8.39, 0.14, 0.07, cream)
		p("Rear door", -6.05, 3.61, s * 1.08, 0.14, 4.02, 2.08, accent)
		p("Rear glass", -6.14, 4.52, s * 1.08, 0.08, 1.4, 1.65, glass)
		p("Latch", -6.2, 3.24, s * 0.26, 0.14, 0.58, 0.11, chrome)
		p("Brake", -6.14, 2.06, s * 2.29, 0.14, 0.76, 0.26, C("C54046"), neon)
		for _, y in { 2.5, 5 } do
			p("Hinge", -6.17, y, s * 2.08, 0.13, 0.17, 0.4, chrome)
		end
		for _, x in { -4.03, 4.24 } do
			for j, diameter in { 1.98, 1.12 } do
				local tire = p(
					if j == 1 then "Tire" else "Rim",
					x,
					0.99,
					s * (if j == 1 then 2.46 else 2.81),
					if j == 1 then 0.64 else 0.1,
					diameter,
					diameter,
					if j == 1 then dark else cream
				)
				tire.Shape = Enum.PartType.Cylinder
				tire.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
			end
			p("Hub", x, 0.99, s * 2.91, 0.51, 0.51, 0.13, accent)
			p("Fender", x, 2.08, s * 2.58, 1.52, 0.18, 0.59, ink)
			for _, j in { -1, 1 } do
				p("Arch", x + j * 0.99, 1.78, s * 2.58, 0.82, 0.18, 0.58, ink).CFrame *= CFrame.Angles(
					0,
					0,
					-j * 0.77
				)
			end
		end
	end
	p("Door seam", -6.14, 3.62, 0, 0.08, 4, 0.05, ink)
	p("Plate", -6.29, 1.37, 0, 0.1, 0.32, 1, cream)
	local mural = p("Side badge", -1.7, 4.27, -2.54, 5.36, 1.46, 0.12, ink)
	label(mural, Enum.NormalId.Front, title)
	for i = 1, 4 do
		p("Louver", -5.19, 3.74 + i * 0.22, -2.55, 0.85, 0.09, 0.13, ink)
	end
	p("Counter", -1.8, 3.23, 2.73, 7.85, 0.22, 1.42, C("A76A48"), Enum.Material.Wood)
	p("Counter edge", -1.8, 3.24, 3.46, 7.87, 0.15, 0.08, cream)
	for i = 0, 8 do
		local col = if i % 2 == 0 then accent else cream
		p("Awning", -5.4 + i * 0.9, 5.61, 3.28, 0.9, 0.13, 1.84, col, nil, 0.17)
		p("Valance", -5.4 + i * 0.9, 5.35, 4.17, 0.9, 0.28, 0.1, col)
	end
	local bar = p("Galley light", -1.8, 5.62, 1.82, 7.29, 0.1, 0.13, cream, neon)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent =
		cream, 7, 0.85, false, bar
	p("Shelf", -3.45, 4.13, -1.87, 3.8, 0.15, 0.75, ink)
	for i = 0, 5 do
		local x = -5 + i * 0.6
		p("Bottle", x, 4.53, -1.88, 0.37, 0.66, 0.38, ({ cream, accent, C("E7AA52") })[i % 3 + 1])
		p("Cap", x, 4.93, -1.88, 0.22, 0.17, 0.22, ink)
	end
	p("Appliance", 0.45, 4, -1.44, 2.26, 1.56, 1.32, ink, metal)
	p("Dispenser", 0.45, 4.49, -0.59, 2.28, 0.52, 0.56, if soda then accent else chrome)
	p("Tray", 0.45, 3.33, -0.51, 2.23, 0.14, 0.77, chrome)
	for i = 1, 3 do
		if soda then
			local flavor = ({ C("EFAC57"), C("D35E7D"), C("67BF9D") })[i]
			p("Syrup tank", i * 0.61 - 0.77, 5.04, -1, 0.49, 0.54, 0.61, flavor)
			p("Selector", i * 0.61 - 0.77, 4.48, -0.28, 0.34, 0.28, 0.08, flavor)
		else
			p("Portafilter", i * 0.61 - 0.77, 4.16, -0.18, 0.1, 0.1, 0.54, dark)
		end
		p("Tap", i * 0.61 - 0.77, 4.1, -0.47, 0.17, 0.28, 0.21, dark)
		p("Cup", -4 + i * 0.42, 3.59, 2.8, 0.32, 0.5, 0.32, cream)
		p("Lid", -4 + i * 0.42, 3.86, 2.8, 0.37, 0.08, 0.37, accent)
	end
	p("Register", 1.21, 3.65, 2.67, 0.94, 0.64, 0.32, ink, nil, -0.2)
	local board = p("Menu name", -1.8, 6.94, 1.95, 8.13, 1.66, 0.36, dark)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		label(board, face, title)
	end
	for _, y in { 6.06, 7.82 } do
		p("Marquee trim", -1.8, y, 1.95, 8.22, 0.13, 0.42, cream, neon)
	end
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
		V(620, 2.9, 600),
		F(0, -1.5, 0),
		C("777583"),
		Enum.Material.Concrete
	)
	ground.CanCollide, ground.CanQuery = true, true
	for _, x in { -45, 45 } do
		for _, z in { -166, -64, 64, 166 } do
			mast(folder, x, z)
		end
	end
	truck(
		folder,
		F(14, 0, -66) * CFrame.Angles(0, -math.pi / 2, 0),
		C("C45572"),
		"КОФЕ И БАСЫ"
	)
	truck(
		folder,
		F(-14, 0, 66) * CFrame.Angles(0, math.pi / 2, 0),
		C("5E9AA8"),
		"БУРГЕР-БИТ"
	)
	for _, old in city:GetChildren() do
		if old:IsA("SpawnLocation") then
			old.Enabled = false
		end
	end
	for i, point in { V(15, 0.46, 15), V(-15, 0.46, 15), V(15, 0.46, -15), V(-15, 0.46, -15) } do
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
