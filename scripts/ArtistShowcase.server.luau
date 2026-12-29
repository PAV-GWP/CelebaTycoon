--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Systems.CharacterFactory)
local CelebConfig = require(Shared.Config.CelebConfig)
local floor = Instance.new("Part")
floor.Name = "ShowcaseStage"
floor.Size = Vector3.new(46, 1, 16)
floor.Position = Vector3.new(0, -0.5, 0)
floor.Color = Color3.fromRGB(35, 38, 51)
floor.Anchored = true
floor.Parent = workspace
local spawn = Instance.new("SpawnLocation")
spawn.Size = Vector3.new(8, 1, 8)
spawn.Position = Vector3.new(0, 0, 15)
spawn.Transparency = 1
spawn.Anchored = true
spawn.Neutral = true
spawn.Parent = workspace
local rigs = Instance.new("Folder")
rigs.Name = "ArtistShowcase"
rigs.Parent = workspace
for i, def in CelebConfig.List do
	task.spawn(function()
		local model = CharacterFactory.CreateArtist(def.Id, CFrame.new((i - 3) * 8, 0, 0), rigs)
		model:SetAttribute("ShowcaseTier", def.Tier)
		local head = model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local label = Instance.new("BillboardGui")
			label.Size = UDim2.fromOffset(120, 35)
			label.StudsOffset = Vector3.new(0, 2, 0)
			label.AlwaysOnTop = true
			label.Adornee = head
			label.Parent = head
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundTransparency = 1
			text.TextColor3 = Color3.new(1, 1, 1)
			text.TextStrokeTransparency = 0.35
			text.TextSize = 15
			text.Font = Enum.Font.GothamBold
			text.Text = def.CustomAssetName
			text.Parent = label
		end
		print(
			"[ArtistShowcase]",
			def.Id,
			model:GetAttribute("WardrobeSource") or "Fallback",
			model:FindFirstChild("StageMicHandle", true) ~= nil
		)
	end)
end
