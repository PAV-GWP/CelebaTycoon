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

export type FallbackStyleId = "1212" | "GloomLord" | "CrazyK1d" | "IgorKryp" | "Bratan"

export type CelebAppearance = {
	read SkinColor: { number },
	read Torso: { number },
	read Arms: { number },
	read Legs: { number },
	read Hair: { number },
	read Accent: { number },
	read ShirtId: number?,
	read PantsId: number?,
	read HairIds: { number }?,
	read AccessoryIds: { number }?,
	read FaceId: number?,
	read FallbackStyle: FallbackStyleId,
}

export type CelebDef = {
	read Id: string,
	read Region: "RU" | "EN",
	read Tier: number,
	read Role: CelebRole,
	read NameKey: string,
 read Color: {number}?,
	read ContractPrice: number,
	read BasePassivePerSec: number,
	read BaseArtistTicket: number,
	read BaseConcertListeners: number,
	read StudioDurationSec: number,
	read BPM: number?,
	read BeatOffset: number,
	read Accents: {number},
	read VerificationStatus: string,
	read AudioAssetId: string,
	read ModelName: string,
	read CustomAssetName: string,
	read AvatarUserId: number?,
	read Requirements: CelebRequirements,
	read Appearance: CelebAppearance,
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

-- 5 оригинальных вымышленных артистов с приоритетной схемой R15-образов:
--   1) ReplicatedStorage/CustomAssets/Artists/<CustomAssetName>
--   2) AvatarUserId / Appearance Catalog IDs (опционально)
--   3) Умный R15-силуэт (FallbackStyle) через CreateHumanoidModelFromDescriptionAsync
local CELEBS: { CelebDef } = {
	table.freeze({
		Id = "twelve_twelve",
		Region = "RU" :: "RU",
		Tier = 1,
		Role = "Streaming" :: "Streaming",
		NameKey = "CELEB_TWELVE_TWELVE",
		ContractPrice = 100,
		BasePassivePerSec = 1,
		BaseArtistTicket = 11,
		BaseConcertListeners = 20,
		StudioDurationSec = 45,
		AudioAssetId = "rbxassetid://94247625090140",
		ModelName = "Celeb_TwelveTwelve",
		CustomAssetName = "1212" :: "1212",
		AvatarUserId = nil,
		BPM = 129.75, BeatOffset = 0.084,
		Accents = table.freeze({2,2,3,2,3}),
		VerificationStatus = "CALIBRATED_ESTIMATE",
		Requirements = table.freeze({
			ManagerLevel = 1,
			Stage = 1,
		} :: CelebRequirements),
		-- Бледный тон, тёмный пучок + пряди, чёрные авиаторы, чёрная куртка и бордовый ворот
		Appearance = table.freeze({
			SkinColor = table.freeze({ 240, 222, 212 }),
			Torso = table.freeze({ 22, 22, 28 }),
			Arms = table.freeze({ 22, 22, 28 }),
			Legs = table.freeze({ 18, 18, 22 }),
			Hair = table.freeze({ 18, 16, 20 }),
			Accent = table.freeze({ 118, 26, 36 }),
			ShirtId = 4047884046, -- Guitar Tee with Black Jacket (free verified)
			PantsId = 382537569, -- Black Jeans (free verified)
			AccessoryIds = table.freeze({ 15736791518 }), -- Black Sunglasses (free verified)
			FallbackStyle = "1212" :: "1212",
		} :: CelebAppearance),
	}),
	table.freeze({
		Id = "gloom_lord",
		Region = "RU" :: "RU",
		Tier = 2,
		Role = "Concert" :: "Concert",
		NameKey = "CELEB_GLOOM_LORD",
		ContractPrice = 250,
		BasePassivePerSec = 1.03,
		BaseArtistTicket = 11.5,
		BaseConcertListeners = 45,
		StudioDurationSec = 60,
		AudioAssetId = "rbxassetid://98075734483315",
		ModelName = "Celeb_GloomLord",
		CustomAssetName = "GloomLord" :: "GloomLord",
		AvatarUserId = nil,
		BPM = 76.25, BeatOffset = 0.559,
		Accents = table.freeze({2,1,1,2,1}),
		VerificationStatus = "CALIBRATED_ESTIMATE",
		Requirements = table.freeze({
			ManagerLevel = 2,
			Stage = 2,
			LightsFX = 1,
		} :: CelebRequirements),
		-- Бледный тон, тёмное каре, полностью чёрный длинный плащ/силуэт
		Appearance = table.freeze({
			SkinColor = table.freeze({ 238, 226, 220 }),
			Torso = table.freeze({ 14, 14, 18 }),
			Arms = table.freeze({ 14, 14, 18 }),
			Legs = table.freeze({ 12, 12, 16 }),
			Hair = table.freeze({ 16, 14, 18 }),
			Accent = table.freeze({ 126, 92, 188 }),
			ShirtId = 607785314, -- ROBLOX Jacket (free verified)
			PantsId = 382537569, -- Black Jeans (free verified)
			FallbackStyle = "GloomLord" :: "GloomLord",
		} :: CelebAppearance),
	}),
	table.freeze({
		Id = "crazy_k1d",
		Region = "RU" :: "RU",
		Tier = 3,
		Role = "Studio" :: "Studio",
		NameKey = "CELEB_CRAZY_K1D",
		ContractPrice = 1100,
		BasePassivePerSec = 1.06,
		BaseArtistTicket = 12,
		BaseConcertListeners = 90,
		StudioDurationSec = 75,
		AudioAssetId = "rbxassetid://85706517148702",
		ModelName = "Celeb_CrazyK1d",
		CustomAssetName = "CrazyK1d" :: "CrazyK1d",
		AvatarUserId = nil,
		BPM = 98.25, BeatOffset = 0.572,
		Accents = table.freeze({1,2,1,1,2}),
		VerificationStatus = "CALIBRATED_ESTIMATE",
		Requirements = table.freeze({
			ManagerLevel = 4,
			Stage = 3,
			MicSound = 2,
			LightsFX = 2,
			Promo = 2,
		} :: CelebRequirements),
		-- Растрёпанный блонд, чёрная кепка козырьком назад, тёмно-серое оверсайз-худи, чёрные штаны
		Appearance = table.freeze({
			SkinColor = table.freeze({ 242, 214, 194 }),
			Torso = table.freeze({ 48, 50, 56 }),
			Arms = table.freeze({ 48, 50, 56 }),
			Legs = table.freeze({ 18, 18, 22 }),
			Hair = table.freeze({ 232, 212, 148 }),
			Accent = table.freeze({ 238, 238, 242 }),
			ShirtId = 398633584, -- Denim Jacket with White Hoodie (free verified)
			PantsId = 398635338, -- Ripped Skater Pants (free verified)
			HairIds = table.freeze({ 376524487 }), -- Blonde Spiked Hair (free verified)
			FallbackStyle = "CrazyK1d" :: "CrazyK1d",
		} :: CelebAppearance),
	}),
	table.freeze({
		Id = "igor_kryp",
		Region = "RU" :: "RU",
		Tier = 4,
		Role = "Streaming" :: "Streaming",
		NameKey = "CELEB_IGOR_KRYP",
		ContractPrice = 9500,
		BasePassivePerSec = 1.09,
		BaseArtistTicket = 13,
		BaseConcertListeners = 180,
		StudioDurationSec = 90,
		AudioAssetId = "rbxassetid://83877024745568",
		ModelName = "Celeb_IgorKryp",
		CustomAssetName = "IgorKryp" :: "IgorKryp",
		AvatarUserId = nil,
		BPM = 87, BeatOffset = 0.489,
		Accents = table.freeze({2,1,2,1,1,1}),
		VerificationStatus = "CALIBRATED_ESTIMATE",
		Requirements = table.freeze({
			ManagerLevel = 6,
			Stage = 4,
			MicSound = 3,
			LightsFX = 3,
			Cars = 1,
		} :: CelebRequirements),
		-- Кудрявый блонд, чёрные квадратные очки, чёрный кожаный бомбер
		Appearance = table.freeze({
			SkinColor = table.freeze({ 236, 200, 174 }),
			Torso = table.freeze({ 24, 24, 30 }),
			Arms = table.freeze({ 24, 24, 30 }),
			Legs = table.freeze({ 20, 22, 28 }),
			Hair = table.freeze({ 222, 194, 118 }),
			Accent = table.freeze({ 142, 152, 168 }),
			ShirtId = 607785314, -- ROBLOX Jacket (free verified)
			PantsId = 382538503, -- Black Jeans with Sneakers (free verified)
			HairIds = table.freeze({ 9243987340 }), -- Short and Sleek Blonde (free verified)
			AccessoryIds = table.freeze({ 121730727020320 }), -- Sleek Sunglasses (free verified)
			FallbackStyle = "IgorKryp" :: "IgorKryp",
		} :: CelebAppearance),
	}),
	table.freeze({
		Id = "bratan",
		Region = "RU" :: "RU",
		Tier = 5,
		Role = "Concert" :: "Concert",
		NameKey = "CELEB_BRATAN",
		ContractPrice = 20000,
		BasePassivePerSec = 1.12,
		BaseArtistTicket = 14,
		BaseConcertListeners = 350,
		StudioDurationSec = 90,
		AudioAssetId = "rbxassetid://108612269647419",
		ModelName = "Celeb_Bratan",
		CustomAssetName = "Bratan" :: "Bratan",
		AvatarUserId = nil,
		BPM = 113, BeatOffset = 0.077,
		Accents = table.freeze({2,1,2,2,1,2}),
		VerificationStatus = "CALIBRATED_ESTIMATE",
		Requirements = table.freeze({
			ManagerLevel = 9,
			Stage = 5,
			MicSound = 4,
			LightsFX = 4,
			Cars = 3,
		} :: CelebRequirements),
		-- Короткая стрижка (buzzcut), чёрная дутая жилетка поверх чёрного худи и белой футболки
		Appearance = table.freeze({
			SkinColor = table.freeze({ 226, 188, 160 }),
			Torso = table.freeze({ 20, 20, 26 }),
			Arms = table.freeze({ 26, 26, 32 }),
			Legs = table.freeze({ 18, 18, 22 }),
			Hair = table.freeze({ 48, 36, 28 }),
			Accent = table.freeze({ 242, 242, 246 }),
			ShirtId = 144076358, -- Blue and Black Motorcycle Shirt (free verified)
			PantsId = 382537569, -- Black Jeans (free verified)
			FallbackStyle = "Bratan" :: "Bratan",
		} :: CelebAppearance),
	}),
}

