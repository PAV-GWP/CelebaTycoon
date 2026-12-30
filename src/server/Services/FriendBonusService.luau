--!strict
local Players=game:GetService("Players")
local F={}
function F.start(update:(Player,number,Player?)->())
 local pairsByPlayer:{[Player]:{[Player]:boolean}}={}
 local function refresh(p:Player,joined:Player?)
  local set=pairsByPlayer[p]
  if not set then return end
  local n=0
  for _,friend in set do if friend then n+=1 end end
  update(p,math.min(5,n)*10,joined)
 end
 local function add(p:Player)
  if pairsByPlayer[p] then return end
  local row:{[Player]:boolean}={}
  pairsByPlayer[p]=row
  refresh(p,nil)
  for other,rev in pairsByPlayer do
   if other==p then continue end
   task.spawn(function()
    for attempt=1,3 do
     local ok,yes=pcall(function() return p:IsFriendsWithAsync(other.UserId) end)
     if not ok then ok,yes=pcall(function() return p:IsFriendsWith(other.UserId) end) end
     if pairsByPlayer[p]~=row or pairsByPlayer[other]~=rev then return end
     if ok then
      row[other]=yes;rev[p]=yes
      if yes then refresh(p,nil);refresh(other,p) end
      return
     end
     task.wait(attempt*2)
    end
   end)
  end
 end
 Players.PlayerAdded:Connect(add)
 Players.PlayerRemoving:Connect(function(p)
  pairsByPlayer[p]=nil
  for other,row in pairsByPlayer do
   local was=row[p]
   row[p]=nil
   if was then refresh(other,nil) end
  end
 end)
 for _,p in Players:GetPlayers() do add(p) end
end
return table.freeze(F)