--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath = require(Shared.Math.EconomyMath)

export type PlotHandle = {
	Index: number,
	Model: Model,
	Owner: Player?,
	CollectPad: BasePart?,
	RegisterLabel: TextLabel?,
	OwnerLabel: TextLabel?,
	TrashParts: { [string]: BasePart },
	StagePart: BasePart?,
	MicPart: BasePart?,
	LightParts: { BasePart },
	PromoPart: BasePart?,
	CarParts: { BasePart },
	SpawnCFrame: CFrame,
}

local PlotService = {}
local plots: { PlotHandle } = {}
local plotByPlayer: { [Player]: PlotHandle } = {}

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeBillboard(
	parent: BasePart,
	text: string,
	offset: Vector3,
	color: Color3
): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "InfoGui"
	gui.Size = UDim2.fromOffset(180, 50)
	gui.StudsOffset = offset
	gui.AlwaysOnTop = true

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.35
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.Parent = gui

	gui.Parent = parent
	return label
end

local function buildGrayboxPlot(index: number, origin: Vector3, parent: Folder): PlotHandle
	local model = Instance.new("Model")
	model.Name = "Plot_" .. tostring(index)

	local base = makePart(
		"Base",
		Vector3.new(56, 1, 56),
		CFrame.new(origin + Vector3.new(0, 0.5, 0)),
		Color3.fromRGB(58, 62, 74),
		model
	)
	model.PrimaryPart = base

	-- Stage area
	local stagePart = makePart(
		"Stage",
		Vector3.new(26, 2, 14),
		CFrame.new(origin + Vector3.new(0, 2, -16)),
		Color3.fromRGB(90, 96, 120),
		model
	)

	-- Mic stand
	local micPart = makePart(
		"MicSound",
		Vector3.new(2, 5, 2),
		CFrame.new(origin + Vector3.new(0, 5.5, -13)),
		Color3.fromRGB(200, 200, 215),
		model
	)
	micPart.Transparency = 1

	-- Lights
	local lightParts: { BasePart } = {}
	for i, x in { -11, 11 } do
		local lp = makePart(
			"Light_" .. i,
			Vector3.new(2, 9, 2),
			CFrame.new(origin + Vector3.new(x, 6.5, -18)),
			Color3.fromRGB(155, 89, 255),
			model
		)
		lp.Material = Enum.Material.Neon
		lp.Transparency = 1
		table.insert(lightParts, lp)
	end

	-- Promo sign
	local promoPart = makePart(
		"Promo",
		Vector3.new(10, 6, 1),
		CFrame.new(origin + Vector3.new(-18, 4, -8)),
		Color3.fromRGB(255, 196, 61),
		model
	)
	promoPart.Transparency = 1

	-- Cars (3 slots)
	local carParts: { BasePart } = {}
	for i = 1, 3 do
		local cp = makePart(
			"Car_" .. i,
			Vector3.new(6, 3, 11),
			CFrame.new(origin + Vector3.new(18, 2.5, -12 + (i - 1) * 14)),
			Color3.fromRGB(80 + i * 50, 120, 240 - i * 40),
			model
		)
		cp.Transparency = 1
		cp.CanCollide = false
		table.insert(carParts, cp)
	end

	-- Collect pad (Cash register)
	local collectPad = makePart(
		"CollectPad",
		Vector3.new(8, 1.2, 8),
		CFrame.new(origin + Vector3.new(-14, 1.1, 16)),
		Color3.fromRGB(64, 201, 112),
		model
	)
	local registerLabel =
		makeBillboard(collectPad, "$0", Vector3.new(0, 4, 0), Color3.fromRGB(120, 255, 160))

	-- Owner sign
	local signPart = makePart(
		"OwnerSign",
		Vector3.new(8, 4, 1),
		CFrame.new(origin + Vector3.new(14, 3, 22)),
		Color3.fromRGB(40, 40, 52),
		model
	)
	local ownerLabel = makeBillboard(
		signPart,
		"Свободный плот",
		Vector3.new(0, 3.5, 0),
		Color3.new(1, 1, 1)
	)

	-- 3 onboarding trash piles
	local trashParts: { [string]: BasePart } = {}
	for i, trashId in EconomyConfig.TrashIds do
		local tp = makePart(
			trashId,
			Vector3.new(3.5, 2, 3.5),
			CFrame.new(origin + Vector3.new((i - 2) * 8, 2, 6)),
			Color3.fromRGB(235, 195, 65),
			model
		)
		trashParts[trashId] = tp
	end

	-- Audio zone (no collision)
	local zone = makePart(
		"AudioZone",
		Vector3.new(56, 20, 56),
		CFrame.new(origin + Vector3.new(0, 10, 0)),
		Color3.new(1, 1, 1),
		model
	)
	zone.Transparency = 1
	zone.CanCollide = false
	zone.CanQuery = false

	model.Parent = parent

	return {
		Index = index,
		Model = model,
		Owner = nil,
		CollectPad = collectPad,
		RegisterLabel = registerLabel,
		OwnerLabel = ownerLabel,
		TrashParts = trashParts,
		StagePart = stagePart,
		MicPart = micPart,
		LightParts = lightParts,
		PromoPart = promoPart,
		CarParts = carParts,
		SpawnCFrame = CFrame.new(origin + Vector3.new(0, 5, 20), origin + Vector3.new(0, 4, -16)),
	}
end