-- Add a new artist by putting an R15 model under CustomAssets/Artists/<Id>
-- and adding one record here. No fabricated artist is included.
local EXTRA_ARTISTS: {any} = {
 -- {Id="new_artist",Name="Artist",Tier=6,Role="Concert",Price=150000,StageReq=6,Ticket=15,BaseStream=1.15,BaseListeners=450,AudioId="",Color={80,160,230}},
}
for _,row in EXTRA_ARTISTS do
 local color=row.Color or {80,160,230}
 local appearance=table.freeze({SkinColor={220,180,158},Torso=color,Arms=color,Legs={24,24,30},Hair={42,38,34},Accent=color,FallbackStyle="1212"})
 table.insert(CELEBS,table.freeze({Id=row.Id,Region=row.Region or "RU",Tier=row.Tier,Role=row.Role,
  NameKey=row.Name,ContractPrice=row.Price,Requirements=table.freeze({ManagerLevel=row.ManagerLevel or 1,Stage=row.StageReq}),
  BaseArtistTicket=row.Ticket,BasePassivePerSec=row.BaseStream,BaseConcertListeners=row.BaseListeners or 100*row.Tier,
  StudioDurationSec=row.StudioDurationSec or 90,AudioAssetId=row.AudioId or "",ModelName="Celeb_"..row.Id,
  BPM=nil,BeatOffset=0,Accents=table.freeze({2,2,1,2}),VerificationStatus="TECHNICAL_PRESET",
  CustomAssetName=row.Id,Appearance=appearance,Color=color}) :: any)
end
local ORDER: {string}={}
local future: {any}={}
for tier=6,10 do table.insert(future,table.freeze({Tier=tier,StageReq=6+(tier-6)*2,ComingSoon=true})) end
local BY_ID: { [string]: CelebDef } = {}
for _, def in CELEBS do
	assert(BY_ID[def.Id]==nil,"Duplicate artist id: "..def.Id)
	BY_ID[def.Id] = def
 table.insert(ORDER,def.Id)
end

local CelebConfig = {
	RoleBonuses = table.freeze(ROLE_BONUSES),
	List = table.freeze(CELEBS),
	ById = table.freeze(BY_ID),
	MaxTracksPerCeleb = 5,
 TracksPerArtist=5,
 Order=table.freeze(ORDER),
 FutureTiers=table.freeze(future),
	StudioTrackBonusPerTrack = 0.15,
	ListenersCapBonus = 0.50,
	ListenersLogScale = 0.08,
	ListenersHalfPoint = 50,
}

return table.freeze(CelebConfig)
