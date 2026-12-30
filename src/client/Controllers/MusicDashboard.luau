--!nonstrict
-- Streaming metrics come from the server. Chart samples are local to the current session.
local CelebConfig = require(game:GetService("ReplicatedStorage").Shared.Config.CelebConfig)
type Options = {
	scroll: ScrollingFrame,
	tr: (string, string) -> string,
	fmt: (number, number?) -> string,
	get: () -> any,
	getSelected: () -> string?,
	setSelected: (string) -> (),
	artists: { CelebConfig.CelebDef },
	byId: { [string]: CelebConfig.CelebDef },
	name: (CelebConfig.CelebDef) -> string,
	portrait: (Instance, string, UDim2, Color3, number) -> (ViewportFrame, Model?),
	narrow: boolean,
	columns: number,
	portraitsOnly: boolean,
	samples: { { T: number, P: number } },
	buy: (string, number) -> (),
	onStudio: () -> (),
}
local Dashboard = {}
local TRACKS= CelebConfig.TracksPerArtist or CelebConfig.MaxTracksPerCeleb or 5
local function hex(s)
	return Color3.fromHex(s)
end
local C = {
	card = hex("20293D"),
	line = hex("33415C"),
	ink = hex("E8EEF8"),
	muted = hex("94A3B8"),
	dark = hex("152132"),
	darkLine = hex("374759"),
	softLight = hex("BBCBDA"),
	white = hex("F4F7FA"),
	green = hex("10B981"),
	vivid = hex("47D88D"),
	soft = hex("193F40"),
	chip = hex("2A354E"),
}
local function round(g, r)
	local x = Instance.new("UICorner")
	x.CornerRadius = UDim.new(0, r)
	x.Parent = g
end
local function frame(p, n, w, h, x, y, color, r)
	local o = Instance.new("Frame")
	o.Name = n
	o.Size = w
	o.Position = UDim2.fromOffset(x, y)
	o.BorderSizePixel = 0
	if color then
		o.BackgroundColor3 = color
	else
		o.BackgroundTransparency = 1
	end
	if r then
		round(o, r)
	end
	o.Parent = p
	return o
end
local function border(o, c)
	local s = Instance.new("UIStroke")
	s.Color = c or C.line
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end
local function label(p, name, value, x, y, w, h, sz, c, bold)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Position = UDim2.fromOffset(x, y)
	t.Size = w
	t.BackgroundTransparency = 1
	t.Text = value
	t.TextColor3 = c or C.ink
	t.TextSize = sz
	t.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = p
	return t
end
local function button(p, name, value, w, x, y, click)
	local t = Instance.new("TextButton")
	t.Name = name
	t.Text = value
	t.Size = w
	t.Position = UDim2.fromOffset(x, y)
	t.BackgroundColor3 = C.soft
	t.TextColor3 = C.green
	t.Font = Enum.Font.GothamBold
	t.TextSize = 12
	t.BorderSizePixel = 0
	round(t, 9)
	t.Activated:Connect(click)
	t.Parent = p
	return t
