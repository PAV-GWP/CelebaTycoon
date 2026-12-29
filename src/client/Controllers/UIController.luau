--!strict

-- Фаза 3: Чистый Bento UI / iPadOS HUD (без старого мусора КЭШ/ХАЙП/ОПЫТ, без постоянной
-- синей кнопки КОНЦЕРТ и без дебаг-кнопок $0/1/2/3).
--   • Верхний центр: тёмная капсула (#141824, 92%) + эквалайзер + таймер LIVE + Mute/Settings
--   • Правый верх: единая белая карточка текущей цели (из QuestService) + до 3 iOS-тостов (4 сек)
--   • Левый низ (ПК): [F]/[C]/[M] + Баланс + Уровень/XP без обрезки текста
--   • Планшет у правого края после находки.
--   • На мобильных хоткеи скрыты.

local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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

local UIController = {}

local PALETTE = {
	Outline = Color3.fromHex("#6E5E52"),
	Capsule = Color3.fromHex("#241F1F"),
	DarkCard = Color3.fromHex("#1E293B"),
	White = Color3.fromHex("#322B28"),
	Soft = Color3.fromHex("#493F39"),
	TextDark = Color3.fromHex("#FFF7E8"),
	TextMuted = Color3.fromHex("#D7C7B5"),
	TextLight = Color3.fromHex("#F8FAFC"),
	Green = Color3.fromHex("#10B981"),
	GreenSoft = Color3.fromHex("#2E4339"),
	GreenText = Color3.fromHex("#A9E4BE"),
	Blue = Color3.fromHex("#2563EB"),
	Gold = Color3.fromHex("#D19656"),
	AmberSoft = Color3.fromHex("#52402C"),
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

local function attachSpring(btn: GuiButton)
	local sc = Instance.new("UIScale")
	sc.Scale = 1
	sc.Parent = btn
	btn.MouseButton1Down:Connect(function()
		if GuiService.ReducedMotionEnabled then
			return
		end
		TweenService:Create(
			sc,
			TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = 0.95 }
		):Play()
	end)
	local function back()
		TweenService:Create(
			sc,
			TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end
	btn.MouseButton1Up:Connect(back)
	btn.MouseLeave:Connect(back)
end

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

local function countClaimableLevels(state: any): number
	local n = 0
	for _, lvlDef in LevelConfig.List do
		if
			state.ManagerLevel >= lvlDef.Level and not state.ClaimedLevels[tostring(lvlDef.Level)]
		then
			n += 1
		end
	end
	return n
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
	lbl.TextStrokeColor3 = Color3.fromHex("#FFF7E8")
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
	local muted = false
	local goalCollapsed = false
	local introduced = false
	local tablet: TabletUI.TabletHandle
	local settingsPanel: Frame
	local isMobileMode = false

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CelebaTycoonHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- ===== Top-Center: Dark Capsule (#141824, 92% opacity) =====
	local nowPill = Instance.new("Frame")
	nowPill.Name = "NowPlayingPill"
	nowPill.Size = UDim2.fromOffset(296, 46)
	nowPill.AnchorPoint = Vector2.new(0.5, 0)
	nowPill.Position = UDim2.new(0.5, 0, 0, 8)
	nowPill.BackgroundColor3 = PALETTE.Capsule
	nowPill.BackgroundTransparency = 0.08
	nowPill.Parent = screenGui
	corner(nowPill, 23)
	stroke(nowPill, Color3.fromHex("#2C354A"), 1, 0.25)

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
	nowLabel.TextSize = 13
	nowLabel.TextColor3 = PALETTE.TextLight
	nowLabel.TextXAlignment = Enum.TextXAlignment.Left
	nowLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nowLabel.Text = "Селеба Сити"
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
		"🔊",
		UDim2.fromOffset(30, 30),
		Color3.fromHex("#222A3C"),
		function()
			muted = not muted
			if currentState then
				AudioController.ApplySettings(
					currentState.Settings.MusicVolume,
					currentState.Settings.SfxVolume,
					muted
				)
			end
		end
	)
	muteBtn.AnchorPoint = Vector2.new(1, 0.5)
	muteBtn.Position = UDim2.new(1, -39, 0.5, 0)
	corner(muteBtn, 8)

	local settingsBtn = makeButton(
		nowPill,
		"SettingsBtn",
		"⚙",
		UDim2.fromOffset(30, 30),
		Color3.fromHex("#222A3C"),
		function()
			settingsPanel.Visible = not settingsPanel.Visible
		end
	)
	settingsBtn.AnchorPoint = Vector2.new(1, 0.5)
	settingsBtn.Position = UDim2.new(1, -6, 0.5, 0)
	corner(settingsBtn, 8)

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
	goalCard.BackgroundTransparency = 0.13
	goalCard.ClipsDescendants = true
	goalCard.Parent = rightStack
	corner(goalCard, 16)
	stroke(goalCard, PALETTE.Outline, 1)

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
	local function showToast(text: string, color: Color3)
		toastCounter += 1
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
		card.BackgroundTransparency = 0.13
		card.Parent = toastContainer
		corner(card, 14)
		stroke(card, PALETTE.Outline, 1)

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
	keysBox.LayoutOrder = 1
	keysBox.Size = UDim2.fromOffset(224, 86)
	keysBox.BackgroundColor3 = PALETTE.Capsule
	keysBox.BackgroundTransparency = 0.22
	keysBox.Parent = leftHud
	corner(keysBox, 14)
	stroke(keysBox, Color3.fromHex("#334155"), 1, 0.35)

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
	cashCard.BackgroundTransparency = 0.13
	cashCard.Parent = leftHud
	corner(cashCard, 18)
	stroke(cashCard, PALETTE.Outline, 1)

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
	local fans = cashLabel:Clone()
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
	lvlCard.BackgroundTransparency = 0.13
	lvlCard.Parent = leftHud
	corner(lvlCard, 18)
	stroke(lvlCard, PALETTE.Outline, 1)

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
	levelLabel.TextTruncate = Enum.TextTruncate.AtEnd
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
	local peekTablet = Instance.new("TextButton")
	peekTablet.Name = "BackstageTablet"
	peekTablet.AnchorPoint = Vector2.new(1, 0)
	peekTablet.Text = ""
	peekTablet.Visible = false
	peekTablet.AutoButtonColor = false
	peekTablet.BackgroundColor3 = Color3.fromHex("211F1D")
	peekTablet.Parent = screenGui
	corner(peekTablet, 17)
	stroke(peekTablet, Color3.fromHex("827669"), 2)
	local glass = Instance.new("Frame")
	glass.Size = UDim2.new(1, -14, 1, -18)
	glass.Position = UDim2.fromOffset(7, 10)
	glass.BackgroundColor3 = Color3.new(1, 1, 1)
	glass.Parent = peekTablet
	corner(glass, 11)
	local wash = Instance.new("UIGradient")
	wash.Color = ColorSequence.new(Color3.fromHex("332E2A"), Color3.fromHex("634736"))
	wash.Rotation = 32
	wash.Parent = glass
	local lens = Instance.new("Frame")
	lens.Size = UDim2.fromOffset(5, 5)
	lens.Position = UDim2.new(0.5, -2, 0, 3)
	lens.BackgroundColor3 = Color3.fromHex("56627A")
	lens.Parent = peekTablet
	corner(lens, 3)
	local function lockLabel(size: number): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromHex("FFF3DF")
		label.Font = Enum.Font.GothamMedium
		label.TextSize = size
		label.Text = ""
		label.Parent = glass
		return label
	end
	local power = Instance.new("TextButton")
	power.Text = ""
	power.BackgroundColor3 = Color3.fromHex("A99683")
	power.Size = UDim2.fromOffset(5, 22)
	power.Position = UDim2.new(1, -1, 0, 19)
	power.Parent = peekTablet
	corner(power, 2)
	local openHint = lockLabel(12)
	openHint.TextXAlignment = Enum.TextXAlignment.Left
	openHint.Size = UDim2.fromOffset(78, 16)
	openHint.Position = UDim2.fromOffset(9, 4)
	local clock = lockLabel(31)
	clock.Size = UDim2.new(1, 0, 0, 40)
	clock.Position = UDim2.fromOffset(0, 23)
	clock.Text = os.date("%H:%M") :: string
	local lockStatus = lockLabel(11)
	lockStatus.Size = UDim2.new(1, 0, 0, 18)
	lockStatus.Position = UDim2.fromOffset(0, 64)
	local cell = Instance.new("Frame")
	cell.BackgroundTransparency = 1
	cell.Size = UDim2.fromOffset(19, 9)
	cell.Position = UDim2.new(1, -30, 0, 8)
	cell.Parent = glass
	corner(cell, 2)
	stroke(cell, PALETTE.TextLight, 1)
	local charge = Instance.new("Frame")
	charge.BorderSizePixel = 0
	charge.Size = UDim2.fromOffset(13, 5)
	charge.Position = UDim2.fromOffset(2, 2)
	charge.BackgroundColor3 = PALETTE.TextLight
	charge.Parent = cell
	local pin = charge:Clone()
	pin.Size = UDim2.fromOffset(2, 4)
	pin.Position = UDim2.fromOffset(21, 2)
	pin.Parent = cell
	local coach = Instance.new("TextButton")
	coach.Font = Enum.Font.GothamMedium
	coach.TextSize = 13
	coach.TextColor3 = Color3.fromHex("FFE6BB")
	coach.AutoButtonColor = false
	coach.Parent = peekTablet
	coach.AnchorPoint = Vector2.new(1, 1)
	coach.Position = UDim2.new(1, 0, 0, -9)
	coach.BackgroundColor3 = Color3.fromHex("302A25")
	coach.BackgroundTransparency = 0.08
	coach.Visible = false
	coach.ZIndex = 6
	corner(coach, 10)
	local openedOnce = false
	local liftedOnce = false
	local lifting = false
	local function coachText(touch: boolean, ru: boolean): string
		if touch then
			return if ru then "Нажми, чтобы открыть" else "Tap to open"
		end
		return if ru then "F — открыть" else "F — Open"
	end
	local raised = false
	local motion: Tween? = nil
	local function positionTablet()
		local touch = UserInputService.TouchEnabled
		local layout = HudLayout.resolve(screenGui.AbsoluteSize.X, screenGui.AbsoluteSize.Y, touch)
		local gap, width = layout.TabletGap, layout.TabletWidth
		peekTablet.Size = UDim2.fromOffset(width, 142)
		openHint.Text = if touch then "" else "F · Open"
		clock.TextSize = if touch then 22 else 31
		clock.Position = UDim2.fromOffset(0, if touch then 9 else 23)
		local target = UDim2.new(
			1,
			-gap,
			1,
			if raised and not touch then -101 elseif lifting then -84 else -56
		)
		if motion and motion.PlaybackState == Enum.PlaybackState.Playing then
			return
		end
		peekTablet.Position = target
	end
	local function slide(up: boolean)
		local gap = -peekTablet.Position.X.Offset
		if motion then
			motion:Cancel()
		end
		local target = UDim2.new(1, -gap, 1, if up then -101 elseif lifting then -84 else -56)
		if GuiService.ReducedMotionEnabled then
			peekTablet.Position = target
			return
		end
		local tw = TweenService:Create(
			peekTablet,
			TweenInfo.new(
				if lifting then 0.38 else 0.19,
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out
			),
			{ Position = target }
		)
		motion = tw
		tw:Play()
	end
	local function hover(up: boolean)
		if UserInputService.TouchEnabled or raised == up then
			return
		end
		raised = up
		slide(up)
	end
	local function updateCoach(visible: boolean)
		coach.Visible = visible and not openedOnce
		if not coach.Visible then
			return
		end
		local touch = UserInputService.TouchEnabled
		coach.Text = coachText(touch, lang == "RU")
		coach.Size = UDim2.fromOffset(if touch then 169 else 116, 30)
		if not liftedOnce then
			liftedOnce = true
			lifting = true
			slide(raised)
			task.delay(1.65, function()
				lifting = false
				slide(raised)
			end)
		end
	end
	peekTablet.MouseEnter:Connect(function()
		hover(true)
	end)
	peekTablet.MouseLeave:Connect(function()
		hover(false)
	end)

	local peekBadge = Instance.new("TextLabel")
	peekBadge.Size = UDim2.fromOffset(22, 22)
	peekBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	peekBadge.Position = UDim2.fromOffset(6, 6)
	peekBadge.BackgroundColor3 = PALETTE.Alert
	peekBadge.Font = Enum.Font.GothamBlack
	peekBadge.TextSize = 11
	peekBadge.TextColor3 = Color3.new(1, 1, 1)
	peekBadge.Text = "1"
	peekBadge.Visible = false
	peekBadge.ZIndex = 5
	corner(peekBadge, 11)
	stroke(peekBadge, PALETTE.TextLight, 1.5)
	peekBadge.Parent = peekTablet

	local lastToggle = -1
	local function toggleKit()
		if os.clock() - lastToggle < 0.16 then
			return
		end
		lastToggle = os.clock()
		if
			not tablet.IsOpen() and (not hasTablet(currentState) or ConcertController.IsActive())
		then
			return
		end
		AudioController.PlaySfx("UiClick")
		tablet.Toggle()
		if tablet.IsOpen() then
			openedOnce = true
		end
		peekTablet.Visible = false
	end
	peekTablet.Activated:Connect(toggleKit)
	power.Activated:Connect(toggleKit)
	coach.Activated:Connect(toggleKit)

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
		positionTablet()

		if isMobileMode then
			keysBox.Visible = false
			leftHud.AnchorPoint = Vector2.new(0, 0)
			leftHud.Position = UDim2.fromOffset(12, layout.Top)
			leftHud.Size = UDim2.fromOffset(238, 122)
			rightStack.Position = UDim2.new(1, -12, 0, layout.Top)
			rightStack.Size = UDim2.fromOffset(232, 220)
		else
			keysBox.Visible = true
			leftHud.AnchorPoint = Vector2.new(0, 1)
			leftHud.Position = UDim2.new(0, 14, 1, -14)
			leftHud.Size = UDim2.fromOffset(278, 224)
			rightStack.Position = UDim2.new(1, -14, 0, 62)
			rightStack.Size = UDim2.fromOffset(266, 260)
		end
	end

	-- ===== Landscape iPadOS Tablet (design untouched!) =====
	tablet = TabletUI.Create(screenGui, {
		SignCeleb = function(celebId: string)
			c2s.SignCeleb:FireServer(celebId)
		end,
		SetCelebState = function(celebId: string, state: string)
			c2s.SetCelebState:FireServer(celebId, state)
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
		MusicAction = function(op, id, i)
			c2s.MusicAction:FireServer(op, id, i)
		end,
		ClaimCodexReward = function(fanId: string)
			c2s.ClaimCodexReward:FireServer(fanId)
		end,
		SetCustomization = function(presetId: string, themeId: string)
			c2s.SetCustomization:FireServer(presetId, themeId)
		end,
		StartConcert = function()
			c2s.StartConcert:FireServer("Cash")
		end,
		ToggleLanguage = function()
			if not currentState then
				return
			end
			local nextLang: "RU" | "EN" = if currentState.Settings.Language == "RU"
				then "EN"
				else "RU"
			c2s.UpdateSettings:FireServer(
				currentState.Settings.MusicVolume,
				currentState.Settings.SfxVolume,
				nextLang
			)
		end,
		StepMusicVolume = function()
			if not currentState then
				return
			end
			local nextVol = currentState.Settings.MusicVolume + 0.25
			if nextVol > 1.01 then
				nextVol = 0
			end
			c2s.UpdateSettings:FireServer(
				math.clamp(nextVol, 0, 1),
				currentState.Settings.SfxVolume,
				currentState.Settings.Language
			)
		end,
		StepSfxVolume = function()
			if not currentState then
				return
			end
			local nextVol = currentState.Settings.SfxVolume + 0.25
			if nextVol > 1.01 then
				nextVol = 0
			end
			c2s.UpdateSettings:FireServer(
				currentState.Settings.MusicVolume,
				math.clamp(nextVol, 0, 1),
				currentState.Settings.Language
			)
		end,
		ToggleMute = function()
			muted = not muted
			if currentState then
				AudioController.ApplySettings(
					currentState.Settings.MusicVolume,
					currentState.Settings.SfxVolume,
					muted
				)
			end
		end,
		IsMuted = function()
			return muted
		end,
		IsConcertActive = function()
			return ConcertController.IsActive()
		end,
		ShopNote = function()
			showToast(Localization.Get(lang, "SHOP_NOTE"), PALETTE.Blue)
		end,
	})

	-- ===== Quick Settings Panel =====
	settingsPanel = Instance.new("Frame")
	settingsPanel.Name = "SettingsPanel"
	settingsPanel.Size = UDim2.fromOffset(238, 206)
	settingsPanel.AnchorPoint = Vector2.new(0.5, 0)
	settingsPanel.Position = UDim2.new(0.5, 0, 0, 62)
	settingsPanel.BackgroundColor3 = PALETTE.White
	settingsPanel.Visible = false
	settingsPanel.ZIndex = 15
	settingsPanel.Parent = screenGui
	corner(settingsPanel, 16)
	stroke(settingsPanel, PALETTE.Outline, 1)

	local setLayout = Instance.new("UIListLayout")
	setLayout.Padding = UDim.new(0, 7)
	setLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	setLayout.Parent = settingsPanel
	local setPad = Instance.new("UIPadding")
	setPad.PaddingTop = UDim.new(0, 10)
	setPad.PaddingLeft = UDim.new(0, 10)
	setPad.PaddingRight = UDim.new(0, 10)
	setPad.Parent = settingsPanel

	local langToggleBtn = makeButton(
		settingsPanel,
		"LangBtn",
		"RU / EN",
		UDim2.new(1, 0, 0, 38),
		PALETTE.Blue,
		function()
			if not currentState then
				return
			end
			local nextLang: "RU" | "EN" = if currentState.Settings.Language == "RU"
				then "EN"
				else "RU"
			c2s.UpdateSettings:FireServer(
				currentState.Settings.MusicVolume,
				currentState.Settings.SfxVolume,
				nextLang
			)
		end
	)
	local musicStepBtn = makeButton(
		settingsPanel,
		"MusicVolBtn",
		"Music: 70%",
		UDim2.new(1, 0, 0, 38),
		PALETTE.Soft,
		function()
			if not currentState then
				return
			end
			local nextVol = currentState.Settings.MusicVolume + 0.25
			if nextVol > 1.01 then
				nextVol = 0
			end
			c2s.UpdateSettings:FireServer(
				math.clamp(nextVol, 0, 1),
				currentState.Settings.SfxVolume,
				currentState.Settings.Language
			)
		end
	)
	musicStepBtn.TextColor3 = PALETTE.TextDark
	local sfxStepBtn = makeButton(
		settingsPanel,
		"SfxVolBtn",
		"SFX: 80%",
		UDim2.new(1, 0, 0, 38),
		PALETTE.Soft,
		function()
			if not currentState then
				return
			end
			local nextVol = currentState.Settings.SfxVolume + 0.25
			if nextVol > 1.01 then
				nextVol = 0
			end
			c2s.UpdateSettings:FireServer(
				currentState.Settings.MusicVolume,
				math.clamp(nextVol, 0, 1),
				currentState.Settings.Language
			)
		end
	)
	sfxStepBtn.TextColor3 = PALETTE.TextDark
	local closeSetBtn = makeButton(
		settingsPanel,
		"CloseSettings",
		Localization.Get(lang, "BTN_CLOSE"),
		UDim2.new(1, 0, 0, 34),
		PALETTE.Slate,
		function()
			settingsPanel.Visible = false
		end
	)

	-- ===== Offline Cash Modal =====
	local offlineModal = Instance.new("Frame")
	offlineModal.Name = "OfflineModal"
	offlineModal.Size = UDim2.fromOffset(300, 144)
	offlineModal.AnchorPoint = Vector2.new(0.5, 0.5)
	offlineModal.Position = UDim2.fromScale(0.5, 0.45)
	offlineModal.BackgroundColor3 = PALETTE.White
	offlineModal.Visible = false
	offlineModal.ZIndex = 20
	offlineModal.Parent = screenGui
	corner(offlineModal, 18)
	stroke(offlineModal, PALETTE.Outline, 1)

	local offlineTitle = Instance.new("TextLabel")
	offlineTitle.Size = UDim2.new(1, -24, 0, 58)
	offlineTitle.Position = UDim2.fromOffset(12, 14)
	offlineTitle.BackgroundTransparency = 1
	offlineTitle.TextColor3 = PALETTE.Green
	offlineTitle.Font = Enum.Font.GothamBlack
	offlineTitle.TextSize = 21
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
		end
	)
	offlineClaimBtn.Position = UDim2.fromOffset(12, 82)

	local function renderState(state: any)
		currentState = state
		lang = state.Settings.Language or lang

		fans.Text = (if lang == "RU" then "Фаны " else "Fans ")
			.. EconomyMath.formatNumber(state.Music.Fans)
			.. "  ↑"
			.. EconomyMath.formatNumber(state.Music.Growth)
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
		levelLabel.Text = Localization.Get(lang, lvlDef.TitleKey)
		xpRight.Text = string.format("%d / %d XP", state.XP, nextXp)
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
					then (if lang == "RU"
						then "У ПУЛЬТА · УДЕРЖИВАЙ"
						else "HOLD AT THE DESK")
					else (if lang == "RU"
						then "ЗАЖМИ E · ИЛИ C ИЗДАЛЕКА"
						else "HOLD E · OR C ANYWHERE")
			elseif q.Id == "first_concert_fx" then
				goalSmall.Text = if touch
					then (if lang == "RU" then "КОСНИСЬ FX ВНИЗУ" else "TAP FX BELOW")
					else (if lang == "RU"
						then "ПРОБЕЛ ВО ВРЕМЯ FX"
						else "SPACE DURING FX")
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
				if not introduced and q.Progress == 0 then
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

		local claimCnt = countClaimableLevels(state)
		peekBadge.Visible = claimCnt > 0
		peekBadge.Text = tostring(claimCnt)

		langToggleBtn.Text = "Lang: " .. lang
		musicStepBtn.Text =
			string.format("Music: %d%%", math.floor(state.Settings.MusicVolume * 100 + 0.5))
		sfxStepBtn.Text =
			string.format("SFX: %d%%", math.floor(state.Settings.SfxVolume * 100 + 0.5))
		closeSetBtn.Text = Localization.Get(lang, "BTN_CLOSE")
		muteBtn.Text = if muted then "🔇" else "🔊"
		AudioController.ApplySettings(state.Settings.MusicVolume, state.Settings.SfxVolume, muted)

		offlineModal.Visible = (state.PendingOfflineCash or 0) >= EconomyConfig.OfflineMinNotifyCash
		if offlineModal.Visible then
			offlineTitle.Text = string.format(
				"%s\n+$%s",
				Localization.Get(lang, "NOTIFY_OFFLINE_CASH"),
				EconomyMath.formatNumber(state.PendingOfflineCash)
			)
			offlineClaimBtn.Text = Localization.Get(lang, "BTN_CLAIM")
		end

		OnboardingController.UpdateWorldHighlight(state)
		tablet.UpdateState(state, lang)
		applyResponsiveLayout()
	end

	-- Хоткеи ПК: F (планшет), C (концерт), M (mute), Space в мини-игре — TAB свободен для лидерборда!
	UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
		if gpe then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			toggleKit()
		elseif input.KeyCode == Enum.KeyCode.C then
			AudioController.PlaySfx("UiClick")
			c2s.StartConcert:FireServer("Cash")
		elseif input.KeyCode == Enum.KeyCode.M then
			muted = not muted
			if currentState then
				AudioController.ApplySettings(
					currentState.Settings.MusicVolume,
					currentState.Settings.SfxVolume,
					muted
				)
			end
			muteBtn.Text = if muted then "🔇" else "🔊"
		end
	end)

	screenGui.Parent = playerGui
	applyResponsiveLayout()

	-- Live HUD
	task.spawn(function()
		while screenGui.Parent do
			task.wait(0.2)
			local t = os.clock()
			local live = ConcertController.IsActive()
			if tablet.IsOpen() then
				openedOnce = true
			end
			if live and tablet.IsOpen() then
				tablet.SetOpen(false)
			end
			if live or tablet.IsOpen() then
				hover(false)
			end
			if peekTablet.Visible then
				clock.Text = os.date("%H:%M") :: string
				lockStatus.Text = if lang == "RU" then "Готов к работе" else "Ready"
			end
			for idx, bar in eqBars do
				local h = if live
					then 6 + math.abs(math.sin(t * 9 + idx * 1.4)) * 13
					else 5 + idx * 2
				bar.Size = UDim2.fromOffset(4, math.floor(h))
				bar.BackgroundColor3 = if live then PALETTE.Gold else PALETTE.Green
			end

			peekTablet.Visible = hasTablet(currentState) and not live and not tablet.IsOpen()
			updateCoach(peekTablet.Visible)

			-- Строгая синхронизация верхней капсулы с AudioZoneController!
			local status = AudioController.GetHudStatus()
			if status.IsLive and status.ArtistId ~= "" then
				local liveDef = CelebConfig.ById[status.ArtistId]
				local artistName = if liveDef
					then Localization.Get(lang, liveDef.NameKey)
					else status.ArtistId
				local left = math.max(0, math.ceil(status.EndTime - Workspace:GetServerTimeNow()))
				nowLabel.Text = string.format("LIVE • 0:%02d | %s", left, artistName)
			elseif status.InsideAnyPlot then
				nowLabel.Text = if lang == "RU"
					then "Сцена свободна"
					else "Stage empty"
			else
				nowLabel.Text = if lang == "RU" then "Селеба Сити" else "Celeba City"
			end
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
			or key == "NOTIFY_TRACK_READY"
			or key == "NOTIFY_PR_BOOST"
		then
			accent = if key == "NOTIFY_TRACK_READY" then PALETTE.Blue else PALETTE.Green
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
