--!strict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)

-- Evening slate tablet surfaces shared across all open tabs.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CelebConfig = require(Shared:WaitForChild("Config"):WaitForChild("CelebConfig"))
local EconomyConfig = require(Shared.Config.EconomyConfig)
local CustomizationConfig =
	require(Shared:WaitForChild("Config"):WaitForChild("CustomizationConfig"))
local FanCodexConfig = require(Shared:WaitForChild("Config"):WaitForChild("FanCodexConfig"))
local LevelConfig = require(Shared:WaitForChild("Config"):WaitForChild("LevelConfig"))
local CharacterFactory = require(Shared.Systems.CharacterFactory)
local Localization = require(Shared:WaitForChild("Config"):WaitForChild("Localization"))
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("UpgradeConfig"))
local EconomyMath = require(Shared:WaitForChild("Math"):WaitForChild("EconomyMath"))

local Prism=require(script.Parent.PrismUI)

export type TabId =
	"Home"
	| "Artists"
	| "Career"
	| "Codex"
	| "Venue"
	| "Style"
	| "Settings"
	| "Music"

export type Callbacks = {
	MusicAction: (string, string, number, number?) -> (),
 RecordNow: (string) -> (),
	SignCeleb: (celebId: string) -> (),
	SetCelebState: (celebId: string, state: string) -> (),
	BuyUpgrade: (upgradeId: string) -> (),
	BuyPrBoost: () -> (),
	ClaimLevelReward: (level: number) -> (),
	ClaimCodexReward: (fanId: string) -> (),
	SetCustomization: (presetId: string, themeId: string) -> (),
	StartConcert: () -> (),
	ToggleLanguage: () -> (),
	MountSettings: (GuiObject) -> (),
	IsConcertActive: () -> boolean,
 GetEndsAt: () -> number,
	Close: () -> (),
}

export type TabletHandle = {
	Root: Frame,
	Toggle: () -> (),
	SetOpen: (open: boolean) -> (),
    OpenTab: (tab: TabId) -> (),
	IsOpen: () -> boolean,
	UpdateState: (state: any, lang: Localization.Lang) -> (),
}

local P = {
	Bezel = Color3.fromHex("#0E1320"),
	BgTop = Color3.fromHex("#171E2E"),
	BgBottom = Color3.fromHex("#131927"),
	Surface = Color3.fromHex("#20293D"),
	Soft = Color3.fromHex("#2A354E"),
	Hairline = Color3.fromHex("#33415C"),
	Dark = Color3.fromHex("#0E1320"),
	DarkMuted = Color3.fromHex("#253145"),

	Text = Color3.fromHex("#E8EEF8"),
	Muted = Color3.fromHex("#94A3B8"),
	Light = Color3.fromHex("#E8EEF8"),
	LightMuted = Color3.fromHex("#BFCDDB"),

	Blue = Color3.fromHex("#3B82F6"),
	BlueSoft = Color3.fromHex("#233D61"),
	BlueText = Color3.fromHex("#8BC5FF"),
	Green = Color3.fromHex("#10B981"),
	GreenSoft = Color3.fromHex("#193F40"),
	GreenText = Color3.fromHex("#6DE5B2"),
	Amber = Color3.fromHex("#F59E0B"),
	AmberSoft = Color3.fromHex("#493922"),
	AmberText = Color3.fromHex("#FFD180"),
	Orange = Color3.fromHex("#F97316"),
	Rose = Color3.fromHex("#F43F5E"),
	RoseSoft = Color3.fromHex("#492A3D"),
	RoseText = Color3.fromHex("#FF99AD"),
	Slate = Color3.fromHex("#475569"),
	Alert = Color3.fromHex("#EF4444"),
	Cyan = Color3.fromHex("#60D7EE"),
	CyanSoft = Color3.fromHex("#204256"),
}


local Art = require(Shared.Systems.Placement)
local TRACKS= (CelebConfig :: any).TracksPerArtist or (CelebConfig :: any).MaxTracksPerCeleb or 5
local STAGE_MAX=(UpgradeConfig :: any).MaxStage or UpgradeConfig.ById.Stage.MaxLevel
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

local function attachSpring(btn:GuiButton) Prism.spring(btn) end





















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

		onClick()
	end)
	b.Parent = parent
	return b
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
local function createArtistViewport(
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
	if not src then
		local folder=ReplicatedStorage:FindFirstChild("CustomAssets")
		local library=folder and folder:FindFirstChild("Artists")
		src=library and library:FindFirstChild(CelebConfig.ById[celebId].CustomAssetName)
	end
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
			then head.Position - Vector3.new(0, 0.57, 0)
			else cf.Position + Vector3.new(0, sz.Y * 0.11, 0)
		local look = if clone.PrimaryPart
			then clone.PrimaryPart.CFrame.LookVector
			else Vector3.new(0, 0, 1)
		local camDist = if portrait then math.max(sz.Y * 1.03, 5.3) else math.max(sz.Y * 1.55, 6.2)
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
	for _,def in FanCodexConfig.List do
		if state.UnlockedFans[def.Id] and not state.ClaimedCodexRewards[def.Id] then n+=1 end
	end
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

local function pulse(target:GuiObject)
	if target:FindFirstChild("GuidePulse") then return end
	local ring=Instance.new("UIStroke")
	ring.Name="GuidePulse"
	ring.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	ring.Color=Color3.fromHex("FFE58C")
	ring.Thickness=2
	ring.Parent=target
	if target:IsA("GuiButton") then Art.guideArrow(target,ring) end
	TweenService:Create(ring,TweenInfo.new(.68,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Thickness=4,Transparency=.74}):Play()
end
function TabletUI.Create(screenGui: ScreenGui, callbacks: Callbacks): TabletHandle
	local isOpen = false
	local selectedTab: TabId = "Home"
	local currentState: any = nil
	local currentLang: Localization.Lang = "RU"
	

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

	-- Slate gradient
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

	-- ===== Main navigation =====
	local dock = Instance.new("ScrollingFrame")
	dock.Name = "LeftDock"
	dock.Size = UDim2.new(0, 68, 1, -24)
 dock.CanvasSize=UDim2.fromOffset(0,438)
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

	local dockItems: {{Id: TabId, Ru:string, En:string}}={
		{Id="Home",Ru="Главная",En="Home"},
		{Id="Artists",Ru="Артисты",En="Artists"},
		{Id="Venue",Ru="Арена",En="Arena"},
		{Id="Music",Ru="Спотикайф",En="Music"},
		{Id="Codex",Ru="Награды",En="Rewards"},
	}
	local dockCareerBadge: TextLabel? = nil
	

	-- ===== Top Bar (status + clean circular X close) =====
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, -104, 0, 38)
	topBar.Position = UDim2.fromOffset(92, 10)
	topBar.BackgroundTransparency = 1
	topBar.Parent = screen

	local clockLbl = Instance.new("TextLabel")
	clockLbl.Size = UDim2.new(1,-104,0,28)
	clockLbl.TextTruncate = Enum.TextTruncate.AtEnd
	clockLbl.Position = UDim2.fromOffset(2, 5)
	clockLbl.BackgroundTransparency = 1
	clockLbl.Font = Enum.Font.GothamBold
	clockLbl.TextSize = 12
	clockLbl.TextColor3 = P.Muted
	clockLbl.TextXAlignment = Enum.TextXAlignment.Left
	clockLbl.Text = "19:45  •  "..Brand.CityNameRu
	clockLbl.Parent = topBar

	local closeBtn = makeBtn(
		topBar,
		"CloseTablet",
		"×",
		UDim2.fromOffset(46,46),
		Color3.fromHex("F13658"),
		Color3.new(1,1,1),
		26,
		function() end
	)
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, -2, 0.5, 0)
	closeBtn.Font=Enum.Font.GothamBold
	closeBtn.TextSize=26
	local closeCorner=closeBtn:FindFirstChildOfClass("UICorner")
	if closeCorner then closeCorner.CornerRadius=UDim.new(1,0) end

	-- ===== Content Area =====
	local contentArea = Instance.new("Frame")
	contentArea.Name = "ContentArea"
	contentArea.Size = UDim2.new(1, -104, 1, -60)
	contentArea.Position = UDim2.fromOffset(92, 48)
	contentArea.BackgroundTransparency = 1
	contentArea.ClipsDescendants = true
	contentArea.Parent = screen

	local host=contentArea
 type Page={root:Frame,key:string,updates:{()->()},artist:string?}
 local musicListPosition=Vector2.zero
 local pages:{[string]:Page}={}
 local active:Page?=nil
 local function bind(fn:()->())
  local page=assert(active)
  table.insert(page.updates,fn)
  fn()
 end
 local function put(node:any,k:string,v:any)
  if node[k]~=v then node[k]=v end
 end
 local function tickPage(page:Page)
  for _,update in page.updates do update() end
 end
 local arenaViews:{[string]:ViewportFrame}={}
 local portraits:{[string]:ViewportFrame}={}
 local function makeArtistViewport(parent:Instance,id:string,size:UDim2,color:Color3,radius:number,portrait:boolean)
  local key=selectedTab.."/"..id
  local view=portraits[key]
  if not view then
   view=createArtistViewport(parent,id,size,color,radius,portrait)
   portraits[key]=view
  else
   view.Size=size
   view.Parent=parent
  end
  return view
 end
 local selectedMusicArtistId:string?=nil
 local expandedStyle=false
 local function hasMusicReleases(state:any):boolean
  return state.Music.Count>0 and countOwnedArtists(state)>0
 end
