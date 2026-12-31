--!strict
-- All effects route through the same authoritative actions as manual play.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage.Shared
local Celebs=require(Shared.Config.CelebConfig)
local Streaming=require(script.Parent.Streaming)
local Data=require(script.Parent.DataService)
local Economy=require(script.Parent.EconomyService)
local Concert=require(script.Parent.ConcertService)
local Artist=require(script.Parent.CelebService)
local Plot=require(script.Parent.PlotService)
local A={}
local running=false
local readySince:{[any]:{slot:number,since:number}}=setmetatable({}, {__mode="k"})
function A.Tick(player:Player)
 local session=Data.GetSession(player)
 if not session then return end
 local venue=Plot.GetPlot(player)
 if not venue or venue.Owner~=player then return end
 local p=session.Profile
 local auto=p.Automation
 local passes=p.Passes
 if not auto or not passes then return end
 if passes.AutoShow==true and auto.AutoShow==true and (p.OnboardingStep or 0)>=3 then
  local member=p.ActiveStageCeleb and p.OwnedCelebs[p.ActiveStageCeleb]
  if member and member.State=="OnStage" and not Concert.IsPlayerInConcert(player)
      and (p.Music.Cooldown or 0)<=os.time() then
   local program=if auto.Program=="Hype" then "Hype" elseif auto.Program=="XP" then "XP" else "Cash"
   Concert.StartConcert(player,program)
  end
 end
 if passes.AutoStudio~=true or auto.AutoStudio~=true or (p.OnboardingStep or 0)<4 then return end
 -- Completing a track frees its studio slot in the ordinary studio loop.
 -- Publish any finished backlog through the same exact-index, one-shot drop action.
 for _,id in Celebs.Order do
  local d=p.OwnedCelebs[id]
  if d and type(d.TracksReleased)=="number" and d.TracksReleased<Celebs.MaxTracksPerCeleb then
   local slot=d.TracksReleased+1
   local t=Streaming.artist(p,id,os.time()).Tracks[slot]
   local waiting=readySince[d]
   if not t or t.Status~="Ready" then
    readySince[d]=nil
   elseif not waiting or waiting.slot~=slot then
    readySince[d]={slot=slot,since=os.clock()}
   elseif os.clock()-waiting.since>=3 then
    Economy.MusicAction(player,"Drop",id,slot,true)
    if d.TracksReleased>=slot then readySince[d]=nil end
   end
  end
 end
 -- Free artists means non-stage, no recording and no scheduled ad campaign.
 -- A paused recording is resumed with its saved remaining duration.
 for _,id in Celebs.Order do
  if not Streaming.freeSlot(p) then break end
  local d=p.OwnedCelebs[id]
  if d and d.State=="Ads" and p.ActiveStageCeleb~=id
   and type(d.TracksReleased)=="number" and d.TracksReleased<Celebs.MaxTracksPerCeleb
   and not (p.Career and p.Career.Campaigns and p.Career.Campaigns[id]) then
   Artist.SetCelebState(player,id,"Studio")
  end
 end
end
function A.Init()
 if running then return end
 running=true
 task.spawn(function()
  while running do
   task.wait(1)
   for _,player in Players:GetPlayers() do
    local ok,err=pcall(A.Tick,player)
    if not ok then warn("[Automation] ",err) end
   end
  end
 end)
end
return A
