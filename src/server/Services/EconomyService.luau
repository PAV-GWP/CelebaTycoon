--!strict
local CommerceRules = require(script.Parent.CommerceRules)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Streaming = require(script.Parent.Streaming)
local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local FanCodexConfig = require(Shared.Config.FanCodexConfig)
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local UpgradeConfig = require(Shared.Config.UpgradeConfig)
local EconomyMath = require(Shared.Math.EconomyMath)
local LevelConfig = require(Shared.Config.LevelConfig)

local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local LevelService = require(script.Parent.LevelService)
local PlotService = require(script.Parent.PlotService)
local QuestService = require(script.Parent.QuestService)

local Timing=require(Shared.Systems.ShowTiming)
local EconomyService = {}
local fanBoughtAt: {[Player]:number} = {}
local prBoostReadyAt: { [Player]: number } = {}
local concertCooldownProvider: ((player: Player) -> number)? = nil
local serverHypeEndsAt = 0
local stateSyncRemote: RemoteEvent? = nil
local notifyRemote: RemoteEvent? = nil
local careerNotice: ((Player, string) -> ())? = nil

function EconomyService.BindCareerNotice(send: (Player, string) -> ())
	careerNotice = send
end

local function notifyReserve(player: Player, profile: DataService.PlayerProfile)
	local send = careerNotice
	if send then
		send(player, EconomyMath.reserveText(profile))
	end
end

function EconomyService.CheckSpend(
	player: Player,
	profile: DataService.PlayerProfile,
	price: number,
	purpose: string?
): (boolean, string?)
	local allowed, _, reason = EconomyMath.spendQuote(profile, price, purpose)
	if reason == "ContractReserve" then
		notifyReserve(player, profile)
	end
	return allowed, reason
end

function EconomyService.BindRemotes(stateSync: RemoteEvent, notify: RemoteEvent)
	stateSyncRemote = stateSync
	notifyRemote = notify
end

function EconomyService.SetConcertCooldownProvider(provider: (player: Player) -> number)
	concertCooldownProvider = provider
end

function EconomyService.FanMult():number
 return if os.time()<serverHypeEndsAt then 2 else 1
end

function EconomyService.GetExternalMult(profile:any?): number
 local now=os.time()
 local giant=(ReplicatedStorage:GetAttribute("GiantUntil") or 0)>now
 return EconomyMath.externalMult(false,now<serverHypeEndsAt,EconomyConfig.ExternalMultCap)
  *(if giant then 1.5 else 1)*(if profile then CommerceRules.mult(profile,now,false) else 1)
end

function EconomyService.GetUpgradeBonus(
	profile: DataService.PlayerProfile,
	upgradeId: UpgradeConfig.UpgradeId
): number
	local def = UpgradeConfig.ById[upgradeId]
	local lvl = profile.Upgrades[upgradeId]
	if lvl <= 0 then
		return if upgradeId == "LightsFX" then UpgradeConfig.DefaultTapBonusPerCue else 0
	end
	return def.BonusByLevel[math.min(lvl, def.MaxLevel)] or 0
end

function EconomyService.GetNextGoalCost(profile: DataService.PlayerProfile): number
 local stage=profile.Upgrades.Stage
 local item=UpgradeConfig.StageStatus(profile.Upgrades).NextItem
 local goal=if item then UpgradeConfig.ById[item.Branch].Prices[item.Level] else nil
 if goal==0 then
  local stageStatus=UpgradeConfig.StageStatus(profile.Upgrades)
  for _,row in stageStatus.Targets do
   local cost=UpgradeConfig.ById[row.Branch].Prices[profile.Upgrades[row.Branch]+1]
   if cost and cost>0 and (goal==0 or cost<goal) and profile.Upgrades[row.Branch]<row.Level then goal=cost end
  end
 end
 for _,celeb in CelebConfig.List do
  if not profile.OwnedCelebs[celeb.Id] and profile.ManagerLevel>=celeb.Requirements.ManagerLevel then
   local eligible=true
   for _,k in UpgradeConfig.Order do
    if profile.Upgrades[k]<((celeb.Requirements :: any)[k] or 0) then eligible=false;break end
   end
   if eligible and (not goal or goal<=0 or celeb.ContractPrice<goal) then goal=celeb.ContractPrice end
  end
 end
 return math.max(100,goal or UpgradeConfig.ById.Stage.Prices[stage]*.25)

end

