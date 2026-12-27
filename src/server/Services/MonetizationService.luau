--!strict

-- Безопасный слой монетизации и бейджей (следует roblox-monetization + roblox-security):
--   • Единственный обработчик MarketplaceService.ProcessReceipt
--   • Идемпотентность через profile.ProcessedReceipts (защита от повторной выдачи)
--   • Возврат PurchaseGranted ТОЛЬКО после подтверждённого сохранения
--   • Все проверки GamePass и BadgeService безопасно обёрнуты в pcall
--     и молчат при Id == 0 (тестовый режим).

local BadgeService = game:GetService("BadgeService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyMath = require(Shared.Math.EconomyMath)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

type ReceiptInfo = {
	PlayerId: number,
	ProductId: number,
	PurchaseId: string,
	CurrencySpent: number,
	CurrencyType: Enum.CurrencyType,
	PlaceIdWherePurchased: number,
}

local MonetizationService = {}

local ownedPasses: { [Player]: { [string]: boolean } } = {}
local awardedBadgesCache: { [Player]: { [string]: boolean } } = {}

local function ensurePassTable(player: Player): { [string]: boolean }
	local t = ownedPasses[player]
	if not t then
		t = {}
		ownedPasses[player] = t
	end
	return t
end

function MonetizationService.HasPass(player: Player, passKey: string): boolean
	local t = ownedPasses[player]
	return if t then t[passKey] == true else false
end

function MonetizationService.CheckPlayerPasses(player: Player)
	if not MonetizationConfig.EnableRealPurchases then
		return
	end
	local t = ensurePassTable(player)
	for passKey, def in MonetizationConfig.GamePasses do
		if def.Id > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.Id)
			end)
			if ok and owns == true then
				t[passKey] = true
			end
		end
	end
end

function MonetizationService.AwardBadge(player: Player, badgeKey: string)
	local badgeId = MonetizationConfig.Badges[badgeKey]
	if not badgeId or badgeId <= 0 then
		return
	end
	local cache = awardedBadgesCache[player]
	if not cache then
		cache = {}
		awardedBadgesCache[player] = cache
	end
	if cache[badgeKey] then
		return
	end
	cache[badgeKey] = true

	task.spawn(function()
		local okHas, already = pcall(function()
			return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
		end)
		if okHas and already then
			return
		end
		pcall(function()
			BadgeService:AwardBadgeAsync(player.UserId, badgeId)
		end)
	end)
end

local function processReceipt(receipt: ReceiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local session = DataService.GetSession(player)
	local deadline = os.clock() + 15
	while not session and player.Parent == Players and os.clock() < deadline do
		task.wait(0.5)
		session = DataService.GetSession(player)
	end
	if not session then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local profile = session.Profile
	if table.find(profile.ProcessedReceipts, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local matchedKey: string? = nil
	for key, def in MonetizationConfig.DevProducts do
		if def.Id > 0 and def.Id == receipt.ProductId then
			matchedKey = key
			break
		end
	end
	if not matchedKey then
		warn("[MonetizationService] Unknown productId:", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local def = MonetizationConfig.DevProducts[matchedKey]
	if matchedKey == "CashGrant" then
		local nextGoal = EconomyService.GetNextGoalCost(profile)
		local amount =
			EconomyMath.prBoostCost(nextGoal, def.GoalFraction or 0.35, def.MinCash or 300)
		profile.Cash += amount
		profile.TotalEarned += amount
	elseif matchedKey == "OfflineDouble" then
		if profile.PendingOfflineCash > 0 then
			profile.PendingOfflineCash *= 2
		end
	elseif matchedKey == "ServerHype" then
		EconomyService.ActivateServerHype(def.DurationSec or 900)
	end

	table.insert(profile.ProcessedReceipts, receipt.PurchaseId)
	while #profile.ProcessedReceipts > MonetizationConfig.MaxProcessedReceipts do
		table.remove(profile.ProcessedReceipts, 1)
	end

	local saved = DataService.SavePlayer(player, false)
	if not saved then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	EconomyService.PushState(player, true)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.Init()
	MarketplaceService.ProcessReceipt = processReceipt :: any

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			if not purchased then
				return
			end
			for key, def in MonetizationConfig.GamePasses do
				if def.Id > 0 and def.Id == passId then
					ensurePassTable(player)[key] = true
					EconomyService.PushState(player, true)
					break
				end
			end
		end
	)

	-- Мягкий авто-сбор кассы для владельцев AutoCollect
	task.spawn(function()
		while true do
			task.wait(2.5)
			for _, player in Players:GetPlayers() do
				if MonetizationService.HasPass(player, "AutoCollect") then
					EconomyService.CollectRegister(player, false)
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		ownedPasses[player] = nil
		awardedBadgesCache[player] = nil
	end)
end

return MonetizationService
