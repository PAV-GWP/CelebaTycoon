--!nonstrict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)
-- Stage mounts are deck-relative. Only passive geometry goes into replicated templates.
local assets=game:GetService("ReplicatedStorage"):WaitForChild("CustomAssets")
local U=assets:WaitForChild("Upgrades")
local T=assets.Hub.FestivalTruss
local F,A,V,C=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local metal,neon=Enum.Material.Metal,Enum.Material.Neon
local black,steel,gold,ice=C("10172C"),C("39435D"),C("F6BE58"),C("D2F5FF")
local colors={"4EEACF","FF9E46","56D3FF","D28AFF","4BAAFF","FFCE6D","FC6A66","49FFFF","C7ABFF","FFDE71"}
local function part(m,name,cf,w,h,d,c,mat)
 local p=if mat==T then T:Clone() else Instance.new("Part")
 p.Name=name;p.Size=V(w,h,d);p.CFrame=cf;p.Material=if mat==T then metal else mat or metal;p.Color=c
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Anchored=true;p.Parent=m
 return p
end
local function socket(p,k,i,at)
 local a=Instance.new("Attachment");a.Name=k.."_"..i;a.CFrame=at or F();a.Parent=p
end
local function rod(m,name,a,b,w,c,mat)
 return part(m,name,CFrame.lookAt((a+b)*.5,b),w,w,(a-b).Magnitude,c,mat)
end
local function disk(m,at,r,d,c,mat)
 local p=part(m,"Driver",at*A(0,math.pi/2,0),d,r,r,c,mat);p.Shape=Enum.PartType.Cylinder
end
local function sound(m,n,glow)
 local edge=if n==6 then 16 elseif n==7 then 21 else 24+.66*(n-8)
 local trim=if n==14 then ice elseif n==11 or n==15 then gold else steel
 for _,side in {-1,1} do
  local stack=m:FindFirstChild(if side==1 then "Right" else "Left")
  local center,size=stack:GetBoundingBox()
  stack:PivotTo(F(side*(edge-6),size.Y/2,1.7)*center.Rotation*center:Inverse()*stack:GetPivot())
  for _,o in stack:GetDescendants() do
   if o.Name=="Cabinet" or o.Name=="LineArray" then o.Color=trim;o.Material=metal
   elseif o.Name=="Pin" or o.Name=="PulseLED" then o.Color=glow end
  end
  local tiers=n-1
  local h=tiers*1.14+3
  part(m,"FlyRail",F(side*edge,h/2,.2)*A(0,0,math.pi/2),h,1.13,1.13,trim,T)
  part(m,"Hang",F(side*(edge-1),h,.2),3.2,.4,1.5,trim)
  for i=1,tiers do
   local flex=(i/tiers)^3
   local at=F(side*(edge-1.6),h-.82-(i-1)*1.14,.36+flex*.88)*A(.21*flex,-side*.19,0)
   part(m,"LineArray",at,2.38,1.08,1.46,trim)
   part(m,"Grille",at*F(0,0,.76),2.18,.92,.07,black)
   part(m,"PulseLED",at*F(-side,.02,.81),.09,.73,.05,glow,neon)
  end
  local rows=if n>=12 then 2 else 1
  local cols=math.min(6,2+math.floor((n-6)/2))
  for j=1,cols do for r=1,rows do
   local at=F(side*(edge-1.3-(j-1)*2.68),1.25+(r-1)*2.53,5.78)
   part(m,"Subwoofer",at,2.61,2.48,1.9,trim)
   part(m,"Grille",at*F(0,0,.97),2.4,2.31,.1,black)
   disk(m,at*F(0,0,1.04),2.13,.1,glow,neon)
   disk(m,at*F(0,0,1.1),1.91,.1,steel)
   disk(m,at*F(0,0,1.18),.91,.22,black)
  end end
  if n>=13 then
   for i=1,n-10 do
    local at=F(side*(edge+1.1),h*i/(n-9),.2)*A(.62,.42,.71)
    part(m,"Prism",at,1.47,1.47,1.47,glow,Enum.Material.Glass).Transparency=.21
    part(m,"Core",at,.72,.72,.72,ice,neon)
   end
  end
 end
 local desk=m.DJBooth
 local imported=assets.Hub:FindFirstChild("EncoreDJ")
 if n>=7 and imported and imported:IsA("Model") then
  local deck=imported:Clone()
  local b,s=deck:GetBoundingBox()
  if #deck:GetDescendants()<76 and s.Y>0 then
   for _,o in desk:GetChildren() do if o.Name=="Platter" or o.Name=="Hub" or o.Name=="Vinyl" or o.Name=="Fader" then o:Destroy() end end
   deck:PivotTo(F(0,2.96+s.Y/2,-3)*b:ToObjectSpace(deck:GetPivot()));deck.Parent=desk
  else deck:Destroy() end
 end
 for i=-1,1,2 do
  part(desk,"PulseLED",F(i*3.1,1.45,-1.85),.16,2.8,.18,glow,neon)
  if n>=9 then
   part(desk,"Wing",F(i*4.4,1.4,-3),2.3,2.8,2.1,trim)
   for j=1,n-7 do part(desk,"PulseLED",F(i*4.4,.15+j*.29,-1.92),1.72,.1,.05,glow,neon) end
  end
 end