function PlotService.Init()
	local existingFolder = Workspace:FindFirstChild("Plots")
	local plotsFolder: Folder
	if existingFolder and existingFolder:IsA("Folder") then
		plotsFolder = existingFolder
	else
		local created = Instance.new("Folder")
		created.Name = "Plots"
		created.Parent = Workspace
		plotsFolder = created
	end

	for i = 1, EconomyConfig.PlotCount do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local x = if col == 0 then 0 else 80
		local z = -row * 80
		local existing = plotsFolder:FindFirstChild("Plot_" .. tostring(i))
		if existing and existing:IsA("Model") then
			local trashParts: { [string]: BasePart } = {}
			for _, trashId in EconomyConfig.TrashIds do
				local tp = existing:FindFirstChild(trashId, true)
				if tp and tp:IsA("BasePart") then
					trashParts[trashId] = tp
				end
			end
			local cp = existing:FindFirstChild("CollectPad", true)
			table.insert(plots, {
				Index = i,
				Model = existing,
				Owner = nil,
				CollectPad = if cp and cp:IsA("BasePart") then cp else nil,
				RegisterLabel = nil,
				OwnerLabel = nil,
				TrashParts = trashParts,
				StagePart = nil,
				MicPart = nil,
				LightParts = {},
				PromoPart = nil,
				CarParts = {},
				SpawnCFrame = existing:GetPivot() + Vector3.new(0, 5, 16),
			})
		else
			table.insert(plots, buildGrayboxPlot(i, Vector3.new(x, 0, z), plotsFolder :: Folder))
		end
	end
end

function PlotService.AssignPlot(player: Player): PlotHandle?
	if plotByPlayer[player] then
		return plotByPlayer[player]
	end
	for _, plot in plots do
		if plot.Owner == nil then
			plot.Owner = player
			plotByPlayer[player] = plot
			plot.Model:SetAttribute("OwnerUserId", player.UserId)
			if plot.OwnerLabel then
				plot.OwnerLabel.Text = player.DisplayName
			end
			return plot
		end
	end
	return nil
end

function PlotService.GetPlot(player: Player): PlotHandle?
	return plotByPlayer[player]
end

function PlotService.ReleasePlot(player: Player)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plot.Owner = nil
	plotByPlayer[player] = nil
	plot.Model:SetAttribute("OwnerUserId", nil)
	if plot.OwnerLabel then
		plot.OwnerLabel.Text = "Свободный плот"
	end
	if plot.RegisterLabel then
		plot.RegisterLabel.Text = "$0"
	end
	for _, tp in plot.TrashParts do
		tp.Transparency = 0
		tp.CanCollide = true
	end
end

function PlotService.ApplyProfileVisuals(player: Player, profile: any)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end

	-- Trash visibility
	for trashId, tp in plot.TrashParts do
		local cleared = profile.TrashCleared[trashId] == true
		tp.Transparency = if cleared then 1 else 0
		tp.CanCollide = not cleared
	end

	-- Upgrades visibility
	if plot.MicPart then
		local hasMic = profile.Upgrades.MicSound >= 1
		plot.MicPart.Transparency = if hasMic then 0 else 1
		plot.MicPart.CanCollide = hasMic
	end
	if plot.StagePart then
		local lvl = profile.Upgrades.Stage
		plot.StagePart.Size = Vector3.new(24 + lvl * 2, 1.5 + lvl * 0.4, 12 + lvl * 1.5)
	end
	local preset = CustomizationConfig.ColorPresets[profile.Customization.ColorPreset]
		or CustomizationConfig.ColorPresets[CustomizationConfig.DefaultColorPreset]
	local accentColor = Color3.fromRGB(preset.Color[1], preset.Color[2], preset.Color[3])

	for _, lp in plot.LightParts do
		local hasLights = profile.Upgrades.LightsFX >= 1
		lp.Transparency = if hasLights then 0 else 1
		lp.Color = accentColor
	end
	if plot.PromoPart then
		local hasPromo = profile.Upgrades.Promo >= 1
		plot.PromoPart.Transparency = if hasPromo then 0 else 1
	end
	for idx, cp in plot.CarParts do
		local unlocked = profile.Upgrades.Cars >= idx
		cp.Transparency = if unlocked then 0 else 1
		cp.CanCollide = unlocked
	end

	if plot.RegisterLabel then
		plot.RegisterLabel.Text = "$" .. EconomyMath.formatNumber(math.floor(profile.RegisterCash))
	end
end

function PlotService.SetConcertActive(player: Player, active: boolean)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plot.Model:SetAttribute("ConcertActive", active)
	if plot.StagePart then
		plot.StagePart.Material = if active then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

function PlotService.PulseConcertLights(player: Player, kind: string)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	local flashColor = Color3.fromRGB(255, 224, 96)
	if kind == "SMOKE" then
		flashColor = Color3.fromRGB(160, 220, 255)
	elseif kind == "FIRE" then
		flashColor = Color3.fromRGB(255, 92, 48)
	elseif kind == "ENCORE" then
		flashColor = Color3.fromRGB(255, 102, 220)
	end
	for _, lp in plot.LightParts do
		lp.Transparency = 0
		lp.Color = flashColor
	end
end

function PlotService.TeleportToPlot(player: Player, character: Model)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root and root:IsA("BasePart") then
		character:PivotTo(plot.SpawnCFrame)
	end
end

return PlotService
