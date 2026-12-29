--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage.Shared
local LevelConfig = require(Shared.Config.LevelConfig)
local Remotes = require(Shared.Net.Remotes)

local RateLimiter = require(script.RateLimiter)
local Validation = require(script.Validation)

local CelebService = require(script.Services.CelebService)
local ConcertService = require(script.Services.ConcertService)
local DataService = require(script.Services.DataService)
local EconomyService = require(script.Services.EconomyService)
local FanCodexService = require(script.Services.FanCodexService)
local LevelService = require(script.Services.LevelService)
local MonetizationService = require(script.Services.MonetizationService)
local PlotService = require(script.Services.PlotService)
local QuestService = require(script.Services.QuestService)
local WorldService = require(script.Services.WorldService)

-- Создаём Remotes по единому контракту
local existingFolder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
local remotesFolder: Folder
if existingFolder and existingFolder:IsA("Folder") then
	remotesFolder = existingFolder
else
	local folder = Instance.new("Folder")
	folder.Name = Remotes.FolderName
	folder.Parent = ReplicatedStorage
	remotesFolder = folder
end

local function ensureRemoteEvent(name: string): RemoteEvent
	local existing = remotesFolder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotesFolder
	return remote
end

local c2s: { [string]: RemoteEvent } = {}
for _, remoteName in Remotes.C2S :: { [string]: string } do
	c2s[remoteName] = ensureRemoteEvent(remoteName)
end

local stateSyncRemote = ensureRemoteEvent(Remotes.S2C.StateSync)
local notifyRemote = ensureRemoteEvent(Remotes.S2C.Notify)
local concertEventRemote = ensureRemoteEvent(Remotes.S2C.ConcertEvent)

EconomyService.BindRemotes(stateSyncRemote, notifyRemote)
EconomyService.SetConcertCooldownProvider(ConcertService.GetCooldownEndsAt)
CelebService.SetConcertGuard(ConcertService.IsPlayerInConcert)
QuestService.SetConcertGuard(ConcertService.IsPlayerInConcert)
ConcertService.BindRemote(concertEventRemote)

PlotService.BindWorldPromptHandlers(function(player: Player, trashId: string)
	if RateLimiter.Consume(player, Remotes.C2S.ClearTrash, 1) and DataService.CanMutate(player) then
		EconomyService.ClearTrash(player, trashId)
	end
end, function(player: Player)
	if
		RateLimiter.Consume(player, Remotes.C2S.StartConcert, 1) and DataService.CanMutate(player)
	then
		ConcertService.StartConcert(player, "Cash")
	end
end, function(player: Player)
	if DataService.CanMutate(player) then
		EconomyService.CollectRegister(player, false)
	end
end)

WorldService.Init()
PlotService.Init()
MonetizationService.Init()
DataService.StartAutoSave()
DataService.BindShutdown()
EconomyService.StartPassiveLoop()
CelebService.StartStudioLoop()
ConcertService.StartLoop()

-- Подключение C2S обработчиков с отдельным rate limit и валидацией
local function bind(remoteName: string, handler: (player: Player, ...unknown) -> ())
	c2s[remoteName].OnServerEvent:Connect(function(player: Player, ...)
		if not RateLimiter.Consume(player, remoteName, 1) then
			return
		end
		if not DataService.CanMutate(player) then
			return
		end
		handler(player, ...)
	end)
end

bind(Remotes.C2S.ClearTrash, function(player: Player, rawTrashId: unknown)
	local trashId = Validation.IsTrashId(rawTrashId)
	if trashId then
		EconomyService.ClearTrash(player, trashId)
	end
end)

bind(Remotes.C2S.BuyUpgrade, function(player: Player, rawUpgradeId: unknown)
	local upgradeId = Validation.IsUpgradeId(rawUpgradeId)
	if upgradeId then
		EconomyService.BuyUpgrade(player, upgradeId)
	end
end)

bind(Remotes.C2S.CollectRegister, function(player: Player)
	EconomyService.CollectRegister(player, true)
end)

bind(Remotes.C2S.SignCeleb, function(player: Player, rawCelebId: unknown)
	local celebId = Validation.IsCelebId(rawCelebId)
	if celebId then
		CelebService.SignCeleb(player, celebId)
	end
end)

bind(Remotes.C2S.MusicAction, function(player: Player, op: unknown, id: unknown, slot: unknown)
	local index = Validation.IsPositiveInt(slot)
	if
		index
		and index <= 5
		and type(id) == "string"
		and #id <= 32
		and (op == "Upgrade" or op == "Drop" or op == "Promote")
	then
		EconomyService.MusicAction(player, op :: string, id, index)
	end
end)
bind(Remotes.C2S.SetCelebState, function(player: Player, rawCelebId: unknown, rawState: unknown)
	local celebId = Validation.IsCelebId(rawCelebId)
	local state = Validation.IsCelebState(rawState)
	if celebId and state then
		CelebService.SetCelebState(player, celebId, state)
	end
end)

