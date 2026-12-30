--!strict
local CommerceRules = require(script.Parent.CommerceRules)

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
local Upgrades=require(Shared.Config.UpgradeConfig)
local PlotService = require(script.Parent.PlotService)

type ActiveConcert = {
	AutoCursor: number,
	BasePay: number,
	BeatCredit: number,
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
	LastHit: { [number]: number },
	Chart: { Timing.Cue },
	Lanes: number,
	Energy: number,
	Paid: number,
	GuestGranted: boolean,
	LastNote: number,
	Combo: number,
	Fever: number,
	Extra: number,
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
	ConcertService.AutoStep(player)
	local data = DataService.GetSession(player)
	if data then
		local profile = data.Profile
		if concert.RareFanId and not concert.GuestGranted then
			FanCodexService.Grant(player, concert.RareFanId)
		elseif not concert.RareFanId and concert.Hype >= 1.6 then
			local fan = FanCodexService.Pick(profile, concert.Hype, true)
			if fan then
				FanCodexService.Grant(player, fan.Id)
			end
		end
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

	local role = CelebConfig.RoleBonuses[def.Role]
	local program = EconomyConfig.ConcertPrograms[concert.ProgramId]
		or EconomyConfig.ConcertPrograms.Cash

	local payout = concert.BasePay
 local quality = math.clamp((concert.Hype - 1) / math.max(0.6, concert.MicCap - 1), 0, 1)
	local _, listenersGain = Streaming.show(
		concert.Attendance,
		concert.Capacity,
		quality,
		celebData.Listeners,
		def.BaseConcertListeners,
		program.ListenersMult * role.ListenersMult * EconomyService.FanMult() * (if (profile.Boosts.All or 0)>os.time() then 2 else 1)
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
	local xpGain = math.floor(baseXp * program.XpMult * (1 + promoXpBonus) * Upgrades.StageXP(profile.Upgrades.Stage))

	-- Начисляем в кассу (точное число), слушателей и XP
	if profile.Career then
		local seen = {}
		for _, a in profile.Career.Items do
			if a.LocalX and not seen[a.ItemId] then
				seen[a.ItemId] = true
				if a.ItemId == "Merch" then
					payout = math.floor(payout * 1.05)
				elseif a.ItemId == "Lounge" then
					listenersGain = math.ceil(listenersGain * 1.05)
				end
			end
		end
	end
	payout += concert.Extra
	profile.RegisterCash += payout - concert.Paid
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
		TotalCues = concert.TotalCues,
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
	local lanes = if profile.Upgrades.Stage < 3 then 3 else 4
	local chart = Timing.chart(nextConcertId, lanes)
	local cueCount = #chart
	local nowClock = os.clock()
	local concertId = nextConcertId
	nextConcertId += 1

	local def = CelebConfig.ById[activeCelebId]
	local capacity=EconomyMath.fanCapacity(profile.Upgrades.FanCapacity or 0)
 local attendance=capacity
 local program=(if isTutorial then EconomyConfig.ConcertPrograms.Cash else EconomyConfig.ConcertPrograms[programId]) or EconomyConfig.ConcertPrograms.Cash
 local basePay=EconomyService.ShowQuote(profile,def,attendance,program.CashMult,1)
 if profile.Career and profile.Career.Tickets and profile.OwnedCelebs[profile.Career.Tickets] then
  -- Presales boost the gate without inventing extra 3D spectators.
  basePay=math.floor(basePay*1.25)
  profile.Career.Tickets=nil
 end
 local concert: ActiveConcert = {
		AutoCursor=1,BasePay=basePay,BeatCredit=0,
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
		LastHit = {},
		Chart = chart,
		Lanes = lanes,
		Energy = 0,
		Paid = 0,
		GuestGranted = false,
		LastNote = 0,
		Combo = 0,
		Fever = 0,
		Extra = 0,
		Perfects = 0,
		HitAttempts = 0,
		RareFanId = nil,
		RareArrivedAt = math.huge,
	}
	activeConcerts[player] = concert
	local venue = PlotService.GetPlot(player)
	if venue and venue.Model then
		venue.Model:SetAttribute("ShowAttendance",attendance)
		venue.Model:SetAttribute("FeverUntil", 0)
		venue.Model:SetAttribute("EncoreSeen",false)
	end

	local deadline = Workspace:GetServerTimeNow() + duration
	PlotService.SetConcertActive(
		player,
		true,
		deadline,
		activeCelebId,
		concertId,
		attendance / math.max(1, capacity)
	)
	task.delay(duration, finishConcert, player, concert)
	-- Кодекс фанатов: на каждом концерте приходят 1–3 фаната (выше на высоких тирах сцены)
	local arrivals = math.clamp(1 + math.floor((profile.Upgrades.Stage or 1) * 0.5), 1, 3)
	task.delay(0.35, function()
		if activeConcerts[player] ~= concert then
			return
		end
		local plot = PlotService.GetPlot(player)
		if
			not plot
			or plot.Model:GetAttribute("IsConcertActive") ~= true
			or plot.Model:GetAttribute("ShowId") ~= concertId
		then
			return
		end
		local ids: { string } = {}
		FanCodexService.BonusArrival(player,profile,ids)
  if profile.Guest then
   profile.Guest=false
   local bonus=CommerceRules.guest(profile,require(ReplicatedStorage.Shared.Config.FanCodexConfig).List)
   if bonus then table.insert(ids,bonus) else CommerceRules.cash(profile,12000) end
   EconomyService.PushState(player,true)
  end
  FanCodexService.RollArrivals(player, arrivals, nil, ids)
		if activeConcerts[player] == concert then
			plot.Model:SetAttribute("FanRoster", table.concat(ids, ","))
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
		Chart = concert.Chart,
		Lanes = lanes,
	})
	EconomyService.PushState(player, true)
	return true, nil
end

-- Only the manual validator and the private server automation scheduler call this.
local function applyResult(player:Player, concert:ActiveConcert, profile:any, venue:any, note:number, lane:number, now:number, result:string, automatic:boolean):boolean
	concert.LastHit[lane] = now
	local cue = concert.Chart[note]
	concert.HitAttempts += 1
	local delta = if result == "Perfect" then .4 elseif result == "Good" then .2 else -.15
	local hype = math.round(math.clamp(concert.Hype + delta, 1, concert.MicCap)*100)/100
	concert.Hype = hype
	local earned, ignition = 0, false
	if result == "Miss" then
		concert.Combo = 0
		concert.LastNote = note
	else
		concert.Combo = if note == concert.LastNote + 1 then concert.Combo + 1 else 1
		concert.LastNote = note
		local gold = cue.Kind == "Gold"
		if now >= concert.Fever then
			if concert.Energy == 100 then concert.Energy = 0 end
			concert.Energy = math.min(100,concert.Energy + (if result == "Perfect" then 17 else 12)*(if gold then 2 else 1))
			if concert.Energy == 100 then
				ignition = true
				concert.Fever = now + 4
				venue.Model:SetAttribute("FeverUntil", Workspace:GetServerTimeNow()+4)
			end
		end
		local streak = 1 + math.min(math.floor(concert.Combo/4),if concert.Lanes == 4 then 3 else 1)*.25
		-- Fractional notes accumulate before rounding. Gold is paid instantly,
  -- then subtracted exactly once when the concert closes.
  local weight=streak*(if gold then 2 else 1)*(if now<concert.Fever then 1.5 else 1)
  concert.BeatCredit=math.min(1.2,concert.BeatCredit+weight*.65/math.max(1,concert.TotalCues))
  local target=math.floor(concert.BasePay*concert.BeatCredit)
  earned=target-concert.Extra
  concert.Extra=target
  if gold then
			profile.RegisterCash += earned
			concert.Paid += earned
		end
	end
	local def = CelebConfig.ById[concert.CelebId]
	if result ~= "Miss" then
		concert.SuccessfulTaps += 1
		PlotService.PulseConcertLights(player, if result == "Perfect" then "FIRE" else "LIGHTS")
		if result == "Perfect" then
			concert.Perfects += 1
			if def.Role == "Streaming" then
				profile.OwnedCelebs[concert.CelebId].Listeners += math.clamp(2 + def.Tier, 3, 8) * EconomyService.FanMult()
			elseif def.Role == "Studio" then
				for _, artist in profile.OwnedCelebs do
					if artist.State == "Studio" and artist.StudioFinishTime then
						artist.StudioFinishTime = math.max(os.time(), artist.StudioFinishTime - 3)
					end
				end
			end
		end
	end
	if ignition and not concert.RareFanId then
		local fan = FanCodexService.Pick(profile, hype, true)
		if fan then
			concert.RareFanId = fan.Id
			local plot = PlotService.GetPlot(player)
			if plot and plot.Model:GetAttribute("ShowId") == concert.ConcertId then
				plot.Model:SetAttribute("MagnetId", fan.Id)
			end
			concert.RareArrivedAt = now + 2.8
			emit(player, "RareArrival", { ConcertId = concert.ConcertId, FanId = fan.Id })
		end
	end
	if ignition and (not concert.RareFanId or venue.Model:GetAttribute("EncoreSeen")) then
		-- Returning VIPs are cosmetic. Never bypass the Codex unlock criteria.
		local previous = venue.Model:GetAttribute("FanRoster") or ""
		venue.Model:SetAttribute("FanRoster", (if previous == "" then "" else tostring(previous)..",").."encore")
	end
	if ignition then venue.Model:SetAttribute("EncoreSeen",true) end
	emit(player, "TimingResult", {
		ConcertId = concert.ConcertId,
		Result = result,
		Automatic = automatic,
		ShowHype = hype,
		Lane = lane,
		Kind = cue.Kind,
		Energy = concert.Energy,
		ExtraCash = earned,
		Ignition = ignition,
		FeverEndsAt = Workspace:GetServerTimeNow()+math.max(0,concert.Fever-now),
		Note = note,
		Combo = concert.Combo,
		Extra = concert.Extra,
		Fever = now < concert.Fever,
	})
	return result ~= "Miss"
end

function ConcertService.Hit(player: Player, concertId: number, lane: number, note: number): boolean
	local concert = activeConcerts[player]
	local session = DataService.GetSession(player)
	if not concert or concert.ConcertId ~= concertId or not session then
		return false
	end
	if type(lane) ~= "number" or lane % 1 ~= 0 or lane < 1 or lane > concert.Lanes
		or type(note) ~= "number" or note % 1 ~= 0 or note <= concert.LastNote or note > #concert.Chart then
		return false
	end
	local venue = PlotService.GetPlot(player)
	if not venue or venue.Owner ~= player or venue.Model:GetAttribute("ShowId") ~= concertId
		or venue.Model:GetAttribute("IsConcertActive") ~= true then return false end
	local now = os.clock()
	if now >= concert.EndsAt or now - (concert.LastHit[lane] or -math.huge) < Timing.Cooldown then return false end
	local elapsed = now - concert.StartedAt - math.clamp(player:GetNetworkPing(), 0, 0.12)
	local nearest, distance = Timing.nearest(elapsed, concert.Chart, lane)
	if nearest ~= note or distance > Timing.InputWindow then return false end
	local cue = concert.Chart[note]
	local result = if lane == cue.Lane then Timing.judge(elapsed-cue.Time, concert.Lights, concert.Lanes) else "Miss"
	return applyResult(player,concert,session.Profile,venue,note,lane,now,result,false)
end

-- Wait until every legitimate manual hit can arrive (max latency allowance 120ms).
-- Auto-generated results use the same validated server-owned chart and reward path;
-- neither time nor rating is controlled by remote payloads.
function ConcertService.AutoStep(player:Player)
 local concert=activeConcerts[player]
 local session=DataService.GetSession(player)
 if not concert or not session then return end
 local profile=session.Profile
 local venue=PlotService.GetPlot(player)
 if not venue or venue.Owner~=player or venue.Model:GetAttribute("ShowId")~=concert.ConcertId
  or venue.Model:GetAttribute("IsConcertActive")~=true then return end
 local auto=profile.Passes and profile.Passes.AutoBeat==true and profile.Automation and profile.Automation.AutoBeat==true
 local now=math.min(os.clock(),concert.EndsAt)
 local elapsed=now-concert.StartedAt
 while concert.AutoCursor<=#concert.Chart do
  local index=concert.AutoCursor
  local cue=concert.Chart[index]
  local due=cue.Time+Timing.InputWindow+.12001
  if elapsed<due then break end
  concert.AutoCursor+=1
  if auto and index>concert.LastNote and elapsed-due<=.20 then
   -- Keep every cue playable, ~93% Perfect; occasional Good preserves natural timing and combo.
   local good=math.floor(index*.07+.5)>math.floor((index-1)*.07+.5)
   applyResult(player,concert,profile,venue,index,cue.Lane,now,if good then "Good" else "Perfect",true)
  end
 end
end

function ConcertService.ClaimGuest(player: Player, concertId: number): boolean
	local concert = activeConcerts[player]
	if
		not concert
		or concert.ConcertId ~= concertId
		or not concert.RareFanId
		or concert.GuestGranted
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
	concert.GuestGranted = true
	return FanCodexService.Grant(player, concert.RareFanId)
end

function ConcertService.ClearPlayer(player: Player)
	local concert = activeConcerts[player]
	if concert then
		if concert.RareFanId and not concert.GuestGranted then
			FanCodexService.Grant(player, concert.RareFanId)
		end
		PlotService.SetConcertActive(player, false, 0)
	end
	activeConcerts[player] = nil
end

function ConcertService.StartLoop()
	task.spawn(function()
		while true do
			task.wait(0.04)
			local now = os.clock()
			for player, concert in activeConcerts do
				if not player:IsDescendantOf(Players) then
					ConcertService.ClearPlayer(player)
				elseif now >= concert.EndsAt then
					finishConcert(player, concert)
				else
					ConcertService.AutoStep(player)
				end
			end
		end
	end)
end

return ConcertService
