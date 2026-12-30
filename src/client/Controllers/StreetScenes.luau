--!strict
local Rep = game:GetService("ReplicatedStorage")
local Factory = require(Rep.Shared.Systems.CharacterFactory)
local Props = require(script.Parent.StreetProps)
local Scenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local up = Vector3.yAxis
local function path(points: any, s: number)
	local r: any = { len = 0, steps = {} }
	for i, pt in points do
		local nex = points[i % #points + 1]
		local pos = V(pt[1] * s, pt[3] or 0, pt[2] * s)
		local d = V(nex[1] * s, nex[3] or 0, nex[2] * s) - pos
		r.len += d.Magnitude
		table.insert(r.steps, { pos = pos, dir = d.Unit, last = r.len, dist = d.Magnitude })
	end
	return r
end
function Scenes.at(route: any, dist: number)
	local a = dist % route.len
	for _, seg in route.steps do
		if a <= seg.last then
			return seg.pos + seg.dir * (seg.dist - seg.last + a)
		end
	end
	return route.steps[1].pos
end
local function sorted(t: any)
	table.sort(t, function(a, b)
		local x, z = a:GetPivot().X, b:GetPivot().X
		if math.abs(x - z) < 0.1 then
			return a:GetPivot().Z < b:GetPivot().Z
		end
		return x < z
	end)
	return t
end
function Scenes.build(root: Instance)
	local city: any = root.Parent
	local data: any = { people = {}, plots = workspace:WaitForChild("Plots"), notes = {}, time = 0 }
	local folks = data.people
	local plaza = city:WaitForChild("FestivalPlaza")
	local park = city:WaitForChild("TreesLampsAndBenches")
	local hub = city:WaitForChild("PlazaHub")
	local function add(k: string, cf: CFrame, scale: number, opt: any?)
		local e: any = opt or {}
		e.k = k
		e.cf = cf
		e.pos = cf.Position
		e.scale = scale
		e.i = #folks + 1
		e.phase = e.i * 2.39
		e.nextFlash = 2
		e.last = 0
		table.insert(folks, e)
		return e
	end
	local benches = {}
	for _, b in park:GetChildren() do
		if b.Name == "WalnutBench" then
			table.insert(benches, b)
		end
	end
	for i, b in sorted(benches) do
		if i == 3 or i == 6 then
			continue
		end
		local seats = {}
		for _, v in b:GetDescendants() do
			if v:IsA("BasePart") and v.Name == "Seat" then
				table.insert(seats, v)
			end
		end
		local seat = sorted(seats)[2] or seats[1]
		if not seat then
			continue
		end
		local cf = seat.CFrame * F(0, seat.Size.Y / 2, -0.89)
		local pair = i == 2 or i == 7
		for j = 1, if pair then 2 else 1 do
			local side = if j == 1 then -1 else 1
			local style = if pair then "Chat" elseif i == 1 or i == 5 then "Phone" else "Listen"
			add(
				style,
				cf * F(if pair then side * 1.53 else 0, 0, 0) * A(0, if pair then 0.045 * side else 0, 0),
				if pair then 0.80 else 0.94,
				{ seat = true, side = side, anchor = seat }
			)
		end
	end
	local tables, stools = {}, {}
	for _, v in plaza:GetChildren() do
		if v.Name == "Table" then
			table.insert(tables, v)
		elseif v.Name == "Stool" then
			table.insert(stools, v)
		end
	end
	for i, t in sorted(tables) do
		Props.tabletop(root, t.Position + up * t.Size.X * 0.5, i)
		for _, v in sorted(stools) do
			local dir = (t.Position - v.Position) * V(1, 0, 1)
			if dir.Magnitude < 4 and math.abs(dir.Z) > 2 then
				local p = v.Position + up * (v.Size.X / 2) + dir.Unit * 0.48
				add(
					if dir.Z > 0 then "Coffee" else "CafeChat",
					CFrame.lookAt(p, p + dir),
					0.81,
					{ seat = true, cafe = true, anchor = v }
				)
			end
		end
	end
	for _, s in { -1, 1 } do
		local f = F(13.45 * s, 3.51, -68.37 * s) * A(0, s * math.pi / 2, 0)
		add("Vendor", f, 0.43, { accent = if s > 0 then "26F4EB" else "FF7A48", uniform = if s > 0 then 4 else 8 })
		for i = 1, 2 do
			local p = V((11.7 - i * 3.1) * s, 0, (-68.37 + (i - 1) * 1.26) * s)
			add("Queue", CFrame.lookAt(p, V(13.45 * s, 0, -68.37 * s)), 0.87)
		end
	end
	add("Vendor", F(14, 0, 104) * A(0, math.pi / 2, 0), 0.88, { uniform = 27, accent = "FA72C0" })
	for i = 1, 2 do
		local p = V(11.9 - i * 3.28, 0, 103.8 + (i - 1) * 1.33)
		add("Queue", CFrame.lookAt(p, V(14, 0, 104)), 0.89)
	end
	for i, name in { "Build", "Group", "Shop", "NorthFortune", "SouthFortune" } do
		local kiosk = hub:WaitForChild(name, 15)
		local at = kiosk and kiosk:GetAttribute("HostAnchor")
		if typeof(at) == "CFrame" then
			add("Vendor", at, if i <= 3 then 0.64 else 0.86, {
				uniform = ({ 1, 28, 12, 22, 21 })[i],
				accent = ({ "FFBE54", "49EECA", "FE6792", "E19CFF", "6CD4FF" })[i],
				fortune = i > 3,
			})
		end
	end
	local stage = F(-17, 0, -99) * A(0, -math.pi / 2, 0)
	data.box = stage * F(3, 0, 0)
	data.notes = Props.box(root, data.box)
	add("MC", stage, 0.98)
	for _, x in { -1, 1 } do
		local p = stage:PointToWorldSpace(V(x * 2.45, 0, -6.5))
		add("Clap", CFrame.lookAt(p, stage.Position), 0.91)
	end
	add("Photo", CFrame.lookAt(V(8, 0, 45), V(2.4, 0, 51.5)), 0.93)
	add("Pose", CFrame.lookAt(V(2.4, 0.09, 51.5), V(8, 0.09, 45)), 0.94)
	local main = path({
		{ 28, -151 },
		{ 30, -100 },
		{ 28, -84 },
		{ 19.7, -80 },
		{ 19.7, -50 },
		{ 29, -45 },
		{ 31, -21 },
		{ 34, -14 },
		{ 34, 14 },
		{ 30, 26 },
		{ 29, 100 },
		{ 27, 147 },
		{ 22, 152 },
		{ -22, 152 },
		{ -28, 148 },
		{ -30, 100 },
		{ -28, 84 },
		{ -19.7, 80 },
		{ -19.7, 50 },
		{ -29, 45 },
		{ -31, 21 },
		{ -34, 14 },
		{ -34, -14 },
		{ -30, -26 },
		{ -29, -100 },
		{ -27, -147 },
		{ -22, -152 },
		{ 22, -152 },
	}, 1)
	local ring = path(
		{
			{ 39, 11 },
			{ 36, 19 },
			{ 22, 28 },
			{ 16, 37 },
			{ -16, 37 },
			{ -22, 28 },
			{ -36, 19 },
			{ -39, 11 },
			{ -39, -11 },
			{ -36, -19 },
			{ -22, -28 },
			{ -16, -37 },
			{ 16, -37 },
			{ 22, -28 },
			{ 36, -19 },
			{ 39, -11 },
		},
		1
	)
	local wi = 0
	local function walk(k: string, route: any, fraction: number, speed: number, side: number?, priority: number?)
		wi += 1
		local d = route.len * fraction
		add(
			k,
			F(Scenes.at(route, d)),
			if k == "Shopper" or k == "Jog" then 0.82 else 0.89,
			{ route = route, d = d, speed = speed, side = side or 0, wi = wi, priority = priority or wi }
		)
	end
	for i = 1, 8 do
		walk("Walk", main, (i - 0.74) / 8, 5.5 + i * 0.36)
	end
	for _, s in { -1, 1 } do
		local f = if s < 0 then 0.075 else 0.575
		for _, a in { -1, 1 } do
			walk("Friend", ring, f, 6.1, a)
		end
		local sk = path({
			{ 24, 41 },
			{ 24, 130 },
			{ 21, 142 },
			{ 12, 146 },
			{ -9, 146 },
			{ -13, 133 },
			{ -10, 116 },
			{ -3, 102 },
			{ 0, 89 },
			{ 0, 76 },
			{ 1, 60 },
			{ -5, 45 },
			{ -7, 43 },
			{ -4, 42 },
			{ 12, 42 },
		}, s)
		walk("Skate", sk, 0.31 + s * 0.17, 8.5)
		local avenue = path({
			{ 209.97, -180, 0.235 },
			{ 209.97, 176, 0.235 },
			{ 211, 180, 0.235 },
			{ 211.8, 176, 0.235 },
			{ 211.8, -180, 0.235 },
			{
				211,
				-184,
				0.235,
			},
		}, s)
		walk("Jog", avenue, 0.28, 11)
		walk("Shopper", avenue, 0.78, 6.4)
		local cross = path({
			{ 42, 220, 0.235 },
			{ 182, 220, 0.235 },
			{ 185, 222, 0.235 },
			{ 182, 224, 0.235 },
			{ 42, 224, 0.235 },
			{
				39,
				222,
				0.235,
			},
		}, s)
		walk("Shopper", cross, 0.27, 5.75)
	end
	data.walkers = wi
	return data
end
function Scenes.spawn(e: any, root: Instance)
	local i = e.i
	local k = e.k
	local role = if k == "Vendor" then "Vendor" elseif e.cafe then "Cafe" else "Street"
	local hair = if e.wi then (e.wi * 7) % 20 else 20 + (i * 5) % 18
	local top = if e.wi then 30 + (e.wi * 13) % 21 else (i * 7) % 30
	if e.uniform then
		top = e.uniform - 1
	end
	local m: any = Factory.CreateRandomNpc(3811 + i * 31, role, nil, {
		top = top,
		hair = hair,
		phones = k == "Listen" or k == "MC",
		noBag = e.seat or k == "Vendor" or k == "MC" or k == "Jog",
		scale = e.scale,
		sport = k == "Jog",
		fortune = e.fortune,
	})
	m.Name = k .. "_" .. i
	m:SetAttribute("Activity", k)
	e.m = m
	e.j = Factory.GetRigJoints(m)
	e.foot = Factory.GetFootOffset(m)
	if e.seat then
		local hip = e.j.LeftHip
		local joint = hip.Part0.CFrame * hip.C0
		local dy = m.PrimaryPart.Position.Y - joint.Position.Y
		local lift = dy + m.LeftUpperLeg.Size.Z * 0.5 + hip.C1.Position.Z + 0.018 * m:GetScale()
		e.cf = e.cf * F(0, lift, 0)
		m:SetAttribute("SeatHeight", e.pos.Y)
	elseif not e.route then
		e.cf = e.cf * F(0, e.foot, 0)
	end
	m:PivotTo(e.cf)
	Props.dress(e)
	m.Parent = root
end
return Scenes
