--!strict
local S = require("../../src/server/Services/Streaming")
local C = require("../../src/shared/Config/CelebConfig")
local M = require("../../src/shared/Math/EconomyMath")
local U = require("../../src/shared/Config/UpgradeConfig")
local T = require("../../src/shared/Systems/ShowTiming")
local L = require("../../src/shared/Config/LevelConfig")
local id = "twelve_twelve"
for i = 1, 130 do
	assert(M.fanPrice(i) > M.fanPrice(i - 1), i)
	for _, fans in { 0, 20, 500, 5000000 } do
		local cap = M.fanCapacity(i)
		assert(
			S.attendance(cap, fans) <= cap
				and S.attendance(cap, fans) >= S.attendance(M.fanCapacity(i - 1), fans),
			"check S.attendance"
		)
	end
end
for i = 1, 15 do
	assert(T.width(i) > T.width(i - 1) and T.judge(0.19, i, 4) ~= "Perfect", "check T.width")
end
local _, a = S.show(24, 40, 0.75, 23, 20, 1)
local _, b = S.show(24, 100, 0.75, 23, 20, 1)
assert(a == b, "check a == b")
local total, contracts = 0, 0
for _, k in U.Order do
	for _, v in U.ById[k].Prices do
		total += v
	end
end
for _, d in C.List do
	contracts += d.ContractPrice
end
print("construction, contracts, xp30", total, contracts, L.List[30].XpRequired)
for _, stage in { 1, 3, 5, 10, 15 } do
	local p: any = {
		Cash = 12345,
		Upgrades = { Stage = stage },
		OwnedCelebs = { [id] = { Listeners = 500, TracksReleased = 0 } },
		Boosts = {},
	}
	p.Music = S.restore(nil, p.OwnedCelebs, 100)
	local function view()
		return S.evaluate(p, C, 0, 1, 100, 0, 1, 0, U.StageIncome(stage))
	end
	assert(view().Rate == 0 and S.record(p, id, 100), "check view")
	p.OwnedCelebs[id].StudioFinishTime = 110
	assert(
		not S.finish(p, id, 105) and not S.action(p, C.ById, "Drop", id, 1, 105),
		"check not S.finish"
	)
	p.Music = S.restore(p.Music, p.OwnedCelebs, 106)
	assert(S.finish(p, id, 110), "check S.finish")
	assert(
		S.action(p, C.ById, "Drop", id, 1, 110) and not S.action(p, C.ById, "Drop", id, 1, 110),
		"check S.action"
	)
	local v = view().Artists[id].Tracks[1]
	p.Boosts.Streams = 500
	assert(view().Rate > v.Rate and v.Cost == view().Artists[id].Tracks[1].Cost, "check view")
	assert(S.action(p, C.ById, "Promote", id, 1, 111, 1, view()), "check S.action")
	p.Music = S.restore(p.Music, p.OwnedCelebs, 112)
	assert(
		p.Music.Artists[id].Tracks[1].Promo == 1 and p.Cash == 12345 - v.Cost,
		"check p.Music.Artists[id].Trac"
	)
	assert(
		S.evaluate(p, C, 0, 1, 500, 300, 0.35, 10, U.StageIncome(stage)).Paid <= 10,
		"check S.evaluate"
	)
end
print("Courtyard PASS")
