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
	TrashGroups: { [string]: { BasePart } },
	StagePart: BasePart?,
	StageTrim: BasePart?,
	MicGroup: { BasePart },
	LightParts: { BasePart },
	SpotLights: { SpotLight },
	PromoGroup: { BasePart },
	CarGroups: { { BasePart } },
	ArtistModels: { [string]: Model },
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
	parent: Instance,
	material: Enum.Material?,
	canCollide: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = if canCollide ~= nil then canCollide else true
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
	gui.Size = UDim2.fromOffset(180, 48)
	gui.StudsOffset = offset
	gui.AlwaysOnTop = false
	gui.MaxDistance = 75

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.25
	label.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	label.Parent = gui

	gui.Parent = parent
	return label
end

-- Оригинальные стилизованные фигурки 5 вымышленных артистов (без чужих имён/образов)
local ARTIST_LOOKS: {
	[string]: {
		Outfit: Color3,
		Accent: Color3,
		Skin: Color3,
		Hair: Color3,
		Prop: "Guitar" | "Mic" | "Shades",
	},
} =
	{
		twelve_twelve = {
			Outfit = Color3.fromRGB(46, 48, 60),
			Accent = Color3.fromRGB(132, 168, 255),
			Skin = Color3.fromRGB(240, 206, 180),
			Hair = Color3.fromRGB(36, 32, 34),
			Prop = "Guitar",
		},
		gloom_lord = {
			Outfit = Color3.fromRGB(30, 26, 40),
			Accent = Color3.fromRGB(172, 92, 255),
			Skin = Color3.fromRGB(232, 204, 184),
			Hair = Color3.fromRGB(20, 18, 26),
			Prop = "Shades",
		},
		crazy_k1d = {
			Outfit = Color3.fromRGB(218, 68, 92),
			Accent = Color3.fromRGB(255, 224, 92),
			Skin = Color3.fromRGB(245, 212, 184),
			Hair = Color3.fromRGB(224, 194, 96),
			Prop = "Mic",
		},
		igor_kryp = {
			Outfit = Color3.fromRGB(236, 238, 246),
			Accent = Color3.fromRGB(92, 214, 255),
			Skin = Color3.fromRGB(236, 198, 168),
			Hair = Color3.fromRGB(76, 54, 38),
			Prop = "Mic",
		},
		bratan = {
			Outfit = Color3.fromRGB(32, 34, 42),
			Accent = Color3.fromRGB(255, 182, 72),
			Skin = Color3.fromRGB(224, 184, 152),
			Hair = Color3.fromRGB(42, 34, 28),
			Prop = "Shades",
		},
	}

