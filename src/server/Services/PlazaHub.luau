--!strict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)
-- The plaza is server geometry, the prompts are local entry points only.
-- Purchases, currency, and rewards remain in MonetizationService.
local Rep = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Hub = {}
local C, V, F = Color3.fromHex, Vector3.new, CFrame.new
local navy = C("18243D")
local gold = C("E8B95D")
local plum = C("642349")
local cream = C("FFF1C8")
local stationDefs = {
    {Id="Shop",Title="МАГАЗИН",Subtitle="Пропуски • Бусты",X=-26,Z=-8,Color="51DAC1",Booth=true},
    {Id="Group",Title="КЛУБ "..string.upper(Brand.CityNameRu),Subtitle="Группа • Ежедневные",X=26,Z=-8,Color="AE83FA",Booth=true},
    {Id="Build",Title="ДЕКОР ДВОРА",Subtitle="Коллекция • Стройка",X=-26,Z=8,Color="F7B452",Booth=true},
    {Id="Featured",Title="МЕГА-АРЕНА",Subtitle="Флагманская арена",X=26,Z=8,Color="FFC75D",Booth=false},
    {Id="CaseBasic",Title="КЕЙС АРТИСТА",Subtitle="Открыть коллекцию",X=-9.5,Z=-29,Color="65C5FF",Booth=false},
    {Id="CaseNeon",Title="НЕОНОВЫЙ VIP",Subtitle="Открыть коллекцию",X=9.5,Z=-29,Color="E683FC",Booth=false},
    {Id="CaseLegend",Title="КЕЙС МАГНАТА",Subtitle="Открыть коллекцию",X=0,Z=29.2,Color="FFC756",Booth=false},
}
local function part(parent:Instance,name:string,size:Vector3,cf:CFrame,color:Color3,mat:Enum.Material?,solid:boolean?):Part
    local p=Instance.new("Part")
    p.Name,p.Size,p.CFrame,p.Color=name,size,cf,color
    p.Material=mat or Enum.Material.SmoothPlastic
    p.CastShadow=false
    p.Anchored=true
    p.CanCollide=solid==true
    p.CanQuery=solid==true
    p.CanTouch=false
    p.Parent=parent
    return p
end
local function disk(parent:Instance,name:string,diameter:number,h:number,cf:CFrame,color:Color3,mat:Enum.Material?):Part
    local p=part(parent,name,V(h,diameter,diameter),cf*CFrame.Angles(0,0,math.pi/2),color,mat)
    p.Shape=Enum.PartType.Cylinder
    return p
end
local function label(parent:Instance,title:string,subtitle:string,accent:Color3)
    local board=Instance.new("BillboardGui")
    board.Name="StationTitle";board.Size=UDim2.fromScale(8.7,1.9);board.AlwaysOnTop=false;board.MaxDistance=76
    board.LightInfluence=0;board.Parent=parent
    local card=Instance.new("Frame");card.Size=UDim2.fromScale(1,1);card.BackgroundColor3=navy
    card.BackgroundTransparency=.05;card.BorderSizePixel=0;card.Parent=board
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.13,0);corner.Parent=card
    local stroke=Instance.new("UIStroke");stroke.Color=accent;stroke.Thickness=2;stroke.Parent=card
    for i,value in {title,subtitle} do
        local text=Instance.new("TextLabel")
        text.Name=if i==1 then "StationName" else "StationSubtitle"
        text.Size=UDim2.fromScale(.94,if i==1 then .53 else .33)
        text.Position=UDim2.fromScale(.03,if i==1 then .06 else .6)
        text.Font=if i==1 then Enum.Font.GothamBlack else Enum.Font.GothamMedium
        text.TextScaled=true;text.Text=value;text.TextColor3=if i==1 then cream else accent
        text.BackgroundTransparency=1;text.Parent=card
    end
end
local function install(source:Instance?,parent:Instance,cf:CFrame,limit:Vector3,solid:boolean?):Model?
    if not source or not source:IsA("Model") then return nil end
    local copy=source:Clone()
    for _,obj in copy:GetDescendants() do
        if obj:IsA("LuaSourceContainer") or obj:IsA("Sound") or obj:IsA("AudioPlayer")
            or obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
            obj:Destroy()
        elseif obj:IsA("BasePart") then
            obj.Anchored=true;obj.CanCollide=solid==true and obj.Transparency<.95
            obj.CanTouch=false;obj.CanQuery=obj.CanCollide;obj.CastShadow=false
        end
    end
    copy:PivotTo(F())
    local _,dims=copy:GetBoundingBox()
    if dims.Magnitude<.01 or math.min(dims.X,dims.Y,dims.Z)<.01 then copy:Destroy();return nil end
    local ratio=math.min(limit.X/dims.X,limit.Y/dims.Y,limit.Z/dims.Z)
    copy:ScaleTo(copy:GetScale()*ratio)
    local box,size=copy:GetBoundingBox()
    local delta=box.Position - V(0,size.Y*.5,0)
    copy:PivotTo(cf*F(-delta)*copy:GetPivot())
    copy.Parent=parent
    return copy