EconomyService.GetNextGoalPrice=EconomyService.GetNextGoalCost
local function music(
	profile: DataService.PlayerProfile,
	span: number,
	offline: boolean,
	cap: number
): any
	local level = LevelService.GetLevelDef(profile)
	local _,sets=FanCodexConfig.Collections(profile.ClaimedCodexRewards)
	local bonus = FanCodexConfig.PassiveBonus(profile.ClaimedCodexRewards)
		+ level.PassiveBonus
		+ level.GlobalBonus
		+ EconomyService.GetUpgradeBonus(profile, "MicSound")
		+ EconomyService.GetUpgradeBonus(profile, "Cars")
	return Streaming.evaluate(
		profile,
		CelebConfig,
		bonus,
		(if offline then CommerceRules.mult(profile,os.time(),true) else EconomyService.GetExternalMult(profile))*sets,
		os.time(),
		span,
		if offline then EconomyConfig.OfflineEfficiency else 1,
		cap,
 UpgradeConfig.StageIncome(profile.Upgrades.Stage),
 if offline then 1 else EconomyService.FanMult()
	)
end
-- The reference quote and concert booking use the exact same price path.
function EconomyService.ShowQuote(profile:any,def:any,attendance:number,program:number,combo:number):number
 local lvl=LevelService.GetLevelDef(profile)
 local member=profile.OwnedCelebs[def.Id]
 local released=math.clamp(if member then member.TracksReleased or 0 else 0,0,CelebConfig.MaxTracksPerCeleb)
 local bonusPercent=math.round(100*CelebConfig.StudioTrackBonusPerTrack)*released
 local ticket=EconomyMath.ticket(def.BaseArtistTicket,profile.Upgrades.Stage,
  EconomyService.GetUpgradeBonus(profile,"Stage"),EconomyService.GetUpgradeBonus(profile,"MicSound"))
 local perks=1+.1*(lvl.ConcertBonus+lvl.GlobalBonus+EconomyService.GetUpgradeBonus(profile,"Cars"))
 local base=EconomyMath.showPay(attendance,ticket,combo,program,perks*CelebConfig.RoleBonuses[def.Role].ConcertPayoutMult
  *EconomyService.GetExternalMult(profile)*CommerceRules.showMult(profile))
 return base+math.floor(base*bonusPercent/100)
end
export type ShowForecast = {
	Gate:number,Low:number,High:number,RawXP:number,XP:number,Seats:number,Attendance:number,
	Capacity:number,Demand:number,FanWave:boolean,ActiveRelease:boolean,Ad:boolean,MicSound:number,
	Fans:number,Base:number,Mult:number,Lounge:boolean,MinFans:number,MaxFans:number,PerfectFans:number,
	Prestige:boolean,TourReputation:number,StudioJobs:number,Section:Timing.Section,ChartCount:number,FlightDuration:number,
}
function EconomyService.IsRecording(artist:any,now:number):boolean
	return artist.State=="Studio" and type(artist.StudioFinishTime)=="number" and artist.StudioFinishTime>now
end
local function showRevenue(p:any,def:any,cap:number,program:any,now:number)
 local member=p.OwnedCelebs[def.Id]
 local fans=member.Listeners
 local career=p.Career
 local teaser=career~=nil and career.Tickets~=nil and p.OwnedCelebs[career.Tickets]~=nil
 local radio=if career then career.Radio else nil
 local onAir=radio~=nil and radio.Id~=nil and p.OwnedCelebs[radio.Id]~=nil and (tonumber(radio.Ends) or 0)>now
 local wave=career~=nil and career.FanWave==true
 local released=math.clamp(member.TracksReleased or 0,0,CelebConfig.MaxTracksPerCeleb)
 local activeRelease=Streaming.activeRelease(p,def.Id,now)
 local seats,demand=Streaming.attendance(cap,fans,p.Upgrades.Stage,released,activeRelease,teaser or onAir,wave)
 local gate=EconomyService.ShowQuote(p,def,seats,program.CashMult,1)
 if teaser then
     gate=math.floor(gate*1.25)
 end
 local merch,lounge=false,false
 if career then
  for _,item in career.Items do
   if item.LocalX then
    merch=merch or item.ItemId=="Merch"
    lounge=lounge or item.ItemId=="Lounge"
   end
  end
 end
 local pay=if merch then math.floor(gate*1.05) else gate
 return pay,gate,seats,demand,activeRelease,teaser or onAir,wave,lounge
