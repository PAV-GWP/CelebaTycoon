--!strict
local Factory = require(game.ReplicatedStorage.Shared.Systems.CharacterFactory)
local Scenes = require(script.Parent.StreetScenes)
local M = {}
local V, A, F = Vector3.new, CFrame.Angles, CFrame.new
local set = Factory.SetJointTransform
local sin, cos = math.sin, math.cos
local function pose(e: any, t: number, full: boolean)
	local j = e.j
	local k = e.k
	local wave = sin(t * 3 + e.phase)
	local beat = sin(t * 5 + e.phase)
	local left, right = 0.07, -0.04
	local le, re = 0.08, 0.08
	local ls, rs = -0.12, 0.12
	local nod, yaw, twist, lean = wave * 0.07, 0, wave * 0.055, 0.02
	if e.seat then
		local angle = math.rad(89)
		for _, s in { "Left", "Right" } do
			set(j[s .. "Hip"], A(angle, 0, 0))
			set(j[s .. "Knee"], A(-angle + (if s == "Right" then 0.06 * beat + 0.11 else 0), 0, 0))
		end
		left, right = 0.49, 0.49
		le, re = 0.61, 0.61
		lean = -0.08
		if k == "Phone" then
			right = 0.76
			re = 1.6
			rs = -0.26
			nod = -0.41 + 0.06 * wave
			yaw = -0.14
			lean = -0.12
		elseif k == "Listen" then
			nod = 0.16 * beat
			twist = 0.12 * wave
		elseif k == "Coffee" then
			local drink = math.clamp((cos(t * 0.91 + e.phase) - 0.45) * 2.1, 0, 1)
			right = 0.58 + 0.23 * drink
			re = 0.93 + 0.60 * drink
			rs = 0.22 - 0.64 * drink
			nod = 0.12 * drink + 0.05 * wave
		else
			local talk = math.max(0, sin(t * 1.72) * (e.side or (if e.i % 2 == 0 then 1 else -1)))
			yaw = (e.side or 0.12) * 0.56
			nod = wave * 0.19 * (1 - talk)
			right = 0.54 + talk * 0.38
			re = 0.76 + talk * 0.52
			rs = 0.16 + 0.18 * talk
		end
		if e.cafe then
			left = 0.98
			le = 0.82
			ls = -0.08
			right = math.max(0.96, right)
			re = math.max(0.93, re)
			lean = 0.03
		elseif k == "Chat" then
			ls = 0.04
			rs = -0.04
		end
	elseif k == "Photo" then
		right = 1.36
		re = 0.63
		rs = -0.28
		left = 1.12
		le = 0.72
		ls = 0.49
		nod = -0.1
	elseif k == "Pose" then
		right = 2.26
		rs = 0.61
		re = 0.48
		twist = 0.36
		nod = 0.17 * wave
	elseif k == "MC" then
		right = 0.97
		re = 1.72
		rs = -0.32
		left = 1.21 + 0.53 * beat
		ls = -0.39
		le = 0.25
		nod = 0.19 * beat
		twist = 0.19 * wave
	elseif k == "Clap" or (e.react or 0) > t then
		local clap = 0.69 + 0.16 * beat
		left = 1.14
		right = 1.14
		ls = clap
		rs = -clap
		le = 0.43
		re = 0.43
		nod = 0.18 * beat
		if e.route then
			set(j.LeftHip, A(0, 0, 0))
			set(j.RightHip, A(0, 0, 0))
		end
	elseif k == "Vendor" then
		local hi = math.clamp((sin(t * 1.2 + e.phase) - 0.19) * 2, 0, 1)
		right = 0.19 + 1.83 * hi
		re = 0.6 + 0.32 * hi
		rs = 0.13 + hi * (0.48 + 0.23 * sin(t * 9))
		nod = 0.12 * wave
	elseif k == "Queue" then
		yaw = wave * 0.25
		nod = 0.14 + 0.07 * beat
		right = 0.28 + 0.17 * wave
		re = 0.4
	elseif k == "Skate" then
		left = 0.28
		right = -0.25
		ls = -0.45
		rs = 0.57
		lean = -0.17
		yaw = 0.68
		set(j.LeftHip, A(0.28, 0, 0.2))
		set(j.RightHip, A(0.31, 0, -0.2))
		set(j.LeftKnee, A(-0.48, 0, 0))
		set(j.RightKnee, A(-0.48, 0, 0))
	elseif e.route then
		local jog = k == "Jog"
		local stride = sin(e.d * (if jog then 1.08 else 0.93)) * (if jog then 0.76 else 0.48)
		left = -stride
		right = stride
		set(j.LeftHip, A(stride, 0, 0))
		set(j.RightHip, A(-stride, 0, 0))
		if full then
			set(j.LeftKnee, A(math.min(0, -stride * 0.84), 0, 0))
			set(j.RightKnee, A(math.min(0, stride * 0.84), 0, 0))
		end
		if jog then
			le = 0.99
			re = 0.99
			lean = -0.19
		end
		if k == "Friend" then
			yaw = e.side * (0.29 + 0.32 * sin(t * 1.6))
			nod = 0.11 * wave
		end
	end
	set(j.LeftShoulder, A(left, 0, ls))
	set(j.RightShoulder, A(right, 0, rs))
	if full or not e.posed then
		set(j.Waist, A(lean, twist, 0.038 * wave))
		set(j.Neck, A(nod, yaw, 0.045 * wave))
		set(j.LeftElbow, A(le, 0, 0))
		set(j.RightElbow, A(re, 0, 0))
	end
	e.posed = true
