--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath = require(Shared.Math.EconomyMath)

local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local FanCodexService = require(script.Parent.FanCodexService)
local LevelService = require(script.Parent.LevelService)
local MonetizationService = require(script.Parent.MonetizationService)
local Streaming = require(script.Parent.Streaming)
local PlotService = require(script.Parent.PlotService)

type ActiveCue = {
	CueId: number,
	Kind: string,
	ExpiresAt: number,
	Used: boolean,
}

type ActiveConcert = {
	Attendance: number,
	Capacity: number,
	ConcertId: number,
	CelebId: string,
	ProgramId: EconomyConfig.ConcertProgramId,
	IsTutorial: boolean,
	StartedAt: number,
	EndsAt: number,
	TotalCues: number,
	SuccessfulTaps: number,
	NextCueId: number,
	ActiveCue: ActiveCue?,
	CueSchedule: { number },
	NextCueIndex: number,
}

local CUE_KINDS = { "LIGHTS", "SMOKE", "FIRE", "ENCORE" }

local ConcertService = {}
local activeConcerts: { [Player]: ActiveConcert } = {}

local concertEventRemote: RemoteEvent? = nil
local nextConcertId = 1

function ConcertService.BindRemote(remote: RemoteEvent)
	concertEventRemote = remote
end

function ConcertService.IsPlayerInConcert(player: Player): boolean
	return activeConcerts[player] ~= nil
end

function ConcertService.GetCooldownEndsAt(player: Player): number
	local session = DataService.GetSession(player)
	return if session then session.Profile.Music.Cooldown else 0
end

local function emit(player: Player, eventType: string, payload: { [string]: any })
	local remote = concertEventRemote
	if remote then
		remote:FireClient(player, eventType, payload)
	end
end

