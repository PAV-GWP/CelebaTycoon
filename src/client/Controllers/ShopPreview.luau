--!nonstrict
-- One viewport per product, detached before a page refresh. No remotes or purchases.
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=game.Players.LocalPlayer
local P=require(script.Parent.PrismUI)
local C,V,F,S=Color3.fromHex,Vector3.new,CFrame.new,UDim2.fromScale
local views,art={},{
 DoubleCash=18885492728, AutoCollect=12857559669, AutoUpgrade=135853533450405,
 Turbo=14333877479, ServerHype=15879773523, Cash1=15498125648, Cash2=14405332914,
 Cash3=11317276264, Cash4=18885492728, CashBoost=18885492728, FinishTrack=14333877479,
 OfflineDouble=14405332914, Luck=102592293735553,
}
local Preview={}
local function sourceFor(k)
 local a=Rep:FindFirstChild("CustomAssets")
 if not a then return end
 if k=="VIP" or k=="Giant" then return player.Character end
 if k=="Skateboard" or k=="MagicCarpet" then
  local m=a:FindFirstChild("Hub")
  return m and m:FindFirstChild(if k=="Skateboard" then "PulseSkate" else "PulseCarpet")
 end
 if k:match("^Case") then return a:FindFirstChild("Hub") and a.Hub:FindFirstChild("Crate") end
 if k=="Starter" then return a:FindFirstChild("Placement") and a.Placement:FindFirstChild("Arch") end
 local u=a:FindFirstChild("Upgrades")
 if not u then return end
 if k=="Legend" then return u:FindFirstChild("Cars") and u.Cars:FindFirstChild("Car_3") end
 if k=="MegaArena" then return u:FindFirstChild("Stage") and (u.Stage:FindFirstChild("Stage_12") or u.Stage:FindFirstChild("Stage_5")) end
end
local function crown(m,h)
 local radius=h.Size.X*.49
 local center=h.CFrame*F(0,h.Size.Y*.74,0)
 for n=1,14 do
  local p=Instance.new("Part")
  local tall=n%2==0
  p.Name="Gold";p.Anchored=true;p.CanCollide=false;p.Color=C(if tall then "FFCB3E" else "FFF29C")
  p.Material=Enum.Material.Metal;p.Size=V(radius*.46,radius*(if tall then .78 else .39),radius*.16)
  p.CFrame=center*CFrame.Angles(0,n*math.pi/7,0)*F(0,if tall then .18*radius else 0,radius);p.Parent=m
 end
end
local function build(k,src,tone)
 local arch=src.Archivable;src.Archivable=true
 local ok,m=pcall(function() return src:Clone() end);src.Archivable=arch
 if not ok or not m then return end
 local person=src==player.Character
 for _,d in m:GetDescendants() do
  if k=="Legend" and (d:IsA("SurfaceAppearance") or d:IsA("Decal")) then d:Destroy()
  elseif d:IsA("LuaSourceContainer") or d:IsA("LayerCollector") or d:IsA("Sound") or d:IsA("Tool") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then d:Destroy()
  elseif d:IsA("Humanoid") then d.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;d.EvaluateStateMachine=false
  elseif d:IsA("BasePart") then
   d.Anchored=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false;d.LocalTransparencyModifier=0
   if k=="Legend" or (k=="MegaArena" and (d.Material==Enum.Material.Neon or d.Name:lower():find("truss"))) then
    if k=="Legend" and d:IsA("MeshPart") then d.TextureID="" end
    if k~="Legend" or (d.Color.R+d.Color.G+d.Color.B>.5 and d.Material~=Enum.Material.Glass) then d.Color=C("FFBF38");d.Material=Enum.Material.Metal end
   elseif k:match("^Case") then d.Color=d.Color:Lerp(C(tone),.45) end
  end
 end
 local head=m:FindFirstChild("Head")
 if person and not head then m:Destroy();return end
 m:PivotTo(F())
 if person then crown(m,head) end
 local viewport=Instance.new("ViewportFrame")
 viewport.Name="Preview_"..k;viewport.Size=S(1,1);viewport.BackgroundTransparency=1
 viewport.Ambient=C("DED8FF");viewport.LightColor=C("FFF4CC");viewport.LightDirection=V(-.4,-.78,-.59)
 local world=Instance.new("WorldModel");world.Parent=viewport;m.Parent=world
 local camera=Instance.new("Camera");camera.FieldOfView=34;camera.Parent=viewport;viewport.CurrentCamera=camera
 local b,sz=m:GetBoundingBox()
 local focus=b.Position
 local radius=math.max(sz.X,sz.Y,sz.Z)*.5
 if person and k=="VIP" then focus=head.Position-V(0,.35,0);radius=math.max(head.Size.X,head.Size.Y)*1.13 end
 local direction=if k=="MagicCarpet" or k=="Skateboard" then V(1,1,.62) elseif person then V(.28,.11,-1) elseif k=="Legend" then V(1,.48,-.64) else V(.37,.45,1)
 local dist=radius*(if person then 3.95 else 4.05)
 camera.CFrame=CFrame.lookAt(focus+direction.Unit*dist,focus)
 return {view=viewport,camera=camera,focus=focus,offset=direction.Unit*dist,source=src}
end
function Preview.detach()
 for _,entry in views do entry.view.Parent=nil end
end
local elapsed=0
Run.Heartbeat:Connect(function(dt)
 elapsed+=dt;if elapsed<.067 then return end;elapsed=0
 if game:GetService("GuiService").ReducedMotionEnabled then return end
 local turn=CFrame.Angles(0,math.sin(os.clock()*.87)*.24,0)
 for _,entry in views do
  local view=entry.view
  if view.Parent then
   local scroll=view:FindFirstAncestorWhichIsA("ScrollingFrame")
   if scroll and view.AbsolutePosition.Y+view.AbsoluteSize.Y>scroll.AbsolutePosition.Y and view.AbsolutePosition.Y<scroll.AbsolutePosition.Y+scroll.AbsoluteSize.Y then
    entry.camera.CFrame=CFrame.lookAt(entry.focus+turn:VectorToWorldSpace(entry.offset),entry.focus)
   end
  end
 end
end)
function Preview.show(box,k,icon,tone)
 local src=sourceFor(k)
 if src and src:IsA("Model") then
  local entry=views[k]
  if entry and entry.source~=src then entry.view:Destroy();views[k]=nil end
  if not views[k] then views[k]=build(k,src,tone) end
  if views[k] then views[k].view.Parent=box;return end
 end
 local fallback=P.icon(box,icon,S(.075,.075),S(.85,.85),nil)
 local id=art[k] or (k:match("^Cash%d$") and art.Cash)
 if not id then return end
 local img=Instance.new("ImageLabel");img.Name="Illustration";img.BackgroundTransparency=1
 img.Size=S(.9,.9);img.Position=S(.05,.05);img.ScaleType=Enum.ScaleType.Fit;P.fit(img)
 -- Never draw even a partially loaded thumbnail over the procedural icon.
 img.ImageTransparency=1
 local function syncArt()
  local loaded=img.IsLoaded
  fallback.Visible=not loaded
  img.ImageTransparency=if loaded then 0 else 1
 end
 img:GetPropertyChangedSignal("IsLoaded"):Connect(syncArt)
 if k=="Turbo" or k=="FinishTrack" then box.BackgroundColor3=C("9161F1") end
 img.Image="rbxthumb://type=Asset&id="..id.."&w=420&h=420";img.Parent=box;syncArt()
end
return Preview