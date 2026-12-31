--!strict
local CommerceRules = require(script.Parent.CommerceRules)
local Placement = require(game:GetService("ReplicatedStorage").Shared.Systems.Placement)

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Streaming = require(script.Parent.Streaming)
local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local LevelConfig = require(Shared.Config.LevelConfig)
local UpgradeConfig = require(Shared.Config.UpgradeConfig)
local EconomyMath = require(Shared.Math.EconomyMath)

export type CelebState = "OnStage" | "Ads" | "Studio"

export type OwnedCelebData = {
	State: CelebState,
	TracksReleased: number,
	StudioFinishTime: number?,
 StudioSlot: number?,
	StudioRemainingSec: number?,
	Listeners: number,
}

export type PlayerProfile = {
	SchemaVersion: number,
	Music: any,
	Career: any,
	Cash: number,
	TotalEarned: number,
	RegisterCash: number,
	XP: number,
	ManagerLevel: number,
	ClaimedLevels: { [string]: boolean },
	OnboardingStep: number,
	TrashCleared: { [string]: boolean },
	Upgrades: { [string]: number },
	OwnedCelebs: { [string]: OwnedCelebData },
	ActiveStageCeleb: string?,
	Customization: {
		ColorPreset: string,
		ThemeId: string,
	},
	Settings: {
		Muted: boolean,
		MusicVolume: number,
		SfxVolume: number,
		Language: "RU" | "EN",
	},
	LastLogoutTime: number,
	PendingOfflineCash: number,
	ProcessedReceipts: { string },
 IntroSeen:boolean,ArenaStyle:string,MegaActivated:boolean,DeferredCommerce:any,DailyRewards:any, Passes:any, GiftedPasses:any, PendingCommerce:any, Boosts:any,
 ObbyEasyBestMs:number,ObbyHardBestMs:number,ObbyEasyRewardAt:number,ObbyHardRewardAt:number,ObbyBestMs:number,ObbyRewardAt:number,Potions:any, SpinCredits:number, LastFreeSpinAt:number, SkateOwned:boolean, SpeedBoostUntil:number,
 Automation:any, FriendBonusPercent:number, AutoUpgrade:boolean, StarterPurchased:boolean, GroupClaimed:boolean, Guest:boolean, FinishCredits:number, CasePerks:any,
	UnlockedFans: { [string]: boolean },
	ClaimedCodexRewards: { [string]: boolean },
}

export type SessionRecord = {
	Player: Player,
	Profile: PlayerProfile,
	LockId: string,
	Loaded: boolean,
	SessionLost: boolean,
	UseMock: boolean,
	ProfileStoreSession: any?,
	SyncVersion: number,
	LastSyncAt: number,
}

type StoredEnvelope = {
	Data: any,
	SessionLock: {
		JobId: string,
		LockId: string,
		Timestamp: number,
	}?,
}

local SESSION_LEASE_SEC = 180
local RETRY_ATTEMPTS = 3

local DataService = {}
local sessions: { [Player]: SessionRecord } = {}
local mockStore: { [string]: PlayerProfile } = {}
local dataStore: GlobalDataStore? = nil
local storeInitAttempted = false
local globalMockMode = false
local studioStore: any = nil
local lastLogoutByUserId: { [number]: number } = {}

local function getKey(userId: number): string
	return "Player_" .. tostring(userId)
end

