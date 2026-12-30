--!nonstrict
-- All effects are client-only. Attribute ownership and boost expiry are set by the server.
local R=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local Run=game:GetService("RunService")
local me=Players.LocalPlayer
local P=require(script.Parent.PrismUI)
local C,V,F,O,S=Color3.fromHex,Vector3.new,CFrame.new,UDim2.fromOffset,UDim2.fromScale
local api={}
local gold=C("FFD25E")
local active,fxfolder,giant,avatarOwner,skyUser,rendered
local stages={}
local function block(parent,size,cf,color,shape)
 local p=Instance.new("Part");p.Size=size;p.CFrame=cf;p.Material=Enum.Material.Neon
 p.Color=color;p.Anchored=true;p.CastShadow=false;p.CanTouch=false;p.CanQuery=false;p.CanCollide=false
 p.Shape=shape or Enum.PartType.Block;p.Parent=parent;return p
end
local function spark(p)
 local e=Instance.new("ParticleEmitter")
 e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.SpreadAngle=Vector2.new(160,160)
 e.Color=ColorSequence.new(C("FFED9A"),C("FFA423"));e.Size=NumberSequence.new(.69,.09)
 e.Speed=NumberRange.new(12,21);e.Acceleration=V(0,-14,0);e.Lifetime=NumberRange.new(.85,1.3)
 e.LightEmission=.88;e.Enabled=false;e.Parent=p;return e
end
local function txt(par,text,size,bg)
 local t=Instance.new("TextLabel")
 t.Text=text;t.Size=S(1,1);t.TextScaled=true;t.TextWrapped=true
 t.Font=Enum.Font.GothamBlack;t.TextColor3=C("FFF3B5");t.BackgroundTransparency=if bg then .11 else 1
 t.BackgroundColor3=C("181F35");P.round(t,.2)
 local cap=Instance.new("UITextSizeConstraint");cap.MaxTextSize=size;cap.Parent=t
 t.Parent=par;return t
end
local function mark(p,text)
 local b=Instance.new("BillboardGui");b.Size=O(165,28);b.StudsOffset=V(0,3.8,0)
 b.MaxDistance=205;b.Adornee=p;b.Parent=p
 txt(b,text,16,true)