end
local function chest(parent:Instance,cf:CFrame,color:Color3):Model
    local m=Instance.new("Model");m.Name="Crate";m.Parent=parent
    local root=part(m,"Shell",V(4.6,2.1,3.2),cf*F(0,1.05,0),navy,Enum.Material.Metal)
    for _,x in { -2.2,2.2 } do
        part(m,"Endplate",V(.22,2.14,3.35),cf*F(x,1.05,0),color,Enum.Material.Metal)
        for _,z in {-1.58,1.58} do
            part(m,"Shield",V(.43,2.2,.26),cf*F(x,1.05,z),gold,Enum.Material.Metal)
        end
    end
    for _,z in {-1.65,1.65} do
        part(m,"Light seal",V(4.3,.15,.06),cf*F(0,1.64,z),color,Enum.Material.Neon)
        part(m,"Latch",V(.72,.76,.22),cf*F(0,1.62,z+.06*math.sign(z)),gold,Enum.Material.Metal)
    end
    for i=-1,1 do
        part(m,"Raised lid",V(1.34,.3,2.9),cf*F(i*1.41,2.2,0),color,Enum.Material.Metal)
    end
    m.PrimaryPart=root;root.PivotOffset=root.CFrame:ToObjectSpace(cf*F(0,1.2,0))
    return m
