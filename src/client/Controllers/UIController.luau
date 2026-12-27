--!strict

-- Responsive PC + Mobile HUD matching the user's CelebaTycoon dual-layout mockup
-- and roblox-ui / game-ui-ux best practices:
--   • CoreUISafeInsets + AbsoluteSize / PreferredInput breakpoint (no hardcoded device names)
--   • Top-center Dynamic Island "Now Playing" pill with quick Mute + Settings
--   • Top-right Goal card (collapsible, amber left stripe) + stacked notification toasts
--   • PC: bottom-left keybind hints [F]/[C]/[M] + white Cash & Level cards,
--         bottom-right glossy blue CONCERT button + peeking CelebaOS tablet
--   • Mobile: compact top-left Cash+Level card (clears bottom-left Thumbstick!),
--             mid-right CONCERT button (clears bottom-right Jump!),
--             bottom-right peeking tablet tab next to Jump
--   • Keyboard bindings: F (tablet), C (concert), M (mute), Space (FX cue)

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
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("UpgradeConfig"))
local EconomyMath = require(Shared:WaitForChild("Math"):WaitForChild("EconomyMath"))
local Remotes = require(Shared:WaitForChild("Net"):WaitForChild("Remotes"))

local AudioController = require(script.Parent.AudioController)
local ConcertController = require(script.Parent.ConcertController)
local OnboardingController = require(script.Parent.OnboardingController)
local TabletUI = require(script.Parent.TabletUI)

local UIController = {}

