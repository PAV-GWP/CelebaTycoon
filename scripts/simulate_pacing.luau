--!strict
-- Lune pacing simulation & unit checks for CelebaTycoon royalties economy.
-- Run: lune run scripts/simulate_pacing.luau

local Streaming = require("../src/server/Services/Streaming")
local CelebConfig = require("../src/shared/Config/CelebConfig")
local EconomyConfig = require("../src/shared/Config/EconomyConfig")
local LevelConfig = require("../src/shared/Config/LevelConfig")
local UpgradeConfig = require("../src/shared/Config/UpgradeConfig")
local EconomyMath = require("../src/shared/Math/EconomyMath")

-- Quick unit assertions on new CelebaTycoon math helpers
assert(
	EconomyMath.isFinite(10)
		and not EconomyMath.isFinite(0 / 0)
		and not EconomyMath.isFinite(math.huge),
	"isFinite failed"
)
assert(EconomyMath.formatNumber(999950) == "1.0M", "rollover formatting failed")
assert(
	EconomyMath.sanitizeExactNonNeg(-5) == 0 and EconomyMath.sanitizeExactNonNeg(0 / 0) == 0,
	"sanitizeExactNonNeg failed"
)
assert(
	EconomyMath.offlineCashDynamic(3600, 5, 1, 0.35, 1850, 0.40, 100) == 740,
	"dynamic offline cap failed"
)
assert(EconomyMath.listenerBonus(0, 0.08, 50, 0.50) == 0, "listenerBonus(0)")
assert(EconomyMath.listenerBonus(1e9, 0.08, 50, 0.50) == 0.50, "listenerBonus cap")
assert(EconomyMath.externalMult(true, true, 4.0) == 4.0, "externalMult cap")

local function bonusAt(id: string, level: number): number
	local def = UpgradeConfig.ById[id :: any]
	if level <= 0 then
		return if id == "LightsFX" then UpgradeConfig.DefaultTapBonusPerCue else 0
	end
	return def.BonusByLevel[math.min(level, def.MaxLevel)] or 0
end

