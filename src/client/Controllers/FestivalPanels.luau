--!nonstrict
-- Isolated client surface. Transactions, eligibility and awards belong to FestivalCommerce.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Store=game:GetService("MarketplaceService")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Motion=game:GetService("TweenService")
local Gui=game:GetService("GuiService")
local Config=require(Rep.Shared.Config.MonetizationConfig)
local P=require(script.Parent.PrismUI)
local user=Players.LocalPlayer
local pg=user:WaitForChild("PlayerGui")
local S,O,C=UDim2.fromScale,UDim2.fromOffset,Color3.fromHex
local api={}
local ModalStack={}
api.ModalStack=ModalStack
local layers:{GuiObject}={}
local handlers:{[GuiObject]:()->()}={}
local muted:{[GuiObject]:boolean}={}
local changed=Instance.new("BindableEvent")
ModalStack.Changed=changed.Event
function ModalStack.top()
 return layers[#layers]
end
local function reconcile()
 for view in muted do
  if view.Parent then view.Interactable=true end
 end
 table.clear(muted)
 local top=ModalStack.top()
 local function mute(view)
  if view.Interactable then muted[view]=true;view.Interactable=false end
 end
 if top then
  for _,view in layers do
   if view==top then continue end
   if not top:IsDescendantOf(view) then mute(view);continue end
   local child=top
   while child and child~=view and child.Parent do
    for _,sibling in child.Parent:GetChildren() do
     if sibling~=child and sibling:IsA("GuiObject") then mute(sibling) end
    end
    child=child.Parent
   end
  end
 end
 changed:Fire()
end
function ModalStack.push(view:GuiObject,back:()->())
 if handlers[view] then return end
 handlers[view]=back
 local owner=view:FindFirstAncestorWhichIsA("ScreenGui")
 local at=#layers+1
 for i,other in layers do
  local host=other:FindFirstAncestorWhichIsA("ScreenGui")
  if owner and host and host.DisplayOrder>owner.DisplayOrder then at=i;break end
 end
 table.insert(layers,at,view)
 reconcile()
end
function ModalStack.pop(view:GuiObject)
 local at=table.find(layers,view)
 if not at then return end
 table.remove(layers,at)
 handlers[view]=nil
 reconcile()
end
function ModalStack.back()
 local top=ModalStack.top()
 if not top then return false end
 handlers[top]()
 return true
end
function ModalStack.track(view:GuiObject,back:()->(),gate:ScreenGui?)
 local source:Instance=gate or view
 local property=if gate then "Enabled" else "Visible"
 local function update()
  if view.Parent and (if gate then gate.Enabled else view.Visible) then ModalStack.push(view,back) else ModalStack.pop(view) end
 end
 local connection=source:GetPropertyChangedSignal(property):Connect(update)
 view.Destroying:Once(function() connection:Disconnect();ModalStack.pop(view) end)
 update()
end
function api.bindGoal(hud,caption,prefix)
 local function update()
  local goal=hud:GetAttribute("CompactGoal")
  caption.Text=if type(goal)=="string" and goal~="" then prefix..goal else ""
 end
 local connection=hud:GetAttributeChangedSignal("CompactGoal"):Connect(update)
 caption.Destroying:Once(function() connection:Disconnect() end)
 update()
end
local Preview=require(script.Parent.ShopPreview)
local finishArtist
local screen,root,panel,content,toast,status,scale,current,target,modal,busy,motionHost
local data,get,started,info,render,refresh,close
local generation,notice,priceCache=0,0,{}
local colors={"FFCF63","AD98FF","66DBFF","68F0B7","FF86A5"}
local tabs={"Хиты","Пропуски","Шоу и Бусты","Деньги","Подарки и Группа"}
local glyphs={"XP","Venue","Hype","Cash","Daily"}
local passes={"DoubleCash","VIP","AutoCollect","AutoShow","AutoBeat","AutoStudio","DoubleXP","AutoUpgrade","Turbo","Luck","MegaArena","Legend","Skateboard","MagicCarpet"}
local shelf={{"MegaArena","Legend","VIP","Giant","Starter","CaseBasic","CaseNeon","CaseLegend"},passes,
 {"XP1","XP3","ServerHype","CashBoost","FinishTrack","Guest","OfflineDouble"},
 {"Cash1","Cash2","Cash3","Cash4"},{"DoubleCash","VIP","AutoCollect","AutoUpgrade","MegaArena"}}
local copy={
 Skateboard={"Hype","Скейт навсегда: скорость 32, усиленный прыжок."},
 MagicCarpet={"Venue","Летай над городом на ковре со скоростью 48."},
 Legend={"XP","Золотой гиперкар и твоя статуя у входа. На 35% больше выручки с шоу."},
 CaseBasic={"Daily","Случайный приз за игровую валюту или Robux. Проверь шансы перед открытием."},
 CaseNeon={"Daily","Случайный приз из неоновой коллекции. Посмотри все шансы до открытия."},
 CaseLegend={"Daily","Случайный приз из коллекции магната. Шансы указаны до открытия."},
 Starter={"Daily","Редкий фанат и неоновая арка. Деньги ×2 на 30 минут. Один раз."},
 Giant={"Artists","Твой аватар над городом, +50% к доходу всем на 10 минут."},
 MegaArena={"Venue","Золотая сцена, салют, лазеры, дирижабль и +50% дохода навсегда."},
 DoubleCash={"Cash","Удвой выручку с шоу, стримов и офлайна навсегда."},
 VIP={"XP","Корона, золотой ник и +1 место в студии. Офлайн: +25% и ещё 2 часа."},
 AutoCollect={"Cash","Выручка из кассы переходит на баланс каждые 2 секунды."},
 AutoShow={"Venue","Автоматический старт концерта после кулдауна. Стиль и включение в планшете."},
 AutoBeat={"Music","ИИ играет ноты в концерте. Включение в планшете."},
 AutoStudio={"Artists","Авто-запись хитов и выпуск в Спотикайф."},
 DoubleXP={"XP","Весь заработанный опыт ×2 навсегда."},
 XP1={"XP",""}, XP3={"XP",""},
 AutoUpgrade={"Hammer","Покупает улучшения арены за игровой баланс. Можно отключить."},
 Turbo={"Music","Запись вдвое быстрее, прослушиваний на 30% больше."},
 Luck={"Codex","Доп. гость на старте: 20% → 40%. Нажми на цену, чтобы увидеть все шансы."},
 ServerHype={"Hype","Золотой дождь! Доход и приток фанатов ×2 для всех на 15 минут."},
 CashBoost={"Cash","Доход ×2 на 30 минут. Повторные покупки продлевают время."},
 FinishTrack={"Music","Завершить текущую запись без ожидания."},
 Guest={"Artists","Новый гость Кодекса на следующем концерте."},
 OfflineDouble={"Home","Удвой ещё не полученную выручку за время вне игры."},
}

local function amount(n) return "$"..require(game:GetService("ReplicatedStorage").Shared.Math.EconomyMath).formatNumber(tonumber(n) or 0) end
local function rect(parent,name,x,y,w,h,tone,r)
 local o=Instance.new("Frame");o.Name=name;o.BorderSizePixel=0;o.Position=O(x,y);o.Size=O(w,h)
 if tone then o.BackgroundColor3=C(tone) else o.BackgroundTransparency=1 end
 if r then P.round(o,r) end
 o.Parent=parent;return o
end
local function label(parent,text,x,y,w,h,size,color,center)
 local o=Instance.new("TextLabel");o.BackgroundTransparency=1;o.Position=O(x,y);o.Size=O(w,h)
 o.Text=text;o.TextColor3=C(color or "F5F9FF");o.TextWrapped=true;o.TextScaled=true
 o.TextXAlignment=if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
 o.Font=if size>15 then Enum.Font.GothamBlack else Enum.Font.GothamBold
 local f=Instance.new("UITextSizeConstraint");f.MaxTextSize=size;f.MinTextSize=8;f.Parent=o
 o.Parent=parent;return o
end
local function button(parent,name,text,x,y,w,h,tone,fn,dark)
 local b=Instance.new("TextButton")
 b.Name=name;b.AnchorPoint=Vector2.new(.5,.5);b.Position=O(x+w/2,y+h/2);b.Size=O(w,h)
 b.BorderSizePixel=0;b.Text="";b.AutoButtonColor=false;b.BackgroundColor3=C(tone);P.round(b,.24)
 if fn then b.Activated:Connect(fn);P.spring(b) else b.Active=false;b.Selectable=false end
 b.Parent=parent
 local l=label(b,text,5,3,w-10,h-6,15,if dark then "111B32" else "FAFCFF",true)
 return b,l
end
local function glint(p,tone)
 p.BackgroundColor3=Color3.new(1,1,1)
 P.gradient(p,C(tone):Lerp(C("12192C"),.57),C("1C2944"),35)
 local r=Instance.new("UIStroke");r.Color=C(tone);r.Transparency=.58;r.Parent=p
end
local function popup(msg)
 if not toast or not screen.Enabled then return end
 notice+=1;local token=notice;toast.Text=tostring(msg);toast.Visible=true
 task.delay(3.2,function() if token==notice and toast then toast.Visible=false end end)
end
local function request(op,key,id)
 local remote=Rep:FindFirstChild("FestivalCommerce")
 if not remote or not remote:IsA("RemoteFunction") then return {ok=false,message="Сервис ещё загружается"} end
 local ok,r=pcall(function() return remote:InvokeServer(op,key,id) end)
 if ok and type(r)=="table" then return r end
 return {ok=false,message="Сервер не ответил. Проверь баланс перед повтором."}
end
local function run(op,key,id)
 if busy or not screen.Enabled then return end
 busy=true
 local g=generation
 status.Text="Проверяем на сервере…"
 task.spawn(function()
  local r=request(op,key,id)
  busy=false
  if g~=generation or not screen.Enabled then if screen.Enabled then refresh() end;return end
  if r.state then data=r.state end
  if r.ok and key=="FinishTrack" and id and finishArtist==id then finishArtist=nil;close();return end
  if r.ok then target=nil end
  render(true)
  popup(r.message or (if r.ok then "Готово" else "Действие недоступно"))
 end)
end
local function dismiss()
 if modal then modal:Destroy();modal=nil end
end
local function confirm(title,desc,yes,fn)
 if modal or busy then return end
 local w,h=panel.Size.X.Offset,panel.Size.Y.Offset
 modal=rect(panel,"Confirmation",0,0,w,h,"080F23",.04)
 modal.BackgroundTransparency=.11;modal.Active=true;modal.ZIndex=20
 ModalStack.track(modal,dismiss)
 local cw=math.min(362,w-20)
 local m=rect(modal,"Offer",(w-cw)/2,(h-222)/2,cw,222,"19253D",.08);glint(m,"7D71F6");P.panel(m,true)
 label(m,title,16,15,cw-32,32,19,"FFF1BF",true)
 label(m,desc,20,49,cw-40,94,16,"F1F6FF",true)
 local bw=(cw-42)/2
 button(m,"Cancel","Отмена",15,158,bw,46,"344665",dismiss)
 button(m,"Confirm",yes,27+bw,158,bw,46,"67F2B6",function() dismiss();fn() end,true)
 m.ZIndex=21;for _,v in m:GetDescendants() do if v:IsA("GuiObject") then v.ZIndex=22 end end
end
local Prices=require(script.Parent.ShopPrices)
local price=Prices.fetch
local function valueLabel(row,k,def,x,w,payout,tag,detail)
 local issued=data.CashOffers or {}
 if not payout or not issued.Cash1 or k=="Cash1" then return end
 local a,b
 local function draw()
  if not row.Parent or not a or not b or b<=0 or issued.Cash1<=0 then return end
  local ratio=(payout/b)/(issued.Cash1/a)
  if ratio<=1 then return end
  local percent=math.floor((ratio-1)*100+.5)
  local base=if k=="Cash2" then 35 elseif k=="Cash3" then 65 else 100
  local msg=if percent>=base and (k~="Cash4" or ratio>=2) then def.ValueBadge else "+"..percent.."% ВЫГОДА"
  local half=math.floor(w*.4)
  tag.Size=O(half,21)
  local old=tag:FindFirstChildOfClass("TextLabel")
  old.Text="КЭШ";old.Size=O(half-6,19)
  if percent>base and msg==def.ValueBadge then msg="ОТ "..msg end
 local h=rect(row,"ValueBadge",x+half+4,11,w-half-4,21,if k=="Cash4" then "FFCB47" else "68FFE0",.42)
  label(h,msg,3,1,w-half-10,19,13,"141429",true)
 end
 Prices.product("Cash1",data,function(n) a=n;draw() end)
 Prices.product(k,data,function(n) b=n;draw() end)
end
local function offer(p,k,def,x,y,w,gift)
 local payout=def.GoalFraction and (data.CashOffers or {})[k]
 local xp=def.Levels and (data.XPOffers or {})[k]
 local recipient=if def.Levels then xp and xp.Amount elseif def.GoalFraction then payout elseif k=="FinishTrack" then finishArtist else target
 local isPass=Config.GamePasses[k]~=nil and not gift
 local id=if gift then (def.GiftId or 0) else (def.Id or 0)
 local mock=Prices.mode(id,data)=="Mock"
 local owned=not gift and ((data.Passes or {})[k] or k=="Skateboard" and data.SkateOwned)
 local disabled
 if not gift then
  if def.Levels and (not xp or not xp.Available) then disabled="Недоступно"
  elseif def.GoalFraction and not payout then disabled="Обновление…"
  elseif owned and k=="AutoUpgrade" then
   button(p,"ToggleAuto",if data.AutoUpgrade then "Авто: вкл." else "Авто: выкл.",x,y,w,37,"6ED9FF",function()
    if data.AutoUpgrade then run("Auto") else confirm("Авто-улучшения","Улучшения будут покупаться за свободный игровой баланс.","Включить",function() run("Auto") end) end
   end,true);return
  elseif owned or (k=="Starter" and data.StarterPurchased) then disabled="Получено"
  elseif k=="FinishTrack" and not data.Recording then disabled="Нет записи"
  elseif k=="Guest" and data.Guest then disabled="Гость приглашён"
  elseif k=="OfflineDouble" and (data.PendingOfflineCash or 0)<=0 then disabled="Нет выручки"
  elseif k=="Giant" and ((data.Boosts or {}).Giant or 0)>os.time() then disabled="Небо занято"
  elseif k=="Luck" and (data.RandomRestricted~=false or not data.CasesAllowed) then disabled="Удача недоступна" elseif k=="Luck" and #(data.LuckOdds or {})<2 then disabled="Нет подходящих фанатов" end
 end
 if gift and not recipient then
  button(p,"Select","Выбрать друга",x,y,w,37,"FF94B1",function() current=6;info=k;render() end,true)
  return
 end
 if not mock and (not Config.EnableRealPurchases or id<=0) then disabled=disabled or "Не подключено" end
 if disabled then button(p,"Unavailable",disabled,x,y,w,37,"374966",nil);return end
 local cost=if mock then def.Price else nil
 local b,l=button(p,"Buy_"..k,"…",x,y,w,37,if gift then "FF9DB9" else "66EFB0",function()
  if busy or not cost or modal then return end
  if gift and not Players:GetPlayerByUserId(recipient) then target=nil;render();popup("Игрок уже вышел");return end
  local who=if gift then "\nПолучатель: @"..Players:GetPlayerByUserId(recipient).Name else ""
  if k=="FinishTrack" and recipient then
   local artist=require(Rep.Shared.Config.CelebConfig).ById[recipient]
   who=" • "..tostring(artist and require(Rep.Shared.Config.Localization).Get("RU",artist.NameKey) or recipient)
  end
  if payout then who=" • +$"..string.format("%.0f",payout) end
  if xp then who=" • +"..string.format("%.0f",xp.Amount).." XP → Lv."..xp.Goal end
  local function buyNow()
  if mock then
   confirm("[STUDIO TEST]",def.Name..who.."\nВыдать товар бесплатно для проверки? Robux не спишутся.","Выдать",function()
    run(if gift then "TestGift" else "Test",k,recipient)
   end)
  else
   if not gift and k~="Luck" then run("Buy",k,recipient);return end
 confirm(if gift then "Подарить пропуск" else "Проверка покупки",def.Name..who.."\n"..cost.." R$ • Финальная цена в окне Roblox.","Продолжить",function()
    run(if gift then "Gift" else "Buy",k,recipient)
   end)
  end
  end
  if k=="Luck" then
   local pw,ph=panel.Size.X.Offset,panel.Size.Y.Offset
   modal=rect(panel,"Odds",0,0,pw,ph,"111D33",.04);modal.Active=true;modal.ZIndex=20
   label(modal,"Шансы • Дополнительный фанат",17,10,pw-34,33,21,"FFDA83",true)
   label(modal,"При максимальном хайпе, текущем артисте и арене. Шансы зависят от открытых карт и хайпа, округлены.",18,45,pw-36,53,14,"DBE7FF",true)
   label(modal,"Фанат",20,101,pw-225,22,14)
   label(modal,"До",pw-202,101,83,22,14,"FFFFFF",true)
   label(modal,"С пропуском",pw-117,101,100,22,14,"73F4C4",true)
   local sc=Instance.new("ScrollingFrame");sc.Name="OddsList";sc.Position=O(14,129);sc.Size=O(pw-28,ph-203)
   sc.BackgroundTransparency=1;sc.BorderSizePixel=0;sc.ScrollBarThickness=4;sc.Parent=modal
   sc.CanvasSize=O(0,#data.LuckOdds*34)
   for i,odd in data.LuckOdds do
    local y0=(i-1)*34
    label(sc,odd.Name,6,y0,pw-228,30,15)
    label(sc,string.format("%.4g%%",odd.Before),pw-216,y0,83,30,15,"FFFFFF",true)
    label(sc,string.format("%.4g%%",odd.After),pw-131,y0,100,30,15,"73F4C4",true)
   end
   button(modal,"Back","Назад",pw/2-162,ph-59,139,43,"394765",dismiss)
   button(modal,"Next","Далее",pw/2+6,ph-59,153,43,"7CFFBA",function() dismiss();buyNow() end,true)
  else buyNow() end
 end,true)
 P.gradient(b,C("FFFFFF"),C("B9F1DF"),90)
 local shine=rect(b,"Shine",6,2,w-12,3,"FFFFFF",.5);shine.BackgroundTransparency=.63
 l:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=18;l.Font=Enum.Font.GothamBlack
 if mock then l.Text="Тест · "..tostring(cost).." R$"
 else
  b.BackgroundColor3=C("6E8195")
  price(id,isPass,function(n)
   if not l.Parent then return end
   cost=n;l.Text=if n then tostring(n).." R$" else "Недоступно"
   if n then b.BackgroundColor3=C(if gift then "FF9DB9" else "66EFB0") end
  end)
 end
end
local function rewards(w)
 local d=data.DailyRewards or {}
 local day=math.floor(workspace:GetServerTimeNow()/86400)
 local prev=d.LastClaimDay or 0
 local ready=day>prev
 local streak=if day>prev+1 then 0 else d.Streak or 0
 if ready and streak>=7 then streak=0 end
 local cycles=if day>prev+1 then 0 else (d.Cycles or 0)+(if ready and (d.Streak or 0)>=7 then 1 else 0)
 local factor=1+.1*math.min(10,cycles)
 local function cash(min,percent) return amount(math.floor(math.max(min,(data.NextGoal or 0)*percent)*factor)) end
 local pot=require(script.Parent.PotionPanel)
 local entries={"+"..cash(500,.25),"Касса ×2 • 20 мин","+"..cash(1500,.45).." + 100 XP","Редкий фанат","Хиты ×2 • 20 мин","Бумбокс или свет","Эликсир Магната\n+"..cash(10000,1).."\nЭпический или легендарный фанат"}
 local palette={{"BAFF54","12BB70"},{"6DEAFF","2761F7"},{"DB8AFF","8134EA"},{"FF8ECC","D51C77"},{"FFDB50","FF701C"},{"76FFDB","009FC3"},{"FFF48A","F07917"}}
 local function stroke(o,c,t)
  local e=Instance.new("UIStroke",o);e.Color=C(c);e.Thickness=t;return e
 end
 local function strong(o,n)
  o.Font=Enum.Font.GothamBold
  if n>0 then stroke(o,"211636",math.min(n,1)) end
  return o
 end
 local function lock(parent,x,y,l)
  local pad=rect(parent,"Lock",x-l*.5,y-l*.5,l,l)
  local hoop=rect(pad,"Arch",.23*l,.08*l,.54*l,.63*l,"F4F7FF",.5);hoop.BackgroundTransparency=1
  stroke(hoop,"F6F4FC",math.max(3,l*.106))
  local body=rect(pad,"Gold",l*.06,l*.4,l*.88,l*.63,"FFFFFF",.21)
  P.gradient(body,C("FFF05B"),C("FFA00A"),90);stroke(body,"763B16",1.7)
  rect(body,"Key",l*.37,l*.17,l*.14,l*.27,"99471C",.48)
 end
 local h=panel.Size.Y.Offset
 local tight=h<485
 local sy=80
 local bottom=if tight then 38 else 54
 local gap=if tight or w<620 then 8 else 14
 local available=math.max(52,h-sy-bottom)
 local narrow=w<460
 local cols=if narrow then 2 else 3
 local cw=math.floor(if narrow then (w-gap-6)/2 else (w*.72-gap*3-6)/3)
 local ch=math.max(184,math.floor((available-gap-8)/2))
 local total=if narrow then ch*4+gap*3 else ch*2+gap
 content.Position=O(15,sy);content.Size=O(w,available)
 content.ClipsDescendants=true;content.ScrollingEnabled=true
 local pillW=math.min(w*.26,202)
 local flame=rect(panel,"Streak",w-144-pillW,9,pillW,40,"FFFFFF",.46)
 P.gradient(flame,C("FFCB42"),C("FF5D17"),90);stroke(flame,"FFDC78",2)
 P.icon(flame,"Hype",S(.01,.04),S(.23,.9),nil)
 strong(label(flame,"Серия: "..streak.." дн.",pillW*.22,2,pillW*.73,flame.Size.Y.Offset-4,19,"FFFFFF",true),1.6)
 for i,t in entries do
  local today=ready and i==streak+1
  local done=i<=streak
  local locked=not today and not done
  local mega=i==7
  local tomorrow=locked and i==streak+(if ready then 2 else 1)
  local x,y=(i-1)%cols*(cw+gap),math.floor((i-1)/cols)*(ch+gap)
  if mega and not narrow then x=3*(cw+gap);y=0 end
  local width,height=if mega then w-x-6 else cw,if mega and not narrow then total else ch
  x+=3;y+=4
  if today then content:SetAttribute("TodayY",y-4) end
  local a,b=table.unpack(palette[i])
  local card=rect(content,"Day"..i,x,y,width,height,"FFFFFF",.098)
  local grad=P.gradient(card,C(a),C(b),74)
  if locked then
   local shade=if tomorrow then .1 elseif mega then .16 else .32
   grad.Color=ColorSequence.new(C(a):Lerp(C("171431"),shade),C(b):Lerp(C("171431"),shade+.09))
  end
  stroke(card,if today then "FFF55D" elseif tomorrow then "B7F5FF" elseif done then "75FFC4" else a,if today then 4 else 2)
  local date=os.date("!%d.%m",(day+i-streak-(if ready then 1 else 0))*86400)
  local heading=if today then "СЕГОДНЯ" elseif tomorrow then "ЗАВТРА" else "День "..i
  local room=width-(if locked then 26 else 8)
  strong(label(card,heading,4,3,room,20,17,"FFFFFF",true),0)
  label(card,date,4,23,room,15,12,"FFFFFF",true)
  if mega then
   strong(label(card,"МЕГА НАГРАДА!",3,39,width-6,18,16,"FFF490",true),1)
   for j=1,7 do
    local x1=.5+.4*math.cos(j*2.7);local y1=.39+.158*math.sin(j*2.7)
    label(card,"★",x1*width-11,y1*height-11,22,22,18,"FFF398",true)
   end
  end
  local artTop=if mega then 59 else 39
  local artBottom=height-54-(if mega then 46 else 32)
  local r=math.max(16,math.min(width*.76,artBottom-artTop))
  local cy=(artTop+artBottom)/2
  local art=rect(card,"Art",(width-r)/2,cy-r/2,r,r)
  if i==1 or i==3 then
   local img=Instance.new("ImageLabel");img.Size=S(1,1);img.BackgroundTransparency=1;img.ScaleType=Enum.ScaleType.Fit
   img.Image="rbxthumb://type=Asset&id=126599280576518&w=150&h=150";img.Parent=art
  elseif i==2 or i==5 or mega then
   local bottle=pot.Icon(art,if mega then 4 elseif i==5 then 3 else 2,.5,.5,1,1)
  elseif i==4 then P.icon(art,"Invite",S(0,0),S(1,1),nil)
  else
   local radio=rect(art,"Boombox",0,r*.26,r,.62*r,"171738",.13)
   stroke(radio,"FFB94C",2)
   for _,z in {.06,.55} do local speaker=rect(radio,"Speaker",r*z,.13*r,.38*r,.38*r,"6C51FF",.5);stroke(speaker,"77F6FF",1.6);rect(speaker,"Bass",r*.09,r*.09,r*.2,r*.2,"181534",.5) end
   rect(art,"Strap",.21*r,.13*r,.58*r,.11*r,"202343",.4)
  end
  if locked then lock(card,width-13,14,16) end
  strong(label(card,t,4,artBottom,width-8,height-53-artBottom,if mega then 16 else 15,"FFFFFF",true),0)
  local bh=44
  local caption=if today then "✓ Забрать" elseif done then "Получено ✓" elseif tomorrow then "Сохрани серию" else "День "..i
  local buttonObj,l=button(card,if today then "Claim" else "Status",caption,5,height-bh-5,width-10,bh,if today then "FFFFFF" elseif done then "147757" else "343253",if today then function()
   if screen.Enabled and current==0 and ModalStack.top()==root and not busy and not modal then run("Daily") end
  end else nil)
  buttonObj.Interactable=today
  l.UITextSizeConstraint.MaxTextSize=if today then 21 else 16
  if today then P.gradient(buttonObj,C("AEFF36"),C("24C933"),90);strong(l,0);l.TextColor3=C("102A28");stroke(buttonObj,"286128",2)
  else l.TextColor3=C(if done then "9EFFCE" else "EAE3FF") end
 end
 local footer=status
 footer.Position=O(6,h-bottom+3);footer.Size=O(w+19,bottom-5);footer.UITextSizeConstraint.MaxTextSize=26
 strong(footer,2);footer.TextColor3=C("FFE467")
 task.spawn(function()
  repeat
   local now=math.floor(workspace:GetServerTimeNow())
   local left=(day+1)*86400-now
   if left<=0 then refresh();break end
   footer.Text=if ready then "Сегодня • Забери награду, чтобы сохранить серию" else string.format("Следующая награда через %02d:%02d:%02d",left//3600,left%3600//60,left%60)
   task.wait(.5)
  until footer~=status or not footer.Parent or not screen.Enabled or current~=0
 end)
 return total+8
end
local function roster(w)
 local y=6
 button(content,"Back","‹  Назад",1,y,90,35,"415476",function() current=5;info=nil;render() end)
 label(content,"Кому подарить?",103,y,w-108,35,18)
 y+=46
 for _,other in Players:GetPlayers() do
  if other==user then continue end
  local b=rect(content,"Recipient",0,y,w,61,"233450",.18)
  P.icon(b,"Invite",O(8,9),O(43,43),nil)
  label(b,other.DisplayName.."  @"..other.Name,57,6,w-190,49,15)
  button(b,"Select","Выбрать",w-121,11,110,39,"FAB1D9",function() target=other.UserId;current=5;render() end,true)
  y+=70
 end
 if y==52 then
  label(content,"Пригласи друга, чтобы подарить!",0,68,w,44,17,"C3D7EE",true)
  button(content,"Invite","Пригласить",w/2-90,130,180,43,"C5F175",function()
   close();local e=pg:FindFirstChild("FestivalAction");if e then e:Fire("Invite") end
  end,true);y=195
 end
 return y
end
local function category(w)
 local y=6
 local gift=current==5
 if gift then
  local peer=target and Players:GetPlayerByUserId(target)
  if not peer then target=nil end
  label(content,if peer then "Для @"..peer.Name else "Пропуск в подарок",5,y,w-155,37,17)
  button(content,"Recipient",if peer then "Сменить" else "Выбрать друга",w-143,y,137,37,"FF99B5",function() current=6;render() end,true)
  y+=48
  if (Config.GroupId or 0)>0 or data.StudioMock then
   local r=rect(content,"Group",0,y,w,100,"243259",.11);glint(r,"71CFFF")
   label(r,"Награда за группу",13,8,w-158,32,17)
   label(r,"$1 500, деньги ×2 на 20 минут и редкий фанат",13,43,w-158,47,14,"CFDDFF")
   button(r,"Group",if data.GroupClaimed then "Получено" elseif Config.GroupId==0 then "Тест группы" else "Получить",w-136,31,124,39,"8AD7FF",if data.GroupClaimed then nil else function()
    if Config.GroupId==0 then confirm("[STUDIO TEST]","Проверить награду за группу без вступления?","Выдать",function() run("Group") end)
    else run("Group") end
   end,true);y+=111
  end
 end
 local list={}
 local completed=pg:GetAttribute("FirstShowCompleted")==true
 for _,k in shelf[current] do
  if not completed and (k=="Starter" or k:match("^Cash[1-4]$")) then continue end
 local d=Config.GamePasses[k] or Config.Products[k]
 if d and Prices.mode(if gift then d.GiftId else d.Id,data)~="Off" and (not gift or d.GiftId~=nil) then table.insert(list,k) end
 end
 if #list==0 and not gift then
  label(content,if not completed and current==4 then "Проведи первое шоу, чтобы открыть денежные пакеты" else "Сейчас нет доступных предложений",0,y,w,56,17,"BED4F0",true)
 end
 local at=table.find(list,info or "")
 if at then table.remove(list,at);table.insert(list,1,info) end
 local cols=if w>=852 then 2 else 1
 local cw=math.floor((w-16*(cols-1))/cols)
 local h=if cw<408 then 193 else 169
 local goal=data.NextGoal or 0
 for n,k in list do
  local def=Config.GamePasses[k] or Config.Products[k]
  if not def then continue end
  local spec=copy[k] or {"Cash",""}
  local desc=spec[2]
  if k=="Starter" then desc="+"..amount(math.max(2500,goal*.5)).." • "..desc end
  local idx=def.GoalFraction
  local xp=def.Levels and (data.XPOffers or {})[k]
  local payout=idx and (data.CashOffers or {})[k]
  local case=k:match("^Case")~=nil
  local tone=({VIP="FFDA61",MegaArena="FFD05E",Legend="FF9F67",Giant="AEAAFF",CaseBasic="68DAFF",CaseNeon="CE8CFF",CaseLegend="FFD15D",Starter="50F6C9"})[k] or colors[(n+current-2)%#colors+1]
  local row=rect(content,k,(n-1)%cols*(cw+16),y+math.floor((n-1)/cols)*(h+14),cw,h,"1E2A42",.095)
  glint(row,tone)
  local iw=if cw>=498 then 130 else 110
  local box=rect(row,"Showcase",11,12,iw,iw,"162038")
  box:ClearAllChildren()
  box.ClipsDescendants=true
  P.round(box,.14)
  P.gradient(box,C("FFF5E7"),C("7983BF"),65)
  Preview.show(box,k,spec[1],tone)
  local tx=iw+24
  local span=cw-tx-12
  local tag=if gift then "В ПОДАРОК" elseif case then "СЛУЧАЙНЫЙ ПРИЗ" elseif k=="MegaArena" or k=="VIP" or k=="Legend" then "СТАТУС  •  НАВСЕГДА" elseif k=="ServerHype" or k=="Giant" then "ДЛЯ ВСЕГО СЕРВЕРА" elseif Config.GamePasses[k] then "НАВСЕГДА" elseif k=="Starter" then "ОДИН РАЗ" elseif idx then "ИГРОВЫЕ ДЕНЬГИ" else "РАЗОВАЯ ПОКУПКА"
  local badge=rect(row,"Tag",tx,11,math.min(176,span),21,tone,.42)
  label(badge,tag,3,1,badge.Size.X.Offset-6,19,12,"111B32",true)
  if def.Levels then
   label(row,def.Name or k,tx,34,span,21,17,"E4EDFF")
   label(row,if xp and xp.Available then "+"..string.format("%.0f",xp.Amount).." XP" else "Недоступно",tx,55,span,37,29,"FFDC78")
   label(row,if xp and xp.Available then "→ Lv."..xp.Goal.." • с наградами" else "Достигнут предел пакета",tx,94,span,21,15,"FFFFFF")
  elseif idx then
   label(row,def.Name or k,tx,34,span,21,17,"E4EDFF")
   label(row,if payout then "+"..amount(payout) else "…",tx,55,span,37,32,"83FFCC")
   local reference=if payout and goal>0 then string.format("≈ %.1f%% стоимости следующего улучшения",100*payout/goal) else "Мгновенно на баланс"
   local detail=label(row,reference,tx,92,span,25,14,"FFFFFF")
   detail.TextWrapped=true
 valueLabel(row,k,def,tx,span,payout,badge,detail)
  else
   label(row,def.Name or k,tx,34,span,31,21,"FFFFFF")
   label(row,desc,tx,66,span,h-120,16,"E4EDFF")
  end
  local giftable=not gift and Config.GamePasses[k] and def.GiftId~=nil and Prices.mode(def.GiftId,data)~="Off"
  local bx=if cw<408 then 12 else tx
  local width=cw-bx-13
  if giftable then
   button(row,"Gift","Подарить",bx,h-48,100,37,"93466F",function() current=6;info=k;render() end)
   bx+=109;width-=109
  end
  if case then
   button(row,"Odds","Шансы и призы  ›",bx,h-48,width,37,"83F7CC",function()
    if busy or modal then return end
    close(function() require(script.Parent.CasePanel).Open(k) end)
   end,true)
  else
   offer(row,k,def,bx,h-48,width,gift)
  end
 end
 return y+math.ceil(#list/cols)*(h+14)
end
local function layout()
 local v=root.AbsoluteSize
 local mobile=Input.TouchEnabled or v.X<760 or v.Y<470
 local w=math.max(1,if mobile then v.X*.95 else math.min(1120,v.X-60))
 local h=math.max(1,if mobile then v.Y*.90 else math.min(700,v.Y-60))
 if current==0 then w=math.min(w,h*1.82);h=math.min(h,w*.93) end
 local s=math.min(1,w/(if current==0 then 540 else 448),h/353)
 local width,height=math.floor(w/s),math.floor(h/s)
 scale.Scale=s;panel.Size=O(width,height)
 return width,height,width<720
end
render=function(keep)
 if not screen.Enabled then return end
 dismiss()
 local was=if keep and content then content.CanvasPosition.Y else 0
 Preview.detach()
 panel:ClearAllChildren()
 scale=Instance.new("UIScale");scale.Parent=panel
 local w,h,thin=layout()
 if root.AbsoluteSize.X>0 and root.AbsoluteSize.Y>0 then
  w=math.min(w,math.floor(root.AbsoluteSize.X)-10)
  h=math.min(h,math.floor(root.AbsoluteSize.Y)-10)
  scale.Scale=1
  panel.Size=O(w,h)
 end
 local hud=pg:FindFirstChild("CelebaTycoonHUD")
 local objective=label(panel,"",15,54,w-30,21,14,"B9D9FF",true)
 if hud then api.bindGoal(hud,objective,"› ") end
 local daily=current==0
 if daily then
  local t=label(panel,if w<500 then "Награды" else "Ежедневные награды",10,5,math.max(38,w-190-math.min(202,(w-31)*.26)),44,24,"FFFFFF")
  t.Font=Enum.Font.GothamBold
 else
  if w>=390 then P.icon(panel,"Shop",O(13,9),O(41,41),nil) end
  label(panel,"Магазин",if w>=390 then 61 else 6,6,math.max(40,w-(if w>=390 then 312 else 257)),44,21)
 end
 if not daily then
  button(panel,"PotionBag","Зелья",w-247,5,78,46,"7145DC",function() if ModalStack.top()==root then require(script.Parent.PotionPanel).Open() end end)
 end
 button(panel,"Swap",if daily then "Магазин" else "Календарь",w-163,5,103,46,"36476A",function()
  if ModalStack.top()~=root or busy then return end
  current=if daily then 1 else 0;info=nil;target=nil;finishArtist=nil;render()
 end)
 local quit,txt=button(panel,"Close","×",w-54,5,46,46,"F13658",function()
  if ModalStack.top()==root then close() end
 end)
 quit.UICorner.CornerRadius=UDim.new(1,0);txt.UITextSizeConstraint.MaxTextSize=28
 local top=80
 if not daily then
  local bw=math.floor((w-48)/5)
  for n,a in tabs do
   local sel=n==current or (current==6 and n==5)
   local stacked=bw<139
   local title=if bw<194 then ({"Хиты","Пропуски","Бусты","Деньги","Подарки"})[n] else a
   local b,l=button(panel,"Tab"..n,title,14+(n-1)*(bw+5),79,bw,50,if sel then colors[n] else "2A3953",function()
    if ModalStack.top()~=root or busy then return end
    current=n;target=nil;info=nil;finishArtist=nil;render()
   end,sel)
   local pos=if stacked then O(math.floor((bw-25)/2),2) else O(10,11)
   P.icon(b,glyphs[n],pos,if stacked then O(25,25) else O(28,28),nil)
   l.Font=Enum.Font.GothamBold;l.TextWrapped=false
   l.UITextSizeConstraint.MaxTextSize=18;l.UITextSizeConstraint.MinTextSize=8
   if stacked then
    l.Size=O(bw-3,20);l.Position=O(1,27)
   else
    l.Size=O(bw-50,42);l.Position=O(44,4)
    l.TextXAlignment=Enum.TextXAlignment.Left
   end
   local npx=18
   while npx>8 and game:GetService("TextService"):GetTextSize(title,npx,l.Font,Vector2.new(900,90)).X>l.Size.X.Offset-1 do npx-=1 end
   l.TextSize=npx;l.UITextSizeConstraint.MinTextSize=npx
  end
  top=136
 end
 content=Instance.new("ScrollingFrame");content.Name="Cards";content.BorderSizePixel=0;content.BackgroundTransparency=1
 content.Size=O(w-17,h-top-33);content.Position=O(15,top);content.ScrollBarThickness=4
 content.ScrollingDirection=Enum.ScrollingDirection.Y;content.ScrollBarImageColor3=C("86A6D3");content.Parent=panel
 local cw=w-31
 status=label(panel,"Связь с сервером…",16,h-30,w-32,24,13,"B4C4DA",true)
 toast=label(panel,"",10,h-49,w-20,42,15,"FFEDBD",true)
 toast.Name="Response";toast.ZIndex=7;toast.BackgroundColor3=C("0B1428");toast.BackgroundTransparency=.04;toast.Visible=false;P.round(toast,.24)
 if not data then
  label(content,"Загружаем витрину…",0,21,cw,47,19,"C9DFFA",true)
  button(content,"Retry","Обновить",cw/2-72,90,144,46,"35527D",refresh)
  return
 end
 local endY=if daily then rewards(cw) elseif current==6 then roster(cw) else category(cw)
 content.CanvasSize=O(0,endY+12)
 local desired=if daily and not keep then content:GetAttribute("TodayY") or 0 else was
 content.CanvasPosition=Vector2.new(0,math.clamp(desired,0,math.max(0,endY+12-content.Size.Y.Offset)))
 if daily then return end
 status.Text=if data.StudioTest then "STUDIO TEST  /  Без списания Robux" else "Перед покупкой проверь цену в окне Roblox"
end
close=function(afterClose)
 generation+=1;dismiss()
 local token=generation
 motionHost.Interactable=false
 P.panel(motionHost,false,function()
  if generation==token then Preview.detach();screen.Enabled=false;pg:SetAttribute("FestivalModal",false);if type(afterClose)=="function" then afterClose() end end
 end)
end
refresh=function()
 if not screen.Enabled or modal or busy then return end
 local g=generation
 task.spawn(function()
  local r=request("State")
  if g~=generation or not screen.Enabled or modal or busy then return end
  if r.ok and r.state then data=r.state;render(true)
  else popup(r.message or "Нет связи с сервером") end
 end)
end
function api.Init(getter)
 if getter then get=getter end
 if started then return end
 started=true
 screen=Instance.new("ScreenGui");screen.Name="FestivalStore";screen.ResetOnSpawn=false
 screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;screen.DisplayOrder=170
 screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;screen.Enabled=false
 screen.Parent=pg
 root=rect(screen,"Veil",0,0,1,1,"030818");root.Size=S(1,1);root.BackgroundTransparency=.24;root.ZIndex=1;root.Active=true
 motionHost=P.motionWrapper(root)
 panel=rect(motionHost,"Boutique",0,0,1120,700,"141F35",.04);panel.Position=S(.5,.5);panel.ZIndex=2;panel.AnchorPoint=Vector2.new(.5,.5)
 P.watch(screen)
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
  if screen.Enabled and not modal then render(true) end
 end)
 ModalStack.track(root,function()
  if screen.Enabled and motionHost.Interactable then close() end
 end,screen)
 pg:GetAttributeChangedSignal("FirstShowCompleted"):Connect(function()
  if screen.Enabled and not busy and not modal then render(true) end
 end)
 local revision=0
 user:GetAttributeChangedSignal("FestivalRevision"):Connect(function()
  revision+=1;local token=revision
  task.delay(.32,function() if token==revision then refresh() end end)
 end)
 task.defer(function()
  require(script.Parent.FestivalPerks).Init(get,function() api.Open("Shop") end)
 end)
end
function api.Open(kind,state,key,artistId)
 finishArtist=if key=="FinishTrack" then artistId else nil
 api.Init()
 generation+=1;target=nil;info=key
 current=if kind=="Daily" then 0 elseif key=="AutoUpgrade" or key=="Skateboard" or key=="MagicCarpet" then 2 elseif key=="FinishTrack" or key=="OfflineDouble" then 3 elseif kind=="Group" then 5 else 1
 data=nil
 if content then content.CanvasPosition=Vector2.zero end
 pg:SetAttribute("FestivalModal",true);screen.Enabled=true
 motionHost.Interactable=true
 render();P.panel(motionHost,true);refresh()
end
function api.Quick(key,artistId) api.Open("Shop",nil,key,artistId) end
function api.Close() if started then close() end end
return api
