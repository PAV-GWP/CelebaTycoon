--!strict
local Assets = require(game:GetService("ReplicatedStorage").Shared.Systems.UpgradeAssets)
local Grid=require(game:GetService("ReplicatedStorage").Shared.Systems.Placement)
local Visuals = {}
local cf = CFrame.new

-- Reuse the installed model across profile refreshes. Nothing in the legacy
-- yard is hidden until a complete, validated clone exists.
function Visuals.install(
	plot: any,
	slot: string,
	branch: string,
	key: string?,
	frame: CFrame,
	smallStudio: boolean?
): Model?
	local current: Model? = plot.Installed[slot]
	local compact = smallStudio == true
		or (slot == "MicSound" or slot == "LightsFX")
			and frame.Position.Y < plot.Origin.Position.Y + 2
	local source = if key then Assets.template(branch, key) else nil
	if
		current
		and current.Parent == plot.Model
		and source
		and plot.Sources[slot] == source
		and current:GetAttribute("Compact") == compact
	then
		if plot.Frames[slot] ~= frame then
			current:PivotTo(frame)
			plot.Frames[slot] = frame
		end
		return current
	end
	local nextModel = if source then Assets.clone(source, frame) else nil
	if nextModel then
		nextModel:SetAttribute("Compact", compact)
		if key == "Stage_1" and nextModel.PrimaryPart and nextModel.PrimaryPart.Size.X > 20 then
			-- The full-size pallet template shares the large deck's dimensions.
			-- Keep the original FirstGig surface and foot height in this yard.
			local factor = Vector3.new(12.25 / 32, 1.42 / 2.2, 9.44 / 16)
			for _, p in nextModel:GetDescendants() do
				if p:IsA("BasePart") then
					local rel = frame:ToObjectSpace(p.CFrame)
					p.Size = p.Size * factor
					p.CFrame = frame * cf(rel.Position * factor) * rel.Rotation
					p.PivotOffset = cf(p.PivotOffset.Position * factor)
				end
			end
		elseif slot=="Studio" then
   Grid.prepareStudio(nextModel,frame,tonumber(string.match(key or "","%d+")) or 0)
  elseif compact then
			-- Keep the stand human-sized. Side cabinets are ground-mounted.
			for _, p in nextModel:GetDescendants() do
				if
					p:IsA("BasePart")
					and p ~= nextModel.PrimaryPart
					and not p:FindFirstAncestor("MicStand")
					and not p:FindFirstAncestor("DJBooth")
				then
					local rel = frame:ToObjectSpace(p.CFrame)
					local pos = rel.Position
					local side = p:FindFirstAncestor("Left") or p:FindFirstAncestor("Right")
					if side and not p.Name:match("^Monitor") then
						p.CFrame = frame * cf(pos.X, pos.Y - 1.42, pos.Z) * rel.Rotation
					else
						local ratio = if slot == "LightsFX" then 0.56 else 0.68
						if p.Name == "Foot" or p.Name == "Pole" or p.Name == "BackPole" then
							if p.Name == "Foot" then
								pos -= Vector3.new(0, 1.42, 0)
							else
								p.Size += Vector3.new(0, 1.42, 0)
								pos -= Vector3.new(0, 0.71, 0)
							end
						end
						p.CFrame = frame * cf(pos.X * ratio, pos.Y, pos.Z * 0.59) * rel.Rotation
						if p.Name == "Bar" or p.Name == "Cord" then
							p.Size = p.Size * Vector3.new(ratio, 1, 0.59)
						end
					end
				end
			end
		end
		local desk = nextModel:FindFirstChild("DJBooth")
		if desk and desk:IsA("Model") then
			-- Decorative mixer stays behind the artist on the deck, outside the crowd.
			local base = if compact then cf(0, 1.42, plot.Origin:PointToObjectSpace(frame.Position).Z-3.1) else cf(-8, 2.2, if plot.Origin:PointToObjectSpace(frame.Position).Z < -30 then plot.Origin:PointToObjectSpace(frame.Position).Z-6 else -26)
			local delta = plot.Origin * base * (frame * cf(0, 0, -3)):Inverse()
			desk:PivotTo(delta * desk:GetPivot())
		end
		nextModel.Name = "Installed" .. slot
		nextModel:SetAttribute("AssetKey", key)
		nextModel.Parent = plot.Model
	end
	if current then
		current:Destroy()
	end
	plot.Installed[slot] = nextModel
	plot.Sources[slot] = source
	plot.Frames[slot] = frame
	return nextModel