local function createDefaultProfile(): PlayerProfile
	return {
		SchemaVersion = EconomyConfig.SchemaVersion,
		Career = {
			Items = {}, FreeDecor = {}, Campaigns = {}, Seen = false,
			PromoSeen = false, FirstShowCompleted = false, FanWave = false,
			TourReputation = 0, BestAttendance = 0, AutoUpgradeTarget = "Auto",
			SharedEventCompleted = false,
		},
		Music = Streaming.restore(nil, {}, os.time()),
		Cash = 0,
		TotalEarned = 0,
		RegisterCash = 0,
		XP = 0,
		ManagerLevel = 1,
		ClaimedLevels = { ["1"] = true },
		OnboardingStep = 0,
		TrashCleared = {},
		Upgrades = {
            FanCapacity = 0,
			Stage = UpgradeConfig.ById.Stage.StartLevel,
			MicSound = UpgradeConfig.ById.MicSound.StartLevel,
			LightsFX = UpgradeConfig.ById.LightsFX.StartLevel,
			Promo = UpgradeConfig.ById.Promo.StartLevel,
			Cars = UpgradeConfig.ById.Cars.StartLevel,
		},
        OwnedCelebs = {},
		ActiveStageCeleb = nil,
		Customization = {
			ColorPreset = CustomizationConfig.DefaultColorPreset,
			ThemeId = CustomizationConfig.DefaultThemeId,
		},
		Settings = {
			Muted = false,
			MusicVolume = 0.45,
			SfxVolume = 0.8,
			Language = "RU",
		},
		LastLogoutTime = 0,
		PendingOfflineCash = 0,
		ProcessedReceipts = {},
 IntroSeen=false,ArenaStyle="Auto",MegaActivated=false,DeferredCommerce={},DailyRewards={LastClaimDay=0,Streak=0,Cycles=0}, Passes={}, GiftedPasses={}, PendingCommerce={}, Boosts={Cash=0,Streams=0,All=0},
 ObbyEasyBestMs=0,ObbyHardBestMs=0,ObbyEasyRewardAt=0,ObbyHardRewardAt=0,ObbyBestMs=0,ObbyRewardAt=0,Potions={Speed=0,Cash2x=0,Streams2x=0,MegaAll2x=0},SpinCredits=0,LastFreeSpinAt=0,SkateOwned=false,SpeedBoostUntil=0,
 Automation={AutoShow=false,AutoBeat=false,AutoStudio=false,Program="Cash"},
 FriendBonusPercent=0, AutoUpgrade=false, StarterPurchased=false, GroupClaimed=false, Guest=false, FinishCredits=0, CasePerks={},
		UnlockedFans = {},
		ClaimedCodexRewards = {},
	}
end

local function deepCopy(tbl: any): any
	if type(tbl) ~= "table" then
		return tbl
	end
	local copy: { [any]: any } = {}
	for k, v in tbl do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Санитизация и миграция данных: никогда не падает и не пропускает NaN/Inf/неизвестные ID.
