--!nonstrict
-- Local presentation only: economy, hit detection, build occupancy and server transforms remain authoritative.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Workspace=game:GetService("Workspace")
local Audio=require(script.Parent.AudioController)
local Juice={}
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local gold,mint=Color3.fromHex("FFDC76"),Color3.fromHex("55F7DA")
local me=Players.LocalPlayer
local active,tracked={},{}
local signatures,owner={},nil
local folder,conn
local function plotOf(obj)
 local plots=Workspace:FindFirstChild("Plots")
 local p=obj
 while p and p.Parent~=plots do p=p.Parent end
 return p
end
local function myPlot()
 local plots=Workspace:FindFirstChild("Plots")
 if plots then for _,p in plots:GetChildren() do if p:GetAttribute("OwnerUserId")==me.UserId then return p end end end
end
local function near(pos)
 local camera=Workspace.CurrentCamera
 return camera and (camera.CFrame.Position-pos).Magnitude<160
end
local function anchor()
 if folder and folder.Parent then return folder end
 folder=Instance.new("Folder");folder.Name="CelebaClientJuice";folder.Parent=Workspace
 return folder
end
local function fxAt(pos)
 local p=Instance.new("Part")
 p.Name="JuiceOrigin";p.Size=V(.1,.1,.1);p.Transparency=1;p.Anchored=true
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CFrame=F(pos);p.Parent=anchor()
 return p
end
local function spark(pos,cash)
 local p=fxAt(pos)
 local emit=Instance.new("ParticleEmitter")
 emit.Enabled=false;emit.Texture="rbxasset://textures/particles/sparkles_main.dds"
 emit.Color=ColorSequence.new(gold,mint);emit.LightEmission=.9
 emit.Lifetime=NumberRange.new(.35,.8);emit.Speed=NumberRange.new(5,9)
 emit.Drag=4;emit.Acceleration=V(0,-6,0)
 emit.SpreadAngle=Vector2.new(180,180)
 emit.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,0)})
 emit.Parent=p;emit:Emit(if cash then 26 else 22)
 game:GetService("Debris"):AddItem(p,1.3)
end
local function finish(a)
 if a.proxy then a.proxy:Destroy() end
 for p,alpha in a.hidden do if p.Parent then p.LocalTransparencyModifier=alpha end end
 if a.model then active[a.model]=nil end
