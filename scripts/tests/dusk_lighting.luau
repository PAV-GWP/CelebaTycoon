local fs = require("@lune/fs")
local r = require("@lune/roblox")
local mod = assert(loadstring(fs.readFile("src/shared/Systems/DuskLighting.luau")))
setfenv(
	mod,
	setmetatable({}, {
		__index = function(_, k)
			return r[k] or getfenv()[k]
		end,
	})
)
local D = mod()
local lighting = r.Instance.new("Lighting")
r.Instance.new("Sky").Parent = lighting
r.Instance.new("BloomEffect").Parent = lighting
D.install(lighting)
D.install(lighting)
assert(
	math.abs(lighting.Brightness - 1.65) < 1e-4
		and math.abs(lighting.ExposureCompensation + 0.15) < 1e-4
)
local fx = lighting:FindFirstChild("CelebaBloom")
assert(fx and math.abs(fx.Threshold - 1.85) < 1e-4)
assert(#lighting:GetChildren() == 4)
local part = r.Instance.new("Part")
part.Color = r.Color3.new(1, 1, 1)
part.Material = r.Enum.Material.Neon
D.tune(part)
D.tune(part)
assert(math.max(part.Color.R, part.Color.G, part.Color.B) <= 0.780001)
local lamp = r.Instance.new("PointLight")
lamp.Brightness = 6
lamp.Shadows = true
D.tune(lamp)
assert(lamp.Brightness <= 1.2 and not lamp.Shadows)
print("Dusk verified: settings, idempotent replacement, neon and light caps")
