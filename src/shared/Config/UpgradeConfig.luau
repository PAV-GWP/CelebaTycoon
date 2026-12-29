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
		StartLevel = 0, -- Первый комплект бесплатен после найма 12:12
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

export type Visual = {
	read Branch: UpgradeId,
	read Level: number,
	read DisplayName: string,
	read NameEn: string,
	read Description: string,
	read AssetKey: string,
}

local visuals: { [UpgradeId]: { Visual } } =
	{ Stage = {}, MicSound = {}, Promo = {}, LightsFX = {}, Cars = {} }
local function add(id: UpgradeId, ru: string, en: string, description: string)
	local list = visuals[id]
	local level = #list + 1
	local entry: Visual = {
		Branch = id,
		Level = level,
		DisplayName = ru,
		NameEn = en,
		Description = description,
		AssetKey = (if id == "Cars" then "Car" else id) .. "_" .. level,
	}
	table.freeze(entry)
	table.insert(list, entry)
end
add(
	"Stage",
	"Дворовый старт",
	"Backyard debut",
	"Деревянные поддоны и забор"
)
add(
	"Stage",
	"Городской лофт",
	"City loft",
	"Чёрный подиум и кирпичные столбы"
)
add(
	"Stage",
	"Клубная площадка",
	"Club stage",
	"Решётчатая ферма с крышей"
)
add(
	"Stage",
	"Фестивальная арена",
	"Festival arena",
	"LED-стена с боковыми экранами и фан-барьерами"
)
add(
	"Stage",
	"Мега-Стадион",
	"Mega stadium",
	"Световое кольцо и VIP-ограждение"
)
add(
	"MicSound",
	"Колонки и стойка",
	"Speakers & mic",
	"Две колонки и стойка микрофона"
)
add(
	"MicSound",
	"Сабвуферы",
	"Subwoofers",
	"Двойные стеки и четыре монитора"
)
add(
	"MicSound",
	"Звуковые башни",
	"Speaker towers",
	"Боковые башни с решётками"
)
add(
	"MicSound",
	"Подвесные массивы",
	"Line arrays",
	"Подвесные колонки и DJ-пульт"
)
add(
	"MicSound",
	"Стадионный звук",
	"Stadium sound",
	"Двойные массивы и стена сабвуферов"
)
add(
	"Promo",
	"Касса и штендер",
	"Ticket booth",
	"Деревянная касса с витриной и штендером"
)
add(
	"Promo",
	"Неоновая афиша",
	"Neon poster",
	"Светящийся козырёк и стенд артиста"
)
add(
	"Promo",
	"Цифровой тотем",
	"Digital billboard",
	"Высокое табло с данными артиста"
)
add("Promo", "VIP-арка", "VIP arch", "Световая арка с флагами")
add(
	"Promo",
	"LED-портал",
	"LED portal",
	"Входное табло с именем артиста"
)
add(
	"LightsFX",
	"Прожекторы",
	"Stage lights",
	"Три тёплых прожектора и гирлянды"
)
add(
	"LightsFX",
	"Поворотный свет",
	"Moving heads",
	"Вращающиеся прожекторы на балке"
)
add(
	"LightsFX",
	"Дым-машины",
	"Smoke jets",
	"Четыре струи дыма и стробоскопы"
)
add(
	"LightsFX",
	"Фонтаны искр",
	"Spark fountains",
	"Четыре фонтана золотых искр"
)
add(
	"LightsFX",
	"Огненные струи",
	"Flame jets",
	"Огонь, лазеры и пушки конфетти"
)
add("Cars", "VIP-парковка", "VIP parking", "Шлагбаум и бизнес-седан")
add("Cars", "Спорткупе", "Sports coupe", "Купе с подсветкой дисков")
add("Cars", "Гиперкар", "Hypercar", "Флагманское VIP-авто")
for id, list in visuals do
	assert(#list == UPGRADES[id].MaxLevel)
	table.freeze(list)
end

local m, p, l, c = visuals.MicSound, visuals.Promo, visuals.LightsFX, visuals.Cars
-- Indexed by the stage being purchased. Completion of stage five has no purchase.
local requirements: { [number]: { Visual } } = {
	[2] = { m[1], p[1], l[1] },
	[3] = { m[2], p[2], l[2] },
	[4] = { m[3], p[3], c[1], l[3] },
	[5] = { m[4], p[4], c[2], l[4] },
}
for _, list in requirements do
	table.freeze(list)
end
local final = { m[5], c[3], p[5], l[5] }
table.freeze(final)

local function stageStatus(levels: { [string]: number })
	local stage = levels.Stage
	local targets = requirements[stage + 1] or final
	local count = 0
	local limits: { [string]: number } = {}
	local nextItem: Visual? = nil
	local cost = math.huge
	for _, target in targets do
		local id = target.Branch
		limits[id] = target.Level
		local current = levels[id] or 0
		if current >= target.Level then
			count += 1
		else
			local price = UPGRADES[id].Prices[current + 1]
			if price < cost then
				cost = price
				nextItem = visuals[id][current + 1]
			end
		end
	end
	local complete = count == #targets
	if complete then
		nextItem = visuals.Stage[stage + 1]
	end
	return {
		Targets = targets,
		Limits = limits,
		Count = count,
		Total = #targets,
		Complete = complete,
		MaxArena = stage == UPGRADES.Stage.MaxLevel and complete,
		NextItem = nextItem,
	}
end

local UpgradeConfig = {
	Visuals = table.freeze(visuals),
	StageRequirements = table.freeze(requirements),
	FinalRequirements = final,
	StageStatus = stageStatus,
	Order = table.freeze(ORDER),
	ById = table.freeze(UPGRADES),
	DefaultTapBonusPerCue = 0.05, -- если LightsFX = 0
}

return table.freeze(UpgradeConfig)