local function finishConcert(player: Player, concert: ActiveConcert)
	activeConcerts[player] = nil
	local now = os.time()
	-- Кулдаун стартует строго ПОСЛЕ окончания концерта

	local session = DataService.GetSession(player)
	if not session then
		return
	end
	local profile = session.Profile
	profile.Music.Cooldown = now + EconomyConfig.ConcertCooldownAfterEndSec
	local def = CelebConfig.ById[concert.CelebId]
	local celebData = profile.OwnedCelebs[concert.CelebId]
	if not def or not celebData then
		return
	end

	local lvlDef = LevelService.GetLevelDef(profile)
	local role = CelebConfig.RoleBonuses[def.Role]
	local program = EconomyConfig.ConcertPrograms[concert.ProgramId]
		or EconomyConfig.ConcertPrograms.Cash

	local payout = EconomyMath.concertPayout({
		BaseConcertPayout = def.BaseConcertPayout,
		StageBonus = EconomyService.GetUpgradeBonus(profile, "Stage"),
		CarBonus = EconomyService.GetUpgradeBonus(profile, "Cars"),
		StudioTrackBonus = celebData.TracksReleased * CelebConfig.StudioTrackBonusPerTrack,
		LevelConcertBonus = lvlDef.ConcertBonus,
		LevelGlobalBonus = lvlDef.GlobalBonus,
		ListenerBonus = EconomyMath.listenerBonus(
			celebData.Listeners,
			CelebConfig.ListenersLogScale,
			CelebConfig.ListenersHalfPoint,
			CelebConfig.ListenersCapBonus
		),
		VipBonus = 0,
		SuccessfulTaps = concert.SuccessfulTaps,
		TapBonusPerCue = EconomyService.GetUpgradeBonus(profile, "LightsFX"),
		MaxCues = concert.TotalCues,
		ProgramCashMult = program.CashMult,
		RoleConcertMult = role.ConcertPayoutMult,
		ExternalMult = EconomyService.GetExternalMult(),
	})

	local quality = concert.SuccessfulTaps / concert.TotalCues
	local tickets, listenersGain = Streaming.show(
		concert.Attendance,
		concert.Capacity,
		quality,
		celebData.Listeners,
		def.BaseConcertListeners,
		program.ListenersMult * role.ListenersMult
	)
	payout = math.floor(payout * tickets)
	local artist = Streaming.artist(profile, concert.CelebId, now)
	artist.LastShow = now
	local shows = player:GetAttribute("ShowsThisServer")
	player:SetAttribute("ShowsThisServer", (if typeof(shows) == "number" then shows else 0) + 1)
	local best = player:GetAttribute("BestAttendanceThisServer")
	player:SetAttribute(
		"BestAttendanceThisServer",
		math.max(if typeof(best) == "number" then best else 0, concert.Attendance)
	)
	if quality > 0 then
		artist.BoostUntil = now + math.floor(120 * quality)
	end
	local baseXp = if concert.IsTutorial
		then EconomyConfig.TutorialConcertXp
		else EconomyConfig.XpPerConcertBase + EconomyConfig.XpPerConcertTier * def.Tier
	local promoXpBonus = EconomyService.GetUpgradeBonus(profile, "Promo")
	local xpGain = math.floor(baseXp * program.XpMult * (1 + promoXpBonus))

	-- Начисляем в кассу (точное число), слушателей и XP
	profile.RegisterCash += payout
	celebData.Listeners += listenersGain

	local wasTutorial = concert.IsTutorial and profile.OnboardingStep < 4
	if wasTutorial and payout > 0 then
		player:SetAttribute("FirstShowAtBooth", true)
	end
	if profile.OnboardingStep < 4 then
		profile.OnboardingStep = 4
	end

	local leveled = LevelService.AddXp(player, profile, xpGain)
	PlotService.SetConcertActive(player, false, 0)
	PlotService.ApplyProfileVisuals(player, profile)

	if wasTutorial then
		Analytics.LogOnboardingStep(player, "FirstConcertDone")
		MonetizationService.AwardBadge(player, "FirstConcert")
	end
	if profile.ManagerLevel >= 5 then
		MonetizationService.AwardBadge(player, "Level5")
	end
	if profile.ManagerLevel >= 10 then
		MonetizationService.AwardBadge(player, "Level10")
	end
	Analytics.LogEconomyEvent(
		player,
		Enum.AnalyticsEconomyFlowType.Source,
		payout,
		profile.Cash + profile.RegisterCash,
		"Concert",
		concert.CelebId
	)

	emit(player, "Ended", {
		ConcertId = concert.ConcertId,
		Payout = payout,
		Attendance = concert.Attendance,
		Capacity = concert.Capacity,
		ShowHype = 1 + concert.SuccessfulTaps * 0.25,
		ListenersGain = listenersGain,
		XpGain = xpGain,
		SuccessfulTaps = concert.SuccessfulTaps,
		TotalCues = concert.TotalCues,
		CooldownEndsAt = profile.Music.Cooldown,
	})

	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
end

local function buildCueSchedule(durationSec: number, cueCount: number): { number }
	local schedule: { number } = {}
	local usable = math.max(3, durationSec - 3)
	local step = usable / cueCount
	for i = 1, cueCount do
		local t = 1.0 + (i - 1) * step
		table.insert(schedule, t)
	end
	return schedule
end