end
local function station(root:Folder,def:any,templates:Instance?,assets:Instance)
    local accent=C(def.Color)
    local group=Instance.new("Model");group.Name=def.Id;group.Parent=root
    local cf=F(def.X,.18,def.Z)
    cf=CFrame.lookAt(cf.Position,cf.Position+V(-def.X,0,-def.Z))*CFrame.Angles(0,math.pi,0)
    local surface=if def.Booth then 8.3 else 7
    local p=disk(group,"Foundation",surface,.26,cf*F(0,.13,0),navy,Enum.Material.Slate)
    disk(group,"Accent belt",surface-.28,.10,cf*F(0,.27,0),accent,Enum.Material.Neon)
    disk(group,"Inset",surface-.55,.12,cf*F(0,.36,0),C("262D48"),Enum.Material.Metal)
    local promptPart=part(group,"Interact",V(.2,.2,.2),cf*F(0,2,2.8),navy)
    promptPart.Transparency=1
    local prompt=Instance.new("ProximityPrompt")
    prompt.ActionText=if string.sub(def.Id,1,4)=="Case" then "Выбрать" else "Открыть"
    prompt.ObjectText=def.Title
    prompt.RequiresLineOfSight=false;prompt.MaxActivationDistance=9
    prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
    prompt:SetAttribute("HubAction",def.Id)
    prompt.Parent=promptPart
    local signAt=7.6
    if def.Booth then
        local fallback=assets:FindFirstChild("Placement")
        local source=(templates and templates:FindFirstChild("Booth")) or (fallback and fallback:FindFirstChild("Merch"))
        local stand=install(source,group,cf*F(0,.44,0),V(7.65,8.35,6.85),false)
        if stand then
            stand.Name="DisplayKiosk"
            -- Remove template advertising, preserve original geometric detail.
            for _,labelObj in stand:GetDescendants() do
                if labelObj:IsA("SurfaceGui") or labelObj:IsA("BillboardGui") then labelObj:Destroy()
                elseif labelObj:IsA("BasePart") then
                    local color=labelObj.Color
                    if color.R>color.G*1.35 and color.R>color.B*1.35 then labelObj.Color=accent
                    elseif color.R>.74 and color.G>.74 and color.B>.74 then labelObj.Color=C("23405D") end
                end
            end
        end
        local staffFolder=assets:FindFirstChild("Fans")
        local staff=staffFolder and staffFolder:FindFirstChild(if def.Id=="Group" then "Fan_Indigo" elseif def.Id=="Shop" then "Fan_Rose" else "Fan_Stripes")
        -- A clearly visible host next to the window, not embedded in imported solid geometry.
        local model=install(staff,group,cf*F(.3,.79,.52)*CFrame.Angles(0,math.pi,0),V(2.85,3.8,2.28),false)
        if model then model.Name="Host" end
        local propFolder=assets:FindFirstChild("Placement")
        if def.Id=="Build" and propFolder then
            local sample=install(propFolder:FindFirstChild("Boombox"),group,cf*F(-2.2,.54,3.05),V(1.8,1.8,1.1))
            if sample then sample.Name="DecorSample" end
        elseif def.Id=="Group" then
            local box=part(group,"Gift",V(1.4,1.3,1.4),cf*F(-2.2,1.05,3.05),accent)
            part(group,"Ribbon",V(.25,1.31,1.42),box.CFrame,gold)
            part(group,"Ribbon",V(1.42,1.31,.25),box.CFrame,gold)
        end
        part(group,"Marquee band",V(6.6,.18,.2),cf*F(0,4.98,3.39),accent,Enum.Material.Neon)
        signAt=8.85
    else
        local objectCF=cf*F(0,1.38,0)
        local object:Model?
        if def.Id=="Featured" then
            local upgrades=assets:FindFirstChild("Upgrades")
            local stages=upgrades and upgrades:FindFirstChild("Stage")
            object=install(stages and stages:FindFirstChild("Stage_5"),group,objectCF,V(5.2,3.8,5.2))
            if not object then object=install(stages and stages:FindFirstChild("Stage_2"),group,objectCF,V(5.2,3.8,5.2)) end
        else
            object=install(templates and templates:FindFirstChild("Crate"),group,objectCF,V(4.8,3.0,4))
        end
        if not object then object=chest(group,objectCF,accent) end
        object.Name="FloatingDisplay"
        object:SetAttribute("HubFloat",true)
        if string.sub(def.Id,1,4)=="Case" then
            local box,size=object:GetBoundingBox()
            -- External crates retain their texture; a color-coded luminous belt differentiates tiers.
            for _,z in {-1,1} do
                local plate=part(object,"Tier insignia",V(.78,.32,.045),F(box.Position + V(0,size.Y*.16,z*(size.Z/2+.03))),accent,Enum.Material.Neon)
                plate:SetAttribute("HubTrim",true)
            end
        end
        disk(group,"Holographic aperture",surface-1.6,.18,cf*F(0,.54,0),accent,Enum.Material.Neon)
        disk(group,"Core",surface-2,.2,cf*F(0,.57,0),C("233956"),Enum.Material.Metal)
        local light=Instance.new("PointLight")
        light.Color=accent;light.Range=10;light.Brightness=.6;light.Shadows=false;light.Parent=p
        signAt=6.6
    end
    local anchor=part(group,"SignAnchor",V(.12,.12,.12),cf*F(0,signAt,0),navy)
    anchor.Transparency=1
    label(anchor,def.Title,def.Subtitle,accent)
