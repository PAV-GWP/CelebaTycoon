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
	local plot: Model? = nil
	animConn = RunService.Heartbeat:Connect(function(dt: number)
		local t = os.clock()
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
					local fever = isActive and plot~=nil and ((plot:GetAttribute("FeverUntil") :: number?) or 0)>Workspace:GetServerTimeNow()
					local destination=Juice.StageTravel(plot,rig.BaseCFrame,fever,t)
					travel+=(destination-travel)*math.min(1,dt*4)
					rig.Model:PivotTo(rig.BaseCFrame * CFrame.new(0, bob, -travel))
					CharacterFactory.SetJointTransform(
						rig.Wrist,
						CFrame.Angles(math.rad(-12 + 4 * fxJumpBoost), 0, 0)
					)
					animateRig(rig.Joints, t, style * 0.25, "OnStage", fxJumpBoost)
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
			isActive = true
			activeConcertId = payload.ConcertId or 0
            seatsText=fmtCash(payload.Attendance,2).."/"..fmtCash(payload.Capacity,2)
			endsAt = payload.EndsAt or (Workspace:GetServerTimeNow() + 25)
			minigame.start(
				activeConcertId,
				payload.StartsAt or endsAt - 25,
				endsAt,
				payload.Lights or 0,
				payload.Chart, payload.Lanes
			)
			local def = CelebConfig.ById[payload.CelebId]
			style = def.Tier
			bpm = math.clamp(def.BPM or (96 + style * 6), 60, 200)
			started = os.clock()
			CrowdController.SetTempo(payload.StartsAt, bpm)
			refreshArtistRigs()
			ensureAnimLoop()
			onToast(
				(if lang=="RU" then "Зрители " else "Attendance ")
					.. fmtCash(payload.Attendance,2)
					.. " / "
					.. fmtCash(payload.Capacity,2),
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
			if payload.Fever then fxJumpBoost = 2 end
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
			if activeConcertId ~= payload.ConcertId then return end
			isActive = false
			activeConcertId = 0
			endsAt = 0
			minigame.stop()
			CrowdController.HideMagnetGuest()
			AudioController.PlaySfx("CrowdCheer")
			fxJumpBoost = 0
			local payout = fmtCash(payload.Payout or 0,2)
				.. "  •  "
				.. fmtCash(payload.Attendance,2)
				.. "/"
				.. fmtCash(payload.Capacity,2)
			local xp = payload.XpGain or 0
			local gained = payload.ListenersGain or 0
			onToast(
				string.format(
					if lang == "RU"
						then "В кассу +$%s · +%d XP · +%d слуш. · FX %d/%d"
						else "Till +$%s · +%d XP · +%d listeners · FX %d/%d",
					payout,
					xp,
                    gained,
					payload.SuccessfulTaps or 0,
					payload.TotalCues or 0
				),
				Color3.fromHex("#16A34A")
			)
		end
	end)
end

return ConcertController


