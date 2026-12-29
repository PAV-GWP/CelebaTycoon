local fs = require("@lune/fs")
local R = require("@lune/roblox")
local function load(path, extra)
	local fn = assert(loadstring(fs.readFile(path)))
	setfenv(
		fn,
		setmetatable(extra, {
			__index = function(_, key)
				return R[key] or getfenv()[key]
			end,
		})
	)
	return fn()
end
local dusk = load("src/shared/Systems/DuskLighting.luau", {})
local decor = load("src/shared/Systems/FestivalDecor.luau", {
	script = { Parent = { DuskLighting = dusk } },
	require = function(module)
		return module
	end,
})
local factory = {
	TryCloneCustomAsset = function()
		return nil
	end,
}
local rep =
	{ Shared = { Systems = { FestivalDecor = decor, AssetHelper = factory, DuskLighting = dusk } } }
local world = load("src/server/Services/FestivalWorld.luau", {
	game = {
		GetService = function(_, key)
			return if key == "ReplicatedStorage" then rep else {}
		end,
	},
	require = function(module)
		return module
	end,
	pcall = pcall,
})
local city = R.Instance.new("Model")
world.start(city)
world.start(city)
local folder = assert(city:FindFirstChild("FestivalGroundworks"))
local spawn, spots, beam = 0, 0, 0
for _, d in folder:GetDescendants() do
	if d:IsA("SpotLight") then
		spots += 1
		assert(not d.Shadows)
	end
	if d:IsA("Beam") then
		beam += 1
		assert(d.Attachment0 and d.Attachment1)
	end
	if d:IsA("SpawnLocation") then
		spawn += 1
		assert(d.Neutral)
	end
end
assert(#city:GetChildren() == 1 and spots == 8 and beam == 8 and spawn == 4)
assert(folder:FindFirstChild("ENCORE CAFE") and folder:FindFirstChild("SODA CLUB"))
local ground = assert(folder:FindFirstChild("Foundation"))
assert(ground.Size.X == 800 and ground.Size.Z == 800 and ground.CanCollide)
print("Festival builder instantiated: 4 spawns, 8 shadowless lights, 2 trucks, 800×800 ground")
for _, title in { "ENCORE CAFE", "SODA CLUB" } do
	local truck = assert(folder:FindFirstChild(title))
	local low = math.huge
	local sill = truck.Counter
	local shade = truck.Valance
	assert(shade.CFrame.Y - shade.Size.Y / 2 - sill.CFrame.Y - sill.Size.Y / 2 > 1.8)
	assert(truck["Menu name"].CFrame.Y - truck["Menu name"].Size.Y / 2 > shade.CFrame.Y + 0.6)
	local faces, blocks, doors = {}, 0, 0
	for _, item in truck:GetDescendants() do
		if item:IsA("Part") then
			assert(item.Shape == R.Enum.PartType.Block and item.Anchored and not item.CanCollide)
			local cf, size = item.CFrame, item.Size
			local height = math.abs(cf.RightVector.Y) * size.X
				+ math.abs(cf.UpVector.Y) * size.Y
				+ math.abs(cf.LookVector.Y) * size.Z
			low = math.min(low, cf.Y - height / 2)
			blocks += 1
			if item.Name == "Rear door" then
				doors += 1
			end
		elseif item:IsA("SurfaceGui") and item.Parent.Name == "Menu name" then
			assert(item.TextLabel.Text == title and item.TextLabel.TextScaled)
			faces[item.Face.Name] = true
		end
	end
	assert(math.abs(low) < 0.001)
	assert(faces.Front and faces.Back and doors == 2 and blocks * 12 < 2500)
	print(title, blocks, blocks * 12)
end
