--!strict

export type RateSpec = {
	Capacity: number,
	RefillPerSec: number,
}

local Remotes = {
	FolderName = "Remotes",

	-- Client -> Server
	C2S = table.freeze({
		Career = "Career",
		ClearTrash = "ClearTrash",
		BuyUpgrade = "BuyUpgrade",
		CollectRegister = "CollectRegister",
		SignCeleb = "SignCeleb",
		SetCelebState = "SetCelebState",
		ClaimLevelReward = "ClaimLevelReward",
		ClaimOfflineCash = "ClaimOfflineCash",
		BuyPrBoost = "BuyPrBoost",
		SetCustomization = "SetCustomization",
		UpdateSettings = "UpdateSettings",
		-- P1 concert remotes (reserved names so client/server contract stays unified)
		StartConcert = "StartConcert",
		ConcertHit = "ConcertHit",
		ClaimConcertGuest = "ClaimConcertGuest",
		MusicAction = "MusicAction",
		ClaimCodexReward = "ClaimCodexReward",
	}),

	-- Server -> Client
	S2C = table.freeze({
		StateSync = "StateSync",
		Notify = "Notify",
		ConcertEvent = "ConcertEvent",
	}),

	-- Отдельные лимиты на каждый Remote (token bucket)
	RateLimits = table.freeze({
		Career = table.freeze({ Capacity = 5, RefillPerSec = 3 } :: RateSpec),
		ClearTrash = table.freeze({ Capacity = 4, RefillPerSec = 2 } :: RateSpec),
		BuyUpgrade = table.freeze({ Capacity = 6, RefillPerSec = 3 } :: RateSpec),
		CollectRegister = table.freeze({ Capacity = 3, RefillPerSec = 1 } :: RateSpec),
		SignCeleb = table.freeze({ Capacity = 4, RefillPerSec = 2 } :: RateSpec),
		SetCelebState = table.freeze({ Capacity = 6, RefillPerSec = 3 } :: RateSpec),
		ClaimLevelReward = table.freeze({ Capacity = 4, RefillPerSec = 2 } :: RateSpec),
		ClaimOfflineCash = table.freeze({ Capacity = 3, RefillPerSec = 1 } :: RateSpec),
		BuyPrBoost = table.freeze({ Capacity = 3, RefillPerSec = 1 } :: RateSpec),
		SetCustomization = table.freeze({ Capacity = 4, RefillPerSec = 2 } :: RateSpec),
		UpdateSettings = table.freeze({ Capacity = 4, RefillPerSec = 2 } :: RateSpec),
		StartConcert = table.freeze({ Capacity = 3, RefillPerSec = 1 } :: RateSpec),
		ConcertHit = table.freeze({ Capacity = 3, RefillPerSec = 4 } :: RateSpec),
		ClaimConcertGuest = table.freeze({ Capacity = 2, RefillPerSec = 1 } :: RateSpec),
		MusicAction = table.freeze({ Capacity = 4, RefillPerSec = 2 } :: RateSpec),
		ClaimCodexReward = table.freeze({ Capacity = 4, RefillPerSec = 2 } :: RateSpec),
	}),
}

return table.freeze(Remotes)
