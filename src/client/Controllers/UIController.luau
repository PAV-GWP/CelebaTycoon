--!strict

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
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
	btn.Text = text
	corner(btn, 10)
	btn.Activated:Connect(function()
		AudioController.PlaySfx("UiClick")
		onClick()
	end)
	btn.Parent = parent
	return btn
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
	local toastNonce = 0

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CelebaTycoonHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- ===== Top-left: Stats & Level =====
	local statsFrame = Instance.new("Frame")
	statsFrame.Name = "StatsBar"
	statsFrame.Size = UDim2.new(0.28, 0, 0, 68)
	statsFrame.Position = UDim2.fromOffset(10, 10)
	statsFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 34)
	statsFrame.BackgroundTransparency = 0.14
	statsFrame.Parent = screenGui
	corner(statsFrame, 12)

	local cashLabel = Instance.new("TextLabel")
	cashLabel.Size = UDim2.new(1, -16, 0, 26)
	cashLabel.Position = UDim2.fromOffset(10, 6)
	cashLabel.BackgroundTransparency = 1
	cashLabel.TextColor3 = Color3.fromRGB(118, 255, 162)
	cashLabel.TextXAlignment = Enum.TextXAlignment.Left
	cashLabel.Font = Enum.Font.GothamBlack
	cashLabel.TextSize = 18
	cashLabel.Text = "$0  (+0/s)"
	cashLabel.Parent = statsFrame

	local levelLabel = Instance.new("TextLabel")
	levelLabel.Size = UDim2.new(1, -16, 0, 18)
	levelLabel.Position = UDim2.fromOffset(10, 32)
	levelLabel.BackgroundTransparency = 1
	levelLabel.TextColor3 = Color3.fromRGB(235, 238, 255)
	levelLabel.TextXAlignment = Enum.TextXAlignment.Left
	levelLabel.Font = Enum.Font.GothamBold
	levelLabel.TextSize = 12
	levelLabel.Text = "Lv.1"
	levelLabel.Parent = statsFrame

	local xpBg = Instance.new("Frame")
	xpBg.Size = UDim2.new(1, -20, 0, 7)
	xpBg.Position = UDim2.fromOffset(10, 54)
	xpBg.BackgroundColor3 = Color3.fromRGB(48, 52, 74)
	xpBg.Parent = statsFrame
	corner(xpBg, 4)

	local xpFill = Instance.new("Frame")
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.BackgroundColor3 = Color3.fromRGB(122, 102, 255)
	xpFill.Parent = xpBg
	corner(xpFill, 4)

	-- ===== Top-center: Goal =====
	local goalLabel = Instance.new("TextLabel")
	goalLabel.Name = "GoalBanner"
	goalLabel.Size = UDim2.new(0.30, 0, 0, 38)
	goalLabel.AnchorPoint = Vector2.new(0.5, 0)
	goalLabel.Position = UDim2.new(0.5, 0, 0, 10)
	goalLabel.BackgroundColor3 = Color3.fromRGB(26, 28, 44)
	goalLabel.BackgroundTransparency = 0.16
	goalLabel.TextColor3 = Color3.fromRGB(255, 224, 96)
	goalLabel.Font = Enum.Font.GothamBold
	goalLabel.TextSize = 13
	goalLabel.TextWrapped = true
	goalLabel.Text = "..."
	goalLabel.Parent = screenGui
	corner(goalLabel, 10)

	-- ===== Toast =====
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "Toast"
	toastLabel.Size = UDim2.new(0.34, 0, 0, 34)
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 54)
	toastLabel.BackgroundColor3 = Color3.fromRGB(48, 125, 240)
	toastLabel.BackgroundTransparency = 1
	toastLabel.TextColor3 = Color3.new(1, 1, 1)
	toastLabel.TextTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 14
	toastLabel.Text = ""
	toastLabel.Parent = screenGui
	corner(toastLabel, 10)

	local function showToast(text: string, color: Color3)
		toastNonce += 1
		local myNonce = toastNonce
		toastLabel.Text = text
		toastLabel.BackgroundColor3 = color
		toastLabel.BackgroundTransparency = 0.08
		toastLabel.TextTransparency = 0
		task.delay(2.4, function()
			if toastNonce == myNonce then
				toastLabel.BackgroundTransparency = 1
				toastLabel.TextTransparency = 1
			end
		end)
	end

	-- ===== Top-right: Mute & Settings =====
	local settingsPanel: Frame
	local topRight = Instance.new("Frame")
	topRight.Size = UDim2.fromOffset(146, 44)
	topRight.AnchorPoint = Vector2.new(1, 0)
	topRight.Position = UDim2.new(1, -10, 0, 10)
	topRight.BackgroundTransparency = 1
	topRight.Parent = screenGui

	local muteBtn = makeButton(
		topRight,
		"MuteBtn",
		"🔊",
		UDim2.fromOffset(48, 44),
		Color3.fromRGB(38, 42, 62),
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
	muteBtn.Position = UDim2.fromOffset(0, 0)

	local settingsBtn = makeButton(
		topRight,
		"SettingsBtn",
		Localization.Get(lang, "BTN_SETTINGS"),
		UDim2.fromOffset(90, 44),
		Color3.fromRGB(52, 58, 86),
		function()
			settingsPanel.Visible = not settingsPanel.Visible
		end
	)
	settingsBtn.Position = UDim2.fromOffset(56, 0)

	-- ===== Bottom-left: Quick onboarding trash/collect actions (shown when needed) =====
	local quickStrip = Instance.new("Frame")
	quickStrip.Name = "QuickActions"
	quickStrip.Size = UDim2.fromOffset(220, 48)
	quickStrip.AnchorPoint = Vector2.new(0, 1)
	quickStrip.Position = UDim2.new(0, 12, 1, -14)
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
			UDim2.fromOffset(52, 46),
			Color3.fromRGB(224, 166, 48),
			function()
				c2s.ClearTrash:FireServer(tid)
			end
		)
	end

	local collectBtn = makeButton(
		quickStrip,
		"CollectBtn",
		"💵 $0",
		UDim2.fromOffset(108, 46),
		Color3.fromRGB(48, 184, 98),
		function()
			c2s.CollectRegister:FireServer()
		end
	)

	-- ===== Bottom-right: Program bar + Concert + Tablet =====
	local tablet: TabletUI.TabletHandle
	local programBar = Instance.new("Frame")
	programBar.Name = "ProgramBar"
	programBar.Size = UDim2.fromOffset(244, 34)
	programBar.AnchorPoint = Vector2.new(1, 1)
	programBar.Position = UDim2.new(1, -12, 1, -122)
	programBar.BackgroundTransparency = 1
	programBar.Parent = screenGui

	local progLayout = Instance.new("UIListLayout")
	progLayout.FillDirection = Enum.FillDirection.Horizontal
	progLayout.Padding = UDim.new(0, 4)
	progLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	progLayout.Parent = programBar

	local programBtns: { [string]: TextButton } = {}
	for _, pid in EconomyConfig.ConcertProgramOrder do
		programBtns[pid] = makeButton(
			programBar,
			"Prog_" .. pid,
			Localization.Get(lang, "PROGRAM_" .. string.upper(pid)),
			UDim2.fromOffset(78, 32),
			if pid == selectedProgram
				then Color3.fromRGB(240, 164, 42)
				else Color3.fromRGB(42, 46, 68),
			function()
				selectedProgram = pid
				for k, b in programBtns do
					b.BackgroundColor3 = if k == selectedProgram
						then Color3.fromRGB(240, 164, 42)
						else Color3.fromRGB(42, 46, 68)
				end
			end
		)
	end

	local bottomRight = Instance.new("Frame")
	bottomRight.Size = UDim2.fromOffset(244, 58)
	bottomRight.AnchorPoint = Vector2.new(1, 1)
	bottomRight.Position = UDim2.new(1, -12, 1, -56)
	bottomRight.BackgroundTransparency = 1
	bottomRight.Parent = screenGui

	local concertBtn = makeButton(
		bottomRight,
		"ConcertBtn",
		"🎤 " .. Localization.Get(lang, "BTN_CONCERT"),
		UDim2.fromOffset(124, 54),
		Color3.fromRGB(56, 194, 112),
		function()
			c2s.StartConcert:FireServer(selectedProgram)
		end
	)
	concertBtn.Position = UDim2.fromOffset(0, 0)

	local phoneBtn = makeButton(
		bottomRight,
		"PhoneBtn",
		"📱 " .. Localization.Get(lang, "BTN_PHONE"),
		UDim2.fromOffset(112, 54),
		Color3.fromHex("#5B74FF"),
		function()
			tablet.Toggle()
		end
	)
	phoneBtn.Position = UDim2.fromOffset(132, 0)

	-- ===== Landscape iPad-style Tablet (1024x600, sky-blue mockup + 3D ViewportFrame artists) =====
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
			showToast(Localization.Get(lang, "SHOP_NOTE"), Color3.fromHex("#2568E8"))
		end,
	})

	-- ===== Settings Panel (matches Tablet palette) =====
	settingsPanel = Instance.new("Frame")
	settingsPanel.Name = "SettingsPanel"
	settingsPanel.Size = UDim2.fromOffset(244, 214)
	settingsPanel.AnchorPoint = Vector2.new(1, 0)
	settingsPanel.Position = UDim2.new(1, -10, 0, 62)
	settingsPanel.BackgroundColor3 = Color3.fromHex("#161829")
	settingsPanel.Visible = false
	settingsPanel.Parent = screenGui
	corner(settingsPanel, 14)

	local settingsStroke = Instance.new("UIStroke")
	settingsStroke.Thickness = 1.5
	settingsStroke.Color = Color3.fromHex("#2B304D")
	settingsStroke.Parent = settingsPanel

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
		Color3.fromHex("#5B74FF"),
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
		Color3.fromHex("#22253D"),
		function()
			if not currentState then
				return
			end
			local nextVol = (currentState.Settings.MusicVolume + 0.25)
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

	local sfxStepBtn = makeButton(
		settingsPanel,
		"SfxVolBtn",
		"SFX: 80%",
		UDim2.new(1, 0, 0, 38),
		Color3.fromHex("#22253D"),
		function()
			if not currentState then
				return
			end
			local nextVol = (currentState.Settings.SfxVolume + 0.25)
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

	makeButton(
		settingsPanel,
		"CloseSettings",
		Localization.Get(lang, "BTN_CLOSE"),
		UDim2.new(1, 0, 0, 34),
		Color3.fromHex("#2F3452"),
		function()
			settingsPanel.Visible = false
		end
	)

	-- ===== Offline Cash Modal (matches Tablet palette) =====
	local offlineModal = Instance.new("Frame")
	offlineModal.Name = "OfflineModal"
	offlineModal.Size = UDim2.fromOffset(300, 138)
	offlineModal.AnchorPoint = Vector2.new(0.5, 0.5)
	offlineModal.Position = UDim2.fromScale(0.5, 0.45)
	offlineModal.BackgroundColor3 = Color3.fromHex("#161829")
	offlineModal.Visible = false
	offlineModal.Parent = screenGui
	corner(offlineModal, 16)

	local offlineStroke = Instance.new("UIStroke")
	offlineStroke.Thickness = 2
	offlineStroke.Color = Color3.fromHex("#2FD178")
	offlineStroke.Parent = offlineModal

	local offlineTitle = Instance.new("TextLabel")
	offlineTitle.Size = UDim2.new(1, -20, 0, 56)
	offlineTitle.Position = UDim2.fromOffset(10, 12)
	offlineTitle.BackgroundTransparency = 1
	offlineTitle.TextColor3 = Color3.fromHex("#2FD178")
	offlineTitle.Font = Enum.Font.GothamBlack
	offlineTitle.TextSize = 20
	offlineTitle.TextWrapped = true
	offlineTitle.Parent = offlineModal

	local offlineClaimBtn = makeButton(
		offlineModal,
		"OfflineClaim",
		"Claim",
		UDim2.new(1, -24, 0, 48),
		Color3.fromHex("#2FD178"),
		function()
			c2s.ClaimOfflineCash:FireServer()
		end
	)
	offlineClaimBtn.TextColor3 = Color3.fromHex("#0E101A")
	offlineClaimBtn.Position = UDim2.fromOffset(12, 76)

	local function renderState(state: any)
		currentState = state
		lang = state.Settings.Language or lang

		local lvlDef = LevelConfig.List[math.clamp(state.ManagerLevel, 1, LevelConfig.MaxLevel)]
		cashLabel.Text = string.format(
			"$%s  (+%s/s)",
			EconomyMath.formatNumber(state.Cash),
			EconomyMath.formatNumber(state.PassivePerSec)
		)
		local nextXp = if state.ManagerLevel < LevelConfig.MaxLevel
			then LevelConfig.List[state.ManagerLevel + 1].XpRequired
			else math.max(1, state.XP)
		local prevXp = lvlDef.XpRequired
		local pct = if state.ManagerLevel >= LevelConfig.MaxLevel
			then 1
			else math.clamp((state.XP - prevXp) / math.max(1, nextXp - prevXp), 0, 1)
		levelLabel.Text = string.format(
			"Lv.%d %s  (%d/%d XP)",
			state.ManagerLevel,
			Localization.Get(lang, lvlDef.TitleKey),
			state.XP,
			nextXp
		)
		xpFill.Size = UDim2.fromScale(pct, 1)

		goalLabel.Text = OnboardingController.GetGoalText(state, lang)
		settingsBtn.Text = Localization.Get(lang, "BTN_SETTINGS")
		phoneBtn.Text = "📱 " .. Localization.Get(lang, "BTN_PHONE")
		langToggleBtn.Text = "Lang: " .. lang
		musicStepBtn.Text =
			string.format("Music: %d%%", math.floor(state.Settings.MusicVolume * 100 + 0.5))
		sfxStepBtn.Text =
			string.format("SFX: %d%%", math.floor(state.Settings.SfxVolume * 100 + 0.5))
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
	end

	-- Тик таймера кнопки Концерт
	task.spawn(function()
		while true do
			task.wait(0.25)
			if currentState then
				local now = os.time()
				if ConcertController.IsActive() then
					local left = math.max(0, ConcertController.GetEndsAt() - now)
					concertBtn.Text = string.format("🎤 %ds", left)
					concertBtn.BackgroundColor3 = Color3.fromRGB(232, 134, 42)
				elseif currentState.ActiveStageCeleb == nil then
					concertBtn.Text = "🎤 " .. Localization.Get(lang, "BTN_CONCERT")
					concertBtn.BackgroundColor3 = Color3.fromRGB(70, 74, 96)
				else
					local cd = math.max(0, (currentState.ConcertCooldownEndsAt or 0) - now)
					if currentState.OnboardingStep < 4 or cd <= 0 then
						concertBtn.Text = "🎤 " .. Localization.Get(lang, "BTN_CONCERT")
						concertBtn.BackgroundColor3 = Color3.fromRGB(56, 194, 112)
					else
						concertBtn.Text = string.format("CD %ds", cd)
						concertBtn.BackgroundColor3 = Color3.fromRGB(82, 86, 112)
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
		if key == "NOTIFY_CASH_COLLECTED" then
			AudioController.PlaySfx("CashCollect")
		elseif key == "NOTIFY_TRASH_CLEARED" then
			AudioController.PlaySfx("TrashClear")
		elseif key == "NOTIFY_LEVEL_UP" then
			AudioController.PlaySfx("LevelUp")
		elseif
			key == "NOTIFY_UPGRADE_BOUGHT"
			or key == "NOTIFY_CELEB_SIGNED"
			or key == "NOTIFY_TRACK_READY"
			or key == "NOTIFY_PR_BOOST"
		then
			AudioController.PlaySfx("BuyUpgrade")
		end
		showToast(Localization.Get(lang, key), Color3.fromRGB(48, 125, 240))
	end)

	ConcertController.Init(screenGui, remotesFolder, function()
		return lang
	end, function()
		return if currentState then currentState.Upgrades.Promo else 0
	end, showToast)
	AudioController.StartZoneLoop()

	screenGui.Parent = playerGui
end

return UIController
