--!strict

-- Plot attributes are the only source of truth for concert playback.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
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
local FADE_OUT = 0.45
local FADE_IN = 0.75

local AudioZoneController = {}

local musicVolume = 0.45
local started = false
local activePlot: Model? = nil
local activeArtistId = ""
local activeEndTime = 0
local activeAudioStartAt = 0
local watchedPlots: { [Model]: { RBXScriptConnection } } = {}
local trackTween: Tween? = nil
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
	g.Volume = musicVolume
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

local function cancelTrackTween()
	if trackTween then
		trackTween:Cancel()
		trackTween = nil
	end
end

local function fadeAmbient(target: number)
	if ambientTarget == target then
		return
	end
	ambientTarget = target
	if ambientTween then
		ambientTween:Cancel()
	end
	if target == 0 then
		ambientTween = nil
		ambientSound:Stop()
		ambientSound.Volume = 0
		return
	end
	if AMBIENT_CITY_ID ~= "" and not ambientSound.IsPlaying then
		ambientSound:Play()
	end
	local tween = TweenService:Create(ambientSound, TweenInfo.new(FADE_OUT), { Volume = target })
	ambientTween = tween
	tween.Completed:Once(function(state)
		if ambientTween == tween and state == Enum.PlaybackState.Completed then
			ambientTween = nil
		end
	end)
	tween:Play()
end

local SHOW_VOLUME = 0.42
local sessionId = 0
local activeSound: Sound? = nil
local ducked = false
local fadingSound: Sound? = nil
local fadeOutTween: Tween? = nil

local function releaseTrack(immediate: boolean)
    if immediate then
        local fading = fadingSound
        fadingSound = nil
        if fadeOutTween then
            fadeOutTween:Cancel()
            fadeOutTween = nil
        end
        if fading then
            fading:Stop()
            fading:Destroy()
        end
    end
    local sound = activeSound
    if not sound then return end
    activeSound = nil
    cancelTrackTween()
    if immediate or not sound.IsPlaying then
        sound:Stop()
        sound:Destroy()
        return
    end
    fadingSound = sound
    local fade = TweenService:Create(sound, TweenInfo.new(FADE_OUT), { Volume = 0 })
    fadeOutTween = fade
    fade.Completed:Once(function()
        if fadingSound ~= sound then return end
        fadingSound = nil
        fadeOutTween = nil
        sound:Stop()
        sound:Destroy()
    end)
    fade:Play()
end

local function setConcert(plot: Model?, artistId: string, endTime: number, audioStartAt: number)
    local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local intro = gui ~= nil and gui:GetAttribute("CityIntro") == true
    if activePlot == plot and activeArtistId == artistId and activeEndTime == endTime
        and activeAudioStartAt == audioStartAt then
        fadeAmbient(if plot then 0 elseif intro then 0.035 else 0.35)
        local current = activeSound
        if ducked ~= intro then
            ducked = intro
            if current and current.IsPlaying then
                cancelTrackTween()
                local tween = TweenService:Create(current, TweenInfo.new(0.28), {
                    Volume = if intro then 0.04 else SHOW_VOLUME,
                })
                trackTween = tween
                tween:Play()
            end
        end
        return
    end
    sessionId += 1
    local expected = sessionId
    releaseTrack(plot ~= nil)
    activePlot, activeArtistId, activeEndTime = plot, artistId, endTime
    activeAudioStartAt = audioStartAt
    fadeAmbient(if plot then 0 elseif intro then 0.035 else 0.35)
    ducked = intro
    if not plot then return end
    local def = CelebConfig.ById[artistId]
    if not def or not def.AudioAssetId:match("^rbxassetid://%d+$") then return end
    local sound = Instance.new("Sound")
    sound.Name = "Artist_" .. artistId
    sound.Looped = false
    sound.SoundGroup = musicGroup
    sound.Volume = 0
    sound.SoundId = def.AudioAssetId
    activeSound = sound
    local played = false
    local function start()
        if sessionId ~= expected or activeSound ~= sound or played then return end
        local now = Workspace:GetServerTimeNow()
        local elapsed = math.max(0, now - audioStartAt)
        if now >= endTime or sound.TimeLength <= 0 then return end
        if RunService:IsStudio() and sound.TimeLength < endTime - audioStartAt then
            warn(string.format(
                "[Concert] Studio duration check: %s has %.2fs of audio for %.2fs of show. Playback will not loop.",
                artistId, sound.TimeLength, endTime - audioStartAt
            ))
        end
        if elapsed >= sound.TimeLength then return end
        played = true
        sound.Volume = 0
        sound.TimePosition = elapsed
        sound:Play()
        local fade = TweenService:Create(sound, TweenInfo.new(FADE_IN), {
            Volume = if ducked then 0.04 else SHOW_VOLUME,
        })
        trackTween = fade
        fade:Play()
        task.delay(math.max(0, endTime - now - FADE_OUT), function()
            if sessionId == expected and activeSound == sound then
                releaseTrack(false)
            end
        end)
    end
    sound.Loaded:Once(start)
    sound.Parent = musicGroup
    if sound.IsLoaded then start() end
