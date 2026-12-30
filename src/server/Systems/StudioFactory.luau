--!nonstrict
-- Extends the approved two-storey geometry; generated once into replicated templates.
local R=game:GetService("ReplicatedStorage")
local Factory={}
function Factory.Init()
 local a=R:FindFirstChild("CustomAssets")
 local folder=a and a:FindFirstChild("Upgrades") and a.Upgrades:FindFirstChild("Studio")
 if not folder or folder:FindFirstChild("Studio_4") then return end
 local source=folder:FindFirstChild("Studio_3")
 if not source or not source:IsA("Model") then return end
 local m=source:Clone();m.Name="Studio_4"
 local origin=m:GetPivot()
 local roof=m:FindFirstChild("Roof",true)
 local levelHeight=8.65
 local displacement=origin:VectorToWorldSpace(Vector3.new(0,levelHeight,0))
 local clones={}
 for _,p in m:GetDescendants() do
  if p:IsA("BasePart") and origin:PointToObjectSpace(p.Position).Y>=9.6 and not p.Name:find("StudioAnchor_") then
   -- Keep part geometry and surface appearances, but don't duplicate model welds.
   local c=p:Clone()
   for _,d in c:GetDescendants() do
    if d:IsA("Constraint") or d:IsA("JointInstance") or d:IsA("LuaSourceContainer") or d:IsA("Sound") then d:Destroy() end
   end
   c.CFrame=p.CFrame+displacement;c.Anchored=true;table.insert(clones,c)
  end
 end
 if roof then roof:Destroy() end
 for _,p in clones do p.Parent=m end
 local floor=m:FindFirstChild("Upper floor",true)
 -- Cloned second floor slab is the third-floor slab, and the copied roof is raised.
 if not floor then warn("[StudioFactory] Upper floor absent") end
 local seed=m:FindFirstChild("StudioAnchor_3")
 if seed and seed:IsA("BasePart") then local c=seed:Clone();c.Name="StudioAnchor_4";c.CFrame=seed.CFrame+displacement;c.Parent=m end
 m:SetAttribute("ToolboxReady",true);m:SetAttribute("StudioArtTier",4)
 m.Parent=folder
end
return Factory
