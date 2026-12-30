--!strict
-- D1 reserve plot land, while preserving the original center and authored street buildings.
local Resize={}
local V,F=Vector3.new,CFrame.new
local function move(p:BasePart,x:number,z:number)
    p.CFrame+=V(x,0,z)
end
local function resize(p:BasePart,x:number?,z:number?)
    local s=p.Size
    p.Size=V(x or s.X,s.Y,z or s.Z)
end
local function worldRect(p:BasePart,x:number,z:number,w:number,d:number)
    p.CFrame=F(x,p.Position.Y,z)
    resize(p,w,d)
end
local function displace(model:Model)
    local box,_=model:GetBoundingBox()
    local x,z=box.Position.X,box.Position.Z
    local dx=if math.abs(z)>195 then x*.32 elseif math.abs(x)>115 then math.sign(x)*68 else 0
    local dz=if math.abs(z)>195 then math.sign(z)*24 elseif math.abs(x)>115 then z*.08 else 0
    model:PivotTo(model:GetPivot()+V(dx,0,dz))
end
local function alignBoulevard(city:Instance)
 if city:GetAttribute("MusicPromenade")==2 then return end
 local park=city:FindFirstChild("TreesLampsAndBenches")
 local plaza=city:FindFirstChild("FestivalPlaza")
 local lamps=city:FindFirstChild("BoulevardFurniture")
 if not (park and plaza and lamps) then return end
 local function pool(folder:Instance,key:string)
  local items={}
  for _,obj in folder:GetChildren() do if obj.Name==key and obj:IsA("PVInstance") then table.insert(items,obj) end end
  return items
 end
 local pots=pool(park,"Circular planter")
 local lawns=pool(park,"Lawn inside planter")
 local trees=pool(park,"OakSmall")
 local benches=pool(park,"WalnutBench")
 local trash=pool(plaza,"TrashBin")
 local posts=pool(plaza,"Bollard")
 if #trees==0 or #pots==0 or #lawns==0 then return end
 local function center(obj:any,x:number,z:number)
  local cf=obj:GetPivot()
  local pos=cf.Position
  local trunk=obj:FindFirstChild("Trunk",true)
  if trunk and trunk:IsA("BasePart") then pos=trunk.Position end
  obj:PivotTo(cf+V(x-pos.X,0,z-pos.Z))
 end
 for _,o in pool(park,"Oak") do o:Destroy() end
 local function take(list:any,i:number)
  if not list[i] then
   local copy=list[(i-1)%#list+1]:Clone()
   copy.Parent=list[1].Parent;list[i]=copy
  end
  return list[i]
 end
 local i,j,k=0,0,0
 for _,side in {-1,1} do
  for _,dir in {-1,1} do
   k+=1
   for _,z in {45,83,96,141} do
    i+=1
    for _,list in {pots,lawns,trees} do center(take(list,i),side*41,dir*z) end
   end
   for _,z in {74,113} do
    j+=1
    local seat=take(benches,j)
    if math.sign(seat:GetPivot().Position.X)~=side then seat:PivotTo(seat:GetPivot()*CFrame.Angles(0,math.pi,0)) end
    center(seat,side*41,z*dir)
   end
   center(take(trash,k),side*41,58*dir)
   for n,z in {44,83,96} do center(take(posts,(k-1)*3+n),side*46.5,z*dir) end
  end
 end
 local details=city:FindFirstChild("PlazaDetails")
 if details then
  for _,v in pool(details,"Planter uplight") do local x=v:GetPivot().Position;center(v,41*math.sign(x.X),45*math.sign(x.Z)+2.6) end
 end
 for _,p in lamps:GetChildren() do
  if p:IsA("BasePart") and math.abs(p.Position.X)<45 then
   local z=math.abs(p.Position.Z)
   if math.abs(z-41)<.1 or math.abs(z-101)<.1 or math.abs(z-129)<.1 or math.abs(z-143)<.1 then
    local target=if z<60 then 54 elseif z<110 then 89.5 else 118
    p.CFrame+=V(4.5*math.sign(p.Position.X),0,math.sign(p.Position.Z)*(target-z))
   end
  end
 end
 city:SetAttribute("MusicPromenade",2)
end
function Resize.Apply(city:Instance)
    alignBoulevard(city)
    if city:GetAttribute("CityLayoutVersion")==15 then return end
    local avenue:BasePart?=nil
    local dash:BasePart?=nil
    local cross:BasePart?=nil
    for _,obj in city:GetChildren() do
        if not obj:IsA("BasePart") then continue end
        local x,z=obj.Position.X,obj.Position.Z
        if obj.Name=="Avenue" then
            if math.abs(x)>100 then worldRect(obj,math.sign(x)*194,0,24,433)
            else worldRect(obj,0,math.sign(z)*204,412,24) end
            avenue=obj
        elseif obj.Name=="RoadDash" then
            if not dash then dash=obj:Clone() end
            obj:Destroy()
        elseif obj.Name=="Crosswalk" then
            if not cross then cross=obj:Clone() end
            obj:Destroy()
        elseif obj.Name=="ParkingAccess" then
            worldRect(obj,math.sign(x)*121,math.sign(z)*64,146,11.8)
        elseif obj.Name=="PedestrianEdge" then
            worldRect(obj,math.sign(x)*47.4,0,.24,382)
        elseif obj.Name=="Boulevard" then
            worldRect(obj,0,0,96,384)
        elseif obj.Name=="CityFoundation" then
            resize(obj,620,600)
        end
    end
    if dash then
        local function mark(x:number,z:number,horizontal:boolean)
            local p=dash:Clone()
            p.CFrame=F(x,.026,z)
            p.Size=if horizontal then V(5,.025,.16) else V(.16,.025,5)
            p.Parent=city
        end
        for sign=-1,1,2 do
            for z=-184,184,12 do
                if math.abs(math.abs(z)-64)>11 and math.abs(math.abs(z)-128)>8 and math.abs(z)>8 then
                    mark(sign*194,z,false)
                end
            end
            for x=-176,176,12 do mark(x,sign*204,true) end
        end
        dash:Destroy()
    end
    if cross then
        local function stripe(x:number,z:number,horizontal:boolean)
            local p=cross:Clone()
            p.CFrame=F(x,.04,z)
            p.Size=if horizontal then V(.66,.035,5.5) else V(5.5,.035,.66)
            p.Parent=city
        end
        for sign=-1,1,2 do
            for _,z in {-158,-128,-64,0,64,128,158} do
                for j=-6,6 do stripe(sign*194+j*1.52,z,true) end
            end
            for _,x in {-174,174} do
                for j=-6,6 do stripe(x,sign*204+j*1.52,false) end
            end
        end
        cross:Destroy()
    end
    local sidewalks=city:FindFirstChild("Sidewalks")
    if sidewalks then
        for _,obj in sidewalks:GetChildren() do
            if not obj:IsA("BasePart") then continue end
            local x,z=obj.Position.X,obj.Position.Z
            if math.abs(x)>100 then
                move(obj,math.sign(x)*68,0)
                resize(obj,nil,433)
            else
                move(obj,0,math.sign(z)*24)
                resize(obj,410,nil)
            end
        end
    end
    -- Whole rows of street buildings move together, so windows and rooftop decorations never separate.
    for _,key in {"BrickQuarter","SkylineLandmarks"} do
        local models=city:FindFirstChild(key)
        if models then
            for _,obj in models:GetChildren() do
                if obj:IsA("Model") then
                    displace(obj)
                    if key=="SkylineLandmarks" then
                        local b=obj:GetBoundingBox().Position
                        local x=if b.X<0 then -341 else 341
                        obj:PivotTo(obj:GetPivot()+V(x-b.X,0,0))
                    end
                end
            end
        end
    end
    local outer=city:FindFirstChild("OuterBlocks")
    if outer then
        for _,obj in outer:GetChildren() do
            if obj:IsA("BasePart") then
                local x,z=obj.Position.X,obj.Position.Z
                move(obj,if math.abs(x)>140 then math.sign(x)*68 else 0,
                    if z < -226 and z > -325 and math.abs(x)<218 then -106 elseif math.abs(z)>168 then math.sign(z)*24 else 0)
            end
        end
    end
    local lamps=city:FindFirstChild("BoulevardFurniture")
    if lamps then
        for _,obj in lamps:GetChildren() do
            if obj:IsA("BasePart") and math.abs(obj.Position.X)>100 then
                local z=obj.Position.Z
                move(obj,math.sign(obj.Position.X)*68,z*(433/385-1))
            end
        end
    end
    -- Stage 15 land ends at abs(X)=180. Outer curb is abs(X)=206;
    -- Stage 1 gates still face the open, landmark-lined boulevard.
    city:SetAttribute("CityLayoutVersion",15)
end
return Resize

