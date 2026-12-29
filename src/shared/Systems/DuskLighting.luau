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
	pcall(function()
		(lighting :: any).Technology = (Enum :: any).LightingTechnology.Future
	end)
	pcall(function()
		(lighting :: any).LightingStyle = Enum.LightingStyle.Realistic
	end)
	lighting.ClockTime, lighting.GeographicLatitude, lighting.Brightness = 18.15, 28, 1.65
	lighting.Ambient, lighting.OutdoorAmbient = C(62, 58, 86), C(96, 90, 122)
	lighting.ColorShift_Top, lighting.ColorShift_Bottom = C(235, 165, 195), C(58, 52, 85)
	lighting.ExposureCompensation = -0.15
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
	sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt =
		"rbxassetid://264908339", "rbxassetid://264907909", "rbxassetid://264909420"
	sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp =
		"rbxassetid://264909758", "rbxassetid://264908886", "rbxassetid://264907379"
	sky.CelestialBodiesShown, sky.StarCount, sky.Parent = false, 0, lighting
	local atm = Instance.new("Atmosphere")
	atm.Name, atm.Density, atm.Offset = "CelebaAtmosphere", 0.18, 0.2
	atm.Color, atm.Decay, atm.Glare, atm.Haze, atm.Parent =
		C(195, 155, 200), C(92, 72, 130), 0.15, 0.9, lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name, bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Parent =
		"CelebaBloom", 0.14, 14, 1.85, lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name, cc.Brightness, cc.Contrast, cc.Saturation, cc.TintColor, cc.Parent =
		"CelebaColor", 0, 0.08, 0.12, C(248, 242, 255), lighting
end
return Dusk
