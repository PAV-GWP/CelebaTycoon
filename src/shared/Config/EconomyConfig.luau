--!strict

export type ConcertProgramId = "Cash" | "Hype" | "XP"

export type ConcertProgramDef = {
	read Id: ConcertProgramId,
	read NameKey: string,
	read CashMult: number,
	read ListenersMult: number,
	read XpMult: number,
}

local CONCERT_PROGRAMS: { [ConcertProgramId]: ConcertProgramDef } = {
	Cash = table.freeze({
		Id = "Cash" :: "Cash",
		NameKey = "PROGRAM_CASH",
		CashMult = 1.50,
		ListenersMult = 1.0,
		XpMult = 1.0,
	}),
	Hype = table.freeze({
		Id = "Hype" :: "Hype",
		NameKey = "PROGRAM_HYPE",
		CashMult = 0.90,
		ListenersMult = 2.0,
		XpMult = 1.0,
	}),
	XP = table.freeze({
		Id = "XP" :: "XP",
		NameKey = "PROGRAM_XP",
		CashMult = 0.90,
		ListenersMult = 1.0,
		XpMult = 2.0,
	}),
}

local TRASH_IDS = table.freeze({ "Trash_1", "Trash_2", "Trash_3" })

local EconomyConfig = {
	SchemaVersion = 1,
	DataStoreName = "CelebaTycoon_PlayerData_v1",
	StudioUseMockIfNoApi = true,

	-- P0: по умолчанию 1 тестовый плот (в P2 ставим 6)
	PlotCount = 1,
	MaxPlots = 6,
	CollectDistanceStuds = 20,
	TrashDistanceStuds = 20,
	AutoSaveIntervalSec = 90,
	SyncMinIntervalSec = 0.2,
	RejoinCooldownSec = 3,

	-- Стартовый мусор (первые 15 секунд)
	TrashIds = TRASH_IDS,
	TrashRewardCash = 50,
	TrashRewardXp = 10,

	-- Концерты (синхронизировано с длиной 30-сек треков)
	ConcertDurationSec = 30,
	TutorialConcertDurationSec = 30,
	ConcertCooldownAfterEndSec = 20,
	ConcertCueCount = 6,
	TutorialConcertCueCount = 5,
	ConcertCueWindowSec = 2.5,
	ConcertCuePingGraceSec = 0.4,
	ConcertPrograms = table.freeze(CONCERT_PROGRAMS),
	ConcertProgramOrder = table.freeze({ "Cash", "Hype", "XP" } :: { ConcertProgramId }),

	-- XP-награды
	XpPerUpgradeLevel = 20, -- x nextLevel (ур.2=+40, ур.3=+60, ур.4=+80, ур.5=+100)
	XpPerCelebTier = 80, -- x tier (T1=+80..T5=+400)
	XpPerTrackBase = 45,
	XpPerTrackTier = 15,
	XpPerConcertBase = 35,
	XpPerConcertTier = 25,
	TutorialConcertXp = 45,

	-- Повторяемый сток денег ("Пиар-кампания")
	PrBoostMinCost = 500,
	PrBoostGoalFraction = 0.15,
	PrBoostXpReward = 120,
	PrBoostListenersReward = 40,
	PrBoostCooldownSec = 15,

	-- Оффлайн-доход с динамическим потолком
	OfflineEfficiency = 0.35,
	OfflineGoalCapFraction = 0.40,
	OfflineMinCapCash = 100,
	OfflineMinNotifyCash = 25,

	-- Верхний предел внешних множителей (DoubleIncome x ServerHype)
	ExternalMultCap = 4.0,
	VipIncomeBonus = 0.25,
}

return table.freeze(EconomyConfig)
