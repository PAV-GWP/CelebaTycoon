--!strict

-- Landscape iPad-style Tablet UI for CelebaTycoon (1024x600 design ratio).
-- Design palette & component architecture follow the user's Figma spec,
-- adapted with interaction patterns from 21ar/open-ui (Spotify #2026228531, Duolingo #2766983301):
-- persistent bezel/header/dock anchor, animated active-tab indicator pill, spring press feedback,
-- smooth progress fills, and rapid-tap resilience.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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

export type TabId = "Artists" | "Career" | "Venue" | "Style" | "Shop"

export type Callbacks = {
	SignCeleb: (celebId: string) -> (),
	SetCelebState: (celebId: string, state: string) -> (),
	BuyUpgrade: (upgradeId: string) -> (),
	BuyPrBoost: () -> (),
	ClaimLevelReward: (level: number) -> (),
	SetCustomization: (presetId: string, themeId: string) -> (),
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
	Bezel = Color3.fromHex("#0E101A"),
	BezelStroke = Color3.fromHex("#2B304D"),
	ScreenTop = Color3.fromHex("#161829"),
	ScreenBottom = Color3.fromHex("#1E1B33"),
	Dock = Color3.fromHex("#121423"),
	Card = Color3.fromHex("#22253D"),
	CardLocked = Color3.fromHex("#1A1C2E"),
	Primary = Color3.fromHex("#5B74FF"),
	Money = Color3.fromHex("#2FD178"),
	Gold = Color3.fromHex("#F5A623"),
	ConcertPink = Color3.fromHex("#FF4D8D"),
	StudioCyan = Color3.fromHex("#29C7E5"),
	AlertRed = Color3.fromHex("#FF5757"),
	TextPrimary = Color3.fromHex("#F4F6FF"),
	TextSecondary = Color3.fromHex("#9EA5C9"),
	MutedBtn = Color3.fromHex("#2F3452"),
}

local ARTIST_AVATAR_STYLE: { [string]: { Icon: string, Bg: Color3 } } = {
	twelve_twelve = { Icon = "🎸", Bg = Color3.fromHex("#2D3B6E") },
	gloom_lord = { Icon = "⚡", Bg = Color3.fromHex("#3D2658") },
	crazy_k1d = { Icon = "🎤", Bg = Color3.fromHex("#6E2842") },
	igor_kryp = { Icon = "🎧", Bg = Color3.fromHex("#214D63") },
	bratan = { Icon = "👑", Bg = Color3.fromHex("#59421E") },
}

local ROLE_META: { [string]: { Color: Color3, RuBonus: string, EnBonus: string } } = {
	Streaming = {
		Color = PALETTE.Primary,
		RuBonus = "+30% доход с рекламы",
		EnBonus = "+30% ad passive",
	},
	Concert = {
		Color = PALETTE.ConcertPink,
		RuBonus = "+25% выплата с концерта",
		EnBonus = "+25% concert payout",
	},
	Studio = {
		Color = PALETTE.StudioCyan,
		RuBonus = "-25% время записи, +30% фанов",
		EnBonus = "-25% studio time, +30% fans",
	},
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

-- Open UI spring press feedback (Spotify/Duolingo tactile button feel)
local function attachPressFeedback(btn: GuiButton)
	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = btn
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(
			scale,
			TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = 0.95 }
		):Play()
	end)
	local function restore()
		TweenService:Create(
			scale,
			TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end
	btn.MouseButton1Up:Connect(restore)
	btn.MouseLeave:Connect(restore)
end

local function makeButton(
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
	attachPressFeedback(btn)
	btn.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		onClick()
	end)
	btn.Parent = parent
	return btn
end

local function makeChip(parent: Instance, text: string, ok: boolean): Frame
	local chip = Instance.new("Frame")
	chip.Size = UDim2.fromOffset(0, 22)
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.BackgroundColor3 = if ok then Color3.fromHex("#19382C") else Color3.fromHex("#3A2029")
	addCorner(chip, 11)
	addStroke(chip, if ok then PALETTE.Money else PALETTE.AlertRed, 1, 0.45)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = chip

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromOffset(0, 22)
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextColor3 = if ok then PALETTE.Money else PALETTE.AlertRed
	lbl.Text = (if ok then "✓ " else "🔒 ") .. text
	lbl.Parent = chip

	chip.Parent = parent
	return chip
end

local function makeRoleBadge(parent: Instance, role: string, lang: Localization.Lang): Frame
	local meta = ROLE_META[role] or ROLE_META.Streaming
	local badge = Instance.new("Frame")
	badge.Size = UDim2.fromOffset(0, 22)
	badge.AutomaticSize = Enum.AutomaticSize.X
	badge.BackgroundColor3 = meta.Color
	badge.BackgroundTransparency = 0.80
	addCorner(badge, 11)
	addStroke(badge, meta.Color, 1, 0.3)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = badge

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromOffset(0, 22)
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextColor3 = meta.Color
	lbl.Text = Localization.Get(lang, "ROLE_" .. role)
	lbl.Parent = badge

	badge.Parent = parent
	return badge
end

local function hasClaimableLevel(state: any): boolean
	for _, lvlDef in LevelConfig.List do
		if
			state.ManagerLevel >= lvlDef.Level and not state.ClaimedLevels[tostring(lvlDef.Level)]
		then
			return true
		end
	end
	return false
end

function TabletUI.Create(screenGui: ScreenGui, callbacks: Callbacks): TabletHandle
	local isOpen = false
	local selectedTab: TabId = "Artists"
	local currentState: any = nil
	local currentLang: Localization.Lang = "RU"
	local liveBadgeLabels: { TextLabel } = {}

	-- Outer dark iPad-style bezel (1024x600 aspect)
	local bezel = Instance.new("Frame")
	bezel.Name = "CelebaTablet"
	bezel.Size = UDim2.fromScale(0.75, 0.76)
	bezel.AnchorPoint = Vector2.new(0.5, 0.5)
	bezel.Position = UDim2.fromScale(0.5, 0.53)
	bezel.BackgroundColor3 = PALETTE.Bezel
	bezel.Visible = false
	bezel.ClipsDescendants = true
	bezel.Parent = screenGui
	addCorner(bezel, 24)
	addStroke(bezel, PALETTE.BezelStroke, 2, 0.1)

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1024 / 600
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = bezel

	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(480, 280)
	sizeLimit.MaxSize = Vector2.new(1024, 600)
	sizeLimit.Parent = bezel

	local bezelScale = Instance.new("UIScale")
	bezelScale.Scale = 1
	bezelScale.Parent = bezel

	-- Inner screen with vertical gradient (#161829 -> #1E1B33)
	local screen = Instance.new("Frame")
	screen.Name = "Screen"
	screen.Size = UDim2.new(1, -18, 1, -18)
	screen.Position = UDim2.fromOffset(9, 9)
	screen.BackgroundColor3 = Color3.new(1, 1, 1)
	screen.ClipsDescendants = true
	screen.Parent = bezel
	addCorner(screen, 16)

	local bgGrad = Instance.new("UIGradient")
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PALETTE.ScreenTop),
		ColorSequenceKeypoint.new(1, PALETTE.ScreenBottom),
	})
	bgGrad.Rotation = 90
	bgGrad.Parent = screen

	-- ===== Thin Status Bar (top 22px) =====
	local statusBar = Instance.new("Frame")
	statusBar.Name = "StatusBar"
	statusBar.Size = UDim2.new(1, 0, 0, 22)
	statusBar.BackgroundColor3 = PALETTE.Dock
	statusBar.BorderSizePixel = 0
	statusBar.Parent = screen

	local clockLabel = Instance.new("TextLabel")
	clockLabel.Size = UDim2.fromOffset(100, 22)
	clockLabel.Position = UDim2.fromOffset(14, 0)
	clockLabel.BackgroundTransparency = 1
	clockLabel.Font = Enum.Font.GothamBold
	clockLabel.TextSize = 11
	clockLabel.TextColor3 = PALETTE.TextSecondary
	clockLabel.TextXAlignment = Enum.TextXAlignment.Left
	clockLabel.Text = "20:00  •  CelebaOS"
	clockLabel.Parent = statusBar

	local sysLabel = Instance.new("TextLabel")
	sysLabel.Size = UDim2.fromOffset(120, 22)
	sysLabel.AnchorPoint = Vector2.new(1, 0)
	sysLabel.Position = UDim2.new(1, -14, 0, 0)
	sysLabel.BackgroundTransparency = 1
	sysLabel.Font = Enum.Font.GothamBold
	sysLabel.TextSize = 11
	sysLabel.TextColor3 = PALETTE.TextSecondary
	sysLabel.TextXAlignment = Enum.TextXAlignment.Right
	sysLabel.Text = "📶  🔋 94%"
	sysLabel.Parent = statusBar

	-- ===== Left Vertical Icon Dock (78px wide) =====
	local dock = Instance.new("Frame")
	dock.Name = "IconDock"
	dock.Size = UDim2.new(0, 78, 1, -22)
	dock.Position = UDim2.fromOffset(0, 22)
	dock.BackgroundColor3 = PALETTE.Dock
	dock.BorderSizePixel = 0
	dock.Parent = screen

	-- Animated sliding active-tab indicator pill (Open UI persistent anchor pattern)
	local activePill = Instance.new("Frame")
	activePill.Name = "ActiveIndicator"
	activePill.Size = UDim2.fromOffset(4, 34)
	activePill.Position = UDim2.fromOffset(2, 18)
	activePill.BackgroundColor3 = PALETTE.Primary
	activePill.BorderSizePixel = 0
	activePill.ZIndex = 3
	addCorner(activePill, 2)
	activePill.Parent = dock

	local dockBorder = Instance.new("Frame")
	dockBorder.Size = UDim2.new(0, 1, 1, 0)
	dockBorder.AnchorPoint = Vector2.new(1, 0)
	dockBorder.Position = UDim2.fromScale(1, 0)
	dockBorder.BackgroundColor3 = PALETTE.BezelStroke
	dockBorder.BorderSizePixel = 0
	dockBorder.Parent = dock

	local tabDefs: { { Id: TabId, Icon: string, Key: string } } = {
		{ Id = "Artists", Icon = "🎤", Key = "TAB_ARTISTS" },
		{ Id = "Career", Icon = "🏆", Key = "TAB_CAREER" },
		{ Id = "Venue", Icon = "🏟", Key = "TAB_VENUE" },
		{ Id = "Style", Icon = "🎨", Key = "TAB_STYLE" },
		{ Id = "Shop", Icon = "🛒", Key = "TAB_SHOP" },
	}
	local tabBtns: { [TabId]: TextButton } = {}
	local careerDot: Frame? = nil

	-- ===== Shared Top Header =====
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, -78, 0, 58)
	header.Position = UDim2.fromOffset(78, 22)
	header.BackgroundTransparency = 1
	header.Parent = screen

	local headerLine = Instance.new("Frame")
	headerLine.Size = UDim2.new(1, -24, 0, 1)
	headerLine.Position = UDim2.new(0, 12, 1, -1)
	headerLine.BackgroundColor3 = PALETTE.BezelStroke
	headerLine.BorderSizePixel = 0
	headerLine.Parent = header

	-- Cash + Passive/s pill
	local cashPill = Instance.new("Frame")
	cashPill.Size = UDim2.fromOffset(186, 38)
	cashPill.Position = UDim2.fromOffset(14, 10)
	cashPill.BackgroundColor3 = PALETTE.Card
	cashPill.Parent = header
	addCorner(cashPill, 19)
	addStroke(cashPill, PALETTE.Money, 1.5, 0.55)

	local headerCashLbl = Instance.new("TextLabel")
	headerCashLbl.Size = UDim2.new(1, -20, 1, 0)
	headerCashLbl.Position = UDim2.fromOffset(10, 0)
	headerCashLbl.BackgroundTransparency = 1
	headerCashLbl.Font = Enum.Font.GothamBlack
	headerCashLbl.TextSize = 14
	headerCashLbl.TextColor3 = PALETTE.Money
	headerCashLbl.TextXAlignment = Enum.TextXAlignment.Left
	headerCashLbl.Text = "$0  (+0/s)"
	headerCashLbl.Parent = cashPill

	-- Manager Level + animated XP bar
	local lvlBox = Instance.new("Frame")
	lvlBox.Size = UDim2.new(1, -278, 0, 38)
	lvlBox.Position = UDim2.fromOffset(212, 10)
	lvlBox.BackgroundColor3 = PALETTE.Card
	lvlBox.Parent = header
	addCorner(lvlBox, 12)
	addStroke(lvlBox, PALETTE.BezelStroke, 1, 0.3)

	local headerLvlLbl = Instance.new("TextLabel")
	headerLvlLbl.Size = UDim2.new(1, -20, 0, 20)
	headerLvlLbl.Position = UDim2.fromOffset(10, 3)
	headerLvlLbl.BackgroundTransparency = 1
	headerLvlLbl.Font = Enum.Font.GothamBold
	headerLvlLbl.TextSize = 12
	headerLvlLbl.TextColor3 = PALETTE.TextPrimary
	headerLvlLbl.TextXAlignment = Enum.TextXAlignment.Left
	headerLvlLbl.TextTruncate = Enum.TextTruncate.AtEnd
	headerLvlLbl.Text = "Lv.1"
	headerLvlLbl.Parent = lvlBox

	local xpBg = Instance.new("Frame")
	xpBg.Size = UDim2.new(1, -20, 0, 7)
	xpBg.Position = UDim2.fromOffset(10, 26)
	xpBg.BackgroundColor3 = PALETTE.Bezel
	xpBg.Parent = lvlBox
	addCorner(xpBg, 4)

	local xpFill = Instance.new("Frame")
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.BackgroundColor3 = PALETTE.Gold
	xpFill.Parent = xpBg
	addCorner(xpFill, 4)

	-- Close X button (42x42 touch target, ASCII X for guaranteed Gotham rendering)
	local closeBtn = makeButton(
		header,
		"CloseTablet",
		"X",
		UDim2.fromOffset(42, 42),
		PALETTE.Card,
		PALETTE.TextPrimary,
		12,
		function()
			-- Forward declared below via bezel close
		end
	)
	closeBtn.Font = Enum.Font.GothamBlack
	closeBtn.TextSize = 18
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -12, 0.5, 0)
	addStroke(closeBtn, PALETTE.BezelStroke, 1.5, 0.25)

	-- ===== Content Pane (Scrollable, persistent anchor) =====
	local contentContainer = Instance.new("Frame")
	contentContainer.Name = "ContentContainer"
	contentContainer.Size = UDim2.new(1, -94, 1, -92)
	contentContainer.Position = UDim2.fromOffset(86, 86)
	contentContainer.BackgroundTransparency = 1
	contentContainer.ClipsDescendants = true
	contentContainer.Parent = screen

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "TabScroll"
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = PALETTE.Primary
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.Parent = contentContainer

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 10)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	listLayout.Parent = scroll

	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 6)
	listPad.PaddingBottom = UDim.new(0, 12)
	listPad.PaddingLeft = UDim.new(0, 6)
	listPad.PaddingRight = UDim.new(0, 10)
	listPad.Parent = scroll

	listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		scroll.CanvasSize = UDim2.fromOffset(0, listLayout.AbsoluteContentSize.Y + 18)
	end)

	local function clearScroll()
		table.clear(liveBadgeLabels)
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end

	local function moveActivePill(tabId: TabId)
		for idx, td in tabDefs do
			if td.Id == tabId then
				local targetY = 12 + (idx - 1) * 62 + 12
				TweenService:Create(
					activePill,
					TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
					{ Position = UDim2.fromOffset(2, targetY) }
				):Play()
				break
			end
		end
	end

	local function rebuildArtists()
		for order, celeb in CelebConfig.List do
			local owned = currentState.OwnedCelebs[celeb.Id]
			local avatarMeta = ARTIST_AVATAR_STYLE[celeb.Id]
				or { Icon = "🎤", Bg = Color3.fromHex("#2D3B6E") }
			local roleMeta = ROLE_META[celeb.Role] or ROLE_META.Streaming
			local isLive = owned and owned.State == "OnStage"

			local card = Instance.new("Frame")
			card.Name = "Artist_" .. celeb.Id
			card.LayoutOrder = order
			card.Size = UDim2.new(1, -4, 0, if owned then 116 else 108)
			card.BackgroundColor3 = if owned then PALETTE.Card else PALETTE.CardLocked
			addCorner(card, 14)
			addStroke(
				card,
				if isLive
					then PALETTE.ConcertPink
					elseif owned then roleMeta.Color
					else PALETTE.BezelStroke,
				if isLive then 2 else 1.2,
				if owned then 0.25 else 0.55
			)
			card.Parent = scroll

			-- Avatar tile (72x72)
			local av = Instance.new("Frame")
			av.Size = UDim2.fromOffset(72, 72)
			av.Position = UDim2.fromOffset(12, if owned then 22 else 18)
			av.BackgroundColor3 = avatarMeta.Bg
			addCorner(av, 14)
			addStroke(av, roleMeta.Color, 1.5, 0.35)
			av.Parent = card

			local avIcon = Instance.new("TextLabel")
			avIcon.Size = UDim2.fromScale(1, 1)
			avIcon.BackgroundTransparency = 1
			avIcon.TextSize = 30
			avIcon.Text = avatarMeta.Icon
			avIcon.Parent = av

			if isLive then
				local liveBadge = Instance.new("TextLabel")
				liveBadge.Name = "LiveTag"
				liveBadge.Size = UDim2.fromOffset(48, 18)
				liveBadge.AnchorPoint = Vector2.new(0.5, 1)
				liveBadge.Position = UDim2.new(0.5, 0, 1, 6)
				liveBadge.BackgroundColor3 = PALETTE.ConcertPink
				liveBadge.TextColor3 = PALETTE.TextPrimary
				liveBadge.Font = Enum.Font.GothamBlack
				liveBadge.TextSize = 10
				liveBadge.Text = "● LIVE"
				addCorner(liveBadge, 9)
				liveBadge.Parent = av
				table.insert(liveBadgeLabels, liveBadge)
			end

			-- Top row: Name + Role badge
			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.fromOffset(0, 24)
			nameLbl.AutomaticSize = Enum.AutomaticSize.X
			nameLbl.Position = UDim2.fromOffset(96, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.TextSize = 16
			nameLbl.TextColor3 = PALETTE.TextPrimary
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = Localization.Get(currentLang, celeb.NameKey)
			nameLbl.Parent = card

			local badgeRow = Instance.new("Frame")
			badgeRow.Size = UDim2.new(1, -112, 0, 24)
			badgeRow.Position = UDim2.fromOffset(96, 38)
			badgeRow.BackgroundTransparency = 1
			badgeRow.Parent = card

			local bLayout = Instance.new("UIListLayout")
			bLayout.FillDirection = Enum.FillDirection.Horizontal
			bLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			bLayout.Padding = UDim.new(0, 6)
			bLayout.Parent = badgeRow

			makeRoleBadge(badgeRow, celeb.Role, currentLang)

			if owned then
				local statsLbl = Instance.new("TextLabel")
				statsLbl.Size = UDim2.fromOffset(0, 22)
				statsLbl.AutomaticSize = Enum.AutomaticSize.X
				statsLbl.BackgroundTransparency = 1
				statsLbl.Font = Enum.Font.GothamMedium
				statsLbl.TextSize = 12
				statsLbl.TextColor3 = PALETTE.TextSecondary
				statsLbl.Text = string.format(
					"🎵 %d/%d   •   👥 %s",
					owned.TracksReleased,
					CelebConfig.MaxTracksPerCeleb,
					EconomyMath.formatNumber(owned.Listeners)
				)
				statsLbl.Parent = badgeRow

				-- Studio recording progress bar (shown when in Studio)
				if owned.State == "Studio" and owned.StudioFinishTime then
					local rem = math.max(0, owned.StudioFinishTime - os.time())
					local dur = math.max(1, celeb.StudioDurationSec)
					local prog = math.clamp(1 - rem / dur, 0.05, 1)
					local sBg = Instance.new("Frame")
					sBg.Size = UDim2.new(0.45, 0, 0, 8)
					sBg.Position = UDim2.fromOffset(96, 70)
					sBg.BackgroundColor3 = PALETTE.Bezel
					sBg.Parent = card
					addCorner(sBg, 4)

					local sFill = Instance.new("Frame")
					sFill.Size = UDim2.fromScale(prog, 1)
					sFill.BackgroundColor3 = PALETTE.StudioCyan
					sFill.Parent = sBg
					addCorner(sFill, 4)

					local remLbl = Instance.new("TextLabel")
					remLbl.Size = UDim2.fromOffset(80, 18)
					remLbl.Position = UDim2.fromOffset(96, 82)
					remLbl.BackgroundTransparency = 1
					remLbl.Font = Enum.Font.GothamBold
					remLbl.TextSize = 11
					remLbl.TextColor3 = PALETTE.StudioCyan
					remLbl.TextXAlignment = Enum.TextXAlignment.Left
					remLbl.Text = string.format("REC %ds", rem)
					remLbl.Parent = card
				else
					local bonusLbl = Instance.new("TextLabel")
					bonusLbl.Size = UDim2.new(0.45, 0, 0, 20)
					bonusLbl.Position = UDim2.fromOffset(96, 74)
					bonusLbl.BackgroundTransparency = 1
					bonusLbl.Font = Enum.Font.GothamMedium
					bonusLbl.TextSize = 11
					bonusLbl.TextColor3 = PALETTE.TextSecondary
					bonusLbl.TextXAlignment = Enum.TextXAlignment.Left
					bonusLbl.Text = if currentLang == "RU"
						then roleMeta.RuBonus
						else roleMeta.EnBonus
					bonusLbl.Parent = card
				end

				-- 3-way Segmented State Buttons (OnStage / Ads / Studio)
				local segWrap = Instance.new("Frame")
				segWrap.Size = UDim2.fromOffset(264, 44)
				segWrap.AnchorPoint = Vector2.new(1, 1)
				segWrap.Position = UDim2.new(1, -12, 1, -12)
				segWrap.BackgroundColor3 = PALETTE.Bezel
				segWrap.Parent = card
				addCorner(segWrap, 12)

				local segPad = Instance.new("UIPadding")
				segPad.PaddingTop = UDim.new(0, 3)
				segPad.PaddingBottom = UDim.new(0, 3)
				segPad.PaddingLeft = UDim.new(0, 3)
				segPad.PaddingRight = UDim.new(0, 3)
				segPad.Parent = segWrap

				local segLayout = Instance.new("UIListLayout")
				segLayout.FillDirection = Enum.FillDirection.Horizontal
				segLayout.SortOrder = Enum.SortOrder.LayoutOrder
				segLayout.Padding = UDim.new(0, 3)
				segLayout.Parent = segWrap

				local stateItems = {
					{ Id = "OnStage", Key = "BTN_STATE_STAGE", Col = PALETTE.ConcertPink },
					{ Id = "Ads", Key = "BTN_STATE_ADS", Col = PALETTE.Primary },
					{ Id = "Studio", Key = "BTN_STATE_STUDIO", Col = PALETTE.StudioCyan },
				}
				for orderIdx, item in stateItems do
					local active = owned.State == item.Id
					local segBtn = makeButton(
						segWrap,
						celeb.Id .. "_" .. item.Id,
						Localization.Get(currentLang, item.Key),
						UDim2.new(0.333, -2, 1, 0),
						if active then item.Col else Color3.fromHex("#1A1C2E"),
						if active then PALETTE.TextPrimary else PALETTE.TextSecondary,
						9,
						function()
							callbacks.SetCelebState(celeb.Id, item.Id)
						end
					)
					segBtn.LayoutOrder = orderIdx
				end
			else
				-- Unhired Artist: Requirement Chips + Sign Contract button
				local chipsRow = Instance.new("Frame")
				chipsRow.Size = UDim2.new(1, -280, 0, 26)
				chipsRow.Position = UDim2.fromOffset(96, 68)
				chipsRow.BackgroundTransparency = 1
				chipsRow.Parent = card

				local cLayout = Instance.new("UIListLayout")
				cLayout.FillDirection = Enum.FillDirection.Horizontal
				cLayout.Padding = UDim.new(0, 6)
				cLayout.Parent = chipsRow

				local lvlOk = currentState.ManagerLevel >= celeb.Requirements.ManagerLevel
				makeChip(chipsRow, "Lv." .. celeb.Requirements.ManagerLevel, lvlOk)

				local allReqOk = lvlOk
				for _, upgId in UpgradeConfig.Order do
					local req = (celeb.Requirements :: any)[upgId]
					if req then
						local ok = currentState.Upgrades[upgId] >= req
						if not ok then
							allReqOk = false
						end
						makeChip(chipsRow, upgId .. " " .. req, ok)
					end
				end

				local canAfford = allReqOk and currentState.Cash >= celeb.ContractPrice
				local signBtn = makeButton(
					card,
					"Sign_" .. celeb.Id,
					string.format(
						"%s\n$%s",
						Localization.Get(currentLang, "BTN_SIGN"),
						EconomyMath.formatNumber(celeb.ContractPrice)
					),
					UDim2.fromOffset(156, 48),
					if canAfford then PALETTE.Money else PALETTE.MutedBtn,
					if canAfford then PALETTE.Bezel else PALETTE.TextSecondary,
					12,
					function()
						if allReqOk then
							callbacks.SignCeleb(celeb.Id)
						end
					end
				)
				signBtn.AnchorPoint = Vector2.new(1, 0.5)
				signBtn.Position = UDim2.new(1, -12, 0.5, 0)
			end
		end
	end

	local function rebuildCareer()
		for order, lvlDef in LevelConfig.List do
			local unlocked = currentState.ManagerLevel >= lvlDef.Level
			local claimed = currentState.ClaimedLevels[tostring(lvlDef.Level)] == true

			local card = Instance.new("Frame")
			card.LayoutOrder = order
			card.Size = UDim2.new(1, -4, 0, 64)
			card.BackgroundColor3 = if unlocked then PALETTE.Card else PALETTE.CardLocked
			addCorner(card, 12)
			addStroke(
				card,
				if unlocked and not claimed then PALETTE.Gold else PALETTE.BezelStroke,
				if unlocked and not claimed then 1.8 else 1,
				if unlocked then 0.2 else 0.55
			)
			card.Parent = scroll

			local numPill = Instance.new("TextLabel")
			numPill.Size = UDim2.fromOffset(52, 40)
			numPill.Position = UDim2.fromOffset(12, 12)
			numPill.BackgroundColor3 = if unlocked then PALETTE.Gold else PALETTE.MutedBtn
			numPill.TextColor3 = if unlocked then PALETTE.Bezel else PALETTE.TextSecondary
			numPill.Font = Enum.Font.GothamBlack
			numPill.TextSize = 14
			numPill.Text = "Lv." .. lvlDef.Level
			addCorner(numPill, 10)
			numPill.Parent = card

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Size = UDim2.new(1, -240, 0, 24)
			titleLbl.Position = UDim2.fromOffset(76, 10)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.GothamBold
			titleLbl.TextSize = 15
			titleLbl.TextColor3 = PALETTE.TextPrimary
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.Text = Localization.Get(currentLang, lvlDef.TitleKey)
			titleLbl.Parent = card

			local rewardLbl = Instance.new("TextLabel")
			rewardLbl.Size = UDim2.new(1, -240, 0, 20)
			rewardLbl.Position = UDim2.fromOffset(76, 34)
			rewardLbl.BackgroundTransparency = 1
			rewardLbl.Font = Enum.Font.GothamMedium
			rewardLbl.TextSize = 12
			rewardLbl.TextColor3 = PALETTE.Money
			rewardLbl.TextXAlignment = Enum.TextXAlignment.Left
			rewardLbl.Text = string.format(
				"+$%s  •  +%d%% Global",
				EconomyMath.formatNumber(lvlDef.CashReward),
				math.floor(lvlDef.GlobalBonus * 100 + 0.5)
			)
			rewardLbl.Parent = card

			local btnText = if claimed
				then Localization.Get(currentLang, "BTN_CLAIMED")
				elseif unlocked then Localization.Get(currentLang, "BTN_CLAIM")
				else string.format("%d XP", lvlDef.XpRequired)
			local btnCol = if claimed
				then PALETTE.MutedBtn
				elseif unlocked then PALETTE.Gold
				else PALETTE.CardLocked
			local txtCol = if unlocked and not claimed then PALETTE.Bezel else PALETTE.TextSecondary

			local btn = makeButton(
				card,
				"Lvl_" .. lvlDef.Level,
				btnText,
				UDim2.fromOffset(132, 42),
				btnCol,
				txtCol,
				11,
				function()
					if unlocked and not claimed then
						callbacks.ClaimLevelReward(lvlDef.Level)
					end
				end
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -12, 0.5, 0)
		end
	end

	local function rebuildVenue()
		for order, upgradeId in UpgradeConfig.Order do
			local def = UpgradeConfig.ById[upgradeId]
			local cur = currentState.Upgrades[upgradeId]
			local isMax = cur >= def.MaxLevel
			local price = if isMax then 0 else def.Prices[cur + 1]
			local canAfford = (not isMax) and currentState.Cash >= price

			local card = Instance.new("Frame")
			card.LayoutOrder = order
			card.Size = UDim2.new(1, -4, 0, 68)
			card.BackgroundColor3 = PALETTE.Card
			addCorner(card, 12)
			addStroke(card, if isMax then PALETTE.Gold else PALETTE.BezelStroke, 1.2, 0.35)
			card.Parent = scroll

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -210, 0, 24)
			nameLbl.Position = UDim2.fromOffset(16, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 15
			nameLbl.TextColor3 = PALETTE.TextPrimary
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = Localization.Get(currentLang, def.NameKey)
			nameLbl.Parent = card

			-- Level step dots
			local dots = Instance.new("Frame")
			dots.Size = UDim2.fromOffset(160, 14)
			dots.Position = UDim2.fromOffset(16, 40)
			dots.BackgroundTransparency = 1
			dots.Parent = card

			local dLayout = Instance.new("UIListLayout")
			dLayout.FillDirection = Enum.FillDirection.Horizontal
			dLayout.Padding = UDim.new(0, 6)
			dLayout.Parent = dots

			for lvl = 1, def.MaxLevel do
				local dot = Instance.new("Frame")
				dot.Size = UDim2.fromOffset(22, 8)
				dot.BackgroundColor3 = if lvl <= cur then PALETTE.Money else PALETTE.Bezel
				addCorner(dot, 4)
				dot.Parent = dots
			end

			local btn = makeButton(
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
				if isMax then PALETTE.Gold elseif canAfford then PALETTE.Money else PALETTE.MutedBtn,
				if isMax or canAfford then PALETTE.Bezel else PALETTE.TextSecondary,
				11,
				function()
					if not isMax then
						callbacks.BuyUpgrade(upgradeId)
					end
				end
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -12, 0.5, 0)
		end

		-- PR Boost Card
		local prCard = Instance.new("Frame")
		prCard.LayoutOrder = 99
		prCard.Size = UDim2.new(1, -4, 0, 72)
		prCard.BackgroundColor3 = Color3.fromHex("#1F2F49")
		addCorner(prCard, 12)
		addStroke(prCard, PALETTE.StudioCyan, 1.5, 0.3)
		prCard.Parent = scroll

		local prTitle = Instance.new("TextLabel")
		prTitle.Size = UDim2.new(1, -210, 0, 24)
		prTitle.Position = UDim2.fromOffset(16, 12)
		prTitle.BackgroundTransparency = 1
		prTitle.Font = Enum.Font.GothamBlack
		prTitle.TextSize = 15
		prTitle.TextColor3 = PALETTE.StudioCyan
		prTitle.TextXAlignment = Enum.TextXAlignment.Left
		prTitle.Text = "📣 " .. Localization.Get(currentLang, "BTN_PR_BOOST")
		prTitle.Parent = prCard

		local prSub = Instance.new("TextLabel")
		prSub.Size = UDim2.new(1, -210, 0, 20)
		prSub.Position = UDim2.fromOffset(16, 38)
		prSub.BackgroundTransparency = 1
		prSub.Font = Enum.Font.GothamMedium
		prSub.TextSize = 12
		prSub.TextColor3 = PALETTE.TextSecondary
		prSub.TextXAlignment = Enum.TextXAlignment.Left
		prSub.Text = string.format(
			"+%d XP  •  +%d 👥",
			EconomyConfig.PrBoostXpReward,
			EconomyConfig.PrBoostListenersReward
		)
		prSub.Parent = prCard

		local prCost = currentState.PrBoostCost or 500
		local prBtn = makeButton(
			prCard,
			"PrBoost",
			"$" .. EconomyMath.formatNumber(prCost),
			UDim2.fromOffset(166, 46),
			if currentState.Cash >= prCost then PALETTE.StudioCyan else PALETTE.MutedBtn,
			if currentState.Cash >= prCost then PALETTE.Bezel else PALETTE.TextSecondary,
			12,
			function()
				callbacks.BuyPrBoost()
			end
		)
		prBtn.AnchorPoint = Vector2.new(1, 0.5)
		prBtn.Position = UDim2.new(1, -12, 0.5, 0)
	end

	local function rebuildStyle()
		local hdr1 = Instance.new("TextLabel")
		hdr1.Size = UDim2.new(1, -8, 0, 24)
		hdr1.BackgroundTransparency = 1
		hdr1.Font = Enum.Font.GothamBold
		hdr1.TextSize = 13
		hdr1.TextColor3 = PALETTE.TextSecondary
		hdr1.TextXAlignment = Enum.TextXAlignment.Left
		hdr1.Text = if currentLang == "RU" then "ЦВЕТ СЦЕНЫ" else "STAGE ACCENT"
		hdr1.Parent = scroll

		for presetId, def in CustomizationConfig.ColorPresets do
			if not def.RequiresVip then
				local active = currentState.Customization.ColorPreset == presetId
				local col = Color3.fromRGB(def.Color[1], def.Color[2], def.Color[3])
				local b = makeButton(
					scroll,
					"Color_" .. presetId,
					(if active then "✓ " else "") .. presetId,
					UDim2.new(1, -4, 0, 44),
					PALETTE.Card,
					PALETTE.TextPrimary,
					12,
					function()
						callbacks.SetCustomization(presetId, currentState.Customization.ThemeId)
					end
				)
				addStroke(b, col, if active then 2.5 else 1.2, if active then 0 else 0.4)
			end
		end

		local hdr2 = Instance.new("TextLabel")
		hdr2.Size = UDim2.new(1, -8, 0, 24)
		hdr2.BackgroundTransparency = 1
		hdr2.Font = Enum.Font.GothamBold
		hdr2.TextSize = 13
		hdr2.TextColor3 = PALETTE.TextSecondary
		hdr2.TextXAlignment = Enum.TextXAlignment.Left
		hdr2.Text = if currentLang == "RU" then "ТЕМА ПЛОЩАДКИ" else "VENUE THEME"
		hdr2.Parent = scroll

		for themeId, tdef in CustomizationConfig.Themes do
			local ok = currentState.ManagerLevel >= tdef.RequiredLevel
			local active = currentState.Customization.ThemeId == themeId
			local b = makeButton(
				scroll,
				"Theme_" .. themeId,
				string.format(
					"%s%s  (Lv.%d)",
					if active then "✓ " else "",
					Localization.Get(currentLang, "THEME_" .. themeId),
					tdef.RequiredLevel
				),
				UDim2.new(1, -4, 0, 44),
				if active then PALETTE.Primary elseif ok then PALETTE.Card else PALETTE.CardLocked,
				if ok then PALETTE.TextPrimary else PALETTE.TextSecondary,
				12,
				function()
					callbacks.SetCustomization(currentState.Customization.ColorPreset, themeId)
				end
			)
			addStroke(b, if active then PALETTE.TextPrimary else PALETTE.BezelStroke, 1, 0.4)
		end
	end

	local function rebuildShop()
		local note = Instance.new("TextLabel")
		note.Size = UDim2.new(1, -8, 0, 46)
		note.BackgroundTransparency = 1
		note.TextColor3 = PALETTE.TextSecondary
		note.Font = Enum.Font.GothamMedium
		note.TextSize = 13
		note.TextWrapped = true
		note.Text = Localization.Get(currentLang, "SHOP_NOTE")
		note.Parent = scroll

		for name, pass in
			MonetizationConfig.GamePasses :: {
				[string]: { read Id: number, read FallbackRobux: number },
			}
		do
			local card = Instance.new("Frame")
			card.Size = UDim2.new(1, -4, 0, 62)
			card.BackgroundColor3 = PALETTE.Card
			addCorner(card, 12)
			addStroke(card, PALETTE.Gold, 1.2, 0.5)
			card.Parent = scroll

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -170, 1, 0)
			lbl.Position = UDim2.fromOffset(16, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 15
			lbl.TextColor3 = PALETTE.TextPrimary
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = "⭐ " .. name
			lbl.Parent = card

			local btn = makeButton(
				card,
				"Shop_" .. name,
				string.format("%d R$", pass.FallbackRobux),
				UDim2.fromOffset(124, 40),
				PALETTE.Gold,
				PALETTE.Bezel,
				11,
				function()
					callbacks.ShopNote()
				end
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -12, 0.5, 0)
		end
	end

	local function rebuildContent(animate: boolean?)
		if not currentState then
			return
		end
		clearScroll()

		for _, td in tabDefs do
			local b = tabBtns[td.Id]
			local active = td.Id == selectedTab
			b.Text = td.Icon .. "\n" .. Localization.Get(currentLang, td.Key)
			b.BackgroundColor3 = if active then PALETTE.Card else Color3.fromHex("#121423")
			b.TextColor3 = if active then PALETTE.TextPrimary else PALETTE.TextSecondary
		end
		moveActivePill(selectedTab)

		if careerDot then
			careerDot.Visible = hasClaimableLevel(currentState)
		end

		if selectedTab == "Artists" then
			rebuildArtists()
		elseif selectedTab == "Career" then
			rebuildCareer()
		elseif selectedTab == "Venue" then
			rebuildVenue()
		elseif selectedTab == "Style" then
			rebuildStyle()
		elseif selectedTab == "Shop" then
			rebuildShop()
		end

		if animate then
			scroll.CanvasPosition = Vector2.new(0, 0)
			scroll.Position = UDim2.fromOffset(0, 12)
			TweenService:Create(
				scroll,
				TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(0, 0) }
			):Play()
		end
	end

	-- Populate Left Vertical Icon Dock
	for idx, td in tabDefs do
		local tb = makeButton(
			dock,
			"Tab_" .. td.Id,
			td.Icon .. "\n" .. Localization.Get(currentLang, td.Key),
			UDim2.new(1, -12, 0, 56),
			if td.Id == selectedTab then PALETTE.Card else PALETTE.Dock,
			if td.Id == selectedTab then PALETTE.TextPrimary else PALETTE.TextSecondary,
			12,
			function()
				if selectedTab ~= td.Id then
					selectedTab = td.Id
					rebuildContent(true)
				end
			end
		)
		tb.TextSize = 11
		tb.Position = UDim2.fromOffset(8, 12 + (idx - 1) * 62)
		tabBtns[td.Id] = tb

		if td.Id == "Career" then
			local dot = Instance.new("Frame")
			dot.Name = "NotifDot"
			dot.Size = UDim2.fromOffset(10, 10)
			dot.AnchorPoint = Vector2.new(1, 0)
			dot.Position = UDim2.new(1, -6, 0, 6)
			dot.BackgroundColor3 = PALETTE.AlertRed
			dot.Visible = false
			addCorner(dot, 5)
			dot.Parent = tb
			careerDot = dot
		end
	end

	local function setOpen(open: boolean)
		if isOpen == open then
			return
		end
		isOpen = open
		if open then
			bezel.Visible = true
			bezelScale.Scale = 0.93
			TweenService:Create(
				bezelScale,
				TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			rebuildContent(true)
		else
			local tw = TweenService:Create(
				bezelScale,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Scale = 0.94 }
			)
			tw:Play()
			tw.Completed:Once(function()
				if not isOpen then
					bezel.Visible = false
				end
			end)
		end
	end

	closeBtn.Activated:Connect(function()
		setOpen(false)
	end)

	-- Live clock + subtle breathing pulse on LIVE tags
	task.spawn(function()
		while bezel.Parent do
			task.wait(0.8)
			if isOpen then
				clockLabel.Text = os.date("%H:%M") .. "  •  CelebaOS"
				for _, lbl in liveBadgeLabels do
					if lbl.Parent then
						TweenService
							:Create(
								lbl,
								TweenInfo.new(
									0.45,
									Enum.EasingStyle.Sine,
									Enum.EasingDirection.InOut
								),
								{
									BackgroundTransparency = if lbl.BackgroundTransparency
											< 0.15
										then 0.35
										else 0,
								}
							)
							:Play()
					end
				end
			end
		end
	end)

	return {
		Root = bezel,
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

			headerCashLbl.Text = string.format(
				"$%s  (+%s/s)",
				EconomyMath.formatNumber(state.Cash),
				EconomyMath.formatNumber(state.PassivePerSec)
			)
			local lvlDef = LevelConfig.List[math.clamp(state.ManagerLevel, 1, LevelConfig.MaxLevel)]
			local nextXp = if state.ManagerLevel < LevelConfig.MaxLevel
				then LevelConfig.List[state.ManagerLevel + 1].XpRequired
				else math.max(1, state.XP)
			local prevXp = lvlDef.XpRequired
			local pct = if state.ManagerLevel >= LevelConfig.MaxLevel
				then 1
				else math.clamp((state.XP - prevXp) / math.max(1, nextXp - prevXp), 0, 1)
			headerLvlLbl.Text = string.format(
				"Lv.%d %s  •  %d/%d XP",
				state.ManagerLevel,
				Localization.Get(lang, lvlDef.TitleKey),
				state.XP,
				nextXp
			)
			TweenService:Create(
				xpFill,
				TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{ Size = UDim2.fromScale(pct, 1) }
			):Play()

			if careerDot then
				careerDot.Visible = hasClaimableLevel(state)
			end
			if isOpen then
				rebuildContent(false)
			end
		end,
	}
end

return TabletUI
