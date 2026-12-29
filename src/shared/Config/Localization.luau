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
	TAB_MUSIC = { RU = "Спотикайф", EN = "Spotikaif" },
	TAB_ARTISTS = { RU = "Артисты", EN = "Artists" },
	TAB_CAREER = { RU = "Карьера", EN = "Career" },
	TAB_CODEX = { RU = "Кодекс фанатов", EN = "Fan Codex" },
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
	GOAL_TRASH = { RU = "Собери оборудование", EN = "Collect stage gear" },
	GOAL_MIC = {
		RU = "Подпиши первого артиста (12:12)",
		EN = "Sign first artist (12:12)",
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
		RU = "В плейтесте покупки выключены (при релизе цены подтянутся из Roblox Marketplace).",
		EN = "Purchases disabled in playtest (live prices come from Roblox Marketplace).",
	},

	-- Пассы и продукты (ручная локализация без автоперевода)
	PASS_GOLDEN_STAGE = { RU = "Золотая сцена", EN = "Golden Stage" },
	PASS_GOLDEN_STAGE_DESC = {
		RU = "Эксклюзивная золотая отделка и блеск сцены",
		EN = "Exclusive gold trim and sparkle finish",
	},
	PASS_AUTO_COLLECT = { RU = "Авто-сбор кассы", EN = "Auto Collect" },
	PASS_AUTO_COLLECT_DESC = {
		RU = "Деньги из кассы сами летят на баланс",
		EN = "Register cash auto-collects automatically",
	},
	PASS_VIP = { RU = "VIP Менеджер", EN = "VIP Manager" },
	PASS_VIP_DESC = {
		RU = "VIP-стиль площадки и +25% к доходу",
		EN = "VIP stage style and +25% income",
	},
	PASS_AUTO_UPGRADE = { RU = "Авто-апгрейд", EN = "Auto Upgrade" },
	PASS_AUTO_UPGRADE_DESC = {
		RU = "Умная прокачка доступных улучшений",
		EN = "Smart auto-buy for affordable upgrades",
	},
	PASS_DOUBLE_INCOME = { RU = "2x Доход навсегда", EN = "2x Income Forever" },
	PASS_DOUBLE_INCOME_DESC = {
		RU = "Удваивает пассив и выплаты с концертов",
		EN = "Doubles passive and concert payouts",
	},
	PASS_MEGA_STAGE = { RU = "Мега-сцена", EN = "Mega Stage" },
	PASS_MEGA_STAGE_DESC = {
		RU = "Легендарная купольная сцена со световым кольцом",
		EN = "Legendary dome stage with glowing halo",
	},
	PROD_CASH_GRANT = { RU = "Кейс с кэшем", EN = "Cash Drop" },
	PROD_CASH_GRANT_DESC = {
		RU = "Мгновенный грант (~35% до следующей цели)",
		EN = "Instant cash grant (~35% to next goal)",
	},
	PROD_OFFLINE_DOUBLE = { RU = "x2 Оффлайн-доход", EN = "2x Offline Cash" },
	PROD_OFFLINE_DOUBLE_DESC = {
		RU = "Удвой текущую оффлайн-награду",
		EN = "Double your pending offline reward",
	},
	PROD_SERVER_HYPE = { RU = "Серверный Хайп", EN = "Server Hype" },
	PROD_SERVER_HYPE_DESC = {
		RU = "15 минут x2 дохода для всего сервера!",
		EN = "15 min 2x income for the entire server!",
	},
	SHOP_SECTION_PASSES = { RU = "ПОСТОЯННЫЕ ПАССЫ", EN = "PERMANENT PASSES" },
	SHOP_SECTION_BOOSTS = { RU = "РАЗОВЫЕ БУСТЫ", EN = "BOOSTS & DROPS" },

	-- Уведомления
	NOTIFY_TRACK_READY = {
		RU = "Запись готова! Спотикайф → Студия",
		EN = "Ready! Spotikaif → Studio",
	},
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
		RU = "Оборудование получено!",
		EN = "Gear collected!",
	},
	Trash_1 = { RU = "Старый микрофон", EN = "Vintage microphone" },
	Trash_2 = { RU = "Планшет доступен", EN = "Tablet unlocked" },
	Trash_3 = { RU = "Сценический кабель", EN = "Stage cable" },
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
