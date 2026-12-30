--!strict
-- All views use the replicated session. No async avatar fetch or offstage pool.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Codex = require(ReplicatedStorage.Shared.Config.FanCodexConfig)
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CrowdConfig = require(Shared.Config.CrowdConfig)
local Assets = require(Shared.Systems.UpgradeAssets)
local CharacterFactory = require(Shared.Systems.CharacterFactory)

local CrowdController = {}
local Fleet=require(script.Parent.SkyFleet)
local GROUND_CAP=80
local mobile = game:GetService("UserInputService").TouchEnabled
local templates: { Model } = {}
local V, F = Vector3.new, CFrame.new
-- One measurement per show. Only real treads can become reserved seats.
-- All coordinates below are plot-local; the boulevard is on the +Z side.
type Tread = { X: number, Y: number, Near: number, Far: number, Edge: number }
type Layout = { Gate: number, StageZ: number, Aisle: number, DeckFront: number, Rows: { [number]: { Tread } } }
local function measure(plot: Model, origin: CFrame): Layout
	local l: Layout = {
		Gate = (plot:GetAttribute("CrowdGateZ") :: number?) or 35.6,
		StageZ = -22,
		DeckFront = -14,
		Aisle = 9.7,
		Rows = { [-1] = {}, [1] = {} },
	}
	local stage = plot:FindFirstChild("InstalledStage")
	if not stage then
		return l
	end
	local apron, edge = 0, math.huge
	for _, part in stage:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		if part.Name == "Bleacher" or string.match(part.Name, "^BleacherRow_%d+$") then
			local p = origin:PointToObjectSpace(part.Position)
			local half = part.Size * 0.5
			local x = math.abs(p.X)
			if x < 1 or p.Y + half.Y <= 0 or half.Z < 1.5 then
				continue
			end
			edge = math.min(edge, x - half.X)
			table.insert(l.Rows[math.sign(p.X)], {
				X = x,
				Y = p.Y + half.Y,
				Near = p.Z + half.Z,
				Far = p.Z - half.Z,
				Edge = x - half.X,
			})
		elseif part.Name == "ApronT" then
			apron = math.max(apron, part.Size.X * 0.5)
		elseif part.Name == "Deck" then
			l.StageZ = origin:PointToObjectSpace(part.Position).Z
			l.DeckFront = l.StageZ + part.Size.Z * 0.5
		end
	end
	for _, rows in l.Rows do
		table.sort(rows, function(a, b)
			return a.X < b.X
		end)
	end
	if edge < math.huge then
		l.Aisle = math.min(edge - 1.25, math.max(apron + 1.4, edge - 2.25))
	end
	return l
end

