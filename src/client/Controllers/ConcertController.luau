--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Localization = require(Shared.Config.Localization)
local fmtCash = require(Shared.Math.EconomyMath).formatNumber

local Remotes = require(Shared.Net.Remotes)
local CharacterFactory = require(Shared.Systems.CharacterFactory)

local AudioController = require(script.Parent.AudioController)
local CrowdController = require(script.Parent.CrowdController)
local Minigame = require(script.Parent.ConcertMinigameController)
local StageEffects = require(script.Parent.StageEffects)
local Juice = require(script.Parent.JuiceController)

local ConcertController = {}
local CollectionService = game:GetService("CollectionService")
-- Camera objects do not replicate. Bind the existing on-stage viewport locally.
local function setPortraitCamera(v: Instance)
 if not v:IsA("ViewportFrame") or v.CurrentCamera then return end
 local camera = Instance.new("Camera")
 camera.FieldOfView = 38
 camera.CFrame = CFrame.lookAt(Vector3.new(0, .2, -(tonumber(v:GetAttribute("PortraitDepth")) or 3)),Vector3.new(0,.2,0))
 camera.Parent = v
 v.CurrentCamera = camera
end
CollectionService:GetInstanceAddedSignal("CareerPortrait"):Connect(setPortraitCamera)
for _,v in CollectionService:GetTagged("CareerPortrait") do setPortraitCamera(v) end
local lastWorkFrame = 0
RunService.Heartbeat:Connect(function()
	local now = Workspace:GetServerTimeNow()
	if now-lastWorkFrame < .2 then return end
	lastWorkFrame = now
	local camera = Workspace.CurrentCamera
	if not camera then return end
	for _,panel in CollectionService:GetTagged("CareerWorkPanel") do
		if not panel:IsA("BasePart") or not panel:IsDescendantOf(Workspace)
			or (camera.CFrame.Position-panel.Position).Magnitude > 80 then continue end
		local gui = panel:FindFirstChild("WorkSign")
		local label = gui and gui:FindFirstChild("Caption")
		if not gui or not label or not label:IsA("TextLabel") then continue end
		local kind = panel:GetAttribute("Kind")
		local finish = panel:GetAttribute("Ends")
		local first = panel:GetAttribute("Starts")
		local caption = tostring(panel:GetAttribute("Caption") or "")
		local bonus = tostring(panel:GetAttribute("Bonus") or "")
		local timer = if typeof(finish) == "number" then string.format(" · %ds",math.max(0,math.ceil(finish-now))) else ""
		if kind == "Radio" then
			local offset = math.floor(now*4)%9+1
			caption = string.sub("ON AIR   ON AIR   ON AIR   ",offset,offset+15) .. "\n" .. caption
		end
		label.Text = caption .. (if bonus ~= "" then "\n"..bonus else "") .. timer
		local bar = gui:FindFirstChild("Progress")
		if bar and bar:IsA("Frame") and typeof(first) == "number" and typeof(finish) == "number" then
			bar.Size = UDim2.fromScale(math.clamp((now-first)/math.max(1,finish-first),0,1),.1)
		end
		local group = panel.Parent
		if group and kind == "Press" and panel:GetAttribute("Lit") then
			local flash = group:FindFirstChild("Flash")
			if flash and flash:IsA("BasePart") then
				flash.Transparency = if now%2.4 < .25 then 0 else .85
			end
		elseif group and kind == "Teaser" then
			local flyer = group:FindFirstChild("Flyer")
			if flyer and flyer:IsA("BasePart") then
				local phase = now%2/2
				flyer.CFrame = panel.CFrame*CFrame.new(.35,.45+.6*math.sin(phase*math.pi),-.1-phase)
					*CFrame.Angles(0,0,.3-phase*.6)
			end
		end
	end
end)

type ArtistRig = {
	Model: Model,
	Joints: CharacterFactory.RigJoints,
	BaseCFrame: CFrame,
	Mode: string,
	Wrist: CharacterFactory.RigJoint?,
}

