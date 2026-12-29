--!strict
-- Pure server domain. Both live sessions and the Lune pacing model call these functions.
local S = {}
S.Order = { "Recommendations", "Monetization", "Marketing" }
S.Steps = { Recommendations = 25, Marketing = 25, Monetization = 15 }
S.Prices = { 120, 550, 3000, 15000, 60000 }
local names = { "Orbit", "Pulse", "Echo", "Prism", "Mirage" }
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
		Title = names[i] .. " / " .. string.upper(string.sub(id, 1, 3)),
		Status = status,
		Released = if status == "Live" then math.floor(num(t.Released, now)) else 0,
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
		local list: any = {}
		-- Legacy releases have no known date. Zero marks a mature back catalogue.
		for i = 1, d.TracksReleased do
			list[i] = track(id, i, "Live", songs[i], now)
		end
		local i = d.TracksReleased + 1
		if i <= #names then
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
function S.record(p: any, id: string, now: number): boolean
	local a = S.artist(p, id, now)
	local i = p.OwnedCelebs[id].TracksReleased + 1
	if i > #names or (a.Tracks[i] and a.Tracks[i].Status ~= "Recording") then
		return false
	end
	a.Tracks[i] = track(id, i, "Recording", nil, now)
	return true
end
function S.finish(p: any, id: string, now: number): boolean
	local d = p.OwnedCelebs[id]
	local t = S.artist(p, id, now).Tracks[d.TracksReleased + 1]
	if not t or t.Status ~= "Recording" or not d.StudioFinishTime or d.StudioFinishTime > now then
		return false
	end
	t.Status = "Ready"
	d.State = "Ads"
	d.StudioFinishTime = nil
	d.StudioRemainingSec = nil
	return true
end
local function price(def: any, t: any): number
	return 30 * def.BasePassivePerSec * (t.Promo + 1)
end
-- Each request targets an exact track or the expected next upgrade level.
function S.action(p: any, defs: any, op: string, id: string, index: number, now: number): boolean
	local levels = p.Music.Levels
	if op == "Upgrade" then
		if
			not table.find(S.Order, id)
			or type(levels[id]) ~= "number"
			or index ~= levels[id] + 1
		then
			return false
		end
		local cost = S.Prices[index]
		if not cost or cost <= 0 or p.Cash < cost then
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
		d.TracksReleased = index
		d.Listeners += def.BaseConcertListeners
		return true
	elseif op == "Promote" and t.Status == "Live" and t.Promo < 3 then
		local cost = price(def, t)
		if cost <= 0 or p.Cash < cost then
			return false
		end
		p.Cash -= cost
		t.Promo += 1
		d.Listeners += math.floor(def.BaseConcertListeners * (1 + levels.Marketing * 0.1))
		return true
	end
	return false
end

-- Mean of the linear ten-minute launch boost over the settlement interval.
local function freshness(released: number, now: number, span: number): number
	if released == 0 then
		return 0
	end
	local left = math.clamp(600 - now + released, 0, 600)
	if span == 0 then
		return left / 600
	end
	local initial = math.min(600, left + span)
	if now - released >= 600 then
		initial = math.max(0, 600 - now + released + span)
	end
	return (initial ^ 2 - left ^ 2) / (1200 * span)
end
function S.rate(
	base: number,
	index: number,
	bonus: number,
	fans: number,
	levels: any,
	promo: number,
	fresh: number,
	show: number
): (number, number, number)
	local audience = math.min(0.5, 0.08 * math.log(1 + fans / 50))
	local interest = audience
		+ promo * 0.1 * (1 + levels.Marketing * 0.1)
		+ fresh * (0.5 + 0.08 * levels.Distribution)
		+ 0.2 * show
	local plays = base
		* 13
		/ math.sqrt(index)
		* (1 + bonus + interest)
		* (1 + 0.25 * levels.Recommendations)
	return plays,
		0.05 * (1 + 0.15 * levels.Monetization),
		math.min(100, math.round(20 + 60 * interest))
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
	cap: number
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
					* 0.05
					* (1 + 0.25 * levels.Marketing)
					* math.min(d.TracksReleased, 5)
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
				local plays, royalty, pop = S.rate(
					def.BasePassivePerSec,
					i,
					bonus,
					d.Listeners,
					levels,
					t.Promo,
					freshness(t.Released, now, duration),
					show
				)
				plays *= 1 + 0.15 * d.TracksReleased
				if d.State == "Ads" then
					plays *= cfg.RoleBonuses[def.Role].AdsPassiveMult
				end
				result.PlaysPerHour += plays * 3600
				view.Rate = plays * royalty * mult
				view.Popularity = pop
				view.Cost = if t.Promo < 3 then price(def, t) else nil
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
-- Lock attendance at booking. Repeating the same bill in under 90 s reduces demand.
function S.book(
	level: number,
	fans: number,
	base: number,
	last: number,
	now: number,
	tutorial: boolean
): (number, number)
	local capacity = ({ 40, 100, 240, 500, 1000 })[level]
	local fatigue = if last == 0 then 1 else math.clamp((now - last) / 90, 0.65, 1)
	local demand = math.floor((base * 1.25 + fans * 0.65) * fatigue)
	return if tutorial then capacity else math.min(demand, capacity), capacity
end
function S.show(
	attendance: number,
	capacity: number,
	quality: number,
	fans: number,
	base: number,
	listenerMult: number
): (number, number)
	local ratio = attendance / capacity
	local conversion = (0.35 + 0.65 * quality) * math.sqrt(ratio)
	local gain = math.floor(base * listenerMult * conversion / (1 + fans / (base * 30)))
	return 0.55 + 0.45 * ratio, gain
end
return S
