--!strict
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Systems.CharacterFactory)
local StagePerformance = require(Shared.Systems.StagePerformance)
local rigs = workspace:WaitForChild("ArtistShowcase")
RunService:BindToRenderStep("ArtistShowcaseCamera", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 7, -32), Vector3.new(0, 3, 0))
	end
end)
local known: { [Model]: { base: CFrame, joints: CharacterFactory.RigJoints, tier: number } } = {}
local started = os.clock()
RunService.Heartbeat:Connect(function()
	for _, model in rigs:GetChildren() do
		if model:IsA("Model") then
			local tier = model:GetAttribute("ShowcaseTier")
			if typeof(tier) ~= "number" then
				continue
			end
			local rig = known[model]
			if not rig then
				rig = {
					base = model:GetPivot(),
					joints = CharacterFactory.GetRigJoints(model),
					tier = tier,
				}
				known[model] = rig
			end
			local beat = (os.clock() - started) * (96 + rig.tier * 6) / 60
			model:PivotTo(
				rig.base * CFrame.new(0, StagePerformance.Bob(beat, rig.tier, true, 0), 0)
			)
			StagePerformance.Apply(rig.joints, beat, rig.tier, true, 0)
		end
	end
end)
