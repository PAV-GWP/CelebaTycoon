--!strict

-- Монетизация CelebaTycoon (P2 лестница цен по анализу успешных концерт-тайкунов).
-- Пока ID = 0 или EnableRealPurchases = false — покупки работают как безопасные заглушки.
-- При релизе: создать ассеты в Creator Hub, вписать ID и поставить EnableRealPurchases = true.

export type PassTier = "Impulse" | "Core" | "Anchor"

export type GamePassDef = {
	read Key: string,
	read Id: number,
	read FallbackRobux: number,
	read Tier: PassTier,
	read TitleKey: string,
	read DescKey: string,
}

export type DevProductDef = {
	read Key: string,
	read Id: number,
	read FallbackRobux: number,
	read TitleKey: string,
	read DescKey: string,
	read GoalFraction: number?,
	read MinCash: number?,
	read DurationSec: number?,
}

local GAME_PASS_ORDER = table.freeze({
	"GoldenStage",
	"AutoCollect",
	"VipManager",
	"AutoUpgrade",
	"DoubleIncome",
	"MegaStage",
})

local GAME_PASSES: { [string]: GamePassDef } = {
	GoldenStage = table.freeze({
		Key = "GoldenStage",
		Id = 0,
		FallbackRobux = 39,
		Tier = "Impulse" :: PassTier,
		TitleKey = "PASS_GOLDEN_STAGE",
		DescKey = "PASS_GOLDEN_STAGE_DESC",
	}),
	AutoCollect = table.freeze({
		Key = "AutoCollect",
		Id = 0,
		FallbackRobux = 49,
		Tier = "Impulse" :: PassTier,
		TitleKey = "PASS_AUTO_COLLECT",
		DescKey = "PASS_AUTO_COLLECT_DESC",
	}),
	VipManager = table.freeze({
		Key = "VipManager",
		Id = 0,
		FallbackRobux = 129,
		Tier = "Core" :: PassTier,
		TitleKey = "PASS_VIP",
		DescKey = "PASS_VIP_DESC",
	}),
	AutoUpgrade = table.freeze({
		Key = "AutoUpgrade",
		Id = 0,
		FallbackRobux = 149,
		Tier = "Core" :: PassTier,
		TitleKey = "PASS_AUTO_UPGRADE",
		DescKey = "PASS_AUTO_UPGRADE_DESC",
	}),
	DoubleIncome = table.freeze({
		Key = "DoubleIncome",
		Id = 0,
		FallbackRobux = 199,
		Tier = "Core" :: PassTier,
		TitleKey = "PASS_DOUBLE_INCOME",
		DescKey = "PASS_DOUBLE_INCOME_DESC",
	}),
	MegaStage = table.freeze({
		Key = "MegaStage",
		Id = 0,
		FallbackRobux = 699,
		Tier = "Anchor" :: PassTier,
		TitleKey = "PASS_MEGA_STAGE",
		DescKey = "PASS_MEGA_STAGE_DESC",
	}),
}

local DEV_PRODUCT_ORDER = table.freeze({
	"CashGrant",
	"OfflineDouble",
	"ServerHype",
})

local DEV_PRODUCTS: { [string]: DevProductDef } = {
	CashGrant = table.freeze({
		Key = "CashGrant",
		Id = 0,
		FallbackRobux = 29,
		TitleKey = "PROD_CASH_GRANT",
		DescKey = "PROD_CASH_GRANT_DESC",
		GoalFraction = 0.35,
		MinCash = 300,
	} :: DevProductDef),
	OfflineDouble = table.freeze({
		Key = "OfflineDouble",
		Id = 0,
		FallbackRobux = 25,
		TitleKey = "PROD_OFFLINE_DOUBLE",
		DescKey = "PROD_OFFLINE_DOUBLE_DESC",
	} :: DevProductDef),
	ServerHype = table.freeze({
		Key = "ServerHype",
		Id = 0,
		FallbackRobux = 59,
		TitleKey = "PROD_SERVER_HYPE",
		DescKey = "PROD_SERVER_HYPE_DESC",
		DurationSec = 900,
	} :: DevProductDef),
}

-- Заглушки ID бейджей (заполняются после создания в Creator Hub -> Engagement -> Badges)
local BADGES: { [string]: number } = {
	FirstConcert = 0,
	FirstArtist = 0,
	AllArtists = 0,
	Level5 = 0,
	Level10 = 0,
	MegaStage = 0,
}

local MonetizationConfig = {
	EnableRealPurchases = false,
	GamePassOrder = GAME_PASS_ORDER,
	GamePasses = table.freeze(GAME_PASSES),
	DevProductOrder = DEV_PRODUCT_ORDER,
	DevProducts = table.freeze(DEV_PRODUCTS),
	Badges = table.freeze(BADGES),
	MaxProcessedReceipts = 150,
}

return table.freeze(MonetizationConfig)