local function plan(l: Layout, level: number, index: number, count: number): (Vector3, { Vector3 })
	local side = if index % 2 == 1 then -1 else 1
	local pair = math.floor((index - 1) / 2)
	local lane = side * (if pair % 2 == 0 then 1.35 else 2.65)
	local spawn = V(lane, 0, l.Gate + 3.6 + (pair % 2) * 2.8 + (pair % 3) * 0.17)
	-- Stay within the no-build corridor until the reserved fan area.
	local path = { V(lane, 0, l.Gate - 3.6), V(lane, 0, 21.5) }
	if level >= 8 then
		local rows = l.Rows[side]
		local slot = pair - 12
		if slot >= 0 and #rows > 0 then
			local aisleZ = rows[1].Near + 1.5
			local order=if level==15 then {8,3,6,1} elseif level==12 then {7,3,5,1} else {}
   if #order>0 and #rows~=order[1] then order={} end
   if #order==0 then for i=#rows,1,-2 do table.insert(order,i) end end
   for _,r in order do
				local row = rows[r]
				local count = math.max(1, math.floor((row.Near - row.Far - 3.2) / 3.3))
				if slot < count then
					table.insert(path, V(lane, 0, -5))
					table.insert(path, V(side * (rows[1].Edge - 1.6), 0, -5))
					table.insert(path, V(side * (rows[1].Edge - 1.6), 0, aisleZ))
					-- The generated side access steps are immediately in front of every row.
					for k = 1, r do
						local step = rows[k]
						table.insert(path, V(side * step.Edge, step.Y, aisleZ))
						table.insert(path, V(side * step.X, step.Y, aisleZ))
					end
					table.insert(path, V(side * row.X, row.Y, row.Far + 2.3 + slot * 3.3))
					return spawn, path
				end
				slot -= count
			end
		end
		-- Bypass the T apron at |x| <= 12.45 and z = -22..-14.
		local x = 7 + (pair % 4) * 4.65
		local row = math.floor(pair / 4)
		local z = if row < 6 then -45 + row * 4 else -10 + (row - 6) * 3.8
		table.insert(path, V(lane, 0, 9))
		local via = if level >= 12 and z < -22 then math.max(15, x) else x
		table.insert(path, V(side * via, 0, 9))
		if via ~= x then
			table.insert(path, V(side * via, 0, -24))
			table.insert(path, V(side * x, 0, -24))
		end
		table.insert(path, V(side * x, 0, z))
	elseif level >= 6 then
		local x = 4.5 + (pair % 5) * 3.85
		local z = l.DeckFront + 4.5 + math.floor(pair / 5) * 3.25
		table.insert(path, V(side * x, 0, 11))
		table.insert(path, V(side * x, 0, z))
	else
		-- Fit sold-out starter shows between the recorder and press walk.
		local cols = if count <= 25 then 5 elseif count <= 49 then 7 else 9
		local dx = if cols == 5 then 3.55 elseif cols == 7 then 2.45 else 1.85
		local dz = if cols == 5 then 3.4 elseif cols == 7 then 2.45 else 1.78
		local x = ({ 0, -1, 1, -2, 2, -3, 3, -4, 4 })[(index - 1) % cols + 1] * dx
		local z = (if level == 1 then 4.6 else 1.2) + math.floor((index - 1) / cols) * dz
		table.insert(path, V(x, 0, 21.5))
		table.insert(path, V(x, 0, z))
	end
	return spawn, path
end

type FanEntry = {
	Model: Model,
	Joints: CharacterFactory.RigJoints,
	Phase: number,
	Style: number,
	Intensity: number,
	Foot: number,
	Position: Vector3,
	Route: { Vector3 },
	State: string,
	Start: Vector3,
	Passed: { Vector3 },
	Seat: CFrame?,
	NextPose: number,
	Fade: number?,
	Surfaces: { [Instance]: number },
	Magnet: boolean,
}
type Batch = {
	Plot: Model,
	Id: number,
	Owner: number,
	Origin: CFrame,
	Folder: Folder,
	Started: number,
	Fans: { FanEntry },
	Count: number,
	NextGuest: number,
	Roster: string,
	Ids: {string},
	Guests: number,
	Magnet: boolean,
	Ended: number?,
	Mine: boolean,
	Escort: Model?,
	EscortStart: number?,
	Stage: number,
	Layout: Layout,
}
local activePlotFans: { [Model]: Batch } = {}
local departing: { [Batch]: boolean } = {}
local prompt: BillboardGui? = nil
local offer: { Gui: ScreenGui, Text: string, Claim: () -> (), Id: number }? = nil
local boost = 0
local tempo = 110
local epoch = 0
function CrowdController.SetTempo(start: number, bpm: number)
	epoch = start
	tempo = bpm
