--!strict

-- Matte light tablet surfaces shared across all open tabs.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CelebConfig = require(Shared:WaitForChild("Config"):WaitForChild("CelebConfig"))
local CustomizationConfig =
	require(Shared:WaitForChild("Config"):WaitForChild("CustomizationConfig"))
local EconomyConfig = require(Shared:WaitForChild("Config"):WaitForChild("EconomyConfig"))
local FanCodexConfig = require(Shared:WaitForChild("Config"):WaitForChild("FanCodexConfig"))
local LevelConfig = require(Shared:WaitForChild("Config"):WaitForChild("LevelConfig"))
local CharacterFactory = require(Shared.Systems.CharacterFactory)
local Localization = require(Shared:WaitForChild("Config"):WaitForChild("Localization"))
local MonetizationConfig = require(Shared:WaitForChild("Config"):WaitForChild("MonetizationConfig"))
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("UpgradeConfig"))
local EconomyMath = require(Shared:WaitForChild("Math"):WaitForChild("EconomyMath"))

local AudioController = require(script.Parent.AudioController)
local MusicDashboard = require(script.Parent.MusicDashboard)

export type TabId =
	"Home"
	| "Artists"
	| "Career"
	| "Codex"
	| "Venue"
	| "Style"
	| "Shop"
	| "Settings"
	| "Music"

