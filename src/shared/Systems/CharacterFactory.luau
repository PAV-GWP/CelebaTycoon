--!strict

-- Умная нативная R15 фабрика персонажей (Tasks 2 & 3):
--   • Приоритет 1: ReplicatedStorage/CustomAssets/Artists/<Name> (1212, GloomLord, CrazyK1d, IgorKryp, Bratan)
--   • Приоритет 2: AvatarUserId / Catalog IDs из CelebConfig (безопасно через pcall)
--   • Приоритет 3: Настоящий R15 через CreateHumanoidModelFromDescriptionAsync + узнаваемые силуэтные детали
--   • Полная совместимость с Roblox 2026 AnimationConstraint.Transform и legacy Motor6D.Transform

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CelebConfig = require(Shared:WaitForChild("Config"):WaitForChild("CelebConfig"))
local CrowdConfig = require(Shared:WaitForChild("Config"):WaitForChild("CrowdConfig"))

export type RigJoint = Motor6D | AnimationConstraint

export type RigJoints = {
	Waist: RigJoint?,
	Neck: RigJoint?,
	LeftShoulder: RigJoint?,
	RightShoulder: RigJoint?,
	LeftElbow: RigJoint?,
	RightElbow: RigJoint?,
	LeftHip: RigJoint?,
	RightHip: RigJoint?,
	LeftKnee: RigJoint?,
	RightKnee: RigJoint?,
}

local CharacterFactory = {}
local Appearance = require(script.Parent.NpcAppearance)

local DISABLED_STATES = {
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Physics,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Seated,
}

local function toColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1] or 200, rgb[2] or 200, rgb[3] or 200)
end

