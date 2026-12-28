--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local UpgradeConfig = require(Shared.Config.UpgradeConfig)
local EconomyMath = require(Shared.Math.EconomyMath)

local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local LevelService = require(script.Parent.LevelService)
local PlotService = require(script.Parent.PlotService)
local QuestService = require(script.Parent.QuestService)

local EconomyService = {}
local prBoostReadyAt: { [Player]: number } = {}
local concertCooldownProvider: ((player: Player) -> number)? = nil
local serverHypeEndsAt = 0
local stateSyncRemote: RemoteEvent? = nil
local notifyRemote: RemoteEvent? = nil

function EconomyService.BindRemotes(stateSync: RemoteEvent, notify: RemoteEvent)
	stateSyncRemote = stateSync
	notifyRemote = notify
end

function EconomyService.SetConcertCooldownProvider(provider: (player: Player) -> number)
	concertCooldownProvider = provider
end

function EconomyService.GetExternalMult(): number
	return EconomyMath.externalMult(
		false,
		os.time() < serverHypeEndsAt,
		EconomyConfig.ExternalMultCap
	)
end

function EconomyService.GetUpgradeBonus(
	profile: DataService.PlayerProfile,
	upgradeId: UpgradeConfig.UpgradeId
): number
	local def = UpgradeConfig.ById[upgradeId]
	local lvl = profile.Upgrades[upgradeId]
	if lvl <= 0 then
		return if upgradeId == "LightsFX" then UpgradeConfig.DefaultTapBonusPerCue else 0
	end
	return def.BonusByLevel[math.min(lvl, def.MaxLevel)] or 0
end

function EconomyService.GetNextGoalCost(profile: DataService.PlayerProfile): number
	for _, celeb in CelebConfig.List do
		if not profile.OwnedCelebs[celeb.Id] then
			return celeb.ContractPrice
		end
	end
	-- После открытия всех артистов ориентир — следующий доступный апгрейд или база.
	for _, upgradeId in UpgradeConfig.Order do
		local def = UpgradeConfig.ById[upgradeId]
		local current = profile.Upgrades[upgradeId]
		if current < def.MaxLevel then
			return def.Prices[current + 1]
		end
	end
	return 100000
end

function EconomyService.ComputeTotalPassivePerSec(profile: DataService.PlayerProfile): number
	local lvlDef = LevelService.GetLevelDef(profile)
	local micBonus = EconomyService.GetUpgradeBonus(profile, "MicSound")
	local carBonus = EconomyService.GetUpgradeBonus(profile, "Cars")
	local external =
		EconomyMath.externalMult(false, os.time() < serverHypeEndsAt, EconomyConfig.ExternalMultCap)

	local total = 0
	for celebId, data in profile.OwnedCelebs do
		local def = CelebConfig.ById[celebId]
		if def then
			local role = CelebConfig.RoleBonuses[def.Role]
			total += EconomyMath.passivePerSec({
				BasePassivePerSec = def.BasePassivePerSec,
				State = data.State,
				StudioPassiveFactor = CelebConfig.StudioPassiveFactor,
				RoleAdsPassiveMult = role.AdsPassiveMult,
				MicBonus = micBonus,
				CarBonus = carBonus,
				StudioTrackBonus = data.TracksReleased * CelebConfig.StudioTrackBonusPerTrack,
				LevelPassiveBonus = lvlDef.PassiveBonus,
				LevelGlobalBonus = lvlDef.GlobalBonus,
				ListenerBonus = EconomyMath.listenerBonus(
					data.Listeners,
					CelebConfig.ListenersLogScale,
					CelebConfig.ListenersHalfPoint,
					CelebConfig.ListenersCapBonus
				),
				VipBonus = 0,
				ExternalMult = external,
			})
		end
	end
	return total
end

function EconomyService.BuildClientSnapshot(session: DataService.SessionRecord)
	local profile = session.Profile
	local nextGoal = EconomyService.GetNextGoalCost(profile)
	return {
		Version = session.SyncVersion,
		Cash = math.floor(profile.Cash),
		TotalEarned = math.floor(profile.TotalEarned),
		RegisterCash = math.floor(profile.RegisterCash),
		PassivePerSec = math.floor(EconomyService.ComputeTotalPassivePerSec(profile) * 10) / 10,
		XP = profile.XP,
		ManagerLevel = profile.ManagerLevel,
		ClaimedLevels = profile.ClaimedLevels,
		OnboardingStep = profile.OnboardingStep,
		TrashCleared = profile.TrashCleared,
		Upgrades = profile.Upgrades,
		OwnedCelebs = profile.OwnedCelebs,
		ActiveStageCeleb = profile.ActiveStageCeleb,
		Customization = profile.Customization,
		Settings = profile.Settings,
		PendingOfflineCash = profile.PendingOfflineCash,
		NextGoalCost = nextGoal,
		PrBoostCost = EconomyMath.prBoostCost(
			nextGoal,
			EconomyConfig.PrBoostGoalFraction,
			EconomyConfig.PrBoostMinCost
		),
		PrBoostReadyAt = prBoostReadyAt[session.Player] or 0,
		ConcertCooldownEndsAt = if concertCooldownProvider
			then concertCooldownProvider(session.Player)
			else 0,
		ServerHypeEndsAt = serverHypeEndsAt,
		Quest = QuestService.Compute(session.Player, profile),
		UnlockedFans = profile.UnlockedFans,
		ClaimedCodexRewards = profile.ClaimedCodexRewards,
	}
