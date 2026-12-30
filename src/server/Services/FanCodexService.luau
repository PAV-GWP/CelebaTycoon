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

local function eligible(
	profile: DataService.PlayerProfile,
	hype: number,
	rareOnly: boolean?
): (any,number)
	local stage = profile.Upgrades.Stage or 1
	local celeb = profile.ActiveStageCeleb and CelebConfig.ById[profile.ActiveStageCeleb]
	local assetKey = if celeb then celeb.CustomAssetName else ""
	local pool: { { Def: FanCodexConfig.FanCodexDef, Weight: number } } = {}
	local total = 0
	for _, def in FanCodexConfig.List do
		local favorite = def.FavoriteArtistId == "Any" or def.FavoriteArtistId == assetKey
		local vip = def.Id ~= "golden_fan" or (profile.Upgrades.Cars or 0) >= 1
		if
			not profile.UnlockedFans[def.Id]
			and def.MinVenueLevel <= stage
			and vip
			and hype + 1e-6 >= FanCodexConfig.MinimumHype[def.Rarity]
			and (not rareOnly or def.Rarity ~= "Common")
			and (def.Rarity == "Common" or favorite)
		then
			local banner = profile.Music.Levels.Marketing or 0
			local factor = if def.Rarity == "Common"
				then 1
				elseif def.Rarity == "Rare" then 1 + 0.25 * banner
				else 1 + 0.4 * banner
			local weight = math.max(
				1,
				math.floor(
					FanCodexConfig.RarityWeights[def.Rarity] * (if favorite then 2 else 1) * factor
				)
			)
			total += weight
			table.insert(pool, { Def = def, Weight = weight })
		end
	end
	return pool,total
end

function FanCodexService.Pick(profile:DataService.PlayerProfile,hype:number,rareOnly:boolean?): FanCodexConfig.FanCodexDef?
 local pool,total=eligible(profile,hype,rareOnly)
 if total == 0 then
		return nil
	end
	local needle = rng:NextInteger(1, total)
	for _, row in pool do
		needle -= row.Weight
		if needle <= 0 then
			return row.Def
		end
	end
	return nil
end

local function bonusHype(p:any):number
 return require(Shared.Systems.ShowTiming).cap(p.Upgrades.MicSound or 0)
end
function FanCodexService.LuckOdds(p:any):any
 local pool,total=eligible(p,bonusHype(p),true)
 local result:any={}
 if total>0 then
  for _,row in pool do
   table.insert(result,{Name=row.Def.NameRu,Before=20*row.Weight/total,After=40*row.Weight/total})
  end
  table.insert(result,{Name="Без доп. гостя",Before=80,After=60})
 end
 return result
end
function FanCodexService.BonusArrival(player:Player,p:any,ids:{string})
 local chance=if p.Passes and p.Passes.Luck then 40 else 20
 if rng:NextInteger(1,100)>chance then return end
 local fan=FanCodexService.Pick(p,bonusHype(p),true)
 if fan and FanCodexService.Grant(player,fan.Id) then table.insert(ids,fan.Id) end
end

function FanCodexService.Grant(player: Player, fanId: string): boolean
	local session = DataService.GetSession(player)
	local def = FanCodexConfig.ById[fanId]
	if not session or not def or session.Profile.UnlockedFans[fanId] then
		return false
	end
	session.Profile.UnlockedFans[fanId] = true
	EconomyService.Notify(player, "NOTIFY_CODEX_UNLOCKED", {
		fanId = def.Id,
		nameRu = def.NameRu,
		nameEn = def.NameEn,
		rarity = def.Rarity,
		rarityRu = FanCodexConfig.RarityLabelsRu[def.Rarity],
		rarityEn = FanCodexConfig.RarityLabelsEn[def.Rarity],
		reward = def.RewardCash,
	})
	EconomyService.PushState(player, true)
	return true
end

function FanCodexService.RollArrivals(
	player: Player,
	count: number,
	hype: number?,
	roster: { string }?
): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local got = false
	for _ = 1, count do
		local def = FanCodexService.Pick(session.Profile, hype or 1)
		if not def then
			break
		end
		if roster then
			table.insert(roster, def.Id)
		end
		got = FanCodexService.Grant(player, def.Id) or got
	end
	return got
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

function FanCodexService.ClaimAll(player:Player)
	local session=DataService.GetSession(player)
	if not session then return end
	local p=session.Profile
	local total=0
	for _,fan in FanCodexConfig.List do
		if p.UnlockedFans[fan.Id] and not p.ClaimedCodexRewards[fan.Id] then
			p.ClaimedCodexRewards[fan.Id]=true
			total+=fan.RewardCash
		end
	end
	p.Cash+=total
	p.TotalEarned+=total
	for level=1,p.ManagerLevel do
		LevelService.ClaimReward(player,level)
	end
	LevelService.SyncLeaderstats(player,p)
	EconomyService.PushState(player,true)
end
return FanCodexService