end
local animateStar
local function cloneAvatar(player)
 local char=player.Character
 local human=char and char:FindFirstChildOfClass("Humanoid")
 if not human or human.Health<=0 then return end
 local was=char.Archivable;char.Archivable=true
 local ok,m=pcall(function() return char:Clone() end)
 char.Archivable=was
 if not ok or not m then return end
 if human.RigType~=Enum.HumanoidRigType.R15 then
  m:Destroy()
  ok,m=pcall(function()
   return Players:CreateHumanoidModelFromDescriptionAsync(human:GetAppliedDescription(),Enum.HumanoidRigType.R15)
  end)
  if not ok then return end
  if player.Character~=char or R:GetAttribute("GiantUserId")~=player.UserId then m:Destroy();return end
 end
 local head,root,left,right=m:FindFirstChild("Head"),m:FindFirstChild("HumanoidRootPart"),m:FindFirstChild("LeftFoot"),m:FindFirstChild("RightFoot")
 if not (head and root and left and right and m:FindFirstChild("UpperTorso")) then m:Destroy();return end
 for _,d in m:GetDescendants() do
  if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("LayerCollector") or d:IsA("Tool")
   or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light")
   or d:IsA("Highlight") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Animator") then d:Destroy()
  elseif d:IsA("BasePart") then
   d.Anchored=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false;d.CastShadow=false;d.LocalTransparencyModifier=0
   d.Transparency=if d==root then 1 else 0
   if d.Material==Enum.Material.Neon then d.Material=Enum.Material.SmoothPlastic end
  elseif d:IsA("Humanoid") then
   d.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;d.EvaluateStateMachine=false
  end
 end
 m.Name="SkyStar";m.PrimaryPart=root;m:ScaleTo(26)
 -- Reset the animated pose, including accessory welds, before measuring soles.
 local pose={[root]=CFrame.lookAt(V(0,35,-290),V(0,35,0))}
 local joints,owners={},{}
 for _,j in m:GetDescendants() do
  if j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
   local a,b=j.Attachment0,j.Attachment1
   table.insert(joints,{Part0=a.Parent,Part1=b.Parent,C0=a.CFrame,C1=b.CFrame})
   j.Enabled=false
  elseif j:IsA("JointInstance") and j.Part0 and j.Part1 then
   table.insert(joints,j)
   if j:IsA("Motor6D") then j.Transform=F() end
  end
 end
 for _=1,16 do
  local changed=false
  for _,j in joints do
   local a,b=j.Part0,j.Part1
   if pose[b] and not pose[a] then
    pose[a]=pose[b]*j.C1*j.C0:Inverse();owners[a]=if a.Parent==m then a else owners[b] or b;changed=true
   elseif pose[a] and not pose[b] then
    pose[b]=pose[a]*j.C0*j.C1:Inverse();owners[b]=if b.Parent==m then b else owners[a] or a;changed=true
   end
  end
  if not changed then break end
 end
 if not (pose[left] and pose[right] and pose[head]) then m:Destroy();return end
 local function bottom(p)
  local cf=pose[p]
  return cf.Y-.5*(math.abs(cf.RightVector.Y)*p.Size.X+math.abs(cf.UpVector.Y)*p.Size.Y+math.abs(cf.LookVector.Y)*p.Size.Z)
 end
 local shift=V(0,-math.min(bottom(left),bottom(right)),0)
 local parts,frames,base,turn={},{},{},{}
 local function track(p,rotates)
  local i=#parts+1;parts[i]=p;base[i]=p.CFrame;turn[i]=rotates
 end
 for _,p in m:GetDescendants() do
  if not p:IsA("BasePart") then continue end
  if not pose[p] then p.Transparency=1;continue end
  p.CFrame=pose[p]+shift
  local owner=owners[p] or p
  if owner==head or owner==m.UpperTorso or owner.Name:match("Arm$") or owner.Name:match("Hand$") then track(p,owner==head) end
 end
 local radius=math.max(head.Size.X,head.Size.Z)*.62
 local node=head.CFrame*F(0,head.Size.Y*.54,0)
 local regalia=Instance.new("Folder");regalia.Name="CityRegalia";regalia.Parent=fxfolder
 m.Destroying:Once(function() regalia:Destroy() end)
 local function jewel(size,cf,color,shape)
  local p=block(regalia,size,cf,color,shape);p.Name="CityCrown";p.Material=Enum.Material.Metal;track(p,true)
 end
 for n=1,12 do
  local a=node*CFrame.Angles(0,n*math.pi/6,0)*F(0,0,-radius)
  jewel(V(.55,.21,.088)*radius,a,gold)
  if n%2==0 then
   jewel(V(.34,.34,.09)*radius,a*F(0,radius*.21,0)*CFrame.Angles(0,0,math.pi/4),gold)
   jewel(V(.13,.13,.13)*radius,a*F(0,radius*.46,0),C("FFF0A1"),Enum.PartType.Ball)
  end
 end
 local title=Instance.new("BillboardGui");title.Name="CityStarTitle";title.Adornee=head
 title.Size=O(247,29);title.MaxDistance=710;title.LightInfluence=0
 local pin=block(regalia,V(.1,.1,.1),F(head.Position+V(0,head.Size.Y*.54+radius*.55+15,0)),gold)
 pin.Transparency=1;pin.Name="TitlePin";title.Adornee=pin;title.Parent=pin
 txt(title,"👑 "..player.DisplayName.." • ЗВЕЗДА ГОРОДА",32,true).TextColor3=gold
 local outline=Instance.new("Highlight");outline.DepthMode=Enum.HighlightDepthMode.Occluded
 outline.FillTransparency=1;outline.OutlineTransparency=.35;outline.OutlineColor=gold;outline.Parent=m
 local neck=F(head.Position-V(0,head.Size.Y*.45,0))
 local inverse=neck:Inverse()
 animateStar=function(t)
  local lift=F(0,.42*math.sin(1.42*t),0)
  local gaze=lift*neck*CFrame.Angles(-.08+.012*math.sin(t),.21*math.sin(t*.36),0)*inverse
  for i,cf in base do frames[i]=(if turn[i] then gaze else lift)*cf end
  workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
 end
 m.Parent=fxfolder
 return m