end
function EconomyService.PlanShow(p:any,def:any,key:string,cap:number,tutorial:boolean,seed:number):(ShowForecast,{Timing.Cue})
 local program=(EconomyConfig.ConcertPrograms :: any)[if tutorial then "Cash" else key] or EconomyConfig.ConcertPrograms.Cash
 local now=os.time()
 local pay,gate,seats,demand,activeRelease,ad,wave,lounge=showRevenue(p,def,cap,program,now)
 local fans=p.OwnedCelebs[def.Id].Listeners
 local career=p.Career
 local base=if tutorial then EconomyConfig.TutorialConcertXp else EconomyConfig.XpPerConcertBase+EconomyConfig.XpPerConcertTier*def.Tier
 local xp=math.floor(base*program.XpMult*(1+EconomyService.GetUpgradeBonus(p,"Promo"))*UpgradeConfig.StageXP(p.Upgrades.Stage))
 local mult=program.ListenersMult*CelebConfig.RoleBonuses[def.Role].ListenersMult*EconomyService.FanMult()*(if (p.Boosts.All or 0)>os.time() then 2 else 1)
 local stage=p.Upgrades.Stage
 local flight=if stage>=8 and seats>80 and (not career or career.NoFlight~=true) then Timing.FlightDuration else 0
 local chart=Timing.chart(def.Id,seed,stage,Timing.Duration,Timing.Countdown+flight)
 local prestige=not tutorial and key=="XP" and p.ManagerLevel>=30
 if prestige then xp=0 end
 local jobs=0
 for _,artist in p.OwnedCelebs do
  if EconomyService.IsRecording(artist,now) then jobs+=1 end
 end
 local q:ShowForecast={
  Prestige=prestige,TourReputation=if career then career.TourReputation or 0 else 0,
  StudioJobs=jobs,Section=Timing.section(stage),ChartCount=#chart,FlightDuration=flight,
  MinFans=0,MaxFans=0,PerfectFans=0,
  Gate=gate,Low=pay,High=pay+math.floor(gate*1.2),RawXP=xp,XP=xp*LevelService.XpFactor(p),
  Seats=seats,Attendance=seats,Capacity=cap,Demand=demand,FanWave=wave,
  ActiveRelease=activeRelease,Ad=ad,MicSound=math.clamp(p.Upgrades.MicSound or 0,0,15),
  Fans=fans,Base=def.BaseConcertListeners,Mult=mult,Lounge=lounge,
 }
 q.MinFans=EconomyService.Gain(q,0)
 q.PerfectFans=if def.Role=="Streaming" then math.clamp(2+def.Tier,3,8)*EconomyService.FanMult() else 0
 q.MaxFans=EconomyService.Gain(q,1)+q.PerfectFans*q.ChartCount
 return q,chart
end
function EconomyService.Forecast(p:any,def:any,key:string,cap:number,tutorial:boolean):ShowForecast
 local q=EconomyService.PlanShow(p,def,key,cap,tutorial,0)
 return q
end
function EconomyService.Gain(q:any,quality:number):number
 local _,gain=Streaming.show(q.Seats,q.Capacity or q.Seats,math.clamp(quality,0,1),q.Fans,q.Base,q.Mult)
 if q.Lounge then gain=math.ceil(gain*1.05) end
 local sound=q.MicSound or 0
 return math.floor(gain*(100+4*sound)/100)+sound
end
function EconomyService.GetReferenceNeed(profile:any):number
 local u=profile.Upgrades
 local item=UpgradeConfig.StageStatus(u).NextItem
 local nextCost=if item then UpgradeConfig.ById[item.Branch].Prices[item.Level] else 0
 local price=EconomyMath.fanPrice(u.FanCapacity or 0)
 local need=math.max(nextCost,if EconomyMath.isFinite(3*price) then 3*price else 0)
 for _,def in CelebConfig.List do
  if not profile.OwnedCelebs[def.Id] and profile.ManagerLevel>=def.Requirements.ManagerLevel then
   local eligible=true
   for _,k in UpgradeConfig.Order do
    if u[k]<((def.Requirements :: any)[k] or 0) then eligible=false; break end
   end
   if eligible then need=math.max(need,def.ContractPrice); break end
  end
 end
 local def=profile.ActiveStageCeleb and CelebConfig.ById[profile.ActiveStageCeleb]
 local rate=music(profile,0,false,0).Rate
 if def and profile.OwnedCelebs[def.Id] then
  -- Sustainable Cash program at neutral rhythm, never price in a hypothetical perfect run.
  rate+=EconomyService.Forecast(profile,def,"Cash",EconomyMath.capacity(u.Stage,u.FanCapacity or 0),false).Low
   /(EconomyConfig.ConcertDurationSec+EconomyConfig.ConcertCooldownAfterEndSec)
 end
 return math.max(need,math.floor(180*rate))