local function weldProp(
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	targetPart: BasePart,
	offset: CFrame,
	model: Model,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	p.CFrame = targetPart.CFrame * offset
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model

	local w = Instance.new("WeldConstraint")
	w.Part0 = targetPart
	w.Part1 = p
	w.Parent = p
	return p
end

function CharacterFactory.OptimizeNpcHumanoid(model: Model, castShadow: boolean)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.AutoRotate = false
		hum.BreakJointsOnDeath = false
		pcall(function()
			hum.EvaluateStateMachine = false
		end)
		for _, st in DISABLED_STATES do
			hum:SetStateEnabled(st, false)
		end
	end

	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("PointLight") or d:IsA("Highlight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			if d.Material == Enum.Material.Neon then
				d.Material = Enum.Material.SmoothPlastic
			end
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = castShadow and (d.Name == "UpperTorso" or d.Name == "Head")
		end
	end

	local hrp = model:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.Anchored = true
		hrp.Transparency = 1
		model.PrimaryPart = hrp
	end
end

function CharacterFactory.GetFootOffset(model: Model): number
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hrp:IsA("BasePart") then
		return hum.HipHeight + hrp.Size.Y * 0.5
	end
	return 3.0
end

local function attachStageMic(model: Model, accentColor: Color3)
	local rightHand = model:FindFirstChild("RightHand")
	if not rightHand or not rightHand:IsA("BasePart") then
		return
	end
	weldProp(
		"StageMicHandle",
		Vector3.new(0.92, 0.18, 0.18),
		Color3.fromRGB(28, 30, 36),
		Enum.Material.Metal,
		rightHand,
		CFrame.new(0, -0.18, -0.26) * CFrame.Angles(math.rad(-65), 0, math.pi / 2),
		model,
		Enum.PartType.Cylinder
	)
	weldProp(
		"MicBand",
		Vector3.new(0.09, 0.22, 0.22),
		Color3.fromHex("FF7955"),
		Enum.Material.Metal,
		rightHand,
		CFrame.new(0, -0.18, -0.26) * CFrame.Angles(math.rad(-65), 0, math.pi / 2) * CFrame.new(0.32, 0, 0),
		model,
		Enum.PartType.Cylinder
	)
	weldProp(
		"StageMicCap",
		Vector3.new(0.34, 0.34, 0.34),
		accentColor,
		Enum.Material.Metal,
		rightHand,
		CFrame.new(0, 0.04, -0.72),
		model,
		Enum.PartType.Ball
	)
end

-- Узнаваемые силуэтные детали поверх НАСТОЯЩЕГО R15-рига (по 5 референсам пользователя, без реальных фото)
local function applyArtistSilhouette(
	model: Model,
	style: CelebConfig.FallbackStyleId,
	hairColor: Color3,
	accentColor: Color3,
	torsoColor: Color3
)
	local head = model:FindFirstChild("Head")
	local upperTorso = model:FindFirstChild("UpperTorso")
	local lowerTorso = model:FindFirstChild("LowerTorso")

	if style == "1212" then
		-- 12:12: тёмный пучок + боковые пряди, чёрные авиаторы, чёрная куртка и бордовый ворот
		if head and head:IsA("BasePart") then
			weldProp(
				"HairBase",
				Vector3.new(1.30, 0.44, 1.32),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0, 0.44, 0.06),
				model
			)
			weldProp(
				"HairBun",
				Vector3.new(0.68, 0.62, 0.62),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0, 0.18, 0.80),
				model,
				Enum.PartType.Ball
			)
			weldProp(
				"HairStrandL",
				Vector3.new(0.18, 0.92, 0.24),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(-0.56, -0.05, -0.44) * CFrame.Angles(0, 0, math.rad(10)),
				model
			)
			weldProp(
				"HairStrandR",
				Vector3.new(0.18, 0.92, 0.24),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0.56, -0.05, -0.44) * CFrame.Angles(0, 0, math.rad(-10)),
				model
			)
			-- Чёрные авиаторы
			weldProp(
				"AviatorL",
				Vector3.new(0.46, 0.36, 0.14),
				Color3.fromRGB(16, 16, 20),
				Enum.Material.Glass,
				head,
				CFrame.new(-0.27, 0.06, -0.60),
				model
			)
			weldProp(
				"AviatorR",
				Vector3.new(0.46, 0.36, 0.14),
				Color3.fromRGB(16, 16, 20),
				Enum.Material.Glass,
				head,
				CFrame.new(0.27, 0.06, -0.60),
				model
			)
			weldProp(
				"AviatorBridge",
				Vector3.new(0.18, 0.08, 0.12),
				Color3.fromRGB(36, 36, 42),
				Enum.Material.Metal,
				head,
				CFrame.new(0, 0.16, -0.61),
				model
			)
		end
		if upperTorso and upperTorso:IsA("BasePart") then
			-- Бордовый воротник под чёрной курткой
			weldProp(
				"BurgundyCollar",
				Vector3.new(1.12, 0.42, 0.98),
				accentColor,
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, 0.80, 0.02),
				model
			)
			weldProp(
				"JacketLapelL",
				Vector3.new(0.52, 1.48, 0.22),
				torsoColor,
				Enum.Material.Leather,
				upperTorso,
				CFrame.new(-0.56, 0.06, -0.52),
				model
			)
			weldProp(
				"JacketLapelR",
				Vector3.new(0.52, 1.48, 0.22),
				torsoColor,
				Enum.Material.Leather,
				upperTorso,
				CFrame.new(0.56, 0.06, -0.52),
				model
			)
			weldProp(
				"SilverButton",
				Vector3.new(0.12, 0.12, 0.10),
				Color3.fromRGB(186, 190, 198),
				Enum.Material.Metal,
				upperTorso,
				CFrame.new(-0.34, 0.38, -0.64),
				model,
				Enum.PartType.Ball
			)
		end
	elseif style == "GloomLord" then
		-- GloomLord: тёмное каре, полностью чёрный длинный плащ/силуэт
		if head and head:IsA("BasePart") then
			weldProp(
				"BobTop",
				Vector3.new(1.36, 0.50, 1.36),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0, 0.42, 0.04),
				model
			)
			weldProp(
				"BobL",
				Vector3.new(0.32, 0.98, 0.96),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(-0.62, 0.02, 0.06),
				model
			)
			weldProp(
				"BobR",
				Vector3.new(0.32, 0.98, 0.96),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0.62, 0.02, 0.06),
				model
			)
			weldProp(
				"BobBack",
				Vector3.new(1.42, 1.04, 0.34),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0, -0.02, 0.56),
				model
			)
		end
		if upperTorso and upperTorso:IsA("BasePart") then
			weldProp(
				"CloakCollar",
				Vector3.new(2.08, 0.52, 1.24),
				Color3.fromRGB(16, 16, 22),
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, 0.64, 0.04),
				model
			)
			weldProp(
				"CloakChest",
				Vector3.new(2.12, 1.65, 1.16),
				Color3.fromRGB(14, 14, 18),
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, -0.08, 0),
				model
			)
		end
		if lowerTorso and lowerTorso:IsA("BasePart") then
			-- Длинный подол плаща
			weldProp(
				"CloakSkirtUpper",
				Vector3.new(2.26, 1.55, 1.38),
				Color3.fromRGB(12, 12, 16),
				Enum.Material.Fabric,
				lowerTorso,
				CFrame.new(0, -0.68, 0.06),
				model
			)
			weldProp(
				"CloakSkirtHem",
				Vector3.new(2.72, 0.95, 1.72),
				Color3.fromRGB(10, 10, 14),
				Enum.Material.Fabric,
				lowerTorso,
				CFrame.new(0, -1.62, 0.14),
				model
			)
		end
	elseif style == "CrazyK1d" then
		-- CrazyK1d: растрёпанный блонд, чёрная кепка козырьком назад, тёмно-серое оверсайз-худи
		if head and head:IsA("BasePart") then
			weldProp(
				"BlondeBangs",
				Vector3.new(1.36, 0.44, 0.72),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0, 0.34, -0.34) * CFrame.Angles(math.rad(-10), 0, 0),
				model
			)
			weldProp(
				"BlondeSideL",
				Vector3.new(0.28, 0.68, 0.76),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(-0.62, 0.12, -0.08),
				model
			)
			weldProp(
				"BlondeSideR",
				Vector3.new(0.28, 0.68, 0.76),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0.62, 0.12, -0.08),
				model
			)
			-- Чёрная кепка козырьком НАЗАД + белая застёжка
			weldProp(
				"CapCrown",
				Vector3.new(1.38, 0.48, 1.36),
				Color3.fromRGB(18, 18, 22),
				Enum.Material.Fabric,
				head,
				CFrame.new(0, 0.50, 0.04),
				model
			)
			weldProp(
				"CapBackVisor",
				Vector3.new(1.16, 0.14, 0.72),
				Color3.fromRGB(16, 16, 20),
				Enum.Material.Fabric,
				head,
				CFrame.new(0, 0.32, 0.76) * CFrame.Angles(math.rad(-8), 0, 0),
				model
			)
			weldProp(
				"CapWhiteStrap",
				Vector3.new(0.56, 0.18, 0.12),
				accentColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0, 0.34, -0.64),
				model
			)
		end
		if upperTorso and upperTorso:IsA("BasePart") then
			weldProp(
				"OversizeHoodie",
				Vector3.new(2.26, 1.88, 1.28),
				torsoColor,
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, -0.08, 0),
				model
			)
			weldProp(
				"HoodFold",
				Vector3.new(1.66, 0.52, 1.26),
				torsoColor,
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, 0.72, 0.16),
				model
			)
		end
	elseif style == "IgorKryp" then
		-- IgorKryp: кудрявый блонд, чёрные квадратные очки, чёрный кожаный бомбер
		if head and head:IsA("BasePart") then
			local curlOffsets = {
				Vector3.new(0, 0.58, -0.18),
				Vector3.new(-0.38, 0.54, -0.12),
				Vector3.new(0.38, 0.54, -0.12),
				Vector3.new(-0.24, 0.52, 0.32),
				Vector3.new(0.24, 0.52, 0.32),
				Vector3.new(0, 0.44, 0.50),
			}
			for idx, co in curlOffsets do
				weldProp(
					"Curl_" .. idx,
					Vector3.new(0.62, 0.50, 0.62),
					hairColor,
					Enum.Material.SmoothPlastic,
					head,
					CFrame.new(co),
					model,
					Enum.PartType.Ball
				)
			end
			-- Чёрные квадратные очки
			weldProp(
				"SquareShades",
				Vector3.new(1.16, 0.34, 0.20),
				Color3.fromRGB(16, 16, 20),
				Enum.Material.Glass,
				head,
				CFrame.new(0, 0.08, -0.60),
				model
			)
		end
		if upperTorso and upperTorso:IsA("BasePart") then
			-- Чёрный кожаный объёмный бомбер
			weldProp(
				"LeatherBomber",
				Vector3.new(2.24, 1.66, 1.32),
				Color3.fromRGB(22, 22, 28),
				Enum.Material.Leather,
				upperTorso,
				CFrame.new(0, -0.02, 0),
				model
			)
			weldProp(
				"BomberHem",
				Vector3.new(2.04, 0.28, 1.14),
				Color3.fromRGB(32, 34, 40),
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, -0.78, 0),
				model
			)
			weldProp(
				"BomberZip",
				Vector3.new(0.10, 1.56, 0.08),
				Color3.fromRGB(142, 148, 162),
				Enum.Material.Metal,
				upperTorso,
				CFrame.new(0, 0, -0.67),
				model
			)
		end
	elseif style == "Bratan" then
		-- Bratan: короткая стрижка (buzzcut), чёрная дутая жилетка поверх чёрного худи и белой футболки
		if head and head:IsA("BasePart") then
			weldProp(
				"Buzzcut",
				Vector3.new(1.22, 0.30, 1.22),
				hairColor,
				Enum.Material.SmoothPlastic,
				head,
				CFrame.new(0, 0.48, 0.04),
				model
			)
		end
		if upperTorso and upperTorso:IsA("BasePart") then
			-- Белый воротник футболки + чёрный капюшон худи + дутая жилетка
			weldProp(
				"WhiteTeeCollar",
				Vector3.new(0.96, 0.26, 0.90),
				accentColor,
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, 0.80, -0.08),
				model
			)
			weldProp(
				"HoodieInner",
				Vector3.new(1.76, 0.48, 1.24),
				Color3.fromRGB(24, 24, 30),
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, 0.68, 0.16),
				model
			)
			weldProp(
				"PufferVest",
				Vector3.new(2.26, 1.72, 1.44),
				Color3.fromRGB(18, 18, 24),
				Enum.Material.Fabric,
				upperTorso,
				CFrame.new(0, -0.04, 0),
				model
			)
			for _, ry in { -0.45, 0.05, 0.50 } do
				weldProp(
					"PufferSeam",
					Vector3.new(2.30, 0.08, 1.48),
					Color3.fromRGB(32, 32, 40),
					Enum.Material.SmoothPlastic,
					upperTorso,
					CFrame.new(0, ry, 0),
					model
				)
			end
			weldProp(
				"VestZip",
				Vector3.new(0.10, 1.62, 0.08),
				Color3.fromRGB(196, 200, 208),
				Enum.Material.Metal,
				upperTorso,
				CFrame.new(0, -0.04, -0.73),
				model
			)
		end
	end

	attachStageMic(model, Color3.fromRGB(196, 200, 208))
