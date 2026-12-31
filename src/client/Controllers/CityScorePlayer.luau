--!nonstrict
-- Local six-part arrangement for unpublished originals. Never requests a catalog song.
local bank=require(script.Parent.CityScoreBank)
local heartbeat=game:GetService("RunService").Heartbeat
local ts=game:GetService("TweenService")
local ss=game:GetService("SoundService")
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local val={}
for i=1,64 do val[alphabet:byte(i)]=i-1 end
local function two(s,i) return val[s:byte(i)]*64+val[s:byte(i+1)] end
local decoded={}
local function decode(key)
 if decoded[key] then return decoded[key] end
 local def=bank[key]
 local s,t,events=def.notes,0,{}
 local sec=60/def.bpm/480
 for i=1,#s,8 do
  t+=two(s,i)*sec
  table.insert(events,{t,val[s:byte(i+2)]+1,two(s,i+3),two(s,i+5)*sec,val[s:byte(i+7)]/63})
 end
 decoded[key]=events
 return events
end
local Player={Decode=decode}
function Player.Play(key,start,level,fade,looped)
 local def=bank[key]
 if not def then return end
 local events=decode(key)
 local bus=Instance.new("SoundGroup")
 bus.Name="Score_"..key;bus.Volume=0;bus.Parent=ss:FindFirstChild("MusicGroup") or ss
 local pools,heads,ends={},{},{}
 for c,count in {3,2,2,4,6,2} do
  pools[c]={};heads[c]=0
  for i=1,count do
   local s=Instance.new("Sound")
   s.SoundId="rbxasset://sounds/"..(if c==1 then "action_jump_land.mp3" elseif c==2 or c==6 then "action_falling.ogg" else "volume_slider.ogg")
   s.SoundGroup=bus;s.Parent=bus
   pools[c][i]=s
  end
 end
 local live=true
 local handle={}
 local function volume(n,d)
  ts:Create(bus,TweenInfo.new(d),{Volume=n}):Play()
 end
 local conn
 function handle:Stop(d)
  if not live then return end
  live=false;conn:Disconnect();volume(0,d);task.delay(d+.04,function() bus:Destroy() end)
 end
 function handle:Volume(n,d) if live then volume(n,d) end end
 local gain={.78,.24,.89,.41,.235,.18}
 local cursor,last=1,-1
 start=start or workspace:GetServerTimeNow()
 conn=heartbeat:Connect(function()
  local t=workspace:GetServerTimeNow()-start
  if t<0 then return end
  if not looped and t>=def.duration then handle:Stop(.1);return end
  t%=def.duration
  if t<last then cursor=1 end
  last=t
  for s,deadline in ends do if os.clock()>=deadline then s:Stop();ends[s]=nil end end
  while events[cursor] and events[cursor][1]<=t do
   local e=events[cursor];cursor+=1
   if t-e[1]>.12 then continue end
   local c,n,d=e[2],e[3],e[4]
   heads[c]=heads[c]%#pools[c]+1
   local s=pools[c][heads[c]]
   s:Stop()
   s.TimePosition=if c==2 or c==6 then 1.8 else 0
   s.Volume=e[5]*gain[c]
   s.PlaybackSpeed=if c==1 then (if n==36 then .59 else 1.84) elseif c==2 then 3.5 elseif c==6 then 1.2 else math.clamp(2^((n-67+(if c==3 then 12 else 0))/12),.15,6)
   ends[s]=os.clock()+(if c==2 then .068 elseif c==1 then .21 else math.max(.085,d))
   s:Play()
  end
 end)
 volume(level,fade)
 return handle
end
return Player