local artistRigs: { [string]: ArtistRig } = {}
local animConn: RBXScriptConnection? = nil
local bpm = 110
local started = 0
local style = 1
local CelebConfig = require(Shared.Config.CelebConfig)
local isActive = false
local activeConcertId = 0
local seatsText = ""
local sectionNames:{[string]:{string}}={
	Groove={"Грув","Groove"},Response={"Ответ зала","Crowd response"},
	Solo={"Соло ×1,5","Solo ×1.5"},Encore={"Финальный энкор","Final encore"},
}
local studioCue:TextLabel?=nil
local function clearStudioCue()
	local cue=studioCue
	if cue then cue:Destroy() end
	studioCue=nil
end
local function pulseStudio(parent:Instance,message:string,hold:number)
	clearStudioCue()
	local cue=Instance.new("TextLabel")
	studioCue=cue
	cue.Name="StudioPulse"
	cue.AnchorPoint=Vector2.new(.5,0)
	cue.Position=UDim2.fromScale(.5,.19)
	cue.Size=UDim2.new(.84,0,0,34)
	cue.BackgroundColor3=Color3.fromHex("142C38")
	cue.BackgroundTransparency=.12
	cue.TextColor3=Color3.fromHex("77FFCF")
	cue.Font=Enum.Font.GothamBold
	cue.TextScaled=true
	cue.Text=message
	cue.ZIndex=15
	Instance.new("UITextSizeConstraint",cue).MaxTextSize=18
	Instance.new("UICorner",cue).CornerRadius=UDim.new(0,9)
	cue.Parent=parent
	local info=TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,false,hold)
	game:GetService("TweenService"):Create(cue,info,{TextTransparency=1,BackgroundTransparency=1}):Play()
	task.delay(hold+.3,function()
		if studioCue==cue then clearStudioCue() end
	end)
end
function ConcertController.GetSeats():string
    return seatsText
end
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

local function refreshArtistRigs()
	local myPlot = findMyPlot()
	if not myPlot then
		return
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
					Wrist = m:FindFirstChild("RightWrist", true) :: CharacterFactory.RigJoint?,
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
	boost: number,
	artistId: string?
)
	local setT = CharacterFactory.SetJointTransform
	if mode == "OnStage" then
		local beat = (t - started) * bpm / 60
		local gloom = artistId == "gloom_lord"
		local chant = artistId == "bratan" and isActive
		if gloom then
			beat = if isActive then math.max(0,beat-2)*.55 else beat*.55
			phase = 0
		end
		local phrase = (math.floor(beat / 8) + style) % 3
		local angle = beat * math.pi + phase
		local sway = math.sin(angle)
		local step = math.sin(angle * 2)
		local power = if isActive then 0.75 + style * 0.065 + boost * 0.45 else 0.16
		if gloom then power *= .5 end
		-- Point to the front row, sweep the crowd, then drive the downbeat.
		local reach = if phrase == 0
			then 87 + step * 14
			elseif phrase == 1 then 136 + sway * 22
			else 48 + 38 * step
		local side = if phrase == 1 then 36 * sway else -14
		local twist = if phrase == 2 then 21 * sway else 9 * sway
		if chant then
			reach = 116 + 34*step
			side = 35*sway
		end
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
	elseif mode == "Promo" then
		local sway = math.sin(t * 1.6)
		setT(joints.Neck, CFrame.Angles(-.08,.24*sway,.06))
		setT(joints.Waist, CFrame.Angles(0,.15*sway,0))
		setT(joints.LeftShoulder, CFrame.Angles(-.4,.15,-.32))
		setT(joints.RightShoulder, CFrame.Angles(-1.1-.18*sway,0,.32))
		setT(joints.LeftElbow, CFrame.Angles(.30,0,0))
		setT(joints.RightElbow, CFrame.Angles(.66,.09,0))
		setT(joints.LeftHip,CFrame.identity)
		setT(joints.RightHip,CFrame.identity)
	end
end

