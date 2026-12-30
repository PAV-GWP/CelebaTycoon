--!nonstrict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)
-- Modular 15-level venue catalog. Keeps the approved Stage_1 and Stage_2 assets;
-- reuses the original truss meshes and screen architecture with stage-specific skins.
local Rep=game:GetService("ReplicatedStorage")
local Factory={}
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local metal=Enum.Material.Metal
local neon=Enum.Material.Neon
local wood=Enum.Material.WoodPlanks
local slate=Enum.Material.SmoothPlastic
local function part(parent,name,size,cf,color,material,solid)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=C(color);p.Material=material or slate
 p.Anchored=true;p.CanCollide=solid==true;p.CanTouch=false;p.CanQuery=p.CanCollide
 p.CastShadow=false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent;return p
end
local function panel(parent,name,width,height,at,palette,title,equalizer)
 local dark,accent,alt=palette[1],palette[2],palette[3]
 local board=part(parent,name,V(width,height,.6),at,dark,metal)
 for _,x in {-1,1} do part(parent,"PulseLED",V(.25,height,.18),at*F(x*(width/2-.14),0,.38),accent,neon) end
 for _,y in {-1,1} do part(parent,"PulseLED",V(width,.25,.18),at*F(0,y*(height/2-.14),.38),alt,neon) end
 local gui=Instance.new("SurfaceGui")
 gui.Face=Enum.NormalId.Back;gui.CanvasSize=Vector2.new(900,math.max(100,math.floor(900*height/width)));gui.LightInfluence=.22;gui.Parent=board
 local bg=Instance.new("Frame");bg.BorderSizePixel=0;bg.BackgroundColor3=C("131B36");bg.Size=UDim2.fromScale(1,1);bg.Parent=gui
 local gr=Instance.new("UIGradient");gr.Rotation=22
 gr.Color=ColorSequence.new(C(dark),C("26364E"));gr.Parent=bg
 local function label(name,text,y,h,col)
  local l=Instance.new("TextLabel")
  l.Name=name;l.Text=text;l.Font=Enum.Font.GothamBlack;l.TextScaled=true;l.TextColor3=C(col)
  l.BackgroundTransparency=1;l.Size=UDim2.fromScale(.92,h);l.Position=UDim2.fromScale(.04,y)
  l.Parent=bg;return l
 end
 if name=="Marquee" then label("VenueTitle",title,.12,.76,"FFF1D0");return board end
 label("ArtistLabel",Brand.LiveTag,.06,.22,"FFF1D0")
 label("ArenaName",title,.31,.17,accent)
 if equalizer then
  for i=1,18 do
   local h=.07+.27*(.5+.5*math.sin(i*1.72))
   local b=Instance.new("Frame")
   b.Name="Bar_"..i;b.BorderSizePixel=0;b.BackgroundColor3=C(if i%4==0 then alt else accent)
   b.AnchorPoint=Vector2.new(0,1);b.Position=UDim2.fromScale(.04+(i-1)*.051,.91);b.Size=UDim2.fromScale(.035,h);b.Parent=bg
   local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,7);corner.Parent=b
  end
 elseif name~="Marquee" then label("SeriesName",Brand.LiveTag,.65,.16,alt) end
 return board
end
local function rod(parent,name,a,b,width,color,mat)
 local d=b-a
 return part(parent,name,V(width,width,d.Magnitude),CFrame.lookAt((a+b)*.5,b),color,mat,false)
end
local function ring(parent,center,rx,ry,zScale,count,thickness,color,phase)
 for i=0,count-1 do
  local a=i*math.pi*2/count+(phase or 0)
  local b=(i+1)*math.pi*2/count+(phase or 0)
  local function at(t)
   return center+V(math.cos(t)*rx,math.sin(t)*ry,zScale*math.sin(t))
  end
  rod(parent,"PulseLED",at(a),at(b),thickness,color,neon)
 end
