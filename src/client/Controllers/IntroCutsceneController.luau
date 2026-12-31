--!nonstrict
-- Local arrival sequence. Only the completion flag crosses the network.
-- Night Arrival: set the permanent audio ID here or in Shared.Config.MusicMasters.
local INTRO_MUSIC_ID = ""
local INTRO_FALLBACK_AUDIO_ID: string? = nil
local AUDIO_DEADLINE = 1.5
local APPEARANCE_DEADLINE = 2.5
local VISIBILITY_DURATION = 4
local Provider = game:GetService("ContentProvider")
local Run = game:GetService("RunService")
local current
local sessionSerial = 0
local Score=require(script.Parent.CityScorePlayer)
local TS=game:GetService("TweenService")
local SS=game:GetService("SoundService")
local END=21.4
local function mix(s,v,t) TS:Create(s,TweenInfo.new(t),{Volume=v}):Play() end
local Masters=require(game:GetService("ReplicatedStorage").Shared.Config.MusicMasters)
local function music(q)
 q.epoch=workspace:GetServerTimeNow()
 local deadline=os.clock()+AUDIO_DEADLINE
 local candidates={}
 local registered={}
 local function add(id)
  if typeof(id)~="string" or id=="" or registered[id] then return end
  registered[id]=true
  local s=Instance.new("Sound")
  s.Name="IntroMaster"
  s.Volume=0
  local group=SS:FindFirstChild("MusicGroup")
  if group and group:IsA("SoundGroup") then s.SoundGroup=group end
  s.SoundId=id
  s.Parent=SS
  table.insert(candidates,{sound=s,ready=false,finished=false})
 end
 local resolved=Masters.resolve("intro",INTRO_MUSIC_ID)
 if resolved:match("^rbxassetid://%d+$") then add(resolved) end
 if Run:IsStudio() then
  local temporary=Masters.resolve("intro","")
  if temporary:match("^rbxtemp://") then add(temporary) end
  if script:GetAttribute("StudioLocalNight")==true then
   add("rbxasset://sounds/CourtyardCareer/Night_Arrival.ogg")
  end
 end
 if INTRO_FALLBACK_AUDIO_ID and INTRO_FALLBACK_AUDIO_ID:match("^rbxassetid://%d+$") then
  add(INTRO_FALLBACK_AUDIO_ID)
 end
 local settled=false
 local timer: thread?=nil
 local function live()
  return current==q and not q.fading and not settled
 end
 local function release(keep)
  settled=true
  if timer then task.cancel(timer);timer=nil end
  for _,entry in candidates do
   if entry.sound~=keep then entry.sound:Destroy() end
  end
  q.cancelMusic=nil
 end
 q.cancelMusic=function()
  if not settled then release(nil) end
 end
 local function choose(expired)
  if not live() then return end
  for _,entry in candidates do
   if not entry.finished and not expired then return end
   local s=entry.sound
   if entry.ready and s.Parent and s.IsLoaded and s.TimeLength>=END then
    local offset=math.max(0,workspace:GetServerTimeNow()-q.epoch)
    if offset<END then
     release(s)
     q.master=s
     s.TimePosition=offset
     s:Play()
     mix(s,.65,.16)
     return
    end
   end
  end
  release(nil)
  task.defer(function()
   if current~=q or q.fading or q.master or q.song then return end
   local song=Score.Play("intro",q.epoch,.96,.25,false)
   if current~=q or q.fading or q.master then
    if song then song:Stop(0) end
    return
   end
   q.song=song
  end)
 end
 if #candidates==0 then choose(true);return end
 timer=task.delay(math.max(0,deadline-os.clock()),function()
  timer=nil
  choose(true)
 end)
 for _,entry in candidates do
  task.defer(function()
   if not live() then return end
   local failed=false
   local ok=pcall(function()
    Provider:PreloadAsync({entry.sound},function(_,status)
     if status~=Enum.AssetFetchStatus.Success then failed=true end
    end)
   end)
   if not live() then return end
   if os.clock()>=deadline then choose(true);return end
   entry.finished=true
   entry.ready=ok and not failed and entry.sound.IsLoaded
   choose(false)
  end)
 end
end
local function silence(q,d)
 if q.cancelMusic then q.cancelMusic() end
 if not q.fading then
  q.fading=true
  if q.song then
   local song=q.song
   q.song=nil
   song:Stop(d)
  end
 end
 if q.master then
  local s=q.master
  if d<=0 then
   q.master=nil
   s:Stop()
   s:Destroy()
  elseif not q.masterFading then
   q.masterFading=true
   mix(s,0,d)
  end
 end
end
local function fx(q,name,id,speed,gain,length)
 local s=Instance.new("Sound");s.Name=name;s.SoundId="rbxasset://sounds/"..id;s.PlaybackSpeed=speed;s.Volume=0;s.Parent=q.folder
 s.TimePosition=if name=="Air" then 2 else 0;s:Play();mix(s,q.volume*gain,.08)
 task.delay(length,function() if s.Parent then mix(s,0,.26) end end);game.Debris:AddItem(s,length+.31)
end
local function landing(q)
 local subject=q.root.Position+Vector3.new(0,1.4,0)
 local dir=q.root.CFrame.LookVector
 dir=Vector3.new(dir.X,0,dir.Z)
 if dir.Magnitude<.01 then dir=q.forward end
 local eye=subject+(-dir.Unit+Vector3.new(0,.357,0)).Unit*q.zoom
 return eye,subject
