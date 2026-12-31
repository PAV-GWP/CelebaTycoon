--!strict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage.Shared
local CelebConfig=require(Shared.Config.CelebConfig)
local Streaming=require(script.Services.Streaming)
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
	if DataService.CanMutate(player) then
		EconomyService.CollectRegister(player, false)
	end
end, EconomyService.BuyFanCapacity)

require(script.Systems.StageFactory).Init()
require(script.Systems.StudioFactory).Init()
require(script.Systems.EquipmentFactory).Init()
require(script.Systems.CarFactory).Init()
-- Apply the brand only to explicitly tagged, authored captions.
for _,container in {workspace:WaitForChild("CelebaCityDecor"),ReplicatedStorage:WaitForChild("CustomAssets")} do
 for _,v in container:GetDescendants() do
  if v:IsA("TextLabel") then
   local key=v:GetAttribute("MusicBrandKey")
   local name=if key then (Brand::any)[key] else nil
   if name then v.Text=if v:GetAttribute("MusicStars") then "★  "..name.."  ★" else name end
  end
 end
end
WorldService.Init()
PlotService.Init()
MonetizationService.Init()
require(script.Services.FortuneWheelService).Init()
require(script.Services.MobilityService).Init()
require(script.Services.AutomationService).Init()
require(script.Services.PlazaHub).Init()
require(script.Services.ObbyService).Init()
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

local career = require(script.Services.Career)
career.start(c2s.Career)
bind(Remotes.C2S.Career, career.request)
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

