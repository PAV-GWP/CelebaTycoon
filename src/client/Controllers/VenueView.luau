--!strict
local Storage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(Storage.Shared.Config.UpgradeConfig)
local Economy=require(Storage.Shared.Math.EconomyMath)
local Timing = require(Storage.Shared.Systems.ShowTiming)
local Venue = {}
local white = Color3.fromHex("20293D")
local ink = Color3.fromHex("E8EEF8")
local muted = Color3.fromHex("94A3B8")
local mist = Color3.fromHex("2A354E")
local emerald = Color3.fromHex("10B981")
local soft = Color3.fromHex("193F40")

local function round(obj: GuiObject, r: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, r)
	corner.Parent = obj
end

local function card(parent: Instance, name: string, size: UDim2, order: number)
	local box = Instance.new("Frame")
	box.Name = name
	box.LayoutOrder = order
	box.BackgroundColor3 = white
	box.Size = size
	round(box, 15)
	local line = Instance.new("UIStroke")
	line.Thickness = 1
	line.Color = Color3.fromHex("33415C")
	line.Parent = box
	box.Parent = parent
	return box
end

local function label(parent: Instance, value: string, pos: UDim2, size: UDim2, fontSize: number)
	local t = Instance.new("TextLabel")
	t.Text = value
	t.BackgroundTransparency = 1
	t.TextColor3 = if fontSize >= 15 then ink else muted
	t.Font = if fontSize >= 15 then Enum.Font.GothamBold else Enum.Font.GothamMedium
	t.TextWrapped = true
	t.TextScaled = true
	t.Position = pos
	t.Size = size
	local max = Instance.new("UITextSizeConstraint")
	max.MaxTextSize = fontSize
	max.Parent = t
	t.Parent = parent
	return t
end

local function money(n: number)
	return "$" .. Economy.formatNumber(n)
end

local function bonus(item: Config.Visual, ru: boolean, stage:number, current:number)
	local id = item.Branch
	local lvl = item.Level
	local pct = math.round(Config.ById[id].BonusByLevel[lvl] * 100)
	if id == "MicSound" then
		return string.format(
			if ru then "Хайп ×%.2f · +%d%% стримы" else "Hype ×%.2f · +%d%% streams",
			Timing.cap(lvl),
			pct
		)
	elseif id == "LightsFX" then
		local help=if stage<3 then 35 else 0
        local function ms(n:number)
            return Timing.width(n)*500+help
        end
        return string.format(if ru then "Perfect ±%g → ±%g мс" else "Perfect ±%g → ±%g ms",ms(current),ms(math.min(15,current+1)))
    elseif id == "Promo" then
		return (if ru then "Опыт шоу +" else "Show XP +") .. pct .. "%"
	end
	return (if ru then "Шоу и стримы +" else "Shows & streams +") .. pct .. "%"
end

type Orbit = { view: ViewportFrame, camera: Camera, center: Vector3, radius: number }