end
local skins={
 [3]={"292D3A","FFC24D","F36D54","GARAGE RAVE"},
 [4]={"262032","9F7AFF","FF66A5","CLUB DISTRICT"},
 [5]={"162C41","2FE6D9","F956C9","NEON PAVILION"},
 [6]={"273448","46EAFF","FFCD7A","SKYLINE ROOFTOP"},
 [7]={"303A36","F4D852","29DFAE","SUMMER FESTIVAL"},
 [8]={"263447","39D8FE","FFAC6B","GRAND ARENA"},
 [9]={"241F40","E17BFF","61E9FF","MAIN STAGE"},
 [10]={"212E46","58B9FF","F9C553","CITY STADIUM"},
 [11]={"25303D","F9C96B","FFF0BD","OLYMPIC COLISEUM"},
 [12]={"181E32","FFB94D","FF62AF","MEGA ARENA"},
 [13]={"17233E","00E2F0","F749F4","CYBER ARENA 2077"},
 [14]={"515C76","FFE7AD","9BEDFF","SKY CITADEL"},
 [15]={"232341","C28CFF","6DFDEC","GALAXY WORLD TOUR"},
}
local function stripEarly(model,level)
 local p=skins[level]
 for _,d in model:GetDescendants() do
  if d:IsA("BasePart") then
   if d.Name=="Bleacher" or d.Name:match("^Bleacher") or d.Name=="Aisle" or d.Name=="Runway" or d.Name=="ApronT" or (d.Name=="Stair" and model:GetPivot():PointToObjectSpace(d.Position).Z>14) or d.Name=="EdgeLED" or d.Name=="Spine" then
    d:Destroy()
   elseif d.Material==neon then d.Color=C(if d.Name=="PulseLED" then p[2] else p[3]);d:SetAttribute("DuskSourceColor",d.Color) end
  elseif d:IsA("TextLabel") and d.Name=="ArenaName" then d.Text=p[4] end
 end
 local roof=model:FindFirstChild("Canopy")
 if roof and roof:IsA("BasePart") then
  roof.Color=C(p[1]);roof.Material=metal
  if level==3 then
   -- Raw corrugated garage roof with amber metal battens.
   for i=-6,6 do part(model,"Rib",V(.12,.22,14.4),roof.CFrame*F(i*2.35,.4,0),"5E6674",metal) end
  elseif level==4 then
   for i=-4,4 do part(model,"PulseLED",V(1,.12,12.5),roof.CFrame*F(i*3.1,-.38,0),p[2],neon) end
  else
   for _,side in {-1,1} do part(model,"NeonWing",V(.55,.35,14),roof.CFrame*F(side*15.3,.5,0),p[3],neon) end
  end
 end
 local badge=part(model,"ArenaHeader",V(20,1.8,.4),F(0,16.0,6.35),p[1],metal)
 local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Back;gui.CanvasSize=Vector2.new(640,64);gui.Parent=badge
 local t=Instance.new("TextLabel")
 t.Name="ArenaName";t.Size=UDim2.fromScale(1,1);t.TextScaled=true;t.Text=p[4]
 t.TextColor3=C(p[2]);t.Font=Enum.Font.GothamBlack;t.BackgroundTransparency=1;t.Parent=gui
