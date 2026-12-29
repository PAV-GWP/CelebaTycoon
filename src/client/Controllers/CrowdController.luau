--!strict

-- Клиентский контроллер живой R15-толпы (Task 3):
--   Источники скинов (в порядке приоритета):
--     1) ReplicatedStorage/CustomAssets/Fans/ (готовые R15-модели из Studio)
--     2) Реальные игроки сервера + их друзья + CrowdConfig.FanStyleUserIds (с кэшированием 1 запрос / 0.25с!)
--     3) 18 разнообразных Y2K / streetwear / пастельных R15-палитр (никаких шаров и брусков!)
--   Оптимизация под мобильные:
--     • 4 (Lv.1) .. 20 (Lv.5) видимых R15-фанатов на плоте
--     • Если игрок дальше 120 studs от плота — анимация этого плота ставится на паузу
--     • Естественный разброс позиций и угла взгляда ±12° на ArtistAnchor

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CrowdConfig = require(Shared.Config.CrowdConfig)
local CharacterFactory = require(Shared.Systems.CharacterFactory)

type FanEntry = {
	Model: Model,
	Joints: CharacterFactory.RigJoints,
	Lightstick: BasePart?,
	BurstEmitter: ParticleEmitter?,
	BaseCFrame: CFrame,
	FootOffset: number,
	Phase: number,
	Style: number,
	Intensity: number,
	Active: boolean,
	Position: Vector3,
	Route: { Vector3 },
	Leaving: boolean,
}

local CrowdController = {}

local fanFolder: Folder? = nil
local fanPool: { FanEntry } = {}
local descCache: { HumanoidDescription } = {}
local seenUserIds: { [number]: boolean } = {}
local customFanTemplates: { Model } = {}
local fxJumpBoost = 0
local lastConcertMode = false
local animConn: RBXScriptConnection? = nil
local cacheStarted = false

local function ensureFanFolder(): Folder
	if fanFolder and fanFolder.Parent then
		return fanFolder
	end
	local cam = Workspace.CurrentCamera
	local f = Instance.new("Folder")
	f.Name = "LocalCrowdR15"
	f.Parent = cam or Workspace
	fanFolder = f
	return f
end

local function scanCustomFans()
	table.clear(customFanTemplates)
	local ca = ReplicatedStorage:FindFirstChild("CustomAssets")
	local fans = ca and ca:FindFirstChild("Fans")
	if not fans then
		return
	end
	for _, ch in fans:GetChildren() do
		if ch:IsA("Model") then
			table.insert(customFanTemplates, ch)
		end
	end
end

local function startDescriptionCacheLoader()
	if cacheStarted then
		return
	end
	cacheStarted = true
	scanCustomFans()

	task.spawn(function()
		local queue: { number } = {}
		local function enqueue(uid: number)
			if uid > 0 and not seenUserIds[uid] and #queue < CrowdConfig.MaxCachedUserIds then
				seenUserIds[uid] = true
				table.insert(queue, uid)
			end
		end

		-- 1) Пользовательские Y2K/streetwear UserId
		for _, uid in CrowdConfig.FanStyleUserIds do
			enqueue(uid)
		end
		-- 2) Игроки с текущего сервера
		for _, plr in Players:GetPlayers() do
			enqueue(plr.UserId)
		end
		-- 3) Друзья локального игрока (в безопасном pcall)
		local ok, pages = pcall(function()
			return Players:GetFriendsAsync(Players.LocalPlayer.UserId)
		end)
		if ok and pages then
			local added = 0
			while added < 10 do
				local pageOk, items = pcall(function()
					return pages:GetCurrentPage()
				end)
				if not pageOk or not items then
					break
				end
				for _, item in items do
					if type(item.Id) == "number" then
						enqueue(item.Id)
						added += 1
						if added >= 10 then
							break
						end
					end
				end
				if pages.IsFinished or added >= 10 then
					break
				end
				local nextOk = pcall(function()
					pages:AdvanceToNextPageAsync()
				end)
				if not nextOk then
					break
				end
			end
		end

		-- Rate-limit защита: не больше 1 запроса раз в 0.25 сек
		for _, uid in queue do
			local okDesc, desc = pcall(function()
				return Players:GetHumanoidDescriptionFromUserIdAsync(uid)
			end)
			if okDesc and desc then
				table.insert(descCache, desc)
			end
			task.wait(CrowdConfig.UserIdFetchIntervalSec)
		end
	end)
end

