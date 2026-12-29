--!strict
-- Local +Z faces the boulevard. Never move the gate or adjacent plots.
local Yard = {}
local Dusk = require(game:GetService("ReplicatedStorage").Shared.Systems.DuskLighting)
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local lumber = Enum.Material.Wood
local steel = Enum.Material.Metal
local brown = Color3.fromHex("75503E")
local iron = Color3.fromHex("49403C")
local honey = Color3.fromHex("C19060")
local timber = { brown, Color3.fromHex("986846"), honey, Color3.fromHex("AC7950") }
local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	frame: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = frame
	p.Color = color
	p.Material = material
	p.CastShadow = solid == true
	if material == Enum.Material.Neon then
		p.Color = Dusk.neon(color)
	end
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = p.CanCollide
	p.Parent = parent
	return p
end
local function workLight(parent: Instance, at: CFrame)
	part(parent, "Pipe", v(0.18, 5, 0.18), at * cf(0, 2.5, 0), iron, steel)
	part(parent, "Foot", v(1.25, 0.22, 1.25), at * cf(0, 0.11, 0), brown, lumber)
	part(parent, "Shade", v(0.95, 0.16, 0.9), at * cf(0, 5.55, 0), iron, steel)
	local globe = part(
		parent,
		"Glass",
		v(0.54, 0.7, 0.54),
		at * cf(0, 5.03, 0),
		Color3.fromHex("FFDEA6"),
		Enum.Material.Neon
	)
	globe.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("FFDCAB")
	light.Brightness = 0.95
	light.Range = 18
	light.Shadows = false
	light.Parent = globe
end
local function pallet(parent: Instance, at: CFrame, seed: number)
	for _, x in { -2.55, 0, 2.55 } do
		part(parent, "Skid", v(0.58, 0.46, 4.65), at * cf(x, 0.23, 0), brown, lumber, true)
	end
	for i = 1, 6 do
		local tone = timber[(seed + i) % 4 + 1]
		local z = (i - 3.5) * 0.78
		local board = at * cf(0, 0.585, z) * rot(0, math.rad(((seed + i) % 3 - 1) * 0.65), 0)
		part(
			parent,
			"ReclaimedBoard",
			v(6.1 - (i % 2) * 0.09, 0.25, 0.71),
			board,
			tone,
			lumber,
			true
		)
		for _, x in { -2.55, 2.55 } do
			part(parent, "Fastener", v(0.085, 0.025, 0.085), board * cf(x, 0.13, 0), iron, steel)
		end
	end
end
function Yard.build(origin: CFrame): Folder
	local kit = Instance.new("Folder")
	kit.Name = "FirstGig"
	local pallets = Instance.new("Folder")
	pallets.Name = "Pallets"
	pallets.Parent = kit
	for i = 1, 2 do
		for j = 1, 2 do
			local at = origin * cf((i - 1.5) * 6.15, 0, -4 + (j - 1.5) * 4.72)
			pallet(pallets, at, i + j)
			pallet(pallets, at * cf(0.04, 0.71, 0.02) * rot(0, math.rad(i - j), 0), i * 2 + j)
		end
	end
	for _, x in { -7.2, 7.2 } do
		workLight(kit, origin * cf(x, 0, -5))
	end
	workLight(kit, origin * cf(-8, 0, 23))
	workLight(kit, origin * cf(9, 0, 12))
	-- An old cash tin on a trestle, aligned to the existing collection prompt.
	local cash = Instance.new("Folder")
	cash.Name = "CashStand"
	cash.Parent = kit
	local desk = origin * cf(-15, 0, 29.5) * rot(0, math.rad(34), 0)
	for _, x in { -2, 2 } do
		for _, s in { -1, 1 } do
			part(
				cash,
				"Trestle",
				v(0.32, 3.3, 0.34),
				desk * cf(x, 1.55, 1.7 + s * 0.64) * rot(s * 0.3, 0, 0),
				brown,
				lumber,
				true
			)
		end
	end
	part(cash, "Counter", v(5.2, 0.32, 2.25), desk * cf(0, 3.23, 1.7), honey, lumber, true)
	part(
		cash,
		"CashTin",
		v(1.8, 0.86, 1.3),
		desk * cf(0, 3.82, 1.85),
		Color3.fromHex("476158"),
		steel,
		true
	)
	part(cash, "Clasp", v(0.28, 0.35, 0.1), desk * cf(0, 3.89, 2.55), honey, steel)
	local rig = Instance.new("Folder")
	rig.Name = "FieldRecorder"
	rig.Parent = kit
	local stand = origin * cf(-12, 0, 9)
	part(rig, "Tripod", v(0.15, 4.3, 0.15), stand * cf(0, 2.15, 0), iron, steel)
	part(rig, "Base", v(1.3, 0.15, 1.3), stand * cf(0, 0.09, 0), iron, steel)
	part(rig, "Mic", v(1.15, 0.35, 0.35), stand * cf(0, 4.3, 0), brown, lumber).Shape =
		Enum.PartType.Cylinder
	part(rig, "Head", v(0.52, 0.52, 0.52), stand * cf(-0.54, 4.3, 0), honey, steel).Shape =
		Enum.PartType.Ball
	return kit
