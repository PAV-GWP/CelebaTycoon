--!strict
-- Commerce is the sole public gateway; no remotes here. The receipt ledger and policy
-- checks live in MonetizationService. Odds remain identical with or without duplicates.
local R=require(script.Parent.CommerceRules)
local EconomyMath=require(game:GetService("ReplicatedStorage").Shared.Math.EconomyMath)
local C={}
local rng=Random.new()
local perkBonus={NeonStatue=.10,LaserArch=.12,GoldenPalm=.15,MythicStatue=.20}
local cases:any={
 CaseBasic={Name="Кейс артиста",CashPrice=850,Outcomes={
  {Id="Boombox",Name="Бумбокс (декор)",Percent=35,Item="Boombox"},
  {Id="Arch",Name="Неоновая арка",Percent=25,Item="Arch"},
  {Id="Boost15",Name="×2 деньги на 15 мин",Percent=25,Seconds=900},
  {Id="RareVinyl",Name="Редкий фанат: Винил-коллекционер",Percent=15,Fan="vinyl_collector",Cash=3000},
 }},
 CaseNeon={Name="Неоновый VIP-кейс",Outcomes={
  {Id="NeonStatue",Name="Неоновая статуя: +10% дохода",Percent=20,Perk=true,Item="Statue",Cash=15000},
  {Id="LaserArch",Name="Лазерная арка: +12% дохода",Percent=20,Perk=true,Item="Arch",Cash=16000},
  {Id="GoldenPalm",Name="Золотая пальма: +15% дохода",Percent=10,Perk=true,Item="Light",Cash=18000},
  {Id="Boost30",Name="×2 деньги на 30 мин",Percent=35,Seconds=1800},
  {Id="EpicDJ",Name="Эпический фанат: Ночной диджей",Percent=15,Fan="night_dj",Cash=6000},
 }},
 CaseLegend={Name="Легендарный кейс магната",Outcomes={
  {Id="MythicStatue",Name="Мифическая статуя: +20% дохода",Percent=15,Perk=true,Item="Statue",Cash=50000},
  {Id="LegendBoss",Name="Легендарный фанат: Босс лейбла",Percent=15,Fan="golden_fan",Cash=12000},
  {Id="LegendCritic",Name="Легендарный фанат: Музыкальный критик",Percent=15,Fan="music_critic",Cash=12000},
  {Id="Show45",Name="×2 всё на 45 мин",Percent=55,Seconds=2700,All=true},
 }},
}
for _,case in cases do
 local total=0
 for _,row in case.Outcomes do total+=row.Percent end
 assert(total==100)
end
function C.Restore(p:any,raw:any)
 p.CasePerks={}
 local saved=if type(raw)=="table" and type(raw.CasePerks)=="table" then raw.CasePerks else {}
 for k,_ in perkBonus do if saved[k]==true then p.CasePerks[k]=true end end
end
local function duplicate(p:any,offer:any):boolean
 return (offer.Perk==true and p.CasePerks and p.CasePerks[offer.Id]==true) or (offer.Fan~=nil and p.UnlockedFans[offer.Fan]==true)
end
function C.State(_player:any,p:any):any
 local res={}
 for key,case in cases do
  local info:any={Name=case.Name,CashPrice=case.CashPrice,Outcomes={}}
  for _,row in case.Outcomes do
   local owned=duplicate(p,row)
   table.insert(info.Outcomes,{Id=row.Id,Name=row.Name,Percent=row.Percent,Owned=owned,
    DuplicateText=if row.Cash then ("Повтор = $"..tostring(row.Cash)) elseif row.Item then "Ещё один предмет; при заполнении склада — кредит декора" else "Время суммируется"})
  end
  res[key]=info
 end
 return res
end
function C.Check(_player:any,p:any,key:string,op:string):(boolean,string)
 local case=cases[key]
 if not case then return false,"Неизвестный кейс" end
 if op=="CaseCash" then
  local insufficient=if p.Settings and p.Settings.Language=="EN" then "Not enough cash" else "Недостаточно денег"
  if not case.CashPrice then return false,insufficient end
  local allowed,_,reason=EconomyMath.spendQuote(p,case.CashPrice,"CaseCash")
  if not allowed then
   return false,if reason=="ContractReserve" then EconomyMath.reserveText(p) else insufficient
  end
 end
 return true,""
end
function C.Grant(player:any,p:any,key:string,op:string,_purchaseId:string):(boolean,string,any?)
 local ok,msg=C.Check(player,p,key,op)
 if not ok then return false,msg,nil end
 local case=cases[key]
 if op=="CaseCash" then p.Cash-=case.CashPrice end
 local point=rng:NextInteger(1,100)
 local offer
 for _,row in case.Outcomes do
  point-=row.Percent
  if point<=0 then offer=row;break end
 end
 assert(offer)
 local owned=duplicate(p,offer)
 local detail=offer.Name
 if owned then
  R.cash(p,offer.Cash)
  detail="Повтор: компенсация $"..tostring(offer.Cash)
 elseif offer.Fan then
  p.UnlockedFans[offer.Fan]=true
 elseif offer.Perk then
  p.CasePerks=p.CasePerks or {}
  p.CasePerks[offer.Id]=true
  table.insert(p.Career.Items,{ItemId=offer.Item,Variant=offer.Id})
 elseif offer.Item then
  R.item(p,offer.Item)
 elseif offer.Seconds then
  R.extend(p,if offer.All then "All" else "Cash",offer.Seconds,os.time())
 end
 local result={Id=offer.Id,Name=offer.Name,Detail=detail,Percent=offer.Percent,Duplicate=owned==true}
 return true,"Получено: "..detail,result
end
return table.freeze(C)