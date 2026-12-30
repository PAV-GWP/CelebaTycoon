--!strict
-- Only static geometry, in-model effects and passive signage are accepted.
local Rep = game:GetService("ReplicatedStorage")
local Dusk = require(Rep.Shared.Systems.DuskLighting)
local Assets = {}
local allowed = {
	Model = true,
	Folder = true,
	Part = true,
	WedgePart = true,
	CornerWedgePart = true,
	MeshPart = true,
	Decal = true,
	Texture = true,
	UnionOperation = true,
	Attachment = true,
	Beam = true,
	ParticleEmitter = true,
	SpotLight = true,
	PointLight = true,
	SurfaceLight = true,
	SurfaceGui = true,
	TextLabel = true,
	Frame = true,
	UIGradient = true,
	UIStroke = true,
	UICorner = true,
	SpecialMesh = true,
	BlockMesh = true,
	CylinderMesh = true,
	SurfaceAppearance = true,
}
function Assets.template(branch: string, key: string): Model?
	local base = Rep:FindFirstChild("CustomAssets")
	local upgrades = base and base:FindFirstChild("Upgrades")
	local folder = upgrades and upgrades:FindFirstChild(branch)
	local item = folder and folder:FindFirstChild(key)
	return if item and item:IsA("Model") then item else nil
end
local function validate(item: Model)
	local family = item.Name:match("^(%a+)_")
	if family == "Stage" then
		local deck = item:FindFirstChild("Deck")
		assert(deck and deck:IsA("BasePart") and deck.CanCollide, "missing stage floor")
	elseif family == "Promo" then
		assert(
			item:FindFirstChild("CashAnchor", true) and item:FindFirstChild("Booth"),
			"missing counter"
		)
	elseif family == "LightsFX" then
		assert(item:FindFirstChild("PAR_1", true), "missing light socket")
	elseif family == "MicSound" then
		assert(
			item:FindFirstChild("MicStand")
				and item:FindFirstChild("Left")
				and item:FindFirstChild("Right"),
			"incomplete sound kit"
		)
	elseif item.Name == "BarrierGate" then
		local boom = item:FindFirstChild("BoomArm")
		assert(boom and boom:IsA("Model") and boom.PrimaryPart, "missing hinge")
	end
	local root = item.PrimaryPart
	assert(root and root:IsDescendantOf(item), "missing root")
	local count = 0
	for _, d in item:GetDescendants() do
		assert((allowed :: { [string]: boolean })[d.ClassName], d.ClassName)
		if d:IsA("BasePart") then
			assert(
				d.Anchored
					and (d.CFrame.Position - root.CFrame.Position).Magnitude < 110
					and d.Size.Magnitude < 120,
				"invalid geometry"
			)
			if d.Transparency < 1 then
				count += 1
				if
					family == "Promo"
					and d:FindFirstAncestor("Booth")
					and table.find({
						"Base",
						"Plinth",
						"Panel",
						"BackWall",
						"Post",
						"Window",
						"BoothCounter",
						"Roof",
					}, d.Name)
				then
					d.CanCollide = true
				end
				if
					family == "LightsFX" and (d.Name == "Pole" or d.Name == "BackPole")
					or family == "MicSound" and d.Name == "Cabinet"
				then
					d.CanCollide = true
				end
				if
					d.Name == "Upright"
					or d.Name == "RearSupport"
					or d.Name == "BoomPost"
					or (item.Name == "BarrierGate" and d.Name == "Rail")
					or d.Name == "Body" and family == "Car"
					or d.Name == "Cabin" and family == "Car"
				then
					d.CanCollide = true
				end
			else
				d.CanCollide = false
			end
			Dusk.tune(d)
			d.CastShadow = false
			d.CanTouch = false
			d.CanQuery = d.CanCollide
		elseif d:IsA("Beam") then
			assert(d.Attachment0 and d.Attachment0:IsDescendantOf(item))
			assert(d.Attachment1 and d.Attachment1:IsDescendantOf(item))
		elseif d:IsA("Light") then
			Dusk.tune(d)
		elseif d:IsA("SurfaceGui") then
			assert(not d.Adornee or d.Adornee:IsDescendantOf(item))
		end
	end
	assert(count > 0 and count <= 500, "empty or oversized")
end
function Assets.clone(source: Model, at: CFrame): Model?
	local item: Model? = nil
	local ok, err = pcall(function()
		local copy = source:Clone()
		item = copy
		validate(copy)
		copy:PivotTo(at)
	end)
	if not ok then
		if item then
			(item :: Model):Destroy()
		end
		warn("Upgrade skipped", source.Name, err)
		return nil
	end
	return item
end
return Assets
