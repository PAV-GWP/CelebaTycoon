--!strict
-- Client-only street dressing. Shared clock means players see the same flow, with no networked physics.
local Rep = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Route =
	require(Rep:WaitForChild("Shared"):WaitForChild("Systems"):WaitForChild("CityTrafficRoute"))
local SkyLifeController = require(script.Parent.SkyLifeController)
local Dusk = require(Rep.Shared.Systems.DuskLighting)
local NewTraffic = {}
local V, C, F = Vector3.new, Color3.fromHex, CFrame.new
-- Every template is authored with the road pivot on the ground, headlights -Z.
local function streetCar(i:number, parent:Folder):Model
    local templates = Rep:WaitForChild("CustomAssets"):WaitForChild("Environment")
    local source = templates:WaitForChild("TrafficCar_" .. (1+(i-1)%5)) :: Model
    local car = source:Clone()
    car.Name = "StreetCar_" .. i
    for _, piece in car:GetDescendants() do
        if piece:IsA("BasePart") then
            piece.Anchored = true
            piece.CanTouch, piece.CanCollide, piece.CanQuery, piece.CastShadow = false, false, false, false
            Dusk.tune(piece)
        end
    end
    car:PivotTo(F(0,-120,0))
    car.Parent = parent
    return car
end
type Motion = { Car: Model, Track: Route.Loop, Speed: number, Offset: number }
function NewTraffic.start()
	task.spawn(function()
		local city = Workspace:WaitForChild("CelebaCityDecor", 45)
		if not city or city:FindFirstChild("CityTrafficLocal") then
			return
		end
		local folder = Instance.new("Folder")
		folder.Name = "CityTrafficLocal"
		folder.Parent = city
		require(script.Parent.Sunset).start(folder)
		task.spawn(SkyLifeController.start, folder)
		task.spawn(require(script.Parent.FestivalLife).start, folder)
		local outer = Route.make(199, 209, 10)
		local inner = Route.make(189, 199, 10)
		local cars: { Motion } = {}
		for i = 1, 9 do
			local t = if i <= 5 then outer else inner
			local slot = if i <= 5 then i - 1 else i - 6
			local n = if i <= 5 then 5 else 4
			table.insert(cars, {
				Car = streetCar(i, folder),
				Track = t,
				Speed = if i <= 5 then 25 else -22,
				Offset = t.Total * (slot / n + 0.035),
			})
		end
		local sky = city:WaitForChild("SkyTraffic", 12)
		local flying: { { Body: Model, Start: CFrame, Airship: boolean, Phase: number } } = {}
		if sky then
			local skyBodies = sky:GetChildren()
			for _, body in skyBodies do
				if body:IsA("Model") and string.sub(body.Name, 1, 7) == "Airship" then
					local other = body:Clone()
					other.Name = "Airship_Festival"
					other:PivotTo(F(-83, 101, 193) * body:GetPivot().Rotation)
					other.Parent = folder
					table.insert(skyBodies, other)
					local third = body:Clone()
					third.Name = "Airship_Live"
					third:PivotTo(F(-169, 153, 16) * body:GetPivot().Rotation)
					third.Parent = folder
					table.insert(skyBodies, third)
					local paint = { C("008D9F"), C("CE465D"), C("585CC5") }
					for n, rig in { body, other, third } do
						for _, panel in rig:GetChildren() do
							if
								panel:IsA("BasePart")
								and (
									panel.Name == "Livery"
									or panel.Name == "Swept fin"
									or panel.Name == "Fin root"
									or panel.Name == "Motor"
									or panel.Name == "Lower chine"
								)
							then
								panel.Color = paint[n]
							end
						end
					end
					break
				end
			end
			local source = sky:FindFirstChild("Balloon_Orchid")
			if source and source:IsA("Model") then
				for i, point in
					{
						V(-130, 88, 84),
						V(88, 93, -84),
						V(-58, 134, 144),
						V(143, 149, 43),
						V(-15, 104, -113),
					}
				do
					local clone = source:Clone()
					clone.Name = "Sunrise_" .. i
					clone:ScaleTo(0.72 + i * 0.086)
					clone:PivotTo(F(point))
					for _, d in clone:GetChildren() do
						if d:IsA("BasePart") and d.Name == "Ripstop envelope" then
							d.Color = Color3.fromHSV(i / 5, 0.59, 1)
						end
					end
					clone.Parent = folder
					table.insert(skyBodies, clone)
				end
			end
			for i, p in skyBodies do
				if p:IsA("Model") then
					table.insert(flying, {
						Body = p,
						Start = p:GetPivot(),
						Airship = string.sub(p.Name, 1, 7) == "Airship",
						Phase = i * 0.99,
					})
				end
			end
		end
		local rotors: { { part: BasePart, rig: Model, offset: CFrame } } = {}
		for _, item in flying do
			if item.Airship then
				for _, piece in item.Body:GetDescendants() do
					if piece:IsA("BasePart") and piece.Name == "Propeller" then
						table.insert(rotors, {
							part = piece,
							rig = item.Body,
							offset = item.Body:GetPivot():ToObjectSpace(piece.CFrame),
						})
					end
				end
			end
		end
		local faded:{[Model]:boolean}={}
        local elapsed = 1
		local binding: RBXScriptConnection? = nil
		binding = RunService.Heartbeat:Connect(function(dt: number)
			if not city.Parent then
				if binding then
					binding:Disconnect()
				end
				return
			end
			elapsed += dt
			if elapsed < (1 / 30) then
				return
			end

			elapsed = 0
			local t = Workspace:GetServerTimeNow() - 1798500000
			for _, motion in cars do
				local x, z, dx, dz = Route.sample(motion.Track, t * motion.Speed + motion.Offset)
				local dir = if motion.Speed > 0 then 1 else -1
				local pos = V(x, 0, z)
				motion.Car:PivotTo(CFrame.lookAt(pos, pos + V(dx * dir, 0, dz * dir)))
			end
			for _, item in flying do
				local angle = t * (if item.Airship then 0.016 else 0.023) + item.Phase
				local dx = if item.Airship then 56 else 12
				local dz = if item.Airship then 19 else 9
				local pos = item.Start.Position
					+ V(
						math.sin(angle) * dx,
						math.sin(angle * 1.45) * (if item.Airship then 4.5 else 7),
						math.cos(angle) * dz
					)
				local cam=Workspace.CurrentCamera
                local hide=cam~=nil and (cam.CFrame.Position-pos).Magnitude < (if item.Airship then 36 else 28)
                if (faded[item.Body]==true)~=hide then
                    faded[item.Body]=hide
                    for _,d in item.Body:GetDescendants() do
                        if d:IsA("BasePart") then d.LocalTransparencyModifier=if hide then 1 else 0 end
                    end
                end
                if item.Airship then
     local motion = V(math.cos(angle) * dx, 0, -math.sin(angle) * dz)
					local yaw = item.Body:GetAttribute("TrafficYaw")
					item.Body:PivotTo(
						CFrame.lookAt(pos, pos + motion)
							* CFrame.Angles(
								0,
								math.rad(if typeof(yaw) == "number" then yaw else 0),
								math.sin(angle) * 0.024
							)
					)
				else
					item.Body:PivotTo(
						F(pos)
							* item.Start.Rotation
							* CFrame.Angles(
								0,
								math.sin(angle) * 0.12,
								math.sin(angle * 1.3) * 0.035
							)
					)
				end
			end
			for _, rotor in rotors do
				rotor.part.CFrame = rotor.rig:GetPivot() * rotor.offset * CFrame.Angles(t * 9, 0, 0)
			end
		end)
	end)
end
return NewTraffic