end

local function createR15FromDescription(desc: HumanoidDescription): Model
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and model then
		return model
	end
	error("[CharacterFactory] Failed to create R15 model: " .. tostring(model))
end

-- Some authored Roblox avatars ship with the Avatar Joint Upgrade constraints.
-- Convert the authored attachment offsets on the cloned stage rig, not the source asset.
local function stageMotors(rig: Model)
	for _, node in rig:GetDescendants() do
		if node:IsA("AnimationConstraint") then
			local a0, a1 = node.Attachment0, node.Attachment1
			local p0, p1 = if a0 then a0.Parent else nil, if a1 then a1.Parent else nil
			if a0 and a1 and p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
				local motor = Instance.new("Motor6D")
				motor.Name, motor.Part0, motor.Part1 = node.Name, p0, p1
				motor.C0, motor.C1 = a0.CFrame, a1.CFrame
				motor.Parent = node.Parent
				node:Destroy()
			end
		elseif node:IsA("BallSocketConstraint") then
			node.Enabled = false
		end
	end
end

function CharacterFactory.CreateArtist(
	celebId: string,
	groundCF: CFrame,
	parent: Instance,
	hideInitially: boolean?
): Model
	local def = CelebConfig.ById[celebId]
	local customName = if def then def.CustomAssetName else "1212"
	local model: Model? = nil

	-- Приоритет 1: ручная R15-модель из ReplicatedStorage/CustomAssets/Artists/<ArtistId>
	local customAssets = ReplicatedStorage:FindFirstChild("CustomAssets")
	local artistsAssets = customAssets and customAssets:FindFirstChild("Artists")
	local customSrc = artistsAssets and artistsAssets:FindFirstChild(customName)
	if customSrc and customSrc:IsA("Model") then
		local hum = customSrc:FindFirstChildOfClass("Humanoid")
		local valid = hum ~= nil and hum.RigType == Enum.HumanoidRigType.R15
		for _, partName in
			{
				"HumanoidRootPart",
				"Head",
				"UpperTorso",
				"LowerTorso",
				"LeftHand",
				"RightHand",
				"LeftFoot",
				"RightFoot",
			}
		do
			local limb = customSrc:FindFirstChild(partName)
			if not limb or not limb:IsA("BasePart") then
				valid = false
			end
		end
		for _, item in customSrc:GetDescendants() do
			if item:IsA("LuaSourceContainer") then
				valid = false
			end
		end
		local joints = CharacterFactory.GetRigJoints(customSrc)
		if
			valid
			and joints.Neck
			and joints.Waist
			and joints.LeftShoulder
			and joints.RightShoulder
			and joints.RightElbow
			and joints.LeftElbow
		then
			local rig = customSrc:Clone()
			stageMotors(rig)
			for _, part in rig:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = part.Name == "HumanoidRootPart"
				end
			end
			model = rig
		else
			warn("Invalid custom R15, using catalogue fallback", customName)
		end
	end

	-- Приоритет 2: AvatarUserId / Catalog IDs из CelebConfig (в безопасном pcall)
	if not model and def and def.AvatarUserId and def.AvatarUserId > 0 then
		local ok, loaded = pcall(function()
			local desc = Players:GetHumanoidDescriptionFromUserIdAsync(def.AvatarUserId)
			return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
		end)
		if ok and loaded then
			model = loaded
		end
	end

	-- Приоритет 3: умный R15-фоллбэк с узнаваемым силуэтом
	local usedFallback = false
	if not model then
		usedFallback = true
		local app = def and def.Appearance
		local desc = Instance.new("HumanoidDescription")
		if app then
			desc.HeadColor = toColor3(app.SkinColor)
			desc.TorsoColor = toColor3(app.Torso)
			desc.LeftArmColor = toColor3(app.Arms)
			desc.RightArmColor = toColor3(app.Arms)
			desc.LeftLegColor = toColor3(app.Legs)
			desc.RightLegColor = toColor3(app.Legs)
			if app.ShirtId and app.ShirtId > 0 then
				desc.Shirt = app.ShirtId
			end
			if app.PantsId and app.PantsId > 0 then
				desc.Pants = app.PantsId
			end
			if app.FaceId and app.FaceId > 0 then
				desc.Face = app.FaceId
			end
			if app.HairIds and #app.HairIds > 0 then
				desc.HairAccessory = table.concat(app.HairIds, ",")
			end
			if app.AccessoryIds and #app.AccessoryIds > 0 then
				desc.FaceAccessory = table.concat(app.AccessoryIds, ",")
			end
		end
		desc.HeightScale = 1.0
		desc.WidthScale = 0.98
		model = createR15FromDescription(desc)
	end

	local finalModel = model :: Model
	finalModel.Name = "Artist_" .. celebId
	finalModel:SetAttribute("CelebId", celebId)
	finalModel:SetAttribute("VisibleOnStage", false)
	finalModel:SetAttribute("ArtistMode", "Hidden")

	CharacterFactory.OptimizeNpcHumanoid(finalModel, true)

	if usedFallback and def then
		local app = def.Appearance
		applyArtistSilhouette(
			finalModel,
			app.FallbackStyle,
			toColor3(app.Hair),
			toColor3(app.Accent),
			toColor3(app.Torso)
		)
	elseif
		not usedFallback
		and not finalModel:GetAttribute("HasMicrophone")
		and not finalModel:FindFirstChild("StageMicHandle", true)
		and not finalModel:FindFirstChild("Microphone", true)
	then
		attachStageMic(finalModel, Color3.fromRGB(196, 200, 208))
	end

	local footOffset = CharacterFactory.GetFootOffset(finalModel)
	finalModel:SetAttribute("FootOffset", footOffset)
	finalModel:PivotTo(groundCF * CFrame.new(0, footOffset, 0))

	if hideInitially then
		CharacterFactory.SetModelVisible(finalModel, false)
	end
	finalModel.Parent = parent
	return finalModel