end

function Visuals.apply(
	plot: any,
	stage: number,
	studio: number,
	mic: number,
	lights: number,
	promo: number,
	cars: number
)
	local origin: CFrame = plot.Origin
	local deck = origin * cf(0, 0, if stage>=8 then -66 elseif stage==7 then -45 elseif stage==6 then -32 elseif stage == 1 then -4 else -22)
	-- Keep the unlocked plot, speaker tier and audience capacity. Only swap the set.
 local skin=math.clamp(plot.Model:GetAttribute("VisualStage") or stage,1,stage)
 local set = Visuals.install(plot, "Stage", "Stage", "Stage_" .. skin, deck)
	local mount = deck * cf(0, if skin == 1 then 1.42 else 2.2, 0)
	local sound = Visuals.install(
		plot,
		"MicSound",
		"MicSound",
		if mic > 0 then "MicSound_" .. mic else nil,
		mount
	)
	local fx = Visuals.install(
		plot,
		"LightsFX",
		"LightsFX",
		if lights > 0 then "LightsFX_" .. lights else nil,
		mount
	)
	local recording = Visuals.install(
		plot,
		"Studio",
		"Studio",
		"Studio_" .. studio,
		origin
			* (
				if studio == 0
					then cf(-13, 0, 10)
					elseif stage == 1 then cf(-25.6, 0, 6)
					else cf(if stage >= 4 then -32.25 else -31.5, 0, 2)
			),
		false
	)
	local ad = Visuals.install(
		plot,
		"Promo",
		"Promo",
		if promo > 0 then "Promo_" .. promo else nil,
		origin * cf(-15, 0, 33)
	)
	local gate = Visuals.install(
		plot,
		"Gate",
		"Cars",
		if cars > 0 then "BarrierGate" else nil,
		origin * cf(47.2, 0, -3.5)
	)
	local legacy = plot.Model
	local pad: BasePart = plot.CollectPad
	local booth = origin * cf(-15, 0, 33)
	pad.CFrame = booth * (if promo > 0 then cf(0, 5.5, 2.2) else cf(0, 3.82, 1.85))
	local anchor = ad and ad:FindFirstChild("CashAnchor", true)
	for i, bundle in plot.CashStacks do
		local tower, layer = math.floor((i - 1) / 4), (i - 1) % 4
		local center = if anchor
				and anchor:IsA("Attachment")
				and anchor.Parent
				and anchor.Parent:IsA("BasePart")
			then anchor.Parent.CFrame * anchor.CFrame * cf(0, 0.065, 0.37)
			else pad.CFrame * cf(0, -1.32, 1.38)
		bundle.CFrame = center
			* cf((tower - 1) * 1.05, layer * 0.14, 0)
			* CFrame.Angles(0, tower * 0.08, 0)
	end
	local oldStage = stage > 1 and not set
	for _, name in { "Stage", "StageStep" } do
		local p = legacy:FindFirstChild(name)
		if p then
			p.Transparency = if oldStage then 0 else 1
			p.CanCollide = oldStage
		end
	end
	plot.Pallets.Parent = if set then nil else plot.StarterYard
	for _, name in { "BoomArm", "BoomBeacon", "BoomPost" } do
		local part = legacy:FindFirstChild(name)
		if part then
			local visible = not gate and (cars > 0 or stage >= 4)
			part.Transparency = if visible then 0 else 1
			part.CanCollide = visible and (name == "BoomPost" or name == "BoomArm")
			local tip = part:FindFirstChild("BoomTip")
			if tip then
				tip.Transparency = part.Transparency
			end
		end
	end
	return set, recording, sound, fx, ad
end
return Visuals
