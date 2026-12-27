--!strict

export type CelebRole = "Concert" | "Streaming" | "Studio"

export type RoleBonus = {
	read ConcertPayoutMult: number,
	read AdsPassiveMult: number,
	read StudioDurationMult: number,
	read ListenersMult: number,
}

export type CelebRequirements = {
	read ManagerLevel: number,
	read Stage: number?,
	read MicSound: number?,
	read LightsFX: number?,
	read Promo: number?,
	read Cars: number?,
}

export type CelebDef = {
	read Id: string,
	read Region: "RU" | "EN",
	read Tier: number,
	read Role: CelebRole,
	read NameKey: string,
	read ContractPrice: number,
	read BasePassivePerSec: number,
	read BaseConcertPayout: number,
	read BaseConcertListeners: number,
	read StudioDurationSec: number,
	read AudioAssetId: string,
	read ModelName: string,
	read Requirements: CelebRequirements,
}

local ROLE_BONUSES: { [CelebRole]: RoleBonus } = {
	Concert = table.freeze({
		ConcertPayoutMult = 1.25,
		AdsPassiveMult = 1.0,
		StudioDurationMult = 1.0,
		ListenersMult = 1.0,
	}),
	Streaming = table.freeze({
		ConcertPayoutMult = 1.0,
		AdsPassiveMult = 1.30,
		StudioDurationMult = 1.0,
		ListenersMult = 1.0,
	}),
	Studio = table.freeze({
		ConcertPayoutMult = 1.0,
		AdsPassiveMult = 1.0,
		StudioDurationMult = 0.75,
		ListenersMult = 1.30,
	}),
}

-- Оригинальные вымышленные персонажи (заглушки перед финальным редизайном образов).
local CELEBS: { CelebDef } = {
	table.freeze({
		Id = "twelve_twelve",
		Region = "RU" :: "RU",
		Tier = 1,
		Role = "Streaming" :: "Streaming",
		NameKey = "CELEB_TWELVE_TWELVE",
		ContractPrice = 100,
		BasePassivePerSec = 5,
		BaseConcertPayout = 160,
		BaseConcertListeners = 20,
		StudioDurationSec = 60,
		AudioAssetId = "rbxassetid://94247625090140",
		ModelName = "Celeb_TwelveTwelve",
		Requirements = table.freeze({
			ManagerLevel = 1,
			Stage = 1,
			MicSound = 1,
		} :: CelebRequirements),
	}),
	table.freeze({
		Id = "gloom_lord",
		Region = "RU" :: "RU",
		Tier = 2,
		Role = "Concert" :: "Concert",
		NameKey = "CELEB_GLOOM_LORD",
		ContractPrice = 1800,
		BasePassivePerSec = 14,
		BaseConcertPayout = 500,
		BaseConcertListeners = 45,
		StudioDurationSec = 90,
		AudioAssetId = "rbxassetid://98075734483315",
		ModelName = "Celeb_GloomLord",
		Requirements = table.freeze({
			ManagerLevel = 2,
			Stage = 2,
			LightsFX = 1,
		} :: CelebRequirements),
	}),
	table.freeze({
		Id = "crazy_k1d",
		Region = "RU" :: "RU",
		Tier = 3,
		Role = "Studio" :: "Studio",
		NameKey = "CELEB_CRAZY_K1D",
		ContractPrice = 24000,
		BasePassivePerSec = 48,
		BaseConcertPayout = 1800,
		BaseConcertListeners = 90,
		StudioDurationSec = 120,
		AudioAssetId = "rbxassetid://85706517148702",
		ModelName = "Celeb_CrazyK1d",
		Requirements = table.freeze({
			ManagerLevel = 4,
			Stage = 3,
			MicSound = 2,
			LightsFX = 2,
			Promo = 2,
		} :: CelebRequirements),
	}),
	table.freeze({
		Id = "igor_kryp",
		Region = "RU" :: "RU",
		Tier = 4,
		Role = "Streaming" :: "Streaming",
		NameKey = "CELEB_IGOR_KRYP",
		ContractPrice = 220000,
		BasePassivePerSec = 160,
		BaseConcertPayout = 6000,
		BaseConcertListeners = 180,
		StudioDurationSec = 150,
		AudioAssetId = "rbxassetid://83877024745568",
		ModelName = "Celeb_IgorKryp",
		Requirements = table.freeze({
			ManagerLevel = 6,
			Stage = 4,
			MicSound = 3,
			LightsFX = 3,
			Cars = 1,
		} :: CelebRequirements),
	}),
	table.freeze({
		Id = "bratan",
		Region = "RU" :: "RU",
		Tier = 5,
		Role = "Concert" :: "Concert",
		NameKey = "CELEB_BRATAN",
		ContractPrice = 1050000,
		BasePassivePerSec = 600,
		BaseConcertPayout = 24000,
		BaseConcertListeners = 350,
		StudioDurationSec = 180,
		AudioAssetId = "rbxassetid://108612269647419",
		ModelName = "Celeb_Bratan",
		Requirements = table.freeze({
			ManagerLevel = 9,
			Stage = 5,
			MicSound = 4,
			LightsFX = 4,
			Cars = 3,
		} :: CelebRequirements),
	}),
}

local BY_ID: { [string]: CelebDef } = {}
for _, def in CELEBS do
	BY_ID[def.Id] = def
end

local CelebConfig = {
	RoleBonuses = table.freeze(ROLE_BONUSES),
	List = table.freeze(CELEBS),
	ById = table.freeze(BY_ID),
	MaxTracksPerCeleb = 5,
	StudioPassiveFactor = 0.20,
	StudioTrackBonusPerTrack = 0.15,
	ListenersCapBonus = 0.50,
	ListenersLogScale = 0.08,
	ListenersHalfPoint = 50,
}

return table.freeze(CelebConfig)
