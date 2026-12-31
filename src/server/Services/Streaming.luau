--!strict
-- Pure server domain. Both live sessions and the Lune pacing model call these functions.
local S = {}
local EconomyMath = if game then require(game:GetService("ReplicatedStorage").Shared.Math.EconomyMath) else nil

local function canSpendMusic(p: any, cost: number, onReserve: (() -> ())?): boolean
	if not (cost > 0 and cost < math.huge) then
		return false
	end
	if EconomyMath then
		local allowed, _, reason = EconomyMath.spendQuote(p, cost, "Music")
		if reason == "ContractReserve" and onReserve then
			onReserve()
		end
		return allowed
	end
	-- Standalone pacing runs have no Roblox DataModel.
	return type(p.Cash) == "number" and p.Cash < math.huge and p.Cash >= cost
		and (p.OwnedCelebs.twelve_twelve ~= nil or p.Cash - cost >= 100)
end
S.Order = { "Recommendations", "Monetization", "Marketing" }
S.Steps = { Recommendations = 25, Marketing = 25, Monetization = 15 }
S.Prices = { 120, 550, 3000, 15000, 60000 }
local titles:{[string]:{string}}={
 twelve_twelve={"Stairwell Light","Last Tram","Tape Lantern","Velvet Pixel","Two Moons Up"},
 gloom_lord={"Tunnel Light","Static Drift","Cinder Bloom","Glass Raven","Quiet Voltage"},
 crazy_k1d={"Pocket Spring","Dead String Double","Bubble Riot","Sticker Rush","Jelly Comet"},
 igor_kryp={"Flash Frame","Glass Lift","Rain Ticket","Copper Mile","Roof Letters"},
 bratan={"After Shift","Opposite Lane","Bench Stories","Gold Tram","Home Frequency"},
}
S.TracksPerArtist=5
function S.adCapacity(stage:number):number return if stage>=10 then 5 else 3 end
local function num(v: any, cap: number): number
	return if type(v) == "number" and v == v then math.clamp(v, 0, cap) else 0
end
local function obj(v: any): any
	return if type(v) == "table" then v else {}
end
local function track(id: string, i: number, status: string, raw: any, now: number): any
	local t = obj(raw)
	return {
		Id = id .. "_" .. i,
		Artist = id,
		Title = if titles[id] then titles[id][i] else id.." "..i,
		Status = status,
		Released = if status == "Live" then math.floor(num(t.Released, now)) else 0,
		ManualPremiere = status == "Live" and t.ManualPremiere == true,
		Plays = num(t.Plays, 1e15),
		Earned = num(t.Earned, 1e15),
		Promo = math.floor(num(t.Promo, 3)),
	}
end
function S.restore(raw: any, owned: any, now: number): any
	local old = obj(raw)
	local m: any = { Levels = {}, Artists = {}, Cooldown = math.floor(num(old.Cooldown, now + 60)) }
	m.Levels.Distribution = math.floor(num(obj(old.Levels).Distribution, 5))
	for _, k in S.Order do
		m.Levels[k] = math.floor(num(obj(old.Levels)[k], 5))
	end
	for id, d in owned do
		local a = obj(obj(old.Artists)[id])
		local songs = obj(a.Tracks)
        local best=obj(a.Best)
		local list: any = {}
		-- Legacy releases have no known date. Zero marks a mature back catalogue.
		for i = 1, d.TracksReleased do
			list[i] = track(id, i, "Live", songs[i], now)
		end
		local i = d.TracksReleased + 1
		if i <= S.TracksPerArtist then
			if d.StudioFinishTime or d.StudioRemainingSec then
				list[i] = track(id, i, "Recording", nil, now)
			elseif obj(songs[i]).Status == "Ready" then
				list[i] = track(id, i, "Ready", nil, now)
			end
		end
		local history: any = {}
		for n = 1, 11 do
			local h = obj(obj(a.History)[n])
			if type(h.Time) == "number" and h.Time > now - 660 and h.Time <= now then
				table.insert(history, { Time = h.Time, Fans = num(h.Fans, d.Listeners) })
			end
		end
		if #history == 0 then
			table.insert(history, { Time = now, Fans = d.Listeners })
		end
		m.Artists[id] = {
			Tracks = list,
            Best = if num(best.Seats,1e12)>0 then {
              Seats=math.floor(num(best.Seats,1e12)), Cash=num(best.Cash,1e30),
              Combo=math.floor(num(best.Combo,100)), Accuracy=num(best.Accuracy,100)
            } else nil,
			History = history,
			BoostUntil = num(a.BoostUntil, now + 120),
			LastShow = num(a.LastShow, now),
			BannerProgress = num(a.BannerProgress, 0.99999),
		}
	end
	return m
