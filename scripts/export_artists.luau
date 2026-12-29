--!strict
-- Export only the five NPCs from the team's original Studio place backup.
-- Usage: lune run scripts/export_artists.luau OriginalArtistBackup.rbxl
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local source = assert(process.args[1], "Pass the local Studio place backup")
local place = rb.deserializePlace(fs.readFile(source))
local world = place:FindFirstChildOfClass("Workspace")
assert(world, "Workspace missing")
local names = {
	["KISHLAK - NPC"] = "1212",
	["DARK PRINCE - NPC"] = "GloomLord",
	["MADK1D - NPC"] = "CrazyK1d",
	["EGOR KREED - NPC"] = "IgorKryp",
	["MACAN - NPC"] = "Bratan",
}
local cf, v, r = rb.CFrame.new, rb.Vector3.new, rb.CFrame.Angles
local folder = "assets/CustomAssets/Artists/"
local pending = {}
for old, name in names do
	local original = world:FindFirstChild(old, true)
	assert(original and original:IsA("Model"), old .. " not found")
	local m = original:Clone()
	m.Name = name
	local hum = assert(m:FindFirstChildOfClass("Humanoid"), old .. " missing humanoid")
	assert(hum.RigType == rb.Enum.HumanoidRigType.R15, old .. " not R15")
	local root = assert(m:FindFirstChild("HumanoidRootPart"), old .. " missing root")
	local hand = assert(m:FindFirstChild("RightHand"), old .. " missing right hand")
	local count = 0
	for _, child in m:GetDescendants() do
		if child:IsA("LuaSourceContainer") or child:IsA("BillboardGui") or child:IsA("Sound") then
			child:Destroy()
		elseif child:IsA("BasePart") then
			child.Anchored = child == root
			child.CanCollide = false
			child.CanTouch = false
			child.CanQuery = false
		elseif child:IsA("Accessory") then
			count += 1
		end
	end
	m.PrimaryPart = root
	hum.DisplayDistanceType = rb.Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = rb.Enum.HumanoidHealthDisplayType.AlwaysOff
	local function mic(n: string, size: any, offset: any, color: string, shape: string)
		local part = rb.Instance.new("Part")
		part.Name = n
		part.Size = size
		part.CFrame = hand.CFrame * offset
		part.Shape = rb.Enum.PartType[shape]
		part.Material = rb.Enum.Material.Metal
		part.Color = rb.Color3.fromHex(color)
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		part.CastShadow = false
		part.Parent = m
		local weld = rb.Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = hand, part
		weld.Parent = part
	end
	local grip = cf(0, -0.18, -0.26) * r(math.rad(-65), 0, math.pi / 2)
	mic("StageMicHandle", v(0.92, 0.18, 0.18), grip, "1C1E24", "Cylinder")
	mic("MicBand", v(0.09, 0.22, 0.22), grip * cf(0.32, 0, 0), "FF7955", "Cylinder")
	mic("StageMicCap", v(0.34, 0.34, 0.34), cf(0, 0.04, -0.72), "C4C8D0", "Ball")
	m:SetAttribute("HasMicrophone", true)
	m:SetAttribute("WardrobeSource", "OriginalStudioModel")
	local bytes = rb.serializeModel({ m }, true)
	local verify = rb.deserializeModel(bytes)[1]
	assert(
		verify.Name == name and verify:FindFirstChild("StageMicHandle"),
		name .. " export invalid"
	)
	for _, child in verify:GetDescendants() do
		assert(
			not child:IsA("LuaSourceContainer") and not child:IsA("Sound"),
			"Unexpected embedded content"
		)
	end
	for _, required in
		{ "Waist", "Neck", "RightShoulder", "LeftShoulder", "LeftElbow", "RightElbow" }
	do
		local joint = verify:FindFirstChild(required, true)
		assert(
			joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")),
			name .. " missing " .. required
		)
	end
	pending[name] = bytes
	print(name, "accessories", count, "objects", #verify:GetDescendants())
end
for name, bytes in pending do
	fs.writeFile(folder .. name .. ".rbxmx", bytes)
end
print("PASS: original five R15 models, microphones, joints and serialization")