end
local function wheelKiosk(root:Instance,sign:number)
 local set=Instance.new("Model")
 set.Name=if sign<0 then "NorthFortune" else "SouthFortune"
 local origin=CFrame.lookAt(V(0,0,sign*164),V(0,0,0))
 local hue=C(if sign<0 then "68FAE6" else "FFA8E2")
 local hub=Rep.CustomAssets.Hub
 local function station(n:string,at:CFrame,size:Vector3,tint:Color3,lit:boolean?,solid:boolean?)
  return part(set,n,size,origin*at,tint,if lit then Enum.Material.Neon else Enum.Material.Metal,solid)
 end
 station("Podium",F(0,.29,0),V(23,.55,10),navy,false,true)
 station("Marquee edge",F(0,.515,0),V(23.1,.14,10.06),hue,true)
 station("Inlay",F(0,.59,0),V(22.7,.1,9.65),C("29203C"))
 for i=-1,1,2 do
  station("Pillar",F(10.7*i,8,2),V(.63,15,.63),gold)
  station("Strip",F(10.7*i,8,1.65),V(.27,14,.08),hue,true)
 end
 local header=station("FortuneSign",F(0,16.3,1.3),V(22.7,2.7,.66),navy)
 for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
  local surface=Instance.new("SurfaceGui");surface.Face=face;surface.CanvasSize=Vector2.new(1600,180);surface.LightInfluence=.1;surface.Parent=header
  local title=Instance.new("TextLabel");title.Size=UDim2.fromScale(.96,.84);title.Position=UDim2.fromScale(.02,.08);title.Font=Enum.Font.GothamBlack;title.Text="★  КОЛЕСО ФОРТУНЫ  ★";title.TextColor3=gold;title.TextScaled=true;title.BackgroundTransparency=1;title.Parent=surface
 end
 for i=-9,9 do
  station("Bulb",F(i*1.14,17.74,.94),V(.28,.28,.28),if i%2==0 then hue else gold,true).Shape=Enum.PartType.Ball
 end
 local wheel=install(hub:FindFirstChild("PulseWheel"),set,origin*F(-2.8,.65,.3),V(11,14,4.2),false)
 if wheel then wheel.Name="PrizeWheel" end
 local back=station("WheelStand",F(-2.8,5.6,.64),V(7,10,.4),navy,false,true);back.Transparency=1
 local host=install(Rep.CustomAssets.Fans:FindFirstChild("Fan_Stripes"),set,origin*F(6.6,.65,.18),V(4,6.8,4),false)
 if host then
  host.Name="Vendor"
  local head=host:FindFirstChild("Head") :: BasePart
  if head then
   for _,i in {-1,1} do
    local glass=part(set,"Sunglasses",V(.72,.49,.16),head.CFrame*F(.394*i,.08,-head.Size.Z*.54),C("100F26"),Enum.Material.Glass)
    part(set,"Lens glint",V(.29,.06,.02),glass.CFrame*F(-.08,.12,-.091),hue,Enum.Material.Neon)
   end
   part(set,"Bridge",V(.26,.08,.08),head.CFrame*F(0,.12,-head.Size.Z*.55),gold)
  end
 end
 local shelf=station("Showcase",F(6.6,1.66,-1.7),V(5.3,2.09,1.08),C("211934"),false,true)
 station("Counter",F(6.6,2.72,-1.7),V(5.53,.14,1.3),hue,true)
 local deck=hub.PulseSkate:Clone();deck:ScaleTo(.71);deck:PivotTo(shelf.CFrame*CFrame.Angles(0,math.pi/2,0)*CFrame.Angles(0,0,math.pi/2)*F(0,0,0)+origin.LookVector*.89);deck.Parent=set
 local function prompt(key:string,pos:Vector3,object:string,action:string)
  local node=station("Interact",F(pos),V(.2,.2,.2),gold);node.Transparency=1
  local p=Instance.new("ProximityPrompt");p.Name=key;p.ActionText=action;p.ObjectText=object;p.MaxActivationDistance=10.5;p.RequiresLineOfSight=false;p.HoldDuration=0;p.KeyboardKeyCode=Enum.KeyCode.E;p.Parent=node
 end
 prompt("FortunePrompt",V(-2.8,4,-2.4),"Колесо Фортуны","Крутить")
 prompt("VendorPrompt",V(6.6,3,-2.5),"Транспорт","К торговцу")
 set.Parent=root
end
function Hub.Init()
    local city=Workspace:WaitForChild("CelebaCityDecor")
    if city:FindFirstChild("PlazaHub") then return end
    local root=Instance.new("Folder");root.Name="PlazaHub";root.Parent=city
    wheelKiosk(root,-1);wheelKiosk(root,1)
    for _,dir in {0,90,180,270} do
        local cf=CFrame.Angles(0,math.rad(dir),0)
        part(root,"Velvet promenade",V(5.2,.06,17.4),cf*F(0,.193,23.9),if dir%180==0 then plum else C("702F47"),Enum.Material.Fabric)
        for _,side in {-1,1} do
            part(root,"Gold binding",V(.12,.025,17.4),cf*F(side*2.52,.234,23.9),gold,Enum.Material.Metal)
            for _,z in {17.6,22.2} do
                local at=cf*F(side*2.95,.22,z)
                disk(root,"Stanchion base",.68,.17,at*F(0,.085,0),gold,Enum.Material.Metal)
                disk(root,"Stanchion",.18,2.34,at*F(0,1.21,0),gold,Enum.Material.Metal)
                local cap=part(root,"Finial",V(.28,.28,.28),at*F(0,2.46,0),gold,Enum.Material.Metal);cap.Shape=Enum.PartType.Ball
            end
            for j=0,5 do
                local function point(t:number):Vector3
                    return (cf*F(side*2.95,2.4-.7*math.sin(math.pi*t),17.6+4.6*t)).Position
                end
                local a,b=point(j/6),point((j+1)/6)
                part(root,"Velvet rope",V(.12,.12,(b-a).Magnitude),CFrame.lookAt((a+b)*.5,b),C("C64771"),Enum.Material.Fabric)
            end
        end
    end
    local assets=Rep:WaitForChild("CustomAssets")
    local templates=assets:FindFirstChild("Hub")
    for _,def in stationDefs do station(root,def,templates,assets) end
end
return Hub