end
local function cleanup(r)
 for p,old in r.tints do if p.Parent then p.Color=old end end
 for _,obj in r.created do obj:Destroy() end
 r.group:Destroy()
end
local function statue(r,player,base)
 local char=player.Character
 if not char then return end
 local before=char.Archivable;char.Archivable=true
 local m=char:Clone();char.Archivable=before
 if not m then return end
 for _,p in m:GetDescendants() do
  if p:IsA("BasePart") then
   p.Anchored=true;p.CastShadow=false;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   p.Material=Enum.Material.Metal;p.Color=gold;p.LocalTransparencyModifier=0
   if p:IsA("MeshPart") then p.TextureID="" end
  elseif p:IsA("SpecialMesh") then p.TextureId=""
  elseif p:IsA("LuaSourceContainer") or p:IsA("Tool") or p:IsA("Sound") or p:IsA("LayerCollector") or p:IsA("Decal") or p:IsA("Clothing") or p:IsA("ShirtGraphic") or p:IsA("SurfaceAppearance") or p:IsA("ParticleEmitter") or p:IsA("Trail") or p:IsA("Beam") or p:IsA("BodyColors") then p:Destroy()
  elseif p:IsA("Humanoid") then p.EvaluateStateMachine=false;p.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
 end
 m.Name="LegendStatue";m:ScaleTo(1.48)
 local b,size=m:GetBoundingBox();m:PivotTo(base*F(0,size.Y*.5,0)*CFrame.Angles(0,math.pi,0)*b:ToObjectSpace(m:GetPivot()))
 m.Parent=r.group
end
local function legendDisplay(r,player,cf)
 local base=cf*F(-36,1.08,30)
 local pad=block(r.group,V(19,.52,8),base,C("191823"));pad.Material=Enum.Material.Slate
 for _,i in {-1,1} do block(r.group,V(19,.1,.09),base*F(0,.27,i*3.93),gold) end
 block(r.group,V(4,1.4,4),base*F(7,.95,0),C("AA7B2A")).Material=Enum.Material.Metal
 statue(r,player,base*F(7,1.65,0))
 local src=R.CustomAssets.Upgrades.Cars:FindFirstChild("Car_3")
 if not src then return end
 local car=src:Clone();car.Name="LegendGT"
 car:ScaleTo(car:GetScale()*12.6/math.max(car:GetExtentsSize().Z,car:GetExtentsSize().X))
 for _,p in car:GetDescendants() do
  if p:IsA("BasePart") then
   p.Anchored=true;p.CastShadow=false;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   if p.Material~=Enum.Material.Glass and p.Material~=Enum.Material.Neon and not p.Name:lower():find("wheel") and not p.Name:lower():find("tire") then
    p.Material=Enum.Material.Metal;p.Color=gold
    if p:IsA("MeshPart") then p.TextureID="" end
   end
  elseif p:IsA("SurfaceAppearance") or p:IsA("LuaSourceContainer") then p:Destroy() end
 end
 local b,sz=car:GetBoundingBox()
 car:PivotTo(base*F(-2.2,.27+sz.Y/2,0)*CFrame.Angles(0,if sz.X<sz.Z then math.pi/2 else 0,0)*b:ToObjectSpace(car:GetPivot()))
 car.Parent=r.group
 local gl=spark(pad);gl.Speed=NumberRange.new(1,3);gl.Acceleration=V(0,1,0);gl.Rate=6;gl.Enabled=true
