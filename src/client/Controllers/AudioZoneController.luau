--!strict

-- Строгая клиентская система зонального звука (Task 1):
--   • Все музыкальные треки живут ТОЛЬКО в SoundService/MusicGroup на клиенте (никаких глобальных утечек).
--   • Каждые 0.15 сек проверяем AABB AudioBounds каждого плота (запас не больше 2 studs).
--   • Концертный трек играет ТОЛЬКО если игрок внутри AudioBounds плота с IsConcertActive == true
--     и заданным ActiveArtistId. Looped = false на концертных треках!
--   • При окончании концерта ИЛИ выходе за AudioBounds: плавный fade до 0 (0.5с / 0.4с) -> :Stop() -> TimePosition = 0.
--   • Вне активного шоу: тихий Ambient_City (35% от MusicVolume).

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

local AudioZoneController = {}

local musicVolume = 0.7
local muted = false
local started = false
local activeTrackId = ""
local activeTrackGen = 0
local trackSounds: { [string]: Sound } = {}
local trackTweens: { [string]: Tween } = {}
local ambientTween: Tween? = nil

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

local function cancelTrackTween(artistId: string)
	local tw = trackTweens[artistId]
	if tw then
		tw:Cancel()
		trackTweens[artistId] = nil
	end
end

local function stopTrackWithFade(artistId: string, fadeSec: number)
	local s = trackSounds[artistId]
	if not s then
		return
	end
	cancelTrackTween(artistId)
	if not s.IsPlaying and s.Volume <= 0.001 then
		s.TimePosition = 0
		return
	end
	local myGen = activeTrackGen
	local tw = TweenService:Create(
		s,
		TweenInfo.new(fadeSec, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Volume = 0 }
	)
	trackTweens[artistId] = tw
	tw.Completed:Once(function(state: Enum.PlaybackState)
		if
			state == Enum.PlaybackState.Completed
			and (activeTrackId ~= artistId or activeTrackGen ~= myGen)
		then
			s:Stop()
			s.TimePosition = 0
			s.Volume = 0
		end
	end)
	tw:Play()
end

local function fadeAmbient(targetVol: number, fadeSec: number)
	if ambientTween then
		ambientTween:Cancel()
		ambientTween = nil
	end
	if targetVol > 0.001 and AMBIENT_CITY_ID ~= "" and not ambientSound.IsPlaying then
		ambientSound:Play()
	end
	local tw = TweenService:Create(
		ambientSound,
		TweenInfo.new(fadeSec, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Volume = targetVol }
	)
	ambientTween = tw
	tw.Completed:Once(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed and targetVol <= 0.001 then
			ambientSound:Stop()
		end
	end)
	tw:Play()
end

local function playConcertTrack(artistId: string)
	local s = trackSounds[artistId]
	if not s then
		return
	end
	local targetVol = if muted then 0 else musicVolume
	if activeTrackId ~= artistId then
		-- Плавно глушим любой другой играющий трек
		if activeTrackId ~= "" then
			stopTrackWithFade(activeTrackId, 0.4)
		end
		activeTrackId = artistId
		activeTrackGen += 1
		cancelTrackTween(artistId)
		s.TimePosition = 0
		s.Volume = 0
		s:Play()
	elseif not s.IsPlaying then
		cancelTrackTween(artistId)
		s.TimePosition = 0
		s.Volume = 0
		s:Play()
	end

	cancelTrackTween(artistId)
	trackTweens[artistId] = TweenService:Create(
		s,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Volume = targetVol }
	)
	trackTweens[artistId]:Play()
	fadeAmbient(0, 0.35)
end

local function stopAllConcertTracks(fadeSec: number)
	local hadActive = activeTrackId ~= ""
	activeTrackId = ""
	activeTrackGen += 1
	for artistId, s in trackSounds do
		if s.IsPlaying or s.Volume > 0.001 then
			stopTrackWithFade(artistId, fadeSec)
		else
			s.TimePosition = 0
			s.Volume = 0
		end
	end
	local ambVol = if muted then 0 else (musicVolume * 0.35)
	fadeAmbient(ambVol, if hadActive then 0.5 else 0.4)
end

local function isPointInsidePlotBounds(plot: Model, worldPos: Vector3): boolean
	local bounds = plot:FindFirstChild("AudioBounds") or plot:FindFirstChild("AudioZone")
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

	if matchedPlot then
		local isLive = matchedPlot:GetAttribute("IsConcertActive") == true
		local artistId = (matchedPlot:GetAttribute("ActiveArtistId") :: string?) or ""
		local endTime = (matchedPlot:GetAttribute("ConcertEndTime") :: number?) or 0
		local isOwn = matchedPlot:GetAttribute("OwnerUserId") == player.UserId

		-- Дополнительная защита по таймеру на клиенте: если EndTime уже прошёл — считаем шоу завершённым!
		if isLive and endTime > 0 and os.time() >= endTime then
			isLive = false
		end

		hudStatus = {
			IsLive = isLive and artistId ~= "",
			ArtistId = artistId,
			EndTime = endTime,
			InsideAnyPlot = true,
			InsideOwnPlot = isOwn,
			PlotHasArtist = artistId ~= "",
		}

		if hudStatus.IsLive then
			playConcertTrack(artistId)
		else
			stopAllConcertTracks(0.5)
		end
	else
		hudStatus = {
			IsLive = false,
			ArtistId = "",
			EndTime = 0,
			InsideAnyPlot = false,
			InsideOwnPlot = false,
			PlotHasArtist = false,
		}
		stopAllConcertTracks(0.4)
	end
end

function AudioZoneController.ApplySettings(newMusicVol: number, isMuted: boolean)
	musicVolume = math.clamp(newMusicVol, 0, 1)
	muted = isMuted
	if musicGroup then
		musicGroup.Volume = if muted then 0 else 1
	end
	if activeTrackId ~= "" then
		local s = trackSounds[activeTrackId]
		if s and s.IsPlaying then
			cancelTrackTween(activeTrackId)
			trackTweens[activeTrackId] = TweenService:Create(
				s,
				TweenInfo.new(0.25),
				{ Volume = if muted then 0 else musicVolume }
			)
			trackTweens[activeTrackId]:Play()
		end
	else
		fadeAmbient(if muted then 0 else (musicVolume * 0.35), 0.25)
	end
end

function AudioZoneController.ForceStopConcert(fadeSec: number?)
	stopAllConcertTracks(fadeSec or 0.5)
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
