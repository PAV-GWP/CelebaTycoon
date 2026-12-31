--!strict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)
local EconomyMath=require(game:GetService("ReplicatedStorage").Shared.Math.EconomyMath)
local Grid = {}
Grid.items = {
	Merch = { 6, 4, 180, "Киоск мерча", "+5% к кассе" },
	Lounge = { 6, 4, 220, "Лаунж", "+5% слушателей" },
	Light = { 2, 2, 80, "Неоновая пальма", "Свет" },
	Boombox = { 6, 2, 135, "Бумбокс", "Декор" },
	AirDancer = { 4, 4, 150, "Надувной танцор", "Декор" },
	Arch = { 6, 2, 260, "Неоновая арка", "Свет" },
	Statue = { 4, 4, 480, "Золотая статуя", "Декор" },
	Art = { 4, 4, 40, "Винил", "Декор" },
	RoofTrophy = { 4, 4, 0, "Трофей крыш", "Декор" },
} :: { [string]: any }
function Grid.box(id: string, x: number, z: number, r: number)
	local s = Grid.items[id]
	local w, h = s[1] / 2, s[2] / 2
	if r % 180 ~= 0 then
		w, h = h, w
	end
	return { x - w, x + w, z - h, z + h }
end
local function overlap(a: { number }, b: { number })
	return a[1] < b[2] and b[1] < a[2] and a[3] < b[4] and b[3] < a[4]
end
local reasons: {[string]: {string}} = {
	Outside={"За границей двора","Outside the yard"},
	Fans={"Проход фанатов","Fan walkway"},
	Venue={"Мешает постройка арены","Arena structure in the way"},
	Car={"Мешает машина","Vehicle in the way"},
	Neighbor={"Мешает соседний предмет","Another item in the way"},
	DecorLimit={"Лимит двора 12/12","Yard limit 12/12"},
	SpecialLimit={"Этот особый предмет уже выставлен","This special item is already placed"},
	Unavailable={"Предмет недоступен","Item unavailable"},
	Invalid={"Выбери клетку сетки","Choose a grid cell"},
}
function Grid.message(p:any,id:string,reason:string?):string
	local en=p.Settings and p.Settings.Language=="EN"
	if reason=="ContractReserve" then return EconomyMath.reserveText(p) end
	if reason=="Cash" and Grid.items[id] then
		local missing=math.max(0,math.ceil(Grid.items[id][3]-p.Cash))
		return (if en then "Need another $" else "Нужно ещё $")..missing
	end
	local pair=reasons[reason or "Invalid"] or reasons.Invalid
	return pair[if en then 2 else 1]
end
function Grid.uid(v:any,index:number):string
	return v.ItemId.."#"..(v.Variant or v.Uid or tostring(index))
end
function Grid.compact(c:any)
	c.FreeDecor=c.FreeDecor or {}
	local stored,write=0,0
	local active:{[string]:boolean}={}
	for _,v in c.Items do
		if not v.Variant and v.LocalX==nil then
			stored+=1
			if stored>12 then
				local previous=c.FreeDecor[v.ItemId]
                c.FreeDecor[v.ItemId]=(if previous==true then 1 else tonumber(previous) or 0)+1
				continue
			end
		end
		if v.ItemId=="Merch" or v.ItemId=="Lounge" then
			v.BonusActive=v.LocalX~=nil and not active[v.ItemId]
			if v.BonusActive then active[v.ItemId]=true end
		end
		write+=1
		c.Items[write]=v
	end
	for i=#c.Items,write+1,-1 do c.Items[i]=nil end
end
function Grid.quote(p:any,id:string,source:string):(number,string?)
	if not Grid.items[id] then return 0,"Unavailable" end
	if id=="RoofTrophy" and source=="Purchase" then return 0,"Unavailable" end
	if id=="RoofTrophy" and source=="FreeDecor" then
		for _,v in p.Career.Items do
			if v.ItemId==id then return 0,"Unavailable" end
		end
	end
	if source=="Storage" then return 0,nil end
	if source=="FreeDecor" then
		local credit=(p.Career.FreeDecor or {})[id]
		if credit==true or (type(credit)=="number" and credit>=1) then return 0,nil end
		return 0,"Unavailable"
	end
	if source~="Purchase" then return 0,"Unavailable" end
	local price=Grid.items[id][3]
	local allowed,_,reason=EconomyMath.spendQuote(p,price,"Placement")
	if not allowed then return price,if reason=="ContractReserve" then reason else "Cash" end
	return price,nil
end
function Grid.checker(p:any,id:string,r:any,index:number,priorOnly:boolean?):(any,any)->string?
	local selected=p.Career.Items[index]
	local variant=selected and selected.Variant
	local ordinary=0
	local occupied:{{number}}={}
	local blocked:string?=nil
	for i,v in p.Career.Items do
		if priorOnly and i==index then break end
		if i~=index and v.LocalX~=nil then
			if not v.Variant then ordinary+=1
			elseif variant==v.Variant then blocked="SpecialLimit" end
			table.insert(occupied,Grid.box(v.ItemId,v.LocalX,v.LocalZ,v.RotY))
		end
	end
	if not variant and ordinary>=12 then blocked="DecorLimit" end
	-- Match Yard.resize. Boundary margin leaves the actual perimeter fence clear.
	local l = math.clamp(p.Upgrades.Stage, 1, 15)
	local width = if l >= 6 then 58 else 50
	local rear = if l >= 8 then 96 elseif l == 7 then 64 elseif l == 6 then 50 else ({11,32,33,35,36})[l]
	-- Exact footprints plus a modest buffer for rigs/interaction.
	-- Keep the plaza-side crossing open, but do not reserve the whole promenade.
	local zones:{{number}} = {
		{-10,10,29,37}, -- festival gate
		{-4,4,12,29}, -- continuous fan entry
		{-20,-10,28,37}, -- cash window and the small booth
		{-27,-19,35,39}, -- fan capacity screen
		{8,20,16,34.5}, -- starter props and rescue crate, then the press area
	}
	local releases = 0
	for _, a in p.OwnedCelebs do
		releases += a.TracksReleased
	end
	if l == 1 then
		table.insert(zones, {-13,13,-11,3}) -- low stage and equipment
		table.insert(zones, {-9,9,3,23}) -- standing fan slots
		table.insert(zones, if releases == 0 then {-17,-9,6,17} else {-36,-15,-2,14})
	else
		table.insert(zones, {if l>=4 then -44 else -43,-20,-7,11})
		if l >= 8 then
			-- Deck, stadium stands, access steps, catwalk and fan floor.
			-- The outside alley remains open from +/-44 to +/-57.
			table.insert(zones, {-42,42,-96,-3})
			table.insert(zones, {-24,24,-8,12})
		elseif l >= 6 then
			local extent = if l == 6 then 25 else 32
			table.insert(zones, {-extent,extent,if l==6 then -50 else -64,if l==6 then -19 else -30})
			table.insert(zones, {-24,24,if l==6 then -19 else -30,12})
		else
			table.insert(zones, {-22,22,-36,3})
			table.insert(zones, {-9,9,3,23})
		end
	end
	if p.Passes and p.Passes.Legend then
		table.insert(zones, {-46,-26,25,35})
	end
	local fixed=#zones
	if p.Upgrades.Cars > 0 then
		-- Parking apron + vehicle paths from the road, not the rear pocket:
		-- x 44..56 / z -24..-12 stays available on wide stadium plots.
		table.insert(zones, {21,48,-9,if p.Upgrades.Cars>=4 then 28 else 21})
  table.insert(zones, {48,width,-5,19})
	elseif l >= 4 then
		table.insert(zones, {45,49,-5,17}) -- visible legacy barrier
	end
	return function(x:any,z:any):string?
		if not Grid.items[id] or type(x)~="number" or type(z)~="number"
			or x%2~=0 or z%2~=0 or not table.find({0,90,180,270},r) then return "Invalid" end
		if blocked then return blocked end
		local b=Grid.box(id,x,z,r)
		if b[1]<1-width or b[2]>width-1 or b[3]<1-rear or b[4]>35 then return "Outside" end
		for i,area in zones do
			if overlap(b,area) then
				if i<=2 or (i==7 and l==1) or (i==8 and l>1) then return "Fans" end
				if i>fixed and p.Upgrades.Cars>0 then return "Car" end
				return "Venue"
			end
		end
		for _,area in occupied do
			if overlap(b,area) then return "Neighbor" end
		end
		return nil
	end
