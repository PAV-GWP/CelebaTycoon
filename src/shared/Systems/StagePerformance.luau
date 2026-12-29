--!strict
-- Original stage gestures driven by game time; no external animation or audio asset needed.
local CharacterFactory = require(script.Parent.CharacterFactory)

local StagePerformance = {}

type Profile = { energy: number, reach: number, sweep: number, twist: number, bounce: number }
local PROFILES: { [number]: Profile } = {
	[1] = { energy = 0.9, reach = 0.76, sweep = 1.0, twist = 1.25, bounce = 0.16 },
	[2] = { energy = 0.77, reach = 0.78, sweep = 1.3, twist = 0.76, bounce = 0.11 },
	[3] = { energy = 1.1, reach = 1.05, sweep = 0.82, twist = 0.95, bounce = 0.22 },
	[4] = { energy = 0.95, reach = 1.12, sweep = 1.1, twist = 0.95, bounce = 0.15 },
	[5] = { energy = 1.0, reach = 0.84, sweep = 0.82, twist = 0.7, bounce = 0.18 },
}

function StagePerformance.Bob(beat: number, tier: number, active: boolean, boost: number): number
	local p = PROFILES[tier] or PROFILES[1]
	return math.sin(beat * math.pi) ^ 2
		* (if active then p.bounce + 0.12 * math.clamp(boost, 0, 1) else 0.035)
end

function StagePerformance.Apply(
	joints: CharacterFactory.RigJoints,
	beat: number,
	tier: number,
	active: boolean,
	boost: number
)
	local p = PROFILES[tier] or PROFILES[1]
	local power = if active then p.energy + math.clamp(boost, 0, 1) * 0.16 else 0.18
	local a = beat * math.pi
	local sway, step = math.sin(a), math.sin(a * 2)
	-- Each singer keeps the microphone arm steady; the free arm switches
	-- smoothly between pointing, sweeping the front row, and beat accents.
	local slow = beat * math.pi / 8 + tier * 0.7
	local reach = (55 + 30 * math.sin(slow) + 10 * step) * p.reach
	local sweep = (12 + 19 * math.sin(slow + math.pi / 2)) * sway * p.sweep
	local twist = 13 * sway * p.twist
	local rad = math.rad
	local setT = CharacterFactory.SetJointTransform
	setT(
		joints.Waist,
		CFrame.Angles(rad((3 + step * 4) * power), rad(twist * power), rad(-sweep * 0.19 * power))
	)
	setT(joints.Neck, CFrame.Angles(rad(5 * step * power), rad(-twist * 0.55 * power), 0))
	setT(joints.RightShoulder, CFrame.Angles(rad(-79 + 4 * step * power), rad(-15), rad(9)))
	setT(joints.RightElbow, CFrame.Angles(rad(65 + 3 * sway), 0, 0))
	setT(joints.LeftShoulder, CFrame.Angles(rad(-12 - reach * power), 0, rad(sweep * power)))
	setT(joints.LeftElbow, CFrame.Angles(rad(20 + 26 * math.abs(step) * power), 0, 0))
	setT(joints.LeftHip, CFrame.Angles(rad(8 * sway * power), 0, 0))
	setT(joints.RightHip, CFrame.Angles(rad(-8 * sway * power), 0, 0))
end

return StagePerformance