local function stamp(tab:TabId):string
  local s=currentState
  local parts={layoutKey,currentLang}
  local function add(v:any) table.insert(parts,tostring(v)) end
  if tab=="Settings" then return "settings" end
  if tab=="Artists" or tab=="Career" then add(s.ManagerLevel) end
  if tab=="Home" then add(s.ActiveStageCeleb);add(s.Quest and s.Quest.Id);add(countOwnedArtists(s)==0)
  elseif tab=="Music" or tab=="Artists" then
   if tab=="Music" then
    add(selectedMusicArtistId or "list")
    add(hasMusicReleases(s))
   end
   for _,def in CelebConfig.List do
    local owned=s.OwnedCelebs[def.Id]
    add(owned~=nil)
    if tab=="Music" and owned then add(s.Music.Artists[def.Id]~=nil) end
   end
   if tab=="Artists" then for _,k in UpgradeConfig.Order do add(s.Upgrades[k]) end end
  elseif tab=="Venue" then
 add(expandedStyle);add(s.Passes and s.Passes.MegaArena);add(s.ArenaStyle)
   for _,k in UpgradeConfig.Order do add(s.Upgrades[k]) end
   add(s.MaxArena);add(next(s.OwnedCelebs)~=nil);add(s.Music.Count>0)
  elseif tab=="Style" then add(s.Customization.ThemeId);add(s.Customization.ColorPreset)
  elseif tab=="Codex" then
   for _,def in FanCodexConfig.List do add(s.UnlockedFans[def.Id]);add(s.ClaimedCodexRewards[def.Id]) end
  elseif tab=="Career" then
   add(s.MaxArena)
   for _,def in LevelConfig.List do add(s.ClaimedLevels[tostring(def.Level)]) end
  end
  return table.concat(parts,"/")
 end
 local function clockLeft(sec:number)
  local t=math.max(0,math.ceil(sec))
  return string.format("%d:%02d",math.floor(t/60),t%60)
 end
 local function moveDockIndicator(tabId: TabId)
		if tabId=="Career" then tabId="Codex" elseif tabId=="Style" then tabId="Venue" end
		activeIndicator.Visible = tabId~="Settings"
		activeIndicator.BackgroundColor3 = if tabId == "Music" then P.Green else P.Blue
		for idx, item in dockItems do
			if item.Id == tabId then
				local targetY = 9 + (idx - 1) * 71 + 10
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

	local gear = makeBtn(topBar,"Preferences","",UDim2.fromOffset(46,46),P.Soft,P.Text,11,function()
		selectTab("Settings",true)
	end)
	gear.Position=UDim2.new(1,-98,.5,-23)
 Prism.icon(gear,"Settings",UDim2.fromScale(.03,.03),UDim2.fromScale(.94,.94),nil)
	clockLbl.Size=UDim2.new(1,-86,0,28)
	clockLbl.TextScaled=true
	Instance.new("UITextSizeConstraint",clockLbl).MaxTextSize=13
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
  if selectedTab~="Venue" then bind(function() put(lvlPill,"Text","Lv."..currentState.ManagerLevel) end) end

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
  if selectedTab~="Venue" then bind(function()
   put(cashPill,"Text",string.format("$%s  +$%s/s",EconomyMath.formatNumber(currentState.Cash),EconomyMath.formatNumber(currentState.PassivePerSec)))
  end) end
		if layoutKey:sub(-1)=="2" then
			lvlPill.Visible=false
			titleRow.Size=UDim2.fromScale(.46,1)
			title.AutomaticSize=Enum.AutomaticSize.None
			title.Size=UDim2.fromScale(.95,.7)
			title.TextScaled=true
			for _,child in titleRow:GetChildren() do
				if child:IsA("TextLabel") and child~=title then child.Visible=false end
			end
			cashPill.Position=UDim2.new(1,-6,.5,0)
			cashPill.Size=UDim2.fromScale(.45,.6)
			cashPill.TextScaled=true
		end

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
		pad.PaddingBottom = UDim.new(0,24)
		pad.PaddingRight = UDim.new(0, 4)
		pad.Parent = scroll

		local fade=Instance.new("Frame")
		fade.Name="ScrollHint"
		fade.Size=UDim2.new(1,-6,0,22)
		fade.Position=UDim2.new(0,0,1,-22)
		fade.BackgroundColor3=P.Surface
		fade.BorderSizePixel=0
		fade.ZIndex=12
		fade.Visible=false
		fade.Parent=contentArea
		local gradient=Instance.new("UIGradient")
		gradient.Rotation=90
		gradient.Transparency=NumberSequence.new(1,.18)
		gradient.Parent=fade
		local function hint()
			fade.Visible=scroll.AbsoluteCanvasSize.Y>scroll.CanvasPosition.Y+scroll.AbsoluteWindowSize.Y+3
		end
		lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			scroll.CanvasSize=UDim2.fromOffset(0,lay.AbsoluteContentSize.Y+28)
		end)
		for _,property in {"CanvasPosition","AbsoluteCanvasSize","AbsoluteWindowSize"} do
			scroll:GetPropertyChangedSignal(property):Connect(hint)
		end
		return scroll
	end

	local function tr(ru:string,en:string):string
		return if currentLang=="RU" then ru else en
	end
	local function text(parent:Instance,value:string,pos:UDim2,size:UDim2,color:Color3,max:number)
		local l=Instance.new("TextLabel")
		l.Name="Caption"
		l.BackgroundTransparency=1
		l.Position,l.Size,l.Text=pos,size,value
		l.TextColor3,l.TextScaled,l.TextWrapped=color,true,true
		l.TextXAlignment=Enum.TextXAlignment.Left
		l.Font=Enum.Font.GothamBold
		Instance.new("UITextSizeConstraint",l).MaxTextSize=max
		l.Parent=parent
		return l
	end
	local S,U=UDim2.fromScale,UDim2.new
	local function row(scroll:Instance,name:string,h:number,order:number)
		local card=makeSurface(scroll,name,U(1,-8,0,h),P.Surface,15)
		card.LayoutOrder=order
		return card
	end
	local function action(parent:Instance,key:string,value:string,pos:UDim2,size:UDim2,bg:Color3,fn:()->())
		local btn=makeBtn(parent,key,value,size,bg,if bg==P.Green or bg==P.Amber then P.Bezel else P.Text,12,fn)
		btn.Position=pos
		btn.TextScaled=true
		Instance.new("UITextSizeConstraint",btn).MaxTextSize=16
		return btn
	end
    -- Pass controls use the authoritative profile snapshot; no local grant or toggle.
    local automationPending: {[string]: boolean} = {}
    local function automationRow(scroll:Instance,key:string,order:number,title:string,detail:string,program:boolean?)
        local entitlement=if program then "AutoShow" else key
        local card=row(scroll,"Automation_"..key,68,order)
        local header=text(card,title,S(.035,.06),S(.54,.44),P.Text,16)
        local sub=text(card,detail,S(.035,.50),S(.54,.42),P.Muted,12)
        local function access()
            return currentState.Passes and currentState.Passes[entitlement]==true
        end
        local function automation():any
            return currentState.Automation or {}
        end
        local button=action(card,"Set_"..key,"",S(.61,.15),S(.35,.70),P.BlueSoft,function()
            if automationPending[key] or not access() then return end
            local value:any=not (automation()[key]==true)
            if program then
                local current=automation().Program or "Cash"
                value=if current=="Cash" then "Hype" elseif current=="Hype" then "XP" else "Cash"
            end
            local remote=ReplicatedStorage:FindFirstChild("FestivalCommerce")
            if not remote or not remote:IsA("RemoteFunction") then return end
            automationPending[key]=true
            task.spawn(function()
                pcall(function() remote:InvokeServer("Automation",key,value) end)
                automationPending[key]=nil
            end)
        end)
        bind(function()
            local entitled=access()==true
            put(card,"Visible",entitled)
            local on=automation()[key]==true
            local selected=automation().Program or "Cash"
            local xpTitle=if currentState.ManagerLevel>=30 then tr("ТУР-ПРЕСТИЖ","TOUR PRESTIGE") else tr("ОПЫТ","XP")
            local shown=if program then (if selected=="Hype" then tr("ХАЙП","HYPE") elseif selected=="XP" then xpTitle else tr("КАССА","CASH")).." ›" elseif on then tr("ВКЛ • ✓","ON • ✓") else tr("ВЫКЛ","OFF")
            put(button,"Text",if automationPending[key] then "…" else shown)
            put(button,"BackgroundColor3",if on then P.Green elseif program then P.Blue else P.Soft)
            put(button,"TextColor3",if on then P.Bezel else P.Text)
            put(button,"Interactable",entitled and not automationPending[key])
        end)
    end
	local function artistName(id:string)
		local def=CelebConfig.ById[id] :: any
  return (if currentLang=="RU" then def.NameRu else def.NameEn) or Localization.Get(currentLang,def.NameKey)
	end
	local function contractNeeds(def:any):{string}
		local need:{string}={}
		if currentState.ManagerLevel<def.Requirements.ManagerLevel then
			table.insert(need,tr("Уровень ","Level ")..def.Requirements.ManagerLevel)
		end
		for _,branch in UpgradeConfig.Order do
			local level=def.Requirements[branch]
			if level and currentState.Upgrades[branch]<level then
				local vis=UpgradeConfig.Visuals[branch] and UpgradeConfig.Visuals[branch][level]
				local title=if vis then tr(vis.DisplayName,vis.NameEn) else branch.." "..level
				if branch=="Promo" then title=tr("Оформление арены ","Arena design ")..level end
				table.insert(need,title)
			end
		end
		return need
	end
	local function goNext()
		local q=currentState.Quest
		if not q then return end
		if q.Id=="collect_show" or q.Id=="prep_venue" or q.Id=="first_concert_fx" then
			callbacks.Close()
		elseif q.Id=="first_concert" then
			callbacks.StartConcert()
		elseif q.ActionTab=="Venue" and not q.Ready then
			if currentState.RegisterCash>=1 then callbacks.Close()
			elseif currentState.ActiveStageCeleb then callbacks.StartConcert()
			else selectTab("Artists",true) end
		else
			selectTab(q.ActionTab :: TabId,true)
		end
	end
	local function occupancy()
  local n=0
  for _,d in currentState.OwnedCelebs do if d.State=="Studio" then n+=1 end end
  return tr("Студия: ","Studio: ")..n.." / "..(currentState.StudioSlots or 1)..tr(" занято"," occupied")
 end
 local function capacityLine(scroll:ScrollingFrame)
  local card=row(scroll,"Capacity",36,-3)
  local status=text(card,"",S(.03,.05),S(.94,.9),P.GreenText,15)
  bind(function() put(status,"Text",occupancy()) end)
 end
