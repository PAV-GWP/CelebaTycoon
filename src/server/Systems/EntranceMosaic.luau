--!strict
-- Local +Z leads out of each gate. Top's horizontal axis is the part's -Z.
local Mosaic = {}
export type Plaque = { Name: TextLabel, Shadow: TextLabel, Rails: { Part }, Accents: { Frame } }
local brass = Color3.fromRGB(196, 158, 78)
local slate = Color3.fromRGB(228, 220, 205)
local indigo, gold, blue, cream =
	Color3.fromHex("24325B"),
	Color3.fromHex("D4A243"),
	Color3.fromHex("4CA8B8"),
	Color3.fromHex("ECE5D6")
local width, depth, pps = 15, 4.5, 80
local W, H = width * pps, depth * pps
local function tile(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	c: Color3,
	z: number,
	rotation: number?
): Frame
	local a = Instance.new("Frame")
	a.Name = name
	a.AnchorPoint = Vector2.new(0.5, 0.5)
	a.Size = UDim2.fromOffset(w, h)
	a.Position = UDim2.fromOffset(x, y)
	a.BorderSizePixel = 0
	a.BackgroundColor3 = c
	a.Rotation = rotation or 0
	a.ZIndex = z
	a.Parent = parent
	return a
end
local function circle(a: Frame)
	local radius = Instance.new("UICorner")
	radius.CornerRadius = UDim.new(0.5, 0)
	radius.Parent = a
end
local function letters(
	gui: SurfaceGui,
	key: string,
	x: number,
	y: number,
	w: number,
	h: number,
	z: number,
	c: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = key
	label.BackgroundTransparency = 1
	label.AutoLocalize = false
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(x / W, y / H)
	label.Size = UDim2.fromScale(w / W, h / H)
	label.Font = Enum.Font.BuilderSansExtraBold
	label.TextWrapped = false
	label.TextSize = 96
	label.TextScaled = true
	label.TextTransparency = 0
	label.Visible = true
	label.RichText = false
	label.TextColor3 = c
	label.TextStrokeColor3 = Color3.fromHex("63401C")
	label.TextStrokeTransparency = 0.16
	label.ZIndex = z
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize, limit.MaxTextSize = 36, 180
	limit.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 9), UDim.new(0, 9)
	pad.Parent = label
	label.Parent = gui
	return label
