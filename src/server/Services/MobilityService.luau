-- Server owns flight, validates inventory, never accepts client transforms.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Data=require(script.Parent.DataService)
local M={ObbyNotice=nil :: ((Player)->())?}
local riders:{[Player]:any}={}
local remote

local function inventory(pl)
 local s=Data.GetSession(pl)
 local p=s and s.Profile
 local passes=p and p.Passes or {}
 local board=passes.Skateboard==true or (p~=nil and p.SkateOwned==true)
 local expires=p and p.SpeedBoostUntil or 0
 return board,passes.MagicCarpet==true,expires,if p and p.Boosts.All>os.time() then 32 else (board or passes.VIP or expires>os.time()) and 24 or 16
end

local function release(r)
 local pl,h,root=r.player,r.h,r.root
 if r.prop then r.prop:Destroy(); r.prop=nil end
 if r.motor then
  r.motor:Destroy(); r.turn:Destroy(); r.mount:Destroy()
  r.motor=nil
  if root.Parent and not root.Anchored then
   root.AssemblyLinearVelocity=Vector3.zero
   root.AssemblyAngularVelocity=Vector3.zero
   if root:CanSetNetworkOwnership() then root:SetNetworkOwnershipAuto() end
  end
  h.PlatformStand=false
  h.AutoRotate=r.rotate
  if h.Health>0 then h:ChangeState(Enum.HumanoidStateType.GettingUp) end
 elseif r.mode=="Skate" then
  h.HipHeight=r.hip
  h.JumpPower=r.jump
  h.UseJumpPower=r.power
 end
 r.mode="Walk"
 r.land=nil
 pl:SetAttribute("MobilityMode","Walk")
 h.WalkSpeed=r.speed
end

local function shoe(r,foot)
 local a=Instance.new("Attachment")
 a.Position=Vector3.new(0,-foot.Size.Y*.42,.23)
 a.Parent=foot
 local b=a:Clone()
 b.Position+=Vector3.new(0,.15,0)
 b.Parent=foot
 local t=Instance.new("Trail")
 t.Attachment0=a; t.Attachment1=b
 t.Color=ColorSequence.new(Color3.fromRGB(66,255,215),Color3.fromRGB(136,122,255))
 t.Transparency=NumberSequence.new(.35,1)
 t.LightEmission=.8; t.Lifetime=.19; t.Enabled=false; t.Parent=foot
 table.insert(r.trails,t)
end

local function bind(pl,h,root)
 local r={player=pl,h=h,root=root,mode="Walk",speed=16,trails={},nextToggle=0}
 riders[pl]=r
 pl:SetAttribute("MobilityMode","Walk")
 for _,side in {"Left","Right"} do
  local foot=h.Parent:FindFirstChild(side.."Foot") or h.Parent:FindFirstChild(side.." Leg")
  if foot then shoe(r,foot) end
 end
end

local function weld(root,part,spin)
 local j=Instance.new(spin and "Motor6D" or "WeldConstraint")
 if spin then
  j.Name="PulseWheel"
  j.C0=root.CFrame:ToObjectSpace(part.CFrame)
 end
 j.Part0=root; j.Part1=part; j.Parent=part
end

local function equip(r,mode)
 local h,root=r.h,r.root
 local skate=mode=="Skate"
 local assets=RS:FindFirstChild("CustomAssets")
 local hub=assets and assets:FindFirstChild("Hub")
 local template=hub and hub:FindFirstChild(skate and "PulseSkate" or "PulseCarpet")
 if not template or not root:CanSetNetworkOwnership() then return end
 local prop=template:Clone()
 prop.Name="PulseRide"
 local drop=h.HipHeight+root.Size.Y/2
 if h.RigType==Enum.HumanoidRigType.R6 then drop+=h.Parent["Left Leg"].Size.Y end
 prop:PivotTo(root.CFrame*CFrame.new(0,-drop-(skate and .24 or .10),0))
 local first
 for _,part in prop:GetDescendants() do
  if part:IsA("BasePart") then
   part.Anchored=false; part.Massless=true; part.CanCollide=false; part.CanQuery=false; part.CanTouch=false
   weld(root,part,skate and part.Name=="Wheel")
   first=first or part
  end
 end
 if not first then prop:Destroy(); return end
 local sparks=Instance.new("Sparkles")
 sparks.SparkleColor=Color3.fromRGB(73,245,255); sparks.Enabled=not skate
 sparks.Parent=first
 r.sparks=sparks
 prop.Parent=h.Parent
 r.prop=prop
 if skate then
  r.hip=h.HipHeight; r.jump=h.JumpPower; r.power=h.UseJumpPower
  h.HipHeight+=.55
  h.UseJumpPower=true; h.JumpPower=58; h.WalkSpeed=32
 else
  root:SetNetworkOwner(nil)
  r.rotate=h.AutoRotate
  h.AutoRotate=false; h.PlatformStand=true
  root.AssemblyAngularVelocity=Vector3.zero
  root.AssemblyLinearVelocity=Vector3.zero
  local mount=Instance.new("Attachment")
  mount.Name="FlightRig"; mount.Parent=root
  local v=Instance.new("LinearVelocity")
  v.Attachment0=mount; v.RelativeTo=Enum.ActuatorRelativeTo.World
  v.MaxForce=root.AssemblyMass*(workspace.Gravity+600)
  v.VectorVelocity=Vector3.zero; v.Parent=root
  local turn=Instance.new("AlignOrientation")
  turn.Mode=Enum.OrientationAlignmentMode.OneAttachment; turn.Attachment0=mount
  turn.MaxTorque=50000; turn.MaxAngularVelocity=9; turn.Responsiveness=19
  turn.CFrame=CFrame.Angles(0,math.rad(root.Orientation.Y),0)
  turn.Parent=root
  r.mount=mount; r.motor=v; r.turn=turn
  r.velocity=Vector3.zero; r.input=Vector3.zero; r.stamp=0
  r.floor=math.max(3,drop+.65)
  r.params=RaycastParams.new()
  r.params.RespectCanCollide=true; r.params.FilterType=Enum.RaycastFilterType.Exclude
  r.params.FilterDescendantsInstances={h.Parent}
 end
 r.mode=mode; r.player:SetAttribute("MobilityMode",mode)