export type Callbacks = {
	MusicAction: (string, string, number) -> (),
	SignCeleb: (celebId: string) -> (),
	SetCelebState: (celebId: string, state: string) -> (),
	BuyUpgrade: (upgradeId: string) -> (),
	BuyPrBoost: () -> (),
	ClaimLevelReward: (level: number) -> (),
	ClaimCodexReward: (fanId: string) -> (),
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

local P = {
	Bezel = Color3.fromHex("#141C29"),
	BgTop = Color3.fromHex("#F1F4F7"),
	BgBottom = Color3.fromHex("#E7ECF2"),
	Surface = Color3.fromHex("#F8FAFC"),
	Soft = Color3.fromHex("#E5EAF1"),
	Hairline = Color3.fromHex("#D6DFE8"),
	Dark = Color3.fromHex("#141C29"),
	DarkMuted = Color3.fromHex("#253145"),

	Text = Color3.fromHex("#192436"),
	Muted = Color3.fromHex("#4F6174"),
	Light = Color3.fromHex("#F4F7FA"),
	LightMuted = Color3.fromHex("#BFCDDB"),

	Blue = Color3.fromHex("#2563EB"),
	BlueSoft = Color3.fromHex("#E0EBFD"),
	BlueText = Color3.fromHex("#19458D"),
	Green = Color3.fromHex("#08764B"),
	GreenSoft = Color3.fromHex("#DDF2E7"),
	GreenText = Color3.fromHex("#075D3D"),
	Amber = Color3.fromHex("#F59E0B"),
	AmberSoft = Color3.fromHex("#F6ECD4"),
	AmberText = Color3.fromHex("#72530D"),
	Orange = Color3.fromHex("#F97316"),
	Rose = Color3.fromHex("#E11D48"),
	RoseSoft = Color3.fromHex("#F8E4E9"),
	RoseText = Color3.fromHex("#914054"),
	Slate = Color3.fromHex("#475569"),
	Alert = Color3.fromHex("#EF4444"),
	Cyan = Color3.fromHex("#146586"),
	CyanSoft = Color3.fromHex("#DBEEF5"),
}

local ROLE_PILL: { [string]: { Bg: Color3, Fg: Color3 } } = {
	Streaming = { Bg = P.BlueSoft, Fg = P.BlueText },
	Concert = { Bg = P.RoseSoft, Fg = P.RoseText },
	Studio = { Bg = P.CyanSoft, Fg = P.Cyan },
}

local VenueView = require(script.Parent.VenueView)
local TabletUI = {}

local function rc(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function st(parent: GuiObject, color: Color3, thickness: number, transparency: number?)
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
			{ Scale = 0.96 }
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

local function makeSurface(
	parent: Instance,
	name: string,
	size: UDim2,
	color: Color3,
	radius: number,
	borderCol: Color3?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	rc(f, radius)
	st(f, borderCol or P.Hairline, 1)
	f.Parent = parent
	return f
end

local function makeBtn(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	bg: Color3,
	fg: Color3,
	radius: number,
	onClick: () -> ()
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.BackgroundColor3 = bg
	b.TextColor3 = fg
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextWrapped = true
	b.AutoButtonColor = false
	b.Text = text
	rc(b, radius)
	attachSpring(b)
	b.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		onClick()
	end)
	b.Parent = parent
	return b
end

local function makeChip(parent: Instance, text: string, bg: Color3, fg: Color3): Frame
	local chip = Instance.new("Frame")
	chip.Size = UDim2.fromOffset(0, 24)
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.BackgroundColor3 = bg
	rc(chip, 12)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 9)
	pad.PaddingRight = UDim.new(0, 9)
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

-- Real 3D Roblox artist model rendered cleanly inside a soft ViewportFrame
local function makeArtistViewport(
	parent: Instance,
	celebId: string,
	size: UDim2,
	bgColor: Color3,
	radius: number,
	portrait: boolean?
): (ViewportFrame, Model?)
	local vf = Instance.new("ViewportFrame")
	vf.Name = "ArtistViewport_" .. celebId
	vf.Size = size
	vf.BackgroundColor3 = bgColor
	vf.Ambient = Color3.fromRGB(220, 228, 244)
	vf.LightColor = Color3.fromRGB(255, 252, 248)
	vf.LightDirection = Vector3.new(-0.7, -0.7, -1.0)
	vf.BorderSizePixel = 0
	rc(vf, radius)
	st(vf, P.Hairline, 1)
	vf.Parent = parent

	local plot = findOwnedPlot()
	local stageArtists = plot and plot:FindFirstChild("StageArtists")
	local src = stageArtists and stageArtists:FindFirstChild("Artist_" .. celebId)
	if src and src:IsA("Model") then
		local wm = Instance.new("WorldModel")
		wm.Parent = vf

		local clone = src:Clone()
		CharacterFactory.SetModelVisible(clone, true)
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				d.Anchored = true
			end
		end
		clone:PivotTo(CFrame.new(0, 0, 0))
		clone.Parent = wm

		local cf, sz = clone:GetBoundingBox()
		local head = clone:FindFirstChild("Head")
		local center = if portrait
				and head
				and head:IsA("BasePart")
			then head.Position - Vector3.new(0, 0.22, 0)
			else cf.Position + Vector3.new(0, sz.Y * 0.11, 0)
		local look = if clone.PrimaryPart
			then clone.PrimaryPart.CFrame.LookVector
			else Vector3.new(0, 0, 1)
		local camDist = if portrait then math.max(sz.Y * 0.68, 2.8) else math.max(sz.Y * 1.55, 6.2)
		local camPos = center
			+ look * camDist
			+ (if portrait then Vector3.new(0.20, 0.16, 0) else Vector3.new(0.4, 0.3, 0))

		local cam = Instance.new("Camera")
		cam.FieldOfView = 34
		cam.CFrame = CFrame.lookAt(camPos, center)
		cam.Parent = vf
		vf.CurrentCamera = cam

		return vf, clone
	end

	local fallback = Instance.new("TextLabel")
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.BackgroundTransparency = 1
	fallback.Font = Enum.Font.GothamBlack
	fallback.TextSize = 22
	fallback.TextColor3 = P.Muted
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

local function countOwnedArtists(state: any): number
	local n = 0
	for _, celeb in CelebConfig.List do
		if state.OwnedCelebs[celeb.Id] then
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

	-- Sleek dark iPad bezel (1024x600 aspect)
	local root = Instance.new("Frame")
	root.Name = "CelebaTablet"
	root.Size = UDim2.fromScale(0.78, 0.80)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.52)
	root.BackgroundColor3 = P.Bezel
	root.Visible = false
	root.Parent = screenGui
	rc(root, 26)
	st(root, Color3.fromHex("#526276"), 1.5, 0.35)

	local compact = false
	local layoutKey = ""
	local refreshLayout: (() -> ())? = nil
	local function fit()
		local camera = Workspace.CurrentCamera
		local guiSize = screenGui.AbsoluteSize
		local size = if guiSize.X > 10
			then guiSize
			else (if camera then camera.ViewportSize else Vector2.new(1024, 600))
		local previousKey = layoutKey
		compact = size.Y < 650 or size.X < 1080
		root.Size = if compact then UDim2.new(1, -12, 1, -10) else UDim2.fromOffset(1024, 632)
		root.Position = UDim2.fromScale(0.5, 0.5)
		layoutKey = (if compact then "compact" else "desktop")
			.. (if size.X < 520 then "2" elseif size.X < 805 then "3" else "5")
		if previousKey ~= layoutKey and refreshLayout then
			task.defer(refreshLayout)
		end
	end
	fit()
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	root.ZIndex = 10
	root.Active = true
	local rootScale = Instance.new("UIScale")
	rootScale.Scale = 1
	rootScale.Parent = root

	-- Airy pastel-mist inner screen
	local screen = Instance.new("Frame")
	screen.Name = "Screen"
	screen.Size = UDim2.new(1, -16, 1, -16)
	screen.Position = UDim2.fromOffset(8, 8)
	screen.BackgroundColor3 = Color3.new(1, 1, 1)
	screen.ClipsDescendants = true
	screen.Parent = root
	rc(screen, 18)

	local bgGrad = Instance.new("UIGradient")
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, P.BgTop),
		ColorSequenceKeypoint.new(1, P.BgBottom),
	})
	bgGrad.Rotation = 120
	bgGrad.Parent = screen

	-- ===== Floating Pure-White Left Dock =====
	local dock = Instance.new("ScrollingFrame")
	dock.Name = "LeftDock"
	dock.Size = UDim2.new(0, 68, 1, -24)
	dock.CanvasSize = UDim2.fromOffset(0, 592)
	dock.ScrollBarThickness = 2
	dock.BackgroundColor3 = P.Surface
	dock.BorderSizePixel = 0
	dock.Parent = screen
	rc(dock, 18)
	dock.Position = UDim2.fromOffset(12, 12)
	dock.ZIndex = 6

	local activeIndicator = Instance.new("Frame")
	activeIndicator.Name = "ActiveBar"
	activeIndicator.Size = UDim2.fromOffset(3.5, 26)
	activeIndicator.Position = UDim2.fromOffset(3, 21)
	activeIndicator.BackgroundColor3 = P.Blue
	activeIndicator.BorderSizePixel = 0
	activeIndicator.ZIndex = 8
	rc(activeIndicator, 2)
	activeIndicator.Parent = dock

	local dockItems: { { Id: TabId, Icon: string, Bg: Color3, Fg: Color3 } } = {
		{ Id = "Home", Icon = "🏠", Bg = P.Soft, Fg = P.Text },
		{ Id = "Artists", Icon = "🎤", Bg = P.Blue, Fg = Color3.new(1, 1, 1) },
		{ Id = "Career", Icon = "🏆", Bg = P.Amber, Fg = Color3.new(1, 1, 1) },
		{ Id = "Venue", Icon = "🏟", Bg = P.Green, Fg = Color3.new(1, 1, 1) },
		{ Id = "Music", Icon = "♫", Bg = P.Green, Fg = Color3.new(1, 1, 1) },
		{ Id = "Style", Icon = "🎨", Bg = P.Orange, Fg = Color3.new(1, 1, 1) },
		{ Id = "Shop", Icon = "🛒", Bg = P.Rose, Fg = Color3.new(1, 1, 1) },
		{ Id = "Codex", Icon = "✦", Bg = P.BlueSoft, Fg = P.BlueText },
		{ Id = "Settings", Icon = "⚙", Bg = P.Soft, Fg = P.Muted },
	}
	local dockCareerBadge: TextLabel? = nil
	local gridCareerBadge: TextLabel? = nil

	local langPill = makeBtn(
		dock,
		"DockLang",
		"RU",
		UDim2.fromOffset(42, 24),
		P.Soft,
		P.Slate,
		12,
		function()
			callbacks.ToggleLanguage()
		end
	)
	langPill.AnchorPoint = Vector2.new(0.5, 1)
	langPill.Position = UDim2.new(0.5, 0, 0, 564)
	langPill.TextSize = 11

	-- ===== Top Bar (status + clean circular X close) =====
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, -104, 0, 38)
	topBar.Position = UDim2.fromOffset(92, 10)
	topBar.BackgroundTransparency = 1
	topBar.Parent = screen

	local clockLbl = Instance.new("TextLabel")
	clockLbl.Size = UDim2.fromOffset(260, 28)
	clockLbl.Position = UDim2.fromOffset(2, 5)
	clockLbl.BackgroundTransparency = 1
	clockLbl.Font = Enum.Font.GothamBold
	clockLbl.TextSize = 12
	clockLbl.TextColor3 = P.Muted
	clockLbl.TextXAlignment = Enum.TextXAlignment.Left
	clockLbl.Text = "19:45  •  Селеба Сити"
	clockLbl.Parent = topBar

	local closeBtn = makeBtn(
		topBar,
		"CloseTablet",
		"X",
		UDim2.fromOffset(34, 34),
		P.Soft,
		P.Text,
		17,
		function() end
	)
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -2, 0.5, 0)
	closeBtn.Font = Enum.Font.GothamBlack
	closeBtn.TextSize = 14
	st(closeBtn, P.Hairline, 1)

	-- ===== Content Area =====
	local contentArea = Instance.new("Frame")
	contentArea.Name = "ContentArea"
	contentArea.Size = UDim2.new(1, -104, 1, -60)
	contentArea.Position = UDim2.fromOffset(92, 48)
	contentArea.BackgroundTransparency = 1
	contentArea.ClipsDescendants = true
	contentArea.Parent = screen

	local rotateVenue: (() -> ())? = nil
	local refreshVenue: ((number) -> ())? = nil
	local function clearContent()
		rotateVenue = nil
		refreshVenue = nil
		heroClone = nil
		gridCareerBadge = nil
		for _, ch in contentArea:GetChildren() do
			ch:Destroy()
		end
	end

	local function moveDockIndicator(tabId: TabId)
		activeIndicator.Visible = true
		activeIndicator.BackgroundColor3 = if tabId == "Music" then P.Green else P.Blue
		for idx, item in dockItems do
			if item.Id == tabId then
				local targetY = 12 + (idx - 1) * 58 + 10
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

	local page = 1
	local selectedArtist: string? = nil
	local streamSamples: { { T: number, P: number } } = {}
	local musicBtn = makeBtn(
		topBar,
		"Music",
		"♫  Спотикайф",
		UDim2.fromOffset(130, 36),
		P.GreenSoft,
		P.GreenText,
		14,
		function()
			selectTab("Music", true)
		end
	)
	musicBtn.Position = UDim2.new(1, -176, 0, 0)
	musicBtn.Visible = false
	local function buildHome()
		if compact then
			local ru = currentLang == "RU"
			local list = Instance.new("ScrollingFrame")
			list.Name = "TabScroll"
			list.Size = UDim2.fromScale(1, 1)
			list.CanvasSize = UDim2.fromOffset(0, 312)
			list.ScrollBarThickness = 3
			list.BackgroundTransparency = 1
			list.BorderSizePixel = 0
			list.Parent = contentArea
			local q = currentState.Quest
			local info = makeBtn(
				list,
				"Goal",
				if q then (if ru then q.TitleRu else q.TitleEn) else "Celeba City",
				UDim2.new(1, -6, 0, 46),
				P.Surface,
				P.AmberText,
				12,
				function()
					if q and q.Id == "first_concert" then
						callbacks.StartConcert()
					elseif q and q.ActionTab == "Music" then
						page = 4
						selectTab("Music", true)
					elseif q and q.ActionTab == "Venue" then
						selectTab("Venue", true)
					else
						selectTab("Artists", true)
					end
				end
			)
			info.TextSize = 15
			local apps: { { TabId } } = {
				{ "Artists", "Music" },
				{ "Venue", "Career" },
				{ "Style", "Shop" },
				{ "Settings", "Codex" },
			}
			local keys = {
				Artists = "TAB_ARTISTS",
				Music = "TAB_MUSIC",
				Venue = "TAB_VENUE",
				Career = "TAB_CAREER",
				Codex = "TAB_CODEX",
				Style = "TAB_STYLE",
				Shop = "TAB_SHOP",
				Settings = "BTN_SETTINGS",
			}
			for i, pair in apps do
				for j, tab in pair do
					local b = makeBtn(
						list,
						"App_" .. tab,
						Localization.Get(currentLang, (keys :: any)[tab]),
						UDim2.new(if #pair == 1 then 1 else 0.5, -8, 0, 54),
						if tab == "Music" then P.GreenSoft else P.Soft,
						if tab == "Music" then P.GreenText else P.Text,
						14,
						function()
							selectTab(tab, true)
						end
					)
					b.Position = UDim2.new((j - 1) * 0.5, 0, 0, 54 + (i - 1) * 63)
					b.TextSize = 15
				end
			end
			return
		end
		local leftCol = Instance.new("Frame")
		leftCol.Size = UDim2.new(0.54, -8, 1, 0)
		leftCol.BackgroundTransparency = 1
		leftCol.Parent = contentArea

		local ll = Instance.new("UIListLayout")
		ll.Padding = UDim.new(0, 12)
		ll.SortOrder = Enum.SortOrder.LayoutOrder
		ll.Parent = leftCol

		-- 1) White Manager Balance Card
		local balCard = makeSurface(leftCol, "BalanceCard", UDim2.new(1, 0, 0, 134), P.Surface, 18)
		balCard.LayoutOrder = 1

		local bSub = Instance.new("TextLabel")
		bSub.Size = UDim2.new(1, -160, 0, 16)
		bSub.Position = UDim2.fromOffset(18, 14)
		bSub.BackgroundTransparency = 1
		bSub.Font = Enum.Font.GothamBold
		bSub.TextSize = 10
		bSub.TextColor3 = P.Muted
		bSub.TextXAlignment = Enum.TextXAlignment.Left
		bSub.Text = if currentLang == "RU"
			then "БАЛАНС МЕНЕДЖЕРА"
			else "MANAGER BALANCE"
		bSub.Parent = balCard

		local cashLbl = Instance.new("TextLabel")
		cashLbl.Size = UDim2.new(1, -160, 0, 38)
		cashLbl.Position = UDim2.fromOffset(18, 32)
		cashLbl.BackgroundTransparency = 1
		cashLbl.Font = Enum.Font.GothamBlack
		cashLbl.TextSize = 30
		cashLbl.TextColor3 = P.Text
		cashLbl.TextXAlignment = Enum.TextXAlignment.Left
		cashLbl.Text = "$" .. EconomyMath.formatNumber(currentState.Cash)
		cashLbl.Parent = balCard

		local ratePill = Instance.new("TextLabel")
		ratePill.Size = UDim2.fromOffset(118, 28)
		ratePill.AnchorPoint = Vector2.new(1, 0)
		ratePill.Position = UDim2.new(1, -16, 0, 18)
		ratePill.BackgroundColor3 = P.GreenSoft
		ratePill.Font = Enum.Font.GothamBold
		ratePill.TextSize = 12
		ratePill.TextColor3 = P.GreenText
		ratePill.Text = string.format(
			"+$%s / %s",
			EconomyMath.formatNumber(currentState.PassivePerSec),
			if currentLang == "RU" then "сек" else "s"
		)
		rc(ratePill, 14)
		ratePill.Parent = balCard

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

		local lvlChip = Instance.new("TextLabel")
		lvlChip.Size = UDim2.fromOffset(44, 22)
		lvlChip.Position = UDim2.fromOffset(18, 82)
		lvlChip.BackgroundColor3 = P.AmberSoft
		lvlChip.Font = Enum.Font.GothamBlack
		lvlChip.TextSize = 11
		lvlChip.TextColor3 = P.AmberText
		lvlChip.Text = "Lv." .. currentState.ManagerLevel
		rc(lvlChip, 6)
		lvlChip.Parent = balCard

		local lvlName = Instance.new("TextLabel")
		lvlName.Size = UDim2.new(1, -180, 0, 22)
		lvlName.Position = UDim2.fromOffset(68, 82)
		lvlName.BackgroundTransparency = 1
		lvlName.Font = Enum.Font.GothamBold
		lvlName.TextSize = 13
		lvlName.TextColor3 = P.Text
		lvlName.TextXAlignment = Enum.TextXAlignment.Left
		lvlName.TextTruncate = Enum.TextTruncate.AtEnd
		lvlName.Text = Localization.Get(currentLang, lvlDef.TitleKey)
		lvlName.Parent = balCard

		local xpTxt = Instance.new("TextLabel")
		xpTxt.Size = UDim2.fromOffset(100, 22)
		xpTxt.AnchorPoint = Vector2.new(1, 0)
		xpTxt.Position = UDim2.new(1, -16, 0, 82)
		xpTxt.BackgroundTransparency = 1
		xpTxt.Font = Enum.Font.GothamMedium
		xpTxt.TextSize = 11
		xpTxt.TextColor3 = P.Muted
		xpTxt.TextXAlignment = Enum.TextXAlignment.Right
		xpTxt.Text = string.format("%d / %d XP", currentState.XP, nextXp)
		xpTxt.Parent = balCard

		local xpBg = Instance.new("Frame")
		xpBg.Size = UDim2.new(1, -36, 0, 7)
		xpBg.Position = UDim2.fromOffset(18, 112)
		xpBg.BackgroundColor3 = P.Soft
		rc(xpBg, 4)
		xpBg.Parent = balCard

		local xpFill = Instance.new("Frame")
		xpFill.Size = UDim2.fromScale(xpPct, 1)
		xpFill.BackgroundColor3 = P.Amber
		rc(xpFill, 4)
		xpFill.Parent = xpBg

		-- 2) Sleek Dark Stage & Studio Hero Card (#141C29)
		local stageCard =
			makeSurface(leftCol, "StageHeroCard", UDim2.new(1, 0, 0, 152), P.Dark, 18, P.Dark)
		stageCard.LayoutOrder = 2

		local stageCelebId = currentState.ActiveStageCeleb
		local stageDef = if stageCelebId then CelebConfig.ById[stageCelebId] else nil
		local stageOwned = if stageCelebId then currentState.OwnedCelebs[stageCelebId] else nil

		if stageDef and stageOwned then
			local vp, clone = makeArtistViewport(
				stageCard,
				stageDef.Id,
				UDim2.fromOffset(68, 68),
				Color3.fromHex("#253145"),
				14
			)
			vp.Position = UDim2.fromOffset(16, 16)
			st(vp, Color3.fromHex("#526276"), 1)
			heroClone = clone

			local liveTag = Instance.new("TextLabel")
			liveTag.Size = UDim2.fromOffset(130, 16)
			liveTag.Position = UDim2.fromOffset(96, 18)
			liveTag.BackgroundTransparency = 1
			liveTag.Font = Enum.Font.GothamBlack
			liveTag.TextSize = 10
			liveTag.TextColor3 = P.Green
			liveTag.TextXAlignment = Enum.TextXAlignment.Left
			liveTag.Text = if currentLang == "RU" then "● НА СЦЕНЕ" else "● ON STAGE"
			liveTag.Parent = stageCard

			local heroName = Instance.new("TextLabel")
			heroName.Size = UDim2.new(1, -210, 0, 26)
			heroName.Position = UDim2.fromOffset(96, 35)
			heroName.BackgroundTransparency = 1
			heroName.Font = Enum.Font.GothamBlack
			heroName.TextSize = 20
			heroName.TextColor3 = P.Light
			heroName.TextXAlignment = Enum.TextXAlignment.Left
			heroName.Text = Localization.Get(currentLang, stageDef.NameKey)
			heroName.Parent = stageCard

			local heroStats = Instance.new("TextLabel")
			heroStats.Size = UDim2.new(1, -210, 0, 18)
			heroStats.Position = UDim2.fromOffset(96, 62)
			heroStats.BackgroundTransparency = 1
			heroStats.Font = Enum.Font.GothamMedium
			heroStats.TextSize = 11
			heroStats.TextColor3 = P.LightMuted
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

			local startShowBtn = makeBtn(
				stageCard,
				"StartShowBtn",
				if callbacks.IsConcertActive()
					then (if currentLang == "RU" then "LIVE!" else "LIVE!")
					else (if currentLang == "RU" then "Шоу" else "Show"),
				UDim2.fromOffset(72, 32),
				if callbacks.IsConcertActive() then P.Amber else P.Green,
				Color3.new(1, 1, 1),
				16,
				function()
					callbacks.StartConcert()
				end
			)
			startShowBtn.AnchorPoint = Vector2.new(1, 0)
			startShowBtn.Position = UDim2.new(1, -112, 0, 28)

			local swapBtn = makeBtn(
				stageCard,
				"SwapArtistBtn",
				if currentLang == "RU" then "Сменить" else "Switch",
				UDim2.fromOffset(90, 32),
				P.DarkMuted,
				P.Light,
				16,
				function()
					selectTab("Artists", true)
				end
			)
			swapBtn.AnchorPoint = Vector2.new(1, 0)
			swapBtn.Position = UDim2.new(1, -16, 0, 28)
			st(swapBtn, Color3.fromHex("#526276"), 1)
		else
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, -32, 0, 70)
			empty.Position = UDim2.fromOffset(16, 14)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamBold
			empty.TextSize = 14
			empty.TextColor3 = P.LightMuted
			empty.Text = if currentLang == "RU"
				then "Сцена свободна — подпиши артиста!"
				else "Stage is empty — sign an artist!"
			empty.Parent = stageCard
		end

		local div = Instance.new("Frame")
		div.Size = UDim2.new(1, -32, 0, 1)
		div.Position = UDim2.fromOffset(16, 98)
		div.BackgroundColor3 = Color3.fromHex("#253145")
		div.BorderSizePixel = 0
		div.Parent = stageCard

		local recDef, recOwned = findRecordingArtist(currentState)
		local recPct = 0
		local recHdr = Instance.new("TextLabel")
		recHdr.Size = UDim2.new(1, -110, 0, 16)
		recHdr.Position = UDim2.fromOffset(16, 106)
		recHdr.BackgroundTransparency = 1
		recHdr.Font = Enum.Font.GothamBold
		recHdr.TextSize = 10
		recHdr.TextColor3 = P.LightMuted
		recHdr.TextXAlignment = Enum.TextXAlignment.Left

		local recRight = Instance.new("TextLabel")
		recRight.Size = UDim2.fromOffset(90, 16)
		recRight.AnchorPoint = Vector2.new(1, 0)
		recRight.Position = UDim2.new(1, -16, 0, 106)
		recRight.BackgroundTransparency = 1
		recRight.Font = Enum.Font.GothamBold
		recRight.TextSize = 11
		recRight.TextColor3 = Color3.fromHex("#60A5FA")
		recRight.TextXAlignment = Enum.TextXAlignment.Right

		local recTitle = Instance.new("TextLabel")
		recTitle.Size = UDim2.new(1, -32, 0, 18)
		recTitle.Position = UDim2.fromOffset(16, 120)
		recTitle.BackgroundTransparency = 1
		recTitle.Font = Enum.Font.GothamBold
		recTitle.TextSize = 12
		recTitle.TextColor3 = P.Light
		recTitle.TextXAlignment = Enum.TextXAlignment.Left

		if recDef and recOwned and recOwned.StudioFinishTime then
			local rem = math.max(0, recOwned.StudioFinishTime - os.time())
			recPct = math.clamp(1 - rem / math.max(1, recDef.StudioDurationSec), 0.05, 1)
			recHdr.Text = if currentLang == "RU"
				then "СТУДИЯ • ЗАПИСЬ ТРЕКА"
				else "STUDIO • RECORDING"
			recRight.Text = string.format("%d%% • 00:%02d", math.floor(recPct * 100), rem % 60)
			recTitle.Text = string.format(
				"%s (%d/%d)",
				Localization.Get(currentLang, recDef.NameKey),
				recOwned.TracksReleased + 1,
				CelebConfig.MaxTracksPerCeleb
			)
		else
			recHdr.Text = if currentLang == "RU" then "СТУДИЯ" else "STUDIO"
			recRight.Text = "--:--"
			recTitle.Text = if currentLang == "RU"
				then "Свободна — отправь артиста писать трек"
				else "Idle — send an artist to record"
		end
		recHdr.Parent = stageCard
		recRight.Parent = stageCard
		recTitle.Parent = stageCard

		local sBg = Instance.new("Frame")
		sBg.Size = UDim2.new(1, -32, 0, 6)
		sBg.Position = UDim2.fromOffset(16, 140)
		sBg.BackgroundColor3 = P.DarkMuted
		rc(sBg, 3)
		sBg.Parent = stageCard
		local sFill = Instance.new("Frame")
		sFill.Size = UDim2.fromScale(recPct, 1)
		sFill.BackgroundColor3 = P.Blue
		rc(sFill, 3)
		sFill.Parent = sBg

		-- 3) White Next Goal Card
		local goalCard = makeSurface(leftCol, "GoalCard", UDim2.new(1, 0, 0, 126), P.Surface, 18)
		goalCard.LayoutOrder = 3

		local gSmall = Instance.new("TextLabel")
		gSmall.Size = UDim2.new(1, -150, 0, 16)
		gSmall.Position = UDim2.fromOffset(18, 12)
		gSmall.BackgroundTransparency = 1
		gSmall.Font = Enum.Font.GothamBold
		gSmall.TextSize = 10
		gSmall.TextColor3 = P.Muted
		gSmall.TextXAlignment = Enum.TextXAlignment.Left
		gSmall.Text = if currentLang == "RU" then "СЛЕДУЮЩАЯ ЦЕЛЬ" else "NEXT GOAL"
		gSmall.Parent = goalCard

		local gStatus = Instance.new("TextLabel")
		gStatus.Size = UDim2.fromOffset(120, 16)
		gStatus.AnchorPoint = Vector2.new(1, 0)
		gStatus.Position = UDim2.new(1, -16, 0, 12)
		gStatus.BackgroundTransparency = 1
		gStatus.Font = Enum.Font.GothamBold
		gStatus.TextSize = 11
		gStatus.TextColor3 = P.GreenText
		gStatus.TextXAlignment = Enum.TextXAlignment.Right
		gStatus.Parent = goalCard

		local gMain = Instance.new("TextLabel")
		gMain.Size = UDim2.new(1, -36, 0, 24)
		gMain.Position = UDim2.fromOffset(18, 30)
		gMain.BackgroundTransparency = 1
		gMain.Font = Enum.Font.GothamBlack
		gMain.TextSize = 17
		gMain.TextColor3 = P.Text
		gMain.TextXAlignment = Enum.TextXAlignment.Left
		gMain.TextTruncate = Enum.TextTruncate.AtEnd
		gMain.Parent = goalCard

		local gDesc = Instance.new("TextLabel")
		gDesc.Size = UDim2.new(1, -36, 0, 18)
		gDesc.Position = UDim2.fromOffset(18, 54)
		gDesc.BackgroundTransparency = 1
		gDesc.Font = Enum.Font.GothamMedium
		gDesc.TextSize = 11
		gDesc.TextColor3 = P.Muted
		gDesc.TextXAlignment = Enum.TextXAlignment.Left
		gDesc.Parent = goalCard

		local chips = Instance.new("Frame")
		chips.Size = UDim2.new(1, -138, 0, 28)
		chips.Position = UDim2.fromOffset(18, 84)
		chips.BackgroundTransparency = 1
		chips.Parent = goalCard
		local cLay = Instance.new("UIListLayout")
		cLay.FillDirection = Enum.FillDirection.Horizontal
		cLay.Padding = UDim.new(0, 6)
		cLay.Parent = chips

		local q = currentState.Quest
		if q then
			gMain.Text = if currentLang == "RU" then q.TitleRu else q.TitleEn
			gDesc.Text = if currentLang == "RU" then q.SubRu else q.SubEn
			gStatus.Text = if currentLang == "RU" then q.StatusRu else q.StatusEn
			makeChip(
				chips,
				string.format("%d / %d", q.Progress, q.Target),
				if q.Ready then P.GreenSoft else P.Soft,
				if q.Ready then P.GreenText else P.Muted
			)
			local targetTab: TabId = if q.ActionTab == "Artists"
				then "Artists"
				elseif q.ActionTab == "Music" then "Music"
				elseif q.ActionTab == "Venue" then "Venue"
				elseif q.ActionTab == "Career" then "Career"
				else "Home"
			local ctaText = if q.Price
				then ("$" .. EconomyMath.formatNumber(q.Price) .. " →")
				else (if currentLang == "RU" then "Открыть →" else "Open →")
			local cta = makeBtn(
				goalCard,
				"GoalSignCTA",
				ctaText,
				UDim2.fromOffset(108, 34),
				if q.Ready then P.Dark else P.Soft,
				if q.Ready then P.Light else P.Muted,
				17,
				function()
					if q.Id == "first_concert" then
						callbacks.StartConcert()
					else
						if targetTab == "Music" then
							page = 4
						end
						selectTab(targetTab, true)
					end
				end
			)
			cta.Visible = q.Id ~= "collect_show" and q.Id ~= "first_concert_fx"
			if q.Id == "first_concert" then
				cta.Text = if currentLang == "RU" then "Начать шоу" else "Start show"
			end
			cta.AnchorPoint = Vector2.new(1, 1)
			cta.Position = UDim2.new(1, -16, 1, -16)
		else
			local nextArtist = findNextArtistToSign(currentState)
			if nextArtist then
				gMain.Text = (if currentLang == "RU" then "Подпиши " else "Sign ")
					.. Localization.Get(currentLang, nextArtist.NameKey)
				gDesc.Text = string.format(
					"%s  •  Tier %d",
					Localization.Get(currentLang, "ROLE_" .. nextArtist.Role),
					nextArtist.Tier
				)
				gStatus.Text = ""
			else
				gMain.Text = Localization.Get(currentLang, "GOAL_ALL_DONE")
				gDesc.Text = "5 / 5"
				gStatus.Text = "MAX"
			end
		end

		-- ===== Right Column: Pure White Apps Card + Venue Summary =====
		local rightCol = Instance.new("Frame")
		rightCol.Size = UDim2.new(0.46, -4, 1, 0)
		rightCol.AnchorPoint = Vector2.new(1, 0)
		rightCol.Position = UDim2.fromScale(1, 0)
		rightCol.BackgroundTransparency = 1
		rightCol.Parent = contentArea

		local appsCard = makeSurface(rightCol, "AppsCard", UDim2.new(1, 0, 1, -138), P.Surface, 18)
		local appsHdr = Instance.new("TextLabel")
		appsHdr.Size = UDim2.new(1, -32, 0, 18)
		appsHdr.Position = UDim2.fromOffset(18, 14)
		appsHdr.BackgroundTransparency = 1
		appsHdr.Font = Enum.Font.GothamBold
		appsHdr.TextSize = 10
		appsHdr.TextColor3 = P.Muted
		appsHdr.TextXAlignment = Enum.TextXAlignment.Left
		appsHdr.Text = if currentLang == "RU" then "ПРИЛОЖЕНИЯ" else "APPS"
		appsHdr.Parent = appsCard

		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, -28, 1, -145)
		grid.Position = UDim2.fromOffset(14, 38)
		grid.BackgroundTransparency = 1
		grid.Parent = appsCard

		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.new(0.308, 0, 0, 107)
		gl.CellPadding = UDim2.new(0.035, 0, 0, 11)
		gl.FillDirectionMaxCells = 3
		gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = grid

		local gridApps: { { Id: TabId, Icon: string, Bg: Color3, Key: string } } = {
			{ Id = "Artists", Icon = "🎤", Bg = P.Blue, Key = "TAB_ARTISTS" },
			{ Id = "Career", Icon = "🏆", Bg = P.Amber, Key = "TAB_CAREER" },
			{ Id = "Venue", Icon = "🏟", Bg = P.Green, Key = "TAB_VENUE" },
			{ Id = "Style", Icon = "🎨", Bg = P.Orange, Key = "TAB_STYLE" },
			{ Id = "Shop", Icon = "🛒", Bg = P.Rose, Key = "TAB_SHOP" },
			{ Id = "Settings", Icon = "⚙", Bg = P.Slate, Key = "BTN_SETTINGS" },
		}
		for ord, app in gridApps do
			local slot = Instance.new("Frame")
			slot.LayoutOrder = ord
			slot.BackgroundTransparency = 1
			slot.Parent = grid

			local tile = makeBtn(
				slot,
				"App_" .. app.Id,
				app.Icon,
				UDim2.fromOffset(76, 76),
				app.Bg,
				Color3.new(1, 1, 1),
				20,
				function()
					selectTab(app.Id, true)
				end
			)
			tile.TextSize = 32
			tile.AnchorPoint = Vector2.new(0.5, 0)
			tile.Position = UDim2.new(0.5, 0, 0, 4)

			if app.Id == "Career" then
				local cnt = countClaimableLevels(currentState)
				local badge = Instance.new("TextLabel")
				badge.Size = UDim2.fromOffset(22, 22)
				badge.AnchorPoint = Vector2.new(0.5, 0.5)
				badge.Position = UDim2.new(1, -4, 0, 4)
				badge.BackgroundColor3 = P.Alert
				badge.Font = Enum.Font.GothamBlack
				badge.TextSize = 11
				badge.TextColor3 = Color3.new(1, 1, 1)
				badge.Text = tostring(cnt)
				badge.Visible = cnt > 0
				rc(badge, 11)
				st(badge, P.Surface, 2)
				badge.Parent = tile
				gridCareerBadge = badge
			end

			local cap = Instance.new("TextLabel")
			cap.Size = UDim2.new(1, 0, 0, 22)
			cap.AnchorPoint = Vector2.new(0.5, 1)
			cap.Position = UDim2.new(0.5, 0, 1, -4)
			cap.BackgroundTransparency = 1
			cap.Font = Enum.Font.GothamBold
			cap.TextSize = 12
			cap.TextColor3 = P.Text
			cap.Text = if app.Id == "Settings" and currentLang == "RU"
				then "Настройки"
				else Localization.Get(currentLang, app.Key)
			cap.Parent = slot
		end

		local streamApp = makeBtn(
			appsCard,
			"App_Music",
			"",
			UDim2.new(1, -30, 0, 94),
			P.GreenSoft,
			P.GreenText,
			15,
			function()
				page = 1
				selectTab("Music", true)
			end
		)
		streamApp.AnchorPoint = Vector2.new(0, 1)
		streamApp.Position = UDim2.new(0, 15, 1, -14)
		st(streamApp, P.Hairline, 1)
		local codexApp = makeBtn(
			appsCard,
			"App_Codex",
			Localization.Get(currentLang, "TAB_CODEX"),
			UDim2.fromOffset(128, 28),
			P.BlueSoft,
			P.BlueText,
			9,
			function()
				selectTab("Codex", true)
			end
		)
		codexApp.AnchorPoint = Vector2.new(1, 0)
		codexApp.Position = UDim2.new(1, -14, 0, 6)
		st(codexApp, P.Hairline, 1)
		local function textAt(
			parent: Instance,
			value: string,
			pos: UDim2,
			size: UDim2,
			fontSize: number,
			color: Color3,
			bold: boolean
		): TextLabel
			local l = Instance.new("TextLabel")
			l.Text = value
			l.Position = pos
			l.Size = size
			l.TextSize = fontSize
			l.TextColor3 = color
			l.BackgroundTransparency = 1
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.Parent = parent
			return l
		end
		local icon =
			makeSurface(streamApp, "MusicIcon", UDim2.fromOffset(50, 50), P.Green, 13, P.Green)
		icon.Position = UDim2.fromOffset(14, 22)
		local note =
			textAt(icon, "♫", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 24, P.Light, true)
		note.TextXAlignment = Enum.TextXAlignment.Center
		textAt(
			streamApp,
			Localization.Get(currentLang, "TAB_MUSIC"),
			UDim2.fromOffset(76, 15),
			UDim2.new(1, -103, 0, 26),
			17,
			P.GreenText,
			true
		)
		textAt(
			streamApp,
			if currentLang == "RU"
				then "Стримы, роялти и релизы"
				else "Streams, royalties and releases",
			UDim2.fromOffset(76, 42),
			UDim2.new(1, -103, 0, 19),
			11,
			P.Muted,
			false
		)
		textAt(
			streamApp,
			"→",
			UDim2.new(1, -34, 0, 24),
			UDim2.fromOffset(22, 25),
			17,
			P.GreenText,
			true
		)

		local quick = makeSurface(leftCol, "LabelSummary", UDim2.new(1, 0, 1, -448), P.Surface, 18)
		quick.LayoutOrder = 4
		local ru = currentLang == "RU"
		textAt(
			quick,
			if ru then "ТВОЙ ЛЕЙБЛ" else "YOUR LABEL",
			UDim2.fromOffset(17, 11),
			UDim2.new(1, -32, 0, 18),
			10,
			P.Muted,
			true
		)
		local music = currentState.Music
		local values = {
			{
				if ru then "В каталоге" else "Released",
				tostring(if music then music.Count else 0),
			},
			{
				if ru then "Слушатели" else "Listeners",
				EconomyMath.formatNumber(if music then music.Fans else 0),
			},
			{
				if ru then "В кассе" else "In register",
				"$" .. EconomyMath.formatNumber(currentState.RegisterCash or 0),
			},
		}
		for i, item in values do
			local tile = makeSurface(
				quick,
				"LabelMetric" .. i,
				UDim2.new(1 / 3, -14, 0, 57),
				P.Soft,
				10,
				P.Soft
			)
			tile.Position = UDim2.new((i - 1) / 3, 10, 0, 36)
			textAt(
				tile,
				item[1],
				UDim2.fromOffset(9, 7),
				UDim2.new(1, -18, 0, 16),
				10,
				P.Muted,
				false
			)
			textAt(
				tile,
				item[2],
				UDim2.fromOffset(9, 25),
				UDim2.new(1, -18, 0, 20),
				15,
				P.Text,
				true
			)
		end

		-- Venue Upgrades Summary Card (5 tiles!)
		local vCard = makeSurface(rightCol, "VenueCard", UDim2.new(1, 0, 0, 126), P.Surface, 18)
		vCard.AnchorPoint = Vector2.new(0, 1)
		vCard.Position = UDim2.fromScale(0, 1)

		local vHdr = Instance.new("TextLabel")
		vHdr.Size = UDim2.new(1, -120, 0, 18)
		vHdr.Position = UDim2.fromOffset(18, 14)
		vHdr.BackgroundTransparency = 1
		vHdr.Font = Enum.Font.GothamBold
		vHdr.TextSize = 10
		vHdr.TextColor3 = P.Muted
		vHdr.TextXAlignment = Enum.TextXAlignment.Left
		vHdr.Text = if currentLang == "RU"
			then "АПГРЕЙДЫ ПЛОЩАДКИ"
			else "VENUE UPGRADES"
		vHdr.Parent = vCard

		local vLink = makeBtn(
			vCard,
			"OpenVenueBtn",
			if currentLang == "RU" then "Улучшить →" else "Upgrade →",
			UDim2.fromOffset(92, 20),
			P.Surface,
			P.Blue,
			6,
			function()
				selectTab("Venue", true)
			end
		)
		vLink.AnchorPoint = Vector2.new(1, 0)
		vLink.Position = UDim2.new(1, -14, 0, 13)
		vLink.BackgroundTransparency = 1

		local tiles = Instance.new("Frame")
		tiles.Size = UDim2.new(1, -28, 0, 68)
		tiles.Position = UDim2.fromOffset(14, 42)
		tiles.BackgroundTransparency = 1
		tiles.Parent = vCard
		local tLay = Instance.new("UIListLayout")
		tLay.FillDirection = Enum.FillDirection.Horizontal
		tLay.Padding = UDim.new(0, 6)
		tLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
		tLay.SortOrder = Enum.SortOrder.LayoutOrder
		tLay.Parent = tiles

		local items = {
			{ Id = "Stage", Ru = "Сцена", En = "Stage" },
			{ Id = "MicSound", Ru = "Звук", En = "Sound" },
			{ Id = "LightsFX", Ru = "Свет", En = "Lights" },
			{ Id = "Promo", Ru = "Промо", En = "Promo" },
			{ Id = "Cars", Ru = "Тачки", En = "Cars" },
		}
		for i, si in items do
			local tile = makeSurface(tiles, "V_" .. si.Id, UDim2.new(0.19, -1, 1, 0), P.Soft, 12)
			tile.LayoutOrder = i
			local tn = Instance.new("TextLabel")
			tn.Size = UDim2.new(1, -4, 0, 18)
			tn.Position = UDim2.fromOffset(2, 12)
			tn.BackgroundTransparency = 1
			tn.Font = Enum.Font.GothamMedium
			tn.TextSize = 10
			tn.TextColor3 = P.Muted
			tn.Text = if currentLang == "RU" then si.Ru else si.En
			tn.Parent = tile

			local lv = currentState.Upgrades[si.Id] or 0
			local tv = Instance.new("TextLabel")
			tv.Size = UDim2.new(1, -4, 0, 26)
			tv.Position = UDim2.fromOffset(2, 32)
			tv.BackgroundTransparency = 1
			tv.Font = Enum.Font.GothamBlack
			tv.TextSize = 14
			tv.TextColor3 = if lv > 0 then P.Text else P.Muted
			tv.Text = "Lv." .. lv
			tv.Parent = tile
		end
	end

	local function makeSubPage(titleText: string, pillRight: string?): ScrollingFrame
		local hdr = makeSurface(contentArea, "SubHeader", UDim2.new(1, 0, 0, 50), P.Surface, 16)

		local titleRow = Instance.new("Frame")
		titleRow.Size = UDim2.fromScale(0.55, 1)
		titleRow.Position = UDim2.fromOffset(18, 0)
		titleRow.BackgroundTransparency = 1
		titleRow.Parent = hdr

		local trLay = Instance.new("UIListLayout")
		trLay.FillDirection = Enum.FillDirection.Horizontal
		trLay.VerticalAlignment = Enum.VerticalAlignment.Center
		trLay.Padding = UDim.new(0, 10)
		trLay.SortOrder = Enum.SortOrder.LayoutOrder
		trLay.Parent = titleRow

		local title = Instance.new("TextLabel")
		title.LayoutOrder = 1
		title.Size = UDim2.fromOffset(0, 32)
		title.AutomaticSize = Enum.AutomaticSize.X
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 20
		title.TextColor3 = P.Text
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Text = titleText
		title.Parent = titleRow

		if pillRight then
			local rp = Instance.new("TextLabel")
			rp.LayoutOrder = 2
			rp.Size = UDim2.fromOffset(0, 24)
			rp.AutomaticSize = Enum.AutomaticSize.X
			rp.BackgroundColor3 = P.Soft
			rp.Font = Enum.Font.GothamBold
			rp.TextSize = 12
			rp.TextColor3 = P.Muted
			rp.Text = "  " .. pillRight .. "  "
			rc(rp, 12)
			rp.Parent = titleRow
		end

		local lvlPill = Instance.new("TextLabel")
		lvlPill.Size = UDim2.fromOffset(60, 30)
		lvlPill.AnchorPoint = Vector2.new(1, 0.5)
		lvlPill.Position = UDim2.new(1, -12, 0.5, 0)
		lvlPill.BackgroundColor3 = P.AmberSoft
		lvlPill.Font = Enum.Font.GothamBlack
		lvlPill.TextSize = 12
		lvlPill.TextColor3 = P.AmberText
		lvlPill.Text = "Lv." .. currentState.ManagerLevel
		rc(lvlPill, 15)
		lvlPill.Parent = hdr

		local cashPill = Instance.new("TextLabel")
		cashPill.Size = UDim2.fromOffset(156, 30)
		cashPill.AnchorPoint = Vector2.new(1, 0.5)
		cashPill.Position = UDim2.new(1, -80, 0.5, 0)
		cashPill.BackgroundColor3 = P.GreenSoft
		cashPill.Font = Enum.Font.GothamBold
		cashPill.TextSize = 12
		cashPill.TextColor3 = P.GreenText
		cashPill.Text = string.format(
			"$%s  +$%s/s",
			EconomyMath.formatNumber(currentState.Cash),
			EconomyMath.formatNumber(currentState.PassivePerSec)
		)
		rc(cashPill, 15)
		cashPill.Name = "Rate"
		cashPill.Parent = hdr

		local scroll = Instance.new("ScrollingFrame")
		scroll.Name = "TabScroll"
		scroll.Size = UDim2.new(1, 0, 1, -60)
		scroll.Position = UDim2.fromOffset(0, 60)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 5
		scroll.ScrollBarImageColor3 = Color3.fromHex("#CBD5E1")
		scroll.CanvasSize = UDim2.fromOffset(0, 0)
		scroll.Parent = contentArea

		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 10)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
		lay.Parent = scroll

		local pad = Instance.new("UIPadding")
		pad.PaddingBottom = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 4)
		pad.Parent = scroll

		lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			scroll.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 18)
		end)
		return scroll
	end

	local function buildArtists()
		local scroll = makeSubPage(
			Localization.Get(currentLang, "TAB_ARTISTS"),
			string.format("%d / %d", countOwnedArtists(currentState), #CelebConfig.List)
		)
		for order, celeb in CelebConfig.List do
			local owned = currentState.OwnedCelebs[celeb.Id]
			local isLive = owned and owned.State == "OnStage"
			local isRec = owned and owned.State == "Studio"
			local rp = ROLE_PILL[celeb.Role] or ROLE_PILL.Streaming

			local card = makeSurface(
				scroll,
				"Artist_" .. celeb.Id,
				UDim2.new(1, -4, 0, if owned then 124 else 112),
				P.Surface,
				18
			)
			card.LayoutOrder = order

			-- Subtle left accent stripe when hired
			if owned then
				local stripe = Instance.new("Frame")
				stripe.Size = UDim2.new(0, 4, 1, -24)
				stripe.Position = UDim2.fromOffset(0, 12)
				stripe.BackgroundColor3 = if isLive then P.Blue elseif isRec then P.Cyan else P.Green
				stripe.BorderSizePixel = 0
				rc(stripe, 2)
				stripe.Parent = card
			end

			-- Real 3D Roblox model of THIS artist inside ViewportFrame!
			local vp = makeArtistViewport(
				card,
				celeb.Id,
				UDim2.fromOffset(78, 78),
				if isLive then P.BlueSoft elseif isRec then P.CyanSoft else P.Soft,
				16
			)
			vp.Position = UDim2.fromOffset(18, if owned then 22 else 17)

			local badgeText = if isLive
				then "● LIVE"
				elseif isRec then "REC"
				elseif not owned then ("TIER " .. celeb.Tier)
				else nil
			if badgeText then
				local tag = Instance.new("TextLabel")
				tag.Size = UDim2.fromOffset(52, 18)
				tag.AnchorPoint = Vector2.new(0.5, 1)
				tag.Position = UDim2.new(0.5, 0, 1, -4)
				tag.BackgroundColor3 = if isLive then P.Dark elseif isRec then P.Cyan else P.Surface
				tag.Font = Enum.Font.GothamBlack
				tag.TextSize = 9
				tag.TextColor3 = if isLive or isRec then Color3.new(1, 1, 1) else P.Muted
				tag.Text = badgeText
				rc(tag, 9)
				tag.Parent = vp
			end

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.fromOffset(0, 24)
			nameLbl.AutomaticSize = Enum.AutomaticSize.X
			nameLbl.Position = UDim2.fromOffset(112, 14)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.TextSize = 18
			nameLbl.TextColor3 = P.Text
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = Localization.Get(currentLang, celeb.NameKey)
			nameLbl.Parent = card

			local rolePill = Instance.new("TextLabel")
			rolePill.Size = UDim2.fromOffset(0, 20)
			rolePill.AutomaticSize = Enum.AutomaticSize.X
			rolePill.Position = UDim2.fromOffset(112, 41)
			rolePill.BackgroundColor3 = rp.Bg
			rolePill.Font = Enum.Font.GothamBold
			rolePill.TextSize = 11
			rolePill.TextColor3 = rp.Fg
			rolePill.Text = string.format(
				"  %s • T%d  ",
				Localization.Get(currentLang, "ROLE_" .. celeb.Role),
				celeb.Tier
			)
			rc(rolePill, 10)
			rolePill.Parent = card

			if owned then
				-- Right stats pills
				local trPill = Instance.new("TextLabel")
				trPill.Size = UDim2.fromOffset(82, 24)
				trPill.AnchorPoint = Vector2.new(1, 0)
				trPill.Position = UDim2.new(1, -108, 0, 14)
				trPill.BackgroundColor3 = P.Soft
				trPill.Font = Enum.Font.GothamBold
				trPill.TextSize = 11
				trPill.TextColor3 = P.Muted
				trPill.Text = string.format(
					"%s %d/%d",
					if currentLang == "RU" then "Треки" else "Tracks",
					owned.TracksReleased,
					CelebConfig.MaxTracksPerCeleb
				)
				rc(trPill, 12)
				trPill.Parent = card

				local fnPill = Instance.new("TextLabel")
				fnPill.Size = UDim2.fromOffset(88, 24)
				fnPill.AnchorPoint = Vector2.new(1, 0)
				fnPill.Position = UDim2.new(1, -14, 0, 14)
				fnPill.BackgroundColor3 = P.GreenSoft
				fnPill.Font = Enum.Font.GothamBold
				fnPill.TextSize = 11
				fnPill.TextColor3 = P.GreenText
				fnPill.Text = string.format(
					"%s %s",
					if currentLang == "RU" then "Слуш.:" else "Fans:",
					EconomyMath.formatNumber(owned.Listeners)
				)
				rc(fnPill, 12)
				fnPill.Parent = card

				-- Studio recording bar if in Studio
				if isRec and owned.StudioFinishTime then
					local rem = math.max(0, owned.StudioFinishTime - os.time())
					local prog = math.clamp(1 - rem / math.max(1, celeb.StudioDurationSec), 0.05, 1)
					local recLbl = Instance.new("TextLabel")
					recLbl.Size = UDim2.fromOffset(110, 14)
					recLbl.AnchorPoint = Vector2.new(1, 0)
					recLbl.Position = UDim2.new(1, -16, 0, 50)
					recLbl.BackgroundTransparency = 1
					recLbl.Font = Enum.Font.GothamBold
					recLbl.TextSize = 11
					recLbl.TextColor3 = P.Cyan
					recLbl.TextXAlignment = Enum.TextXAlignment.Right
					recLbl.Text =
						string.format("%d%% • 00:%02d", math.floor(prog * 100), rem % 60)
					recLbl.Parent = card

					local sb = Instance.new("Frame")
					sb.Size = UDim2.new(1, -130, 0, 6)
					sb.Position = UDim2.fromOffset(112, 68)
					sb.BackgroundColor3 = P.Soft
					rc(sb, 3)
					sb.Parent = card
					local sf = Instance.new("Frame")
					sf.Size = UDim2.fromScale(prog, 1)
					sf.BackgroundColor3 = P.Cyan
					rc(sf, 3)
					sf.Parent = sb
				end

				-- Full-width sleek 3-segment control (OnStage / Ads / Studio)
				local seg = Instance.new("Frame")
				seg.Size = UDim2.new(1, -128, 0, 36)
				seg.Position = UDim2.fromOffset(112, 78)
				seg.BackgroundColor3 = P.Soft
				rc(seg, 12)
				seg.Parent = card
				local sl = Instance.new("UIListLayout")
				sl.FillDirection = Enum.FillDirection.Horizontal
				sl.SortOrder = Enum.SortOrder.LayoutOrder
				sl.Padding = UDim.new(0, 4)
				sl.Parent = seg
				local sp = Instance.new("UIPadding")
				sp.PaddingTop = UDim.new(0, 3)
				sp.PaddingBottom = UDim.new(0, 3)
				sp.PaddingLeft = UDim.new(0, 3)
				sp.PaddingRight = UDim.new(0, 3)
				sp.Parent = seg

				local states = {
					{ Id = "OnStage", Key = "BTN_STATE_STAGE", Col = P.Dark },
					{ Id = "Ads", Key = "BTN_STATE_ADS", Col = P.Green },
					{ Id = "Studio", Key = "BTN_STATE_STUDIO", Col = P.Cyan },
				}
				for idx, sItem in states do
					local act = owned.State == sItem.Id
					local btn = makeBtn(
						seg,
						celeb.Id .. "_" .. sItem.Id,
						Localization.Get(currentLang, sItem.Key),
						UDim2.new(0.333, -3, 1, 0),
						if act then sItem.Col else P.Surface,
						if act then Color3.new(1, 1, 1) else P.Muted,
						9,
						function()
							local pending =
								currentState.Music.Artists[celeb.Id].Tracks[owned.TracksReleased + 1]
							if sItem.Id == "Studio" and pending and pending.Status == "Ready" then
								page = 4
								selectTab("Music", true)
							else
								callbacks.SetCelebState(celeb.Id, sItem.Id)
							end
						end
					)
					btn.LayoutOrder = idx
				end
			else
				-- Unhired card: chips + emerald Sign button
				local chipRow = Instance.new("ScrollingFrame")
				chipRow.CanvasSize = UDim2.fromOffset(0, 0)
				chipRow.AutomaticCanvasSize = Enum.AutomaticSize.X
				chipRow.ScrollBarThickness = 2
				chipRow.BorderSizePixel = 0
				chipRow.Size = UDim2.new(1, -125, 0, 32)
				chipRow.Position = UDim2.fromOffset(112, 70)
				chipRow.BackgroundTransparency = 1
				chipRow.Parent = card
				local cLay = Instance.new("UIListLayout")
				cLay.FillDirection = Enum.FillDirection.Horizontal
				cLay.Padding = UDim.new(0, 6)
				cLay.Parent = chipRow

				local allOk = currentState.ManagerLevel >= celeb.Requirements.ManagerLevel
				makeChip(
					chipRow,
					(if allOk then "✓ " else "🔒 ") .. "Lv." .. celeb.Requirements.ManagerLevel,
					if allOk then P.GreenSoft else P.Soft,
					if allOk then P.GreenText else P.Muted
				)
				for _, uid in UpgradeConfig.Order do
					local req = (celeb.Requirements :: any)[uid]
					if req then
						local ok = currentState.Upgrades[uid] >= req
						if not ok then
							allOk = false
						end
						makeChip(
							chipRow,
							(if ok then "✓ " else "🔒 ") .. uid .. " " .. req,
							if ok then P.GreenSoft else P.Soft,
							if ok then P.GreenText else P.Muted
						)
					end
				end

				local canBuy = allOk and currentState.Cash >= celeb.ContractPrice
				local signBtn = makeBtn(
					card,
					"Sign_" .. celeb.Id,
					string.format(
						"%s\n$%s",
						Localization.Get(currentLang, "BTN_SIGN"),
						EconomyMath.formatNumber(celeb.ContractPrice)
					),
					UDim2.fromOffset(146, 52),
					if canBuy then P.Green else P.Soft,
					if canBuy then Color3.new(1, 1, 1) else P.Muted,
					14,
					function()
						if allOk then
							callbacks.SignCeleb(celeb.Id)
						end
					end
				)
				signBtn.AnchorPoint = Vector2.new(1, 0.5)
				signBtn.Position = UDim2.new(1, -12, 0, 34)
			end
		end
	end

	local function buildCareer()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_CAREER"))
		if currentState.MaxArena then
			local trophy = Instance.new("TextLabel")
			trophy.Name = "ArenaTrophy"
			trophy.Size = UDim2.new(1, -4, 0, 64)
			trophy.BackgroundColor3 = P.AmberSoft
			trophy.TextColor3 = P.AmberText
			trophy.Text = if currentLang == "RU"
				then "🏆  МАКСИМАЛЬНАЯ АРЕНА ★"
				else "🏆  MAX ARENA ★"
			trophy.Font = Enum.Font.GothamBlack
			trophy.TextSize = 16
			rc(trophy, 16)
			st(trophy, P.Hairline, 1)
			trophy.Parent = scroll
		end
		for order, lvlDef in LevelConfig.List do
			local unlocked = currentState.ManagerLevel >= lvlDef.Level
			local claimed = currentState.ClaimedLevels[tostring(lvlDef.Level)] == true
			local card = makeSurface(
				scroll,
				"LvlCard_" .. lvlDef.Level,
				UDim2.new(1, -4, 0, 66),
				P.Surface,
				16
			)
			card.LayoutOrder = order

			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.fromOffset(52, 38)
			pill.Position = UDim2.fromOffset(14, 14)
			pill.BackgroundColor3 = if unlocked then P.AmberSoft else P.Soft
			pill.Font = Enum.Font.GothamBlack
			pill.TextSize = 14
			pill.TextColor3 = if unlocked then P.AmberText else P.Muted
			pill.Text = "Lv." .. lvlDef.Level
			rc(pill, 10)
			pill.Parent = card

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -240, 0, 22)
			nameLbl.Position = UDim2.fromOffset(80, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 15
			nameLbl.TextColor3 = P.Text
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = Localization.Get(currentLang, lvlDef.TitleKey)
			nameLbl.Parent = card

			local rewLbl = Instance.new("TextLabel")
			rewLbl.Size = UDim2.new(1, -240, 0, 18)
			rewLbl.Position = UDim2.fromOffset(80, 36)
			rewLbl.BackgroundTransparency = 1
			rewLbl.Font = Enum.Font.GothamMedium
			rewLbl.TextSize = 12
			rewLbl.TextColor3 = P.GreenText
			rewLbl.TextXAlignment = Enum.TextXAlignment.Left
			rewLbl.Text = string.format(
				"+$%s  •  +%d%% Global",
				EconomyMath.formatNumber(lvlDef.CashReward),
				math.floor(lvlDef.GlobalBonus * 100 + 0.5)
			)
			rewLbl.Parent = card

			local btn = makeBtn(
				card,
				"Lvl_" .. lvlDef.Level,
				if claimed
					then Localization.Get(currentLang, "BTN_CLAIMED")
					elseif unlocked then Localization.Get(currentLang, "BTN_CLAIM")
					else string.format("%d XP", lvlDef.XpRequired),
				UDim2.fromOffset(132, 40),
				if claimed then P.Soft elseif unlocked then P.Amber else P.Soft,
				if unlocked and not claimed then Color3.new(1, 1, 1) else P.Muted,
				12,
				function()
					if unlocked and not claimed then
						callbacks.ClaimLevelReward(lvlDef.Level)
					end
				end
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -14, 0.5, 0)
		end
	end

	local function buildCodex()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_CODEX"))
		local unlockedFans = currentState.UnlockedFans or {}
		local claimedCodex = currentState.ClaimedCodexRewards or {}
		local unlockedCount = 0
		for _, def in FanCodexConfig.List do
			if unlockedFans[def.Id] then
				unlockedCount += 1
			end
		end
		local codexHdr = makeSurface(scroll, "CodexHeader", UDim2.new(1, -4, 0, 44), P.BlueSoft, 14)
		codexHdr.LayoutOrder = 100
		local cTitle = Instance.new("TextLabel")
		cTitle.Size = UDim2.new(1, -24, 1, 0)
		cTitle.Position = UDim2.fromOffset(16, 0)
		cTitle.BackgroundTransparency = 1
		cTitle.Font = Enum.Font.GothamBlack
		cTitle.TextSize = 14
		cTitle.TextColor3 = P.BlueText
		cTitle.TextXAlignment = Enum.TextXAlignment.Left
		cTitle.Text = string.format(
			"%s (%d / %d)",
			if currentLang == "RU" then "КОДЕКС ФАНАТОВ" else "FAN CODEX",
			unlockedCount,
			#FanCodexConfig.List
		)
		cTitle.Parent = codexHdr

		for idx, def in FanCodexConfig.List do
			local got = unlockedFans[def.Id] == true
			local took = claimedCodex[def.Id] == true
			local rarCol = if def.Rarity == "Legendary"
				then P.Amber
				elseif def.Rarity == "Epic" then Color3.fromHex("#A855F7")
				elseif def.Rarity == "Rare" then P.Blue
				else P.Green
			local fCard =
				makeSurface(scroll, "Codex_" .. def.Id, UDim2.new(1, -4, 0, 58), P.Surface, 14)
			fCard.LayoutOrder = 100 + idx
			local strip = Instance.new("Frame")
			strip.Size = UDim2.new(0, 4, 1, -18)
			strip.Position = UDim2.fromOffset(0, 9)
			strip.BackgroundColor3 = if got then rarCol else P.Hairline
			strip.BorderSizePixel = 0
			rc(strip, 2)
			strip.Parent = fCard

			local fn = Instance.new("TextLabel")
			fn.Size = UDim2.new(1, -135, 0, 22)
			fn.Position = UDim2.fromOffset(16, 9)
			fn.BackgroundTransparency = 1
			fn.Font = Enum.Font.GothamBold
			fn.TextSize = 14
			fn.TextColor3 = if got then P.Text else P.Muted
			fn.TextXAlignment = Enum.TextXAlignment.Left
			fn.Text = if got
				then (if currentLang == "RU" then def.NameRu else def.NameEn)
				else "???"
			fn.Parent = fCard

			local sub = Instance.new("TextLabel")
			sub.Size = UDim2.new(1, -135, 0, 18)
			sub.Position = UDim2.fromOffset(16, 31)
			sub.BackgroundTransparency = 1
			sub.Font = Enum.Font.GothamMedium
			sub.TextSize = 11
			sub.TextColor3 = if got then rarCol else P.Muted
			sub.TextXAlignment = Enum.TextXAlignment.Left
			sub.Text = string.format(
				"%s • x%.1f",
				if currentLang == "RU"
					then FanCodexConfig.RarityLabelsRu[def.Rarity]
					else FanCodexConfig.RarityLabelsEn[def.Rarity],
				FanCodexConfig.MinimumHype[def.Rarity]
			)
			sub.TextScaled = true
			local sizeLimit = Instance.new("UITextSizeConstraint")
			sizeLimit.MaxTextSize, sizeLimit.Parent = 11, sub
			fn.TextScaled = true
			local nameLimit = Instance.new("UITextSizeConstraint")
			nameLimit.MaxTextSize, nameLimit.Parent = 14, fn
			sub.Parent = fCard

			local fBtn = makeBtn(
				fCard,
				"ClaimCodex_" .. def.Id,
				if took
					then Localization.Get(currentLang, "BTN_CLAIMED")
					elseif got then ("+$" .. EconomyMath.formatNumber(def.RewardCash))
					else (if currentLang == "RU" then "Закрыт" else "Locked"),
				UDim2.fromOffset(124, 34),
				if took then P.Soft elseif got then rarCol else P.Soft,
				if got and not took then Color3.new(1, 1, 1) else P.Muted,
				11,
				function()
					if got and not took then
						callbacks.ClaimCodexReward(def.Id)
					end
				end
			)
			fBtn.AnchorPoint = Vector2.new(1, 0.5)
			fBtn.Position = UDim2.new(1, -12, 0.5, 0)
		end
	end

	local function buildVenue()
		local narrow = layoutKey:sub(-1) == "2"
		local scroll = makeSubPage("")
		local header = contentArea:FindFirstChild("SubHeader")
		if header then
			header:Destroy()
		end
		rotateVenue, refreshVenue = VenueView.mount(
			contentArea,
			scroll,
			currentState,
			currentLang == "RU",
			callbacks.BuyUpgrade,
			compact,
			narrow
		)
		local prCard = makeSurface(
			scroll,
			"PrBoostCard",
			UDim2.new(1, -4, 0, if narrow then 120 else 72),
			P.BlueSoft,
			16
		)
		prCard.LayoutOrder = 99
		local prTitle = Instance.new("TextLabel")
		prTitle.Size = UDim2.new(1, if narrow then -30 else -210, 0, 22)
		prTitle.Position = UDim2.fromOffset(18, 13)
		prTitle.BackgroundTransparency = 1
		prTitle.Font = Enum.Font.GothamBlack
		prTitle.TextSize = 15
		prTitle.TextColor3 = P.BlueText
		prTitle.TextXAlignment = Enum.TextXAlignment.Left
		prTitle.Text = "📣 " .. Localization.Get(currentLang, "BTN_PR_BOOST")
		prTitle.TextScaled = narrow
		prTitle.Parent = prCard
		local prSub = Instance.new("TextLabel")
		prSub.Size = UDim2.new(1, if narrow then -30 else -210, 0, 18)
		prSub.Position = UDim2.fromOffset(18, 38)
		prSub.BackgroundTransparency = 1
		prSub.Font = Enum.Font.GothamMedium
		prSub.TextSize = 12
		prSub.TextColor3 = P.Muted
		prSub.TextXAlignment = Enum.TextXAlignment.Left
		prSub.Text = string.format(
			"+%d XP  •  +%d 👥",
			EconomyConfig.PrBoostXpReward,
			EconomyConfig.PrBoostListenersReward
		)
		prSub.TextScaled = narrow
		prSub.Parent = prCard
		local prCost = currentState.PrBoostCost or 500
		local prBtn = makeBtn(
			prCard,
			"PrBoost",
			"$" .. EconomyMath.formatNumber(prCost),
			UDim2.fromOffset(162, 42),
			if currentState.Cash >= prCost then P.Blue else P.Soft,
			if currentState.Cash >= prCost then Color3.new(1, 1, 1) else P.Muted,
			12,
			function()
				callbacks.BuyPrBoost()
			end
		)
		prBtn.AnchorPoint = Vector2.new(1, 0.5)
		prBtn.Position = if narrow then UDim2.new(1, -10, 1, -31) else UDim2.new(1, -14, 0.5, 0)
		if narrow then
			prBtn.Size = UDim2.new(1, -20, 0, 42)
		end
	end

	local function buildStyle()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_STYLE"))
		local ord = 1
		for presetId, def in CustomizationConfig.ColorPresets do
			if not def.RequiresVip then
				local active = currentState.Customization.ColorPreset == presetId
				local col = Color3.fromRGB(def.Color[1], def.Color[2], def.Color[3])
				local row = makeSurface(
					scroll,
					"Style_" .. presetId,
					UDim2.new(1, -4, 0, 56),
					P.Surface,
					14
				)
				row.LayoutOrder = ord
				ord += 1
				local swatch = Instance.new("Frame")
				swatch.Size = UDim2.fromOffset(34, 34)
				swatch.Position = UDim2.fromOffset(14, 11)
				swatch.BackgroundColor3 = col
				rc(swatch, 10)
				swatch.Parent = row
				local b = makeBtn(
					row,
					"Color_" .. presetId,
					(if active then "✓ " else "") .. presetId,
					UDim2.fromOffset(156, 36),
					if active then col else P.Soft,
					if active then Color3.new(1, 1, 1) else P.Text,
					10,
					function()
						callbacks.SetCustomization(presetId, currentState.Customization.ThemeId)
					end
				)
				b.AnchorPoint = Vector2.new(1, 0.5)
				b.Position = UDim2.new(1, -14, 0.5, 0)
			end
		end
		for themeId, tdef in CustomizationConfig.Themes do
			local active = currentState.Customization.ThemeId == themeId
			local b = makeBtn(
				scroll,
				"Theme_" .. themeId,
				string.format(
					"%s%s  (Lv.%d)",
					if active then "✓ " else "",
					Localization.Get(currentLang, "THEME_" .. themeId),
					tdef.RequiredLevel
				),
				UDim2.new(1, -4, 0, 48),
				if active then P.Blue else P.Surface,
				if active then Color3.new(1, 1, 1) else P.Text,
				14,
				function()
					callbacks.SetCustomization(currentState.Customization.ColorPreset, themeId)
				end
			)
			b.LayoutOrder = ord
			ord += 1
			st(b, P.Hairline, 1)
		end
	end

	local function buildShop()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_SHOP"))
		local note = makeSurface(scroll, "ShopNote", UDim2.new(1, -4, 0, 48), P.AmberSoft, 14)
		note.LayoutOrder = 1
		local nl = Instance.new("TextLabel")
		nl.Size = UDim2.new(1, -24, 1, -8)
		nl.Position = UDim2.fromOffset(12, 4)
		nl.BackgroundTransparency = 1
		nl.Font = Enum.Font.GothamBold
		nl.TextSize = 12
		nl.TextColor3 = P.AmberText
		nl.TextWrapped = true
		nl.Text = Localization.Get(currentLang, "SHOP_NOTE")
		nl.Parent = note

		local ord = 2
		for _, key in MonetizationConfig.GamePassOrder do
			local pass = MonetizationConfig.GamePasses[key]
			if pass then
				local card = makeSurface(
					scroll,
					"ShopPass_" .. pass.Key,
					UDim2.new(1, -4, 0, 66),
					P.Surface,
					16
				)
				card.LayoutOrder = ord
				ord += 1
				local tierCol = if pass.Tier == "Impulse"
					then P.Green
					elseif pass.Tier == "Anchor" then P.Rose
					else P.Blue
				local stripe = Instance.new("Frame")
				stripe.Size = UDim2.new(0, 4, 1, -20)
				stripe.Position = UDim2.fromOffset(0, 10)
				stripe.BackgroundColor3 = tierCol
				stripe.BorderSizePixel = 0
				rc(stripe, 2)
				stripe.Parent = card

				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.new(1, -170, 0, 22)
				titleLbl.Position = UDim2.fromOffset(18, 12)
				titleLbl.BackgroundTransparency = 1
				titleLbl.Font = Enum.Font.GothamBlack
				titleLbl.TextSize = 15
				titleLbl.TextColor3 = P.Text
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				titleLbl.Text = Localization.Get(currentLang, pass.TitleKey)
				titleLbl.Parent = card

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -170, 0, 18)
				descLbl.Position = UDim2.fromOffset(18, 36)
				descLbl.BackgroundTransparency = 1
				descLbl.Font = Enum.Font.GothamMedium
				descLbl.TextSize = 11
				descLbl.TextColor3 = P.Muted
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.Text = Localization.Get(currentLang, pass.DescKey)
				descLbl.Parent = card

				local btn = makeBtn(
					card,
					"BuyPass_" .. pass.Key,
					pass.FallbackRobux .. " R$",
					UDim2.fromOffset(118, 40),
					P.Dark,
					P.Light,
					12,
					function()
						callbacks.ShopNote()
					end
				)
				btn.AnchorPoint = Vector2.new(1, 0.5)
				btn.Position = UDim2.new(1, -14, 0.5, 0)
			end
		end

		for _, key in MonetizationConfig.DevProductOrder do
			local prod = MonetizationConfig.DevProducts[key]
			if prod then
				local card = makeSurface(
					scroll,
					"ShopProd_" .. prod.Key,
					UDim2.new(1, -4, 0, 62),
					P.BlueSoft,
					16
				)
				card.LayoutOrder = ord
				ord += 1
				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.new(1, -170, 0, 22)
				titleLbl.Position = UDim2.fromOffset(18, 10)
				titleLbl.BackgroundTransparency = 1
				titleLbl.Font = Enum.Font.GothamBlack
				titleLbl.TextSize = 14
				titleLbl.TextColor3 = P.BlueText
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				titleLbl.Text = Localization.Get(currentLang, prod.TitleKey)
				titleLbl.Parent = card
				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -170, 0, 18)
				descLbl.Position = UDim2.fromOffset(18, 34)
				descLbl.BackgroundTransparency = 1
				descLbl.Font = Enum.Font.GothamMedium
				descLbl.TextSize = 11
				descLbl.TextColor3 = P.Muted
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.Text = Localization.Get(currentLang, prod.DescKey)
				descLbl.Parent = card
				local btn = makeBtn(
					card,
					"BuyProd_" .. prod.Key,
					prod.FallbackRobux .. " R$",
					UDim2.fromOffset(118, 38),
					P.Blue,
					Color3.new(1, 1, 1),
					12,
					function()
						callbacks.ShopNote()
					end
				)
				btn.AnchorPoint = Vector2.new(1, 0.5)
				btn.Position = UDim2.new(1, -14, 0.5, 0)
			end
		end
	end

	local refreshMusic: (() -> ())? = nil
	local function buildMusic()
		local ru = currentLang == "RU"
		local m = currentState.Music
		local fmt = EconomyMath.formatNumber
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_MUSIC"))
		local nav = makeSurface(contentArea, "Sections", UDim2.new(1, 0, 0, 44), P.Surface, 12)
		nav.Position = UDim2.fromOffset(0, 56)
		scroll.Position = UDim2.fromOffset(0, 108)
		scroll.Size = UDim2.new(1, 0, 1, -108)
		if compact then
			local header = contentArea:FindFirstChild("SubHeader")
			if header and header:IsA("Frame") then
				header.Visible = false
			end
			nav.Position = UDim2.fromOffset(0, 0)
			scroll.Position = UDim2.fromOffset(0, 50)
			scroll.Size = UDim2.new(1, 0, 1, -50)
		end
		for i, title in
			(if ru
				then {
					"Главная",
					"Артисты",
					"Треки",
					"Студия",
					"Апгрейды",
				}
				else { "Overview", "Artists", "Tracks", "Studio", "Upgrades" })
		do
			local b = makeBtn(
				nav,
				"Section" .. i,
				title,
				UDim2.new(0.2, -4, 1, -4),
				if page == i then P.GreenSoft else P.Surface,
				if page == i then P.GreenText else P.Muted,
				10,
				function()
					page = i
					selectTab("Music", true)
				end
			)
			b.Position = UDim2.new(0.2 * (i - 1), 2, 0, 2)
		end
		if page == 1 or page == 2 then
			local width = math.max(screenGui.AbsoluteSize.X, root.AbsoluteSize.X)
			local dash = MusicDashboard.mount({
				scroll = scroll,
				tr = function(russian: string, english: string): string
					return if ru then russian else english
				end,
				fmt = fmt,
				get = function()
					return currentState
				end,
				getSelected = function()
					return selectedArtist
				end,
				setSelected = function(id: string)
					selectedArtist = id
				end,
				artists = CelebConfig.List,
				byId = CelebConfig.ById,
				name = function(def: CelebConfig.CelebDef)
					return Localization.Get(currentLang, def.NameKey)
				end,
				portrait = function(
					parent: Instance,
					id: string,
					size: UDim2,
					bg: Color3,
					radius: number
				)
					return makeArtistViewport(parent, id, size, bg, radius, true)
				end,
				narrow = width < 805,
				columns = if width < 520 then 2 elseif width < 805 then 3 else 5,
				samples = streamSamples,
				portraitsOnly = page == 2,
				buy = function(key: string, level: number)
					callbacks.MusicAction("Upgrade", key, level)
				end,
				onStudio = function()
					page = 4
					selectTab("Music", true)
				end,
			})
			refreshMusic = function()
				local head = contentArea:FindFirstChild("SubHeader")
				local chip = head and head:FindFirstChild("Rate")
				if chip and chip:IsA("TextLabel") then
					chip.Text = string.format(
						"$%s   +$%.2f/s",
						fmt(currentState.Cash),
						currentState.Music.Rate
					)
				end
				dash()
			end
			local redraw = refreshMusic
			if redraw then
				redraw()
			end
			return
		end
		local cards: { any } = {}
		local order = 0
		local function row(
			title: string,
			details: string,
			action: string?,
			click: (() -> ())?,
			art: number?,
			cost: number?
		)
			order += 1
			local cached = cards[order]
			if cached then
				cached.Title.Text = title
				cached.Info.Text = details
				return
			end
			local entry: any = {}
			cards[order] = entry
			local f = makeSurface(
				scroll,
				"Entry" .. order,
				UDim2.new(1, -5, 0, if action then 132 else 88),
				P.Surface,
				16
			)
			f.LayoutOrder = order
			local x = if art then 84 else 16
			if art then
				local square = makeSurface(
					f,
					"Sleeve",
					UDim2.fromOffset(60, 60),
					Color3.fromHSV(art * 0.173 % 1, 0.52, 0.76),
					10
				)
				square.Position = UDim2.fromOffset(12, 12)
				local disc = makeSurface(square, "Vinyl", UDim2.fromOffset(42, 42), P.Dark, 21)
				disc.Position = UDim2.fromOffset(9, 9)
				makeSurface(disc, "Label", UDim2.fromOffset(16, 16), square.BackgroundColor3, 8).Position =
					UDim2.fromOffset(13, 13)
				local stripe = makeSurface(square, "Band", UDim2.fromOffset(54, 4), P.Light, 2)
				stripe.Rotation = art * 27 % 160
				stripe.Position = UDim2.fromOffset(3, 28)
			end
			for i, str in { title, details } do
				local l = Instance.new("TextLabel")
				l.BackgroundTransparency = 1
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.TextWrapped = true
				l.TextColor3 = if i == 1 then P.GreenText else P.Text
				l.Font = if i == 1 then Enum.Font.GothamBold else Enum.Font.GothamMedium
				l.TextSize = if i == 1 then 16 else 13
				l.Position = UDim2.fromOffset(x, if i == 1 then 7 else 30)
				l.Size = UDim2.new(1, -x - 10, 0, if i == 1 then 24 else 50)
				l.Text = str
				entry[if i == 1 then "Title" else "Info"] = l
				l.Parent = f
			end
			if action and click then
				local lack = if cost then cost - currentState.Cash else 0
				local btn = makeBtn(
					f,
					"Action",
					if lack > 0
						then action .. "   •   " .. (if ru
							then "Не хватает $"
							else "Need $") .. fmt(lack)
						else action,
					UDim2.new(1, -24, 0, 42),
					if lack > 0 then P.Soft else P.GreenSoft,
					P.GreenText,
					12,
					click
				)
				btn.Position = UDim2.fromOffset(12, 81)
				btn.Interactable = lack <= 0
			end
		end
		local function render()
			m = currentState.Music
			local head = contentArea:FindFirstChild("SubHeader")
			local rate = head and head:FindFirstChild("Rate")
			if rate and rate:IsA("TextLabel") then
				rate.Text = string.format("$%s   +$%.2f/s", fmt(currentState.Cash), m.Rate)
			end
			order = 0
			if page == 5 then
				local labels = if ru
					then {
						"Алгоритм волна • прослушивания",
						"Топ-плейлисты • роялти",
						"Баннер главной • слушатели",
					}
					else {
						"Wave algorithm • plays",
						"Top playlists • royalties",
						"Home banner • listeners",
					}
				for i, u in m.Upgrades do
					row(
						labels[i],
						string.format(
							"Lv. %d / 5     +%d%%  →  +%d%%",
							u.Level,
							u.Current,
							u.Next
						),
						if u.Cost
							then (if ru then "Улучшить   $" else "Upgrade   $") .. fmt(
								u.Cost
							)
							else nil,
						function()
							callbacks.MusicAction("Upgrade", u.Key, u.Level + 1)
						end,
						nil,
						u.Cost
					)
				end
			else
				for _, def in CelebConfig.List do
					local id = def.Id
					local a = m.Artists[id]
					if not a then
						continue
					end
					local d = currentState.OwnedCelebs[id]
					local name = Localization.Get(currentLang, def.NameKey)
					if page == 3 then
						for i, t in a.Tracks do
							if t.Status ~= "Live" then
								continue
							end
							row(
								t.Title .. "   /   " .. name,
								string.format(
									if ru
										then "%s стримов   •   популярность %d%%   •   промо %d/3\n$%.2f/с   •   всего $%s"
										else "%s plays   •   popularity %d%%   •   promo %d/3\n$%.2f/s   •   earned $%s",
									fmt(t.Plays),
									t.Popularity,
									t.Promo,
									t.Rate,
									fmt(t.Earned)
								),
								if t.Cost
									then (if ru then "Продвинуть   $" else "Promote   $")
										.. fmt(t.Cost)
									else nil,
								function()
									callbacks.MusicAction("Promote", id, i)
								end,
								def.Tier * 5 + i,
								t.Cost
							)
						end
					else
						local i = a.Count + 1
						local t = a.Tracks[i]
						if t and t.Status == "Ready" then
							row(
								name,
								t.Title,
								if ru then "Дропнуть трек" else "Drop track",
								function()
									callbacks.MusicAction("Drop", id, i)
								end,
								def.Tier * 5 + i
							)
						elseif d.StudioFinishTime then
							local left = math.max(0, d.StudioFinishTime - os.time())
							row(
								name,
								t.Title
									.. "   •   REC   "
									.. math.clamp(
										math.floor(100 * (1 - left / def.StudioDurationSec)),
										0,
										100
									)
									.. "%   •   "
									.. left
									.. "s",
								if ru then "Пауза" else "Pause",
								function()
									callbacks.SetCelebState(id, "Ads")
								end
							)
						else
							row(
								name,
								a.Count
									.. " / 5   •   "
									.. (
										if t
											then t.Title
											else (if ru then "Каталог" else "Catalogue")
									),
								if i > 5
									then nil
									elseif t then (if ru
										then "Продолжить"
										else "Resume")
									else (if ru
										then "Записать бесплатно"
										else "Record for free"),
								function()
									callbacks.SetCelebState(id, "Studio")
								end
							)
						end
					end
				end
				if order == 0 then
					row(
						if ru then "Пока пусто" else "Nothing here yet",
						if ru
							then "Подпиши артиста и выпусти песню в Студии"
							else "Sign an artist and drop a song in Studio"
					)
				end
			end
		end

		render()
		refreshMusic = render
	end
	local function buildSettings()
		local scroll = makeSubPage(Localization.Get(currentLang, "BTN_SETTINGS"))
		local rows = {
			{
				Name = "SetLang",
				Label = if currentLang == "RU" then "Язык интерфейса" else "Language",
				Btn = currentLang,
				Col = P.Blue,
				Fn = callbacks.ToggleLanguage,
			},
			{
				Name = "SetMusic",
				Label = if currentLang == "RU"
					then "Громкость музыки"
					else "Music Volume",
				Btn = math.floor(currentState.Settings.MusicVolume * 100 + 0.5) .. "%",
				Col = P.Green,
				Fn = callbacks.StepMusicVolume,
			},
			{
				Name = "SetSfx",
				Label = if currentLang == "RU" then "Громкость SFX" else "SFX Volume",
				Btn = math.floor(currentState.Settings.SfxVolume * 100 + 0.5) .. "%",
				Col = P.Cyan,
				Fn = callbacks.StepSfxVolume,
			},
			{
				Name = "SetMute",
				Label = if currentLang == "RU" then "Звук" else "Audio",
				Btn = if callbacks.IsMuted()
					then (if currentLang == "RU" then "Выкл." else "Muted")
					else (if currentLang == "RU" then "Вкл." else "On"),
				Col = if callbacks.IsMuted() then P.Rose else P.Slate,
				Fn = callbacks.ToggleMute,
			},
		}
		for ord, r in rows do
			local card = makeSurface(scroll, r.Name, UDim2.new(1, -4, 0, 62), P.Surface, 16)
			card.LayoutOrder = ord
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -180, 1, 0)
			lbl.Position = UDim2.fromOffset(18, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 15
			lbl.TextColor3 = P.Text
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = r.Label
			lbl.Parent = card
			local btn = makeBtn(
				card,
				r.Name .. "_Btn",
				r.Btn,
				UDim2.fromOffset(128, 38),
				r.Col,
				Color3.new(1, 1, 1),
				12,
				r.Fn
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -14, 0.5, 0)
		end
	end

	selectTab = function(tab: TabId, animate: boolean?)
		selectedTab = tab
		if not currentState then
			return
		end
		refreshMusic = nil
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
		elseif tab == "Codex" then
			buildCodex()
		elseif tab == "Venue" then
			buildVenue()
		elseif tab == "Style" then
			buildStyle()
		elseif tab == "Shop" then
			buildShop()
		elseif tab == "Music" then
			buildMusic()
		elseif tab == "Settings" then
			buildSettings()
		end

		if gridCareerBadge then
			gridCareerBadge.Visible = cnt > 0
			gridCareerBadge.Text = tostring(cnt)
		end

		if animate then
			contentArea.Position = UDim2.fromOffset(92, 58)
			TweenService:Create(
				contentArea,
				TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(92, 48) }
			):Play()
		end
	end

	-- Populate left white dock
	for idx, item in dockItems do
		local b = makeBtn(
			dock,
			"Dock_" .. item.Id,
			item.Icon,
			UDim2.fromOffset(44, 44),
			item.Bg,
			item.Fg,
			14,
			function()
				selectTab(item.Id, true)
			end
		)
		b.TextSize = 20
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, 2, 0, 12 + (idx - 1) * 58)

		if item.Id == "Career" then
			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.fromOffset(18, 18)
			badge.AnchorPoint = Vector2.new(0.5, 0.5)
			badge.Position = UDim2.new(1, -2, 0, 2)
			badge.BackgroundColor3 = P.Alert
			badge.Font = Enum.Font.GothamBlack
			badge.TextSize = 10
			badge.TextColor3 = Color3.new(1, 1, 1)
			badge.Text = "1"
			badge.Visible = false
			badge.ZIndex = 12
			rc(badge, 9)
			st(badge, P.Surface, 1.5)
			badge.Parent = b
			dockCareerBadge = badge
		end
	end

	refreshLayout = function()
		if isOpen and currentState then
			selectTab(selectedTab, false)
		end
	end

	local restoreTouch = false
	local function setOpen(open: boolean)
		if isOpen == open then
			return
		end
		isOpen = open
		if open and UserInputService.TouchEnabled and GuiService.TouchControlsEnabled then
			restoreTouch = true
			GuiService.TouchControlsEnabled = false
		elseif not open and restoreTouch then
			GuiService.TouchControlsEnabled = true
			restoreTouch = false
		end
		if open then
			root.Visible = true
			rootScale.Scale = 0.94
			TweenService:Create(
				rootScale,
				TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			selectTab(selectedTab, true)
		else
			local tw = TweenService:Create(
				rootScale,
				TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Scale = 0.95 }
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

	task.spawn(function()
		while root.Parent do
			task.wait(0.05)
			if isOpen then
				clockLbl.Text = if compact
						and selectedTab == "Music"
						and currentState
					then string.format(
						"%s   •   $%s",
						Localization.Get(currentLang, "TAB_MUSIC"),
						EconomyMath.formatNumber(currentState.Cash)
					)
					else os.date("%H:%M") .. "  •  " .. (if currentLang == "RU"
						then "Селеба Сити"
						else "Celeba City")
				local rotate = rotateVenue
				if rotate then
					rotate()
				end
				local hc = heroClone
				if hc and hc.Parent then
					local yaw = math.sin(os.clock() * 1.3) * math.rad(14)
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
			local previous = currentState
			local sameLanguage = currentLang == lang
			currentState = state
			if state.Music and type(state.Music.Plays) == "number" then
				local n = os.clock()
				local last = streamSamples[#streamSamples]
				if not last or n - last.T >= 15 then
					table.insert(streamSamples, { T = n, P = state.Music.Plays })
				end
				while #streamSamples > 1 and n - streamSamples[1].T > 300 do
					table.remove(streamSamples, 1)
				end
			end
			currentLang = lang
			musicBtn.Text = "♫  " .. Localization.Get(lang, "TAB_MUSIC")
			langPill.Text = lang
			local cnt = countClaimableLevels(state)
			if dockCareerBadge then
				dockCareerBadge.Visible = cnt > 0
				dockCareerBadge.Text = tostring(cnt)
			end
			if isOpen then
				local refresh = refreshVenue
				if
					refresh
					and previous
					and sameLanguage
					and (not state.Music or (previous.Music and previous.Music.Count == state.Music.Count))
					and previous.PrBoostCost == state.PrBoostCost
					and (previous.Cash >= state.PrBoostCost) == (state.Cash >= state.PrBoostCost)
					and (previous.OwnedCelebs.twelve_twelve ~= nil)
						== (state.OwnedCelebs.twelve_twelve ~= nil)
				then
					local same = true
					for _, id in UpgradeConfig.Order do
						if previous.Upgrades[id] ~= state.Upgrades[id] then
							same = false
							break
						end
					end
					if same then
						refresh(state.Cash)
						return
					end
				end
				local update = refreshMusic
				if
					update
					and previous
					and sameLanguage
					and ((selectedTab == "Music" and page <= 2) or previous.Cash == state.Cash)
					and previous.ManagerLevel == state.ManagerLevel
					and previous.Music
					and state.Music
					and (
						(selectedTab == "Music" and page <= 2)
						or previous.Music.Count == state.Music.Count
					)
				then
					local changed = false
					for id, d in state.OwnedCelebs do
						local prev = previous.OwnedCelebs[id]
						if
							not prev
							or prev.State ~= d.State
							or prev.TracksReleased ~= d.TracksReleased
						then
							changed = true
							break
						end
					end
					if not changed then
						update()
						return
					end
				end
				local old = contentArea:FindFirstChild("TabScroll")
				local pos = if old and old:IsA("ScrollingFrame")
					then old.CanvasPosition
					else Vector2.zero
				selectTab(selectedTab, false)
				local fresh = contentArea:FindFirstChild("TabScroll")
				if fresh and fresh:IsA("ScrollingFrame") then
					task.defer(function()
						if fresh.Parent then
							fresh.CanvasPosition = pos
						end
					end)
				end
			end
		end,
	}
end

return TabletUI
