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
local function sign(panel: Part, name: string, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 64
	gui.LightInfluence = 0.42
	gui.Parent = panel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.fromScale(0.9, 0.8)
	label.Position = UDim2.fromScale(0.05, 0.1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromHex("FFE7A9")
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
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
	local cash = Instance.new("Folder")
	cash.Name = "CashStand"
	cash.Parent = kit
	local desk = origin * cf(-15, 0, 33)
	local pine = Color3.fromHex("21434A")
	local bill = Instance.new("Folder")
	bill.Name = "Playbill"
	bill.Parent = kit
	local board = origin * cf(-10.65, 0, 38.4) * rot(0, 0.13, 0)
	for _, side in { -1, 1 } do
		local panel = board * cf(0, 1.42, side * 0.43) * rot(-side * 0.29, 0, 0)
		part(bill, "Easel", v(2.55, 2.96, 0.16), panel, honey, lumber, true)
		if side == 1 then
			sign(
				part(bill, "Chalkboard", v(2.3, 2.6, 0.05), panel * cf(0, 0, 0.11), pine, lumber),
				"BillArtist",
				"СКОРО ШОУ"
			)
		end
	end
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
	part(cash, "Counter", v(5.35, 0.32, 2.25), desk * cf(0, 3.23, 1.7), honey, lumber, true)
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

function Yard.extents(level: number, promo: number, cars: number, studio: number?)
	level = math.clamp(level,1,15)
	local left = if level>=6 then 58 else 50
 local right=left
 local rear = if level>=8 then 96 elseif level==7 then 64 elseif level==6 then 50 else ({ 11, 32, 33, 35, 36 })[level]
	if promo > 0 then
		right = math.max(right, 36)
	end
	if cars > 0 then
		right = math.max(right,48)
	end
	return left, right, rear
end

local function fence(parent: Instance, origin: CFrame, a: Vector3, b: Vector3)
	local length = (b - a).Magnitude
	if length < 0.5 then
		return
	end
	local n = math.ceil(length / 7)
	local w = length / n
	local frame = origin * CFrame.lookAt(a, b) * rot(0, math.pi / 2, 0)
	local level = parent:GetAttribute("Level") :: number
	local wood, vip = level == 1, level >= 4
	local h = if wood then 3.2 elseif vip then 3.52 else 3.4
	local dark = Color3.fromHex("263040")
	local silver = Color3.fromHex("A6B4BD")
	for i = 0, n do
		local post = frame * cf(math.clamp(i * w, 0.26, length - 0.26), 0, 0)
		part(
			parent,
			"Post",
			v(0.46, h - 0.12, 0.46),
			post * cf(0, (h - 0.12) / 2, 0),
			if wood then brown else dark,
			if wood then lumber else steel,
			true
		)
		part(
			parent,
			"Cap",
			v(0.52, 0.12, 0.52),
			post * cf(0, h - 0.06, 0),
			if wood then honey elseif vip then silver else iron,
			steel
		)
		if i == n then
			break
		end
		local c = frame * cf((i + 0.5) * w, 0, 0)
		if wood then
			for _, y in { 1, 2.55 } do
				part(
					parent,
					"WoodRail",
					v(w, 0.36, 0.22),
					c * cf(0, y, 0),
					timber[2 + i % 3],
					lumber,
					true
				)
			end
		elseif vip then
			part(
				parent,
				"GlassPanel",
				v(w, 2.84, 0.14),
				c * cf(0, 1.7, 0),
				Color3.fromHex("A2DCDE"),
				Enum.Material.Glass,
				true
			).Transparency =
				0.72
			part(parent, "Chrome", v(w, 0.18, 0.28), c * cf(0, 3.2, 0), silver, steel, true)
			part(
				parent,
				"Guide",
				v(w, 0.06, 0.2),
				c * cf(0, 0.33, 0),
				Color3.fromHex("F4B478"),
				Enum.Material.Neon
			)
		else
			part(
				parent,
				"BrickPlinth",
				v(w, 1, 0.64),
				c * cf(0, 0.5, 0),
				brown,
				Enum.Material.Brick,
				true
			)
			for _, y in { 1.14, 3.03 } do
				part(parent, "Rail", v(w, 0.14, 0.19), c * cf(0, y, 0), dark, steel, true)
			end
			for j = 1, 5 do
				part(
					parent,
					"IronBar",
					v(0.105, 2.14, 0.105),
					c * cf(w * (j / 6 - 0.5), 2.08, 0),
					dark,
					steel,
					true
				)
			end
		end
	end
end

local function festoon(parent: Instance, origin: CFrame, left: number, right: number, rear: number)
	local mastHeight = if rear>=50 then 24 else 15
	local corners = { v(-left, mastHeight, -rear), v(right, mastHeight, -rear), v(right, mastHeight, 36), v(-left, mastHeight, 36) }
	local dark = Color3.fromHex("283445")
	local function strand(a: Vector3, b: Vector3, sag: number?)
		local n = math.ceil((b - a).Magnitude / 4)
		local prev = a
		for i = 1, n do
			local t = i / n
			local pt = a:Lerp(b, t) - v(0, (sag or 5.8) * t * (1 - t), 0)
			part(
				parent,
				"Cable",
				v(0.05, 0.05, (pt - prev).Magnitude),
				origin * CFrame.lookAt((pt + prev) / 2, pt),
				dark,
				steel
			)
			if i < n then
				part(
					parent,
					"Socket",
					v(0.14, 0.22, 0.14),
					origin * cf(pt - v(0, 0.11, 0)),
					dark,
					steel
				)
				local bulb = part(
					parent,
					"Bulb",
					v(0.32, 0.4, 0.32),
					origin * cf(pt - v(0, 0.35, 0)),
					honey,
					Enum.Material.Neon
				)
				bulb.Shape = Enum.PartType.Ball
				bulb.Color = Color3.fromRGB(255, 212, 145)
			end
			prev = pt
		end
	end
	for i, a in corners do
		local foot = origin * cf(a - v(0, mastHeight, 0))
		part(
			parent,
			"CornerMast",
			v(mastHeight+.48, .6, .6),
			foot * cf(0,(mastHeight+.48)/2,0) * rot(0, 0, math.pi / 2),
			dark,
			steel,
			true
		).Shape =
			Enum.PartType.Cylinder
		for _, y in { .24,mastHeight-.04 } do
			part(
				parent,
				"Ferrule",
				v(0.25, 0.72, 0.72),
				foot * cf(0, y, 0) * rot(0, 0, math.pi / 2),
				honey,
				steel
			).Shape =
				Enum.PartType.Cylinder
		end
		strand(a, corners[i % 4 + 1])
	end
	-- Cross the audience, clear of tall stage trusses.
	local t = (18 + rear) / (36 + rear)
	local y = mastHeight - 5.8 * t * (1 - t)
	strand(v(-left, y, 18), v(right, y, 18), 0.64)
	for _, z0 in { if rear == 11 then -4 else -20, 8, 29 } do
		local anchor =
			part(parent, "FillAnchor", v(0.1, 0.1, 0.1), origin * cf(0, 20, z0), iron, steel)
		anchor.Transparency = 1
		local light = Instance.new("PointLight")
		light.Brightness = 0.75
		light.Range = 44
		light.Color = Color3.fromRGB(255, 226, 190)
		light.Shadows = false
		light.Parent = anchor
	end
end
function Yard.resize(plot: any, level: number, promo: number, cars: number, studio: number?)
	local model = plot.Model
	local origin = plot.Origin
	model:SetAttribute("YardOrigin", origin * cf(0, -1, 0))
	local left, right, rear = Yard.extents(level, promo, cars, studio)
	local center = origin * cf((right - left) / 2, 0, (36 - rear) / 2)
	local floor = plot.FloorBase
	floor.Size = v(left + right, 2, 36 + rear)
	floor.CFrame = center * cf(0, -1, 0)
	local bounds = model.AudioBounds
	local audioFront = 48
	bounds.Size = v(left + right, 32, audioFront + rear)
	bounds.CFrame = origin * cf((right - left) / 2, 15, (audioFront - rear) / 2)
	local parking = level>=4 or cars>0
	local key = (left * 10000 + right * 100 + rear) * 2 + (if promo > 0 then 1 else 0)
	key=key*2+(if parking then 1 else 0)
	if model:GetAttribute("Footprint") == key then
		return
	end
	model:SetAttribute("Footprint", key)
	local old = model:FindFirstChild("TemporaryFence")
	if old then
		old:Destroy()
	end
	do
		local panels = Instance.new("Folder")
		panels.Name = "TemporaryFence"
		panels:SetAttribute("Level", level)
		festoon(panels, origin, left, right, rear)
  -- Keep the paved side galleries flush with the ground, with two fine guide strips.
  if level>=6 then
   for _,side in {-1,1} do
    local function strip(a:number,b:number)
     local x=side*52.8
     local sz=b-a
     local centerZ=(a+b)*.5
     part(panels,"Promenade",v(9.2,.06,sz),origin*cf(x,.008,centerZ),Color3.fromHex("383658"),Enum.Material.Pavement,false)
     part(panels,"Guide",v(.14,.02,sz),origin*cf(side*48.3,.052,centerZ),Color3.fromHex(if side<0 then "45DBEB" else "FA609E"),Enum.Material.Neon,false)
     for z=a+3,b-1,6 do
      part(panels,"Paver",v(1.6,.03,.16),origin*cf(side*56,.052,z),Color3.fromHex("8190B3"),Enum.Material.SmoothPlastic,false)
     end
    end
    if side>0 then strip(-rear+1,-4);strip(18,34) else strip(-rear+1,34) end
   end
   part(panels,"Driveway",v(10,.064,22),origin*cf(53,.015,7),Color3.fromHex("444248"),Enum.Material.Asphalt,false)
  end
		local l, r, z = 0.36 - left, right - 0.36, 0.36 - rear
		fence(panels, origin, v(l, 0, z), v(r, 0, z))
		fence(panels, origin, v(l, 0, z), v(l, 0, 35.6))
		fence(panels, origin, v(l, 0, 35.6), v(if promo > 0 then -19.25 else -17.95, 0, 35.6))
		fence(panels, origin, v(if promo > 0 then -10.75 else -12.05, 0, 35.6), v(-9, 0, 35.6))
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
				name == "VfxJet"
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
				if name == "VfxJet" then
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
