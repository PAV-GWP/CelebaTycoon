--!nonstrict
-- Case odds are server quoted; roulette is only a cosmetic reveal of an already granted prize.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Market=game:GetService("MarketplaceService")
local Tween=game:GetService("TweenService")
local P=require(script.Parent.PrismUI)
local Config=require(Rep.Shared.Config.MonetizationConfig)
local pg=Players.LocalPlayer:WaitForChild("PlayerGui")
local S,O,C=UDim2.fromScale,UDim2.fromOffset,Color3.fromHex
local api={}
local screen,veil,panel,content,footer,status,scale,confirmLayer,motionHost
local live,busy,seq,key,quote,state,phase= false,false,0,nil,nil,nil,""
local width,height=460,514
local colors={CaseBasic="7BEBC4",CaseNeon="B69CFF",CaseLegend="FFD47D"}
local function part(parent,name,x,y,w,h,color,round)
 local f=Instance.new("Frame");f.Name=name;f.Position=O(x,y);f.Size=O(w,h);f.BorderSizePixel=0
 if color then f.BackgroundColor3=C(color) else f.BackgroundTransparency=1 end
 if round then P.round(f,round) end
 f.Parent=parent;return f
end
local function label(parent,text,x,y,w,h,size,color,center)
 local l=Instance.new("TextLabel");l.BackgroundTransparency=1;l.Position=O(x,y);l.Size=O(w,h)
 l.Text=text;l.TextColor3=C(color or "EAF1FF");l.TextScaled=true;l.TextWrapped=true;l.Font=Enum.Font.GothamBold
 l.TextXAlignment=if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
 local f=Instance.new("UITextSizeConstraint");f.MaxTextSize=size;f.MinTextSize=9;f.Parent=l
 l.Parent=parent;return l
end
local function action(parent,name,text,x,y,w,h,tone,fn,dark)
 local b=Instance.new("TextButton");b.Name=name;b.AnchorPoint=Vector2.new(.5,.5)
 b.Position=O(x+w/2,y+h/2);b.Size=O(w,h);b.Text="";b.AutoButtonColor=false;b.BackgroundColor3=C(tone)
 b.BorderSizePixel=0;P.round(b,.20)
 local l=label(b,text,3,3,w-6,h-6,16,if dark then "172132" else "FAFDFF",true)
 if fn then b.Activated:Connect(fn) else b.Active=false;b.Selectable=false end
 b.Parent=parent;return b,l
end
local function glint(p,tone)
 p.BackgroundColor3=Color3.new(1,1,1);P.gradient(p,C(tone):Lerp(C("12192C"),.48),C("1C2944"),60)
 local rim=Instance.new("UIStroke");rim.Color=C(tone);rim.Transparency=.58;rim.Parent=p
end
local function layout()
 local v=veil.AbsoluteSize
 local s=math.max(.15, math.min((v.X-12)/width,(v.Y-12)/height,1.20))
 if scale then scale.Scale=s end
end
local function fmt(n) return "$"..require(game:GetService("ReplicatedStorage").Shared.Math.EconomyMath).formatNumber(tonumber(n) or 0) end
local function request(op,k)
 local r=Rep:FindFirstChild("FestivalCommerce")
 if not r or not r:IsA("RemoteFunction") then return {ok=false,message="Сервис кейсов ещё загружается"} end
 local ok,v=pcall(function() return r:InvokeServer(op,k) end)
 return if ok and type(v)=="table" then v else {ok=false,message="Нет ответа сервера. Проверь награды перед повтором."}
end
function api.Close()
 if not live then return end
 if phase=="Reveal" then return end
 seq+=1;phase=""
 local token=seq
 motionHost.Interactable=false
 P.panel(motionHost,false,function()
  if seq==token then screen.Enabled=false;pg:SetAttribute("FestivalModal",false) end
 end)
end
local function base(name,sub)
 panel:ClearAllChildren();scale=Instance.new("UIScale");scale.Parent=panel;layout()
 P.icon(panel,"Daily",O(13,10),O(48,48),nil)
 label(panel,name,68,10,width-132,35,23,colors[key])
 label(panel,sub,17,64,width-34,50,15,"CFDDF4",true)
 action(panel,"Close","×",width-49,12,35,35,"A43E60",api.Close)
 content=part(panel,"Content",16,120,width-32,302,nil)
 status=label(panel,"",15,height-32,width-30,26,13,"DDE9FF",true)
 footer=part(panel,"Actions",16,height-86,width-32,50,nil)
 confirmLayer=nil