end
local function animateFan(entry: FanEntry, t: number, concertMode: boolean, boost: number)
	local setT = CharacterFactory.SetJointTransform
	local j = entry.Joints
	if concertMode then
		local theta = (t - epoch) * tempo / 60 * math.pi + entry.Phase
		local swing = math.sin(theta)
		local wave = math.sin(theta * 2)
		local k = (entry.Style + math.floor((t - epoch) * tempo / 960)) % 5
		local power = entry.Intensity
		local clap = if k == 2 then 22 + 21 * wave else 0
		local left = if k == 0
			then 145 + 18 * wave
			elseif k == 1 then 62 + 38 * swing
			elseif k == 2 then 90
			elseif k == 3 then 145
			else 40
		local right = if k == 1 then 62 - 38 * swing elseif k == 3 then 55 else left
		local rad = math.rad
		setT(j.LeftShoulder, CFrame.Angles(rad(-left * power - boost * 25), rad(clap), rad(-15 + 12 * swing)))
		setT(j.RightShoulder, CFrame.Angles(rad(-right * power - boost * 30), rad(-clap), rad(15 + 12 * swing)))
		setT(j.LeftElbow, CFrame.Angles(rad(12 + clap), 0, 0))
		setT(j.RightElbow, CFrame.Angles(rad(12 + clap), 0, 0))
		setT(j.Waist, CFrame.Angles(rad(6 * wave), rad(10 * swing), rad(if k == 4 then swing * 17 else 5 * swing)))
		setT(j.Neck, CFrame.Angles(rad(-6 + wave * 8), 0, 0))
	else
		setT(j.LeftElbow, CFrame.identity)
		setT(j.RightElbow, CFrame.identity)
		local sway = math.sin(t * 2.0 + entry.Phase)
		setT(j.LeftShoulder, CFrame.Angles(math.rad(-18), 0, math.rad(-6 + 3 * sway)))
		setT(j.RightShoulder, CFrame.Angles(math.rad(-18), 0, math.rad(6 - 3 * sway)))
		setT(j.Waist, CFrame.Angles(0, 0, math.rad(3.5 * sway)))
		setT(j.Neck, CFrame.Angles(math.rad(4 * sway), 0, 0))
	end
end

function CrowdController.HideMagnetGuest()
	if prompt then
		prompt:Destroy()
		prompt = nil
	end
	offer = nil
end

function CrowdController.ShowMagnetGuest(gui: ScreenGui, text: string, claim: () -> (), id: number)
	CrowdController.HideMagnetGuest()
	offer = { Gui = gui, Text = text, Claim = claim, Id = id }
end

local function live(b: Batch): boolean
	local p = b.Plot
	return p.Parent ~= nil
		and not b.Ended
		and p:GetAttribute("IsConcertActive") == true
		and p:GetAttribute("ConcertSessionId") == b.Id
		and p:GetAttribute("OwnerUserId") == b.Owner
end

local function invite(b: Batch, e: FanEntry)
	local o = offer
	if prompt or not o or not b.Mine or b.Plot:GetAttribute("ShowId") ~= o.Id then
		return
	end
	local head = e.Model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.MaxDistance, gui.StudsOffset = UDim2.fromOffset(149, 38), 125, V(0, 2.4, 0)
	gui.Adornee, gui.Parent, gui.Active = head, o.Gui, true
	prompt = gui
	local button = Instance.new("TextButton")
	button.Text, button.Font, button.TextScaled = o.Text, Enum.Font.GothamBlack, true
	button.TextColor3, button.BackgroundColor3, button.Size =
		Color3.fromHex("201931"), Color3.fromHex("FFD875"), UDim2.fromScale(1, 1)
	button.Parent = gui
	Instance.new("UICorner").Parent = button
	button.Activated:Connect(function()
		if live(b) and offer == o and os.clock() - (e.Model:GetAttribute("Arrival") :: number) >= 2.8 then
			o.Claim()
			button.Text = "✓"
			button.Interactable = false
		end
	end)
end

local colors = { Common = "B2E9E4", Rare = "56C7FF", Epic = "CC88FF", Legendary = "FFD35F" }
-- Cache compact templates, never scale the shared assets.
local scaled: { [number]: { [Model]: Model } } = {}
local function rig(src: Model, scale: number): Model
	if scale == 1 then return src end
	local pool = scaled[scale] or {}
	scaled[scale] = pool
	if not pool[src] then
		local copy = src:Clone()
		copy:ScaleTo(src:GetScale() * scale)
		pool[src] = copy
	end
	return pool[src]
end

