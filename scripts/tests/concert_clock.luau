local fs = require("@lune/fs")
local Timing = require("../../src/shared/Systems/ShowTiming")
local clock, unix = 10, 123000
local Plot = {}
local history = {}
local pending = {}
function Plot.SetConcertActive(_, enabled, time, id)
	table.insert(history, { enabled, time, id })
end
function Plot.PulseConcertLights() end
local profile = {
	OnboardingStep = 3,
	Music = { Cooldown = 0 },
	ActiveStageCeleb = "twelve_twelve",
	OwnedCelebs = { twelve_twelve = { Listeners = 0 } },
	Upgrades = { Stage = 1, MicSound = 1, LightsFX = 1 },
}
local player = {
	GetNetworkPing = function()
		return 0
	end,
}
local session = { Profile = profile }
local config = {
	CelebConfig = { ById = { twelve_twelve = { Role = "Streaming", Tier = 1, BaseConcertListeners = 20 } } },
	EconomyConfig = {},
}
local services = {
	Analytics = {},
	DataService = {
		GetSession = function()
			return session
		end,
	},
	EconomyService = { PushState = function() end },
	FanCodexService = { RollArrivals = function() end },
	LevelService = {},
	MonetizationService = {},
	PlotService = Plot,
	Streaming = {
		artist = function()
			return { LastShow = 0 }
		end,
		book = function()
			return 40, 40
		end,
	},
}
local rep =
	{ Shared = { Config = config, Math = { EconomyMath = {} }, Systems = { ShowTiming = Timing } } }
local workspace = {
	GetServerTimeNow = function()
		return unix + clock
	end,
}
local fn = assert(loadstring(fs.readFile("src/server/Services/ConcertService.luau")))
setfenv(
	fn,
	setmetatable({
		require = function(x)
			return x
		end,
		script = { Parent = services },
		game = {
			GetService = function(_, k)
				return ({ Workspace = workspace, ReplicatedStorage = rep, Players = {} })[k]
			end,
		},
		os = {
			clock = function()
				return clock
			end,
			time = function()
				return unix
			end,
		},
		task = {
			delay = function(delay, f, ...)
				table.insert(pending, {
					delay = delay,
					call = function(...)
						f(...)
					end,
					args = { ... },
				})
			end,
		},
	}, { __index = getfenv() })
)
local Concert = fn()
local events = {}
Concert.BindRemote({
	FireClient = function(_, _, kind, v)
		table.insert(events, { kind, v })
	end,
})
assert(Concert.StartConcert(player, "Cash"))
assert(history[1][1] and history[1][2] == unix + 35)
assert(events[1][1] == "Started" and events[1][2].EndsAt - events[1][2].StartsAt == 25)
assert(not Concert.StartConcert(player, "Cash"))
Concert.Hit(player, 1)
local count = #events
clock += 1.24
Concert.Hit(player, 1)
assert(#events == count)
clock += 0.013
Concert.Hit(player, 1)
assert(#events == count + 1)
clock = 35
session = nil -- Even when data unloads, the replicated state must reset.
local scheduled = pending[1]
assert(scheduled.delay == 25)
scheduled.call(table.unpack(scheduled.args))
assert(#history == 2 and history[2][1] == false and history[2][2] == 0)
scheduled.call(table.unpack(scheduled.args))
assert(#history == 2 and not Concert.IsPlayerInConcert(player))
print(
	"Server scheduled 25 s cutoff, rate limit, replicated reset with missing profile, and idempotent finish passed"
)
