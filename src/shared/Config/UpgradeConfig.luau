--!strict

export type UpgradeId = "Stage" | "MicSound" | "LightsFX" | "Promo" | "Cars"

export type UpgradeDef = {
	read Id: UpgradeId,
	read NameKey: string,
	read MaxLevel: number,
	read StartLevel: number,
	read Prices: { read number },
	-- Эффект на каждом уровне (индекс = уровень 1..MaxLevel)
	read BonusByLevel: { read number },
	read EffectKind: "ConcertBonus"
		| "PassiveBonus"
		| "TapBonusPerCue"
		| "XpBonus"
		| "GlobalBonus",
}

local ORDER: { UpgradeId } = { "Stage", "MicSound", "LightsFX", "Promo", "Cars" }

local UPGRADES: { [UpgradeId]: UpgradeDef } = {
	Stage = table.freeze({
		Id = "Stage" :: "Stage",
		NameKey = "UPGRADE_STAGE",
		MaxLevel = 5,
		StartLevel = 1,
		Prices = table.freeze({ 0, 500, 6000, 55000, 290000 }),
		BonusByLevel = table.freeze({ 0, 0.20, 0.40, 0.60, 0.80 }),
		EffectKind = "ConcertBonus" :: "ConcertBonus",
	}),
	MicSound = table.freeze({
		Id = "MicSound" :: "MicSound",
		NameKey = "UPGRADE_MICSOUND",
		MaxLevel = 5,
		StartLevel = 0, -- На 0-м уровне игрок ставит бесплатный старый микрофон в онбординге
		Prices = table.freeze({ 0, 450, 5200, 45000, 350000 }),
		BonusByLevel = table.freeze({ 0, 0.15, 0.30, 0.45, 0.60 }),
		EffectKind = "PassiveBonus" :: "PassiveBonus",
	}),
	LightsFX = table.freeze({
		Id = "LightsFX" :: "LightsFX",
		NameKey = "UPGRADE_LIGHTSFX",
		MaxLevel = 5,
		StartLevel = 0,
		Prices = table.freeze({ 300, 3500, 28000, 160000, 650000 }),
		BonusByLevel = table.freeze({ 0.05, 0.08, 0.11, 0.13, 0.15 }),
		EffectKind = "TapBonusPerCue" :: "TapBonusPerCue",
	}),
	Promo = table.freeze({
		Id = "Promo" :: "Promo",
		NameKey = "UPGRADE_PROMO",
		MaxLevel = 5,
		StartLevel = 0,
		Prices = table.freeze({ 250, 2800, 22000, 120000, 500000 }),
		BonusByLevel = table.freeze({ 0.10, 0.20, 0.30, 0.40, 0.50 }),
		EffectKind = "XpBonus" :: "XpBonus",
	}),
	Cars = table.freeze({
		Id = "Cars" :: "Cars",
		NameKey = "UPGRADE_CARS",
		MaxLevel = 3,
		StartLevel = 0,
		Prices = table.freeze({ 25000, 140000, 420000 }),
		BonusByLevel = table.freeze({ 0.15, 0.30, 0.45 }),
		EffectKind = "GlobalBonus" :: "GlobalBonus",
	}),
}

local UpgradeConfig = {
	Order = table.freeze(ORDER),
	ById = table.freeze(UPGRADES),
	DefaultTapBonusPerCue = 0.05, -- если LightsFX = 0
}

return table.freeze(UpgradeConfig)