end

local function addFanAccessories(model: Model, palette: CrowdConfig.StreetwearPalette)
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local h = palette.Hair
	if palette.HairStyle == "Long" then
		weldProp(
			"HairTop",
			Vector3.new(1.32, 0.44, 1.30),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.44, 0.04),
			model
		)
		weldProp(
			"HairBack",
			Vector3.new(1.36, 1.48, 0.34),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, -0.22, 0.56),
			model
		)
	elseif palette.HairStyle == "Bob" then
		weldProp(
			"HairTop",
			Vector3.new(1.34, 0.44, 1.32),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.44, 0.04),
			model
		)
		weldProp(
			"HairL",
			Vector3.new(0.28, 0.86, 0.90),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(-0.58, 0.06, 0.04),
			model
		)
		weldProp(
			"HairR",
			Vector3.new(0.28, 0.86, 0.90),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0.58, 0.06, 0.04),
			model
		)
	elseif palette.HairStyle == "Bun" then
		weldProp(
			"HairTop",
			Vector3.new(1.28, 0.40, 1.28),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.44, 0.04),
			model
		)
		weldProp(
			"HairBun",
			Vector3.new(0.62, 0.56, 0.56),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.48, 0.62),
			model,
			Enum.PartType.Ball
		)
	elseif palette.HairStyle == "Curly" then
		weldProp(
			"Curl1",
			Vector3.new(0.76, 0.52, 0.76),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(-0.24, 0.52, 0),
			model,
			Enum.PartType.Ball
		)
		weldProp(
			"Curl2",
			Vector3.new(0.76, 0.52, 0.76),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0.24, 0.52, 0),
			model,
			Enum.PartType.Ball
		)
		weldProp(
			"Curl3",
			Vector3.new(0.72, 0.48, 0.72),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.48, 0.36),
			model,
			Enum.PartType.Ball
		)
	elseif palette.HairStyle == "Spiky" then
		weldProp(
			"HairTop",
			Vector3.new(1.30, 0.48, 1.28),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.46, 0),
			model
		)
		weldProp(
			"Spike",
			Vector3.new(0.86, 0.38, 1.04),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.70, -0.06),
			model
		)
	elseif palette.HairStyle == "Messy" then
		weldProp(
			"HairTop",
			Vector3.new(1.34, 0.48, 1.32),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.44, 0.04) * CFrame.Angles(math.rad(-6), 0, math.rad(4)),
			model
		)
	else
		weldProp(
			"HairTop",
			Vector3.new(1.22, 0.30, 1.22),
			h,
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, 0.46, 0.02),
			model
		)
	end

	if palette.Hat == "Cap" then
		weldProp(
			"CapCrown",
			Vector3.new(1.34, 0.42, 1.34),
			Color3.fromRGB(22, 22, 28),
			Enum.Material.Fabric,
			head,
			CFrame.new(0, 0.48, 0.02),
			model
		)
		weldProp(
			"CapVisor",
			Vector3.new(1.16, 0.12, 0.66),
			Color3.fromRGB(18, 18, 22),
			Enum.Material.Fabric,
			head,
			CFrame.new(0, 0.30, -0.68),
			model
		)
	elseif palette.Hat == "BackCap" then
		weldProp(
			"CapCrown",
			Vector3.new(1.34, 0.42, 1.34),
			Color3.fromRGB(22, 22, 28),
			Enum.Material.Fabric,
			head,
			CFrame.new(0, 0.48, 0.02),
			model
		)
		weldProp(
			"CapVisor",
			Vector3.new(1.12, 0.12, 0.64),
			Color3.fromRGB(18, 18, 22),
			Enum.Material.Fabric,
			head,
			CFrame.new(0, 0.30, 0.68),
			model
		)
	elseif palette.Hat == "Beanie" then
		weldProp(
			"Beanie",
			Vector3.new(1.34, 0.56, 1.34),
			Color3.fromRGB(36, 38, 46),
			Enum.Material.Fabric,
			head,
			CFrame.new(0, 0.48, 0.02),
			model
		)
	end

	if palette.Glasses then
		weldProp(
			"FanShades",
			Vector3.new(1.12, 0.28, 0.18),
			Color3.fromRGB(18, 18, 24),
			Enum.Material.Glass,
			head,
			CFrame.new(0, 0.08, -0.58),
			model
		)
	end
