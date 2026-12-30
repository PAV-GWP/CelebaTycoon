--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local Localization = require(Shared.Config.Localization)

local OnboardingController = {}
local highlight = Instance.new("Highlight")
highlight.Name = "OnboardingHighlight"
highlight.FillColor = Color3.fromRGB(255, 224, 64)
highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
highlight.FillTransparency = 0.45
highlight.OutlineTransparency = 0
highlight.Parent = nil

local guide = Instance.new("Beam")
guide.Name = "GoalGuide"
guide.FaceCamera = true
guide.Width0 = 0.09
guide.Width1 = 0.24
guide.Color = ColorSequence.new(Color3.fromHex("FFB766"))
guide.Transparency = NumberSequence.new(0.22)
guide.LightEmission = 0.45
local function updateGuide()
	local target = highlight.Adornee
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if
		guide.Attachment0
		and guide.Attachment0.Parent == root
		and guide.Attachment1
		and guide.Attachment1.Parent == target
		and root
		and target
	then
		return
	end
	guide.Parent = nil
	if guide.Attachment0 then
		guide.Attachment0:Destroy()
	end
	if guide.Attachment1 then
		guide.Attachment1:Destroy()
	end
	if
		not target
		or not (table.find(EconomyConfig.TrashIds, target.Name) or target.Name=="CashTin" or target.Name=="BoothWindow")
		or not target:IsA("BasePart")
		or not root
	then
		return
	end
	local origin = Instance.new("Attachment")
	origin.Position = Vector3.new(0, -1.9, 0)
	origin.Parent = root
	local destination = Instance.new("Attachment")
	destination.Parent = target
	guide.Attachment0 = origin
	guide.Attachment1 = destination
	guide.Parent = Workspace
end

local function findOwnedPlot(): Model?
	local plots = Workspace:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	local myId = Players.LocalPlayer.UserId
	for _, plot in plots:GetChildren() do
		if plot:IsA("Model") and plot:GetAttribute("OwnerUserId") == myId then
			return plot
		end
	end
	return nil
end

function OnboardingController.GetGoalText(state: any, lang: Localization.Lang): string
	local step = state.OnboardingStep or 0
	if step == 0 then
		local cleared = 0
		for _, id in EconomyConfig.TrashIds do
			if state.TrashCleared[id] == true then
				cleared += 1
			end
		end
		return string.format(
			"%s (%d/%d)",
			Localization.Get(lang, "GOAL_TRASH"),
			cleared,
			#EconomyConfig.TrashIds
		)
	elseif step == 1 then
		return Localization.Get(lang, "GOAL_MIC")
	elseif step == 2 then
		return Localization.Get(lang, "GOAL_FIRST_CELEB")
	elseif step == 3 then
		return Localization.Get(lang, "GOAL_FIRST_CONCERT")
	end

	for _, celeb in CelebConfig.List do
		if not state.OwnedCelebs[celeb.Id] then
			return string.format(
				"%s %s ($%d, Lv%d)",
				Localization.Get(lang, "GOAL_NEXT_CELEB"),
				Localization.Get(lang, celeb.NameKey),
				celeb.ContractPrice,
				celeb.Requirements.ManagerLevel
			)
		end
	end
	return Localization.Get(lang, "GOAL_ALL_DONE")
end

function OnboardingController.UpdateWorldHighlight(state: any)
	local plot = findOwnedPlot()
	if not plot then
		highlight.Adornee = nil
		updateGuide()
		highlight.Parent = nil
		return
	end

	local step = state.OnboardingStep or 0
	if step < 2 and (not state.Quest or state.Quest.Id == "prep_venue") then
		for _, id in EconomyConfig.TrashIds do
			if state.TrashCleared[id] ~= true then
				local tp = plot:FindFirstChild(id,true)
				if tp then
					highlight.Adornee = tp
					highlight.Parent = plot
					updateGuide()
					return
				end
			end
		end
	elseif state.Quest and (state.Quest.Id == "collect_show" or (state.RegisterCash>=1 and not state.Quest.Ready and state.Quest.ActionTab=="Venue")) then
		local booth = plot:FindFirstChild("TicketBooth")
		local pad = plot:FindFirstChild("CashTin", true)
			or (booth and booth:FindFirstChild("BoothWindow",true))
		if pad then
			highlight.Adornee = pad
			highlight.Parent = plot
			updateGuide()
			return
		end
	end

	highlight.Adornee = nil
	updateGuide()
	highlight.Parent = nil
end

Players.LocalPlayer.CharacterAdded:Connect(function(char)
	char:WaitForChild("HumanoidRootPart",10)
	if char==Players.LocalPlayer.Character then updateGuide() end
end)
return OnboardingController