local function sanitizeProfile(raw: any): PlayerProfile
	local clean = createDefaultProfile()
	if type(raw) ~= "table" then
		return clean
	end

	-- Будущие миграции схемы добавлять сюда (if version < 2 then ... end).
	clean.SchemaVersion = EconomyConfig.SchemaVersion
	clean.Cash = EconomyMath.sanitizeAmount(raw.Cash)
	clean.TotalEarned = EconomyMath.sanitizeAmount(raw.TotalEarned)
	clean.RegisterCash = EconomyMath.sanitizeExactNonNeg(raw.RegisterCash)
	clean.XP = EconomyMath.sanitizeAmount(raw.XP)
	clean.ManagerLevel =
		math.max(1, EconomyMath.sanitizeLevel(raw.ManagerLevel, LevelConfig.MaxLevel))
	-- A formerly maxed manager may already have excess XP. Preserve progress and unlock
 -- every new level their existing XP earns; claimed rewards remain unchanged.
 while clean.ManagerLevel<LevelConfig.MaxLevel and clean.XP>=LevelConfig.List[clean.ManagerLevel+1].XpRequired do
  clean.ManagerLevel+=1
 end
 clean.OnboardingStep = EconomyMath.sanitizeLevel(raw.OnboardingStep, 5)

	if type(raw.ClaimedLevels) == "table" then
		for k, v in raw.ClaimedLevels do
			local lvl = tonumber(k)
			if lvl and lvl >= 1 and lvl <= LevelConfig.MaxLevel and v == true then
				clean.ClaimedLevels[tostring(math.floor(lvl))] = true
			end
		end
	end
	clean.ClaimedLevels["1"] = true

	if type(raw.TrashCleared) == "table" then
		for _, trashId in EconomyConfig.TrashIds do
			if raw.TrashCleared[trashId] == true then
				clean.TrashCleared[trashId] = true
			end
		end
	end

	if type(raw.Upgrades) == "table" then
        clean.Upgrades.FanCapacity=EconomyMath.fanLevel(raw.Upgrades.FanCapacity)
		for _, upgradeId in UpgradeConfig.Order do
			local def = UpgradeConfig.ById[upgradeId]
			local rawVal = raw.Upgrades[upgradeId]
			local clamped = EconomyMath.sanitizeLevel(rawVal, def.MaxLevel)
			clean.Upgrades[upgradeId] = math.max(def.StartLevel, clamped)
		end
	end

	local validStageCeleb: string? = nil
	if type(raw.OwnedCelebs) == "table" then
		for celebId, celebRaw in raw.OwnedCelebs do
			if
				type(celebId) == "string"
				and CelebConfig.ById[celebId]
				and type(celebRaw) == "table"
			then
				local stateRaw = celebRaw.State
				local state: CelebState = "Ads"
				if stateRaw == "OnStage" or stateRaw == "Ads" or stateRaw == "Studio" then
					state = stateRaw
				end
				if state == "OnStage" then
					if validStageCeleb == nil then
						validStageCeleb = celebId
					else
						state = "Ads"
					end
				end
				local finishTime: number? = nil
				if
					type(celebRaw.StudioFinishTime) == "number"
					and EconomyMath.isFinite(celebRaw.StudioFinishTime)
				then
					finishTime = math.floor(celebRaw.StudioFinishTime)
				end
				local remainingSec: number? = nil
				if
					type(celebRaw.StudioRemainingSec) == "number"
					and EconomyMath.isFinite(celebRaw.StudioRemainingSec)
				then
					remainingSec = math.max(0, math.floor(celebRaw.StudioRemainingSec))
				end
				clean.OwnedCelebs[celebId] = {
					State = state,
					TracksReleased = EconomyMath.sanitizeLevel(
						celebRaw.TracksReleased,
						CelebConfig.MaxTracksPerCeleb
					),
					StudioFinishTime = finishTime,
     StudioSlot=if type(celebRaw.StudioSlot)=="number" then celebRaw.StudioSlot else nil,
					StudioRemainingSec = remainingSec,
					Listeners = EconomyMath.sanitizeAmount(celebRaw.Listeners),
				}
			end
		end
	end

 if type(raw.ActiveStageCeleb) == "string" and clean.OwnedCelebs[raw.ActiveStageCeleb] then
		if validStageCeleb and validStageCeleb ~= raw.ActiveStageCeleb then
			clean.OwnedCelebs[validStageCeleb].State = "Ads"
		end
		local chosen=clean.OwnedCelebs[raw.ActiveStageCeleb]
 if chosen.State=="Studio" and chosen.StudioFinishTime then
 chosen.StudioRemainingSec=math.max(1,chosen.StudioFinishTime-os.time());chosen.StudioFinishTime=nil;chosen.StudioSlot=nil
 end
 chosen.State = "OnStage"
		clean.ActiveStageCeleb = raw.ActiveStageCeleb
	elseif validStageCeleb then
		clean.ActiveStageCeleb = validStageCeleb
	end

	if type(raw.Customization) == "table" then
		local preset = raw.Customization.ColorPreset
		if type(preset) == "string" and CustomizationConfig.ColorPresets[preset] then
			clean.Customization.ColorPreset = preset
		end
		local theme = raw.Customization.ThemeId
		if type(theme) == "string" and CustomizationConfig.Themes[theme] then
			clean.Customization.ThemeId = theme
		end
	end

	if type(raw.Settings) == "table" then
		clean.Settings.Muted = raw.Settings.Muted == true
		if
			type(raw.Settings.MusicVolume) == "number"
			and EconomyMath.isFinite(raw.Settings.MusicVolume)
		then
			clean.Settings.MusicVolume = math.clamp(raw.Settings.MusicVolume, 0, 1)
		end
		if
			type(raw.Settings.SfxVolume) == "number"
			and EconomyMath.isFinite(raw.Settings.SfxVolume)
		then
			clean.Settings.SfxVolume = math.clamp(raw.Settings.SfxVolume, 0, 1)
		end
		if raw.Settings.Language == "RU" or raw.Settings.Language == "EN" then
			clean.Settings.Language = raw.Settings.Language
		end
	end

	local now = os.time()
	if
		type(raw.LastLogoutTime) == "number"
		and EconomyMath.isFinite(raw.LastLogoutTime)
		and raw.LastLogoutTime > 0
	then
		-- Время из будущего считаем текущим, чтобы исключить фальшивый оффлайн-доход
		clean.LastLogoutTime = math.min(math.floor(raw.LastLogoutTime), now)
	end

	CommerceRules.restore(clean,raw,now)
 local skin=if type(raw.ArenaStyle)=="string" then raw.ArenaStyle else "Auto"
 local stage=tonumber(skin:match("^Stage_(%d+)$"))
 clean.MegaActivated=raw.MegaActivated==true
 clean.ArenaStyle=if skin=="MegaArena" or (stage and stage>=1 and stage<=clean.Upgrades.Stage and skin=="Stage_"..stage) then skin else "Auto"
 clean.LastFreeSpinAt=math.min(now,EconomyMath.sanitizeAmount(raw.LastFreeSpinAt))
 clean.ObbyBestMs=EconomyMath.sanitizeAmount(raw.ObbyBestMs)
 if clean.ObbyBestMs<15000 or clean.ObbyBestMs>900000 then clean.ObbyBestMs=0 end
 clean.ObbyRewardAt=math.min(now,EconomyMath.sanitizeAmount(raw.ObbyRewardAt))
 for _,key in {"Easy","Hard"} do
  local ms=EconomyMath.sanitizeAmount(raw["Obby"..key.."BestMs"])
  ;(clean::any)["Obby"..key.."BestMs"]=if ms>=15000 and ms<=900000 then ms else 0
  ;(clean::any)["Obby"..key.."RewardAt"]=math.min(now,EconomyMath.sanitizeAmount(raw["Obby"..key.."RewardAt"]))
 end
 clean.SpinCredits=EconomyMath.sanitizeAmount(raw.SpinCredits)
 if type(raw.Potions)=="table" then
  for k in clean.Potions do clean.Potions[k]=EconomyMath.sanitizeAmount(raw.Potions[k]) end
 end
 clean.SpeedBoostUntil=math.min(now+315360000,EconomyMath.sanitizeAmount(raw.SpeedBoostUntil))
 clean.SkateOwned=raw.SkateOwned==true
 if type(raw.Automation)=="table" then
  for _,key in {"AutoShow","AutoBeat","AutoStudio"} do clean.Automation[key]=raw.Automation[key]==true end
  if raw.Automation.Program=="Hype" or raw.Automation.Program=="XP" then clean.Automation.Program=raw.Automation.Program end
 end
 local cases=script.Parent:FindFirstChild("CaseService")
 if cases and cases:IsA("ModuleScript") then
  local extension=require(cases)
  if extension.Restore then extension.Restore(clean,raw) end
 end
 Streaming.restoreSeats(clean,now)
 clean.Music = Streaming.restore(raw.Music, clean.OwnedCelebs, now)
	local savedCareer = if type(raw.Career) == "table" then raw.Career else {}
	local c = clean.Career
	c.Seen = savedCareer.Seen == true or clean.OnboardingStep > 0
 clean.IntroSeen=raw.IntroSeen==true or c.Seen
	c.NoFlight = savedCareer.NoFlight == true
	c.Light = savedCareer.Light == true
	c.PromoSeen = savedCareer.PromoSeen == true
	c.FanWave = savedCareer.FanWave == true
	c.SharedEventCompleted = savedCareer.SharedEventCompleted == true
	c.TourReputation = EconomyMath.sanitizeAmount(savedCareer.TourReputation)
	c.BestAttendance = EconomyMath.sanitizeAmount(savedCareer.BestAttendance)
	do
		local target = savedCareer.AutoUpgradeTarget
		if type(target) == "string" and table.find({
			"Auto", "Stage", "MicSound", "LightsFX", "Promo", "Cars", "FanCapacity",
		}, target) then
			c.AutoUpgradeTarget = target
		end
		local function hasShowResult(result: any): boolean
			if type(result) ~= "table" then return false end
			local attendance = EconomyMath.sanitizeAmount(result.Attendance)
			local total = EconomyMath.sanitizeAmount(result.Total)
			local fans = EconomyMath.sanitizeAmount(result.Fans)
			if attendance > 0 then
				c.BestAttendance = math.max(c.BestAttendance, attendance)
			end
			return attendance > 0 or total > 0 or fans > 0
		end
		local careerShow = hasShowResult(savedCareer.LastShow)
		local musicShow = hasShowResult(if type(raw.Music) == "table" then raw.Music.LastShow else nil)
		c.FirstShowCompleted = savedCareer.FirstShowCompleted == true
			or clean.OnboardingStep >= 4
			or careerShow or musicShow or c.BestAttendance > 0
	end
	local variants:{[string]:string}={NeonStatue="Statue",LaserArch="Arch",GoldenPalm="Light",MythicStatue="Statue"}
	local issued:{[string]:boolean}={}
	if type(savedCareer.Items) == "table" then
		for _, v in savedCareer.Items do
			if
				type(v) == "table" and type(v.ItemId) == "string" and Placement.items[v.ItemId] ~= nil
			then
				local a: any = { ItemId = v.ItemId }
				if type(v.Variant)=="string" and variants[v.Variant]==v.ItemId
					and type(raw.CasePerks)=="table" and raw.CasePerks[v.Variant]==true then
					if issued[v.Variant] then continue end
					issued[v.Variant]=true
					a.Variant=v.Variant
				else
					a.Uid=if type(v.Uid)=="string" and #v.Uid==36 then v.Uid else HttpService:GenerateGUID(false)
				end
				if
					type(v.LocalX) == "number"
					and type(v.LocalZ) == "number"
					and v.LocalX==v.LocalX and math.abs(v.LocalX) <= 58
					and v.LocalZ==v.LocalZ and v.LocalZ >= -96 and v.LocalZ <= 36
					and table.find({ 0, 90, 180, 270 }, v.RotY)
				then
					a.LocalX = v.LocalX
					a.LocalZ = v.LocalZ
					a.RotY = v.RotY
				end
				table.insert(c.Items, a)
			end
		end
	end
	if type(raw.CasePerks)=="table" then
		for variant,id in variants do
			if raw.CasePerks[variant]==true and not issued[variant] then
				table.insert(c.Items,{ItemId=id,Variant=variant})
			end
		end
	end
	Placement.compact(c)
	local count = 0
	for id, d in clean.OwnedCelebs do
  if
			type(savedCareer.PressUsed) == "table"
			and savedCareer.PressUsed[id] == d.TracksReleased + 1
		then
			c.PressUsed = c.PressUsed or {}
			c.PressUsed[id] = d.TracksReleased + 1
		end
		local v = if type(savedCareer.Campaigns) == "table" then savedCareer.Campaigns[id] else nil
		if
			count < #CelebConfig.List
			and type(v) == "table"
			and d.State == "Ads"
			and type(v.Ends) == "number"
			and v.Ends <= now + 60
			and type(v.Slot) == "number"
			and v.Slot >= 0
			and v.Slot <= CelebConfig.MaxTracksPerCeleb
			and table.find({ "Teaser", "Press", "Air" }, v.Goal)
		then
			c.Campaigns[id] = { Slot = v.Slot, Goal = v.Goal, Ends = v.Ends }
			count += 1
		end
	end
	if type(savedCareer.Tickets) == "string" and clean.OwnedCelebs[savedCareer.Tickets] then
		c.Tickets = savedCareer.Tickets
	end
	if
		type(savedCareer.Radio) == "table"
		and clean.OwnedCelebs[savedCareer.Radio.Id]
		and type(savedCareer.Radio.Ends) == "number"
		and savedCareer.Radio.Ends > now
		and savedCareer.Radio.Ends <= now + 120
		and type(savedCareer.Radio.Slot) == "number"
	then
		c.Radio = savedCareer.Radio
	end
	c.PromoSeen = c.PromoSeen or next(c.Campaigns) ~= nil
		or c.PressUsed ~= nil or c.Tickets ~= nil or c.Radio ~= nil
	clean.PendingOfflineCash = EconomyMath.sanitizeAmount(raw.PendingOfflineCash)

	if type(raw.ProcessedReceipts) == "table" then
		for _, receiptId in raw.ProcessedReceipts do
			if type(receiptId) == "string" then
				table.insert(clean.ProcessedReceipts, receiptId)
			end
		end
	end

	if type(raw.UnlockedFans) == "table" then
		for fanId, v in raw.UnlockedFans do
			if type(fanId) == "string" and v == true then
				clean.UnlockedFans[fanId] = true
			end
		end
	end
	if type(raw.ClaimedCodexRewards) == "table" then
		for fanId, v in raw.ClaimedCodexRewards do
			if type(fanId) == "string" and v == true then
				clean.ClaimedCodexRewards[fanId] = true
			end
		end
	end

	-- Merge retired entries into current cards so existing discoveries and claims survive.
	local retired: { [string]: string } =
		{ evening_walker = "passerby_guest", star_guest = "golden_fan" }
	for old, replacement in retired do
		if clean.UnlockedFans[old] then
			clean.UnlockedFans[replacement] = true
		end
		if clean.ClaimedCodexRewards[old] then
			clean.ClaimedCodexRewards[replacement] = true
			clean.UnlockedFans[replacement] = true
		end
	end

	-- Legacy saves could spend the starter grant before hiring the first artist.
	if
		(tonumber(raw.SchemaVersion) or 0) < 3
		and not clean.OwnedCelebs.twelve_twelve
	then
		local allGear = true
		for _, id in EconomyConfig.TrashIds do
			allGear = allGear and clean.TrashCleared[id] == true
		end
		if allGear then
			clean.Cash = math.max(clean.Cash, CelebConfig.ById.twelve_twelve.ContractPrice)
		end
	end

	return clean