end

local function attachLightstick(model: Model, stickColor: Color3): BasePart?
	local rightHand = model:FindFirstChild("RightHand")
	if not rightHand or not rightHand:IsA("BasePart") then
		return nil
	end
	local stick = weldProp(
		"Lightstick",
		Vector3.new(0.16, 1.05, 0.16),
		stickColor,
		Enum.Material.Neon,
		rightHand,
		CFrame.new(0, -0.1, -0.45) * CFrame.Angles(math.rad(-80), 0, 0),
		model
	)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "FxBurst"
	pe.Enabled = false
	pe.Rate = 0
	pe.Color = ColorSequence.new(stickColor, Color3.new(1, 1, 1))
	pe.Size = NumberSequence.new(0.32, 0)
	pe.Speed = NumberRange.new(4, 10)
	pe.Lifetime = NumberRange.new(0.35, 0.65)
	pe.SpreadAngle = Vector2.new(90, 90)
	pe.LightEmission = 1
	pe.Parent = stick
	return stick
end

function CharacterFactory.CreateFanFromDescription(
	desc: HumanoidDescription,
	stickColor: Color3,
	groundCF: CFrame,
	parent: Instance
): (Model, BasePart?)
	local model = createR15FromDescription(desc)
	CharacterFactory.OptimizeNpcHumanoid(model, false)
	local stick = attachLightstick(model, stickColor)
	local footOffset = CharacterFactory.GetFootOffset(model)
	model:SetAttribute("FootOffset", footOffset)
	model:PivotTo(groundCF * CFrame.new(0, footOffset, 0))
	model.Parent = parent
	return model, stick
