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

local crowdParts: { { Part: Part, BaseY: number, Phase: number } } = {}
local crowdConn: RBXScriptConnection? = nil
local isActive = false
local activeConcertId = 0
local currentCueId = 0
local endsAt = 0

local function clearCrowd()
	if crowdConn then
		crowdConn:Disconnect()
		crowdConn = nil
	end
	for _, entry in crowdParts do
		entry.Part:Destroy()
	end
	table.clear(crowdParts)
end

-- Лёгкая клиентская толпа без Humanoid и pathfinding (безопасно для слабых телефонов)
local function spawnLocalCrowd(promoLevel: number)
	clearCrowd()
	local plots = Workspace:FindFirstChild("Plots")
	if not plots then
		return
	end
	local myId = Players.LocalPlayer.UserId
	local myPlot: Model? = nil
	for _, p in plots:GetChildren() do
		if p:IsA("Model") and p:GetAttribute("OwnerUserId") == myId then
			myPlot = p
			break
		end
	end
	if not myPlot or not myPlot.PrimaryPart then
		return
	end

	local count = math.clamp(4 + promoLevel * 3, 4, 18)
	local origin = myPlot.PrimaryPart.Position
	local rng = Random.new()
	for i = 1, count do
		local fan = Instance.new("Part")
		fan.Name = "LocalFan_" .. i
		fan.Size = Vector3.new(1.8, 3.6, 1.8)
		local fx = rng:NextNumber(-14, 14)
		local fz = rng:NextNumber(-6, 8)
		local baseY = origin.Y + 2.3
		fan.Position = Vector3.new(origin.X + fx, baseY, origin.Z + fz)
		fan.Anchored = true
		fan.CanCollide = false
		fan.CanQuery = false
		fan.Color = Color3.fromHSV(rng:NextNumber(), 0.72, 0.95)
		fan.Parent = Workspace.CurrentCamera
		table.insert(crowdParts, {
			Part = fan,
			BaseY = baseY,
			Phase = rng:NextNumber(0, math.pi * 2),
		})
	end

	crowdConn = RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for _, entry in crowdParts do
			local bounce = math.abs(math.sin(t * 7 + entry.Phase)) * 1.15
			local pos = entry.Part.Position
			entry.Part.Position = Vector3.new(pos.X, entry.BaseY + bounce, pos.Z)
		end
	end)
end

function ConcertController.IsActive(): boolean
	return isActive
end

function ConcertController.GetEndsAt(): number
	return endsAt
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

	-- Крупная кнопка FX-сигнала под большой палец справа/снизу
	local cueBtn = Instance.new("TextButton")
	cueBtn.Name = "ConcertCueButton"
	cueBtn.Size = UDim2.fromOffset(156, 76)
	cueBtn.AnchorPoint = Vector2.new(1, 1)
	cueBtn.Position = UDim2.new(1, -18, 1, -162)
	cueBtn.BackgroundColor3 = Color3.fromRGB(255, 168, 38)
	cueBtn.TextColor3 = Color3.fromRGB(20, 20, 28)
	cueBtn.Font = Enum.Font.GothamBlack
	cueBtn.TextSize = 20
	cueBtn.Visible = false
	cueBtn.Text = ""
	local cueCorner = Instance.new("UICorner")
	cueCorner.CornerRadius = UDim.new(0, 16)
	cueCorner.Parent = cueBtn
	local cueStroke = Instance.new("UIStroke")
	cueStroke.Thickness = 3
	cueStroke.Color = Color3.new(1, 1, 1)
	cueStroke.Parent = cueBtn
	cueBtn.Parent = screenGui

	cueBtn.Activated:Connect(function()
		if not isActive or activeConcertId <= 0 or currentCueId <= 0 then
			return
		end
		local cid = activeConcertId
		local qid = currentCueId
		currentCueId = 0
		cueBtn.Visible = false
		tapCueRemote:FireServer(cid, qid)
	end)

	concertEvent.OnClientEvent:Connect(function(eventType: unknown, payload: any)
		if type(eventType) ~= "string" or type(payload) ~= "table" then
			return
		end
		local lang = getLang()

		if eventType == "Started" then
			isActive = true
			activeConcertId = payload.ConcertId or 0
			currentCueId = 0
			endsAt = payload.EndsAt or (os.time() + 20)
			AudioController.SetConcertActive(true, payload.CelebId)
			spawnLocalCrowd(getPromoLevel())
			onToast(Localization.Get(lang, "BTN_CONCERT") .. "!", Color3.fromRGB(72, 198, 118))
		elseif eventType == "SpawnCue" then
			if payload.ConcertId ~= activeConcertId then
				return
			end
			currentCueId = payload.CueId or 0
			local kind = payload.Kind or "LIGHTS"
			local cueKey = "CUE_" .. kind
			cueBtn.Text = Localization.Get(lang, cueKey)
			if kind == "FIRE" then
				cueBtn.BackgroundColor3 = Color3.fromRGB(255, 102, 56)
			elseif kind == "SMOKE" then
				cueBtn.BackgroundColor3 = Color3.fromRGB(130, 212, 255)
			elseif kind == "ENCORE" then
				cueBtn.BackgroundColor3 = Color3.fromRGB(255, 112, 214)
			else
				cueBtn.BackgroundColor3 = Color3.fromRGB(255, 214, 64)
			end
			cueBtn.Visible = true
			local myCue = currentCueId
			task.delay(payload.WindowSec or 2.5, function()
				if currentCueId == myCue then
					cueBtn.Visible = false
					currentCueId = 0
				end
			end)
		elseif eventType == "CueResult" then
			if payload.Success then
				onToast(
					string.format("FX %d!", payload.SuccessfulTaps or 0),
					Color3.fromRGB(255, 196, 48)
				)
			end
		elseif eventType == "Ended" then
			isActive = false
			activeConcertId = 0
			currentCueId = 0
			endsAt = 0
			cueBtn.Visible = false
			AudioController.SetConcertActive(false, nil)
			clearCrowd()
			local payout = EconomyMath.formatNumber(payload.Payout or 0)
			local xp = payload.XpGain or 0
			onToast(
				string.format(
					"+$%s | +%d XP (%d/%d)",
					payout,
					xp,
					payload.SuccessfulTaps or 0,
					payload.TotalCues or 0
				),
				Color3.fromRGB(64, 204, 128)
			)
		end
	end)
end

return ConcertController