end
function S.artist(p: any, id: string, now: number): any
	local a = p.Music.Artists[id]
	if not a then
		a = {
			Tracks = {},
			History = { { Time = now, Fans = p.OwnedCelebs[id].Listeners } },
			BoostUntil = 0,
			LastShow = 0,
			BannerProgress = 0,
		}
		p.Music.Artists[id] = a
	end
	return a
end
function S.tier(stage:number,releases:number):number
 if stage>=10 then return 4 end
 return math.max(math.clamp(stage-1,0,3),if releases>=8 then 3 elseif releases>=3 then 2 elseif releases>=1 then 1 else 0)
end
function S.GetStudioMaxSlots(tier:number):number
 return math.clamp(math.floor(tier),1,4)
end
function S.capacity(p:any):number
 local released=0
 for _,d in p.OwnedCelebs do released+=d.TracksReleased end
 return S.GetStudioMaxSlots(S.tier(p.Upgrades.Stage,released)) + (if p.Passes and p.Passes.VIP then 1 else 0)
end
function S.freeSlot(p:any):number?
 local taken={}
 local count=0
 for _,d in p.OwnedCelebs do
  if d.State=="Studio" then
   count+=1
   if d.StudioSlot then taken[d.StudioSlot]=true end
  end
 end
 local cap=S.capacity(p)
 if count<cap then
  for i=1,cap do if not taken[i] then return i end end
 end
 return nil
end
-- Preserve valid seats across rejoin. Invalid or excess timers are paused, never discarded.
function S.restoreSeats(p:any,now:number)
 local used,ids={},{}
 local cap=S.capacity(p)
 for id,d in p.OwnedCelebs do
  if d.State=="Studio" and d.StudioFinishTime and d.TracksReleased<S.TracksPerArtist then
   table.insert(ids,id)
  else
   if d.State=="Studio" then d.State="Ads" end
   if d.StudioFinishTime then d.StudioRemainingSec=math.max(1,d.StudioFinishTime-now) end
   d.StudioSlot=nil
   d.StudioFinishTime=nil
  end
 end
 table.sort(ids)
 local pending={}
 for _,id in ids do
  local member=p.OwnedCelebs[id]
  local idx=member.StudioSlot
  if type(idx)=="number" and idx%1==0 and idx>=1 and idx<=cap and not used[idx] then used[idx]=true
  else member.StudioSlot=nil; table.insert(pending,id) end
 end
 for _,id in pending do
  local member=p.OwnedCelebs[id]
  for i=1,cap do
   if not used[i] then member.StudioSlot=i; used[i]=true; break end
  end
  if not member.StudioSlot then
   member.State="Ads"
   member.StudioRemainingSec=math.max(1,member.StudioFinishTime-now)
   member.StudioFinishTime=nil
  end
 end
end
function S.record(p: any, id: string, now: number): boolean
	local slot=S.freeSlot(p)
 local member=p.OwnedCelebs[id]
 if not slot or not member or member.State=="Studio" or (p.Career and p.Career.Campaigns[id]) then return false end
 local a=S.artist(p,id,now)
 local i=member.TracksReleased+1
	if i > S.TracksPerArtist or (a.Tracks[i] and a.Tracks[i].Status ~= "Recording") then
		return false
	end
	member.StudioSlot=slot
	a.Tracks[i] = track(id, i, "Recording", nil, now)
	a.Tracks[i].StartedAt = now
	return true
end
function S.finish(p: any, id: string, now: number): boolean
	local d = p.OwnedCelebs[id]
	local t = S.artist(p, id, now).Tracks[d.TracksReleased + 1]
	if not t or t.Status ~= "Recording" or not d.StudioFinishTime or d.StudioFinishTime > now then
		return false
	end
	t.Status = "Ready"
	t.ReadySlot = d.StudioSlot
	t.ReadyAt = d.StudioFinishTime
	d.StudioSlot = nil
	d.State = if p.ActiveStageCeleb then "Ads" else "OnStage"
	if not p.ActiveStageCeleb then p.ActiveStageCeleb=id end
	d.StudioFinishTime = nil
	d.StudioRemainingSec = nil
	return true
