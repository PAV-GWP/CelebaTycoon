--!strict

-- Bright, friendly, Roblox-native landscape tablet UI ("CelebaOS").
-- Matches the user's sky-blue iPad-style dashboard mockup:
-- floating glossy left dock, floating red X close button, 3x2 glossy app grid,
-- white balance/goal/venue cards, dark stage hero card with LIVE 3D Roblox ViewportFrame
-- artist models, and Open UI-inspired spring press/tab feedback.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CelebConfig = require(Shared:WaitForChild("Config"):WaitForChild("CelebConfig"))
local CustomizationConfig =
	require(Shared:WaitForChild("Config"):WaitForChild("CustomizationConfig"))
local EconomyConfig = require(Shared:WaitForChild("Config"):WaitForChild("EconomyConfig"))
local LevelConfig = require(Shared:WaitForChild("Config"):WaitForChild("LevelConfig"))
local Localization = require(Shared:WaitForChild("Config"):WaitForChild("Localization"))
local MonetizationConfig = require(Shared:WaitForChild("Config"):WaitForChild("MonetizationConfig"))
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("UpgradeConfig"))
local EconomyMath = require(Shared:WaitForChild("Math"):WaitForChild("EconomyMath"))

local AudioController = require(script.Parent.AudioController)
local OnboardingController = require(script.Parent.OnboardingController)

export type TabId = "Home" | "Artists" | "Career" | "Venue" | "Style" | "Shop" | "Settings"

export type Callbacks = {
	SignCeleb: (celebId: string) -> (),
	SetCelebState: (celebId: string, state: string) -> (),
	BuyUpgrade: (upgradeId: string) -> (),
	BuyPrBoost: () -> (),
	ClaimLevelReward: (level: number) -> (),
	SetCustomization: (presetId: string, themeId: string) -> (),
	StartConcert: () -> (),
	ToggleLanguage: () -> (),
	StepMusicVolume: () -> (),
	StepSfxVolume: () -> (),
	ToggleMute: () -> (),
	IsMuted: () -> boolean,
	IsConcertActive: () -> boolean,
	ShopNote: () -> (),
}

export type TabletHandle = {
	Root: Frame,
	Toggle: () -> (),
	SetOpen: (open: boolean) -> (),
	IsOpen: () -> boolean,
	UpdateState: (state: any, lang: Localization.Lang) -> (),
}

local PALETTE = {
	Outline = Color3.fromHex("#131926"),
	Bezel = Color3.fromHex("#1E2636"),
	Dock = Color3.fromHex("#1E2736"),
	SkyTop = Color3.fromHex("#64B1FF"),
	SkyBottom = Color3.fromHex("#3B84E4"),
	CardWhite = Color3.fromHex("#FFFFFF"),
	CardDark = Color3.fromHex("#1A2332"),
	CardSoft = Color3.fromHex("#EEF2F8"),
	TextDark = Color3.fromHex("#1A2233"),
	TextMuted = Color3.fromHex("#62708A"),
	TextLight = Color3.fromHex("#F5F8FF"),
	TextLightMuted = Color3.fromHex("#9FB0CC"),

	Blue = Color3.fromHex("#2568E8"),
	BlueLip = Color3.fromHex("#1643A3"),
	Gold = Color3.fromHex("#F5A623"),
	GoldLip = Color3.fromHex("#B8730B"),
	Green = Color3.fromHex("#16A34A"),
	GreenLip = Color3.fromHex("#0E6E31"),
	GreenSoft = Color3.fromHex("#DCFCE7"),
	Orange = Color3.fromHex("#F06E1E"),
	OrangeLip = Color3.fromHex("#B3470B"),
	Red = Color3.fromHex("#E02850"),
	RedLip = Color3.fromHex("#9B1533"),
	CloseRed = Color3.fromHex("#E6393E"),
	CloseRedLip = Color3.fromHex("#9B1E22"),
	Slate = Color3.fromHex("#47576E"),
	SlateLip = Color3.fromHex("#2B3647"),
	Cyan = Color3.fromHex("#16A6C9"),
	Alert = Color3.fromHex("#EF3B3B"),
	AmberSoft = Color3.fromHex("#FEF3C7"),
}

local ROLE_COLOR: { [string]: Color3 } = {
	Streaming = PALETTE.Blue,
	Concert = PALETTE.Red,
	Studio = PALETTE.Cyan,
}

local ROLE_BG: { [string]: Color3 } = {
	Streaming = Color3.fromHex("#DCE8FF"),
	Concert = Color3.fromHex("#FFE0E8"),
	Studio = Color3.fromHex("#D6F5FC"),
}

local TabletUI = {}

