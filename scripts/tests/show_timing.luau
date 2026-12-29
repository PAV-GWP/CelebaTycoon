local T = require("../../src/shared/Systems/ShowTiming")
local count = { Good = 0, Perfect = 0, Miss = 0 }
for i = 0, 5000 do
	local t = i / 200
	local p, c, w = T.sample(t, 5, 14)
	assert(p >= 0 and p <= 1 and c - w / 2 >= 0 and c + w / 2 <= 1 and math.abs(w - 0.14) < 1e-8)
	local result, out = T.resolve(t, 5, 14, 1.8, T.cap(5))
	count[result] += 1
	assert(out == ({ Good = 2.0, Perfect = 2.2, Miss = 1.65 })[result])
	local _, low = T.resolve(t, 1, 14, 1, 1.6)
	local _, high = T.resolve(t, 1, 14, 1.6, 1.6)
	assert(low >= 1 and high <= 1.6)
end
assert(count.Good > 0 and count.Perfect > 0 and count.Miss > 0)
assert(T.Cooldown == 1.25 and T.Duration == 25 and T.cap(1) == 1.6 and T.cap(5) == 3)
print("Timing coverage, score deltas, cooldown constant, 25 s and mic thresholds passed")
