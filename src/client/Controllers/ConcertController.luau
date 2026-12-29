--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Localization = require(Shared.Config.Localization)

local Remotes = require(Shared.Net.Remotes)
local CharacterFactory = require(Shared.Systems.CharacterFactory)

local AudioController = require(script.Parent.AudioController)
local CrowdController = require(script.Parent.CrowdController)

local ConcertController = {}

type ArtistRig = {
	Model: Model,
	Joints: CharacterFactory.RigJoints,
	BaseCFrame: CFrame,
	Mode: string,
}

local artistRigs: { [string]: ArtistRig } = {}
local animConn: RBXScriptConnection? = nil
local fill = 1
local bpm = 110
local started = 0
local style = 1
local CelebConfig = require(Shared.Config.CelebConfig)
local isActive = false
local activeConcertId = 0
local currentCueId = 0
local endsAt = 0
local fxJumpBoost = 0
local activeTriggerFn: (() -> ())? = nil
local activeSetMobileFn: ((isMobile: boolean) -> ())? = nil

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

local function layoutCrowd(concertMode: boolean)
	local myPlot = findMyPlot()
	if not myPlot then
		return
	end
	local stageLevel = (myPlot:GetAttribute("StageLevel") :: number?) or 1
	CrowdController.LayoutForPlot(myPlot, concertMode, stageLevel, fill)
end

local lastLayoutLevel: number? = nil
local function refreshArtistRigs()
	local myPlot = findMyPlot()
	if not myPlot then
		return
	end
	local levelAttr = myPlot:GetAttribute("StageLevel")
	local level: number? = if typeof(levelAttr) == "number" then levelAttr else nil
	if level ~= lastLayoutLevel then
		local changed = lastLayoutLevel ~= nil
		lastLayoutLevel = level
		if changed then
			layoutCrowd(isActive)
		end
	end
	local anchor = myPlot:FindFirstChild("ArtistAnchor")
	local stageArtists = myPlot:FindFirstChild("StageArtists")
	if not stageArtists then
		return
	end
	for _, m in stageArtists:GetChildren() do
		if m:IsA("Model") then
			local mode = (m:GetAttribute("ArtistMode") :: string?) or "Hidden"
			local rig = artistRigs[m.Name]
			if not rig or rig.Model ~= m then
				rig = {
					Model = m,
					Joints = CharacterFactory.GetRigJoints(m),
					BaseCFrame = m:GetPivot(),
					Mode = mode,
				}
				artistRigs[m.Name] = rig
			else
				if mode == "OnStage" and anchor and anchor:IsA("BasePart") then
					rig.Mode = mode
					rig.BaseCFrame = anchor.CFrame
						* CFrame.new(0, (m:GetAttribute("FootOffset") :: number?) or 3, 0)
				elseif rig.Mode ~= mode then
					rig.Mode = mode
					rig.BaseCFrame = m:GetPivot()
				end
			end
		end
	end
end

