--!strict
local Decor = {}
local Dusk = require(script.Parent.DuskLighting)
local V = Vector3.new
function Decor.part(
	parent: Instance,
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, at, color
	p.Material = material or Enum.Material.SmoothPlastic
	if p.Material == Enum.Material.Neon then
		p.Color = Dusk.neon(color)
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow =
		true, false, false, false, false
	p.Parent = parent
	return p
end
function Decor.rod(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	width: number,
	color: Color3,
	neon: boolean?
): Part
	return Decor.part(
		parent,
		"Trim",
		V(width, width, (a - b).Magnitude),
		CFrame.lookAt((a + b) * 0.5, b),
		color,
		if neon then Enum.Material.Neon else Enum.Material.Metal
	)
end
function Decor.sign(
	p: BasePart,
	text: string,
	color: Color3,
	face: Enum.NormalId?,
	distance: number?
)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.MaxDistance = face or Enum.NormalId.Back, 0.3, distance or 150
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.83)
	label.Position = UDim2.fromScale(0.03, 0.085)
	label.BackgroundTransparency, label.TextScaled, label.TextWrapped = 1, true, true
	label.Font, label.Text, label.TextColor3 = Enum.Font.GothamBold, text, color
	label.Parent = gui
end
return Decor