end
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local CAS=game:GetService("ContextActionService")
local UIS=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local prompts=game:GetService("ProximityPromptService")
local user=Players.LocalPlayer
local pg=user:WaitForChild("PlayerGui",10)
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local I={}
local queued,already,remote,read,after,prepare
local initialized=false
local goalNotice
local visibilitySignal=Instance.new("BindableEvent")
visibilitySignal.Name="IntroVisibility"
I.IntroVisibility=visibilitySignal.Event
local copy={
 ru={
  goal="У тебя три ящика и один вечер. Собери сцену для 12:12",
  skip="Пропустить [Space / Тап]",
  driver="Давай, новичок!",
  boulevard="02   /   БУЛЬВАР",
  yard="03   /   МОЙ ДВОР",
  future="12:12   /   АНШЛАГ",
  first="Собери три ящика во дворе.",
 },
 en={
  goal="Three crates. One evening. Build a stage for 12:12.",
  skip="Skip [Space / Tap]",
  driver="Go get ’em, rookie!",
  boulevard="02   /   BOULEVARD",
  yard="03   /   MY COURTYARD",
  future="12:12   /   SOLD OUT",
  first="Collect the three crates in your courtyard.",
 },
}
local function localized(state)
 local settings=state.Settings or {}
 local language=settings.Language or state.Language or user:GetAttribute("Language") or user.LocaleId
 return if typeof(language)=="string" and language:lower():sub(1,2)=="en" then copy.en else copy.ru
end
local function introVisibility(active,sessionId)
 local q=current
 if not q or q.IntroSessionId~=sessionId then return end
 if not active then
  if not q.hidden then return end
  if q.visibilityLink then q.visibilityLink:Disconnect();q.visibilityLink=nil end
  local hidden=q.hidden
  q.hidden=nil
  for object,record in hidden do
   if object.Parent then
    if record.kind=="part" then
     object.LocalTransparencyModifier=record.value
    elseif record.kind=="decal" then
     object.Transparency=record.value
    else
     object.Enabled=record.value
    end
   end
  end
  visibilitySignal:Fire(false,sessionId)
  return
 end
 if q.hidden then return end
 q.hidden={}
 local function conceal(object)
  if current~=q or not q.hidden or q.hidden[object] then return end
  local part=object:IsA("BasePart")
  local decal=object:IsA("Decal")
  local toggle=object:IsA("SurfaceGui") or object:IsA("BillboardGui") or object:IsA("Light")
   or object:IsA("ParticleEmitter") or object:IsA("Beam") or object:IsA("Trail")
  if not (part or decal or toggle) then return end
  local city=workspace:FindFirstChild("CelebaCityDecor")
  if not city or not object:IsDescendantOf(city) then return end
  local branch=object
  while branch.Parent and branch.Parent~=city do branch=branch.Parent end
  if branch.Parent~=city then return end
  local item=object
  while item.Parent and item.Parent~=branch do item=item.Parent end
  if item.Parent~=branch then return end
  if branch.Name=="CityTrafficLocal" then
   if not item:IsA("Model") or not item.Name:match("^StreetCar_%d+$") then return end
  elseif branch.Name=="RooftopObbyEasy" or branch.Name=="RooftopObbyHard" then
   if item.Name~="GlobalSpeedrunBoard" and item.Name~="Frame" then return end
  else
   return
  end
  if part then
   q.hidden[object]={kind="part",value=object.LocalTransparencyModifier}
   object.LocalTransparencyModifier=1
  elseif decal then
   q.hidden[object]={kind="decal",value=object.Transparency}
   object.Transparency=1
  else
   q.hidden[object]={kind="enabled",value=object.Enabled}
   object.Enabled=false
  end
 end
 q.visibilityLink=workspace.DescendantAdded:Connect(conceal)
 local city=workspace:FindFirstChild("CelebaCityDecor")
 if city then
  for _,name in {"CityTrafficLocal","RooftopObbyEasy","RooftopObbyHard"} do
   local branch=city:FindFirstChild(name)
   if branch then
    for _,item in branch:GetChildren() do
     if item.Name=="GlobalSpeedrunBoard" or item.Name=="Frame" or item.Name:match("^StreetCar_%d+$") then
      conceal(item)
      for _,object in item:GetDescendants() do conceal(object) end
     end
    end
   end
  end
 end
 visibilitySignal:Fire(true,sessionId)
end
local function owned()
 local plots=workspace:FindFirstChild("Plots")
 if plots then for _,m in plots:GetChildren() do if m:GetAttribute("OwnerUserId")==user.UserId and m:GetAttribute("YardOrigin") then return m end end end
end
local function clamp(x) return math.clamp(x,0,1) end
local function smooth(x) x=clamp(x);return x*x*(3-2*x) end
local function bez(a,b,c,t) return a:Lerp(b,t):Lerp(b:Lerp(c,t),t) end
local function showGoal(q)
 if not pg or not pg.Parent or not q.subtitle then return end
 if goalNotice then goalNotice:Destroy() end
 local notice=Instance.new("ScreenGui")
 notice.Name="ArrivalGoal"
 notice.DisplayOrder=800
 notice.ResetOnSpawn=true
 notice.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
 local label=q.subtitle:Clone()
 label.Name="Goal"
 label.Text=q.words.goal
 label.TextTransparency=0
 label.TextStrokeTransparency=.35
 label.BackgroundColor3=C("161726")
 label.BackgroundTransparency=.12
 label.AnchorPoint=Vector2.new(.5,1)
 label.Position=UDim2.fromScale(.5,.82)
 label.Size=UDim2.new(.88,0,.105,12)
 label.Active=false
 local bounds=Instance.new("UISizeConstraint",label)
 bounds.MaxSize=Vector2.new(820,82)
 bounds.MinSize=Vector2.new(0,54)
 Instance.new("UICorner",label).CornerRadius=UDim.new(0,12)
 local padding=Instance.new("UIPadding",label)
 padding.PaddingLeft=UDim.new(0,12)
 padding.PaddingRight=UDim.new(0,12)
 label.Parent=notice
 notice.Parent=pg
 goalNotice=notice
 game.Debris:AddItem(notice,4)
 task.delay(3.55,function()
  if goalNotice~=notice or not notice.Parent then return end
  TS:Create(label,TweenInfo.new(.4),{TextTransparency=1,TextStrokeTransparency=1,BackgroundTransparency=1}):Play()
 end)
