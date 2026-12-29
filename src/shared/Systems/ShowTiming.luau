--!strict
local Timing = {}
Timing.Cooldown = 1.25
Timing.Duration = 25

function Timing.cap(micLevel: number): number
	return ({ 1.6, 1.9, 2.25, 2.6, 3 })[math.clamp(math.floor(micLevel), 1, 5)]
end

-- The integral of an accelerating speed drives one continuous left-right runner.
function Timing.sample(elapsed: number, lights: number, seed: number): (number, number, number)
	local t = math.clamp(elapsed, 0, Timing.Duration)
	local phase = (0.66 * t * (1 + 0.175 * t / Timing.Duration)) % 2
	local runner = if phase <= 1 then phase else 2 - phase
	local center = 0.5 + 0.235 * math.sin(0.83 * t + seed * 0.319) + 0.05 * math.sin(1.69 * t)
	local width = 0.08 + 0.015 * (math.clamp(math.floor(lights), 1, 5) - 1)
	return runner, center, width
end

function Timing.resolve(
	elapsed: number,
	lights: number,
	seed: number,
	hype: number,
	maximum: number
): (string, number)
	local runner, center, width = Timing.sample(elapsed, lights, seed)
	local error = math.abs(runner - center)
	local hit = if error <= width * 0.5 then "Perfect" elseif error <= 0.13 then "Good" else "Miss"
	local delta = if hit == "Perfect" then 0.4 elseif hit == "Good" then 0.2 else -0.15
	return hit, math.round(math.clamp(hype + delta, 1, maximum) * 100) / 100
end
return Timing