local function preview(box: Frame, item: Config.Visual, ru: boolean, size: UDim2, orbits: { Orbit }, pool:{[string]:ViewportFrame})
	local assets = Storage:FindFirstChild("CustomAssets")
	local upgrades = assets and assets:FindFirstChild("Upgrades")
	local branch = upgrades and upgrades:FindFirstChild(item.Branch)
	local model = branch and branch:FindFirstChild(item.AssetKey)
	local pos = UDim2.fromOffset(8, 8)
	if
		not model
		or not model:IsA("Model")
		or not model.Archivable
		or not model:FindFirstChildWhichIsA("BasePart", true)
	then
		local missing =
			label(box, if ru then "Нет превью" else "No preview", pos, size, 12)
		missing.BackgroundTransparency = 0
		missing.BackgroundColor3 = mist
		round(missing, 10)
		return
	end
	local key=item.Branch.."/"..item.AssetKey
 local cached=pool[key]
 if cached then
  cached.Size=size
  cached.Parent=box
  return
 end
 local copy = model:Clone()
	-- Remove nonvisual behavior before parenting the clone under PlayerGui.
	for _, obj in copy:GetDescendants() do
		if
			obj:IsA("LuaSourceContainer")
			or obj:IsA("Sound")
			or obj:IsA("ProximityPrompt")
			or obj:IsA("ParticleEmitter")
			or obj:IsA("Light")
		then
			obj:Destroy()
		end
	end
	local view = Instance.new("ViewportFrame")
	pool[key]=view
 view.Name = item.AssetKey
	view.Size = size
	view.Position = pos
	view.BackgroundColor3 = mist
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(177, 181, 198)
	view.LightColor = Color3.fromRGB(255, 235, 211)
	view.LightDirection = Vector3.new(-1, -1, -0.6)
	round(view, 10)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 36
	camera.Parent = view
	view.CurrentCamera = camera
	copy.Parent = view
	view.Parent = box
	local cf, bounds = copy:GetBoundingBox()
	table.insert(orbits, {
		view = view,
		camera = camera,
		center = cf.Position,
		radius = math.max(0.5, bounds.Magnitude * 0.52),
	})
end