end
local function pop(model)
 local home=model:GetPivot()
 if not near(home.Position) then return end
 spark(home.Position+V(0,.5,0),false)
 if model.Parent and model.Parent.Name=="VenueExtras" then Audio.PlaySfx("BuyUpgrade") end
 local pieces={}
 for _,p in model:GetDescendants() do
  if p:IsA("BasePart") and p.Transparency<.99 then table.insert(pieces,p) end
 end
 -- Avoid duplicating very large arenas. Their installation still gets the local burst.
 if #pieces==0 or #pieces>350 then return end
 local count=0;for _ in active do count+=1 end
 if count>=3 then return end
 local proxy=Instance.new("Model")
 proxy.Name="UpgradePreviewOnly"
 local hidden={}
 for _,p in pieces do
  if p.Archivable then
   local c=p:Clone()
   for _,d in c:GetChildren() do
    if not (d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") or d:IsA("DataModelMesh")) then d:Destroy() end
   end
   c.Anchored=true;c.CanCollide=false;c.CanQuery=false;c.CanTouch=false
   c.Parent=proxy;hidden[p]=p.LocalTransparencyModifier;p.LocalTransparencyModifier=1
  end
 end
 proxy.WorldPivot=home
 proxy.Parent=anchor()
 active[model]={model=model,home=home,proxy=proxy,hidden=hidden,start=os.clock()}
end
local function record(model,kind,plot)
 if tracked[model] then return end
 local base=model:GetPivot()
 if kind=="Promo" then base=model:GetBoundingBox() end
 local parts={}
 if kind~="Hub" then
  for _,p in model:GetDescendants() do
   if p:IsA("BasePart") then
    local name=p.Name
    if (kind=="AirDancer" and ({Nylon=true,Eye=true,Pupil=true,Ribbon=true,Smile=true,Tuft=true})[name])
      or (kind=="Boombox" and (name=="Cone" or name=="Meter"))
      or (kind=="Art" and name=="Vinyl")
      or (kind=="Sound" and (name=="Cone" or name=="Driver" or name=="Diffuser")) then
     table.insert(parts,{part=p,cf=base:ToObjectSpace(p.CFrame),size=p.Size,color=p.Color})
    end
   end
  end
 end
 local record={model=model,kind=kind,plot=plot,base=base,parts=parts,animated=false}
 if kind=="Hub" then
  local fx=fxAt(base.Position)
  local emit=Instance.new("ParticleEmitter")
  emit.Enabled=false;emit.Texture="rbxasset://textures/particles/sparkles_main.dds";emit.Rate=5
  emit.Color=ColorSequence.new(mint,gold);emit.LightEmission=.8;emit.Speed=NumberRange.new(1,2)
  emit.Lifetime=NumberRange.new(.7,1.3);emit.SpreadAngle=Vector2.new(25,25);emit.Parent=fx
  record.fx=fx;record.emit=emit
 elseif kind=="Promo" then
  local fx=fxAt(base.Position);local light=Instance.new("PointLight")
  light.Enabled=false;light.Range=10;light.Brightness=2.2;light.Color=Color3.fromRGB(228,245,255);light.Parent=fx
  record.fx=fx;record.light=light
 end
 tracked[model]=record
end
-- The normal StageEffects rig owns the crown pivot and hit-triggered emitters.
-- These local bursts work even if nobody is hitting keys.
local epochs={}
local function bindEpoch(plot,stage)
 local e={plot=plot,lasers={},shards={},sky={},nextBurst=0,n=0}
 epochs[stage]=e
 if (plot:GetAttribute("StageLevel") or 0)<12 then return end
 for _,d in stage:GetDescendants() do
  if d.Name=="GalaxyRay" and d:IsA("Beam") then table.insert(e.lasers,d)
  elseif d.Name=="LevitatingShard" and d:IsA("BasePart") then table.insert(e.shards,{d,d.CFrame})
  elseif d.Name=="FireworkPod" and d:IsA("BasePart") and stage:FindFirstChild("OrbitCrown") then
   local mount=Instance.new("Attachment");mount.Position=V(0,8+3*(#e.sky%3),0);mount.Parent=d
   local fx=Instance.new("ParticleEmitter");fx.Name="Starburst";fx.Enabled=false;fx.Rate=0
   fx.SpreadAngle=Vector2.new(180,180);fx.Speed=NumberRange.new(13,18);fx.LightEmission=1;fx.LightInfluence=0
   fx.Color=ColorSequence.new(if #e.sky%2==0 then mint else Color3.fromHex("F07FFF"),gold)
   fx.Texture="rbxasset://textures/particles/sparkles_main.dds";fx.Lifetime=NumberRange.new(1.05,1.52)
   fx.Size=NumberSequence.new(.96,.04);fx.Acceleration=V(0,-11,0);fx.Drag=.65;fx.Parent=mount
   table.insert(e.sky,fx)
  end
 end
end
local function animateEpochs(t)
 local motion=not game:GetService("GuiService").ReducedMotionEnabled and not Workspace:GetAttribute("LightMode")
 for model,e in epochs do
  if not model.Parent then epochs[model]=nil;continue end
  local visible=motion and near(model:GetPivot().Position)
  local live=visible and e.plot:GetAttribute("IsConcertActive")==true
  if e.live~=live then
   for _,beam in e.lasers do beam.Enabled=live end
   e.live=live
  end
  if visible then
   for i,r in e.shards do r[1].CFrame=(r[2]+V(0,math.sin(t*2+i)*.84,0))*A(0,t*.53,0) end
  end
  if live and #e.sky>0 and t>=e.nextBurst then
   e.n=(e.n+5)%#e.sky;e.nextBurst=t+.51
   e.sky[e.n+1]:Emit(38)
  end
 end
end
local function scan()
 local plot=myPlot()
 local nextSignatures={}
 local same=owner~=nil and owner==plot
 local plots=Workspace:FindFirstChild("Plots")
 if plots then
  for _,p in plots:GetChildren() do
   local extras=p:FindFirstChild("VenueExtras")
   if extras then
    for _,m in extras:GetChildren() do
     if m:IsA("Model") then
      local kind=m.Name
      if kind=="AirDancer" or kind=="Boombox" or kind=="Art" then record(m,kind,p) end
      if kind=="PressWalk" then record(m,"Promo",p) end
      if p==plot and kind~="PressWalk" then
       local q=m:GetPivot().Position
       local key=kind..":"..tostring(Vector3.new(math.round(q.X*10),math.round(q.Y*10),math.round(q.Z*10)))..":"..tostring(m:GetPivot().LookVector)
       nextSignatures[key]=true
       if same and not signatures[key] then pop(m) end
      end
     end
    end
   end
   for _,m in p:GetChildren() do
    if m:IsA("Model") then
     local key=m:GetAttribute("AssetKey")
     if key then
      if m.Name=="InstalledMicSound" then record(m,"Sound",p) end
      if m.Name=="InstalledStage" and not epochs[m] then bindEpoch(p,m) end
      if p==plot then
       local sig=m.Name..":"..tostring(key)
       nextSignatures[sig]=true
       if same and not signatures[sig] then pop(m) end
      end
     end
    end
   end
  end
 end
 owner=plot;signatures=nextSignatures
end
local function restore(a)
 if a.emit then a.emit.Enabled=false end
 if a.light then a.light.Enabled=false end
 if not a.animated then return end
 if a.kind=="Hub" then a.model:PivotTo(a.base)
 else for _,r in a.parts do local p=r.part
  if p.Parent then
   if not p.CanCollide or a.kind=="Art" then p.CFrame=a.base*r.cf; p.Size=r.size end
   p.Color=r.color
  end
 end end
 a.animated=false
end
local function animate(a,t)
 local model=a.model
 if active[model] or not near(a.base.Position) then restore(a);return end
 local kind=a.kind
 a.animated=true
 if kind=="Promo" then
  local artists=a.plot:FindFirstChild("StageArtists")
  local model=nil
  if artists then for _,m in artists:GetChildren() do if m:GetAttribute("ArtistMode")=="Promo" and m:GetAttribute("VisibleOnStage")==true then model=m;break end end end
  if model and model:IsA("Model") then
   a.fx.Position=model:GetPivot().Position+V(0,1.8,0)
   a.light.Enabled=t%2.1<.08
  else a.light.Enabled=false end
  return
 end
 if kind=="Hub" then
  a.emit.Enabled=true
  a.fx.Position=a.base.Position
  -- Floating displays are purely decorative, no triggers attached.
  model:PivotTo(a.base*F(0,math.sin(t*2.2)*.45,0)*A(0,t*.32,0))
  return
 end
 local live=a.plot and a.plot:GetAttribute("IsConcertActive")==true
 local pulse=math.sin(t*(if live then 9 else 4))
 for _,r in a.parts do
  local p,cf=r.part,r.cf
  if not p.Parent then continue end
  if kind=="AirDancer" and not p.CanCollide then
   local h=math.max(0,cf.Position.Y-1)
   local off=math.sin(t*3-h*.65)*h*.095
   local arm=math.sin(t*4.5-h)*math.abs(cf.Position.X)*.13
   p.CFrame=a.base*F(off,arm,0)*cf*A(0,0,math.sin(t*3-h*.65)*.11)
  elseif kind=="Art" then
   -- Keep the collision-bearing disc's geometry stationary; its circular face
   -- can rotate about its own cylinder axis without changing the collider.
   p.CFrame=a.base*cf*A(t*.8,0,0)
  else
   if not p.CanCollide then
    p.Size=r.size*(1+(if live then .075 else .035)*pulse)
   end
   p.Color=r.color:Lerp(mint,math.max(0,pulse)*(if live then .3 else .13))
  end
 end
end
function Juice.Cash(amount,cashCard,display)
 if amount<=0 then return end
 local plot=myPlot()
 if plot then
  local promo=plot:FindFirstChild("InstalledPromo")
  local node=promo and promo:FindFirstChild("CashAnchor",true)
  local pos=if node and node:IsA("Attachment") then node.WorldPosition else plot:GetPivot().Position
  local origin=plot:GetAttribute("YardOrigin")
  if not node and typeof(origin)=="CFrame" then pos=(origin*F(-15,3.8,35)).Position end
  if near(pos) then
   spark(pos,true)
   local p=fxAt(pos+V(0,1.2,0))
   local gui=Instance.new("BillboardGui");gui.Size=UDim2.fromOffset(180,65);gui.AlwaysOnTop=true;gui.Parent=p
   local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
   label.Text=display or "+$"..amount;label.TextColor3=gold;label.TextStrokeTransparency=.22
   label.TextScaled=true;label.Font=Enum.Font.GothamBlack;label.Parent=gui
   Tween:Create(p,TweenInfo.new(.85),{Position=p.Position+V(0,3.5,0)}):Play()
   Tween:Create(label,TweenInfo.new(.85),{TextTransparency=1,TextStrokeTransparency=1}):Play()
   game:GetService("Debris"):AddItem(p,1)
  end
 end
 if cashCard and not cashCard:FindFirstChild("CashJuice") then
  local stroke=Instance.new("UIStroke")
  stroke.Name="CashJuice";stroke.Color=mint;stroke.Thickness=3;stroke.Transparency=.05;stroke.Parent=cashCard
  Tween:Create(stroke,TweenInfo.new(.8),{Transparency=1}):Play()
  local s=cashCard:FindFirstChildOfClass("UIScale")
  if not s then s=Instance.new("UIScale");s.Parent=cashCard end
  if math.abs(s.Scale-1)<.01 then Tween:Create(s,TweenInfo.new(.14,Enum.EasingStyle.Back,Enum.EasingDirection.Out,0,true),{Scale=1.07}):Play() end
  game:GetService("Debris"):AddItem(stroke,.85)
 end
end
-- Used by the artist controller, so no second loop competes for rig ownership.
-- Only walk onto an explicitly named catwalk with a continuous, level path.
local runways=setmetatable({},{__mode="k"})
function Juice.StageTravel(plot,base,fever,t)
 if not plot or not fever then return 0 end
 local entry=runways[plot]
 if not entry or os.clock()-entry.time>1 then
  local span=0
  local deck=plot:FindFirstChild("InstalledStage")
  if deck then
   for _,p in deck:GetDescendants() do
    if p:IsA("BasePart") and (p.Name=="Catwalk" or p.Name=="RunwayDeck" or p.Name=="CatwalkDeck") then
     local point=base:PointToObjectSpace(p.Position)
     local far=base:PointToObjectSpace(p.Position+base.LookVector*(p.Size.Z*.5))
     if math.abs(point.X)<p.Size.X*.5 and math.abs(point.Y)<7 then
      span=math.max(span,math.clamp(-far.Z-1.6,0,45))
     end
    end
   end
  end
  entry={time=os.clock(),span=span};runways[plot]=entry
 end
 return entry.span*(.5-.5*math.cos(t*1.7))
end
function Juice.Start()
 if conn then return end
 scan()
 local function consider(d)
  if d:IsA("Model") and d:GetAttribute("HubFloat")==true then record(d,"Hub",nil) end
 end
 local city=Workspace:FindFirstChild("CelebaCityDecor")
 local hub=city and city:FindFirstChild("PlazaHub")
 if hub then for _,d in hub:GetDescendants() do consider(d) end end
 Workspace.DescendantAdded:Connect(function(d) if d:IsA("Model") then task.defer(consider,d) end end)
 local interval,nextScan=0,0
 conn=Run.Heartbeat:Connect(function(dt)
  local t=os.clock();interval+=dt
  if t>=nextScan then nextScan=t+.45;scan() end
  for model,a in active do
   local u=(t-a.start)/.38
   if not model.Parent or u>=1 then finish(a)
   else
    local v=Tween:GetValue(math.clamp(u,0,1),Enum.EasingStyle.Back,Enum.EasingDirection.Out)
    a.proxy:ScaleTo(math.max(.12,.72+.28*v))
    a.proxy:PivotTo(a.home*F(0,-1.2*(1-v),0))
   end
  end
  if interval<1/24 then return end;interval=0
  animateEpochs(t)
  for model,a in tracked do
   if not model.Parent then if a.fx then a.fx:Destroy() end;tracked[model]=nil else animate(a,t) end
  end
 end)
end
return Juice