end
local function rows(model,level,p)
 local count=if level==8 then 4 elseif level==9 then 5 elseif level<=11 then 6 elseif level==15 then 8 else 7
 local w=14/count
 local function elevation(i)
  return .7+(i-1)*1.1 + (if level==15 and i>=5 then 5.2 elseif level==12 and i>=5 then 2 else 0)
 end
 for _,side in {-1,1} do
  local stand=Instance.new("Model");stand.Name=if side<0 then "BleacherLeft" else "BleacherRight"
  stand:SetAttribute("Rows",count);stand.Parent=model
  if level==15 or level==12 then
   stand:SetAttribute("Tiers",2)
   local x=side*(26+4*w)
   local bottom,top=elevation(4),elevation(5)
   part(stand,"ClubFacade",V(.22,top-bottom-.2,38.94),F(x-side*.03,(top+bottom)/2,35.5),"192652",metal)
   for i=1,9 do
    local panel=part(stand,"ClubGlass",V(.1,(top-bottom)*.56,3.8),F(x-side*.18,(top+bottom)/2,14+4.3*i),if i%3==0 then p[3] else p[2],Enum.Material.Glass)
    panel.Transparency=.18
   end
   part(stand,"GalleryRibbon",V(.24,.5,39),F(x-side*.21,top-.52,35.5),"FFCD6F",neon)
  end
  for i=1,count do
   local x=side*(26+(i-.5)*w)
   local y=elevation(i)
   local row=part(stand,"BleacherRow_"..i,V(w-.02,.35,39),F(x,y-.175,35.5),p[1],metal,true)
   row:SetAttribute("SeatTop",y)
   part(stand,"Riser",V(.21,y,39),F(x-side*(w/2-.14),y/2,35.5),p[1],metal,true)
   part(stand,"PulseLED",V(.075,.12,38.6),F(x-side*(w/2-.12),y-.11,35.5),p[2],neon,false)
   -- External access aisle: two half steps per row at the front end.
   for half=1,2 do
    local h=y-(2-half)*(if i==1 then .55 else (y-elevation(i-1))*.5)
    local offset=(half-1.5)*(w/2)
    part(stand,"AisleStep_"..i.."_"..half,V(w/2-.015,math.max(.15,h),3),F(x+side*offset,math.max(.15,h)/2,56.5),p[1],metal,true)
   end
   -- Underframe aligned with the row and 3 concrete footings. No spectator obstacles.
   for _,z in {17,35.5,53.8} do
    part(stand,"RowBrace",V(.23,math.max(.3,y-.35),.28),F(x+side*w*.32,math.max(.3,y-.35)/2,z),"555C73",metal,true)
   end
  end
  local h=elevation(count)
  for _,z in {16.15,27,42,54.85} do
   part(stand,"GuardPost",V(.2,1.25,.2),F(side*40.15,h+.625,z),p[3],metal,true)
  end
  for i=1,2 do part(stand,"GuardRail",V(.13,.14,39),F(side*40.15,h+.45*i,35.5),p[3],metal,true) end
  -- Stadium roof on the outside edge, well above the back row; add to late epochs.
  if level>=10 then
   for _,z in {16.4,35.5,54.5} do
    part(stand,"GrandstandMast",V(.36,5.5,.36),F(side*40.35,h+2.75,z),p[1],metal,true)
   end
   part(stand,"GrandstandCanopy",V(14.1,.38,39),F(side*33,h+5.4,35.5)*A(0,0,side*.075),p[1],metal)
   part(stand,"PulseLED",V(.28,.22,38.8),F(side*26.1,h+5.76,35.5),p[2],neon)
  end
 end
end
local function copyMesh(sample,name,out,size,at,p)
 local src=sample:FindFirstChild(name)
 if not src or not src:IsA("MeshPart") or src.MeshId=="" then return false end
 local copy=src:Clone()
 -- Existing cleaned asset is a single static mesh; discard any nonvisual descendants.
 for _,d in copy:GetChildren() do
  if not (d:IsA("SurfaceAppearance") or d:IsA("Texture") or d:IsA("Decal")) then d:Destroy() end
 end
 copy.Name=name;copy.Size=size;copy.CFrame=at;copy.Color=C(p);copy.Anchored=true;copy.CanCollide=false;copy.CanTouch=false;copy.CanQuery=false;copy.CastShadow=false;copy.Parent=out
 return true
end
local function nozzle(model,kind,i,pos,p)
 local jet=part(model,kind.."Pod",V(.78,.32,.78),F(pos),p[1],metal)
 local a=Instance.new("Attachment");a.Name=kind.."_"..i;a.Position=V(0,.18,0);a.Parent=jet
