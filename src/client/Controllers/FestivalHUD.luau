--!strict
-- VenueActions and the main HUD use CoreUISafeInsets. All offsets are relative to that safe area.
local Players=game:GetService("Players")
local Social=game:GetService("SocialService")
local Tween=game:GetService("TweenService")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Config=require(game:GetService("ReplicatedStorage").Shared.Config.UpgradeConfig)
local P=require(script.Parent.PrismUI)
local player=Players.LocalPlayer
local S,O,C=UDim2.fromScale,UDim2.fromOffset,Color3.fromHex
local api={}
local function caption(parent:GuiObject,txt:string,pos:UDim2,size:UDim2,limit:number):TextLabel
 local l=Instance.new("TextLabel")
 l.BackgroundTransparency=1;l.Size=size;l.Position=pos
 l.Text=txt;l.Font=Enum.Font.GothamBold;l.TextScaled=true;l.TextColor3=C("F3FAFF")
 local cap=Instance.new("UITextSizeConstraint");cap.MaxTextSize=limit;cap.Parent=l
 l.Parent=parent
 return l
end
local function key(parent:Instance,name:string,id:string,fn:()->()):TextButton
 local b=Instance.new("TextButton")
 b.Name=name;b.Text="";b.AutoButtonColor=false;b.BackgroundColor3=C("182032");b.BackgroundTransparency=.04
 b.BorderSizePixel=0;P.round(b,.24)
 local rim=Instance.new("UIStroke")
 rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 rim.Color=P.tone(id);rim.Thickness=1.5;rim.Transparency=.32;rim.Parent=b
 P.spring(b,name=="Tablet" or name=="TabletPeek")
 b.Activated:Connect(fn);b.Parent=parent
 return b
end
local function badge(b:GuiObject,txt:string):TextLabel
 local a=caption(b,txt,S(.94,.07),O(if txt=="!" then 18 else 30,18),12)
 a.Name="Alert";a.AnchorPoint=Vector2.new(.5,.5);a.BackgroundTransparency=0;a.BackgroundColor3=C("FA3D65");a.ZIndex=7
 P.round(a,.5)
 if txt=="!" and not Gui.ReducedMotionEnabled then
  local s=Instance.new("UIScale");s.Parent=a
  Tween:Create(s,TweenInfo.new(.63,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Scale=1.15}):Play()
 end
 return a
end
local function alert(s:any):boolean
 for _,artist in (s.Music and s.Music.Artists or {}) do
  for _,track in (artist.Tracks or {}) do if track.Status=="Ready" then return true end end
 end
 for i=2,(s.ManagerLevel or 1) do if not (s.ClaimedLevels or {})[tostring(i)] then return true end end
 for id,known in (s.UnlockedFans or {}) do if known and not (s.ClaimedCodexRewards or {})[id] then return true end end
 if s.Upgrades and next(s.OwnedCelebs or {}) then
  local item=Config.StageStatus(s.Upgrades).NextItem
  if item then return s.Cash>=(Config.ById[item.Branch].Prices[item.Level] or math.huge) end
 end
 return false