end
local function graph(p, fmt, tr)
	local host = frame(p, "PlotArea", UDim2.new(1, -36, 0, 84), 0, 18, 104)
	local body = frame(host, "MeasuredPoints", UDim2.new(1, -42, 1, -17), 0, 0, 0)
	body.ClipsDescendants = true
	local annotation =
		label(host, "Waiting", "", 0, 15, UDim2.new(1, 0, 0, 34), 34, 11, C.softLight, false)
	annotation.TextWrapped = true
	local lastKey = ""
	local function render(samples)
		local hash = ""
		for _, s in samples do
			hash ..= tostring(s.T) .. ":" .. tostring(s.P) .. ";"
		end
		if hash == lastKey then
			return
		end
		lastKey = hash
		body:ClearAllChildren()
		for _, v in host:GetChildren() do
			if v.Name == "Tick" then
				v:Destroy()
			end
		end
		local data = {}
		for i = 2, #samples do
			local a, z = samples[i - 1], samples[i]
			local dt = z.T - a.T
			if dt >= 12 and dt <= 60 and z.P >= a.P then
				table.insert(data, { T = z.T, V = (z.P - a.P) * 60 / dt })
			end
		end
		annotation.Visible = #data == 0
		if #data == 0 then
			return
		end
		local maximum = 1
		for _, d in data do
			maximum = math.max(maximum, d.V)
		end
		for i = 0, 2 do
			local tick = label(
				host,
				"Tick",
				fmt(maximum * (1 - i / 2)),
				0,
				0,
				UDim2.fromOffset(40, 13),
				13,
				10,
				C.softLight,
				false
			)
			tick.Position = UDim2.new(1, -39, i * 0.39, 0)
			tick.TextXAlignment = Enum.TextXAlignment.Right
			local line = frame(body, "Grid", UDim2.new(1, 0, 0, 1), 0, 0, 0, C.darkLine)
			line.Position = UDim2.fromScale(0, 0.12 + i * 0.38)
		end
		local function chartPoint(i, v)
			local pos = if #data == 1 then 0.50 else 0.035 + ((i - 1) / (#data - 1)) * 0.93
			return pos, 0.89 - v / maximum * 0.73
		end
		local function draw()
			for _, old in body:GetChildren() do
				if old.Name ~= "Grid" then
					old:Destroy()
				end
			end
			local w, h = body.AbsoluteSize.X, body.AbsoluteSize.Y
			if w < 10 or h < 10 then
				return
			end
			for i, d in data do
				local x, y = chartPoint(i, d.V)
				local fill = frame(
					body,
					"SampleColumn",
					UDim2.new(math.min(0.046, 0.45 / #data), 0, 0.89 - y, 0),
					0,
					0,
					0,
					C.vivid,
					2
				)
				fill.AnchorPoint = Vector2.new(0.5, 0)
				fill.Position = UDim2.fromScale(x, y)
				fill.BackgroundTransparency = 0.77
				if i > 1 and d.T - data[i - 1].T <= 60 then
					local px, py = chartPoint(i - 1, data[i - 1].V)
					local dx, dy = (x - px) * w, (y - py) * h
					local rail = frame(
						body,
						"Series",
						UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 2),
						0,
						0,
						0,
						C.vivid,
						1
					)
					rail.AnchorPoint = Vector2.new(0.5, 0.5)
					rail.Position = UDim2.fromScale((x + px) * 0.5, (y + py) * 0.5)
					rail.Rotation = math.deg(math.atan2(dy, dx))
					rail.ZIndex = 2
				end
				local dot = frame(body, "Point", UDim2.fromOffset(6, 6), 0, 0, 0, C.vivid, 3)
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Position = UDim2.fromScale(x, y)
				dot.ZIndex = 3
			end
		end
		draw()
		task.defer(function()
			if body.Parent and lastKey == hash then
				draw()
			end
		end)
		local t = label(
			host,
			"Tick",
			tr("Начало окна", "Window start"),
			0,
			69,
			UDim2.fromScale(0.5, 0.17),
			15,
			9,
			C.softLight,
			false
		)
		t.TextXAlignment = Enum.TextXAlignment.Left
		local right = label(
			host,
			"Tick",
			tr("Последний замер", "Latest sample"),
			0,
			69,
			UDim2.fromScale(0.50, 0.17),
			15,
			9,
			C.softLight,
			false
		)
		right.Position = UDim2.new(0.5, -42, 0, 69)
		right.TextXAlignment = Enum.TextXAlignment.Right
	end
	annotation.Text = tr(
		"График появится после первых замеров",
		"The chart appears after the first samples"
	)
	return render
end

function Dashboard.mount(o: Options)
	local scroll, tr, fmt = o.scroll, o.tr, o.fmt
	local state = o.get()
	local money = function(n)
		if n >= 1000 then
			return "$" .. fmt(n)
		end
		return string.format("$%.2f", n):gsub("%.?0+$", "")
	end
	local rate = function(n)
		return "+" .. money(n) .. tr("/с", "/s")
	end
	local function panel(p, name, size, x, y)
		local g = frame(p, name, size, 0, x, y, C.card, 17)
		border(g)
		return g
	end
	local function moneyTotal(a)
		local v = 0
		for _, song in a.Tracks do
			if song.Status == "Live" then
				v += song.Earned or 0
			end
		end
		return v
	end
	local updates = {}
	local function watch(f)
		table.insert(updates, f)
	end
	if not o.portraitsOnly then
		local top = frame(scroll, "Overview", UDim2.new(1, -5, 0, o.narrow and 482 or 240), 0, 0, 0)
		top.LayoutOrder = 1
		local half = if o.narrow then UDim2.new(1, 0, 0, 234) else UDim2.new(0.52, -6, 0, 234)
		local kpi = frame(top, "StreamingSummary", half, 0, 0, 0, C.dark, 17)
		label(
			kpi,
			"Heading",
			tr("ОБЩАЯ СТАТИСТИКА", "STREAMING OVERVIEW"),
			18,
			10,
			UDim2.new(1, -36, 0, 19),
			19,
			11,
			C.softLight,
			true
		)
		local plays = label(
			kpi,
			"LifetimePlays",
			"",
			18,
			32,
			UDim2.new(0.50, -14, 0, 32),
			32,
			26,
			C.white,
			true
		)
		local royalties =
			label(kpi, "Rate", "", 0, 32, UDim2.new(0.46, 0, 0, 32), 32, 23, C.vivid, true)
		royalties.Position = UDim2.new(0.54, 0, 0, 32)
		label(
			kpi,
			"LifetimeCaption",
			tr("Прослушиваний / час", "Plays / hour"),
			18,
			64,
			UDim2.new(0.51, -15, 0, 17),
			17,
			10,
			C.softLight,
			false
		)
		local rateNote = label(
			kpi,
			"RateCaption",
			tr("Текущие роялти", "Current royalties"),
			0,
			64,
			UDim2.new(0.44, 0, 0, 17),
			17,
			10,
			C.softLight,
			false
		)
		rateNote.Position = UDim2.new(0.54, 0, 0, 64)
		label(
			kpi,
			"GraphCaption",
			tr("СТРИМЫ / МИН · ПОСЛЕДНИЕ 5 МИН", "PLAYS / MIN · LAST 5 MIN"),
			18,
			84,
			UDim2.new(1, -36, 0, 16),
			16,
			9,
			C.softLight,
			true
		)
		local chart = graph(kpi, fmt, tr)
		local foot =
			label(kpi, "Footnote", "", 18, 185, UDim2.new(1, -36, 0, 37), 37, 10, C.white, false)
		foot.TextWrapped = true
		watch(function(s)
			local m = s.Music
			plays.Text = fmt(m.PlaysPerHour or 0)
			royalties.Text = rate(m.Rate)
			foot.Text = tr("Треки: ", "Tracks: ")
				.. m.Count
				.. "/" .. (#o.artists*TRACKS)
				.. "  •  "
				.. tr("Слушатели: ", "Listeners: ")
				.. fmt(m.Fans)
				.. "  •  "
				.. tr("Роялти: ", "Royalties: ")
				.. string.format("×%.2f", m.RoyaltyMultiplier or 1)
			local samples = o.samples
			local n = #samples
			local caption = kpi:FindFirstChild("LifetimeCaption")
			if caption and caption:IsA("TextLabel") then
				local change = ""
				if n >= 3 then
					local a, b, c = samples[n - 2], samples[n - 1], samples[n]
					local prior = (b.P - a.P) / math.max(1, b.T - a.T)
					local recent = (c.P - b.P) / math.max(1, c.T - b.T)
					if prior > 0 then
						change = string.format("  %+d%%", math.round((recent / prior - 1) * 100))
					end
				end
				caption.Text = tr("Прослушиваний / час", "Plays / hour") .. change
			end
			chart(o.samples)
		end)
		local upgrades = panel(
			top,
			"StreamingUpgrades",
			if o.narrow then UDim2.new(1, 0, 0, 234) else UDim2.new(0.48, -6, 0, 234),
			0,
			0,
			0
		)
		upgrades.Position = if o.narrow then UDim2.fromOffset(0, 244) else UDim2.new(0.52, 6, 0, 0)
		label(
			upgrades,
			"Heading",
			tr("ПРОКАЧКА СПОТИКАЙФА", "PLATFORM UPGRADES"),
			16,
			10,
			UDim2.new(1, -32, 0, 22),
			22,
			11,
			C.muted,
			true
		)
		local names = {
			Recommendations = {
				tr("Алгоритм волна", "Wave algorithm"),
				tr("Прослушивания", "Plays"),
			},
			Monetization = {
				tr("Топ-плейлисты", "Top playlists"),
				tr("Роялти", "Royalties"),
			},
			Marketing = {
				tr("Баннер главной", "Home banner"),
				tr("Слушатели и редкие фанаты", "Listeners and rare fans"),
			},
		}
		for i, u in state.Music.Upgrades do
			local key = u.Key
			local copy = names[key]
			if not copy then
				continue
			end
			local y = 36 + (i - 1) * 59
			local item = frame(upgrades, key, UDim2.new(1, -32, 0, 44), 0, 16, y)
			local title =
				label(item, "Title", "", 0, 0, UDim2.new(1, -83, 0, 18), 18, 13, C.ink, true)
			local note =
				label(item, "Benefit", "", 0, 18, UDim2.new(1, -83, 0, 15), 15, 10, C.muted, false)
			local bar = frame(item, "LevelBar", UDim2.new(1, -84, 0, 4), 0, 0, 35, C.chip, 2)
			local fill = frame(bar, "Fill", UDim2.fromScale(0, 1), 0, 0, 0, C.green, 2)
			local b = button(item, "Buy", "", UDim2.fromOffset(76, 34), 0, 1, function()
				local current = o.get()
				local v = current.Music.Upgrades[i]
				if v and v.Key == key and v.Cost and current.Cash >= v.Cost then
					o.buy(key, v.Level + 1)
				end
			end)
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = UDim2.new(1, 0, 0, 2)
			watch(function(s)
				local v = s.Music.Upgrades[i]
				if not v then
					return
				end
				title.Text = copy[1] .. "  " .. "Lv." .. v.Level
				note.Text = copy[2]
					.. "  +"
					.. v.Current
					.. "%"
					.. (if v.Cost then " → +" .. v.Next .. "%" else "")
				fill.Size = UDim2.fromScale(v.Level / 5, 1)
				local enough = v.Cost ~= nil and s.Cash >= v.Cost
				b.Text = if v.Cost then "$" .. fmt(v.Cost) else tr("МАКС", "MAX")
				b.Interactable = enough
				b.BackgroundColor3 = if enough then C.green else C.chip
				b.TextColor3 = if enough then C.white else C.muted
			end)
		end
	end
	local perRow = o.columns
	local block = panel(
		scroll,
		"ArtistAnalytics",
		UDim2.new(1, -5, 0, 46 + math.ceil(#o.artists / perRow) * 157),
		0,
		0,
		0
	)
	block.LayoutOrder = 2
	label(
		block,
		"Heading",
		tr("СТАТИСТИКА ПО АРТИСТАМ", "ARTIST ANALYTICS"),
		14,
		9,
		UDim2.new(1, -28, 0, 19),
		19,
		11,
		C.muted,
		true
	)
	local active = function()
		return o.getSelected()
	end
	local detail =
		panel(scroll, "ArtistDetail", UDim2.new(1, -5, 0, if o.narrow then 192 else 120), 0, 0, 0)
	detail.LayoutOrder = if o.portraitsOnly then 1 else 3
	local title = label(detail, "Artist", "", 14, 8, UDim2.new(1, -27, 0, 24), 24, 17, C.ink, true)
	local values = label(
		detail,
		"ArtistNumbers",
		"",
		14,
		38,
		UDim2.new(1, -28, 0, if o.narrow then 91 else 30),
		30,
		12,
		C.muted,
		false
	)
	values.TextWrapped = true
	local more = button(
		detail,
		"OpenStudio",
		tr("Открыть студию", "Open studio"),
		UDim2.fromOffset(134, 32),
		14,
		if o.narrow then 142 else 75,
		o.onStudio
	)
	for index, def in o.artists do
		local id = def.Id
		local x = (index - 1) % perRow
		local y = math.floor((index - 1) / perRow)
		local card = panel(
			block,
			"Artist_" .. id,
			UDim2.new(1 / perRow, -(14 + 8 * (perRow - 1)) / perRow, 0, 148),
			0,
			0,
			0
		)
		card.Position = UDim2.new(x / perRow, 7 + (x * (8 - 14) / perRow), 0, 35 + y * 157)
		local edge = card:FindFirstChildOfClass("UIStroke")
		local port, model = o.portrait(card, id, UDim2.new(1, -14, 0, 78), C.chip, 9)
		port.Position = UDim2.fromOffset(7, 7)
		local artistName = o.name(def)
		if not model then
			local fallback = port:FindFirstChildWhichIsA("TextLabel")
			if fallback then
				fallback.Text = if id == "twelve_twelve"
					then "12:12"
					else string.upper(string.sub(id, 1, 2))
			end
		end
		label(card, "Name", artistName, 8, 88, UDim2.new(1, -16, 0, 18), 18, 12, C.ink, true)
		local plays =
			label(card, "Plays", "", 8, 107, UDim2.new(1, -16, 0, 16), 16, 10, C.muted, false)
		local r =
			label(card, "Royalties", "", 8, 125, UDim2.new(1, -16, 0, 17), 17, 11, C.green, true)
		local lock =
			require(game:GetService("ReplicatedStorage").Shared.Systems.Placement).icon(card,"Lock",UDim2.fromOffset(4,4),UDim2.fromOffset(23,23),nil)
		local bars: { Frame } = {}
		for i = 1, 4 do
			local bar = frame(card, "Equalizer" .. i, UDim2.fromOffset(2, 4), 0, 0, 0, C.green, 1)
			bar.AnchorPoint, bar.Position =
				Vector2.new(1, 1), UDim2.new(1, -8 - (4 - i) * 4, 0, 123)
			bars[i] = bar
		end
		task.spawn(function()
			while card.Parent do
				local enabled = card:GetAttribute("Equalizer") == true
				for i, bar in bars do
					bar.Size = UDim2.fromOffset(
						2,
						if enabled
							then 3 + math.floor(math.abs(math.sin(os.clock() * 6 + i * 1.6)) * 8)
							else 2
					)
					bar.BackgroundTransparency = if enabled then 0 else 0.7
				end
				task.wait(0.13)
			end
		end)
		local hit = Instance.new("TextButton")
		hit.Name = "SelectArtist"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 5
		hit.Parent = card
		hit.Active = true
		hit.Activated:Connect(function()
			o.setSelected(id)
			local s = o.get()
			for _, draw in updates do
				draw(s)
			end
			if not o.portraitsOnly then
				task.defer(function()
					if detail.Parent then
						scroll.CanvasPosition = Vector2.new(
							0,
							detail.AbsolutePosition.Y
								- scroll.AbsolutePosition.Y
								+ scroll.CanvasPosition.Y
								- 7
						)
					end
				end)
			end
		end)
		watch(function(s)
			local a = s.Music.Artists[id]
			local artist = s.OwnedCelebs[id]
			lock.Visible = artist == nil
			card:SetAttribute(
				"Equalizer",
				artist ~= nil and (artist.State == "OnStage" or a ~= nil and a.Rate > 0)
			)
			plays.Text = if a
				then fmt(a.Plays) .. tr(" просл.", " plays")
				else tr("Нет контракта", "Not signed")
			r.Text = if a
				then rate(a.Rate)
				else tr("Статистика закрыта", "Stats locked")
			r.TextColor3 = if a then C.green else C.muted
			edge.Color = if active() == id then C.green else C.line
			edge.Thickness = if active() == id then 1.6 else 1
			card.BackgroundColor3 = if active() == id then hex("ECF7F1") else C.card
		end)
	end
	watch(function(s)
		local id = active()
		detail.Visible = id ~= nil
		if not id then
			return
		end
		local def = o.byId[id]
		local a = s.Music.Artists[id]
		local d = s.OwnedCelebs[id]
		title.Text = if def then o.name(def) else ""
		more.Visible = a ~= nil
		values.Text = if a
			then fmt(a.Plays) .. tr(" прослушиваний", " plays") .. "   •   " .. rate(
				a.Rate
			) .. "   •   " .. tr("Начислено: ", "Earned: ") .. money(moneyTotal(a)) .. "   •   " .. fmt(
				a.Count
			) .. "/"..TRACKS .. tr(" релизов", " releases") .. "   •   " .. fmt(
				d and d.Listeners or 0
			) .. tr(" слушателей", " listeners")
			else tr(
				"Подпиши артиста, чтобы открыть его статистику.",
				"Sign this artist to unlock their statistics."
			)
	end)
	return function()
		local s = o.get()
		for _, write in updates do
			write(s)
		end
	end
end

return Dashboard
