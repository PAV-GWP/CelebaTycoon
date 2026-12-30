--!strict

-- Лёгкий контроллер SFX + делегирование музыки в AudioZoneController (строгая изоляция по AudioBounds).
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AudioZoneController = require(script.Parent.AudioZoneController)

local AudioController = {}

export type SfxName =
	"UiClick"
	| "TrashClear"
	| "CashCollect"
	| "BuyUpgrade"
	| "CueHit"
	| "LevelUp"
	| "CrowdCheer"

local SFX_LIBRARY: { [SfxName]: { Id: string, Volume: number, PitchMin: number, PitchMax: number } } =
	{
		UiClick = {
			Id = "rbxassetid://103859976078601",
			Volume = 0.14,
			PitchMin = 0.96,
			PitchMax = 1.04,
		},
		TrashClear = {
			Id = "rbxassetid://138594745493029",
			Volume = 0.18,
			PitchMin = 0.95,
			PitchMax = 1.08,
		},
		CashCollect = {
			Id = "rbxassetid://4612374393",
			Volume = 0.20,
			PitchMin = 0.96,
			PitchMax = 1.06,
		},
		BuyUpgrade = {
			Id = "rbxassetid://96659579913194",
			Volume = 0.22,
			PitchMin = 0.98,
			PitchMax = 1.02,
		},
		CueHit = {
			Id = "rbxassetid://132410977371284",
			Volume = 0.22,
			PitchMin = 0.95,
			PitchMax = 1.12,
		},
		LevelUp = {
			Id = "rbxassetid://134959003375403",
			Volume = 0.25,
			PitchMin = 1.0,
			PitchMax = 1.0,
		},
		CrowdCheer = {
			Id = "rbxassetid://9120974378",
			Volume = 0.12,
			PitchMin = 0.98,
			PitchMax = 1.02,
		},
	}

local sfxVolume = 0.8
local muted = false
local rng = Random.new()

local sfxFolder = Instance.new("Folder")
sfxFolder.Name = "CelebaSFX"
sfxFolder.Parent = SoundService

local sfxGroup = Instance.new("SoundGroup")
sfxGroup.Name = "SFXGroup"
sfxGroup.Volume = sfxVolume
sfxGroup.Parent = SoundService

local sfxInstances: { [SfxName]: Sound } = {}
for name, def in SFX_LIBRARY do
	local s = Instance.new("Sound")
	s.Name = "SFX_" .. name
	s.SoundId = def.Id
	s.Volume = def.Volume
	s.SoundGroup = sfxGroup
	s.Parent = sfxFolder
	sfxInstances[name] = s
end

local lastCheer=-math.huge
local tap=Instance.new("Sound")
tap.SoundId="rbxassetid://88442833509532"
tap.Volume=.045
tap.Name="SoftKey"
tap.SoundGroup=sfxGroup
tap.Parent=sfxFolder
task.defer(function()
 pcall(function() game:GetService("ContentProvider"):PreloadAsync({tap,sfxInstances.CrowdCheer}) end)
end)
function AudioController.PlayPianoNote(lane:number,kind:string,combo:number)
 if muted or sfxVolume<=.001 or kind=="Miss" or not tap.IsLoaded then return end
 tap.TimePosition=0
 tap:Play()
end
local function fadeTo(sound: Sound, vol: number, dur: number)
	TweenService:Create(sound, TweenInfo.new(dur), { Volume = vol }):Play()
end

function AudioController.ApplySettings(newMusicVol: number, newSfxVol: number, isMuted: boolean)
	sfxVolume = math.clamp(newSfxVol, 0, 1)
	muted = isMuted
	sfxGroup.Volume = if isMuted then 0 else sfxVolume
	AudioZoneController.ApplySettings(newMusicVol, isMuted)
end

function AudioController.GetSfxVolume(): number
	return if muted then 0 else sfxVolume
end

function AudioController.GetHudStatus(): AudioZoneController.HudAudioStatus
	return AudioZoneController.GetHudStatus()
end

function AudioController.PlaySfx(name: SfxName, combo: number?)
	if muted or sfxVolume <= 0.001 then
		return
	end
	local def = SFX_LIBRARY[name]
	local proto = sfxInstances[name]
	if not def or not proto then
		return
	end

	if name == "CrowdCheer" then
		if os.clock()-lastCheer < 2.5 or not proto.IsLoaded then return end
  lastCheer=os.clock()
  proto:Stop()
  proto.TimePosition = 0.72
		proto.PlaybackSpeed = rng:NextNumber(def.PitchMin, def.PitchMax)
		proto.Volume = 0
		proto:Play()
		fadeTo(proto, def.Volume, 0.13)
		task.delay(1.05, function()
			fadeTo(proto, 0, 0.54)
		end)
		task.delay(1.78, function()
			if proto.Volume < 0.01 then
				proto:Stop()
			end
		end)
		return
	end

	if name == "CueHit" then
		-- The project owner can enable the original cue after confirming experience access.
		if script:GetAttribute("CueHitApproved") ~= true then return end
		proto.PlaybackSpeed = 1 + .05 * math.clamp((combo or 1)-1,0,7)
	else
		proto.PlaybackSpeed = rng:NextNumber(def.PitchMin, def.PitchMax)
	end
	proto.Volume = def.Volume
	proto.TimePosition = 0
	proto:Play()
end

function AudioController.StartZoneLoop()
	AudioZoneController.Start()
end

return AudioController

