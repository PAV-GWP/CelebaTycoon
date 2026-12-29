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

	if #customFanTemplates > 0 then
		local src = customFanTemplates[((index - 1) % #customFanTemplates) + 1]
		model, stick =
			CharacterFactory.CreateFanFromCustomModel(src, stickCol, CFrame.new(0, -100, 0), folder)
	elseif #descCache > 0 and index <= (#descCache * 2) then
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

function CrowdController.LayoutForPlot(
	plot: Model,
	concertMode: boolean,
	stageLevel: number,
	fill: number?
)
	lastConcertMode = concertMode
	if not plot.PrimaryPart then
		return
	end
	local originAttr = plot:GetAttribute("YardOrigin")
	local origin: CFrame = if typeof(originAttr) == "CFrame"
		then originAttr
		else plot.PrimaryPart.CFrame
	local anchorPart = plot:FindFirstChild("ArtistAnchor")
	local stageTarget = if anchorPart and anchorPart:IsA("BasePart")
		then anchorPart.Position
		else (origin * CFrame.new(0, 2.2, -16.5)).Position

	local rng = Random.new(if concertMode then math.floor(os.clock() * 100) else 42)
	-- Бриф: на Lv.1 в спокойном режиме только 2–3 случайных прохожих с улицы!
	local idleCount = if stageLevel <= 1
		then 2
		elseif stageLevel == 2 then 4
		elseif stageLevel == 3 then 6
		else 8
	local concertCount =
		math.clamp(math.round((10 + stageLevel * 2) * (fill or 1)), 2, CrowdConfig.MaxFansLv5)
	local targetCount = if concertMode then concertCount else idleCount

	for i = 1, math.max(#fanPool, targetCount) do
		local entry = getOrCreateFan(i)
		if i <= targetCount then
			-- Естественный разброс (не солдатская сетка!) + случайный разворот взгляда ±12°
			local cols = if concertMode then 5 else 3
			local row = math.floor((i - 1) / cols)
			local col = (i - 1) % cols
			local spreadX = if stageLevel == 1 then 3.3 elseif concertMode then 5.2 else 8.0
			local fx = (col - (cols - 1) * 0.5) * spreadX + rng:NextNumber(-1.6, 1.6)
			local fz = (
				if stageLevel == 1
					then (if concertMode then 3.5 else 11)
					elseif concertMode then -2.6
					else 3.5
			)
				+ row * 4.1
				+ rng:NextNumber(-1.2, 1.2)
			local worldPos = (origin * CFrame.new(fx, 1, fz)).Position
			local yawJitter = math.rad(rng:NextNumber(-12, 12))
			local lookCF = CFrame.lookAt(
				worldPos,
				Vector3.new(stageTarget.X, worldPos.Y, stageTarget.Z)
			) * CFrame.Angles(0, yawJitter, 0)
			entry.BaseCFrame = lookCF * CFrame.new(0, entry.FootOffset, 0)
			entry.Model:PivotTo(entry.BaseCFrame)
			setFanVisible(entry, true, concertMode)
		else
			setFanVisible(entry, false, false)
		end
	end
end

function CrowdController.PulseFxBurst()
	fxJumpBoost = 1.0
	for _, entry in fanPool do
		if entry.Active and entry.BurstEmitter then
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

		elapsed = 0
		for _, entry in fanPool do
			if entry.Active and entry.Model.Parent then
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
