--!strict
-- Optional test place ONLY. Run in unpublished Studio with a fresh mock profile.
if not game:GetService("RunService"):IsStudio() or game.GameId ~= 0 then
	return
end
local p = game:GetService("Players").LocalPlayer
local rem: any = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local state: any = nil
local ended = false
local id = "twelve_twelve"
local function check(label: string, fn: () -> boolean, seconds: number?)
	local deadline = os.clock() + (seconds or 12)
	repeat
		task.wait(0.2)
	until fn() or os.clock() > deadline
	assert(fn(), "SpotQA failed " .. label)
	print("SpotQA", p.Name, label)
end
rem:WaitForChild("StateSync").OnClientEvent:Connect(function(s: any)
	state = s
end)
rem:WaitForChild("ConcertEvent").OnClientEvent:Connect(function(kind: string, e: any)
	if kind == "SpawnCue" then
		task.wait(0.6)
		rem.TapConcertCue:FireServer(e.ConcertId, e.CueId)
	elseif kind == "Ended" then
		ended = e.Payout > 0 and e.SuccessfulTaps == e.TotalCues
	end
end)
check("sync", function()
	return state ~= nil and p.Character ~= nil
end, 120)
local plot: any
check("assigned", function()
	for _, m in workspace.Plots:GetChildren() do
		if m:GetAttribute("OwnerUserId") == p.UserId then
			plot = m
			return true
		end
	end
	return false
end)
local function near(part: BasePart)
	local char = p.Character
	if char then
		char:PivotTo(CFrame.new(part.Position + Vector3.new(0, 4, 0)))
	end
	task.wait(0.8)
end
if plot.Name == "Plot_2" then
	rem.MusicAction:FireServer("Drop", id, 1)
	rem.MusicAction:FireServer("Promote", id, 1)
	task.wait(12)
	assert(
		state.Music.Count == 0
			and state.Music.Fans == 0
			and state.Cash == 0
			and state.PassivePerSec == 0,
		"cross-profile"
	)
	print("SpotQA isolated blank profile", p.Name)
end
task.wait(2)
for i = 1, 3 do
	local key = "Trash_" .. i
	near(plot[key])
	rem.ClearTrash:FireServer(key)
	check(key, function()
		return state.TrashCleared[key] == true
	end)
end
rem.SignCeleb:FireServer(id)
check("contract", function()
	return state.ActiveStageCeleb == id and state.PassivePerSec == 0
end)
local origin = plot:GetAttribute("YardOrigin") :: CFrame
local camera = workspace.CurrentCamera
if camera then
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(
		(origin * CFrame.new(7, 11, 21)).Position,
		(origin * CFrame.new(0, 5, -4)).Position
	)
end
rem.StartConcert:FireServer("Cash")
check("concert", function()
	return ended
end, 45)
near(plot:FindFirstChild("BoothWindow", true))
rem.CollectRegister:FireServer()
check("till", function()
	return state.Cash > 200
end)
rem.SetCelebState:FireServer(id, "Studio")
check("record", function()
	return state.OwnedCelebs[id].State == "Studio"
end)
if camera then
	camera.CFrame = CFrame.lookAt(
		(origin * CFrame.new(22, 16, 24)).Position,
		(origin * CFrame.new(-5, 3, 7)).Position
	)
end
check("ready", function()
	local t = state.Music.Artists[id].Tracks[1]
	return t and t.Status == "Ready" and state.PassivePerSec == 0
end, 65)
rem.MusicAction:FireServer("Drop", id, 1)
rem.MusicAction:FireServer("Drop", id, 1)
check("drop", function()
	return state.Music.Count == 1 and state.PassivePerSec > 0
end)
rem.MusicAction:FireServer("Upgrade", "Recommendations", 1)
rem.MusicAction:FireServer("Promote", id, 1)
check("upgrade and promo", function()
	return state.Music.Levels.Recommendations == 1
		and state.Music.Artists[id].Tracks[1].Promo == 1
		and state.Music.Plays > 0
end)
if camera then
	camera.CFrame = CFrame.lookAt(Vector3.new(-5, 12, -121), Vector3.new(-21, 5, -138))
	task.delay(15, function()
		camera.CFrame = CFrame.lookAt(
			(origin * CFrame.new(12, 21, 39)).Position,
			(origin * CFrame.new(0, 4, 8)).Position
		)
		task.wait(18)
		camera.CameraType = Enum.CameraType.Custom
	end)
end
print("SpotQA PASS", p.Name, plot.Name, state.Cash, state.XP, state.Music.Fans)