bind(Remotes.C2S.MusicAction, function(player: Player, op: unknown, id: unknown, slot: unknown, expected: unknown)
 local index = Validation.IsPositiveInt(slot)
	if
		index
		and index <= (if op=="Upgrade" then #Streaming.Prices else CelebConfig.MaxTracksPerCeleb)
		and type(id) == "string"
		and #id <= 32
		and (op == "Upgrade" or op == "Drop" or op == "Promote" or (op=="DropAll" and id=="all" and index==1))
	then
		if op=="Promote" then
            local step=Validation.IsPositiveInt(expected)
            local session=DataService.GetSession(player)
            local artist=session and session.Profile.Music.Artists[id]
            local track=artist and artist.Tracks[index]
            if not step or not track or step~=track.Promo+1 then return end
        end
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
	function(player: Player, rawMusic: unknown, rawSfx: unknown, rawLang: unknown, muted: unknown)
		local music = Validation.IsVolume(rawMusic)
		local sfx = Validation.IsVolume(rawSfx)
		local lang = Validation.IsLang(rawLang)
		if music and sfx and lang then
			EconomyService.UpdateSettings(
				player,
				music,
				sfx,
				lang,
				if typeof(muted) == "boolean" then muted else nil
			)
		end
	end
)

bind(Remotes.C2S.StartConcert, function(player: Player, rawProgram: unknown)
	local program = Validation.IsConcertProgram(rawProgram) or "Cash"
	ConcertService.StartConcert(player, program)
end)

bind(Remotes.C2S.ConcertHit, function(player: Player, rawConcertId: unknown, rawLane: unknown, rawNote: unknown)
	local id = Validation.IsPositiveInt(rawConcertId)
	local lane, note = Validation.IsPositiveInt(rawLane), Validation.IsPositiveInt(rawNote)
	if id and lane and note then
		ConcertService.Hit(player, id, lane, note)
	end
end)
bind(Remotes.C2S.ClaimConcertGuest, function(player: Player, rawConcertId: unknown)
	local id = Validation.IsPositiveInt(rawConcertId)
	if id then
		ConcertService.ClaimGuest(player, id)
	end
end)
bind(Remotes.C2S.ClaimCodexReward, function(player: Player, rawFanId: unknown)
	if rawFanId=="All" then FanCodexService.ClaimAll(player); return end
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
	if not session or not session.UseMock or player:GetAttribute("StudioTestResourcesGranted") then
		return
	end
	player:SetAttribute("StudioTestResourcesGranted", true)
	local p = session.Profile
	p.Cash += 3000000000000
	p.RegisterCash += 100000
	LevelService.AddXp(player, p, LevelConfig.List[LevelConfig.MaxLevel].XpRequired)
	print("[StudioTest] Granted $3T and full manager XP to", player.Name)
end

local function pushStudioTestResources(player: Player)
	grantStudioTestResources(player)
	local session = DataService.GetSession(player)
	if session and session.UseMock then
		EconomyService.PushState(player, true)
	end
end

-- Local preview only. Never write preview progression to a real player's data.
local function previewArena(player:Player)
 if not RunService:IsStudio() or not DataService.IsMockMode() then return end
 local session=DataService.GetSession(player)
 if not session or not session.UseMock or player:GetAttribute("PreviewArenaGranted") then return end
 local plot=PlotService.GetPlot(player)
 if not plot or plot.Model:GetAttribute("IsConcertActive") then return end
 player:SetAttribute("PreviewArenaGranted",true)
 local p=session.Profile
 grantStudioTestResources(player)
 local upgrades=require(Shared.Config.UpgradeConfig)
 for _,key in upgrades.Order do p.Upgrades[key]=upgrades.ById[key].MaxLevel end
 for _,id in require(Shared.Config.EconomyConfig).TrashIds do p.TrashCleared[id]=true end
 local artists=require(Shared.Config.CelebConfig)
 p.Career.Seen=true;p.OnboardingStep=5
 local head=artists.Order[#artists.Order]
 for _,id in artists.Order do
   local artist=p.OwnedCelebs[id] or {State="Ads",TracksReleased=0,Listeners=0}
   if artist.State=="OnStage" then artist.State="Ads" end
   artist.Listeners=math.max(artist.Listeners or 0,200000)
   if id==head then
    artist.State="OnStage";artist.StudioSlot=nil;artist.StudioFinishTime=nil;artist.StudioRemainingSec=nil
    p.Career.Campaigns[id]=nil
   end
   p.OwnedCelebs[id]=artist
 end
 p.ActiveStageCeleb=head
 local streaming=require(script.Services.Streaming)
 p.Music=streaming.restore(p.Music,p.OwnedCelebs,os.time())
 p.Music.Cooldown=0
 streaming.restoreSeats(p,os.time())
 PlotService.ApplyProfileVisuals(player,p)
 EconomyService.PushState(player,true)
end
local lastShopCheck:{[Player]:number}=setmetatable({}, {__mode="k"})
local function testShop(player:Player)
 if not RunService:IsStudio() then return end
 local now=os.clock()
 if now-(lastShopCheck[player] or -math.huge)<0.5 then return end
 lastShopCheck[player]=now
 local ran,passed,details=pcall(MonetizationService.SelfCheck)
 if ran and passed then
  print("[Studio /testshop] PASS | "..details)
 else
  warn("[Studio /testshop] FAIL | "..tostring(if ran then details else passed))
 end
end
if RunService:IsStudio() then
 local shopCommand=Instance.new("TextChatCommand")
 shopCommand.Name="StudioShopCheck"
 shopCommand.PrimaryAlias="/testshop"
 shopCommand.Triggered:Connect(function(source:TextSource)
  local player=Players:GetPlayerByUserId(source.UserId)
  if player then testShop(player) end
 end)
 shopCommand.Parent=TextChatService
 local localCheck=Instance.new("RemoteEvent")
 localCheck.Name="StudioShopSelfCheck"
 localCheck.OnServerEvent:Connect(testShop)
 localCheck.Parent=ReplicatedStorage
 local introCommand=Instance.new("TextChatCommand")
 introCommand.Name="StudioIntroReplay";introCommand.PrimaryAlias="/intro";introCommand.Parent=TextChatService
 introCommand.Triggered:Connect(function(source)
 local pl=source and Players:GetPlayerByUserId(source.UserId)
 if pl then pl:SetAttribute("ReplayArrival",(pl:GetAttribute("ReplayArrival") or 0)+1) end
 end)
 local previewKey=Instance.new("RemoteEvent")
 previewKey.Name="StudioLocalArena"
 previewKey.OnServerEvent:Connect(function(player)
  if player:GetAttribute("StudioTestResourcesGranted")==true and not player:GetAttribute("PreviewArenaGranted") then
   previewArena(player)
  end
 end)
 previewKey.Parent=ReplicatedStorage
 local preview=Instance.new("TextChatCommand")
 preview.Name="StudioArenaPreview";preview.PrimaryAlias="/arena15";preview.Parent=TextChatService
 preview.Triggered:Connect(function(src)
  local pl=Players:GetPlayerByUserId(src.UserId)
  if pl then previewArena(pl) end
 end)
 local cmd = Instance.new("TextChatCommand")
	cmd.Name = "StudioRichCommand"
	cmd.PrimaryAlias = "/rich"
	cmd.SecondaryAlias = "/testrich"
	cmd.Parent = TextChatService
	cmd.Triggered:Connect(function(textSource: TextSource)
		local player = Players:GetPlayerByUserId(textSource.UserId)
		if player then
			pushStudioTestResources(player)
		end
	end)
end

-- PlayerAdded and the bootstrap snapshot can contain the same instance.
local joining: { [Player]: { RBXScriptConnection } } = {}
local function onPlayerAdded(player: Player)
	if joining[player] or not player:IsDescendantOf(Players) then
		return
	end
	local links: { RBXScriptConnection } = {}
	joining[player] = links
	links[1] = player.CharacterAdded:Connect(function(char: Model)
		onCharacterAdded(player, char)
	end)
	PlotService.AssignPlot(player)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
	if RunService:IsStudio() then
		links[2] = player.Chatted:Connect(function(msg: string)
			local norm = string.gsub(string.lower(msg), "%s+", "")
			if norm=="/testshop" then testShop(player) return end
			if norm=="/intro" then player:SetAttribute("ReplayArrival",(player:GetAttribute("ReplayArrival") or 0)+1) elseif norm=="/arena15" then previewArena(player) elseif norm == "/rich" or norm == "/testrich" then
				pushStudioTestResources(player)
			end
		end)
	end

	local cooldown = DataService.GetLastLogoutCooldownRemaining(player.UserId)
	if cooldown > 0 then
		task.wait(cooldown)
	end
	if joining[player] ~= links or not player:IsDescendantOf(Players) then
		return
	end
	local session = DataService.LoadPlayer(player)
	if not session then
		PlotService.ReleasePlot(player)
		warn("[Server] Could not load profile for", player.UserId)
		return
	end

	if joining[player] ~= links or not player:IsDescendantOf(Players) then
		DataService.SavePlayer(player, true)
		return
	end
	MonetizationService.CheckPlayerPasses(player)
	if joining[player] ~= links then
		return
	end
	CelebService.ResolveOfflineStudio(player)
	EconomyService.ApplyOfflineIncomeOnJoin(player)
	if RunService:IsStudio() and script:GetAttribute("StudioAutoTestResources") == true then
		grantStudioTestResources(player)
	end
	LevelService.SyncLeaderstats(player, session.Profile)
	PlotService.ApplyProfileVisuals(player, session.Profile)
	EconomyService.PushState(player, true)
end

Players.PlayerRemoving:Connect(function(player: Player)
	local links = joining[player]
	joining[player] = nil
	if links then
		for _, c in links do
			c:Disconnect()
		end
	end
	ConcertService.ClearPlayer(player)
	PlotService.ReleasePlot(player)
	DataService.SavePlayer(player, true)
	EconomyService.ClearPlayer(player)
	RateLimiter.ClearPlayer(player)
end)

-- Resolve ProfileStore before parallel joins can observe a half-initialized store.
DataService.IsMockMode()
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

print("[CelebaTycoon] P0 server core started (mock=" .. tostring(DataService.IsMockMode()) .. ")")
