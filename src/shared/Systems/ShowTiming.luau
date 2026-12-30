--!strict
local Timing = { Duration = 25, Cooldown = 0.19, InputWindow = 0.35 }
export type Cue = {Time:number, Lane:number, Kind:"Normal"|"Gold"|"Long"}
function Timing.cap(micLevel:number): number
	return if micLevel<=5 then ({1.6,1.9,2.25,2.6,3})[math.clamp(math.floor(micLevel),1,5)] else 3+math.clamp(math.floor(micLevel)-5,0,10)*.06
end
function Timing.chart(seed:number, lanes:number): {Cue}
	assert(lanes==3 or lanes==4)
	local state = seed % 2147483646 + 1
	local function roll(n:number)
		state = state * 48271 % 2147483647
		return state % n
	end
	local notes:{Cue} = {}
	local t, last = 2.35, 0
	while t <= 24.5 do
		local i = #notes + 1
		local lane = if last == 0 then 1 + roll(lanes) else 1 + (last + roll(lanes-1)) % lanes
		local kind:"Normal"|"Gold"|"Long" = if i%5==0 then "Gold" elseif lanes==4 and i%4==0 then "Long" else "Normal"
		table.insert(notes,{Time=t,Lane=lane,Kind=kind})
		last=lane
		local gap = if t<8 then 1.35 elseif t<17 then 1.02 else 0.83
		t += gap * (if lanes==3 then 1.14 else 0.82) + (roll(3)-1)*0.05
	end
	return notes
end
-- Upper bound for an unknown future chart, using the shortest permitted gaps.
function Timing.maxNotes(lanes:number):number
 local t,n=2.35,0
 while t<=24.5 do
  n+=1
  t+=(if t<8 then 1.35 elseif t<17 then 1.02 else .83)*(if lanes==3 then 1.14 else .82)-.05
 end
 return n+2
end
function Timing.nearest(t:number, chart:{Cue}, lane:number?): (number,number)
	local best, distance = 0, math.huge
	for i,cue in chart do
		local d=math.abs(t-cue.Time)
		if (not lane or lane==cue.Lane) and d<distance then
			best, distance=i,d
		end
	end
	return best,distance
end
function Timing.width(lights:number):number
	return .16+.02*math.clamp(lights,0,5)+.003*math.clamp(lights-5,0,10)
end
function Timing.judge(delta:number,lights:number,lanes:number):string
	local help=if lanes==3 then .035 else 0
	if math.abs(delta)<=Timing.width(lights)*.5+help then return "Perfect" end
	return if math.abs(delta)<=.215+help then "Good" else "Miss"
end
return Timing
