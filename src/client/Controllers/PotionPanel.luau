--!strict
local P = {}
local pl = game.Players.LocalPlayer
local S, C = UDim2.fromScale, Color3.fromHex
local defs = {
	{ "Speed", "Скорость", "Бег +50% • 20 мин", "40CEFF", 116422376395639, "Speed" },
	{ "Cash2x", "Касса ×2", "Шоу и стримы • 20 мин", "4FF59F", 70441920104021, "Cash" },
	{
		"Streams2x",
		"Хиты ×2",
		"Прослушивания и запись • 20 мин",
		"DA8BFF",
		123907306721945,
		"Streams",
	},
	{
		"MegaAll2x",
		"Эликсир Магната",
		"Деньги, хиты, XP и бег ×2 • 30 мин",
		"FFC43E",
		106867584126378,
		"All",
	},
}
function P.Icon(parent: any, i: number, x: number, y: number, w: number, h: number)
	local a = Instance.new("ImageLabel")
	a.Name = defs[i][1]
	a.BackgroundTransparency = 1
	a.ScaleType = Enum.ScaleType.Fit
	a.Image = "rbxthumb://type=Asset&id=" .. defs[i][5] .. "&w=150&h=150"
	a.AnchorPoint = Vector2.new(0.5, 0.5)
	a.Position = S(x, y)
	a.Size = S(w, h)
	local fit = Instance.new("UIAspectRatioConstraint", a)
	fit.AspectType = Enum.AspectType.FitWithinMaxSize
	fit.AspectRatio = 1
	a.Parent = parent
	return a
end
local function node(
	parent: any,
	kind: string,
	x: number,
	y: number,
	w: number,
	h: number,
	tint: string?,
	txt: string?,
	font: number?,
	ink: string?
): any
	local b: any = Instance.new(kind)
	b.Position = S(x, y)
	b.Size = S(w, h)
	b.BorderSizePixel = 0
	if tint then
		b.BackgroundColor3 = C(tint)
		Instance.new("UICorner", b).CornerRadius = UDim.new(0.18, 0)
	else
		b.BackgroundTransparency = 1
	end
	if txt then
		b.Text = txt
		b.Font = Enum.Font.GothamBlack
		b.TextScaled = true
		b.TextColor3 = C(ink or "FFFFFF")
		Instance.new("UITextSizeConstraint", b).MaxTextSize = font or 20
	end
	b.Parent = parent
	return b
end
function P.Open()
	local pg = pl:WaitForChild("PlayerGui")
	if pg:FindFirstChild("Elixirs") then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Elixirs"
	g.ResetOnSpawn = false
	g.DisplayOrder = 220
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = pg
	local bg = node(g, "TextButton", 0, 0, 1, 1, "080C20", "")
	bg.BackgroundTransparency = 0.28
	bg.AutoButtonColor = false
	bg.UICorner:Destroy()
	local win = node(bg, "Frame", 0.5, 0.5, 0.95, 0.94, "151732")
	win.Active = true
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.UICorner.CornerRadius = UDim.new(0, 22)
	Instance.new("UISizeConstraint", win).MaxSize = Vector2.new(650, 495)
	local edge = Instance.new("UIStroke", win)
	edge.Thickness = 2
	edge.Color = C("BC96FF")
	node(win, "TextLabel", 0.04, 0.02, 0.72, 0.10, nil, "МОИ ЗЕЛЬЯ", 27).TextXAlignment =
		Enum.TextXAlignment.Left
	local quit = node(win, "TextButton", 0.865, 0.018, 0.11, 0.105, "EA376A", "×", 29)
	quit.Name = "CloseBag"
	quit.Activated:Connect(function()
		g:Destroy()
	end)
	local info = node(
		win,
		"TextLabel",
		0.03,
		0.906,
		0.94,
		0.068,
		nil,
		"Повторное зелье продлевает эффект",
		16,
		"CEC3FF"
	)
	local busy = false
	for i, d in defs do
		local bar = node(win, "Frame", 0.032, 0.14 + (i - 1) * 0.19, 0.936, 0.175, "FFFFFF")
		local grad = Instance.new("UIGradient", bar)
		grad.Color = ColorSequence.new(C(d[4]):Lerp(C("171D37"), 0.58), C("292546"))
		P.Icon(bar, i, 0.082, 0.5, 0.155, 0.98)
		node(bar, "TextLabel", 0.17, 0.07, 0.50, 0.40, nil, d[2], 21, d[4]).TextXAlignment = Enum.TextXAlignment.Left
		node(bar, "TextLabel", 0.17, 0.5, 0.50, 0.38, nil, d[3], 15).TextXAlignment = Enum.TextXAlignment.Left
		local n = node(bar, "TextLabel", 0.67, 0.2, 0.1, 0.6, nil, "×0", 20)
		local use = node(bar, "TextButton", 0.78, 0.16, 0.20, 0.68, "67FFC2", "Выпить!", 17, "152234")
		use.Name = "Drink" .. d[1]
		local function update()
			local count = pl:GetAttribute("Bag" .. d[1]) or 0
			n.Text = "×" .. count
			use.Interactable = count > 0
			use.BackgroundColor3 = if count > 0 then C("62FFAF") else C("666787")
		end
		update()
		local conn = pl:GetAttributeChangedSignal("Bag" .. d[1]):Connect(update)
		g.Destroying:Once(function()
			conn:Disconnect()
		end)
		use.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			local ok, r = pcall(function()
				return (game.ReplicatedStorage:WaitForChild("FortuneWheel") :: RemoteFunction):InvokeServer(
					"Drink",
					d[1]
				)
			end)
			info.Text = if ok then d[2] .. " • " .. r.message else "Нет ответа сервера"
			task.wait(0.38)
			busy = false
		end)
	end
end
return P
