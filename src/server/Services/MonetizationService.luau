--!strict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)
-- All product IDs are server-owned. Test grants are restricted to Studio mock profiles.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Market=game:GetService("MarketplaceService")
local Policy=game:GetService("PolicyService")
local Services=script.Parent
local Config=require(RS.Shared.Config.MonetizationConfig)
local Upgrades=require(RS.Shared.Config.UpgradeConfig)
local EconomyMath=require(RS.Shared.Math.EconomyMath)
local Cards=require(RS.Shared.Config.FanCodexConfig)
local Data=require(Services.DataService)
local Economy=require(Services.EconomyService)
local Levels=require(Services.LevelService)
local Fans=require(Services.FanCodexService)
local Friends=require(Services.FriendBonusService)
local Daily=require(Services.DailyRewardService)
local R=require(Services.CommerceRules)
local optional=Services:FindFirstChild("CaseService")
local cases:any=if optional and optional:IsA("ModuleScript") then require(optional) else nil
local Potions=require(Services.PotionService)
local W=require(Services.FortuneWheelService)
local Plots=require(Services.PlotService)
local Quests=require(Services.QuestService)
local M={}
local busy:any={}
local last:any={}
local receiving:any={}
local permissions:any={}
local ready:any={}
local queue:any={}
local index:any={}
local activePrompt:any={}
local notice=Instance.new("RemoteEvent");notice.Name="FestivalNotice"
local caseResult=Instance.new("RemoteEvent");caseResult.Name="FestivalCaseResult"
local fortuneResult=Instance.new("RemoteEvent");fortuneResult.Name="FortuneResult"
local rpc=Instance.new("RemoteFunction");rpc.Name="FestivalCommerce"
local studio=Run:IsStudio() and Data.IsMockMode()
local real=Config.EnableRealPurchases==true
local function expire(player:Player,p:any)
 local now=os.time()
 local a=activePrompt[player]
 if a and now-a.when>180 then activePrompt[player]=nil end
 for id,q in p.PendingCommerce do
  if now-(q.When or 0)>180 then
   local row=index[tonumber(id)]
   if row and (row.gift or row.k=="OfflineDouble") then
    p.DeferredCommerce=p.DeferredCommerce or {}
    p.DeferredCommerce[id]=q
   end
   p.PendingCommerce[id]=nil
  end
 end
end
local function get(player:Player):any
 local session=Data.GetSession(player)
 return if session then session.Profile else nil
end
local function sync(player:Player,p:any)
 if get(player)~=p then return end
 for _,k in {"VIP","MegaArena","Legend"} do player:SetAttribute(k,p.Passes[k]==true) end
 local plot=Plots.GetPlot(player)
 local display=if p.ArenaStyle=="MegaArena" and not p.Passes.MegaArena then "Auto" else p.ArenaStyle
 if plot and plot.Model:GetAttribute("ArenaStyle")~=display then Plots.ApplyProfileVisuals(player,p) end
 Potions.Sync(player,p)
 player:SetAttribute("Skateboard",p.Passes.Skateboard==true or p.SkateOwned==true)
 player:SetAttribute("MagicCarpet",p.Passes.MagicCarpet==true)
 player:SetAttribute("SpeedBoostUntil",p.SpeedBoostUntil or 0)
 for _,k in {"Cash","Streams","All"} do player:SetAttribute(k.."BoostUntil",p.Boosts[k] or 0) end
 for _,k in {"AutoShow","AutoBeat","AutoStudio"} do
  player:SetAttribute(k,p.Passes[k]==true and p.Automation[k]==true)
  player:SetAttribute(k.."Owned",p.Passes[k]==true)
 end
 player:SetAttribute("AutoShowProgram",p.Automation.Program)
 player:SetAttribute("DoubleXP",p.Passes.DoubleXP==true)
 player:SetAttribute("AutoUpgrade",p.AutoUpgrade==true and p.Passes.AutoUpgrade==true)
 player:SetAttribute("AutoUpgradeTarget",p.Career.AutoUpgradeTarget or "Auto")
 player:SetAttribute("StarterPurchased",p.StarterPurchased)
 player:SetAttribute("FestivalRevision",(player:GetAttribute("FestivalRevision") or 0)+1)
 Levels.SyncLeaderstats(player,p)
 Economy.PushState(player,true)
end
local function isCase(key:string):boolean
 return key=="CaseBasic" or key=="CaseNeon" or key=="CaseLegend"
end
local function isWheel(key:string):boolean
 return key=="WheelSpin1" or key=="WheelSpin5"