end

function EconomyService.MusicAction(player: Player, op: string, id: string, index: number, automatic: boolean?)
	local session = DataService.GetSession(player)
	if not session then
		return
	end
	local profile = session.Profile
	if Streaming.action(
		profile, CelebConfig.ById, op, id, index, os.time(), EconomyService.FanMult(),
		if op == "Promote" then music(profile, 0, false, 0) else nil,
		function()
			notifyReserve(player, profile)
		end,
		automatic == true
	) then
		PlotService.ApplyProfileVisuals(player, session.Profile)
		LevelService.SyncLeaderstats(player, session.Profile)
		EconomyService.PushState(player, true)
	end
end

local function artistDeltas(profile:any,capacity:number,stats:any,cash:ShowForecast?):{[string]:{Streams:number,Gate:number}}
	local result:{[string]:{Streams:number,Gate:number}} = {}
	if not next(profile.OwnedCelebs) then return result end
	local active = profile.ActiveStageCeleb
	local now = os.time()
	for id,member in profile.OwnedCelebs do
		local def = CelebConfig.ById[id]
		if not def then continue end
		local row = stats.Artists[id]
		local rate = if row then row.Rate else 0
		local mult = CelebConfig.RoleBonuses[def.Role].AdsPassiveMult
		local baseRate = if member.State == "Ads" and mult > 0 then rate / mult else rate
		local gate = if id == active and cash then cash.Low
			else showRevenue(profile,def,capacity,EconomyConfig.ConcertPrograms.Cash,now)
		result[id] = {Streams=baseRate*(mult-1),Gate=math.max(0,gate)}
	end
	return result
end

