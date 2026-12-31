--!strict
local B = {}
local V, F, C = Vector3.new, CFrame.new, Color3.fromHex
local navy, cyan, rose, gold = "151936", "31E8FA", "FF469F", "FFBE26"
local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: string,
	solid: boolean?,
	lit: boolean?
)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = p.CanCollide
	p.CastShadow = not lit
	p.Color = C(color)
	p.Material = if lit then Enum.Material.Neon else Enum.Material.Metal
	p.Parent = parent
	return p
end
local function surface(p: BasePart, w: number, h: number, face: Enum.NormalId?)
	local g = Instance.new("SurfaceGui")
	g.Name = "Display"
	g.Face = face or Enum.NormalId.Front
	g.CanvasSize = Vector2.new(w, h)
	g.LightInfluence = 0
	g.Brightness = 1.55
	g.MaxDistance = 185
	g.Parent = p
	return g
end
local function label(g: Instance, name: string, text: string, y: number, h: number, color: string)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = C(color)
	l.Position = UDim2.fromScale(0.03, y)
	l.Size = UDim2.fromScale(0.94, h)
	l.BackgroundTransparency = 1
	l.Parent = g
	return l
end
function B.Build(mode: string)
	local hard = mode == "Hard"
	local side = if hard then -1 else 1
	local lastIndex = if hard then 99 else 61
	local N = if hard then 10 else 8
	local theme = if hard then "FF285D" else "27FF95"
	local title = if hard then "HARD" else "EASY"
	local spinners, fades, launchers = {}, {}, {}
	local city = workspace:WaitForChild("CelebaCityDecor")
	local root = Instance.new("Model")
	root.Name = "RooftopObby" .. mode
	root:SetAttribute("Count", lastIndex + 1)
	root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	root.Parent = city
	local function arch(cf: CFrame, txt: string, col: string)
		for _, x in { -6.3, 6.3 } do
			part(root, "Truss", V(0.72, 10, 0.88), cf * F(x, 5, 0), navy)
			part(root, "Edge", V(0.25, 10, 1), cf * F(x, 5, 0), col, false, true)
		end
		local p = part(root, "Gate", V(17, 3.3, 1), cf * F(0, 10, 0), navy)
		for _, y in { 8.36, 11.64 } do
			part(root, "Ribbon", V(17.2, 0.13, 1.04), cf * F(0, y, 0), col, false, true)
		end
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			label(surface(p, 1000, 190, face), "Headline", txt, 0.06, 0.88, col)
		end
	end
	local origin = V(20 * side, 0.54, -232 * side)
	local post = CFrame.lookAt(V(34 * side, 9.5, -224 * side), V(34 * side, 9.5, -200 * side))
	local board = part(root, "GlobalSpeedrunBoard", V(12.1, 18.5, 0.85), post, navy, true)
	for _, x in { -6.14, 6.14 } do
		part(root, "Frame", V(0.22, 18.6, 1), post * F(x, 0, 0), cyan, false, true)
	end
	for _, y in { -9.25, 9.25 } do
		part(root, "Frame", V(12.5, 0.19, 1), post * F(0, y, 0), rose, false, true)
	end
	local gui = surface(board, 780, 1190)
	label(gui, "Title", "★ " .. title .. "  •  ТОП-10", 0.015, 0.057, gold)
	label(
		gui,
		"Sub",
		"МИРОВОЙ СПИДРАН  /  " .. (if hard then "×2 НАГРАДЫ" else "8 ТОЧЕК"),
		0.077,
		0.033,
		cyan
	)
	local rows = {}
	for i = 1, 10 do
		local l = label(
			gui,
			"Rank" .. i,
			string.format("  %02d    ·    —", i),
			0.134 + 0.07 * (i - 1),
			0.061,
			({ gold, "DCF4FF", "FF9E73" })[i] or "F7FAFF"
		)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.BackgroundTransparency = 0.45
		l.BackgroundColor3 = C(if i % 2 == 0 then "233664" else "353869")
		local cap = Instance.new("UITextSizeConstraint", l)
		cap.MaxTextSize = 44
		rows[i] = l
	end
	label(gui, "Mode", "Загрузка рейтинга…", 0.848, 0.039, "BECAFF")
	label(gui, "Mine", "Твой рекорд: —", 0.903, 0.062, cyan)
	local list, checkpoints, movers = {}, {}, {}
	local cp = {}
	for j, idx in (if hard then { 7, 16, 26, 34, 41, 50, 61, 72, 82, 91 } else { 6, 13, 20, 27, 34, 41, 48, 55 }) do
		cp[idx] = j
	end
	local function add(i: number, pos: Vector3, dir: Vector3)
		local k = cp[i]
		local gate = i == 0 or i == lastIndex or k ~= nil
		local moving = i == 24 or i == 52 or (hard and i == 77)
		local launch = i == 15 or i == 37 or (hard and i == 85)
		local rail = i == 19 or i == 30 or (hard and (i == 56 or i == 57 or i == 79) or not hard and i == 45)
		local col = if i == lastIndex or launch
			then gold
			elseif gate then theme
			elseif moving then "AB73FF"
			elseif math.floor(i / 7) % 2 == 1 then rose
			elseif hard then "FF8242"
			else cyan
		local w = if gate then 11 elseif rail then (if hard then 1.2 else 5.2) else 8
		local d = if gate then 9.5 elseif launch then 8 elseif rail then 9.6 else 7
		local ledge = hard and i >= 43 and i <= 47
		if ledge then
			w = 2.5
			d = 2.5
		end
		if i == 4 or i == 8 or i == 11 or i == 32 or i == 83 then
			w = 8.5
			d = 8.5
		end
		local cf = CFrame.lookAt(pos, pos + dir)
		local name = if i == 0
			then "StartPad"
			elseif i == lastIndex then "FinishPad"
			elseif k then "Checkpoint_" .. k
			elseif launch then "JumpPad"
			elseif moving then "Glide"
			elseif ledge then "WallHop"
			elseif rail then (if hard then "Tightrope" else "Beam")
			else "Step"
		local m = Instance.new("Model")
		m.Name = string.format("Lane%02d", i)
		m.Parent = root
		local p = part(
			m,
			name,
			V(w, 0.7, d),
			cf * F(0, -0.35, 0),
			if gate then "137794" elseif launch then "F18A28" else "222747",
			true
		)
		p:SetAttribute("Step", i)
		for _, sign in { -1, 1 } do
			part(m, "Guide", V(0.18, 0.18, d), cf * F(sign * (w / 2 - 0.10), -0.05, 0), col, false, true)
			part(m, "Lip", V(w, 0.23, 0.14), cf * F(0, -0.25, d * 0.49 * sign), col, false, true)
			part(
				m,
				"Arrow",
				V(0.24, 0.07, if ledge then 1.1 else 1.55),
				cf * F(sign * (if rail then 0.19 else 0.47), 0.04, -0.3) * CFrame.Angles(0, sign * 0.77, 0),
				col,
				false,
				true
			)
		end
		if i > 0 and i <= 4 and i % 2 == 0 then
			for _, sign in { -1, 1 } do
				part(root, "Scaffold", V(0.36, pos.Y, 0.36), cf * F(sign * 3.43, -pos.Y / 2, 0), navy)
			end
			for j = 4, pos.Y - 1, 4 do
				part(root, "Tie", V(7, 0.2, 0.3), cf * F(0, -j, 0), "ED9749")
				part(
					root,
					"Brace",
					V(7.85, 0.19, 0.3),
					cf * F(0, 2 - j, 0) * CFrame.Angles(0, 0, if j % 8 == 0 then 0.53 else -0.53),
					"AE6C37"
				)
			end
		end
		if i == 0 then
			arch(cf, title .. " ПАРКУР\n" .. N .. " ЧЕКПОИНТОВ", theme)
		end
		if i == lastIndex then
			arch(cf, "★ ФИНИШ! ★", gold)
		end
		if k then
			local beacon = part(m, "Beacon", V(0.5, 11, 0.5), cf * F(w * 0.46, 5.5, 0), col, false, true)
			beacon.Transparency = 0.32
			local bill = Instance.new("BillboardGui")
			bill.Size = UDim2.fromOffset(56, 35)
			bill.StudsOffset = V(0, 3.75, 0)
			bill.MaxDistance = 85
			bill.Parent = beacon
			local l = label(bill, "Number", k .. "/" .. N, 0, 1, "FFFFFF")
			l.BackgroundColor3 = C("17234F")
			l.BackgroundTransparency = 0.12
			Instance.new("UICorner", l).CornerRadius = UDim.new(0.4, 0)
			checkpoints[k] = p
		end
		if launch then
			part(m, "Launch", V(5, 0.05, 1.0), cf * F(0, 0.04, 2), gold, false, true)
		end
		if moving then
			m.PrimaryPart = p
			table.insert(movers, { m, p.CFrame })
		end
		if launch then
			table.insert(launchers, p)
		end
		if hard then
			if i == 20 or i == 64 or i == 88 then
				local offset = if i == 64 then 1.6 else -1.6
				local wall = part(root, "Wraparound", V(5.3, 12, 1.65), cf * F(offset, 5.3, -5), navy, true)
				part(
					root,
					"NeonWall",
					V(0.19, 12, 1.72),
					wall.CFrame * F(-math.sign(offset) * 2.59, 0, 0),
					theme,
					false,
					true
				)
				p:SetAttribute("Edge", -math.sign(offset) * 2.93)
			elseif i == 28 or i == 67 then
				part(root, "Headhitter", V(8, 1, 2.1), cf * F(0, 7.3, 2.16), navy, true)
				part(root, "HeadWarning", V(8, 0.22, 2.16), cf * F(0, 6.83, 2.16), theme, false, true)
			elseif i == 22 or i == 23 or (i >= 73 and i <= 75) or i == 94 then
				p.Name = "Fading"
				p.Color = C("BC2179")
				table.insert(fades, p)
			elseif i == 39 or i == 59 or i == 81 then
				local bar = part(root, "Spinner", V(12, 0.55, 0.65), cf * F(0, 1.02, 0), "FF4434", false, true)
				table.insert(spinners, { bar, bar.CFrame })
			elseif i == 54 or i == 95 then
				local tr = Instance.new("TrussPart")
				tr.Name = "Climb"
				tr.Size = V(2, 8, 2)
				tr.Anchored = true
				tr.CFrame = cf * F(0, -4, 4.4)
				tr.Color = C("FF712A")
				tr.Parent = root
			elseif ledge then
				part(root, "Facade", V(1.3, 9.5, 7.5), cf * F(1.96, 2.25, 0), "3A2C50", true)
				part(root, "Sill", V(0.15, 0.16, 7.48), cf * F(1.29, 0.1, 0), gold, false, true)
			end
		end
		list[i + 1] = p
	end
	local route = {}
	for i = 0, lastIndex do
		local x, z, y = 20, -232, 0.54
		if i <= 4 then
			z -= i * 9.5
			y += 3.4 * i
		elseif i <= 8 then
			x -= (i - 4) * 10
			z = -270
			y += 3.4 * i
		elseif i <= 11 then
			x = -20
			z = -270 + (i - 8) * 8
			y = 27.74 + (i - 8) * 2
		elseif i <= 32 then
			x = -20 - (i - 11) * 212 / 21
			z = -246
			y = math.min(42, 33.74 + (i - 11) * 2)
		else
			x = -232
			y = 42
			if not hard then
				z = -246 + (i - 32) * 10
				if i >= 55 then
					y += (i - 55) * 2
				end
			else
				if i <= 42 then
					z = -246 + (i - 32) * 10
				elseif i <= 48 then
					z = -146 + (i - 42) * 7.5
				elseif i <= 83 then
					z = -101 + (i - 48) * 346 / 35
				else
					z = 245
					x = -232 + (i - 83) * 10
				end
				if i >= 54 then
					y += 4.5
				end
				if i >= 95 then
					y += 4.5
				end
				if i >= 96 then
					y += (i - 95) * 2.5
				end
			end
		end
		route[i] = V(side * x, y, side * z)
	end
	for i = 0, lastIndex do
		local dir = ((route[i + 1] or route[i]) - (if i == lastIndex then route[i - 1] else route[i])) * V(1, 0, 1)
		add(i, route[i], dir.Unit)
	end
	local start = list[1].CFrame
	local sign = part(root, "RunInfo", V(19, 3.6, 0.45), start * F(0, 13.6, 0), navy)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local panel = surface(sign, 1140, 216, face)
		local reward = if hard then "2 вращения" else "1 вращение"
		local summary = label(panel, "RunReward", title .. " • " .. N .. " точек • Первый финиш: " .. reward .. " + $ + XP", 0.05, 0.43, theme)
		summary:SetAttribute("ObbyEN", title .. " • " .. N .. " checkpoints • First finish: " .. (if hard then "2 spins" else "1 spin") .. " + $ + XP")
		label(panel, "FairRun", "Честный забег: транспорт и бусты скорости отключены", 0.53, 0.39, gold)
	end
	local arrow = start * F(0, 0.42, 18)
	part(root, "ApproachArrow", V(0.72, 0.12, 6), arrow, theme, false, true)
	for _, direction in { -1, 1 } do
		part(root, "ArrowWing", V(0.72, 0.12, 3.8), arrow * F(direction * 1.25, 0, -1.75)
			* CFrame.Angles(0, direction * math.pi / 4, 0), theme, false, true)
	end
	if hard then
		local lane = if start.RightVector:Dot(post.Position - start.Position) > 0 then -10 else 10
		for i = 1, 2 do
			local beam = start * F(lane, 0.65, 12 + (i - 1) * 8)
			part(root, "PracticeBeam", V(1.2, 0.6, 6), beam, navy, true)
			part(root, "PracticeStripe", V(1.2, 0.05, 6), beam * F(0, 0.31, 0), theme, false, true)
		end
	end
	local last = list[lastIndex + 1].Position
	local portal =
		part(root, "ReturnPortal", V(6, 7, 0.6), list[lastIndex + 1].CFrame * F(0, 3.8, -4), gold, false, true)
	portal.Transparency = 0.69
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "В переулок"
	prompt.ObjectText = "Финиш"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = portal
	return {
		Mode = mode,
		N = N,
		Spinners = spinners,
		Fades = fades,
		Jumps = launchers,
		Root = root,
		Steps = list,
		Checks = checkpoints,
		Moving = movers,
		Board = gui,
		Rows = rows,
		Portal = prompt,
	}
end
return B