end
local function update(e: any, t: number, dt: number, full: boolean, animate: boolean)
	if e.route then
		local reacting = (e.react or 0) > t
		e.d = (e.d + e.speed * dt * (if reacting then 0.13 else 1)) % e.route.len
		local p = Scenes.at(e.route, e.d)
		local dir = (Scenes.at(e.route, e.d + 2) - Scenes.at(e.route, e.d - 2)).Unit
		local p2 = p + dir:Cross(Vector3.yAxis) * e.side * 1.94
		local skate = e.k == "Skate"
		local tilt = if skate then dir:Cross((Scenes.at(e.route, e.d + 4) - p).Unit).Y * 0.38 else 0
		if reacting then
			dir = ((e.look - p2) * V(1, 0, 1)).Unit
		end
		e.pos = p2
		local surface = if p2.Z >= 37 and p2.Z <= 86 and math.abs(p2.X) < 5 then 0.093 else 0
		local h = surface + e.foot + (if skate then 0.495 elseif animate then 0.075 * math.abs(sin(e.d * 0.93)) else 0)
		local cf = CFrame.lookAt(p2, p2 + dir) * F(0, h, 0) * A(0, if skate then 0.78 else 0, tilt)
		e.m:PivotTo(cf)
	end
	if (animate and (full or e.route)) or not e.posed then
		pose(e, t, full)
	end
	if e.flash and full and t >= e.nextFlash then
		e.nextFlash = t + 5.9
		e.flash.Enabled = true
		task.delay(0.07, function()
			if e.flash and e.flash.Parent then
				e.flash.Enabled = false
			end
		end)
	end
end
local function reacts(d: any)
	local t = d.time
	for _, p in d.plots:GetChildren() do
		local o = p:GetAttribute("YardOrigin")
		if p:GetAttribute("IsConcertActive") and typeof(o) == "CFrame" then
			for _, e in d.people do
				if
					e.route
					and e.k ~= "Skate"
					and e.k ~= "Jog"
					and (e.pos - o.Position).Magnitude < 65
					and (e.ready or 0) < t
				then
					e.react = t + 1.22
					e.ready = t + 13
					e.look = o.Position
				end
			end
		end
	end
end
-- Virtual residents keep their route clock even when outside the active budget.
-- Actors are attached in small batches, and recycled without changing outfits.
local function selectResidents(d: any, cam: Camera)
	local ranks = d.ranks
	for _, e in ranks do
		local v = e.pos - cam.CFrame.Position
		local dist = v.Magnitude
		local priority = if e.route then (if d.mobile then 12 else 33) else 0
		if e.k == "Vendor" then
			priority += 12
		end
		if e.m and e.m.Parent then
			priority += 9
		end
		if v:Dot(cam.CFrame.LookVector) < 0 then
			priority -= math.min(dist * 0.28, 42)
		end
		e.score = dist - priority
	end
	table.sort(ranks, function(a, b)
		if a.score == b.score then
			return a.i < b.i
		end
		return a.score < b.score
	end)
	for i, e in ranks do
		e.live = i <= d.cap
		if not e.live and e.m and e.m.Parent then
			if e.flash then
				e.flash.Enabled = false
			end
			e.m.Parent = nil
			e.posed = false
			e.awake = false
		end
	end
end
function M.init(d: any, root: Instance)
	d.root = root
	d.mobile = game:GetService("UserInputService").TouchEnabled
	d.cap = if d.mobile then 27 else 42
	d.ranks = table.clone(d.people)
	root:SetAttribute("StreetBudget", d.cap)
	root:SetAttribute("PedestrianRoutes", d.walkers)
	for _, e in d.people do
		e.deadline = 0
		e.last = 0
	end
	root.Destroying:Once(function()
		for _, e in d.people do
			if e.m and e.m.Parent == nil then
				e.m:Destroy()
			end
		end
	end)
end
function M.step(d: any, dt: number, cam: Camera)
	d.time += dt
	local t = d.time
	local eye = cam.CFrame.Position
	if not d.nextCheck or d.nextCheck <= t then
		d.nextCheck = t + 0.35
		selectResidents(d, cam)
		reacts(d)
	end
	local creates = if d.mobile then 1 else 2
	for _, e in d.ranks do
		if not e.live then
			if e.route and t - e.last >= 0.24 then
				e.d = (e.d + e.speed * (t - e.last)) % e.route.len
				e.pos = Scenes.at(e.route, e.d)
				e.last = t
			end
			continue
		end
		local fresh = not e.awake
		if fresh then
			if creates <= 0 then
				continue
			end
			creates -= 1
			if not e.m then
				Scenes.spawn(e, d.root)
			else
				e.m.Parent = d.root
			end
			Factory.LockLocalRig(e.m)
			e.posed = false
			e.awake = true
			e.deadline = t + (e.i % 5) / 120
		end
		if t < e.deadline and not fresh then
			continue
		end
		local v = e.pos - eye
		local ds = v:Dot(v)
		local full = ds <= 9025
		local animate = ds <= 30625
		local interval = if full then 1 / 24 elseif animate then 0.1 else 0.25
		e.deadline = math.max(t + 0.001, e.deadline + interval)
		local age = t - e.last
		e.last = t
		if animate or e.route or fresh then
			update(e, t, age, full, animate)
		end
	end
	if (d.box.Position - eye).Magnitude <= 95 and (not d.nextNote or t >= d.nextNote) then
		d.nextNote = (d.nextNote and math.max(t + 0.001, d.nextNote + 1 / 24)) or t + 1 / 24
		for i, n in d.notes do
			local a = (t * 0.47 + i / 3) % 1
			n.gui.StudsOffsetWorldSpace = V(0.77 * sin(a * 4 + i), a * 3.4, 0)
			n.text.TextTransparency = math.abs(a * 2 - 1) ^ 2
			n.text.Rotation = sin(t + i) * 17
		end
	end
end
return M