end

function Yard.extents(level: number, promo: number, cars: number)
	local left = ({ 20, 45, 46, 47, 48 })[level]
	local right = ({ 20, 25, 36, 48, 48 })[level]
	local rear = ({ 11, 32, 33, 35, 36 })[level]
	if promo > 0 then
		right = math.max(right, 36)
	end
	if cars > 0 then
		right = 48
	end
	return left, right, rear
end

local function fence(parent: Instance, origin: CFrame, a: Vector3, b: Vector3)
	local n = math.ceil((b - a).Magnitude / 7)
	local w = (b - a).Magnitude / n
	local frame = origin * CFrame.lookAt(a, b) * rot(0, math.pi / 2, 0)
	local height = 6.1
	if parent:GetAttribute("Iron") then
		for i = 0, n - 1 do
			local center = frame * cf((i + 0.5) * w, 0, 0)
			part(
				parent,
				"BrickPier",
				v(0.8, 6.35, 0.8),
				center * cf(-w / 2, 3.175, 0),
				brown,
				Enum.Material.Brick,
				true
			)
			part(parent, "Cap", v(0.94, 0.23, 0.94), center * cf(-w / 2, 6.42, 0), iron, steel)
			local panel = part(
				parent,
				"IronFence",
				v(w, 5.8, 0.22),
				center * cf(0, 2.9, 0),
				iron,
				steel,
				true
			)
			panel.Transparency = 1
			panel.CastShadow = false
			for _, y in { 0.45, 5.25 } do
				part(parent, "Rail", v(w, 0.21, 0.23), center * cf(0, y, 0), iron, steel)
			end
			for j = 1, 5 do
				part(
					parent,
					"IronBar",
					v(0.14, 5.6, 0.15),
					center * cf(w * (j / 6 - 0.5), 2.95, 0),
					iron,
					steel
				)
			end
		end
		return
	end
	for i = 0, n - 1 do
		local center = frame * cf((i + 0.5) * w, 0, 0)
		part(
			parent,
			"SalvagePanel",
			v(w, height, 0.32),
			center * cf(0, height / 2, 0),
			timber[1 + i % 2],
			Enum.Material.WoodPlanks,
			true
		)
		part(
			parent,
			"Post",
			v(0.48, height + 0.35, 0.58),
			center * cf(-w / 2, height / 2, 0),
			iron,
			lumber,
			true
		)
		for _, side in { -1, 1 } do
			part(
				parent,
				"Batten",
				v(w - 0.35, 0.31, 0.12),
				center * cf(0, 3, side * 0.2) * rot(0, 0, if i % 2 == 0 then 0.39 else -0.39),
				honey,
				lumber
			)
		end
	end
