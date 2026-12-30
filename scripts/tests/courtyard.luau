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
local Codex = require("../../src/shared/Config/FanCodexConfig")
local claims, titles = {}, {}
local sum = 0
for _, card in Codex.List do
	claims[card.Id] = true
	sum += card.RewardCash
end
local _, bonus = Codex.Collections(claims)
local _, again = Codex.Collections(claims)
assert(bonus == 1.02 and bonus == again, "sets are permanent, not stackable")
local p: any = { OwnedCelebs = {}, Upgrades = { Stage = 15 } }
for _, d in C.List do
	p.OwnedCelebs[d.Id] = { TracksReleased = 5, Listeners = 1000 }
end
p.Music = S.restore({}, p.OwnedCelebs, 500)
for _, artist in p.Music.Artists do
	for _, track in artist.Tracks do
		assert(not titles[track.Title], "duplicate title")
		titles[track.Title] = true
	end
end
for _, stage in { 5, 10, 15 } do
	print(
		"25 songs, 1k listeners/artist",
		stage,
		S.evaluate(p, C, 0, 1, 500, 0, 1, 0, U.StageIncome(stage)).Rate
	)
end
for _, d in C.List do
	p.OwnedCelebs[d.Id].TracksReleased = 4
	p.Music.Artists[d.Id].Tracks[5].Status = "Ready"
end
p.Music.Artists[id].Best = { Accuracy = 85, Combo = 9, Cash = 1200, Seats = 24 }
p.Music = S.restore(p.Music, p.OwnedCelebs, 501)
assert(p.Music.Artists[id].Best.Cash == 1200, "record lost")
assert(S.action(p, C.ById, "DropAll", "all", 1, 501), "batch failed")
assert(not S.action(p, C.ById, "DropAll", "all", 1, 502), "batch replay")
for _, d in p.OwnedCelebs do
	assert(d.TracksReleased == 5 and not d.StudioFinishTime, "unwanted recording")
end
print("Courtyard PASS, codex", sum)

local E = require("../../src/shared/Config/EconomyConfig")
local Rules = require("../../src/server/Services/CommerceRules")
local maxMult = M.externalMult(false, true, E.ExternalMultCap)
	* 1.5
	* Rules.mult({
		Passes = { DoubleCash = true, MegaArena = true },
		Boosts = { All = 100 },
		FriendBonusPercent = 50,
		CasePerks = { NeonStatue = true, LaserArch = true, GoldenPalm = true, MythicStatue = true },
	}, 1, false)
local musicXp, signXp = 0, 0
for _, def in C.List do
	musicXp += 5 * (E.XpPerTrackBase + E.XpPerTrackTier * def.Tier)
	signXp += E.XpPerCelebTier * def.Tier
end
print("stacked cash, XP recording, XP contracts", maxMult, musicXp, signXp)
local levels: any = { Stage = 1, Promo = 0, MicSound = 0, LightsFX = 0, Cars = 0 }
for stage = 1, 15 do
	local cost = 0
	local nextGoal = math.huge
	for _, target in U.StageStatus(levels).Targets do
		for i = levels[target.Branch] + 1, target.Level do
			local v = U.ById[target.Branch].Prices[i]
			if v > 0 then
				nextGoal = math.min(nextGoal, v)
			end
			cost += v
		end
		levels[target.Branch] = target.Level
	end
	cost += U.ById.Stage.Prices[stage + 1] or 0
	levels.Stage += 1
	local xp = math.floor(
		(E.XpPerConcertBase + 5 * E.XpPerConcertTier)
			* E.ConcertPrograms.XP.XpMult
			* (1 + U.ById.Promo.BonusByLevel[stage])
			* U.StageXP(stage)
	)
	local cap = math.max(E.OfflineMinCapCash, math.floor(nextGoal * E.OfflineGoalCapFraction))
	local ref = math.max(nextGoal, 180 * U.StageIncome(stage))
	local first = math.max(500, math.floor(0.18 * ref))
	local repeatCash = math.max(120, math.floor(0.045 * ref))
	print(
		"stage/cost/t5XP/cap/obby easy first/repeat/VIP",
		stage,
		cost,
		xp,
		cap,
		first,
		repeatCash,
		50
	)
end
