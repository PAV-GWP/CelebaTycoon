-- Headless controller test. Roblox layout, input and rendering still need a Studio pass.
local R = require("@lune/roblox")
local fs = require("@lune/fs")
local U = require("../../src/shared/Config/UpgradeConfig")
local time, width = 0, 664
local objects = {}
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
		end,
	}
end
local function new(class)
	local obj = {
		ClassName = class,
		Activated = signal(),
		AbsolutePosition = R.Vector2.zero,
		AbsoluteSize = R.Vector2.new(width, 180),
		GetPropertyChangedSignal = signal,
	}
	table.insert(objects, obj)
	return obj
end
local function find(name)
	for _, obj in objects do
		if obj.Name == name then
			return obj
		end
	end
end
local requested = {}
local folder = {
	Shared = {
		Config = { UpgradeConfig = U },
		Systems = { ShowTiming = require("../../src/shared/Systems/ShowTiming") },
	},
}
function folder:FindFirstChild(id)
	if id == "CustomAssets" or id == "Upgrades" or U.ById[id] then
		return self
	end
	requested[id] = true
	if id == "MicSound_1" then
		return nil
	end
	return {
		Archivable = true,
		IsA = function(_, class)
			return class == "Model"
		end,
		FindFirstChildWhichIsA = function()
			return true
		end,
		Clone = function()
			return {
				GetDescendants = function()
					return {}
				end,
				GetBoundingBox = function()
					return R.CFrame.new(), R.Vector3.new(12, 4, 8)
				end,
			}
		end,
	}
end
local tween = {
	Create = function()
		return { Play = function() end }
	end,
}
local module = assert(loadstring(fs.readFile("src/client/Controllers/VenueView.luau")))
setfenv(
	module,
	setmetatable({
		game = {
			GetService = function(_, key)
				return if key == "ReplicatedStorage" then folder else tween
			end,
		},
		require = function(x)
			return x
		end,
		Instance = { new = new },
		TweenInfo = {
			new = function()
				return {}
			end,
		},
		os = {
			clock = function()
				return time
			end,
		},
	}, {
		__index = function(_, k)
			return R[k] or getfenv()[k]
		end,
	})
)
local view = module()
local sent
local function mount(levels, cash, ru)
	objects, requested, sent = {}, {}, nil
	return view.mount(
		new("Frame"),
		new("ScrollingFrame"),
		{
			Cash = cash,
			OwnedCelebs = { twelve_twelve = { TracksReleased = 0 } },
			Upgrades = levels,
			MaxArena = U.StageStatus(levels).MaxArena,
		},
		ru,
		function(id)
			sent = id
		end,
		width < 800,
		width < 388
	)
end
for _, w in { 188, 228, 668, 900 } do
	width = w
	local rotate, update =
		mount({ Stage = 1, MicSound = 0, Promo = 0, LightsFX = 0, Cars = 0 }, 190, true)
	assert(requested.MicSound_1 and requested.Promo_1 and requested.Stage_2)
	assert(find("Buy_MicSound").Interactable and not find("Buy_Promo").Interactable)
	find("Buy_MicSound").Activated.fire()
	assert(sent == "MicSound")
	update(5000)
	assert(find("Buy_Promo").Interactable and not find("Buy_Stage").Interactable)
	find("Buy_Stage").Activated.fire()
	assert(sent == "MicSound")
	local missing, camera = false, nil
	for _, obj in objects do
		if obj.Text == "Нет превью" then
			missing = true
		end
		if obj.ClassName == "Camera" then
			camera = obj
		end
	end
	assert(missing and camera and camera.CFrame)
	local before = camera.CFrame
	time += 1
	rotate()
	assert(before ~= camera.CFrame)
	local _, refresh =
		mount({ Stage = 1, MicSound = 1, Promo = 1, LightsFX = 1, Cars = 0 }, 499, false)
	assert(not find("Buy_Stage").Interactable)
	refresh(500)
	assert(find("Buy_Stage").Interactable)
	find("Buy_Stage").Activated.fire()
	assert(sent == "Stage")
	mount({ Stage = 3, MicSound = 1, Promo = 5, LightsFX = 2, Cars = 0 }, 1e6, true)
	assert(requested.MicSound_2 and requested.Car_1 and requested.Stage_4)
	assert(find("Buy_MicSound").Text == "$450" and find("Buy_Cars").Text == "$25 000")
	mount({ Stage = 5, MicSound = 5, Promo = 5, LightsFX = 5, Cars = 3 }, 1e6, true)
	assert(not find("Buy_Stage"))
	local trophy = false
	for _, obj in objects do
		if obj.Text == "МАКСИМАЛЬНАЯ АРЕНА ★" then
			trophy = true
		end
	end
	assert(trophy)
end
print("Venue mock: RU/EN, missing asset, orbit, affordability, lock, catch-up, final status passed")
