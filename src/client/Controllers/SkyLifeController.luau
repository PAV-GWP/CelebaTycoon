--!strict
local Rep = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Decor = require(Rep.Shared.Systems.FestivalDecor)
local Sky = {}
local C, V, F, p = Color3.fromHex, Vector3.new, CFrame.new, Decor.part
local pink, cyan, dark = C("FF91CA"), C("73E5F4"), C("485172")
local neon = Enum.Material.Neon

type Cabin = { model: Model, offset: CFrame }
local function wheel(parent: Instance): (Model, CFrame, { Cabin })
	local cabins: { Cabin } = {}
	local center = V(106, 63, -296)
	local rest = F(center) * CFrame.Angles(0, 0.22, 0)
	local rig = Instance.new("Model")
	rig.Name, rig.Parent = "ObservationWheel", parent
	local pivot = p(rig, "Axle", V(4, 4, 8), rest, cyan, neon)
	pivot.Shape = Enum.PartType.Cylinder
	rig.PrimaryPart = pivot
	local environment = Rep:FindFirstChild("CustomAssets")
	local visuals = environment and environment:FindFirstChild("Environment")
	local source = visuals and visuals:FindFirstChild("FerrisWheel")
	local importedWheel = source and source:IsA("Model") and source:GetAttribute("SourceAssetId") ~= nil
	if importedWheel and source and source:IsA("Model") then
		local mesh = source:Clone()
		mesh:PivotTo(rest)
		mesh.Parent = rig
	end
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
		if not importedWheel then Decor.rod(rig, joint, rim(i + 1), 0.38, if i % 2 == 0 then cyan else pink, true) end
		if i % 2 == 0 then
			Decor.rod(rig, center, joint, 0.14, C("B9A5E7"), true)
			local box = Instance.new("Model")
			box.Name, box.Parent = "Gondola", parent
			local at = F(joint) * rest.Rotation
			box.PrimaryPart = p(box, "Glass", V(3.2, 2.4, 2.75), at, C("485780"))
			p(box, "Cabin lamp", V(2.84, 0.96, 2.84), at * F(0, 0.29, 0), C("FFD3AC"), neon)
			p(
				box,
				"Skirt",
				V(3.4, 0.95, 2.9),
				at * F(0, -0.89, 0),
				if i % 4 == 0 then pink else cyan
			)
			p(box, "Cap", V(3.51, 0.33, 3), at * F(0, 1.22, 0), dark)
			p(box, "Window frame", V(0.19, 1, 2.93), at * F(0, 0.29, 0), dark)
			table.insert(cabins, { model = box, offset = rest:ToObjectSpace(at) })
		end
	end
	return rig, rest, cabins
end

function Sky.start(parent: Instance)
	local wheelRig, wheelCF, cabins = wheel(parent)
	local colors = { C("00E5FF"), C("FF2E93"), C("FFB800"), C("A855F7"), C("22E575") }
	local beams: { Attachment } = {}
	for i, id in { 2, 6, 10, 14, 17, 23, 24, 30 } do
		local building =
			assert(parent.Parent):WaitForChild("BrickQuarter"):FindFirstChild("Street block " .. id)
		local roof = building and building:FindFirstChild("Roof parapet")
		if roof and roof:IsA("BasePart") then
			local center=roof.CFrame.Position
   local offset=if math.abs(center.Z)>200 then V(0,7,math.sign(center.Z)*9) else V(math.sign(center.X)*10,7,0)
   local base=F(center+offset)
			local col = colors[(i - 1) % 5 + 1]
			p(parent, "Plinth", V(2.5, 7, 2.5), base * F(0, -3.5, 0), dark)
			p(parent, "Yoke", V(4, 1, 4), base, dark)
			local can = p(
				parent,
				"Spot",
				V(3.2, 3.8, 3.8),
				base * F(0, 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
				dark
			)
			can.Shape = Enum.PartType.Cylinder
			local lens = p(parent, "Lens", V(0.22, 3.4, 3.4), can.CFrame * F(1.7, 0, 0), col, neon)
			lens.Shape = Enum.PartType.Cylinder
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = lens, lens
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1, beam.FaceCamera = a, b, true
			beam.Width0, beam.Width1, beam.LightEmission = 2.7, 32, 0.55
			beam.Color = ColorSequence.new(col)
			beam.Transparency = NumberSequence.new(0.68, 1)
			beam.Parent = lens
			table.insert(beams, b)
		end
	end
	for i, info in
		{
			{ -138, -296, 101 },
			{ -93, -291, 147 },
			{ -52, -314, 121 },
			{ 43, -320, 113 },
			{ 68, -331, 136 },
			{ 171, -305, 118 },
		}
	do
		local x, z, h = info[1], info[2], info[3]
		h=math.floor(h*.69)
		local hue = if i % 2 == 0 then C("424C76") else C("615476")
		local custom=Rep:FindFirstChild("CustomAssets")
		local env=custom and custom:FindFirstChild("Environment")
		local source=env and env:FindFirstChild("CitySkyscrapers")
		local imported=source and source:FindFirstChildWhichIsA("MeshPart",true)
		if imported and imported:IsA("MeshPart") then
			local mesh=imported:Clone()
			mesh.Name="Distant hotel"
			mesh.Size=V(18,h,17)
			mesh.CFrame=F(x,h/2,z)
			mesh.Color=hue
			mesh.Parent=parent
		else
			p(parent, "Distant hotel", V(18, h, 17), F(x, h / 2, z), hue)
		end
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
	for i, pos in { V(91, 145, -300), V(213, 173, -244), V(-224, 152, 254) } do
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
	local rocket = p(parent, "Comet", V(0.7, 0.7, 0.7), F(), cyan, neon)
	rocket.Shape = Enum.PartType.Ball
	local tail = Instance.new("ParticleEmitter")
	tail.Rate, tail.Lifetime, tail.Speed, tail.Size, tail.LightEmission =
		42, NumberRange.new(0.28), NumberRange.new(0), NumberSequence.new(0.62, 0), 0.8
	tail.Parent = rocket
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
		for _, cabin in cabins do
			local mount = wheelRig:GetPivot() * cabin.offset
			cabin.model:PivotTo(F(mount.Position) * wheelCF.Rotation)
		end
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
		for i, b in beams do
			local pos = (b.Parent :: BasePart).CFrame.Position
			b.Position = (b.Parent :: BasePart).CFrame:VectorToObjectSpace(
				V(
					-pos.X * 0.86 + math.sin(now * 0.29 + i) * 80,
					180,
					-pos.Z * 0.78 + math.cos(now * 0.26 + i) * 64
				)
			)
		end
		local burst = math.floor(now / 4)
		local phase = now % 4
		local emitter = emitters[burst % #emitters + 1]
		local col = colors[burst % 5 + 1]
		rocket.CFrame = F(
			(emitter.Parent :: BasePart).CFrame.Position
				- V(0, 90 * math.max(0, 1 - phase / 1.26) ^ 2, 0)
		)
		rocket.Transparency = if phase < 1.26 then 0 else 1
		tail.Enabled = phase < 1.26
		if phase >= 1.26 and lastBurst ~= burst then
			emitter.Color = ColorSequence.new(col, colors[(burst + 2) % 5 + 1])
			emitter:Emit(64)
			tail.Color = ColorSequence.new(colors[(burst + 1) % 5 + 1])
			lastBurst = burst
		end
	end)
end
return Sky