local function addCorner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addStroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?)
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
		TweenService:Create(
			sc,
			TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = 0.93 }
		):Play()
	end)
	local function restore()
		TweenService:Create(
			sc,
			TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end
	btn.MouseButton1Up:Connect(restore)
	btn.MouseLeave:Connect(restore)
end

-- Glossy 3D squircle button (matches the toy/bevel look in the user's mockup)
local function makeGlossyIconBtn(
	parent: Instance,
	name: string,
	iconText: string,
	size: UDim2,
	topColor: Color3,
	lipColor: Color3,
	iconColor: Color3,
	radius: number,
	onClick: () -> ()
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = size
	btn.BackgroundColor3 = lipColor
	btn.AutoButtonColor = false
	btn.Text = ""
	addCorner(btn, radius)
	addStroke(btn, PALETTE.Outline, 2.2)
	attachSpring(btn)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 1, -5)
	face.Position = UDim2.fromOffset(0, 0)
	face.BackgroundColor3 = topColor
	face.BorderSizePixel = 0
	face.Parent = btn
	addCorner(face, radius - 2)

	-- Soft top gloss highlight
	local gloss = Instance.new("Frame")
	gloss.Size = UDim2.new(1, -10, 0.42, 0)
	gloss.Position = UDim2.fromOffset(5, 4)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.78
	gloss.BorderSizePixel = 0
	gloss.Parent = face
	addCorner(gloss, math.max(4, radius - 6))

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = false
	lbl.TextSize = 26
	lbl.TextColor3 = iconColor
	lbl.Text = iconText
	lbl.ZIndex = 2
	lbl.Parent = face

	btn.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		onClick()
	end)
	btn.Parent = parent
	return btn
end

local function makePillBtn(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	color: Color3,
	textColor: Color3,
	radius: number,
	onClick: () -> ()
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = size
	btn.BackgroundColor3 = color
	btn.TextColor3 = textColor
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.TextWrapped = true
	btn.AutoButtonColor = false
	btn.Text = text
	addCorner(btn, radius)
	attachSpring(btn)
	btn.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		onClick()
	end)
	btn.Parent = parent
	return btn
end

local function makeCard(
	parent: Instance,
	name: string,
	size: UDim2,
	bgColor: Color3,
	radius: number
): Frame
	local card = Instance.new("Frame")
	card.Name = name
	card.Size = size
	card.BackgroundColor3 = bgColor
	addCorner(card, radius)
	addStroke(card, PALETTE.Outline, 2.2)
	card.Parent = parent
	return card
end

local function makeChip(
	parent: Instance,
	text: string,
	bg: Color3,
	fg: Color3,
	strokeCol: Color3
): Frame
	local chip = Instance.new("Frame")
	chip.Size = UDim2.fromOffset(0, 24)
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.BackgroundColor3 = bg
	addCorner(chip, 8)
	addStroke(chip, strokeCol, 1.2, 0.2)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = chip

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromOffset(0, 24)
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextColor3 = fg
	lbl.Text = text
	lbl.Parent = chip

	chip.Parent = parent
	return chip
end

local function findOwnedPlot(): Model?
	local plots = Workspace:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	local myId = Players.LocalPlayer.UserId
	for _, p in plots:GetChildren() do
		if p:IsA("Model") and p:GetAttribute("OwnerUserId") == myId then
			return p
		end
	end
	return plots:FindFirstChild("Plot_1") :: Model?
end

-- Real 3D Roblox artist model rendered cleanly inside a ViewportFrame
local function makeArtistViewport(
	parent: Instance,
	celebId: string,
	size: UDim2,
	bgColor: Color3
): (ViewportFrame, Model?)
	local vf = Instance.new("ViewportFrame")
	vf.Name = "ArtistViewport_" .. celebId
	vf.Size = size
	vf.BackgroundColor3 = bgColor
	vf.Ambient = Color3.fromRGB(210, 220, 240)
	vf.LightColor = Color3.fromRGB(255, 250, 242)
	vf.LightDirection = Vector3.new(-0.8, -0.7, -1.0)
	vf.BorderSizePixel = 0
	addCorner(vf, 14)
	addStroke(vf, PALETTE.Outline, 2)
	vf.Parent = parent

	local plot = findOwnedPlot()
	local stageArtists = plot and plot:FindFirstChild("StageArtists")
	local src = stageArtists and stageArtists:FindFirstChild("Artist_" .. celebId)
	if src and src:IsA("Model") then
		local wm = Instance.new("WorldModel")
		wm.Parent = vf

		local clone = src:Clone()
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = 0
				d.Anchored = true
			end
		end
		-- Reset to origin facing +Z so camera always frames the front cleanly
		clone:PivotTo(CFrame.new(0, 0, 0))
		clone.Parent = wm

		local cf, sz = clone:GetBoundingBox()
		local center = cf.Position + Vector3.new(0, sz.Y * 0.14, 0)
		local look = if clone.PrimaryPart
			then clone.PrimaryPart.CFrame.LookVector
			else Vector3.new(0, 0, 1)
		local camDist = math.max(sz.Y * 1.15, 5.4)
		local camPos = center + look * camDist + Vector3.new(0.45, 0.35, 0)

		local cam = Instance.new("Camera")
		cam.FieldOfView = 34
		cam.CFrame = CFrame.lookAt(camPos, center)
		cam.Parent = vf
		vf.CurrentCamera = cam

		return vf, clone
	end

	-- Fallback letter mark if plot hasn't spawned yet
	local fallback = Instance.new("TextLabel")
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.BackgroundTransparency = 1
	fallback.Font = Enum.Font.GothamBlack
	fallback.TextSize = 26
	fallback.TextColor3 = PALETTE.TextDark
	fallback.Text = string.upper(string.sub(celebId, 1, 2))
	fallback.Parent = vf
	return vf, nil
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

local function findNextArtistToSign(state: any): CelebConfig.CelebDef?
	for _, celeb in CelebConfig.List do
		if not state.OwnedCelebs[celeb.Id] then
			return celeb
		end
	end
	return nil
end

local function findRecordingArtist(state: any): (CelebConfig.CelebDef?, any?)
	for _, celeb in CelebConfig.List do
		local owned = state.OwnedCelebs[celeb.Id]
		if owned and owned.State == "Studio" and owned.StudioFinishTime then
			return celeb, owned
		end
	end
	return nil, nil
end

function TabletUI.Create(screenGui: ScreenGui, callbacks: Callbacks): TabletHandle
	local isOpen = false
	local selectedTab: TabId = "Home"
	local currentState: any = nil
	local currentLang: Localization.Lang = "RU"
	local heroClone: Model? = nil

	-- ===== Outer Tablet Bezel (1024x600 ratio) =====
	local root = Instance.new("Frame")
	root.Name = "CelebaTablet"
	root.Size = UDim2.fromScale(0.76, 0.78)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.52)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = screenGui

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1024 / 600
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = root

	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(520, 305)
	sizeLimit.MaxSize = Vector2.new(1024, 600)
	sizeLimit.Parent = root

	local rootScale = Instance.new("UIScale")
	rootScale.Scale = 1
	rootScale.Parent = root

	local bezel = Instance.new("Frame")
	bezel.Name = "Bezel"
	bezel.Size = UDim2.fromScale(1, 1)
	bezel.BackgroundColor3 = PALETTE.Bezel
	bezel.Parent = root
	addCorner(bezel, 28)
	addStroke(bezel, PALETTE.Outline, 3.5)

	-- Inner sky-blue wallpaper screen
	local screen = Instance.new("Frame")
	screen.Name = "Screen"
	screen.Size = UDim2.new(1, -22, 1, -22)
	screen.Position = UDim2.fromOffset(11, 11)
	screen.BackgroundColor3 = Color3.new(1, 1, 1)
	screen.ClipsDescendants = true
	screen.Parent = bezel
	addCorner(screen, 20)

	local skyGrad = Instance.new("UIGradient")
	skyGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PALETTE.SkyTop),
		ColorSequenceKeypoint.new(1, PALETTE.SkyBottom),
	})
	skyGrad.Rotation = 115
	skyGrad.Parent = screen

	-- Soft decorative cloud/arc shapes behind content (like the mockup)
	local arc1 = Instance.new("Frame")
	arc1.Size = UDim2.fromOffset(420, 420)
	arc1.AnchorPoint = Vector2.new(0.5, 0.5)
	arc1.Position = UDim2.fromScale(0.84, 0.22)
	arc1.BackgroundColor3 = Color3.fromHex("#8CC7FF")
	arc1.BackgroundTransparency = 0.65
	arc1.BorderSizePixel = 0
	arc1.Parent = screen
	addCorner(arc1, 210)

	local arc2 = Instance.new("Frame")
	arc2.Size = UDim2.fromOffset(520, 320)
	arc2.AnchorPoint = Vector2.new(0.5, 0.5)
	arc2.Position = UDim2.fromScale(0.18, 0.96)
	arc2.BackgroundColor3 = Color3.fromHex("#A8D8FF")
	arc2.BackgroundTransparency = 0.72
	arc2.BorderSizePixel = 0
	arc2.Parent = screen
	addCorner(arc2, 160)

	-- Floating chunky red X button overlapping top-right corner
	local closeBtn = makeGlossyIconBtn(
		root,
		"CloseTablet",
		"X",
		UDim2.fromOffset(54, 54),
		PALETTE.CloseRed,
		PALETTE.CloseRedLip,
		Color3.new(1, 1, 1),
		14,
		function()
			-- Connected below
		end
	)
	closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	closeBtn.Position = UDim2.new(1, -6, 0, 12)
	closeBtn.ZIndex = 20

	-- ===== Top Status Bar =====
	local statusBar = Instance.new("Frame")
	statusBar.Name = "StatusBar"
	statusBar.Size = UDim2.new(1, -110, 0, 26)
	statusBar.Position = UDim2.fromOffset(96, 8)
	statusBar.BackgroundTransparency = 1
	statusBar.ZIndex = 5
	statusBar.Parent = screen

	local clockLbl = Instance.new("TextLabel")
	clockLbl.Size = UDim2.fromOffset(220, 24)
	clockLbl.BackgroundTransparency = 1
	clockLbl.Font = Enum.Font.GothamBold
	clockLbl.TextSize = 13
	clockLbl.TextColor3 = PALETTE.TextLight
	clockLbl.TextXAlignment = Enum.TextXAlignment.Left
	clockLbl.Text = "19:45  •  Селеба Сити"
	clockLbl.Parent = statusBar

	local battLbl = Instance.new("TextLabel")
	battLbl.Size = UDim2.fromOffset(100, 24)
	battLbl.AnchorPoint = Vector2.new(1, 0)
	battLbl.Position = UDim2.new(1, -14, 0, 0)
	battLbl.BackgroundTransparency = 1
	battLbl.Font = Enum.Font.GothamBold
	battLbl.TextSize = 13
	battLbl.TextColor3 = PALETTE.TextLight
	battLbl.TextXAlignment = Enum.TextXAlignment.Right
	battLbl.Text = "100%  [■]"
	battLbl.Parent = statusBar

	-- ===== Left Floating Vertical Pill Dock =====
	local dock = Instance.new("Frame")
	dock.Name = "FloatingDock"
	dock.Size = UDim2.new(0, 72, 1, -24)
	dock.Position = UDim2.fromOffset(12, 12)
	dock.BackgroundColor3 = PALETTE.Dock
	dock.ZIndex = 6
	dock.Parent = screen
	addCorner(dock, 22)
	addStroke(dock, PALETTE.Outline, 2.5)

	local activeIndicator = Instance.new("Frame")
	activeIndicator.Name = "ActivePill"
	activeIndicator.Size = UDim2.fromOffset(4, 30)
	activeIndicator.Position = UDim2.fromOffset(3, 18)
	activeIndicator.BackgroundColor3 = Color3.new(1, 1, 1)
	activeIndicator.BorderSizePixel = 0
	activeIndicator.ZIndex = 8
	addCorner(activeIndicator, 2)
	activeIndicator.Parent = dock

	local dockItems: { { Id: TabId, Icon: string, Top: Color3, Lip: Color3, LabelKey: string } } = {
		{
			Id = "Home",
			Icon = "🏠",
			Top = Color3.new(1, 1, 1),
			Lip = Color3.fromHex("#C8D4E6"),
			LabelKey = "TAB_HOME",
		},
		{
			Id = "Artists",
			Icon = "🎤",
			Top = PALETTE.Blue,
			Lip = PALETTE.BlueLip,
			LabelKey = "TAB_ARTISTS",
		},
		{
			Id = "Career",
			Icon = "🏆",
			Top = PALETTE.Gold,
			Lip = PALETTE.GoldLip,
			LabelKey = "TAB_CAREER",
		},
		{
			Id = "Venue",
			Icon = "🏟",
			Top = PALETTE.Green,
			Lip = PALETTE.GreenLip,
			LabelKey = "TAB_VENUE",
		},
		{
			Id = "Style",
			Icon = "🎨",
			Top = PALETTE.Orange,
			Lip = PALETTE.OrangeLip,
			LabelKey = "TAB_STYLE",
		},
		{
			Id = "Shop",
			Icon = "🔒",
			Top = PALETTE.Red,
			Lip = PALETTE.RedLip,
			LabelKey = "TAB_SHOP",
		},
		{
			Id = "Settings",
			Icon = "⚙",
			Top = PALETTE.Slate,
			Lip = PALETTE.SlateLip,
			LabelKey = "BTN_SETTINGS",
		},
	}
	local dockCareerBadge: TextLabel? = nil
	local gridCareerBadge: TextLabel? = nil

	-- Language pill at bottom of dock
	local langPill = makePillBtn(
		dock,
		"DockLang",
		"RU",
		UDim2.fromOffset(46, 26),
		Color3.fromHex("#2C384D"),
		PALETTE.TextLight,
		13,
		function()
			callbacks.ToggleLanguage()
		end
	)
	langPill.AnchorPoint = Vector2.new(0.5, 1)
	langPill.Position = UDim2.new(0.5, 0, 1, -10)
	langPill.TextSize = 11
	addStroke(langPill, PALETTE.Outline, 1.5)

	-- ===== Main Content Area =====
	local contentArea = Instance.new("Frame")
	contentArea.Name = "ContentArea"
	contentArea.Size = UDim2.new(1, -106, 1, -50)
	contentArea.Position = UDim2.fromOffset(96, 38)
	contentArea.BackgroundTransparency = 1
	contentArea.ClipsDescendants = true
	contentArea.ZIndex = 4
	contentArea.Parent = screen

	local function clearContent()
		heroClone = nil
		gridCareerBadge = nil
		for _, ch in contentArea:GetChildren() do
			ch:Destroy()
		end
	end

	local function moveDockIndicator(tabId: TabId)
		for idx, item in dockItems do
			if item.Id == tabId then
				local targetY = 12 + (idx - 1) * 58 + 9
				TweenService:Create(
					activeIndicator,
					TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
					{ Position = UDim2.fromOffset(3, targetY) }
				):Play()
				break
			end
		end
	end

	local selectTab: (tab: TabId, animate: boolean?) -> ()

	local function buildHome()
		-- Left column (53%)
		local leftCol = Instance.new("Frame")
		leftCol.Name = "LeftCol"
		leftCol.Size = UDim2.new(0.54, -8, 1, 0)
		leftCol.BackgroundTransparency = 1
		leftCol.Parent = contentArea

		local leftLayout = Instance.new("UIListLayout")
		leftLayout.Padding = UDim.new(0, 12)
		leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
		leftLayout.Parent = leftCol

		-- 1) White Balance + Level Card
		local balCard =
			makeCard(leftCol, "BalanceCard", UDim2.new(1, 0, 0, 134), PALETTE.CardWhite, 20)
		balCard.LayoutOrder = 1

		local dollarCircle = Instance.new("TextLabel")
		dollarCircle.Size = UDim2.fromOffset(44, 44)
		dollarCircle.Position = UDim2.fromOffset(16, 16)
		dollarCircle.BackgroundColor3 = PALETTE.Green
		dollarCircle.Font = Enum.Font.GothamBlack
		dollarCircle.TextSize = 22
		dollarCircle.TextColor3 = Color3.new(1, 1, 1)
		dollarCircle.Text = "$"
		addCorner(dollarCircle, 22)
		addStroke(dollarCircle, PALETTE.Outline, 2)
		dollarCircle.Parent = balCard

		local cashText = Instance.new("TextLabel")
		cashText.Size = UDim2.new(1, -210, 0, 30)
		cashText.Position = UDim2.fromOffset(72, 14)
		cashText.BackgroundTransparency = 1
		cashText.Font = Enum.Font.GothamBlack
		cashText.TextSize = 26
		cashText.TextColor3 = PALETTE.TextDark
		cashText.TextXAlignment = Enum.TextXAlignment.Left
		cashText.Text = "$" .. EconomyMath.formatNumber(currentState.Cash)
		cashText.Parent = balCard

		local balSub = Instance.new("TextLabel")
		balSub.Size = UDim2.fromOffset(160, 18)
		balSub.Position = UDim2.fromOffset(72, 44)
		balSub.BackgroundTransparency = 1
		balSub.Font = Enum.Font.GothamMedium
		balSub.TextSize = 12
		balSub.TextColor3 = PALETTE.TextMuted
		balSub.TextXAlignment = Enum.TextXAlignment.Left
		balSub.Text = if currentLang == "RU"
			then "Текущий баланс"
			else "Current balance"
		balSub.Parent = balCard

		local ratePill = Instance.new("TextLabel")
		ratePill.Size = UDim2.fromOffset(124, 34)
		ratePill.AnchorPoint = Vector2.new(1, 0)
		ratePill.Position = UDim2.new(1, -16, 0, 20)
		ratePill.BackgroundColor3 = PALETTE.GreenSoft
		ratePill.Font = Enum.Font.GothamBold
		ratePill.TextSize = 13
		ratePill.TextColor3 = PALETTE.Green
		ratePill.Text = string.format(
			"+$%s / %s",
			EconomyMath.formatNumber(currentState.PassivePerSec),
			if currentLang == "RU" then "сек" else "s"
		)
		addCorner(ratePill, 10)
		addStroke(ratePill, PALETTE.Green, 1.2, 0.35)
		ratePill.Parent = balCard

		local div = Instance.new("Frame")
		div.Size = UDim2.new(1, -32, 0, 1)
		div.Position = UDim2.fromOffset(16, 72)
		div.BackgroundColor3 = Color3.fromHex("#E2E8F0")
		div.BorderSizePixel = 0
		div.Parent = balCard

		local lvlDef =
			LevelConfig.List[math.clamp(currentState.ManagerLevel, 1, LevelConfig.MaxLevel)]
		local nextXp = if currentState.ManagerLevel < LevelConfig.MaxLevel
			then LevelConfig.List[currentState.ManagerLevel + 1].XpRequired
			else math.max(1, currentState.XP)
		local xpPct = if currentState.ManagerLevel >= LevelConfig.MaxLevel
			then 1
			else math.clamp(
				(currentState.XP - lvlDef.XpRequired) / math.max(1, nextXp - lvlDef.XpRequired),
				0,
				1
			)

		local lvlPill = Instance.new("TextLabel")
		lvlPill.Size = UDim2.fromOffset(52, 26)
		lvlPill.Position = UDim2.fromOffset(16, 82)
		lvlPill.BackgroundColor3 = PALETTE.Gold
		lvlPill.Font = Enum.Font.GothamBlack
		lvlPill.TextSize = 13
		lvlPill.TextColor3 = PALETTE.TextDark
		lvlPill.Text = "Lv." .. currentState.ManagerLevel
		addCorner(lvlPill, 8)
		addStroke(lvlPill, PALETTE.Outline, 1.5)
		lvlPill.Parent = balCard

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -180, 0, 24)
		titleLbl.Position = UDim2.fromOffset(78, 83)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 15
		titleLbl.TextColor3 = PALETTE.TextDark
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		titleLbl.Text = Localization.Get(currentLang, lvlDef.TitleKey)
		titleLbl.Parent = balCard

		local xpTxt = Instance.new("TextLabel")
		xpTxt.Size = UDim2.fromOffset(110, 22)
		xpTxt.AnchorPoint = Vector2.new(1, 0)
		xpTxt.Position = UDim2.new(1, -16, 0, 84)
		xpTxt.BackgroundTransparency = 1
		xpTxt.Font = Enum.Font.GothamBold
		xpTxt.TextSize = 12
		xpTxt.TextColor3 = Color3.fromHex("#C46D08")
		xpTxt.TextXAlignment = Enum.TextXAlignment.Right
		xpTxt.Text = string.format("%d / %d XP", currentState.XP, nextXp)
		xpTxt.Parent = balCard

		local xpBg = Instance.new("Frame")
		xpBg.Size = UDim2.new(1, -32, 0, 10)
		xpBg.Position = UDim2.fromOffset(16, 114)
		xpBg.BackgroundColor3 = PALETTE.CardSoft
		addCorner(xpBg, 5)
		xpBg.Parent = balCard

		local xpFill = Instance.new("Frame")
		xpFill.Size = UDim2.fromScale(xpPct, 1)
		xpFill.BackgroundColor3 = PALETTE.Gold
		addCorner(xpFill, 5)
		xpFill.Parent = xpBg

		-- 2) Dark Stage & Studio Hero Card (with REAL 3D Roblox Artist ViewportFrame!)
		local stageCard =
			makeCard(leftCol, "StageHeroCard", UDim2.new(1, 0, 0, 152), PALETTE.CardDark, 20)
		stageCard.LayoutOrder = 2

		local stageCelebId = currentState.ActiveStageCeleb
		local stageDef = if stageCelebId then CelebConfig.ById[stageCelebId] else nil
		local stageOwned = if stageCelebId then currentState.OwnedCelebs[stageCelebId] else nil

		if stageDef and stageOwned then
			local _, clone = makeArtistViewport(
				stageCard,
				stageDef.Id,
				UDim2.fromOffset(74, 74),
				Color3.fromHex("#D6ECFF")
			)
			local vp = stageCard:FindFirstChild("ArtistViewport_" .. stageDef.Id)
			if vp and vp:IsA("GuiObject") then
				vp.Position = UDim2.fromOffset(16, 16)
			end
			heroClone = clone

			local liveLbl = Instance.new("TextLabel")
			liveLbl.Size = UDim2.fromOffset(140, 18)
			liveLbl.Position = UDim2.fromOffset(104, 18)
			liveLbl.BackgroundTransparency = 1
			liveLbl.Font = Enum.Font.GothamBlack
			liveLbl.TextSize = 11
			liveLbl.TextColor3 = PALETTE.Green
			liveLbl.TextXAlignment = Enum.TextXAlignment.Left
			liveLbl.Text = if currentLang == "RU" then "● НА СЦЕНЕ" else "● ON STAGE"
			liveLbl.Parent = stageCard

			local heroName = Instance.new("TextLabel")
			heroName.Size = UDim2.new(1, -240, 0, 26)
			heroName.Position = UDim2.fromOffset(104, 36)
			heroName.BackgroundTransparency = 1
			heroName.Font = Enum.Font.GothamBlack
			heroName.TextSize = 20
			heroName.TextColor3 = PALETTE.TextLight
			heroName.TextXAlignment = Enum.TextXAlignment.Left
			heroName.TextTruncate = Enum.TextTruncate.AtEnd
			heroName.Text = Localization.Get(currentLang, stageDef.NameKey)
			heroName.Parent = stageCard

			local heroStats = Instance.new("TextLabel")
			heroStats.Size = UDim2.new(1, -240, 0, 18)
			heroStats.Position = UDim2.fromOffset(104, 64)
			heroStats.BackgroundTransparency = 1
			heroStats.Font = Enum.Font.GothamMedium
			heroStats.TextSize = 12
			heroStats.TextColor3 = PALETTE.TextLightMuted
			heroStats.TextXAlignment = Enum.TextXAlignment.Left
			heroStats.Text = string.format(
				"%s %d/%d  •  %s %s",
				if currentLang == "RU" then "Треки" else "Tracks",
				stageOwned.TracksReleased,
				CelebConfig.MaxTracksPerCeleb,
				EconomyMath.formatNumber(stageOwned.Listeners),
				if currentLang == "RU" then "слушателей" else "fans"
			)
			heroStats.Parent = stageCard

			local cdLeft = math.max(0, (currentState.ConcertCooldownEndsAt or 0) - os.time())
			local activeNow = callbacks.IsConcertActive()
			local showBtnText = if activeNow
				then (if currentLang == "RU" then "Идёт шоу" else "Live now")
				elseif currentState.OnboardingStep < 4 or cdLeft <= 0 then (if currentLang
						== "RU"
					then "Готов к шоу"
					else "Start show")
				else string.format("CD %ds", cdLeft)
			local showBtnCol = if activeNow
				then PALETTE.Gold
				elseif currentState.OnboardingStep < 4 or cdLeft <= 0 then PALETTE.Green
				else PALETTE.Slate

			local showBtn = makePillBtn(
				stageCard,
				"HeroShowBtn",
				showBtnText,
				UDim2.fromOffset(118, 36),
				showBtnCol,
				Color3.new(1, 1, 1),
				10,
				function()
					callbacks.StartConcert()
				end
			)
			showBtn.AnchorPoint = Vector2.new(1, 0)
			showBtn.Position = UDim2.new(1, -16, 0, 34)
			addStroke(showBtn, PALETTE.Outline, 1.5)
		else
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.new(1, -32, 0, 74)
			emptyLbl.Position = UDim2.fromOffset(16, 14)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Font = Enum.Font.GothamBold
			emptyLbl.TextSize = 15
			emptyLbl.TextColor3 = PALETTE.TextLightMuted
			emptyLbl.Text = if currentLang == "RU"
				then "Сцена свободна — подпиши первого артиста!"
				else "Stage is empty — sign your first artist!"
			emptyLbl.Parent = stageCard
		end

		local sDiv = Instance.new("Frame")
		sDiv.Size = UDim2.new(1, -32, 0, 1)
		sDiv.Position = UDim2.fromOffset(16, 102)
		sDiv.BackgroundColor3 = Color3.fromHex("#2B384F")
		sDiv.BorderSizePixel = 0
		sDiv.Parent = stageCard

		local recDef, recOwned = findRecordingArtist(currentState)
		local recLbl = Instance.new("TextLabel")
		recLbl.Size = UDim2.new(1, -90, 0, 18)
		recLbl.Position = UDim2.fromOffset(16, 110)
		recLbl.BackgroundTransparency = 1
		recLbl.Font = Enum.Font.GothamMedium
		recLbl.TextSize = 12
		recLbl.TextColor3 = PALETTE.TextLightMuted
		recLbl.TextXAlignment = Enum.TextXAlignment.Left

		local recTime = Instance.new("TextLabel")
		recTime.Size = UDim2.fromOffset(60, 18)
		recTime.AnchorPoint = Vector2.new(1, 0)
		recTime.Position = UDim2.new(1, -16, 0, 110)
		recTime.BackgroundTransparency = 1
		recTime.Font = Enum.Font.GothamBold
		recTime.TextSize = 12
		recTime.TextColor3 = PALETTE.SkyTop
		recTime.TextXAlignment = Enum.TextXAlignment.Right

		local recPct = 0
		if recDef and recOwned and recOwned.StudioFinishTime then
			local rem = math.max(0, recOwned.StudioFinishTime - os.time())
			recPct = math.clamp(1 - rem / math.max(1, recDef.StudioDurationSec), 0.06, 1)
			recLbl.Text = string.format(
				"%s: %s (%d/%d)",
				if currentLang == "RU" then "Студия" else "Studio",
				Localization.Get(currentLang, recDef.NameKey),
				recOwned.TracksReleased + 1,
				CelebConfig.MaxTracksPerCeleb
			)
			recTime.Text = string.format("00:%02d", rem % 60)
		else
			recLbl.Text = if currentLang == "RU"
				then "Студия свободна — отправь артиста писать трек"
				else "Studio idle — send an artist to record"
			recTime.Text = "--:--"
		end
		recLbl.Parent = stageCard
		recTime.Parent = stageCard

		local sBg = Instance.new("Frame")
		sBg.Size = UDim2.new(1, -32, 0, 9)
		sBg.Position = UDim2.fromOffset(16, 133)
		sBg.BackgroundColor3 = Color3.fromHex("#0F1520")
		addCorner(sBg, 5)
		sBg.Parent = stageCard

		local sFill = Instance.new("Frame")
		sFill.Size = UDim2.fromScale(recPct, 1)
		sFill.BackgroundColor3 = PALETTE.Blue
		addCorner(sFill, 5)
		sFill.Parent = sBg

		-- 3) White Current Goal Card
		local goalCard =
			makeCard(leftCol, "GoalCard", UDim2.new(1, 0, 0, 114), PALETTE.CardWhite, 20)
		goalCard.LayoutOrder = 3

		local gSmall = Instance.new("TextLabel")
		gSmall.Size = UDim2.new(1, -32, 0, 16)
		gSmall.Position = UDim2.fromOffset(16, 12)
		gSmall.BackgroundTransparency = 1
		gSmall.Font = Enum.Font.GothamBold
		gSmall.TextSize = 11
		gSmall.TextColor3 = PALETTE.TextMuted
		gSmall.TextXAlignment = Enum.TextXAlignment.Left
		gSmall.Text = if currentLang == "RU" then "ТЕКУЩАЯ ЦЕЛЬ" else "CURRENT GOAL"
		gSmall.Parent = goalCard

		local gMain = Instance.new("TextLabel")
		gMain.Size = UDim2.new(1, -32, 0, 26)
		gMain.Position = UDim2.fromOffset(16, 30)
		gMain.BackgroundTransparency = 1
		gMain.Font = Enum.Font.GothamBlack
		gMain.TextSize = 17
		gMain.TextColor3 = PALETTE.TextDark
		gMain.TextXAlignment = Enum.TextXAlignment.Left
		gMain.TextTruncate = Enum.TextTruncate.AtEnd
		gMain.Parent = goalCard

		local chipsRow = Instance.new("Frame")
		chipsRow.Size = UDim2.new(1, -32, 0, 28)
		chipsRow.Position = UDim2.fromOffset(16, 68)
		chipsRow.BackgroundTransparency = 1
		chipsRow.Parent = goalCard

		local cLay = Instance.new("UIListLayout")
		cLay.FillDirection = Enum.FillDirection.Horizontal
		cLay.Padding = UDim.new(0, 6)
		cLay.Parent = chipsRow

		local nextArtist = findNextArtistToSign(currentState)
		if currentState.OnboardingStep < 4 then
			gMain.Text = OnboardingController.GetGoalText(currentState, currentLang)
			makeChip(
				chipsRow,
				(if currentLang == "RU" then "Шаг " else "Step ")
					.. (currentState.OnboardingStep + 1)
					.. "/4",
				PALETTE.AmberSoft,
				Color3.fromHex("#B45309"),
				PALETTE.Gold
			)
		elseif nextArtist then
			gMain.Text = (if currentLang == "RU" then "Подпиши " else "Sign ")
				.. Localization.Get(currentLang, nextArtist.NameKey)
			local lvOk = currentState.ManagerLevel >= nextArtist.Requirements.ManagerLevel
			makeChip(
				chipsRow,
				"Lv." .. nextArtist.Requirements.ManagerLevel .. (if lvOk then " ✓" else ""),
				if lvOk then PALETTE.GreenSoft else Color3.fromHex("#FEE2E2"),
				if lvOk then PALETTE.Green else PALETTE.Alert,
				if lvOk then PALETTE.Green else PALETTE.Alert
			)
			for _, uId in UpgradeConfig.Order do
				local req = (nextArtist.Requirements :: any)[uId]
				if req then
					local ok = currentState.Upgrades[uId] >= req
					local shortName = if uId == "Stage"
						then (if currentLang == "RU" then "Сцена" else "Stage")
						elseif uId == "LightsFX" then (if currentLang == "RU"
							then "Свет"
							else "Lights")
						elseif uId == "MicSound" then (if currentLang == "RU"
							then "Звук"
							else "Sound")
						elseif uId == "Promo" then (if currentLang == "RU"
							then "Промо"
							else "Promo")
						else (if currentLang == "RU" then "Тачки" else "Cars")
					makeChip(
						chipsRow,
						shortName .. " " .. req .. (if ok then " ✓" else ""),
						if ok then PALETTE.GreenSoft else Color3.fromHex("#FEE2E2"),
						if ok then PALETTE.Green else PALETTE.Alert,
						if ok then PALETTE.Green else PALETTE.Alert
					)
				end
			end
			makeChip(
				chipsRow,
				"$" .. EconomyMath.formatNumber(nextArtist.ContractPrice),
				PALETTE.AmberSoft,
				Color3.fromHex("#B45309"),
				PALETTE.Gold
			)
		else
			gMain.Text = Localization.Get(currentLang, "GOAL_ALL_DONE")
			makeChip(chipsRow, "5/5 ✓", PALETTE.GreenSoft, PALETTE.Green, PALETTE.Green)
		end

		-- ===== Right column (44%): 3x2 Glossy App Grid + Venue Summary =====
		local rightCol = Instance.new("Frame")
		rightCol.Name = "RightCol"
		rightCol.Size = UDim2.new(0.46, -4, 1, 0)
		rightCol.AnchorPoint = Vector2.new(1, 0)
		rightCol.Position = UDim2.fromScale(1, 0)
		rightCol.BackgroundTransparency = 1
		rightCol.Parent = contentArea

		local gridFrame = Instance.new("Frame")
		gridFrame.Name = "AppGrid"
		gridFrame.Size = UDim2.new(1, 0, 0, 294)
		gridFrame.Position = UDim2.fromOffset(0, 6)
		gridFrame.BackgroundTransparency = 1
		gridFrame.Parent = rightCol

		local gridLayout = Instance.new("UIGridLayout")
		gridLayout.CellSize = UDim2.new(0.30, 0, 0, 128)
		gridLayout.CellPadding = UDim2.new(0.045, 0, 0, 16)
		gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gridLayout.Parent = gridFrame

		local gridApps: { { Id: TabId, Icon: string, Top: Color3, Lip: Color3, Key: string } } = {
			{
				Id = "Artists",
				Icon = "🎤",
				Top = PALETTE.Blue,
				Lip = PALETTE.BlueLip,
				Key = "TAB_ARTISTS",
			},
			{
				Id = "Career",
				Icon = "🏆",
				Top = PALETTE.Gold,
				Lip = PALETTE.GoldLip,
				Key = "TAB_CAREER",
			},
			{
				Id = "Venue",
				Icon = "🏟",
				Top = PALETTE.Green,
				Lip = PALETTE.GreenLip,
				Key = "TAB_VENUE",
			},
			{
				Id = "Style",
				Icon = "🎨",
				Top = PALETTE.Orange,
				Lip = PALETTE.OrangeLip,
				Key = "TAB_STYLE",
			},
			{
				Id = "Shop",
				Icon = "🔒",
				Top = PALETTE.Red,
				Lip = PALETTE.RedLip,
				Key = "TAB_SHOP",
			},
			{
				Id = "Settings",
				Icon = "⚙",
				Top = PALETTE.Slate,
				Lip = PALETTE.SlateLip,
				Key = "BTN_SETTINGS",
			},
		}

		for order, app in gridApps do
			local slot = Instance.new("Frame")
			slot.LayoutOrder = order
			slot.BackgroundTransparency = 1
			slot.Parent = gridFrame

			local iconBtn = makeGlossyIconBtn(
				slot,
				"App_" .. app.Id,
				app.Icon,
				UDim2.fromOffset(88, 88),
				app.Top,
				app.Lip,
				Color3.new(1, 1, 1),
				22,
				function()
					selectTab(app.Id, true)
				end
			)
			iconBtn.AnchorPoint = Vector2.new(0.5, 0)
			iconBtn.Position = UDim2.new(0.5, 0, 0, 2)
			local face = iconBtn:FindFirstChild("Face")
			local iconLbl = face and face:FindFirstChildOfClass("TextLabel")
			if iconLbl then
				iconLbl.TextSize = 38
			end

			if app.Id == "Career" then
				local cnt = countClaimableLevels(currentState)
				local badge = Instance.new("TextLabel")
				badge.Size = UDim2.fromOffset(26, 26)
				badge.AnchorPoint = Vector2.new(0.5, 0.5)
				badge.Position = UDim2.new(1, -6, 0, 6)
				badge.BackgroundColor3 = PALETTE.Alert
				badge.Font = Enum.Font.GothamBlack
				badge.TextSize = 12
				badge.TextColor3 = Color3.new(1, 1, 1)
				badge.Text = tostring(cnt)
				badge.Visible = cnt > 0
				badge.ZIndex = 10
				addCorner(badge, 13)
				addStroke(badge, PALETTE.Outline, 2)
				badge.Parent = iconBtn
				gridCareerBadge = badge
			end

			local cap = Instance.new("TextLabel")
			cap.Size = UDim2.new(1, 0, 0, 24)
			cap.AnchorPoint = Vector2.new(0.5, 1)
			cap.Position = UDim2.new(0.5, 0, 1, -4)
			cap.BackgroundColor3 = Color3.fromHex("#224982")
			cap.BackgroundTransparency = 0.25
			cap.Font = Enum.Font.GothamBold
			cap.TextSize = 12
			cap.TextColor3 = PALETTE.TextLight
			cap.Text = Localization.Get(currentLang, app.Key)
			addCorner(cap, 12)
			cap.Parent = slot
		end

		-- Venue Levels Summary Card
		local vCard =
			makeCard(rightCol, "VenueSummary", UDim2.new(1, 0, 0, 114), PALETTE.CardWhite, 20)
		vCard.AnchorPoint = Vector2.new(0, 1)
		vCard.Position = UDim2.new(0, 0, 1, -2)

		local vHdr = Instance.new("TextLabel")
		vHdr.Size = UDim2.new(1, -110, 0, 20)
		vHdr.Position = UDim2.fromOffset(16, 12)
		vHdr.BackgroundTransparency = 1
		vHdr.Font = Enum.Font.GothamBold
		vHdr.TextSize = 11
		vHdr.TextColor3 = PALETTE.TextMuted
		vHdr.TextXAlignment = Enum.TextXAlignment.Left
		vHdr.Text = if currentLang == "RU"
			then "ПЛОЩАДКА • УРОВНИ"
			else "VENUE • LEVELS"
		vHdr.Parent = vCard

		local openVenueBtn = makePillBtn(
			vCard,
			"OpenVenueLink",
			if currentLang == "RU" then "Открыть →" else "Open →",
			UDim2.fromOffset(88, 22),
			Color3.new(1, 1, 1),
			PALETTE.Blue,
			6,
			function()
				selectTab("Venue", true)
			end
		)
		openVenueBtn.AnchorPoint = Vector2.new(1, 0)
		openVenueBtn.Position = UDim2.new(1, -12, 0, 11)
		openVenueBtn.BackgroundTransparency = 1

		local tiles = Instance.new("Frame")
		tiles.Size = UDim2.new(1, -28, 0, 62)
		tiles.Position = UDim2.fromOffset(14, 38)
		tiles.BackgroundTransparency = 1
		tiles.Parent = vCard

		local tLay = Instance.new("UIListLayout")
		tLay.FillDirection = Enum.FillDirection.Horizontal
		tLay.Padding = UDim.new(0, 6)
		tLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
		tLay.SortOrder = Enum.SortOrder.LayoutOrder
		tLay.Parent = tiles

		local summaryItems = {
			{ Id = "Stage", Ru = "Сцена", En = "Stage" },
			{ Id = "MicSound", Ru = "Звук", En = "Sound" },
			{ Id = "LightsFX", Ru = "Свет", En = "Lights" },
			{ Id = "Cars", Ru = "Тачки", En = "Cars" },
		}
		for i, si in summaryItems do
			local tile = Instance.new("Frame")
			tile.LayoutOrder = i
			tile.Size = UDim2.new(0.24, -2, 1, 0)
			tile.BackgroundColor3 = PALETTE.CardSoft
			addCorner(tile, 12)
			addStroke(tile, Color3.fromHex("#CBD5E1"), 1.2)
			tile.Parent = tiles

			local tName = Instance.new("TextLabel")
			tName.Size = UDim2.new(1, -4, 0, 20)
			tName.Position = UDim2.fromOffset(2, 10)
			tName.BackgroundTransparency = 1
			tName.Font = Enum.Font.GothamMedium
			tName.TextSize = 11
			tName.TextColor3 = PALETTE.TextMuted
			tName.Text = if currentLang == "RU" then si.Ru else si.En
			tName.Parent = tile

			local lvl = currentState.Upgrades[si.Id] or 0
			local tVal = Instance.new("TextLabel")
			tVal.Size = UDim2.new(1, -4, 0, 24)
			tVal.Position = UDim2.fromOffset(2, 30)
			tVal.BackgroundTransparency = 1
			tVal.Font = Enum.Font.GothamBlack
			tVal.TextSize = 16
			tVal.TextColor3 = if lvl > 0 then PALETTE.TextDark else PALETTE.TextMuted
			tVal.Text = "Lv." .. lvl
			tVal.Parent = tile
		end
	end

	local function makeSubPage(titleText: string): ScrollingFrame
		local hdr =
			makeCard(contentArea, "SubHeader", UDim2.new(1, 0, 0, 48), PALETTE.CardWhite, 16)
		local backBtn = makePillBtn(
			hdr,
			"BackHome",
			"← " .. (if currentLang == "RU" then "Главная" else "Home"),
			UDim2.fromOffset(102, 32),
			PALETTE.CardSoft,
			PALETTE.TextDark,
			10,
			function()
				selectTab("Home", true)
			end
		)
		backBtn.Position = UDim2.fromOffset(10, 8)
		addStroke(backBtn, Color3.fromHex("#CBD5E1"), 1.2)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -240, 1, 0)
		title.Position = UDim2.fromOffset(126, 0)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 18
		title.TextColor3 = PALETTE.TextDark
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Text = titleText
		title.Parent = hdr

		local cashMini = Instance.new("TextLabel")
		cashMini.Size = UDim2.fromOffset(120, 30)
		cashMini.AnchorPoint = Vector2.new(1, 0.5)
		cashMini.Position = UDim2.new(1, -12, 0.5, 0)
		cashMini.BackgroundColor3 = PALETTE.GreenSoft
		cashMini.Font = Enum.Font.GothamBlack
		cashMini.TextSize = 13
		cashMini.TextColor3 = PALETTE.Green
		cashMini.Text = "$" .. EconomyMath.formatNumber(currentState.Cash)
		addCorner(cashMini, 10)
		cashMini.Parent = hdr

		local scroll = Instance.new("ScrollingFrame")
		scroll.Name = "TabScroll"
		scroll.Size = UDim2.new(1, 0, 1, -60)
		scroll.Position = UDim2.fromOffset(0, 58)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 6
		scroll.ScrollBarImageColor3 = Color3.new(1, 1, 1)
		scroll.CanvasSize = UDim2.fromOffset(0, 0)
		scroll.Parent = contentArea

		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 10)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
		lay.Parent = scroll

		local pad = Instance.new("UIPadding")
		pad.PaddingBottom = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 6)
		pad.Parent = scroll

		lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			scroll.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 18)
		end)

		return scroll
	end

	local function buildArtists()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_ARTISTS"))
		for order, celeb in CelebConfig.List do
			local owned = currentState.OwnedCelebs[celeb.Id]
			local isLive = owned and owned.State == "OnStage"
			local roleCol = ROLE_COLOR[celeb.Role] or PALETTE.Blue
			local roleBg = ROLE_BG[celeb.Role] or PALETTE.CardSoft

			local card = makeCard(
				scroll,
				"Artist_" .. celeb.Id,
				UDim2.new(1, -4, 0, 106),
				if owned then PALETTE.CardWhite else PALETTE.CardSoft,
				18
			)
			card.LayoutOrder = order
			if isLive then
				addStroke(card, PALETTE.Green, 3)
			end

			-- Real 3D Roblox model of THIS artist inside ViewportFrame!
			local vp = makeArtistViewport(
				card,
				celeb.Id,
				UDim2.fromOffset(78, 78),
				if owned then Color3.fromHex("#DBEAFE") else Color3.fromHex("#E2E8F0")
			)
			vp.Position = UDim2.fromOffset(14, 14)

			if isLive then
				local liveTag = Instance.new("TextLabel")
				liveTag.Size = UDim2.fromOffset(50, 18)
				liveTag.AnchorPoint = Vector2.new(0.5, 1)
				liveTag.Position = UDim2.new(0.5, 0, 1, -2)
				liveTag.BackgroundColor3 = PALETTE.Green
				liveTag.Font = Enum.Font.GothamBlack
				liveTag.TextSize = 10
				liveTag.TextColor3 = Color3.new(1, 1, 1)
				liveTag.Text = "● LIVE"
				liveTag.ZIndex = 3
				addCorner(liveTag, 9)
				liveTag.Parent = vp
			end

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -390, 0, 24)
			nameLbl.Position = UDim2.fromOffset(106, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.TextSize = 18
			nameLbl.TextColor3 = PALETTE.TextDark
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = Localization.Get(currentLang, celeb.NameKey)
			nameLbl.Parent = card

			local rolePill = Instance.new("TextLabel")
			rolePill.Size = UDim2.fromOffset(0, 22)
			rolePill.AutomaticSize = Enum.AutomaticSize.X
			rolePill.Position = UDim2.fromOffset(106, 40)
			rolePill.BackgroundColor3 = roleBg
			rolePill.Font = Enum.Font.GothamBold
			rolePill.TextSize = 11
			rolePill.TextColor3 = roleCol
			rolePill.Text = "  " .. Localization.Get(currentLang, "ROLE_" .. celeb.Role) .. "  "
			addCorner(rolePill, 8)
			rolePill.Parent = card

			if owned then
				local metaLbl = Instance.new("TextLabel")
				metaLbl.Size = UDim2.fromOffset(220, 20)
				metaLbl.Position = UDim2.fromOffset(106, 68)
				metaLbl.BackgroundTransparency = 1
				metaLbl.Font = Enum.Font.GothamMedium
				metaLbl.TextSize = 12
				metaLbl.TextColor3 = PALETTE.TextMuted
				metaLbl.TextXAlignment = Enum.TextXAlignment.Left
				metaLbl.Text = string.format(
					"%s %d/%d  •  %s %s",
					if currentLang == "RU" then "Треки" else "Tracks",
					owned.TracksReleased,
					CelebConfig.MaxTracksPerCeleb,
					EconomyMath.formatNumber(owned.Listeners),
					if currentLang == "RU" then "фан." else "fans"
				)
				metaLbl.Parent = card

				local segWrap = Instance.new("Frame")
				segWrap.Size = UDim2.fromOffset(260, 44)
				segWrap.AnchorPoint = Vector2.new(1, 0.5)
				segWrap.Position = UDim2.new(1, -14, 0.5, 0)
				segWrap.BackgroundColor3 = PALETTE.CardSoft
				addCorner(segWrap, 12)
				addStroke(segWrap, Color3.fromHex("#CBD5E1"), 1.5)
				segWrap.Parent = card

				local segLay = Instance.new("UIListLayout")
				segLay.FillDirection = Enum.FillDirection.Horizontal
				segLay.SortOrder = Enum.SortOrder.LayoutOrder
				segLay.Padding = UDim.new(0, 3)
				segLay.Parent = segWrap

				local segPad = Instance.new("UIPadding")
				segPad.PaddingTop = UDim.new(0, 3)
				segPad.PaddingBottom = UDim.new(0, 3)
				segPad.PaddingLeft = UDim.new(0, 3)
				segPad.PaddingRight = UDim.new(0, 3)
				segPad.Parent = segWrap

				local stateBtns = {
					{ Id = "OnStage", Key = "BTN_STATE_STAGE", Col = PALETTE.Green },
					{ Id = "Ads", Key = "BTN_STATE_ADS", Col = PALETTE.Blue },
					{ Id = "Studio", Key = "BTN_STATE_STUDIO", Col = PALETTE.Cyan },
				}
				for idx, sb in stateBtns do
					local act = owned.State == sb.Id
					local btn = makePillBtn(
						segWrap,
						celeb.Id .. "_" .. sb.Id,
						Localization.Get(currentLang, sb.Key),
						UDim2.new(0.333, -2, 1, 0),
						if act then sb.Col else Color3.new(1, 1, 1),
						if act then Color3.new(1, 1, 1) else PALETTE.TextMuted,
						9,
						function()
							callbacks.SetCelebState(celeb.Id, sb.Id)
						end
					)
					btn.LayoutOrder = idx
				end
			else
				local chipRow = Instance.new("Frame")
				chipRow.Size = UDim2.new(1, -290, 0, 26)
				chipRow.Position = UDim2.fromOffset(106, 68)
				chipRow.BackgroundTransparency = 1
				chipRow.Parent = card

				local cLay = Instance.new("UIListLayout")
				cLay.FillDirection = Enum.FillDirection.Horizontal
				cLay.Padding = UDim.new(0, 5)
				cLay.Parent = chipRow

				local allOk = currentState.ManagerLevel >= celeb.Requirements.ManagerLevel
				makeChip(
					chipRow,
					"Lv." .. celeb.Requirements.ManagerLevel .. (if allOk then " ✓" else ""),
					if allOk then PALETTE.GreenSoft else Color3.fromHex("#FEE2E2"),
					if allOk then PALETTE.Green else PALETTE.Alert,
					if allOk then PALETTE.Green else PALETTE.Alert
				)
				for _, uId in UpgradeConfig.Order do
					local req = (celeb.Requirements :: any)[uId]
					if req then
						local ok = currentState.Upgrades[uId] >= req
						if not ok then
							allOk = false
						end
						makeChip(
							chipRow,
							uId .. " " .. req .. (if ok then " ✓" else ""),
							if ok then PALETTE.GreenSoft else Color3.fromHex("#FEE2E2"),
							if ok then PALETTE.Green else PALETTE.Alert,
							if ok then PALETTE.Green else PALETTE.Alert
						)
					end
				end

				local canBuy = allOk and currentState.Cash >= celeb.ContractPrice
				local signBtn = makePillBtn(
					card,
					"Sign_" .. celeb.Id,
					string.format(
						"%s\n$%s",
						Localization.Get(currentLang, "BTN_SIGN"),
						EconomyMath.formatNumber(celeb.ContractPrice)
					),
					UDim2.fromOffset(154, 50),
					if canBuy then PALETTE.Green else Color3.fromHex("#CBD5E1"),
					if canBuy then Color3.new(1, 1, 1) else PALETTE.TextMuted,
					12,
					function()
						if allOk then
							callbacks.SignCeleb(celeb.Id)
						end
					end
				)
				signBtn.AnchorPoint = Vector2.new(1, 0.5)
				signBtn.Position = UDim2.new(1, -14, 0.5, 0)
				addStroke(signBtn, PALETTE.Outline, 1.5, if canBuy then 0 else 0.5)
			end
		end
	end

	local function buildCareer()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_CAREER"))
		for order, lvlDef in LevelConfig.List do
			local unlocked = currentState.ManagerLevel >= lvlDef.Level
			local claimed = currentState.ClaimedLevels[tostring(lvlDef.Level)] == true
			local card = makeCard(
				scroll,
				"LvlCard_" .. lvlDef.Level,
				UDim2.new(1, -4, 0, 68),
				if unlocked then PALETTE.CardWhite else PALETTE.CardSoft,
				16
			)
			card.LayoutOrder = order

			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.fromOffset(58, 42)
			pill.Position = UDim2.fromOffset(12, 13)
			pill.BackgroundColor3 = if unlocked then PALETTE.Gold else Color3.fromHex("#CBD5E1")
			pill.Font = Enum.Font.GothamBlack
			pill.TextSize = 15
			pill.TextColor3 = if unlocked then PALETTE.TextDark else PALETTE.TextMuted
			pill.Text = "Lv." .. lvlDef.Level
			addCorner(pill, 10)
			addStroke(pill, PALETTE.Outline, 1.5, if unlocked then 0 else 0.4)
			pill.Parent = card

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -240, 0, 24)
			nameLbl.Position = UDim2.fromOffset(82, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 16
			nameLbl.TextColor3 = PALETTE.TextDark
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = Localization.Get(currentLang, lvlDef.TitleKey)
			nameLbl.Parent = card

			local rewLbl = Instance.new("TextLabel")
			rewLbl.Size = UDim2.new(1, -240, 0, 20)
			rewLbl.Position = UDim2.fromOffset(82, 36)
			rewLbl.BackgroundTransparency = 1
			rewLbl.Font = Enum.Font.GothamMedium
			rewLbl.TextSize = 12
			rewLbl.TextColor3 = PALETTE.Green
			rewLbl.TextXAlignment = Enum.TextXAlignment.Left
			rewLbl.Text = string.format(
				"+$%s  •  +%d%% Global",
				EconomyMath.formatNumber(lvlDef.CashReward),
				math.floor(lvlDef.GlobalBonus * 100 + 0.5)
			)
			rewLbl.Parent = card

			local btn = makePillBtn(
				card,
				"Lvl_" .. lvlDef.Level,
				if claimed
					then Localization.Get(currentLang, "BTN_CLAIMED")
					elseif unlocked then Localization.Get(currentLang, "BTN_CLAIM")
					else string.format("%d XP", lvlDef.XpRequired),
				UDim2.fromOffset(136, 42),
				if claimed
					then Color3.fromHex("#E2E8F0")
					elseif unlocked then PALETTE.Gold
					else Color3.fromHex("#CBD5E1"),
				if unlocked and not claimed then PALETTE.TextDark else PALETTE.TextMuted,
				11,
				function()
					if unlocked and not claimed then
						callbacks.ClaimLevelReward(lvlDef.Level)
					end
				end
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -12, 0.5, 0)
			addStroke(btn, PALETTE.Outline, 1.5, if unlocked and not claimed then 0 else 0.55)
		end
	end

	local function buildVenue()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_VENUE"))
		for order, upgradeId in UpgradeConfig.Order do
			local def = UpgradeConfig.ById[upgradeId]
			local cur = currentState.Upgrades[upgradeId]
			local isMax = cur >= def.MaxLevel
			local price = if isMax then 0 else def.Prices[cur + 1]
			local canAfford = (not isMax) and currentState.Cash >= price

			local card = makeCard(
				scroll,
				"UpgCard_" .. upgradeId,
				UDim2.new(1, -4, 0, 72),
				PALETTE.CardWhite,
				16
			)
			card.LayoutOrder = order

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -210, 0, 24)
			nameLbl.Position = UDim2.fromOffset(16, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.TextSize = 16
			nameLbl.TextColor3 = PALETTE.TextDark
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = Localization.Get(currentLang, def.NameKey)
			nameLbl.Parent = card

			local dots = Instance.new("Frame")
			dots.Size = UDim2.fromOffset(200, 14)
			dots.Position = UDim2.fromOffset(16, 42)
			dots.BackgroundTransparency = 1
			dots.Parent = card
			local dLay = Instance.new("UIListLayout")
			dLay.FillDirection = Enum.FillDirection.Horizontal
			dLay.Padding = UDim.new(0, 6)
			dLay.Parent = dots
			for l = 1, def.MaxLevel do
				local dot = Instance.new("Frame")
				dot.Size = UDim2.fromOffset(26, 9)
				dot.BackgroundColor3 = if l <= cur then PALETTE.Green else Color3.fromHex("#E2E8F0")
				addCorner(dot, 4)
				dot.Parent = dots
			end

			local btn = makePillBtn(
				card,
				"Upg_" .. upgradeId,
				if isMax
					then "MAX"
					else string.format(
						"%d→%d  •  $%s",
						cur,
						cur + 1,
						EconomyMath.formatNumber(price)
					),
				UDim2.fromOffset(166, 44),
				if isMax
					then PALETTE.Gold
					elseif canAfford then PALETTE.Green
					else Color3.fromHex("#CBD5E1"),
				if isMax
					then PALETTE.TextDark
					elseif canAfford then Color3.new(1, 1, 1)
					else PALETTE.TextMuted,
				12,
				function()
					if not isMax then
						callbacks.BuyUpgrade(upgradeId)
					end
				end
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -12, 0.5, 0)
			addStroke(btn, PALETTE.Outline, 1.5, if isMax or canAfford then 0 else 0.55)
		end

		local prCard =
			makeCard(scroll, "PrBoostCard", UDim2.new(1, -4, 0, 74), Color3.fromHex("#E0F2FE"), 16)
		prCard.LayoutOrder = 99
		local prTitle = Instance.new("TextLabel")
		prTitle.Size = UDim2.new(1, -210, 0, 24)
		prTitle.Position = UDim2.fromOffset(16, 14)
		prTitle.BackgroundTransparency = 1
		prTitle.Font = Enum.Font.GothamBlack
		prTitle.TextSize = 16
		prTitle.TextColor3 = Color3.fromHex("#0369A1")
		prTitle.TextXAlignment = Enum.TextXAlignment.Left
		prTitle.Text = "📣 " .. Localization.Get(currentLang, "BTN_PR_BOOST")
		prTitle.Parent = prCard

		local prSub = Instance.new("TextLabel")
		prSub.Size = UDim2.new(1, -210, 0, 20)
		prSub.Position = UDim2.fromOffset(16, 40)
		prSub.BackgroundTransparency = 1
		prSub.Font = Enum.Font.GothamBold
		prSub.TextSize = 12
		prSub.TextColor3 = PALETTE.TextMuted
		prSub.TextXAlignment = Enum.TextXAlignment.Left
		prSub.Text = string.format(
			"+%d XP  •  +%d 👥",
			EconomyConfig.PrBoostXpReward,
			EconomyConfig.PrBoostListenersReward
		)
		prSub.Parent = prCard

		local prCost = currentState.PrBoostCost or 500
		local prBtn = makePillBtn(
			prCard,
			"PrBoost",
			"$" .. EconomyMath.formatNumber(prCost),
			UDim2.fromOffset(166, 46),
			if currentState.Cash >= prCost then PALETTE.Blue else Color3.fromHex("#CBD5E1"),
			if currentState.Cash >= prCost then Color3.new(1, 1, 1) else PALETTE.TextMuted,
			12,
			function()
				callbacks.BuyPrBoost()
			end
		)
		prBtn.AnchorPoint = Vector2.new(1, 0.5)
		prBtn.Position = UDim2.new(1, -12, 0.5, 0)
		addStroke(prBtn, PALETTE.Outline, 1.5, if currentState.Cash >= prCost then 0 else 0.55)
	end

	local function buildStyle()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_STYLE"))
		local ord = 1
		for presetId, def in CustomizationConfig.ColorPresets do
			if not def.RequiresVip then
				local active = currentState.Customization.ColorPreset == presetId
				local col = Color3.fromRGB(def.Color[1], def.Color[2], def.Color[3])
				local row = makeCard(
					scroll,
					"Style_" .. presetId,
					UDim2.new(1, -4, 0, 56),
					PALETTE.CardWhite,
					14
				)
				row.LayoutOrder = ord
				ord += 1
				local swatch = Instance.new("Frame")
				swatch.Size = UDim2.fromOffset(36, 36)
				swatch.Position = UDim2.fromOffset(12, 10)
				swatch.BackgroundColor3 = col
				addCorner(swatch, 10)
				addStroke(swatch, PALETTE.Outline, 1.5)
				swatch.Parent = row

				local b = makePillBtn(
					row,
					"Color_" .. presetId,
					(if active then "✓ " else "") .. presetId,
					UDim2.fromOffset(156, 38),
					if active then col else PALETTE.CardSoft,
					if active then Color3.new(1, 1, 1) else PALETTE.TextDark,
					10,
					function()
						callbacks.SetCustomization(presetId, currentState.Customization.ThemeId)
					end
				)
				b.AnchorPoint = Vector2.new(1, 0.5)
				b.Position = UDim2.new(1, -12, 0.5, 0)
			end
		end
		for themeId, tdef in CustomizationConfig.Themes do
			local ok = currentState.ManagerLevel >= tdef.RequiredLevel
			local active = currentState.Customization.ThemeId == themeId
			local b = makePillBtn(
				scroll,
				"Theme_" .. themeId,
				string.format(
					"%s%s  (Lv.%d)",
					if active then "✓ " else "",
					Localization.Get(currentLang, "THEME_" .. themeId),
					tdef.RequiredLevel
				),
				UDim2.new(1, -4, 0, 50),
				if active then PALETTE.Blue elseif ok then PALETTE.CardWhite else PALETTE.CardSoft,
				if active then Color3.new(1, 1, 1) else PALETTE.TextDark,
				14,
				function()
					callbacks.SetCustomization(currentState.Customization.ColorPreset, themeId)
				end
			)
			b.LayoutOrder = ord
			ord += 1
			addStroke(b, PALETTE.Outline, 2)
		end
	end

	local function buildShop()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_SHOP"))
		local note = makeCard(scroll, "ShopNote", UDim2.new(1, -4, 0, 52), PALETTE.AmberSoft, 14)
		note.LayoutOrder = 1
		local nl = Instance.new("TextLabel")
		nl.Size = UDim2.new(1, -24, 1, -8)
		nl.Position = UDim2.fromOffset(12, 4)
		nl.BackgroundTransparency = 1
		nl.Font = Enum.Font.GothamBold
		nl.TextSize = 12
		nl.TextColor3 = Color3.fromHex("#92400E")
		nl.TextWrapped = true
		nl.Text = Localization.Get(currentLang, "SHOP_NOTE")
		nl.Parent = note

		local ord = 2
		local secPasses = Instance.new("TextLabel")
		secPasses.LayoutOrder = ord
		ord += 1
		secPasses.Size = UDim2.new(1, -8, 0, 22)
		secPasses.BackgroundTransparency = 1
		secPasses.Font = Enum.Font.GothamBlack
		secPasses.TextSize = 12
		secPasses.TextColor3 = PALETTE.TextLight
		secPasses.TextXAlignment = Enum.TextXAlignment.Left
		secPasses.Text = Localization.Get(currentLang, "SHOP_SECTION_PASSES")
		secPasses.Parent = scroll

		for _, key in MonetizationConfig.GamePassOrder do
			local pass = MonetizationConfig.GamePasses[key]
			if pass then
				local card = makeCard(
					scroll,
					"ShopPass_" .. pass.Key,
					UDim2.new(1, -4, 0, 68),
					PALETTE.CardWhite,
					16
				)
				card.LayoutOrder = ord
				ord += 1

				local tierCol = if pass.Tier == "Impulse"
					then PALETTE.Green
					elseif pass.Tier == "Anchor" then PALETTE.Red
					else PALETTE.Blue
				local stripe = Instance.new("Frame")
				stripe.Size = UDim2.new(0, 5, 1, -16)
				stripe.Position = UDim2.fromOffset(8, 8)
				stripe.BackgroundColor3 = tierCol
				stripe.BorderSizePixel = 0
				addCorner(stripe, 3)
				stripe.Parent = card

				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.new(1, -180, 0, 24)
				titleLbl.Position = UDim2.fromOffset(22, 11)
				titleLbl.BackgroundTransparency = 1
				titleLbl.Font = Enum.Font.GothamBlack
				titleLbl.TextSize = 15
				titleLbl.TextColor3 = PALETTE.TextDark
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				titleLbl.Text = Localization.Get(currentLang, pass.TitleKey)
				titleLbl.Parent = card

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -180, 0, 22)
				descLbl.Position = UDim2.fromOffset(22, 36)
				descLbl.BackgroundTransparency = 1
				descLbl.Font = Enum.Font.GothamMedium
				descLbl.TextSize = 11
				descLbl.TextColor3 = PALETTE.TextMuted
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.TextTruncate = Enum.TextTruncate.AtEnd
				descLbl.Text = Localization.Get(currentLang, pass.DescKey)
				descLbl.Parent = card

				local btn = makePillBtn(
					card,
					"BuyPass_" .. pass.Key,
					pass.FallbackRobux .. " R$",
					UDim2.fromOffset(124, 42),
					PALETTE.Gold,
					PALETTE.TextDark,
					11,
					function()
						callbacks.ShopNote()
					end
				)
				btn.AnchorPoint = Vector2.new(1, 0.5)
				btn.Position = UDim2.new(1, -12, 0.5, 0)
				addStroke(btn, PALETTE.Outline, 1.5)
			end
		end

		local secBoosts = Instance.new("TextLabel")
		secBoosts.LayoutOrder = ord
		ord += 1
		secBoosts.Size = UDim2.new(1, -8, 0, 22)
		secBoosts.BackgroundTransparency = 1
		secBoosts.Font = Enum.Font.GothamBlack
		secBoosts.TextSize = 12
		secBoosts.TextColor3 = PALETTE.TextLight
		secBoosts.TextXAlignment = Enum.TextXAlignment.Left
		secBoosts.Text = Localization.Get(currentLang, "SHOP_SECTION_BOOSTS")
		secBoosts.Parent = scroll

		for _, key in MonetizationConfig.DevProductOrder do
			local prod = MonetizationConfig.DevProducts[key]
			if prod then
				local card = makeCard(
					scroll,
					"ShopProd_" .. prod.Key,
					UDim2.new(1, -4, 0, 64),
					Color3.fromHex("#E0F2FE"),
					16
				)
				card.LayoutOrder = ord
				ord += 1

				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.new(1, -180, 0, 22)
				titleLbl.Position = UDim2.fromOffset(16, 10)
				titleLbl.BackgroundTransparency = 1
				titleLbl.Font = Enum.Font.GothamBlack
				titleLbl.TextSize = 15
				titleLbl.TextColor3 = Color3.fromHex("#0369A1")
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				titleLbl.Text = Localization.Get(currentLang, prod.TitleKey)
				titleLbl.Parent = card

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -180, 0, 20)
				descLbl.Position = UDim2.fromOffset(16, 34)
				descLbl.BackgroundTransparency = 1
				descLbl.Font = Enum.Font.GothamMedium
				descLbl.TextSize = 11
				descLbl.TextColor3 = PALETTE.TextMuted
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.TextTruncate = Enum.TextTruncate.AtEnd
				descLbl.Text = Localization.Get(currentLang, prod.DescKey)
				descLbl.Parent = card

				local btn = makePillBtn(
					card,
					"BuyProd_" .. prod.Key,
					prod.FallbackRobux .. " R$",
					UDim2.fromOffset(124, 40),
					PALETTE.Blue,
					Color3.new(1, 1, 1),
					11,
					function()
						callbacks.ShopNote()
					end
				)
				btn.AnchorPoint = Vector2.new(1, 0.5)
				btn.Position = UDim2.new(1, -12, 0.5, 0)
				addStroke(btn, PALETTE.Outline, 1.5)
			end
		end
	end

	local function buildSettings()
		local scroll = makeSubPage(Localization.Get(currentLang, "BTN_SETTINGS"))
		local rows = {
			{
				Name = "SetLang",
				Label = if currentLang == "RU" then "Язык интерфейса" else "Language",
				Btn = currentLang,
				Col = PALETTE.Blue,
				Fn = callbacks.ToggleLanguage,
			},
			{
				Name = "SetMusic",
				Label = if currentLang == "RU"
					then "Громкость музыки"
					else "Music Volume",
				Btn = math.floor(currentState.Settings.MusicVolume * 100 + 0.5) .. "%",
				Col = PALETTE.Green,
				Fn = callbacks.StepMusicVolume,
			},
			{
				Name = "SetSfx",
				Label = if currentLang == "RU" then "Громкость SFX" else "SFX Volume",
				Btn = math.floor(currentState.Settings.SfxVolume * 100 + 0.5) .. "%",
				Col = PALETTE.Cyan,
				Fn = callbacks.StepSfxVolume,
			},
			{
				Name = "SetMute",
				Label = if currentLang == "RU" then "Звук" else "Audio",
				Btn = if callbacks.IsMuted()
					then (if currentLang == "RU" then "Выкл." else "Muted")
					else (if currentLang == "RU" then "Вкл." else "On"),
				Col = if callbacks.IsMuted() then PALETTE.Red else PALETTE.Slate,
				Fn = callbacks.ToggleMute,
			},
		}
		for ord, r in rows do
			local card = makeCard(scroll, r.Name, UDim2.new(1, -4, 0, 64), PALETTE.CardWhite, 16)
			card.LayoutOrder = ord
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -190, 1, 0)
			lbl.Position = UDim2.fromOffset(18, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 15
			lbl.TextColor3 = PALETTE.TextDark
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = r.Label
			lbl.Parent = card

			local btn = makePillBtn(
				card,
				r.Name .. "_Btn",
				r.Btn,
				UDim2.fromOffset(136, 42),
				r.Col,
				Color3.new(1, 1, 1),
				11,
				r.Fn
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -12, 0.5, 0)
			addStroke(btn, PALETTE.Outline, 1.5)
		end
	end

	selectTab = function(tab: TabId, animate: boolean?)
		selectedTab = tab
		if not currentState then
			return
		end
		clearContent()
		moveDockIndicator(tab)

		local cnt = countClaimableLevels(currentState)
		if dockCareerBadge then
			dockCareerBadge.Visible = cnt > 0
			dockCareerBadge.Text = tostring(cnt)
		end

		if tab == "Home" then
			buildHome()
		elseif tab == "Artists" then
			buildArtists()
		elseif tab == "Career" then
			buildCareer()
		elseif tab == "Venue" then
			buildVenue()
		elseif tab == "Style" then
			buildStyle()
		elseif tab == "Shop" then
			buildShop()
		elseif tab == "Settings" then
			buildSettings()
		end

		if gridCareerBadge then
			gridCareerBadge.Visible = cnt > 0
			gridCareerBadge.Text = tostring(cnt)
		end

		if animate then
			contentArea.Position = UDim2.fromOffset(96, 48)
			TweenService:Create(
				contentArea,
				TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(96, 38) }
			):Play()
		end
	end

	-- Populate Left Vertical Pill Dock
	for idx, item in dockItems do
		local b = makeGlossyIconBtn(
			dock,
			"Dock_" .. item.Id,
			item.Icon,
			UDim2.fromOffset(48, 48),
			item.Top,
			item.Lip,
			if item.Id == "Home" then PALETTE.Blue else Color3.new(1, 1, 1),
			14,
			function()
				selectTab(item.Id, true)
			end
		)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, 2, 0, 12 + (idx - 1) * 58)
		local f = b:FindFirstChild("Face")
		local l = f and f:FindFirstChildOfClass("TextLabel")
		if l then
			l.TextSize = 22
		end

		if item.Id == "Career" then
			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.fromOffset(18, 18)
			badge.AnchorPoint = Vector2.new(0.5, 0.5)
			badge.Position = UDim2.new(1, -2, 0, 2)
			badge.BackgroundColor3 = PALETTE.Alert
			badge.Font = Enum.Font.GothamBlack
			badge.TextSize = 10
			badge.TextColor3 = Color3.new(1, 1, 1)
			badge.Text = "1"
			badge.Visible = false
			badge.ZIndex = 12
			addCorner(badge, 9)
			addStroke(badge, PALETTE.Outline, 1.5)
			badge.Parent = b
			dockCareerBadge = badge
		end
	end

	local function setOpen(open: boolean)
		if isOpen == open then
			return
		end
		isOpen = open
		if open then
			root.Visible = true
			rootScale.Scale = 0.92
			TweenService:Create(
				rootScale,
				TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			selectTab(selectedTab, true)
		else
			local tw = TweenService:Create(
				rootScale,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Scale = 0.93 }
			)
			tw:Play()
			tw.Completed:Once(function()
				if not isOpen then
					root.Visible = false
				end
			end)
		end
	end

	closeBtn.Activated:Connect(function()
		setOpen(false)
	end)

	-- Subtle live clock + gentle breathing rotation on the 3D hero artist inside Home card
	task.spawn(function()
		while root.Parent do
			task.wait(0.05)
			if isOpen then
				clockLbl.Text = os.date("%H:%M")
					.. "  •  "
					.. (if currentLang == "RU" then "Селеба Сити" else "Celeba City")
				local hc = heroClone
				if hc and hc.Parent then
					local yaw = math.sin(os.clock() * 1.4) * math.rad(14)
					hc:PivotTo(CFrame.Angles(0, yaw, 0))
				end
			end
		end
	end)

	return {
		Root = root,
		Toggle = function()
			setOpen(not isOpen)
		end,
		SetOpen = setOpen,
		IsOpen = function()
			return isOpen
		end,
		UpdateState = function(state: any, lang: Localization.Lang)
			currentState = state
			currentLang = lang
			langPill.Text = lang
			local cnt = countClaimableLevels(state)
			if dockCareerBadge then
				dockCareerBadge.Visible = cnt > 0
				dockCareerBadge.Text = tostring(cnt)
			end
			if isOpen then
				selectTab(selectedTab, false)
			end
		end,
	}
end

return TabletUI