end

local function ensureDataStore(): GlobalDataStore?
	if storeInitAttempted then
		return dataStore
	end
	storeInitAttempted = true

	if RunService:IsStudio() and EconomyConfig.StudioUseMockIfNoApi then
		local vendor = require(script.Parent.Parent.Vendor.ProfileStore)
		studioStore = vendor.New("CelebaTycoonFestivalStudio", createDefaultProfile() :: any).Mock
		globalMockMode = true
		return nil
	end

	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(EconomyConfig.DataStoreName)
	end)
	if ok then
		dataStore = result
		return dataStore
	end

	if RunService:IsStudio() and EconomyConfig.StudioUseMockIfNoApi then
		globalMockMode = true
		warn("[DataService] DataStore unavailable in Studio, using in-memory mock:", result)
		return nil
	end

	warn("[DataService] Failed to initialize DataStore:", result)
	return nil
end

function DataService.GetSession(player: Player): SessionRecord?
	local session = sessions[player]
	if not session or not session.Loaded or session.SessionLost then
		return nil
	end
	return session
end

function DataService.CanMutate(player: Player): boolean
	return DataService.GetSession(player) ~= nil
end

function DataService.IsMockMode(): boolean
	ensureDataStore()
	return globalMockMode
end

function DataService.GetLastLogoutCooldownRemaining(userId: number): number
	local last = lastLogoutByUserId[userId]
	if not last then
		return 0
	end
	local elapsed = os.clock() - last
	return math.max(0, EconomyConfig.RejoinCooldownSec - elapsed)
