--!strict
-- Model, not telemetry. Five-second decisions, instant collection, no optional prizes.
local S: any = require("../src/server/Services/Streaming")
local C = require("../src/shared/Config/CelebConfig")
local U = require("../src/shared/Config/UpgradeConfig")
local E = require("../src/shared/Config/EconomyConfig")
local M = require("../src/shared/Math/EconomyMath")
local L = require("../src/shared/Config/LevelConfig").List
local function run(name: string, interval: number, credit: number, limit: number, boost: boolean)
	local u: any = { Stage = 1, MicSound = 0, LightsFX = 0, Promo = 0, Cars = 0, FanCapacity = 0 }
	local p: any = { Upgrades = u, OwnedCelebs = {}, Cash = 3 * E.TrashRewardCash }
	p.Music = S.restore({}, p.OwnedCelebs, 0)
	local xp, level, count, showAt = 3 * E.TrashRewardXp, 1, 0, 45
	local result = {}
	local function bonus(k: string)
		return U.ById[k].BonusByLevel[u[k]] or 0
	end
	local t = 20
	while t < 86400 * 3 do
		local lv = L[level]
		local factor = if boost and t < 920 then 2 else 1
		local gate = t >= showAt
		local active = nil
		local songs = 0
		for _, d in C.List do
			local a = p.OwnedCelebs[d.Id]
			local ok = level >= d.Requirements.ManagerLevel and p.Cash >= d.ContractPrice
			for _, k in U.Order do
				if u[k] < ((d.Requirements :: any)[k] or 0) then
					ok = false
				end
			end
			if not a and ok then
				p.Cash -= d.ContractPrice
				count += 1
				xp += E.XpPerCelebTier * d.Tier * factor
				a = { State = "OnStage", TracksReleased = 0, Listeners = 0 }
				p.OwnedCelebs[d.Id] = a
			end
			if a then
				if S.finish(p, d.Id, t) then
					xp += (E.XpPerTrackBase + E.XpPerTrackTier * d.Tier) * factor
					assert(S.action(p, C.ById, "Drop", d.Id, a.TracksReleased + 1, t))
					result[1] = result[1] or t
				end
				songs += a.TracksReleased
				if a.State ~= "Studio" then
					active = d
				end
			end
		end
		if gate and active then
			local a = p.OwnedCelebs[active.Id]
			local role = C.RoleBonuses[active.Role]
			local program = if t == 45 or name ~= "show"
				then E.ConcertPrograms.Cash
				else E.ConcertPrograms.XP
			local cap = M.fanCapacity(u.FanCapacity)
			local seats = if S.attendance then S.attendance(cap, a.Listeners) else cap
			local ticket =
				M.ticket(active.BaseArtistTicket, u.Stage, bonus("Stage"), bonus("MicSound"))
			local pay = M.showPay(
				seats,
				ticket,
				1,
				program.CashMult,
				(1 + 0.1 * (lv.ConcertBonus + lv.GlobalBonus + bonus("Cars")))
					* role.ConcertPayoutMult
					* factor
			)
			p.Cash += pay + math.floor(pay * credit)
			local _, gain = S.show(
				seats,
				cap,
				math.min(1, credit),
				a.Listeners,
				active.BaseConcertListeners,
				program.ListenersMult * role.ListenersMult * factor
			)
			a.Listeners += gain
			xp += math.floor(
				(
					if t == 45
						then E.TutorialConcertXp
						else E.XpPerConcertBase + E.XpPerConcertTier * active.Tier
				)
					* program.XpMult
					* (1 + bonus("Promo"))
					* U.StageXP(u.Stage)
			) * factor
			showAt = t + interval
		end
		if t >= 45 and songs < limit then
			for _, d in C.List do
				local a = p.OwnedCelebs[d.Id]
				if
					a
					and (name ~= "show" or count == 1 or d.Tier < count)
					and S.record(p, d.Id, t)
				then
					a.State = "Studio"
					a.StudioFinishTime = t
						+ M.studioDurationSec(
							d.StudioDurationSec,
							C.RoleBonuses[d.Role].StudioDurationMult,
							lv.StudioSpeedBonus
						)
				end
			end
		end
		local price = M.fanPrice(u.FanCapacity)
		if
			t >= 45
			and price <= p.Cash * 0.3
			and u.FanCapacity
				< (if name == "show" then 55 elseif name == "catalog" then 3 else 15)
		then
			p.Cash -= price
			u.FanCapacity += 1
		end
		local item = U.StageStatus(u).NextItem
		local cost = if item then U.ById[item.Branch].Prices[item.Level] else 0
		if item and cost <= p.Cash and t >= 45 then
			p.Cash -= cost
			u[item.Branch] = item.Level
			if cost > 0 then
				xp += E.XpPerUpgradeLevel * item.Level * U.StageXP(item.Level) * factor
			end
		end
		while level < #L and xp >= L[level + 1].XpRequired do
			level += 1
			p.Cash += L[level].CashReward
		end
		for i, yes in
			{
				false,
				u.Stage >= 2,
				u.Stage >= 5,
				count == 5,
				u.Stage >= 10,
				u.Stage >= 15,
				level >= 10,
				level >= 30,
			}
		do
			if yes and not result[i] then
				result[i] = t
			end
		end
		if result[8] and result[6] and result[4] then
			break
		end
		local away = name == "returns" and t % 4200 == 600
		local dt = if away then 3600 else 5
		local nextItem = U.StageStatus(u).NextItem
		cost = if nextItem
			then U.ById[nextItem.Branch].Prices[nextItem.Level]
			else U.ById.Stage.Prices[u.Stage] * 0.25
		local ceiling = if away then math.max(100, math.floor(cost * 0.4)) else math.huge
		local stats = S.evaluate(
			p,
			C,
			lv.PassiveBonus + lv.GlobalBonus + bonus("MicSound") + bonus("Cars"),
			factor,
			t + dt,
			dt,
			if away then E.OfflineEfficiency else 1,
			ceiling,
			U.StageIncome(u.Stage)
		)
		p.Cash += stats.Paid
		t += dt
	end
	local row = { name }
	for i = 1, 8 do
		table.insert(row, tostring(result[i] or "-"))
	end
	print(table.concat(row, " "))
end
print("seconds release S2 S5 artist5 S10 S15 L10 L30")
run("regular", 100, 0.45, 10, false)
run("active", 45, 0.9, 25, false)
run("show", 45, 1.1, 3, false)
run("catalog", 240, 0.25, 25, false)
run("returns", 90, 0.5, 15, false)
run("boost", 45, 0.9, 25, true)