end

local function isPointInsidePlotBounds(plot: Model, worldPos: Vector3): boolean
	local bounds = plot:FindFirstChild("AudioBounds")
	if not bounds or not bounds:IsA("BasePart") then
		return false
	end
	local localPos = bounds.CFrame:PointToObjectSpace(worldPos)
	local half = bounds.Size * 0.5
	return math.abs(localPos.X) <= half.X
		and math.abs(localPos.Y) <= half.Y
		and math.abs(localPos.Z) <= half.Z
end

local function isLivePlot(plot: Model, now: number): boolean
	if plot:GetAttribute("IsConcertActive") ~= true then return false end
	local artistId = plot:GetAttribute("ActiveArtistId")
	local deadline = plot:GetAttribute("ConcertEndTime")
	local audioStartAt = plot:GetAttribute("AudioStartAt")
	local playAt = plot:GetAttribute("PlayAt")
	return typeof(artistId) == "string" and artistId ~= ""
		and typeof(deadline) == "number" and deadline > now
		and typeof(audioStartAt) == "number" and audioStartAt <= now
		and typeof(playAt) == "number" and playAt > audioStartAt and playAt < deadline
end

local refreshPending = false
local function tickZone(): ()
	local player = Players.LocalPlayer
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local plotsFolder = Workspace:FindFirstChild("Plots")

	local now = Workspace:GetServerTimeNow()
	local position = if root and root:IsA("BasePart") then root.Position else nil
	local insidePlot: Model? = nil
	local insideOwn = false
	local ownLive: Model? = nil
	local foreignLive: Model? = nil
	local nearestDistance = math.huge

	for model, connections in watchedPlots do
		if not plotsFolder or model.Parent ~= plotsFolder then
			for _, connection in connections do
				connection:Disconnect()
			end
			watchedPlots[model] = nil
		end
	end

	if plotsFolder then
		for _, ch in plotsFolder:GetChildren() do
			if not ch:IsA("Model") then continue end
			if not watchedPlots[ch] then
				local connections: { RBXScriptConnection } = {}
				watchedPlots[ch] = connections
				for _, name in {
					"IsConcertActive", "ActiveArtistId", "ConcertEndTime",
					"OwnerUserId", "ShowId", "AudioStartAt", "PlayAt",
				} do
					table.insert(connections, ch:GetAttributeChangedSignal(name):Connect(function()
						if refreshPending then return end
						refreshPending = true
						task.defer(function()
							refreshPending = false
							tickZone()
						end)
					end))
				end
			end
			local own = ch:GetAttribute("OwnerUserId") == player.UserId
			local inside = position ~= nil and isPointInsidePlotBounds(ch, position)
			if inside then
				if own then insideOwn = true end
				if own or not insidePlot then insidePlot = ch end
			end
			if (own or inside) and isLivePlot(ch, now) then
				if own then
					ownLive = ch
				elseif position then
					local distance = (ch:GetPivot().Position - position).Magnitude
					if distance < nearestDistance then
						nearestDistance = distance
						foreignLive = ch
					end
				end
			end
		end
	end

	local selectedLive = foreignLive or ownLive
	local matchedPlot = selectedLive or insidePlot

	local artistId = if matchedPlot then matchedPlot:GetAttribute("ActiveArtistId") else nil
	local endTime = if matchedPlot then matchedPlot:GetAttribute("ConcertEndTime") else nil
	local id = if typeof(artistId) == "string" then artistId else ""
	local deadline = if typeof(endTime) == "number" then endTime else 0
	local live = selectedLive ~= nil
	local audioStartAt = if selectedLive then selectedLive:GetAttribute("AudioStartAt") else nil
	hudStatus = {
		IsLive = live,
		ArtistId = id,
		EndTime = if live then deadline else 0,
		InsideAnyPlot = insidePlot ~= nil,
		InsideOwnPlot = insideOwn,
		PlotHasArtist = id ~= "",
	}
	setConcert(
		selectedLive,
		if live then id else "",
		if live then deadline else 0,
		if typeof(audioStartAt) == "number" then audioStartAt else 0
	)
end

function AudioZoneController.ApplySettings(newMusicVol: number, isMuted: boolean)
	musicVolume = math.clamp(newMusicVol, 0, 1)
	if musicGroup then
		musicGroup.Volume = if isMuted then 0 else musicVolume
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
