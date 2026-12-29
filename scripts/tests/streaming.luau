local S = require("../../src/server/Services/Streaming")
local now = 100000
local d = { TracksReleased = 1, Listeners = 100, State = "OnStage" }
local defs = { one = { Role = "Streaming", BasePassivePerSec = 15, BaseConcertListeners = 20 } }
local cfg = { ById = defs, RoleBonuses = { Streaming = { AdsPassiveMult = 1.2 } } }
local p = { Cash = 15000, OwnedCelebs = { one = d } }
p.Music = S.restore({ Levels = { Distribution = 2 } }, p.OwnedCelebs, now)
local function quote()
	return S.evaluate(p, cfg, 0, 1, now, 0, 1, 0)
end
local before = quote()
assert(#before.Upgrades == 3 and before.PlaysPerHour > 0 and before.Rate > 0)
assert(S.action(p, defs, "Upgrade", "Recommendations", 1, now))
assert(not S.action(p, defs, "Upgrade", "Recommendations", 1, now))
assert(not S.action(p, defs, "Upgrade", "Distribution", 3, now))
local wave = quote()
assert(math.abs(wave.PlaysPerHour / before.PlaysPerHour - 1.25) < 1e-6)
assert(S.action(p, defs, "Upgrade", "Monetization", 1, now))
local playlists = quote()
assert(math.abs(playlists.Rate / wave.Rate - 1.15) < 1e-6)
assert(playlists.PlaysPerHour == wave.PlaysPerHour)
assert(S.action(p, defs, "Upgrade", "Marketing", 1, now))
local settled = S.evaluate(p, cfg, 0, 1, now, 60, 1, math.huge)
assert(d.Listeners == 103 and settled.Paid > 0)
local saved = S.restore(p.Music, p.OwnedCelebs, now)
assert(
	saved.Levels.Recommendations == 1
		and saved.Levels.Monetization == 1
		and saved.Levels.Marketing == 1
)
assert(saved.Levels.Distribution == 2 and saved.Artists.one.Tracks[1].Plays > 0)
print("Three upgrades, percentages, server settlement, and saved-state restore passed")