end

function DataService.LoadPlayer(player: Player): SessionRecord?
	local key = getKey(player.UserId)
	local lockId = HttpService:GenerateGUID(false)
	local store = ensureDataStore()

	if studioStore then
		local lease = studioStore:StartSessionAsync(key)
		if not lease then
			return nil
		end
		if not player:IsDescendantOf(Players) then
			lease:EndSession()
			return nil
		end
		lease:AddUserId(player.UserId)
		lease.Data = sanitizeProfile(lease.Data)
		local record: SessionRecord = {
			Player = player,
			Profile = lease.Data,
			LockId = lockId,
			Loaded = true,
			SessionLost = false,
			UseMock = true,
			ProfileStoreSession = lease,
			SyncVersion = 1,
			LastSyncAt = 0,
		}
		sessions[player] = record
		lease.OnSessionEnd:Connect(function()
			if sessions[player] == record then
				record.SessionLost = true
				sessions[player] = nil
				if player:IsDescendantOf(Players) then
					player:SetAttribute("DataLoaded", false)
				end
			end
		end)
		player:SetAttribute("DataLoaded", true)
		return record
	end
	if not store and not globalMockMode then
		player:SetAttribute("DataLoaded", false)
		return nil
	end
	if globalMockMode or not store then
		local existing = mockStore[key]
		local profile = sanitizeProfile(existing)
		local record: SessionRecord = {
			Player = player,
			Profile = profile,
			LockId = lockId,
			Loaded = true,
			SessionLost = false,
			UseMock = true,
			SyncVersion = 1,
			LastSyncAt = 0,
		}
		sessions[player] = record
		player:SetAttribute("DataLoaded", true)
		return record
	end

	local loadedData: any = nil
	local lockBlocked = false
	local succeeded = false

	for attempt = 1, RETRY_ATTEMPTS do
		lockBlocked = false
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(oldValue: any)
				local envelope: StoredEnvelope = if type(oldValue) == "table"
						and oldValue.Data ~= nil
					then oldValue
					else { Data = oldValue, SessionLock = nil }

				local lock = envelope.SessionLock
				local now = os.time()
				if
					lock
					and lock.LockId ~= lockId
					and (now - (lock.Timestamp or 0)) < SESSION_LEASE_SEC
				then
					lockBlocked = true
					return nil
				end

				loadedData = envelope.Data
				envelope.SessionLock = {
					JobId = game.JobId,
					LockId = lockId,
					Timestamp = now,
				}
				return envelope
			end)
		end)

		if ok and not lockBlocked then
			succeeded = true
			break
		end

		if attempt < RETRY_ATTEMPTS then
			task.wait(2 ^ attempt + math.random())
		elseif not ok then
			warn("[DataService] Load failed for", player.UserId, err)
		end
	end

	if not succeeded then
		if RunService:IsStudio() and EconomyConfig.StudioUseMockIfNoApi then
			warn("[DataService] Falling back to Studio mock for", player.UserId)
			local profile = sanitizeProfile(mockStore[key])
			local record: SessionRecord = {
				Player = player,
				Profile = profile,
				LockId = lockId,
				Loaded = true,
				SessionLost = false,
				UseMock = true,
				SyncVersion = 1,
				LastSyncAt = 0,
			}
			sessions[player] = record
			player:SetAttribute("DataLoaded", true)
			return record
		end
		player:SetAttribute("DataLoaded", false)
		return nil
	end

	-- Игрок мог выйти пока шёл UpdateAsync
	if not player:IsDescendantOf(Players) then
		pcall(function()
			store:UpdateAsync(key, function(oldValue: any)
				if
					type(oldValue) == "table"
					and oldValue.SessionLock
					and oldValue.SessionLock.LockId == lockId
				then
					oldValue.SessionLock = nil
					return oldValue
				end
				return nil
			end)
		end)
		return nil
	end

	local record: SessionRecord = {
		Player = player,
		Profile = sanitizeProfile(loadedData),
		LockId = lockId,
		Loaded = true,
		SessionLost = false,
		UseMock = false,
		SyncVersion = 1,
		LastSyncAt = 0,
	}
	sessions[player] = record
	player:SetAttribute("DataLoaded", true)
	return record