function EconomyService.BuildClientSnapshot(session: DataService.SessionRecord)
	local profile = session.Profile
	local stats = music(profile, 0, false, 0)
	local nextGoal = EconomyService.GetNextGoalCost(profile)
	local forecasts:any={}
 local n=profile.Upgrades.FanCapacity or 0
 local capacity=EconomyMath.capacity(profile.Upgrades.Stage,n)
 local active=profile.ActiveStageCeleb
 local delta=0
 if active and profile.OwnedCelebs[active] then
  local def=CelebConfig.ById[active]
  for _,key in EconomyConfig.ConcertProgramOrder do
   forecasts[key]=EconomyService.Forecast(profile,def,key,capacity,profile.OnboardingStep<4)
  end
  local nextCapacity=EconomyMath.capacity(profile.Upgrades.Stage,n+1)
  delta=EconomyService.Forecast(profile,def,"Cash",nextCapacity,profile.OnboardingStep<4).Low-forecasts.Cash.Low
 end
 local plot=PlotService.GetPlot(session.Player)
 local demand=if forecasts.Cash then forecasts.Cash.Demand else 0
 if plot and plot.Owner==session.Player and plot.Model then
  QuestService.ObserveAttendance(profile,capacity,math.min(capacity,demand),plot.Model:GetAttribute("IsConcertActive")==true)
 end
 if plot and plot.Owner==session.Player and plot.Model and (
  plot.Model:GetAttribute("GateDelta")~=delta or plot.Model:GetAttribute("BoardLanguage")~=profile.Settings.Language
  or plot.Model:GetAttribute("FanDemand")~=demand or plot.Model:GetAttribute("FanCapacity")~=capacity
 ) then
  plot.Model:SetAttribute("FanDemand",demand)
  plot.Model:SetAttribute("BoardLanguage",profile.Settings.Language)
  plot.Model:SetAttribute("GateDelta",delta)
  PlotService.UpdateFans(session.Player,profile)
 end
	local seconds: {[string]:number} = {}
	local contractSpent = 0
	local levelRewards = 0
	for level = 1, math.min(profile.ManagerLevel, LevelConfig.MaxLevel) do
		if profile.ClaimedLevels[tostring(level)] then
			levelRewards += LevelConfig.List[level].CashReward or 0
		end
	end
	for id in profile.OwnedCelebs do
		local def = CelebConfig.ById[id]
		contractSpent += def.ContractPrice
		seconds[id]=CommerceRules.duration(profile,EconomyMath.studioDurationSec(def.StudioDurationSec,CelebConfig.RoleBonuses[def.Role].StudioDurationMult,LevelService.GetLevelDef(profile).StudioSpeedBonus))
	end
	return {
		RecordSeconds = seconds,
		ArtistDeltas = artistDeltas(profile,capacity,stats,forecasts.Cash),
  Forecasts=forecasts,Capacity=capacity,Demand=demand,Attendance=math.min(capacity,demand),GateDelta=delta,
  FanWave=forecasts.Cash~=nil and forecasts.Cash.FanWave==true,
  OfflineInfo=(session :: any).OfflineInfo,
  IntroSeen=profile.IntroSeen,ArenaStyle=profile.ArenaStyle,DailyRewards=profile.DailyRewards, Passes=profile.Passes, FriendBonusPercent=profile.FriendBonusPercent,
  Automation=profile.Automation, AutoUpgrade=profile.AutoUpgrade, Boosts=profile.Boosts, StarterPurchased=profile.StarterPurchased, GroupClaimed=profile.GroupClaimed,
  StudioSlots=Streaming.capacity(profile),
		Version = session.SyncVersion,
		Music = stats,
		Career = profile.Career,
		Stars = next(profile.ClaimedCodexRewards or {}) ~= nil,
		Cash = math.floor(profile.Cash),
		WalletContractSpent = contractSpent,
		WalletLevelRewards = levelRewards,
		TotalEarned = math.floor(profile.TotalEarned),
		RegisterCash = math.floor(profile.RegisterCash),
		PassivePerSec = math.floor(stats.Rate * 10) / 10,
		XP = profile.XP,
		ManagerLevel = profile.ManagerLevel,
		ClaimedLevels = profile.ClaimedLevels,
		OnboardingStep = profile.OnboardingStep,
		TrashCleared = profile.TrashCleared,
		Upgrades = profile.Upgrades,
		-- Recomputed from persisted purchases, including pre-gate profiles.
		MaxArena = UpgradeConfig.StageStatus(profile.Upgrades).MaxArena,
		OwnedCelebs = profile.OwnedCelebs,
		ActiveStageCeleb = profile.ActiveStageCeleb,
		Customization = profile.Customization,
		Settings = profile.Settings,
		PendingOfflineCash = profile.PendingOfflineCash,
		NextGoalCost = nextGoal,
		PrBoostCost = EconomyMath.prBoostCost(
			nextGoal,
			EconomyConfig.PrBoostGoalFraction,
			EconomyConfig.PrBoostMinCost
		),
		PrBoostReadyAt = prBoostReadyAt[session.Player] or 0,
		ConcertCooldownEndsAt = if concertCooldownProvider
			then concertCooldownProvider(session.Player)
			else 0,
		ServerHypeEndsAt = serverHypeEndsAt,
		Quest = QuestService.Compute(session.Player, profile),
		UnlockedFans = profile.UnlockedFans,
		ClaimedCodexRewards = profile.ClaimedCodexRewards,
	}
end

function EconomyService.PushState(player: Player, force: boolean?)
	local session = DataService.GetSession(player)
	local remote = stateSyncRemote
	if not session or not remote then
		return
	end
	local now = os.clock()
	if not force and (now - session.LastSyncAt) < EconomyConfig.SyncMinIntervalSec then
		return
	end
	session.SyncVersion += 1
	session.LastSyncAt = now
	remote:FireClient(player, EconomyService.BuildClientSnapshot(session))
end

function EconomyService.Notify(player: Player, key: string, params: { [string]: any }?)
	local remote = notifyRemote
	if remote then
		remote:FireClient(player, key, params)
	end
end