end
function api.mount(layer:ScreenGui,hud:ScreenGui,ctx:any)
 local pg=player:WaitForChild("PlayerGui")
 local action=Instance.new("BindableEvent")
 action.Name="FestivalAction";action.Parent=pg
 local busy=false
 local function invite()
  if busy then return end
  busy=true
  ctx.toast("За каждого друга на сервере +10% к доходу. Максимум +50%.")
  local ok,allowed=pcall(function() return Social:CanSendGameInviteAsync(player) end)
  if not ok or not allowed or not pcall(function() Social:PromptGameInvite(player) end) then
   ctx.toast("Приглашения недоступны в этом сеансе")
  end
  busy=false
 end
 local function run(op:string)
  if pg:GetAttribute("FestivalModal") or not ctx.get() then return end
  if op=="Drone" then ctx.fly();return end
  if ctx.live() then return end
  if op=="Tablet" then
   ctx.toggle()
  elseif op=="Invite" then invite()
  elseif op=="Base" then ctx.remote:FireServer("Base")
  elseif op=="Build" then ctx.tablet.SetOpen(false);ctx.build()
  elseif op=="FinishTrack" or op=="AutoUpgrade" or op=="OfflineDouble" then
   local m=script.Parent:FindFirstChild("FestivalPanels")
   if m and m:IsA("ModuleScript") then
    ctx.tablet.SetOpen(false)
    local panels=require(m)
    if panels.Quick then panels.Quick(op) end
   end
  elseif op=="Shop" or op=="Daily" then
   local m=script.Parent:FindFirstChild("FestivalPanels")
   if m and m:IsA("ModuleScript") then
    ctx.tablet.SetOpen(false)
    local panels=require(m)
    panels.Open(op,ctx.get())
   else ctx.toast(if op=="Shop" then "Магазин готовится к открытию" else "Календарь готовится к открытию") end
  end
 end
 action.Event:Connect(run)
 local panelsModule=script.Parent:FindFirstChild("FestivalPanels")
 if panelsModule and panelsModule:IsA("ModuleScript") then
  task.defer(function()
   local panels=require(panelsModule)
   if panels.Init then panels.Init(ctx.get) end
  end)
 end
 local dock=Instance.new("Frame");dock.BackgroundTransparency=1;dock.Name="VenueDock";dock.Visible=false;dock.Parent=layer
 local bar=Instance.new("Frame");bar.BackgroundTransparency=1;bar.Name="FestivalShortcuts";bar.Visible=false;bar.Parent=layer
 local rail:{TextButton}={}
 local names={"Tablet","Shop","Build","Drone"}
 for i,id in {"Tablet","Shop","Hammer","Drone"} do
  local op=names[i]
  local b=key(dock,op,id,function() run(op) end)
  P.icon(b,id,S(.09,.025),S(.82,.635),nil)
  caption(b,({"Планшет","Магазин","Стройка","Дрон"})[i],S(.045,.677),S(.91,.238),14)
  table.insert(rail,b)
 end
 local tabAlert=badge(rail[1],"!")
 local peek=key(layer,"TabletPeek","Tablet",function() run("Tablet") end)
 peek.Visible=false
 peek.AnchorPoint=Vector2.new(1,1)
 local rim=peek:FindFirstChildOfClass("UIStroke")
 if rim then rim.Color=C("3B4A68");rim.Thickness=2;rim.Transparency=0 end
 local lip=Instance.new("Frame");lip.Name="Grip";lip.AnchorPoint=Vector2.new(.5,0)
 lip.BorderSizePixel=0;lip.BackgroundColor3=C("687D9F");lip.Size=O(42,3);lip.Position=UDim2.new(.5,0,0,5)
 P.round(lip,.5);lip.Parent=peek
 local label=caption(peek,"F · Планшет",S(.05,.17),S(.6,.52),16)
 local clock=caption(peek,os.date("%H:%M") :: string,S(.67,.17),S(.28,.52),14)
 clock.Name="Time";clock.TextColor3=C("BDD5F9")
 local peekAlert=badge(peek,"!")
 badge(rail[2],"NEW")
 local daily=key(bar,"Daily","Daily",function() run("Daily") end)
 local friends=key(bar,"Invite","Invite",function() run("Invite") end)
 local home=key(bar,"Base","Home",function() run("Base") end)
 local gift=P.icon(daily,"Daily",S(.015,.05),S(.3,.9),nil)
 local plus=P.icon(friends,"Invite",S(.015,.05),S(.3,.9),nil)
 local dailyLabel=caption(daily,"Ежедневные",S(.31,.1),S(.65,.8),13)
 local inviteLabel=caption(friends,"Пригласить",S(.31,.1),S(.65,.8),13)
 local available=badge(daily,"!")
 P.icon(home,"Home",S(.03,.04),S(.23,.92),nil)
 local homeLabel=caption(home,"На свою арену",S(.27,.1),S(.69,.8),14)
 home.AnchorPoint=Vector2.new(.5,0);home.Visible=false
 local stats=hud:WaitForChild("StatsBar")
 local bonus=key(stats,"FriendBonus","Invite",function() run("Invite") end)
 bonus.Size=UDim2.new(1,0,0,32);bonus.LayoutOrder=1
 P.icon(bonus,"Invite",S(.018,.04),S(.13,.92),nil)
 local copy=caption(bonus,"+10% за друга • Пригласить!",S(.15,0),S(.82,1),14)
 local function align()
  local w,h=layer.AbsoluteSize.X,layer.AbsoluteSize.Y
  local first=Gui:GetGuiInset()
  local top=math.clamp(64-first.Y,8,28)
  local thin=w<860
  local tiny=w<445
  local short=h<450
  local reserve=if short then 12 elseif Input.TouchEnabled then 226 else (if h>=730 then 278 else 185)
  local side=math.clamp(math.floor((h-reserve-top-67)/4),42,if thin or Input.TouchEnabled then 55 else 70)
  if short then side=math.min(side,42) end
  local gap=if short then 2 else 8
  local height=4*side+gap*3
  local start=if tiny and not short then 107 else top+48
  dock.Size=O(side,height)
  dock.Position=O(if short then 7 else 12,math.max(start,math.min(math.floor(h*.43-height/2),h-reserve-height)))
  for i,b in rail do b.Size=O(side,side);b.Position=O(0,(i-1)*(side+gap)) end
  peek.Size=O(if tiny then 135 elseif short then 153 else 187,if short then 59 else 66)
  peek.Position=UDim2.new(1,if Input.TouchEnabled then -120 else -22,1,13)
  tabAlert.Position=S(.94,.07)
  peekAlert.Position=S(.94,.07)
  bar.Size=S(1,1)
  local bw=if thin then 42 else 133
  local y=if tiny then 45 else top
  daily.Size=O(bw,40);daily.Position=O(12,y)
  friends.Size=O(bw,40);friends.Position=O(22+bw,y)
  dailyLabel.Visible=not thin;inviteLabel.Visible=not thin
  gift.Size=if thin then S(.97,.90) else S(.30,.90);plus.Size=gift.Size
  home.Size=O(if thin then 104 else 158,if short then 34 else 39)
  home.Position=UDim2.new(.5,0,0,if tiny then 49 elseif short then 48 else 60)
  homeLabel.Text=if thin then "База" else "На свою арену"
 end
 local maxWidth=Instance.new("UISizeConstraint");maxWidth.MaxSize=Vector2.new(187,70);maxWidth.Parent=peek
 layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(align)
 Input:GetPropertyChangedSignal("TouchEnabled"):Connect(align)
 align()
 local lastBonus=-1
 local resting=rail[4].Position
 local lastShort=false
 local function sync(s:any)
  local ready=ctx.hasTablet(s) and alert(s)
  peekAlert.Visible=ready
  tabAlert.Visible=ready or (ctx.hasTablet(s) and (s.OnboardingStep or 0)<4)
  label.Text=if s.Settings and s.Settings.Language=="EN" then "F · Tablet" else "F · Планшет"
  local percent=math.clamp(tonumber(player:GetAttribute("FriendBonusPercent")) or s.FriendBonusPercent or 0,0,50)
  if percent~=lastBonus then
   copy.Text=if percent==0 then "+10% за друга • Пригласить!" else "+"..percent.."% • Друзья на сервере!"
   bonus.BackgroundColor3=C(if percent==0 then "182032" else "008C65")
   lastBonus=percent
  end
  local rewards=s.DailyRewards
  available.Visible=rewards~=nil and (rewards.LastClaimDay or 0)<math.floor(workspace:GetServerTimeNow()/86400)
 end
 local nextCheck=0
 local function update(visible:boolean,drone:boolean)
  visible=visible and not ctx.tablet.IsOpen()
  local clear=visible and not ctx.live() and not drone
  local compact=layer.AbsoluteSize.Y<450
  if compact and (ctx.live() or drone) then
   if not lastShort then resting=rail[4].Position end
   rail[4].Position=O(0,-44)
   lastShort=true
  elseif lastShort then
   rail[4].Position=resting;lastShort=false;align()
  end
  dock.Visible=visible
  rail[4].Visible=visible
  peek.Visible=clear
  bar.Visible=clear
  bonus.Visible=clear
  for i=1,3 do rail[i].Visible=clear end
  if not clear or os.clock()<nextCheck then return end
  nextCheck=os.clock()+.33
  local now=os.date("%H:%M") :: string
  if clock.Text~=now then clock.Text=now end
  local plot=ctx.plot()
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  local spawnPoint=plot and plot:FindFirstChild("PlotSpawn")
  local far=false
  if root and root:IsA("BasePart") and spawnPoint and spawnPoint:IsA("BasePart") then
   local delta=root.Position-spawnPoint.Position
   far=Vector2.new(delta.X,delta.Z).Magnitude>70
  end
  home.Visible=far and not player:GetAttribute("ObbyRunning")
 end
 return {update=update,sync=sync}
end
return api