end

function Yard.resize(plot: any, level: number, promo: number, cars: number)
	local model = plot.Model
	local origin = plot.Origin
	model:SetAttribute("YardOrigin", origin * cf(0, -1, 0))
	local left, right, rear = Yard.extents(level, promo, cars)
	local center = origin * cf((right - left) / 2, 0, (36 - rear) / 2)
	local floor = plot.FloorBase
	floor.Size = v(left + right, 2, 36 + rear)
	floor.CFrame = center * cf(0, -1, 0)
	local bounds = model.AudioBounds
	bounds.Size = v(left + right, 32, 36 + rear)
	bounds.CFrame = center * cf(0, 15, 0)
	local parking = right == 48
	local key = left * 10000 + right * 100 + rear
	if model:GetAttribute("Footprint") == key then
		return
	end
	model:SetAttribute("Footprint", key)
	local old = model:FindFirstChild("TemporaryFence")
	if old then
		old:Destroy()
	end
	if level < 5 then
		local panels = Instance.new("Folder")
		panels.Name = "TemporaryFence"
		panels:SetAttribute("Iron", level >= 2)
		local l, r, z = 0.36 - left, right - 0.36, 0.36 - rear
		fence(panels, origin, v(l, 0, z), v(r, 0, z))
		fence(panels, origin, v(l, 0, z), v(l, 0, 35.6))
		fence(panels, origin, v(l, 0, 35.6), v(-9, 0, 35.6))
		fence(panels, origin, v(9, 0, 35.6), v(r, 0, 35.6))
		if parking then
			fence(panels, origin, v(r, 0, z), v(r, 0, -4))
			fence(panels, origin, v(r, 0, 18), v(r, 0, 35.6))
		else
			fence(panels, origin, v(r, 0, z), v(r, 0, 35.6))
		end
		panels.Parent = model
	end
	local starter = level == 1
	plot.StarterYard.Parent = if starter then model else nil
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local name = p.Name
			if
				name == "ParkingApron"
				or name == "ParkLine"
				or name == "BoomPost"
				or name == "BoomBeacon"
				or name == "BoomArm"
			then
				p.Transparency = if parking then 0 else 1
				p.CanCollide = parking and name == "BoomPost"
				local tip = p:FindFirstChild("BoomTip")
				if tip and tip:IsA("BasePart") then
					tip.Transparency = p.Transparency
				end
			elseif name == "Stage" or name == "StageStep" then
				p.Transparency = if starter then 1 else 0
				p.CanCollide = not starter
			elseif
				name == "DJDesk"
				or name == "DJPanel"
				or name == "VfxJet"
				or name == "VfxTop"
				or name == "ArtistAnchor"
				or string.match(name, "^Light_") ~= nil
				or table.find(plot.MicGroup, p)
			then
				local fullAttr = p:GetAttribute("FullFrame")
				local original: CFrame = if typeof(fullAttr) == "CFrame"
					then fullAttr
					else origin:ToObjectSpace(p.CFrame)
				p:SetAttribute("FullFrame", original)
				local pos = original.Position
				local shift = v(0, -0.78, 17)
				if name == "DJDesk" or name == "DJPanel" then
					shift = v(2, 0, 12)
				elseif name == "VfxJet" then
					shift = v(-pos.X * 0.54, -0.78, 14.9)
				elseif table.find(plot.MicGroup, p) then
					shift = v(-math.sign(pos.X) * 9, 0, 17)
				elseif string.match(name, "^Light_") ~= nil then
					shift = v(-pos.X * 0.4, -3.4, 19)
				end
				p.CFrame = origin * (if starter then original + shift else original)
				if name == "ArtistAnchor" then
					plot.ArtistStageCF = p.CFrame
				end
			end
		end
	end
end
return Yard
