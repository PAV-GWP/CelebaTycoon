--!strict
local Timing = {
	Duration = 25,
	Countdown = 3,
	FlightDuration = 1.4,
	LatencyAllowance = 0.12,
	Cooldown = 0.19,
	InputWindow = 0.35,
}
local CelebConfig = require(game:GetService("ReplicatedStorage").Shared.Config.CelebConfig)
export type Section = "Groove" | "Response" | "Solo" | "Encore"
export type Cue = {CueId:number,Time:number,Lane:number,Kind:"Normal"|"Gold"|"Accent",Section:Section}
function Timing.section(stage:number):Section
	return if stage>=12 then "Encore" elseif stage>=7 then "Solo" elseif stage>=3 then "Response" else "Groove"
end
function Timing.cap(micLevel:number): number
	return if micLevel<=5 then ({1.6,1.9,2.25,2.6,3})[math.clamp(math.floor(micLevel),1,5)] else 3+math.clamp(math.floor(micLevel)-5,0,10)*.06
end
function Timing.chart(artistId:string,seed:number,stage:number,playWindow:number,lead:number?):{Cue}
	local def=CelebConfig.ById[artistId]
	local lanes=if stage<3 then 3 else 4
	-- Local pulse estimates only. Accents are gameplay gaps measured in beats.
	local period=60/(def.BPM or 100)
	local origin=def.BeatOffset-(lead or Timing.Countdown)
	local beat=math.ceil((2.35-origin)/period)
	local lastBeat=math.floor((playWindow-.5-origin)/period)
	local state = seed % 2147483646 + 1
	local function roll(n:number)
		state = state * 48271 % 2147483647
		return state % n
	end
	local notes:{Cue} = {}
	local last=0
	while beat<=lastBeat do
		local t=origin+beat*period
		local i = #notes + 1
		local lane = if last == 0 then 1 + roll(lanes) else 1 + (last + roll(lanes-1)) % lanes
		local section:Section=if stage>=12 and t>=playWindow-6 then "Encore"
			elseif stage>=7 and t>=10 and t<17 then "Solo"
			elseif stage>=3 and ((t>=6 and t<9.5) or (stage<7 and t>=16 and t<19.5)) then "Response"
			else "Groove"
		local gold=section=="Response" or (section=="Encore" and i%2==0) or (section=="Groove" and i%5==0)
		local kind:"Normal"|"Gold"|"Accent"=if gold then "Gold"
			elseif section=="Solo" or section=="Encore" or (lanes==4 and i%4==0) then "Accent" else "Normal"
		table.insert(notes,{CueId=i,Time=t,Lane=lane,Kind=kind,Section=section})
		last=lane
		local gap=def.Accents[(i-1)%#def.Accents+1]
		if section=="Solo" or section=="Encore" then gap=1
		elseif lanes==3 then gap=math.max(gap,math.ceil(1/period)) end
		beat+=math.max(1,gap,math.ceil(.26/period))
	end
	return notes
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
