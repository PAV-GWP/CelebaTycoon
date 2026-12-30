--!strict
local Workspace = game:GetService("Workspace")
local Sunset = {}
function Sunset.start(parent: Instance)
	local clouds = Instance.new("Clouds")
	clouds.Cover, clouds.Density, clouds.Color = 0.39, 0.42, Color3.fromHex("FFE2DA")
	clouds.Parent = Workspace.Terrain
	-- Translucent cyclorama over the built-in sky. No network textures.
	local key = ColorSequenceKeypoint.new
	local color = Color3.fromHex
	local tint = ColorSequence.new({
		key(0, color("6057CD")),
		key(0.52, color("A985EE")),
		key(0.75, color("EF9DCF")),
		key(0.9, color("FFCD92")),
		key(1, color("FFDFAC")),
	})
	local k = NumberSequenceKeypoint.new
	for i = 1, 16 do
		local panel = Instance.new("Part")
		panel.Name = "Twilight"
		panel.Anchored, panel.CanCollide, panel.CanQuery, panel.CanTouch, panel.CastShadow =
			true, false, false, false, false
		panel.Size = Vector3.new(2 * 860 * math.tan(math.pi / 16), 1050, 0.1)
		panel.CFrame = CFrame.Angles(0, i * math.pi / 8, 0) * CFrame.new(0, 435, 860)
		panel.Transparency = 1
		panel.Parent = parent
		local surface = Instance.new("SurfaceGui")
		surface.Face, surface.LightInfluence, surface.CanvasSize =
			Enum.NormalId.Front, 0, Vector2.new(64, 512)
		surface.Parent = panel
		local frame = Instance.new("Frame")
		frame.BorderSizePixel, frame.BackgroundColor3, frame.Size, frame.Parent =
			0, color("FFFFFF"), UDim2.fromScale(1, 1), surface
		local gradient = Instance.new("UIGradient")
		gradient.Rotation, gradient.Color, gradient.Transparency, gradient.Parent =
			90,
			tint,
			NumberSequence.new({ k(0, 1), k(0.19, 0.42), k(0.75, 0.21), k(1, 0.08) }),
			frame
	end
end
return Sunset