end
local function lights(m,n,glow)
 local sample=m.MovingHead_1:Clone()
 for _,p in m:GetChildren() do if p~=m.PrimaryPart then p:Destroy() end end
 local half=if n==6 then 17.8 elseif n==7 then 23 else 27+.43*(n-8)
 local h=if n==6 then 13.7 else 17+(n-7)*1.71
 local z=if n==6 then 8.35 elseif n==7 then 10.4 else 11
 local rows=if n>=13 then 3 elseif n>=9 then 2 else 1
 local seq=0
 for r=1,rows do
  local at=F(0,h-(r-1)*3.2,z-3.1*(r-1))
  local span=half*(if r==1 then 2 else 1.42)
  for j=1,4 do part(m,"TourBridge",at*F((j-2.5)*span/4,0,0),span/4,.96,.96,steel,T) end
  local count=if r==1 then 6+(n-6)%3 else 4
  for i=1,count do
   local p=sample:Clone();seq+=1;p.Name="MovingHead_"..seq
   local b,s=p:GetBoundingBox()
   p:PivotTo(at*F(span*((i-.5)/count-.5),-.48-s.Y/2,0)*b.Rotation*b:Inverse()*p:GetPivot())
   for _,o in p:GetDescendants() do
    if o:IsA("Attachment") and o.Name:match("^Beam_") then o.Name="Beam_"..seq
    elseif o.Name=="Lens" then o.Color=if i%2==0 then glow else ice end
   end
   if seq<=3 then socket(p.Lens,"PAR",seq,A(math.rad(-54),0,0)) end
   p.Parent=m
  end
  if r>1 then
   for _,side in {-1,1} do rod(m,"Drop",V(side*span*.48,h,z),V(side*span*.48,h-(r-1)*3.2,z-3.1*(r-1)),.28,steel) end
  end
  for j=1,2*n-6 do part(m,"PulseLED",at*F(span*((j-.5)/(2*n-6)-.5),0,.53),1.21,.38,.1,if j%3==0 then ice else glow,neon) end
 end
 sample:Destroy()
 for _,side in {-1,1} do
  local x=side*half
  part(m,"Truss",F(x,h/2,z)*A(0,0,math.pi/2),h,1,1,steel,T)
  if n>=8 then
   local a,b=V(x,0,z),V(x-side*5,h*.84,z)
   rod(m,"Diagonal",a,b,.46,steel)
   for i=1,n-5 do
    local at=F(a:Lerp(b,i/(n-4)))*A(-.23,-side*i*.07,0)
    part(m,"LaserPort",at,1,.61,.8,black)
    socket(part(m,"PulseLED",at*F(0,0,.46),.83,.24,.14,glow,neon),"Laser",i,A(0,math.pi,0))
   end
  end
  for j=1,2+math.floor((n-6)/2) do
   local kind=if j%3==1 then "Smoke" elseif j%3==2 then "Flame" else "Spark"
   local at=F(side*(6+(j-1)*3.22),.4,z-.14)
   part(m,kind.."Cannon",at,1.48,.8,1.32,black)
   part(m,"PulseLED",at*F(0,0,.69),1.1,.12,.08,glow,neon)
   local nozzle=part(m,"Nozzle",at*F(0,.61,0)*A(0,0,math.pi/2),.55,.97,.97,steel)
   nozzle.Shape=Enum.PartType.Cylinder
   socket(nozzle,kind,j,F(.28,0,0)*A(0,0,-math.pi/2))
  end
 end