end

function CharacterFactory.CreateRandomNpc(seed: number, role: Appearance.Role, baseTemplate: Model?, opts: any?): Model
	local m = Appearance.CreateRandomNpc(seed, role, baseTemplate, opts)
	CharacterFactory.OptimizeNpcHumanoid(m, false)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		for _, state in Enum.HumanoidStateType:GetEnumItems() do
			if state ~= Enum.HumanoidStateType.None then
				hum:SetStateEnabled(state, false)
			end
		end
	end
	return m
end
-- Parenting an R15 Humanoid restores torso collisions in Studio.
function CharacterFactory.LockLocalRig(m: Model)
	for _, n in { "UpperTorso", "LowerTorso" } do
		local p = m:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false
		end
	end
end
function CharacterFactory.ConcertNpc(
	seed: number,
	role: Appearance.Role,
	opts: any,
	tint: Color3,
	cf: CFrame,
	parent: Instance
): (Model, BasePart?)
	local m = CharacterFactory.CreateRandomNpc(seed, role, nil, opts)
	local stick = attachLightstick(m, tint)
	local foot = CharacterFactory.GetFootOffset(m)
	m:SetAttribute("FootOffset", foot)
	m:PivotTo(cf * CFrame.new(0, foot, 0))
	m.Parent = parent
	CharacterFactory.LockLocalRig(m)
	return m, stick
