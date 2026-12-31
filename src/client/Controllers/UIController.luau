--!strict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)

-- Фаза 3: Чистый Bento UI / iPadOS HUD (без старого мусора КЭШ/ХАЙП/ОПЫТ, без постоянной
-- синей кнопки КОНЦЕРТ и без дебаг-кнопок $0/1/2/3).
--   • Верхний центр: тёмная капсула (#182032, 92%) + эквалайзер + таймер LIVE + Mute/Settings
--   • Правый верх: единая белая карточка текущей цели (из QuestService) + до 3 iOS-тостов (4 сек)
--   • Левый низ (ПК): [F]/[C]/[M] + Баланс + Уровень/XP без обрезки текста
--   • Планшет и меню фестиваля в левой панели.
--   • На мобильных хоткеи скрыты.

local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Prism = require(script.Parent.PrismUI)
local HudLayout = require(Shared.Systems.HudLayout)
local CelebConfig = require(Shared:WaitForChild("Config"):WaitForChild("CelebConfig"))
local EconomyConfig = require(Shared:WaitForChild("Config"):WaitForChild("EconomyConfig"))
local LevelConfig = require(Shared:WaitForChild("Config"):WaitForChild("LevelConfig"))
local Localization = require(Shared:WaitForChild("Config"):WaitForChild("Localization"))
local EconomyMath = require(Shared:WaitForChild("Math"):WaitForChild("EconomyMath"))
local Remotes = require(Shared:WaitForChild("Net"):WaitForChild("Remotes"))

local AudioController = require(script.Parent.AudioController)
local ConcertController = require(script.Parent.ConcertController)
local OnboardingController = require(script.Parent.OnboardingController)
local TabletUI = require(script.Parent.TabletUI)
local BentoControls = require(script.Parent.Parent.UI.Components.BentoControls)

local UIController = {}

local PALETTE = {
	Outline = Color3.fromHex("#3B4A68"),
	Capsule = Color3.fromHex("#182032"),
	DarkCard = Color3.fromHex("#1E293B"),
	White = Color3.fromHex("#182032"),
	Soft = Color3.fromHex("#2A354E"),
	TextDark = Color3.fromHex("#E8EEF8"),
	TextMuted = Color3.fromHex("#AEBFD9"),
	TextLight = Color3.fromHex("#F8FAFC"),
	Green = Color3.fromHex("#10B981"),
	GreenSoft = Color3.fromHex("#173D3C"),
	GreenText = Color3.fromHex("#A9E4BE"),
	Blue = Color3.fromHex("#2563EB"),
	Gold = Color3.fromHex("#D19656"),
	AmberSoft = Color3.fromHex("#413744"),
	AmberText = Color3.fromHex("#F4D598"),
	Alert = Color3.fromHex("#EF4444"),
	Slate = Color3.fromHex("#475569"),
}

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function attachSpring(btn: GuiButton) Prism.spring(btn,true) end
























local function makeButton(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	color: Color3,
	onClick: () -> ()
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = size
	btn.BackgroundColor3 = color
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.TextWrapped = true
	btn.AutoButtonColor = false
	btn.Text = text
	corner(btn, 10)
	attachSpring(btn)
	btn.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		onClick()
	end)
	btn.Parent = parent
	return btn
end













local function spawnCashPopup(screenGui: ScreenGui, text: string, color: Color3)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromOffset(180, 34)
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.36)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = 22
	lbl.TextColor3 = color
	lbl.TextStrokeColor3 = Color3.fromHex("#E8EEF8")
	lbl.TextStrokeTransparency = 0.55
	lbl.Text = text
	lbl.ZIndex = 30
	lbl.Parent = screenGui

	local tw = TweenService:Create(
		lbl,
		TweenInfo.new(0.95, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.27), TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	tw:Play()
	tw.Completed:Once(function()
		lbl:Destroy()
	end)
end

function UIController.Init()
	local player = Players.LocalPlayer
 player:GetAttributeChangedSignal("FansBought"):Connect(function() AudioController.PlaySfx("BuyUpgrade") end)
	local playerGui = player:WaitForChild("PlayerGui")
	local remotesFolder = ReplicatedStorage:WaitForChild(Remotes.FolderName) :: Folder

	local stateSync = remotesFolder:WaitForChild(Remotes.S2C.StateSync) :: RemoteEvent
	local notifyEvent = remotesFolder:WaitForChild(Remotes.S2C.Notify) :: RemoteEvent

	local c2s = {
		BuyUpgrade = remotesFolder:WaitForChild(Remotes.C2S.BuyUpgrade) :: RemoteEvent,
		SignCeleb = remotesFolder:WaitForChild(Remotes.C2S.SignCeleb) :: RemoteEvent,
		SetCelebState = remotesFolder:WaitForChild(Remotes.C2S.SetCelebState) :: RemoteEvent,
		ClaimLevelReward = remotesFolder:WaitForChild(Remotes.C2S.ClaimLevelReward) :: RemoteEvent,
		MusicAction = remotesFolder:WaitForChild(Remotes.C2S.MusicAction) :: RemoteEvent,
		ClaimCodexReward = remotesFolder:WaitForChild(Remotes.C2S.ClaimCodexReward) :: RemoteEvent,
		ClaimOfflineCash = remotesFolder:WaitForChild(Remotes.C2S.ClaimOfflineCash) :: RemoteEvent,
		BuyPrBoost = remotesFolder:WaitForChild(Remotes.C2S.BuyPrBoost) :: RemoteEvent,
		SetCustomization = remotesFolder:WaitForChild(Remotes.C2S.SetCustomization) :: RemoteEvent,
		UpdateSettings = remotesFolder:WaitForChild(Remotes.C2S.UpdateSettings) :: RemoteEvent,
		StartConcert = remotesFolder:WaitForChild(Remotes.C2S.StartConcert) :: RemoteEvent,
	}

	local lang: Localization.Lang =
		Localization.DetectFromLocale(LocalizationService.RobloxLocaleId)
	local lastVersion = 0
	local currentState: any = nil
	local function firstShowDone(s: any): boolean
		return s ~= nil and ((s.OnboardingStep or 0) >= 4
			or (s.Career ~= nil and s.Career.FirstShowCompleted == true))
	end
	local settingsState =
		BentoControls.SettingsState(c2s.UpdateSettings, AudioController.ApplySettings)
	local goalCollapsed = false
	local introduced = false
 local Arrival=require(script.Parent.IntroCutsceneController)
	local tablet: TabletUI.TabletHandle
	local settingsPanel: Frame
	local isMobileMode = false

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CelebaTycoonHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- ===== Top-Center: Dark Capsule (#182032, 92% opacity) =====
	local nowPill = Instance.new("Frame")
	nowPill.Name = "NowPlayingPill"
	nowPill.Size = UDim2.fromOffset(296, 46)
	nowPill.AnchorPoint = Vector2.new(0.5, 0)
	nowPill.Position = UDim2.new(0.5, 0, 0, 8)
	nowPill.BackgroundColor3 = PALETTE.Capsule
	
	nowPill.Parent = screenGui
	nowPill.BackgroundTransparency = 0.08
	corner(nowPill, 23)
	stroke(nowPill, PALETTE.Outline, 1.5, 0.25)

	local eqWrap = Instance.new("Frame")
	eqWrap.Size = UDim2.fromOffset(22, 20)
	eqWrap.Position = UDim2.fromOffset(14, 13)
	eqWrap.BackgroundTransparency = 1
	eqWrap.Parent = nowPill

	local eqBars: { Frame } = {}
	for i = 1, 3 do
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromOffset(4, 8 + i * 3)
		bar.AnchorPoint = Vector2.new(0, 1)
		bar.Position = UDim2.new(0, (i - 1) * 7, 1, 0)
		bar.BackgroundColor3 = PALETTE.Green
		bar.BorderSizePixel = 0
		corner(bar, 2)
		bar.Parent = eqWrap
		table.insert(eqBars, bar)
	end

	local nowLabel = Instance.new("TextLabel")
	nowLabel.Size = UDim2.new(1, -128, 1, 0)
	nowLabel.Position = UDim2.fromOffset(42, 0)
	nowLabel.BackgroundTransparency = 1
	nowLabel.Font = Enum.Font.GothamBold
	nowLabel.Name="LiveHeadline"
 nowLabel.TextScaled=false
 nowLabel.TextWrapped=false
 nowLabel.TextSize=14
	nowLabel.TextColor3 = PALETTE.TextLight
	nowLabel.TextXAlignment = Enum.TextXAlignment.Left
	nowLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nowLabel.Text = Brand.CityNameRu
	nowLabel.Parent = nowPill

	local pillDiv = Instance.new("Frame")
	pillDiv.Size = UDim2.fromOffset(1, 22)
	pillDiv.AnchorPoint = Vector2.new(1, 0.5)
	pillDiv.Position = UDim2.new(1, -74, 0.5, 0)
	pillDiv.BackgroundColor3 = Color3.fromHex("#334155")
	pillDiv.BorderSizePixel = 0
	pillDiv.Parent = nowPill

	local muteBtn = makeButton(
		nowPill,
		"MuteBtn",
		"",
		UDim2.fromOffset(30, 30),
		Color3.fromHex("#222A3C"),
		settingsState.toggle
	)
	muteBtn.AnchorPoint = Vector2.new(1, 0.5)
	muteBtn.Position = UDim2.new(1, -39, 0.5, 0)
	corner(muteBtn, 8)

	local settingsBtn = makeButton(
		nowPill,
		"SettingsBtn",
		"",
		UDim2.fromOffset(30, 30),
		Color3.fromHex("#222A3C"),
		function()
			settingsPanel.Visible = not settingsPanel.Visible
		end
	)
	settingsBtn.AnchorPoint = Vector2.new(1, 0.5)
	settingsBtn.Position = UDim2.new(1, -6, 0.5, 0)
	corner(settingsBtn, 8)
 Prism.icon(settingsBtn,"Settings",UDim2.fromScale(.02,.02),UDim2.fromScale(.96,.96),nil)
 Prism.icon(muteBtn,"Sound",UDim2.fromScale(.02,.02),UDim2.fromScale(.96,.96),nil)

	local slash = Instance.new("Frame")
	slash.Size=UDim2.fromOffset(25,3)
	slash.Position=UDim2.fromOffset(3,14)
	slash.BackgroundColor3=Color3.fromHex("FF5266")
	slash.Rotation=-45
	slash.BorderSizePixel=0
	slash.Parent=muteBtn

	-- ===== Top-Right: Single Unified Goal Card + up to 3 iOS Toasts (4s fade) =====
	local rightStack = Instance.new("Frame")
	rightStack.Name = "RightGoalStack"
	rightStack.Size = UDim2.fromOffset(266, 260)
	rightStack.AnchorPoint = Vector2.new(1, 0)
	rightStack.Position = UDim2.new(1, -14, 0, 14)
	rightStack.BackgroundTransparency = 1
	rightStack.Parent = screenGui

	local rightStackLay = Instance.new("UIListLayout")
	rightStackLay.Padding = UDim.new(0, 8)
	rightStackLay.SortOrder = Enum.SortOrder.LayoutOrder
	rightStackLay.HorizontalAlignment = Enum.HorizontalAlignment.Right
	rightStackLay.Parent = rightStack

	local goalCard = Instance.new("Frame")
	goalCard.Name = "GoalBanner"
	goalCard.LayoutOrder = 1
	goalCard.Size = UDim2.new(1, 0, 0, 80)
	goalCard.BackgroundColor3 = PALETTE.White
	
	goalCard.ClipsDescendants = true
	goalCard.Parent = rightStack
	goalCard.BackgroundTransparency = 0.08
	corner(goalCard, 14)
	stroke(goalCard, PALETTE.Outline, 1.5, 0.25)

	local goalStripe = Instance.new("Frame")
	goalStripe.Size = UDim2.new(0, 4, 1, -18)
	goalStripe.Position = UDim2.fromOffset(8, 9)
	goalStripe.BackgroundColor3 = PALETTE.Gold
	goalStripe.BorderSizePixel = 0
	corner(goalStripe, 2)
	goalStripe.Parent = goalCard

	local goalSmall = Instance.new("TextLabel")
	goalSmall.Size = UDim2.new(1, -56, 0, 15)
	goalSmall.Position = UDim2.fromOffset(20, 9)
	goalSmall.BackgroundTransparency = 1
	goalSmall.Font = Enum.Font.GothamBold
	goalSmall.TextSize = 10
	goalSmall.TextColor3 = PALETTE.TextMuted
	goalSmall.TextXAlignment = Enum.TextXAlignment.Left
	goalSmall.TextScaled = true
	local eyebrowLimit = Instance.new("UITextSizeConstraint")
	eyebrowLimit.MaxTextSize, eyebrowLimit.MinTextSize, eyebrowLimit.Parent = 10, 7, goalSmall
	goalSmall.Text = "ТЕКУЩЕЕ ЗАДАНИЕ"
	goalSmall.Parent = goalCard

	local collapseBtn = makeButton(
		goalCard,
		"GoalToggle",
		"v",
		UDim2.fromOffset(24, 20),
		PALETTE.Soft,
		function()
			goalCollapsed = not goalCollapsed
			goalCard.Size = UDim2.new(1, 0, 0, if goalCollapsed then 32 else 80)
		end
	)
	collapseBtn.TextColor3 = PALETTE.TextDark
	collapseBtn.TextSize = 11
	collapseBtn.AnchorPoint = Vector2.new(1, 0)
	collapseBtn.Position = UDim2.new(1, -8, 0, 6)

	local goalTitle = Instance.new("TextLabel")
	goalTitle.Size = UDim2.new(1, -28, 0, 22)
	goalTitle.Position = UDim2.fromOffset(20, 25)
	goalTitle.BackgroundTransparency = 1
	goalTitle.Font = Enum.Font.GothamBlack
	goalTitle.TextSize = 14
	goalTitle.TextColor3 = PALETTE.TextDark
	goalTitle.TextXAlignment = Enum.TextXAlignment.Left
	goalTitle.TextWrapped, goalTitle.TextScaled = true, true
	local goalLimit = Instance.new("UITextSizeConstraint")
	goalLimit.MaxTextSize, goalLimit.MinTextSize, goalLimit.Parent = 14, 8, goalTitle
	goalTitle.Text = "Собери оборудование"
	goalTitle.Parent = goalCard

	local goalCondChip = Instance.new("TextLabel")
	goalCondChip.Size = UDim2.fromOffset(0, 20)
	goalCondChip.AutomaticSize = Enum.AutomaticSize.X
	goalCondChip.Position = UDim2.fromOffset(20, 51)
	goalCondChip.BackgroundColor3 = PALETTE.GreenSoft
	goalCondChip.Font = Enum.Font.GothamBold
	goalCondChip.TextSize = 11
	goalCondChip.TextColor3 = PALETTE.GreenText
	goalCondChip.Text = "  0 / 3  "
	corner(goalCondChip, 10)
	goalCondChip.Parent = goalCard

	local goalPriceChip = Instance.new("TextLabel")
	goalPriceChip.Size = UDim2.fromOffset(0, 20)
	goalPriceChip.AutomaticSize = Enum.AutomaticSize.X
	goalPriceChip.Position = UDim2.fromOffset(118, 51)
	goalPriceChip.BackgroundColor3 = PALETTE.AmberSoft
	goalPriceChip.Font = Enum.Font.GothamBold
	goalPriceChip.TextSize = 11
	goalPriceChip.TextColor3 = PALETTE.AmberText
	goalPriceChip.Text = "  $100  "
	goalPriceChip.Visible = false
	corner(goalPriceChip, 10)
	goalPriceChip.Parent = goalCard

	local toastContainer = Instance.new("Frame")
	toastContainer.Name = "ToastStack"
	toastContainer.LayoutOrder = 2
	toastContainer.Size = UDim2.new(1, 0, 0, 160)
	toastContainer.BackgroundTransparency = 1
	toastContainer.Parent = rightStack

	local toastLay = Instance.new("UIListLayout")
	toastLay.Padding = UDim.new(0, 6)
	toastLay.SortOrder = Enum.SortOrder.LayoutOrder
	toastLay.Parent = toastContainer

	local toastCounter = 0
	local function showToast(text: string, color: Color3, onTap:(()->())?)
		toastCounter += 1
        if isMobileMode then
            player:SetAttribute("HUDNoticeUntil",os.clock()+4.3)
        end
		local existing: { Frame } = {}
		for _, ch in toastContainer:GetChildren() do
			if ch:IsA("Frame") then
				table.insert(existing, ch)
			end
		end
		if #existing >= 3 then
			table.sort(existing, function(a: Frame, b: Frame)
				return a.LayoutOrder < b.LayoutOrder
			end)
			existing[1]:Destroy()
		end

		local card = Instance.new("Frame")
		card.LayoutOrder = toastCounter
		card.Size = UDim2.new(1, 0, 0, 44)
		card.BackgroundColor3 = PALETTE.White
		
		card.Parent = toastContainer
		card.BackgroundTransparency = 0.08
	corner(card, 14)
		stroke(card, PALETTE.Outline, 1.5, 0.25)

		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.fromOffset(22, 22)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 10, 0.5, 0)
		badge.BackgroundColor3 = color
		badge.Font = Enum.Font.GothamBlack
		badge.TextSize = 11
		badge.TextColor3 = Color3.new(1, 1, 1)
		badge.Text = if color == PALETTE.Green then "✓" else "●"
		corner(badge, 11)
		badge.Parent = card

		local txt = Instance.new("TextLabel")
		txt.Size = UDim2.new(1, -46, 1, -6)
		txt.Position = UDim2.fromOffset(38, 3)
		txt.BackgroundTransparency = 1
		txt.Font = Enum.Font.GothamBold
		txt.TextSize = 12
		txt.TextColor3 = PALETTE.TextDark
		txt.TextXAlignment = Enum.TextXAlignment.Left
		txt.TextWrapped = true
		txt.Text = text
		txt.Parent = card
        if onTap then
            local link=Instance.new("TextButton")
            link.BackgroundTransparency=1
            link.Size=UDim2.fromScale(1,1)
            link.Text=""
            link.ZIndex=txt.ZIndex+1
            link.Parent=card
            link.Activated:Connect(function()
                card:Destroy()
                onTap()
            end)
        end

        task.delay(4.0, function()
			if card.Parent then
				if GuiService.ReducedMotionEnabled then
					card:Destroy()
					return
				end
				local tw = TweenService:Create(
					card,
					TweenInfo.new(0.24, Enum.EasingStyle.Quad),
					{ BackgroundTransparency = 1 }
				)
				TweenService:Create(
					badge,
					TweenInfo.new(0.2),
					{ BackgroundTransparency = 1, TextTransparency = 1 }
				):Play()
				TweenService:Create(txt, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
				tw:Play()
				tw.Completed:Once(function()
					card:Destroy()
				end)
			end
		end)
	end

	-- ===== Left HUD: [F]/[C]/[M] Hints (PC) + Cash + Wide Level/XP Card (NO truncation!) =====
	local leftHud = Instance.new("Frame")
	leftHud.Name = "StatsBar"
	leftHud.Size = UDim2.fromOffset(278, 224)
	leftHud.AnchorPoint = Vector2.new(0, 1)
	leftHud.Position = UDim2.new(0, 14, 1, -14)
	leftHud.BackgroundTransparency = 1
	leftHud.Parent = screenGui

	local leftLay = Instance.new("UIListLayout")
	leftLay.Padding = UDim.new(0, 8)
	leftLay.SortOrder = Enum.SortOrder.LayoutOrder
	leftLay.VerticalAlignment = Enum.VerticalAlignment.Bottom
	leftLay.Parent = leftHud

	-- Полупрозрачный блок хоткеев (ТОЛЬКО F, C, M — без TAB!)
	local keysBox = Instance.new("Frame")
	keysBox.Name = "KeybindHints"
 keysBox.LayoutOrder = 0
	keysBox.Size = UDim2.fromOffset(224, 86)
	keysBox.BackgroundColor3 = PALETTE.Capsule
	
	keysBox.Parent = leftHud
	keysBox.BackgroundTransparency = 0.08
	corner(keysBox, 14)
	stroke(keysBox, PALETTE.Outline, 1.5, 0.25)

	local keysHdr = Instance.new("TextLabel")
	keysHdr.Size = UDim2.new(1, -16, 0, 14)
	keysHdr.Position = UDim2.fromOffset(10, 6)
	keysHdr.BackgroundTransparency = 1
	keysHdr.Font = Enum.Font.GothamBold
	keysHdr.TextSize = 9
	keysHdr.TextColor3 = Color3.fromHex("#94A3B8")
	keysHdr.TextXAlignment = Enum.TextXAlignment.Left
	keysHdr.Text = "УПРАВЛЕНИЕ"
	keysHdr.Parent = keysBox

	local hintLabels: { TextLabel } = {}
	for i, h in
		{
			{ Key = "F", Ru = "Открыть планшет" },
			{ Key = "C", Ru = "Запустить концерт" },
			{ Key = "M", Ru = "Выключить звук" },
		}
	do
		local cap = Instance.new("TextLabel")
		cap.Size = UDim2.fromOffset(22, 18)
		cap.Position = UDim2.fromOffset(10, 22 + (i - 1) * 20)
		cap.BackgroundColor3 = PALETTE.White
		cap.Font = Enum.Font.GothamBlack
		cap.TextSize = 11
		cap.TextColor3 = PALETTE.TextDark
		cap.Text = h.Key
		corner(cap, 5)
		cap.Parent = keysBox

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -44, 0, 18)
		desc.Position = UDim2.fromOffset(38, 22 + (i - 1) * 20)
		desc.BackgroundTransparency = 1
		desc.Font = Enum.Font.GothamMedium
		desc.TextSize = 11
		desc.TextColor3 = PALETTE.TextLight
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.Text = h.Ru
		desc.Parent = keysBox
		table.insert(hintLabels, desc)
	end

	-- White Cash Card
	local cashCard = Instance.new("Frame")
	cashCard.Name = "CashCard"
	cashCard.LayoutOrder = 2
	cashCard.Size = UDim2.new(1, 0, 0, 56)
	cashCard.BackgroundColor3 = PALETTE.White
	
	cashCard.Parent = leftHud
	cashCard.BackgroundTransparency = 0.08
	corner(cashCard, 14)
	stroke(cashCard, PALETTE.Outline, 1.5, 0.25)

	local dollarIcon = Instance.new("TextLabel")
	dollarIcon.Size = UDim2.fromOffset(34, 34)
	dollarIcon.AnchorPoint = Vector2.new(0, 0.5)
	dollarIcon.Position = UDim2.new(0, 11, 0.5, 0)
	dollarIcon.BackgroundColor3 = PALETTE.Green
	dollarIcon.Font = Enum.Font.GothamBlack
	dollarIcon.TextSize = 18
	dollarIcon.TextColor3 = Color3.new(1, 1, 1)
	dollarIcon.Text = "$"
	corner(dollarIcon, 17)
	dollarIcon.Parent = cashCard

	local cashLabel = Instance.new("TextLabel")
	cashLabel.Size = UDim2.new(1, -148, 1, 0)
	cashLabel.Position = UDim2.fromOffset(54, 0)
	cashLabel.BackgroundTransparency = 1
	cashLabel.TextColor3 = PALETTE.TextDark
	cashLabel.TextXAlignment = Enum.TextXAlignment.Left
	cashLabel.Font = Enum.Font.GothamBlack
	cashLabel.TextSize = 20
	cashLabel.Text = "$0"
	cashLabel.Size = UDim2.new(1, -148, 0, 26)
	cashLabel.Position = UDim2.fromOffset(54, 4)
	cashLabel.Parent = cashCard
 cashLabel.TextScaled=true
 Instance.new("UITextSizeConstraint",cashLabel).MaxTextSize=20
	local fans = cashLabel:Clone(); local existingLimit=fans:FindFirstChildOfClass("UITextSizeConstraint"); if existingLimit then existingLimit:Destroy() end
 local pulseScale=Instance.new("UIScale");pulseScale.Name="CashJuice";pulseScale.Parent=cashCard
 local cashTween:Tween?=nil
 local flashTween:Tween?=nil
 local cashToken=0
 local function pulseCash()
  cashToken+=1
  local token=cashToken
  if cashTween then cashTween:Cancel() end
  if flashTween then flashTween:Cancel() end
  cashCard.BackgroundColor3=Color3.fromHex("078955")
  flashTween=TweenService:Create(cashCard,TweenInfo.new(.84,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundColor3=PALETTE.White})
  flashTween:Play()
  if GuiService.ReducedMotionEnabled then return end
  pulseScale.Scale=1
  cashTween=TweenService:Create(pulseScale,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1.07})
  cashTween:Play()
  task.delay(.14,function()
   if token~=cashToken then return end
   cashTween=TweenService:Create(pulseScale,TweenInfo.new(.28,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1})
   cashTween:Play()
  end)
 end
	fans.Name = "Audience"
	fans.TextSize = 12
	fans.TextScaled = true
	local fanLimit = Instance.new("UITextSizeConstraint")
	fanLimit.MaxTextSize = 12
	fanLimit.Parent = fans
	fans.Size = UDim2.new(1, -145, 0, 18)
	fans.Position = UDim2.fromOffset(54, 29)
	fans.Text = ""
	fans.Parent = cashCard

	local ratePill = Instance.new("TextLabel")
	ratePill.Size = UDim2.fromOffset(82, 26)
	ratePill.AnchorPoint = Vector2.new(1, 0.5)
	ratePill.Position = UDim2.new(1, -11, 0.5, 0)
	ratePill.BackgroundColor3 = PALETTE.GreenSoft
	ratePill.Font = Enum.Font.GothamBold
	ratePill.TextSize = 11
 ratePill.TextScaled=true
 Instance.new("UITextSizeConstraint",ratePill).MaxTextSize=11
	ratePill.TextColor3 = PALETTE.GreenText
	ratePill.Text = "+$0/s"
	corner(ratePill, 8)
	ratePill.Parent = cashCard

	-- Wide Level + XP Card (UITextSizeConstraint -> NO "..." clipping!)
	local lvlCard = Instance.new("Frame")
	lvlCard.Name = "LevelCard"
	lvlCard.LayoutOrder = 3
	lvlCard.Size = UDim2.new(1, 0, 0, 58)
	lvlCard.BackgroundColor3 = PALETTE.White
	
	lvlCard.Parent = leftHud
	lvlCard.BackgroundTransparency = 0.08
	corner(lvlCard, 14)
	stroke(lvlCard, PALETTE.Outline, 1.5, 0.25)

	local lvlBadge = Instance.new("TextLabel")
	lvlBadge.Size = UDim2.fromOffset(42, 22)
	lvlBadge.Position = UDim2.fromOffset(11, 9)
	lvlBadge.BackgroundColor3 = PALETTE.AmberSoft
	lvlBadge.Font = Enum.Font.GothamBlack
	lvlBadge.TextSize = 11
	lvlBadge.TextColor3 = PALETTE.AmberText
	lvlBadge.Text = "Lv.1"
	corner(lvlBadge, 7)
	lvlBadge.Parent = lvlCard

	local levelLabel = Instance.new("TextLabel")
	levelLabel.Size = UDim2.new(1, -155, 0, 22)
	levelLabel.Position = UDim2.fromOffset(59, 9)
	levelLabel.BackgroundTransparency = 1
	levelLabel.TextColor3 = PALETTE.TextDark
	levelLabel.TextXAlignment = Enum.TextXAlignment.Left
	levelLabel.TextScaled = true
	levelLabel.TextTruncate = Enum.TextTruncate.None
 levelLabel.TextWrapped=true
	levelLabel.Font = Enum.Font.GothamBold
	levelLabel.Text = "Уличный промоутер"
	local ltConstraint = Instance.new("UITextSizeConstraint")
	ltConstraint.MinTextSize = 9
	ltConstraint.MaxTextSize = 12
	ltConstraint.Parent = levelLabel
	levelLabel.Parent = lvlCard

	local xpRight = Instance.new("TextLabel")
	xpRight.Size = UDim2.fromOffset(78, 22)
	xpRight.AnchorPoint = Vector2.new(1, 0)
	xpRight.Position = UDim2.new(1, -11, 0, 9)
	xpRight.BackgroundTransparency = 1
	xpRight.Font = Enum.Font.GothamBold
	xpRight.TextScaled = true
	xpRight.TextColor3 = PALETTE.AmberText
	xpRight.TextXAlignment = Enum.TextXAlignment.Right
	xpRight.Text = "0 / 120 XP"
	local xpConstraint = Instance.new("UITextSizeConstraint")
	xpConstraint.MinTextSize = 9
	xpConstraint.MaxTextSize = 11
	xpConstraint.Parent = xpRight
	xpRight.Parent = lvlCard

	local xpBg = Instance.new("Frame")
	xpBg.Size = UDim2.new(1, -22, 0, 8)
	xpBg.Position = UDim2.fromOffset(11, 39)
	xpBg.BackgroundColor3 = PALETTE.Soft
	corner(xpBg, 4)
	xpBg.Parent = lvlCard

	local xpFill = Instance.new("Frame")
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.BackgroundColor3 = PALETTE.Gold
	corner(xpFill, 4)
	xpFill.Parent = xpBg

	local function hasTablet(state: any): boolean
		return state ~= nil
			and (
				state.TrashCleared.Trash_2 == true
				or state.OnboardingStep >= 2
				or next(state.OwnedCelebs) ~= nil
			)
	end
























































































































































































	local lastToggle = -1
	local backstage: any
	local function toggleKit()
  if playerGui:GetAttribute("FestivalModal") or ConcertController.IsActive() or not currentState then return end
  if not tablet.IsOpen() and not hasTablet(currentState) then
   showToast(if lang=="RU" then "Сначала найди планшет во дворе" else "Find the tablet first", PALETTE.Blue)
   return
  end
		if backstage then
			backstage.exit()
		end
		if os.clock() - lastToggle < 0.16 then
			return
		end
		lastToggle = os.clock()
		playerGui:SetAttribute("MoreOpen", false)
		AudioController.PlaySfx("UiClick")
		tablet.Toggle()
 end








	-- ===== Responsive PC vs Mobile Layout =====
	local hudScales = {}
	for _, panel in { leftHud, nowPill, rightStack } do
		local scale = Instance.new("UIScale")
		scale.Parent = panel
		table.insert(hudScales, scale)
	end
	local function applyResponsiveLayout()
		local layout = HudLayout.resolve(
			screenGui.AbsoluteSize.X,
			screenGui.AbsoluteSize.Y,
			UserInputService.TouchEnabled
		)
		isMobileMode = layout.Mobile
		for _, sc in hudScales do
			sc.Scale = layout.Scale
		end
		ConcertController.SetMobileLayout(isMobileMode)
  local w,h = screenGui.AbsoluteSize.X,screenGui.AbsoluteSize.Y
  local compact=h<475
  local early=not firstShowDone(currentState)
  keysBox.Visible=not early and not isMobileMode and h>=730
  leftHud.Size=UDim2.fromOffset(if isMobileMode then 238 else 278,if early then 56 elseif keysBox.Visible then 256 else 162)
  for _,part in {lvlBadge,levelLabel,xpRight,xpFill} do
   local group:Instance=part
   while group.Parent and group.Parent~=leftHud and group.Parent~=screenGui do
    group=group.Parent :: Instance
   end
   if group.Parent==leftHud and group:IsA("GuiObject") and group~=cashCard then
    group.Visible=not early
   end
  end
  fans.Visible=not early
  ratePill.Visible=not early
  cashLabel.Size=UDim2.new(1,if early then -64 else -148,0,26)
  if compact then
   hudScales[1].Scale=math.clamp((h-148)/165,.52,.86)
   leftHud.AnchorPoint=Vector2.zero
   leftHud.Position=UDim2.fromOffset(if w<445 then 68 else 72,if w<445 then 95 else 60)
  else
   leftHud.AnchorPoint=Vector2.new(0,1)
   leftHud.Position=UDim2.new(0,14,1,if UserInputService.TouchEnabled then -112 else -14)
  end
  rightStack.Position=UDim2.new(1,-12,0,if w<445 then 92 elseif w<880 then 55 else 62)
  rightStack.Size=if isMobileMode then UDim2.fromOffset(232,220) else UDim2.fromOffset(266,260)
















	end

	-- ===== Landscape iPadOS Tablet (design untouched!) =====
	tablet = TabletUI.Create(screenGui, {
  RecordNow = function(id: string)
   c2s.SetCelebState:FireServer(id,"Studio")
  end,
		SignCeleb = function(celebId: string)
			c2s.SignCeleb:FireServer(celebId)
		end,
		SetCelebState = function(celebId: string, state: string)
			if state == "Ads" then
				backstage.campaign(celebId)
			elseif state=="Studio" then
				backstage.studio(celebId,function(op:string, index:number)
					if op=="Drop" then c2s.MusicAction:FireServer("Drop",celebId,index)
					else c2s.SetCelebState:FireServer(celebId,"Studio") end
				end)
			else
				c2s.SetCelebState:FireServer(celebId, state)
			end
		end,
		BuyUpgrade = function(upgradeId: string)
			c2s.BuyUpgrade:FireServer(upgradeId)
		end,
		BuyPrBoost = function()
			c2s.BuyPrBoost:FireServer()
		end,
		ClaimLevelReward = function(level: number)
			c2s.ClaimLevelReward:FireServer(level)
		end,
		MusicAction = function(op, id, i, step)
			c2s.MusicAction:FireServer(op, id, i, step)
		end,
		ClaimCodexReward = function(fanId: string)
			c2s.ClaimCodexReward:FireServer(fanId)
		end,
		SetCustomization = function(presetId: string, themeId: string)
			c2s.SetCustomization:FireServer(presetId, themeId)
		end,
		StartConcert = function()
			backstage.program()
		end,
		ToggleLanguage = settingsState.language,
		MountSettings = function(parent)
			settingsState.mount(parent, false)
		end,
		GetEndsAt=ConcertController.GetEndsAt,
  IsConcertActive = function()
			return ConcertController.IsActive()
		end,
		Close = function()
			tablet.SetOpen(false)
		end,
	})

	-- ===== Quick Settings Panel =====
	settingsPanel = Instance.new("Frame")
	settingsPanel.Name = "SettingsPanel"
	settingsPanel.Size = UDim2.fromOffset(280, 278)
	settingsPanel.AnchorPoint = Vector2.new(0.5, 0)
	settingsPanel.Position = UDim2.new(0.5, 0, 0, 62)
	settingsPanel.BackgroundColor3 = Color3.fromHex("182032")
	settingsPanel.Visible = false
	settingsPanel.ZIndex = 15
	settingsPanel.Parent = screenGui
	settingsPanel.BackgroundTransparency = 0.08
	corner(settingsPanel, 14)
	stroke(settingsPanel, PALETTE.Outline, 1.5, 0.25)

	settingsState.mount(settingsPanel, true)
 local closeSettings=settingsPanel:FindFirstChild("CloseSettings")
 if closeSettings and closeSettings:IsA("TextButton") then closeSettings.Size=UDim2.fromOffset(88,40);closeSettings.Position=UDim2.fromOffset(189,234) end
 local replayIntro=makeButton(settingsPanel,"ReplayIntro","▶  Посмотреть интро",UDim2.fromOffset(174,35),PALETTE.Blue,function()
 settingsPanel.Visible=false;Arrival.Replay()
 end)
 replayIntro.ZIndex=21;replayIntro.Position=UDim2.fromOffset(8,236)
	settingsState.bind(muteBtn, function(settings)
		slash.Visible = settings.Muted or settings.MusicVolume == 0
	end)

	-- ===== Offline Cash Modal =====
	local offlineModal = Instance.new("Frame")
	offlineModal.Name = "OfflineModal"
	offlineModal.Size = UDim2.fromOffset(300, 242)
	offlineModal.AnchorPoint = Vector2.new(0.5, 0.5)
	offlineModal.Position = UDim2.fromScale(0.5, 0.45)
	offlineModal.BackgroundColor3 = PALETTE.White
	offlineModal.Visible = false
	offlineModal.ZIndex = 20
	offlineModal.Parent = screenGui
	corner(offlineModal, 18)
	stroke(offlineModal, PALETTE.Outline, 1)

	local offlineTitle = Instance.new("TextLabel")
	offlineTitle.Size = UDim2.new(1, -24, 0, 151)
	offlineTitle.Position = UDim2.fromOffset(12, 14)
	offlineTitle.BackgroundTransparency = 1
	offlineTitle.TextColor3 = PALETTE.Green
	offlineTitle.Font = Enum.Font.GothamBlack
	offlineTitle.TextSize = 18
 offlineTitle.TextScaled=true
	offlineTitle.TextWrapped = true
	offlineTitle.Parent = offlineModal

	local offlineClaimBtn = makeButton(
		offlineModal,
		"OfflineClaim",
		"Claim",
		UDim2.new(1, -24, 0, 48),
		PALETTE.Green,
		function()
			c2s.ClaimOfflineCash:FireServer()
            offlineModal.Visible=false
            tablet.OpenTab("Music")
		end
	)
	offlineClaimBtn.Position = UDim2.fromOffset(12, 176)
 if script.Parent:FindFirstChild("FestivalPanels") then
  offlineClaimBtn.Size=UDim2.fromOffset(132,48)
  local twice=makeButton(offlineModal,"OfflineDouble","Забрать ×2 →",UDim2.fromOffset(132,48),PALETTE.Blue,function()
   tablet.SetOpen(false)
   local channel=playerGui:FindFirstChild("FestivalAction")
   if channel and channel:IsA("BindableEvent") then channel:Fire("OfflineDouble") end
  end)
  twice.Position=UDim2.fromOffset(156,176)
 local sale=require(ReplicatedStorage.Shared.Config.MonetizationConfig)
 twice.Visible=game:GetService("RunService"):IsStudio() or (sale.EnableRealPurchases and sale.Products.OfflineDouble.Id>0)
 end
	backstage = require(script.Parent.Backstage)(
		screenGui,
		remotesFolder:WaitForChild("Career") :: RemoteEvent,
		function(mode: string)
			c2s.StartConcert:FireServer(mode)
		end,
		function()
			return currentState
		end,
		tablet,
		ConcertController.IsActive,
		function(message: string)
			showToast(message, PALETTE.Blue)
  end, toggleKit, hasTablet
	)
	player:GetAttributeChangedSignal("XPLevelUpPulse"):Connect(function()
  local celebration=Instance.new("ScreenGui")
  celebration.Name="LevelCelebration";celebration.DisplayOrder=209;celebration.ResetOnSpawn=false
  local h=Instance.new("TextLabel")
  h.AnchorPoint=Vector2.new(.5,.5);h.Position=UDim2.fromScale(.5,.23)
  h.Size=UDim2.fromOffset(244,49);h.BackgroundColor3=Color3.fromHex("151D36")
  h.Font=Enum.Font.GothamBlack;h.TextSize=25;h.TextColor3=Color3.fromHex("FFDF72")
  h.Text="★  LEVEL UP!  ★";corner(h,15);h.Parent=celebration
  celebration.Parent=playerGui
  if not GuiService.ReducedMotionEnabled then
   for i=1,36 do
    local a=i*math.pi/9
    local r=if i%2==1 then 100 else 67
    local p=Instance.new("Frame");p.AnchorPoint=Vector2.new(.5,.5)
    p.Position=UDim2.new(.5,if i<=18 then -108 else 108,.23,0)
    p.Size=UDim2.fromOffset(10,4);p.BorderSizePixel=0;p.Rotation=math.deg(a)
    p.BackgroundColor3=Color3.fromHex(({"FFCB50","6AFACF","FF93CB"})[i%3+1]);p.Parent=celebration
    TweenService:Create(p,TweenInfo.new(.86,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Position=p.Position+UDim2.fromOffset(math.cos(a)*r,math.sin(a)*r),BackgroundTransparency=1}):Play()
   end
  end
  AudioController.PlaySfx("LevelUp")
  task.delay(1.55,function() celebration:Destroy() end)
 end)
 Arrival.Init(remotesFolder:WaitForChild("Career"),function()return currentState end,function()
 if ConcertController.IsActive() or player:GetAttribute("ObbyRunning") then return false end
 if tablet.IsOpen() then tablet.SetOpen(false) end
 settingsPanel.Visible=false;backstage.exit()
 return true
 end,function()
 if currentState then
 OnboardingController.UpdateWorldHighlight(currentState)
 if not introduced and currentState.OnboardingStep==0 then introduced=true;showToast(if lang=="RU" then "Собери оборудование для первого шоу." else "Find the gear for your first show.",PALETTE.Gold) end
 end
 end)
 local nextTillNotice=0
 local renderWallet:(any,any)->()
 do
  local detail=Instance.new("TextLabel")
  detail.Name="WalletBreakdown"
  detail.BackgroundColor3=PALETTE.Capsule
  detail.BackgroundTransparency=.05
  detail.BorderSizePixel=0
  detail.Position=UDim2.new(0,5,1,-26)
  detail.Size=UDim2.new(1,-10,0,23)
  detail.Font=Enum.Font.GothamBold
  detail.TextScaled=true
  detail.TextWrapped=false
  detail.TextColor3=PALETTE.GreenText
  detail.ZIndex=math.max(8,cashLabel.ZIndex+1)
  detail.Visible=false
  detail.Parent=cashCard
  corner(detail,7)
  Instance.new("UITextSizeConstraint",detail).MaxTextSize=13
  local serial=0
  local sampledAt=os.clock()
  local previousContract=""
  local contractAt=-math.huge
  renderWallet=function(before:any,after:any)
   local now=os.clock()
   local elapsed=math.max(0,now-sampledAt)
   sampledAt=now
   if not before then return end
   local delta=after.Cash-before.Cash
   local ru=lang=="RU"
   local signed=before.OwnedCelebs.twelve_twelve==nil and after.OwnedCelebs.twelve_twelve~=nil
   local parts:{string}={}
   local remaining=delta
   local function add(reason:string,amount:number)
    if amount==0 then return end
    table.insert(parts,reason..(if amount<0 then " −$" else " +$")..tostring(math.abs(amount)))
    remaining-=amount
   end
   if signed then
    add(if ru then "Контракт" else "Contract",-100)
   end
   local earnedLevels:{number}={}
   local unclaimedTotal=0
   local claimedBefore=before.ClaimedLevels or {}
   local claimedAfter=after.ClaimedLevels or {}
   local highest=math.min(after.ManagerLevel,LevelConfig.MaxLevel)
   for level=2,highest do
    local key=tostring(level)
    local reward=LevelConfig.List[level].CashReward
    if claimedAfter[key] and not claimedBefore[key] then
     add((if ru then "Ур. " else "Lv. ")..level,reward)
    elseif level>before.ManagerLevel and not claimedAfter[key] then
     table.insert(earnedLevels,level)
     unclaimedTotal+=reward
    end
   end
   if unclaimedTotal>0 and remaining==unclaimedTotal then
    for _,level in earnedLevels do
     add((if ru then "Ур. " else "Lv. ")..level,LevelConfig.List[level].CashReward)
    end
   end
   if delta==0 and (#parts<2 or remaining~=0) then return end
   local crates=0
   for id,cleared in (after.TrashCleared or {}) do
    if cleared and not (before.TrashCleared or {})[id] then crates+=1 end
   end
   if crates>0 and remaining>=50*crates then
    add(if ru then "Реквизит" else "Props",50*crates)
   end
   local collected=math.floor(before.RegisterCash)-math.floor(after.RegisterCash)
   if collected>0 and remaining>=collected then
    add(if ru then "Касса" else "Register",collected)
   end
   local offline=(before.PendingOfflineCash or 0)-(after.PendingOfflineCash or 0)
   if offline>0 and remaining>=offline then
    add(if ru then "Офлайн" else "Offline",offline)
   end
   local daily=after.DailyRewards and before.DailyRewards
    and after.DailyRewards.LastClaimDay~=before.DailyRewards.LastClaimDay
   local purchased=#(after.Career.Items or {})>#(before.Career.Items or {})
   local upgraded=false
   for branch,value in (after.Upgrades or {}) do
    if value>((before.Upgrades or {})[branch] or 0) then upgraded=true;break end
   end
   local otherContract=false
   for id in after.OwnedCelebs do
    if id~="twelve_twelve" and before.OwnedCelebs[id]==nil then otherContract=true;break end
   end
   local rate=math.max(before.PassivePerSec or 0,after.PassivePerSec or 0)
   if #parts==0 and delta>0 and not daily and not purchased and not upgraded
    and not otherContract and rate>0 and delta<=math.ceil(rate*(elapsed+1)) then return end
   if remaining~=0 then
    local reason=if ru then "Доход" else "Income"
    if remaining<0 then
     if otherContract then reason=if ru then "Контракт" else "Contract"
     elseif purchased then reason=if ru then "Декор" else "Decor"
     elseif upgraded then reason=if ru then "Улучшение" else "Upgrade"
     else reason=if ru then "Расход" else "Spent" end
    elseif daily then
     reason=if ru then "Награда дня" else "Daily reward"
    elseif #parts>0 then
     reason=if ru then "Прочее" else "Other"
    end
    add(reason,remaining)
   end
   if #parts==0 then return end
   if signed and #parts==1 then
    previousContract=parts[1]
    contractAt=now
   elseif not signed and now-contractAt<=1.5 and previousContract~=""
    and (after.ManagerLevel>before.ManagerLevel or string.find(parts[1],if ru then "Ур. " else "Lv. ",1,true)==1) then
    table.insert(parts,1,previousContract)
    previousContract=""
   else
    previousContract=""
   end
   serial+=1
   local token=serial
   detail.Text=table.concat(parts," · ")
   detail.TextColor3=if delta<0 then PALETTE.AmberText else PALETTE.GreenText
   detail.TextTransparency=0
   detail.Visible=true
   task.delay(3.5,function()
    if token==serial and detail.Parent then detail.Visible=false end
   end)
  end
 end
 local ModalStack=require(script.Parent.FestivalPanels).ModalStack
 local function syncHUD()
  local live=ConcertController.IsActive()
  local hidden=ModalStack.top()~=nil or tablet.IsOpen() or tablet.Root.Visible
   or screenGui:GetAttribute("FocusMenu")==true or playerGui:GetAttribute("FestivalModal")==true
  local compactShow=live and (screenGui.AbsoluteSize.Y<495 or screenGui.AbsoluteSize.X<820)
  leftHud.Visible=not hidden and not compactShow
  goalCard.Visible=not hidden and not live
  nowPill.Visible=not hidden
  if hidden and playerGui:GetAttribute("MoreOpen")==true then playerGui:SetAttribute("MoreOpen",false) end
 end
 local function renderState(state: any)
  local prior=currentState
  player:SetAttribute("AutoBeat",state.Passes and state.Passes.AutoBeat==true and state.Automation and state.Automation.AutoBeat==true or false)
		currentState = state
		backstage.sync(state)
 Arrival.Sync(state)
		local settings = settingsState.hydrate(state.Settings)
		lang = if settings.Language == "EN" then "EN" else "RU"
        Localization.SetLanguage(lang,playerGui :: PlayerGui)
		local quest=state.Quest
		local goal=if quest and quest.Id~="all_done" then (if lang=="RU" then quest.TitleRu else quest.TitleEn) else ""
		screenGui:SetAttribute("CompactGoal",goal or "")
		playerGui:SetAttribute("FirstShowCompleted",firstShowDone(state))
		if not prior or firstShowDone(prior) ~= firstShowDone(state) then
			applyResponsiveLayout()
		end
		renderWallet(prior, state)

		if prior and hasTablet(state) then
         local function notice(ru:string,en:string,tab:TabletUI.TabId)
          showToast((if lang=="RU" then ru else en).."  ›",PALETTE.Green,function()
           if hasTablet(currentState) and not ConcertController.IsActive() and not player:GetAttribute("ObbyRunning") then
               tablet.OpenTab(tab)
           end
          end)
         end
         for id in prior.Career.Campaigns do
          if not state.Career.Campaigns[id] then
              notice("Кампания завершена","Campaign finished","Artists")
              break
          end
         end
         if not firstShowDone(prior) and firstShowDone(state) then
          notice("Больше мест — больше выручка шоу","More seats raise ticket revenue","Venue")
         end
         if state.RegisterCash>0 and os.clock()>=nextTillNotice and (prior.RegisterCash==0 or (prior.Cash+prior.RegisterCash<state.NextGoalCost and state.Cash+state.RegisterCash>=state.NextGoalCost)) then
          nextTillNotice=os.clock()+60
          notice("Касса · забери выручку у стойки","Register · collect at the booth","Venue")
         end
        end
		fans.Text = (if lang == "RU" then "Слушатели " else "Listeners ")
			.. EconomyMath.formatNumber(state.Music.Fans)
				.. (if lang=="RU" then " · мест " else " · seats ")..EconomyMath.formatNumber(state.Capacity)
		cashLabel.Text = "$" .. EconomyMath.formatNumber(state.Cash)
		ratePill.Text = string.format(
			"+$%s/%s",
			EconomyMath.formatNumber(state.PassivePerSec),
			if lang == "RU" then "с" else "s"
		)

		local lvlDef = LevelConfig.List[math.clamp(state.ManagerLevel, 1, LevelConfig.MaxLevel)]
		local nextXp = if state.ManagerLevel < LevelConfig.MaxLevel
			then LevelConfig.List[state.ManagerLevel + 1].XpRequired
			else math.max(1, state.XP)
		local pct = if state.ManagerLevel >= LevelConfig.MaxLevel
			then 1
			else math.clamp(
				(state.XP - lvlDef.XpRequired) / math.max(1, nextXp - lvlDef.XpRequired),
				0,
				1
			)
		lvlBadge.Text = "Lv." .. state.ManagerLevel
		levelLabel.Text = (if lang=="RU" then (lvlDef :: any).TitleRu else (lvlDef :: any).TitleEn) or Localization.Get(lang, lvlDef.TitleKey)
		xpRight.Text = EconomyMath.formatNumber(state.XP).." / "..EconomyMath.formatNumber(nextXp).." XP"
		TweenService:Create(
			xpFill,
			TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(pct, 1) }
		):Play()

		-- Единый источник правды цели (QuestService)
		local q = state.Quest
		goalSmall.Text = if lang == "RU" then "ТЕКУЩЕЕ ЗАДАНИЕ" else "CURRENT GOAL"
		if q then
			goalTitle.Text = if lang == "RU" then q.TitleRu else q.TitleEn
			local touch = UserInputService.TouchEnabled
			if q.ActionTab == "Venue" then
				goalSmall.Text = if lang == "RU" then q.SubRu else q.SubEn
			elseif q.Id == "first_concert" then
				goalSmall.Text = if touch
					then (if lang == "RU" then "ПЛАНШЕТ → ШОУ" else "TABLET → SHOW")
					else (if lang == "RU"
						then "[F] ПЛАНШЕТ → ШОУ · [C]"
						else "[F] TABLET → SHOW · [C]")
			elseif q.Id == "first_concert_fx" then
				goalSmall.Text = if touch
					then (if lang == "RU" then "ЛОВИ НОТЫ ВНИЗУ" else "TAP THE KEYS")
					else (if lang == "RU"
						then "ЛОВИ НОТЫ • 1–4"
						else "HIT NOTES • 1–4")
			elseif q.Id == "release" then
				goalSmall.Text = if lang == "RU"
					then "СПОТИКАЙФ → СТУДИЯ"
					else "SPOTIKAIF → STUDIO"
			elseif q.Id == "collect_show" then
				goalSmall.Text = if lang == "RU"
					then "ИДИ ПО ЛИНИИ"
					else "FOLLOW THE LINE"
			elseif q.Id == "sign_first" or q.Id == "assign_stage" then
				goalSmall.Text = if lang == "RU"
					then "ПЛАНШЕТ → АРТИСТЫ"
					else "TABLET → ARTISTS"
			elseif q.Id == "prep_venue" then
				if not introduced and not Arrival.Active() and q.Progress == 0 then
					introduced = true
					showToast(
						if lang == "RU"
							then "У нас один вечер и пустой двор. Собери звук для первого шоу."
							else "One night, one empty yard. Find the gear for your first gig.",
						PALETTE.Gold
					)
				end
				for index, id in EconomyConfig.TrashIds do
					if not state.TrashCleared[id] then
						local names = if lang == "RU"
							then {
								"Старый микрофон",
								"Планшет",
								"Сценический кабель",
							}
							else { "Vintage microphone", "Tablet", "Stage cable" }
						goalTitle.Text = if id == "Trash_2"
							then (if lang == "RU"
								then "Ящик с планшетом"
								else "Tablet case")
							else names[index]
						break
					end
				end
				goalSmall.Text = if state.TrashCleared.Trash_1
						and not state.TrashCleared.Trash_2
					then (if lang == "RU"
						then "ПОДОЙДИ ПО ЛИНИИ"
						else "FOLLOW THE LINE")
					elseif isMobileMode then (if lang == "RU"
						then "КОСНИСЬ «ЗАБРАТЬ»"
						else "TAP TO COLLECT")
					else (if lang == "RU"
						then "НАЖМИ E У ЯЩИКА"
						else "PRESS E AT A CASE")
			end
			goalCondChip.Text = if q.Id == "collect_show"
				then "  $" .. math.floor(state.RegisterCash) .. "  "
				elseif q.Id == "first_concert_fx" then "  +0.2× / +0.4× " .. (if lang
						== "RU"
					then "хайпа"
					else "hype") .. "  "
				else string.format("  %d / %d  ", q.Progress, q.Target)
			if q.Price then
				goalPriceChip.Visible = true
				goalPriceChip.Text = "  $" .. EconomyMath.formatNumber(q.Price) .. "  "
			else
				goalPriceChip.Visible = false
			end
		end

		keysHdr.Text = if lang == "RU" then "УПРАВЛЕНИЕ" else "CONTROLS"
		hintLabels[1].Text = if hasTablet(state)
			then (if lang == "RU" then "Открыть планшет" else "Open tablet")
			else (if lang == "RU"
				then "Сначала найди планшет"
				else "Find the tablet first")
		hintLabels[2].Text = if lang == "RU"
			then "Запустить концерт"
			else "Start concert"
		hintLabels[3].Text = if lang == "RU" then "Выключить звук" else "Toggle mute"





		offlineModal.Visible = (state.PendingOfflineCash or 0) >= EconomyConfig.OfflineMinNotifyCash
		if offlineModal.Visible then
			offlineTitle.Text = string.format(
				"%s\n+$%s",
				Localization.Get(lang, "NOTIFY_OFFLINE_CASH"),
				EconomyMath.formatNumber(state.PendingOfflineCash)
			)
			local info=state.OfflineInfo
            if info then
             local eta=if info.Seconds and info.Seconds<=info.MaxTime then string.format("≈%d:%02d",math.floor(info.Seconds/60),info.Seconds%60) else (if lang=="RU" then "не достигнет" else "out of reach")
             offlineTitle.Text..=string.format(if lang=="RU" then "\nНачислено $%s · лимит $%s · %s" else "\nEarned $%s · cap $%s · %s",EconomyMath.formatNumber(info.Amount),EconomyMath.formatNumber(info.Limit),eta)
            end
            if info then
            local lines={}
            for _, artist in CelebConfig.List do
                local delta=(info.ListenerDeltas or {})[artist.Id]
                if delta and delta>0 then table.insert(lines,Localization.Get(lang,artist.NameKey).." +"..EconomyMath.formatNumber(delta)) end
            end
            offlineTitle.Text..="\n"..(if lang=="RU" then "Слушатели: " else "Listeners: ")..(if #lines>0 then table.concat(lines,", ") else "+0")
            offlineTitle.Text..="\n"..(if lang=="RU" then "Готово к релизу: " else "Ready for release: ")..tostring(info.ReadyCount or 0)
          end
          offlineClaimBtn.Text = if lang=="RU" then "Забрать и в студию" else "Claim & open studio"
		end

		if not Arrival.Active() then OnboardingController.UpdateWorldHighlight(state) end
		tablet.UpdateState(state, lang)
		applyResponsiveLayout()
		syncHUD()
	end

	-- Хоткеи ПК: F (планшет), C (концерт), M (mute), 1–4 в мини-игре — TAB свободен для лидерборда!
	UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
  if (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) and not UserInputService:GetFocusedTextBox() then
   if ModalStack.back() then return end
  end
  if gpe or playerGui:GetAttribute("FestivalModal") then
			return
		end
		local top=ModalStack.top()
		if top and (top~=tablet.Root or input.KeyCode~=Enum.KeyCode.F) then return end
		if input.KeyCode==Enum.KeyCode.J and game:GetService("RunService"):IsStudio()
   and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
   and not UserInputService:GetFocusedTextBox() and not tablet.IsOpen() then
   local r=ReplicatedStorage:FindFirstChild("StudioLocalArena")
   if r and r:IsA("RemoteEvent") then r:FireServer() end
  elseif input.KeyCode == Enum.KeyCode.F then
			toggleKit()
		elseif input.KeyCode == Enum.KeyCode.C and player:GetAttribute("MobilityMode")~="Carpet" then
			AudioController.PlaySfx("UiClick")
			backstage.program()
		elseif input.KeyCode == Enum.KeyCode.M then
			settingsState.toggle()
		end
	end)

 Prism.watch(screenGui)
 Prism.observeOpen(settingsPanel)
 Prism.observeOpen(offlineModal)
 screenGui.Parent = playerGui
 ModalStack.track(tablet.Root,function() tablet.SetOpen(false) end,nil)
 ModalStack.track(settingsPanel,function() settingsPanel.Visible=false end,nil)
 ModalStack.track(offlineModal,function() offlineModal.Visible=false end,nil)
 local stackChanged=ModalStack.Changed:Connect(syncHUD)
 local festivalChanged=playerGui:GetAttributeChangedSignal("FestivalModal"):Connect(syncHUD)
 screenGui:GetAttributeChangedSignal("FocusMenu"):Connect(syncHUD)
 screenGui.Destroying:Connect(function()
  stackChanged:Disconnect()
  festivalChanged:Disconnect()
 end)
 Prism.observeOpen(leftHud)
 Prism.observeOpen(goalCard)
 Prism.observeOpen(nowPill)
 applyResponsiveLayout()
 syncHUD()

	-- Live HUD
	task.spawn(function()
		local wasPlaying = false
        local prompts=game:GetService("ProximityPromptService")
        local restorePrompts=false
		while screenGui.Parent do
			task.wait(0.075)
			local t = os.clock()
			local live = ConcertController.IsActive()
            syncHUD()



			if live and not wasPlaying and tablet.IsOpen() then
				tablet.SetOpen(false)
			end
			if live and not wasPlaying then
                restorePrompts=prompts.Enabled
                prompts.Enabled=false
            elseif wasPlaying and not live and restorePrompts then
                prompts.Enabled=true
            end
            wasPlaying = live







			local status=AudioController.GetHudStatus()
 local own=live and not (status.InsideAnyPlot and not status.InsideOwnPlot)
 local playing=own or status.IsLive
 local quiet=not live and not firstShowDone(currentState)
 for idx,bar in eqBars do
 bar.Visible=not quiet
 local wave=math.abs(math.sin(t*7+idx*1.35))
 local pulse=playing and not game.GuiService.ReducedMotionEnabled
 bar.Size=UDim2.fromOffset(4,if pulse then math.floor(5+wave*14) else 5+idx*2)
 bar.BackgroundColor3=if pulse then PALETTE.Green:Lerp(PALETTE.Gold,wave*.92) else PALETTE.Green
 end
 if quiet then
 nowLabel.Text=if lang=="RU" then "Настройки" else "Settings"
 elseif playing then
 local id=if status.IsLive then status.ArtistId else (currentState and currentState.ActiveStageCeleb or "")
 local def=CelebConfig.ById[id]
 local artist=if def then Localization.Get(lang,def.NameKey) else (if id~="" then id else Brand.CityNameEn)
 local deadline=if own then ConcertController.GetEndsAt() else status.EndTime
 local left=math.max(0,math.ceil(deadline-Workspace:GetServerTimeNow()))
   nowLabel.Text=string.format("LIVE • %d:%02d | %s",math.floor(left/60),left%60,artist)
 else
 nowLabel.Text=if status.InsideAnyPlot then (if lang=="RU" then "Сцена свободна" else "Stage empty") else Brand.CityNameEn
 end
 local width=math.min(if playing and not quiet then 354 else 296,math.max(1,screenGui.AbsoluteSize.X-16))
  nowPill.Size=UDim2.fromOffset(width,46)
  nowLabel.TextSize=if playing then math.clamp(math.floor((width-133)/math.max(1,utf8.len(nowLabel.Text) or 42)*1.46),8,14) else 14
 end
 end)

 stateSync.OnClientEvent:Connect(function(snapshot: any)
		if type(snapshot) ~= "table" or type(snapshot.Version) ~= "number" then
			return
		end
		if snapshot.Version <= lastVersion then
			return
		end
		lastVersion = snapshot.Version
		renderState(snapshot)
	end)

	local lastCashPopup = -math.huge
	notifyEvent.OnClientEvent:Connect(function(key: unknown, params: any)
		if type(key) ~= "string" then
			return
		end
		local accent = PALETTE.Blue
		if key=="NOTIFY_TRACK_READY" then
         showToast(if lang=="RU" then "Трек готов · выпусти для дохода  ›" else "Track ready · release to earn  ›",PALETTE.Green,function()
          if hasTablet(currentState) and not ConcertController.IsActive() then
              tablet.OpenTab("Music")
          end
         end)
         return
        end
        if key == "MissingStageComponents" then
			showToast(
				if lang == "RU"
					then "Сначала купи все предметы этапа"
					else "Buy all stage items first",
				PALETTE.Gold
			)
			return
		elseif key == "NOTIFY_CODEX_UNLOCKED" and type(params) == "table" then
			local fanName = if lang == "RU" then (params.nameRu or "") else (params.nameEn or "")
			local rarName = if lang == "RU"
				then (params.rarityRu or "")
				else (params.rarityEn or "")
			local col = if params.rarity == "Legendary"
				then PALETTE.Gold
				elseif params.rarity == "Epic" then Color3.fromHex("#A855F7")
				elseif params.rarity == "Rare" then PALETTE.Blue
				else PALETTE.Green
			AudioController.PlaySfx("LevelUp")
			local msg = if lang == "RU"
				then string.format(
					"Новый фанат в Кодексе: %s (%s)!",
					fanName,
					rarName
				)
				else string.format("New fan in Codex: %s (%s)!", fanName, rarName)
			showToast(msg, col)
			return
		elseif key == "NOTIFY_CASH_COLLECTED" then
   if type(params)=="table" and type(params.amount)=="number" and params.amount>0 then pulseCash(); require(script.Parent.JuiceController).Cash(params.amount,cashCard,"+$"..EconomyMath.formatNumber(params.amount)) end
			local now = os.clock()
			if now - lastCashPopup < 4 and not (type(params) == "table" and params.firstShow) then
				return
			end
			lastCashPopup = now
			accent = PALETTE.Green
			AudioController.PlaySfx("CashCollect")
			local amt = if type(params) == "table" and params.amount then params.amount else 0
			if amt > 0 then
				spawnCashPopup(screenGui, "+$" .. EconomyMath.formatNumber(amt), PALETTE.Green)
				if params.firstShow then
					local waitSec = params.waitSec or 0
					local nextShow = if lang == "RU"
						then (if waitSec > 0
							then "Второе шоу через " .. waitSec .. " с"
							else "Второе шоу доступно")
						else (if waitSec > 0
							then "Next show in " .. waitSec .. "s"
							else "Next show ready")
					showToast(
						nextShow
							.. (
								if lang == "RU"
									then " · попробуй 4 из 4 FX"
									else " · aim for the gold zone"
							),
						PALETTE.Green
					)
				else
					showToast("+$" .. EconomyMath.formatNumber(amt), PALETTE.Green)
				end
			end
			return
		elseif key == "NOTIFY_TRASH_CLEARED" then
			accent = PALETTE.Gold
			AudioController.PlaySfx("TrashClear")
			spawnCashPopup(screenGui, "+$" .. EconomyConfig.TrashRewardCash, PALETTE.Gold)
			if type(params) == "table" and type(params.item) == "string" then
				showToast(
					Localization.Get(lang, params.item)
						.. " • +"
						.. EconomyConfig.TrashRewardXp
						.. " XP",
					accent
				)
				return
			end
		elseif key == "NOTIFY_LEVEL_UP" then
			accent = PALETTE.Gold
			AudioController.PlaySfx("LevelUp")
		elseif
			key == "NOTIFY_UPGRADE_BOUGHT"
			or key == "NOTIFY_CELEB_SIGNED"
			or key == "NOTIFY_PR_BOOST"
		then
			accent = PALETTE.Green
			AudioController.PlaySfx("BuyUpgrade")
		end
		showToast(Localization.Get(lang, key), accent)
	end)

	ConcertController.Init(screenGui, remotesFolder, function()
		return lang
	end, function()
		return if currentState then currentState.Upgrades.Promo else 0
	end, function(text: string, col: Color3)
		showToast(text, col)
		if string.sub(text, 1, 2) == "+$" then
			spawnCashPopup(screenGui, string.match(text, "^%+%$[%d%.%a]+") or text, PALETTE.Green)
		end
	end)
	applyResponsiveLayout()
	AudioController.StartZoneLoop()

	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyResponsiveLayout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyResponsiveLayout)
end

return UIController