end

function EconomyService.PushState(player: Player, force: boolean?)
	local session = DataService.GetSession(player)
	local remote = stateSyncRemote
	if not session or not remote then
		return
	end
	local now = os.clock()
	if not force and (now - session.LastSyncAt) < EconomyConfig.SyncMinIntervalSec then
		return
	end
	session.SyncVersion += 1
	session.LastSyncAt = now
	remote:FireClient(player, EconomyService.BuildClientSnapshot(session))
end

function EconomyService.Notify(player: Player, key: string, params: { [string]: any }?)
	local remote = notifyRemote
	if remote then
		remote:FireClient(player, key, params)
	end
end

function EconomyService.ApplyOfflineIncomeOnJoin(player: Player)
	local session = DataService.GetSession(player)
	if not session then
		return
	end
	local profile = session.Profile
	if profile.LastLogoutTime <= 0 then
		return
	end
	local elapsed = os.time() - profile.LastLogoutTime
	if elapsed <= 0 then
		return
	end

	local lvlDef = LevelService.GetLevelDef(profile)
	local passive = EconomyService.ComputeTotalPassivePerSec(profile)
	local nextGoal = EconomyService.GetNextGoalCost(profile)
	local gained = EconomyMath.offlineCashDynamic(
		elapsed,
		passive,
		lvlDef.OfflineCapHours,
		EconomyConfig.OfflineEfficiency,
		nextGoal,
		EconomyConfig.OfflineGoalCapFraction,
		EconomyConfig.OfflineMinCapCash
	)
	if gained > 0 then
		local cap = math.max(
			EconomyConfig.OfflineMinCapCash,
			math.floor(nextGoal * EconomyConfig.OfflineGoalCapFraction)
		)
		profile.PendingOfflineCash = math.min(cap, profile.PendingOfflineCash + gained)
		if profile.PendingOfflineCash >= EconomyConfig.OfflineMinNotifyCash then
			EconomyService.Notify(
				player,
				"NOTIFY_OFFLINE_CASH",
				{ amount = profile.PendingOfflineCash }
			)
		end
	end
end

