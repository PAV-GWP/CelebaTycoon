--!strict
local R = game:GetService("ReplicatedStorage")
local Factory = require(R.Shared.Systems.CharacterFactory)
local A = R:WaitForChild("CustomAssets")
local Fleet = {}
local flights: any = {}
local V, F, C = Vector3.new, CFrame.new, Color3.fromHex
local types = { "Balloon", "Carpet", "Heli", "Jet" }
local gold = "FFC94A"
local function anchor(m: Instance, n: string, at: Vector3)
	local p = Instance.new("Part")
	p.Size = V(0.1, 0.1, 0.1)
	p.Transparency = 1
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Name = n
	p.Position = at
	p.Parent = m
	return p
end
local function attach(p: BasePart, pos: Vector3)
	local t = Instance.new("Attachment")
	t.Position = pos
	t.Parent = p
	return t
end
local function spawnOne(f: any, k: number, j: number, n: number)
	local src = ({ A.Environment.Balloon, A.Hub.PulseCarpet, A.SkyVIP.VIPHeli, A.SkyVIP.VIPJet })[k]
	local m = src:Clone()
	m.Name = types[k] .. j
	local tone = if f.rank > 1 then gold else ({ "FF6377", "36F5FA", "B78CFF", "6FFBFF" })[k]
	if k == 1 then
		m:ScaleTo(src:GetScale() * 0.65)
		local cf = m:GetBoundingBox()
		m:PivotTo(cf:Inverse() * m:GetPivot())
		m.WorldPivot = CFrame.identity
	elseif k == 2 then
		m:ScaleTo(src:GetScale() * 1.08)
		m:PivotTo(CFrame.identity)
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false
			if f.rank > 1 and (p.Name == "Body" or k <= 2) then
				p.Color = C(gold)
			end
		end
	end
	local core = anchor(m, "Carrier", V(0, 0, 0))
	m.PrimaryPart = core
	local b: any = { m = m, k = k, j = j, arms = {}, phase = (j - 1) * math.pi * 0.5 }
	if k < 3 then
		if k == 1 then
			local basket = anchor(m, "VIPBasket", V(0, -5, 0))
			basket.Size = V(3.35, 0.27, 2.1)
			basket.Color = C(gold)
			basket.Transparency = 0
		end
		for i = 1, if k == 1 then 2 else 1 do
			local rig, stick = Factory.ConcertNpc(
				f.seed + (k - 1) * 8 + (j - 1) * 2 + i,
				"VIP",
				{ scale = if k == 1 then 0.38 else 0.62, noBag = true },
				C(tone),
				if k == 1 then F((i * 2 - 3) * 0.84, -4.88, -0.75) else F(0, 0.14, 0),
				m
			)
			if stick then
				stick.Size = V(0.12, 0.98, 0.12)
			end

			table.insert(b.arms, Factory.GetRigJoints(rig))
		end
	end
	if k == 3 then
		b.rotor = m.Rotor
		b.hub = m.Rotor:GetPivot()
		local s = anchor(f.aim, "StageLight", f.origin:PointToWorldSpace(V(0, 4, -21)))
		s.Parent = f.aim
		local beam = Instance.new("Beam")
		beam.Attachment0 = attach(core, V(0, -1.7, -2))
		beam.Attachment1 = attach(s, Vector3.zero)
		beam.Width0 = 0.3
		beam.Width1 = 8
		beam.FaceCamera = true
		beam.LightEmission = 0.8
		beam.Transparency = NumberSequence.new(0.69, 0.96)
		beam.Color = ColorSequence.new(C("FFEEB2"))
		beam.Parent = core
	elseif k == 2 or k == 4 then
		local length = if k == 2 then 3 else 7
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(C(tone))
		e.LightEmission = 1
		e.Rate = 10
		e.Size = NumberSequence.new(0.7, 0)
		e.Lifetime = NumberRange.new(0.45, 1.1)
		e.Speed = NumberRange.new(0.4, 1.8)
		e.Parent = attach(core, V(0, 0, length))
		if k == 4 then
			for _, x in { -1.58, 1.58 } do
				local trail = Instance.new("Trail")
				trail.Attachment0 = attach(core, V(x, 0.3, 5))
				trail.Attachment1 = attach(core, V(x, -0.34, 5))
				trail.Lifetime = 0.63
				trail.Transparency = NumberSequence.new(0.05, 1)
				trail.Color = ColorSequence.new(C(tone), C("F348CB"))
				trail.LightEmission = 1
				trail.FaceCamera = true
				trail.Parent = core
			end
		end
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "Seats"
	sign.MaxDistance = if f.rank > 1 then 78 else 55
	sign.Size = UDim2.fromOffset(103, 21)
	sign.StudsOffsetWorldSpace = V(0, if k == 1 then 6 else 4, 0)
	sign.Parent = core
	local t = Instance.new("TextLabel")
	t.BackgroundColor3 = C("13183A")
	t.BackgroundTransparency = 0.18
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = C(tone)
	t.TextSize = 13
	t.Text = "VIP" .. (if f.rank > 1 then " ×" .. f.rank else "") .. "  +" .. n
	t.Size = UDim2.fromScale(1, 1)
	t.Parent = sign
	Instance.new("UICorner", t).CornerRadius = UDim.new(1, 0)
	m:SetAttribute("VIPFans", n)
	m:SetAttribute("Rank", f.rank)
	table.insert(f.boats, b)
