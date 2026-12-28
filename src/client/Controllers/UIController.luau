--!strict

-- Фаза 3: Чистый Bento UI / iPadOS HUD (без старого мусора КЭШ/ХАЙП/ОПЫТ, без постоянной
-- синей кнопки КОНЦЕРТ и без дебаг-кнопок $0/1/2/3).
--   • Верхний центр: тёмная капсула (#141824, 92%) + эквалайзер + таймер LIVE + Mute/Settings
--   • Правый верх: единая белая карточка текущей цели (из QuestService) + до 3 iOS-тостов (4 сек)
--   • Левый низ (ПК): [F]/[C]/[M] + Баланс + Уровень/XP без обрезки текста
--   • Правый низ (ПК): ТОЛЬКО торчащий планшет Space Gray (ховер +10 px, клик/F -> Back Out)
--   • Мобильные: хоткеи скрыты, баланс/уровень слева сверху, планшет левее Jump (-120 px)

local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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
	Outline = Color3.fromHex("#E2E8F0"),
	Capsule = Color3.fromHex("#141824"),
	DarkCard = Color3.fromHex("#1E293B"),
	White = Color3.fromHex("#FFFFFF"),
	Soft = Color3.fromHex("#F3F6FA"),
	TextDark = Color3.fromHex("#0F172A"),
	TextMuted = Color3.fromHex("#64748B"),
	TextLight = Color3.fromHex("#F8FAFC"),
	Green = Color3.fromHex("#10B981"),
	GreenSoft = Color3.fromHex("#ECFDF5"),
	GreenText = Color3.fromHex("#047857"),
	Blue = Color3.fromHex("#2563EB"),
	Gold = Color3.fromHex("#F59E0B"),
	AmberSoft = Color3.fromHex("#FFFBEB"),
	AmberText = Color3.fromHex("#B45309"),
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
	lbl.TextStrokeColor3 = Color3.fromHex("#0F172A")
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
	goalTitle.TextTruncate = Enum.TextTruncate.AtEnd
	goalTitle.Text = "Подготовь площадку"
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
	cashLabel.Parent = cashCard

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
	levelLabel.Size = UDim2.new(1, -142, 0, 22)
	levelLabel.Position = UDim2.fromOffset(59, 9)
	levelLabel.BackgroundTransparency = 1
	levelLabel.TextColor3 = PALETTE.TextDark
	levelLabel.TextXAlignment = Enum.TextXAlignment.Left
	levelLabel.TextScaled = true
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

	-- ===== Bottom-Right: ONLY the Space Gray Peeking Tablet (hover +10 px!) =====
	local peekBasePos = UDim2.new(1, -14, 1, -2)
	local peekHoverOffset = -10

	local peekTablet = Instance.new("TextButton")
	peekTablet.Name = "PhoneBtn"
	peekTablet.Size = UDim2.fromOffset(214, 76)
	peekTablet.AnchorPoint = Vector2.new(1, 1)
	peekTablet.Position = peekBasePos
	peekTablet.BackgroundColor3 = Color3.fromHex("#374151") -- Space Gray bezel
	peekTablet.AutoButtonColor = false
	peekTablet.Text = ""
	peekTablet.ClipsDescendants = false
	peekTablet.Parent = screenGui
	corner(peekTablet, 16)
	stroke(peekTablet, Color3.fromHex("#1F2937"), 1, 0.25)
	attachSpring(peekTablet)

	local peekScreen = Instance.new("Frame")
	peekScreen.Size = UDim2.new(1, -10, 1, -10)
	peekScreen.Position = UDim2.fromOffset(5, 5)
	peekScreen.BackgroundColor3 = PALETTE.Soft
	corner(peekScreen, 12)
	peekScreen.Parent = peekTablet

	local peekTop = Instance.new("TextLabel")
	peekTop.Size = UDim2.new(1, -12, 0, 18)
	peekTop.Position = UDim2.fromOffset(6, 3)
	peekTop.BackgroundTransparency = 1
	peekTop.Font = Enum.Font.GothamBold
	peekTop.TextSize = 10
	peekTop.TextColor3 = PALETTE.TextMuted
	peekTop.Text = "19:45 • Планшет [F]"
	peekTop.Parent = peekScreen

	local miniRow = Instance.new("Frame")
	miniRow.Size = UDim2.new(1, -14, 0, 34)
	miniRow.Position = UDim2.fromOffset(7, 25)
	miniRow.BackgroundTransparency = 1
	miniRow.Parent = peekScreen

	local miniLay = Instance.new("UIListLayout")
	miniLay.FillDirection = Enum.FillDirection.Horizontal
	miniLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	miniLay.Padding = UDim.new(0, 6)
	miniLay.Parent = miniRow

	for _, colHex in { "#2563EB", "#F59E0B", "#10B981", "#E11D48" } do
		local sq = Instance.new("Frame")
		sq.Size = UDim2.fromOffset(39, 32)
		sq.BackgroundColor3 = Color3.fromHex(colHex)
		corner(sq, 9)
		sq.Parent = miniRow
	end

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
	stroke(peekBadge, PALETTE.White, 1.5)
	peekBadge.Parent = peekTablet

	peekTablet.MouseEnter:Connect(function()
		if isMobileMode or GuiService.ReducedMotionEnabled then
			return
		end
		TweenService
			:Create(
				peekTablet,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					Position = UDim2.new(
						peekBasePos.X.Scale,
						peekBasePos.X.Offset,
						peekBasePos.Y.Scale,
						peekBasePos.Y.Offset + peekHoverOffset
					),
				}
			)
			:Play()
	end)
	peekTablet.MouseLeave:Connect(function()
		if isMobileMode or GuiService.ReducedMotionEnabled then
			return
		end
		TweenService:Create(
			peekTablet,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = peekBasePos }
		):Play()
	end)
	peekTablet.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		tablet.Toggle()
	end)

	-- ===== Responsive PC vs Mobile Layout =====
	local function applyResponsiveLayout()
		local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		isMobileMode = touchOnly
			or (screenGui.AbsoluteSize.X > 0 and screenGui.AbsoluteSize.X < 880)
		ConcertController.SetMobileLayout(isMobileMode)

		if isMobileMode then
			keysBox.Visible = false
			leftHud.AnchorPoint = Vector2.new(0, 0)
			leftHud.Position = UDim2.fromOffset(12, 12)
			leftHud.Size = UDim2.fromOffset(238, 122)
			rightStack.Position = UDim2.new(1, -12, 0, 12)
			rightStack.Size = UDim2.fromOffset(232, 220)
			peekBasePos = UDim2.new(1, -120, 1, -6)
			peekTablet.Position = peekBasePos
			peekTablet.Size = UDim2.fromOffset(184, 64)
		else
			keysBox.Visible = true
			leftHud.AnchorPoint = Vector2.new(0, 1)
			leftHud.Position = UDim2.new(0, 14, 1, -14)
			leftHud.Size = UDim2.fromOffset(278, 224)
			rightStack.Position = UDim2.new(1, -14, 0, 62)
			rightStack.Size = UDim2.fromOffset(266, 260)
			peekBasePos = UDim2.new(1, -14, 1, -2)
			peekTablet.Position = peekBasePos
			peekTablet.Size = UDim2.fromOffset(214, 76)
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
			goalCondChip.Text = string.format("  %d / %d  ", q.Progress, q.Target)
			if q.Price then
				goalPriceChip.Visible = true
				goalPriceChip.Text = "  $" .. EconomyMath.formatNumber(q.Price) .. "  "
			else
				goalPriceChip.Visible = false
			end
		end

		keysHdr.Text = if lang == "RU" then "УПРАВЛЕНИЕ" else "CONTROLS"
		hintLabels[1].Text = if lang == "RU" then "Открыть планшет" else "Open tablet"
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

	-- Хоткеи ПК: F (планшет), C (концерт), M (mute), Space (FX) — TAB свободен для лидерборда!
	UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
		if gpe then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			AudioController.PlaySfx("UiClick")
			tablet.Toggle()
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
		elseif input.KeyCode == Enum.KeyCode.Space then
			ConcertController.TriggerCurrentCue()
		end
	end)

	screenGui.Parent = playerGui
	applyResponsiveLayout()

	-- Обновление капсулы (эквалайзер + таймер LIVE + часы на торчащем планшете)
	task.spawn(function()
		while screenGui.Parent do
			task.wait(0.2)
			local t = os.clock()
			local live = ConcertController.IsActive()
			for idx, bar in eqBars do
				local h = if live
					then 6 + math.abs(math.sin(t * 9 + idx * 1.4)) * 13
					else 5 + idx * 2
				bar.Size = UDim2.fromOffset(4, math.floor(h))
				bar.BackgroundColor3 = if live then PALETTE.Gold else PALETTE.Green
			end

			local clockStr = os.date("%H:%M")
			peekTop.Text = clockStr
				.. (
					if isMobileMode
						then (if lang == "RU" then " • Планшет" else " • Tablet")
						else (if lang == "RU"
							then " • Планшет [F]"
							else " • Tablet [F]")
				)

			-- Строгая синхронизация верхней капсулы с AudioZoneController!
			local status = AudioController.GetHudStatus()
			if status.IsLive and status.ArtistId ~= "" then
				local liveDef = CelebConfig.ById[status.ArtistId]
				local artistName = if liveDef
					then Localization.Get(lang, liveDef.NameKey)
					else status.ArtistId
				local left = math.max(0, status.EndTime - os.time())
				nowLabel.Text = string.format("LIVE • %s • 0:%02d", artistName, left)
			elseif status.InsideOwnPlot and not status.PlotHasArtist then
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

	notifyEvent.OnClientEvent:Connect(function(key: unknown, params: any)
		if type(key) ~= "string" then
			return
		end
		local accent = PALETTE.Blue
		if key == "NOTIFY_CODEX_UNLOCKED" and type(params) == "table" then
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
			accent = PALETTE.Green
			AudioController.PlaySfx("CashCollect")
			local amt = if type(params) == "table" and params.amount then params.amount else 0
			if amt > 0 then
				spawnCashPopup(screenGui, "+$" .. EconomyMath.formatNumber(amt), PALETTE.Green)
				showToast("+$" .. EconomyMath.formatNumber(amt), PALETTE.Green)
			end
			return
		elseif key == "NOTIFY_TRASH_CLEARED" then
			accent = PALETTE.Gold
			AudioController.PlaySfx("TrashClear")
			spawnCashPopup(screenGui, "+$" .. EconomyConfig.TrashRewardCash, PALETTE.Gold)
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
	AudioController.StartZoneLoop()

	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyResponsiveLayout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyResponsiveLayout)
end

return UIController