end

local firstSeen: {[any]: number} = setmetatable({}, { __mode = "k" }) :: any

function S.getSlotView(p: any, slot: number, now: number): any
	local capacity = S.capacity(p)
	if slot < 1 or slot > capacity or slot % 1 ~= 0 then return nil end
	local artists = obj(obj(p.Music).Artists)
	local tracks: {[string]: any} = {}
	local recordingId: string? = nil
	local readyIds: {string} = {}
	for id, member in p.OwnedCelebs do
		local t = obj(obj(artists[id]).Tracks)[(member.TracksReleased or 0) + 1]
		tracks[id] = t
		if member.State == "Studio" and member.StudioSlot == slot then
			recordingId = id
		end
		if t and t.Status == "Ready" then
			table.insert(readyIds, id)
		end
	end

	-- READY badges share boxes with recordings without reserving seats.
	table.sort(readyIds)
	local badges: {[number]: string} = {}
	local waiting: {string} = {}
	for _, id in readyIds do
		local preferred = tracks[id].ReadySlot
		if type(preferred) == "number" and preferred >= 1 and preferred <= capacity
			and preferred % 1 == 0 and not badges[preferred] then
			badges[preferred] = id
		else
			table.insert(waiting, id)
		end
	end
	local index = 1
	for box = 1, capacity do
		if index > #waiting then break end
		if not badges[box] then
			badges[box] = waiting[index]
			index += 1
		end
	end

	local readyId = badges[slot]
	local id = recordingId or readyId
	if not id then return nil end
	local member = p.OwnedCelebs[id]
	local timer = tracks[id] or member
	local observed = firstSeen[timer] or now
	firstSeen[timer] = observed
	local readyAt = if recordingId then member.StudioFinishTime
		or (now + math.max(0, member.StudioRemainingSec or 0))
		else timer.ReadyAt or observed
	return {
		ArtistId = id,
		ReadyArtistId = readyId,
		StartedAt = timer.StartedAt or math.min(observed, readyAt),
		ReadyAt = readyAt,
		State = if recordingId then "Recording" else "Ready",
	}
end
-- A mature audience adds at most 12%. The first 500 listeners earn half.
function S.interest(fans:number):number
 return 1+.12*fans/(500+fans)
end
function S.attendance(cap:number,fans:number,stage:number?,released:number?,activeRelease:boolean?,ad:boolean?,wave:boolean?):(number,number)
 local progress=(math.clamp(stage or 1,1,15)-1)/14
 local audience=math.max(0,fans)
 local walkIns=1+89*progress^2
 local listeners=360*math.sqrt(math.min(1,audience/200000))
 -- Local listeners fill the first purchased rows before the first release.
 listeners+=math.min(10,audience*.5)*(1-progress^2)
 local tracks=18*math.max(0,released or 0)+(if activeRelease then 162 else 0)
 local demand=math.max(1,math.floor((walkIns+listeners+tracks)*(if ad then 1.20 else 1)*(if wave then 1.35 else 1)))
 return math.min(cap,demand),demand
end
function S.price(tier:number,t:any):number
 return (250+75*(math.clamp(tier,1,5)-1))*(t.Promo+1)
