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
 local tutorial=true
 local flying=false
 local sharedEvent=false
 local english=false
 pg:SetAttribute("MoreOpen",false)
 pg:SetAttribute("FirstShowCompleted",false)
 local function closeMore()
  if pg:GetAttribute("MoreOpen")==true then pg:SetAttribute("MoreOpen",false) end
 end
 local function invite()
  if busy then return end
  busy=true
  ctx.toast(if english then "Each friend on this server adds 10% income, up to 50%." else "За каждого друга на сервере +10% к доходу. Максимум +50%.")
  local ok,allowed=pcall(function() return Social:CanSendGameInviteAsync(player) end)
  if not ok or not allowed or not pcall(function() Social:PromptGameInvite(player) end) then
   ctx.toast(if english then "Invites are unavailable in this session" else "Приглашения недоступны в этом сеансе")
  end
  busy=false
 end
 local function run(op:string)
  if pg:GetAttribute("FestivalModal") or not ctx.get() then return end
  closeMore()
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
 pg.ChildRemoved:Connect(function(removed)
 if removed~=action then return end
 task.defer(function()
 if layer.Parent and not pg:FindFirstChild("FestivalAction") then
 action=Instance.new("BindableEvent");action.Name="FestivalAction";action.Event:Connect(run);action.Parent=pg
 end end)
 end)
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
 local railLabels:{TextLabel}={}
 for i,id in {"Tablet","Shop","Hammer","Drone"} do
  local op=names[i]
  local b=key(dock,op,id,function() run(op) end)
  P.icon(b,id,S(.09,.025),S(.82,.635),nil)
  railLabels[i]=caption(b,({"Планшет","Магазин","Стройка","Дрон"})[i],S(.045,.677),S(.91,.238),14)
  table.insert(rail,b)
 end
 local tabAlert=badge(rail[1],"!")
 tabAlert.Visible=false
 local tray=Instance.new("Frame")
 tray.Name="MoreMenu"
 tray.BackgroundColor3=C("111A2D")
 tray.BackgroundTransparency=.04
 tray.BorderSizePixel=0
 tray.Active=true
 tray.Visible=false
 tray.Parent=layer
 P.round(tray,.09)
 local trayRim=Instance.new("UIStroke")
 trayRim.Color=C("455978");trayRim.Transparency=.2;trayRim.Parent=tray
 local more=key(dock,"More","Tablet",function()
  if not tutorial or not dock.Visible or flying or ctx.live() or ctx.tablet.IsOpen()
   or pg:GetAttribute("FestivalModal") or hud:GetAttribute("FocusMenu") or not ctx.get() then return end
  pg:SetAttribute("MoreOpen",pg:GetAttribute("MoreOpen")~=true)
 end)
 more.Visible=false
 local moreMark=caption(more,"•••",S(.05,.02),S(.9,.48),20)
 local moreLabel=caption(more,"Ещё",S(.04,.51),S(.92,.36),14)
 local function refreshMore()
  local opened=tutorial and more.Visible and dock.Visible and pg:GetAttribute("MoreOpen")==true
  tray.Visible=opened
  moreMark.Text=if opened then "×" else "•••"
  more.BackgroundColor3=C(if opened then "2857A7" else "182032")
 end
 local moreConnection=pg:GetAttributeChangedSignal("MoreOpen"):Connect(refreshMore)
 local escapeConnection=Input.InputBegan:Connect(function(event)
  if event.KeyCode==Enum.KeyCode.Escape and tray.Visible then closeMore() end
 end)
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
 local shopBadge=badge(rail[2],"NEW")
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
 bonus.Size=UDim2.new(1,0,0,32);bonus.LayoutOrder=1;bonus.Visible=false
 P.icon(bonus,"Invite",S(.018,.04),S(.13,.92),nil)
 local copy=caption(bonus,"",S(.15,0),S(.82,1),14)
 local farFromHome=false
 local function placeMenu()
  local w,h=layer.AbsoluteSize.X,layer.AbsoluteSize.Y
  local x=dock.Position.X.Offset+dock.Size.X.Offset+8
  local width=math.clamp(w-x-8,176,224)
  local height=if farFromHome then 222 else 172
  local y=math.max(4,math.min(dock.Position.Y.Offset,h-height-6))
  tray.Size=O(width,height)
  tray.Position=O(x,y)
  local cell=math.floor((width-28)/3)
  for i=2,4 do
   local b=rail[i]
   if i~=4 or not flying then
    b.Parent=tray
    b.Size=O(cell,56)
    b.Position=O(8+(i-2)*(cell+6),8)
   end
  end
  daily.Parent=tray;friends.Parent=tray;home.Parent=tray
  daily.Position=O(8,72);daily.Size=O(width-88,42)
  friends.Position=O(8,120);friends.Size=O(width-88,44)
  dailyLabel.Visible=true;inviteLabel.Visible=true
  gift.Size=S(.28,.9);plus.Size=S(.28,.9)
  home.AnchorPoint=Vector2.zero
  home.Position=O(8,170);home.Size=O(width-16,44)
  homeLabel.Text=if english then "Return home" else "На свою арену"
  pg:SetAttribute("MoreFortunePosition",Vector2.new(x+width-17,y+134))
 end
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
  for i,b in rail do
   b.Parent=dock
   b.Size=O(side,side)
   b.Position=O(0,(i-1)*(side+gap))
  end
  more.Size=O(side,math.max(44,side))
  more.Position=O(0,side+gap)
  if tutorial then
   dock.Size=O(side,side+gap+math.max(44,side))
   placeMenu()
   if flying then
    rail[4].Parent=dock
    rail[4].Position=O(0,0)
   end
  else
   daily.Parent=bar;friends.Parent=bar;home.Parent=bar
   home.AnchorPoint=Vector2.new(.5,0)
   if flying and short then rail[4].Position=O(0,-44) end
  end
  peek.Size=O(if tiny then 135 elseif short then 153 else 187,if short then 59 else 66)
  peek.Position=UDim2.new(1,if Input.TouchEnabled then -120 else -22,1,13)
  tabAlert.Position=S(.94,.07)
  peekAlert.Position=S(.94,.07)
  bar.Size=S(1,1)
  if not tutorial then
   local bw=if thin then 44 else 133
   local y=if tiny then 45 else top
   daily.Size=O(bw,44);daily.Position=O(12,y)
   friends.Size=O(if thin then 116 else 153,44)
   friends.Position=O(22+bw,if thin and w<640 then math.max(45,top+44) else y)
   dailyLabel.Visible=not thin;inviteLabel.Visible=true
   gift.Size=if thin then S(.97,.90) else S(.30,.90)
   plus.Size=S(.28,.90)
   home.Size=O(if thin then 104 else 158,if short then 34 else 39)
   home.Position=UDim2.new(.5,0,0,if tiny then 98 elseif short then 48 else 60)
   homeLabel.Text=if english then (if thin then "Home" else "Return home") else (if thin then "База" else "На свою арену")
  end
 end
 local maxWidth=Instance.new("UISizeConstraint");maxWidth.MaxSize=Vector2.new(187,70);maxWidth.Parent=peek
 layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(align)
 local touchConnection=Input:GetPropertyChangedSignal("TouchEnabled"):Connect(align)
 layer.Destroying:Connect(function()
  moreConnection:Disconnect()
  escapeConnection:Disconnect()
  touchConnection:Disconnect()
  closeMore()
  pg:SetAttribute("MoreFortunePosition",nil)
 end)
 align()
 local function sync(s:any)
  local wasTutorial=tutorial
  local wasEnglish=english
  english=s.Settings~=nil and s.Settings.Language=="EN"
  tutorial=not ((s.OnboardingStep or 0)>=4 or (s.Career and s.Career.FirstShowCompleted==true))
  sharedEvent=s.Career~=nil and s.Career.SharedEventCompleted==true
  pg:SetAttribute("FirstShowCompleted",not tutorial)
  if wasTutorial~=tutorial then
   closeMore()
   more.Visible=false
   tray.Visible=false
  end
  local ready=not tutorial and ctx.hasTablet(s) and alert(s)
  peekAlert.Visible=ready
  tabAlert.Visible=ready
  shopBadge.Visible=not tutorial
  label.Text=if english then "F · Tablet" else "F · Планшет"
  moreLabel.Text=if english then "More" else "Ещё"
  dailyLabel.Text=if english then "Daily" else "Ежедневные"
  local captions=if english then {"Tablet","Shop","Build","Drone"} else {"Планшет","Магазин","Стройка","Дрон"}
  for i,l in railLabels do l.Text=captions[i] end
  local percent=math.clamp(tonumber(player:GetAttribute("FriendBonusPercent")) or tonumber(s.FriendBonusPercent) or 0,0,50)
  local bonusText="+"..percent.."% / +50%"
  inviteLabel.Text=(if english then "Invite" else "Пригласить").."\n"..bonusText
  inviteLabel.TextWrapped=true
  copy.Text=(if english then "Friends · " else "Друзья · ")..bonusText
  bonus.BackgroundColor3=C(if percent==0 then "182032" else "008C65")
  if wasTutorial~=tutorial or wasEnglish~=english then align() end
  local rewards=s.DailyRewards
  available.Visible=not tutorial and rewards~=nil and (rewards.LastClaimDay or 0)<math.floor(workspace:GetServerTimeNow()/86400)
 end
 local nextCheck=0
 local function update(visible:boolean,drone:boolean)
  visible=visible and not ctx.tablet.IsOpen()
  local clear=visible and not ctx.live() and not drone
  local inFlight=ctx.live() or drone
  if flying~=inFlight then
   flying=inFlight
   align()
  end
  local unobstructed=clear and not pg:GetAttribute("FestivalModal") and not hud:GetAttribute("FocusMenu")
  if not unobstructed or not tutorial then closeMore() end
  dock.Visible=visible
  more.Visible=tutorial and unobstructed
  refreshMore()
  rail[1].Visible=clear
  rail[2].Visible=clear and (not tutorial or tray.Visible)
  rail[3].Visible=clear and (not tutorial or tray.Visible)
  rail[4].Visible=visible and (not tutorial or flying or tray.Visible)
  peek.Visible=clear and not tutorial
  bar.Visible=clear and not tutorial
  bonus.Visible=clear and not tutorial and sharedEvent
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
  local showHome=far and not player:GetAttribute("ObbyRunning")
  if farFromHome~=showHome then
   farFromHome=showHome
   if tutorial then placeMenu() end
  end
  home.Visible=showHome
 end
 return {update=update,sync=sync}
end
return api
