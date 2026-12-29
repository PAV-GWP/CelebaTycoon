-- Run from project root with lune run scripts/tests/stage_gate.luau
-- Use real service sources. Substitute only Roblox I/O, clock, delayed calls and analytics.
local fs = require("@lune/fs")
local U = require("../../src/shared/Config/UpgradeConfig")
local E = require("../../src/shared/Config/EconomyConfig")
local shared = {
	Config = {
		UpgradeConfig = U,
		EconomyConfig = E,
		CelebConfig = require("../../src/shared/Config/CelebConfig"),
		LevelConfig = require("../../src/shared/Config/LevelConfig"),
		FanCodexConfig = require("../../src/shared/Config/FanCodexConfig"),
		CustomizationConfig = require("../../src/shared/Config/CustomizationConfig"),
	},
	Math = { EconomyMath = require("../../src/shared/Math/EconomyMath") },
	Systems = { ShowTiming = require("../../src/shared/Systems/ShowTiming") },
}
local now = os.time()
local finish
local function noop() end
local player = {
	GetAttribute = function(self, k)
		return self[k]
	end,
	SetAttribute = function(self, k, value)
		self[k] = value
	end,
}
local session = { Player = player, SyncVersion = 0 }
local services = {
	Streaming = require("../../src/server/Services/Streaming"),
	PlotService = {
		GetPlot = function()
			return { TrashParts = {} }
		end,
		ApplyProfileVisuals = noop,
		EmitCashBurst = noop,
		SetConcertActive = noop,
	},
	MonetizationService = { AwardBadge = noop },
	FanCodexService = { RollArrivals = noop },
	Analytics = { LogOnboardingStep = noop, LogEconomyEvent = noop },
}
local function loadService(id)
	local src = fs.readFile("src/server/Services/" .. id .. ".luau")
	if id == "DataService" then
		src = src:split("local function ensureDataStore")[1] .. "return sanitizeProfile"
	end
	local fn = assert(loadstring(src, "@" .. id))
	setfenv(
		fn,
		setmetatable({
			game = {
				GetService = function()
					return {
						Shared = shared,
						GetServerTimeNow = function()
							return now
						end,
					}
				end,
			},
			Enum = { AnalyticsEconomyFlowType = { Source = "Source" } },
			os = {
				time = function()
					return now
				end,
				clock = function()
					return now
				end,
			},
			task = {
				delay = function(duration, callback, ...)
					if duration == shared.Systems.ShowTiming.Duration then
						local args = { ... }
						finish = function()
							now += duration
							callback(table.unpack(args))
						end
					end
				end,
			},
			require = function(x)
				return assert(x)
			end,
			script = { Parent = services },
		}, { __index = getfenv() })
	)
	return fn()
end
local sanitize = loadService("DataService")
services.DataService = {
	GetSession = function()
		return session
	end,
}
services.LevelService = loadService("LevelService")
services.LevelService.SyncLeaderstats = noop
services.QuestService = loadService("QuestService")
services.EconomyService = loadService("EconomyService")
local econ = services.EconomyService
local celebs = loadService("CelebService")
local concerts = loadService("ConcertService")
services.QuestService.SetConcertGuard(concerts.IsPlayerInConcert)
local lastKey, snapshot
econ.BindRemotes({
	FireClient = function(_, _, s)
		snapshot = s
	end,
}, {
	FireClient = function(_, _, key)
		lastKey = key
	end,
})
local p = sanitize(nil)
session.Profile = p
local function reject(id, reason)
	local before = p.Cash
	local old = p.Upgrades[id]
	lastKey = nil
	local ok, code = econ.BuyUpgrade(player, id)
	assert(not ok and code == reason, tostring(code))
	assert(p.Cash == before and p.Upgrades[id] == old)
	if code == "MissingStageComponents" then
		assert(lastKey == code)
	end
end
local function buy(id)
	local before = p.Cash
	local lvl = p.Upgrades[id] + 1
	assert(econ.BuyUpgrade(player, id))
	assert(p.Upgrades[id] == lvl and before - p.Cash == U.ById[id].Prices[lvl])
end
local function show()
	now = math.max(p.Music.Cooldown or 0, now)
	assert(concerts.StartConcert(player, "Cash"))
	finish()
	assert(not concerts.StartConcert(player, "Cash"))
	assert(econ.CollectRegister(player, false))
end
assert(p.Cash == 0)
reject("MicSound", "HireFirst")
for _, id in E.TrashIds do
	assert(econ.ClearTrash(player, id))
end
assert(p.Cash == 150 and celebs.SignCeleb(player, "twelve_twelve") and p.Cash == 50)
show()
assert(p.Cash == 290 and services.LevelService.ClaimReward(player, 2) and p.Cash == 440)
assert(not services.LevelService.ClaimReward(player, 2))
reject("Stage", "MissingStageComponents")
buy("MicSound")
reject("MicSound", "LockedStage")
reject("Cars", "LockedStage")
buy("Promo")
assert(
	snapshot.Quest.Progress == 2
		and not snapshot.Quest.Ready
		and snapshot.Quest.SubRu:find("шоу")
)
reject("LightsFX", "InsufficientCash")
reject("Stage", "MissingStageComponents")
local repeats = 0
local function earn(cost)
	while p.Cash < cost do
		repeats += 1
		assert(repeats < 30)
		show()
	end
end
earn(300)
buy("LightsFX")
assert(snapshot.Quest.Id == "stage_upgrade" and snapshot.Quest.Progress == 3)
if p.Cash < 500 then
	reject("Stage", "InsufficientCash")
end
earn(500)
buy("Stage")
print(
	"First cycle $0 -> $150 -> $50 -> $290 -> $440, Stage 2 after extra shows:",
	repeats,
	"cash left",
	p.Cash
)
local function complete()
	for _ = 1, 25 do
		local status = U.StageStatus(p.Upgrades)
		if status.MaxArena then
			return
		end
		if not status.Complete and p.Upgrades.Stage < 5 then
			reject("Stage", "MissingStageComponents")
		end
		local item = status.NextItem
		assert(item.Level == p.Upgrades[item.Branch] + 1)
		buy(item.Branch)
	end
	error("unreachable max arena")
end
p.Cash = 1e7
complete()
assert(snapshot.MaxArena and p.OwnedCelebs.twelve_twelve.TracksReleased == 0)
reject("Stage", "MaxLevel")
for _, stage in { 3, 5 } do
	p.Upgrades = { Stage = stage, MicSound = 0, LightsFX = 1, Promo = 5, Cars = 0 }
	p.Cash = 1e7
	p = sanitize(p)
	session.Profile = p
	local status = U.StageStatus(p.Upgrades)
	assert(p.Upgrades.Stage == stage and p.Upgrades.Promo == 5 and not status.MaxArena)
	assert(status.Count == 1 and status.Total == 4 and status.NextItem.AssetKey == "MicSound_1")
	complete()
	session.Profile = sanitize(p)
	assert(econ.BuildClientSnapshot(session).MaxArena)
	print("Legacy Stage", stage, "preserved, caught up and reloaded with trophy")
end
