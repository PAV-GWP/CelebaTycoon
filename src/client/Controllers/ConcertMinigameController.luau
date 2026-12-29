--!strict
local Context = game:GetService("ContextActionService")
local Gui = game:GetService("GuiService")
local Rep = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Timing = require(Rep.Shared.Systems.ShowTiming)
local Minigame = {}
local C = Color3.fromHex

local function rounded(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, radius), parent
end

local function label(
	parent: Instance,
	pos: UDim2,
	size: UDim2,
	color: Color3,
	textSize: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, pos, size
	l.TextColor3, l.Font, l.TextSize = color, Enum.Font.GothamBold, textSize
	l.Text, l.ZIndex, l.Parent = "", 17, parent
	l.TextScaled = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize, cap.MinTextSize, cap.Parent = textSize, 8, l
	return l
end

function Minigame.mount(screen: ScreenGui, request: (number) -> (), russian: () -> boolean)
	local panel = Instance.new("Frame")
	panel.Name, panel.AnchorPoint, panel.Position =
		"ShowTiming", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14)
	panel.Size, panel.BackgroundColor3, panel.Visible =
		UDim2.fromOffset(480, 86), C("141824"), false
	panel.ZIndex, panel.Parent = 15, screen
	rounded(panel, 17)
	local outline = Instance.new("UIStroke")
	outline.Color, outline.Thickness, outline.Parent = C("343A53"), 1, panel
	local status =
		label(panel, UDim2.fromScale(0.026, 0.12), UDim2.fromScale(0.19, 0.28), C("A9B6CB"), 10)
	local mul =
		label(panel, UDim2.fromScale(0.026, 0.39), UDim2.fromScale(0.19, 0.43), C("FFE090"), 24)
	local resultLabel =
		label(panel, UDim2.fromScale(0.23, 0.14), UDim2.fromScale(0.49, 0.25), C("DBE8F7"), 12)
	local track = Instance.new("Frame")
	track.Position, track.Size = UDim2.fromScale(0.244, 0.47), UDim2.fromScale(0.466, 0.18)
	track.BackgroundColor3, track.ClipsDescendants, track.ZIndex, track.Parent =
		C("303849"), true, 16, panel
	rounded(track, 7)
	local function zone(color: Color3, height: number, order: number): Frame
		local f = Instance.new("Frame")
		f.AnchorPoint, f.BorderSizePixel = Vector2.new(0.5, 0.5), 0
		f.BackgroundColor3, f.ZIndex, f.Parent = color, order, track
		f.Size = UDim2.new(0, 0, height, 0)
		return f
	end
	local green, gold, cursor =
		zone(C("28A776"), 1, 17), zone(C("FFC958"), 1, 18), zone(C("FFFFFF"), 1, 19)
	local key =
		label(panel, UDim2.fromScale(0.25, 0.72), UDim2.fromScale(0.46, 0.188), C("A9B6CB"), 9)
	local hit = Instance.new("TextButton")
	hit.Position, hit.Size = UDim2.fromScale(0.746, 0.19), UDim2.fromScale(0.226, 0.63)
	hit.Font, hit.TextColor3, hit.TextSize = Enum.Font.GothamBlack, C("121B23"), 16
	hit.BackgroundColor3, hit.ZIndex, hit.Parent = C("FFD071"), 17, panel
	rounded(hit, 12)
	local actionName = "CelebaShowTimingSpace"
	local baseline = panel.Position
	local currentId, origin, deadline, lights = 0, 0, 0, 0
	local last = -math.huge
	local compact = false
	local anim: RBXScriptConnection? = nil
	local shake: Tween? = nil

	local function fire()
		if currentId <= 0 or Workspace:GetServerTimeNow() >= deadline then
			return
		end
		local stamp = os.clock()
		if stamp - last < Timing.Cooldown then
			return
		end
		last = stamp
		request(currentId)
	end
	hit.Activated:Connect(fire)
	local function stop()
		currentId = 0
		panel.Visible = false
		Context:UnbindAction(actionName)
		if anim then
			anim:Disconnect()
			anim = nil
		end
	end
	local function setMobile(mobile: boolean)
		compact = mobile
		panel.Size = if compact then UDim2.new(0.85, 0, 0, 76) else UDim2.fromOffset(480, 86)
		key.Visible = not compact
	end
	local function setHype(hype: number)
		mul.Text = string.format("×%.2f", hype)
		status.Text = if hype >= 2
			then (if russian() then "АНШЛАГ!" else "SOLD OUT")
			elseif russian() then "ХАЙП"
			else "HYPE"
		outline.Color = if hype >= 2 then C("FFC958") else C("343A53")
	end
	return {
		start = function(id: number, startTime: number, endTime: number, lightsLevel: number)
			stop()
			currentId, origin, deadline, lights = id, startTime, endTime, lightsLevel
			last = -math.huge
			panel.Position, panel.Visible = baseline, true
			hit.Text = if russian() then "ЖМИ!" else "HIT!"
			resultLabel.Text = if russian() then "ШОУ-ТАЙМИНГ" else "SHOW TIMING"
			key.Text = if russian()
				then "■ ЧЁТКО  ■ ИДЕАЛ  [ПРОБЕЛ]"
				else "■ GOOD  ■ PERFECT  [SPACE]"
			setHype(1)
			Context:BindActionAtPriority(actionName, function(_, state)
				if currentId == 0 or game:GetService("UserInputService"):GetFocusedTextBox() then
					return Enum.ContextActionResult.Pass
				end
				if state == Enum.UserInputState.Begin then
					fire()
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Space)
			anim = Run.RenderStepped:Connect(function()
				local now = Workspace:GetServerTimeNow()
				if now >= deadline then
					stop()
					return
				end
				local x, c, w = Timing.sample(now - origin, lights, currentId)
				cursor.Position, cursor.Size = UDim2.fromScale(x, 0.5), UDim2.new(0, 3, 1, 0)
				green.Position, green.Size = UDim2.fromScale(c, 0.5), UDim2.fromScale(0.26, 1)
				gold.Position, gold.Size = UDim2.fromScale(c, 0.5), UDim2.fromScale(w, 1)
				hit.AutoButtonColor = os.clock() - last >= Timing.Cooldown
				hit.BackgroundTransparency = if hit.AutoButtonColor then 0 else 0.32
			end)
		end,
		feedback = function(result: string, hype: number)
			if not panel.Visible then
				return
			end
			setHype(hype)
			resultLabel.Text = if result == "Perfect"
				then (if russian() then "ИДЕАЛ! +0.40×" else "PERFECT! +0.40×")
				elseif result == "Good" then (if russian()
					then "ЧЁТКО +0.20×"
					else "GOOD +0.20×")
				else (if russian() then "МИМО −0.15×" else "MISS −0.15×")
			resultLabel.TextColor3 = if result == "Perfect"
				then C("FFC958")
				elseif result == "Good" then C("5BE4BB")
				else C("FFC1AB")
			if result == "Miss" and not Gui.ReducedMotionEnabled then
				local previousShake = shake
				if previousShake then
					previousShake:Cancel()
				end
				panel.Position = baseline + UDim2.fromOffset(4, 0)
				local nextShake = Tween:Create(
					panel,
					TweenInfo.new(0.20, Enum.EasingStyle.Elastic),
					{ Position = baseline }
				)
				shake = nextShake
				nextShake:Play()
			end
		end,
		stop = stop,
		fire = fire,
		mobile = setMobile,
	}
end
return Minigame
