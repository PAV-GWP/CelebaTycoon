--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)

local AudioController = {}

export type SfxName =
	"UiClick"
	| "TrashClear"
	| "CashCollect"
	| "BuyUpgrade"
	| "CueHit"
	| "LevelUp"
	| "CrowdCheer"

-- Проверенные бесплатные ассеты Roblox Creator Store (спокойная, нерезкая громкость)
local SFX_LIBRARY: { [SfxName]: { Id: string, Volume: number, PitchMin: number, PitchMax: number } } =
	{
		UiClick = {
			Id = "rbxassetid://103859976078601", -- Release (SFX), hhypeblox
			Volume = 0.14,
			PitchMin = 0.96,
			PitchMax = 1.04,
		},
		TrashClear = {
			Id = "rbxassetid://138594745493029", -- closing_2, mino_lebg
			Volume = 0.18,
			PitchMin = 0.95,
			PitchMax = 1.08,
		},
		CashCollect = {
			Id = "rbxassetid://4612374393", -- bling_diamond_pickup_2, thienbao2109
			Volume = 0.20,
			PitchMin = 0.96,
			PitchMax = 1.06,
		},
		BuyUpgrade = {
			Id = "rbxassetid://96659579913194", -- PathComplete, Agrur1i
			Volume = 0.22,
			PitchMin = 0.98,
			PitchMax = 1.02,
		},
		CueHit = {
			Id = "rbxassetid://132410977371284", -- UI Button Hover (Sparkle), sandy111111111116
			Volume = 0.22,
			PitchMin = 0.95,
			PitchMax = 1.12,
		},
		LevelUp = {
			Id = "rbxassetid://134959003375403", -- Tutorial Bell - Tutorial Done, wxrldev
			Volume = 0.25,
			PitchMin = 1.0,
			PitchMax = 1.0,
		},
		CrowdCheer = {
			Id = "rbxassetid://9112766176", -- Crowd Cheer And Applause 1 (ProSoundEffects)
			Volume = 0.15,
			PitchMin = 0.98,
			PitchMax = 1.02,
		},
	}

local AMBIENT_CITY_ID = "rbxassetid://9112759541" -- City Night Ambience 1 (ProSoundEffects)

local musicVolume = 0.7
local sfxVolume = 0.8
local muted = false
local inConcert = false
local activeAssetId = ""
local rng = Random.new()

local musicSound = Instance.new("Sound")
musicSound.Name = "CelebaMusic"
musicSound.Looped = true
musicSound.Volume = 0
musicSound.Parent = SoundService

local ambientSound = Instance.new("Sound")
ambientSound.Name = "CelebaCityAmbient"
ambientSound.SoundId = AMBIENT_CITY_ID
ambientSound.Looped = true
ambientSound.Volume = 0
ambientSound.Parent = SoundService

local sfxFolder = Instance.new("Folder")
sfxFolder.Name = "CelebaSFX"
sfxFolder.Parent = SoundService

local sfxInstances: { [SfxName]: Sound } = {}
for name, def in SFX_LIBRARY do
	local s = Instance.new("Sound")
	s.Name = "SFX_" .. name
	s.SoundId = def.Id
	s.Volume = def.Volume
	s.Parent = sfxFolder
	sfxInstances[name] = s
end

local function targetMusicVolume(): number
	if muted or activeAssetId == "" then
		return 0
	end
	local factor = if inConcert then 1.0 else 0.35
	return musicVolume * factor
end

local function targetAmbientVolume(): number
	if muted then
		return 0
	end
	-- Спокойный фон города: тише во время концерта
	return musicVolume * (if inConcert then 0.03 else 0.09)
end

local function fadeTo(sound: Sound, vol: number, dur: number?)
	TweenService:Create(sound, TweenInfo.new(dur or 0.45), { Volume = vol }):Play()
end

function AudioController.ApplySettings(newMusicVol: number, newSfxVol: number, isMuted: boolean)
	musicVolume = math.clamp(newMusicVol, 0, 1)
	sfxVolume = math.clamp(newSfxVol, 0, 1)
	muted = isMuted
	fadeTo(musicSound, targetMusicVolume(), 0.35)
	fadeTo(ambientSound, targetAmbientVolume(), 0.35)
end

function AudioController.SetConcertActive(active: boolean, celebId: string?)
	inConcert = active
	if active and celebId then
		local def = CelebConfig.ById[celebId]
		if def and def.AudioAssetId ~= "" then
			if def.AudioAssetId ~= activeAssetId then
				activeAssetId = def.AudioAssetId
				musicSound.SoundId = activeAssetId
			end
			-- Каждый 30-секундный концерт стартуем ровно с 0:00
			musicSound.TimePosition = 0
			musicSound:Play()
		end
	end
	fadeTo(musicSound, targetMusicVolume(), 0.45)
	fadeTo(ambientSound, targetAmbientVolume(), 0.45)
end

function AudioController.GetSfxVolume(): number
	return if muted then 0 else sfxVolume
end

function AudioController.PlaySfx(name: SfxName)
	if muted or sfxVolume <= 0.001 then
		return
	end
	local def = SFX_LIBRARY[name]
	local proto = sfxInstances[name]
	if not def or not proto then
		return
	end

	-- Длинную толпу плавно запускаем и затухаем через 2.6с
	if name == "CrowdCheer" then
		proto:Stop()
		proto.TimePosition = 1.5
		proto.PlaybackSpeed = rng:NextNumber(def.PitchMin, def.PitchMax)
		proto.Volume = 0
		proto:Play()
		fadeTo(proto, def.Volume * sfxVolume, 0.25)
		task.delay(2.0, function()
			fadeTo(proto, 0, 0.9)
		end)
		task.delay(3.0, function()
			if proto.Volume < 0.01 then
				proto:Stop()
			end
		end)
		return
	end

	proto.PlaybackSpeed = rng:NextNumber(def.PitchMin, def.PitchMax)
	proto.Volume = def.Volume * sfxVolume
	proto.TimePosition = 0
	proto:Play()
end

function AudioController.StartZoneLoop()
	if not ambientSound.IsPlaying then
		ambientSound:Play()
		fadeTo(ambientSound, targetAmbientVolume(), 1.2)
	end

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
				fadeTo(musicSound, baseVol, 0.45)
			end
		end
	end)
end

return AudioController