end
function Grid.valid(p:any,id:string,x:any,z:any,r:any,index:number,rows:{{number}}?):(boolean,string?,{X:number,Z:number}?)
	local check=Grid.checker(p,id,r,index)
	local reason=check(x,z)
	if not reason then return true,nil,nil end
	if reason=="Invalid" or reason=="DecorLimit" or reason=="SpecialLimit" then return false,reason,nil end
	local best=math.huge
	local nearest:{X:number,Z:number}?=nil
	local function consider(xx:number,zz:number)
		local distance=(xx-x)^2+(zz-z)^2
		if distance<best and not check(xx,zz) then
			best=distance
			nearest={X=xx,Z=zz}
		end
	end
	if rows then
		for _,row in rows do consider(math.clamp(x,row[1],row[2]),row[3]) end
	else
		for dx=-12,12,2 do
			for dz=-12,12,2 do consider(x+dx,z+dz) end
		end
	end
	return false,reason,nearest
end
local requests:any=setmetatable({},{__mode="k"})
function Grid.place(p:any,itemUid:string,source:any,cell:any,rotation:any,requestId:any):(boolean,string?)
	local c=p.Career
	local items=c.Items
	local id,index,x,z=itemUid,0,nil :: any,nil :: any
	local modern=type(source)=="string"
	if modern then
		if type(requestId)~="string" or #requestId<1 or #requestId>64 then return false,"Invalid" end
		if requests[p] and table.find(requests[p],requestId) then return false,"Repeat" end
		if source=="Storage" then
			for i,v in items do
				if Grid.uid(v,i)==itemUid then index,id=i,v.ItemId;break end
			end
			if index==0 then return false,"Unavailable" end
		elseif source~="Purchase" and source~="FreeDecor" then return false,"Invalid" end
		if cell~=nil then
			if type(cell)~="table" then return false,"Invalid" end
			x,z=cell.X,cell.Z
			if x==nil or z==nil then return false,"Invalid" end
		end
	else
		if type(requestId)~="number" or requestId%1~=0 or requestId<0 or requestId>#items then return false,"Invalid" end
		index,x,z=requestId,source,cell
		if index>0 and items[index].ItemId~=id then return false,"Unavailable" end
		local credit=(c.FreeDecor or {})[id]
		source=if index>0 then "Storage" elseif credit==true or (type(credit)=="number" and credit>0) then "FreeDecor" else "Purchase"
	end
	if not Grid.items[id] then return false,"Invalid" end
	if x==nil and index>0 then
		local v=items[index]
		if v.LocalX==nil or z~=nil or rotation~=nil then return false,"Invalid" end
		v.LocalX,v.LocalZ,v.RotY=nil,nil,nil
	else
		local reason=Grid.checker(p,id,rotation,index)(x,z)
		if reason then return false,reason end
		local price,denied=Grid.quote(p,id,source)
		if denied then return false,denied end
		if index==0 then
			local v={ItemId=id,Uid=game:GetService("HttpService"):GenerateGUID(false)}
			if source=="FreeDecor" then
				local credit=c.FreeDecor[id]
				c.FreeDecor[id]=if credit==true then 0 else credit-1
			else
				p.Cash-=price
			end
			table.insert(items,v)
			index=#items
		end
		local v=items[index]
		v.LocalX,v.LocalZ,v.RotY=x,z,rotation
	end
	Grid.compact(c)
	if modern then
		local history=requests[p] or {}
		requests[p]=history
		table.insert(history,requestId)
		if #history>128 then table.remove(history,1) end
	end
	return true,nil
