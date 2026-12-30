--!strict

export type LevelDef = {
	read Level: number,
	read TitleKey: string,
 read TitleRu: string?,
 read TitleEn: string?,
	read XpRequired: number,
	read OfflineCapHours: number,
	read PassiveBonus: number,
	read ConcertBonus: number,
	read GlobalBonus: number,
	read StudioSpeedBonus: number, -- доля сокращения времени (0.15 = -15%)
	read UnlockThemeId: string?,
	read CashReward: number,
}

-- Пересчитанная кривая XP: 9-й уровень достигается синхронно с деньгами на BRATAN (~45–60 мин),
-- без пустой стены из 70 одинаковых концертов.
local LEVELS: { LevelDef } = {
	table.freeze({
		Level = 1,
		TitleKey = "LEVEL_1",
		XpRequired = 0,
		OfflineCapHours = 1,
		PassiveBonus = 0,
		ConcertBonus = 0,
		GlobalBonus = 0,
		StudioSpeedBonus = 0,
		UnlockThemeId = nil,
		CashReward = 0,
	}),
	table.freeze({
		Level = 2,
		TitleKey = "LEVEL_2",
		XpRequired = 120,
		OfflineCapHours = 2,
		PassiveBonus = 0,
		ConcertBonus = 0,
		GlobalBonus = 0,
		StudioSpeedBonus = 0,
		UnlockThemeId = nil,
		CashReward = 150,
	}),
	table.freeze({
		Level = 3,
		TitleKey = "LEVEL_3",
		XpRequired = 400,
		OfflineCapHours = 2,
		PassiveBonus = 0.10,
		ConcertBonus = 0,
		GlobalBonus = 0,
		StudioSpeedBonus = 0,
		UnlockThemeId = nil,
		CashReward = 350,
	}),
	table.freeze({
		Level = 4,
		TitleKey = "LEVEL_4",
		XpRequired = 900,
		OfflineCapHours = 3,
		PassiveBonus = 0.10,
		ConcertBonus = 0,
		GlobalBonus = 0,
		StudioSpeedBonus = 0.15,
		UnlockThemeId = nil,
		CashReward = 350,
	}),
	table.freeze({
		Level = 5,
		TitleKey = "LEVEL_5",
		XpRequired = 1650,
		OfflineCapHours = 3,
		PassiveBonus = 0.10,
		ConcertBonus = 0.15,
		GlobalBonus = 0,
		StudioSpeedBonus = 0.15,
		UnlockThemeId = "pop_fest",
		CashReward = 500,
	}),
	table.freeze({
		Level = 6,
		TitleKey = "LEVEL_6",
		XpRequired = 2600,
		OfflineCapHours = 4,
		PassiveBonus = 0.10,
		ConcertBonus = 0.15,
		GlobalBonus = 0,
		StudioSpeedBonus = 0.15,
		UnlockThemeId = nil,
		CashReward = 700,
	}),
	table.freeze({
		Level = 7,
		TitleKey = "LEVEL_7",
		XpRequired = 3800,
		OfflineCapHours = 4,
		PassiveBonus = 0.10,
		ConcertBonus = 0.15,
		GlobalBonus = 0.15,
		StudioSpeedBonus = 0.15,
		UnlockThemeId = nil,
		CashReward = 1100,
	}),
	table.freeze({
		Level = 8,
		TitleKey = "LEVEL_8",
		XpRequired = 5200,
		OfflineCapHours = 5,
		PassiveBonus = 0.10,
		ConcertBonus = 0.15,
		GlobalBonus = 0.15,
		StudioSpeedBonus = 0.25,
		UnlockThemeId = "premium",
		CashReward = 1600,
	}),
	table.freeze({
		Level = 9,
		TitleKey = "LEVEL_9",
		XpRequired = 6800,
		OfflineCapHours = 5,
		PassiveBonus = 0.10,
		ConcertBonus = 0.15,
		GlobalBonus = 0.15,
		StudioSpeedBonus = 0.25,
		UnlockThemeId = nil,
		CashReward = 2200,
	}),
	table.freeze({
		Level = 10,
		TitleKey = "LEVEL_10",
		XpRequired = 9200,
		OfflineCapHours = 6,
		PassiveBonus = 0.10,
		ConcertBonus = 0.15,
		GlobalBonus = 0.25,
		StudioSpeedBonus = 0.25,
		UnlockThemeId = nil,
		CashReward = 3000,
	}),
}

local titles={"Продюсер тура","Маэстро эфира","Хозяин клубов","Звёздный продюсер","Король фестиваля","Мастер стадионов","Магнат лейбла","Мировой продюсер","Архитектор шоу","Икона индустрии","Лидер хит-парадов","Голос мегаполиса","Легенда сцены","Гранд-продюсер","Мастер мировых туров","Владелец мегастадионов","Кумир миллионов","Маэстро галактики","Великий магнат","Император музыки"}
for level=11,30 do
 local n=level-10
 table.insert(LEVELS,table.freeze({
 Level=level,TitleKey="LEVEL_"..level,TitleRu=titles[n],TitleEn="Music Mogul "..level,
 XpRequired=math.floor(9200*1.27^n/100+.5)*100,
 OfflineCapHours=math.min(12,6+math.floor(n/3)),PassiveBonus=.10+n*.025,
 ConcertBonus=.15+n*.03,GlobalBonus=.25+n*.025,StudioSpeedBonus=math.min(.50,.25+n*.0125),
 UnlockThemeId=nil,CashReward=math.floor(3000*1.48^n/100+.5)*100
 }))
end
local LevelConfig = {
	MaxLevel = #LEVELS,
	List = table.freeze(LEVELS),
}

return table.freeze(LevelConfig)