local function selectionRow(scroll:Instance,op:string,values:{string},ruNames:{string},enNames:{string},order:number)
  local function value():string
   if op=="Goal" then return tostring(Players.LocalPlayer:GetAttribute("EndgameGoal") or "Codex") end
   local target=currentState.Career.AutoUpgradeTarget
   return if target and target~="" then target else "Auto"
  end
  local b=action(scroll,op.."Cycle","",S(0,0),U(1,-8,0,48),P.BlueSoft,function()
   local remote=ReplicatedStorage:FindFirstChild("FestivalCommerce")
   if remote and remote:IsA("RemoteFunction") then
    local i=table.find(values,value()) or 1
    task.spawn(function() pcall(function() remote:InvokeServer(op,values[i%#values+1]) end) end)
   end
  end)
  b.LayoutOrder=order
  bind(function()
   local i=table.find(values,value()) or 1
   local prefix=if op=="Goal" then tr("Цель: ","Goal: ") else tr("Авто-улучшения: ","Auto-upgrade: ")
   put(b,"Text",prefix..tr(ruNames[i],enNames[i])..tr(" · Сменить →"," · Change →"))
  end)
 end
 local function buildHome()
		local scroll=makeSubPage(tr("Главная","Home"))
  if currentState.Upgrades.Stage>=15 and countOwnedArtists(currentState)>=5 then
   selectionRow(scroll,"Goal",{"Codex","Attendance","Hard"},{"Кодекс","Аншлаг","Hard-паркур"},{"Codex","Attendance","Hard course"},0)
  end
		local id=currentState.ActiveStageCeleb
		local starterDef=CelebConfig.ById["twelve_twelve"]
		local starting=not id and countOwnedArtists(currentState)==0 and starterDef~=nil
		local hero=row(scroll,"Headliner",if compact then 136 else 191,1)
		if id then
			local face=makeArtistViewport(hero,id,S(.28,.9),P.Soft,14,true)
			face.Position=S(.016,.05)
		elseif starting then
			local face=makeArtistViewport(hero,"twelve_twelve",S(.28,.9),P.Soft,14,true)
			face.Position=S(.016,.05)
		else
   Prism.icon(hero,"Artists",S(.015,.05),S(.28,.9),nil)
		end
		text(hero,if id then artistName(id) elseif starting then artistName("twelve_twelve") else tr("Кто на сцене?","Who's on stage?"),S(.33,.04),S(.64,.22),P.Text,26)
		local objective=text(hero,"",S(.33,.265),S(.64,.235),P.Muted,15)
		objective.TextWrapped=true
		local launch=action(hero,if starting then "Sign_twelve_twelve" else "StartShow","",S(.33,.54),S(.63,.39),P.Green,function()
			if starting and starterDef then
				if currentState.OwnedCelebs["twelve_twelve"] then return end
				if currentState.Cash>=starterDef.ContractPrice and #contractNeeds(starterDef)==0 then
					callbacks.SignCeleb("twelve_twelve")
				else selectTab("Artists",true) end
			elseif not id then selectTab("Artists",true)
   elseif not callbacks.IsConcertActive() and (currentState.ConcertCooldownEndsAt or 0)<=os.time() then callbacks.StartConcert() end
		end)
		bind(function()
   local live=callbacks.IsConcertActive()
   local cd=(currentState.ConcertCooldownEndsAt or 0)-os.time()
   local quest=currentState.Quest
   if starting and starterDef then
    local price=starterDef.ContractPrice
    local short=math.max(0,price-currentState.Cash)
    local ready=short==0 and #contractNeeds(starterDef)==0
    put(objective,"Text","$"..EconomyMath.formatNumber(price).."  ·  "..(if short>0 then tr("Не хватает $","Need $")..EconomyMath.formatNumber(short) else tr("На балансе $","Balance $")..EconomyMath.formatNumber(currentState.Cash)))
    put(launch,"Text",if ready then tr("ПОДПИСАТЬ  $","SIGN  $")..EconomyMath.formatNumber(price) else tr("К АРТИСТАМ  ›","ARTISTS  ›"))
    put(launch,"BackgroundColor3",if ready then P.Blue else P.BlueSoft)
    put(launch,"TextColor3",P.Text)
    return
   end
   put(objective,"Text",if quest then tr(quest.TitleRu,quest.TitleEn) else occupancy())
   local title=if live then tr("ИДЁТ ШОУ ","LIVE ")..clockLeft(callbacks.GetEndsAt()-Workspace:GetServerTimeNow())
    elseif cd>0 then tr("СКОРО ","SOON ")..clockLeft(cd)
    elseif id then tr("▶ НАЧАТЬ ШОУ","▶ START SHOW") else tr("ВЫБРАТЬ АРТИСТА","CHOOSE ARTIST")
   put(launch,"Text",title)
   put(launch,"BackgroundColor3",if live or cd>0 then P.BlueSoft else P.Green)
   put(launch,"TextColor3",if live or cd>0 then P.Text else P.Bezel)
  end)
 local q=currentState.Quest
  if q and not starting and q.Id~="first_concert" and (id or q.ActionTab~="Artists") then
			local nextCard=row(scroll,"NextStep",if compact then 114 else 165,2)
			text(nextCard,tr("ЧТО ДЕЛАТЬ ДАЛЬШЕ","WHAT'S NEXT"),S(.04,.08),S(.92,.17),P.BlueText,15)
			local title=text(nextCard,tr(q.TitleRu,q.TitleEn),S(.04,.28),S(.61,.33),P.Text,21)
			local desc=text(nextCard,tr(q.SubRu,q.SubEn),S(.04,.63),S(.61,.26),P.Muted,14)
			bind(function()
    local now=currentState.Quest
    put(title,"Text",tr(now.TitleRu,now.TitleEn))
    put(desc,"Text",tr(now.SubRu,now.SubEn))
   end)
   if q.Id~="all_done" then action(nextCard,"Next",tr("ПЕРЕЙТИ","GO"),S(.68,.32),S(.28,.46),P.Blue,goNext) end
  end
  local status=row(scroll,"Details",152,3)
  status.BackgroundTransparency=1
  local left=makeSurface(status,"Label",S(.49,1),P.Surface,14)
  local right=makeSurface(status,"Quick",S(.49,1),P.Surface,14)
  right.Position=S(.51,0)
  text(left,tr("ТВОЙ ЛЕЙБЛ","YOUR LABEL"),S(.06,.04),S(.88,.18),P.BlueText,15)
  text(right,tr("БЫСТРЫЙ СТАТУС","QUICK STATUS"),S(.06,.04),S(.88,.18),P.BlueText,15)
  local lines={}
  for i=1,3 do
   local bg=makeSurface(left,"Stat"..i,S(.92,.217),P.Soft,7)
   bg.Position=S(.04,.247+(i-1)*.246)
   lines[i]=text(bg,"",S(.04,0),S(.92,1),P.Text,15)
  end
  local venue=action(right,"QuickVenue","",S(.04,.25),S(.92,.32),P.Soft,function() selectTab("Venue",true) end)
  local rewards=action(right,"QuickCodex","",S(.04,.61),S(.92,.32),P.Soft,function() selectTab("Codex",true) end)
  bind(function()
   local fans,listeners=0,0
   for _,item in FanCodexConfig.List do if currentState.UnlockedFans[item.Id] then fans+=1 end end
   for _,member in currentState.OwnedCelebs do
    listeners+=member.Listeners or 0
    
   end
   put(lines[1],"Text",tr("Слушатели  ","Listeners  ")..EconomyMath.formatNumber(listeners))
   put(lines[2],"Text",tr("В кассе  $","Till  $")..EconomyMath.formatNumber(currentState.RegisterCash))
   put(lines[3],"Text",occupancy())
   put(venue,"Text",tr("Арена  ·  Этап ","Arena  ·  Stage ")..currentState.Upgrades.Stage.."/"..STAGE_MAX)
   put(rewards,"Text",tr("Кодекс  ","Codex  ")..fans.."/"..#FanCodexConfig.List)
  end)
  for i,def in CelebConfig.List do
   local slot=row(scroll,"Recording_"..def.Id,36,3+i)
   local line=text(slot,"",S(.03,0),S(.94,1),P.GreenText,15)
   bind(function()
    local data=currentState.OwnedCelebs[def.Id]
    put(slot,"Visible",data~=nil and data.State=="Studio")
    if data and data.State=="Studio" then put(line,"Text",artistName(def.Id).."   "..clockLeft((data.StudioFinishTime or 0)-os.time())) end
   end)
  end
 end
 local filters:{[string]:{role:string,tier:number}}={Artists={role="All",tier=0},Music={role="All",tier=0}}
 local function filterRow(scroll:ScrollingFrame,kind:string,order:number)
  local function cull()
   local top=scroll.AbsolutePosition.Y
   local bottom=top+scroll.AbsoluteSize.Y
   for _,v in portraits do
    local container=v.Parent
    if container and container:IsA("GuiObject") and v:IsDescendantOf(scroll) then
     local y=container.AbsolutePosition.Y
     v.Visible=container.Visible and (y+container.AbsoluteSize.Y>=top-100 and y<=bottom+100)
    end
   end
  end
  scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(cull)
  scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(cull)
  bind(function() task.defer(function() if scroll.Parent then cull() end end) end)
  local filter=filters[kind]
  local ctl=row(scroll,"ArtistFilters",78,order)
  local roleBtns:{TextButton}={}
  local roles={"All","OnStage","Studio","Ads"}
  for i,role in roles do
   local copy=({tr("Все","All"),tr("Сцена","Stage"),tr("Студия","Studio"),tr("Реклама","Promo")})[i]
   roleBtns[i]=action(ctl,"Role_"..role,copy,U((i-1)/4,5,0,5),U(.25,-10,0,31),P.Soft,function()
    filter.role=role
    tickPage(assert(active))
   end)
  end
  local tierSet:{number}={0}
  for _,def in CelebConfig.List do
   if not table.find(tierSet,def.Tier) then table.insert(tierSet,def.Tier) end
  end
  table.sort(tierSet)
  local tier=action(ctl,"TierFilter","",U(0,5,0,41),U(1,-10,0,31),P.Soft,function()
   local ix=table.find(tierSet,filter.tier) or 1
   filter.tier=tierSet[ix%#tierSet+1]
   tickPage(assert(active))
  end)
  bind(function()
   for i,role in roles do put(roleBtns[i],"BackgroundColor3",if role==filter.role then P.Blue else P.Soft) end
   put(tier,"Text",if filter.tier==0 then tr("Все тиры  ·  Сменить →","All tiers  ·  Change →") else tr("Тир ","Tier ")..filter.tier..tr("  ·  Сменить →","  ·  Change →"))
  end)
  return function(card:GuiObject,id:string,level:number)
   bind(function()
    local data=currentState.OwnedCelebs[id]
    local campaign=currentState.Career.Campaigns[id]
    local role=if campaign then "Ads" elseif data then data.State else "Locked"
    put(card,"Visible",(filter.role=="All" or role==filter.role) and (filter.tier==0 or level==filter.tier))
   end)
  end
 end
 local function futureRow(scroll:Instance,order:number)
  local upcoming=row(scroll,"FutureArtist",76,order)
  Prism.icon(upcoming,"Artists",S(.015,.06),S(.18,.88),nil)
  text(upcoming,tr("СКОРО НОВЫЙ АРТИСТ!","NEW ARTIST COMING SOON!"),S(.21,.08),S(.76,.42),P.BlueText,19)
  text(upcoming,tr("Новые контракты и легендарные звёзды в следующих обновлениях.","New contracts and legendary stars in later updates."),S(.21,.48),S(.76,.46),P.Muted,14)
 end
 local function releasePending(id:string):boolean
  local member=currentState.OwnedCelebs[id]
  local artist=currentState.Music.Artists[id]
  local track=member and artist and artist.Tracks[member.TracksReleased+1]
  return track~=nil and track.Status=="Ready"
 end
 local function releaseCount(id:string):string
  return tr("Выпущено: ","Released: ")..currentState.OwnedCelebs[id].TracksReleased.." / "..TRACKS
 end
 local function releaseBadge(id:string):string
  return if releasePending(id) then tr("1 готов к релизу!","1 ready to release!") else ""
 end
 local function concertBonus(id:string):string
  return "+"..(currentState.OwnedCelebs[id].TracksReleased*15)..tr("% к базе концерта","% base concert earnings")
 end
 local function artistRole(def:any):string
  local role=if def.Role=="Streaming" then tr("Стриминговый","Streaming") elseif def.Role=="Studio" then tr("Студийный","Studio") else tr("Концертный","Concert")
  if def.Id=="twelve_twelve" then return role..tr(" · Инди-дебют"," · Indie debut") end
  if def.Id=="igor_kryp" then return role..tr(" · Масштабная медиа-кампания"," · Major media campaign") end
  if def.Id=="crazy_k1d" then return role..tr(" · −3 с за Perfect в студии"," · −3s per Perfect in studio") end
  return role
 end
 local function campaignDelta(id:string):string
  local deltas=currentState.ArtistDeltas
  if type(deltas)~="table" then return "" end
  local delta=deltas[id]
  if type(delta)~="table" or type(delta.Streams)~="number" or type(delta.Gate)~="number" then return "" end
  local function signed(amount:number):string
   return (if amount<0 then "−" elseif amount>0 then "+" else "").."$"..EconomyMath.formatNumber(math.abs(amount))
  end
  return signed(delta.Streams)..tr("/с стримов  ·  ","/s streams  ·  ")..signed(-delta.Gate)..tr(" на сцене"," on stage")
 end
 local function buildArtists()
		local scroll=makeSubPage(tr("Артисты","Artists"),tostring(countOwnedArtists(currentState)).." / "..#CelebConfig.List)
		capacityLine(scroll)
  local applyFilter=filterRow(scroll,"Artists",0)
   local narrow=layoutKey:sub(-1)=="2"
		for i,def in CelebConfig.List do
			local id=def.Id
			local owned=currentState.OwnedCelebs[id]
			local card=row(scroll,"Artist_"..id,if owned then 194 else 171,2*#CelebConfig.List+i)
   applyFilter(card,id,def.Tier)
			local face=makeArtistViewport(card,id,UDim2.fromOffset(if narrow then 78 else 110,if narrow then 78 else 110),P.Soft,13,true)
			face.Position=UDim2.fromOffset(11,13)
			local left=if narrow then 99 else 136
			text(card,artistName(id)..tr("  ·  Тир ","  ·  Tier ")..def.Tier,U(0,left,0,9),U(1,-left-12,0,28),P.Text,20)
			local w=if narrow then 10 else left
			local y=112
			text(card,artistRole(def),U(0,left,0,36),U(1,-left-10,0,22),P.BlueText,13)
			if owned then
				local status=text(card,"",U(0,left,0,59),U(1,-left-10,0,48),P.Muted,14)
				status.TextWrapped=true
				local impact=text(card,"",U(0,w,0,161),U(1,-w-12,0,28),P.GreenText,13)
    status.Name="ArtistStatus"
    bind(function()
     local member=currentState.OwnedCelebs[id]
     if not member then return end
     local priority=if releasePending(id) then 0 elseif currentState.ActiveStageCeleb==id then 1 else 2
     put(card,"LayoutOrder",priority*#CelebConfig.List+i)
     local job=currentState.Career.Campaigns[id]
     local role=if member.State=="OnStage" then tr("На сцене","On stage")
      elseif member.State=="Studio" and not releasePending(id) then tr("Запись ","Recording ")..clockLeft((member.StudioFinishTime or 0)-os.time())
      elseif job then tr("Кампания артиста ","Artist campaign ")..clockLeft(job.Ends-os.time())
      else tr("Свободен","Available")
     local badge=releaseBadge(id)
     put(status,"Text",role.." · "..EconomyMath.formatNumber(member.Listeners)..tr(" слушателей"," listeners").."\n"..releaseCount(id)..(if badge~="" then " · "..badge else ""))
     local delta=campaignDelta(id)
     put(impact,"Text",if delta~="" then delta else concertBonus(id))
    end)
    for k,mode in {"OnStage","Studio","Ads"} do
					local title=({tr("Сцена","Stage"),tr("Студия","Studio"),tr("Кампания артиста","Artist campaign")})[k]
					local btn=action(card,id.."_"..mode,title,U((k-1)/3,w-(k-1)*(w+8)/3,0,y),U(1/3,-(w+22)/3,0,46),if owned.State==mode and (mode~="Ads" or currentState.Career.Campaigns[id]) then P.Green else P.Soft,function()
						callbacks.SetCelebState(id,mode)
					end)
					bind(function()
      local on=currentState.OwnedCelebs[id].State==mode
      local colors={Color3.fromHex("1762C4"),Color3.fromHex("087F83"),Color3.fromHex("7845BA")}
      put(btn,"BackgroundColor3",if on and (mode~="Ads" or currentState.Career.Campaigns[id]) then colors[k] else P.Soft)
      put(btn,"TextColor3",P.Text)
     end)
     if not narrow then
      Prism.icon(btn,if k==3 then "Teaser" elseif mode=="OnStage" then "Venue" else "Artists",S(.02,.16),S(.26,.68),nil)
						btn.Text=""
						local caption=text(btn,title,S(.30,.05),S(.68,.9),btn.TextColor3,14)
						caption.TextWrapped=true
					end
				end
			else
				local need=contractNeeds(def)
				local ready=#need==0 and currentState.Cash>=def.ContractPrice
				local contract=text(card,if #need>0 then table.concat(need," / ") elseif ready then tr("Готов к контракту","Ready to sign") else tr("Ещё $","Need $")..EconomyMath.formatNumber(def.ContractPrice-currentState.Cash),U(0,left,0,60),U(1,-left-12,0,44),P.Muted,14)
				local sign=action(card,"Sign_"..id,tr("ПОДПИСАТЬ","SIGN").."   $"..EconomyMath.formatNumber(def.ContractPrice),U(0,w,0,y),U(1,-w-12,0,45),if ready then P.Green else P.Soft,function()
					if #need==0 and currentState.Cash>=def.ContractPrice then callbacks.SignCeleb(id) end
				end)
    if #need>0 then Prism.icon(sign,"Lock",S(0,.15),S(.14,.7),nil)
    else bind(function()
     local short=def.ContractPrice-currentState.Cash
     put(sign,"BackgroundColor3",if short<=0 then P.Green else P.Soft)
     put(sign,"TextColor3",if short<=0 then P.Bezel else P.Text)
     put(contract,"Text",if short<=0 then tr("Готов к контракту","Ready to sign") else tr("Ещё $","Need $")..EconomyMath.formatNumber(short))
    end) end
			end
		end
  futureRow(scroll,100000)
 end
 local function rewardTabs(levels:boolean)
		local scroll=makeSubPage(tr("Награды","Rewards"))
		local nav=row(scroll,"RewardTabs",54,-2)
		local n=0
		for _,def in FanCodexConfig.List do if currentState.UnlockedFans[def.Id] then n+=1 end end
		action(nav,"Fans",tr("Фанаты ","Fans ")..n.."/"..#FanCodexConfig.List,S(.01,.08),S(.475,.84),if levels then P.Soft else P.Blue,function()selectTab("Codex",true)end)
		action(nav,"Levels",tr("Награды уровня","Levels"),S(.51,.08),S(.48,.84),if levels then P.Blue else P.Soft,function()selectTab("Career",true)end)
		if not levels then
			local count,total=0,0
			local known=true
			for _,def in FanCodexConfig.List do
				if currentState.UnlockedFans[def.Id] and not currentState.ClaimedCodexRewards[def.Id] then
					local item=def :: any
					local reward=item.RewardCash or item.CashReward or item.Reward or item.Cash
					if type(reward)=="table" then reward=reward.Cash end
					if type(reward)=="number" then total+=reward else known=false end
					count+=1
				end
			end
			if n==0 then
				local hint=action(scroll,"DiscoverFans",tr("Проведи шоу, чтобы открыть первого фаната  ›","Play a show to discover your first fan  ›"),S(0,0),U(1,-8,0,54),P.BlueSoft,function()
					selectTab("Home",true)
				end)
				hint.LayoutOrder=-1
			elseif count>0 then
				local caption=tr("✓ Забрать ","✓ Claim ")..count..tr(" наград"," rewards")
				if known then caption..=" (+$"..tostring(total)..")" end
				local all=action(scroll,"ClaimAll",caption,S(0,0),U(1,-8,0,48),P.Green,function()
					if selectedTab=="Codex" then callbacks.ClaimCodexReward("All") end
				end)
				all.LayoutOrder=-1
			end
		end
		return scroll
	end
	local function buildCareer()
		local scroll=rewardTabs(true)
		if currentState.MaxArena then
			local trophy = Instance.new("TextLabel")
			trophy.Name = "ArenaTrophy"
			trophy.Size = UDim2.new(1, -4, 0, 64)
			trophy.BackgroundColor3 = P.AmberSoft
			trophy.TextColor3 = P.AmberText
			trophy.Text = if currentLang == "RU"
				then "МАКСИМАЛЬНАЯ АРЕНА"
				else "MAX ARENA"
			trophy.Font = Enum.Font.GothamBold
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
			nameLbl.Size = UDim2.new(1, -208, 0, 22)
			nameLbl.Position = UDim2.fromOffset(80, 12)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 15
			nameLbl.TextColor3 = P.Text
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Text = (if currentLang=="RU" then (lvlDef :: any).TitleRu else (lvlDef :: any).TitleEn) or Localization.Get(currentLang,lvlDef.TitleKey)
			nameLbl.Parent = card

			local rewLbl = Instance.new("TextLabel")
			rewLbl.Size = UDim2.new(1, -208, 0, 18)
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
		local scroll=rewardTabs(false)
		local unlockedFans = currentState.UnlockedFans or {}
		local claimedCodex = currentState.ClaimedCodexRewards or {}
		local unlockedCount = 0
		for _, def in FanCodexConfig.List do
			if unlockedFans[def.Id] then
				unlockedCount += 1
			end
		end
		local sets=FanCodexConfig.Collections(claimedCodex)
        local collection=row(scroll,"SetPins",92,99)
        text(collection,tr("Значки за комплекты · +0,5% роялти за каждый","Set pins · +0.5% royalties each"),S(.03,.02),S(.94,.28),P.BlueText,14)
        for i,set in sets do
            local earned=set.Count==set.Total
            local labels=if currentLang=="RU" then FanCodexConfig.RarityLabelsRu else FanCodexConfig.RarityLabelsEn
            text(collection,(if earned then "★ " else "◇ ")..(labels :: any)[set.Name].." "..set.Count.."/"..set.Total,S(.03+((i-1)%2)*.49,.33+math.floor((i-1)/2)*.32),S(.46,.29),if earned then P.GreenText else P.Muted,14)
        end
        local codexHdr = makeSurface(scroll, "CodexHeader", UDim2.new(1, -4, 0, 44), P.BlueSoft, 14)
		codexHdr.LayoutOrder = 100
		local cTitle = Instance.new("TextLabel")
		cTitle.Size = UDim2.new(1, -24, 1, 0)
		cTitle.Position = UDim2.fromOffset(16, 0)
		cTitle.BackgroundTransparency = 1
		cTitle.Font = Enum.Font.GothamBold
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

			local pool=ReplicatedStorage:WaitForChild("CustomAssets"):WaitForChild("Fans"):GetChildren()
			table.sort(pool,function(a:Instance,b:Instance) return a.Name<b.Name end)
			local rig=pool[(idx-1)%#pool+1]
			if got and rig:IsA("Model") then
    local key="fan/"..def.Id
    if not portraits[key] then portraits[key]=Art.icon(fCard,"Portrait",UDim2.fromOffset(8,5),UDim2.fromOffset(48,48),rig)
    else portraits[key].Parent=fCard end
   else Prism.icon(fCard,"Lock",UDim2.fromOffset(8,5),UDim2.fromOffset(48,48),nil) end
			local fn = Instance.new("TextLabel")
			fn.Size = UDim2.new(1, -181, 0, 22)
			fn.Position = UDim2.fromOffset(60, 9)
			fn.BackgroundTransparency = 1
			fn.Font = Enum.Font.GothamBold
			fn.TextSize = 14
			fn.TextColor3 = if got then P.Text else P.Muted
			fn.TextXAlignment = Enum.TextXAlignment.Left
			fn.Text = if got
				then (if currentLang == "RU" then def.NameRu else def.NameEn)
				else "Закрыто"
			fn.Parent = fCard

			local sub = Instance.new("TextLabel")
			sub.Size = UDim2.new(1, -181, 0, 18)
			sub.Position = UDim2.fromOffset(60, 31)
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

	
local function styles(scroll:Instance,narrow:boolean)
 local function title(id:string)
 if id=="Auto" then return tr("Авто · Этап ","Auto · Stage ")..currentState.Upgrades.Stage end
 if id=="MegaArena" then return tr("Мега-Арена Магната","Tycoon Mega Arena") end
 local n=tonumber(id:match("%d+")) or 1
 local visual=UpgradeConfig.Visuals.Stage[n]
 return n.." · "..(if currentLang=="RU" then visual.DisplayName else visual.NameEn)
 end
 local list={"Auto"}
 if currentState.Passes.MegaArena then table.insert(list,"MegaArena") end
 for n=currentState.Upgrades.Stage,1,-1 do table.insert(list,"Stage_"..n) end
 local active=currentState.ArenaStyle or "Auto"
 local cols=if narrow then 2 else 3
 local height=if expandedStyle then 80+math.ceil(#list/cols)*48 else 54
 local host=row(scroll,"ArenaStyles",height,-5)
 local bar=action(host,"ChooseStyle",tr("Стиль арены  •  ","Arena style  •  ")..title(active)..(if expandedStyle then tr("   •   Свернуть","   •   Close") else tr("   •   Выбрать","   •   Choose")),S(.015,.0),U(.97,0,0,44),P.BlueSoft,function() expandedStyle=not expandedStyle;selectTab("Venue",true) end)
 if not expandedStyle then return end
 text(host,if currentState.Passes.MegaArena then tr("+50% дохода с любым обликом","+50% income with any style") else tr("Бонусы открытых этапов сохраняются","Your stage bonuses stay active"),U(.03,0,0,45),U(.94,0,0,25),P.Muted,14)
 local waiting=false
 for i,id in list do
 local opt=action(host,id,(if active==id then "✓ " else "")..title(id),U(((i-1)%cols)/cols,4,0,74+math.floor((i-1)/cols)*48),U(1/cols,-8,0,44),if active==id then P.Green elseif id=="MegaArena" then P.Amber else P.Soft,function()
 if waiting or active==id then return end
 waiting=true
 task.spawn(function()
 local ok,res=pcall(function() return (ReplicatedStorage:WaitForChild("FestivalCommerce") :: RemoteFunction):InvokeServer("ArenaStyle",id) end)
 waiting=false
 if bar.Parent and (not ok or not res.ok) then bar.Text=if ok then res.message else tr("Повтори позже","Retry later") end
 end)
 end)
 end
end
local function buildVenue()
		local narrow = layoutKey:sub(-1) == "2"
		local scroll = makeSubPage("")
		local header = contentArea:FindFirstChild("SubHeader")
		if header then
			header:Destroy()
		end
  local launchRow=row(scroll,"VenueLaunch",60,-20)
  action(launchRow,"VenueShow",tr("▶ Начать шоу","▶ Start show"),S(.025,.1),S(.95,.8),P.Green,function()
   if not currentState.ActiveStageCeleb then selectTab("Artists",true)
   elseif not callbacks.IsConcertActive() and (currentState.ConcertCooldownEndsAt or 0)<=os.time() then callbacks.StartConcert() end
  end)
 local _, refreshVenue = VenueView.mount(
			contentArea,
			scroll,
			currentState,
			currentLang == "RU",
			callbacks.BuyUpgrade,
			compact,
			narrow,arenaViews
		)
		if expandedStyle then
			local columns=if narrow then 5 else 8
			local rows=math.ceil(STAGE_MAX/columns)
			local preview=row(scroll,"ArenaStylePreview",54+rows*44,-21)
			local note=text(preview,tr("Меняет только внешность — все бонусы максимального этапа сохраняются","Appearance only — all bonuses from your highest stage stay active"),U(.025,0,0,3),U(.95,0,0,44),P.BlueText,15)
			note.TextWrapped=true
			for stage=1,STAGE_MAX do
				local progress=stage/STAGE_MAX
				local tint=Color3.fromHSV(.56+.31*progress,.62,.96)
				local tile=makeSurface(preview,"Stage"..stage,U(1/columns,-6,0,39),P.Soft,7)
				tile.Position=U(((stage-1)%columns)/columns,3,0,50+math.floor((stage-1)/columns)*44)
				for j=1,5 do
					local height=4+math.floor(progress*(17-4*math.abs(j-3)))
					local bar=makeSurface(tile,"Stand"..j,U(.15,0,0,height),tint,2)
					bar.Position=U(.075+(j-1)*.175,0,0,22-height)
				end
				text(tile,tostring(stage),S(.05,.58),S(.9,.4),if currentState.ArenaStyle=="Stage_"..stage then P.GreenText else P.Text,13)
			end
		end
		styles(scroll,narrow)
 local style=action(scroll,"Colors",tr("Стиль и цвета","Style and colors"),S(0,0),U(1,-8,0,46),P.BlueSoft,function() selectTab("Style",true) end)
  style.LayoutOrder=5
  if currentState.Passes and currentState.Passes.AutoUpgrade then
   selectionRow(scroll,"Priority",{"Auto","MicSound","LightsFX","Promo","Cars"},{"Авто","Звук","Свет","Оформление арены","Машины"},{"Auto","Sound","Lights","Venue design","Cars"},-4)
  end
  automationRow(scroll,"AutoShow",-3,tr("Авто-старт концерта","Auto show"),tr("Запуск после перерыва","Starts after cooldown"))
  automationRow(scroll,"Program",-2,tr("Программа авто-шоу","Auto show program"),tr("Режим следующего шоу","Next show mode"),true)
  automationRow(scroll,"AutoBeat",-1,tr("Авто-пианино","Auto piano"),tr("Сам играет ноты концерта","Plays concert notes"))
  if script.Parent:FindFirstChild("FestivalPanels") then
   local auto=action(scroll,"AutoUpgrade",tr("Авто-улучшение • Настроить →","Auto upgrade • Settings →"),S(0,0),U(1,-8,0,46),P.GreenSoft,function()
    local ch=Players.LocalPlayer.PlayerGui:FindFirstChild("FestivalAction")
    if ch and ch:IsA("BindableEvent") then ch:Fire("AutoUpgrade") end
   end)
   auto.LayoutOrder=6
  end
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
		prTitle.Text = Localization.Get(currentLang, "BTN_PR_BOOST")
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
			"+%d XP  •  +%d слушателей",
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
		local previous=-1
  bind(function()
   local cost=currentState.PrBoostCost or 500
   previous=currentState.Cash
   refreshVenue(previous,currentState.RegisterCash)
   put(prBtn,"Text","$"..EconomyMath.formatNumber(cost))
   put(prBtn,"BackgroundColor3",if currentState.Cash>=cost then P.Blue else P.Soft)
  end)
  prBtn.AnchorPoint = Vector2.new(1, 0.5)
		prBtn.Position = if narrow then UDim2.new(1, -10, 1, -31) else UDim2.new(1, -14, 0.5, 0)
		if narrow then
			prBtn.Size = UDim2.new(1, -20, 0, 42)
		end
	end

	local function buildStyle()
		local scroll = makeSubPage(Localization.Get(currentLang, "TAB_STYLE"))
		local back=action(scroll,"BackVenue",tr("Назад","Back"),S(0,0),U(1,-8,0,42),P.BlueSoft,function()selectTab("Venue",true)end)
  back.LayoutOrder=-1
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
					(if active then "" else "") .. presetId,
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
					if active then "" else "",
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

	local function readyArtist():string?
		for _,def in CelebConfig.List do
			local d=currentState.OwnedCelebs[def.Id]
			local a=currentState.Music.Artists[def.Id]
			local track=d and a and a.Tracks[d.TracksReleased+1]
			if track and track.Status=="Ready" then return def.Id end
		end
		return nil
	end
 local function releaseReady(id:string)
  local d=currentState.OwnedCelebs[id]
  local artist=currentState.Music.Artists[id]
  local slot=d and d.TracksReleased+1
  local t=slot and artist and artist.Tracks[slot]
  if t and t.Status=="Ready" then callbacks.MusicAction("Drop",id,slot) end
 end
 local function musicStatus(id:string):string
  local d=currentState.OwnedCelebs[id]
  local a=currentState.Music.Artists[id]
  local t=a.Tracks[d.TracksReleased+1]
  if t and t.Status=="Ready" then return releaseBadge(id) end
  if d.State=="Studio" then return tr("Запись ","Recording ")..clockLeft((d.StudioFinishTime or 0)-os.time()) end
  if currentState.Career.Campaigns[id] then return tr("Кампания артиста","Artist campaign") end
  if d.State=="OnStage" then return tr("На сцене","On stage") end
  return tr("Свободен","Available")
 end
 local function openMusicArtist(id:string?)
  selectedMusicArtistId=id
  selectTab("Music",true)
 end
 local function freeStudioCaption():string
  return if currentState.RegisterCash>=1 then tr("Бесплатно · забрать кассу","Free · Collect takings") else tr("Бесплатно · проверить арену","Free · Check venue")
 end
 local function freeStudioAction()
  if currentState.RegisterCash>=1 then callbacks.Close() else selectTab("Venue",true) end
 end
 local function firstHitStep():(string,string,string,string)
  if countOwnedArtists(currentState)==0 then
   local starterId="twelve_twelve"
   local starterDef=CelebConfig.ById[starterId]
   local price=starterDef.ContractPrice
   local missing=price-currentState.Cash
   local needs=contractNeeds(starterDef)
   if missing>0 then
    return "Yard",starterId,
     tr("До контракта с 12:12 не хватает $","You need another $")..EconomyMath.formatNumber(missing)..tr(""," to sign 12:12"),
     tr("Вернуться во двор за ящиками","Collect crates in the yard")
   end
   if #needs>0 then
    return "Artists",starterId,
     tr("Для контракта с 12:12 нужно: ","To sign 12:12 you need: ")..table.concat(needs," / "),
     tr("Открыть артистов","Open artists")
   end
   return "Sign",starterId,
    tr("Подпиши первого артиста, чтобы записать хит","Sign your first artist to record a hit"),
    tr("Подписать 12:12 ($","Sign 12:12 ($")..EconomyMath.formatNumber(price)..")"
  end
  local readyId=readyArtist()
  if readyId then
   return "Open",readyId,
    artistName(readyId).." • "..releaseCount(readyId).." • "..releaseBadge(readyId),
    tr("К готовому релизу","Go to ready release")
  end
  local occupied=0
  for _,member in currentState.OwnedCelebs do
   if member.State=="Studio" then occupied+=1 end
  end
  local availableId:string?=nil
  local firstId:string?=nil
  for _,artistDef in CelebConfig.List do
   local artistId=artistDef.Id
   local member=currentState.OwnedCelebs[artistId]
   local artist=currentState.Music.Artists[artistId]
   if not member or not artist then continue end
   if not firstId then firstId=artistId end
   local nextTrack=artist.Tracks[member.TracksReleased+1]
   if member.State=="Studio" or (nextTrack and nextTrack.Status=="Recording") then
    local recordingText=tr("Идёт запись","Recording")
    if member.StudioFinishTime then
     recordingText=recordingText.." • "..clockLeft(member.StudioFinishTime-os.time())
    end
    return "Open",artistId,artistName(artistId).." • "..recordingText,
     tr("Открыть запись","View recording")
   end
   local busy=currentState.Career.Campaigns[artistId]~=nil
    or (callbacks.IsConcertActive() and currentState.ActiveStageCeleb==artistId)
   if not availableId and not busy and member.TracksReleased<TRACKS then
    availableId=artistId
   end
  end
  if availableId and occupied<(currentState.StudioSlots or 1) then
   return "Record",availableId,
    artistName(availableId)..tr(" • Студия свободна"," • Studio available"),
    tr("Записать первый хит","Record your first hit")
  end
  if firstId then
   local reason=if occupied>=(currentState.StudioSlots or 1)
    then tr("Студия занята","Studio full")
    else musicStatus(firstId)
   return "Open",firstId,artistName(firstId).." • "..reason,
    tr("Открыть страницу артиста","Open artist page")
  end
  return "Artists","",tr("Выбери артиста для студии","Choose an artist for the studio"),
   tr("Открыть артистов","Open artists")
 end
 local function buildFirstHit(scroll:ScrollingFrame)
  local card=row(scroll,"FirstHit",if compact then 140 else 164,1)
  card.BackgroundColor3=Color3.fromHex("103B36")
  local heading=text(card,tr("ПЕРВЫЙ ХИТ","FIRST HIT"),S(.04,.055),S(.92,.17),P.GreenText,15)
  heading.TextXAlignment=Enum.TextXAlignment.Center
  local hint=text(card,"",S(.04,.235),S(.92,.25),P.Text,17)
  hint.TextXAlignment=Enum.TextXAlignment.Center
  hint.TextWrapped=true
  local shownStep=""
  local shownArtist=""
  local cta=action(card,"StudioHit","",S(.04,.53),S(.92,.39),P.Green,function()
   if not isOpen or selectedTab~="Music" or not card:IsDescendantOf(contentArea) then return end
   if hasMusicReleases(currentState) then return end
   local step,artistId=firstHitStep()
   if step~=shownStep or artistId~=shownArtist then return end
   if step=="Sign" then
    callbacks.SignCeleb(artistId)
   elseif step=="Yard" then
    callbacks.Close()
   elseif step=="Artists" then
    selectTab("Artists",true)
   elseif step=="Record" then
    callbacks.RecordNow(artistId)
   elseif step=="Open" then
    openMusicArtist(artistId)
   end
  end)
  cta.TextColor3=P.Bezel
  bind(function()
   local step,artistId,description,caption=firstHitStep()
   shownStep=step
   shownArtist=artistId
   put(hint,"Text",description)
   put(cta,"Text",caption)
  end)
 end
 local function buildMusic()
  local scroll=makeSubPage(tr("Спотикайф","Spotikaif"))
  local m=currentState.Music
  local id=selectedMusicArtistId
  if id and m.Artists[id] and currentState.OwnedCelebs[id] then
   local def=CelebConfig.ById[id]
   local compactMusic=layoutKey:sub(-1)=="2"
   local nav=row(scroll,"MusicArtistNav",56,1)
   action(nav,"BackMusic",tr("← Назад к Спотикайфу","← Back to Spotikaif"),S(.025,.12),S(.46,.76),P.BlueSoft,function() openMusicArtist(nil) end)
   local role=artistRole(def)
   text(nav,artistName(id).." • "..role,S(.51,.08),S(.46,.84),P.GreenText,17)
   local profile=row(scroll,"MusicProfile",if compactMusic then 190 else 144,2)
   local face=makeArtistViewport(profile,id,UDim2.fromOffset(if compactMusic then 86 else 120,if compactMusic then 86 else 120),P.Soft,13,true)
   face.Position=UDim2.fromOffset(10,12)
   face.Visible=true
   local left=if compactMusic then 102 else 140
   local nums:{TextLabel}={}
   for i,title in {tr("Прослушивания","Plays"),tr("Слушатели","Listeners"),tr("Доход со стримов","Stream earnings"),tr("Выпущено:","Released:")} do
    local x=(i-1)%2
    local y=math.floor((i-1)/2)
    local box=makeSurface(profile,"Stat"..i,U(.5,-left*.5-12,.5,-12),P.GreenSoft,9)
    box.Position=U(x*.5,left*(1-x*.5),y*.5,7)
    text(box,title,S(.06,.08),S(.88,.4),P.Muted,14)
    nums[i]=text(box,"",S(.06,.5),S(.88,.43),P.GreenText,21)
   end
   bind(function()
    local a=currentState.Music.Artists[id]
    local d=currentState.OwnedCelebs[id]
    for i,value in {EconomyMath.formatNumber(a.Plays),EconomyMath.formatNumber(d.Listeners),"+$"..EconomyMath.formatNumber(a.Rate)..tr("/с","/s"),tostring(d.TracksReleased).." / "..TRACKS} do put(nums[i],"Text",value) end
   end)
   local controls=row(scroll,"MusicControls",198,3)
   local bonus=text(controls,"",S(.035,.015),S(.93,.15),P.GreenText,15)
   bonus.TextWrapped=true
   local function info()
    local d=currentState.OwnedCelebs[id]
    local t=currentState.Music.Artists[id].Tracks[d.TracksReleased+1]
    local slots=0
    for _,other in currentState.OwnedCelebs do if other.State=="Studio" then slots+=1 end end
    local busy=currentState.Career.Campaigns[id]~=nil or (callbacks.IsConcertActive() and currentState.ActiveStageCeleb==id)
    local duration=d.StudioRemainingSec or (currentState.RecordSeconds and currentState.RecordSeconds[id]) or def.StudioDurationSec
    return d,t,slots,busy,duration
   end
   local record=action(controls,"StudioHit","",S(.035,.18),S(.93,.25),P.Green,function()
    local d,t,n,busy=info()
    if t and t.Status=="Ready" then releaseReady(id)
    elseif d.State~="Studio" and d.TracksReleased<TRACKS and n<(currentState.StudioSlots or 1) and not busy then callbacks.RecordNow(id) end
   end)
   local prices=require(script.Parent.ShopPrices)
 local cashConfig=require(ReplicatedStorage.Shared.Config.MonetizationConfig)
 local mode=prices.mode(cashConfig.Products.FinishTrack.Id,{StudioMock=game:GetService("RunService"):IsStudio()})
 local fast=action(controls,"FinishTrack",tr("Завершить сейчас","Finish now"),S(.52,.18),S(.445,.25),P.Amber,function()
    if currentState.OwnedCelebs[id].State=="Studio" then
     require(script.Parent.FestivalPanels).Quick("FinishTrack",id)
    end
   end)
   prices.product("FinishTrack",{StudioMock=game:GetService("RunService"):IsStudio()},function(n)
 if fast.Parent and n then fast.Text=tr("Завершить","Finish").." • "..n.." R$" end end)
 local progress=makeSurface(controls,"RecordProgress",S(.93,.05),P.Soft,4); progress.Position=S(.035,.46)
   local fill=makeSurface(progress,"Fill",S(0,1),P.Green,4)
   record.TextWrapped=true
   local free=action(controls,"FreeStudioAction","",S(.035,.55),S(.46,.25),P.GreenSoft,freeStudioAction)
   free.TextWrapped=true
   local ads=action(controls,"MusicAds",tr("Кампания артиста","Artist campaign"),S(.035,.55),S(.93,.25),P.BlueSoft,function() callbacks.SetCelebState(id,"Ads") end)
   ads.TextWrapped=true
   local impact=text(controls,"",S(.035,.815),S(.93,.165),P.BlueText,13)
   bind(function()
    local d,t,n,busy,duration=info()
    local ready=t~=nil and t.Status=="Ready"
    local recording=d.State=="Studio" and not ready
    local left=math.max(0,(d.StudioFinishTime or 0)-os.time())
    local allowed=ready or (not recording and not busy and d.TracksReleased<TRACKS and n<(currentState.StudioSlots or 1))
    local value=if ready then tr("Релиз: стримы и +15% к базе концерта","Release: streams and +15% base concert earnings") elseif recording then tr("Запись · ","Recording · ")..clockLeft(left) elseif d.TracksReleased>=TRACKS then tr("Все хиты выпущены ✓","All hits released ✓") elseif busy then musicStatus(id) elseif n>=(currentState.StudioSlots or 1) then tr("Студия занята","Studio full") else tr("Записать хит (","Record hit (")..duration..tr("с)","s)")
    put(record,"Text",value);put(record,"Size",S(if recording and mode~="Off" then .445 else .93,.25))
    put(bonus,"Text",(if ready then releaseBadge(id).."  ·  " else "")..concertBonus(id))
    put(free,"Visible",recording);put(free,"Text",freeStudioCaption())
    put(ads,"Position",S(if recording then .515 else .035,.55))
    put(ads,"Size",S(if recording then .45 else .93,.25))
    put(impact,"Text",campaignDelta(id))
    put(record,"BackgroundColor3",if allowed then P.Green else P.Soft);put(record,"TextColor3",if allowed then P.Bezel else P.Text)
    put(record,"Interactable",allowed==true or false);put(fast,"Visible",recording and mode~="Off")
    put(fill,"Size",S(if recording then math.clamp(1-left/math.max(1,duration),0,1) elseif ready then 1 else d.TracksReleased/TRACKS,1))
    put(ads,"Interactable",not busy)
    put(ads,"BackgroundColor3",if not busy then P.BlueSoft else P.Soft)
   end)
   local medals=row(scroll,"ArtistPins",98,12)
   local awards=text(medals,"",S(.035,.03),S(.93,.42),P.GreenText,15)
   local recordLabel=text(medals,"",S(.035,.49),S(.93,.46),P.BlueText,15)
   bind(function()
    local d=currentState.OwnedCelebs[id]
    local best=currentState.Music.Artists[id].Best
    local function pin(earned:boolean)
        return if earned then "★ " else "◇ "
    end
    put(awards,"Text",pin(d.TracksReleased>0)..tr("Дебют","Debut").."   "..pin(d.Listeners>=100).."100   "..pin(d.Listeners>=1000).."1K "..tr("слушателей","listeners").."   "..pin(d.TracksReleased==5)..tr("Альбом","Album"))
    put(recordLabel,"Text",if best then tr("★ Рекорд $","★ Best $")..EconomyMath.formatNumber(best.Cash).." · "..tr("Зрители ","Audience ")..best.Seats.."\n"..best.Accuracy..tr("% попаданий · комбо ","% hits · combo ")..best.Combo else tr("◇ Рекорд · проведи шоу","◇ Best show · play a concert"))
   end)
   local heading=row(scroll,"CatalogTitle",42,4)
   text(heading,tr("ЛИЧНЫЙ КАТАЛОГ ТРЕКОВ","PERSONAL TRACK CATALOG"),S(.03,.07),S(.94,.86),P.BlueText,15)
   for slot=1,TRACKS do
    local track=row(scroll,"MusicTrack"..slot,if compactMusic then 82 else 72,4+slot)
    local title=text(track,"",S(.03,.08),S(.59,.43),P.Text,16)
    local details=text(track,"",S(.03,.52),S(.60,.38),P.Muted,13)
    local promote=action(track,"Promote"..slot,"",S(.645,.16),S(.33,.68),P.Blue,function()
     local t=currentState.Music.Artists[id].Tracks[slot]
     if t and t.Status=="Live" and t.Cost and currentState.Cash>=t.Cost then
      callbacks.MusicAction("Promote",id,slot,t.Promo+1)
     end
    end)
    bind(function()
     local t=currentState.Music.Artists[id].Tracks[slot]
     local live=t and t.Status=="Live"
     local name=if t and t.Title then t.Title else tr("Хит ","Hit ")..slot
     put(title,"Text",if t then "#"..slot.."   "..name else name)
     put(title,"TextColor3",if live then P.Text else P.Muted)
     put(promote,"Visible",live==true)
     if live then
      local cost=t.Cost
      local allowed=cost~=nil and currentState.Cash>=cost
      put(details,"Text",EconomyMath.formatNumber(t.Plays)..tr(" прослушиваний · Промо релиза "," plays · Release promo ")..t.Promo.."/3")
      put(promote,"Interactable",allowed)
      put(promote,"BackgroundColor3",if allowed then P.Blue else P.Soft)
      put(promote,"Text",if cost then tr("Промо релиза $","Release promo $")..EconomyMath.formatNumber(cost) else tr("МАКС","MAX"))
     else
      put(details,"Text",if t and t.Status=="Ready" then tr("Готов к релизу","Ready to release") elseif t and t.Status=="Recording" then tr("В записи","Recording") else tr("Запиши в студии","Record in the studio"))
     end
    end)
   end
 return
 end
  local released=hasMusicReleases(currentState)
  if not released then
   buildFirstHit(scroll)
   if countOwnedArtists(currentState)==0 then return end
  end
  automationRow(scroll,"AutoStudio",if released then -1 else 2,tr("Авто-студия","Auto studio"),tr("Создаёт и выпускает хиты","Records and releases hits"))
  local shortcut=row(scroll,"StudioShortcut",54,if released then 0 else 3)
  local jump=action(shortcut,"StudioReturn","",S(.035,.08),S(.93,.84),P.GreenSoft,function()
   local artistId=readyArtist()
   if artistId then openMusicArtist(artistId) else freeStudioAction() end
  end)
  bind(function()
   local artistId=readyArtist()
   local active=false
   for _,member in currentState.OwnedCelebs do
    if member.State=="Studio" then active=true;break end
   end
   put(shortcut,"Visible",active or (released and artistId~=nil))
   put(jump,"Text",if artistId then artistName(artistId)..tr(" · К готовому релизу ›"," · Go to ready release ›") else freeStudioCaption())
  end)
  if released then
  local overview=row(scroll,"Streaming",86,1)
  overview.BackgroundColor3=Color3.fromHex("103B36")
  local stats=text(overview,"",S(.035,.05),S(.48,.33),P.Text,20)
  local rate=text(overview,"",S(.035,.40),S(.48,.25),P.GreenText,15)
  local studio=text(overview,"",S(.035,.68),S(.48,.25),P.Muted,13)
  local record=action(overview,"StudioHit","",S(.54,.18),S(.425,.64),P.Green,function()
   local artist=readyArtist()
   if artist then
       callbacks.MusicAction("DropAll","all",1)
   end
  end)
  bind(function()
   local music=currentState.Music
   local ready=readyArtist()~=nil
   put(stats,"Text",EconomyMath.formatNumber(music.Plays)..tr(" прослушиваний"," plays"))
   put(rate,"Text","+$"..EconomyMath.formatNumber(music.Rate)..tr(" / сек"," / sec"))
   put(studio,"Text",occupancy())
   put(record,"Text",if ready then tr("Выпустить все · стримы и +15% к базе за релиз","Release all · streams and +15% base earnings per release") else tr("Нет готовых треков","No tracks ready"))
   put(record,"BackgroundColor3",if ready then P.Green else P.GreenSoft);put(record,"TextColor3",if ready then P.Bezel else P.GreenText)
   put(record,"Interactable",ready)
  end)
  for i,upgrade in m.Upgrades do
   local card=row(scroll,upgrade.Key,72,i+1)
   local titles={tr("Рекомендации","Discovery"),tr("Доход с треков","Track earnings"),tr("Новые слушатели","New listeners")}
   local title=text(card,"",S(.035,.12),S(.59,.38),P.Text,15)
   local levels={}
   for j=1,5 do
    levels[j]=makeSurface(card,"Level"..j,S(.105,.13),P.Soft,4)
    levels[j].Position=S(.035+(j-1)*.119,.67)
   end
   local btn=action(card,"Upgrade_"..upgrade.Key,"",S(.66,.18),S(.307,.64),P.Soft,function()
    local entry=currentState.Music.Upgrades[i]
    if hasMusicReleases(currentState) and entry.Cost and currentState.Cash>=entry.Cost then callbacks.MusicAction("Upgrade",entry.Key,entry.Level+1) end
   end)
   bind(function()
    local entry=currentState.Music.Upgrades[i]
    put(title,"Text",titles[i].."  +"..entry.Current.."%")
    for j,block in levels do put(block,"BackgroundColor3",if j<=entry.Level then P.Green else P.Soft) end
    put(btn,"Text",if entry.Cost then "$"..EconomyMath.formatNumber(entry.Cost) else tr("МАКС","MAX"))
    put(btn,"BackgroundColor3",if entry.Cost and currentState.Cash>=entry.Cost then P.Blue else P.Soft)
   end)
  end
  end
  local applyFilter=if released then filterRow(scroll,"Music",8) else nil
  for index,def in CelebConfig.List do
   local id=def.Id
   if not m.Artists[id] or not currentState.OwnedCelebs[id] then continue end
   local profile=row(scroll,"MusicCard_"..id,108,10+index)
   if applyFilter then applyFilter(profile,id,def.Tier) end
   local face=makeArtistViewport(profile,id,UDim2.fromOffset(70,70),P.Soft,9,true)
   face.Position=UDim2.fromOffset(8,9)
   local name=text(profile,artistName(id),U(0,86,.04,0),U(.70,-86,.23,0),P.Text,19)
   local stats=text(profile,"",U(0,86,.28,0),U(.70,-86,.23,0),P.GreenText,15)
   local status=text(profile,"",U(0,86,.52,0),U(.70,-86,.22,0),P.Muted,14)
   local earnings=text(profile,"",U(0,86,.75,0),U(.70,-86,.21,0),P.BlueText,13)
   local btn=action(profile,"OpenMusic_"..id,tr("Открыть ›","Open ›"),S(.72,.19),S(.25,.62),P.BlueSoft,function() openMusicArtist(id) end)
   local hit=Instance.new("TextButton");hit.Name="ArtistCardClick";hit.Size=S(1,1);hit.Text="";hit.BackgroundTransparency=1
   hit.ZIndex=10;hit.Parent=profile
   hit.Activated:Connect(function() openMusicArtist(id) end)
   bind(function()
    local d=currentState.OwnedCelebs[id]
    local a=currentState.Music.Artists[id]
    if not d or not a then return end
    local ready=releasePending(id)
    local priority=if ready then 0 elseif currentState.ActiveStageCeleb==id then 1 else 2
    put(profile,"LayoutOrder",10+priority*#CelebConfig.List+index)
    put(stats,"Text",releaseCount(id).." · +"..(d.TracksReleased*15).."%")
    put(status,"Text",musicStatus(id))
    put(status,"TextColor3",if ready then P.GreenText else P.Muted)
    put(earnings,"Text","+$"..EconomyMath.formatNumber(a.Rate)..tr("/с","/s"))
    put(btn,"Text",if ready then tr("К релизу ›","Release ›") else tr("Открыть ›","Open ›"))
   end)
  end
  if released then futureRow(scroll,100000) end
 end
  local function buildSettings()
		local scroll = makeSubPage(if currentLang == "RU" then "Настройки" else "Settings")
		local holder = Instance.new("Frame")
		holder.Name = "BentoSettings"
		holder.Size = UDim2.new(1, -4, 0, 238)
		holder.BackgroundTransparency = 1
		holder.Parent = scroll
		callbacks.MountSettings(holder)
 holder.LayoutOrder=1
 local replay=action(scroll,"ReplayIntro",tr("▶  Посмотреть интро","▶  Watch intro"),S(0,0),U(1,-8,0,44),P.BlueSoft,function() require(script.Parent.IntroCutsceneController).Replay() end)
 replay.LayoutOrder=2
	end

	local function highlight(tab:TabId)
  local q=currentState.Quest
  local key:string?=nil
  if q and q.Id~="all_done" then
   if tab=="Home" then key=if q.Id=="first_concert" then "StartShow" else "Next"
   elseif tab=="Artists" and q.Id=="assign_stage" then key="twelve_twelve_OnStage"
   elseif tab=="Artists" and q.CelebId and q.Ready then key="Sign_"..q.CelebId
   elseif tab=="Venue" and q.Ready then
    local item=UpgradeConfig.StageStatus(currentState.Upgrades).NextItem
    if item then key="Buy_"..item.Branch end
   elseif tab=="Music" and q.Id=="release" then
    local action=contentArea:FindFirstChild("StudioHit",true)
    if action and action:IsA("GuiButton") and action.Interactable then key="StudioHit" end
   end
  end
  local old=contentArea:FindFirstChild("GuidePulse",true)
  if old and old.Parent and old.Parent.Name~=key then old:Destroy() end
  local target=key and contentArea:FindFirstChild(key,true)
  if target and target:IsA("GuiButton") then pulse(target) end
 end
 selectTab=function(tab:TabId,animate:boolean?)
  selectedTab=tab
  local goal=screenGui:GetAttribute("CompactGoal")
  clockLbl.Text=if tab~="Home" and type(goal)=="string" and goal~="" then goal else os.date("%H:%M").."  •  "..(if currentLang=="RU" then Brand.CityNameRu else Brand.CityNameEn)
  if not currentState or not isOpen then return end
  local key=stamp(tab)
  local page=pages[tab]
  if active and active~=page then active.root.Visible=false end
  if page and page.key==key then
   local switching=active~=page
    if switching then moveDockIndicator(tab) end
   active=page
   contentArea=page.root
   contentArea.Visible=true
   tickPage(page)
   highlight(tab)
   return
  end
  local oldScroll=page and page.root:FindFirstChild("TabScroll")
  local pos=if oldScroll and oldScroll:IsA("ScrollingFrame") then oldScroll.CanvasPosition else Vector2.zero
  if tab=="Music" then
   if page and not page.artist then musicListPosition=pos end
   if not selectedMusicArtistId then pos=musicListPosition
   elseif not page or page.artist~=selectedMusicArtistId then pos=Vector2.zero end
  end
  if page then
   if tab=="Venue" then for _,view in arenaViews do view.Parent=nil end end
   for _,view in portraits do if view:IsDescendantOf(page.root) then view.Parent=nil end end
   page.root:Destroy()
  end
  contentArea=Instance.new("Frame")
  contentArea.Name=tab
  contentArea.Size=S(1,1)
  contentArea.BackgroundTransparency=1
  contentArea.Parent=host
  page={root=contentArea,key=key,updates={},artist=if tab=="Music" then selectedMusicArtistId else nil}
  pages[tab]=page
  active=page
  moveDockIndicator(tab)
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
		elseif tab == "Music" then
			buildMusic()
		elseif tab == "Settings" then
			buildSettings()
		end

		highlight(tab)
  local scroll=contentArea:FindFirstChild("TabScroll")
  if scroll and scroll:IsA("ScrollingFrame") then
   local targetScroll=scroll
   targetScroll.CanvasPosition=pos
   if pos.Y>0 then
    game:GetService("RunService").RenderStepped:Once(function()
     if targetScroll.Parent then
      local limit=math.max(0,targetScroll.AbsoluteCanvasSize.Y-targetScroll.AbsoluteWindowSize.Y)
      targetScroll.CanvasPosition=Vector2.new(pos.X,math.clamp(pos.Y,0,limit))
     end
    end)
   end
  end
  if animate and not GuiService.ReducedMotionEnabled then
   contentArea.Position=UDim2.fromOffset(0,8)
   TweenService:Create(contentArea,TweenInfo.new(.18,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Position=UDim2.fromOffset(0,0)}):Play()
  end
 end
 local captions:{TextLabel}={}
	local musicBadge=Instance.new("TextLabel")
	for idx,item in dockItems do
		local btn=makeBtn(dock,"Dock_"..item.Id,"",UDim2.fromOffset(56,63),P.Soft,P.Text,13,function() if item.Id=="Music" then selectedMusicArtistId=nil end;selectTab(item.Id,true) end)
		btn.AnchorPoint=Vector2.new(.5,0)
		btn.Position=U(.5,2,0,9+(idx-1)*71)
  Prism.tile(btn,item.Id)
  Prism.icon(btn,item.Id,S(.09,.025),S(.82,.66),nil)
		local caption=text(btn,item.Ru,S(.04,.69),S(.92,.24),P.Text,11)
		caption.TextXAlignment=Enum.TextXAlignment.Center
		captions[idx]=caption
		if item.Id=="Codex" or item.Id=="Music" then
			local badge=if item.Id=="Music" then musicBadge else Instance.new("TextLabel")
			badge.Size=UDim2.fromOffset(18,18)
			badge.Position=U(1,-16,0,0)
			badge.BackgroundColor3=if item.Id=="Music" then P.Green else P.Rose
			badge.Font=Enum.Font.GothamBlack
			badge.TextSize=12
			badge.TextColor3=P.Light
			badge.Text="!"
			badge.Visible=false
			badge.ZIndex=12
			rc(badge,9)
			badge.Parent=btn
			if item.Id=="Codex" then dockCareerBadge=badge else pulse(badge) end
		end
	end
 local storeKey=makeBtn(dock,"Dock_Shop","",UDim2.fromOffset(56,63),P.Soft,P.Text,13,function()
  local channel=Players.LocalPlayer.PlayerGui:FindFirstChild("FestivalAction")
  if channel and channel:IsA("BindableEvent") then channel:Fire("Shop") end
 end)
 storeKey.AnchorPoint=Vector2.new(.5,0)
 storeKey.Position=U(.5,2,0,364)
 Prism.tile(storeKey,"Shop")
 Prism.icon(storeKey,"Shop",S(.09,.025),S(.82,.66),nil)
 local storeText=text(storeKey,"Магазин",S(.04,.69),S(.92,.24),P.Text,11)
 storeText.TextXAlignment=Enum.TextXAlignment.Center
	refreshLayout = function()
		if isOpen and currentState then
			selectTab(selectedTab, false)
		end
	end

 local function chrome()
  put(storeText,"Text",tr("Магазин","Shop"))
  for i,entry in dockItems do put(captions[i],"Text",tr(entry.Ru,entry.En)) end
  put(musicBadge,"Visible",readyArtist()~=nil)
  local badge=dockCareerBadge
  if badge then
   local count=countClaimableLevels(currentState)
   put(badge,"Visible",count>0)
   put(badge,"Text",tostring(count))
  end
 end
 local restoreTouch = false
 local starter=game:GetService("StarterGui")
 local prompts=game:GetService("ProximityPromptService")
 local restoreList,restorePrompts=false,false
	local function setOpen(open: boolean)
		if isOpen == open then
			return
		end
		isOpen = open
		root.Interactable=open
		if open then
            restorePrompts=prompts.Enabled
            prompts.Enabled=false
            pcall(function()
                restoreList=starter:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
                starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
            end)
        else
            if restorePrompts then
                prompts.Enabled=true
            end
            if restoreList then
                pcall(function()
                    starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,true)
                end)
            end
        end
        if open and GuiService.TouchControlsEnabled then
			restoreTouch = true
			GuiService.TouchControlsEnabled = false
		elseif not open and restoreTouch then
			GuiService.TouchControlsEnabled = true
			restoreTouch = false
		end
		if open then
			local q=currentState and currentState.Quest
			if q then
				if q.Id=="first_concert" then selectedTab="Home"
				elseif q.Id=="assign_stage" or q.Id=="sign_first" then selectedTab="Artists"
				elseif q.Id=="release" then selectedTab="Music"
				elseif q.ActionTab=="Venue" and q.Ready then selectedTab="Venue"
				elseif q.ActionTab=="Venue" then selectedTab="Home" end
			end
			if currentState then chrome() end
   root.Visible = true
			rootScale.Scale = if GuiService.ReducedMotionEnabled then 1 else .92
			TweenService:Create(
				rootScale,
				TweenInfo.new(if GuiService.ReducedMotionEnabled then 0 else .18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			selectTab(selectedTab,false)
		else
			local tw = TweenService:Create(
				rootScale,
				TweenInfo.new(if GuiService.ReducedMotionEnabled then 0 else .18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Scale = if GuiService.ReducedMotionEnabled then 1 else .92 }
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
			task.wait(.5)
   if isOpen and currentState then
    local goal=screenGui:GetAttribute("CompactGoal")
    put(clockLbl,"Text",if selectedTab~="Home" and type(goal)=="string" and goal~="" then goal else os.date("%H:%M").."  •  "..tr(Brand.CityNameRu,Brand.CityNameEn))
    if active and (selectedTab=="Home" or selectedTab=="Artists" or selectedTab=="Music") then tickPage(assert(active)) end
   end
		end
	end)

	return {
		Root = root,
		Toggle = function()
			setOpen(not isOpen)
		end,
		SetOpen = setOpen,
        OpenTab=function(tab:TabId)
            selectedMusicArtistId=nil
            setOpen(true)
            selectTab(tab,true)
        end,
		IsOpen = function()
			return isOpen
		end,
		UpdateState = function(state: any, lang: Localization.Lang)
			currentState=state
   currentLang=lang
   if not isOpen then return end
   chrome()
   selectTab(selectedTab,false)
  end,
 }
end

return TabletUI
