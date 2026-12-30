--!strict

-- Кодекс фанатов (Fan Codex) — 20 уникальных типа фанатов по 4 редкостям:
--   Common (60%), Rare (25%), Epic (12%), Legendary (3%)
-- Все Catalog AssetId ниже получены напрямую через публичный catalog.roblox.com (price = 0).

export type FanRarity = "Common" | "Rare" | "Epic" | "Legendary"
export type FavoriteArtist = "1212" | "GloomLord" | "CrazyK1d" | "IgorKryp" | "Bratan" | "Any"

export type FanCodexDef = {
	read Id: string,
	read NameRu: string,
	read NameEn: string,
	read Rarity: FanRarity,
	read FavoriteArtistId: FavoriteArtist,
	read MinVenueLevel: number,
	read RewardCash: number,
	read AppearancePrompt: string,
	read ShirtId: number?,
	read PantsId: number?,
	read HairId: number?,
	read HatId: number?,
	read FaceAccId: number?,
}

local RARITY_WEIGHTS: { [FanRarity]: number } = {
	Common = 60,
	Rare = 25,
	Epic = 12,
	Legendary = 3,
}

local RARITY_LABELS_RU: { [FanRarity]: string } = {
	Common = "Обычный",
	Rare = "Редкий",
	Epic = "Эпический",
	Legendary = "Легендарный",
}

local RARITY_LABELS_EN: { [FanRarity]: string } = {
	Common = "Common",
	Rare = "Rare",
	Epic = "Epic",
	Legendary = "Legendary",
}

