local Route = require("../../src/shared/Systems/CityTrafficRoute")
for _, lanes in { { 131, 185 }, { 121, 175 } } do
	local track = Route.make(lanes[1], lanes[2], 10)
	local lastX, lastZ
	for i = 0, 12000 do
		local x, z, dx, dz = Route.sample(track, track.Total * i / 12000)
		assert(math.abs(x) <= lanes[1] + 1e-5 and math.abs(z) <= lanes[2] + 1e-5)
		assert(math.abs(dx * dx + dz * dz - 1) < 1e-5)
		if lastX then
			assert(math.sqrt((x - lastX) ^ 2 + (z - lastZ) ^ 2) < 0.2)
		end
		lastX, lastZ = x, z
	end
end
print("Both traffic loops: continuity and lane limits passed at 24,002 samples")
