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
		if action and action ~= "Restart" then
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
	local clock = widget(bar, "", S(0, 0), UDim2.new(1, 0, 0, 25), "151731", 18)
	clock.TextColor3 = C("65FFF1")
	local back = widget(bar, "", S(0.008, 0.35), S(0.44, 0.61), "6143CC", 15, "Back")
	local restart = widget(bar, "", S(0.458, 0.35), S(0.318, 0.61), "1966AF", 15, "Restart")
	local exit = widget(bar, "", S(0.786, 0.35), S(0.206, 0.61), "CA315C", 15, "Exit")
	local tip = widget(g, "", UDim2.new(0.5, 0, 0, 138), O(503, 50), "212A52", 16)
	tip.Visible = false
	tip.AnchorPoint = Vector2.new(0.5, 0)
	local finish = widget(g, "", S(0.5, 0.4), O(480, 119), "271A50", 21)
	finish.Visible = false
	finish.AnchorPoint = Vector2.new(0.5, 0.5)
	finish.TextColor3 = C("FFDD5D")
	local again = widget(finish, "", S(0.02, 1.04), S(0.4, 0.44), "137963", 17, "Again")
	local home = widget(finish, "", S(0.44, 1.04), S(0.54, 0.44), "434587", 16, "Return")
	local function english(): boolean
		return player:GetAttribute("ObbyLanguage") == "EN"
	end
	local translations: {[string]: string} = {
		["Твой рекорд"] = "Your best", ["ТОП-10"] = "TOP 10",
		["МИРОВОЙ СПИДРАН"] = "GLOBAL SPEEDRUN", ["×2 НАГРАДЫ"] = "DOUBLE REWARDS",
		["8 ТОЧЕК"] = "8 CHECKPOINTS", ["ЛОКАЛЬНЫЕ РЕЗУЛЬТАТЫ"] = "LOCAL RESULTS",
		["МИРОВОЙ РЕЙТИНГ  •  ОБНОВЛЕНИЕ 60 С"] = "GLOBAL RANKING  •  REFRESHES EVERY 60 S",
		["НОВЫЙ ЛИЧНЫЙ РЕКОРД"] = "NEW PERSONAL BEST", ["ФИНИШ"] = "FINISH",
		["СТАРТ"] = "START", ["ЧЕКПОИНТ"] = "CHECKPOINT", ["ТОЧКА"] = "CHECKPOINT",
		["Честный забег: транспорт и бусты скорости отключены"] = "Fair run: rides and speed boosts are disabled",
		["Транспорт недоступен до конца забега"] = "Rides are disabled until the run ends",
		["Спидран сброшен: используй только бег и прыжки!"] = "Run reset: use running and jumping only!",
		["Забег окончен"] = "Run ended", ["Забег завершён"] = "Run ended",
		["Время забега истекло"] = "Run timed out", ["Профиль закрыт"] = "Profile closed",
		["Ты в переулке"] = "Back in the alley", ["Ты дома"] = "Back home",
		["Дом недоступен — возврат в переулок"] = "Home unavailable — back in the alley",
		["Зелье кассы ×2"] = "Double cash potion", ["+2 вращения"] = "+2 spins",
		["+1 вращение"] = "+1 spin", ["До бонуса"] = "Next bonus in",
		["время учтено"] = "time recorded", ["Трофей крыш на складе"] = "Rooftop Trophy in storage",
	}
	local function localize(label: TextLabel)
		local original, shown = label.Text, label.Text
		local function refresh()
			if label.Text ~= shown then original = label.Text end
			shown = original
			if english() then
				shown = tostring(label:GetAttribute("ObbyEN") or original)
				for ru, en in translations do
					local a, b = string.find(shown, ru, 1, true)
					if a and b then shown = string.sub(shown, 1, a - 1) .. en .. string.sub(shown, b + 1) end
				end
			end
			if label.Text ~= shown then label.Text = shown end
		end
		label:GetPropertyChangedSignal("Text"):Connect(refresh)
		player:GetAttributeChangedSignal("ObbyLanguage"):Connect(refresh)
		refresh()
	end
	localize(tip)
	localize(finish)
	local function buttons()
		exit.Text = if english() then "× Exit" else "× Выйти"
		again.Text = if english() then "Run again" else "Ещё раз"
		home.Text = if english() then "Soundcheck (home)" else "На саундчек (домой)"
	end
	buttons()
	player:GetAttributeChangedSignal("ObbyLanguage"):Connect(buttons)
	local function resize()
		local w = math.min(601, g.AbsoluteSize.X - 10)
		bar.Size = O(w, 76)
		tip.Size = O(w, 45)
		finish.Size = O(w, 112)
	end
	resize()
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	local function fmt(ms: number)
		return string.format("%02d:%02d.%02d", ms // 60000, ms // 1000 % 60, ms // 10 % 100)
	end
	for mode, root in roots do
		local boardPart = root:WaitForChild("GlobalSpeedrunBoard", 15)
		local display = boardPart and boardPart:WaitForChild("Display", 10)
		local board = display and display:WaitForChild("Mine", 10)
		if not board or not board:IsA("TextLabel") then continue end
		local function world(obj: Instance)
			if obj:IsA("TextLabel") and (obj.Name == "Mode" or obj.Name == "Mine" or obj.Text:find("[\208\209]")) then
				localize(obj)
			elseif obj:IsA("ProximityPrompt") and obj.Parent and obj.Parent.Name == "ReturnPortal" then
				local function prompt()
					obj.ActionText = if english() then "Back to the alley" else "В переулок"
					obj.ObjectText = if english() then "Finish" else "Финиш"
				end
				prompt()
				player:GetAttributeChangedSignal("ObbyLanguage"):Connect(prompt)
			end
		end
		for _, obj in root:GetDescendants() do world(obj) end
		root.DescendantAdded:Connect(world)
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
	local held: InputObject? = nil
	local heldAt = 0
	local dots: {Frame} = {}
	for i = 1, 20 do
		local angle = math.pi * 2 * (i - 1) / 20
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(0.5, 17 * math.sin(angle), 0.5, -17 * math.cos(angle))
		dot.Size = O(4, 4)
		dot.BackgroundColor3 = C("65FFF1")
		dot.BorderSizePixel = 0
		dot.Visible = false
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
		dot.Parent = restart
		table.insert(dots, dot)
	end
	local function cancelHold()
		held = nil
		for _, dot in dots do dot.Visible = false end
	end
	local function beginHold(input: InputObject)
		if held or not bar.Visible or not player:GetAttribute("ObbyStart") or UI:GetFocusedTextBox() then return end
		if (player:GetAttribute("ObbyCheckpoint") or 0) == 0 then
			event:FireServer("Restart")
			return
		end
		held, heldAt = input, os.clock()
	end
	restart.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			beginHold(input)
		end
	end)
	restart.MouseLeave:Connect(function()
		if held and held.UserInputType == Enum.UserInputType.MouseButton1 then cancelHold() end
	end)
	UI.TouchMoved:Connect(function(input)
		if input ~= held then return end
		local p = Vector2.new(input.Position.X, input.Position.Y) - restart.AbsolutePosition
		if p.X < 0 or p.Y < 0 or p.X > restart.AbsoluteSize.X or p.Y > restart.AbsoluteSize.Y then cancelHold() end
	end)
	UI.InputEnded:Connect(function(input)
		if input == held then cancelHold() end
	end)
	UI.WindowFocusReleased:Connect(cancelHold)
	UI.TextBoxFocused:Connect(cancelHold)
	game:GetService("GuiService").MenuOpened:Connect(cancelHold)
	player:GetAttributeChangedSignal("ObbyRunId"):Connect(cancelHold)
	player:GetAttributeChangedSignal("ObbyCheckpoint"):Connect(cancelHold)
	player.CharacterRemoving:Connect(cancelHold)
	UI.InputBegan:Connect(function(i, used)
		if not used and bar.Visible and i.KeyCode == Enum.KeyCode.R and not UI:GetFocusedTextBox() then
			event:FireServer("Back")
		elseif not used and bar.Visible and i.KeyCode == Enum.KeyCode.T and not UI:GetFocusedTextBox() then
			beginHold(i)
		elseif i.KeyCode == Enum.KeyCode.ButtonA and game:GetService("GuiService").SelectedObject == restart then
			beginHold(i)
		end
	end)
	player.CharacterAdded:Connect(function()
		finish.Visible = false
	end)
	Run.RenderStepped:Connect(function()
		local since = player:GetAttribute("ObbyStart")
		bar.Visible = since ~= nil and not finish.Visible
		local input = held
		if input then
			if not bar.Visible or input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				cancelHold()
			else
				local progress = (os.clock() - heldAt) / 0.75
				for i, dot in dots do dot.Visible = i <= progress * #dots end
				if progress >= 1 then
					cancelHold()
					event:FireServer("Restart")
				end
			end
		end
		if since and bar.Visible then
			local ms = math.max(0, math.floor(1000 * (workspace:GetServerTimeNow() - since)))
			local hard = player:GetAttribute("ObbyMode") == "Hard"
			local cp = player:GetAttribute("ObbyCheckpoint") or 0
			local point = tostring(cp) .. (if hard then "/10" else "/8")
			clock.Text = (if hard then "HARD " else "EASY ") .. fmt(ms)
			back.Text = if english() then "↺ Checkpoint " .. point .. " [R]\n(timer keeps running)"
				else "↺ Точка " .. point .. " [R]\n(таймер идёт)"
			restart.Text = if held then "T" elseif cp > 0 then
				(if english() then "Hold T · 0.75 s\nRestart" else "Зажми T · 0,75 с\nСначала")
				else (if english() then "Restart [T]" else "Сначала [T]")
			clock.TextColor3 = if hard then C("FF899D") else C("6BFFB8")
		end
	end)
end
return api
