--!strict
-- The Renderer, not replication, calculates TextBounds. Recover from an undersized
-- autoscale result after the face streams in, without rescaling other world text.
local Workspace = game:GetService("Workspace")
local controller = {}
-- Each plot has a local frame. Both sides of the street use that same convention.
-- Rotate text only on this client. Never rotate or replicate the stone, never fight camera control.
local labels: {[TextLabel]:BasePart} = {}
local function orient()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local right = camera.CFrame.RightVector
    for label,stone in labels do
        if not label.Parent or not stone:IsDescendantOf(Workspace) then
            labels[label] = nil
        else
            local dot = right:Dot(stone.CFrame.LookVector)
            if math.abs(dot) > 0.18 then
                local angle = if dot < 0 then 180 else 0
                if label.Rotation ~= angle then label.Rotation = angle end
            end
        end
    end
end

local function watchLabel(instance: Instance)
	if not instance:IsA("TextLabel") then
		return
	end
	local gui = instance.Parent
	if not gui or not gui:IsA("SurfaceGui") then
		return
	end
	local mosaic = gui.Name == "Inlay"
		and (instance.Name == "OwnerNameLabel" or instance.Name == "Relief")
	local star = gui.Name == "Inscription" and instance.Name == "Artist"
	if not mosaic and not star then
		return
	end

	local stone = gui.Parent
    if mosaic and stone and stone:IsA("BasePart") then
        labels[instance] = stone
    end
    local fallback = false
	local function repair()
		if not instance.Parent or gui.Parent == nil then
			return
		end
		local pixels = instance.TextBounds.Y
		if not fallback and (pixels <= 0 or pixels >= 22 or instance.AbsoluteSize.Y < 44) then
			return
		end
		local length = utf8.len(instance.Text) or #instance.Text
		if length == 0 then
			return
		end
		fallback = true
		instance.TextScaled = false
		local budget = if mosaic then 865 else 850
		instance.TextSize = math.clamp(math.floor(budget / length), 24, 96)
	end
	instance:GetPropertyChangedSignal("TextBounds"):Connect(repair)
	instance:GetPropertyChangedSignal("Text"):Connect(function()
		task.defer(repair)
	end)
	task.defer(repair)
end

function controller.Start()
    local elapsed=0
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed += dt
        if elapsed >= .08 then
            elapsed = 0
            orient()
        end
    end)
	for _, name in { "CelebaCityDecor", "Plots" } do
		task.spawn(function()
			local folder = Workspace:WaitForChild(name, 25)
			if not folder then
				return
			end
			folder.DescendantAdded:Connect(watchLabel)
			for _, child in folder:GetDescendants() do
				watchLabel(child)
			end
		end)
	end
end

return controller