end
function Mosaic.build(plot: Model, origin: CFrame): Plaque
	local model = Instance.new("Model")
	model.Name = "EntranceMosaicPlaque"
	local at = origin * CFrame.new(0, 0, 39.2)
	local function stone(
		n: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		mat: Enum.Material
	): Part
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame = n, size, at * cf
		part.Color, part.Material = color, mat
		part.Anchored, part.CastShadow = true, false
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Parent = model
		return part
	end
	local face = stone(
		"Stone",
		Vector3.new(depth, 0.068, width),
		CFrame.new(0, 0.035, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		slate,
		Enum.Material.Slate
	)
	model.PrimaryPart = face
	local rails: { Part } = {}
	for _, side in { -1, 1 } do
		table.insert(
			rails,
			stone(
				"Bevel",
				Vector3.new(width + 0.24, 0.055, 0.15),
				CFrame.new(0, 0.047, side * (depth / 2 + 0.055)) * CFrame.Angles(side * 0.21, 0, 0),
				brass,
				Enum.Material.Metal
			)
		)
		table.insert(
			rails,
			stone(
				"Bevel",
				Vector3.new(0.15, 0.055, depth),
				CFrame.new(side * (width / 2 + 0.055), 0.047, 0) * CFrame.Angles(0, 0, -side * 0.21),
				brass,
				Enum.Material.Metal
			)
		)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Inlay"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(W, H)
	gui.PixelsPerStud = pps
	gui.LightInfluence = 0.72
	gui.Brightness = 1
	gui.AlwaysOnTop = false
	gui.MaxDistance = 105
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.Parent = face
	tile(gui, "Lapis", W / 2, H / 2, W, H, indigo, 1)
	tile(gui, "Brass", W / 2, H / 2, W - 80, H - 80, gold, 2)
	tile(gui, "Limestone", W / 2, H / 2, W - 94, H - 94, cream, 3).BackgroundTransparency = 0.22
	for _, y in { 20, H - 20 } do
		for i = 0, 30 do
			tile(
				gui,
				"Lozenge",
				24 + i * (W - 48) / 30,
				y,
				if i % 2 == 0 then 19 else 12,
				if i % 2 == 0 then 19 else 12,
				if i % 2 == 0 then gold else blue,
				3,
				45
			)
		end
	end
	for _, x in { 22, W - 22 } do
		for i = 1, 8 do
			tile(
				gui,
				"Lozenge",
				x,
				20 + i * (H - 40) / 9,
				15,
				15,
				if i % 2 == 1 then blue else gold,
				3,
				45
			)
		end
	end
	local accents: { Frame } = {}
	for _, x in { 157, W - 157 } do
		for i, col in { gold, indigo, blue, indigo } do
			local d = ({ 252, 235, 209, 195 })[i]
			local a = tile(gui, "Medallion", x, H / 2, d, d, col, 3 + i)
			circle(a)
		end
	end
	local points: { Vector2 } = {}
	for j = 0, 9 do
		local a = math.pi * j / 5
		local radius = if j % 2 == 0 then 94 else 43
		table.insert(points, Vector2.new(math.sin(a) * radius, -math.cos(a) * radius))
	end
	for y = -92, 76, 4 do
		local edges: { number } = {}
		for j, a in points do
			local b = points[j % 10 + 1]
			if (a.Y <= y) ~= (b.Y <= y) then
				table.insert(edges, a.X + (y - a.Y) * (b.X - a.X) / (b.Y - a.Y))
			end
		end
		table.sort(edges)
		for j = 1, #edges, 2 do
			tile(
				gui,
				"Star",
				157 + (edges[j] + edges[j + 1]) / 2,
				H / 2 + y + 6,
				edges[j + 1] - edges[j],
				4.5,
				gold,
				8
			)
		end
	end
	circle(tile(gui, "Note", 148, H / 2 + 24, 26, 19, indigo, 9, -16))
	tile(gui, "Stem", 158, H / 2, 7, 48, indigo, 9)
	tile(gui, "Flag", 169, H / 2 - 20, 24, 9, indigo, 9, 14)
	for i, c in { gold, cream, blue } do
		local d = ({ 117, 84, 49 })[i]
		tile(gui, "Diamond", W - 157, H / 2, d, d, c, 7 + i - 1, 45)
	end
	for _, x in { W / 2 - 190, W / 2 + 190 } do
		for _, y in { 82, H - 82 } do
			tile(gui, "Fillet", x, y, 300, 4, brass, 4)
		end
	end
	for _, y in { 82, H - 82 } do
		for i = -1, 1 do
			table.insert(
				accents,
				tile(
					gui,
					"Facet",
					W / 2 + i * 23,
					y,
					if i == 0 then 18 else 10,
					if i == 0 then 18 else 10,
					blue,
					5,
					45
				)
			)
		end
	end
	local shadow =
		letters(gui, "Relief", W / 2 + 2, H / 2 + 4, 624, H * 0.56, 6, Color3.fromHex("6A4422"))
	local name =
		letters(gui, "OwnerNameLabel", W / 2, H / 2, 624, H * 0.56, 7, Color3.fromRGB(196, 138, 34))
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromHex("1E293B")
	edge.Thickness = 2.5
	edge.Parent = name
	-- One strip per grout line. The overlay also breaks up the lettering.
	local grout = Color3.fromHex("816E58")
	for x = 12, W, 16 do
		tile(gui, "Joint", x, H / 2, 1.55, H, grout, 10).BackgroundTransparency = 0.87
	end
	for y = 8, H, 16 do
		tile(gui, "Joint", W / 2, y, W, 1.55, grout, 10).BackgroundTransparency = 0.87
	end
	local plaque = { Name = name, Shadow = shadow, Rails = rails, Accents = accents }
	Mosaic.update(plaque, nil, 1)
	model.Parent = plot
	return plaque
end
function Mosaic.update(plaque: Plaque, owner: Player?, stage: number)
	local text = "СВОБОДНЫЙ ПЛОТ"
	if owner then
		local display = owner.DisplayName
		text = if display:match("%S") and display ~= owner.Name then display else owner.Name
	end
	local size = math.clamp(math.floor(865 / (utf8.len(text) or #text)), 18, 100)
	for _, label in { plaque.Name, plaque.Shadow } do
		label.TextSize = size
		label.TextScaled = true
	end
	plaque.Name.Text = text
	plaque.Shadow.Text = text
	local rich = owner ~= nil and stage >= 4
	for _, p in plaque.Rails do
		p.Color = if rich then Color3.fromHex("D7B15D") else brass
		p.Reflectance = if rich then 0.13 else 0.035
	end
	for _, a in plaque.Accents do
		a.BackgroundColor3 = if rich then gold else blue
	end
end
return Mosaic
