--!strict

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
	StudioRemainingSec: number?,
	Listeners: number,
}

export type PlayerProfile = {
	SchemaVersion: number,
	Music: any,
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
		MusicVolume: number,
		SfxVolume: number,
		Language: "RU" | "EN",
	},
	LastLogoutTime: number,
	PendingOfflineCash: number,
	ProcessedReceipts: { string },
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
			MusicVolume = 0.7,
			SfxVolume = 0.8,
			Language = "RU",
		},
		LastLogoutTime = 0,
		PendingOfflineCash = 0,
		ProcessedReceipts = {},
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
		clean.OwnedCelebs[raw.ActiveStageCeleb].State = "OnStage"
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

	clean.Music = Streaming.restore(raw.Music, clean.OwnedCelebs, now)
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
		(tonumber(raw.SchemaVersion) or 0) < EconomyConfig.SchemaVersion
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

function DataService.SavePlayer(player: Player, releaseLock: boolean): boolean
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
				type(oldValue) == "table"
				and oldValue.SessionLock
				and oldValue.SessionLock.LockId ~= session.LockId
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
