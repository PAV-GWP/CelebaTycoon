-- Run from the repository root with: lune run scripts/tests/audio_zone
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local function signal()
	local callbacks = {}
	return {
		Connect = function(_, fn)
			table.insert(callbacks, fn)
			return {
				Disconnect = function()
					table.remove(callbacks, table.find(callbacks, fn))
				end,
			}
		end,
		Once = function(_, fn)
			table.insert(callbacks, fn)
		end,
		Fire = function(_, value)
			for _, fn in table.clone(callbacks) do
				fn(value)
			end
		end,
	}
end

local sounds, tweens, deferred = {}, {}, {}
local function instantiate(class)
	if class ~= "Sound" then
		return {}
	end
	local sound = { Plays = 0, Stops = 0, IsPlaying = false, TimePosition = 0 }
	function sound:Play()
		self.Plays += 1
		self.IsPlaying = true
	end
	function sound:Stop()
		self.Stops += 1
		self.IsPlaying = false
	end
	table.insert(sounds, sound)
	return sound
end
local TweenService = {}
function TweenService:Create(sound, info, goal)
	local tween = { Completed = signal(), Duration = info, Sound = sound, Target = goal.Volume }
	function tween:Play()
		table.insert(tweens, self)
	end
	function tween:Cancel()
		self.Cancelled = true
		self.Completed:Fire("cancelled")
	end
	function tween:Finish()
		assert(not self.Cancelled)
		self.Sound.Volume = self.Target
		self.Completed:Fire("completed")
	end
	return tween
end

local root = {
	IsA = function()
		return true
	end,
	Position = Vector3.new(0, 0, 0),
}
local player = { UserId = 1, Character = {
	FindFirstChild = function()
		return root
	end,
} }
local function makePlot(x, owner)
	local box = {
		CFrame = CFrame.new(x, 0, 0),
		Size = Vector3.new(20, 20, 20),
		IsA = function()
			return true
		end,
	}
	local data = {
		IsConcertActive = true,
		ConcertEndTime = 125,
		ActiveArtistId = "1212",
		OwnerUserId = owner,
	}
	local signals = {}
	local plot = {
		IsA = function()
			return true
		end,
		FindFirstChild = function(_, name)
			return if name == "AudioBounds" then box else nil
		end,
		GetAttribute = function(_, name)
			return data[name]
		end,
		GetAttributeChangedSignal = function(_, name)
			if not signals[name] then
				signals[name] = signal()
			end
			return signals[name]
		end,
	}
	function plot:set(name, value)
		data[name] = value
		self:GetAttributeChangedSignal(name):Fire()
	end
	return plot
end

local own, guest = makePlot(0, 1), makePlot(70, 2)
local now = 100
local workspace = {
	FindFirstChild = function()
		return {
			GetChildren = function()
				return { own, guest }
			end,
		}
	end,
	GetServerTimeNow = function()
		return now
	end,
}
local soundService = {
	FindFirstChild = function()
		return nil
	end,
}
local run
local mocked = {
	game = {
		GetService = function(_, name)
			return ({
				Players = { LocalPlayer = player },
				SoundService = soundService,
				TweenService = TweenService,
				Workspace = workspace,
				ReplicatedStorage = { Shared = { Config = {} } },
			})[name]
		end,
	},
	Instance = { new = instantiate },
	Enum = { PlaybackState = { Completed = "completed" } },
	TweenInfo = {
		new = function(duration)
			return duration
		end,
	},
	Vector3 = Vector3,
	require = function()
		return { List = { { Id = "1212", AudioAssetId = "test-only" } } }
	end,
	task = {
		spawn = function(fn)
			run = coroutine.create(fn)
		end,
		wait = coroutine.yield,
		defer = function(fn)
			table.insert(deferred, fn)
		end,
	},
}
local module = assert(loadstring(fs.readFile("src/client/Controllers/AudioZoneController.luau")))
setfenv(module, setmetatable(mocked, { __index = getfenv() }))
local controller = module()
controller.Start()
local function poll()
	assert(coroutine.resume(run))
end
local function flush()
	for _, fn in table.clone(deferred) do
		fn()
	end
	table.clear(deferred)
end
local function lastTrackTween()
	for i = #tweens, 1, -1 do
		if tweens[i].Sound == sounds[2] then
			return tweens[i]
		end
	end
	error("No track tween")
end

poll()
assert(controller.GetHudStatus().IsLive and not sounds[2].Looped)
assert(sounds[2].Plays == 1)
lastTrackTween():Finish()
sounds[2].IsPlaying = false -- naturally finished; a poll must not replay it
poll()
assert(sounds[2].Plays == 1)
sounds[2].IsPlaying = true
sounds[2].TimePosition = 12
own:set("IsConcertActive", false)
flush() -- event, not poll, initiates the fade
local fade = lastTrackTween()
assert(fade.Duration == 0.45 and fade.Target == 0 and not controller.GetHudStatus().IsLive)
poll()
poll()
poll()
assert(lastTrackTween() == fade and not fade.Cancelled)
fade:Finish()
assert(not sounds[2].IsPlaying and sounds[2].TimePosition == 0)
root.Position = Vector3.new(70, 0, 0)
poll()
assert(controller.GetHudStatus().IsLive and not controller.GetHudStatus().InsideOwnPlot)
controller.ApplySettings(0.7, true)
assert(sounds[2].SoundGroup.Volume == 0)
controller.ApplySettings(0.7, false)
assert(sounds[2].SoundGroup.Volume == 1)
root.Position = Vector3.new(57.9, 0, 0) -- just outside guest plot + 2 studs
poll()
assert(not controller.GetHudStatus().InsideAnyPlot and lastTrackTween().Target == 0)
root.Position = Vector3.new(70, 0, 0)
poll()
assert(controller.GetHudStatus().IsLive)
now = 125
poll()
assert(not controller.GetHudStatus().IsLive)
print(
	"Audio zone: no replay, no restarted fade, attribute stop, boundary, deadline, and group mute passed"
)
