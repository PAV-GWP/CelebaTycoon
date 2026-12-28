--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local UpgradeConfig = require(Shared.Config.UpgradeConfig)
local EconomyMath = require(Shared.Math.EconomyMath)

local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local LevelService = require(script.Parent.LevelService)

local CelebService = {}
local isInConcertFn: ((player: Player) -> boolean)? = nil

function CelebService.SetConcertGuard(fn: (player: Player) -> boolean)
	isInConcertFn = fn
end

local function requirementsMet(
	profile: DataService.PlayerProfile,
	def: CelebConfig.CelebDef
): boolean
	if profile.ManagerLevel < def.Requirements.ManagerLevel then
		return false
	end
	for _, upgradeId in UpgradeConfig.Order do
		local req = (def.Requirements :: any)[upgradeId]
		if req and profile.Upgrades[upgradeId] < req then
			return false
		end
	end
	return true
end

local function fullStudioDuration(
	profile: DataService.PlayerProfile,
	def: CelebConfig.CelebDef
): number
	local lvl = LevelService.GetLevelDef(profile)
	local role = CelebConfig.RoleBonuses[def.Role]
	return EconomyMath.studioDurationSec(
		def.StudioDurationSec,
		role.StudioDurationMult,
		lvl.StudioSpeedBonus
	)
end

-- В оффлайне активный трек доходит до конца, но следующий автоматически не стартует.
function CelebService.ResolveOfflineStudio(player: Player)
	local session = DataService.GetSession(player)
	if not session then
		return
	end
	local profile = session.Profile
	local now = os.time()
	local changed = false

	for celebId, data in profile.OwnedCelebs do
		if data.State == "Studio" and data.StudioFinishTime and now >= data.StudioFinishTime then
			local def = CelebConfig.ById[celebId]
			if def and data.TracksReleased < CelebConfig.MaxTracksPerCeleb then
				data.TracksReleased += 1
				data.StudioFinishTime = nil
				data.StudioRemainingSec = nil
				data.State = "Ads"
				LevelService.AddXp(
					player,
					profile,
					EconomyConfig.XpPerTrackBase + EconomyConfig.XpPerTrackTier * def.Tier
				)
				EconomyService.Notify(player, "NOTIFY_TRACK_READY", { celebId = celebId })
				changed = true
			end
		end
	end

	if changed then
		EconomyService.PushState(player, true)
	end
end

function CelebService.SignCeleb(player: Player, celebId: string): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	local def = CelebConfig.ById[celebId]
	if not def or profile.OwnedCelebs[celebId] then
		return false
	end
	if not requirementsMet(profile, def) then
		return false
	end
	if profile.Cash < def.ContractPrice then
		return false
	end

	profile.Cash -= def.ContractPrice
	local shouldPutOnStage = profile.ActiveStageCeleb == nil
	profile.OwnedCelebs[celebId] = {
		State = if shouldPutOnStage then "OnStage" else "Ads",
		TracksReleased = 0,
		StudioFinishTime = nil,
		StudioRemainingSec = nil,
		Listeners = 0,
	}
	if shouldPutOnStage then
		profile.ActiveStageCeleb = celebId
	end
	if celebId == "twelve_twelve" and profile.OnboardingStep < 3 then
		profile.OnboardingStep = 3
		Analytics.LogOnboardingStep(player, "SignedFirstCeleb")
	elseif celebId == "gloom_lord" then
		Analytics.LogOnboardingStep(player, "SignedSecondCeleb")
	end

	local leveled = LevelService.AddXp(player, profile, EconomyConfig.XpPerCelebTier * def.Tier)
	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	local PlotService = require(script.Parent.PlotService)
	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.PushState(player, true)
	return true
end

function CelebService.SetCelebState(
	player: Player,
	celebId: string,
	newState: DataService.CelebState
): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	local data = profile.OwnedCelebs[celebId]
	local def = CelebConfig.ById[celebId]
	if not data or not def then
		return false
	end
	if data.State == newState then
		return false
	end
	-- Нельзя менять выступающего на сцене во время активного концерта
	if
		isInConcertFn
		and isInConcertFn(player)
		and (profile.ActiveStageCeleb == celebId or newState == "OnStage")
	then
		return false
	end
	if newState == "Studio" and data.TracksReleased >= CelebConfig.MaxTracksPerCeleb then
		return false
	end

	local now = os.time()

	-- Если уводим из Studio — ставим запись на паузу с сохранением остатка секунд
	if data.State == "Studio" then
		if data.StudioFinishTime then
			data.StudioRemainingSec = math.max(1, data.StudioFinishTime - now)
		end
		data.StudioFinishTime = nil
	end

	if newState == "OnStage" then
		if profile.ActiveStageCeleb and profile.ActiveStageCeleb ~= celebId then
			local prev = profile.OwnedCelebs[profile.ActiveStageCeleb]
			if prev then
				prev.State = "Ads"
			end
		end
		profile.ActiveStageCeleb = celebId
	elseif profile.ActiveStageCeleb == celebId then
		profile.ActiveStageCeleb = nil
	end

	if newState == "Studio" then
		local dur = data.StudioRemainingSec or fullStudioDuration(profile, def)
		data.StudioRemainingSec = nil
		data.StudioFinishTime = now + dur
		if profile.OnboardingStep == 4 then
			profile.OnboardingStep = 5
		end
	end

	data.State = newState
	local PlotService = require(script.Parent.PlotService)
	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.PushState(player, true)
	return true
end

function CelebService.StartStudioLoop()
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.time()
			for _, player in Players:GetPlayers() do
				local session = DataService.GetSession(player)
				if session then
					local profile = session.Profile
					local changed = false
					for celebId, data in profile.OwnedCelebs do
						if
							data.State == "Studio"
							and data.StudioFinishTime
							and now >= data.StudioFinishTime
						then
							local def = CelebConfig.ById[celebId]
							if def then
								data.TracksReleased =
									math.min(CelebConfig.MaxTracksPerCeleb, data.TracksReleased + 1)
								data.StudioFinishTime = nil
								data.StudioRemainingSec = nil
								if data.TracksReleased >= CelebConfig.MaxTracksPerCeleb then
									data.State = "Ads"
								else
									data.StudioFinishTime = now + fullStudioDuration(profile, def)
								end
								local leveled = LevelService.AddXp(
									player,
									profile,
									EconomyConfig.XpPerTrackBase
										+ EconomyConfig.XpPerTrackTier * def.Tier
								)
								EconomyService.Notify(
									player,
									"NOTIFY_TRACK_READY",
									{ celebId = celebId }
								)
								if leveled then
									EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
								end
								changed = true
							end
						end
					end
					if changed then
						EconomyService.PushState(player, true)
					end
				end
			end
		end
	end)
end

return CelebService
