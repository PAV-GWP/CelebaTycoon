--!strict
local Lighting = game:GetService("Lighting")

local Workspace = game:GetService("Workspace")

local CityArt = require(script.Parent.CityArt)
local FestivalWorld = require(script.Parent.FestivalWorld)
local Resize = require(script.Parent.WorldResize)
local Dusk = require(game:GetService("ReplicatedStorage").Shared.Systems.DuskLighting)
local WorldService = {}

function WorldService.Init()
	Dusk.install(Lighting)
	local plate = Workspace:FindFirstChild("Baseplate")
	if plate and plate:IsA("BasePart") and Workspace:FindFirstChild("CelebaCityDecor") then
		plate.Transparency = 1
		plate.CanCollide = false
	end
	local existing = Workspace:FindFirstChild("CelebaCityDecor")
	if existing then Resize.Apply(existing) end
	if CityArt.start() then
		FestivalWorld.start(Workspace:WaitForChild("CelebaCityDecor"))
		return
	end

	-- Keep a traversable surface if a partial Studio sync has omitted the baked city.
	local city = Workspace:FindFirstChild("CelebaCityDecor") or Instance.new("Folder")
	city.Name = "CelebaCityDecor"
	city.Parent = Workspace
	FestivalWorld.start(city)
end
return WorldService
