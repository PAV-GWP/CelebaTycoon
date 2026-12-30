--!strict
local player = game.Players.LocalPlayer
local R = game:GetService("ReplicatedStorage")
local UI = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local O, S, C = UDim2.fromOffset, UDim2.fromScale, Color3.fromHex
local api = {}
function api.Init()
	local event = R:WaitForChild("ObbyRun") :: RemoteEvent
	local city = workspace:WaitForChild("CelebaCityDecor")
	local roots = { Easy = city:WaitForChild("RooftopObbyEasy"), Hard = city:WaitForChild("RooftopObbyHard") }
	local g = Instance.new("ScreenGui")
	g.Name = "RooftopHUD"
	g.DisplayOrder = 29
	g.ResetOnSpawn = false
	g.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	g.Parent = player:WaitForChild("PlayerGui")
	local function widget(
		parent: Instance,
		txt: string,
		pos: UDim2,
		size: UDim2,
		tone: string,
		n: number,
		action: string?
	): any
		local o: any = Instance.new(if action then "TextButton" else "TextLabel")
		o.Name = action or "Info"
		o.Position = pos
		o.Size = size
		o.Text = txt
		o.TextScaled = true
		o.BackgroundColor3 = C(tone)
		o.TextColor3 = C("FFFFFF")
		o.Font = Enum.Font.GothamBlack
		o.BorderSizePixel = 0
		Instance.new("UICorner", o).CornerRadius = UDim.new(0, 14)
		Instance.new("UITextSizeConstraint", o).MaxTextSize = n
		if action then
			o.Activated:Connect(function()
				event:FireServer(action)
			end)
		end
		o.Parent = parent
		return o
	end
	local bar = widget(g, "", UDim2.new(0.5, 0, 0, 57), O(601, 46), "151731", 19)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Visible = false
	local clock = widget(bar, "", S(0.008, 0.04), S(0.36, 0.92), "151731", 18)
	clock.TextColor3 = C("65FFF1")
	widget(bar, "Чекпоинт [R]", S(0.378, 0.07), S(0.222, 0.86), "6143CC", 15, "Back")
	widget(bar, "Сначала [T]", S(0.611, 0.07), S(0.21, 0.86), "1966AF", 15, "Restart")
	widget(bar, "× Выйти", S(0.831, 0.07), S(0.16, 0.86), "CA315C", 15, "Exit")
	local tip = widget(g, "", UDim2.new(0.5, 0, 0, 110), O(503, 50), "212A52", 16)
	tip.Visible = false
	tip.AnchorPoint = Vector2.new(0.5, 0)
	local finish = widget(g, "", S(0.5, 0.4), O(480, 119), "271A50", 21)
	finish.Visible = false
	finish.AnchorPoint = Vector2.new(0.5, 0.5)
	finish.TextColor3 = C("FFDD5D")
	widget(
		finish,
		"Пройти ещё раз за рекордом!",
		S(0.04, 1.04),
		S(0.92, 0.39),
		"137963",
		18,
		"Again"
	)
	widget(finish, "В переулок", S(0.04, 1.48), S(0.92, 0.33), "434587", 16, "Return")
	local function resize()
		local w = math.min(601, g.AbsoluteSize.X - 10)
		bar.Size = O(w, 46)
		tip.Size = O(w, 45)
		finish.Size = O(w, 112)
	end
	resize()
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	local function fmt(ms: number)
		return string.format("%02d:%02d.%02d", ms // 60000, ms // 1000 % 60, ms // 10 % 100)
	end
	for mode, root in roots do
		local board = root:WaitForChild("GlobalSpeedrunBoard"):WaitForChild("Display"):WaitForChild("Mine") :: TextLabel
		local function best()
			local n = player:GetAttribute("Obby" .. mode .. "BestMs") or 0
			board.Text = "Твой рекорд: " .. (if n > 0 then fmt(n) else "—")
		end
		best()
		player:GetAttributeChangedSignal("Obby" .. mode .. "BestMs"):Connect(best)
	end
	local function spark(p: BasePart, win: boolean)
		local sound = Instance.new("Sound", p)
		sound.SoundId = "rbxassetid://9116395089"
		sound.PlaybackSpeed = if win then 0.92 else 1.37
		sound.Volume = 0.48
		sound:Play()
		game.Debris:AddItem(sound, 3)
		local e = Instance.new("ParticleEmitter")
		e.Rate = 0
		e.Color = ColorSequence.new(C(if win then "FFE032" else "19FF84"), C("FE55D2"))
		e.LightEmission = 0.88
		e.SpreadAngle = Vector2.new(90, 90)
		e.Speed = NumberRange.new(8, if win then 33 else 15)
		e.Lifetime = NumberRange.new(0.5, 1.7)
		e.Size = NumberSequence.new(0.86, 0)
		e.Acceleration = Vector3.new(0, -16, 0)
		e.Parent = p
		e:Emit(if win then 185 else 40)
		game.Debris:AddItem(e, 2)
	end
	local token = 0
	event.OnClientEvent:Connect(function(kind, v)
		local root = roots[player:GetAttribute("ObbyMode") or "Easy"]
		if kind == "Check" then
			local p = root:FindFirstChild("Checkpoint_" .. v, true) :: BasePart?
			if p then
				p.Color = C("42FF80")
				spark(p, false)
				task.delay(1.4, function()
					p.Color = C("137794")
				end)
			end
		elseif kind == "Finish" then
			tip.Visible = false
			finish.Text = v
			finish.Visible = true
			spark(root:FindFirstChild("FinishPad", true) :: BasePart, true)
		elseif kind == "Push" then
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				r.AssemblyLinearVelocity += v * 13 + Vector3.new(0, 5, 0)
			end
		elseif kind == "Bounce" then
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Jump = true
			end
		else
			finish.Visible = false
			token += 1
			local t = token
			tip.Text = v
			tip.Visible = true
			task.delay(3, function()
				if token == t then
					tip.Visible = false
				end
			end)
		end
	end)
	UI.InputBegan:Connect(function(i, used)
		if not used and bar.Visible and i.KeyCode == Enum.KeyCode.R and not UI:GetFocusedTextBox() then
			event:FireServer("Back")
		elseif not used and bar.Visible and i.KeyCode == Enum.KeyCode.T and not UI:GetFocusedTextBox() then
			event:FireServer("Restart")
		end
	end)
	player.CharacterAdded:Connect(function()
		finish.Visible = false
	end)
	Run.RenderStepped:Connect(function()
		local since = player:GetAttribute("ObbyStart")
		bar.Visible = since ~= nil
		if since then
			finish.Visible = false
			local ms = math.max(0, math.floor(1000 * (workspace:GetServerTimeNow() - since)))
			local hard = player:GetAttribute("ObbyMode") == "Hard"
			clock.Text = (if hard then "HARD " else "EASY ")
				.. fmt(ms)
				.. " • "
				.. (player:GetAttribute("ObbyCheckpoint") or 0)
				.. (if hard then "/10" else "/8")
			clock.TextColor3 = if hard then C("FF899D") else C("6BFFB8")
		end
	end)
end
return api