local function createPooledFan(index: number): FanEntry
	local folder = ensureFanFolder()
	local palettes = CrowdConfig.StreetwearPalettes
	local stickCol = palettes[((index - 1) % #palettes) + 1].Stick

	local model: Model
	local stick: BasePart? = nil

	if #customFanTemplates > 0 and (index <= #customFanTemplates or #descCache == 0) then
		local src = customFanTemplates[((index - 1) % #customFanTemplates) + 1]
		model, stick =
			CharacterFactory.CreateFanFromCustomModel(src, stickCol, CFrame.new(0, -100, 0), folder)
	elseif #descCache > 0 then
		local desc = descCache[((index - 1) % #descCache) + 1]
		local ok, m, st = pcall(function()
			return CharacterFactory.CreateFanFromDescription(
				desc,
				stickCol,
				CFrame.new(0, -100, 0),
				folder
			)
		end)
		if ok and m then
			model, stick = m, st
		else
			model, stick = CharacterFactory.CreateFan(index, CFrame.new(0, -100, 0), folder, true)
		end
	else
		model, stick = CharacterFactory.CreateFan(index, CFrame.new(0, -100, 0), folder, true)
	end

	local pe = if stick then stick:FindFirstChild("FxBurst") else nil
	local entry: FanEntry = {
		Model = model,
		Joints = CharacterFactory.GetRigJoints(model),
		Lightstick = stick,
		BurstEmitter = if pe and pe:IsA("ParticleEmitter") then pe else nil,
		BaseCFrame = CFrame.new(0, -100, 0),
		FootOffset = (model:GetAttribute("FootOffset") :: number?) or 3.0,
		Phase = (index * 1.43) % (math.pi * 2),
		Style = index % 5,
		Intensity = 0.68 + (index % 7) * 0.055,
		Active = false,
		Position = Vector3.new(0, -100, 0),
		Route = {},
		Leaving = false,
	}
	CharacterFactory.SetModelVisible(model, false)
	return entry
end

local function getOrCreateFan(index: number): FanEntry
	local existing = fanPool[index]
	if existing and existing.Model.Parent then
		return existing
	end
	local created = createPooledFan(index)
	fanPool[index] = created
	return created
end

local function setFanVisible(entry: FanEntry, visible: boolean, showStick: boolean)
	entry.Active = visible
	CharacterFactory.SetModelVisible(entry.Model, visible)
	if entry.Lightstick then
		entry.Lightstick.Transparency = if visible and showStick then 0 else 1
	end
end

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
		setT(
			j.LeftShoulder,
			CFrame.Angles(rad(-left * power - boost * 25), rad(clap), rad(-15 + 12 * swing))
		)
		setT(
			j.RightShoulder,
			CFrame.Angles(rad(-right * power - boost * 30), rad(-clap), rad(15 + 12 * swing))
		)
		setT(j.LeftElbow, CFrame.Angles(rad(12 + clap), 0, 0))
		setT(j.RightElbow, CFrame.Angles(rad(12 + clap), 0, 0))
		setT(
			j.Waist,
			CFrame.Angles(
				rad(6 * wave),
				rad(10 * swing),
				rad(if k == 4 then swing * 17 else 5 * swing)
			)
		)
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

local trackedPlot: Model? = nil
local targetCount = 0
local desiredLevel = 1
local origin = CFrame.identity
local stageTarget = Vector3.zero
local nextArrival = 0
local hasPlayed = false
local reservedSlots = 0
local creating = false
local generation = 0
local nextExit = 0

local function floorPoint(x: number, z: number): Vector3
	return (origin:PointToWorldSpace(Vector3.new(x, 1, z)))
end

local function seat(index: number): CFrame
	local rng = Random.new(831 + index * 376)
	local cols = if desiredLevel <= 1 then 3 else 5
	local col = (index - 1) % cols
	local row = math.floor((index - 1) / cols)
	-- Centre-out placement: first guests aren't pushed to the far edge.
	local order = if cols == 3 then { 0, -1, 1 } else { 0, -1, 1, -2, 2 }
	local x = order[col + 1] * (if desiredLevel == 1 then 3.65 else 4.30)
		+ rng:NextNumber(-0.45, 0.45)
	local z = (if desiredLevel == 1 then 5.2 else -0.5) + row * 4.0 + rng:NextNumber(-0.75, 0.65)
	local p = floorPoint(x, z)
	return CFrame.lookAt(p, Vector3.new(stageTarget.X, p.Y, stageTarget.Z))
		* CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0)
end

local function curb(index: number): Vector3
	local side = if index % 2 == 0 then -1 else 1
	return floorPoint(side * (15.5 + index % 4), 45 + index % 3)
end

local function lane(index: number): number
	return if index % 2 == 0 then -2.35 else 2.35
end

local function settleRender(entry: FanEntry, index: number, set: CFrame)
	entry.BaseCFrame = set * CFrame.new(0, entry.FootOffset, 0)
	entry.Position = set.Position
	entry.Model:PivotTo(entry.BaseCFrame)
	CharacterFactory.SetJointTransform(entry.Joints.LeftHip, CFrame.identity)
	CharacterFactory.SetJointTransform(entry.Joints.RightHip, CFrame.identity)
	setFanVisible(entry, true, lastConcertMode and not entry.Leaving and index <= targetCount)
end

function CrowdController.LayoutForPlot(
	plot: Model,
	concertMode: boolean,
	stageLevel: number,
	fill: number?
)
	if not plot.PrimaryPart then
		return
	end
	local previous = lastConcertMode
	if trackedPlot ~= plot then
		trackedPlot = plot
		hasPlayed = false
		generation += 1
		nextArrival = 0
		nextExit = 0
		for _, entry in fanPool do
			table.clear(entry.Route)
			entry.Leaving = false
			setFanVisible(entry, false, false)
		end
	end
	lastConcertMode = concertMode
	hasPlayed = hasPlayed or concertMode
	desiredLevel = math.clamp(math.floor(stageLevel), 1, 5)
	local a = plot:GetAttribute("YardOrigin")
	origin = if typeof(a) == "CFrame" then a else plot.PrimaryPart.CFrame
	local anchor = plot:FindFirstChild("ArtistAnchor")
	stageTarget = if anchor and anchor:IsA("BasePart") then anchor.Position else floorPoint(0, -16)
	local cap = ({ 4, 7, 11, 16, 20 })[desiredLevel]
	local hasArtist = plot:GetAttribute("ActiveArtistId") ~= nil
		and plot:GetAttribute("ActiveArtistId") ~= ""
	local idle = if not hasArtist
		then 0
		elseif hasPlayed then ({ 2, 3, 4, 5, 6 })[desiredLevel]
		else 2
	targetCount = if concertMode
		then math.clamp(
			math.ceil(cap * math.clamp(fill or 1, 0, 1)),
			1,
			math.min(cap, CrowdConfig.MaxFansLv5)
		)
		else idle
	if concertMode and reservedSlots > 0 then
		targetCount = math.max(1, targetCount - reservedSlots)
	end
	if concertMode and not previous then
		nextArrival = os.clock() + 0.55
	end
	if not concertMode and previous then
		nextExit = os.clock() + 0.8
	end
	for i, entry in fanPool do
		if entry.Active and entry.Lightstick then
			entry.Lightstick.Transparency = if concertMode
					and #entry.Route == 0
					and i <= targetCount
				then 0
				else 1
		end
		if entry.Active and not entry.Leaving and i <= targetCount then
			local goal = seat(i)
			if
				(entry.BaseCFrame.Position - (goal.Position + Vector3.new(
						0,
						entry.FootOffset,
						0
					))).Magnitude
					> 3.0
				and #entry.Route == 0
			then
				entry.Route = { floorPoint(lane(i), 18), goal.Position }
			end
		end
	end
end

local function admit(t: number)
	if creating or t < nextArrival or not trackedPlot then
		return
	end
	local index: number? = nil
	for i = 1, targetCount do
		local candidate = fanPool[i]
		if not candidate or not candidate.Active then
			index = i
			break
		end
	end
	if not index then
		return
	end
	local slot = index :: number
	local id = generation
	nextArrival = t + (if lastConcertMode then (if desiredLevel <= 1 then 2.15 else 1.3) else 5.0)
	creating = true
	task.spawn(function()
		local ok, entry = pcall(getOrCreateFan, slot)
		creating = false
		if not ok then
			warn("Fan model could not enter:", entry)
			return
		end
		if id ~= generation or slot > targetCount then
			return
		end
		entry.Position = curb(slot)
		entry.Leaving = false
		local goal = seat(slot)
		entry.Route = { floorPoint(lane(slot), 37.7), floorPoint(lane(slot), 20), goal.Position }
		local nextPoint = entry.Route[1]
		local face =
			CFrame.lookAt(entry.Position, Vector3.new(nextPoint.X, entry.Position.Y, nextPoint.Z))
		entry.BaseCFrame = face * CFrame.new(0, entry.FootOffset, 0)
		entry.Model:PivotTo(entry.BaseCFrame)
		setFanVisible(entry, true, false)
	end)
end

local function makeExit(t: number)
	if t < nextExit then
		return
	end
	for i = #fanPool, targetCount + 1, -1 do
		local entry = fanPool[i]
		if entry.Active and not entry.Leaving then
			entry.Leaving = true
			entry.Route = { floorPoint(lane(i), 21), floorPoint(lane(i), 37.7), curb(i) }
			if entry.Lightstick then
				entry.Lightstick.Transparency = 1
			end
			nextExit = t + 0.85
			return
		end
	end
end

local function walk(entry: FanEntry, index: number, elapsed: number, t: number): boolean
	local goal = entry.Route[1]
	if not goal then
		return false
	end
	local p = entry.Position
	local delta = goal - p
	local len = delta.Magnitude
	if len < 0.15 then
		entry.Position = goal
		table.remove(entry.Route, 1)
		if #entry.Route == 0 then
			if entry.Leaving then
				setFanVisible(entry, false, false)
				entry.Leaving = false
			else
				settleRender(entry, index, seat(index))
			end
		end
		return true
	end
	local movement = delta.Unit * math.min(elapsed * (5.6 + (index % 4) * 0.37), len)
	local pos = p + movement
	entry.Position = pos
	entry.Model:PivotTo(
		CFrame.lookAt(pos, pos + Vector3.new(delta.X, 0, delta.Z))
			* CFrame.new(0, entry.FootOffset + math.abs(math.sin(t * 7.9 + entry.Phase)) * 0.055, 0)
	)
	local stride = math.sin(t * 8.6 + entry.Phase) * 0.33
	local j = entry.Joints
	local set = CharacterFactory.SetJointTransform
	set(j.LeftHip, CFrame.Angles(stride, 0, 0))
	set(j.RightHip, CFrame.Angles(-stride, 0, 0))
	set(j.LeftShoulder, CFrame.Angles(-stride * 0.65, 0, 0))
	set(j.RightShoulder, CFrame.Angles(stride * 0.65, 0, 0))
	set(j.Waist, CFrame.identity)
	set(j.Neck, CFrame.identity)
	return true
end
local magnetGuest: Model? = nil
local UpgradeAssets = require(Shared.Systems.UpgradeAssets)
local vipCar: Model? = nil
local magnetPrompt: BillboardGui? = nil
local magnetRun: RBXScriptConnection? = nil

function CrowdController.HideMagnetGuest()
	if vipCar then
		vipCar:Destroy()
		vipCar = nil
	end
	if magnetRun then
		magnetRun:Disconnect()
		magnetRun = nil
	end
	if magnetPrompt then
		magnetPrompt:Destroy()
		magnetPrompt = nil
	end
	if magnetGuest then
		magnetGuest:Destroy()
		magnetGuest = nil
	end
	if reservedSlots == 1 and lastConcertMode then
		targetCount += 1
	end
	reservedSlots = 0
end

function CrowdController.ShowMagnetGuest(
	screen: ScreenGui,
	text: string,
	claimed: () -> (),
	boss: boolean?
)
	if not trackedPlot or magnetGuest or #customFanTemplates == 0 then
		return
	end
	local model = CharacterFactory.CreateFanFromCustomModel(
		customFanTemplates[#customFanTemplates],
		Color3.fromHex("FFE87D"),
		CFrame.new(0, -100, 0),
		ensureFanFolder()
	)
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		model:Destroy()
		return
	end
	magnetGuest = model
	local road = origin * CFrame.new(-15, 1.08, 49) * CFrame.Angles(0, math.pi / 2, 0)
	if boss then
		local template = UpgradeAssets.template("Cars", "Car_3")
		local vehicle = template and UpgradeAssets.clone(template, road * CFrame.new(0, 0, -22))
		if vehicle then
			vehicle.Parent = ensureFanFolder()
			vipCar = vehicle
		end
	end
	reservedSlots = if targetCount > 1 then 1 else 0
	targetCount -= reservedSlots
	local foot = (model:GetAttribute("FootOffset") :: number?) or 3
	local joints = CharacterFactory.GetRigJoints(model)
	local points =
		{ floorPoint(-15, 45), floorPoint(-2.2, 38), floorPoint(-2.2, 22), floorPoint(-10, 14) }
	local last = points[1]
	local step, age = 2, 0
	local visual = Instance.new("BillboardGui")
	visual.Size, visual.MaxDistance, visual.StudsOffset =
		UDim2.fromOffset(149, 38), 34, Vector3.new(0, 2.4, 0)
	visual.Adornee, visual.Parent, visual.Active = head, screen, true
	magnetPrompt = visual
	local button = Instance.new("TextButton")
	button.Text, button.Font, button.TextScaled = text, Enum.Font.GothamBlack, true
	button.TextColor3, button.BackgroundColor3, button.Size =
		Color3.fromHex("201931"), Color3.fromHex("FFD875"), UDim2.fromScale(1, 1)
	button.Active, button.Interactable, button.Parent = true, false, visual
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 8), button
	button.Activated:Connect(function()
		if step > #points then
			claimed()
			button.Interactable = false
			button.Text = "✓"
		end
	end)
	magnetRun = RunService.Heartbeat:Connect(function(dt)
		age += dt
		if vipCar then
			local travel = math.clamp(age / 1.05, 0, 1)
			local leave = math.clamp((age - 1.6) / 1.3, 0, 1)
			vipCar:PivotTo(road * CFrame.new(0, 0, -22 * (1 - travel) ^ 2 + 30 * leave ^ 2))
			if travel < 1 then
				return
			end
			if leave >= 1 then
				vipCar:Destroy()
				vipCar = nil
			end
		end
		local aim = points[step]
		if not aim then
			return
		end
		local delta = aim - last
		local move = math.min(dt * 9, delta.Magnitude)
		if delta.Magnitude > 0.001 then
			last += delta.Unit * move
			model:PivotTo(CFrame.lookAt(last, last + delta.Unit) * CFrame.new(0, foot, 0))
			CharacterFactory.SetJointTransform(
				joints.LeftHip,
				CFrame.Angles(math.sin(age * 12) * 0.36, 0, 0)
			)
			CharacterFactory.SetJointTransform(
				joints.RightHip,
				CFrame.Angles(-math.sin(age * 12) * 0.36, 0, 0)
			)
		end
		if (last - aim).Magnitude < 0.03 then
			step += 1
			if step > #points then
				CharacterFactory.SetJointTransform(joints.LeftHip, CFrame.identity)
				CharacterFactory.SetJointTransform(joints.RightHip, CFrame.identity)
				button.Interactable = true
				if magnetRun then
					magnetRun:Disconnect()
					magnetRun = nil
				end
			end
		end
	end)
end

function CrowdController.PulseFxBurst()
	fxJumpBoost = 1.0
	for _, entry in fanPool do
		if entry.Active and #entry.Route == 0 and entry.BurstEmitter then
			entry.BurstEmitter:Emit(14)
		end
	end
end

function CrowdController.Start(getMyPlot: () -> Model?)
	startDescriptionCacheLoader()
	if animConn then
		return
	end
	local elapsed = 0
	animConn = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local t = os.clock()
		if fxJumpBoost > 0 then
			fxJumpBoost = math.max(0, fxJumpBoost - dt * 2.4)
		end

		-- Оптимизация: если игрок дальше 120 studs от плота, анимация толпы на паузе!
		local myPlot = getMyPlot()
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if myPlot and myPlot.PrimaryPart and root and root:IsA("BasePart") then
			local distance = (root.Position - myPlot.PrimaryPart.Position).Magnitude
			if
				distance > CrowdConfig.MaxAnimDistanceStuds
				or elapsed < (if distance > 65 then 0.10 else 1 / 30)
			then
				return
			end
		end

		local travelDt = math.min(elapsed, 0.15)
		elapsed = 0
		admit(t)
		makeExit(t)
		for index, entry in fanPool do
			if entry.Active and entry.Model.Parent then
				if walk(entry, index, travelDt, t) then
					continue
				end
				if lastConcertMode then
					local phase = ((t - epoch) * tempo / 60 + entry.Phase / math.pi) % 1
					local jump = 4
						* phase
						* (1 - phase)
						* entry.Intensity
						* ((if entry.Style == 0 then 0.88 else 0.19) + fxJumpBoost * 1.1)
					entry.Model:PivotTo(entry.BaseCFrame * CFrame.new(0, jump, 0))
				else
					local bob = math.abs(math.sin(t * 2.0 + entry.Phase)) * 0.12
					entry.Model:PivotTo(entry.BaseCFrame * CFrame.new(0, bob, 0))
				end
				animateFan(entry, t, lastConcertMode, fxJumpBoost)
			end
		end
	end)
end

return CrowdController