end
local function finish(q,reason)
 if not q or q~=current or q.finished then return end
 q.finished=true
 introVisibility(false,q.IntroSessionId)
 current=nil;queued=false
 Run:UnbindFromRenderStep("IntroCam")
 silence(q,0)
 if q.dof then q.dof:Destroy() end
 if q.windows then q.windows:Destroy();q.windows=nil end
 if q.future then q.future:Destroy();q.future=nil end
 q.appearance=nil
 CAS:UnbindAction("ArrivalSkip");CAS:UnbindAction("ArrivalLock")
 for _,h in q.links do h:Disconnect() end
 if q.folder then q.folder:Destroy() end
 if reason=="skip" and not q.replay then showGoal(q) end
 if q.ui then q.ui:Destroy() end
 local cam=workspace.CurrentCamera
 local character=user.Character
 local h=character and character:FindFirstChildOfClass("Humanoid")
 if q.hum.Parent then
 q.hum.WalkSpeed=q.speed
 q.hum.AutoRotate=q.rotate;q.hum.Jump=false
 end
 if cam and cam==q.camera then
  cam.FieldOfView=q.fov
  if q.cameraType==Enum.CameraType.Custom and h and h.Health>0 then
   cam.CameraSubject=h
   if character==q.character and q.root.Parent==character and q.zoom then
    local eye,subject=landing(q)
    cam.CFrame=CFrame.lookAt(eye,subject)
    cam.Focus=F(subject)
   else
    cam.CFrame=q.start
    cam.Focus=q.focus
   end
  else
   cam.CFrame=q.start
   cam.Focus=q.focus
   if q.cameraSubject and q.cameraSubject.Parent then
    cam.CameraSubject=q.cameraSubject
   elseif h then
    cam.CameraSubject=h
   end
  end
  cam.CameraType=q.cameraType
 end
 for v,was in q.screens do if v.Parent then v.Enabled=was end end
 prompts.Enabled=q.prompts
 pg:SetAttribute("FestivalModal",q.modal)
 pg:SetAttribute("CityIntro",q.previousIntro)
 if not q.replay then remote:FireServer("Seen") end
 if after then
  local done=after
  task.defer(function()
   if sessionSerial==q.IntroSessionId and not current then done() end
  end)
 end
end
local function buildUI(q)
 local ui=Instance.new("ScreenGui");ui.Name="ArrivalFilm";ui.DisplayOrder=801;ui.ResetOnSpawn=false
 ui.ScreenInsets=Enum.ScreenInsets.None;ui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;q.ui=ui
 local function strip(name,y)
 local b=Instance.new("Frame");b.Name=name;b.BackgroundColor3=C("080810");b.BorderSizePixel=0
 b.Size=UDim2.fromScale(1,.119);b.Position=UDim2.fromScale(0,y);b.Parent=ui;return b
 end
 q.top=strip("Top",0);q.bottom=strip("Bottom",.881)
 local function text(n,value,size,pos,cap)
 local t=Instance.new("TextLabel");t.Name=n;t.Text=value;t.TextScaled=true;t.TextWrapped=true;t.TextColor3=C("FFF8E9")
 t.Font=Enum.Font.GothamBold;t.BackgroundTransparency=1;t.TextStrokeTransparency=.2;t.Size=size;t.Position=pos;t.Parent=ui
 local limit=Instance.new("UITextSizeConstraint",t);limit.MaxTextSize=cap
 return t end
 q.subtitle=text("Subtitle",q.words.goal,UDim2.fromScale(.91,.093),UDim2.fromScale(.045,.891),29)
 q.place=text("Location","MUSIC CITY   /   01",UDim2.fromScale(.39,.052),UDim2.fromScale(.053,.038),20)
 q.place.TextXAlignment=Enum.TextXAlignment.Left;q.place.TextColor3=C("FFCF69");q.place.Font=Enum.Font.GothamBlack
 local skip=Instance.new("TextButton");skip.Name="SkipIntro";skip.AnchorPoint=Vector2.new(1,0);skip.Position=UDim2.fromScale(.954,.027)
 skip.Size=UDim2.new(.31,0,.068,0);skip.TextScaled=true;skip.Text=q.words.skip;skip.BackgroundColor3=C("343047")
 skip.Font=Enum.Font.GothamBold;skip.TextColor3=C("FFFFFF");skip.Parent=ui;q.skip=skip
 local size=Instance.new("UISizeConstraint",skip);size.MaxSize=Vector2.new(266,49);size.MinSize=Vector2.new(142,44)
 Instance.new("UITextSizeConstraint",skip).MaxTextSize=17
 Instance.new("UICorner",skip).CornerRadius=UDim.new(0,12)
 local pad=Instance.new("UIPadding",skip);pad.PaddingLeft=UDim.new(0,6);pad.PaddingRight=UDim.new(0,6)
 table.insert(q.links,skip.Activated:Connect(function() finish(q,"skip") end))
 ui.Parent=pg
end
local function accent(parent,name,size,cf,color,material)
 local p=Instance.new("Part")
 p.Name=name
 p.Anchored=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=false
 p.Size=size
 p.CFrame=cf
 p.Color=C(color)
 p.Material=material or Enum.Material.Neon
 p.Parent=parent
 return p
end
local function storefront(q)
 local windows=Instance.new("Folder")
 windows.Name="ArrivalWindows"
 windows.Parent=q.camera
 q.windows=windows
 q.windowParts={}
 local function pane(name,size,cf,color,material,alpha)
  local p=accent(windows,name,size,cf,color,material)
  p.Transparency=alpha or 0
  q.windowParts[p]=p.Transparency
  return p
 end
 for i=0,5 do
  local x=-128+i*20
  local base=F(x,5.05,-214.6)
  pane("Shop surround",V(19.8,10,.32),base,"382632",Enum.Material.Wood)
  local glass=pane("Amber glass",V(18.9,7.8,.12),base*F(0,.15,.23),if i%2==0 then "D58D53" else "E8A35C",Enum.Material.Neon,.16)
  pane("Mullion",V(.22,8,.2),base*F(0,.15,.36),"593B34",Enum.Material.Metal)
  pane("Transom",V(19,.2,.2),base*F(0,2.1,.36),"593B34",Enum.Material.Metal)
  pane("Canopy",V(19.8,.35,2.2),base*F(0,4.4,1)*A(.14,0,0),"7B3741",Enum.Material.Fabric)
  pane("Warm trim",V(19.5,.12,.15),base*F(0,4.1,2.1),"FFE0A0")
  if i==5 then
   local light=Instance.new("SurfaceLight")
   light.Face=Enum.NormalId.Back
   light.Angle=115
   light.Range=23
   light.Brightness=1.35
   light.Color=C("FFBF79")
   light.Parent=glass
   q.windowLight=light
  end
 end