end
local function promo(m,n,glow)
 local hub=F(15,0,2.6)
 local trim=if n>=11 then gold else steel
 part(m,"TicketNeon",F(0,8.48,.65),8.65,.23,6.6,glow,neon)
 local repeatCount=if n<8 then 1 elseif n<12 then 2 else 3
 for j=1,repeatCount do
  local base=hub*F(0,0,if j==1 then 1.22 else -2.35*(j-1))
  local height=10.4-(j-1)*.34
  for _,side in {-1,1} do
   local x=side*5.4
   part(m,"PortalRib",base*F(x,height/2,0),.43,height,.42,trim)
   part(m,"PulseLED",base*F(x,height/2,.24),.32,height,.09,glow,neon)
   for i=1,n-5 do part(m,"Pixel",base*F(x-side*.43,1+i*.82,0),.33,.4,.35,if i%2==0 then glow else ice,neon) end
  end
  part(m,"Lintel",base*F(0,height,0),11.2,.36,.38,trim)
  part(m,"PulseLED",base*F(0,height,.23),11.2,.22,.07,glow,neon)
 end
 if n>=7 then
  for i=1,n-1 do
   local at=hub*F((i-(n*.5))*11/n,10.48,.09)
   part(m,"Downlight",at,.54,.41,.54,ice,neon)
  end
 end
 if n>=9 then
  local h=2.8+(n-9)*.54
  local w=14+(n-9)*.9
  local display=part(m,"FestivalWall",hub*F(0,15.1+h*.5,1.53),w,h,.6,black)
  local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Back;gui.CanvasSize=Vector2.new(960,220);gui.LightInfluence=.1;gui.Parent=display
  local l=Instance.new("TextLabel");l.Name="ArtistLabel";l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.Font=Enum.Font.GothamBlack;l.TextScaled=true;l.TextColor3=glow;l.Text=Brand.LiveTag;l.Parent=gui
  for _,side in {-1,1} do
   part(m,"PulseLED",hub*F(0,15.1+h*.5+side*h*.5,1.85),w,.16,.1,glow,neon)
   part(m,"Support",hub*F(side*6,14.4+h/2,1.31),.37,h+1,.49,trim)
  end
 end
 if n>=10 then
  local carpet=part(m,"VIPWalk",hub*F(0,.044,-4.58),8.8,.07,12.5,C("B0153B"),Enum.Material.Fabric)
  for _,side in {-1,1} do
   part(m,"Piping",carpet.CFrame*F(side*4.25,.04,0),.09,.025,12.5,gold)
   for i=1,math.min(4,n-8) do
    local at=hub*F(side*4.43,0,3.8-i*3.48)
    part(m,"SpotBase",at*F(0,.32,0),.54,.64,.54,black)
    socket(part(m,"VIPSpot",at*F(0,.74,0),.39,.21,.39,ice,neon),"Spark",i)
   end
  end
 end
 if n>=11 then
  for _,side in {-1,1} do
   local at=hub*F(side*6.6,0,-6.5)
   part(m,"Pedestal",at*F(0,1.24,0),2.52,2.48,2.45,black)
   part(m,"PulseLED",at*F(0,2.49,0),2.65,.13,2.6,glow,neon)
   part(m,"AwardStem",at*F(0,4,0),.43,3,.44,gold)
   for j=1,5 do
    local arc=at*F(0,6.2,0)*A(0,0,j*math.pi*.4)
    part(m,"GoldenStar",arc*F(0,.65,0),.72,1.62,.61,gold)
    part(m,"StarTip",arc*F(0,1.41,0)*A(0,0,.785),.48,.48,.53,ice,neon)
   end
   if n>=13 then
    for j=1,n-11 do
     local height=16+j*1.35
     part(m,"CrownFin",hub*F(side*(7+j*.65),height/2,-.32),.42,height,.52,trim)
     part(m,"PulseLED",hub*F(side*(7+j*.65),height/2,.01),.2,height,.14,glow,neon)
    end
   end
  end
 end
end
local builders={MicSound=sound,LightsFX=lights,Promo=promo}
local module={}
function module.Init()
 for branch,make in builders do
  local pool=U:FindFirstChild(branch)
  for n=6,15 do
   local key=branch.."_"..n
   if pool:FindFirstChild(key) then continue end
   local m=pool:FindFirstChild(branch.."_5"):Clone()
   m.Name=key;m:SetAttribute("EquipmentRank",n)
   make(m,n,C(colors[n-5]))
   m.Parent=pool
  end
 end
end
return module