function ConcertService.StartConcert(
	player: Player,
	programId: EconomyConfig.ConcertProgramId
): (boolean, string?)
	local session = DataService.GetSession(player)
	if not session then
		return false, "no_session"
	end
	if activeConcerts[player] then
		return false, "already_active"
	end

	local profile = session.Profile
	local activeCelebId = profile.ActiveStageCeleb
	if not activeCelebId or not profile.OwnedCelebs[activeCelebId] then
		emit(player, "NeedArtist", {})
		return false, "no_stage_celeb"
	end

	local isTutorial = profile.OnboardingStep < 4
	local nowTime = os.time()
	if not isTutorial and nowTime < profile.Music.Cooldown then
		emit(player, "Cooldown", { Remaining = (profile.Music.Cooldown or nowTime) - nowTime })
		return false, "cooldown"
	end

	local duration = if isTutorial
		then EconomyConfig.TutorialConcertDurationSec
		else EconomyConfig.ConcertDurationSec
	local cueCount = if isTutorial
		then EconomyConfig.TutorialConcertCueCount
		else EconomyConfig.ConcertCueCount

	local nowClock = os.clock()
	local concertId = nextConcertId
	nextConcertId += 1

	local def = CelebConfig.ById[activeCelebId]
	local artist = Streaming.artist(profile, activeCelebId, nowTime)
	local attendance, capacity = Streaming.book(
		profile.Upgrades.Stage,
		profile.OwnedCelebs[activeCelebId].Listeners,
		def.BaseConcertListeners,
		artist.LastShow,
		nowTime,
		isTutorial
	)
	local concert: ActiveConcert = {
		Attendance = attendance,
		Capacity = capacity,
		ConcertId = concertId,
		CelebId = activeCelebId,
		ProgramId = if isTutorial then "Cash" else programId,
		IsTutorial = isTutorial,
		StartedAt = nowClock,
		EndsAt = nowClock + duration,
		TotalCues = cueCount,
		SuccessfulTaps = 0,
		NextCueId = 1,
		ActiveCue = nil,
		CueSchedule = buildCueSchedule(duration, cueCount),
		NextCueIndex = 1,
	}
	activeConcerts[player] = concert

	PlotService.SetConcertActive(player, true, nowTime + duration, activeCelebId)
	-- Кодекс фанатов: на каждом концерте приходят 1–3 фаната (выше на высоких тирах сцены)
	local arrivals = math.clamp(1 + math.floor((profile.Upgrades.Stage or 1) * 0.5), 1, 3)
	FanCodexService.RollArrivals(player, arrivals)
	emit(player, "Started", {
		ConcertId = concertId,
		CelebId = activeCelebId,
		ProgramId = concert.ProgramId,
		IsTutorial = isTutorial,
		DurationSec = duration,
		Attendance = attendance,
		Capacity = capacity,
		EndsAt = nowTime + duration,
		TotalCues = cueCount,
	})
	EconomyService.PushState(player, true)
	return true, nil
end

function ConcertService.TapCue(player: Player, concertId: number, cueId: number): boolean
	local concert = activeConcerts[player]
	if not concert or concert.ConcertId ~= concertId then
		return false
	end
	local cue = concert.ActiveCue
	if not cue or cue.CueId ~= cueId then
		return false
	end
	if cue.Used then
		return false
	end

	local now = os.clock()
	if now > cue.ExpiresAt then
		cue.Used = true
		emit(player, "CueResult", {
			ConcertId = concert.ConcertId,
			CueId = cue.CueId,
			Success = false,
			SuccessfulTaps = concert.SuccessfulTaps,
		})
		return false
	end

	cue.Used = true
	concert.SuccessfulTaps += 1
	PlotService.PulseConcertLights(player, cue.Kind)
	emit(player, "CueResult", {
		ConcertId = concert.ConcertId,
		CueId = cue.CueId,
		Kind = cue.Kind,
		Success = true,
		ShowHype = 1 + concert.SuccessfulTaps * 0.25,
		SuccessfulTaps = concert.SuccessfulTaps,
	})
	return true
end

function ConcertService.ClearPlayer(player: Player)
	if activeConcerts[player] then
		PlotService.SetConcertActive(player, false, 0)
	end
	activeConcerts[player] = nil
end

function ConcertService.StartLoop()
	task.spawn(function()
		while true do
			task.wait(0.15)
			local now = os.clock()
			for player, concert in activeConcerts do
				if not player:IsDescendantOf(Players) then
					activeConcerts[player] = nil
				else
					local elapsed = now - concert.StartedAt
					-- Спавним триггеры FX по серверному расписанию
					local nextIdx = concert.NextCueIndex
					if
						nextIdx <= #concert.CueSchedule
						and elapsed >= concert.CueSchedule[nextIdx]
					then
						concert.NextCueIndex = nextIdx + 1
						local cueId = concert.NextCueId
						concert.NextCueId += 1
						local kind = CUE_KINDS[((nextIdx - 1) % #CUE_KINDS) + 1]
						local window = EconomyConfig.ConcertCueWindowSec
							+ EconomyConfig.ConcertCuePingGraceSec
						concert.ActiveCue = {
							CueId = cueId,
							Kind = kind,
							ExpiresAt = now + window,
							Used = false,
						}
						emit(player, "SpawnCue", {
							ConcertId = concert.ConcertId,
							CueId = cueId,
							Kind = kind,
							WindowSec = EconomyConfig.ConcertCueWindowSec,
						})
					end

					if now >= concert.EndsAt then
						finishConcert(player, concert)
					end
				end
			end
		end
	end)
end

return ConcertService