end
local render,openConfirm
local function execute(op)
 if busy or phase=="Reveal" then return end
 seq+=1;local token=seq;busy=true;phase="Request"
 status.Text="Проверяем на сервере…"
 task.spawn(function()
  local r=request(op,key)
  busy=false
  if seq~=token or phase=="Reveal" or not screen.Enabled then return end
  if r.ok then
   status.Text=if op=="Buy" then "Заверши покупку в Roblox. Приз придёт после подтверждения." else "Ожидаем подтверждённый приз…"
   phase="Waiting"
   task.delay(if op=="Buy" then 30 else 6,function()
    if seq==token and screen.Enabled and phase=="Waiting" then phase="";render("Проверь инвентарь перед повторной попыткой.") end
   end)
  else
   phase="";if r.state then state=r.state;quote=state.Cases and state.Cases[key] end;render(r.message)
  end
 end)
end
local function dismiss()
 if confirmLayer then confirmLayer:Destroy();confirmLayer=nil end
end
openConfirm=function(op,desc,yes)
 if busy or confirmLayer or phase~="" then return end
 confirmLayer=part(panel,"ConfirmLayer",0,0,width,height,"07101E",.05)
 confirmLayer.BackgroundTransparency=.11;confirmLayer.Active=true;confirmLayer.ZIndex=20
 local m=part(confirmLayer,"Card",33,146,width-66,222,"24334B",.07)
 P.panel(m,true)
 glint(m,colors[key] or "FFD47D")
 label(m,if op=="Test" then "[STUDIO TEST]" else "Открыть кейс",16,12,width-98,36,22,"FFF1B6",true)
 label(m,desc,18,55,width-102,87,16,"FFFFFF",true)
 action(m,"Cancel","Отмена",16,163,165,44,"475774",dismiss)
 action(m,"Agree",yes,width-66-181,163,165,44,"84F3B9",function() dismiss();execute(op) end,true)
 m.ZIndex=21;for _,v in m:GetDescendants() do if v:IsA("GuiObject") then v.ZIndex=22 end end
end
render=function(msg)
 if not screen.Enabled then return end
 base((quote and quote.Name) or "Кейсы Арены","Случайные призы • Все возможные исходы и точные шансы ниже")
 status.Text=msg or "Приз выдаётся сервером до показа анимации"
 if not quote then label(content,"Кейс недоступен. Зайди немного позже.",10,60,width-52,90,20,"C4D5F4",true);return end
 local list=quote.Outcomes or {}
 local sc=Instance.new("ScrollingFrame");sc.Name="Odds";sc.BackgroundTransparency=1;sc.BorderSizePixel=0
 sc.Size=O(width-32,302);sc.ScrollBarThickness=4;sc.Parent=content
 local cw=width-45;local y=0
 for _,o in list do
  local h=68;local row=part(sc,"Outcome",0,y,cw,h,"23324D",.13);glint(row,colors[key])
  P.icon(row,"Codex",O(5,13),O(43,43),nil)
  label(row,o.Name or o.Id,55,5,cw-145,26,17)
  label(row,if (o.DuplicateText or "")~="" then "Повтор: "..o.DuplicateText else "",55,31,cw-61,32,12,"C6D9EE")
  label(row,string.format("%.6g%%",o.Percent),cw-84,7,78,27,17,colors[key],true)
  y+=h+8
 end
 sc.CanvasSize=O(0,y)
 if not state or not state.CasesAllowed or #list==0 then
  label(footer,"Случайные покупки недоступны для этого аккаунта.",0,0,width-32,49,15,"FFBCA4",true);return
 end
 local def=Config.Products[key]
 local prices=require(script.Parent.ShopPrices)
 local mode=prices.mode(def.Id,state)
 local mock=mode=="Mock"
 local hasCash=type(quote.CashPrice)=="number" and quote.CashPrice>0
 local bw=if hasCash and mode~="Off" then (width-44)/2 else width-32
 if hasCash then
  local cost=quote.CashPrice
  action(footer,"Cash",fmt(cost),0,0,bw,48,"85F6BC",function()
   openConfirm("CaseCash","Потратить "..fmt(cost).." игрового баланса? Возможен повтор с указанной компенсацией.","Открыть")
  end,true)
 end
 if mock then
  action(footer,"Studio","Тест • "..def.Price.." R$",width-32-bw,0,bw,48,"8AD8FF",function()
   openConfirm("Test","Выдать случайный приз бесплатно для проверки? Robux не будут списаны.","Выдать")
  end,true)
 elseif Config.EnableRealPurchases and (def.Id or 0)>0 then
  local cost=nil
  local b,l=action(footer,"Purchase","Проверяем цену…",width-32-bw,0,bw,48,"5B6E80",function()
   if cost then openConfirm("Buy",cost.." R$ • Финальная цена в Roblox. Известные шансы указаны выше.","Продолжить") end
  end,true)
  prices.product(key,state,function(n)
 if not l.Parent or not b.Parent then return end
 cost=n
 if n then l.Text=n.." R$";b.BackgroundColor3=C("8AD8FF") else l.Text="Недоступно" end
 end)
 elseif not hasCash then status.Text="Этот кейс сейчас недоступен" end
