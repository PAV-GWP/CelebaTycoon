--!strict
-- The chassis root is at pavement height, with the nose along -Z.
local R=game:GetService("ReplicatedStorage")
local assets=R:WaitForChild("CustomAssets")
local pool=assets:WaitForChild("Upgrades"):WaitForChild("Cars")
local hub=assets:WaitForChild("Hub")
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local metal,neon=Enum.Material.Metal, Enum.Material.Neon
local paint={"FF794B","20D4DE","D04788","8D6DFF","EEC169"}
local loads={12.1,13.3,12.7,14.4,17.4}
local Car={}
local function add(root:Instance,n:string,size:Vector3,cf:CFrame,col:string,lit:boolean?):Part
 local p=Instance.new("Part")
 p.Name=n;p.Size=size;p.CFrame=cf;p.Material=if lit then neon else metal;p.Color=C(col)
 p.Anchored=true;p.CanTouch=false;p.CanCollide=false;p.CanQuery=false;p.CastShadow=false;p.Parent=root
 return p
end
local function fallback(m:Model,n:number,len:number,paintId:string)
 local endZ=len*.5;local stretch=if n==8 then 10 elseif n==4 then 5.4 else 6
 local height=if n==7 then 1.03 elseif n==8 then 1.94 else 1.48
 add(m,"Body",V(5.18,1.18,len-.6),F(0,1.32,0),paintId)
 add(m,"Splitter",V(5.27,.23,len),F(0,.68,0),"151724")
 add(m,"Bonnet",V(4.88,.31,endZ-stretch*.5),F(0,1.98,-(endZ+stretch*.5)*.49)*A(-.11,0,0),paintId)
 if n~=6 then
  add(m,"Cabin",V(4.4,height,stretch),F(0,1.9+height/2,.27),"1E2A3D")
  add(m,"Roof",V(4.3,.16,stretch),F(0,1.95+height,.27),if n==8 then "181D27" else paintId)
 end
 for _,side in {-1,1} do
  local x=side*2.52
  add(m,"Sill",V(.16,.18,len*.49),F(x,.77,0),"FFD479",true)
  add(m,"Headlight",V(1.59,.23,.09),F(side*1.63,1.6,-endZ+.26),"A1F9FF",true)
  add(m,"Tail",V(1.7,.24,.08),F(side*1.55,1.45,endZ-.26),"FF3349",true)
  if n==6 then
   add(m,"Headrest",V(1.64,1.28,.56),F(side,2.4,.95)*A(-.13,0,0),"F0BF90")
   add(m,"Windshield",V(2.2,1.24,.15),F(side*1.1,2.4,-2)*A(.52,0,0),"719FAF").Transparency=.33
  elseif n==5 or n==7 then
   add(m,"Riser",V(.19,.89,.45),F(side*1.56,2.27,endZ-1),"192336")
   add(m,"Wing",V(2.81,.16,.78),F(side*1.4,2.74,endZ-1)*A(.21,0,0),"242734")
  elseif n==8 then
   for i=-1,1 do add(m,"Chrome",V(.12,height,.2),F(side*2.21,1.9+height/2,3*i),"D1B06B") end
  end
  for _,dir in {-1,1} do
   local z=dir*(endZ-2.22)
   add(m,"Tire",V(.55,1.98,1.98),F(x,1,z),"141621").Shape=Enum.PartType.Cylinder
   add(m,"Alloy",V(.07,1.35,1.35),F(side*2.82,1,z),"A7ACBD").Shape=Enum.PartType.Cylinder
   add(m,"Cap",V(.08,.51,.51),F(side*2.86,1,z),paintId).Shape=Enum.PartType.Cylinder
  end
 end
end
function Car.Init()
 for n=4,8 do
  local key="Car_"..n
  if pool:FindFirstChild(key) then continue end
  local m=Instance.new("Model");m.Name=key
  local root=add(m,"Pivot",V(.1,.1,.1),F(),"000000")
  root.Transparency=1;m.PrimaryPart=root
  local len,color=loads[n-3],paint[n-3]
  local src=hub:FindFirstChild("EncoreCar"..n)
  if src and src:IsA("Model") and #src:GetDescendants()>0 then
   local body=src:Clone()
   local _,size=body:GetBoundingBox()
   local r=math.min(len/size.Z,6.45/size.X,5.6/size.Y)
   body:ScaleTo(body:GetScale()*r)
   local center,scaled=body:GetBoundingBox()
   body:PivotTo(F(0,scaled.Y/2,0)*center:ToObjectSpace(body:GetPivot()))
   body.Parent=m
   local bumper=add(m,"Chassis",V(scaled.X*.82,scaled.Y*.42,scaled.Z*.82),F(0,scaled.Y*.37,0),"111111")
   bumper.Transparency=1
   m:SetAttribute("Imported",true)
  else fallback(m,n,len,color) end
  for _,side in {-1,1} do
   add(m,"UnderGlow",V(.085,.04,len*.68),F(side*1.99,.034,0),color,true)
  end
  m.Parent=pool
 end
end
-- First extension adds a street-level fourth bay. Upper deck unfolds in sales order.
function Car.deck(plot:Model,origin:CFrame,level:number)
 local old=plot:FindFirstChild("VIPMotorGallery")
 if old and old:GetAttribute("Rank")==level then return end
 if old then old:Destroy() end
 if level<4 then return end
 local m=Instance.new("Model");m.Name="VIPMotorGallery";m:SetAttribute("Rank",level)
 local function p(n:string,x:number,y:number,z:number,w:number,h:number,d:number,c:string,lit:boolean?):Part
  return add(m,n,V(w,h,d),origin*F(x,y,z),c,lit)
 end
 p("BayFour",35,.04,24.95,26,.08,5.9,"363645").Material=Enum.Material.Asphalt
 p("Edge",33,.104,27.5,20,.05,.14,"FFBE5E",true)
 if level>=5 then
  local far=-3.6+(level-4)*7.8
  local center=(far-3.6)/2
  local deck=p("ShowDeck",33,7,center,20,.72,far+3.6,"232639")
  deck.CanCollide=true;deck.CanQuery=true
  for _,x in {23.34,42.66} do
   p("LuminousRim",x,7.4,center,.19,.09,far+3.6,paint[level-3],true)
   for i=0,level-4 do
    local z=-3.6+i*7.8
    local leg=p("Lattice",x,3.36,z,.48,6.7,.48,"434B66")
    leg.CanCollide=true;leg.CanQuery=true
    p("Accent",x-.25,3.38,z,.07,5.2,.15,"67DCFF",true)
   end
  end
  for i=0,level-4 do
   p("ParkingStripe",33,7.4,-3.6+i*7.8,18,.065,.09,"FDECC5")
  end
  local led=p("VIPRibbon",33,6.84,far+.1,19.92,1.04,.18,"251B2D")
  local gui=Instance.new("SurfaceGui");gui.CanvasSize=Vector2.new(1200,64);gui.Face=Enum.NormalId.Back;gui.LightInfluence=.1;gui.Parent=led
  local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
  label.Text="★    VIP   /   MOTOR GALLERY    •    0"..level.."    ★";label.Font=Enum.Font.GothamBlack;label.TextScaled=true;label.TextColor3=C("FFE49B");label.Parent=gui
 end
 m.Parent=plot
end
return Car