local function admit(b: Batch, index: number)
	if not live(b) or index > b.Count then return end
	local pos, route = plan(b.Layout, b.Stage, index, b.Count)
	local target = route[#route]
	local palettes = CrowdConfig.StreetwearPalettes
	local tint = palettes[(index - 1) % #palettes + 1].Stick
	-- Synchronous clone of a shipped R15 rig, never yields to an avatar request.
	local seated = target.Y > 0
	local scale = if seated then 0.8 elseif b.Stage > 5 or b.Count <= 25 then 1
		elseif b.Count <= 49 then 0.8 else 0.61
	local src = rig(templates[(index + b.Id) % #templates + 1], scale)
	local m = CharacterFactory.CreateFanFromCustomModel(src, tint, b.Origin * F(pos), b.Folder)
	local foot = (m:GetAttribute("FootOffset") :: number?) or 3
	local state = "Entering"
	m:SetAttribute("FanId", "")
	m:SetAttribute("Rarity", "Regular")
	m:SetAttribute("Arrival", os.clock())
	m:SetAttribute("State", state)
	local e: FanEntry = {
		Model = m,
		Joints = CharacterFactory.GetRigJoints(m),
		Phase = index * 1.43,
		Style = index % 5,
		Intensity = 0.68 + (index % 7) * 0.055,
		Foot = foot,
		Seat = nil,
		NextPose = 0,
		Position = pos,
		Route = route,
		State = state,
		Start = pos,
		Passed = {},
		Surfaces = {},
		Magnet = false,
	}
	if seated then
		m:SetAttribute("BleacherFan", true)
	end
	table.insert(b.Fans, e)
end

-- A guest is an identity on an existing ticket, never an extra rig.
local function promote(b: Batch, e: FanEntry, id: string, magnet: boolean)
	local m = e.Model
	e.Magnet = magnet
	local def = Codex.ById[id]
	local stick = m:FindFirstChild("Lightstick", true)
	if stick and stick:IsA("BasePart") then
		stick.Color = Color3.fromHex(if def then colors[def.Rarity] else "FFCC63")
	end
	if (magnet or id == "encore") and m.PrimaryPart then
		local start = Instance.new("Attachment", m.PrimaryPart)
		local top = Instance.new("Attachment", m.PrimaryPart)
		top.Position = V(0, 8, 0)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = start, top
		beam.Width0, beam.Width1 = 0.28, 1.6
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(Color3.fromHex("FFCC63"))
		beam.Transparency = NumberSequence.new(0.35, 1)
		beam.LightEmission = 0.65
		beam.Parent = start
		task.delay(3, function()
			if beam.Parent then
				beam:Destroy()
			end
		end)
	end
	m:SetAttribute("FanId", id or "")
	m:SetAttribute("Rarity", if def then def.Rarity elseif id == "encore" then "Rare" else "Regular")
	m:SetAttribute("Arrival", os.clock())
	if magnet and id == "golden_fan" then
		local source = Assets.template("Cars", "Car_3")
		local car = source and Assets.clone(source, b.Origin * F(-35, 0.08, 49) * CFrame.Angles(0, math.pi / 2, 0))
		if car then
			for _, part in car:GetDescendants() do
				if part:IsA("BasePart") then
					part.CanCollide = false
					part.CanQuery = false
					part.CanTouch = false
				end
			end
			car.Parent = b.Folder
			b.Escort = car
			b.EscortStart = os.clock()
		end
	end
end

local function fade(e: FanEntry)
	if e.Fade or not e.Model.Parent then
		return
	end
	e.Fade = os.clock()
	for _, d in e.Model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			e.Surfaces[d] = d.Transparency
		end
	end
	task.delay(0.5, function()
		if e.Model.Parent then
			for d in e.Surfaces do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.Transparency = 1
				end
			end
			e.Model:Destroy()
		end
	end)
end

local function leave(b: Batch, now: number)
	b.Ended = now
	activePlotFans[b.Plot] = nil
 Fleet.Leave(b.Plot,now)
	if b.Mine then
		boost = 0
	end
	departing[b] = true
	if b.Mine and prompt then
		prompt:Destroy()
		prompt = nil
	end
	for _, e in b.Fans do
		e.State = "Leaving"
		e.Model:SetAttribute("State", e.State)
		e.Seat = nil
		animateFan(e, now, false, 0)
		-- Backtrack only the part actually walked, including mid-stair stops.
		local back: { Vector3 } = {}
		for i = #e.Passed, 1, -1 do
			table.insert(back, e.Passed[i])
		end
		table.insert(back, e.Start)
		table.insert(back, V(math.sign(e.Start.X) * 12, 0, e.Start.Z))
		e.Route = back
	end
	-- Capture this exact folder, never look up a replacement concert by plot.
	task.delay(6, function()
		for _, e in b.Fans do
			fade(e)
		end
	end)
	task.delay(7, function()
		departing[b] = nil
		b.Folder:Destroy()
		table.clear(b.Fans)
	end)
end

local function update(b: Batch, now: number, dt: number, t: number)
	local car = b.Escort
	if car and b.EscortStart then
		local age = now - b.EscortStart
		if age > 3 or b.Ended then
			car:Destroy()
			b.Escort = nil
		else
			local x = -35 + 23 * math.min(1, age) + 26 * math.max(0, (age - 1.6) / 1.4)
			car:PivotTo(b.Origin * F(x, 0.08, 49) * CFrame.Angles(0, math.pi / 2, 0))
		end
	end
	local camera = Workspace.CurrentCamera
	local light = Workspace:GetAttribute("LightMode") == true or mobile
	local fever = t < ((b.Plot:GetAttribute("FeverUntil") :: number?) or 0)
	local near = b.Mine
		or not Workspace.CurrentCamera
		or (Workspace.CurrentCamera.CFrame.Position - b.Origin.Position).Magnitude
			< CrowdConfig.MaxAnimDistanceStuds
	for _, e in b.Fans do
		if not e.Model.Parent then
			continue
		end
		if e.Fade then
			local a = math.clamp((now - e.Fade) * 2, 0, 1)
			for d, start in e.Surfaces do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.Transparency = start + (1 - start) * a
				end
			end
			continue
		end
		local seat = e.Seat
		if seat then
			local distance = if camera then (camera.CFrame.Position - seat.Position).Magnitude else 0
			if distance > 120 then
				-- Settle once, even if the camera left during a jump.
				if e.NextPose > 0 then
					e.Model:PivotTo(seat)
					e.NextPose = 0
				end
				continue
			end
			if now < e.NextPose then
				continue
			end
			e.NextPose = now + (if light or distance > 65 then 1 / 12 else 1 / 24)
			local hit = if b.Mine then boost else 0
			local beat = (t - epoch) * tempo * math.pi / 30
			local wave = math.max(0, math.sin(beat + e.Position.Z * 0.19))
			local lift = wave * (if fever then 0.52 else 0.21) + 0.68 * math.sin(hit * math.pi)
			animateFan(e, t, true, hit + (if fever then 0.65 else 0))
			e.Model:PivotTo(seat * F(0, lift, 0))
			continue
		end
		local j = e.Joints
		local at = e.Position
		local nextPoint = e.Route[1]
		if nextPoint then
			-- Use any leftover frame distance on the next step (also at 20 FPS).
			local budget = dt * (if b.Stage >= 8 then 32 elseif b.Ended then 24 else 21.8)
			local direction = Vector3.zero
			while #e.Route > 0 and budget > 0 do
				local dest = e.Route[1]
				local delta = dest - e.Position
				local length = delta.Magnitude
				if length > 0.0001 then
					direction = V(delta.X, 0, delta.Z)
				end
				if length > budget then
					e.Position += delta * (budget / length)
					break
				end
				e.Position = dest
				budget -= length
				if not b.Ended then
					table.insert(e.Passed, dest)
				end
				table.remove(e.Route, 1)
			end
			if #e.Route == 0 then
				if b.Ended then
					fade(e)
				else
					e.State = "Watching"
					e.Model:SetAttribute("State", e.State)
					CharacterFactory.SetJointTransform(j.LeftHip, CFrame.identity)
					CharacterFactory.SetJointTransform(j.RightHip, CFrame.identity)
					local foot = e.Position + V(0, e.Foot, 0)
					local facing = b.Origin * CFrame.lookAt(foot, V(0, foot.Y, b.Layout.StageZ))
					if e.Position.Y > 0 then
						e.Seat = facing
					end
					e.Model:PivotTo(facing)
				end
			else
				local stride = math.sin(now * 16 + e.Phase)
				CharacterFactory.SetJointTransform(j.LeftHip, CFrame.Angles(0.52 * stride, 0, 0))
				CharacterFactory.SetJointTransform(j.RightHip, CFrame.Angles(-0.52 * stride, 0, 0))
				local foot = e.Position + V(0, e.Foot + 0.1 * math.abs(stride), 0)
				local dir = if direction.Magnitude > 0.0001 then direction.Unit else -Vector3.zAxis
				e.Model:PivotTo(b.Origin * CFrame.lookAt(foot, foot + dir))
			end
		elseif not b.Ended then
			if e.Magnet and now - (e.Model:GetAttribute("Arrival") :: number) >= 2.8 then
				invite(b, e)
			end
			if not near then
				if e.NextPose > 0 then
					local foot = at + V(0, e.Foot, 0)
					e.Model:PivotTo(b.Origin * CFrame.lookAt(foot, V(0, foot.Y, b.Layout.StageZ)))
					e.NextPose = 0
				end
				continue
			end
			local distance = if camera then (camera.CFrame.Position - b.Origin:PointToWorldSpace(at)).Magnitude else 0
			if now < e.NextPose then
				continue
			end
			e.NextPose = now + (if light or distance > 65 then 1 / 12 else 1 / 24)
			local power = if fever
				then 1.45
				elseif b.Mine then boost
				else 0
			animateFan(e, t, true, power)
			local jump = math.max(0, math.sin((t - epoch) * tempo * math.pi / 30 + at.Z * 0.26 + at.X * 0.11))
				* (0.25 + power * 0.42)
			local foot = at + V(0, e.Foot + jump + (if b.Mine then 0.58 * math.sin(math.pi * boost) else 0), 0)
			e.Model:PivotTo(b.Origin * CFrame.lookAt(foot, V(0, foot.Y, b.Layout.StageZ)))
		end
	end
end

function CrowdController.PulseFxBurst()
	boost = 1
	if Workspace:GetAttribute("LightMode") then
		return
	end
	for _, b in activePlotFans do
		if b.Mine and live(b) then
			local budget = if game:GetService("UserInputService").TouchEnabled then 4 else 9
			for i, e in b.Fans do
				if i > budget then
					break
				end
				if e.Seat then
					-- The stick follows the hand. Reserve particle bursts for the floor.
					continue
				end
				local fx = e.Model:FindFirstChild("FxBurst", true)
				if fx and fx:IsA("ParticleEmitter") then
					fx:Emit(3)
					if i % 2 == 1 then
						local head = e.Model:FindFirstChild("Head")
						if not head then
							continue
						end
						local icon = Instance.new("BillboardGui")
						icon.Size = UDim2.fromOffset(29, 29)
						icon.StudsOffset = V(0, 1.35, 0)
						icon.MaxDistance = 85
						icon.Parent = head
						local coin = Instance.new("TextLabel")
						coin.BackgroundColor3 = Color3.fromHex(if i % 4 == 1 then "FFC751" else "51F1DE")
						coin.TextColor3 = Color3.fromHex("182032")
						coin.Size = UDim2.fromScale(1, 1)
						coin.Text = if i % 4 == 1 then "$" else "!"
						coin.Font = Enum.Font.GothamBlack
						coin.TextSize = 20
						coin.Parent = icon
						Instance.new("UICorner", coin).CornerRadius = UDim.new(1, 0)
						game:GetService("TweenService")
							:Create(icon, TweenInfo.new(0.52), { StudsOffset = V(0, 3.8, 0) })
							:Play()
						task.delay(0.55, function()
							icon:Destroy()
						end)
					end
				end
			end
		end
	end
end

function CrowdController.Start(getMyPlot: () -> Model?)
	local assets = ReplicatedStorage:WaitForChild("CustomAssets"):WaitForChild("Fans")
	assets:WaitForChild("Fan_Green")
	for _, item in assets:GetChildren() do
		if item:IsA("Model") then
			table.insert(templates, item)
		end
	end
	table.sort(templates, function(a: Model, b: Model)
		return a.Name < b.Name
	end)
	local plots = Workspace:WaitForChild("Plots")
	-- Perfect already reaches PulseFxBurst through ConcertController. Good only
	-- drives the body reaction, without creating a second burst of particles.
	local listening = false
	local function listenForHits()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local event = remotes and remotes:FindFirstChild("ConcertEvent")
		if not event or not event:IsA("RemoteEvent") then
			return
		end
		listening = true
		event.OnClientEvent:Connect(function(kind: string, payload: any)
			if kind ~= "TimingResult" or type(payload) ~= "table" or payload.Result ~= "Good" then
				return
			end
			local plot = getMyPlot()
			local batch = plot and activePlotFans[plot]
			if batch and live(batch) and batch.Plot:GetAttribute("ShowId") == payload.ConcertId then
				boost = 1
			end
		end)
	end
	RunService.Heartbeat:Connect(function(dt)
		local now, t = os.clock(), Workspace:GetServerTimeNow()
		Fleet.Step(now)
  boost = math.max(0, boost - dt * 2)
		for _, b in activePlotFans do
			if not live(b) then
				leave(b, now)
			end
		end
		for _, p in plots:GetChildren() do
			if not p:IsA("Model") or p:GetAttribute("IsConcertActive") ~= true then
				continue
			end
			local id, owner, origin =
				p:GetAttribute("ConcertSessionId"), p:GetAttribute("OwnerUserId"), p:GetAttribute("YardOrigin")
			if
				typeof(owner) ~= "number"
				or typeof(id) ~= "number"
				or id < 1
				or typeof(origin) ~= "CFrame"
				or #templates == 0
			then
				continue
			end
			local b = activePlotFans[p]
			if not b then
				if not listening then
					listenForHits()
				end
				local folder = Instance.new("Folder")
				folder.Name = "ConcertFans_" .. p.Name .. "_" .. id
				folder.Parent = Workspace
				local mine = getMyPlot() == p
				local level = (p:GetAttribute("StageLevel") :: number?) or 1
				local layout = measure(p, origin * F(0, 1, 0))
				-- Snapshot once; purchases apply to the next show.
				local attendance = (p:GetAttribute("ShowAttendance") :: number?)
					or (p:GetAttribute("FanCapacity") :: number?) or 1
				local count = math.clamp(math.floor(attendance), 1, GROUND_CAP)
				for old in departing do
					if old.Plot == p then
						departing[old] = nil
						old.Folder:Destroy()
						table.clear(old.Fans)
					end
				end
				local batch: Batch = {
					Stage = level,
					Layout = layout,
					Plot = p,
					Id = id,
					Owner = owner,
					Origin = origin * F(0, 1, 0),
					Folder = folder,
					Started = now,
					Fans = {},
					Count = count,
					NextGuest = 1,
					Roster = "",
					Ids = {},
					Guests = 0,
					Magnet = false,
					Mine = mine,
				}
				b = batch
				activePlotFans[p] = batch
    Fleet.Begin(p,batch.Origin,math.floor(attendance),templates,now)
			end
			-- No queued spawn tasks. If the session ends the remaining wave vanishes.
			local span = math.clamp(b.Count * 0.05, 0.6, 4.25)
			local due = math.min(b.Count, 1 + math.floor((now - b.Started) * b.Count / span))
			for _ = 1, math.min(3, due - #b.Fans) do
				admit(b, #b.Fans + 1)
			end
			local rare = p:GetAttribute("MagnetId") :: string?
			if rare and rare ~= "" and not b.Magnet and #b.Fans > 0 then
				local ticket = b.Fans[math.min(24, #b.Fans)]
				for i = math.min(24, #b.Fans), 1, -1 do
					if b.Fans[i].Model:GetAttribute("FanId") == "" then
						ticket = b.Fans[i]
						break
					end
				end
				b.Magnet = true
				promote(b, ticket, rare, true)
			end
			local roster = (p:GetAttribute("FanRoster") :: string?) or ""
			if roster ~= b.Roster then
				b.Roster = roster
				b.Ids = if roster == "" then {} else string.split(roster, ",")
			end
			while b.Guests < #b.Ids and b.NextGuest <= #b.Fans do
				local ticket = b.Fans[b.NextGuest]
				b.NextGuest += 1
				if not ticket.Magnet then
					b.Guests += 1
					promote(b, ticket, b.Ids[b.Guests], false)
				end
			end
			update(b, now, dt, t)
		end
		for b in departing do
			update(b, now, dt, t)
		end
	end)
end
return CrowdController
