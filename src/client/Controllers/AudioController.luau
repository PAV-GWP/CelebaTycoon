--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)

local AudioController = {}

local musicVolume = 0.7
local sfxVolume = 0.8
local muted = false
local inConcert = false
local activeAssetId = ""

local musicSound = Instance.new("Sound")
musicSound.Name = "CelebaMusic"
musicSound.Looped = true
musicSound.Volume = 0
musicSound.Parent = SoundService

local function targetMusicVolume(): number
	if muted or activeAssetId == "" then
		return 0
	end
	local factor = if inConcert then 1.0 else 0.35
	return musicVolume * factor
end

local function fadeMusicTo(vol: number)
	TweenService:Create(musicSound, TweenInfo.new(0.45), { Volume = vol }):Play()
end

function AudioController.ApplySettings(newMusicVol: number, newSfxVol: number, isMuted: boolean)
	musicVolume = math.clamp(newMusicVol, 0, 1)
	sfxVolume = math.clamp(newSfxVol, 0, 1)
	muted = isMuted
	fadeMusicTo(targetMusicVolume())
end

function AudioController.SetConcertActive(active: boolean, celebId: string?)
	inConcert = active
	if celebId then
		local def = CelebConfig.ById[celebId]
		if def and def.AudioAssetId ~= "" and def.AudioAssetId ~= activeAssetId then
			activeAssetId = def.AudioAssetId
			musicSound.SoundId = activeAssetId
			musicSound:Play()
		end
	end
	fadeMusicTo(targetMusicVolume())
end

function AudioController.GetSfxVolume(): number
	return if muted then 0 else sfxVolume
end

function AudioController.StartZoneLoop()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local player = Players.LocalPlayer
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local plotsFolder = Workspace:FindFirstChild("Plots")
			local insideOwnZone = false
			if root and root:IsA("BasePart") and plotsFolder then
				for _, plot in plotsFolder:GetChildren() do
					if plot:IsA("Model") and plot:GetAttribute("OwnerUserId") == player.UserId then
						local zone = plot:FindFirstChild("AudioZone")
						if zone and zone:IsA("BasePart") then
							local localPos = zone.CFrame:PointToObjectSpace(root.Position)
							local half = zone.Size * 0.5
							if
								math.abs(localPos.X) <= half.X
								and math.abs(localPos.Y) <= half.Y
								and math.abs(localPos.Z) <= half.Z
							then
								insideOwnZone = true
							end
						end
					end
				end
			end
			if activeAssetId ~= "" then
				local baseVol = if insideOwnZone then targetMusicVolume() else musicVolume * 0.15
				if muted then
					baseVol = 0
				end
				fadeMusicTo(baseVol)
			end
		end
	end)
end

return AudioController