function EconomyService.ApplyOfflineIncomeOnJoin(player: Player)
	local session = DataService.GetSession(player)
	if not session then
		return
	end
	local profile = session.Profile
	if profile.LastLogoutTime <= 0 then
		return
	end
	local logout = profile.LastLogoutTime
	local elapsed = os.time() - logout
	profile.LastLogoutTime = 0
	if elapsed <= 0 then
		return
	end
	local duration = math.min(elapsed, (LevelService.GetLevelDef(profile).OfflineCapHours + (if profile.Passes.VIP then 2 else 0)) * 3600)
	local cap = math.max(
		EconomyConfig.OfflineMinCapCash,
		math.floor(EconomyService.GetNextGoalCost(profile) * EconomyConfig.OfflineGoalCapFraction)
	)
	local limit=cap*CommerceRules.mult(profile,os.time(),true)
 local remaining=math.max(0,limit-profile.PendingOfflineCash)
 local deltas:{[string]:number}={}
 for id,d in profile.OwnedCelebs do deltas[id]=math.floor(d.Listeners) end
 local settlement=music(profile,duration,true,remaining)
 local readyCount=0
 for id,d in profile.OwnedCelebs do
  local growth=math.floor(d.Listeners)-deltas[id]
  if growth>0 then deltas[id]=growth else deltas[id]=nil end
  local artist=profile.Music.Artists[id]
  if artist then
   for _,track in artist.Tracks do
    if track.Status=="Ready" then readyCount+=1 end
   end
  end
 end
 local gained=settlement.Paid
 local rate=settlement.Rate*EconomyConfig.OfflineEfficiency
 local maxTime=(LevelService.GetLevelDef(profile).OfflineCapHours+(if profile.Passes.VIP then 2 else 0))*3600
 local info={
  Limit=math.floor(limit),Seconds=if rate>0 then math.ceil(remaining/rate) else nil,
  MaxTime=maxTime,Amount=math.floor(gained),ListenerDeltas=deltas,ReadyCount=readyCount,
  SettlementId=tostring(player.UserId).."/"..tostring(logout),Claimed=false,
 }
 ;(session :: any).OfflineInfo=info
	if gained > 0 then
		profile.PendingOfflineCash += gained
		task.spawn(DataService.SavePlayer,player,false)
		if profile.PendingOfflineCash >= EconomyConfig.OfflineMinNotifyCash then
			EconomyService.Notify(
				player,
				"NOTIFY_OFFLINE_CASH",
				{ amount = profile.PendingOfflineCash }
			)
		end
	end
end

function EconomyService.CanReachPlotItem(
	player: Player,
	model: Instance,
	item: Instance?,
	maxDistance: number
): boolean
	if player.Parent ~= Players
		or not model:IsDescendantOf(workspace)
		or model:GetAttribute("OwnerUserId") ~= player.UserId
		or not item
		or not item:IsA("BasePart")
		or not item:IsDescendantOf(model)
		or not EconomyMath.isFinite(maxDistance)
		or maxDistance <= 0
	then
		return false
	end
	local character = player.Character
	if not character or not character:IsDescendantOf(workspace) then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or not (humanoid.Health > 0) then
		return false
	end
	return (root.Position - item.Position).Magnitude <= maxDistance
end

function EconomyService.ClearTrash(player: Player, trashId: string): boolean
	local session = DataService.GetSession(player)
	local plot = PlotService.GetPlot(player)
	if not session or session.Player ~= player or not DataService.CanMutate(player)
		or not plot or plot.Owner ~= player or not plot.Model
		or type(trashId) ~= "string" or not table.find(EconomyConfig.TrashIds, trashId)
	then
		return false
	end
	local profile = session.Profile
	if profile.TrashCleared[trashId] then
		return false
	end

	local tp = plot.TrashParts and plot.TrashParts[trashId]
	if not EconomyService.CanReachPlotItem(player, plot.Model, tp, EconomyConfig.TrashDistanceStuds) then
		return false
	end

	profile.TrashCleared[trashId] = true
	profile.Cash += EconomyConfig.TrashRewardCash
	profile.TotalEarned += EconomyConfig.TrashRewardCash
	local leveled = LevelService.AddXp(player, profile, EconomyConfig.TrashRewardXp)

	local clearedCount = 0
	for _, id in EconomyConfig.TrashIds do
		if profile.TrashCleared[id] then
			clearedCount += 1
		end
	end
	if clearedCount >= #EconomyConfig.TrashIds and profile.OnboardingStep < 2 then
		profile.OnboardingStep = 2
		Analytics.LogOnboardingStep(player, "TrashCleared")
	end

	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.Notify(
		player,
		"NOTIFY_TRASH_CLEARED",
		{ cash = EconomyConfig.TrashRewardCash, item = trashId }
	)
	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.CollectRegister(player: Player, requireDistance: boolean): boolean
	local session = DataService.GetSession(player)
	local plot = PlotService.GetPlot(player)
	if not session or not plot then
		return false
	end
	local profile = session.Profile
	local whole = math.floor(profile.RegisterCash)
	if whole < 1 then
		return false
	end

	if requireDistance and plot.CollectPad then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return false
		end
		if
			(root.Position - plot.CollectPad.Position).Magnitude
			> EconomyConfig.CollectDistanceStuds
		then
			return false
		end
	end

	local firstShow = player:GetAttribute("FirstShowAtBooth") == true
	if firstShow then
		player:SetAttribute("FirstShowAtBooth", nil)
	end
	profile.RegisterCash -= whole
	profile.Cash += whole
	profile.TotalEarned += whole
	LevelService.SyncLeaderstats(player, profile)
	PlotService.EmitCashBurst(player)
	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.Notify(player, "NOTIFY_CASH_COLLECTED", {
		amount = whole,
		firstShow = firstShow,
		waitSec = if concertCooldownProvider
			then math.max(0, concertCooldownProvider(player) - os.time())
			else 0,
	})
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.BuyFanCapacity(player:Player):(boolean,string?)
 local session=DataService.GetSession(player)
 local plot=PlotService.GetPlot(player)
 if not session or not plot or plot.Model:GetAttribute("OwnerUserId")~=player.UserId then return false,"NoPlot" end
 local board=plot.Model:FindFirstChild("FanCapacityBoard")
 local screen=board and board:FindFirstChild("Screen",true)
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 if not screen or not screen:IsA("BasePart") or not root or not root:IsA("BasePart") or (root.Position-screen.Position).Magnitude>14 then return false,"TooFar" end
 local now=os.clock()
 if now-(fanBoughtAt[player] or -math.huge)<.16 then return false,"Cooldown" end
 fanBoughtAt[player]=now
 local profile=session.Profile
 local n=EconomyMath.fanLevel(profile.Upgrades.FanCapacity)
 local price=EconomyMath.fanPrice(n)
 if not EconomyMath.isFinite(price) or price<=0 or n<(profile.Upgrades.FanCapacity or 0) then return false,"NumberLimit" end
 local allowed,reason=EconomyService.CheckSpend(player,profile,price,"FanCapacity")
 if not allowed then return false,reason end
 profile.Cash-=price
 profile.Upgrades.FanCapacity=n+1
 PlotService.UpdateFans(player,profile)
 LevelService.SyncLeaderstats(player,profile)
 EconomyService.PushState(player,true)
 return true,nil
