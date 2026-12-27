--!strict

-- На P0/P1 платежи отключены (ID = 0 -> тестовые заглушки).
-- На P2 при включении Regional Pricing цены всегда подтягиваются через MarketplaceService:GetProductInfo.
local MonetizationConfig = {
	EnableRealPurchases = false,

	GamePasses = table.freeze({
		AutoCollect = table.freeze({ Id = 0, FallbackRobux = 59 }),
		DoubleIncome = table.freeze({ Id = 0, FallbackRobux = 249 }),
		VipManager = table.freeze({ Id = 0, FallbackRobux = 149 }),
	}),

	DevProducts = table.freeze({
		OfflineDouble = table.freeze({ Id = 0, FallbackRobux = 25 }),
		CashGrant = table.freeze({ Id = 0, FallbackRobux = 29, GoalFraction = 0.35, MinCash = 300 }),
		ServerHype = table.freeze({ Id = 0, FallbackRobux = 59, DurationSec = 900 }),
	}),

	MaxProcessedReceipts = 150,
}

return table.freeze(MonetizationConfig)