end
local function reveal(k,result)
 if not colors[k] or type(result)~="table" or type(result.Name)~="string" then return end
 if pg:GetAttribute("FestivalModal") and not screen.Enabled then
  local m=script.Parent:FindFirstChild("FestivalPanels");if m then require(m).Close() end
 end
 seq+=1;local token=seq
 phase="Reveal";if key~=k then quote=nil end;key=k;screen.Enabled=true;pg:SetAttribute("FestivalModal",true)
 base("Твой приз","Уже получен — открываем!")
 local bg=part(content,"Award",0,8,width-32,250,"283A58",.12)
 glint(bg,colors[k]);bg.ClipsDescendants=true
 local icon=P.icon(bg,"Daily",O(146,25),O(136,136),nil)
 local wheel=label(bg,"",15,164,width-62,55,23,"FFFFFF",true)
 local outcomes=if quote and quote.Outcomes then quote.Outcomes else {}
 local function finish()
  if seq~=token then return end
  phase="Won";wheel.Text=result.Name;wheel.TextColor3=C(colors[k]);label(bg,result.Detail or "",12,215,width-56,32,16,"FFFFFF",true)
  status.Text=if result.Duplicate then "Повтор • Компенсация выдана" else "Награда добавлена в профиль"
  action(footer,"Finish","Принять",0,0,width-32,48,"86F5BA",api.Close,true)
  require(script.Parent.AudioController).PlaySfx("CashCollect")
 end
 if Gui.ReducedMotionEnabled or #outcomes==0 then finish();return end
 task.spawn(function()
  local start=os.clock();local ix=1
  local spinScale=Instance.new("UIScale");spinScale.Parent=icon
  while os.clock()-start<2.8 and seq==token do
   local t=math.clamp((os.clock()-start)/2.8,0,1)
   wheel.Text=outcomes[(ix-1)%#outcomes+1].Name;ix+=1
   spinScale.Scale=.83
   Tween:Create(spinScale,TweenInfo.new(.11,Enum.EasingStyle.Back),{Scale=1}):Play()
   task.wait(.075+.31*t*t)
  end
  if seq==token then finish() end
 end)
end
Market.PromptProductPurchaseFinished:Connect(function(uid,id,bought)
 if uid==Players.LocalPlayer.UserId and not bought and key and Config.Products[key] and id==Config.Products[key].Id and (phase=="Waiting" or phase=="Request") then
 seq+=1;phase="";if screen and screen.Enabled then render("Покупка отменена") end
 end
 end)
function api.Init()
 if live then return end
 live=true
 screen=Instance.new("ScreenGui");screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;screen.Name="FestivalCases";screen.ResetOnSpawn=false
 screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;screen.DisplayOrder=176;screen.Enabled=false;screen.Parent=pg
 veil=part(screen,"Veil",0,0,1,1,"030818");veil.Size=S(1,1);veil.BackgroundTransparency=.2;veil.ZIndex=1;veil.Active=true
 motionHost=P.motionWrapper(veil)
 panel=part(motionHost,"Case",0,0,width,height,"142036",.05);panel.ZIndex=2;panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=S(.5,.5)
 P.watch(screen)
 veil:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 Input.InputBegan:Connect(function(i,processed) if not processed and screen.Enabled and i.KeyCode==Enum.KeyCode.Escape then if confirmLayer then dismiss() else api.Close() end end end)
 task.spawn(function() local e=Rep:WaitForChild("FestivalCaseResult",30);if e and e:IsA("RemoteEvent") then e.OnClientEvent:Connect(reveal) end end)
end
function api.Open(k)
 if not colors[k] or not Config.Products[k] then return end
 api.Init()
 if phase=="Reveal" or busy then return end
 if pg:GetAttribute("FestivalModal") and not screen.Enabled then return end
 key=k;phase="";quote=nil;state=nil;seq+=1
 local token=seq
 pg:SetAttribute("FestivalModal",true);screen.Enabled=true
 base("Кейсы Арены","Загружаем призы и шансы…")
 motionHost.Interactable=true;P.panel(motionHost,true)
 task.spawn(function()
  local r=request("State")
  if seq~=token or not screen.Enabled then return end
  state=r.state;quote=state and state.Cases and state.Cases[k]
  render(if r.ok then nil else r.message)
 end)
end
return api