local FANS: { FanCodexDef } = {
	-- === COMMON (8 типов, 60%) ===
	{
		Id = "street_listener",
		NameRu = "Уличный слушатель",
		NameEn = "Street Listener",
		Rarity = "Common",
		FavoriteArtistId = "Any",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Джинсовка с белым худи и чёрные джинсы",
		ShirtId = 398633584,
		PantsId = 398633812,
		HairId = 63690008,
		HatId = nil,
		FaceAccId = nil,
	},
	{
		Id = "school_fan",
		NameRu = "Школьник с района",
		NameEn = "Local Student",
		Rarity = "Common",
		FavoriteArtistId = "1212",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Куртка с гитарой, тёмные штаны, кепка",
		ShirtId = 4047884046,
		PantsId = 382538503,
		HairId = 62234425,
		HatId = 607702162,
		FaceAccId = nil,
	},
	{
		Id = "boulevard_neighbor",
		NameRu = "Сосед с бульвара",
		NameEn = "Boulevard Neighbor",
		Rarity = "Common",
		FavoriteArtistId = "Any",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Простой повседневный лук в клетчатой рубашке",
		ShirtId = 398635081,
		PantsId = 398634487,
		HairId = 376548738,
		HatId = nil,
		FaceAccId = nil,
	},
	{
		Id = "coffee_lover",
		NameRu = "Кофейный меломан",
		NameEn = "Cafe Listener",
		Rarity = "Common",
		FavoriteArtistId = "IgorKryp",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Серая куртка и светлый пастельный верх",
		ShirtId = 398634295,
		PantsId = 382537569,
		HairId = 376526888,
		HatId = nil,
		FaceAccId = nil,
	},
	{
		Id = "quiet_headphones",
		NameRu = "Тихоня в наушниках",
		NameEn = "Quiet Listener",
		Rarity = "Common",
		FavoriteArtistId = "GloomLord",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Чёрный монохром, тёмные джинсы",
		ShirtId = 607785314,
		PantsId = 382537569,
		HairId = 1103003368,
		HatId = nil,
		FaceAccId = nil,
	},
	{
		Id = "yard_fan",
		NameRu = "Фан из двора",
		NameEn = "Courtyard Regular",
		Rarity = "Common",
		FavoriteArtistId = "Bratan",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Мото-куртка и свободные штаны",
		ShirtId = 144076358,
		PantsId = 144076760,
		HairId = 62234425,
		HatId = 417457461,
		FaceAccId = nil,
	},
	{
		Id = "passerby_guest",
		NameRu = "Случайный прохожий",
		NameEn = "Passerby",
		Rarity = "Common",
		FavoriteArtistId = "Any",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Базовый повседневный образ",
		ShirtId = 3670737444,
		PantsId = 382537950,
		HairId = 63690008,
		HatId = nil,
		FaceAccId = nil,
	},
	{
		Id = "chill_student",
		NameRu = "Студент на чиле",
		NameEn = "Chill Student",
		Rarity = "Common",
		FavoriteArtistId = "CrazyK1d",
		MinVenueLevel = 1,
		RewardCash = 150,
		AppearancePrompt = "Зелёное джерси, джинсы, бини",
		ShirtId = 382538059,
		PantsId = 382537806,
		HairId = 376524487,
		HatId = nil,
		FaceAccId = nil,
	},

	-- === RARE (6 типов, 25%) ===
	{
		Id = "skater_y2k",
		NameRu = "Скейтер Y2K",
		NameEn = "Y2K Skater",
		Rarity = "Rare",
		FavoriteArtistId = "CrazyK1d",
		MinVenueLevel = 1,
		RewardCash = 600,
		AppearancePrompt = "Рваные скейт-штаны, серая Y2K кепка со звёздами",
		ShirtId = 398633584,
		PantsId = 398635338,
		HairId = 376524487,
		HatId = 124175426365994,
		FaceAccId = nil,
	},
	{
		Id = "street_blogger",
		NameRu = "Блогер с камерой",
		NameEn = "Street Vlogger",
		Rarity = "Rare",
		FavoriteArtistId = "IgorKryp",
		MinVenueLevel = 2,
		RewardCash = 600,
		AppearancePrompt = "Стильные очки и модный пиджак",
		ShirtId = 398634295,
		PantsId = 398633812,
		HairId = 9244095135,
		HatId = nil,
		FaceAccId = 16900291769,
	},
	{
		Id = "vinyl_collector",
		NameRu = "Винил-коллекционер",
		NameEn = "Vinyl Collector",
		Rarity = "Rare",
		FavoriteArtistId = "1212",
		MinVenueLevel = 2,
		RewardCash = 600,
		AppearancePrompt = "Чёрная куртка с гитарным принтом и очки",
		ShirtId = 4047884046,
		PantsId = 382537569,
		HairId = 376548738,
		HatId = nil,
		FaceAccId = 15736791518,
	},
	{
		Id = "night_photog",
		NameRu = "Уличный фотограф",
		NameEn = "Night Photographer",
		Rarity = "Rare",
		FavoriteArtistId = "GloomLord",
		MinVenueLevel = 2,
		RewardCash = 600,
		AppearancePrompt = "Тёмный уличный лук, кепка Vegas",
		ShirtId = 607785314,
		PantsId = 382538503,
		HairId = 1103003368,
		HatId = 72300662683160,
		FaceAccId = 121730727020320,
	},
	{
		Id = "indie_guitarist",
		NameRu = "Гитарист-любитель",
		NameEn = "Indie Guitarist",
		Rarity = "Rare",
		FavoriteArtistId = "1212",
		MinVenueLevel = 2,
		RewardCash = 600,
		AppearancePrompt = "Футболка с гитарой, тёмные джинсы",
		ShirtId = 4047884046,
		PantsId = 398635338,
		HairId = 2956239660,
		HatId = nil,
		FaceAccId = nil,
	},
	{
		Id = "retro_pop_fan",
		NameRu = "Ретро-поп фан",
		NameEn = "Retro Pop Fan",
		Rarity = "Rare",
		FavoriteArtistId = "IgorKryp",
		MinVenueLevel = 2,
		RewardCash = 600,
		AppearancePrompt = "Розовая кожаная кепка и очки",
		ShirtId = 4047886060,
		PantsId = 398634487,
		HairId = 9243987340,
		HatId = 102943482961300,
		FaceAccId = 15736803746,
	},

	-- === EPIC (4 типа, 12%) ===
	{
		Id = "vip_frontrow",
		NameRu = "VIP-фанат",
		NameEn = "VIP Front-Row",
		Rarity = "Epic",
		FavoriteArtistId = "Bratan",
		MinVenueLevel = 3,
		RewardCash = 2500,
		AppearancePrompt = "Стильный чёрный лук, гладкие очки",
		ShirtId = 607785314,
		PantsId = 382537569,
		HairId = 9243987340,
		HatId = nil,
		FaceAccId = 121730727020320,
	},
	{
		Id = "night_dj",
		NameRu = "Ночной диджей",
		NameEn = "Night DJ",
		Rarity = "Epic",
		FavoriteArtistId = "CrazyK1d",
		MinVenueLevel = 3,
		RewardCash = 2500,
		AppearancePrompt = "Мото-куртка, футуристичные очки",
		ShirtId = 144076358,
		PantsId = 398633812,
		HairId = 451221329,
		HatId = 128060391610490,
		FaceAccId = 16900272989,
	},
	{
		Id = "beat_producer",
		NameRu = "Битмейкер-продюсер",
		NameEn = "Beat Producer",
		Rarity = "Epic",
		FavoriteArtistId = "GloomLord",
		MinVenueLevel = 3,
		RewardCash = 2500,
		AppearancePrompt = "Чёрная кепка с шипами и теневые очки",
		ShirtId = 607785314,
		PantsId = 398635338,
		HairId = 1103003368,
		HatId = 125645496240837,
		FaceAccId = 85122850197582,
	},
	{
		Id = "tour_cosplayer",
		NameRu = "Косплеер тура",
		NameEn = "Tour Cosplayer",
		Rarity = "Epic",
		FavoriteArtistId = "Any",
		MinVenueLevel = 3,
		RewardCash = 2500,
		AppearancePrompt = "Яркий фанатский лук с крылатыми очками",
		ShirtId = 398634295,
		PantsId = 382538503,
		HairId = 9244148336,
		HatId = nil,
		FaceAccId = 84332057526149,
	},

	-- === LEGENDARY (2 типа, 3%) ===
	{
		Id = "music_critic",
		NameRu = "Музыкальный критик",
		NameEn = "Music Critic",
		Rarity = "Legendary",
		FavoriteArtistId = "Any",
		MinVenueLevel = 3,
		RewardCash = 12000,
		AppearancePrompt = "Элегантный строгий стиль, очки премиум",
		ShirtId = 607785314,
		PantsId = 382537569,
		HairId = 9243987340,
		HatId = nil,
		FaceAccId = 15736791518,
	},
	{
		Id = "golden_fan",
		NameRu = "Босс лейбла",
		NameEn = "Label Boss",
		Rarity = "Legendary",
		FavoriteArtistId = "Bratan",
		MinVenueLevel = 4,
		RewardCash = 12000,
		AppearancePrompt = "Легендарный VIP-лук, чёрная куртка и тёмные очки",
		ShirtId = 4047884046,
		PantsId = 382538503,
		HairId = 376524487,
		HatId = 48474313,
		FaceAccId = 85122850197582,
	},
}