local function animateRig(
	joints: CharacterFactory.RigJoints,
	t: number,
	phase: number,
	mode: string,
	boost: number
)
	local setT = CharacterFactory.SetJointTransform
	if mode == "OnStage" then
		local beat = (t - started) * bpm / 60
		local phrase = (math.floor(beat / 8) + style) % 3
		local angle = beat * math.pi + phase
		local sway = math.sin(angle)
		local step = math.sin(angle * 2)
		local power = if isActive then 0.75 + style * 0.065 + boost * 0.45 else 0.16
		-- Point to the front row, sweep the crowd, then drive the downbeat.
		local reach = if phrase == 0
			then 87 + step * 14
			elseif phrase == 1 then 136 + sway * 22
			else 48 + 38 * step
		local side = if phrase == 1 then 36 * sway else -14
		local twist = if phrase == 2 then 21 * sway else 9 * sway
		local rad = math.rad
		setT(
			joints.Waist,
			CFrame.Angles(
				rad((5 + step * 6) * power),
				rad(twist * power),
				rad(-side * 0.28 * power)
			)
		)
		setT(joints.Neck, CFrame.Angles(rad(8 * step * power), rad(-twist * 0.6 * power), 0))
		setT(joints.RightShoulder, CFrame.Angles(rad(-79 + 6 * step * power), rad(-15), rad(9)))
		setT(joints.RightElbow, CFrame.Angles(rad(65 + 4 * sway), 0, 0))
		setT(joints.LeftShoulder, CFrame.Angles(rad(-12 - reach * power), 0, rad(side * power)))
		setT(
			joints.LeftElbow,
			CFrame.Angles(rad(22 + power * (if phrase == 2 then 36 else 12) * math.abs(step)), 0, 0)
		)
		setT(joints.LeftHip, CFrame.Angles(rad(12 * sway * power), 0, 0))
		setT(joints.RightHip, CFrame.Angles(rad(-12 * sway * power), 0, 0))
	elseif mode == "Studio" then
		setT(joints.LeftHip, CFrame.identity)
		setT(joints.RightHip, CFrame.identity)
		local nod = math.sin(t * 4.2)
		local slide = math.sin(t * 2.3)
		setT(joints.Neck, CFrame.Angles(math.rad(12 * nod), 0, 0))
		setT(joints.Waist, CFrame.Angles(math.rad(8), math.rad(5 * slide), 0))
		setT(joints.LeftShoulder, CFrame.Angles(math.rad(-68), math.rad(12 * slide), 0))
		setT(joints.RightShoulder, CFrame.Angles(math.rad(-68), math.rad(-12 * slide), 0))
		setT(joints.LeftElbow, CFrame.Angles(math.rad(48), 0, 0))
		setT(joints.RightElbow, CFrame.Angles(math.rad(48), 0, 0))
	end
end

local function ensureAnimLoop()
	if animConn then
		return
	end
	local lastArtistScan = 0
	animConn = RunService.Heartbeat:Connect(function(dt: number)
		local t = os.clock()
		if fxJumpBoost > 0 then
			fxJumpBoost = math.max(0, fxJumpBoost - dt * 2.4)
		end

		if t - lastArtistScan >= 0.6 then
			lastArtistScan = t
			refreshArtistRigs()
		end

		-- Анимируем R15 артистов (на сцене и внутри студии!)
		for _, rig in artistRigs do
			if
				rig.Model.Parent
				and rig.Mode == rig.Model:GetAttribute("ArtistMode")
				and rig.Model:GetAttribute("VisibleOnStage") == true
			then
				if rig.Mode == "OnStage" then
					local amp = if isActive then 0.36 + fxJumpBoost * 0.35 else 0.08
					local bob = math.sin((t - started) * math.pi * bpm / 60) ^ 2 * amp
					rig.Model:PivotTo(rig.BaseCFrame * CFrame.new(0, bob, 0))
					animateRig(rig.Joints, t, style * 0.25, "OnStage", fxJumpBoost)
				elseif rig.Mode == "Studio" then
					animateRig(rig.Joints, t, 0, "Studio", 0)
				end
			end
		end
	end)
end