local function buildArtistModel(celebId: string, basePos: Vector3, parent: Instance): Model
	local look = ARTIST_LOOKS[celebId]
		or {
			Outfit = Color3.fromRGB(80, 90, 130),
			Accent = Color3.fromRGB(255, 220, 90),
			Skin = Color3.fromRGB(240, 204, 176),
			Hair = Color3.fromRGB(36, 30, 26),
			Prop = "Mic" :: "Mic",
		}
	local model = Instance.new("Model")
	model.Name = "Artist_" .. celebId
	model:SetAttribute("VisibleOnStage", false)

	local cf = CFrame.new(basePos) * CFrame.Angles(0, math.pi, 0) -- лицом к зрителям (+Z)
	local torso = makePart(
		"Torso",
		Vector3.new(2.0, 2.3, 1.1),
		cf * CFrame.new(0, 3.2, 0),
		look.Outfit,
		model,
		Enum.Material.Fabric,
		false
	)
	model.PrimaryPart = torso

	makePart(
		"HoodTrim",
		Vector3.new(2.08, 0.35, 1.16),
		cf * CFrame.new(0, 2.25, 0),
		look.Accent,
		model,
		Enum.Material.Neon,
		false
	)
	makePart(
		"LeftLeg",
		Vector3.new(0.85, 2.0, 0.9),
		cf * CFrame.new(-0.5, 1.0, 0),
		Color3.fromRGB(28, 30, 38),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	makePart(
		"RightLeg",
		Vector3.new(0.85, 2.0, 0.9),
		cf * CFrame.new(0.5, 1.0, 0),
		Color3.fromRGB(28, 30, 38),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	makePart(
		"LeftArm",
		Vector3.new(0.65, 1.9, 0.7),
		cf * CFrame.new(-1.35, 3.1, -0.15) * CFrame.Angles(math.rad(-20), 0, math.rad(12)),
		look.Outfit,
		model,
		Enum.Material.Fabric,
		false
	)
	makePart(
		"RightArm",
		Vector3.new(0.65, 1.9, 0.7),
		cf * CFrame.new(1.35, 3.4, -0.35) * CFrame.Angles(math.rad(-55), 0, math.rad(-10)),
		look.Outfit,
		model,
		Enum.Material.Fabric,
		false
	)
	local head = makePart(
		"Head",
		Vector3.new(1.38, 1.38, 1.38),
		cf * CFrame.new(0, 5.05, 0),
		look.Skin,
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	head.Shape = Enum.PartType.Ball
	makePart(
		"Hair",
		Vector3.new(1.48, 0.65, 1.48),
		cf * CFrame.new(0, 5.55, 0.08),
		look.Hair,
		model,
		Enum.Material.SmoothPlastic,
		false
	)

	if look.Prop == "Shades" then
		makePart(
			"Sunglasses",
			Vector3.new(1.18, 0.34, 0.25),
			cf * CFrame.new(0, 5.1, -0.68),
			Color3.fromRGB(16, 16, 22),
			model,
			Enum.Material.Glass,
			false
		)
	elseif look.Prop == "Guitar" then
		makePart(
			"GuitarBody",
			Vector3.new(1.3, 1.9, 0.38),
			cf * CFrame.new(-0.35, 2.8, -0.82) * CFrame.Angles(0, 0, math.rad(-32)),
			look.Accent,
			model,
			Enum.Material.SmoothPlastic,
			false
		)
		makePart(
			"GuitarNeck",
			Vector3.new(0.28, 2.4, 0.22),
			cf * CFrame.new(0.65, 3.6, -0.82) * CFrame.Angles(0, 0, math.rad(-32)),
			Color3.fromRGB(64, 48, 36),
			model,
			Enum.Material.Wood,
			false
		)
	else
		makePart(
			"HandMic",
			Vector3.new(0.28, 0.85, 0.28),
			cf * CFrame.new(1.15, 4.35, -0.85),
			Color3.fromRGB(36, 38, 46),
			model,
			Enum.Material.Metal,
			false
		)
		local cap = makePart(
			"HandMicCap",
			Vector3.new(0.42, 0.42, 0.42),
			cf * CFrame.new(1.15, 4.82, -0.85),
			look.Accent,
			model,
			Enum.Material.Metal,
			false
		)
		cap.Shape = Enum.PartType.Ball
	end

	-- По умолчанию скрываем до выбора на сцене
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1
		end
	end
	model.Parent = parent
	return model
end

local function buildSpeakerStack(pos: Vector3, parent: Instance)
	makePart(
		"SpeakerSub",
		Vector3.new(4.2, 4.0, 3.4),
		CFrame.new(pos + Vector3.new(0, 2.0, 0)),
		Color3.fromRGB(26, 28, 36),
		parent,
		Enum.Material.Metal
	)
	makePart(
		"SpeakerTop",
		Vector3.new(3.8, 3.4, 2.8),
		CFrame.new(pos + Vector3.new(0, 5.7, 0)),
		Color3.fromRGB(32, 34, 44),
		parent,
		Enum.Material.Metal
	)
	for _, y in { 2.0, 5.7 } do
		local cone = makePart(
			"Cone",
			Vector3.new(2.3, 2.3, 0.35),
			CFrame.new(pos + Vector3.new(0, y, 1.72)),
			Color3.fromRGB(58, 62, 74),
			parent,
			Enum.Material.Fabric,
			false
		)
		cone.Shape = Enum.PartType.Cylinder
		cone.Orientation = Vector3.new(0, 90, 0)
	end
end

local function buildCar(
	pos: Vector3,
	bodyColor: Color3,
	name: string,
	parent: Instance
): { BasePart }
	local parts: { BasePart } = {}
	local body = makePart(
		name,
		Vector3.new(6.2, 1.7, 11.4),
		CFrame.new(pos + Vector3.new(0, 1.55, 0)),
		bodyColor,
		parent,
		Enum.Material.SmoothPlastic,
		false
	)
	local cabin = makePart(
		name .. "_Cabin",
		Vector3.new(5.4, 1.45, 5.8),
		CFrame.new(pos + Vector3.new(0, 2.95, -0.4)),
		Color3.fromRGB(28, 36, 52),
		parent,
		Enum.Material.Glass,
		false
	)
	local glow = makePart(
		name .. "_Underglow",
		Vector3.new(5.6, 0.18, 10.6),
		CFrame.new(pos + Vector3.new(0, 0.7, 0)),
		bodyColor,
		parent,
		Enum.Material.Neon,
		false
	)
	table.insert(parts, body)
	table.insert(parts, cabin)
	table.insert(parts, glow)

	for _, wx in { -3.05, 3.05 } do
		for _, wz in { -3.4, 3.4 } do
			local wheel = makePart(
				name .. "_Wheel",
				Vector3.new(0.8, 1.65, 1.65),
				CFrame.new(pos + Vector3.new(wx, 1.05, wz)) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(24, 24, 28),
				parent,
				Enum.Material.Rubber,
				false
			)
			wheel.Shape = Enum.PartType.Cylinder
			table.insert(parts, wheel)
		end
	end
	for _, hx in { -2.0, 2.0 } do
		local hl = makePart(
			name .. "_Light",
			Vector3.new(1.1, 0.42, 0.25),
			CFrame.new(pos + Vector3.new(hx, 1.6, 5.75)),
			Color3.fromRGB(255, 248, 214),
			parent,
			Enum.Material.Neon,
			false
		)
		table.insert(parts, hl)
	end
	for _, p in parts do
		p.Transparency = 1
	end
	return parts
end

local function buildPlot(index: number, origin: Vector3, parent: Folder): PlotHandle
	local model = Instance.new("Model")
	model.Name = "Plot_" .. tostring(index)

	-- Площадка с аккуратным бордюром
	local base = makePart(
		"Base",
		Vector3.new(58, 1, 58),
		CFrame.new(origin + Vector3.new(0, 0.5, 0)),
		Color3.fromRGB(54, 58, 70),
		model,
		Enum.Material.Concrete
	)
	model.PrimaryPart = base

	makePart(
		"Walkway",
		Vector3.new(14, 1.06, 30),
		CFrame.new(origin + Vector3.new(0, 0.53, 14)),
		Color3.fromRGB(76, 80, 96),
		model,
		Enum.Material.Pavement,
		false
	)
	for _, sx in { -28.6, 28.6 } do
		makePart(
			"CurbSide",
			Vector3.new(0.8, 1.35, 58),
			CFrame.new(origin + Vector3.new(sx, 0.68, 0)),
			Color3.fromRGB(142, 146, 158),
			model,
			Enum.Material.Concrete
		)
	end

	-- Сцена + неон-окантовка + ступеньки + фермы + LED-задник + колонки
	local stagePart = makePart(
		"Stage",
		Vector3.new(26, 2.2, 14),
		CFrame.new(origin + Vector3.new(0, 2.1, -16)),
		Color3.fromRGB(46, 50, 66),
		model,
		Enum.Material.WoodPlanks
	)
	local stageTrim = makePart(
		"StageTrim",
		Vector3.new(26.4, 0.35, 14.4),
		CFrame.new(origin + Vector3.new(0, 3.15, -16)),
		Color3.fromRGB(155, 89, 255),
		model,
		Enum.Material.Neon,
		false
	)
	makePart(
		"StageStep",
		Vector3.new(10, 1.1, 2.4),
		CFrame.new(origin + Vector3.new(0, 1.55, -7.8)),
		Color3.fromRGB(58, 62, 78),
		model,
		Enum.Material.Concrete
	)
	-- Задник LED-экрана и алюминиевая ферма
	makePart(
		"BackdropWall",
		Vector3.new(24, 11.5, 0.8),
		CFrame.new(origin + Vector3.new(0, 8.8, -22.5)),
		Color3.fromRGB(22, 24, 38),
		model,
		Enum.Material.Glass
	)
	for _, x in { -12.6, 12.6 } do
		makePart(
			"TrussPost",
			Vector3.new(1.1, 13.5, 1.1),
			CFrame.new(origin + Vector3.new(x, 9.6, -22.5)),
			Color3.fromRGB(168, 174, 186),
			model,
			Enum.Material.Metal
		)
	end
	makePart(
		"TrussBeam",
		Vector3.new(26.8, 1.0, 1.1),
		CFrame.new(origin + Vector3.new(0, 16.2, -22.5)),
		Color3.fromRGB(168, 174, 186),
		model,
		Enum.Material.Metal
	)
	buildSpeakerStack(origin + Vector3.new(-15.5, 1.0, -16), model)
	buildSpeakerStack(origin + Vector3.new(15.5, 1.0, -16), model)

	-- Микрофонная стойка (MicSound)
	local micGroup: { BasePart } = {}
	local micBase = makePart(
		"MicSound",
		Vector3.new(1.4, 0.25, 1.4),
		CFrame.new(origin + Vector3.new(0, 3.35, -11.5)),
		Color3.fromRGB(48, 50, 58),
		model,
		Enum.Material.Metal,
		false
	)
	local micPole = makePart(
		"MicPole",
		Vector3.new(0.22, 4.4, 0.22),
		CFrame.new(origin + Vector3.new(0, 5.55, -11.5)),
		Color3.fromRGB(196, 200, 212),
		model,
		Enum.Material.Metal,
		false
	)
	local micHead = makePart(
		"MicHead",
		Vector3.new(0.55, 0.55, 0.55),
		CFrame.new(origin + Vector3.new(0, 7.85, -11.5)),
		Color3.fromRGB(38, 42, 52),
		model,
		Enum.Material.Metal,
		false
	)
	micHead.Shape = Enum.PartType.Ball
	table.insert(micGroup, micBase)
	table.insert(micGroup, micPole)
	table.insert(micGroup, micHead)
	for _, p in micGroup do
		p.Transparency = 1
	end

	-- Световые колонны и прожекторы (LightsFX)
	local lightParts: { BasePart } = {}
	local spotLights: { SpotLight } = {}
	for i, x in { -10.5, 0, 10.5 } do
		local lp = makePart(
			"Light_" .. i,
			Vector3.new(1.3, 1.3, 1.3),
			CFrame.new(origin + Vector3.new(x, 15.1, -21.2)),
			Color3.fromRGB(155, 89, 255),
			model,
			Enum.Material.Neon,
			false
		)
		lp.Transparency = 1
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Angle = 55
		sl.Brightness = 3.2
		sl.Range = 36
		sl.Enabled = false
		sl.Color = Color3.fromRGB(155, 89, 255)
		sl.Parent = lp
		table.insert(lightParts, lp)
		table.insert(spotLights, sl)
	end

	-- Промо-билборд (Promo)
	local promoGroup: { BasePart } = {}
	local promoPole = makePart(
		"PromoPole",
		Vector3.new(0.8, 6.0, 0.8),
		CFrame.new(origin + Vector3.new(-21, 3.8, -8)),
		Color3.fromRGB(58, 62, 74),
		model,
		Enum.Material.Metal,
		false
	)
	local promoBoard = makePart(
		"Promo",
		Vector3.new(11, 5.8, 0.7),
		CFrame.new(origin + Vector3.new(-21, 8.2, -8)) * CFrame.Angles(0, math.rad(28), 0),
		Color3.fromRGB(255, 196, 61),
		model,
		Enum.Material.Neon,
		false
	)
	table.insert(promoGroup, promoPole)
	table.insert(promoGroup, promoBoard)
	for _, p in promoGroup do
		p.Transparency = 1
	end

	-- 3 стилизованных спорткара (Car_1..3)
	local carColors = {
		Color3.fromRGB(235, 76, 92),
		Color3.fromRGB(78, 168, 255),
		Color3.fromRGB(255, 196, 64),
	}
	local carGroups: { { BasePart } } = {}
	for i = 1, 3 do
		table.insert(
			carGroups,
			buildCar(
				origin + Vector3.new(21, 0.5, -10 + (i - 1) * 14),
				carColors[i],
				"Car_" .. i,
				model
			)
		)
	end

	-- Касса / сбор денег (CollectPad) — чистая изумрудная площадка с тонкой неоновой рамкой
	local collectPad = makePart(
		"CollectPad",
		Vector3.new(7.5, 0.45, 7.5),
		CFrame.new(origin + Vector3.new(-15, 1.22, 16)),
		Color3.fromRGB(54, 178, 102),
		model,
		Enum.Material.SmoothPlastic
	)
	makePart(
		"CollectPadRim",
		Vector3.new(8.0, 0.25, 8.0),
		CFrame.new(origin + Vector3.new(-15, 1.12, 16)),
		Color3.fromRGB(92, 238, 152),
		model,
		Enum.Material.Neon,
		false
	)
	local registerLabel =
		makeBillboard(collectPad, "$0", Vector3.new(0, 4.2, 0), Color3.fromRGB(128, 255, 172))

	-- Табличка владельца
	local signPart = makePart(
		"OwnerSign",
		Vector3.new(8.5, 3.6, 0.7),
		CFrame.new(origin + Vector3.new(14, 3.2, 24)),
		Color3.fromRGB(36, 38, 52),
		model,
		Enum.Material.Metal
	)
	local ownerLabel = makeBillboard(
		signPart,
		"Свободный плот",
		Vector3.new(0, 3.2, 0),
		Color3.new(1, 1, 1)
	)

	-- 3 аккуратные кучки стартового мусора (коробки/бумага)
	local trashParts: { [string]: BasePart } = {}
	local trashGroups: { [string]: { BasePart } } = {}
	for i, trashId in EconomyConfig.TrashIds do
		local tpos = origin + Vector3.new((i - 2) * 8.5, 1.0, 6)
		local main = makePart(
			trashId,
			Vector3.new(2.8, 1.6, 2.8),
			CFrame.new(tpos + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, math.rad(i * 22), 0),
			Color3.fromRGB(224, 186, 86),
			model,
			Enum.Material.Cardboard
		)
		local scrap = makePart(
			trashId .. "_Scrap",
			Vector3.new(1.5, 0.9, 1.5),
			CFrame.new(tpos + Vector3.new(1.1, 0.45, 0.7)) * CFrame.Angles(0, math.rad(-18), 0),
			Color3.fromRGB(238, 232, 214),
			model,
			Enum.Material.SmoothPlastic,
			false
		)
		trashParts[trashId] = main
		trashGroups[trashId] = { main, scrap }
	end

	-- 5 оригинальных фигурок артистов на сцене (видна только активная)
	local artistsFolder = Instance.new("Folder")
	artistsFolder.Name = "StageArtists"
	artistsFolder.Parent = model
	local artistModels: { [string]: Model } = {}
	for celebId in ARTIST_LOOKS do
		artistModels[celebId] =
			buildArtistModel(celebId, origin + Vector3.new(0, 3.2, -16), artistsFolder)
	end

	-- Аудиозона (без коллизии)
	local zone = makePart(
		"AudioZone",
		Vector3.new(58, 22, 58),
		CFrame.new(origin + Vector3.new(0, 11, 0)),
		Color3.new(1, 1, 1),
		model,
		Enum.Material.SmoothPlastic,
		false
	)
	zone.Transparency = 1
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
		TrashGroups = trashGroups,
		StagePart = stagePart,
		StageTrim = stageTrim,
		MicGroup = micGroup,
		LightParts = lightParts,
		SpotLights = spotLights,
		PromoGroup = promoGroup,
		CarGroups = carGroups,
		ArtistModels = artistModels,
		SpawnCFrame = CFrame.new(origin + Vector3.new(0, 5, 21), origin + Vector3.new(0, 4, -16)),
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
		table.insert(plots, buildPlot(i, Vector3.new(x, 0, z), plotsFolder))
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
	for _, grp in plot.TrashGroups do
		for i, p in grp do
			p.Transparency = 0
			p.CanCollide = i == 1
		end
	end
	for _, m in plot.ArtistModels do
		m:SetAttribute("VisibleOnStage", false)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = 1
			end
		end
	end
end

function PlotService.ApplyProfileVisuals(player: Player, profile: any)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end

	-- Trash visibility
	for trashId, grp in plot.TrashGroups do
		local cleared = profile.TrashCleared[trashId] == true
		for i, p in grp do
			p.Transparency = if cleared then 1 else 0
			p.CanCollide = (not cleared) and (i == 1)
		end
	end

	-- Mic stand
	local hasMic = profile.Upgrades.MicSound >= 1
	for _, p in plot.MicGroup do
		p.Transparency = if hasMic then 0 else 1
	end

	local preset = CustomizationConfig.ColorPresets[profile.Customization.ColorPreset]
		or CustomizationConfig.ColorPresets[CustomizationConfig.DefaultColorPreset]
	local accentColor = Color3.fromRGB(preset.Color[1], preset.Color[2], preset.Color[3])

	if plot.StageTrim then
		plot.StageTrim.Color = accentColor
	end

	-- Lights & spotlights
	local hasLights = profile.Upgrades.LightsFX >= 1
	for idx, lp in plot.LightParts do
		lp.Transparency = if hasLights then 0 else 1
		lp.Color = accentColor
		local sl = plot.SpotLights[idx]
		if sl then
			sl.Enabled = hasLights
			sl.Color = accentColor
		end
	end

	-- Promo billboard
	local hasPromo = profile.Upgrades.Promo >= 1
	for _, p in plot.PromoGroup do
		p.Transparency = if hasPromo then 0 else 1
	end

	-- Cars (3 slots)
	for idx, grp in plot.CarGroups do
		local unlocked = profile.Upgrades.Cars >= idx
		for _, p in grp do
			p.Transparency = if unlocked then 0 else 1
		end
	end

	-- Active artist figure on stage
	for celebId, m in plot.ArtistModels do
		local show = profile.ActiveStageCeleb == celebId
		m:SetAttribute("VisibleOnStage", show)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = if show then 0 else 1
			end
		end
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
	for _, sl in plot.SpotLights do
		sl.Brightness = if active then 5.5 else 3.2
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
	for idx, lp in plot.LightParts do
		lp.Transparency = 0
		lp.Color = flashColor
		local sl = plot.SpotLights[idx]
		if sl then
			sl.Enabled = true
			sl.Color = flashColor
			sl.Brightness = 7.0
		end
	end
	if plot.StageTrim then
		plot.StageTrim.Color = flashColor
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
