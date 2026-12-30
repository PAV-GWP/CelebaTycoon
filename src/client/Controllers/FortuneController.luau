--!nonstrict
local Players = game:GetService("Players")
local Rep = game:GetService("ReplicatedStorage")
local Tween = game:GetService("TweenService")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")
local Gui = game:GetService("GuiService")
local C, O, S = Color3.fromHex, UDim2.fromOffset, UDim2.fromScale
local Audio = require(script.Parent.AudioController)
local Concert = require(script.Parent.ConcertController)
local Controller = {}
local function box(parent, name, tint, r)
	local o = Instance.new("Frame")
	o.Name = name
	o.BackgroundColor3 = C(tint)
	o.BorderSizePixel = 0
	o.Parent = parent
	if r then
		Instance.new("UICorner", o).CornerRadius = UDim.new(0, r)
	end
	return o
end
local function label(parent, name, value, color, n)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Text = value
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.TextWrapped = true
	l.TextColor3 = C(color)
	l.Font = Enum.Font.GothamBold
	Instance.new("UITextSizeConstraint", l).MaxTextSize = n
	l.Parent = parent
	return l
end
local function btn(parent, name, text, tint, fn)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = C(tint)
	b.BorderSizePixel = 0
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	local l = label(b, "Caption", text, "FFFFFF", 16)
	l.Position = S(0.035, 0.05)
	l.Size = S(0.93, 0.90)
	b.Activated:Connect(fn)
	return b, l
end
local function invoke(channel, ...)
	local remote = Rep:FindFirstChild(channel)
	if not remote or not remote:IsA("RemoteFunction") then
		return { ok = false, message = "Сервис загружается" }
	end
	local args = table.pack(...)
	local ok, result = pcall(function()
		return remote:InvokeServer(table.unpack(args, 1, args.n))
	end)
	return if ok and type(result) == "table"
		then result
		else { ok = false, message = "Сервер не ответил" }
end
local odds = { 5, 15, 20, 15, 15, 10, 5, 15 }
local titles = {
	"Скейт",
	"Скорость",
	"Джекпот",
	"Уровень",
	"Касса ×2",
	"Фанат",
	"Магнат",
	"Хиты +1",
}
local colors = { "FC6694", "41D9F9", "85F35F", "FFE363", "3DE8A8", "B598FF", "FFA036", "F780F9" }
local Pot = require(script.Parent.PotionPanel)
local Prism = require(script.Parent.PrismUI)
local function ink(o, n)
	local u = Instance.new("UIStroke", o)
	u.Color = C("15142C")
	u.Thickness = n
	return u
end
local function round(o)
	o.UICorner.CornerRadius = UDim.new(1, 0)
end
local function place(o, x, y, w, h)
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Position = S(x, y)
	o.Size = S(w, h)
	return o
end
local function art(p, id, x, y, w)
	local a = Instance.new("ImageLabel")
	a.Name = "Art"
	a.BackgroundTransparency = 1
	a.ScaleType = Enum.ScaleType.Fit
	a.Image = "rbxthumb://type=Asset&id=" .. id .. "&w=150&h=150"
	a.Parent = p
	Prism.fit(a)
	return place(a, x, y, w, w)
end
local function bold(o, n)
	o.Font = Enum.Font.GothamBlack
	o.UITextSizeConstraint.MaxTextSize = n
	ink(o, math.clamp(n * 0.09, 1.3, 3))
	return o
end
local function lacquer(o, a, b)
	o.BackgroundColor3 = Color3.new(1, 1, 1)
	ink(o, 2.5)
	local g = Instance.new("UIGradient", o)
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C(a):Lerp(Color3.new(1, 1, 1), 0.6)),
		ColorSequenceKeypoint.new(0.14, C(a)),
		ColorSequenceKeypoint.new(0.48, C(a)),
		ColorSequenceKeypoint.new(0.51, C(a):Lerp(C(b), 0.4)),
		ColorSequenceKeypoint.new(0.92, C(b)),
		ColorSequenceKeypoint.new(1, C(b):Lerp(C("121128"), 0.5)),
	})