end
local function part(parent: Instance, cf: CFrame, name: string, x: number, y: number, z: number, w: number, h: number, d: number, color: string, solid: boolean?, lit: boolean?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = p.CanCollide
	p.CastShadow = p.CanCollide
	p.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.CFrame = cf * CFrame.new(x, y, z)
	p.Size = Vector3.new(w, h, d)
	p.Color = Color3.fromHex(color)
	p.Name = name
	p.Parent = parent
	return p
end

local function disk(p:Part,axis:string):Part
 p.Shape=Enum.PartType.Cylinder
 if axis=="Y" then p.CFrame*=CFrame.Angles(0,0,math.pi/2)
 elseif axis=="Z" then p.CFrame*=CFrame.Angles(0,math.pi/2,0) end
 return p
end
local function sign(p:BasePart,title:string,color:string)
 local g=Instance.new("SurfaceGui")
 g.Face=Enum.NormalId.Back
 g.LightInfluence=.43
 g.CanvasSize=Vector2.new(640,112)
 g.Parent=p
 local l=Instance.new("TextLabel")
 l.Size=UDim2.fromScale(.94,.86)
 l.Position=UDim2.fromScale(.03,.07)
 l.BackgroundTransparency=1
 l.Text=title
 l.Font=Enum.Font.GothamBlack
 l.TextScaled=true
 l.TextColor3=Color3.fromHex(color)
 l.Parent=g
end
local function marker(parent:Instance,name:string,frame:CFrame)
 local p=part(parent,frame,name,0,0,0,.1,.1,.1,"182032")
 p.Transparency=1
end
function Grid.studioSeats(tier:number,vip:boolean?):{CFrame}
 local seats={}
 local function seat(x:number,y:number,z:number)
  table.insert(seats,CFrame.new(x,y,z)*CFrame.Angles(0,math.pi,0))
 end
 if tier==0 then seat(0,0,4.8)
 elseif tier==1 then seat(-2.6,.4,1.35)
 else
  seat(5.15,.4,1.35)
  seat(-4.05,.4,1.35)
  if tier>=3 then seat(-3.9,9.98,-.25) end
  if tier>=4 then seat(-3.9,18.63,-.25) end
 end
 if vip then
  if tier==0 then seat(4,0,4.8) elseif tier==1 then seat(3.9,.4,1.35) elseif tier==2 then seat(.45,.4,1.6) else seat(4.5,9.98,-.25) end
 end
 return seats
end
function Grid.prepareStudio(model:Model,frame:CFrame,tier:number)
 if model:GetAttribute("ToolboxReady")==true then
  local ready=true
  for i=1,math.max(1,tier) do
   local p=model:FindFirstChild("StudioAnchor_"..i)
   if not p or not p:IsA("BasePart") then ready=false; break end
  end
  if ready then return end
 end
 local desk={MixerDesk=true,Leg=true,Monitor=true,Driver=true,Console=true,Fader=true,Slider=true}
 for _,obj in model:GetDescendants() do
  if not obj:IsA("BasePart") then continue end
  local n=obj.Name
  local rel=frame:ToObjectSpace(obj.CFrame)
  if n=="ChairPost" or n=="Seat" or n=="ChairBack" then obj:Destroy()
  elseif (desk :: {[string]:boolean})[n] then
   local high=rel.Position.Y>9.8
   local pos=rel.Position
   local z=if high then -4.95+(pos.Z+3)*.55 else -4.05+(pos.Z+3)*.87
   obj.CFrame=frame*CFrame.new(pos.X,pos.Y,z)*rel.Rotation
   obj.Size*=Vector3.new(1,1,if high then .55 else .87)
   if n=="MixerDesk" then obj.CanCollide=true; obj.CanQuery=true end
  elseif n=="Booth" then
   obj.Size=Vector3.new(.16,7.9,7.68)
   obj.CFrame=frame*CFrame.new(2.78,4.35,-1.35)
   obj.Transparency=.68
   obj.CanCollide=true
   obj.CanQuery=true
  elseif n=="BoothHeader" then obj.CFrame=frame*CFrame.new(5.34,8.1,2.73); obj.Size=Vector3.new(4.9,.8,.42)
  elseif n=="Window" or n=="Front glass" then obj.Transparency=.76 end
 end
 if tier>=1 then
  local function gear(name:string,x:number,y:number,z:number,w:number,h:number,d:number,tint:string,lit:boolean?)
   return part(model,frame,name,x,y,z,w,h,d,tint,false,lit)
  end
  for level=1,(if tier==3 then 2 else 1) do
   local high=level==2
   local y=if high then 12.58 else 3
   local z=if high then -4.92 else -4.05
   local x=if high then -1 elseif tier==1 then 0 else -3
   gear("Display stem",x,y+.62,z-.65,.16,.98,.14,"182032")
   gear("Display shell",x,y+1.48,z-.64,3.58,1.58,.16,"121728")
   gear("Arrangement",x,y+1.48,z-.53,3.37,1.38,.04,"20365B")
   for j=1,10 do
    gear("Signal",x-1.65+j*.3,y+1.51,z-.49,.19,.16+.84*math.abs(math.sin(j*1.2)),.035,if j<7 then "43DCCB" else "FFAF53",true)
   end
   for j=0,7 do
    gear("Channel key",x-1.62+j*.46,y+.62,z+.02,.19,.1,.19,if j%3==0 then "FF6C83" else "6DB4E6",true)
   end
   for _,side in {-1,1} do
    gear("Desk cheek",x+side*3.95,y+.12,z,.16,.4,if high then 1.64 else 2.6,"935C46").Material=Enum.Material.Wood
   end
  end
  if tier>=2 then
   for _,side in {-1,1} do
    gear("Booth trim",2.78,4.35,side*3.84-1.35,.23,7.9,.13,"6CDDD2",true)
   end
   for i=1,7 do
    gear("Acoustic fin",2+i*.75,4.6,-5.47,.56,5.5,.22+.17*(i%2),"343452").Material=Enum.Material.Fabric
   end
   disk(gear("Shock mount",5,4.65,-3,.12,.89,.89,"CF9757"),"Y")
   disk(gear("Filter rim",5,5.14,-2.44,.085,1.05,1.05,"101726"),"Z")
   disk(gear("Pop screen",5,5.14,-2.38,.035,.91,.91,"41495F"),"Z").Material=Enum.Material.Fabric
   gear("Filter arm",5,4.54,-2.45,.07,.48,.07,"CDCDE1")
   gear("Clamp",5,4.32,-2.7,.09,.1,.62,"AEBED9")
   sign(gear("Session sign",5.24,7.26,5.64,4.1,.76,.14,"481C39"),"ON AIR","FF96A7")
  end
 end
 for i,seat in Grid.studioSeats(tier) do marker(model,"StudioAnchor_"..i,frame*seat) end
end
local function runway(origin:CFrame)
 return origin*CFrame.new(14.15,0,25.25)*CFrame.Angles(0,-math.pi/2,0)
end
function Grid.adFrame(origin:CFrame,index:number,maxSpots:number?):CFrame
 local max=maxSpots or 3
 local spot=if max>=5 then (index-3)*3.25 else (index-2)*5.5
 return runway(origin)*CFrame.new(spot,.09,0)*CFrame.Angles(0,math.pi,0)
end
function Grid.media(parent:Instance,origin:CFrame,maxSpots:number?)
 local zone=Instance.new("Model")
 zone.Name="PressWalk"
 zone.Parent=parent
 local f=runway(origin)
 local function add(n:string,x:number,y:number,z:number,w:number,h:number,d:number,c:string,solid:boolean?,lit:boolean?)
  return part(zone,f,n,x,y,z,w,h,d,c,solid,lit)
 end
 local wall=add("PressWall",0,4,-4.1,16.8,8,.32,"162341",true)
 add("Carpet",0,.045,1,16.5,.09,9.5,"AA183B").Material=Enum.Material.Fabric
 for _,sign in {-1,1} do
  add("Piping",sign*8.08,.098,1,.055,.015,9.48,"F3B964")
  add("Edge",sign*8.21,4,-3.89,.09,7.9,.08,"FFB875",false,true)
 end
 for j=1,(maxSpots or 3) do marker(zone,"AdSpot_"..j,Grid.adFrame(origin,j,maxSpots)) end
 local gui=Instance.new("SurfaceGui")
 gui.Face=Enum.NormalId.Back
 gui.CanvasSize=Vector2.new(1008,480)
 gui.LightInfluence=.45
 gui.Parent=wall
 for row=1,5 do
  local cols=if row==1 then 1 else 4
  for col=1,cols do
   local t=Instance.new("TextLabel")
   t.BackgroundTransparency=1
   t.Font=Enum.Font.GothamBlack
   t.Text=if row==1 then string.upper(Brand.CityNameEn) elseif (row+col)%2==0 then "MUSIC" else "LIVE"
   t.TextColor3=Color3.fromHex(if row==1 then "FFDB94" elseif (row+col)%2==0 then "4DDED0" else "DAE6FF")
   t.TextScaled=true
   t.Size=UDim2.fromScale(.78/cols,if row==1 then .16 else .071)
   t.Position=UDim2.fromScale((col-1+.11)/cols,if row==1 then .035 else .26+(row-2)*.19)
   t.Parent=gui
  end
 end
 zone.PrimaryPart=wall
 wall.PivotOffset=wall.CFrame:ToObjectSpace(f)
 for _,side in {-1,1} do
  for _,z in {-2.9,1.1,5.1} do
   local x=side*7.95
   disk(add("Foot",x,.17,z,.19,.69,.69,"9F7435",true),"Y")
   add("Stanchion",x,1.55,z,.14,2.7,.14,"D7A253",true).Material=Enum.Material.Metal
   disk(add("Finial",x,2.95,z,.27,.35,.35,"FFE7A8"),"Y")
   if z<5 then
    for j=0,5 do
     local t=(j+.5)/6
     local rope=add("Velvet cord",x,2.72-2.55*t*(1-t),z+4*t,.12,.12,.77,"C82245")
     rope.CFrame*=CFrame.Angles(math.atan(.6375*(1-2*t)),0,0)
     rope.Material=Enum.Material.Fabric
    end
   end
  end
 end
 for _,x in {-5.6,0,5.6} do
  local camera=f*CFrame.new(x,0,8.14)
  local function rig(n:string,x1:number,y:number,z:number,w:number,h:number,d:number,tint:string,solid:boolean?,lit:boolean?)
   return add(n,x1,y+.48,z+2.14,w,h,d,tint,solid,lit)
  end
  for i=0,2 do
   local rot=CFrame.Angles(0,i*2*math.pi/3,0)
   local leg=add("Tripod",0,0,0,.105,3.98,.105,"70809F")
   leg.CFrame=camera*rot*CFrame.new(.531,1.93,0)*CFrame.Angles(0,0,.27)
  end
  if x==0 then
   local ca=game:GetService("ReplicatedStorage"):FindFirstChild("CustomAssets")
   local props=ca and ca:FindFirstChild("ToolboxProps")
   local source=props and props:FindFirstChild("PromoCamera")
   if source and source:IsA("Model") then
    local actual=source:Clone()
    actual:ScaleTo(actual:GetScale()*1.34)
    actual:PivotTo(camera*CFrame.new(0,3.84,0))
    actual.Parent=zone
    continue
   end
  end
  rig("Housing",x,3.8,6,1.27,.95,.98,"202A45",true)
  rig("Swivel",x,3.29,6,.55,.3,.56,"424D6B")
  if x==0 then
   rig("Viewfinder",x,4.49,6,.77,.47,.64,"222B43")
   rig("Camera LCD",x,3.8,6.51,.83,.6,.04,"529CAF",false,true)
   rig("Tally",x+.48,4.09,5.49,.14,.09,.06,"FF4360",false,true)
   for i=1,4 do disk(rig("Focus ring",x,3.8,5.56-i*.085,.06,.94,.94,"0D1323"),"Z") end
  else
   for _,s in {-1,1} do
    rig("Barn door",x+s*.68,3.8,5.25,.09,1.06,.65,"39445A").CFrame*=CFrame.Angles(0,-.45*s,0)
    rig("Visor",x,3.8+s*.59,5.29,1.33,.07,.61,"39445A").CFrame*=CFrame.Angles(s*.44,0,0)
   end
  end
  local lens=rig("Lens",x,3.8,if x==0 then 5.09 else 5.42,.28,.77,.77,if x==0 then "5DE2F2" else "FFDC98",false,true)
  lens.Shape=Enum.PartType.Cylinder
  lens.CFrame*=CFrame.Angles(0,math.pi/2,0)
 end
end

-- One geometry source for the server, the viewport and the placement preview.
function Grid.draw(id: string, parent: Instance, f: CFrame)
 local custom=game:GetService("ReplicatedStorage"):FindFirstChild("CustomAssets")
 local pool=custom and custom:FindFirstChild("Placement")
 local source=pool and pool:FindFirstChild(id)
 if source and source:IsA("Model") then
  local copy=source:Clone()
  copy:PivotTo(f)
  copy.Parent=parent
  if parent:IsA("Model") then parent.WorldPivot=f end
  return
 end
	local ink, gold, mint = "252743", "FFAD51", "35DCCD"
	local function at(cf: CFrame, ...: any)
		return part(parent,cf,...)
	end
	if not Grid.items[id] then return
	elseif id == "RoofTrophy" then
		at(f,"Plinth",0,0.3,0,3.2,0.6,2.6,ink)
		at(f,"Trim",0,0.65,0,3,0.12,2.4,gold)
		at(f,"Stem",0,1.35,0,0.55,1.4,0.55,gold).Material=Enum.Material.Metal
		for i=1,4 do
			local width=0.85+i*0.36
			at(f,"Cup",0,1.9+i*0.32,0,width,0.34,1.1,gold).Material=Enum.Material.Metal
		end
		for _,side in {-1,1} do
			at(f,"Handle",side*1.35,2.8,0,0.18,0.98,0.35,gold)
			for _,y in {2.35,3.2} do
				at(f,"HandleLink",side*1.04,y,0,0.8,0.16,0.35,gold)
			end
			at(f,"Roof",side*0.65,3.95,0,1.65,0.22,0.45,mint,false,true).CFrame*=CFrame.Angles(0,0,-side*0.55)
		end
		at(f,"Plaque",0,0.32,1.32,1.75,0.32,0.08,gold)
	elseif id == "Arch" then
  for _,s in {-1,1} do
   for j=1,6 do at(f,"Ferrule",s*2.48,j-.21,0,.61,.105,.78,"AF945C").Material=Enum.Material.Metal end
   at(f,"Corner",s*2.02,6.43,0,.26,1.44,.38,"758AAE").CFrame*=CFrame.Angles(0,0,-s*.76)
   for i=1,3 do
    disk(at(f,"Pixel",s*2.48,5.81+i*.29,.37,.075,.18,.18,gold,false,true),"Z")
   end
  end
		for _,a in {-1,1} do
			at(f,"Plinth",a*2.48,.21,0,.99,.42,1.8,ink,true)
			at(f,"Pillar",a*2.48,3.62,0,.48,6.6,.62,ink,true)
			at(f,"Tube",a*2.48,3.62,.33,.22,6.6,.08,mint,false,true)
		end
		at(f,"Crown",0,7,0,5.5,.55,.62,ink,true)
		at(f,"Tube",0,7,.33,5.1,.22,.08,"FF659C",false,true)
		for i=-3,3 do at(f,"Equalizer",i*.42,7.33,0,.27,1.5-.34*math.abs(i),.2,gold,false,true) end
	elseif id == "Boombox" then
		at(f,"Case",0,1.45,0,5.64,2.9,1.65,"D45067",true)
		at(f,"Dashboard",0,1.46,.85,5.36,2.61,.09,ink)
		for _,a in {-1,1} do
			at(f,"Handle",a*1.12,3.24,0,.2,.74,.3,ink)
			for i,d in {1.91,1.65,1.21,.58} do
				local cone=at(f,"Cone",a*1.56,1.32,.88+i*.025,.04,d,d,({gold,"313652","161B2D",mint})[i])
				cone.Shape=Enum.PartType.Cylinder
				cone.CFrame*=CFrame.Angles(0,math.pi/2,0)
			end
		end
		for _,s in {-1,1} do
   at(f,"Edge guard",s*2.84,1.44,0,.19,2.88,1.77,"222B41",true)
   for i=0,7 do
    local a=i*math.pi/4
    at(f,"Bolt",s*1.56+.893*math.cos(a),1.32+.893*math.sin(a),.944,.075,.075,.05,"FFE6B6")
   end
   for j=0,2 do
    disk(at(f,"Dial",s*(1.14+j*.47),2.49,.9,.14,.28,.28,"B5CAE0"),"Z")
    at(f,"Index",s*(1.14+j*.47),2.54,.98,.042,.106,.03,ink)
   end
  end
  at(f,"Tape well",0,.68,.918,1.1,.58,.09,"768EAB")
  for _,s in {-1,1} do disk(at(f,"Reel",s*.23,.68,.964,.06,.26,.26,ink),"Z") end
  at(f,"Tuner",0,2.31,.918,1.44,.48,.08,"0C162A")
  for i=-5,5 do at(f,"FM",i*.117,2.34,.967,.03,if i%2==0 then .24 else .12,.02,"E3EFFF") end
  for i=0,4 do at(f,"Key",1.34+.25*i,2.98,0,.2,.19,.45,if i==0 then "F64367" else "373953") end
  at(f,"Grip",0,3.6,0,2.42,.22,.3,ink)
		for i=-2,2 do at(f,"Meter",i*.19,1.48,.93,.12,.56+.36*math.cos(i*2),.08,mint,false,true) end
	elseif id == "AirDancer" then
		at(f,"Blower",0,.54,0,2.5,1.08,2.5,ink,true)
		for j=-2,2 do at(f,"Vent",j*.35,.55,1.26,.18,.6,.04,mint) end
		local function tube(a:Vector3,b:Vector3,width:number,tint:string)
   local delta=b-a
   local mid=(a+b)*.5
   local obj=at(f,"Nylon",0,0,0,delta.Magnitude+.15,width,width,tint)
   obj.Material=Enum.Material.Fabric
   obj.Shape=Enum.PartType.Cylinder
   obj.CFrame=f*CFrame.new(mid)*CFrame.Angles(0,0,math.atan2(delta.Y,delta.X))
  end
  local V=Vector3.new
  local points={V(0,1,0),V(-.32,2.25,0),V(-.27,2.59,0),V(.26,3.8,0),V(-.16,4.83,0),V(.15,5.44,0),V(.15,6.45,0)}
  for j=1,#points-1 do tube(points[j],points[j+1],1.3,if j==2 then gold else "F34C69") end
  local face=f*CFrame.new(.15,5.94,0)
  for _,s in {-1,1} do
   disk(at(face,"Eye",s*.245,.08,.61,.082,.33,.33,"FFF6DA"),"Z")
   disk(at(face,"Pupil",s*.245,.08,.66,.04,.17,.17,ink),"Z")
   tube(V(0,4.5,0),V(1.16*s,4.93,0),.47,"F34C69")
   tube(V(1.16*s,4.93,0),V(1.68*s,5.94+s*.38,0),.43,gold)
   for j=-1,1 do at(f,"Ribbon",s*1.68+j*.11,6.06+s*.38,0,.07,.47,.13,mint).CFrame*=CFrame.Angles(0,0,-.27*j) end
  end
  for j=-2,2 do
   at(face,"Smile",j*.113,-.255+.024*j*j,.63,.136,.078,.055,ink).CFrame*=CFrame.Angles(0,0,j*.32)
   at(face,"Tuft",j*.2,.78,0,.14,.65,.18,gold).CFrame*=CFrame.Angles(0,0,-.27*j)
  end
 elseif id == "Statue" then
		at(f,"Plinth",0,.64,0,3.72,1.28,3.72,ink,true)
		at(f,"Inlay",0,1.3,0,3.52,.1,3.52,gold)
		local mic=f*CFrame.new(-.36,1.33,0)*CFrame.Angles(0,0,-.23)
		for i=1,4 do
			local rod=at(mic,"Gilt",0,i-.5,0,1,.5+i*.09,.5+i*.09,gold,true)
			rod.Shape=Enum.PartType.Cylinder
			rod.CFrame*=CFrame.Angles(0,0,math.pi/2)
			rod.Material=Enum.Material.Metal
		end
		for i=-4,4 do
			local w=math.sqrt(1.01-(i*.24)^2)*1.88
			local ring=at(mic,"Grille",0,4.86+i*.21,0,.21,w,w,if i%2==0 then "FFDB76" else "BF791C")
			ring.Shape=Enum.PartType.Cylinder
			ring.CFrame*=CFrame.Angles(0,0,math.pi/2)
			ring.Material=Enum.Material.Metal
		end
	elseif id == "Merch" then
		at(f,"Counter",0,1.32,1.14,5.76,2.64,1.36,ink,true)
  at(f,"Walnut",0,2.72,1.14,5.97,.18,1.55,"CE885E",true).Material=Enum.Material.Wood
  sign(at(f,"Brand",0,1.4,1.84,4.61,.9,.08,"13192E"),Brand.MerchName,"FFDDAB")
  at(f,"Backdrop",0,2.89,-1.77,5.6,5.72,.17,"185466",true)
  at(f,"Rail",0,5,-1.3,5.4,.1,.12,gold)
  for _,s in {-1,1} do
   for _,z in {-1.61,1.58} do at(f,"Post",2.78*s,3,z,.165,6,.165,gold,true).Material=Enum.Material.Metal end
   at(f,"Edge",s*2.51,1.36,1.83,.063,2.44,.05,mint,false,true)
  end
  for j=-1,1 do
   local col=({"F1748D","FCD5A0","60DCCD"})[j+2]
   local x=j*1.71
   at(f,"Hanger",x,4.91,-1.3,.08,.33,.09,"EEDAB8")
   at(f,"Tee",x,3.98,-1.29,.99,1.55,.13,col).Material=Enum.Material.Fabric
   for _,s in {-1,1} do at(f,"Sleeve",x+s*.59,4.4,-1.29,.4,.59,.14,col).CFrame*=CFrame.Angles(0,0,s*.45) end
   at(f,"Logo",x,4.05,-1.19,.34,.34,.05,ink).CFrame*=CFrame.Angles(0,0,.785)
   disk(at(f,"Collar",x,4.69,-1.19,.06,.32,.32,"185466"),"Z")
   for i=1,3 do at(f,"Fold",x,2.75+.14*i,1.09,1.13,.13,.83,if i==2 then "FBE6CA" else col) end
  end
  for j=-3,3 do
   local col=if j%2==0 then "FFF0D6" else "DC426B"
   for _,s in {-1,1} do at(f,"Canvas",j*.84,6.3,s*.94,.84,.15,2.05,col).CFrame*=CFrame.Angles(.36*s,0,0) end
   at(f,"Valance",j*.84,5.73,1.88,.84,.49,.11,col)
   disk(at(f,"Bulb",j*.84,5.47,1.87,.1,.19,.19,"FFCE7A",false,true),"Z")
  end
 elseif id=="Lounge" then
  local wood="AF724D"
  for _,s in {-1,1} do
   for _,z in {-1.59,.3} do at(f,"Leg",s*2.55,.29,z,.26,.58,.26,wood,true).Material=Enum.Material.Wood end
   at(f,"Armrest",s*2.55,1.18,-.59,.57,1.36,2.51,"254956",true)
   at(f,"Arm cap",s*2.55,1.89,-.59,.6,.12,2.51,wood).Material=Enum.Material.Wood
   for j=1,4 do at(f,"Slat",s*2.85,.48+.31*j,-.59,.07,.12,2.29,"CB9366") end
  end
  at(f,"Teak base",0,.61,-.64,5.54,.32,2.43,wood,true).Material=Enum.Material.Wood
  at(f,"Seat back",0,1.59,-1.7,4.67,2.16,.26,"193846",true)
  for j=-1,1 do
   local x=j*1.48
   at(f,"Seat pad",x,1,-.41,1.44,.48,1.91,"3C8989",true).Material=Enum.Material.Fabric
   at(f,"Piping",x,1.06,.55,1.44,.04,.04,"D6EFE8")
   local pad=at(f,"Back cushion",x,1.99,-1.22,1.44,1.63,.49,"46ABAC",true)
   pad.Material=Enum.Material.Fabric
   pad.CFrame*=CFrame.Angles(-.16,0,0)
   if j~=0 then
    local pillow=at(f,"Throw pillow",x*1.13,1.81,-.67,.95,.95,.36,if j<0 then "FFC26D" else "FC9387")
    pillow.Material=Enum.Material.Fabric
    pillow.CFrame*=CFrame.Angles(-.24,0,j*.24)
    at(f,"Stitch",x*1.13,1.81,-.46,.32,.32,.04,"FFF0CE").CFrame*=CFrame.Angles(0,0,.785)
   end
  end
  disk(at(f,"Bistro table",.45,1.24,1.28,.15,1.33,1.33,"EAC186",true),"Y")
  disk(at(f,"Pedestal",.45,.61,1.28,1.22,.18,.18,ink,true),"Y")
  disk(at(f,"Foot",.45,.07,1.28,.14,.78,.78,ink,true),"Y")
  for _,s in {-1,1} do
   disk(at(f,"Juice",.45+.27*s,1.55,1.29,.45,.27,.27,if s==1 then mint else gold),"Y")
   at(f,"Straw",.45+.27*s,1.89,1.29,.037,.32,.04,"FFFBE2")
  end
  local shade=f*CFrame.new(-1.15,0,.18)
  at(f,"Cantilever",-2.91,3.36,.21,.13,6.72,.13,ink,true)
  at(f,"Bracket",-2.02,6.67,.21,1.87,.12,.13,ink)
  for i=1,6 do
   disk(at(shade,"Parasol",0,6.08+.094*i,0,.106,3.4-i*.46,3.4-i*.46,if i==2 then "FFEAC1" else "E66158"),"Y")
  end
  for i=1,8 do
   local radial=shade*CFrame.Angles(0,i*math.pi/4,0)
   at(radial,"Rib",.76,6.31,0,1.56,.05,.05,"FFEAC1").CFrame*=CFrame.Angles(0,0,-.35)
  end
 elseif id == "Art" then
		at(f, "Stand", 0, 0.84, 0, 3, 1.68, 1.6, ink, true)
		for i, d in { 3.8, 3.5, 1.2, 0.32 } do
			local disk = at(
				f,
				"Vinyl",
				0,
				3.1,
				i * 0.16,
				0.18,
				d,
				d,
				if i % 2 == 1 then gold else ink,
				true,
				i == 1
			)
			disk.Shape = Enum.PartType.Cylinder
			disk.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		end
	else
		disk(at(f,"Planter",0,.51,0,1.02,1.84,1.84,"444A68",true),"Y")
  disk(at(f,"Rim",0,1,0,.12,1.97,1.97,gold),"Y")
  for i=1,8 do
   disk(at(f,"Bark",.11*math.sin(i*.71),.79+i*.55,0,.58,.52-i*.027,.52-i*.027,if i%2==0 then "AC7254" else "765042",true),"Y")
  end
  for i=1,8 do
   local leaf=f*CFrame.Angles(0,i*math.pi/4,0)
   for j=1,3 do
    local blade=at(leaf,"Frond",j*.246,5.32+.36*math.sin(j*1.02)+(i%2)*.29,0,.39,.1,.44-j*.073,if i%2==0 then mint else "66DF8B",false,true)
    blade.CFrame*=CFrame.Angles(0,0,.86-j*.47)
   end
  end
  local light=Instance.new("PointLight")
  light.Color=Color3.fromHex(mint)
  light.Brightness=.42
  light.Range=9
  light.Parent=at(f,"Crown",0,5.32,0,.38,.38,.38,mint,false,true)
 end
end
function Grid.templates(assets:Instance):Folder
 local old=assets:FindFirstChild("Placement")
 local pool=if old and old:IsA("Folder") then old else Instance.new("Folder")
 pool.Name="Placement"
 pool.Parent=assets
 for id in Grid.items do
  local existing=pool:FindFirstChild(id)
  if existing and existing:IsA("Model") then continue end
  local model=Instance.new("Model")
  model.Name=id
  Grid.draw(id,model,CFrame.new())
  local base=assert(model:FindFirstChildWhichIsA("BasePart"))
  base.PivotOffset=base.CFrame:Inverse()
  model.PrimaryPart=base
  model.Parent=pool
 end
 pool.Parent=assets
 return pool
end

-- Lucide sprite atlas, Creator Store model 119136002207552. Static image coordinates only; no third-party executable code.
local atlas: {[string]: {number}} = {
 Home={1,125,850}, Artists={1,450,650}, Venue={1,800,825}, Music={1,125,200},
 Codex={1,800,925}, Hammer={1,400,550}, Drone={1,350,450}, Cash={1,75,300},
 Hype={1,350,525}, XP={1,750,775}, Lock={1,550,500}, Settings={1,650,700},
 Sound={2,0,125}, Teaser={1,400,675}, Air={1,600,650}, Press={1,50,500},
}
local atlasImages={"rbxassetid://134788982523503","rbxassetid://122251837315841"}
local function atlasIcon(parent:Instance,id:string,pos:UDim2,size:UDim2):ImageLabel?
 local cell=atlas[id]
 if not cell then return nil end
 local img=Instance.new("ImageLabel")
 img.Name="Lucide_"..id
 img.BackgroundTransparency=1
 img.Image=atlasImages[cell[1]]
 img.ImageRectSize=Vector2.new(24,24)
 img.ImageRectOffset=Vector2.new(cell[2],cell[3])
 img.ImageColor3=Color3.fromHex(if id=="Codex" or id=="XP" then "FFC758" elseif id=="Cash" then "42E4AE" elseif id=="Hype" then "FF9A4D" else "F4F8FF")
 img.Position=pos;img.Size=size;img.ScaleType=Enum.ScaleType.Fit
 img.Parent=parent
 return img
end
function Grid.symbol(parent:GuiObject,id:string,pos:UDim2,size:UDim2)
 local S=UDim2.fromScale
 local slot=Instance.new("Frame")
 slot.Name="Symbol_"..id
 slot.Position,slot.Size=pos,size
 slot.BackgroundTransparency=1
 slot.Parent=parent
 local square=Instance.new("Frame")
 square.Name="Canvas"
 square.AnchorPoint=Vector2.new(.5,.5)
 square.Position=S(.5,.5)
 square.Size=S(1,1)
 square.BackgroundTransparency=1
 square.Parent=slot
 local fit=Instance.new("UIAspectRatioConstraint")
 fit.AspectRatio=1
 fit.AspectType=Enum.AspectType.FitWithinMaxSize
 fit.Parent=square
 if atlas[id] then
  if id=="Music" then
   square.BackgroundColor3=Color3.fromHex("1DB954")
   square.BackgroundTransparency=0
   local ring=Instance.new("UICorner");ring.CornerRadius=UDim.new(1,0);ring.Parent=square
   atlasIcon(square,id,S(.17,.17),S(.66,.66))
  else
   atlasIcon(square,id,S(.075,.075),S(.85,.85))
  end
  return slot
 end
 local white,ink,sky,gold="F4F8FF","182337","6CD9FF","FFC758"
 local function shape(name:string,x:number,y:number,w:number,h:number,color:string,r:number?,angle:number?)
  local node=Instance.new("Frame")
  node.Name=name
  node.AnchorPoint=Vector2.new(.5,.5)
  node.Position=S(x/100,y/100)
  node.Size=S(w/100,h/100)
  node.BackgroundColor3=Color3.fromHex(color)
  node.Rotation=angle or 0
  node.BorderSizePixel=0
  local corner=Instance.new("UICorner")
  corner.CornerRadius=UDim.new(r or .5,0)
  corner.Parent=node
  node.Parent=square
 end
 if id=="Music" then
  shape("Disc",50,50,94,94,"1DB954")
  for i,h in {24,46,64,39,28} do shape("Wave"..i,50+(i-3)*14,50,8,h,"FFFFFF") end
 elseif id=="Home" then
  shape("Tile",50,50,90,90,"456BC8",.27)
  shape("House",50,60,47,39,white,.14)
  shape("Attic",50,43,34,34,white,.08,45)
  for _,s in {-1,1} do shape("Eave",50+s*15,38,46,10,white,.5,s*39) end
  shape("Door",50,69,13,22,"456BC8",.2)
 elseif id=="Artists" then
  shape("Stem",50,79,8,21,white)
  shape("Base",50,89,39,7,white)
  shape("Yoke",50,55,63,38,white)
  shape("Opening",50,49,49,36,ink)
  shape("Mic",50,34,33,54,sky)
  for j=0,2 do shape("Grille",50,23+10*j,18,4,ink) end
 elseif id=="Venue" then
  for _,s in {-1,1} do
   shape("Truss",50+36*s,50,7,62,white)
   shape("Beam",50+16*s,48,8,40,sky,.45,22*s)
   shape("Spot",50+23*s,29,15,10,gold,.2,22*s)
  end
  shape("Bridge",50,17,86,9,white)
  shape("Stage",50,77,92,11,"A799FF")
  shape("Apron",50,88,60,6,white)
 elseif id=="Codex" then
  for _,s in {-1,1} do
   shape("Handle",50+s*29,37,33,37,gold)
   shape("Opening",50+s*29,36,19,21,ink)
  end
  shape("Post",50,72,10,23,gold)
  shape("Cup",50,40,50,53,gold,.47)
  shape("Rim",50,18,59,10,"FFEA95")
  shape("Shine",39,36,6,20,"FFF1AC")
  shape("Base",50,84,41,9,gold)
  shape("Plinth",50,91,54,6,white)
 elseif id=="Hammer" then
  shape("Grip",43,56,15,77,gold,.32,39)
  shape("Cap",24,79,16,17,"F29339",.28,39)
  shape("Head",60,32,56,25,white,.18,39)
  shape("Face",39,16,12,31,sky,.24,39)
  shape("Claw",82,51,10,23,white,.28,-13)
 elseif id=="Drone" then
  for _,s in {-1,1} do
   shape("Rotor",50+s*29,24,39,7,sky)
   shape("Mount",50+s*29,35,8,17,white)
   shape("Arm",50+s*23,46,36,10,white,.45,-16*s)
   shape("Skid",50+s*24,68,6,24,white,.45,-18*s)
  end
  shape("Shell",50,51,48,24,white)
  shape("Camera",50,66,30,25,"5494FF",.32)
  shape("Lens",50,66,17,17,ink)
  shape("Glass",48,64,7,7,sky)
 end
 return slot
end
-- Local illustrations use no external image IDs.
function Grid.icon(parent: Instance,id:string,pos:UDim2,size:UDim2,source:Model?):ViewportFrame
	local vf=Instance.new("ViewportFrame")
	vf.Name="Art_"..id
	vf.BackgroundTransparency=1
	vf.Active=false
	vf.Ambient=Color3.fromHex("D2DCFC")
	vf.LightColor=Color3.fromHex("FFF0CD")
	vf.LightDirection=Vector3.new(-.6,-.9,-1)
	vf.Position,vf.Size=pos,size
	vf.Parent=parent
	if id=="RoofTrophy" and not source and not atlas[id] then id="Art" end
	if not source and atlas[id] then
		atlasIcon(vf,id,UDim2.fromScale(.08,.08),UDim2.fromScale(.84,.84))
		return vf
	end
	local camera=Instance.new("Camera")
	camera.FieldOfView=34
	camera.Parent=vf
	vf.CurrentCamera=camera
	local F,A,V=CFrame.new,CFrame.Angles,Vector3.new
	if source then
		local model=source:Clone()
		for _,node in model:GetDescendants() do
			if node:IsA("BasePart") then node.Anchored=true
			elseif node:IsA("LuaSourceContainer") or node:IsA("Sound") then node:Destroy() end
		end
		local world=Instance.new("WorldModel",vf)
		model.Parent=world
		local head=model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local center=head.CFrame.Position - V(0,.35,0)
			camera.CFrame=CFrame.lookAt(center+head.CFrame.LookVector*4.9+V(.18,.18,0),center)
		end
		return vf
	end
	local ink,gold,mint,blue,rose,white="1D2841","FFC24D","42E4AE","68B6FF","FF6479","F1F8FF"
	local function block(x:number,y:number,z:number,w:number,h:number,d:number,c:string,angle:number?,round:boolean?)
		local p=part(vf,F(),id,x,y,z,w,h,d,c,false,false)
		p.CFrame*=A(0,0,angle or 0)
		if round then p.Shape=Enum.PartType.Cylinder;p.CFrame*=A(0,math.pi/2,0);p.Size=V(d,h,w) end
	end
	local function disc(x:number,y:number,z:number,d:number,c:string)
		block(x,y,z,d,d,.36,c,0,true)
	end
	if id=="Cash" then
		for i=0,3 do block(0,(i-1.5)*.51,0,4,.46,2.1,if i%2==0 then "188D67" else mint) end
		block(0,0,0,.8,2.2,2.2,white)
		disc(1.05,-.46,1.3,1.68,gold)
		disc(1.05,-.46,1.51,1.1,"DA8A1F")
	elseif id=="XP" then
		for _,s in {-1,1} do disc(s*1.12,.78,0,1.55,"DE8528");disc(s*1.12,.78,.2,.96,ink) end
		block(0,-.96,0,.55,1.2,.6,gold)
		block(0,-1.62,0,2.55,.6,1.5,ink)
		block(0,-1.38,0,2,.19,1.56,gold)
		for j=1,5 do block(0,-.52+j*.38,0,.72+.42*j,.44,1.35,gold) end
		disc(0,.76,.71,1,"FFF0A1")
	elseif id=="Hype" then
		for j=-1,1 do
			local y=if j==0 then .38 else -.36
			local z=if j==0 then .68 else 0
			disc(j*1.28,y+.69,z,1.24,if j==0 then gold else white)
			block(j*1.28,y-.72,z,1.36,1.43,.68,if j==0 then rose else blue)
			for _,s in {-1,1} do block(j*1.28+.86*s,y-.12,z,.36,1.36,.41,gold,-.51*s) end
		end
	elseif id=="Teaser" or id=="Sound" then
		block(-.6,-.85,0,.62,1.78,.65,ink,.31)
		for j=1,6 do block(-1.9+j*.49,.35,0,.52,.65+j*.32,.94,if j==6 then rose else white) end
		for j=-1,1 do block(1.96,.28+j*.83,0,.73,.23,.22,gold,j*.48) end
	elseif id=="Air" then
		block(0,-.18,0,3.8,2.66,.86,blue)
		block(-.59,1.47,0,3.1,.16,.17,white,.43)
		disc(-.72,-.18,.52,1.9,ink)
		disc(-.72,-.18,.76,1.1,mint)
		for j=-1,1 do block(1,-.2+j*.54,.5,1.04,.21,.24,gold) end
	elseif id=="Press" then
		block(-.4,-.54,0,2.76,1.97,1.22,blue)
		for _,s in {-1,1} do disc(-.42+.85*s,1,0,1.72,white);disc(-.42+.85*s,1,.21,.94,ink) end
		for i=1,4 do block(.88+i*.3,-.48,0,.31,.38+i*.41,1.13,gold) end
	elseif id=="Lock" then
		disc(0,.63,0,2.45,white);disc(0,.63,.24,1.43,ink)
		block(0,-.61,.38,3.36,2.42,.88,gold);disc(0,-.55,.93,.8,ink)
	else
		for i=1,4 do block(0,0,0,4.42,.77,.64,white,i*.7854) end
		disc(0,0,.25,3.4,white);disc(0,0,.52,2.22,blue);disc(0,0,.76,1.37,ink)
	end
	camera.CFrame=CFrame.lookAt(V(2.2,2.42,8.35),V(0,0,0))
	return vf
end

-- Keep the guide outside the label and off the input surface.
function Grid.guideArrow(target:GuiObject, marker:UIStroke)
 local arrow=Instance.new("Frame")
 arrow.Name="GuideArrow"
 arrow.BackgroundTransparency=1
 arrow.Size=UDim2.fromOffset(22,16)
 arrow.AnchorPoint=Vector2.new(.5,1)
 arrow.Position=UDim2.new(.75,0,0,-6)
 arrow.ZIndex=target.ZIndex+3
 arrow.Parent=target
 for _,sign in {-1,1} do
  for thickness=6,4,-2 do
   local arm=Instance.new("Frame")
   arm.BorderSizePixel=0
   arm.AnchorPoint=Vector2.new(.5,.5)
   arm.Size=UDim2.fromOffset(13,thickness)
   arm.Position=UDim2.new(.5,sign*4,.5,0)
   arm.Rotation=-sign*40
   arm.BackgroundColor3=Color3.fromHex(if thickness==6 then "59401B" else "FFE58C")
   arm.ZIndex=arrow.ZIndex+6-thickness
   arm.Parent=arrow
  end
 end
 local bounce=game:GetService("TweenService"):Create(arrow,TweenInfo.new(.54,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.new(.75,0,0,3)})
 bounce:Play()
 marker.Destroying:Connect(function() arrow:Destroy() end)
end
return Grid