end
local function apply(plot,player,vip,mega,stage,plaque,legend)
 local r={group=Instance.new("Folder"),created={},tints={},plaque=plaque,player=player,vip=vip,mega=mega,stage=stage,rays={},sparks={}}
 r.group.Name="Perks_"..plot.Name;r.group.Parent=fxfolder
 r.legend=legend;r.character=player.Character
 if legend then legendDisplay(r,player,plot:GetAttribute("YardOrigin") or plot:GetPivot()) end
 if vip then
  local title=plaque and plaque:FindFirstChild("OwnerNameLabel",true)
  if title then
   local border=Instance.new("UIStroke")
   border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;border.Color=gold;border.Thickness=5;border.Parent=title
   local tag=txt(title,"VIP",40,true);tag.Size=S(.18,.58);tag.Position=S(-.195,.19);tag.ZIndex=title.ZIndex+1
   table.insert(r.created,border);table.insert(r.created,tag)
  end
  local head=player.Character and player.Character:FindFirstChild("Head")
  if head then
   local b=Instance.new("BillboardGui");b.Name="VIPLabel";b.Size=O(195,25);b.MaxDistance=105;b.StudsOffset=V(0,3.45,0);b.Adornee=head;b.Parent=r.group
   txt(b,"[👑 VIP] "..player.DisplayName,17,true).TextColor3=gold;r.head=head
   local crown=Instance.new("Model");crown.Name="VIPCrown";crown.Parent=r.group
   for i=1,14 do
    local h=if i%2==0 then .65 else .3
    block(crown,V(.34,h,.12),CFrame.Angles(0,i*math.pi/7,0)*F(0,h*.5,-.69),gold).Material=Enum.Material.Metal
   end
   crown.WorldPivot=F();r.crown=crown
  end
 end
 if not mega or not stage then return r end
 local cf=plot:GetAttribute("YardOrigin") or plot:GetPivot()
 local stageCF,size=stage:GetBoundingBox()
 for _,p in stage:GetDescendants() do
  if p:IsA("BasePart") and p.Transparency<.9 and (p.Material==Enum.Material.Neon or p.Name:lower():find("truss")) then
   r.tints[p]=p.Color;p.Color=if p.Material==Enum.Material.Neon and p.Color.B>p.Color.R then C("A1F4FF") else gold
  end
 end
 local env=R:FindFirstChild("CustomAssets")
 local template=env and env:FindFirstChild("Environment") and env.Environment:FindFirstChild("Airship")
 if template and template:IsA("Model") then
  local air=template:Clone();air.Name="GoldenAirship"
  for _,p in air:GetDescendants() do
   if p:IsA("BasePart") then
    p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
    p.Color=if p.Color.R+p.Color.G+p.Color.B<.65 then C("231B23") else (if p.Name=="Livery" then C("805219") else C("DBA644"))
    p.Material=Enum.Material.Metal
    if p:IsA("MeshPart") then p.TextureID="" end
   elseif p:IsA("SurfaceAppearance") or p:IsA("Decal") or p:IsA("LayerCollector") then p:Destroy() end
  end
  air:ScaleTo(air:GetScale()*31/air:GetExtentsSize().X)
  local b,sz=air:GetBoundingBox()
  for _,dir in {-1,1} do
   local board=block(air,V(18,3,.18),b*F(0,0,dir*(sz.Z*.5+.03))*CFrame.Angles(0,dir==1 and math.pi or 0,0),C("211D2C"))
   board.Material=Enum.Material.SmoothPlastic
   local side=Instance.new("SurfaceGui");side.Face=Enum.NormalId.Front;side.CanvasSize=Vector2.new(900,150);side.LightInfluence=0;side.Parent=board
   txt(side,"★ "..player.DisplayName,108,false)
  end
  local offset=b:ToObjectSpace(air:GetPivot())
  local function fly(t)
   local a=t*.064
   air:PivotTo(cf*F(math.sin(a)*23,69+math.sin(2*a)*1.3,-82+10*math.cos(a))*CFrame.Angles(0,a,0)*offset)
  end
  fly(workspace:GetServerTimeNow());air.Parent=r.group;r.fly=fly
 end
 for _,sign in {-1,1} do
  local lens=block(r.group,V(.56,.56,.56),stageCF*F(sign*size.X*.43,size.Y*.44,0),gold,Enum.PartType.Ball)
  table.insert(r.sparks,spark(lens))
  local a=Instance.new("Attachment");a.Parent=lens
  for i=1,3 do
   local b=Instance.new("Attachment");b.Position=V(-sign*i*5,12,25);b.Parent=lens
   local beam=Instance.new("Beam");beam.Width0=.18;beam.Width1=.6;beam.LightEmission=.96;beam.FaceCamera=true
   beam.Attachment0=a;beam.Attachment1=b;beam.Color=ColorSequence.new(Color3.fromHSV(i/4,.9,1));beam.Enabled=false;beam.Parent=lens
   table.insert(r.rays,beam)
  end
 end
 return r