local PALETTE = {
	Outline = Color3.fromHex("#131926"),
	Dark = Color3.fromHex("#131A26"),
	DarkCard = Color3.fromHex("#1B2433"),
	White = Color3.fromHex("#FFFFFF"),
	Soft = Color3.fromHex("#EEF2F8"),
	TextDark = Color3.fromHex("#1A2233"),
	TextMuted = Color3.fromHex("#62708A"),
	TextLight = Color3.fromHex("#F5F8FF"),
	Green = Color3.fromHex("#16A34A"),
	GreenSoft = Color3.fromHex("#DCFCE7"),
	Blue = Color3.fromHex("#2568E8"),
	BlueLip = Color3.fromHex("#1643A3"),
	Gold = Color3.fromHex("#F5A623"),
	AmberSoft = Color3.fromHex("#FEF3C7"),
	Alert = Color3.fromHex("#EF3B3B"),
	Slate = Color3.fromHex("#3D4B63"),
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
			{ Scale = 0.94 }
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
	btn.TextSize = 14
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

local function countGoalConditions(state: any): (number, number, string, number?)
	if state.OnboardingStep < 4 then
		local done = 0
		if state.OnboardingStep == 0 then
			for _, tid in EconomyConfig.TrashIds do
				if state.TrashCleared[tid] == true then
					done += 1
				end
			end
			return done, #EconomyConfig.TrashIds, OnboardingController.GetGoalText(state, "RU"), nil
		end
		return state.OnboardingStep, 4, OnboardingController.GetGoalText(state, "RU"), nil
	end
	for _, celeb in CelebConfig.List do
		if not state.OwnedCelebs[celeb.Id] then
			local total = 1
			local met = if state.ManagerLevel >= celeb.Requirements.ManagerLevel then 1 else 0
			for _, uid in UpgradeConfig.Order do
				local req = (celeb.Requirements :: any)[uid]
				if req then
					total += 1
					if state.Upgrades[uid] >= req then
						met += 1
					end
				end
			end
			return met, total, celeb.NameKey, celeb.ContractPrice
		end
	end
	return 5, 5, "GOAL_ALL_DONE", nil
end

function UIController.Init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local remotesFolder = ReplicatedStorage:WaitForChild(Remotes.FolderName) :: Folder

	local stateSync = remotesFolder:WaitForChild(Remotes.S2C.StateSync) :: RemoteEvent
	local notifyEvent = remotesFolder:WaitForChild(Remotes.S2C.Notify) :: RemoteEvent

	local c2s = {
		ClearTrash = remotesFolder:WaitForChild(Remotes.C2S.ClearTrash) :: RemoteEvent,
		BuyUpgrade = remotesFolder:WaitForChild(Remotes.C2S.BuyUpgrade) :: RemoteEvent,
		CollectRegister = remotesFolder:WaitForChild(Remotes.C2S.CollectRegister) :: RemoteEvent,
		SignCeleb = remotesFolder:WaitForChild(Remotes.C2S.SignCeleb) :: RemoteEvent,
		SetCelebState = remotesFolder:WaitForChild(Remotes.C2S.SetCelebState) :: RemoteEvent,
		ClaimLevelReward = remotesFolder:WaitForChild(Remotes.C2S.ClaimLevelReward) :: RemoteEvent,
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
	local selectedProgram: EconomyConfig.ConcertProgramId = "Cash"
	local muted = false
	local goalCollapsed = false
	local tablet: TabletUI.TabletHandle
	local settingsPanel: Frame

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CelebaTycoonHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- ===== Top-Center: Dynamic Island "Now Playing" Pill =====
	local nowPill = Instance.new("Frame")
	nowPill.Name = "NowPlayingPill"
	nowPill.Size = UDim2.fromOffset(252, 46)
	nowPill.AnchorPoint = Vector2.new(0.5, 0)
	nowPill.Position = UDim2.new(0.5, 0, 0, 8)
	nowPill.BackgroundColor3 = PALETTE.Dark
	nowPill.Parent = screenGui
	corner(nowPill, 23)
	stroke(nowPill, Color3.fromHex("#2A3447"), 1.5)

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
	nowLabel.Size = UDim2.new(1, -118, 1, 0)
	nowLabel.Position = UDim2.fromOffset(42, 0)
	nowLabel.BackgroundTransparency = 1
	nowLabel.Font = Enum.Font.GothamBold
	nowLabel.TextSize = 13
	nowLabel.TextColor3 = PALETTE.TextLight
	nowLabel.TextXAlignment = Enum.TextXAlignment.Left
	nowLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nowLabel.Text = "Тишина"
	nowLabel.Parent = nowPill

	local pillDiv = Instance.new("Frame")
	pillDiv.Size = UDim2.fromOffset(1, 22)
	pillDiv.AnchorPoint = Vector2.new(1, 0.5)
	pillDiv.Position = UDim2.new(1, -72, 0.5, 0)
	pillDiv.BackgroundColor3 = Color3.fromHex("#334155")
	pillDiv.BorderSizePixel = 0
	pillDiv.Parent = nowPill

	local muteBtn = makeButton(
		nowPill,
		"MuteBtn",
		"🔊",
		UDim2.fromOffset(30, 30),
		Color3.fromHex("#232F42"),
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
	muteBtn.TextSize = 14
	muteBtn.AnchorPoint = Vector2.new(1, 0.5)
	muteBtn.Position = UDim2.new(1, -38, 0.5, 0)
	corner(muteBtn, 8)

	local settingsBtn = makeButton(
		nowPill,
		"SettingsBtn",
		"⚙",
		UDim2.fromOffset(30, 30),
		Color3.fromHex("#232F42"),
		function()
			settingsPanel.Visible = not settingsPanel.Visible
		end
	)
	settingsBtn.TextSize = 14
	settingsBtn.AnchorPoint = Vector2.new(1, 0.5)
	settingsBtn.Position = UDim2.new(1, -6, 0.5, 0)
	corner(settingsBtn, 8)

	-- ===== Top-Right / Mid-Right: Goal Card + Event Toasts =====
	local rightStack = Instance.new("Frame")
	rightStack.Name = "RightGoalStack"
	rightStack.Size = UDim2.fromOffset(252, 230)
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
	goalCard.Size = UDim2.new(1, 0, 0, 78)
	goalCard.BackgroundColor3 = PALETTE.White
	goalCard.ClipsDescendants = true
	goalCard.Parent = rightStack
	corner(goalCard, 16)
	stroke(goalCard, PALETTE.Outline, 2.2)

	local goalStripe = Instance.new("Frame")
	goalStripe.Size = UDim2.new(0, 5, 1, -16)
	goalStripe.Position = UDim2.fromOffset(7, 8)
	goalStripe.BackgroundColor3 = PALETTE.Gold
	goalStripe.BorderSizePixel = 0
	corner(goalStripe, 3)
	goalStripe.Parent = goalCard

	local goalSmall = Instance.new("TextLabel")
	goalSmall.Size = UDim2.new(1, -54, 0, 16)
	goalSmall.Position = UDim2.fromOffset(20, 8)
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
		UDim2.fromOffset(26, 22),
		PALETTE.Soft,
		function()
			goalCollapsed = not goalCollapsed
			goalCard.Size = UDim2.new(1, 0, 0, if goalCollapsed then 32 else 78)
		end
	)
	collapseBtn.TextColor3 = PALETTE.TextDark
	collapseBtn.TextSize = 12
	collapseBtn.AnchorPoint = Vector2.new(1, 0)
	collapseBtn.Position = UDim2.new(1, -8, 0, 6)

	local goalTitle = Instance.new("TextLabel")
	goalTitle.Size = UDim2.new(1, -28, 0, 22)
	goalTitle.Position = UDim2.fromOffset(20, 24)
	goalTitle.BackgroundTransparency = 1
	goalTitle.Font = Enum.Font.GothamBlack
	goalTitle.TextSize = 14
	goalTitle.TextColor3 = PALETTE.TextDark
	goalTitle.TextXAlignment = Enum.TextXAlignment.Left
	goalTitle.TextTruncate = Enum.TextTruncate.AtEnd
	goalTitle.Text = "..."
	goalTitle.Parent = goalCard

	local goalCondChip = Instance.new("TextLabel")
	goalCondChip.Size = UDim2.fromOffset(106, 20)
	goalCondChip.Position = UDim2.fromOffset(20, 50)
	goalCondChip.BackgroundColor3 = PALETTE.GreenSoft
	goalCondChip.Font = Enum.Font.GothamBold
	goalCondChip.TextSize = 11
	goalCondChip.TextColor3 = PALETTE.Green
	goalCondChip.Text = "0 / 3"
	corner(goalCondChip, 10)
	goalCondChip.Parent = goalCard

	local goalPriceChip = Instance.new("TextLabel")
	goalPriceChip.Size = UDim2.fromOffset(74, 20)
	goalPriceChip.Position = UDim2.fromOffset(132, 50)
	goalPriceChip.BackgroundColor3 = PALETTE.AmberSoft
	goalPriceChip.Font = Enum.Font.GothamBold
	goalPriceChip.TextSize = 11
	goalPriceChip.TextColor3 = Color3.fromHex("#B45309")
	goalPriceChip.Text = "$1,800"
	goalPriceChip.Visible = false
	corner(goalPriceChip, 10)
	goalPriceChip.Parent = goalCard

	-- Stacked dark notification toast list (up to 2 crisp cards)
	local toastContainer = Instance.new("Frame")
	toastContainer.Name = "ToastStack"
	toastContainer.LayoutOrder = 2
	toastContainer.Size = UDim2.new(1, 0, 0, 120)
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
		if #existing >= 2 then
			table.sort(existing, function(a: Frame, b: Frame)
				return a.LayoutOrder < b.LayoutOrder
			end)
			existing[1]:Destroy()
		end

		local card = Instance.new("Frame")
		card.LayoutOrder = toastCounter
		card.Size = UDim2.new(1, 0, 0, 44)
		card.BackgroundColor3 = PALETTE.DarkCard
		card.Parent = toastContainer
		corner(card, 12)
		stroke(card, PALETTE.Outline, 2)

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 4, 1, -14)
		bar.Position = UDim2.fromOffset(7, 7)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		corner(bar, 2)
		bar.Parent = card

		local txt = Instance.new("TextLabel")
		txt.Size = UDim2.new(1, -24, 1, -8)
		txt.Position = UDim2.fromOffset(18, 4)
		txt.BackgroundTransparency = 1
		txt.Font = Enum.Font.GothamBold
		txt.TextSize = 12
		txt.TextColor3 = PALETTE.TextLight
		txt.TextXAlignment = Enum.TextXAlignment.Left
		txt.TextWrapped = true
		txt.Text = text
		txt.Parent = card

		task.delay(3.0, function()
			if card.Parent then
				if GuiService.ReducedMotionEnabled then
					card:Destroy()
					return
				end
				local tw = TweenService:Create(
					card,
					TweenInfo.new(0.22, Enum.EasingStyle.Quad),
					{ BackgroundTransparency = 1 }
				)
				TweenService:Create(txt, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
				tw:Play()
				tw.Completed:Once(function()
					card:Destroy()
				end)
			end
		end)
	end

	-- ===== Left HUD: Keybind hints (PC) + White Cash & Level Cards =====
	local leftHud = Instance.new("Frame")
	leftHud.Name = "StatsBar"
	leftHud.Size = UDim2.fromOffset(238, 224)
	leftHud.AnchorPoint = Vector2.new(0, 1)
	leftHud.Position = UDim2.new(0, 14, 1, -14)
	leftHud.BackgroundTransparency = 1
	leftHud.Parent = screenGui

	local leftLay = Instance.new("UIListLayout")
	leftLay.Padding = UDim.new(0, 8)
	leftLay.SortOrder = Enum.SortOrder.LayoutOrder
	leftLay.VerticalAlignment = Enum.VerticalAlignment.Bottom
	leftLay.Parent = leftHud

	-- PC Keybind hints box (hidden on mobile!)
	local keysBox = Instance.new("Frame")
	keysBox.Name = "KeybindHints"
	keysBox.LayoutOrder = 1
	keysBox.Size = UDim2.new(1, -24, 0, 86)
	keysBox.BackgroundColor3 = PALETTE.DarkCard
	keysBox.BackgroundTransparency = 0.14
	keysBox.Parent = leftHud
	corner(keysBox, 14)
	stroke(keysBox, Color3.fromHex("#2B384F"), 1.5)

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
			{ Key = "F", Ru = "Открыть планшет", En = "Open tablet" },
			{ Key = "C", Ru = "Запустить концерт", En = "Start concert" },
			{ Key = "M", Ru = "Выключить звук", En = "Toggle mute" },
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
	stroke(cashCard, PALETTE.Outline, 2.2)

	local dollarIcon = Instance.new("TextLabel")
	dollarIcon.Size = UDim2.fromOffset(34, 34)
	dollarIcon.AnchorPoint = Vector2.new(0, 0.5)
	dollarIcon.Position = UDim2.new(0, 10, 0.5, 0)
	dollarIcon.BackgroundColor3 = PALETTE.Green
	dollarIcon.Font = Enum.Font.GothamBlack
	dollarIcon.TextSize = 18
	dollarIcon.TextColor3 = Color3.new(1, 1, 1)
	dollarIcon.Text = "$"
	corner(dollarIcon, 17)
	stroke(dollarIcon, PALETTE.Outline, 1.5)
	dollarIcon.Parent = cashCard

	local cashLabel = Instance.new("TextLabel")
	cashLabel.Size = UDim2.new(1, -138, 1, 0)
	cashLabel.Position = UDim2.fromOffset(52, 0)
	cashLabel.BackgroundTransparency = 1
	cashLabel.TextColor3 = PALETTE.TextDark
	cashLabel.TextXAlignment = Enum.TextXAlignment.Left
	cashLabel.Font = Enum.Font.GothamBlack
	cashLabel.TextSize = 19
	cashLabel.Text = "$0"
	cashLabel.Parent = cashCard

	local ratePill = Instance.new("TextLabel")
	ratePill.Size = UDim2.fromOffset(78, 26)
	ratePill.AnchorPoint = Vector2.new(1, 0.5)
	ratePill.Position = UDim2.new(1, -10, 0.5, 0)
	ratePill.BackgroundColor3 = PALETTE.GreenSoft
	ratePill.Font = Enum.Font.GothamBold
	ratePill.TextSize = 11
	ratePill.TextColor3 = PALETTE.Green
	ratePill.Text = "+$0/s"
	corner(ratePill, 8)
	stroke(ratePill, PALETTE.Green, 1, 0.4)
	ratePill.Parent = cashCard

	-- White Level + XP Card
	local lvlCard = Instance.new("Frame")
	lvlCard.Name = "LevelCard"
	lvlCard.LayoutOrder = 3
	lvlCard.Size = UDim2.new(1, 0, 0, 56)
	lvlCard.BackgroundColor3 = PALETTE.White
	lvlCard.Parent = leftHud
	corner(lvlCard, 18)
	stroke(lvlCard, PALETTE.Outline, 2.2)

	local lvlBadge = Instance.new("TextLabel")
	lvlBadge.Size = UDim2.fromOffset(44, 22)
	lvlBadge.Position = UDim2.fromOffset(10, 8)
	lvlBadge.BackgroundColor3 = PALETTE.Gold
	lvlBadge.Font = Enum.Font.GothamBlack
	lvlBadge.TextSize = 12
	lvlBadge.TextColor3 = PALETTE.TextDark
	lvlBadge.Text = "Lv.1"
	corner(lvlBadge, 7)
	stroke(lvlBadge, PALETTE.Outline, 1.5)
	lvlBadge.Parent = lvlCard

	local levelLabel = Instance.new("TextLabel")
	levelLabel.Size = UDim2.new(1, -142, 0, 22)
	levelLabel.Position = UDim2.fromOffset(60, 8)
	levelLabel.BackgroundTransparency = 1
	levelLabel.TextColor3 = PALETTE.TextDark
	levelLabel.TextXAlignment = Enum.TextXAlignment.Left
	levelLabel.TextTruncate = Enum.TextTruncate.AtEnd
	levelLabel.Font = Enum.Font.GothamBold
	levelLabel.TextSize = 12
	levelLabel.Text = "Организатор"
	levelLabel.Parent = lvlCard

	local xpRight = Instance.new("TextLabel")
	xpRight.Size = UDim2.fromOffset(80, 22)
	xpRight.AnchorPoint = Vector2.new(1, 0)
	xpRight.Position = UDim2.new(1, -10, 0, 8)
	xpRight.BackgroundTransparency = 1
	xpRight.Font = Enum.Font.GothamBold
	xpRight.TextSize = 11
	xpRight.TextColor3 = Color3.fromHex("#C46D08")
	xpRight.TextXAlignment = Enum.TextXAlignment.Right
	xpRight.Text = "0/120 XP"
	xpRight.Parent = lvlCard

	local xpBg = Instance.new("Frame")
	xpBg.Size = UDim2.new(1, -20, 0, 8)
	xpBg.Position = UDim2.fromOffset(10, 38)
	xpBg.BackgroundColor3 = PALETTE.Soft
	corner(xpBg, 4)
	xpBg.Parent = lvlCard

	local xpFill = Instance.new("Frame")
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.BackgroundColor3 = PALETTE.Gold
	corner(xpFill, 4)
	xpFill.Parent = xpBg

	-- Quick Trash / Collect Strip (sits neatly above PC Cash card or top-left below mobile stats)
	local quickStrip = Instance.new("Frame")
	quickStrip.Name = "QuickActions"
	quickStrip.Size = UDim2.fromOffset(238, 40)
	quickStrip.AnchorPoint = Vector2.new(0, 1)
	quickStrip.Position = UDim2.new(0, 14, 1, -244)
	quickStrip.BackgroundTransparency = 1
	quickStrip.Parent = screenGui

	local quickLayout = Instance.new("UIListLayout")
	quickLayout.FillDirection = Enum.FillDirection.Horizontal
	quickLayout.Padding = UDim.new(0, 6)
	quickLayout.Parent = quickStrip

	local trashBtns: { [string]: TextButton } = {}
	for i = 1, 3 do
		local tid = "Trash_" .. i
		trashBtns[tid] = makeButton(
			quickStrip,
			"TrashBtn_" .. i,
			"🧹 " .. i,
			UDim2.fromOffset(48, 38),
			PALETTE.Gold,
			function()
				c2s.ClearTrash:FireServer(tid)
			end
		)
		trashBtns[tid].TextColor3 = PALETTE.TextDark
		stroke(trashBtns[tid], PALETTE.Outline, 1.5)
	end

	local collectBtn = makeButton(
		quickStrip,
		"CollectBtn",
		"💵 $0",
		UDim2.fromOffset(96, 38),
		PALETTE.Green,
		function()
			c2s.CollectRegister:FireServer()
		end
	)
	stroke(collectBtn, PALETTE.Outline, 1.5)

	-- ===== Bottom-Right: Glossy Blue CONCERT Button + Peeking CelebaOS Tablet =====
	local concertWrap = Instance.new("Frame")
	concertWrap.Name = "ConcertDock"
	concertWrap.Size = UDim2.fromOffset(212, 58)
	concertWrap.AnchorPoint = Vector2.new(1, 1)
	concertWrap.Position = UDim2.new(1, -14, 1, -86)
	concertWrap.BackgroundColor3 = PALETTE.BlueLip
	concertWrap.Parent = screenGui
	corner(concertWrap, 16)
	stroke(concertWrap, PALETTE.Outline, 2.5)

	local concertBtn = Instance.new("TextButton")
	concertBtn.Name = "ConcertBtn"
	concertBtn.Size = UDim2.new(1, 0, 1, -5)
	concertBtn.BackgroundColor3 = PALETTE.Blue
	concertBtn.AutoButtonColor = false
	concertBtn.Text = ""
	corner(concertBtn, 14)
	attachSpring(concertBtn)
	concertBtn.Parent = concertWrap

	local cMic = Instance.new("TextLabel")
	cMic.Size = UDim2.fromOffset(36, 36)
	cMic.AnchorPoint = Vector2.new(0, 0.5)
	cMic.Position = UDim2.new(0, 10, 0.5, 0)
	cMic.BackgroundTransparency = 1
	cMic.TextSize = 24
	cMic.Text = "🎤"
	cMic.Parent = concertBtn

	local cTitle = Instance.new("TextLabel")
	cTitle.Size = UDim2.new(1, -54, 0, 24)
	cTitle.Position = UDim2.fromOffset(48, 6)
	cTitle.BackgroundTransparency = 1
	cTitle.Font = Enum.Font.GothamBlack
	cTitle.TextSize = 16
	cTitle.TextColor3 = Color3.new(1, 1, 1)
	cTitle.Text = "КОНЦЕРТ"
	cTitle.Parent = concertBtn

	local cSub = Instance.new("TextLabel")
	cSub.Size = UDim2.new(1, -54, 0, 16)
	cSub.Position = UDim2.fromOffset(48, 30)
	cSub.BackgroundTransparency = 1
	cSub.Font = Enum.Font.GothamMedium
	cSub.TextSize = 11
	cSub.TextColor3 = Color3.fromHex("#DBEAFE")
	cSub.Text = "Готов [C]"
	cSub.Parent = concertBtn

	concertBtn.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		c2s.StartConcert:FireServer(selectedProgram)
	end)

	-- Peeking Tablet Dock Button (bottom-right peeking edge just like the mockup!)
	local peekTablet = Instance.new("TextButton")
	peekTablet.Name = "PhoneBtn"
	peekTablet.Size = UDim2.fromOffset(212, 74)
	peekTablet.AnchorPoint = Vector2.new(1, 1)
	peekTablet.Position = UDim2.new(1, -14, 1, -2)
	peekTablet.BackgroundColor3 = PALETTE.DarkCard
	peekTablet.AutoButtonColor = false
	peekTablet.Text = ""
	peekTablet.ClipsDescendants = false
	peekTablet.Parent = screenGui
	corner(peekTablet, 16)
	stroke(peekTablet, PALETTE.Outline, 2.5)
	attachSpring(peekTablet)

	local peekScreen = Instance.new("Frame")
	peekScreen.Size = UDim2.new(1, -10, 1, -10)
	peekScreen.Position = UDim2.fromOffset(5, 5)
	peekScreen.BackgroundColor3 = Color3.fromHex("#4F9DF3")
	corner(peekScreen, 12)
	peekScreen.Parent = peekTablet

	local peekTop = Instance.new("TextLabel")
	peekTop.Size = UDim2.new(1, -12, 0, 18)
	peekTop.Position = UDim2.fromOffset(6, 3)
	peekTop.BackgroundTransparency = 1
	peekTop.Font = Enum.Font.GothamBold
	peekTop.TextSize = 10
	peekTop.TextColor3 = Color3.new(1, 1, 1)
	peekTop.Text = "▲ Планшет [F]"
	peekTop.Parent = peekScreen

	local miniRow = Instance.new("Frame")
	miniRow.Size = UDim2.new(1, -14, 0, 32)
	miniRow.Position = UDim2.fromOffset(7, 25)
	miniRow.BackgroundTransparency = 1
	miniRow.Parent = peekScreen

	local miniLay = Instance.new("UIListLayout")
	miniLay.FillDirection = Enum.FillDirection.Horizontal
	miniLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	miniLay.Padding = UDim.new(0, 6)
	miniLay.Parent = miniRow

	for _, colHex in { "#2568E8", "#F5A623", "#16A34A", "#E02850" } do
		local sq = Instance.new("Frame")
		sq.Size = UDim2.fromOffset(38, 30)
		sq.BackgroundColor3 = Color3.fromHex(colHex)
		corner(sq, 8)
		stroke(sq, PALETTE.Outline, 1.5)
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
	stroke(peekBadge, PALETTE.Outline, 1.8)
	peekBadge.Parent = peekTablet

	peekTablet.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		tablet.Toggle()
	end)

	-- Program Selector (tiny compact pills tucked cleanly above Concert button)
	local programBar = Instance.new("Frame")
	programBar.Name = "ProgramBar"
	programBar.Size = UDim2.fromOffset(212, 26)
	programBar.AnchorPoint = Vector2.new(1, 1)
	programBar.Position = UDim2.new(1, -14, 1, -150)
	programBar.BackgroundTransparency = 1
	programBar.Parent = screenGui

	local progLay = Instance.new("UIListLayout")
	progLay.FillDirection = Enum.FillDirection.Horizontal
	progLay.HorizontalAlignment = Enum.HorizontalAlignment.Right
	progLay.Padding = UDim.new(0, 4)
	progLay.Parent = programBar

	local programBtns: { [string]: TextButton } = {}
	for _, pid in EconomyConfig.ConcertProgramOrder do
		local b = makeButton(
			programBar,
			"Prog_" .. pid,
			Localization.Get(lang, "PROGRAM_" .. string.upper(pid)),
			UDim2.fromOffset(68, 24),
			if pid == selectedProgram then PALETTE.Gold else PALETTE.DarkCard,
			function()
				selectedProgram = pid
				for k, btn in programBtns do
					local act = k == selectedProgram
					btn.BackgroundColor3 = if act then PALETTE.Gold else PALETTE.DarkCard
					btn.TextColor3 = if act then PALETTE.TextDark else PALETTE.TextLight
				end
			end
		)
		b.TextSize = 11
		b.TextColor3 = if pid == selectedProgram then PALETTE.TextDark else PALETTE.TextLight
		stroke(b, PALETTE.Outline, 1.5)
		programBtns[pid] = b
	end

	-- ===== Responsive PC vs Mobile Layout (breakpoint: width < 920 or Touch) =====
	local function applyResponsiveLayout()
		local isMobile = (UserInputService.PreferredInput == Enum.PreferredInput.Touch)
			or (screenGui.AbsoluteSize.X > 0 and screenGui.AbsoluteSize.X < 920)
		ConcertController.SetMobileLayout(isMobile)

		if isMobile then
			-- Mobile safe-area: Cash+Level top-left (clears bottom-left Thumbstick!)
			keysBox.Visible = false
			leftHud.AnchorPoint = Vector2.new(0, 0)
			leftHud.Position = UDim2.fromOffset(12, 12)
			leftHud.Size = UDim2.fromOffset(214, 122)
			quickStrip.AnchorPoint = Vector2.new(0, 0)
			quickStrip.Position = UDim2.fromOffset(12, 140)
			-- Shift Concert & Peek Tablet cleanly clear of bottom-right Jump circle
			rightStack.Position = UDim2.new(1, -12, 0, 12)
			rightStack.Size = UDim2.fromOffset(220, 190)
			programBar.Position = UDim2.new(1, -12, 1, -214)
			concertWrap.Position = UDim2.new(1, -12, 1, -150)
			peekTablet.AnchorPoint = Vector2.new(1, 1)
			peekTablet.Position = UDim2.new(1, -126, 1, -6)
			peekTablet.Size = UDim2.fromOffset(176, 62)
			peekTop.Text = "▲ "
				.. (if lang == "RU" then "ОТКРЫТЬ ПЛАНШЕТ" else "OPEN TABLET")
		else
			-- PC 16:9 exact mockup layout
			keysBox.Visible = true
			leftHud.AnchorPoint = Vector2.new(0, 1)
			leftHud.Position = UDim2.new(0, 14, 1, -14)
			leftHud.Size = UDim2.fromOffset(238, 224)
			quickStrip.AnchorPoint = Vector2.new(0, 1)
			quickStrip.Position = UDim2.new(0, 14, 1, -244)
			rightStack.Position = UDim2.new(1, -14, 0, 62)
			rightStack.Size = UDim2.fromOffset(252, 230)
			programBar.Position = UDim2.new(1, -14, 1, -150)
			concertWrap.Position = UDim2.new(1, -14, 1, -86)
			peekTablet.AnchorPoint = Vector2.new(1, 1)
			peekTablet.Position = UDim2.new(1, -14, 1, -2)
			peekTablet.Size = UDim2.fromOffset(212, 74)
			peekTop.Text = "▲ " .. (if lang == "RU" then "Планшет [F]" else "Tablet [F]")
		end
	end

	-- ===== Landscape iPad-style Tablet (CelebaOS + 3D ViewportFrame Artists) =====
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
		SetCustomization = function(presetId: string, themeId: string)
			c2s.SetCustomization:FireServer(presetId, themeId)
		end,
		StartConcert = function()
			c2s.StartConcert:FireServer(selectedProgram)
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

	-- ===== Settings Panel (clean white card matching new HUD) =====
	settingsPanel = Instance.new("Frame")
	settingsPanel.Name = "SettingsPanel"
	settingsPanel.Size = UDim2.fromOffset(238, 210)
	settingsPanel.AnchorPoint = Vector2.new(0.5, 0)
	settingsPanel.Position = UDim2.new(0.5, 0, 0, 62)
	settingsPanel.BackgroundColor3 = PALETTE.White
	settingsPanel.Visible = false
	settingsPanel.ZIndex = 15
	settingsPanel.Parent = screenGui
	corner(settingsPanel, 16)
	stroke(settingsPanel, PALETTE.Outline, 2.2)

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
	stroke(offlineModal, PALETTE.Outline, 2.5)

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
	stroke(offlineClaimBtn, PALETTE.Outline, 1.8)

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
		xpRight.Text = string.format("%d/%d XP", state.XP, nextXp)
		TweenService:Create(
			xpFill,
			TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(pct, 1) }
		):Play()

		-- Now Playing pill
		local stageDef = if state.ActiveStageCeleb
			then CelebConfig.ById[state.ActiveStageCeleb]
			else nil
		if stageDef then
			nowLabel.Text = (if lang == "RU" then "Поёт: " else "Live: ")
				.. Localization.Get(lang, stageDef.NameKey)
		else
			nowLabel.Text = if lang == "RU" then "Сцена пуста" else "No artist"
		end

		-- Goal card
		local met, total, titleKeyOrText, price = countGoalConditions(state)
		goalSmall.Text = if lang == "RU" then "ТЕКУЩЕЕ ЗАДАНИЕ" else "CURRENT GOAL"
		if state.OnboardingStep < 4 then
			goalTitle.Text = OnboardingController.GetGoalText(state, lang)
		elseif price then
			goalTitle.Text = (if lang == "RU" then "Подпиши " else "Sign ")
				.. Localization.Get(lang, titleKeyOrText)
		else
			goalTitle.Text = Localization.Get(lang, titleKeyOrText)
		end
		goalCondChip.Text = string.format(
			"%s: %d / %d",
			if lang == "RU" then "Условия" else "Reqs",
			met,
			total
		)
		if price then
			goalPriceChip.Visible = true
			goalPriceChip.Text = "$" .. EconomyMath.formatNumber(price)
		else
			goalPriceChip.Visible = false
		end

		-- Hints
		keysHdr.Text = if lang == "RU" then "УПРАВЛЕНИЕ" else "CONTROLS"
		hintLabels[1].Text = if lang == "RU" then "Открыть планшет" else "Open tablet"
		hintLabels[2].Text = if lang == "RU"
			then "Запустить концерт"
			else "Start concert"
		hintLabels[3].Text = if lang == "RU" then "Выключить звук" else "Toggle mute"

		-- Peek tablet badge
		local claimCnt = countClaimableLevels(state)
		peekBadge.Visible = claimCnt > 0
		peekBadge.Text = tostring(claimCnt)

		-- Settings
		langToggleBtn.Text = "Lang: " .. lang
		musicStepBtn.Text =
			string.format("Music: %d%%", math.floor(state.Settings.MusicVolume * 100 + 0.5))
		sfxStepBtn.Text =
			string.format("SFX: %d%%", math.floor(state.Settings.SfxVolume * 100 + 0.5))
		closeSetBtn.Text = Localization.Get(lang, "BTN_CLOSE")
		muteBtn.Text = if muted then "🔇" else "🔊"
		AudioController.ApplySettings(state.Settings.MusicVolume, state.Settings.SfxVolume, muted)

		for _, pid in EconomyConfig.ConcertProgramOrder do
			programBtns[pid].Text = Localization.Get(lang, "PROGRAM_" .. string.upper(pid))
		end

		for id, btn in trashBtns do
			btn.Visible = state.TrashCleared[id] ~= true
		end
		collectBtn.Text = "💵 $" .. EconomyMath.formatNumber(state.RegisterCash)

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

	-- PC keyboard shortcuts (F / C / M / Space)
	UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
		if gpe then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			AudioController.PlaySfx("UiClick")
			tablet.Toggle()
		elseif input.KeyCode == Enum.KeyCode.C then
			AudioController.PlaySfx("UiClick")
			c2s.StartConcert:FireServer(selectedProgram)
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

	-- Concert countdown + gentle equalizer animation inside Now Playing pill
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
			end
			if currentState then
				local now = os.time()
				local sName = if currentState.ActiveStageCeleb
						and CelebConfig.ById[currentState.ActiveStageCeleb]
					then Localization.Get(
						lang,
						CelebConfig.ById[currentState.ActiveStageCeleb].NameKey
					)
					else ""
				if live then
					local left = math.max(0, ConcertController.GetEndsAt() - now)
					cTitle.Text = if lang == "RU"
						then string.format("ШОУ • %ds", left)
						else string.format("LIVE • %ds", left)
					cSub.Text = sName
					concertBtn.BackgroundColor3 = PALETTE.Gold
					concertWrap.BackgroundColor3 = Color3.fromHex("#B8730B")
				elseif currentState.ActiveStageCeleb == nil then
					cTitle.Text = if lang == "RU" then "КОНЦЕРТ" else "CONCERT"
					cSub.Text = if lang == "RU" then "Нужен артист" else "Sign an artist"
					concertBtn.BackgroundColor3 = PALETTE.Slate
					concertWrap.BackgroundColor3 = Color3.fromHex("#253041")
				else
					local cd = math.max(0, (currentState.ConcertCooldownEndsAt or 0) - now)
					cTitle.Text = if lang == "RU" then "КОНЦЕРТ" else "CONCERT"
					if currentState.OnboardingStep < 4 or cd <= 0 then
						cSub.Text = sName
							.. (if lang == "RU" then " • Готов [C]" else " • Ready [C]")
						concertBtn.BackgroundColor3 = PALETTE.Blue
						concertWrap.BackgroundColor3 = PALETTE.BlueLip
					else
						cSub.Text = string.format("%s • CD %ds", sName, cd)
						concertBtn.BackgroundColor3 = PALETTE.Slate
						concertWrap.BackgroundColor3 = Color3.fromHex("#253041")
					end
				end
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

	notifyEvent.OnClientEvent:Connect(function(key: unknown)
		if type(key) ~= "string" then
			return
		end
		local accent = PALETTE.Blue
		if key == "NOTIFY_CASH_COLLECTED" then
			accent = PALETTE.Green
			AudioController.PlaySfx("CashCollect")
		elseif key == "NOTIFY_TRASH_CLEARED" then
			accent = PALETTE.Gold
			AudioController.PlaySfx("TrashClear")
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
	end, showToast)
	AudioController.StartZoneLoop()

	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyResponsiveLayout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyResponsiveLayout)
end

return UIController
