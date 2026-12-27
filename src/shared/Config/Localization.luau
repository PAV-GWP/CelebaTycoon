--!strict

export type Lang = "RU" | "EN"

type Entry = { RU: string, EN: string }

local DICT: { [string]: Entry } = {
	-- Селебы
	CELEB_TWELVE_TWELVE = { RU = "12:12", EN = "12:12" },
	CELEB_GLOOM_LORD = { RU = "Мрачный Лорд", EN = "Gloom Lord" },
	CELEB_CRAZY_K1D = { RU = "CrazyK1d", EN = "CrazyK1d" },
	CELEB_IGOR_KRYP = { RU = "Игорь Крип", EN = "Igor Kryp" },
	CELEB_BRATAN = { RU = "BRATAN", EN = "BRATAN" },

	-- Роли
	ROLE_Concert = { RU = "Концертный (+25% шоу)", EN = "Concert (+25% show)" },
	ROLE_Streaming = { RU = "Стриминг (+30% рекл.)", EN = "Streaming (+30% ads)" },
	ROLE_Studio = { RU = "Студия (-25% время)", EN = "Studio (-25% time)" },

	-- Апгрейды
	UPGRADE_STAGE = { RU = "Сцена", EN = "Stage" },
	UPGRADE_MICSOUND = { RU = "Звук", EN = "Sound" },
	UPGRADE_LIGHTSFX = { RU = "Свет и FX", EN = "Lights & FX" },
	UPGRADE_PROMO = { RU = "Реклама", EN = "Promo" },
	UPGRADE_CARS = { RU = "Тачки", EN = "Cars" },

	-- Программы концерта
	PROGRAM_CASH = { RU = "КЭШ", EN = "CASH" },
	PROGRAM_HYPE = { RU = "ХАЙП", EN = "HYPE" },
	PROGRAM_XP = { RU = "ОПЫТ", EN = "XP" },

	-- FX-сигналы концерта
	CUE_LIGHTS = { RU = "СВЕТ!", EN = "LIGHTS!" },
	CUE_SMOKE = { RU = "ДЫМ!", EN = "SMOKE!" },
	CUE_FIRE = { RU = "ОГОНЬ!", EN = "FIRE!" },
	CUE_ENCORE = { RU = "БИС!", EN = "ENCORE!" },

	-- Уровни
	LEVEL_1 = { RU = "Уличный промоутер", EN = "Street Promoter" },
	LEVEL_2 = { RU = "Новичок сцены", EN = "Stage Rookie" },
	LEVEL_3 = { RU = "Клубный букер", EN = "Club Booker" },
	LEVEL_4 = { RU = "Хайп-агент", EN = "Hype Agent" },
	LEVEL_5 = { RU = "Тур-менеджер", EN = "Tour Manager" },
	LEVEL_6 = { RU = "Хит-продюсер", EN = "Hit Producer" },
	LEVEL_7 = { RU = "Глава лейбла", EN = "Label Boss" },
	LEVEL_8 = { RU = "Стадионный магнат", EN = "Arena Tycoon" },
	LEVEL_9 = { RU = "Легенда индустрии", EN = "Industry Legend" },
	LEVEL_10 = { RU = "Божественный менеджер", EN = "Godlike Manager" },

	-- UI вкладки и кнопки
	TAB_ARTISTS = { RU = "Артисты", EN = "Artists" },
	TAB_CAREER = { RU = "Карьера", EN = "Career" },
	TAB_VENUE = { RU = "Площадка", EN = "Venue" },
	TAB_STYLE = { RU = "Стиль", EN = "Style" },
	TAB_SHOP = { RU = "Магазин", EN = "Shop" },

	BTN_PHONE = { RU = "Телефон", EN = "Phone" },
	BTN_CLOSE = { RU = "Закрыть", EN = "Close" },
	BTN_CONCERT = { RU = "КОНЦЕРТ", EN = "CONCERT" },
	BTN_COLLECT = { RU = "КАССА", EN = "COLLECT" },
	BTN_SIGN = { RU = "Подписать", EN = "Sign" },
	BTN_CLAIM = { RU = "Забрать", EN = "Claim" },
	BTN_CLAIMED = { RU = "Получено", EN = "Claimed" },
	BTN_SETTINGS = { RU = "Настр.", EN = "Settings" },
	BTN_PR_BOOST = { RU = "Пиар-буст", EN = "PR Boost" },
	BTN_STATE_STAGE = { RU = "Сцена", EN = "Stage" },
	BTN_STATE_ADS = { RU = "Рекл.", EN = "Ads" },
	BTN_STATE_STUDIO = { RU = "Студия", EN = "Studio" },

	-- Цели онбординга
	GOAL_TRASH = { RU = "Расчисти зал", EN = "Clear the floor" },
	GOAL_MIC = {
		RU = "Поставь микрофон ($0) в Телефоне",
		EN = "Place free mic ($0) in Phone",
	},
	GOAL_FIRST_CELEB = { RU = "Подпиши 12:12 ($100)", EN = "Sign 12:12 ($100)" },
	GOAL_FIRST_CONCERT = {
		RU = "Запусти первый концерт!",
		EN = "Start your first concert!",
	},
	GOAL_NEXT_CELEB = { RU = "Следующая цель:", EN = "Next goal:" },
	GOAL_ALL_DONE = {
		RU = "Топ-лейбл собран! Качай уровни и треки",
		EN = "Top label built! Level up & drop hits",
	},

	-- Темы и магазин
	THEME_street = { RU = "Уличный", EN = "Street" },
	THEME_pop_fest = { RU = "Поп-фест", EN = "Pop Fest" },
	THEME_premium = { RU = "Премиум", EN = "Premium" },
	SHOP_NOTE = {
		RU = "В плейтесте покупки выключены (цены при релизе тянутся из Roblox Marketplace).",
		EN = "Purchases disabled in playtest (live prices come from Roblox Marketplace).",
	},

	-- Уведомления
	NOTIFY_TRACK_READY = { RU = "Новый трек вышел!", EN = "New track dropped!" },
	NOTIFY_LEVEL_UP = {
		RU = "Доступна награда уровня!",
		EN = "Level reward ready!",
	},
	NOTIFY_OFFLINE_CASH = {
		RU = "Оффлайн-доход готов!",
		EN = "Offline cash ready!",
	},
	NOTIFY_PR_BOOST = {
		RU = "Пиар-кампания проведена!",
		EN = "PR boost complete!",
	},
	NOTIFY_TRASH_CLEARED = {
		RU = "Зал чище! +$50 +10 XP",
		EN = "Floor cleared! +$50 +10 XP",
	},
}

local Localization = {}

function Localization.DetectFromLocale(localeId: string): Lang
	if string.sub(string.lower(localeId), 1, 2) == "ru" then
		return "RU"
	end
	return "EN"
end

function Localization.Get(lang: Lang, key: string): string
	local entry = DICT[key]
	if not entry then
		return key
	end
	return if lang == "RU" then entry.RU else entry.EN
end

return table.freeze(Localization)