end
local function update()
 local now=workspace:GetServerTimeNow()
 local sky=if (R:GetAttribute("GiantUntil") or 0)>now then R:GetAttribute("GiantUserId") else nil
 local giantPlayer=sky and Players:GetPlayerByUserId(sky)
 if giant and (not giantPlayer or avatarOwner~=giantPlayer.Character) then animateStar=nil;giant:Destroy();giant=nil;avatarOwner=nil end
 if giantPlayer and not giant then giant=cloneAvatar(giantPlayer);avatarOwner=giantPlayer.Character end
 local plots=workspace:FindFirstChild("Plots")
 if not plots then return end
 for p,r in stages do if p.Parent~=plots then cleanup(r);stages[p]=nil end end
 for _,plot in plots:GetChildren() do
  local owner=plot:GetAttribute("OwnerUserId")
  local player=owner and Players:GetPlayerByUserId(owner)
  local legend=player and player:GetAttribute("Legend")==true
  local vip=player and player:GetAttribute("VIP")==true
  local mega=player and player:GetAttribute("MegaArena")==true
  local head=vip and player.Character and player.Character:FindFirstChild("Head")
  local stage=plot:FindFirstChild("InstalledStage")
  local plaque=plot:FindFirstChild("EntranceMosaicPlaque")
  local r=stages[plot]
  if r and (r.player~=player or r.legend~=legend or r.character~=player.Character or r.stage~=stage or r.plaque~=plaque or r.vip~=vip or r.mega~=mega or (vip and head~=r.head)) then cleanup(r);r=nil;stages[plot]=nil end
  if (vip or mega or legend) and not r then r=apply(plot,player,vip,mega,stage,plaque,legend);stages[plot]=r end
  if r and mega then
   local camera=workspace.CurrentCamera
   local live=plot:GetAttribute("IsConcertActive") and camera and (camera.CFrame.Position-plot:GetPivot().Position).Magnitude<160
   for i,ray in r.rays do
    ray.Enabled=live==true
    if live and not Gui.ReducedMotionEnabled then ray.Color=ColorSequence.new(Color3.fromHSV((i/6+now*.1)%1,.74,1)) end
   end
   if live and now>(r.next or 0) and not Gui.ReducedMotionEnabled then
    for _,e in r.sparks do e:Emit(25) end;r.next=now+3.5
   end
  end
 end