local BY_ID: { [string]: FanCodexDef } = {}
for _, def in FANS do
	BY_ID[def.Id] = def
end

local PASSIVE_BONUS: { [FanRarity]: number } =
	{ Common = 0.01, Rare = 0.025, Epic = 0.05, Legendary = 0.10 }
local MINIMUM_HYPE: { [FanRarity]: number } = { Common = 1, Rare = 1.6, Epic = 2, Legendary = 2.4 }

local function passiveBonus(claimed: { [string]: boolean }): number
	local bonus = 0
	for id, got in claimed do
		local def = BY_ID[id]
		if got and def then
			bonus += PASSIVE_BONUS[def.Rarity]
		end
	end
	return bonus
end

-- Derived from permanent claims, so reconnects cannot stack a set twice.
local function collections(claimed:{[string]:boolean})
 local sets={}
 local active=0
 for _,rarity in {"Common","Rare","Epic","Legendary"} do
  local count,total=0,0
  for _,card in FANS do
   if card.Rarity==rarity then
    total+=1
    if claimed[card.Id] then
        count+=1
    end
   end
  end
  if count==total and total>0 then
      active+=1
  end
  table.insert(sets,{Name=rarity,Count=count,Total=total})
 end
 return sets,1+active*.005
end

local FanCodexConfig = {
	PassiveBonus = passiveBonus,
    Collections=collections,
	MinimumHype = table.freeze(MINIMUM_HYPE),
	List = table.freeze(FANS),
	ById = table.freeze(BY_ID),
	RarityWeights = table.freeze(RARITY_WEIGHTS),
	RarityLabelsRu = table.freeze(RARITY_LABELS_RU),
	RarityLabelsEn = table.freeze(RARITY_LABELS_EN),
}

return table.freeze(FanCodexConfig)