end
function Controller.Init()
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	if pg:FindFirstChild("FortuneHUD") then
		return
	end
	local hud = pg:WaitForChild("CelebaTycoonHUD")
	local layer = Instance.new("ScreenGui")
	layer.Name = "FortuneHUD"
	layer.DisplayOrder = 37
	layer.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	layer.ResetOnSpawn = false
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.Parent = pg
	local opened, busy, waiting, promptOpen = false, false, false, false
	local state, commerce = {}, {}
	local unread = nil
	local open, close, refresh, tick
	local chip, chipText = btn(layer, "Fortune", "", "17224F", function()
		open()
	end)
	chip.AnchorPoint = Vector2.new(1, 1)
	round(chip)
	ink(chip, 2)
	local mini = art(chip, 115449094226845, 0.5, 0.5, 1.08)
	place(chipText, 0.5, 1.05, 1.35, 0.35)
	chipText.ZIndex = 4
	chipText.BackgroundTransparency = 0
	bold(chipText, 14)
	Instance.new("UICorner", chipText).CornerRadius = UDim.new(0.5, 0)
	local badge = place(box(chip, "ReadyBadge", "FA3159", 14), 0.92, 0.1, 0.36, 0.36)
	ink(badge, 2)
	bold(label(badge, "Bang", "!", "FFFFFF", 17), 17).Size = S(1, 1)
	local overlay = box(layer, "FortuneOverlay", "111037", 0)
	overlay.BackgroundTransparency = 0.45
	overlay.Size = S(1, 1)
	overlay.Visible = false
	overlay.Active = true
	local blur = Instance.new("BlurEffect")
	blur.Size = 10
	blur.Enabled = false
	blur.Parent = workspace.CurrentCamera
	local window = place(box(overlay, "WheelWindow", "FFFFFF", 0), 0.5, 0.5, 1, 1)
	window.BackgroundTransparency = 1
	local title = bold(label(window, "Title", "ВРАЩЕНИЕ КОЛЕСА", "FFFFFF", 35), 35)
	local quit, q = btn(window, "Close", "×", "F43957", function()
		close()
	end)
	round(quit)
	lacquer(quit, "FF647D", "DA143A")
	bold(q, 29)
	local scroll = window
	local board = box(window, "WheelBoard", "FFFFFF", 0)
	board.BackgroundTransparency = 1
	local disc = place(box(board, "Wheel", "3664EF", 1), 0.5, 0.5, 0.947, 0.947)
	round(disc)
	lacquer(disc, "73E7FF", "3546EA")
	local inner = place(box(disc, "Inner", "171748", 1), 0.5, 0.5, 0.936, 0.936)
	round(inner)
	ink(inner, 2).Color = C("F4F7FF")
	local turn = place(box(inner, "Rotor", "111C30", 0), 0.5, 0.5, 0.986, 0.986)
	turn.BackgroundTransparency = 1
	local mid, icons, lamps, words = {}, {}, {}, {}
	for i = 1, 8 do
		mid[i] = (i - 1) * 45
	end
	for k = 0, 159 do
		local index = 1 + math.floor(k / 20)
		local spoke = box(turn, "Strip", colors[index], 0)
		spoke.BackgroundTransparency = 1
		spoke.Size = S(1, 1)
		spoke.Rotation = k * 2.25 - 21.375
		local band = box(spoke, "Pigment", "FFFFFF", 0)
		band.Position = S(0.488, 0)
		band.Size = S(0.024, 0.503)
		Prism.gradient(band, C(colors[index]), C(colors[index]):Lerp(C("FFFFFF"), 0.47), 90)
	end
	for i, a in mid do
		local rad = math.rad(a)
		local split = box(turn, "Divider", "141835", 0)
		split.BackgroundTransparency = 1
		split.Size = S(1, 1)
		split.Rotation = a + 22.5
		local bar = box(split, "Line", "171742", 0)
		bar.Position = S(0.496, -0.005)
		bar.Size = S(0.008, 0.51)
		local stud = place(box(split, "Stud", "FFFFFF", 1), 0.5, -0.012, 0.037, 0.037)
		round(stud)
		ink(stud, 2)
		local item = place(
			box(turn, "Reward" .. i, "FFFFFF", 0),
			0.5 + math.sin(rad) * 0.256,
			0.5 - math.cos(rad) * 0.256,
			0.172,
			0.172
		)
		item.BackgroundTransparency = 1
		icons[i] = item
		local pot = ({ [2] = 1, [5] = 2, [7] = 4, [8] = 3 })[i]
		if pot then
			Pot.Icon(item, pot, 0.5, 0.5, 1, 1)
		elseif i == 1 then
			local deck = place(box(item, "Board", "20173D", 12), 0.5, 0.5, 1.04, 0.45)
			deck.Rotation = -35
			ink(deck, 2)
			place(box(deck, "Deck", "FF6362", 12), 0.5, 0.35, 0.98, 0.69)
			for _, x in { 0.21, 0.79 } do
				local tyre = place(box(deck, "Wheel", "FFF68B", 12), x, 1, 0.2, 0.44)
				round(tyre)
				ink(tyre, 2)
			end
		elseif i == 3 then
			art(item, 126599280576518, 0.5, 0.5, 1)
		elseif i == 4 then
			bold(label(item, "Star", "★", "FFD037", 72), 72).Size = S(1, 1)
			place(bold(label(item, "Xp", "XP", "FFFFFF", 18), 18), 0.5, 0.55, 0.72, 0.4)
		else
			local face = place(box(item, "Fan", "FFCD44", 1), 0.5, 0.45, 0.75, 0.75)
			round(face)
			ink(face, 2)
			place(bold(label(item, "Cool", "★  ★", "231A47", 21), 18), 0.5, 0.43, 0.98, 0.48)
			place(box(item, "Smile", "191139", 7), 0.5, 0.632, 0.28, 0.126)
			place(box(item, "Lip", "FB6290", 5), 0.5, 0.664, 0.16, 0.054)
		end
		local t = place(
			bold(label(turn, "Sector" .. i, titles[i], "FFFFFF", 21), 21),
			0.5 + math.sin(rad) * 0.392,
			0.5 - math.cos(rad) * 0.392,
			0.252,
			0.089
		)
		t.Rotation = a
		words[i] = t
	end
	for k = 1, 32 do
		local r = math.rad(11.25 * k)
		local l =
			place(box(disc, "Light", "FFFFFF", 1), 0.5 + math.sin(r) * 0.484, 0.5 - math.cos(r) * 0.484, 0.015, 0.015)
		round(l)
		lamps[k] = l
	end
	local hub = place(box(disc, "Hub", "FFFFFF", 1), 0.5, 0.5, 0.192, 0.192)
	round(hub)
	lacquer(hub, "70EEFF", "2449C9")
	local star = bold(label(hub, "Star", "★", "FFFFFF", 48), 41)
	star.Size = S(1, 1)
	local pointer = place(box(board, "Pointer", "FFFFFF", 0), 0.5, 0.062, 0.127, 0.15)
	pointer.BackgroundTransparency = 1
	place(bold(label(pointer, "Tip", "▼", "FFFFFF", 52), 49), 0.5, 0.65, 1, 1)
	local ruby = place(box(pointer, "Ruby", "FFFFFF", 1), 0.5, 0.23, 0.69, 0.58)
	round(ruby)
	lacquer(ruby, "FF7970", "D7103D")
	local legend = place(box(window, "Odds", "161637", 18), 0.5, 0.5, 0.94, 0.87)
	legend.ZIndex = 7
	legend.Active = true
	legend.Visible = false
	ink(legend, 3)
	Instance.new("UISizeConstraint", legend).MaxSize = Vector2.new(515, 435)
	local heading = label(legend, "Caption", "ПРИЗЫ  •  ШАНСЫ", "FFE3A0", 21)
	heading.Position = S(0.03, 0.012)
	heading.Size = S(0.82, 0.10)
	place(
		btn(legend, "HideOdds", "×", "DA2147", function()
			legend.Visible = false
		end),
		0.93,
		0.061,
		0.10,
		0.088
	)
	local entries = {}
	for i = 1, 8 do
		local row = box(legend, "Prize" .. i, "26264F", 9)
		row.Position = S(0.025, 0.123 + (i - 1) * 0.108)
		row.Size = S(0.95, 0.098)
		local color = box(row, "Swatch", colors[i], 6)
		color.Position = S(0.022, 0.17)
		color.Size = S(0.043, 0.66)
		local text = label(row, "Title", titles[i], "FFFFFF", 16)
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.Position = S(0.09, 0.045)
		text.Size = S(0.74, 0.91)
		entries[i] = text
		local chance = label(row, "Chance", odds[i] .. "%", "FFE3A0", 17)
		chance.Position = S(0.835, 0.07)
		chance.Size = S(0.155, 0.86)
	end
	local bag, bagLabel = btn(window, "PotionBag", "Зелья", "7145DC", function()
		if not busy and not promptOpen and not legend.Visible then
			Pot.Open()
		end
	end)
	local chances, chanceLabel = btn(window, "Chances", "Шансы", "EFA622", function()
		if not busy and not promptOpen then
			legend.Visible = not legend.Visible
		end
	end)
	lacquer(bag, "DE82FF", "7F39E8")
	lacquer(chances, "FFEE61", "FFA707")
	Pot.Icon(bag, 3, 0.5, 0.38, 0.7, 0.67)
	place(bold(label(chances, "What", "?", "FFFFFF", 42), 40), 0.5, 0.38, 0.87, 0.7)
	for _, v in { bagLabel, chanceLabel } do
		place(bold(v, 15), 0.5, 0.818, 0.98, 0.313)
	end
	local timerLabel = bold(label(window, "Timer", "", "FFFFFF", 16), 16)
	local outcome = place(bold(label(window, "Result", "", "FFFFFF", 19), 19), 0.5, 0.53, 0.9, 0.13)
	outcome.ZIndex = 5
	outcome.BackgroundColor3 = C("282153")
	Instance.new("UICorner", outcome).CornerRadius = UDim.new(0, 17)
	outcome.BackgroundTransparency = 0.025
	ink(outcome, 2).Color = C("FFD753")
	outcome.Visible = false
	local stamp = 0
	outcome:GetPropertyChangedSignal("Text"):Connect(function()
		stamp += 1
		local token = stamp
		outcome.Visible = outcome.Text ~= ""
		task.delay(4, function()
			if stamp == token then
				outcome.Text = ""
			end
		end)
	end)
	local free, freeLabel = btn(scroll, "Free", "БЕСПЛАТНЫЙ ПРОКРУТ", "138460", function()
		if
			busy
			or waiting
			or promptOpen
			or legend.Visible
			or (
				(player:GetAttribute("SpinCredits") or 0) == 0
				and state.LastFreeSpinAt
				and workspace:GetServerTimeNow() - state.LastFreeSpinAt < 18000
			)
		then
			return
		end
		busy = true
		tick()
		task.spawn(function()
			local result = invoke("FortuneWheel", "Free")
			if result.ok and type(result.Results) == "table" then
				if result.LastFreeSpinAt then
					state.LastFreeSpinAt = result.LastFreeSpinAt
				else
					state.LastFreeSpinAt = os.time()
				end
				Controller.Animate(result.Results)
			else
				busy = false
				outcome.Text = result.message or "Попробуй позже"
				refresh()
			end
		end)
	end)
	local confirm = box(window, "ConfirmPaid", "192840", 14)
	confirm.Visible = false
	confirm.ZIndex = 8
	confirm.Active = true
	confirm.Size = S(0.92, 0.33)
	confirm.AnchorPoint = Vector2.new(0.5, 0.5)
	confirm.Position = S(0.5, 0.80)
	local confirmation = label(confirm, "Question", "", "FFEFC9", 18)
	confirmation.Size = S(0.90, 0.55)
	confirmation.Position = S(0.05, 0.04)
	local cancel = btn(confirm, "Cancel", "Отмена", "52617A", function()
		confirm.Visible = false
		legend.Visible = false
		promptOpen = false
	end)
	cancel.Position = S(0.04, 0.67)
	cancel.Size = S(0.44, 0.25)
	local productKey
	local pay, payLabel = btn(confirm, "Confirm", "Подтвердить", "12775D", function()
		if not promptOpen or busy or waiting or not productKey then
			return
		end
		confirm.Visible = false
		legend.Visible = false
		promptOpen = false
		waiting = true
		tick()
		local key = productKey
		task.spawn(function()
			local test = commerce.StudioTest == true and Run:IsStudio()
			local r = invoke("FestivalCommerce", if test then "Test" else "Buy", key)
			if not r.ok then
				waiting = false
				outcome.Text = r.message or "Покупка недоступна"
				refresh()
			else
				if waiting then
					outcome.Text = if test
						then "Ожидаем тестовый приз…"
						else "Ожидаем подтверждение Roblox…"
				end
				task.delay(90, function()
					if waiting and not busy then
						waiting = false
						tick()
					end
				end)
			end
		end)
	end)
	pay.Position = S(0.52, 0.67)
	pay.Size = S(0.44, 0.25)
	local function requestPaid(key, count, price)
		if
			busy
			or waiting
			or promptOpen
			or legend.Visible
			or not commerce.WheelPaidAllowed
			or not (commerce.WheelRealPurchases or (commerce.StudioTest and Run:IsStudio()))
		then
			return
		end
		local test = commerce.StudioTest and Run:IsStudio()
		productKey = key
		promptOpen = true
		confirm.Visible = true
		legend.Visible = false
		confirmation.Text = if test
			then ("STUDIO TEST\n" .. (if count == 1
				then "1 случайный приз"
				else "5 случайных призов") .. ". Тест бесплатный, Robux не списываются.")
			else (
				count
				.. " случайных призов · "
				.. price
				.. " R$\nТочные шансы доступны по кнопке «Шансы». Финальная цена в Roblox."
			)
		payLabel.Text = if test then "Выдать тест" else "Продолжить"
	end
	local p1, l1 = btn(scroll, "Paid1", "1 × 19 R$", "7951BD", function()
		requestPaid("WheelSpin1", 1, 19)
	end)
	local p5, l5 = btn(scroll, "Paid5", "5 × 79 R$", "7951BD", function()
		requestPaid("WheelSpin5", 5, 79)
	end)
	lacquer(free, "48CEFF", "1868EB")
	lacquer(p1, "89FA49", "12B643")
	lacquer(p5, "FF7BEB", "BE1FEB")
	for _, v in { freeLabel, l1, l5 } do
		bold(v, 19)
		v.TextScaled = false
		v.TextWrapped = false
		v.TextSize = 17
	end
	local function at(node, x, y, w, h)
		node.Position = O(x, y)
		node.Size = O(w, h)
	end
	local function layout()
		local w, h = layer.AbsoluteSize.X, layer.AbsoluteSize.Y
		local short = h < 450
		local side = math.clamp(math.min(w / 8, h * 0.134), 42, 86)
		local head = if short then 32 else 53
		local foot = if short then 69 else 97
		local d = math.max(106, math.min(624, h - head - foot, w - side * 1.52 - 12))
		local ww = math.min(w - 8, math.max(680, d + side * 2))
		local hh = d + head + foot
		window.Size = O(ww, hh)
		local x = math.min((ww - d) / 2, ww - d - side - 8)
		at(board, x, head, d, d)
		outcome.Size = O(math.min(ww * 0.88, d + 12), math.max(hh * 0.14, 66))
		outcome.Position = O(x + d / 2, head + 0.54 * d)
		at(quit, ww - side * 0.67 - 7, 1, math.min(head - 1, 46), math.min(head - 1, 46))
		at(title, ww * 0.055, 0, ww * 0.81, head - 3)
		local sx = math.min(ww - side - 3, x + d + 3)
		at(chances, sx, head + d * 0.5 - side - 6, side, side)
		at(bag, sx, head + d * 0.5 + 6, side, side)
		local bw = math.floor((ww - 28) / 3)
		at(timerLabel, 0, d + head - 2, ww, if short then 21 else 27)
		for i, node in { free, p1, p5 } do
			at(
				node,
				6 + (i - 1) * (bw + 8),
				d + head + (if short then 21 else 29),
				bw,
				foot - (if short then 27 else 39)
			)
		end
		local mobile = Input.TouchEnabled or w < 650
		chip.Size = if mobile then O(54, 54) else O(64, 64)
		chip.Position = UDim2.new(1, if mobile then -99 else -34, 1, if mobile then -122 else -79)
		for _, v in words do
			v.UIStroke.Thickness = math.clamp(d / 265, 1, 2.1)
		end
	end
	layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Input:GetPropertyChangedSignal("TouchEnabled"):Connect(layout)
	local function countdown()
		if type(state.LastFreeSpinAt) ~= "number" then
			return nil
		end
		return math.clamp(math.ceil(state.LastFreeSpinAt + 18000 - workspace:GetServerTimeNow()), 0, 18000)
	end
	local function clock(n)
		return string.format("%d:%02d:%02d", math.floor(n / 3600), math.floor(n % 3600 / 60), n % 60)
	end
	tick = function()
		local left = countdown()
		local count = (player:GetAttribute("SpinCredits") or 0) + (if left == 0 then 1 else 0)
		bagLabel.Text = "Зелья (" .. (player:GetAttribute("PotionCount") or 0) .. ")"
		badge.Visible = count > 0
		chipText.Text = if count > 0 then "КРУТИ!" elseif left then clock(left) else "…"
		chipText.BackgroundColor3 = C(if count > 0 then "15BD66" else "283468")
		timerLabel.Text = if not left
			then "Загрузка…"
			elseif left == 0 then "Бесплатное вращение готово!"
			else "До бесплатного: " .. clock(left)
		free.Interactable = count > 0 and not busy and not waiting
		freeLabel.Text = if busy then "Крутим!" else "Вращение! (" .. count .. ")"
		local paid = commerce.WheelPaidAllowed == true
			and (commerce.WheelRealPurchases == true or (commerce.StudioTest == true and Run:IsStudio()))
		for _, button in { p1, p5 } do
			button.Interactable = paid and not busy and not waiting
		end
		local prefix = if commerce.StudioTest then "Тест: " else ""
		l1.Text = if paid then prefix .. "1 вращение • 19 R$" else "1 • недоступно"
		l5.Text = if paid then prefix .. "5 вращений • 79 R$" else "5 • недоступно"
		for i, v in { freeLabel, l1, l5 } do
			local w = v.AbsoluteSize.X
			if w < 177 and i > 1 and paid then
				v.Text = prefix .. (if i == 2 then "1 • 19 R$" else "5 • 79 R$")
			end
			local n = 19
			while
				n > 10 and game:GetService("TextService"):GetTextSize(v.Text, n, v.Font, Vector2.new(999, 99)).X > w - 3
			do
				n -= 1
			end
			v.TextSize = n
			v.UIStroke.Thickness = math.max(1, n / 10)
		end
	end
	local function orient()
		for i, v in words do
			local angle = (mid[i] + turn.Rotation) % 360
			v.Rotation = mid[i] + (if angle > 90 and angle < 270 then 180 else 0)
			icons[i].Rotation = -turn.Rotation
		end
	end
	orient()
	turn:GetPropertyChangedSignal("Rotation"):Connect(orient)
	local frame = 0
	Run.Heartbeat:Connect(function(dt)
		frame += dt
		if frame < 0.045 then
			return
		end
		frame = 0
		local now = os.clock()
		if not Gui.ReducedMotionEnabled then
			if chip.Visible then
				mini.Rotation = if badge.Visible then math.sin(now * 2) * 12 else 0
				badge.Size = S(0.355 + 0.03 * math.sin(now * 5), 0.355 + 0.03 * math.sin(now * 5))
			end
			if opened then
				for j, v in lamps do
					v.BackgroundColor3 = if (j + math.floor(now * 5)) % 4 < 2 then C("FFF476") else C("FFFFFF")
				end
			end
		end
	end)
	local fetching = false
	refresh = function()
		if fetching then
			return
		end
		fetching = true
		task.spawn(function()
			local r = invoke("FortuneWheel", "State")
			if r.ok then
				state = r
				for i, sector in (r.Sectors or {}) do
					if entries[i] and sector.Name then
						entries[i].Text = tostring(sector.Name)
						entries[i].Parent.Chance.Text = tostring(sector.Odds) .. "%"
						if i == 3 or i == 4 or i == 1 or i == 6 then
							words[i].Text = sector.Name:match("%+%$[%d.,%a]+") or titles[i]
						end
					end
				end
			end
			if opened then
				local c = invoke("FestivalCommerce", "State")
				commerce = c.state or {}
			end
			fetching = false
			tick()
		end)
	end
	function Controller.Animate(results)
		if type(results) ~= "table" or #results == 0 then
			busy = false
			waiting = false
			tick()
			return
		end
		busy = true
		waiting = false
		legend.Visible = false
		tick()
		task.spawn(function()
			local names = {}
			local total = #results
			for _, result in results do
				local index = math.clamp(tonumber(result.Index) or 1, 1, 8)
				if not opened then
					break
				end
				local target = (360 - mid[index]) % 360
				local start = turn.Rotation % 360
				turn.Rotation = start
				local finish = start + (target - start) % 360 + 360 * (if total > 1 then 2 else 4)
				local reduced = Gui.ReducedMotionEnabled
				local tween = Tween:Create(
					turn,
					TweenInfo.new(
						if reduced then 0.15 elseif total > 1 then 1.65 else 3.4,
						Enum.EasingStyle.Quint,
						Enum.EasingDirection.Out
					),
					{ Rotation = finish }
				)
				outcome.Text = ""
				local nextSound, previous = 0, -1
				local connection = Run.RenderStepped:Connect(function()
					local slice = math.floor((turn.Rotation + 22.5) / 45)
					if slice ~= previous and os.clock() > nextSound and not reduced then
						previous = slice
						pointer.Rotation = -15
						Tween:Create(pointer, TweenInfo.new(0.11), { Rotation = 0 }):Play()
						nextSound = os.clock() + 0.08
						Audio.PlaySfx("UiClick")
					end
				end)
				tween:Play()
				tween.Completed:Wait()
				connection:Disconnect()
				table.insert(names, tostring(result.Text or titles[index]))
				Audio.PlaySfx("UiClick")
				outcome.Text = "★ ТЫ ВЫИГРАЛ: " .. names[#names]
				if total > 1 then
					task.wait(0.36)
				end
			end
			if #names > 1 then
				outcome.Text = "ТВОИ ПРИЗЫ: " .. table.concat(names, "  •  ")
			end
			busy = false
			refresh()
			tick()
		end)
	end
	local function blocked()
		local tablet = hud:FindFirstChild("CelebaTablet")
		return (tablet and tablet:IsA("GuiObject") and tablet.Visible)
			or hud:GetAttribute("FocusMenu") == true
			or pg:GetAttribute("FestivalModal") == true
			or Concert.IsActive()
	end
	close = function()
		if not opened or busy then
			return
		end
		opened = false
		confirm.Visible = false
		legend.Visible = false
		promptOpen = false
		overlay.Visible = false
		blur.Enabled = false
		pg:SetAttribute("FestivalModal", false)
	end
	open = function()
		if opened or blocked() then
			return
		end
		opened = true
		overlay.Visible = true
		blur.Enabled = not Gui.ReducedMotionEnabled
		pg:SetAttribute("FestivalModal", true)
		legend.Visible = false
		outcome.Text = unread or ""
		unread = nil
		commerce = {}
		refresh()
		tick()
	end
	Prompts.PromptTriggered:Connect(function(prompt, who)
		if who == player then
			if prompt.Name == "FortunePrompt" then
				open()
			elseif prompt.Name == "VendorPrompt" and not blocked() then
				require(script.Parent.FestivalPanels).Quick("Skateboard")
			end
		end
	end)
	Input.InputBegan:Connect(function(i, processed)
		if not processed and i.KeyCode == Enum.KeyCode.Escape then
			close()
		end
	end)
	game:GetService("MarketplaceService").PromptProductPurchaseFinished:Connect(function(uid, _, bought)
		if uid == player.UserId and waiting and not bought then
			waiting = false
			outcome.Text = "Покупка отменена"
			tick()
		end
	end)
	task.spawn(function()
		local event = Rep:WaitForChild("FortuneResult", 20)
		if event and event:IsA("RemoteEvent") then
			event.OnClientEvent:Connect(function(results)
				if opened then
					Controller.Animate(results)
				else
					waiting = false
					local names = {}
					for _, r in results do
						table.insert(names, tostring(r.Text or ""))
					end
					unread = table.concat(names, " • ")
					refresh()
				end
			end)
		end
	end)
	layout()
	tick()
	refresh()
	task.spawn(function()
		local last = 0
		while layer.Parent do
			chip.Visible = not opened and not blocked() and os.clock()>=(tonumber(player:GetAttribute("HUDNoticeUntil")) or 0)
			if os.clock() - last >= 1 then
				tick()
				last = os.clock()
			end
			if countdown() == nil then
				refresh()
			end
			task.wait(0.25)
		end
	end)
end
return Controller
