--!strict
local Dusk = {}
local C = Color3.fromRGB
function Dusk.neon(color: Color3): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(
		if s < 0.12 then 0.095 else h,
		if s < 0.12 then 0.3 else s * 0.94,
		math.min(0.78, v)
	)
end
function Dusk.tune(part: Instance)
	if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
		local original = part:GetAttribute("DuskSourceColor")
		if typeof(original) ~= "Color3" then
			original = part.Color
			part:SetAttribute("DuskSourceColor", original)
		end
		part.Color = Dusk.neon(original :: Color3)
	elseif part:IsA("Light") then
		part.Shadows = false
		part.Brightness = math.min(part.Brightness, if part:IsA("PointLight") then 1.15 else 2.2)
	end
end

function Dusk.install(lighting: Lighting)
	lighting.ClockTime, lighting.GeographicLatitude, lighting.Brightness = 17.45, 28, 2.15
	lighting.Ambient, lighting.OutdoorAmbient = C(98, 92, 134), C(132, 122, 158)
	lighting.ColorShift_Top, lighting.ColorShift_Bottom = C(255, 185, 210), C(95, 86, 130)
	lighting.ExposureCompensation = 0.05
	lighting.EnvironmentDiffuseScale, lighting.EnvironmentSpecularScale = 0.65, 0.45
	lighting.GlobalShadows = true
	for _, child in lighting:GetChildren() do
		if
			child:IsA("Sky")
			or child:IsA("Atmosphere")
			or child:IsA("BloomEffect")
			or child:IsA("ColorCorrectionEffect")
			or child:IsA("SunRaysEffect")
		then
			child:Destroy()
		end
	end
	local sky = Instance.new("Sky")
	sky.Name = "CelebaTwilight"
	sky.CelestialBodiesShown, sky.StarCount, sky.Parent = true, 0, lighting
	local atm = Instance.new("Atmosphere")
	atm.Name, atm.Density, atm.Offset = "CelebaAtmosphere", 0.16, 0.28
	atm.Color, atm.Decay, atm.Glare, atm.Haze, atm.Parent =
		C(245, 190, 215), C(135, 105, 175), 0.30, 1.2, lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name, bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Parent =
		"CelebaBloom", 0.18, 16, 1.65, lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name, cc.Brightness, cc.Contrast, cc.Saturation, cc.TintColor, cc.Parent =
		"CelebaColor", 0, 0.08, 0.12, C(248, 242, 255), lighting
end
return Dusk
