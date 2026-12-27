--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Localization = require(Shared.Config.Localization)
local EconomyMath = require(Shared.Math.EconomyMath)
local Remotes = require(Shared.Net.Remotes)

local AudioController = require(script.Parent.AudioController)

local ConcertController = {}

type FanEntry = {
	Model: Model,
	BaseCFrame: CFrame,
	Phase: number,
	Speed: number,
	LeftArm: BasePart?,
	RightArm: BasePart?,
}

local crowdEntries: { FanEntry } = {}
local ambientEntries: { FanEntry } = {}
local crowdConn: RBXScriptConnection? = nil
local ambientConn: RBXScriptConnection? = nil
local artistConn: RBXScriptConnection? = nil
local isActive = false
local activeConcertId = 0
local currentCueId = 0
local endsAt = 0
local activeTriggerFn: (() -> ())? = nil
local activeSetMobileFn: ((isMobile: boolean) -> ())? = nil

local SKIN_TONES = {
	Color3.fromRGB(245, 208, 178),
	Color3.fromRGB(224, 180, 146),
	Color3.fromRGB(196, 146, 112),
	Color3.fromRGB(154, 108, 82),
}

local OUTFIT_COLORS = {
	Color3.fromRGB(68, 118, 212),
	Color3.fromRGB(202, 82, 104),
	Color3.fromRGB(62, 162, 128),
	Color3.fromRGB(138, 92, 204),
	Color3.fromRGB(214, 158, 62),
	Color3.fromRGB(62, 70, 88),
	Color3.fromRGB(194, 202, 216),
	Color3.fromRGB(78, 168, 198),
}

local HAIR_COLORS = {
	Color3.fromRGB(36, 28, 24),
	Color3.fromRGB(84, 58, 36),
	Color3.fromRGB(205, 168, 92),
	Color3.fromRGB(142, 68, 52),
	Color3.fromRGB(24, 24, 30),
}