end

function EconomyService.BuyUpgrade(
	player: Player,
	upgradeId: UpgradeConfig.UpgradeId
): (boolean, string?)
	local session = DataService.GetSession(player)
	if not session then
		return false, "NoSession"
	end
	local profile = session.Profile
	local def = UpgradeConfig.ById[upgradeId]
	if not def then
		return false, "InvalidUpgrade"
	end
	local current = profile.Upgrades[upgradeId]
	if current >= def.MaxLevel then
		return false, "MaxLevel"
	end
	local status = UpgradeConfig.StageStatus(profile.Upgrades)
	if upgradeId == "Stage" then
		if not status.Complete then
			EconomyService.Notify(
				player,
				"MissingStageComponents",
				{ count = status.Count, total = status.Total }
			)
			return false, "MissingStageComponents"
		end
	elseif current >= (status.Limits[upgradeId] or 0) then
		return false, "LockedStage"
	end
	local price = def.Prices[current + 1]
	if not price or not EconomyMath.isFinite(price) or price < 0 then
		return false, "InvalidPrice"
	end
	local allowed, reason = EconomyService.CheckSpend(player, profile, price, "Upgrade")
	if not profile.OwnedCelebs.twelve_twelve then
		return false, if reason == "ContractReserve" then reason else "HireFirst"
	end
	if not allowed then
		return false, reason
	end

	-- No yield between validation and debit. Existing levels are never reset.
	profile.Cash -= price
	local nextLvl = current + 1
	profile.Upgrades[upgradeId] = nextLvl
	if upgradeId == "Promo" and profile.Career then
		(profile.Career :: any).PromoSeen = true
	end
	if upgradeId == "Stage" and profile.OnboardingStep == 4 then
		profile.OnboardingStep = 5
	end
	local xpGain = if price == 0 then 0 else EconomyConfig.XpPerUpgradeLevel * nextLvl * UpgradeConfig.StageXP(nextLvl)
	local leveled = LevelService.AddXp(player, profile, xpGain)
	PlotService.ApplyProfileVisuals(player, profile)
	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
	return true, nil
end

