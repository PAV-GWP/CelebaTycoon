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
