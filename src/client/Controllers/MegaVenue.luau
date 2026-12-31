--!nonstrict
-- Local royalty pack. All geometry is relative to the installed deck and gate.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local Au,ice,dark,velvet=C("FFBF40"),C("36FFF0"),C("141426"),C("770E38")
local neon,metal=Enum.Material.Neon,Enum.Material.Metal
local function build(r,plot,player,stage)
 local model=Instance.new("Model");model.Name="ObsidianCrown";model.Parent=r.group
 local origin=(plot:GetAttribute("YardOrigin") or plot:GetPivot())*F(0,1,0)
 local deck=stage:FindFirstChild("Deck") or stage.PrimaryPart
 if not deck then return end
 local z=origin:PointToObjectSpace(deck.Position).Z
 local half=math.clamp(deck.Size.X*.5+3,14,42)
 local dz=math.clamp(deck.Size.Z*.5,4,16)
 local h=math.max(stage:GetAttribute("RoofHeight") or 0,if half<20 then 17 else 25)+3
 local face=z+dz-.4
 local chasers,bars,beams,bursts={},{},{},{}
 local function make(name,size,cf,color,mat,shape)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Size=size;p.CFrame=origin*cf;p.Material=mat or metal;p.Color=color
 if shape then p.Shape=shape end;p.Parent=model;return p
 end
 local function rod(a,b,d,col,mat,key)
 return make(key or "GoldTruss",V(d,d,(b-a).Magnitude),CFrame.lookAt((a+b)*.5,b),col,mat)
 end
 local function plaque(p,msg,col)
 local g=Instance.new("SurfaceGui",p);g.Face=Enum.NormalId.Back;g.CanvasSize=Vector2.new(1200,math.floor(1200*p.Size.Y/p.Size.X));g.LightInfluence=0
 local l=Instance.new("TextLabel",g);l.Size=UDim2.fromScale(.96,.95);l.Position=UDim2.fromScale(.02,.025)
 l.BackgroundTransparency=1;l.Font=Enum.Font.GothamBlack;l.TextScaled=true;l.TextColor3=col;l.Text=msg;l.AutoLocalize=false
 end
 local width=half*2
 for _,d in {0,-math.min(dz*1.35,12)} do
 for _,y in {h-1.6,h} do make("Truss rail",V(width,.36,.38),F(0,y,face+d),Au) end
 for i=0,15 do local x=-half+width*i/16
 rod(V(x,h-1.6*(i%2),face+d),V(x+width/16,h-1.6*((i+1)%2),face+d),.22,Au)
 if d==0 then table.insert(chasers,make("Chase",V(width/17,.28,.32),F(x+width/32,h-1.95,face+.25),ice,neon)) end
 end end
 local peak=math.clamp(half*.43,5.5,12)
 local last
 for i=-6,6 do
 local x=half*i/6
 local pos=V(x,h+(if i%2==0 then peak*(1-math.abs(i)*.07) else .85),face)
 if last then rod(last,pos,.6,Au);rod(last+V(0,0,.32),pos+V(0,0,.32),.15,Au,neon) end
 if i%2==0 then
 local gem=if i==0 then 2.45 else 1.37
 make("Aurora jewel",V(gem,gem,gem),F(pos)*A(0,.64,.7854),ice,neon)
 rod(V(x,h,face),pos,.23,Au)
 end;last=pos
 end
 local previous=stage:FindFirstChild("Marquee")
 if previous then
 r.hidden={}
 for _,v in {previous,table.unpack(previous:GetDescendants())} do
 if v:IsA("BasePart") then r.hidden[v]=v.LocalTransparencyModifier;v.LocalTransparencyModifier=1
 elseif v:IsA("SurfaceGui") then r.hidden[v]=v.Enabled;v.Enabled=false end
 end end
 local sign=make("Marquee",V(width*.55,math.max(2.6,width*.073),.49),F(0,h-.6,face+.43),dark)
 plaque(sign,"★   MEGA ARENA   ★",Au)
 if half<19 then
 local wall=make("Star backdrop",V(21,10,.4),F(0,8,z-5.3),dark)
 plaque(wall,"MUSIC  •  LIVE",ice)
 make("Obsidian fascia",V(22,2.95,.56),F(0,1.475,z-5.3),dark)
 for _,x in {-10.8,10.8} do make("Rear frame",V(.55,13,.83),F(x,6.5,z-5.3),Au) end
 for _,y in {2.9,13.1} do make("Rim",V(21.3,.24,.52),F(0,y,z-5.3),Au,neon) end
 end
 for _,side in {-1,1} do
 local x=half*side
 make("Obsidian spire",V(4.5,h,2.4),F(x,h/2,face),dark)
 for _,dx in {-2.15,2.15} do make("Gilt edge",V(.24,h,.3),F(x+dx,h/2,face+1.23),Au,neon) end
 for i=-2,2 do
 local b=make("Spectrum",V(.57,3,.19),F(x+i*.73,4,face+1.3),if i%2==0 then ice else Au,neon)
 table.insert(bars,{p=b,x=x+i*.73,phase=i+side*2}) end
 for j=0,3 do
 local x1=side*half*(.23+.24*j)
 local fixture=make("Laser",V(1.3,1.3,1.3),F(x1,h+.25,face-2),Au,metal,Enum.PartType.Ball)
 local a,b=Instance.new("Attachment",fixture),Instance.new("Attachment",fixture)
 local ray=Instance.new("Beam");ray.Width0=.3;ray.Width1=3.8;ray.LightEmission=1;ray.FaceCamera=true;ray.Transparency=NumberSequence.new(.2,.94)
 ray.Color=ColorSequence.new(if j%2==0 then ice else Au);ray.Attachment0=a;ray.Attachment1=b;ray.Enabled=false;ray.Parent=fixture
 table.insert(beams,{ray,b,side,j})
 end
 end
 local function runner(start,finish,y,wide)
 if finish<=start then return end
 local mid=(finish+start)/2;local len=finish-start
 make("Gold carpet",V(wide,.055,len),F(0,y+.045,mid),Au,Enum.Material.Fabric)
 make("Velvet inset",V(wide-.88,.025,len),F(0,y+.087,mid),C("AA5315"),Enum.Material.Fabric)
 for _,side in {-1,1} do
 make("Path light",V(.09,.06,len),F(side*(wide/2-.23),y+.09,mid),C("FFDA79"),neon)
 local lastP
 local n=math.max(1,math.floor(len/7))
 for i=0,n do
 local p=V(side*(wide/2+.24),y,start+.3+(len-.6)*i/n)
 make("Stanchion",V(.21,2.18,.21),F(p+V(0,1.1,0)),Au)
 make("Finial",V(.48,.48,.48),F(p+V(0,2.26,0)),Au,metal,Enum.PartType.Ball)
 if lastP then local midP=(lastP+p)*.5+V(0,1.48,0)
 rod(lastP+V(0,2,0),midP,.135,velvet,Enum.Material.Fabric,"Rope")
 rod(midP,p+V(0,2,0),.135,velvet,Enum.Material.Fabric,"Rope") end
 lastP=p
 end end end
 local cat=stage:FindFirstChild("Catwalk",true)
 local stop=face+1.3
 if cat and cat:IsA("BasePart") then
 local c=origin:PointToObjectSpace(cat.Position)
 stop=c.Z+cat.Size.Z/2
 runner(c.Z-cat.Size.Z/2,stop,c.Y+cat.Size.Y/2,6)
 end
 runner(stop+.1,34,0,6.6)
 for i=1,6 do
 local x=(if i%2==1 then -1 else 1)*math.min(half-3,deck.Size.X*.48)*(.36+.24*math.floor((i-1)/2))
 local gun=make("Gold fountain",V(1,.82,1),F(x,origin:PointToObjectSpace(deck.Position).Y+deck.Size.Y/2+.41,face),Au)
 local jet=Instance.new("ParticleEmitter");jet.Texture="rbxasset://textures/particles/sparkles_main.dds";jet.Enabled=false;jet.LightEmission=1
 jet.Color=ColorSequence.new(C("FFFAAF"),Au);jet.Size=NumberSequence.new(.45,0);jet.Speed=NumberRange.new(22,35);jet.Lifetime=NumberRange.new(.59,1.1)
 jet.SpreadAngle=Vector2.new(9,9);jet.Acceleration=V(0,-38,0);jet.Parent=gun
 local cap=Instance.new("Attachment",gun);cap.Position=V(0,19,0)
 local star=jet:Clone();star.SpreadAngle=Vector2.new(180,180);star.Speed=NumberRange.new(6,16);star.Acceleration=V(0,-10,0);star.Parent=cap
 table.insert(bursts,{jet,star})
 end
 local reduced=game:GetService("GuiService")
 local nextBurst=0
 r.step=function(t,cam)
 local near=cam and (cam.CFrame.Position-deck.Position).Magnitude<225
 local live=near and plot:GetAttribute("IsConcertActive")==true
 local motion=not reduced.ReducedMotionEnabled
 local beat=t*math.pi*2*((plot:GetAttribute("ConcertBPM") or 110)/60)
 for _,b in beams do
 b[1].Enabled=live==true
 if live then local a=if motion then t*1.4 else 0
 b[2].Position=V(b[3]*(12+math.cos(a+b[4])*26),55+5*b[4],12+math.sin(a+b[4]*1.7)*36) end end
 if not near then return end
 for i,b in bars do
 local size=(h-5)*(.21+.74*math.abs(math.sin((if motion then beat*.5 else 0)+b.phase*.73)))
 b.p.Size=V(.57,size,.19);b.p.CFrame=origin*F(b.x,1.4+size*.5,face+1.3)
 end
 for i,b in chasers do b.Color=if (i+(if motion then math.floor(t*8) else 0))%6<2 then ice else Au end
 if live and motion and t>=nextBurst then
 for i,b in bursts do b[1]:Emit(21);if i>4 then b[2]:Emit(38) end end
 nextBurst=t+2.18 end
 end
end
return build