--!strict
local LocalizationService = game:GetService("LocalizationService")
local Signs = {}
local Entry = {
	{
		Key = "HallOfFame",
		Source = "HALL OF FAME",
		Values = { ["en-us"] = "HALL OF FAME", ["ru-ru"] = "ЗАЛ СЛАВЫ" },
	},
	{ Key = "TopFans", Source = "TOP FANS", Values = {
		["en-us"] = "TOP FANS",
		["ru-ru"] = "ТОП ХАЙП",
	} },
	{ Key = "Fans", Source = "FANS", Values = { ["en-us"] = "FANS", ["ru-ru"] = "ФАНАТЫ" } },
	{
		Key = "TopShows",
		Source = "TOP SHOWS",
		Values = { ["en-us"] = "TOP SHOWS", ["ru-ru"] = "ТОП ПО ШОУ" },
	},
	{ Key = "Shows", Source = "SHOWS", Values = { ["en-us"] = "SHOWS", ["ru-ru"] = "ШОУ" } },
	{
		Key = "TopEarnings",
		Source = "TOP EARNERS",
		Values = { ["en-us"] = "TOP EARNERS", ["ru-ru"] = "ТОП МЕНЕДЖЕРЫ" },
	},
	{ Key = "Earnings", Source = "EARNINGS", Values = {
		["en-us"] = "EARNINGS",
		["ru-ru"] = "ДОХОД",
	} },
	{
		Key = "BestCrowd",
		Source = "BEST CROWD",
		Values = { ["en-us"] = "BEST CROWD", ["ru-ru"] = "РЕКОРД ЗРИТЕЛЕЙ" },
	},
	{
		Key = "Attendance",
		Source = "ATTENDANCE",
		Values = { ["en-us"] = "ATTENDANCE", ["ru-ru"] = "ЗРИТЕЛИ" },
	},
	{
		Key = "ServerRank",
		Source = "SERVER RANKING",
		Values = { ["en-us"] = "SERVER RANKING", ["ru-ru"] = "РЕЙТИНГ СЕРВЕРА" },
	},
	{
		Key = "CityLights",
		Source = "CITY LIGHTS",
		Values = { ["en-us"] = "CITY LIGHTS", ["ru-ru"] = "СВЕТ ДЛЯ ГОРОДА" },
	},
	{
		Key = "Support",
		Source = "SUPPORT THE CITY",
		Values = { ["en-us"] = "SUPPORT THE CITY", ["ru-ru"] = "ПОДДЕРЖАТЬ ГОРОД" },
	},
}
function Signs.start()
	local old = LocalizationService:FindFirstChild("CelebaWorldSigns")
	if old then
		return
	end
	local tableAsset = Instance.new("LocalizationTable")
	tableAsset.Name = "CelebaWorldSigns"
	tableAsset.SourceLocaleId = "en-us"
	tableAsset:SetEntries(Entry)
	tableAsset.Parent = LocalizationService
end
return Signs