end
local function futureVenue(q)
 local folder=Instance.new("Folder")
 folder.Name="ArrivalFutureVenue"
 folder.Parent=q.camera
 q.future=folder
 q.futureParts={}
 local ground=q.root.Position-V(0,q.hum.HipHeight+q.root.Size.Y*.5,0)
 local forward=V(q.forward.X,0,q.forward.Z).Unit
 local origin=CFrame.lookAt(ground,ground+forward)
 local function piece(name,size,cf,color,material,alpha)
  local p=accent(folder,name,size,origin*cf,color,material)
  p.Transparency=1
  q.futureParts[p]=alpha or 0
  return p
 end
 local dark=Enum.Material.SmoothPlastic
 piece("Stage",V(25,2.4,9),F(0,1.3,-29),"302346",dark)
 piece("Stage lip",V(25,.28,.25),F(0,2.5,-24.4),"FFB850")
 local panel=piece("Marquee",V(21,8,.5),F(0,7.2,-32),"281C40",dark)
 local display=Instance.new("SurfaceGui")
 display.Face=Enum.NormalId.Back
 display.CanvasSize=Vector2.new(1000,360)
 display.LightInfluence=0
 display.Brightness=1.6
 display.Enabled=false
 display.Parent=panel
 local title=Instance.new("TextLabel")
 title.Size=UDim2.fromScale(.94,.78)
 title.Position=UDim2.fromScale(.03,.11)
 title.BackgroundTransparency=1
 title.TextScaled=true
 title.TextWrapped=true
 title.Font=Enum.Font.GothamBlack
 title.TextColor3=C("FFDC91")
 title.Text=q.words.future
 title.Parent=display
 q.futureTitle=title
 q.futureDisplay=display
 for _,s in {-1,1} do
  piece("Tower",V(1.1,13,1.1),F(s*11,6.6,-30),"332446",dark)
  piece("Tower lights",V(.32,12,.32),F(s*11,6.8,-29.3),"FF549C")
  piece("Searchlight",V(.5,16,.5),F(s*7,10,-28)*A(0,0,s*.48),"FFDB87",Enum.Material.Neon,.48)
  piece("Wing",V(.25,8,.3),F(s*10.4,7.2,-31.6),"66DEF0")
 end
 piece("Light bridge",V(23,.42,.55),F(0,13,-30),"FFD787")
 for row=0,4 do
  for col=-5,5 do
   local x=col*1.85+(row%2)*.65
   local z=-7-row*3.1
   local height=2.7+.18*((col*7+row*3)%5)
   local tint=if (col+row)%3==0 then "523865" else "302944"
   piece("Fan",V(1.32,height,.96),F(x,height*.5,z),tint,dark)
   local head=piece("Silhouette",V(1.12,1.15,1.12),F(x,height+.47,z),tint,dark)
   head.Shape=Enum.PartType.Ball
   if (col+row)%2==0 then
    local sign=if col%2==0 then 1 else -1
    piece("Raised arm",V(.32,1.8,.36),F(x+sign*.78,height+.21,z)*A(0,0,-sign*.38),tint,dark)
    piece("Glow stick",V(.16,.83,.16),F(x+sign*1.16,height+1.36,z)*A(0,0,-sign*.27),if row%2==0 then "FFCB62" else "6DE7EF")
   end
  end
 end
end
local function makeVehicle(q)
 local folder=Instance.new("Folder",workspace);folder.Name="ArrivalLocal";q.folder=folder
 local assets=RS:FindFirstChild("CustomAssets")
 local environment=assets and assets:FindFirstChild("Environment")
 local src=environment and environment:FindFirstChild("IntroCadillac")
 if not src or not src:IsA("Model") then return end
 local car=src:Clone();q.car=car
 local function part(name,size,cf,color)
 local p=Instance.new("Part");p.Name=name;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Anchored=true
 p.Size=size;p.CFrame=cf;p.Material=Enum.Material.Neon;p.Color=C(color);p.Parent=car;return p
 end
 for _,s in {-1,1} do
 local lamp=part("Low beam",V(1.43,.44,.16),F(s*3.07,.06,-10.65),"FFF1BB")
 local light=Instance.new("SpotLight",lamp);light.Face=Enum.NormalId.Front;light.Brightness=3;light.Range=26;light.Angle=63;light.Color=lamp.Color
 local tail=part("Tail",V(.25,1.05,.11),F(s*3.61,-.33,10.36),"FF3547")
 local smoke=Instance.new("ParticleEmitter",tail);smoke.Texture="rbxasset://textures/particles/smoke_main.dds";smoke.Rate=11;smoke.Speed=NumberRange.new(3,6)
 smoke.EmissionDirection=Enum.NormalId.Back;smoke.Transparency=NumberSequence.new(.69,1);smoke.Lifetime=NumberRange.new(.28,.65);smoke.Size=NumberSequence.new(.55,3.8)
 end
 local speaker=part("Driver",V(.1,.1,.1),F(-2,3.8,1),"FFFFFF")
 speaker.Transparency=1
 local call=Instance.new("BillboardGui",speaker);call.Adornee=speaker;call.Name="Farewell";call.Size=UDim2.fromOffset(225,39);call.AlwaysOnTop=true;call.Enabled=false
 local bubble=Instance.new("TextLabel",call);bubble.BackgroundColor3=C("161726");bubble.TextColor3=C("FFDD8E")
 bubble.Font=Enum.Font.GothamBold;bubble.TextSize=16;bubble.Text=q.words.driver;bubble.Size=UDim2.fromScale(1,1)
 Instance.new("UICorner",bubble).CornerRadius=UDim.new(0,14);q.call=call
 local function sound(n,id,vol)
 local s=Instance.new("Sound");s.Name=n;s.SoundId="rbxassetid://"..id;s.Volume=q.volume*vol;s.Parent=folder;return s end
 q.skid=sound("Tyres",8763693960,.44)
 q.engine=sound("Engine",84345318154654,.34)
 q.engine:Play()
 local puff=part("Dust",V(.1,.1,.1),F(-20,.45,-187),"FFFFFF");puff.Transparency=1;puff.Parent=folder
 q.dust=Instance.new("ParticleEmitter",puff);q.dust.Enabled=false;q.dust.Texture="rbxasset://textures/particles/smoke_main.dds"
 q.dust.Color=ColorSequence.new(C("FFCCA3"));q.dust.SpreadAngle=Vector2.new(60,60);q.dust.Lifetime=NumberRange.new(.4,.8)
 q.dust.Transparency=NumberSequence.new(.42,1);q.dust.Size=NumberSequence.new(.65,3);q.dust.Speed=NumberRange.new(4,8)
 car.Parent=folder