end
local function venue(folder,level,sample)
 local p=skins[level]
 local width=if level==6 then 44 elseif level==7 then 58 else math.min(75,70+(level-8))
 local depth=if level==6 then 20 elseif level==7 then 24 else 30
 local h=if level==6 then 17 elseif level==7 then 21 else 24+(level-8)*2
 local s=Instance.new("Model");s.Name="Stage_"..level;s:SetAttribute("Era",p[4]);s:SetAttribute("RoofHeight",h+2.2);s:SetAttribute("DeckWidth",width);s:SetAttribute("DeckDepth",depth)
 local base=part(s,"Foundation",V(width,1.74,depth),F(0,.87,0),p[1],metal,true)
 base.PivotOffset=F(0,-.87,0);s.PrimaryPart=base
 part(s,"Deck",V(width,.44,depth),F(0,1.98,0),if level==7 then "9A7850" elseif level==14 then "C7C7D7" else "303952",if level==7 then wood elseif level==14 or level==11 then Enum.Material.Marble else slate,true)
 part(s,"Apron",V(width,1.24,.21),F(0,.82,depth/2+.1),p[1],metal)
 part(s,"PulseLED",V(width,.13,.24),F(0,1.74,depth/2+.14),p[2],neon)
 for _,x in {-1,1} do
  part(s,"PulseLED",V(.14,.11,depth),F(x*(width/2-.22),2.22,0),p[3],neon)
  local stairX=x*(width/2-3)
  for i=1,3 do local y=(4-i)*.55
   part(s,"AccessStep",V(4,y,.82),F(stairX,y/2,depth/2+(i-.5)*.82),p[1],metal,true)
  end
 end
 local screenW=width*(if level==9 or level>=12 then .48 else .43)
 local wallH=h*(if level==9 or level>=12 then .73 else .49)
 panel(s,"LEDWall",screenW,wallH,F(0,3.8+wallH*.5,-depth/2+.5),p,p[4],true)
 for _,side in {-1,1} do
  local x=side*width*(if level==9 or level>=12 then .357 else .352)
  local sideH=h*(if level==9 or level>=12 then .67 else .43)
  panel(s,"SideScreen",width*.223,sideH,F(x,4.2+sideH*.5,-depth/2+2.35)*A(0,-side*.12,0),p,p[4],false)
  for _,z in {-depth/2+1.3,depth/2-1.6} do
   local px=side*(width/2-1.35)
   part(s,"Upright",V(.34,h,.36),F(px,h/2+2.2,z),p[1],metal,true)
   local trussCF=F(px,h/2+2.2,z)
   copyMesh(sample,"ImportedSideTruss",s,V(1.7,h,.6),trussCF,p[1])
   for i=1,5 do
    local y=2.2+(i-.5)*h/5
    rod(s,"SteelBrace",V(px-.8,y-h*.09,z),V(px+.8,y+h*.09,z),.14,"8491A9",metal)
   end
  end
 end
 local roofY=h+2.2
 if level==6 or level==8 or level==10 then part(s,"Canopy",V(width,.65,depth),F(0,roofY,0),p[1],metal) end
 copyMesh(sample,"ImportedHeaderTruss",s,V(width-4,2.2,.7),F(0,roofY-1.1,depth/2-1.1),p[1])
 for _,side in {-1,1} do
  part(s,"PulseLED",V(width-.4,.2,.3),F(0,roofY+.42,side*(depth/2-.2)),p[2],neon)
  for i=1,4 do
   local x=side*(4+i*width*.085)
   local mount=part(s,"PARMount",V(.8,.65,.78),F(x,roofY-1.2,depth/2-1.6),p[1],metal)
   local a=Instance.new("Attachment");a.Name="PAR_"..(i+(if side>0 then 4 else 0));a.CFrame=A(-math.pi/2,0,0);a.Parent=mount
  end
 end
 panel(s,"Marquee",width*.48,3.5,F(0,roofY+1.15,depth/2-.12),p,p[4],false)
 if level>=8 then
  local cat=part(s,"Catwalk",V(9.2,.42,37),F(0,1.99,33.5),p[1],slate,true)
  for _,side in {-1,1} do
   part(s,"PulseLED",V(.13,.11,37),F(side*4.48,2.24,33.5),p[3],neon)
   part(s,"CatwalkSkirt",V(.16,1.74,37),F(side*4.5,.87,33.5),p[1],metal,true)
  end
  part(s,"PulseLED",V(9.2,.12,.17),F(0,2.24,51.9),p[2],neon)
  if level>=12 then
   -- Keep the old full-length anchor so the FEVER choreography remains continuous.
   for _,side in {-1,1} do
    part(s,"ApronT",V(7.85,.42,8),F(side*8.525,1.99,48),p[1],metal,true)
    part(s,"PulseLED",V(7.85,.12,.19),F(side*8.525,2.24,51.9),p[2],neon)
    part(s,"PulseLED",V(.17,.13,8),F(side*12.4,2.24,48),p[3],neon)
    part(s,"ApronPanel",V(7.85,1.76,.2),F(side*8.525,.88,51.9),p[1],metal,true)
   end
  end
  rows(s,level,p)
 end
 -- Each skyline is a different structure, not an overlay on a flat canopy.
 local function arch(name,at,rx,ry,segments,gauge,c,mat)
  local function atAngle(i)
   local a=math.pi*i/segments
   return at:PointToWorldSpace(V(rx*math.cos(a),ry*math.sin(a),0))
  end
  for i=0,segments-1 do rod(s,name,atAngle(i),atAngle(i+1),gauge,c,mat) end
 end
 local function glass(at,size)
  local pane=part(s,"SkyGlass",size,at,"97F3FF",Enum.Material.Glass);pane.Transparency=.46
  return pane
 end
 local marble=Enum.Material.Marble
 local function xray(name,a,b,t,color)
  local origin=Instance.new("Attachment");origin.Position=a;origin.Parent=base
  local tip=Instance.new("Attachment");tip.Position=b;tip.Parent=base
  local beam=Instance.new("Beam");beam.Name=name;beam.Attachment0=origin;beam.Attachment1=tip
  beam.Width0=.19;beam.Width1=t;beam.LightEmission=.94;beam.FaceCamera=true;beam.LightInfluence=0;beam.Enabled=false
  beam.Color=ColorSequence.new(C(color));beam.Transparency=NumberSequence.new(.24);beam.Parent=origin
 end
 if level==6 then
  for i=-3,3 do
   local tile=part(s,"SolarPanel",V(5.4,.28,18),F(i*5.95,roofY+.5,0),"00ABB9",Enum.Material.Glass)
   tile.Transparency=.25
   part(s,"PulseLED",V(.22,.3,18),tile.CFrame*F(2.65,.03,0),p[2],neon)
  end
  for _,side in {-1,1} do
   local x=side*25
   for _,z in {-9,9} do
    local h=if z>0 then 14 else 26
    part(s,"CityTower",V(5,h,5),F(x,h/2,z),"274362",metal)
    for i=1,math.floor(h/2) do part(s,"OfficeWindow",V(4,.46,.12),F(x,i*2-1,z+2.55),if i%3==0 then p[3] else p[2],neon) end
    rod(s,"Antenna",V(x,h,z),V(x,h+4,z),.2,p[2],neon)
   end
   part(s,"SkyLounge",V(7,.5,14),F(x,8.7,0),"997753",wood)
   part(s,"VIPBench",V(3,1.3,9),F(side*26,9.6,0),"43B8CD",Enum.Material.Fabric)
   glass(F(side*21.6,10.1,0),V(.18,2.4,14))
   part(s,"BalconyRail",V(.22,.22,14),F(side*21.6,11.36,0),p[2],neon)
   panel(s,"Marquee",5.2,1.7,F(x,12.5,11.7),p,"VIP",false)
   glass(F(side*10,3.32,9.8),V(14,2.24,.15))
   part(s,"GlassEdge",V(14,.14,.2),F(side*10,4.48,9.8),p[2],neon)
  end
 elseif level==7 then
  -- Fabric sails pitched up to a shared ridge with a scalloped edge.
  for _,side in {-1,1} do
   for i=1,8 do
    local c=if i%2==0 then "F5743C" else "FFF2BD"
    part(s,"FestivalSilk",V(30.8,.26,2.97),F(14.5*side,roofY+5.25,-13.5+3*i)*A(0,0,-side*.345),c,Enum.Material.Fabric)
    part(s,"Pennant",V(2.2,2.2,.12),F(side*(1.9+i*3.23),roofY+10.2-(1.9+i*3.23)*.36,12.08)*A(0,0,.785),c,Enum.Material.Fabric)
   end
   for _,z in {-10,9,21} do
    local x=side*30.5
    local top=if z<10 then 27 else 15
    part(s,"FlagMast",V(.26,top,.26),F(x,top/2,z),p[2],metal)
    part(s,"FestivalFlag",V(5,3.35,.17),F(x+side*2.44,top-1.6,z)*A(0,-side*.17,side*.08),if z==9 then "FF626D" else "37EEC3",Enum.Material.Fabric)
   end
  end
  arch("GoldenSpan",F(0,roofY-1,12.4),29.5,7,18,.53,"FFCA56",neon)
 elseif level==8 then
  for _,side in {-1,1} do
   for j=1,3 do
    local x=side*(21+j*4.2)
    rod(s,"ArenaFin",V(x,roofY,14),V(x+side*4,roofY+8-j*1.6,14),1.4,p[3],neon)
   end
  end
  arch("ArenaSpan",F(0,roofY,12),34,6,18,.65,p[2],neon)
 elseif level==9 then
  for _,side in {-1,1} do
   local x=side*38.2
   part(s,"PAStack",V(5,33,6),F(x,16.5,10),"151527",metal)
   for i=0,7 do
    local speaker=part(s,"ArrayCone",V(.34,3.1,3.1),F(x,3+i*3.92,13.2)*A(0,math.pi/2,0),"434563",metal)
    speaker.Shape=Enum.PartType.Cylinder
    part(s,"ArrayTrim",V(4.2,.13,.15),F(x,1.2+i*3.92,13.05),p[2],neon)
   end
  end
  for i,z in {-10,0,10} do
   local y=roofY+i*1.35
   part(s,"LightBridge",V(78,1.3,1.4),F(0,y,z),"414971",metal)
   for j=-7,7 do part(s,"PulseLED",V(4.6,.41,1.6),F(j*5,y-.56,z),if j%2==0 then p[2] else p[3],neon) end
  end
 elseif level==10 then
  for _,side in {-1,1} do
   for _,z in {17,53} do
    local x=41.4*side
    part(s,"FloodTower",V(.8,29,.8),F(x,14.5,z),p[1],metal)
    local board=F(x,29,z)*A(0,-side*1.07,0)*A(.36,0,0)
    part(s,"FloodBank",V(9,4.6,.4),board,"304466",metal)
    for i=-1,1 do for j=-1,1,2 do part(s,"StadiumLamp",V(2.5,1.65,.26),board*F(i*2.83,j,.3),"FFF9D3",neon) end end
   end
  end
  for i=-4,4 do part(s,"Visor",V(8.04,.44,10),F(i*8.06,roofY+1.24,17)*A(-.23,0,0),if i%2==0 then "BCCFEA" else "4373A5",metal) end
  arch("StadiumArch",F(0,roofY+1,19),36,8,18,.83,p[2],neon)
 elseif level==11 then
  for _,side in {-1,1} do
   local x=side*41.7
   for i=0,5 do
    local z=-13+i*13
    local column=part(s,"Olympian",V(19,2.5,2.5),F(x,9.5,z)*A(0,0,math.pi/2),"FFF0DD",marble,true)
    column.Shape=Enum.PartType.Cylinder
    for _,y in {.72,18.75} do part(s,"Capital",V(3.35,1.4,3.35),F(x,y,z),p[2],metal) end
    if i<5 then arch("Portico",F(x,19,z+6.5)*A(0,math.pi/2,0),6.5,6,8,1.42,"FFEADA",marble) end
    if i==0 or i==5 or i==2 then
     for j=1,3 do part(s,"Brazier",V(.54,2.2+j*.82,2.2+j*.82),F(x,19.5+j*.54,z)*A(0,0,math.pi/2),if j==3 then "FFB33C" else "AD6536",metal).Shape=Enum.PartType.Cylinder end
     local ember=part(s,"FlameBowl",V(.25,4,4),F(x,21.32,z)*A(0,0,math.pi/2),"FF9E34",neon)
     ember.Shape=Enum.PartType.Cylinder
     local e=Instance.new("ParticleEmitter");e.Texture="rbxasset://textures/particles/fire_main.dds";e.Color=ColorSequence.new(C("FFEF87"),C("FF6232"));e.Parent=ember
     e.EmissionDirection=Enum.NormalId.Right;e.Rate=11;e.LightEmission=.9;e.Speed=NumberRange.new(6,10);e.Lifetime=NumberRange.new(.45,.6);e.Size=NumberSequence.new(3.2,.25)
    end
   end
  end
  arch("Temple",F(0,roofY,13.5),36,9,16,2.6,"FFF1E4",marble)
  arch("Gilding",F(0,roofY+1.45,13.5),36,9,16,.47,p[2],neon)
 elseif level==12 then
  for i=0,5 do
   local z=-8+11.5*i
   local center=F(0,roofY-3-math.max(0,i-2)*3,z)
   arch("LightDome",center,40,13,16,.65,if i%2==0 then "FFDA86" else "FB66B9",neon)
   for _,side in {-1,1} do
    local y=center.Y
    rod(s,"DomePier",V(side*40,0,z),V(side*40,y,z),.65,p[1],metal)
   end
  end
  rod(s,"DiamondSpine",V(0,roofY+10,-8),V(0,roofY+10,15),.62,"FFE482",neon)
  rod(s,"DiamondSpine",V(0,roofY+10,15),V(0,roofY+1,49.5),.62,"FFE482",neon)
 elseif level==13 then
  for _,side in {-1,1} do
   for k=0,2 do
    local a,b=V(side*(40-k*2),0,17),V(side*(25-k*3),roofY+8-k*3,2)
    rod(s,"CyberSpine",a,b,1.4,"371953",metal)
    rod(s,"PulseLED",a+V(0,0,1),b+V(0,0,1),.44,if k==1 then p[3] else p[2],neon)
   end
  end
  for i=1,3 do ring(s,V(0,roofY+3-i*2,4*i),36-i*4,6,i*5,26,.36,if i==2 then p[3] else p[2]) end
  for j=-8,8 do
   local height=3+math.floor(math.abs(math.sin(j*1.61+.62))*11)
   part(s,"PulseLED",V(2.9,.05,height),F(j*3.5,2.24,6.6-height/2),if j%2==0 then p[2] else p[3],neon)
  end
 elseif level==14 then
  for _,side in {-1,1} do
   for i=1,5 do
    local x,z=side*42.8,12*i-14
    local height=if i%2==0 then 25 else 36
    part(s,"CrystalTower",V(3.2,height,3.2),F(x,height/2,z)*A(0,.78,0),"E2E9F8",marble)
    for _,y in {height-4,height} do part(s,"GoldRim",V(3.62,.8,3.62),F(x,y,z)*A(0,.78,0),p[2],metal) end
    local shard=part(s,"LevitatingShard",V(3.85,3.85,3.85),F(x,height+5,z)*A(.785,.62,.615),if i%2==0 then p[3] else p[2],neon)
    local light=Instance.new("SpotLight");light.Face=Enum.NormalId.Bottom;light.Color=shard.Color;light.Range=24;light.Brightness=1.6;light.Angle=52;light.Parent=shard
   end
  end
  for i=-3,3 do
   local x=i*9.5
   part(s,"IvoryWing",V(9.42,.85,30),F(x,roofY+math.abs(i)*2.1,0)*A(0,0,math.sign(i)*.21),"FFFAEC",marble)
   part(s,"GildedEdge",V(9.5,.9,.42),F(x,roofY+math.abs(i)*2.1,15)*A(0,0,math.sign(i)*.21),p[2],neon)
  end
 elseif level==15 then
  local center=V(0,roofY+7,20)
  local crown=Instance.new("Model");crown.Name="OrbitCrown";crown.Parent=s
  ring(crown,center,40,0,40,36,.77,"FFCA55")
  ring(crown,center-V(0,2,0),39,0,39,36,.39,p[3])
  for i=1,12 do
   local function point(j,y,r) local a=j*math.pi/6;return center+V(r*math.cos(a),y,r*math.sin(a)) end
   local apex=point(i,if i%3==0 then 11 else 7,41)
   for _,a in {-0.5,.5} do rod(crown,"CrownSpire",point(i+a,0,40),apex,.79,"FFCE58",neon) end
   part(crown,"OrbitJewel",V(2.2,2.2,2.2),F(apex)*A(.785,.6,.615),if i%3==0 then p[3] else p[2],neon)
   xray("GalaxyRay",V(if i%2==0 then -38 else 38,13,13+i*3),point(i,-2.8,38),.44,if i%2==0 then p[3] else p[2])
  end
  crown.WorldPivot=F(center)
  for _,side in {-1,1} do
   local mast=V(side*39,roofY,2)
   rod(s,"OrbitMast",V(side*39,0,12),mast,2,p[1],metal)
   for i=1,3 do rod(s,"LightSail",mast,V(side*(38-6*i),roofY-i*2,15),.62,p[3],neon) end
  end
 end
 if level>=10 then
  local cannonX=if level>=12 then {-30,-16,-7,7,16,30} else {-26,-12,12,26}
  for i,x in cannonX do
   nozzle(s,"Flame",i,V(x,2.2,depth/2-.38),p)
   nozzle(s,"Spark",i,V(x,2.2,depth/2-4),p)
   if level>=12 then nozzle(s,"Firework",i,V(x,roofY+.35,-depth/2+3),p) end
  end
 end
 -- Canonical source pivot at local plot ground and z=0. All model geometry fits
 -- the source validator (<110 radius, <=500 visible parts).
 s.Parent=folder
 return s
end
function Factory.Init()
 local folder=Rep:WaitForChild("CustomAssets"):WaitForChild("Upgrades"):WaitForChild("Stage")
 if folder:GetAttribute("StageFactoryRevision")==1 then return end
 local source=folder:WaitForChild("Stage_5")
 for i=3,5 do stripEarly(folder:WaitForChild("Stage_"..i),i) end
 for i=6,15 do
  local old=folder:FindFirstChild("Stage_"..i)
  if old then old:Destroy() end
  venue(folder,i,source)
 end
 folder:SetAttribute("StageFactoryRevision",1)
end
return Factory
