--!strict
-- A client-side LOD for nearby visiting plots. The owner's full crowd has its own controller.
local Players = game:GetService("Players")
local Rep = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Factory = require(Rep.Shared.Systems.CharacterFactory)
local NeighborCrowds = {}
type Entry = { Rig: Model, Joints: Factory.RigJoints, Foot: number, Spawn: number, Slot: number }

function NeighborCrowds.start()
	local assets = Rep:WaitForChild("CustomAssets"):WaitForChild("Fans", 10)
	if not assets then
		return
	end
	local templates: { Model } = {}
	for _, item in assets:GetChildren() do
		if item:IsA("Model") then
			table.insert(templates, item)
		end
	end
	if #templates == 0 then
		return
	end
	local container = Instance.new("Folder")
	container.Name, container.Parent = "NearbyFanLOD", Workspace
	local active: { [Model]: { Entry } } = {}
	local elapsed = 0
	Run.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		local player = Players.LocalPlayer
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local plots = Workspace:FindFirstChild("Plots")
		if not plots or not root or not root:IsA("BasePart") then
			return
		end
		local available: { { Plot: Model, Distance: number } } = {}
		for _, plot in plots:GetChildren() do
			if
				not plot:IsA("Model")
				or plot:GetAttribute("OwnerUserId") == player.UserId
				or plot:GetAttribute("IsConcertActive") ~= true
			then
				continue
			end
			local primary = plot.PrimaryPart
			if not primary then
				continue
			end
			local distance = (primary.Position - root.Position).Magnitude
			if distance <= 120 then
				table.insert(available, { Plot = plot, Distance = distance })
			end
		end
		table.sort(
			available,
			function(a: { Plot: Model, Distance: number }, b: { Plot: Model, Distance: number })
				return a.Distance < b.Distance
			end
		)
		local selected: { [Model]: boolean } = {}
		local now = os.clock()
		for ordinal = 1, math.min(2, #available) do
			local plot = available[ordinal].Plot
			selected[plot] = true
			local origin = plot:GetAttribute("YardOrigin")
			if typeof(origin) ~= "CFrame" then
				continue
			end
			local entries = active[plot] or {}
			active[plot] = entries
			local creationTime = if #entries > 0 then entries[1].Spawn else now
			if #entries < 4 and now - creationTime > #entries * 0.72 then
				local slot = #entries + 1
				local rig = Factory.CreateFanFromCustomModel(
					templates[(slot - 1) % #templates + 1],
					Color3.fromHex("90DADC"),
					origin,
					container
				)
				table.insert(
					entries,
					{
						Rig = rig,
						Joints = Factory.GetRigJoints(rig),
						Foot = (rig:GetAttribute("FootOffset") :: number?) or 3,
						Spawn = now,
						Slot = slot,
					}
				)
			end
			for _, entry in entries do
				local t = now - entry.Spawn
				local a = math.min(t / 4, 1)
				local x = if a < 0.24
					then 12 + (2 - 12) * a / 0.24
					else 2 + (entry.Slot * 2 - 5 - 2) * (a - 0.24) / 0.76
				local z = 43 + (10 + entry.Slot % 2 * 4 - 43) * a
				local bob = if a < 1 then 0 else math.abs(math.sin(t * 5 + entry.Slot)) * 0.23
				entry.Rig:PivotTo(origin * CFrame.new(x, entry.Foot + bob, z))
				local stride = if a < 1 then math.sin(t * 10) * 0.32 else 0
				Factory.SetJointTransform(entry.Joints.LeftHip, CFrame.Angles(stride, 0, 0))
				Factory.SetJointTransform(entry.Joints.RightHip, CFrame.Angles(-stride, 0, 0))
			end
		end
		for plot, entries in active do
			if not selected[plot] then
				for _, entry in entries do
					entry.Rig:Destroy()
				end
				active[plot] = nil
			end
		end
	end)
end
return NeighborCrowds