function EconomyService.BuyPrBoost(player: Player): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local now = os.clock()
	if now < (prBoostReadyAt[player] or 0) then
		return false
	end

	local profile = session.Profile
	local activeId = profile.ActiveStageCeleb
	if not activeId or not profile.OwnedCelebs[activeId] then
		return false
	end
	local cost = EconomyMath.prBoostCost(
		EconomyService.GetNextGoalCost(profile),
		EconomyConfig.PrBoostGoalFraction,
		EconomyConfig.PrBoostMinCost
	)
	if not EconomyService.CheckSpend(player, profile, cost, "PrBoost") then
		return false
	end

	profile.Cash -= cost
	if profile.Career then
		(profile.Career :: any).PromoSeen = true
	end
	prBoostReadyAt[player] = now + EconomyConfig.PrBoostCooldownSec
	profile.OwnedCelebs[activeId].Listeners += EconomyConfig.PrBoostListenersReward * EconomyService.FanMult()
	local leveled = LevelService.AddXp(player, profile, EconomyConfig.PrBoostXpReward)
	EconomyService.Notify(player, "NOTIFY_PR_BOOST")
	if leveled then
		EconomyService.Notify(player, "NOTIFY_LEVEL_UP")
	end
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.TakeOfflineCash(player:Player,profile:any,intent:any?):number
 local session=DataService.GetSession(player)
 if not session or session.Profile~=profile then return 0 end
 local info=(session :: any).OfflineInfo
 if intent and intent.SettlementId and (not info or info.SettlementId~=intent.SettlementId) then
  return 0
 end
 if info and info.Claimed then return 0 end
 local amount=if intent then math.min(profile.PendingOfflineCash,intent.Amount) else math.floor(profile.PendingOfflineCash)
 if amount<=0 then return 0 end
 profile.PendingOfflineCash=if intent then profile.PendingOfflineCash-amount else 0
 if info and profile.PendingOfflineCash<1 then info.Claimed=true end
 return amount
end

function EconomyService.ClaimOfflineCash(player: Player): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	local amount = EconomyService.TakeOfflineCash(player,profile,nil)
	if amount <= 0 then return false end
	profile.Cash += amount
	profile.TotalEarned += amount
	task.spawn(DataService.SavePlayer,player,false)
	LevelService.SyncLeaderstats(player, profile)
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.SetCustomization(
	player: Player,
	colorPreset: string,
	themeId: string
): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	local colorDef = CustomizationConfig.ColorPresets[colorPreset]
	local themeDef = CustomizationConfig.Themes[themeId]
	if not colorDef or not themeDef then
		return false
	end
	if colorDef.RequiresVip and not profile.Passes.VIP then
		return false
	end
	if profile.ManagerLevel < themeDef.RequiredLevel then
		return false
	end
	profile.Customization.ColorPreset = colorPreset
	profile.Customization.ThemeId = themeId
	PlotService.ApplyProfileVisuals(player, profile)
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.UpdateSettings(
	player: Player,
	musicVol: number,
	sfxVol: number,
	lang: "RU" | "EN",
	muted: boolean?
): boolean
	local session = DataService.GetSession(player)
	if not session then
		return false
	end
	local profile = session.Profile
	profile.Settings.MusicVolume = musicVol
	profile.Settings.SfxVolume = sfxVol
	profile.Settings.Language = lang
	if muted ~= nil then
		profile.Settings.Muted = muted
	end
	EconomyService.PushState(player, true)
	return true
end

function EconomyService.ActivateServerHype(durationSec: number)
	local now = os.time()
	serverHypeEndsAt = math.max(serverHypeEndsAt, now) + math.max(60, durationSec)
 ReplicatedStorage:SetAttribute("ServerHypeUntil",serverHypeEndsAt)
	for _, player in Players:GetPlayers() do
		EconomyService.PushState(player, true)
	end
end

function EconomyService.ClearPlayer(player: Player)
	fanBoughtAt[player] = nil
	prBoostReadyAt[player] = nil
end

function EconomyService.StartPassiveLoop()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local session = DataService.GetSession(player)
				if session then
					local profile = session.Profile
					local passive = music(profile, 1, false, math.huge).Paid
					if passive > 0 then
						-- Храним точное дробное значение в кассе; округляем только для показа.
						profile.RegisterCash += passive
					end
					-- Надёжный сбор кассы по дистанции (не зависит только от Touched)
					local plot = PlotService.GetPlot(player)
					if plot and plot.CollectPad then
						local char = player.Character
						local root = char and char:FindFirstChild("HumanoidRootPart")
						if
							root
							and root:IsA("BasePart")
							and (root.Position - plot.CollectPad.Position).Magnitude <= 8
							and profile.RegisterCash >= 1
						then
							EconomyService.CollectRegister(player, false)
						end
						PlotService.UpdateRegister(player, profile.RegisterCash)
					end
					EconomyService.PushState(player, false)
				end
			end
		end
	end)
end

return EconomyService