end

local function command(pl,action,dir)
 if pl:GetAttribute("ObbyRunning") then
  local rider=riders[pl]
  if rider and (action=="Skate" or action=="Carpet") and M.ObbyNotice and os.clock()>=(rider.nextObbyNotice or 0) then
   rider.nextObbyNotice=os.clock()+2
   M.ObbyNotice(pl)
  end
  return
 end
 local r=riders[pl]
 if not r or r.h.Health<=0 or r.h.Parent~=pl.Character or r.root.Anchored or r.land then return end
 local now=os.clock()
 if action=="Input" then
  if not r.motor or now-r.stamp<.032 or typeof(dir)~="Vector3" or not (dir.Magnitude<=1.01) then return end
  r.input=dir.Magnitude>1 and dir.Unit or dir; r.stamp=now
  return
 end
 if now<r.nextToggle or (action~="Skate" and action~="Carpet") then return end
 r.nextToggle=now+.35
 if r.motor then r.land=now; return end
 if r.mode==action then release(r); return end
 local board,rug=inventory(pl)
 if (action=="Skate" and not board) or (action=="Carpet" and not rug) then return end
 if r.h.Sit or r.h.PlatformStand or r.h.WalkSpeed==0 then return end
 if r.prop then release(r) end
 equip(r,action)
end

local function bound(p,low,high)
 return Vector3.new(math.clamp(p.X,-260,260),math.clamp(p.Y,low,high),math.clamp(p.Z,-260,260))
end

local function fly(r,dt)
 local root=r.root
 if root.Anchored then release(r); return end
 local p=root.Position
 local safe=bound(p,3,145)
 if p~=safe then
  root.CFrame+=safe-p
  root.AssemblyLinearVelocity=Vector3.zero
  p=safe
 end
 local now=os.clock()
 local target=(now-r.stamp<.3 and r.input or Vector3.zero)*48
 if r.land then
  local ground=workspace:Raycast(p,Vector3.new(0,-155,0),r.params)
  local gap=p.Y-(ground and ground.Position.Y or 0)-r.floor
  if gap<.5 or now-r.land>7 then release(r); return end
  target=Vector3.new(0,-math.min(34,gap*5),0)
 end
 local planar=Vector3.new(target.X,0,target.Z)
 if planar.Magnitude>.3 then r.turn.CFrame=CFrame.lookAt(Vector3.zero,planar) end
 local vel=r.velocity:Lerp(target,1-math.exp(-14*dt))
 local lead=math.max(.12,dt)
 r.velocity=(bound(p+vel*lead,r.floor,145)-p)/lead
 if r.velocity.Magnitude>48 then r.velocity=r.velocity.Unit*48 end
 r.motor.VectorVelocity=r.velocity
 if root.AssemblyLinearVelocity.Magnitude>56 then root.AssemblyLinearVelocity=r.velocity end
 if root.AssemblyAngularVelocity.Magnitude>12 then root.AssemblyAngularVelocity=Vector3.zero end
end

local function refresh(pl:Player)
 local char=pl.Character
 local h=char and char:FindFirstChildOfClass("Humanoid")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root or not h or h.Health<=0 then return end
 if not riders[pl] then bind(pl,h,root) end
 local r=riders[pl]
 local board,rug,expiry,speed=inventory(pl)
 pl:SetAttribute("CanSkate",board); pl:SetAttribute("CanFly",rug)
 pl:SetAttribute("SpeedBoostUntil",if pl:GetAttribute("ObbyRunning") then 0 else expiry)
 if pl:GetAttribute("ObbyRunning") then speed=16 end
 r.speed=speed
 if r.mode=="Skate" and not board then release(r) end
 if r.motor and not rug and not r.land then r.land=os.clock() end
 if not r.motor and h.WalkSpeed>0 then h.WalkSpeed=r.mode=="Skate" and 32 or speed end
end

M.Refresh=refresh
function M.Unmount(pl)
 local r=riders[pl]
 if r and r.mode~="Walk" then release(r) end
end
function M.Init()
 if remote then return end
 remote=Instance.new("RemoteEvent"); remote.Name="PulseMobility"
 remote.OnServerEvent:Connect(command); remote.Parent=RS
 local nextPoll=0
 Run.Heartbeat:Connect(function(dt)
  for pl,r in riders do
   if not pl.Parent or not r.root.Parent or r.h.Parent~=pl.Character or r.h.Health<=0 then
    release(r); riders[pl]=nil
   elseif r.motor then fly(r,dt) end
   local moving=r.root.AssemblyLinearVelocity.Magnitude>2
   for _,trail in r.trails do trail.Enabled=r.mode=="Walk" and r.speed>=24 and moving end
   if r.mode=="Skate" then r.sparks.Enabled=moving end
  end
  if os.clock()>nextPoll then
   nextPoll=os.clock()+.4
   for _,pl in Players:GetPlayers() do refresh(pl) end
  end
 end)
end
return M