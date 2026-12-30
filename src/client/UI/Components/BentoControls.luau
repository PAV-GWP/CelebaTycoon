--!strict
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local C, U, S = Color3.fromHex, UDim2.new, UDim2.fromScale
local Controls = {}
type State = { MusicVolume: number, SfxVolume: number, Language: string, Muted: boolean }
type Paint = (State) -> ()
type Change = (string, any) -> ()
local function round(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function frame(parent: GuiObject, name: string, pos: UDim2, size: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = parent.ZIndex + 1
	f.Parent = parent
	round(f, 14)
	return f
end
local function text(parent: GuiObject, name: string, pos: UDim2, size: UDim2, dark: boolean)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Position = pos
	t.Size = size
	t.TextSize = 14
	t.Font = Enum.Font.GothamBold
	t.BackgroundTransparency = 1
	t.TextColor3 = C(if dark then "F1F5F9" else "E8EEF8")
	t.AutoLocalize = false
	t.ZIndex = parent.ZIndex + 2
	t.Parent = parent
	return t
end
local function button(parent: GuiObject, name: string, pos: UDim2, size: UDim2)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.BackgroundTransparency = 1
	b.Position = pos
	b.Size = size
	b.Active = true
	b.ZIndex = parent.ZIndex + 5
	b.Parent = parent
	return b
end
local function slide(o: GuiObject, props: any)
	Tween:Create(o, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
		:Play()
end
function Controls.CreateSlider(row: Frame, key: string, dark: boolean, change: Change): Paint
	local track = frame(
		row,
		"Track",
		U(0, 21, 1, -27),
		U(1, -94, 0, 9),
		C(if dark then "2A3142" else "33415C")
	)
	local fill = frame(
		track,
		"Fill",
		S(0, 0),
		S(0, 1),
		C(if key == "MusicVolume" then "10B981" else "0284C7")
	)
	local thumb = frame(track, "Thumb", S(0, 0.5), U(0, 22, 0, 22), C("FFFFFF"))
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.ZIndex = fill.ZIndex + 1
	local edge = Instance.new("UIStroke")
	edge.Thickness = 1
	edge.Color = C("CBD5E1")
	edge.Parent = thumb
	local pct = text(row, "Percent", U(1, -59, 1, -42), U(0, 55, 0, 40), dark)
	local hit = button(row, "Drag", U(0, 2, 1, -44), U(1, -56, 0, 44))
	local held: InputObject? = nil
	local connections: { RBXScriptConnection } = {}
	local scroll = row:FindFirstAncestorWhichIsA("ScrollingFrame")
	local prior = true
	local function stop()
		if not held then
			return
		end
		held = nil
		if scroll and scroll.Parent then
			scroll.ScrollingEnabled = prior
		end
		for _, c in connections do
			c:Disconnect()
		end
		table.clear(connections)
	end
	local function move(input: InputObject)
		local width = track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		change(
			key,
			math.round(
				100 * math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
			) / 100
		)
	end
	hit.InputBegan:Connect(function(input)
		local touch = input.UserInputType == Enum.UserInputType.Touch
		if held or (not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then
			return
		end
		held = input
		if scroll then
			prior = scroll.ScrollingEnabled
			scroll.ScrollingEnabled = false
		end
		local function watch(c: RBXScriptConnection)
			table.insert(connections, c)
		end
		watch(UIS.InputChanged:Connect(function(other)
			if
				(touch and other == input)
				or (not touch and other.UserInputType == Enum.UserInputType.MouseMovement)
			then
				move(other)
			end
		end))
		watch(UIS.InputEnded:Connect(function(other)
			if
				other == input
				or (not touch and other.UserInputType == Enum.UserInputType.MouseButton1)
			then
				stop()
			end
		end))
		watch(input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if
				input.UserInputState == Enum.UserInputState.Cancel
				or input.UserInputState == Enum.UserInputState.End
			then
				stop()
			end
		end))
		watch(UIS.WindowFocusReleased:Connect(stop))
		local o: Instance? = row
		while o and o:IsA("GuiObject") do
			watch(o:GetPropertyChangedSignal("Visible"):Connect(stop))
			o = o.Parent
		end
		move(input)
	end)
	hit.Destroying:Connect(stop)
	return function(state)
		local v = if key == "MusicVolume" then state.MusicVolume else state.SfxVolume
		fill.Size = S(v, 1)
		thumb.Position = S(v, 0.5)
		pct.Text = math.round(v * 100) .. "%"
	end
end
function Controls.CreateToggleSwitch(row: Frame, change: Change): Paint
	local pill = frame(row, "Switch", U(1, -69, 0.5, -15), U(0, 54, 0, 30), C("CBD5E1"))
	local knob = frame(pill, "Knob", U(0, 3, 0, 3), U(0, 24, 0, 24), C("FFFFFF"))
	local last: boolean? = nil
	button(row, "Toggle", S(0, 0), S(1, 1)).Activated:Connect(function()
		change("Muted", not last)
	end)
	return function(state)
		if last == state.Muted then
			return
		end
		last = state.Muted
		slide(pill, { BackgroundColor3 = C(if last then "CBD5E1" else "10B981") })
		slide(knob, { Position = U(0, if last then 3 else 27, 0, 3) })
	end
end
function Controls.CreateSegmentedSwitch(row: Frame, dark: boolean, change: Change): Paint
	local pill = frame(
		row,
		"Language",
		U(1, -126, 0.5, -17),
		U(0, 112, 0, 34),
		C(if dark then "2A3142" else "33415C")
	)
	local active = frame(
		pill,
		"ActiveSegment",
		U(0, 3, 0, 3),
		U(0.5, -6, 1, -6),
		C(if dark then "495771" else "20293D")
	)
	for i, lang in { "RU", "EN" } do
		local pos = S((i - 1) / 2, 0)
		text(pill, lang, pos, S(0.5, 1), dark).Text = lang
		button(pill, "Choose" .. lang, pos, S(0.5, 1)).Activated:Connect(function()
			change("Language", lang)
		end)
	end
	local last = ""
	return function(state)
		if last ~= state.Language then
			last = state.Language
			slide(active, { Position = U(if last == "RU" then 0 else 0.5, 3, 0, 3) })
		end
	end
end

function Controls.SettingsState(remote: RemoteEvent, apply: (number, number, boolean) -> ())
	local data: State = { MusicVolume = 0.45, SfxVolume = 0.8, Muted = false, Language = "RU" }
	local ready, pending = false, false
	local listeners: { [GuiObject]: Paint } = {}
	local function refresh()
		apply(data.MusicVolume, data.SfxVolume, data.Muted)
		for _, paint in listeners do
			paint(data)
		end
	end
	local function bind(o: GuiObject, paint: Paint)
		listeners[o] = paint
		o.Destroying:Connect(function()
			listeners[o] = nil
		end)
		paint(data)
	end
	local function change(key: string, value: any)
		if not ready then
			return
		end
		if key == "MusicVolume" then
			data.MusicVolume = value
			if value > 0 then
				data.Muted = false
			end
		elseif key == "SfxVolume" then
			data.SfxVolume = value
		elseif key == "Language" then
			data.Language = value
		elseif key == "Muted" then
			data.Muted = value
		end
		refresh()
		if pending then
			return
		end
		pending = true
		task.delay(0.52, function()
			pending = false
			remote:FireServer(data.MusicVolume, data.SfxVolume, data.Language, data.Muted)
		end)
	end
	local function mount(parent: GuiObject, dark: boolean)
		local y = 4
		for i, key in { "Language", "MusicVolume", "SfxVolume", "Muted" } do
			local slider = i == 2 or i == 3
			local h = if slider then 69 else 46
			local row = frame(
				parent,
				key,
				U(0, 6, 0, y),
				U(1, -12, 0, h),
				C(if dark then "141824" else "20293D")
			)
			row.LayoutOrder = i
			local label =
				text(row, "Label", U(0, 15, 0, 0), U(1, -30, 0, if slider then 27 else h), dark)
			label.TextXAlignment = Enum.TextXAlignment.Left
			local paint = if slider
				then Controls.CreateSlider(row, key, dark, change)
				elseif i == 1 then Controls.CreateSegmentedSwitch(row, dark, change)
				else Controls.CreateToggleSwitch(row, change)
			bind(row, function(s)
				local ru = s.Language == "RU"
				local titles = if ru
					then {
						if dark then "Язык" else "Язык интерфейса",
						if dark then "Музыка" else "Громкость музыки",
						if dark then "Эффекты (SFX)" else "Громкость SFX",
						"Звук",
					}
					else { "Language", "Music", "Effects (SFX)", "Sound" }
				label.Text = titles[i]
				paint(s)
			end)
			y += h
		end
		if dark then
			local close = button(parent, "CloseSettings", U(0, 0, 0, y), U(1, 0, 0, 40))
			close.Font = Enum.Font.GothamBold
			close.TextSize = 15
			close.TextColor3 = C("73DBBC")
			close.Activated:Connect(function()
				parent.Visible = false
			end)
			bind(close, function(s)
				close.Text = if s.Language == "RU" then "Закрыть" else "Close"
			end)
		end
	end
	return {
		mount = mount,
		bind = bind,
		toggle = function()
			change("Muted", not data.Muted)
		end,
		language = function()
			change("Language", if data.Language == "RU" then "EN" else "RU")
		end,
		hydrate = function(saved: State)
			-- This client is the only settings writer. Never rewind the thumb with an older economy snapshot.
			if not ready then
				data = table.clone(saved)
				data.Muted = saved.Muted == true
				ready = true
				refresh()
			end
			return data
		end,
	}
end
return Controls