end

local function saveUnlocked(player: Player, releaseLock: boolean): boolean
	local session = sessions[player]
	if not session or not session.Loaded or session.SessionLost then
		return false
	end

	-- Снимаем плоский снимок ДО любого yield (важно при PlayerRemoving)
	local now = os.time()
	if releaseLock then
		session.Profile.LastLogoutTime = now
	end
	local lease = session.ProfileStoreSession
	if lease then
		if not lease:IsActive() then
			return false
		end
		if releaseLock then
			lastLogoutByUserId[player.UserId] = os.clock()
			sessions[player] = nil
			lease:EndSession()
		else
			lease:Save()
		end
		return true -- Studio Mock only; live receipts retain the synchronous legacy save.
	end
	local snapshot = deepCopy(session.Profile)
	local key = getKey(player.UserId)

	local store = dataStore
	if session.UseMock or not store then
		mockStore[key] = snapshot
		if releaseLock then
			lastLogoutByUserId[player.UserId] = os.clock()
			sessions[player] = nil
		end
		return true
	end

	local lostLock = false
	local ok, err = pcall(function()
		store:UpdateAsync(key, function(oldValue: any)
			if
				type(oldValue) ~= "table"
    or not oldValue.SessionLock
    or oldValue.SessionLock.LockId ~= session.LockId
			then
				lostLock = true
				return nil
			end
			local envelope: StoredEnvelope = {
				Data = snapshot,
				SessionLock = if releaseLock
					then nil
					else {
						JobId = game.JobId,
						LockId = session.LockId,
						Timestamp = now,
					},
			}
			return envelope
		end)
	end)

	if lostLock then
		session.SessionLost = true
		warn("[DataService] Session lock lost for", player.UserId)
		return false
	end

	if not ok then
		warn("[DataService] Save failed for", player.UserId, err)
		return false
	end

	if releaseLock then
		lastLogoutByUserId[player.UserId] = os.clock()
		sessions[player] = nil
	end
	return true