end
function api.Init(get,open)
 if active then return end
 active=true
 fxfolder=Instance.new("Folder");fxfolder.Name="ConcertPerks";fxfolder.Parent=workspace
 local pg=me:WaitForChild("PlayerGui")
 local sg=Instance.new("ScreenGui");sg.Name="FestivalMessages";sg.ResetOnSpawn=false;sg.DisplayOrder=174;sg.Parent=pg
 local notice=txt(sg,"",18,true);notice.AnchorPoint=Vector2.new(.5,0);notice.Position=S(.5,.16);notice.Size=UDim2.new(.67,0,0,48);notice.Visible=false;notice.ZIndex=4
 local rain={}
 local phase=0
 local acc=0
 Run.Heartbeat:Connect(function(dt)
  for _,r in stages do
   if r.crown and r.head.Parent then r.crown:PivotTo(r.head.CFrame*F(0,1.24,0)) end
  end
  acc+=dt;if acc<.05 then return end;phase+=acc;acc=0
  if animateStar and not Gui.ReducedMotionEnabled then animateStar(phase) end
  local cam=workspace.CurrentCamera
  local raining=(R:GetAttribute("ServerHypeUntil") or 0)>workspace:GetServerTimeNow() and cam and cam.CFrame.Position.Magnitude<210 and not Gui.ReducedMotionEnabled
  if raining and #rain==0 then
   for i=1,55 do
    local p=block(fxfolder,V(2.4,.08,1.15),F(0,35,0),gold);p.Name="GoldenBill";p.Material=Enum.Material.Metal
    for _,face in {Enum.NormalId.Top,Enum.NormalId.Bottom} do
     local board=Instance.new("SurfaceGui");board.Face=face;board.CanvasSize=Vector2.new(120,58);board.Parent=p
     local t=txt(board,"✦  $  ✦",48,false);t.TextColor3=C("704114")
    end
    rain[i]=p
   end
  elseif not raining and #rain>0 then for _,p in rain do p:Destroy() end;table.clear(rain) end
  for i,p in rain do p.CFrame=F(math.sin(i*7)*35+math.sin(phase+i)*2,2+(i*17-phase*8)%42,math.cos(i*13)*49)*CFrame.Angles(i+phase*2,i*.32+phase,.4) end
  if Gui.ReducedMotionEnabled then return end
  for _,r in stages do if r.fly then r.fly(workspace:GetServerTimeNow()) end end
 end)
 local tick=0
 local function notify(msg)
  tick+=1;local token=tick
  notice.Text=tostring(msg);notice.Visible=true
  task.delay(3.2,function() if tick==token then notice.Visible=false end end)
 end
 task.spawn(function()
  local remote=R:WaitForChild("FestivalNotice",25)
  if remote and remote:IsA("RemoteEvent") then remote.OnClientEvent:Connect(notify) end
 end)
 local timers=txt(sg,"",14,true);timers.Position=UDim2.new(1,-12,0,6);timers.AnchorPoint=Vector2.new(1,0)
 timers.Size=O(155,35);timers.Visible=false
 local banner=Instance.new("TextButton");banner.Name="FirstStage";banner.AnchorPoint=Vector2.new(1,.5);banner.Position=UDim2.new(1,-16,.6,0)
 banner.Size=O(145,62);banner.Text="";banner.Visible=false;P.tile(banner,"XP");P.round(banner,.2);P.spring(banner);banner.Parent=sg
 P.icon(banner,"Daily",O(3,8),O(46,46),nil)
 local promo=txt(banner,"Первая сцена\nПодробнее",14,false);promo.Size=O(88,52);promo.Position=O(49,4)
 local dismissed=false
 local x=Instance.new("TextButton");x.Name="Dismiss";x.Text="×";x.TextSize=23;x.Font=Enum.Font.GothamBlack;x.TextColor3=Color3.new(1,1,1)
 x.Size=O(29,29);x.AnchorPoint=Vector2.new(.5,.5);x.Position=S(.97,.03);x.BackgroundColor3=C("B03F63");x.ZIndex=2
 P.round(x,.5);P.spring(x);x.Parent=banner
 x.Activated:Connect(function() dismissed=true;banner.Visible=false end)
 banner.Activated:Connect(function() if not dismissed then banner.Visible=false;open() end end)
 while sg.Parent do
  local s=get and get()
  local now=workspace:GetServerTimeNow()
  local clear=not pg:GetAttribute("FestivalModal") and workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X>=900
  local live=false
  for plot,r in stages do if r.player==me then live=plot:GetAttribute("IsConcertActive");break end end
  local plots=workspace:FindFirstChild("Plots")
  if plots then
   for _,plot in plots:GetChildren() do if plot:GetAttribute("OwnerUserId")==me.UserId then live=plot:GetAttribute("IsConcertActive");break end end
  end
  banner.Visible=clear and not live and not dismissed and s~=nil and not s.StarterPurchased and (s.OnboardingStep or 0)>=4 and (s.Upgrades and s.Upgrades.Stage or 1)<=3
  local list={}
  for _,pair in {{"CashBoostUntil","Кэш ×2"},{"StreamsBoostUntil","Стримы ×2"},{"AllBoostUntil","Всё ×2"},{"ServerHypeUntil","Хайп ×2"},{"GiantUntil","Гигант"}} do
   local remain=math.ceil((me:GetAttribute(pair[1]) or R:GetAttribute(pair[1]) or 0)-now)
   if remain>0 then table.insert(list,string.format("%s  %d:%02d",pair[2],math.floor(remain/60),remain%60)) end
  end
  timers.Text=table.concat(list,"\n");timers.Size=O(142,#list*19+8)
  timers.Visible=not pg:GetAttribute("FestivalModal") and #list>0 and not live
  update()
  task.wait(.75)
 end
end
return api