end
function CharacterFactory.CreateFanFromCustomModel(
	srcModel: Model,
	stickColor: Color3,
	groundCF: CFrame,
	parent: Instance
): (Model, BasePart?)
	local model = srcModel:Clone()
	CharacterFactory.OptimizeNpcHumanoid(model, false)
	local stick = attachLightstick(model, stickColor)
	local footOffset = CharacterFactory.GetFootOffset(model)
	model:SetAttribute("FootOffset", footOffset)
	model:PivotTo(groundCF * CFrame.new(0, footOffset, 0))
	model.Parent = parent
	return model, stick
end

function CharacterFactory.CreateFan(
	presetIndex: number,
	groundCF: CFrame,
	parent: Instance,
	withLightstick: boolean?
): (Model, BasePart?)
	local palettes = CrowdConfig.StreetwearPalettes
	local palette = palettes[((presetIndex - 1) % #palettes) + 1]
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = palette.Skin
	desc.TorsoColor = palette.Shirt
	desc.LeftArmColor = palette.Arms
	desc.RightArmColor = palette.Arms
	desc.LeftLegColor = palette.Pants
	desc.RightLegColor = palette.Pants
	desc.HeightScale = 0.96 + (presetIndex % 3) * 0.03
	desc.WidthScale = 0.95

	local model = createR15FromDescription(desc)
	model.Name = "FanR15_" .. presetIndex
	CharacterFactory.OptimizeNpcHumanoid(model, false)
	addFanAccessories(model, palette)

	local stick: BasePart? = nil
	if withLightstick then
		stick = attachLightstick(model, palette.Stick)
	end

	local footOffset = CharacterFactory.GetFootOffset(model)
	model:SetAttribute("FootOffset", footOffset)
	model:PivotTo(groundCF * CFrame.new(0, footOffset, 0))
	model.Parent = parent
	return model, stick
end

function CharacterFactory.SetModelVisible(model: Model, visible: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			local original = d:GetAttribute("RestTransparency")
			if typeof(original) ~= "number" then
				original = d.Transparency
				d:SetAttribute("RestTransparency", original)
			end
			d.Transparency = if visible and d.Name ~= "HumanoidRootPart" then original :: number else 1
		end
	end
end

local function findJoint(model: Model, partName: string, jointName: string): RigJoint?
	local part = model:FindFirstChild(partName)
	if not part then
		return nil
	end
	local j = part:FindFirstChild(jointName)
	if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then
		return j :: RigJoint
	end
	return nil
end

function CharacterFactory.SetJointTransform(joint: RigJoint?, cf: CFrame)
	if joint and (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
		(joint :: any).Transform = cf
	end
end

function CharacterFactory.GetRigJoints(model: Model): RigJoints
	return {
		Waist = findJoint(model, "UpperTorso", "Waist"),
		Neck = findJoint(model, "Head", "Neck"),
		LeftShoulder = findJoint(model, "LeftUpperArm", "LeftShoulder"),
		RightShoulder = findJoint(model, "RightUpperArm", "RightShoulder"),
		LeftElbow = findJoint(model, "LeftLowerArm", "LeftElbow"),
		RightElbow = findJoint(model, "RightLowerArm", "RightElbow"),
		LeftHip = findJoint(model, "LeftUpperLeg", "LeftHip"),
		RightHip = findJoint(model, "RightUpperLeg", "RightHip"),
		LeftKnee = findJoint(model, "LeftLowerLeg", "LeftKnee"),
		RightKnee = findJoint(model, "RightLowerLeg", "RightKnee"),
	}
end

return CharacterFactory
