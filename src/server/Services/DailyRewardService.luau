--!strict
local P=require(script.Parent.PotionService)
local D={}
function D.claim(p:any,now:number,goal:number,r:any,list:any):(boolean,string,number)
 local d=p.DailyRewards
 local today=math.floor(now/86400)
 if d.LastClaimDay>=today then return false,"Сегодня уже получено",0 end
 if today>d.LastClaimDay+1 then d.Streak=0;d.Cycles=0 end
 if d.Streak>=7 then d.Streak=0;d.Cycles+=1 end
 local day=d.Streak+1
 local factor=1+math.min(10,d.Cycles)*.1
 local function money(n:number) r.cash(p,n*factor) end
 local xp=0
 if day==1 then money(math.max(500,goal*.25))
 elseif day==2 then P.Add(p,"Cash2x")
 elseif day==3 then money(math.max(1500,goal*.45));xp=100
 elseif day==4 then if not r.card(p,list,"Rare",true) then money(3000) end
 elseif day==5 then P.Add(p,"Streams2x")
 elseif day==6 then r.item(p,if math.random(2)==1 then "Boombox" else "Light")
 elseif day==7 then
  money(math.max(10000,goal));P.Add(p,"MegaAll2x")
  local epic=math.random(2)==1
  if not r.card(p,list,if epic then "Epic" else "Legendary",true)
   and not r.card(p,list,if epic then "Legendary" else "Epic",true) then money(12000) end
 end
 d.Streak=day;d.LastClaimDay=today
 return true,"Получена награда за день "..day,xp
end
return table.freeze(D)