end
local bodyNames={
 "Head","UpperTorso","LowerTorso",
 "LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand",
 "LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot",
}
local function fullBody(character)
 local root=character:FindFirstChild("HumanoidRootPart")
 if not root or not root:IsA("BasePart") then return false end
 for _,name in bodyNames do
  local part=character:FindFirstChild(name)
  if not part or not part:IsA("BasePart") or not part.Archivable or part.Transparency>=1 then return false end
  if part.Size.X<=0 or part.Size.Y<=0 or part.Size.Z<=0 then return false end
  if part:IsA("MeshPart") and part.MeshId=="" then return false end
 end
 return true
end
local function appearanceSnapshot(q)
 local ch=q.character
 if current~=q or q.finished or user.Character~=ch or not ch.Parent then return nil end
 if q.hum.Parent~=ch or q.root.Parent~=ch or q.hum.Health<=0 or q.hum.RigType~=Enum.HumanoidRigType.R15 then return nil end
 if not user:HasAppearanceLoaded() or not fullBody(ch) then return nil end
 local description=q.hum:GetAppliedDescription()
 local missing=(description.Shirt>0 and not ch:FindFirstChildOfClass("Shirt"))
  or (description.Pants>0 and not ch:FindFirstChildOfClass("Pants"))
  or (description.GraphicTShirt>0 and not ch:FindFirstChildOfClass("ShirtGraphic"))
 description:Destroy()
 if missing then return nil end
 local assets={}
 local signature={}
 for _,v in ch:GetDescendants() do
  if v:FindFirstAncestorOfClass("Tool") then continue end
  local key=nil
  if v:IsA("Accessory") then
   local handle=v:FindFirstChild("Handle")
   if not handle or not handle:IsA("BasePart") or not v.Archivable or not handle.Archivable then return nil end
   signature[v]=handle
  elseif v:IsA("MeshPart") then
   if v.MeshId=="" then return nil end
   key=v.MeshId.."|"..v.TextureID
  elseif v:IsA("SpecialMesh") then
   if v.MeshType==Enum.MeshType.FileMesh and v.MeshId=="" then return nil end
   key=v.MeshId.."|"..v.TextureId
  elseif v:IsA("Shirt") then
   key=v.ShirtTemplate
   if key=="" then return nil end
  elseif v:IsA("Pants") then
   key=v.PantsTemplate
   if key=="" then return nil end
  elseif v:IsA("ShirtGraphic") then
   key=v.Graphic
   if key=="" then return nil end
  elseif v:IsA("Decal") then
   key=v.Texture
  elseif v:IsA("SurfaceAppearance") or v:IsA("WrapLayer") or v:IsA("WrapTarget") then
   key=v.ClassName
  end
  if key~=nil then
   if not v.Archivable then return nil end
   signature[v]=key
   table.insert(assets,v)
  end
 end
 for _,name in bodyNames do
  local part=ch:FindFirstChild(name)
  if signature[part]==nil then signature[part]=part.ClassName end
 end
 return {assets=assets,signature=signature}
end
local function matchesAppearance(a,b)
 if not a or not b then return false end
 for object,value in a.signature do
  if b.signature[object]~=value then return false end
 end
 for object,value in b.signature do
  if a.signature[object]~=value then return false end
 end
 return true
end
local function prepareAppearance(q)
 local deadline=q.started+APPEARANCE_DEADLINE
 local function waiting()
  return current==q and not q.finished and not q.actorDecided and user.Character==q.character
   and q.hum.Health>0 and os.clock()<deadline
 end
 task.defer(function()
  while waiting() do
   local ok,snapshot=pcall(appearanceSnapshot,q)
   if ok and snapshot and waiting() then
    local failed=false
    local loaded=pcall(function()
     Provider:PreloadAsync(snapshot.assets,function(_,status)
      if status~=Enum.AssetFetchStatus.Success then failed=true end
     end)
    end)
    if not waiting() then return end
    if loaded and not failed then
     local checked,latest=pcall(appearanceSnapshot,q)
     if checked and matchesAppearance(snapshot,latest) and waiting() then
      q.appearance=snapshot
      return
     end
    end
   end
   if waiting() then task.wait(.08) end
  end
 end)