end
-- Each request targets an exact track or the expected next upgrade level.
function S.action(p: any, defs: any, op: string, id: string, index: number, now: number, fanMult: number?, quote: any?, onReserve: (() -> ())?, automatic: boolean?): boolean
	local levels = p.Music.Levels
 if op=="DropAll" then
        local changed=false
        for key,d in p.OwnedCelebs do
            if S.action(p,defs,"Drop",key,d.TracksReleased+1,now,fanMult,nil,nil,automatic) then
                changed=true
            end
        end
        return changed
    end
    if op == "Upgrade" then
		if
			not table.find(S.Order, id)
			or type(levels[id]) ~= "number"
			or index ~= levels[id] + 1
		then
			return false
		end
		local cost = S.Prices[index]
		if not cost or not canSpendMusic(p, cost, onReserve) or p.OwnedCelebs.twelve_twelve == nil then
			return false
		end
		p.Cash -= cost
		levels[id] = index
		return true
	end
	local def, d = defs[id], p.OwnedCelebs[id]
	if not def or not d then
		return false
	end
	local t = S.artist(p, id, now).Tracks[index]
	if not t then
		return false
	end
	if op == "Drop" and t.Status == "Ready" and index == d.TracksReleased + 1 then
		t.Status = "Live"
		t.Released = now
		t.ManualPremiere = automatic ~= true
		d.TracksReleased = index
		d.Listeners += def.BaseConcertListeners * (fanMult or 1)
		return true
	elseif op == "Promote" and t.Status == "Live" and t.Promo < 3 then
		local view = quote and quote.Artists[id] and quote.Artists[id].Tracks[index]
		if not view or not view.Cost then return false end
		local cost = S.price(def.Tier,t)
		if not canSpendMusic(p, cost, onReserve) then
			return false
		end
		p.Cash -= cost
		t.Promo += 1
		if p.Career then
			p.Career.PromoSeen = true
		end
		d.Listeners += math.floor(def.BaseConcertListeners * (1 + levels.Marketing * 0.1)) * (fanMult or 1)
		return true
	end
	return false
end

-- 12s premiere window. Settle only the fraction inside this interval,
-- even when an offline payment straddles the release.
local function premiere(released:number, now:number, span:number):number
 if released<=0 then return 0 end
 if span<=0 then return if now>=released and now<released+12 then 1 else 0 end
 return math.clamp((released+12-now+span)/span,0,1)
end
function S.activeRelease(p:any,id:string,now:number):boolean
 local member=p.OwnedCelebs[id]
 if not member or (member.TracksReleased or 0)<1 then return false end
 local tracks=S.artist(p,id,now).Tracks
 for i=1,member.TracksReleased do
  local song=tracks[i]
  if song then
   local released=tonumber(song.ReleasedAt or song.Released) or 0
   if premiere(released,now,0)>0 then return true end
  end
 end
 return false
end
function S.rate(base:number, stageScale:number, bonus:number, levels:any, promo:number, fresh:number, show:number, stage:number):(number,number,number)
 local launch=({0,0,0,.1,.4,.6,.7,.8,2,2.1,2.7,3.2,4.6,6.4,4.9})[math.clamp(stage,1,15)]
 local roi=(1+0.25*levels.Recommendations)*(1+0.15*levels.Monetization)
 local publicInterest=1+math.clamp(bonus,0,5)*.045+show*.08
 local rate=base*stageScale*(1+promo*.35)*roi*publicInterest*(1+fresh*launch)
 local royalty=.05*(1+.15*levels.Monetization)
 return rate/royalty,royalty,math.min(100,math.round(20+promo*15+fresh*25+show*10))