bind(Remotes.C2S.ClaimLevelReward, function(player: Player, rawLevel: unknown)
	local level = Validation.IsLevel(rawLevel, LevelConfig.MaxLevel)
	if level and LevelService.ClaimReward(player, level) then
		EconomyService.PushState(player, true)
	end
end)

bind(Remotes.C2S.ClaimOfflineCash, function(player: Player)
	EconomyService.ClaimOfflineCash(player)
end)

bind(Remotes.C2S.BuyPrBoost, function(player: Player)
	EconomyService.BuyPrBoost(player)
end)

bind(Remotes.C2S.SetCustomization, function(player: Player, rawPreset: unknown, rawTheme: unknown)
	local preset = Validation.IsColorPreset(rawPreset)
	local theme = Validation.IsThemeId(rawTheme)
	if preset and theme then
		EconomyService.SetCustomization(player, preset, theme)
	end
end)

bind(
	Remotes.C2S.UpdateSettings,
	function(player: Player, rawMusic: unknown, rawSfx: unknown, rawLang: unknown)
		local music = Validation.IsVolume(rawMusic)
		local sfx = Validation.IsVolume(rawSfx)
		local lang = Validation.IsLang(rawLang)
		if music and sfx and lang then
			EconomyService.UpdateSettings(player, music, sfx, lang)
		end
	end
)

bind(Remotes.C2S.StartConcert, function(player: Player, rawProgram: unknown)
	local program = Validation.IsConcertProgram(rawProgram) or "Cash"
	ConcertService.StartConcert(player, program)
end)

bind(Remotes.C2S.ConcertHit, function(player: Player, rawConcertId: unknown)
	local id = Validation.IsPositiveInt(rawConcertId)
	if id then
		ConcertService.Hit(player, id)
	end
end)
bind(Remotes.C2S.ClaimConcertGuest, function(player: Player, rawConcertId: unknown)
	local id = Validation.IsPositiveInt(rawConcertId)
	if id then
		ConcertService.ClaimGuest(player, id)
	end
end)
bind(Remotes.C2S.ClaimCodexReward, function(player: Player, rawFanId: unknown)
	local fanId = Validation.IsFanCodexId(rawFanId)
	if fanId then
		FanCodexService.ClaimReward(player, fanId)
	end
end)

local function onCharacterAdded(player: Player, character: Model)
	PlotService.TeleportToPlot(player, character)
end

local function grantStudioTestResources(player: Player)
	if not RunService:IsStudio() then
		return
	end
	local session = DataService.GetSession(player)
	if not session then
		return
	end
	local p = session.Profile
	p.Cash += 50000000
	p.TotalEarned += 50000000
	p.RegisterCash += 100000
	LevelService.AddXp(player, p, 100000)
	PlotService.ApplyProfileVisuals(player, p)
	EconomyService.PushState(player, true)
	print("[StudioTest] Granted +$50M, +$100K register, Lv.10 to", player.Name)
end

if RunService:IsStudio() then
	local cmd = Instance.new("TextChatCommand")
	cmd.Name = "StudioRichCommand"
	cmd.PrimaryAlias = "/rich"
	cmd.SecondaryAlias = "/testrich"
	cmd.Parent = TextChatService
	cmd.Triggered:Connect(function(textSource: TextSource)
		local player = Players:GetPlayerByUserId(textSource.UserId)
		if player then
			grantStudioTestResources(player)
		end
	end)
end

local function onPlayerAdded(player: Player)
	if RunService:IsStudio() then
		player.Chatted:Connect(function(msg: string)
			local norm = string.gsub(string.lower(msg), "%s+", "")
			if norm == "/rich" or norm == "/testrich" then
				grantStudioTestResources(player)
			end
		end)
	end

	local cooldown = DataService.GetLastLogoutCooldownRemaining(player.UserId)
	if cooldown > 0 then
		task.wait(cooldown)
	end
	if not player:IsDescendantOf(Players) then
		return
	end

	local session = DataService.LoadPlayer(player)
	if not session then
		warn("[Server] Could not load profile for", player.UserId)
		return
	end

	PlotService.AssignPlot(player)
	MonetizationService.CheckPlayerPasses(player)
	CelebService.ResolveOfflineStudio(player)
	EconomyService.ApplyOfflineIncomeOnJoin(player)
	LevelService.SyncLeaderstats(player, session.Profile)
	PlotService.ApplyProfileVisuals(player, session.Profile)
	EconomyService.PushState(player, true)

	player.CharacterAdded:Connect(function(char: Model)
		onCharacterAdded(player, char)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	-- Сохраняем и отпускаем плот сразу до yield
	ConcertService.ClearPlayer(player)
	DataService.SavePlayer(player, true)
	PlotService.ReleasePlot(player)
	EconomyService.ClearPlayer(player)
	RateLimiter.ClearPlayer(player)
end)

print("[CelebaTycoon] P0 server core started (mock=" .. tostring(DataService.IsMockMode()) .. ")")