end
local function makeActor(q)
 q.actorDecided=true
 local snapshot=q.appearance
 q.appearance=nil
 if not snapshot or not q.car or current~=q then return end
 local checked,latest=pcall(appearanceSnapshot,q)
 if not checked or not matchesAppearance(snapshot,latest) then return end
 local ch=q.character
 local old=ch.Archivable
 ch.Archivable=true
 local ok,dummy=pcall(function() return ch:Clone() end)
 ch.Archivable=old
 if not ok or not dummy then return end
 if not fullBody(dummy) or user.Character~=ch or current~=q then dummy:Destroy();return end
 local folder=q.folder
 local built=pcall(function()
 for _,p in dummy:GetDescendants() do
 if p:IsA("LuaSourceContainer") or p:IsA("Sound") or p:IsA("Tool") or p:IsA("LayerCollector") or p:IsA("Animator") or p:IsA("ParticleEmitter") or p:IsA("Trail") then p:Destroy()
 elseif p:IsA("BasePart") then p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.LocalTransparencyModifier=0
 elseif p:IsA("Humanoid") then p.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;p.EvaluateStateMachine=false end end
 local foot=dummy:FindFirstChild("LeftFoot")
 local root=dummy:FindFirstChild("HumanoidRootPart")
 q.landing=root.Position.Y-foot.Position.Y+foot.Size.Y*.5+.03
 dummy.Name="Newcomer"
 dummy.PrimaryPart=root
 dummy:PivotTo(F(-23,q.landing,-192.3)*A(0,-math.pi*.5,0))
 dummy.Parent=folder
 q.actor=dummy
 end)
 if not built then dummy:Destroy();q.actor=nil end
end
-- Nonuniform Catmull-Rom: derivatives in seconds are shared across adjacent spans.
local function path(q)
 local p=q.root.Position
 local d=q.forward
 local side=V(0,0,1)
 local car=function(t) return -22-94*(1-clamp(t/1.82))^2 end
 local k={}
 local function add(t,a,b,f) table.insert(k,{t,a,b,f}) end
 for i=0,6 do
  local t=i*.30;local x=car(t);local u=smooth(t/1.82)
  add(t,V(x+12-4*u,4.65+.95*u,-182.5+1.5*u),V(x,3.65+.25*u,-198),62-5*u)
 end
 add(2.5,V(-14.5,5.45,-181),V(-22,3.8,-197.5),56)
 add(3.32,V(-15.8,5.25,-179.5),V(-21,3.7,-196.5),57)
 add(3.9,V(-21,6.4,-177.5),V(-17,3.7,-195),60)
 add(4.5,V(-35,11,-177),V(-12,4.5,-183),66)
 add(5.5,V(-42,19,-173),V(-7,6,-139),69)
 add(6.7,V(-26,22,-142),V(24,5,-84),71)
 add(8,V(4,13,-82),V(29,4,-53),71)
 add(9.2,V(31,18,-33),V(3,6,2),72)
 add(10.5,V(35,27,17),V(0,9,-11),73)
 add(11.9,V(-5,39,28),V(-11,7,-66),74)
 add(13.15,V(-29,42,-62),V(-3,10,-161),74)
 add(14.25,V(-20,40,-148),V(d.X*28,12,-198),73)
 add(15.3,V(-d.X*18,53,-172),V(d.X*43,9,-146):Lerp(p+d*22,.38),73)
 add(16.35,V(-d.X*30,62,-147):Lerp(p-d*40+V(0,46,-22),.55),p+d*23+V(0,2,-7),72)
 add(17.35,p-d*36+V(0,35,0)-side*16,p+d*19+V(0,2,0),69)
 add(18.35,p-d*30+V(0,24,0)-side*8,p+d*18+V(0,2.2,0),65)
 add(19.45,p-d*25+V(0,17,-4),p+d*13+V(0,2,0),66)
 add(END-1.2,p-d*18+V(0,11,-3),p+d*5+V(0,1.7,0),68)
 add(END,p-d*14+V(0,7,0),p+V(0,1.4,0),68)
 q.knots=k
