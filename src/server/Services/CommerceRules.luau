--!strict
-- Server-only, deterministic economy domain; no remotes, prompts or yielding.
local R={}
local function num(n:any,limit:number?):number
 return if type(n)=="number" and n==n and n>0 and n<math.huge then math.min(math.floor(n),limit or 1e15) else 0
end
local function obj(v:any):any return if type(v)=="table" then v else {} end
function R.restore(p:any,source:any,now:number)
 local raw=obj(source)
 local d=obj(raw.DailyRewards)
 p.DailyRewards={Streak=num(d.Streak,7),Cycles=num(d.Cycles,100000),LastClaimDay=math.min(math.floor(now/86400),num(d.LastClaimDay))}
 p.GiftedPasses={}
 p.Passes={}
 for name,v in obj(raw.GiftedPasses) do
  if type(name)=="string" and v==true then p.GiftedPasses[name]=true;p.Passes[name]=true end
 end
 -- Preserve an occupied VIP seat during restoration. Ownership is checked before requests.
 if obj(raw.Passes).VIP==true then p.Passes.VIP=true end
 p.FriendBonusPercent=0
 p.Boosts={}
 for _,k in {"Cash","Streams","All"} do p.Boosts[k]=num(obj(raw.Boosts)[k],now+315360000) end
 p.GroupClaimed=raw.GroupClaimed==true
 p.StarterPurchased=raw.StarterPurchased==true
 p.AutoUpgrade=raw.AutoUpgrade==true
 p.Guest=raw.Guest==true
 p.FinishCredits=num(raw.FinishCredits)
 p.DeferredCommerce={}
 for k,v in obj(raw.DeferredCommerce) do
 if type(k)=="string" and type(v)=="table" then p.DeferredCommerce[k]={Target=num(v.Target),Amount=num(v.Amount),When=num(v.When)} end
 end
 p.PendingCommerce={}
 for k,v in obj(raw.PendingCommerce) do
  if type(k)=="string" and type(v)=="table" then
   p.PendingCommerce[k]={Target=num(v.Target),Amount=num(v.Amount),When=num(v.When),Artist=if type(v.Artist)=="string" then v.Artist else "",Finish=num(v.Finish)}
  end
 end
 local credits=p.Career.FreeDecor or {}
 p.Career.FreeDecor=credits
 for k,v in obj(obj(raw.Career).FreeDecor) do
  if type(k)=="string" then
   local amount=if v==true then 1 else num(v,math.huge)
   credits[k]=if credits==obj(raw.Career).FreeDecor then amount else (credits[k] or 0)+amount
  end
 end
end
function R.cash(p:any,amount:number):number
 local v=num(amount)
 p.Cash+=v;p.TotalEarned+=v
 return v
end
function R.extend(p:any,k:string,seconds:number,now:number)
 p.Boosts[k]=math.max(now,p.Boosts[k] or 0)+seconds
end
function R.item(p:any,id:string)
 local stored=0
 for _,v in p.Career.Items do
  if not v.Variant and v.LocalX==nil then stored+=1 end
 end
 if stored<12 then
  table.insert(p.Career.Items,{ItemId=id,Uid=game:GetService("HttpService"):GenerateGUID(false)})
 else
  p.Career.FreeDecor=p.Career.FreeDecor or {}
  local previous=p.Career.FreeDecor[id]
  p.Career.FreeDecor[id]=(if previous==true then 1 else num(previous,math.huge))+1
 end
end
function R.card(p:any,list:any,rarity:string,random:boolean):string?
 local eligible={}
 for _,def in list do
  if def.Rarity==rarity and not p.UnlockedFans[def.Id] then table.insert(eligible,def.Id) end
 end
 if #eligible==0 then return nil end
 local id=eligible[if random then math.random(#eligible) else 1]
 p.UnlockedFans[id]=true
 return id
end
function R.mult(p:any,now:number,offline:boolean):number
 local passes=p.Passes or {}
 local b=p.Boosts or {}
 local n=(if passes.DoubleCash then 2 else 1)*(if passes.MegaArena then 1.5 else 1)
 local extra=0
 for key,bonus in {NeonStatue=.10,LaserArch=.12,GoldenPalm=.15,MythicStatue=.20} do
  if p.CasePerks and p.CasePerks[key]==true then extra+=bonus end
 end
 n*=1+extra
 if offline then return n*(if passes.VIP then 1.25 else 1) end
 return n*(1+math.clamp(p.FriendBonusPercent or 0,0,50)/100)*(if math.max(b.Cash or 0,b.All or 0)>now then 2 else 1)
end
function R.showMult(p:any):number
 return (if p.Passes and p.Passes.Legend then 1.35 else 1)*(if p.Passes and p.Passes.VIP then 1.25 else 1)
end
function R.duration(p:any,n:number):number
 local base=if p.Passes and p.Passes.Turbo then math.max(1,math.ceil(n/2)) else n
 local b=p.Boosts or {}
 return base-math.min(math.floor(base/2),math.max(0,math.max(b.Streams or 0,b.All or 0)-os.time()))
end
function R.firstRecording(p:any):string?
 local now=os.time()
 local winner:string?=nil
 local finish=math.huge
 for id,d in p.OwnedCelebs do
  if d.State=="Studio" and d.StudioFinishTime and d.StudioFinishTime>now and d.StudioFinishTime<finish then winner=id;finish=d.StudioFinishTime end
 end
 return winner
end
function R.guest(p:any,list:any):string?
 for _,rarity in {"Legendary","Epic","Rare"} do
  local id=R.card(p,list,rarity,false)
  if id then return id end
 end
 return nil
end
return table.freeze(R)