end

-- Serialise each profile's UpdateAsync calls; a stale autosave must never undo a receipt.
local saving:{[Player]:boolean}={}
function DataService.SavePlayer(player:Player,releaseLock:boolean):boolean
 local before=sessions[player]
 if not before then return false end
 local deadline=os.clock()+20
 while saving[player] do
  if os.clock()>deadline then return false end
  task.wait(.05)
 end
 if sessions[player]~=before then return false end
 saving[player]=true
 local ok,saved=pcall(saveUnlocked,player,releaseLock)
 saving[player]=nil
 if not ok then warn("[Save]",saved) end
 return ok and saved==true
end
-- For delivery after a gift recipient left. Only touch an unlocked profile.
-- Granting a permanent flag is idempotent even if the buyer's save must retry.
function DataService.DeliverOfflineGift(uid:number,key:string):boolean
 if not dataStore or globalMockMode or uid<=0 then return false end
 local ok,result=pcall(function()
  return (dataStore :: GlobalDataStore):UpdateAsync(getKey(uid),function(old:any)
   if type(old)~="table" or old.SessionLock or type(old.Data)~="table" then return nil end
   local p=old.Data
   if type(p.GiftedPasses)~="table" then p.GiftedPasses={} end
   p.GiftedPasses[key]=true
   return old
  end)
 end)
 return ok and type(result)=="table" and result.Data and result.Data.GiftedPasses[key]==true
end
function DataService.StartAutoSave()
	task.spawn(function()
		while true do
			task.wait(EconomyConfig.AutoSaveIntervalSec)
			for _, player in Players:GetPlayers() do
				if DataService.CanMutate(player) and not studioStore then
					task.spawn(DataService.SavePlayer, player, false)
				end
			end
		end
	end)
end

function DataService.BindShutdown()
	game:BindToClose(function()
		local players = Players:GetPlayers()
		local remaining = #players
		if remaining == 0 then
			return
		end
		for _, player in players do
			task.spawn(function()
				DataService.SavePlayer(player, true)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + 25
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
