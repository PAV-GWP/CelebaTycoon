--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath = require(Shared.Math.EconomyMath)
local Timing = require(Shared.Systems.ShowTiming)

local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local FanCodexService = require(script.Parent.FanCodexService)
local LevelService = require(script.Parent.LevelService)
local MonetizationService = require(script.Parent.MonetizationService)
local Streaming = require(script.Parent.Streaming)
local PlotService = require(script.Parent.PlotService)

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
	Hype: number,
	MicCap: number,
	Lights: number,
	LastHit: number,
	Perfects: number,
	HitAttempts: number,
	RareFanId: string?,
	RareArrivedAt: number,
}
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
	if activeConcerts[player] ~= concert then
		return
	end
	activeConcerts[player] = nil
	PlotService.SetConcertActive(player, false, 0)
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
		SuccessfulTaps = 0,
		TapBonusPerCue = 0,
		MaxCues = concert.TotalCues,
		ProgramCashMult = program.CashMult,
		RoleConcertMult = role.ConcertPayoutMult,
		ExternalMult = EconomyService.GetExternalMult(),
	})

	local quality = math.clamp((concert.Hype - 1) / math.max(0.6, concert.MicCap - 1), 0, 1)
	if concert.RareFanId and concert.Hype >= 2 then
		FanCodexService.Grant(player, concert.RareFanId)
	elseif not concert.RareFanId and concert.Hype >= 1.6 then
		local fan = FanCodexService.Pick(profile, concert.Hype, true)
		if fan then
			FanCodexService.Grant(player, fan.Id)
		end
	end
	local tickets, listenersGain = Streaming.show(
		concert.Attendance,
		concert.Capacity,
		quality,
		celebData.Listeners,
		def.BaseConcertListeners,
		program.ListenersMult * role.ListenersMult
	)
	payout = math.floor(
		payout
			* tickets
			* concert.Hype
			* (if def.Role == "Concert" then 1 + concert.Perfects * 0.20 else 1)
	)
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
		ShowHype = concert.Hype,
		ListenersGain = listenersGain,
		XpGain = xpGain,
		SuccessfulTaps = concert.SuccessfulTaps,
		TotalCues = concert.HitAttempts,
		CooldownEndsAt = profile.Music.Cooldown,
	})

	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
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

	local duration = Timing.Duration
	local cueCount = math.ceil(duration / Timing.Cooldown)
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
		Hype = 1,
		MicCap = Timing.cap(profile.Upgrades.MicSound or 0),
		Lights = profile.Upgrades.LightsFX or 0,
		LastHit = -math.huge,
		Perfects = 0,
		HitAttempts = 0,
		RareFanId = nil,
		RareArrivedAt = math.huge,
	}
	activeConcerts[player] = concert

	local deadline = Workspace:GetServerTimeNow() + duration
	PlotService.SetConcertActive(player, true, deadline, activeCelebId)
	task.delay(duration, finishConcert, player, concert)
	-- Кодекс фанатов: на каждом концерте приходят 1–3 фаната (выше на высоких тирах сцены)
	local arrivals = math.clamp(1 + math.floor((profile.Upgrades.Stage or 1) * 0.5), 1, 3)
	task.delay(8, function()
		if activeConcerts[player] == concert then
			FanCodexService.RollArrivals(player, arrivals)
		end
	end)
	emit(player, "Started", {
		ConcertId = concertId,
		CelebId = activeCelebId,
		ProgramId = concert.ProgramId,
		IsTutorial = isTutorial,
		DurationSec = duration,
		StartsAt = deadline - duration,
		Lights = concert.Lights,
		MicCap = concert.MicCap,
		Attendance = attendance,
		Capacity = capacity,
		EndsAt = deadline,
		TotalCues = cueCount,
	})
	EconomyService.PushState(player, true)
	return true, nil
end

function ConcertService.Hit(player: Player, concertId: number): boolean
	local concert = activeConcerts[player]
	local session = DataService.GetSession(player)
	if not concert or concert.ConcertId ~= concertId or not session then
		return false
	end
	local now = os.clock()
	if now >= concert.EndsAt or now - concert.LastHit < Timing.Cooldown then
		return false
	end
	concert.LastHit = now
	concert.HitAttempts += 1
	local elapsed =
		math.max(0, now - concert.StartedAt - math.clamp(player:GetNetworkPing(), 0, 0.12))
	local result, hype =
		Timing.resolve(elapsed, concert.Lights, concertId, concert.Hype, concert.MicCap)
	concert.Hype = hype
	local profile = session.Profile
	local def = CelebConfig.ById[concert.CelebId]
	if result ~= "Miss" then
		concert.SuccessfulTaps += 1
		PlotService.PulseConcertLights(player, if result == "Perfect" then "FIRE" else "LIGHTS")
		if result == "Perfect" then
			concert.Perfects += 1
			if def.Role == "Streaming" then
				profile.OwnedCelebs[concert.CelebId].Listeners += math.clamp(2 + def.Tier, 3, 8)
			elseif def.Role == "Studio" then
				for _, artist in profile.OwnedCelebs do
					if artist.State == "Studio" and artist.StudioFinishTime then
						artist.StudioFinishTime = math.max(os.time(), artist.StudioFinishTime - 3)
					end
				end
			end
		end
	end
	if hype >= 2 and not concert.RareFanId then
		local fan = FanCodexService.Pick(profile, hype, true)
		if fan then
			concert.RareFanId = fan.Id
			concert.RareArrivedAt = now + 2.8
			emit(player, "RareArrival", { ConcertId = concertId, FanId = fan.Id })
		end
	end
	emit(player, "TimingResult", { ConcertId = concertId, Result = result, ShowHype = hype })
	return result ~= "Miss"
end

function ConcertService.ClaimGuest(player: Player, concertId: number): boolean
	local concert = activeConcerts[player]
	if
		not concert
		or concert.ConcertId ~= concertId
		or not concert.RareFanId
		or os.clock() < concert.RareArrivedAt
	then
		return false
	end
	local plot = PlotService.GetPlot(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not plot or not root or not root:IsA("BasePart") then
		return false
	end
	if (plot.Model:GetPivot().Position - root.Position).Magnitude > 62 then
		return false
	end
	return FanCodexService.Grant(player, concert.RareFanId)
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
					ConcertService.ClearPlayer(player)
				elseif now >= concert.EndsAt then
					finishConcert(player, concert)
				end
			end
		end
	end)
end

return ConcertService