end
-- span=0 quotes the live rate. Settlement is proportional across songs at the offline cap.
function S.evaluate(
	p: any,
	cfg: any,
	bonus: number,
	mult: number,
	now: number,
	span: number,
	eff: number,
	cap: number,
 stageIncome: number?,
 fanMult: number?
): any
	local result: any = {
		Fans = 0,
		Plays = 0,
		PlaysPerHour = 0,
		RoyaltyMultiplier = 1 + 0.15 * p.Music.Levels.Monetization,
		Count = 0,
		Rate = 0,
		Growth = 0,
		Artists = {},
		Levels = p.Music.Levels,
		Upgrades = {},
	}
	local entries: any = {}
	local levels = p.Music.Levels
	for _, k in S.Order do
		local level = levels[k]
		local step = (S.Steps :: any)[k]
		table.insert(result.Upgrades, {
			Key = k,
			Level = level,
			Cost = S.Prices[level + 1],
			Current = step * level,
			Next = step * math.min(5, level + 1),
		})
	end
	for id, d in p.OwnedCelebs do
		local def = cfg.ById[id]
		local a = S.artist(p, id, now)
		local history = a.History
		if span > 0 and d.TracksReleased > 0 and d.Listeners < 5000000 and levels.Marketing > 0 then
			local progress = (a.BannerProgress or 0)
				+ math.min(span, 600)
					* 0.05 * (fanMult or 1)
					* (1 + 0.25 * levels.Marketing)
					* math.min(d.TracksReleased,S.TracksPerArtist)
			local grant = math.floor(progress)
			d.Listeners = math.min(5000000, d.Listeners + grant)
			a.BannerProgress = progress - grant
		end
		if now - history[#history].Time >= 60 then
			table.insert(history, { Time = now, Fans = d.Listeners })
			if #history > 11 then
				table.remove(history, 1)
			end
		end
		local row: any = {
			Rate = 0,
			Plays = 0,
			Tracks = {},
			Best = a.Best,
            History = history,
			Short = 0,
			Long = 0,
			Count = d.TracksReleased,
		}
		for _, h in history do
			if h.Time <= now - 60 or h == history[1] then
				row.Short = d.Listeners - h.Fans
			end
			if h.Time <= now - 600 or h == history[1] then
				row.Long = d.Listeners - h.Fans
			end
		end
		result.Artists[id] = row
		result.Growth += row.Short
		result.Fans += d.Listeners
		result.Count += d.TracksReleased
		for i, t in a.Tracks do
			local view = table.clone(t)
			view.Rate = 0
			if t.Status == "Live" then
				local duration = math.min(span, math.max(0, now - t.Released))
				local show = if duration == 0
					then (if a.BoostUntil > now then 1 else 0)
					else math.clamp((a.BoostUntil - now + duration) / duration, 0, 1)
				local fraction = premiere(t.Released,now,duration)
				local plays, royalty, pop = S.rate(def.BasePassivePerSec,stageIncome or 1,bonus,levels,t.Promo,
					fraction,show,p.Upgrades.Stage)
				if t.ManualPremiere == true and fraction > 0 then
					local peak = if fraction == 1 then plays else S.rate(
						def.BasePassivePerSec,stageIncome or 1,bonus,levels,t.Promo,1,show,p.Upgrades.Stage)
					plays += peak * 0.1 * fraction
				end
    plays*=S.interest(d.Listeners)
    if p.Passes and p.Passes.Turbo then plays*=1.3 end
    if p.Boosts then
     local expiry=math.max(p.Boosts.Streams or 0,p.Boosts.All or 0)
     local extra=if duration>0 then math.clamp((expiry-now+duration)/duration,0,1) else (if expiry>now then 1 else 0)
     plays*=1+extra
    end
				local career = p.Career
				if career and career.Radio and career.Radio.Id == id and career.Radio.Slot == i then
					local fraction = if duration > 0
						then math.clamp(
							(
								math.min(now, career.Radio.Ends)
								- math.max(now - duration, career.Radio.Ends - 120)
							) / duration,
							0,
							1
						)
						else (if now < career.Radio.Ends then 1 else 0)
					plays *= 1 + 0.5 * fraction
				end
				if d.State == "Ads" then
					plays *= cfg.RoleBonuses[def.Role].AdsPassiveMult
				end
				result.PlaysPerHour += plays * 3600
				view.Rate = plays * royalty * mult
				view.Popularity = pop
				view.Cost = if t.Promo < 3 then S.price(def.Tier, t) else nil
                view.Delta = view.Rate*.35/(1+t.Promo*.35)
                view.Payback = if view.Cost and view.Delta>0 then math.ceil(view.Cost/view.Delta) else nil
				row.Rate += view.Rate
				row.Plays += math.floor(t.Plays)
				if duration > 0 then
					table.insert(
						entries,
						{ Song = t, Plays = plays * duration, Money = view.Rate * duration * eff }
					)
				end
			end
			table.insert(row.Tracks, view)
		end
		result.Plays += row.Plays
		result.Rate += row.Rate
	end
	local gross = 0
	for _, v in entries do
		gross += v.Money
	end
	local paid = math.min(cap, gross)
	for _, v in entries do
		v.Song.Plays += v.Plays
		if gross > 0 then
			v.Song.Earned += v.Money * paid / gross
		end
	end
	result.Paid = paid
	return result
end
-- Conversion depends on turnout, never the number of empty seats.
function S.show(attendance:number,_capacity:number,quality:number,fans:number,base:number,listenerMult:number):(number,number)
 local conversion=(.35+.65*quality)*(1+.05*attendance/(attendance+40))
 return 1,math.floor(base*listenerMult*conversion/(1+fans/(base*30)))
end
return S
