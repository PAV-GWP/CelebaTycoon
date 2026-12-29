--!strict

-- Plot attributes are the only source of truth for concert playback.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)

export type HudAudioStatus = {
	IsLive: boolean,
	ArtistId: string,
	EndTime: number,
	InsideAnyPlot: boolean,
	InsideOwnPlot: boolean,
	PlotHasArtist: boolean,
}

local AMBIENT_CITY_ID = "rbxassetid://9112759541" -- City Night Ambience 1 (ProSoundEffects)
local CHECK_INTERVAL = 0.15
local AABB_MARGIN = 2.0
local FADE_OUT = 0.45

local AudioZoneController = {}

local musicVolume = 0.7
local started = false
local activePlot: Model? = nil
local activeTrackId = ""
local activeEndTime = 0
local watchedPlot: Model? = nil
local plotConnections: { RBXScriptConnection } = {}
local trackSounds: { [string]: Sound } = {}
local trackTweens: { [string]: Tween } = {}
local ambientTween: Tween? = nil
local ambientTarget = -1

local hudStatus: HudAudioStatus = {
	IsLive = false,
	ArtistId = "",
	EndTime = 0,
	InsideAnyPlot = false,
	InsideOwnPlot = false,
	PlotHasArtist = false,
}

local musicGroup = SoundService:FindFirstChild("MusicGroup") :: SoundGroup?
if not musicGroup then
	local g = Instance.new("SoundGroup")
	g.Name = "MusicGroup"
	g.Volume = 1
	g.Parent = SoundService
	musicGroup = g
end

local ambientSound = Instance.new("Sound")
ambientSound.Name = "Ambient_City"
ambientSound.SoundId = AMBIENT_CITY_ID
ambientSound.Looped = true
ambientSound.Volume = 0
ambientSound.SoundGroup = musicGroup
ambientSound.Parent = musicGroup

for _, def in CelebConfig.List do
	if def.AudioAssetId ~= "" then
		local s = Instance.new("Sound")
		s.Name = "Track_" .. def.Id
		s.SoundId = def.AudioAssetId
		-- Строго Looped = false: никакого бесконечного повтора после окончания концерта!
		s.Looped = false
		s.Volume = 0
		s.SoundGroup = musicGroup
		s.Parent = musicGroup
		trackSounds[def.Id] = s
	end
end

local function setTrackVolume(
	artistId: string,
	sound: Sound,
	target: number,
	duration: number,
	stop: boolean
)
	local previous = trackTweens[artistId]
	trackTweens[artistId] = nil
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(sound, TweenInfo.new(duration), { Volume = target })
	trackTweens[artistId] = tween
	tween.Completed:Once(function(state)
		if trackTweens[artistId] ~= tween then
			return
		end
		trackTweens[artistId] = nil
		if stop and state == Enum.PlaybackState.Completed then
			sound:Stop()
			sound.TimePosition = 0
		end
	end)
	tween:Play()
end

local function fadeAmbient(target: number)
	if ambientTarget == target then
		return
	end
	ambientTarget = target
	if ambientTween then
		ambientTween:Cancel()
	end
	if target > 0 and AMBIENT_CITY_ID ~= "" and not ambientSound.IsPlaying then
		ambientSound:Play()
	end
	local tween = TweenService:Create(ambientSound, TweenInfo.new(FADE_OUT), { Volume = target })
	ambientTween = tween
	tween.Completed:Once(function(state)
		if ambientTween == tween and state == Enum.PlaybackState.Completed then
			ambientTween = nil
			if target == 0 then
				ambientSound:Stop()
			end
		end
	end)
	tween:Play()
end

local function setConcert(plot: Model?, artistId: string, endTime: number)
	if activePlot ~= plot or activeTrackId ~= artistId or activeEndTime ~= endTime then
		local priorId = activeTrackId
		local prior = trackSounds[priorId]
		if prior then
			setTrackVolume(priorId, prior, 0, FADE_OUT, true)
		end
		activePlot, activeTrackId, activeEndTime = plot, artistId, endTime
		local current = trackSounds[artistId]
		if current then
			current:Stop()
			current.TimePosition = 0
			current.Volume = 0
			setTrackVolume(artistId, current, musicVolume, 0.35, false)
			current:Play()
		end
	end
	fadeAmbient(if plot then 0 else musicVolume * 0.35)
end

local function isPointInsidePlotBounds(plot: Model, worldPos: Vector3): boolean
	local bounds = plot:FindFirstChild("AudioBounds")
	if not bounds or not bounds:IsA("BasePart") then
		return false
	end
	local localPos = bounds.CFrame:PointToObjectSpace(worldPos)
	local half = bounds.Size * 0.5 + Vector3.new(AABB_MARGIN, AABB_MARGIN, AABB_MARGIN)
	return math.abs(localPos.X) <= half.X
		and math.abs(localPos.Y) <= half.Y
		and math.abs(localPos.Z) <= half.Z
end

local function tickZone()
	local player = Players.LocalPlayer
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local plotsFolder = Workspace:FindFirstChild("Plots")

	local matchedPlot: Model? = nil
	if root and root:IsA("BasePart") and plotsFolder then
		for _, ch in plotsFolder:GetChildren() do
			if ch:IsA("Model") and isPointInsidePlotBounds(ch, root.Position) then
				matchedPlot = ch
				break
			end
		end
	end

	if watchedPlot ~= matchedPlot then
		for _, connection in plotConnections do
			connection:Disconnect()
		end
		table.clear(plotConnections)
		watchedPlot = matchedPlot
		if matchedPlot then
			for _, name in { "IsConcertActive", "ActiveArtistId", "ConcertEndTime", "OwnerUserId" } do
				table.insert(
					plotConnections,
					matchedPlot:GetAttributeChangedSignal(name):Connect(function()
						task.defer(tickZone)
					end)
				)
			end
		end
	end

	local artistId = if matchedPlot then matchedPlot:GetAttribute("ActiveArtistId") else nil
	local endTime = if matchedPlot then matchedPlot:GetAttribute("ConcertEndTime") else nil
	local id = if typeof(artistId) == "string" then artistId else ""
	local deadline = if typeof(endTime) == "number" then endTime else 0
	local live = matchedPlot ~= nil
		and matchedPlot:GetAttribute("IsConcertActive") == true
		and id ~= ""
		and deadline > Workspace:GetServerTimeNow()
	hudStatus = {
		IsLive = live,
		ArtistId = id,
		EndTime = if live then deadline else 0,
		InsideAnyPlot = matchedPlot ~= nil,
		InsideOwnPlot = matchedPlot ~= nil
			and matchedPlot:GetAttribute("OwnerUserId") == player.UserId,
		PlotHasArtist = id ~= "",
	}
	setConcert(
		if live then matchedPlot else nil,
		if live then id else "",
		if live then deadline else 0
	)
end

function AudioZoneController.ApplySettings(newMusicVol: number, isMuted: boolean)
	local nextVolume = math.clamp(newMusicVol, 0, 1)
	local changed = musicVolume ~= nextVolume
	musicVolume = nextVolume
	if musicGroup then
		musicGroup.Volume = if isMuted then 0 else 1
	end
	if not changed then
		return
	end
	local current = trackSounds[activeTrackId]
	if current then
		setTrackVolume(activeTrackId, current, musicVolume, 0.25, false)
	elseif not activePlot then
		fadeAmbient(musicVolume * 0.35)
	end
end

function AudioZoneController.GetHudStatus(): HudAudioStatus
	return hudStatus
end

function AudioZoneController.Start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			tickZone()
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return AudioZoneController