function ConcertController.PulseCrowdFx()
	fxJumpBoost = 1.0
	CrowdController.PulseFxBurst()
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
	_getPromoLevel: () -> number,
	onToast: (text: string, color: Color3) -> ()
)
	local concertEvent = remotesFolder:WaitForChild(Remotes.S2C.ConcertEvent) :: RemoteEvent
	local tapCueRemote = remotesFolder:WaitForChild(Remotes.C2S.TapConcertCue) :: RemoteEvent
	local TweenService = game:GetService("TweenService")

	task.delay(1.5, function()
		CrowdController.Start(findMyPlot)
		layoutCrowd(false)
		refreshArtistRigs()
		ensureAnimLoop()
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
			timerBg.Visible = true
			timerBg.Position = UDim2.new(0.5, 0, 1, -11)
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
			timerBg.Position = UDim2.new(0.5, 0, 1, -18)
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

		if eventType == "Cooldown" then
			onToast(
				string.format(
					if lang == "RU"
						then "До следующего шоу %d с"
						else "Next show in %ds",
					payload.Remaining
				),
				Color3.fromHex("F5B974")
			)
		elseif eventType == "NeedArtist" then
			onToast(
				if lang == "RU"
					then "Артисты → назначь на сцену"
					else "Artists → assign to stage",
				Color3.fromHex("F5B974")
			)
		elseif eventType == "Started" then
			isActive = true
			activeConcertId = payload.ConcertId or 0
			currentCueId = 0
			endsAt = payload.EndsAt or (os.time() + 25)
			AudioController.SetConcertActive(true, payload.CelebId)
			local def = CelebConfig.ById[payload.CelebId]
			style = def.Tier
			bpm = math.clamp(def.BPM or (96 + style * 6), 60, 200)
			started = os.clock()
			CrowdController.SetTempo(started, bpm)
			fill = payload.Attendance / payload.Capacity
			layoutCrowd(true)
			refreshArtistRigs()
			ensureAnimLoop()
			onToast(
				Localization.Get(lang, "BTN_CONCERT")
					.. "  •  "
					.. payload.Attendance
					.. " / "
					.. payload.Capacity,
				Color3.fromHex("#16A34A")
			)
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
			local show = activeConcertId
			task.delay(win, function()
				if currentCueId == myCue and activeConcertId == show then
					if myCue == 1 then
						onToast(
							if lang == "RU"
								then "Мимо · шоу продолжается"
								else "Miss · the show goes on",
							Color3.fromHex("DCC3A7")
						)
					end
					cueContainer.Visible = false
					currentCueId = 0
				end
			end)
		elseif eventType == "CueResult" then
			if payload.ConcertId ~= activeConcertId then
				return
			end
			if not payload.Success then
				onToast(
					if lang == "RU"
						then "Мимо · шоу продолжается"
						else "Miss · the show goes on",
					Color3.fromHex("DCC3A7")
				)
			else
				AudioController.PlaySfx("CueHit")
				ConcertController.PulseCrowdFx()
				local hype = payload.ShowHype or (1 + (payload.SuccessfulTaps or 0) * 0.25)
				if payload.SuccessfulTaps == 1 then
					local plot = findMyPlot()
					local anchor = plot and plot:FindFirstChild("ArtistAnchor")
					if anchor and anchor:IsA("BasePart") then
						local glow = Instance.new("PointLight")
						glow.Color = Color3.fromHex("FFBC6D")
						glow.Range = 14
						glow.Brightness = if game:GetService("GuiService").ReducedMotionEnabled
							then 1.4
							else 3.8
						glow.Parent = anchor
						TweenService:Create(
							glow,
							TweenInfo.new(0.85, Enum.EasingStyle.Quad),
							{ Brightness = 0 }
						):Play()
						game:GetService("Debris"):AddItem(glow, 1)
					end
				end
				onToast(
					string.format(
						if lang == "RU"
							then "В точку! Хайп ×%.2f"
							else "On beat! Hype ×%.2f",
						hype
					),
					Color3.fromHex("FFBC6D")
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
			fxJumpBoost = 0
			layoutCrowd(false)
			local payout = tostring(payload.Payout or 0)
				.. "  •  "
				.. payload.Attendance
				.. "/"
				.. payload.Capacity
			local xp = payload.XpGain or 0
			local hype = payload.ShowHype or 1
			onToast(
				string.format(
					if lang == "RU"
						then "В кассу +$%s · ×%.2f · +%d XP · FX %d/%d"
						else "Till +$%s · ×%.2f · +%d XP · FX %d/%d",
					payout,
					hype,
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