end
local function wheelAllowed(player:Player):boolean
 if studio then return true end
 local policy=permissions[player]
 return policy~=nil and policy.ArePaidRandomItemsRestricted==false
end
local function allowed(player:Player):boolean
 return studio or (permissions[player]~=nil and permissions[player].ArePaidRandomItemsRestricted==false)
end
-- Lock each displayed offer briefly; live revenue can change during confirmation.
local cashQuotes:{[Player]:any}={}
local xpQuotes:{[Player]:any}={}
local function packValue(d:any,need:number):number
 return math.min(1e15,math.max(d.MinCash,math.floor(math.min(need,1e15/Config.Products.Cash4.GoalFraction)*d.GoalFraction)))
end
local function packOffers(player:Player,p:any):any
 local need=Economy.GetReferenceNeed(p)
 local offers:{[string]:number}={}
 for k,d in Config.Products do
  if d.GoalFraction then offers[k]=packValue(d,need) end
 end
 cashQuotes[player]={expires=os.clock()+180,offers=offers}
 return offers
end
local function acceptPack(player:Player,key:string,expected:any):number?
 local q=cashQuotes[player]
 if not q or os.clock()>q.expires or type(expected)~="number" or q.offers[key]~=expected then return nil end
 cashQuotes[player]=nil
 return q.offers[key]
end
local function xpOffers(player:Player,p:any):any
 local offers={}
 for k,d in Config.Products do
  if d.Levels then
   local amount,goal=Levels.PreviewLevels(p,d.Levels)
   offers[k]={Amount=amount,Goal=goal,Available=goal==p.ManagerLevel+d.Levels}
  end
 end
 xpQuotes[player]={expires=os.clock()+180,offers=offers}
 return offers
end
local function state(player:Player,p:any):any
 local boosts=table.clone(p.Boosts)
 boosts.Server=RS:GetAttribute("ServerHypeUntil") or 0
 boosts.Giant=RS:GetAttribute("GiantUntil") or 0
 local permitted=allowed(player)
 return {ArenaStyle=p.ArenaStyle,DailyRewards=p.DailyRewards,Passes=p.Passes,Boosts=boosts,StarterPurchased=p.StarterPurchased,
  AutoUpgradeTarget=p.Career.AutoUpgradeTarget or "Auto",Goal=player:GetAttribute("EndgameGoal") or "Codex",
  GroupClaimed=p.GroupClaimed,AutoUpgrade=p.AutoUpgrade,NextGoal=Economy.GetNextGoalCost(p),CashOffers=packOffers(player,p),XPOffers=xpOffers(player,p),Automation=p.Automation,
  StudioMock=studio,StudioTest=studio and not Config.EnableRealPurchases,FriendBonusPercent=p.FriendBonusPercent,
  PendingOfflineCash=p.PendingOfflineCash,Recording=R.firstRecording(p)~=nil,Guest=p.Guest,
  WheelPaidAllowed=wheelAllowed(player),WheelRealPurchases=real,
  SkateOwned=p.SkateOwned==true,SpeedBoostUntil=p.SpeedBoostUntil or 0,
  CasesAllowed=permitted,RandomRestricted=not permitted,LuckOdds=Fans.LuckOdds(p),
  Cases=if cases then cases.State(player,p) else nil}
end
function M.HasPass(player:Player,k:string):boolean
 local p=get(player)
 return p~=nil and p.Passes[k]==true
end
function M.AwardBadge(player:Player,k:string)
 local id=Config.Badges[k]
 if not id or id<=0 or Run:IsStudio() then return end
 task.spawn(function()
  pcall(function() if not game:GetService("BadgeService"):UserHasBadgeAsync(player.UserId,id) then
   game:GetService("BadgeService"):AwardBadgeAsync(player.UserId,id) end end)
 end)
end
function M.CheckPlayerPasses(player:Player)
 local p=get(player)
 if not p then return end
 local passes=table.clone(p.GiftedPasses)
 if not studio then
  local ok,info=pcall(function() return Policy:GetPolicyInfoForPlayerAsync(player) end)
  if get(player)~=p then return end
  if ok then permissions[player]=info end
 end
 if real then
  for k,def in Config.GamePasses do
   if def.Id>0 then
    local ok,yes=pcall(function() return Market:UserOwnsGamePassAsync(player.UserId,def.Id) end)
    if ok and yes then passes[k]=true end
   end
  end
 end
 if get(player)~=p then return end
 for k,yes in p.Passes do if yes and p.GiftedPasses[k] then passes[k]=true end end
 if not allowed(player) then passes.Luck=nil end
 if passes.Skateboard then p.SkateOwned=true end
 if passes.MegaArena and not p.MegaActivated then p.ArenaStyle="MegaArena";p.MegaActivated=true end
 p.Passes=passes
 p.FriendBonusPercent=player:GetAttribute("FriendBonusPercent") or 0
 ready[player]=true
 sync(player,p)
