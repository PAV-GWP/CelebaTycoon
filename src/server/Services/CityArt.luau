--!strict
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Rep = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.DataService)
local EconomyMath = require(Rep.Shared.Math.EconomyMath)
local CitySigns = require(script.Parent.CitySigns)
local CityArt = {}
function CityArt.start(): boolean
	local decor = Workspace:FindFirstChild("CelebaCityDecor")
	if not decor or not decor:FindFirstChild("HallOfFame") then
		return false
	end
	CitySigns.start()
	Lighting.ClockTime = 18.83
	Lighting.Brightness = 2.05
	Lighting.Ambient = Color3.fromRGB(155, 161, 196)
	Lighting.OutdoorAmbient = Color3.fromRGB(155, 157, 184)
	Lighting.ColorShift_Top = Color3.fromRGB(238, 232, 248)
	Lighting.ExposureCompensation = 0.29
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 0.35
	local atmosphere = Lighting:FindFirstChild("CelebaAtmosphere")
	if atmosphere and atmosphere:IsA("Atmosphere") then
		atmosphere.Color = Color3.fromHex("A2AAD4")
		atmosphere.Decay = Color3.fromHex("6F668D")
		atmosphere.Glare = 0
		atmosphere.Density = 0.26
	end
	local tone = Lighting:FindFirstChild("CelebaColor")
	if tone and tone:IsA("ColorCorrectionEffect") then
		tone.Brightness = 0.015
		tone.Contrast = 0.04
		tone.Saturation = 0.035
		tone.TintColor = Color3.fromHex("F7F1FF")
	end
	local glow = Lighting:FindFirstChild("CelebaBloom")
	if glow and glow:IsA("BloomEffect") then
		glow.Intensity = 0.24
		glow.Size = 23
		glow.Threshold = 1.05
	end
	local rays = Lighting:FindFirstChild("CelebaSunRays")
	if rays and rays:IsA("SunRaysEffect") then
		rays.Enabled = false
	end
	local boards: { SurfaceGui } = {}
	for _, x in decor.HallOfFame:GetDescendants() do
		if x:IsA("SurfaceGui") and x:GetAttribute("RankMetric") then
			table.insert(boards, x)
		end
	end
	local function set(g: SurfaceGui, key: string, s: string)
		local x = g:FindFirstChild(key)
		if x and x:IsA("TextLabel") then
			x.Text = s
		end
	end
	task.spawn(function()
		while decor.Parent ~= nil do
			local entries: { any } = {}
			for _, p in Players:GetPlayers() do
				local session = DataService.GetSession(p)
				if not session then
					continue
				end
				local profile = session.Profile
				local fans = 0
				for _, a in profile.OwnedCelebs do
					fans += a.Listeners
				end
				table.insert(entries, {
					Id = p.UserId,
					Name = p.DisplayName,
					Fans = fans,
					Income = profile.TotalEarned,
					Shows = p:GetAttribute("ShowsThisServer") or 0,
					Attendance = p:GetAttribute("BestAttendanceThisServer") or 0,
				})
			end
			for _, board in boards do
				local metric = board:GetAttribute("RankMetric") :: string
				table.sort(entries, function(a, b)
					if a[metric] == b[metric] then
						return a.Id < b.Id
					end
					return a[metric] > b[metric]
				end)
				for i = 1, 6 do
					local row = entries[i]
					local v = if row then row[metric] else 0
					set(board, "Player_" .. i, if v > 0 then row.Name else "—")
					set(
						board,
						"Value_" .. i,
						if v > 0
							then (if metric == "Income" then "$" else "") .. EconomyMath.formatNumber(
								v
							)
							else "—"
					)
				end
			end
			task.wait(8)
		end
	end)
	return true
end
return CityArt
