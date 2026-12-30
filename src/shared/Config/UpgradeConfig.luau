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
		MaxLevel = 15,
		StartLevel = 1,
		Prices = table.freeze({ 0, 450, 2200, 9500, 40000, 160000, 650000, 2600000, 10000000, 40000000, 160000000, 650000000, 2500000000, 10000000000, 45000000000 }),
		BonusByLevel = table.freeze({ 0,0.12,0.13,0.14,0.18,0.26,0.4,0.55,0.6,0.65,0.7,0.75,0.8,0.89,0.9 }),
		EffectKind = "ConcertBonus" :: "ConcertBonus",
	}),
	MicSound = table.freeze({
		Id = "MicSound" :: "MicSound",
		NameKey = "UPGRADE_MICSOUND",
		MaxLevel = 15,
		StartLevel = 0, -- Первый комплект бесплатен после найма 12:12
		Prices = table.freeze({ 0, 202, 990, 4275, 18000, 72000, 292500, 650000, 4500000, 18000000, 72000000, 292500000, 1125000000, 4500000000, 24750000000 }),
		BonusByLevel = table.freeze({ 0, 0.03, 0.06, 0.09, 0.12, 0.15, 0.18, 0.21, 0.24, 0.27, 0.3, 0.33, 0.36, 0.39, 0.42 }),
		EffectKind = "PassiveBonus" :: "PassiveBonus",
	}),
	LightsFX = table.freeze({
		Id = "LightsFX" :: "LightsFX",
		NameKey = "UPGRADE_LIGHTSFX",
		MaxLevel = 15,
		StartLevel = 0,
		Prices = table.freeze({ 157, 157, 770, 5225, 14000, 56000, 227500, 650000, 3500000, 14000000, 56000000, 227500000, 875000000, 3500000000, 24750000000 }),
		BonusByLevel = table.freeze({ 0.05, 0.08, 0.11, 0.13, 0.15, 0.165, 0.180, 0.195, 0.210, 0.225, 0.240, 0.255, 0.270, 0.285, 0.300 }),
		EffectKind = "TapBonusPerCue" :: "TapBonusPerCue",
	}),
	Promo = table.freeze({
		Id = "Promo" :: "Promo",
		NameKey = "UPGRADE_PROMO",
		MaxLevel = 15,
		StartLevel = 0,
		Prices = table.freeze({ 113, 113, 550, 5225, 10000, 40000, 162500, 650000, 2500000, 10000000, 40000000, 162500000, 625000000, 2500000000, 24750000000 }),
		BonusByLevel = table.freeze({ 0.10, 0.20, 0.30, 0.40, 0.50, 0.580, 0.660, 0.740, 0.820, 0.900, 0.980, 1.060, 1.140, 1.220, 1.300 }),
		EffectKind = "XpBonus" :: "XpBonus",
	}),
	Cars = table.freeze({
		Id = "Cars" :: "Cars",
		NameKey = "UPGRADE_CARS",
		MaxLevel = 8,
		StartLevel = 0,
		Prices = table.freeze({ 1100, 5225, 20000, 80000, 1300000, 20000000, 325000000, 5000000000 }),
		BonusByLevel = table.freeze({ 0.15, 0.30, 0.45, 0.60, 0.75, 0.90, 1.05, 1.20 }),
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
	"Двор и коробка",
	"Street debut",
	"Деревянные поддоны и забор"
)
add(
	"Stage",
	"Уличный лофт",
	"Street loft",
	"Чёрный подиум и кирпичные столбы"
)
add(
	"Stage",
	"Гаражный рейв",
	"Garage rave",
	"Решётчатая ферма с крышей"
)
add(
	"Stage",
	"Клубный блок",
	"Club block",
	"LED-стена с боковыми экранами и фан-барьерами"
)
add(
	"Stage",
	"Неоновый павильон",
	"Neon pavilion",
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
add("Stage","Крыша мегаполиса","Metropolis rooftop","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 6","Sound system 6","Комплект оборудования этапа 6")
add("Promo","Промо-комплекс 6","Promo compound 6","Комплект оборудования этапа 6")
add("LightsFX","Световое шоу 6","Lighting rig 6","Комплект оборудования этапа 6")
add("Stage","Летний фестиваль","Summer festival","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 7","Sound system 7","Комплект оборудования этапа 7")
add("Promo","Промо-комплекс 7","Promo compound 7","Комплект оборудования этапа 7")
add("LightsFX","Световое шоу 7","Lighting rig 7","Комплект оборудования этапа 7")
add("Stage","Большая арена","Grand arena","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 8","Sound system 8","Комплект оборудования этапа 8")
add("Promo","Промо-комплекс 8","Promo compound 8","Комплект оборудования этапа 8")
add("LightsFX","Световое шоу 8","Lighting rig 8","Комплект оборудования этапа 8")
add("Stage","Главная сцена","Main stage","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 9","Sound system 9","Комплект оборудования этапа 9")
add("Promo","Промо-комплекс 9","Promo compound 9","Комплект оборудования этапа 9")
add("LightsFX","Световое шоу 9","Lighting rig 9","Комплект оборудования этапа 9")
add("Stage","Городской стадион","City stadium","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 10","Sound system 10","Комплект оборудования этапа 10")
add("Promo","Промо-комплекс 10","Promo compound 10","Комплект оборудования этапа 10")
add("LightsFX","Световое шоу 10","Lighting rig 10","Комплект оборудования этапа 10")
add("Stage","Олимпийский колизей","Olympic coliseum","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 11","Sound system 11","Комплект оборудования этапа 11")
add("Promo","Промо-комплекс 11","Promo compound 11","Комплект оборудования этапа 11")
add("LightsFX","Световое шоу 11","Lighting rig 11","Комплект оборудования этапа 11")
add("Stage","Мега-стадион магната","Tycoon mega stadium","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 12","Sound system 12","Комплект оборудования этапа 12")
add("Promo","Промо-комплекс 12","Promo compound 12","Комплект оборудования этапа 12")
add("LightsFX","Световое шоу 12","Lighting rig 12","Комплект оборудования этапа 12")
add("Stage","Кибер-арена 2077","Cyber arena 2077","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 13","Sound system 13","Комплект оборудования этапа 13")
add("Promo","Промо-комплекс 13","Promo compound 13","Комплект оборудования этапа 13")
add("LightsFX","Световое шоу 13","Lighting rig 13","Комплект оборудования этапа 13")
add("Stage","Небесная цитадель","Sky citadel","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 14","Sound system 14","Комплект оборудования этапа 14")
add("Promo","Промо-комплекс 14","Promo compound 14","Комплект оборудования этапа 14")
add("LightsFX","Световое шоу 14","Lighting rig 14","Комплект оборудования этапа 14")
add("Stage","МИРОВОЙ ТУР — ГАЛАКТИКА ★","WORLD TOUR — GALAXY ★","Новая эпоха · расширение арены и шоу")
add("MicSound","Аудиосистема 15","Sound system 15","Комплект оборудования этапа 15")
add("Promo","Промо-комплекс 15","Promo compound 15","Комплект оборудования этапа 15")
add("LightsFX","Световое шоу 15","Lighting rig 15","Комплект оборудования этапа 15")
add("Cars","Купе «Закат»","Sunset Coupe","Дополнительное место на VIP-парковке")
add("Cars","Трековый спорткар","Track Special","Открывает верхний ярус автогалереи")
add("Cars","Кабриолет «Ривьера»","Riviera Roadster","Второй подиум на верхнем ярусе")
add("Cars","Гиперкар «Пульсар»","Pulsar Hypercar","Неоновый гиперкар на третьем подиуме")
add("Cars","Лимузин магната","Magnate Limousine","Финальный ярус VIP-коллекции")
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
requirements[6]={m[5],c[3],p[5],l[5]}
for stage=7,15 do
 local n=stage-1
 requirements[stage]={m[n],p[n],l[n],c[math.floor(n/2)+1]}
end
for _, list in requirements do
	table.freeze(list)
end
local final = { m[15], p[15], l[15], c[8] }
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

-- Normalized royalty per second for one mature, unpromoted track.
-- The last venue uses its own price (no fictitious Stage 16).
local allocation={ 0.0028,0.0021,0.00088,0.00037,0.00031,0.00025,0.00021,0.00019,0.000118,0.000112,0.000095,0.000085,0.000065,0.000055,0.00008 }
local function StageIncome(level:number):number
 local n=math.clamp(math.floor(level),1,15)
 return UPGRADES.Stage.Prices[math.min(n+1,15)]*allocation[n]
end
local function StageXP(level:number):number return math.max(1,math.floor(1.46^math.max(0,level-5)+.5)) end
local UpgradeConfig = {
 MaxStage=15, StageIncome=StageIncome, StageXP=StageXP,
	Visuals = table.freeze(visuals),
	StageRequirements = table.freeze(requirements),
	FinalRequirements = final,
	StageStatus = stageStatus,
	Order = table.freeze(ORDER),
	ById = table.freeze(UPGRADES),
	DefaultTapBonusPerCue = 0.05, -- если LightsFX = 0
}

return table.freeze(UpgradeConfig)