end
local function giant(job:any)
 RS:SetAttribute("GiantUserId",job.id)
 RS:SetAttribute("GiantUntil",os.time()+600)
 notice:FireAllClients("★ "..job.name.." ПОКОРИЛ НЕБО "..Brand.CityNameRu.."! +50% кэш всем на 10 минут!")
end
local function pass(p:any,k:string)
 if k=="Turbo" and not p.Passes.Turbo then
  for _,artist in p.OwnedCelebs do
   if artist.StudioFinishTime then
    artist.StudioFinishTime=os.time()+math.ceil(math.max(0,artist.StudioFinishTime-os.time())/2)
   elseif artist.StudioRemainingSec then artist.StudioRemainingSec=math.ceil(artist.StudioRemainingSec/2) end
  end
 end
 if k=="Skateboard" then p.SkateOwned=true end
 if k=="MegaArena" and not p.Passes[k] then p.ArenaStyle="MegaArena";p.MegaActivated=true end
 p.Passes[k]=true
end
local function grantRecipient(p:any,key:string,loaded:boolean):boolean
 if not p or not loaded then return false end
 p.GiftedPasses[key]=true
 pass(p,key)
 return true
end
local function deliverGift(player:Player,key:string,id:number):boolean
 if id==player.UserId then return false end
 local recipient=Players:GetPlayerByUserId(id)
 if not recipient then return Data.DeliverOfflineGift(id,key) end
 local p=get(recipient)
 local already=p and p.GiftedPasses[key]
 if not grantRecipient(p,key,ready[recipient]==true) then return false end
 if not Data.SavePlayer(recipient,false) then return false end
 if not already and get(recipient)==p then
  sync(recipient,p)
  notice:FireClient(recipient,"Подарок от "..player.Name..": "..Config.GamePasses[key].Name.."!")
 end
 return true
end
local function grant(player:Player?,p:any,k:string,intent:any,op:string,purchaseId:string):(boolean,string,any?)
 local now=os.time()
 local def=Config.Products[k]
 if k=="FinishTrack" then
  local d=p.OwnedCelebs[intent.Artist]
  if d and d.State=="Studio" and d.StudioFinishTime and d.StudioFinishTime>now and d.StudioFinishTime<=intent.Finish then
   d.StudioFinishTime=now
  else
   p.FinishCredits+=1
   return true,"Запись уже готова: следующая завершится мгновенно",nil
  end
 elseif not player then
  return false,"",nil
 elseif isWheel(k) then
  return W.Spin(player,p,def.Spins,false)
 elseif isCase(k) then
  if cases then return cases.Grant(player,p,k,op,purchaseId) end
  return false,"Кейс пока недоступен",nil
 elseif k=="Starter" then
  if not p.StarterPurchased then
   p.StarterPurchased=true
   R.item(p,"Arch")
   if not R.card(p,Cards.List,"Rare",false) then R.cash(p,3000) end
  end
  R.cash(p,intent.Amount)
  R.extend(p,"Cash",1800,now)
 elseif k=="Guest" then
  p.Guest=true
 elseif k=="CashBoost" then
  R.extend(p,"Cash",1800,now)
 elseif k=="Giant" then
  local job={id=player.UserId,name=player.DisplayName}
  if (RS:GetAttribute("GiantUntil") or 0)>now then table.insert(queue,job) else giant(job) end
 elseif k=="ServerHype" then
  Economy.ActivateServerHype(900)
  notice:FireAllClients(player.DisplayName.." запускает ×2 доход и фанатов на 15 минут!")
 elseif k=="OfflineDouble" then
  local pending=Economy.TakeOfflineCash(player,p,intent)
  R.cash(p,pending+intent.Amount)
 elseif def and def.Levels then
  local _,goal=Levels.PreviewLevels(p,def.Levels)
  if goal<p.ManagerLevel+def.Levels then return false,"Недостаточно доступных уровней",nil end
  if not Levels.GrantLevels(player,p,def.Levels,intent.Amount) then return false,"Уровень не выдан",nil end
 elseif def and def.GoalFraction then
  R.cash(p,intent.Amount)
 else
  return false,"Товар не найден",nil
 end
 return true,"Получено: "..def.Name,nil
