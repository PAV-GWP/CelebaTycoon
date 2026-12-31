--!strict
-- Client: regional prices never leave this player's client or authorize a grant.
local market=game:GetService("MarketplaceService")
local cfg=require(game.ReplicatedStorage.Shared.Config.MonetizationConfig)
local studio=game:GetService("RunService"):IsStudio()
local cache:any={}
local P={}
function P.mode(id:number?,state:any):string
 if cfg.EnableRealPurchases and (id or 0)>0 then return "Roblox" end
 if studio and state and state.StudioMock then return "Mock" end
 return "Off"
end
function P.fetch(id:number,pass:boolean,done:any)
 if not id or id<=0 or not cfg.EnableRealPurchases then done(nil);return end
 local k=(if pass then "P" else "D")..id
 local old=cache[k]
 if old and old.waiters then table.insert(old.waiters,done);return end
 if old and old.untilTime>os.clock() then done(old.price);return end
 local jobs={done};cache[k]={waiters=jobs}
 task.spawn(function()
  local ok,d=pcall(function() return market:GetProductInfoAsync(id,if pass then Enum.InfoType.GamePass else Enum.InfoType.Product) end)
  local n=if ok and d and d.IsForSale~=false then tonumber(d.PriceInRobux) else nil
  if n and n<=0 then n=nil end
  cache[k]={untilTime=os.clock()+(if n then 90 else 8),price=n}
  for _,fn in jobs do task.spawn(fn,n) end
 end)
end
function P.product(k:string,state:any,fn:any)
 local d=cfg.Products[k]
 local mode=P.mode(d.Id,state)
 if mode=="Mock" then fn(d.Price) elseif mode=="Off" then fn(nil) else P.fetch(d.Id,false,fn) end
end
return P