local function makeFanPart(
	name: string,
	size: Vector3,
	color: Color3,
	parent: Instance,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Лёгкий стилизованный посетитель без Humanoid (0 лагов на телефонах)
local function buildVisitorModel(
	name: string,
	basePos: Vector3,
	faceTarget: Vector3,
	rng: Random,
	armsUp: boolean,
	parent: Instance
): FanEntry
	local model = Instance.new("Model")
	model.Name = name

	local skin = SKIN_TONES[rng:NextInteger(1, #SKIN_TONES)]
	local shirt = OUTFIT_COLORS[rng:NextInteger(1, #OUTFIT_COLORS)]
	local pants = Color3.fromRGB(38, 42, 54)
	local hair = HAIR_COLORS[rng:NextInteger(1, #HAIR_COLORS)]

	local cf = CFrame.lookAt(basePos, Vector3.new(faceTarget.X, basePos.Y, faceTarget.Z))

	local torso = makeFanPart("Torso", Vector3.new(1.5, 1.8, 0.85), shirt, model)
	torso.CFrame = cf * CFrame.new(0, 2.5, 0)
	model.PrimaryPart = torso

	local leftLeg = makeFanPart("LeftLeg", Vector3.new(0.65, 1.6, 0.72), pants, model)
	leftLeg.CFrame = cf * CFrame.new(-0.4, 0.8, 0)
	local rightLeg = makeFanPart("RightLeg", Vector3.new(0.65, 1.6, 0.72), pants, model)
	rightLeg.CFrame = cf * CFrame.new(0.4, 0.8, 0)

	local head = makeFanPart("Head", Vector3.new(1.05, 1.05, 1.05), skin, model, Enum.PartType.Ball)
	head.CFrame = cf * CFrame.new(0, 4.0, 0)

	local hairPart = makeFanPart("Hair", Vector3.new(1.12, 0.52, 1.12), hair, model)
	hairPart.CFrame = cf * CFrame.new(0, 4.38, 0.04)

	local leftArm = makeFanPart("LeftArm", Vector3.new(0.48, 1.5, 0.5), shirt, model)
	local rightArm = makeFanPart("RightArm", Vector3.new(0.48, 1.5, 0.5), shirt, model)
	if armsUp then
		leftArm.CFrame = cf
			* CFrame.new(-1.02, 3.85, -0.1)
			* CFrame.Angles(math.rad(-25), 0, math.rad(18))
		rightArm.CFrame = cf
			* CFrame.new(1.02, 3.85, -0.1)
			* CFrame.Angles(math.rad(-25), 0, math.rad(-18))
	else
		leftArm.CFrame = cf * CFrame.new(-1.02, 2.5, 0)
		rightArm.CFrame = cf * CFrame.new(1.02, 2.5, 0)
	end

	model.Parent = parent

	return {
		Model = model,
		BaseCFrame = model:GetPivot(),
		Phase = rng:NextNumber(0, math.pi * 2),
		Speed = rng:NextNumber(6.2, 8.2),
		LeftArm = leftArm,
		RightArm = rightArm,
	}
end

local function findMyPlot(): Model?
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
	return nil
end

local function clearCrowd()
	if crowdConn then
		crowdConn:Disconnect()
		crowdConn = nil
	end
	if artistConn then
		artistConn:Disconnect()
		artistConn = nil
	end
	for _, entry in crowdEntries do
		entry.Model:Destroy()
	end
	table.clear(crowdEntries)
end

local function startAmbientVisitors()
	if ambientConn then
		return
	end
	local plots = Workspace:FindFirstChild("Plots")
	if not plots then
		return
	end
	local myPlot = findMyPlot()
	if not myPlot or not myPlot.PrimaryPart then
		return
	end
	local origin = myPlot.PrimaryPart.CFrame
	local rng = Random.new(42)

	-- 4 спокойных посетителя в локальных координатах FanZone (FloorBase центр на Y=-1 -> +1 чтобы стоять на Y=0!)
	local spots = {
		{ Pos = Vector3.new(-14, 1, 4), Look = Vector3.new(0, 1, -16) },
		{ Pos = Vector3.new(14, 1, 5), Look = Vector3.new(0, 1, -16) },
		{ Pos = Vector3.new(-12, 1, 14), Look = Vector3.new(0, 1, -16) },
		{ Pos = Vector3.new(12, 1, 13), Look = Vector3.new(0, 1, -16) },
	}
	for i, s in spots do
		local entry = buildVisitorModel(
			"AmbientVisitor_" .. i,
			(origin * CFrame.new(s.Pos)).Position,
			(origin * CFrame.new(s.Look)).Position,
			rng,
			false,
			Workspace.CurrentCamera
		)
		table.insert(ambientEntries, entry)
	end

	ambientConn = RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for _, entry in ambientEntries do
			local sway = math.sin(t * 1.4 + entry.Phase) * 0.08
			entry.Model:PivotTo(entry.BaseCFrame * CFrame.new(0, sway, 0))
		end
	end)
end

local function spawnLocalCrowd(promoLevel: number)
	clearCrowd()
	local myPlot = findMyPlot()
	if not myPlot or not myPlot.PrimaryPart then
		return
	end

	local count = math.clamp(8 + promoLevel * 3, 8, 22)
	local origin = myPlot.PrimaryPart.CFrame
	local stageTarget = (origin * CFrame.new(0, 1, -16.5)).Position
	local rng = Random.new()

	for i = 1, count do
		local row = math.floor((i - 1) / 6)
		local col = (i - 1) % 6
		local fx = (col - 2.5) * 4.2 + rng:NextNumber(-0.8, 0.8)
		local fz = -2 + row * 4.0 + rng:NextNumber(-0.6, 0.6)
		local entry = buildVisitorModel(
			"LocalFan_" .. i,
			(origin * CFrame.new(fx, 1, fz)).Position,
			stageTarget,
			rng,
			true,
			Workspace.CurrentCamera
		)
		table.insert(crowdEntries, entry)
	end

	crowdConn = RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for _, entry in crowdEntries do
			local bounce = math.abs(math.sin(t * entry.Speed + entry.Phase)) * 0.95
			entry.Model:PivotTo(entry.BaseCFrame * CFrame.new(0, bounce, 0))
		end
	end)

	-- Плавное покачивание артиста на сцене во время шоу
	local stageArtists = myPlot:FindFirstChild("StageArtists")
	if stageArtists then
		local basePivots: { [Model]: CFrame } = {}
		for _, m in stageArtists:GetChildren() do
			if m:IsA("Model") then
				basePivots[m] = m:GetPivot()
			end
		end
		artistConn = RunService.Heartbeat:Connect(function()
			local t = os.clock()
			for m, base in basePivots do
				if m.Parent and m:GetAttribute("VisibleOnStage") == true then
					local bob = math.abs(math.sin(t * 5.2)) * 0.42
					local tilt = math.sin(t * 2.6) * math.rad(4)
					m:PivotTo(base * CFrame.new(0, bob, 0) * CFrame.Angles(0, tilt, 0))
				end
			end
		end)
	end
end

function ConcertController.IsActive(): boolean
	return isActive
end

function ConcertController.GetEndsAt(): number
	return endsAt
end

function ConcertController.TriggerCurrentCue(): boolean
	if activeTriggerFn and isActive and activeConcertId > 0 and currentCueId > 0 then
		activeTriggerFn()
		return true
	end
	return false
end

function ConcertController.SetMobileLayout(isMobile: boolean)
	if activeSetMobileFn then
		activeSetMobileFn(isMobile)
	end
end

function ConcertController.Init(
	screenGui: ScreenGui,
	remotesFolder: Folder,
	getLang: () -> Localization.Lang,
	getPromoLevel: () -> number,
	onToast: (text: string, color: Color3) -> ()
)
	local concertEvent = remotesFolder:WaitForChild(Remotes.S2C.ConcertEvent) :: RemoteEvent
	local tapCueRemote = remotesFolder:WaitForChild(Remotes.C2S.TapConcertCue) :: RemoteEvent
	local TweenService = game:GetService("TweenService")

	task.delay(1.5, function()
		startAmbientVisitors()
	end)

	-- Bottom-center glossy Concert FX Cue (PC wide pill / Mobile circular badge)
	local cueContainer = Instance.new("Frame")
	cueContainer.Name = "ConcertCueContainer"
	cueContainer.Size = UDim2.fromOffset(230, 108)
	cueContainer.AnchorPoint = Vector2.new(0.5, 1)
	cueContainer.Position = UDim2.new(0.5, 0, 1, -18)
	cueContainer.BackgroundTransparency = 1
	cueContainer.Visible = false
	cueContainer.ZIndex = 12
	cueContainer.Parent = screenGui

	local cueHeaderPill = Instance.new("TextLabel")
	cueHeaderPill.Name = "CueBonusPill"
	cueHeaderPill.Size = UDim2.fromOffset(172, 22)
	cueHeaderPill.AnchorPoint = Vector2.new(0.5, 0)
	cueHeaderPill.Position = UDim2.fromScale(0.5, 0)
	cueHeaderPill.BackgroundColor3 = Color3.fromHex("#0F172A")
	cueHeaderPill.TextColor3 = Color3.fromHex("#F8FAFC")
	cueHeaderPill.Font = Enum.Font.GothamBold
	cueHeaderPill.TextSize = 11
	cueHeaderPill.Text = "ШОУ FX • +25%"
	local hdrCorner = Instance.new("UICorner")
	hdrCorner.CornerRadius = UDim.new(1, 0)
	hdrCorner.Parent = cueHeaderPill
	cueHeaderPill.Parent = cueContainer

	local cueRing = Instance.new("Frame")
	cueRing.Name = "CueRing"
	cueRing.Size = UDim2.fromOffset(96, 96)
	cueRing.AnchorPoint = Vector2.new(0.5, 1)
	cueRing.Position = UDim2.fromScale(0.5, 1)
	cueRing.BackgroundColor3 = Color3.fromHex("#1A2332")
	cueRing.Visible = false
	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(1, 0)
	ringCorner.Parent = cueRing
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Thickness = 3.5
	ringStroke.Color = Color3.fromHex("#FACC15")
	ringStroke.Parent = cueRing
	cueRing.Parent = cueContainer

	local cueBtn = Instance.new("TextButton")
	cueBtn.Name = "ConcertCueButton"
	cueBtn.Size = UDim2.fromOffset(216, 72)
	cueBtn.AnchorPoint = Vector2.new(0.5, 1)
	cueBtn.Position = UDim2.new(0.5, 0, 1, -2)
	cueBtn.BackgroundColor3 = Color3.fromHex("#EA580C")
	cueBtn.AutoButtonColor = false
	cueBtn.Text = ""
	local cueCorner = Instance.new("UICorner")
	cueCorner.CornerRadius = UDim.new(0, 18)
	cueCorner.Parent = cueBtn
	local cueStroke = Instance.new("UIStroke")
	cueStroke.Thickness = 1
	cueStroke.Color = Color3.fromHex("#C2410C")
	cueStroke.Transparency = 0.5
	cueStroke.Parent = cueBtn
	cueBtn.Parent = cueContainer

	local cueFace = Instance.new("Frame")
	cueFace.Size = UDim2.new(1, 0, 1, -4)
	cueFace.BackgroundColor3 = Color3.fromHex("#F97316")
	cueFace.BorderSizePixel = 0
	local faceCorner = Instance.new("UICorner")
	faceCorner.CornerRadius = UDim.new(0, 16)
	faceCorner.Parent = cueFace
	cueFace.Parent = cueBtn

	local cueLabel = Instance.new("TextLabel")
	cueLabel.Size = UDim2.new(1, -12, 0, 32)
	cueLabel.Position = UDim2.fromOffset(6, 8)
	cueLabel.BackgroundTransparency = 1
	cueLabel.TextColor3 = Color3.new(1, 1, 1)
	cueLabel.Font = Enum.Font.GothamBlack
	cueLabel.TextSize = 20
	cueLabel.Text = "🔥 ОГОНЬ!"
	cueLabel.Parent = cueFace

	local timerBg = Instance.new("Frame")
	timerBg.Size = UDim2.new(1, -34, 0, 6)
	timerBg.AnchorPoint = Vector2.new(0.5, 1)
	timerBg.Position = UDim2.new(0.5, 0, 1, -18)
	timerBg.BackgroundColor3 = Color3.fromHex("#9A3412")
	local tbc = Instance.new("UICorner")
	tbc.CornerRadius = UDim.new(1, 0)
	tbc.Parent = timerBg
	timerBg.Parent = cueFace

	local timerFill = Instance.new("Frame")
	timerFill.Size = UDim2.fromScale(1, 1)
	timerFill.BackgroundColor3 = Color3.fromHex("#FDE047")
	local tfc = Instance.new("UICorner")
	tfc.CornerRadius = UDim.new(1, 0)
	tfc.Parent = timerFill
	timerFill.Parent = timerBg

	local keyHint = Instance.new("TextLabel")
	keyHint.Size = UDim2.new(1, 0, 0, 16)
	keyHint.AnchorPoint = Vector2.new(0.5, 1)
	keyHint.Position = UDim2.new(0.5, 0, 1, -2)
	keyHint.BackgroundTransparency = 1
	keyHint.TextColor3 = Color3.fromHex("#FFF3D6")
	keyHint.Font = Enum.Font.GothamBold
	keyHint.TextSize = 10
	keyHint.Text = "[ПРОБЕЛ]"
	keyHint.Parent = cueFace

	local activeTimerTween: Tween? = nil
	local mobileMode = false

	local function applyCueLayout(isMobile: boolean)
		mobileMode = isMobile
		if isMobile then
			cueContainer.Size = UDim2.fromOffset(104, 104)
			cueContainer.Position = UDim2.new(0.5, 0, 1, -18)
			cueHeaderPill.Visible = false
			cueRing.Visible = true
			cueBtn.Size = UDim2.fromOffset(80, 80)
			cueBtn.Position = UDim2.new(0.5, 0, 1, -8)
			cueCorner.CornerRadius = UDim.new(1, 0)
			faceCorner.CornerRadius = UDim.new(1, 0)
			cueLabel.Size = UDim2.new(1, -6, 1, -6)
			cueLabel.Position = UDim2.fromOffset(3, 3)
			cueLabel.TextSize = 13
			timerBg.Visible = false
			keyHint.Visible = false
		else
			cueContainer.Size = UDim2.fromOffset(230, 108)
			cueContainer.Position = UDim2.new(0.5, 0, 1, -18)
			cueHeaderPill.Visible = true
			cueRing.Visible = false
			cueBtn.Size = UDim2.fromOffset(216, 72)
			cueBtn.Position = UDim2.new(0.5, 0, 1, -2)
			cueCorner.CornerRadius = UDim.new(0, 18)
			faceCorner.CornerRadius = UDim.new(0, 16)
			cueLabel.Size = UDim2.new(1, -12, 0, 32)
			cueLabel.Position = UDim2.fromOffset(6, 8)
			cueLabel.TextSize = 20
			timerBg.Visible = true
			keyHint.Visible = true
		end
	end
	activeSetMobileFn = applyCueLayout

	local function fireCue()
		if not isActive or activeConcertId <= 0 or currentCueId <= 0 then
			return
		end
		local cid = activeConcertId
		local qid = currentCueId
		currentCueId = 0
		if activeTimerTween then
			activeTimerTween:Cancel()
			activeTimerTween = nil
		end
		cueContainer.Visible = false
		tapCueRemote:FireServer(cid, qid)
	end
	activeTriggerFn = fireCue
	cueBtn.Activated:Connect(fireCue)

	concertEvent.OnClientEvent:Connect(function(eventType: unknown, payload: any)
		if type(eventType) ~= "string" or type(payload) ~= "table" then
			return
		end
		local lang = getLang()

		if eventType == "Started" then
			isActive = true
			activeConcertId = payload.ConcertId or 0
			currentCueId = 0
			endsAt = payload.EndsAt or (os.time() + 30)
			AudioController.SetConcertActive(true, payload.CelebId)
			spawnLocalCrowd(getPromoLevel())
			onToast(Localization.Get(lang, "BTN_CONCERT") .. "!", Color3.fromHex("#16A34A"))
		elseif eventType == "SpawnCue" then
			if payload.ConcertId ~= activeConcertId then
				return
			end
			currentCueId = payload.CueId or 0
			local kind = payload.Kind or "LIGHTS"
			local cueText = Localization.Get(lang, "CUE_" .. kind)
			local icon = "⚡"
			local faceCol = Color3.fromHex("#F59E0B")
			local lipCol = Color3.fromHex("#B45309")
			if kind == "FIRE" then
				icon = "🔥"
				faceCol = Color3.fromHex("#FF7A1A")
				lipCol = Color3.fromHex("#C2410C")
			elseif kind == "SMOKE" then
				icon = "💨"
				faceCol = Color3.fromHex("#38BDF8")
				lipCol = Color3.fromHex("#0369A1")
			elseif kind == "ENCORE" then
				icon = "⭐"
				faceCol = Color3.fromHex("#EC4899")
				lipCol = Color3.fromHex("#9D174D")
			end
			cueLabel.Text = if mobileMode
				then (icon .. "\n" .. cueText)
				else (icon .. " " .. cueText)
			cueFace.BackgroundColor3 = faceCol
			cueBtn.BackgroundColor3 = lipCol
			ringStroke.Color = faceCol
			cueHeaderPill.Text = if lang == "RU" then "ШОУ FX • +25%" else "SHOW FX • +25%"
			keyHint.Text = if lang == "RU" then "[ПРОБЕЛ]" else "[SPACE]"

			local win = payload.WindowSec or 2.5
			if activeTimerTween then
				activeTimerTween:Cancel()
			end
			timerFill.Size = UDim2.fromScale(1, 1)
			local tw = TweenService:Create(
				timerFill,
				TweenInfo.new(win, Enum.EasingStyle.Linear),
				{ Size = UDim2.fromScale(0, 1) }
			)
			activeTimerTween = tw
			tw:Play()

			cueContainer.Visible = true
			local myCue = currentCueId
			task.delay(win, function()
				if currentCueId == myCue then
					cueContainer.Visible = false
					currentCueId = 0
				end
			end)
		elseif eventType == "CueResult" then
			if payload.Success then
				AudioController.PlaySfx("CueHit")
				onToast(
					string.format("FX %d!", payload.SuccessfulTaps or 0),
					Color3.fromHex("#F5A623")
				)
			end
		elseif eventType == "Ended" then
			isActive = false
			activeConcertId = 0
			currentCueId = 0
			endsAt = 0
			if activeTimerTween then
				activeTimerTween:Cancel()
				activeTimerTween = nil
			end
			cueContainer.Visible = false
			AudioController.SetConcertActive(false, nil)
			AudioController.PlaySfx("CrowdCheer")
			clearCrowd()
			local payout = EconomyMath.formatNumber(payload.Payout or 0)
			local xp = payload.XpGain or 0
			onToast(
				string.format(
					"+$%s  •  +%d XP (%d/%d)",
					payout,
					xp,
					payload.SuccessfulTaps or 0,
					payload.TotalCues or 0
				),
				Color3.fromHex("#16A34A")
			)
		end
	end)
end

return ConcertController