end
local function quote(p:any,key:string,target:number):any
 local goal=Economy.GetNextGoalCost(p)
 local d=Config.Products[key]
 local artist=R.firstRecording(p)
 local amount=0
 if key=="Starter" then amount=math.max(2500,math.floor(goal*.5))
 elseif key=="OfflineDouble" then amount=math.floor(p.PendingOfflineCash)
 elseif d and d.Levels then amount=Levels.PreviewLevels(p,d.Levels)
 elseif d and d.GoalFraction then amount=packValue(d,Economy.GetReferenceNeed(p)) end
 return {When=os.time(),Target=target,Amount=amount,Artist=artist or "",Finish=if artist then p.OwnedCelebs[artist].StudioFinishTime else 0}
end
local function liveEligible(enabled:boolean,id:any,needsIndex:boolean):boolean
 return enabled and type(id)=="number" and id>0 and (not needsIndex or index[id]~=nil)
end
local function cancelProduct(p:any,id:string,bought:boolean):boolean
 if bought or not p or not p.PendingCommerce[id] then return false end
 p.PendingCommerce[id]=nil
 return true
end
local function commitReceipt(p:any,rid:string,apply:()->boolean,save:()->boolean):boolean
 if rid=="" then return false end
 if table.find(p.ProcessedReceipts,rid) then return save() end
 if not apply() then return false end
 table.insert(p.ProcessedReceipts,rid)
 return save()
end
local function runReceipt(locks:any,owner:any,work:()->boolean):boolean
 if locks[owner] then return false end
 locks[owner]=true
 local ok,done=pcall(work)
 locks[owner]=nil
 if not ok then warn("[Commerce] receipt not yet saved: ",done) end
 return ok and done==true
end
local function process(player:Player,info:any):boolean
 local p=get(player)
 if not p or not ready[player] then return false end
 if type(info.PurchaseId)~="string" then return false end
 local rid=info.PurchaseId
 local row=index[info.ProductId]
 if not row then return false end
 local applied=false
 local msg,result
 local saved=commitReceipt(p,rid,function()
 local id=tostring(info.ProductId)
 local intent=p.PendingCommerce[id] or (p.DeferredCommerce and p.DeferredCommerce[id])
 if not intent then
  -- No externally purchased gift/consumable needing a missing target is silently consumed.
  if row.gift or row.k=="OfflineDouble" then return false end
  intent=quote(p,row.k,0)
        if row.k=="FinishTrack" then intent.Artist="";intent.Finish=0 end
 end
 local ok
 if row.gift then
  ok=deliverGift(player,row.k,intent.Target)
  msg="Подарок доставлен!"
 else
  ok,msg,result=grant(player,p,row.k,intent,"Receipt",rid)
 end
 if not ok or get(player)~=p then return false end
 applied=true
 if p.DeferredCommerce then p.DeferredCommerce[id]=nil end
 local a=activePrompt[player]
 if a and not a.pass and a.id==info.ProductId then activePrompt[player]=nil end
 p.PendingCommerce[id]=nil
 return true
 end,function() return Data.SavePlayer(player,false) end)
 if not saved then return false end
 if applied and get(player)==p then
  sync(player,p)
  notice:FireClient(player,msg)
  if result~=nil then
   if isWheel(row.k) then fortuneResult:FireClient(player,result)
   else caseResult:FireClient(player,row.k,result) end
  end
 end
 return true
end
local function receipt(info:any)
 local no=Enum.ProductPurchaseDecision.NotProcessedYet
 if not real then return no end
 local player=Players:GetPlayerByUserId(info.PlayerId)
 if not player then return no end
 local timeout=os.clock()+25
 while (not ready[player] or receiving[player]) and player.Parent==Players and os.clock()<timeout do task.wait(.2) end
 if receiving[player] or not ready[player] then return no end
 local done=runReceipt(receiving,player,function() return process(player,info) end)
 return if done then Enum.ProductPurchaseDecision.PurchaseGranted else no
