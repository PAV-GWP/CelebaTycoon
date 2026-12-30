--!strict
-- All assets are baked. No avatar API, async loading or mutable random stream on spawn.
local A = {}
local w: any = game:GetService("ReplicatedStorage"):WaitForChild("CustomAssets"):WaitForChild("NpcWardrobe")
local function pool(n: string): { any }
	local v = w:WaitForChild(n):GetChildren()
	table.sort(v, function(a, b)
		return a.Name < b.Name
	end)
	return v
end
local shirts, pants, hairs, hats, backs, faces =
	pool("Shirts"), pool("Pants"), pool("Hairs"), pool("Headwear"), pool("BackGear"), pool("Faces")
local skin = { "FFDBB8", "F2C49D", "DBA577", "C1875F", "A76D48", "824C35", "593528" }
local tints = { "FFFFFF", "F8E3CD", "CF9876", "BD8B60", "AB8878", "8C746C", "F99DCF", "94EAF5", "BAABFF" }
local function subset(t: { any }, ids: { number })
	local result = {}
	for _, v in t do
		if table.find(ids, tonumber(v.Name:sub(1, 2))) then
			table.insert(result, v)
		end
	end
	return result
end
local phones = subset(hats, { 2, 13, 16, 18 })
local shades = subset(hats, { 1, 3, 6, 12, 14, 15, 19, 20, 21, 24, 27, 28 })
local caps = subset(hats, { 5, 8, 9, 10, 11, 17, 22, 23, 25, 26 })
local neutral = subset(
	pants,
	{ 1, 2, 5, 6, 8, 9, 12, 15, 16, 18, 20, 21, 22, 23, 24, 26, 27, 28, 30, 33, 40, 41, 42, 45, 48, 51, 55, 62 }
)
local sporty = subset(pants, { 2, 3, 7, 9, 14, 25, 29, 38, 51 })
local function mount(m: any, src: any, slot: string, tint: Color3?)
	local acc = src:Clone()
	local handle = acc.Handle
	local a = handle:FindFirstChildOfClass("Attachment")
	local b = m:FindFirstChild(a.Name, true)
	if not b or not b:IsA("Attachment") then
		acc:Destroy()
		return
	end
	local mesh = handle:FindFirstChildOfClass("SpecialMesh")
	if tint then
		if mesh then
			mesh.VertexColor = Vector3.new(tint.R, tint.G, tint.B)
		else
			handle.Color = tint
		end
	end
	local j = Instance.new("Weld")
	j.Name = "AccessoryWeld"
	j.Part0 = b.Parent
	j.Part1 = handle
	j.C0 = b.CFrame
	j.C1 = a.CFrame
	handle.CFrame = b.WorldCFrame * j.C1:Inverse()
	j.Parent = handle
	acc.Name = slot
	acc.Parent = m
	m:SetAttribute(slot .. "Id", src.Name)
end
local function choose(t: { any }, i: number, avoid: any)
	for j = 0, #t - 1 do
		local v = t[1 + (i + j) % #t]
		if not avoid or not avoid[v.Name] then
			return v
		end
	end
	return t[1 + i % #t]
end
export type Role = "Fan" | "Street" | "Cafe" | "Vendor" | "VIP"
function A.CreateRandomNpc(seed: number, role: Role, baseTemplate: Model?, opts: any?): Model
	local opt = opts or {}
	local r = Random.new(seed)
	local function pick(t: { any })
		return t[r:NextInteger(1, #t)]
	end
	local m: any = (baseTemplate or w.StreetR15):Clone()
	m.PrimaryPart = m.HumanoidRootPart
	if baseTemplate then
		for _, x in m:GetChildren() do
			if
				x:IsA("Accessory")
				or x:IsA("Clothing")
				or x:IsA("BodyColors")
				or (x:IsA("BasePart") and x.Name ~= "HumanoidRootPart" and not x:FindFirstChildWhichIsA("Motor6D"))
			then
				x:Destroy()
			end
		end
		for _, x in m:GetDescendants() do
			if x:IsA("LuaSourceContainer") or x:IsA("Sound") or x:IsA("Decal") then
				x:Destroy()
			end
		end
	end
	local c = Color3.fromHex(pick(skin))
	local bc = Instance.new("BodyColors")
	bc.HeadColor3 = c
	bc.TorsoColor3 = c
	bc.LeftArmColor3 = c
	bc.RightArmColor3 = c
	bc.LeftLegColor3 = c
	bc.RightLegColor3 = c
	bc.Parent = m
	for _, x in m:GetChildren() do
		if x:IsA("BasePart") then
			x.Color = c
		end
	end
	-- Coprime strides visit every top and hairstyle once per cycle.
	local top = choose(shirts, opt.top or seed * 13 + 3, opt.avoidTop)
	local hair = choose(hairs, opt.hair or seed * 17 + 2, opt.avoidHair)
	local style = top:GetAttribute("Style")
	local bottom = pick(
		if opt.sport
			then sporty
			elseif style == "Street" or role == "Vendor" or r:NextNumber() < 0.55 then neutral
			else pants
	)
	local face = pick(faces)
	top:Clone().Parent = m
	bottom:Clone().Parent = m
	local d = face:Clone()
	d.Name = "face"
	d.Parent = m.Head
	mount(m, hair, "Hair", Color3.fromHex(tints[r:NextInteger(1, if role == "Fan" or role == "VIP" then 9 else 6)]))
	if opt.fortune then
		mount(m, pick(shades), "Headwear", nil)
	elseif opt.phones then
		mount(m, pick(phones), "Headwear", nil)
	elseif role == "Vendor" then
		mount(m, pick(caps), "Headwear", nil)
	elseif r:NextNumber() < 0.55 then
		local cap = table.find(
			{ 2, 3, 8, 9, 10, 13, 14, 17, 24, 25, 27, 28, 31, 37, 38 },
			tonumber(hair.Name:sub(1, 2))
		) ~= nil
		mount(m, pick(if role == "VIP" or not cap then shades else hats), "Headwear", nil)
	end
	if not opt.noBag and r:NextNumber() < 0.25 then
		mount(m, pick(backs), "BackGear", nil)
	end
	local scale = r:NextNumber(0.91, 1.07)
	m:ScaleTo(scale * (opt.scale or 1))
	m.Name = role
	m:SetAttribute("NpcRole", role)
	m:SetAttribute("StyleSeed", seed)
	m:SetAttribute("TopId", top.Name)
	m:SetAttribute("BottomId", bottom.Name)
	m:SetAttribute("FaceId", face.Name)
	return m
end
return A
