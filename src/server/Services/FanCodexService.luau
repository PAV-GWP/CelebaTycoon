--!strict

-- Сервис Кодекса фанатов (FanCodexService):
--   • Ролл фанатов по редкости (60/25/12/3%) с учётом MinVenueLevel и любимого артиста на сцене
--   • Автоматическое открытие нового типа фаната + сохранение в профиле
--   • Начисление наград за открытие (идемпотентно через ClaimedCodexRewards)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local FanCodexConfig = require(Shared.Config.FanCodexConfig)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local LevelService = require(script.Parent.LevelService)

local FanCodexService = {}
local rng = Random.new()

local function pickRarity(): FanCodexConfig.FanRarity
	local r = rng:NextInteger(1, 100)
	if r <= 60 then
		return "Common"
	elseif r <= 85 then
		return "Rare"
	elseif r <= 97 then
		return "Epic"
	end
	return "Legendary"
end

local function pickFanForContext(
	stageLevel: number,
	activeCelebId: string?
): FanCodexConfig.FanCodexDef?
	local assetKey: string? = nil
	if activeCelebId and CelebConfig.ById[activeCelebId] then
		assetKey = CelebConfig.ById[activeCelebId].CustomAssetName
	end

	local targetRarity = pickRarity()
	local exactPool: { FanCodexConfig.FanCodexDef } = {}
	local rarityPool: { FanCodexConfig.FanCodexDef } = {}
	local fallbackPool: { FanCodexConfig.FanCodexDef } = {}

	for _, def in FanCodexConfig.List do
		if stageLevel >= def.MinVenueLevel then
			table.insert(fallbackPool, def)
			if def.Rarity == targetRarity then
				table.insert(rarityPool, def)
				local fav: string = def.FavoriteArtistId
				if fav == "Any" or fav == assetKey then
					table.insert(exactPool, def)
				end
			end
		end
	end

	local chosenPool = if #exactPool > 0
		then exactPool
		elseif #rarityPool > 0 then rarityPool
		else fallbackPool
	if #chosenPool == 0 then
		return nil
	end
	return chosenPool[rng:NextInteger(1, #chosenPool)]
end

function FanCodexService.RollArrivals(player: Player, count: number)
	local session = DataService.GetSession(player)
	if not session then
		return
	end
	local profile = session.Profile
	local stageLevel = profile.Upgrades.Stage or 1
	local unlockedAny = false

	for _ = 1, count do
		local def = pickFanForContext(stageLevel, profile.ActiveStageCeleb)
		if def and not profile.UnlockedFans[def.Id] then
			profile.UnlockedFans[def.Id] = true
			unlockedAny = true
			EconomyService.Notify(player, "NOTIFY_CODEX_UNLOCKED", {
				fanId = def.Id,
				nameRu = def.NameRu,
				nameEn = def.NameEn,
				rarity = def.Rarity,
				rarityRu = FanCodexConfig.RarityLabelsRu[def.Rarity],
				rarityEn = FanCodexConfig.RarityLabelsEn[def.Rarity],
				reward = def.RewardCash,
			})
		end
	end

	if unlockedAny then
		EconomyService.PushState(player, true)
	end
end

function FanCodexService.ClaimReward(player: Player, fanId: string): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local def = FanCodexConfig.ById[fanId]
	if not def then
		return false
	end
	local profile = session.Profile
	if not profile.UnlockedFans[fanId] or profile.ClaimedCodexRewards[fanId] then
		return false
	end
	profile.ClaimedCodexRewards[fanId] = true
	profile.Cash += def.RewardCash
	profile.TotalEarned += def.RewardCash
	LevelService.SyncLeaderstats(player, profile)
	EconomyService.Notify(player, "NOTIFY_CASH_COLLECTED", { amount = def.RewardCash })
	EconomyService.PushState(player, true)
	return true
end

return FanCodexService
