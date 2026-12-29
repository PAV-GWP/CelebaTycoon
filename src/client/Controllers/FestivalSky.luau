--!strict
local Rep = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Decor = require(Rep.Shared.Systems.FestivalDecor)
local Sky = {}
local C, V, F, p = Color3.fromHex, Vector3.new, CFrame.new, Decor.part
local pink, cyan, dark = C("FF91CA"), C("73E5F4"), C("485172")
local neon = Enum.Material.Neon

local function wheel(parent: Instance): (Model, CFrame)
	local center = V(97, 63, -246)
	local rest = F(center) * CFrame.Angles(0, 0.22, 0)
	local rig = Instance.new("Model")
	rig.Name, rig.Parent = "ObservationWheel", parent
	local pivot = p(rig, "Axle", V(4, 4, 8), rest, cyan, neon)
	pivot.Shape = Enum.PartType.Cylinder
	rig.PrimaryPart = pivot
	for _, side in { -1, 1 } do
		for _, x in { -16, 16 } do
			Decor.rod(parent, center + V(x, -62, side * 8), center + V(0, 0, side * 2), 1.35, dark)
		end
	end
	local function rim(i: number): Vector3
		local t = i * math.pi / 12
		return (rest:PointToWorldSpace(V(math.sin(t) * 32, math.cos(t) * 32, 0)))
	end
	for i = 0, 23 do
		local joint = rim(i)
		Decor.rod(rig, joint, rim(i + 1), 0.38, if i % 2 == 0 then cyan else pink, true)
		if i % 2 == 0 then
			Decor.rod(rig, center, joint, 0.14, C("B9A5E7"), true)
			p(rig, "Gondola", V(2.45, 1.9, 1.85), F(joint), C("C96DB1"))
			p(rig, "Cabin lamp", V(1.7, 0.4, 1.9), F(joint + V(0, 0.38, 0)), cyan, neon)
		end
	end
	return rig, rest
end

function Sky.start(parent: Instance)
	local wheelRig, wheelCF = wheel(parent)
	for i, info in
		{
			{ -138, -296, 101 },
			{ -93, -291, 147 },
			{ -52, -314, 121 },
			{ 26, -314, 113 },
			{ 47, -310, 136 },
			{ 154, -305, 118 },
		}
	do
		local x, z, h = info[1], info[2], info[3]
		local hue = if i % 2 == 0 then C("424C76") else C("615476")
		p(parent, "Distant hotel", V(18, h, 17), F(x, h / 2, z), hue)
		p(parent, "Roof setback", V(12, 5, 12), F(x, h + 2.5, z), dark)
		p(
			parent,
			"Roof light",
			V(12, 0.26, 12),
			F(x, h + 5, z),
			if i % 2 == 0 then cyan else pink,
			neon
		)
		for y = 12, h - 8, 8 do
			for dx = -6, 6, 6 do
				if (y + dx + i) % 5 ~= 0 then
					p(
						parent,
						"Distant window",
						V(2.5, 2.1, 0.11),
						F(x + dx, y, z + 8.54),
						if (y + i) % 3 == 0 then C("EAB8BB") else C("F2CC96"),
						neon
					)
				end
			end
		end
	end
	local bundles = {}
	local palette = { pink, C("FFD291"), cyan, C("A693EB"), C("FFA774") }
	for i, center in { V(-92, 123, -170), V(43, 114, -190), V(114, 103, 136) } do
		local bundle = Instance.new("Model")
		bundle.Name, bundle.Parent = "BalloonCluster", parent
		local tie = p(bundle, "Tether base", V(0.1, 0.1, 0.1), F(center), dark)
		tie.Transparency = 1
		bundle.PrimaryPart = tie
		for j, col in palette do
			local angle = j * 2 * math.pi / #palette
			local at = center + V(math.sin(angle) * 2.1, 3.8 + j % 3, math.cos(angle) * 1.8)
			local ball = p(bundle, "Festival balloon", V(1.8, 2.24, 1.8), F(at), col)
			ball.Shape = Enum.PartType.Ball
			Decor.rod(bundle, center, at - V(0, 0.8, 0), 0.035, C("C9A6BE"))
		end
		bundles[i] = { bundle, center }
	end
	local emitters: { ParticleEmitter } = {}
	for i, pos in { V(-73, 145, -280), V(150, 153, -282), V(-177, 138, 248) } do
		local at = p(parent, "Distant spark origin", V(0.1, 0.1, 0.1), F(pos), dark)
		at.Transparency = 1
		local out = Instance.new("ParticleEmitter")
		out.Enabled = false
		out.Color = ColorSequence.new(if i % 2 == 0 then pink else C("FFD386"), cyan)
		out.Size = NumberSequence.new(0.52, 0.12)
		out.Transparency = NumberSequence.new(0.16, 1)
		out.Lifetime = NumberRange.new(0.8, 1.65)
		out.Speed = NumberRange.new(13, 23)
		out.Acceleration = V(0, -11, 0)
		out.SpreadAngle = Vector2.new(180, 180)
		out.LightEmission = 0.64
		out.Parent = at
		table.insert(emitters, out)
	end
	local elapsed, lastBurst = 0, -1
	local connection: RBXScriptConnection?
	connection = RunService.Heartbeat:Connect(function(dt)
		if not parent.Parent then
			if connection then
				connection:Disconnect()
			end
			return
		end
		elapsed += dt
		if elapsed < 1 / 24 then
			return
		end
		elapsed = 0
		local now = Workspace:GetServerTimeNow() - 1798500000
		wheelRig:PivotTo(wheelCF * CFrame.Angles(0, 0, (now * 0.036) % (2 * math.pi)))
		for i, item in bundles do
			local model, center = item[1] :: Model, item[2] :: Vector3
			model:PivotTo(
				F(
					center
						+ V(
							math.sin(now * 0.42 + i) * 7,
							math.sin(now * 0.6 + i) * 2,
							math.cos(now * 0.27 + i) * 6
						)
				)
			)
		end
		local burst = math.floor(now / 13)
		if lastBurst ~= -1 and lastBurst ~= burst then
			emitters[burst % #emitters + 1]:Emit(38)
		end
		lastBurst = burst
	end)
end
return Sky
