--!strict
local LocalPlayer=game:GetService("Players").LocalPlayer
local prompts=game:GetService("ProximityPromptService")
local panel=require(script.Parent.CasePanel)
local store=require(script.Parent.FestivalPanels)
local H={}
function H.Init()
 panel.Init()
 local pg=LocalPlayer:WaitForChild("PlayerGui")
 local action=pg:WaitForChild("FestivalAction",15)
 local glow=Instance.new("Highlight")
 glow.Name="HubInteraction";glow.FillTransparency=.89;glow.OutlineTransparency=.28
 glow.FillColor=Color3.fromRGB(57,214,255);glow.OutlineColor=Color3.fromRGB(255,215,119)
 glow.DepthMode=Enum.HighlightDepthMode.Occluded;glow.Enabled=false;glow.Parent=pg
 local focus=nil
 prompts.PromptShown:Connect(function(p)
  if p:GetAttribute("HubAction") then
    focus=p;glow.Adornee=p:FindFirstAncestorOfClass("Model") or p.Parent;glow.Enabled=true
  end
 end)
 prompts.PromptHidden:Connect(function(p)
  if focus==p then glow.Enabled=false;glow.Adornee=nil;focus=nil end
 end)
 prompts.PromptTriggered:Connect(function(p,pl)
  if pl and pl~=LocalPlayer or pg:GetAttribute("FestivalModal") then return end
  local id=p:GetAttribute("HubAction")
  if not id then return end
  if id=="Group" then store.Open("Group")
  elseif id=="Featured" then store.Open("Shop",nil,"MegaArena")
  elseif id=="Shop" or id=="Build" then if action then (action :: BindableEvent):Fire(id) end
  elseif id=="CaseBasic" or id=="CaseNeon" or id=="CaseLegend" then panel.Open(id) end
 end)
end
return H