local function ensureAnimLoop()
	if animConn then
		return
	end
	local lastArtistScan = 0
	local travel=0
	local lastChant = -1
	local chantConcert = 0
	local plot: Model? = nil
	animConn = RunService.Heartbeat:Connect(function(dt: number)
		local t = Workspace:GetServerTimeNow()
		if fxJumpBoost > 0 then
			fxJumpBoost = math.max(0, fxJumpBoost - dt * 2.4)
		end

		if t - lastArtistScan >= 0.6 then
			lastArtistScan = t
			plot=findMyPlot()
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
					local fever = isActive and plot~=nil and ((plot:GetAttribute("FeverUntil") :: number?) or 0)>t
					local destination=Juice.StageTravel(plot,rig.BaseCFrame,fever,t)
					local artistId = if plot then plot:GetAttribute("ActiveArtistId") :: string? else nil
					local beat = (t-started)*bpm/60
					local speed = 4
					if artistId == "gloom_lord" then
						speed = 1.6
						destination *= .55
						bob *= .35
						if isActive and beat < 2 then
							travel,destination,bob = 0,0,0
						end
					elseif artistId == "bratan" and isActive and beat >= 0 then
						if beat < 4 then bob += .6*math.sin(beat*math.pi)^2 end
						if chantConcert ~= activeConcertId then
							chantConcert,lastChant = activeConcertId,-1
						end
						local chant = math.floor(beat/4)
						if chant > lastChant then
							lastChant = chant
							CrowdController.PulseFxBurst()
						end
					end
					travel+=(destination-travel)*math.min(1,dt*speed)
					rig.Model:PivotTo(rig.BaseCFrame * CFrame.new(0, bob, -travel))
					CharacterFactory.SetJointTransform(
						rig.Wrist,
						CFrame.Angles(math.rad(-12 + 4 * fxJumpBoost), 0, 0)
					)
					animateRig(rig.Joints,t,style*.25,"OnStage",fxJumpBoost,artistId)
				elseif rig.Mode == "Studio" then
					CharacterFactory.SetJointTransform(
						rig.Wrist,
						CFrame.Angles(math.rad(8 * math.sin(4 * t)), 0, 0)
					)
					animateRig(rig.Joints, t, 0, "Studio", 0)
				elseif rig.Mode=="Promo" then
					animateRig(rig.Joints,t,0,"Promo",0)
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
	if activeTriggerFn and isActive and activeConcertId > 0 then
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
	local hit = remotesFolder:WaitForChild(Remotes.C2S.ConcertHit) :: RemoteEvent
	local claimGuest = remotesFolder:WaitForChild(Remotes.C2S.ClaimConcertGuest) :: RemoteEvent
	local minigame = Minigame.mount(screenGui, function(id: number, lane: number, note: number)
		hit:FireServer(id,lane,note)
	end, function()
		return getLang() == "RU"
	end,function(lane:number,result:string,kind:string)
		if not isActive then return end
		StageEffects.hit(findMyPlot(),result,nil,lane,kind,false)
		ConcertController.PulseCrowdFx()
	end)
	activeSetMobileFn = minigame.mobile
	local lastConcertId = 0

	task.spawn(CrowdController.Start, findMyPlot)
	task.delay(1.5, function()
		refreshArtistRigs()
		ensureAnimLoop()
	end)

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
			local concertId = payload.ConcertId
			local audioStartAt = payload.AudioStartAt
			local playAt = payload.PlayAt
			local deadline = payload.EndsAt
			if typeof(concertId) ~= "number" or concertId <= lastConcertId
				or typeof(audioStartAt) ~= "number" or typeof(playAt) ~= "number"
				or typeof(deadline) ~= "number" or playAt < audioStartAt
				or deadline <= playAt or deadline <= Workspace:GetServerTimeNow() then return end
			if isActive then CrowdController.HideMagnetGuest() end
			lastConcertId = concertId
			isActive = true
			activeConcertId = concertId
            seatsText=fmtCash(payload.Attendance,2).."/"..fmtCash(payload.Capacity,2)
			endsAt = deadline
			minigame.start(
				activeConcertId,
				playAt,
				endsAt,
				payload.Lights or 0,
				payload.Chart, payload.Lanes
			)
			local def = CelebConfig.ById[payload.CelebId]
			style = def.Tier
			bpm = math.clamp(def.BPM or (96 + style * 6), 60, 200)
			started = audioStartAt+def.BeatOffset
			CrowdController.SetTempo(started,bpm)
			clearStudioCue()
			if def.Role=="Studio" then
				local jobs=payload.StudioJobs or 0
				local message=if jobs>0 then
					string.format(if lang=="RU" then "Активных записей: %d · −3 с за Perfect" else "Active recordings: %d · −3s per Perfect",jobs)
					elseif lang=="RU" then "Запусти запись в студии, чтобы ускорить её на шоу!"
					else "Start a studio recording to speed it up during the show!"
				pulseStudio(screenGui,message,math.max(.5,playAt-Workspace:GetServerTimeNow()))
			end
			local names=sectionNames[payload.Section] or sectionNames.Groove
			refreshArtistRigs()
			ensureAnimLoop()
			onToast(
				(if lang=="RU" then "Зрители " else "Attendance ")
					.. fmtCash(payload.Attendance,2)
					.. " / "
					.. fmtCash(payload.Capacity,2)
					.. " · "..tostring(payload.Lanes)..(if lang=="RU" then " дорожки · " else " lanes · ")
					.. names[if lang=="RU" then 1 else 2],
				Color3.fromHex("#16A34A")
			)
		elseif eventType == "TimingResult" then
			if payload.ConcertId ~= activeConcertId then
				return
			end
			local predicted = minigame.feedback(payload)
			if not predicted and payload.Result ~= "Miss" then
				ConcertController.PulseCrowdFx()
			end
			if payload.Fever or (payload.Result~="Miss" and (payload.Section=="Response" or payload.Section=="Encore")) then
				fxJumpBoost=2
			end
			if payload.Result=="Perfect" and (payload.StudioJobs or 0)>0 then
				local timers:{string}={}
				for _,seconds in payload.StudioTimers do
					table.insert(timers,tostring(math.ceil(seconds))..(if lang=="RU" then " с" else "s"))
				end
				local prefix=if lang=="RU" then "Студия −3 с" else "Studio −3s"
				pulseStudio(screenGui,prefix.." ×"..tostring(payload.StudioJobs).."  ·  "..table.concat(timers," / "),.55)
			end
			StageEffects.hit(findMyPlot(), if predicted then "Confirmed" else payload.Result,
				payload.ShowHype,payload.Lane,payload.Kind,payload.Ignition)
			-- Piano feedback is local; confirmation never plays a second note.
		elseif eventType == "RareArrival" then
			if payload.ConcertId ~= activeConcertId then
				return
			end
			local id = activeConcertId
			CrowdController.ShowMagnetGuest(
				screenGui,
				if lang == "RU" then "+ РЕДКИЙ ФАНАТ! +" else "+ RARE FAN! +",
				function()
					if activeConcertId == id then
						claimGuest:FireServer(id)
					end
				end,
				id
			)
		elseif eventType == "Ended" then
			if not isActive or activeConcertId ~= payload.ConcertId then return end
			isActive = false
			activeConcertId = 0
			endsAt = 0
			minigame.stop()
			clearStudioCue()
			CrowdController.HideMagnetGuest()
			AudioController.PlaySfx("CrowdCheer")
			fxJumpBoost = 0
			minigame.summary(payload)
			if payload.Prestige then
				local reward=if lang=="RU" then "Репутация тура +1" else "Tour reputation +1"
				if payload.SpinCredit==1 then
					reward..=if lang=="RU" then " · +1 бесплатный прокрут" else " · +1 free spin"
				else
					reward..=" · "..tostring(payload.TourReputation%3).."/3"
				end
				onToast(reward,Color3.fromHex("FFCF57"))
			end
		end
	end)
end

return ConcertController


