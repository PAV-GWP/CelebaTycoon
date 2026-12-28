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
		highlight.Parent = nil
		return
	end

	local step = state.OnboardingStep or 0
	if step < 2 then
		for _, id in EconomyConfig.TrashIds do
			if state.TrashCleared[id] ~= true then
				local tp = plot:FindFirstChild(id)
				if tp then
					highlight.Adornee = tp
					highlight.Parent = plot
					return
				end
			end
		end
	elseif step == 3 or (state.ActiveStageCeleb ~= nil and step < 4) then
		local desk = plot:FindFirstChild("DJDesk")
		if desk then
			highlight.Adornee = desk
			highlight.Parent = plot
			return
		end
	elseif step >= 4 and (state.RegisterCash or 0) >= 25 then
		local pad = plot:FindFirstChild("CollectPad")
		if pad then
			highlight.Adornee = pad
			highlight.Parent = plot
			return
		end
	end

	highlight.Adornee = nil
	highlight.Parent = nil
end

return OnboardingController