local function simulate(label: string, taps: number, concertInterval: number, usePrBoost: boolean)
	local cash = 150 -- 3 trash piles cleared
	local xp = 60
	local level = 1
	local upgrades = { Stage = 1, MicSound = 0, LightsFX = 0, Promo = 0, Cars = 0 }
	local owned: {
		[string]: {
			state: "OnStage" | "Ads" | "Studio",
			tracks: number,
			dates: { number },
			last: number,
			boost: number,
			listeners: number,
			studioLeft: number,
		},
	} =
		{}
	local activeStage: string? = nil
	local t = 15 -- seconds after clearing trash
	local concertReadyAt = 16 + EconomyConfig.TutorialConcertDurationSec
	local prReadyAt = 0
	local milestones: { [string]: string } = {}

	local levels = { Distribution = 0, Marketing = 0, Recommendations = 0, Monetization = 0 }
	local function totalPassive(): number
		local lvl = LevelConfig.List[level]
		local total = 0
		for id, d in owned do
			local def = CelebConfig.ById[id]
			for i = 1, d.tracks do
				local plays, royalty = Streaming.rate(
					def.BasePassivePerSec,
					i,
					lvl.PassiveBonus
						+ lvl.GlobalBonus
						+ bonusAt("MicSound", upgrades.MicSound)
						+ bonusAt("Cars", upgrades.Cars),
					d.listeners,
					levels,
					0,
					math.max(0, 1 - (t - d.dates[i]) / 600),
					if t < d.boost then 1 else 0
				)
				total += plays * royalty * (if d.state == "Ads"
					then CelebConfig.RoleBonuses[def.Role].AdsPassiveMult
					else 1)
			end
		end
		return total
	end
	local function checkLevelUp()
		while level < LevelConfig.MaxLevel and xp >= LevelConfig.List[level + 1].XpRequired do
			level += 1
			cash += LevelConfig.List[level].CashReward
			if
				not milestones["Lv" .. level]
				and (level == 2 or level == 6 or level == 9 or level == 10)
			then
				milestones["Lv" .. level] = string.format(
					"%dm%02ds (cash=$%s)",
					math.floor(t / 60),
					t % 60,
					EconomyMath.formatNumber(cash)
				)
			end
		end
	end

	local function nextGoalCost(): number
		for _, celeb in CelebConfig.List do
			if not owned[celeb.Id] then
				return celeb.ContractPrice
			end
		end
		return 100000
	end

	-- Put free MicSound Lv 1
	upgrades.MicSound = 1

	local maxTime = 120 * 60
	while t < maxTime and (not owned.bratan or level < 10) do
		t += 1
		cash += totalPassive()

		-- Studio timers
		for id, data in owned do
			if data.state == "Studio" then
				data.studioLeft -= 1
				if data.studioLeft <= 0 then
					data.tracks += 1
					data.dates[data.tracks] = t
					data.listeners += CelebConfig.ById[id].BaseConcertListeners
					if not milestones.Drop then
						milestones.Drop = tostring(t) .. "s"
					end
					xp += EconomyConfig.XpPerTrackBase + EconomyConfig.XpPerTrackTier * CelebConfig.ById[id].Tier
					if id == activeStage then
						data.state = "OnStage"
						concertReadyAt = t + EconomyConfig.ConcertDurationSec
					elseif data.tracks >= CelebConfig.MaxTracksPerCeleb then
						data.state = "Ads"
					else
						local lvl = LevelConfig.List[level]
						data.studioLeft = EconomyMath.studioDurationSec(
							CelebConfig.ById[id].StudioDurationSec,
							CelebConfig.RoleBonuses[CelebConfig.ById[id].Role].StudioDurationMult,
							lvl.StudioSpeedBonus
						)
					end
				end
			end
		end

		-- Buy required upgrades for next locked celeb, or next affordable upgrade
		local nextCeleb = nil
		for _, c in CelebConfig.List do
			if not owned[c.Id] then
				nextCeleb = c
				break
			end
		end

		if nextCeleb then
			-- Try upgrade requirements first
			for _, uId in UpgradeConfig.Order do
				local req = (nextCeleb.Requirements :: any)[uId]
				if req and upgrades[uId] < req then
					local price = UpgradeConfig.ById[uId].Prices[upgrades[uId] + 1]
					if cash >= price then
						cash -= price
						upgrades[uId] += 1
						xp += EconomyConfig.XpPerUpgradeLevel * upgrades[uId]
					end
				end
			end
			-- Check if we can sign nextCeleb
			local ok = level >= nextCeleb.Requirements.ManagerLevel
			for _, uId in UpgradeConfig.Order do
				local req = (nextCeleb.Requirements :: any)[uId]
				if req and upgrades[uId] < req then
					ok = false
				end
			end
			if ok and cash >= nextCeleb.ContractPrice then
				cash -= nextCeleb.ContractPrice
				if activeStage then
					local prev = owned[activeStage]
					if prev.tracks < CelebConfig.MaxTracksPerCeleb then
						prev.state = "Studio"
						local lvl = LevelConfig.List[level]
						prev.studioLeft = EconomyMath.studioDurationSec(
							CelebConfig.ById[activeStage].StudioDurationSec,
							CelebConfig.RoleBonuses[CelebConfig.ById[activeStage].Role].StudioDurationMult,
							lvl.StudioSpeedBonus
						)
					else
						prev.state = "Ads"
					end
				end
				owned[nextCeleb.Id] = {
					state = "OnStage",
					tracks = 0,
					dates = {},
					last = 0,
					boost = 0,
					listeners = 0,
					studioLeft = 0,
				}
				activeStage = nextCeleb.Id
				xp += EconomyConfig.XpPerCelebTier * nextCeleb.Tier
				milestones[nextCeleb.Id] = string.format(
					"%dm%02ds (Lv%d, cash=$%s)",
					math.floor(t / 60),
					t % 60,
					level,
					EconomyMath.formatNumber(cash)
				)
			end
		end

		-- Optional PR boost sink when cash exceeds nextGoal + buffer
		if usePrBoost and activeStage and t >= prReadyAt then
			local goal = nextGoalCost()
			local prCost = EconomyMath.prBoostCost(
				goal,
				EconomyConfig.PrBoostGoalFraction,
				EconomyConfig.PrBoostMinCost
			)
			if
				cash >= prCost * 2.5
				and nextCeleb
				and level < nextCeleb.Requirements.ManagerLevel
			then
				cash -= prCost
				xp += EconomyConfig.PrBoostXpReward
				owned[activeStage].listeners += EconomyConfig.PrBoostListenersReward
				prReadyAt = t + EconomyConfig.PrBoostCooldownSec
			end
		end

		-- Concert cycle
		if activeStage and owned[activeStage].state == "OnStage" and t >= concertReadyAt then
			local def = CelebConfig.ById[activeStage]
			local data = owned[activeStage]
			local lvl = LevelConfig.List[level]
			local role = CelebConfig.RoleBonuses[def.Role]
			local isTut = not milestones["1stConcert"]
			local program = if isTut
				then EconomyConfig.ConcertPrograms.Cash
				elseif
					nextCeleb and level < nextCeleb.Requirements.ManagerLevel
				then EconomyConfig.ConcertPrograms.XP
				else EconomyConfig.ConcertPrograms.Cash
			local pay = EconomyMath.concertPayout({
				BaseConcertPayout = def.BaseConcertPayout,
				StageBonus = bonusAt("Stage", upgrades.Stage),
				CarBonus = bonusAt("Cars", upgrades.Cars),
				StudioTrackBonus = data.tracks * CelebConfig.StudioTrackBonusPerTrack,
				LevelConcertBonus = lvl.ConcertBonus,
				LevelGlobalBonus = lvl.GlobalBonus,
				ListenerBonus = EconomyMath.listenerBonus(
					data.listeners,
					CelebConfig.ListenersLogScale,
					CelebConfig.ListenersHalfPoint,
					CelebConfig.ListenersCapBonus
				),
				VipBonus = 0,
				SuccessfulTaps = if isTut
					then math.min(taps, EconomyConfig.TutorialConcertCueCount)
					else taps,
				TapBonusPerCue = bonusAt("LightsFX", upgrades.LightsFX),
				MaxCues = if isTut
					then EconomyConfig.TutorialConcertCueCount
					else EconomyConfig.ConcertCueCount,
				ProgramCashMult = program.CashMult,
				RoleConcertMult = role.ConcertPayoutMult,
				ExternalMult = 1,
			})
			local maxCues = if isTut
				then EconomyConfig.TutorialConcertCueCount
				else EconomyConfig.ConcertCueCount
			local quality = math.min(taps, maxCues) / maxCues
			local attendance, capacity = Streaming.book(
				upgrades.Stage,
				data.listeners,
				def.BaseConcertListeners,
				data.last,
				t - EconomyConfig.ConcertDurationSec,
				isTut
			)
			local tickets, gain = Streaming.show(
				attendance,
				capacity,
				quality,
				data.listeners,
				def.BaseConcertListeners,
				program.ListenersMult * role.ListenersMult
			)
			data.last = t
			data.boost = t + math.floor(quality * 120)
			pay = math.floor(pay * tickets)
			cash += pay
			data.listeners += gain
			local baseXp = if isTut
				then EconomyConfig.TutorialConcertXp
				else EconomyConfig.XpPerConcertBase + EconomyConfig.XpPerConcertTier * def.Tier
			xp += math.floor(baseXp * program.XpMult * (1 + bonusAt("Promo", upgrades.Promo)))
			if isTut then
				milestones["1stConcert"] = string.format("%ds (pay=$%d, xp=%d)", t, pay, xp)
			end
			concertReadyAt = t
				+ math.max(
					concertInterval,
					EconomyConfig.ConcertDurationSec + EconomyConfig.ConcertCooldownAfterEndSec
				)
			if isTut then
				data.state = "Studio"
				data.studioLeft = EconomyMath.studioDurationSec(
					def.StudioDurationSec,
					role.StudioDurationMult,
					lvl.StudioSpeedBonus
				)
			end
		end

		checkLevelUp()
	end

	print(`\n=== Scenario: {label} ===`)
	for _, key in
		{
			"1stConcert",
			"Drop",
			"Lv2",
			"gloom_lord",
			"crazy_k1d",
			"Lv6",
			"igor_kryp",
			"Lv9",
			"bratan",
			"Lv10",
		}
	do
		print(`  {key}: {milestones[key] or "NOT REACHED"}`)
	end
	print(`  Final leftover cash: ${EconomyMath.formatNumber(cash)} | XP: {xp} | Lv: {level}`)
end

simulate("Active (4/4 taps, 43s cycle, PR Boost ON)", 4, 43, true)
simulate("Normal (3/4 taps, 60s cycle, PR Boost ON)", 3, 60, true)
simulate("Normal (3/4 taps, 60s cycle, NO PR Boost)", 3, 60, false)
simulate("One show + passive catalogue", 0, 9999, false)