end
function Fleet.Begin(plot: Model, origin: CFrame, total: number, now: number)
	if flights[plot] then
		flights[plot].folder:Destroy()
		flights[plot] = nil
	end
	if total <= 80 then
		return
	end
	local g = Instance.new("Folder")
	g.Name = "VIPFleet_" .. plot.Name
	g:SetAttribute("VIPFans", total - 80)
	g.Parent = workspace
	local points = Instance.new("Folder")
	points.Name = "Lights"
	points.Parent = g
	local f: any = {
		aim = points,
		folder = g,
		seed = 9000 + math.floor(now) * 31,
		origin = origin,
		started = now,
		last = 0,
		boats = {},
		plan = {},
		rank = if total >= 2000 then 10 elseif total >= 1000 then 5 elseif total >= 500 then 2 else 1,
	}
	flights[plot] = f
	-- Fill partial flights, including the 5/10/15-seat bridges before the next tier.
	for k, base in { 80, 125, 190, 315 } do
		local amt = math.min(total, ({ 125, 190, 315, total })[k]) - base
		if amt <= 0 then
			break
		end
		local unit = ({ 10, 15, 30, 75 })[k]
		local count = math.min(4, math.ceil(amt / unit))
		for j = 1, count do
			local seats = if amt > unit * (count - j + 1) then math.ceil(amt / (count - j + 1)) else math.min(unit, amt)
			table.insert(f.plan, { k, j, seats })
			amt -= seats
		end
	end
end
function Fleet.Leave(plot: Model, now: number)
	local f = flights[plot]
	if f then
		f.exit = now
	end
end
function Fleet.Step(now: number)
	for plot, f in flights do
		if not plot.Parent or f.exit and now - f.exit > 3.1 then
			f.folder:Destroy()
			flights[plot] = nil
			continue
		end
		local dist = (workspace.CurrentCamera.CFrame.Position - f.origin.Position).Magnitude
		if now - f.last < (if dist > 260 then 0.12 elseif dist > 160 then 0.048 else 0.016) then
			continue
		end
		f.last = now
		local age = now - f.started
		if not f.exit and #f.boats < #f.plan and age > #f.boats * 0.11 then
			spawnOne(f, table.unpack(f.plan[#f.boats + 1]))
		end
		for index, b in f.boats do
			local k, j = b.k, b.j
			local a = age * ({ 0.12, 0.41, 0.32, 0.52 })[k] + b.phase
			local dx, dz = math.cos(a), math.sin(a)
			local out = if f.exit
				then ((now - f.exit) / 3) ^ 2
				else math.clamp(1 - (age - 0.11 * (index - 1)) / 3, 0, 1) ^ 2
			local y = ({ 28, 21, 42, 61 })[k] + ({ 2, 1.7, 3, 5 })[k] * math.sin(a * 2 + age * 0.44)
			local pos = if k == 1
				then V((if j % 2 == 0 then -1 else 1) * (32 + dx * 3), y, if j <= 2 then 24 + dz * 3 else -17 + dz * 3)
				elseif k == 2 then V(19 * dx, y, 10 + 10 * dz)
				elseif k == 3 then V(43 * dx, y, 34 * dz)
				else V(48 * dx, y, 41 * dz)
			local cf = f.origin
				* CFrame.lookAt(
					pos + V(if pos.X >= 0 then out * 72 else -out * 72, out * 28, -out * 66),
					pos
						+ V(if pos.X >= 0 then out * 72 else -out * 72, out * 28, -out * 66)
						+ (if k == 1 then V(-pos.X, 0, -pos.Z) else V(-dz, 0, dx * 0.83))
				)
			b.m:PivotTo(cf)
			if not b.m.Parent then
				b.m.Parent = f.folder
				for _, passenger in b.m:GetChildren() do
					if passenger:IsA("Model") and passenger:GetAttribute("NpcRole") == "VIP" then
						Factory.LockLocalRig(passenger)
					end
				end
			end
			if b.rotor then
				b.rotor:PivotTo(cf * b.hub * CFrame.Angles(0, age * 17, 0))
			end
			if dist < 180 then
				for i, r in b.arms do
					Factory.SetJointTransform(
						r.RightShoulder,
						CFrame.Angles(-2.28 + 0.5 * math.sin(5 * age + i), 0, 0.42)
					)
					Factory.SetJointTransform(r.LeftShoulder, CFrame.Angles(-1.5, 0, -0.55))
				end
			end
		end
	end
end
return Fleet
