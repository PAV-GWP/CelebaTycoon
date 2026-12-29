--!strict
local S = require("../src/server/Services/Streaming")
local C = require("../src/shared/Config/CelebConfig")
local function player(count: number): any
	local p: any = { Cash = 1e7, OwnedCelebs = {} }
	for _, def in C.List do
		p.OwnedCelebs[def.Id] = { State = "OnStage", TracksReleased = count, Listeners = 0 }
	end
	p.Music = S.restore(nil, p.OwnedCelebs, 10000)
	return p
end
local id = "twelve_twelve"
local p = player(0)
local q = player(0)
local function rate(x: any, now: number): number
	return S.evaluate(x, C, 0, 1, now, 0, 1, 0).Rate
end
local function max(x: any)
	for _, key in S.Order do
		for i = 1, 5 do
			assert(S.action(x, C.ById, "Upgrade", key, i, 10000), "purchase")
		end
		assert(not S.action(x, C.ById, "Upgrade", key, 5, 10000), "duplicate-upgrade")
	end
end
max(q)
assert(rate(q, 10000) == 0, "empty-platform")
assert(S.record(p, id, 10000), "recording")
local d = p.OwnedCelebs[id]
d.StudioFinishTime = 10045
assert(not S.finish(p, id, 10044), "early-finish")
assert(not S.action(p, C.ById, "Drop", id, 1, 10044), "premature-drop")
p.Music = S.restore(p.Music, p.OwnedCelebs, 10045)
assert(S.finish(p, id, 10045) and not S.finish(p, id, 10045), "double-finish")
p.Music = S.restore(p.Music, p.OwnedCelebs, 10046)
assert(rate(p, 10046) == 0 and not S.record(p, id, 10046), "ready-lock")
assert(S.action(p, C.ById, "Drop", id, 1, 10046), "drop")
assert(not S.action(p, C.ById, "Drop", id, 1, 10046), "duplicate-drop")
assert(rate(p, 10046) > rate(p, 10646) and rate(p, 10646) > 0, "decay")
d.State = "Studio"
assert(S.record(p, id, 10047) and rate(p, 10048) > 0, "record-while-live")
assert(not S.action(q, C.ById, "Promote", id, 1, 10048), "foreign-song")
assert(S.action(p, C.ById, "Promote", id, 1, 10048), "promotion")
assert(p.OwnedCelebs.gloom_lord.Listeners == 0 and q.OwnedCelebs[id].Listeners == 0, "isolation")
p.Cash = 0
assert(not S.action(p, C.ById, "Promote", id, 1, 10048), "insufficient-funds")
local offline = S.evaluate(p, C, 0, 1, 13646, 3600, 0.35, 720)
assert(offline.Paid == 720, "offline-cap")
local full = player(5)
assert(not S.record(full, id, 11000), "catalogue-cap")
local base = rate(full, 11000)
max(full)
assert(rate(full, 11000) > base, "upgraded-rate")
print("25 tracks, base/max, offline cap", base, rate(full, 11000), offline.Paid)
print("PASS: v1 catalogue, resume, ready, duplicate, scope, promotion, max levels, decay")

local small, cap = S.book(1, 10000, 20, 0, 100, false)
local big = S.book(5, 10000, 20, 0, 100, false)
assert(small == cap and big > small, "capacity")
assert(S.book(4, 20, 20, 0, 100, false) < S.book(4, 200, 20, 0, 100, false), "fan demand")
assert(S.book(4, 20, 20, 90, 100, false) < S.book(4, 20, 20, 0, 100, false), "fatigue")
local paid, gain = S.show(100, 100, 1, 100, 20, 1)
local low, miss = S.show(50, 100, 0, 100, 20, 1)
assert(paid > low and gain > miss, "ticket and FX response")