end
function M.SelfCheck():(boolean,string)
 if not Run:IsStudio() then return false,"Studio only" end
 local reports:{string}={}
 local passed=true
 local function check(name:string,ok:boolean)
  if not ok then passed=false end
  table.insert(reports,name.."="..(if ok then "PASS" else "FAIL"))
 end
 local p:any={OwnedCelebs={},FinishCredits=0,ProcessedReceipts={},PendingCommerce={cancel={}},
  Passes={},GiftedPasses={}}
 local recipient:any={Passes={},GiftedPasses={}}
 local locks:any={}
 local durable=false
 local saves=0
 local function save():boolean
  saves+=1
  return durable
 end
 local function apply():boolean
  local ok=grant(nil,p,"FinishTrack",{Artist="",Finish=0},"Receipt","fixture")
  return ok
 end
 local function purchase():boolean
  return commitReceipt(p,"fixture",apply,save)
 end
 check("cancel",cancelProduct(p,"cancel",false) and next(p.PendingCommerce)==nil
  and p.FinishCredits==0 and #p.ProcessedReceipts==0)
 check("live-zero-id",not liveEligible(true,0,false) and not liveEligible(true,0,true))
 check("payments-disabled",not real)
 local blocked=false
 local first=runReceipt(locks,p,function()
  blocked=not runReceipt(locks,p,purchase)
  return purchase()
 end)
 check("parallel",blocked and locks[p]==nil)
 check("deferred-save",not first and p.FinishCredits==1 and saves==1)
 durable=true
 check("retry",purchase() and p.FinishCredits==1 and saves==2)
 check("duplicate",purchase() and p.FinishCredits==1 and #p.ProcessedReceipts==1 and saves==3)
 local unavailable=commitReceipt(p,"gift",function()
  return grantRecipient(recipient,"VIP",false)
 end,save)
 check("recipient-unavailable",not unavailable and not recipient.Passes.VIP and #p.ProcessedReceipts==1)
 local gift=commitReceipt(p,"gift",function()
  return grantRecipient(recipient,"VIP",true)
 end,save)
 check("gift",gift and recipient.Passes.VIP==true and recipient.GiftedPasses.VIP==true
  and not p.Passes.VIP and not p.GiftedPasses.VIP and #p.ProcessedReceipts==2)
 return passed,table.concat(reports," | ")
end
local function request(player:Player,p:any,op:string,key:any,target:any):(boolean,string)
 if op=="State" then return true,"" end
 if op=="Priority" or op=="Goal" then
  local en=p.Settings.Language=="EN"
  if op=="Priority" then
   if p.Passes.AutoUpgrade~=true then return false,if en then "Pass required" else "Нужен пропуск" end
   if type(key)~="string" or #key>48 or (key~="Auto" and not Upgrades.ById[key]) then
    return false,if en then "Unknown upgrade" else "Неизвестное улучшение"
   end
   p.Career.AutoUpgradeTarget=key
   return true,if en then "Priority saved" else "Приоритет сохранён"
  end
  if not Quests.IsEndgame(p) or (key~="Codex" and key~="Attendance" and key~="Hard") then
   return false,if en then "Goal unavailable" else "Цель недоступна"
  end
  player:SetAttribute("EndgameGoal",key)
  return true,if en then "Goal selected" else "Цель выбрана"
 end
 if op=="ArenaStyle" then
 if type(key)~="string" or #key>16 then return false,"Неизвестный стиль" end
 if key=="MegaArena" then
 if not p.Passes.MegaArena then return false,"Нужна Мега-Арена" end
 elseif key~="Auto" then
 local n=tonumber(key:match("^Stage_(%d+)$"))
 if not n or n<1 or n>p.Upgrades.Stage or key~="Stage_"..n then return false,"Этот этап ещё закрыт" end
 end
 local plot=Plots.GetPlot(player)
 if not plot then return false,"Площадка ещё загружается" end
 if plot.Model:GetAttribute("IsConcertActive") and key:match("^Stage_") and key~="Stage_"..p.Upgrades.Stage then return false,"Смени сцену после шоу" end
 p.ArenaStyle=key
 task.spawn(Data.SavePlayer,player,false)
 return true,"Стиль арены сохранён"
 end
 if op=="Daily" then
  local ok,msg,xp=Daily.claim(p,os.time(),Economy.GetNextGoalCost(p),R,Cards.List)
  if xp>0 then Levels.AddXp(player,p,xp) end
  return ok,msg
 end
 if op=="Group" then
  if p.GroupClaimed then return false,"Уже получено" end
  if Config.GroupId>0 then
   local ok,isMember=pcall(function() return player:IsInGroupAsync(Config.GroupId) end)
   if not ok then ok,isMember=pcall(function() return player:IsInGroup(Config.GroupId) end) end
   if not ok or not isMember then return false,"Сначала вступи в группу" end
  elseif not studio then return false,"Группа не подключена" end
  if get(player)~=p or p.GroupClaimed then return false,"Награда недоступна" end
  p.GroupClaimed=true;R.cash(p,1500);R.extend(p,"Cash",1200,os.time())
  if not R.card(p,Cards.List,"Rare",true) then R.cash(p,3000) end
  return true,"Награда за группу получена!"
 end
 if op=="Automation" then
  if key=="Program" then
   if not p.Passes.AutoShow or (target~="Cash" and target~="Hype" and target~="XP") then return false,"Режим недоступен" end
   p.Automation.Program=target
  else
   if key~="AutoShow" and key~="AutoBeat" and key~="AutoStudio" then return false,"Неизвестный режим" end
   if not p.Passes[key] or type(target)~="boolean" then return false,"Нужен пропуск" end
   p.Automation[key]=target
  end
  return true,"Настройки сохранены"
 end
 if op=="Auto" then
  if not p.Passes.AutoUpgrade then return false,"Нужен пропуск" end
  p.AutoUpgrade=not p.AutoUpgrade
  return true,if p.AutoUpgrade then "Авто-улучшения включены" else "Авто-улучшения выключены"
 end
 local gift=op=="Gift" or op=="TestGift"
 local test=op=="Test" or op=="TestGift"
 if not (gift or test or op=="Buy" or op=="CaseCash") or type(key)~="string" or #key>48 then return false,"Неверное действие" end
 local isPass=Config.GamePasses[key]~=nil
 local def=Config.GamePasses[key] or Config.Products[key]
 if not def or (gift and not def.GiftId) then return false,"Неизвестный товар" end
 local product=if gift then def.GiftId else def.Id
 if op=="CaseCash" then
  if key~="CaseBasic" then return false,"Недоступно" end
 elseif test then
  local session=Data.GetSession(player)
  if not studio or not session or not session.UseMock or (Config.EnableRealPurchases and product>0) then return false,"Нужен тестовый режим Studio" end
 elseif not liveEligible(real,product,not isPass or gift) then return false,"Покупки отключены" end
 if isWheel(key) and not wheelAllowed(player) then return false,"Платные прокруты недоступны" end
 if isCase(key) or key=="Luck" then
  if not allowed(player) then return false,"Недоступно для этого профиля" end
  if isCase(key) then
   if not cases then return false,"Кейсы ещё не открыты" end
   local ok,msg=cases.Check(player,p,key,op)
   if not ok then return false,msg end
  elseif not test and #Fans.LuckOdds(p)==0 then return false,"Пока нет доступных гостей" end
 end
 if gift then
  if type(target)~="number" or math.abs(target)>9e15 or target%1~=0 or target==player.UserId then return false,"Выбери другого игрока" end
  local receiver=Players:GetPlayerByUserId(target)
  if not receiver or not ready[receiver] or M.HasPass(receiver,key) then return false,"Игрок недоступен или пропуск уже получен" end
  if not studio and (not permissions[player] or not permissions[receiver] or permissions[player].IsPaidItemTradingAllowed~=true or permissions[receiver].IsPaidItemTradingAllowed~=true) then return false,"Для этих профилей подарки недоступны" end
 elseif isPass and (p.Passes[key] or key=="Skateboard" and p.SkateOwned) then return false,"Уже получено"
 elseif key=="Starter" and p.StarterPurchased then return false,"Набор уже получен"
 elseif key=="Giant" and (RS:GetAttribute("GiantUntil") or 0)>os.time() then return false,"Небо уже занято"
 elseif key=="FinishTrack" and not R.firstRecording(p) then return false,"Сначала начни запись"
 elseif key=="Guest" and p.Guest then return false,"Гость уже приглашён"
 elseif key=="OfflineDouble" and p.PendingOfflineCash<1 then return false,"Нет офлайн-выручки" end
 local intent=quote(p,key,if gift then target else 0)
 if key=="OfflineDouble" then
  local productKey=tostring(product)
  if p.PendingCommerce[productKey] or (p.DeferredCommerce and p.DeferredCommerce[productKey]) then
   return false,if p.Settings.Language=="EN" then "Purchase pending" else "Покупка ожидает подтверждения"
  end
  local session:any=Data.GetSession(player)
  if not session or session.Profile~=p then return false,"Профиль закрыт" end
  local info=session.OfflineInfo
  if info then intent.SettlementId=info.SettlementId end
 end
 if def.Levels then
  local q=xpQuotes[player]
  local displayed=q and q.offers[key]
  local amount,goal=Levels.PreviewLevels(p,def.Levels)
  if goal<p.ManagerLevel+def.Levels then return false,"Недостаточно доступных уровней" end
  if not displayed or not displayed.Available or os.clock()>q.expires or type(target)~="number" or displayed.Amount~=target or displayed.Goal~=goal or displayed.Amount~=amount then return false,"Опыт обновился. Проверь пакет ещё раз." end
  xpQuotes[player]=nil
  intent.Amount=displayed.Amount
 elseif def.GoalFraction then
  local locked=acceptPack(player,key,target)
  if not locked then return false,"Суммы обновлены. Проверь пакет ещё раз." end
  intent.Amount=locked
 end
 if key=="FinishTrack" and target~=nil then
  -- Always bind this artist and this session's deadline before opening a payment prompt.
  if type(target)~="string" or #target==0 or #target>80 then return false,"Неизвестный артист" end
  local rec=p.OwnedCelebs[target]
  if not rec or rec.State~="Studio" or not rec.StudioFinishTime or rec.StudioFinishTime<=os.time() then
   return false,"У этого артиста нет активной записи"
  end
  intent.Artist=target
  intent.Finish=rec.StudioFinishTime
 end
 if test or op=="CaseCash" then
  if gift then
   local done=deliverGift(player,key,target)
   return done,if done then "Подарок доставлен!" else "Подарок не доставлен"
  elseif isPass then
   p.GiftedPasses[key]=true
   pass(p,key)
   return true,"Открыто: "..def.Name
  end
  local ok,msg,result=grant(player,p,key,intent,op,"")
  if ok and result~=nil then
   if isWheel(key) then W.Sync(player,p);task.spawn(Data.SavePlayer,player,false);fortuneResult:FireClient(player,result)
   else caseResult:FireClient(player,key,result) end
  end
  return ok,msg
 end
 expire(player,p)
 if activePrompt[player] then return false,"Дождись завершения покупки" end
 if isPass and not gift then
  activePrompt[player]={id=product,when=os.time(),pass=true}
 local ok=pcall(function() Market:PromptGamePassPurchase(player,product) end)
 if not ok then activePrompt[player]=nil end
  return ok,if ok then "Подтверди в Roblox" else "Окно покупки недоступно"
 end
 local id=tostring(product)
 if p.PendingCommerce[id] then return false,"Предыдущая покупка ожидает подтверждения" end
 -- Bind the recipient and quote durably before any real prompt.
 p.PendingCommerce[id]=intent
 if not Data.SavePlayer(player,false) or get(player)~=p then
  p.PendingCommerce[id]=nil
  return false,"Попробуй ещё раз: данные не сохранены"
 end
 activePrompt[player]={id=product,when=os.time(),pass=false}
 local ok=pcall(function() Market:PromptProductPurchase(player,product) end)
 if not ok then
  activePrompt[player]=nil
  p.PendingCommerce[id]=nil
  Data.SavePlayer(player,false)
 end
 return ok,if ok then "Подтверди в Roblox" else "Окно покупки недоступно"
end
local function invoke(player:Player,op:any,key:any,target:any):any
 local p=get(player)
 if not p or not ready[player] then return {ok=false,message="Загружаем профиль…"} end
 if type(op)~="string" or #op>16 then return {ok=false,message="Неверный запрос"} end
 local now=os.clock()
 local bucket=last[player] or {time=now,tokens=8}
 last[player]=bucket
 bucket.tokens=math.min(8,bucket.tokens+(now-bucket.time)*5);bucket.time=now
 if busy[player] or bucket.tokens<1 then return {ok=false,message="Секунду…"} end
 bucket.tokens-=1
 busy[player]=true
 local worked,ok,msg=pcall(request,player,p,op,key,target)
 busy[player]=nil
 if not worked then warn("[Commerce] ",ok);return {ok=false,message="Попробуй позже"} end
 if get(player)~=p then return {ok=false,message="Профиль закрыт"} end
 if ok and op~="State" then
  sync(player,p)
  if op=="Daily" or op=="Group" or op=="CaseCash" or op=="Priority" or (op=="Test" and key=="OfflineDouble") then
   task.spawn(Data.SavePlayer,player,false)
  end
 end
 return {ok=ok,message=msg,state=state(player,p)}
end
local function tickPlayer(player:Player)
 local p=get(player)
 if not p or not ready[player] then return end
 expire(player,p)
 if p.Passes.AutoCollect and p.RegisterCash>=1 then Economy.CollectRegister(player,false) end
 if p.Passes.AutoUpgrade and p.AutoUpgrade and p.OwnedCelebs.twelve_twelve then
  local status=Upgrades.StageStatus(p.Upgrades)
  local nextItem=status.NextItem
  if nextItem then
   local branch=nextItem.Branch
   local preferred=p.Career.AutoUpgradeTarget
   if not status.Complete and type(preferred)=="string" and preferred~=branch and preferred~="Stage" then
    local choice=Upgrades.ById[preferred]
    local level=p.Upgrades[preferred]
    if choice and type(level)=="number" and choice.Prices[level+1] then
     local preview=table.clone(p.Upgrades)
     preview[preferred]=level+1
     if Upgrades.StageStatus(preview).Count>status.Count then branch=preferred end
    end
   end
   local def=Upgrades.ById[branch]
   local price=def and def.Prices[(p.Upgrades[branch] or 0)+1]
   if price and price<=p.Cash and EconomyMath.spendQuote(p,price,"AutoUpgrade") then
    Economy.BuyUpgrade(player,branch)
   end
  end
 end
end
function M.Init()
 local function register(id:number?,k:string,gift:boolean)
  if id and id>0 then
   assert(not index[id],"Duplicate developer product ID: "..id)
   index[id]={k=k,gift=gift}
  end
 end
 for k,def in Config.Products do register(def.Id,k,false) end
 for k,def in Config.GamePasses do register(def.GiftId,k,true) end
 local missing={} local passIds={} local readyPass,readyProduct,readyGift=0,0,0
 for k,d in Config.GamePasses do
 if d.Id>0 then assert(not passIds[d.Id],"Duplicate pass ID");passIds[d.Id]=true;readyPass+=1 else table.insert(missing,k) end
 if d.GiftId~=nil then if d.GiftId>0 then readyGift+=1 else table.insert(missing,k..".GiftId") end end
 end
 for k,d in Config.Products do if d.Id>0 then readyProduct+=1 else table.insert(missing,k) end end
 table.sort(missing)
 print(("[Commerce] EnableRealPurchases=%s | Passes ready: %d/14 | Products ready: %d/18 | Gifts ready: %d/5"):format(tostring(real),readyPass,readyProduct,readyGift))
 if #missing>0 then print("[Commerce] Id=0: "..table.concat(missing,", ")) end
 Market.ProcessReceipt=receipt
 Market.PromptGamePassPurchaseFinished:Connect(function(player,id,bought)
  local a=activePrompt[player]
 if a and a.pass and a.id==id then activePrompt[player]=nil end
 if not bought or not real then return end
  local p=get(player)
  if not p then return end
  for key,def in Config.GamePasses do
   if def.Id==id and id>0 and (key~="Luck" or allowed(player)) then
    pass(p,key)
 task.spawn(Data.SavePlayer,player,false)
 sync(player,p)
 notice:FireClient(player,"✓ Куплено: "..def.Name.."!")
 break
   end
  end
 end)
 Market.PromptProductPurchaseFinished:Connect(function(uid,id,bought)
  if not real then return end
  local player=Players:GetPlayerByUserId(uid)
  local a=player and activePrompt[player]
 if not player then return end
 if not a then
 local p=get(player)
 if not bought and p and p.DeferredCommerce and p.DeferredCommerce[tostring(id)] then p.DeferredCommerce[tostring(id)]=nil;task.spawn(Data.SavePlayer,player,false) end
 return end
 if a.pass or a.id~=id then return end
  activePrompt[player]=nil
  local p=get(player)
  -- This signal can only cancel an uncompleted prompt. Grants use ProcessReceipt exclusively.
  if cancelProduct(p,tostring(id),bought) then
   Data.SavePlayer(player,false)
  end
 end)
 notice.Parent=RS;caseResult.Parent=RS;fortuneResult.Parent=RS
 rpc.OnServerInvoke=invoke
 rpc.Parent=RS
 Friends.start(function(player,bonus,friend)
  player:SetAttribute("FriendBonusPercent",bonus)
  player:SetAttribute("FriendCount",bonus/10)
  local p=get(player)
  if p then
   p.FriendBonusPercent=bonus
   if friend then notice:FireClient(player,"Друг "..friend.Name.." зашёл на сервер! Твой бонус: +"..bonus.."%") end
   if ready[player] then Economy.PushState(player,true) end
  end
 end)
 Players.PlayerRemoving:Connect(function(player)
  cashQuotes[player]=nil;xpQuotes[player]=nil;last[player]=nil;permissions[player]=nil;ready[player]=nil;busy[player]=nil;receiving[player]=nil;activePrompt[player]=nil
 end)
 task.spawn(function()
  while true do
   task.wait(2)
   if (RS:GetAttribute("GiantUntil") or 0)<=os.time() then
    if #queue>0 then giant(table.remove(queue,1))
    elseif RS:GetAttribute("GiantUserId") then RS:SetAttribute("GiantUserId",nil) end
   end
   for _,player in Players:GetPlayers() do tickPlayer(player) end
  end
 end)
end
return M