end
local function sample(k,t)
 local i=1
 while i<#k-1 and k[i+1][1]<t do i+=1 end
 local a,b,c,d=k[math.max(1,i-1)],k[i],k[i+1],k[math.min(#k,i+2)]
 local dt=c[1]-b[1]
 local u=clamp((t-b[1])/dt)
 local h=u*u*(3-2*u)
 local function at(j)
  return b[j]*(1-h)+c[j]*h+(c[j]-a[j])*(dt*u*(1-u)^2/(c[1]-a[1]))+(d[j]-b[j])*(dt*u*u*(u-1)/(d[1]-b[1]))
 end
 return at(2),at(3),at(4)
end
local function scene(q,t)
 local cam=workspace.CurrentCamera
 if not cam or cam~=q.camera or user.Character~=q.character or q.root.Parent~=q.character
  or q.hum.Parent~=q.character or q.hum.Health<=0 or not q.plot.Parent
  or q.plot:GetAttribute("OwnerUserId")~=user.UserId then
  finish(q,"interrupted")
  return
 end
 if t>=VISIBILITY_DURATION and q.hidden then introVisibility(false,q.IntroSessionId) end
 if t>=APPEARANCE_DEADLINE and not q.actorDecided then
  if t<3.45 then makeActor(q) else q.actorDecided=true;q.appearance=nil end
 end
 if q.windows and t>=3.65 then
  local fade=smooth((t-3.65)/.8)
  for part,alpha in q.windowParts do part.Transparency=alpha+(1-alpha)*fade end
  if q.windowLight then q.windowLight.Brightness=1.35*(1-fade) end
  if fade>=1 then
   q.windows:Destroy()
   q.windows=nil
   q.windowParts=nil
   q.windowLight=nil
  end
 end
 q.hum.WalkSpeed=0
 local pos,target,fov,sub,place
 local calm=Gui.ReducedMotionEnabled
 if t<4.5 then
 local a=clamp(t/1.82)
 local x=-22-94*(1-a)^2+64*clamp((t-3.5)/1)^2
 local p=V(x,2.81,-198)
 if q.car then
 q.car:PivotTo(F(p)*A(0,-math.pi/2,0)*A(-.038*math.sin(math.pi*clamp((t-.97)/1.07))+.023*math.sin(math.pi*clamp((t-3.5)/1)),0,0))
 q.call.Enabled=t>=1.38 and t<2.48
 if t>1.17 and not q.braked then q.braked=true;q.engine:Stop();q.skid:Play() end
 if t>3.5 and not q.gone then q.gone=true;q.skid:Stop();q.engine:Play() end
 if q.actor then
 local b=smooth((t-APPEARANCE_DEADLINE)/.94)
 local dst=V(-20,q.landing,-187)
 local v=V(-23,q.landing,-192.3):Lerp(dst,b)+V(0,math.sin(math.pi*b)*(if calm then .32 else 1.15),0)
 q.actor:PivotTo(F(v)*A(0,-math.pi*.5*(1-b),0)*A(if calm then 0 else .13*math.sin(math.pi*b),0,if calm then 0 else .08*math.sin(math.pi*b)))
 if b>=1 and not q.landed then q.landed=true;q.dust:Emit(17) end
 end end
  end
 if t>=4.5 and q.engine and not q.rolling then q.rolling=true;q.car:Destroy();mix(q.engine,0,.42);fx(q,"Air","action_falling.ogg",1.24,.35,.4) end
 if t>=4.5 and q.actor then q.actor:Destroy();q.actor=nil end
 if t>=11.5 and not q.swept then q.swept=true;fx(q,"Air","action_falling.ogg",.9,.27,.54) end
 if t>=16.4 and t<19.35 and not q.future and not q.futureDone then futureVenue(q) end
 if q.future then
  if t>=19.35 then
   q.future:Destroy()
   q.future=nil
   q.futureParts=nil
   q.futureDisplay=nil
   q.futureTitle=nil
   q.futureDone=true
  elseif t>=17.65 then
   local strength=smooth((t-17.65)/.38)*(1-smooth((t-18.82)/.53))
   if calm then strength*=.72 end
   for part,alpha in q.futureParts do
    part.Transparency=1-(1-alpha)*strength
   end
   q.futureDisplay.Enabled=strength>.02
   q.futureTitle.TextTransparency=1-strength
  end
 end
 if t>=17 and not q.home then q.home=true;fx(q,"Home","volume_slider.ogg",.89,.57,.3);fx(q,"Home","volume_slider.ogg",.595,.39,.45) end
 if t>=END-.82 then silence(q,.8) end
 if t<4.5 then
  place="01   /   MUSIC CITY"
  sub=q.words.goal
 elseif t<15.3 then
  place=q.words.boulevard
  sub=if t<7 then q.words.goal else ""
 else
  place=q.words.yard
  sub=if t>=19.35 then q.words.first else q.words.goal
 end
 pos,target,fov=sample(q.knots,t)
 if q.actor and t>=APPEARANCE_DEADLINE and t<4.5 then
  local reveal=smooth((t-APPEARANCE_DEADLINE)/.78)*(1-smooth((t-3.72)/.78))
  pos=pos:Lerp(V(-15.4,5.35,-175.5),reveal)
  target=target:Lerp(V(-20,3.65,-188.5),reveal)
  fov+=(59-fov)*reveal
 end
 local z=clamp((t-END+1.2)/1.2)
 local h=if z<.5 then 4*z^3 else 1-4*(1-z)^3
 local eye,subject=landing(q)
 pos=pos:Lerp(eye,h);target=target:Lerp(subject,h);fov+=(q.fov-fov)*h
 q.dof.FocusDistance=(pos-target).Magnitude
 q.dof.FarIntensity=(if calm then 0 else .19)*(1-smooth((t-3.1)/3))*(1-h)
 cam.CameraType=Enum.CameraType.Scriptable;cam.CameraSubject=q.hum;cam.FieldOfView=fov
 cam.CFrame=CFrame.lookAt(pos,target);cam.Focus=F(target)
 q.subtitle.Text=sub;q.place.Text=place
 local fade=smooth((t-END+.6)/.6)
 if fade>0 then
 q.top.Position=UDim2.fromScale(0,-.12*fade);q.bottom.Position=UDim2.fromScale(0,.881+.12*fade)
 q.subtitle.TextTransparency=fade;q.place.TextTransparency=fade;q.subtitle.TextStrokeTransparency=.2+.8*fade;q.place.TextStrokeTransparency=.2+.8*fade
 q.skip.Visible=false
 end
 if t>=END then finish(q,"complete") end
end
local function begin(replay)
 if current or queued or not read or not prepare then return end
 if not pg or not pg.Parent then pg=user:FindFirstChildOfClass("PlayerGui") end
 if not pg then return end
 queued=true
 task.spawn(function()
 local deadline=os.clock()+14
 local plot,h,root,cam
 repeat
 local ch=user.Character
 plot=owned();h=ch and ch:FindFirstChildOfClass("Humanoid");root=ch and ch:FindFirstChild("HumanoidRootPart");cam=workspace.CurrentCamera
 if plot and typeof(plot:GetAttribute("YardOrigin"))=="CFrame" and h and h.Health>0 and root and root:IsA("BasePart") and cam and read() then break end
 task.wait(.08)
 until os.clock()>deadline
 local state=read()
 if not (plot and typeof(plot:GetAttribute("YardOrigin"))=="CFrame" and h and h.Health>0 and root
  and root:IsA("BasePart") and root.Parent==user.Character and h.Parent==user.Character and cam and cam==workspace.CurrentCamera and state) then
  queued=false;already=false;return
 end
 if not replay and (state.IntroSeen or state.OnboardingStep~=0) then queued=false;return end
 local prepared,allowed=pcall(prepare)
 if not prepared or not allowed then
  queued=false
  if not prepared then already=false;warn("[Arrival] "..tostring(allowed)) end
  return
 end
 if not user.Character or root.Parent~=user.Character or h.Parent~=user.Character or h.Health<=0
  or cam~=workspace.CurrentCamera or not plot.Parent or plot:GetAttribute("OwnerUserId")~=user.UserId then
  queued=false;already=false
  if after then task.defer(after) end
  return
 end
 local settings=state.Settings or {}
 local q={replay=replay,root=root,hum=h,plot=plot,start=cam.CFrame,fov=cam.FieldOfView,speed=h.WalkSpeed,rotate=h.AutoRotate,links={},screens={},prompts=prompts.Enabled,modal=pg:GetAttribute("FestivalModal"),forward=plot:GetAttribute("YardOrigin").LookVector,volume=if settings.Muted then 0 else (settings.SfxVolume or .5)}
 sessionSerial+=1
 q.IntroSessionId=sessionSerial
 q.character=user.Character
 q.camera=cam
 q.cameraType=cam.CameraType
 q.cameraSubject=cam.CameraSubject
 q.focus=cam.Focus
 q.previousIntro=pg:GetAttribute("CityIntro")
 q.words=localized(state)
 q.zoom=math.clamp((cam.CFrame.Position-cam.Focus.Position).Magnitude,user.CameraMinZoomDistance,user.CameraMaxZoomDistance)
 if q.zoom<1 or q.zoom>40 then q.zoom=12.5 end
 if goalNotice then goalNotice:Destroy();goalNotice=nil end
 current=q;queued=false
 local ok,err=pcall(function()
 pg:SetAttribute("CityIntro",true);pg:SetAttribute("FestivalModal",true);prompts.Enabled=false
 h.WalkSpeed=0;h.AutoRotate=false;h.Jump=false
 buildUI(q)
 local function hide(v)
 if current==q and v:IsA("ScreenGui") and v~=q.ui and q.screens[v]==nil then q.screens[v]=v.Enabled;v.Enabled=false end
 end
 for _,v in pg:GetChildren() do hide(v) end
 table.insert(q.links,pg.ChildAdded:Connect(hide))
 table.insert(q.links,h.Died:Connect(function() finish(q,"death") end))
 table.insert(q.links,user.CharacterRemoving:Connect(function(character)
  if character==q.character then finish(q,"character") end
 end))
 table.insert(q.links,workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
  if workspace.CurrentCamera~=q.camera then finish(q,"camera") end
 end))
 table.insert(q.links,script.Destroying:Connect(function() finish(q,"destroyed") end))
 CAS:BindActionAtPriority("ArrivalLock",function()return Enum.ContextActionResult.Sink end,false,5000,unpack(Enum.PlayerActions:GetEnumItems()))
 CAS:BindActionAtPriority("ArrivalSkip",function(_,state)
 if current==q and state==Enum.UserInputState.Begin and not UIS:GetFocusedTextBox() then finish(q,"skip") end
 return Enum.ContextActionResult.Sink end,false,6000,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
 makeVehicle(q)
 storefront(q)
 path(q)
 q.dof=Instance.new("DepthOfFieldEffect");q.dof.Name="ArrivalLens";q.dof.NearIntensity=0;q.dof.FarIntensity=0;q.dof.InFocusRadius=12;q.dof.Parent=cam
 local t0=os.clock()
 q.started=t0
 introVisibility(true,q.IntroSessionId)
 if q.car then prepareAppearance(q) end
 music(q)
 scene(q,0)
 if current~=q then return end
 Run:BindToRenderStep("IntroCam",Enum.RenderPriority.Camera.Value+1,function()
 if current~=q then return end
 local success,why=pcall(scene,q,os.clock()-t0)
 if not success then finish(q,"error");warn("[Arrival] "..tostring(why)) end
 end)
 task.delay(END+2,function()
  if current==q then finish(q,"timeout") end
 end)
 end)
 if not ok then finish(q,"error");warn("[Arrival] "..tostring(err)) end
 end)
end
function I.Init(event,get,pre,done)
 remote=event;read=get;prepare=pre;after=done
 if initialized then return end
 initialized=true
 if Run:IsStudio() then
  user:GetAttributeChangedSignal("ReplayArrival"):Connect(function()
   begin(true)
  end)
  -- Some local places use legacy chat without a TextChannel. Only intercept the
 -- exact local command, never send a fallback message or capture other chats.
 if game:GetService("TextChatService").ChatVersion==Enum.ChatVersion.LegacyChatService then
 user.Chatted:Connect(function(msg) if msg:lower():match("^%s*/intro%s*$") then begin(true) end end)
 -- If Studio has neither a native chat channel nor a focused chat box,
 -- expose a local (never transmitted) command line for /intro.
 UIS.InputBegan:Connect(function(input)
 if input.KeyCode~=Enum.KeyCode.Slash or current or queued or UIS:GetFocusedTextBox() then return end
 task.delay(.14,function()
 if UIS:GetFocusedTextBox() or current or pg:FindFirstChild("StudioLocalCommand") then return end
 local ui=Instance.new("ScreenGui");ui.Name="StudioLocalCommand";ui.DisplayOrder=780;ui.Parent=pg
 local box=Instance.new("TextBox");box.Name="LocalInput";box.Size=UDim2.fromOffset(260,42);box.Position=UDim2.fromOffset(16,54)
 box.ClearTextOnFocus=false;box.Text="/";box.PlaceholderText="Studio • /intro";box.BackgroundColor3=C("182032")
 box.TextColor3=C("F3FBFF");box.TextSize=17;box.Font=Enum.Font.GothamBold;box.Parent=ui
 Instance.new("UICorner",box)
 box.FocusLost:Connect(function(enter)
 local command=box.Text:lower():match("^%s*(.-)%s*$");ui:Destroy()
 if enter and command:match("^/+intro$") then begin(true) end
    if enter and command:match("^/+testshop$") then
     local test=RS:FindFirstChild("StudioShopSelfCheck")
     if test and test:IsA("RemoteEvent") then test:FireServer() end
    end
 end)
 box:CaptureFocus();box.CursorPosition=2
 end)
 end)
 end
 end
end
function I.Sync(state)
 if already or current or queued or state.IntroSeen or state.OnboardingStep~=0 then return end
 already=true;begin(false)
end
function I.Replay() if read then begin(true) end end
function I.Active() return current~=nil or queued==true end
return I