function Venue.mount(
	area: Frame,
	scroll: ScrollingFrame,
	state: any,
	ru: boolean,
	buy: (string) -> (),
	compact: boolean,
	narrow: boolean, pool:{[string]:ViewportFrame}
)
	local levels = state.Upgrades
	local stage = levels.Stage
	local status = Config.StageStatus(levels)
	local function name(item: Config.Visual)
		return if ru then item.DisplayName else item.NameEn
	end
	local header = card(area, "StageHeader", UDim2.new(1, -4, 0, 50), 0)
	header.Position = UDim2.fromOffset(2, 0)
	local title = label(
		header,
		string.format(
			if ru then "Этап %d из %d: %s" else "Stage %d of %d: %s",
   stage, Config.MaxStage or Config.ById.Stage.MaxLevel,
			name(Config.Visuals.Stage[stage])
		),
		UDim2.fromOffset(12, 4),
		UDim2.new(1, -137, 1, -8),
		19
	)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local tally = status.Count .. "/" .. status.Total
	local pill = label(
		header,
		(if ru then "Предметы " else "Items ") .. tally,
		UDim2.new(1, -116, 0, 10),
		UDim2.fromOffset(106, 30),
		13
	)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = if status.Complete then emerald else mist
	pill.TextColor3 = ink
	round(pill, 15)
	if narrow then
		header.Size = UDim2.new(1, -4, 0, 84)
		title.Size = UDim2.new(1, -24, 0, 40)
		pill.Position = UDim2.new(1, -116, 0, 46)
		scroll.Position = UDim2.fromOffset(0, 94)
		scroll.Size = UDim2.new(1, 0, 1, -94)
	end

	local orbits: { Orbit } = {}
	local updates: { (number) -> () } = {}
	local hired = next(state.OwnedCelebs) ~= nil
	local function button(
		parent: Frame,
		item: Config.Visual,
		pos: UDim2,
		size: UDim2,
		installed: boolean,
		locked: boolean
	)
		local btn = Instance.new("TextButton")
		btn.Position = pos
		btn.Size = size
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 14
		btn.Name = "Buy_" .. item.Branch
		btn.Parent = parent
		round(btn, 12)
		local price = Config.ById[item.Branch].Prices[item.Level]
		btn.Text = if installed
			then (if ru then "Установлено" else "Installed")
			else (if locked or not hired then "" else "") .. money(price)
		if not installed and (locked or not hired) then
			require(Storage.Shared.Systems.Placement).icon(btn,"Lock",UDim2.fromOffset(2,3),UDim2.fromOffset(24,24),nil)
		end
		if item.Branch=="Stage" then
			btn.Text=(if ru then "УЛУЧШИТЬ АРЕНУ" else "UPGRADE ARENA").."\n"..money(price)
			btn.TextWrapped=true
			btn.TextScaled=true
			Instance.new("UITextSizeConstraint",btn).MaxTextSize=14
		end
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(emerald, Color3.fromHex("F4C457"))
		gradient.Parent = btn
		local available: boolean? = nil
		table.insert(updates, function(cash: number)
			local can = hired and not installed and not locked and cash >= price
			if can == available then
				return
			end
			available = can
			btn.Interactable = can
			btn.AutoButtonColor = can
			btn.TextColor3 = if can then Color3.fromHex("0E1320") elseif installed then ink else muted
			gradient.Enabled = item.Branch == "Stage" and can
			btn.BackgroundColor3 = if installed then soft elseif can then emerald else mist
			if gradient.Enabled then
				TweenService:Create(btn, TweenInfo.new(0.3), { BackgroundColor3 = Color3.new(1,1,1) }):Play()
			end
		end)
		btn.Activated:Connect(function()
			if available then
				buy(item.Branch)
			end
		end)
	end

	local row = Instance.new("ScrollingFrame")
	row.Name = "Components"
	row.LayoutOrder = 1
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.ScrollBarThickness = 3
	row.ScrollingDirection = Enum.ScrollingDirection.X
	local height = if compact then 188 else 236
	row.Size = UDim2.new(1, -4, 0, height + 10)
	row.Parent = scroll
	local cards: { Frame } = {}
	for i, target in status.Targets do
		local id = target.Branch
		local current = levels[id]
		local installed = current >= target.Level
		local item = if installed then target else Config.Visuals[id][current + 1]
		local box = card(row, item.AssetKey, UDim2.fromOffset(140, height), i)
		table.insert(cards, box)
		preview(box, item, ru, UDim2.new(1, -16, 0, height - 118), orbits,pool)
		local suffix = if item.Level < target.Level
			then " · " .. item.Level .. "/" .. target.Level
			else ""
		label(box, name(item) .. suffix, UDim2.new(0, 6, 1, -108), UDim2.new(1, -12, 0, 32), 15)
		label(box, bonus(item, ru, stage, levels[item.Branch] or 0), UDim2.new(0, 6, 1, -75), UDim2.new(1, -12, 0, 20), 12)
		button(box, item, UDim2.new(0, 8, 1, -50), UDim2.new(1, -16, 0, 42), installed, false)
	end
	local function resize()
		local width =
			math.max(138, math.floor((row.AbsoluteSize.X - 4 - 8 * (#cards - 1)) / math.max(1,#cards)))
		for i, box in cards do
			box.Size = UDim2.fromOffset(width, height)
			box.Position = UDim2.fromOffset(2 + (width + 8) * (i - 1), 2)
		end
		row.CanvasSize = UDim2.fromOffset((width + 8) * #cards - 4, 0)
	end
	resize()
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	local nextStage = Config.Visuals.Stage[stage + 1]
	local wide = card(scroll, "NextStage", UDim2.new(1, -4, 0, if compact then 100 else 126), 2)
	if nextStage and narrow then
		wide.Size = UDim2.new(1, -4, 0, 240)
		preview(wide, nextStage, ru, UDim2.new(1, -16, 0, 88), orbits,pool)
		label(
			wide,
			(if ru then "Улучшить сцену → " else "Upgrade → ")
				.. (stage + 1)
				.. " · "
				.. name(nextStage),
			UDim2.fromOffset(8, 100),
			UDim2.new(1, -16, 0, 42),
			16
		)
		label(
			wide,
			(if ru then "Предметы " else "Items ") .. tally,
			UDim2.fromOffset(8, 144),
			UDim2.new(1, -16, 0, 30),
			13
		)
		button(
			wide,
			nextStage,
			UDim2.fromOffset(8, 184),
			UDim2.new(1, -16, 0, 46),
			false,
			not status.Complete
		)
	elseif nextStage then
		preview(wide, nextStage, ru, UDim2.new(0.23, -10, 1, -16), orbits,pool)
		label(
			wide,
			(if ru then "Улучшить сцену → " else "Upgrade → ")
				.. (stage + 1)
				.. " · "
				.. name(nextStage),
			UDim2.new(0.24, 0, 0, 5),
			UDim2.new(0.76, -132, 0.5, -5),
			17
		)
		local tip = if status.Complete
			then (if ru
				then "Все предметы собраны"
				else "All items installed")
			else (if ru
				then "Купи все предметы этапа "
				else "Buy all stage items ") .. tally
		label(wide, tip, UDim2.new(0.24, 0, 0.5, 0), UDim2.new(0.76, -132, 0.5, -6), 13)
		button(
			wide,
			nextStage,
			UDim2.new(1, -123, 0.5, -24),
			UDim2.fromOffset(114, 48),
			false,
			not status.Complete
		)
	else
		local text = if state.MaxArena
			then (if ru then "МАКСИМАЛЬНАЯ АРЕНА" else "MAX ARENA")
			else (if ru
				then "Собери все предметы для трофея · "
				else "Complete the set for a trophy · ") .. tally
		label(wide, text, UDim2.fromOffset(10, 6), UDim2.new(1, -20, 1, -12), 20)
	end
	local hint = label(scroll, "", UDim2.new(), UDim2.new(1, -10, 0, 40), 14)
	hint.LayoutOrder = 3
	if stage == 2 then
		local released = false
		for _, artist in state.OwnedCelebs do
			if (artist.TracksReleased or 0) > 0 then
				released = true
				break
			end
		end
		local studio = label(
			scroll,
			if released
				then (if ru then "Студия открыта" else "Studio open")
				else (if ru
					then "Студия · выпусти трек (по желанию)"
					else "Studio · release a track (optional)"),
			UDim2.new(),
			UDim2.new(1, -10, 0, 36),
			14
		)
		studio.LayoutOrder = 4
	end
	local nextItem = status.NextItem
	local cost = if nextItem then Config.ById[nextItem.Branch].Prices[nextItem.Level] else 0
	local remaining=0
 for _,target in status.Targets do
  for n=(levels[target.Branch] or 0)+1,target.Level do
      remaining+=Config.ById[target.Branch].Prices[n]
  end
 end
 local stagePrice=Config.ById.Stage.Prices[stage+1] or 0
 local budget=card(scroll,"Budget",UDim2.new(1,-4,0,66),-4)
 local summary=label(budget,"",UDim2.fromOffset(6,2),UDim2.new(1,-12,1,-4),14)
 summary.TextWrapped=true
 local function update(cash: number,register:number?)
        summary.Text=string.format(if ru then "Детали %s + сцена %s = %s\nКошелёк %s  ·  Касса %s" else "Parts %s + stage %s = %s\nWallet %s  ·  Register %s",money(remaining),money(stagePrice),money(remaining+stagePrice),money(cash),money(register or state.RegisterCash))
		for _, refresh in updates do
			refresh(cash)
		end
		local tip = if not hired
			then (if ru then "Сначала подпиши 12:12" else "Sign 12:12 first")
			elseif cash < cost then (if ru
				then "Повтори шоу и забери выручку"
				else "Play more shows and collect")
			elseif nextItem then (if ru then "Далее · " else "Next · ") .. name(
				nextItem
			)
			else (if ru then "Трофей в наградах" else "Trophy in Career")
		hint.Text = money(cash) .. "    •    " .. tip
	end
	update(state.Cash)
 local function sizeFor(view:ViewportFrame) return view.AbsoluteSize end
	local function fit(orbit:Orbit)
  local size=sizeFor(orbit.view)
  local aspect=if size.Y>0 and size.X>0 then size.X/size.Y else 1
  local distance=orbit.radius/math.sin(math.atan(math.tan(math.rad(18))*math.min(1,aspect)))
  orbit.camera.CFrame=CFrame.lookAt(orbit.center+Vector3.new(.48,.38,1).Unit*distance,orbit.center)
 end
 for _,orbit in orbits do
  fit(orbit)
  orbit.view:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() fit(orbit) end)
 end
 return function()end, update
end
return Venue