function EconomyService.ClearTrash(player: Player, trashId: string): boolean
	local session = DataService.GetSession(player)
	local plot = PlotService.GetPlot(player)
	if not session or not plot then
		return false
	end
	local profile = session.Profile
	if profile.TrashCleared[trashId] then
		return false
	end

	-- Проверяем дистанцию на сервере
	local tp = plot.TrashParts[trashId]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if tp and root and root:IsA("BasePart") then
		if (root.Position - tp.Position).Magnitude > EconomyConfig.TrashDistanceStuds then
			return false
		end
	end

	profile.TrashCleared[trashId] = true
	profile.Cash += EconomyConfig.TrashRewardCash
	profile.TotalEarned += EconomyConfig.TrashRewardCash
	local leveled = LevelService.AddXp(player, profile, EconomyConfig.TrashRewardXp)

	local clearedCount = 0
	for _, id in EconomyConfig.TrashIds do
		if profile.TrashCleared[id] then
			clearedCount += 1
		end
	end
	if clearedCount >= #EconomyConfig.TrashIds and profile.OnboardingStep < 2 then
		profile.OnboardingStep = 2
		Analytics.LogOnboardingStep(player, "TrashCleared")
	end

	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.Notify(
		player,
		"NOTIFY_TRASH_CLEARED",
		{ cash = EconomyConfig.TrashRewardCash, item = trashId }
	)
	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.CollectRegister(player: Player, requireDistance: boolean): boolean
	local session = DataService.GetSession(player)
	local plot = PlotService.GetPlot(player)
	if not session or not plot then
		return false
	end
	local profile = session.Profile
	local whole = math.floor(profile.RegisterCash)
	if whole < 1 then
		return false
	end

	if requireDistance and plot.CollectPad then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return false
		end
		if
			(root.Position - plot.CollectPad.Position).Magnitude
			> EconomyConfig.CollectDistanceStuds
		then
			return false
		end
	end

	local firstShow = player:GetAttribute("FirstShowAtBooth") == true
	if firstShow then
		player:SetAttribute("FirstShowAtBooth", nil)
	end
	profile.RegisterCash -= whole
	profile.Cash += whole
	profile.TotalEarned += whole
	LevelService.SyncLeaderstats(player, profile)
	PlotService.EmitCashBurst(player)
	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.Notify(player, "NOTIFY_CASH_COLLECTED", {
		amount = whole,
		firstShow = firstShow,
		waitSec = if concertCooldownProvider
			then math.max(0, concertCooldownProvider(player) - os.time())
			else 0,
	})
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.BuyUpgrade(player: Player, upgradeId: UpgradeConfig.UpgradeId): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	local def = UpgradeConfig.ById[upgradeId]
	local current = profile.Upgrades[upgradeId]
	if current >= def.MaxLevel then
		return false
	end
	local price = def.Prices[current + 1]
	if not price or not EconomyMath.isFinite(price) or price < 0 then
		return false
	end
	if profile.Cash < price then
		return false
	end

	-- Атомарно без yield
	profile.Cash -= price
	local nextLvl = current + 1
	profile.Upgrades[upgradeId] = nextLvl

	if upgradeId == "Stage" and nextLvl >= 2 and profile.OnboardingStep == 4 then
		profile.OnboardingStep = 5
	end
	if upgradeId == "MicSound" and nextLvl >= 1 and profile.OnboardingStep < 2 then
		profile.OnboardingStep = 2
		Analytics.LogOnboardingStep(player, "FirstMic")
	end

	local xpGain = if price == 0 then 0 else EconomyConfig.XpPerUpgradeLevel * nextLvl
	local leveled = LevelService.AddXp(player, profile, xpGain)
	PlotService.ApplyProfileVisuals(player, profile)
	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.BuyPrBoost(player: Player): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local now = os.clock()
	if now < (prBoostReadyAt[player] or 0) then
		return false
	end

	local profile = session.Profile
	local activeId = profile.ActiveStageCeleb
	if not activeId or not profile.OwnedCelebs[activeId] then
		return false
	end
	local cost = EconomyMath.prBoostCost(
		EconomyService.GetNextGoalCost(profile),
		EconomyConfig.PrBoostGoalFraction,
		EconomyConfig.PrBoostMinCost
	)
	if profile.Cash < cost then
		return false
	end

	profile.Cash -= cost
	prBoostReadyAt[player] = now + EconomyConfig.PrBoostCooldownSec
	profile.OwnedCelebs[activeId].Listeners += EconomyConfig.PrBoostListenersReward
	local leveled = LevelService.AddXp(player, profile, EconomyConfig.PrBoostXpReward)
	EconomyService.Notify(player, "NOTIFY_PR_BOOST")
	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.ClaimOfflineCash(player: Player): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	local amount = math.floor(profile.PendingOfflineCash)
	if amount <= 0 then
		return false
	end
	profile.PendingOfflineCash = 0
	profile.Cash += amount
	profile.TotalEarned += amount
	LevelService.SyncLeaderstats(player, profile)
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.SetCustomization(
	player: Player,
	colorPreset: string,
	themeId: string
): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	local colorDef = CustomizationConfig.ColorPresets[colorPreset]
	local themeDef = CustomizationConfig.Themes[themeId]
	if not colorDef or not themeDef then
		return false
	end
	if colorDef.RequiresVip then
		-- В P0 VIP не подключён
		return false
	end
	if profile.ManagerLevel < themeDef.RequiredLevel then
		return false
	end
	profile.Customization.ColorPreset = colorPreset
	profile.Customization.ThemeId = themeId
	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.UpdateSettings(
	player: Player,
	musicVol: number,
	sfxVol: number,
	lang: "RU" | "EN"
): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	profile.Settings.MusicVolume = musicVol
	profile.Settings.SfxVolume = sfxVol
	profile.Settings.Language = lang
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.ActivateServerHype(durationSec: number)
	local now = os.time()
	serverHypeEndsAt = math.max(serverHypeEndsAt, now) + math.max(60, durationSec)
	for _, player in Players:GetPlayers() do
		EconomyService.PushState(player, true)
	end
end

function EconomyService.ClearPlayer(player: Player)
	prBoostReadyAt[player] = nil
end

function EconomyService.StartPassiveLoop()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local session = DataService.GetSession(player)
				if session then
					local profile = session.Profile
					local passive = EconomyService.ComputeTotalPassivePerSec(profile)
					if passive > 0 then
						-- Храним точное дробное значение в кассе; округляем только для показа.
						profile.RegisterCash += passive
					end
					-- Надёжный сбор кассы по дистанции (не зависит только от Touched)
					local plot = PlotService.GetPlot(player)
					if plot and plot.CollectPad then
						local char = player.Character
						local root = char and char:FindFirstChild("HumanoidRootPart")
						if
							root
							and root:IsA("BasePart")
							and (root.Position - plot.CollectPad.Position).Magnitude <= 8
							and profile.RegisterCash >= 1
						then
							EconomyService.CollectRegister(player, false)
						end
						if plot.RegisterLabel then
							plot.RegisterLabel.Text = "$"
								.. EconomyMath.formatNumber(math.floor(profile.RegisterCash))
						end
					end
					EconomyService.PushState(player, false)
				end
			end
		end
	end)
end

return EconomyService
