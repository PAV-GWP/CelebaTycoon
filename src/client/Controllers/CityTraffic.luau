--!strict
-- Client-only street dressing. Shared clock means players see the same flow, with no networked physics.
local Rep = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Route =
	require(Rep:WaitForChild("Shared"):WaitForChild("Systems"):WaitForChild("CityTrafficRoute"))
local FestivalSky = require(script.Parent.FestivalSky)
local Decor = require(Rep.Shared.Systems.FestivalDecor)
local Dusk = require(Rep.Shared.Systems.DuskLighting)
local NewTraffic = {}
local V, C, F = Vector3.new, Color3.fromHex, CFrame.new
local function part(
	parent: Model,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = if mat == Enum.Material.Neon then Dusk.neon(color) else color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
local function makeCar(i: number, parent: Folder): Model
	local palette =
		{ "92708A", "577B9E", "A98865", "785859", "697F76", "8A8D9A", "55617B", "795A76", "AD7A62" }
	local color = C(palette[i])
	local ink = C("282C37")
	local metal = Enum.Material.Metal
	local m = Instance.new("Model")
	m.Name = "StreetCar_" .. i
	local extended = i % 4 == 0
	local length = if extended then 8.5 else 7.3
	local roof = if extended then 2.92 else 2.53
	local marker = part(m, "RoadPivot", V(0.08, 0.08, 0.08), F(), ink, metal)
	marker.Transparency = 1
	m.PrimaryPart = marker
	part(m, "Lower sill", V(3.64, 0.42, length - 0.23), F(0, 0.66, 0), ink, metal)
	part(m, "Painted body", V(3.7, 1.10, length), F(0, 1.30, 0), color, metal)
	part(
		m,
		"Hood",
		V(3.5, 0.20, 2.18),
		F(0, 1.92, -length * 0.28) * CFrame.Angles(-0.045, 0, 0),
		color,
		metal
	)
	part(m, "Roof", V(3.10, 0.196, length * 0.42), F(0, roof, 0.36), color, metal)
	part(
		m,
		"Windshield",
		V(2.84, 0.77, 0.13),
		F(0, (roof + 1.9) / 2, -length * 0.19) * CFrame.Angles(-0.33, 0, 0),
		C("38405A"),
		Enum.Material.Glass
	)
	part(
		m,
		"Rear glass",
		V(2.86, 0.75, 0.12),
		F(0, (roof + 1.9) / 2, length * 0.28) * CFrame.Angles(0.29, 0, 0),
		C("333A50"),
		Enum.Material.Glass
	)
	for _, s in { -1, 1 } do
		part(
			m,
			"Side glass",
			V(0.10, roof - 1.94, length * 0.39),
			F(s * 1.50, (roof + 1.89) / 2, 0.40),
			C("35445D"),
			Enum.Material.Glass
		)
		part(
			m,
			"Door pillar",
			V(0.121, roof - 1.9, 0.12),
			F(s * 1.56, (roof + 1.9) / 2, 0.38),
			ink,
			metal
		)
		part(m, "Mirror", V(0.37, 0.26, 0.45), F(s * 1.91, 2.04, -length * 0.157), color, metal)
		for _, j in { -1, 1 } do
			local z = j * length * 0.277
			part(
				m,
				"Tire",
				V(0.48, 1.41, 1.41),
				F(s * 1.72, 0.72, z),
				ink,
				Enum.Material.Rubber,
				Enum.PartType.Cylinder
			)
			part(
				m,
				"Hub",
				V(0.17, 0.70, 0.70),
				F(s * 1.985, 0.72, z),
				C("8F94A3"),
				metal,
				Enum.PartType.Cylinder
			)
		end
		part(
			m,
			"Headlight",
			V(0.62, 0.19, 0.075),
			F(s * 1.26, 1.52, -length * 0.5 - 0.045),
			C("F9DEAA"),
			Enum.Material.Neon
		)
		part(
			m,
			"Tail light",
			V(0.63, 0.17, 0.075),
			F(s * 1.25, 1.48, length * 0.5 + 0.045),
			C("FF566B"),
			Enum.Material.Neon
		)
	end
	part(m, "Front grille", V(1.37, 0.25, 0.115), F(0, 1.44, -length * 0.5 - 0.02), ink, metal)
	part(m, "Rear bumper", V(3.72, 0.20, 0.18), F(0, 0.83, length * 0.5), ink, metal)
	m.Parent = parent
	return m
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
		FestivalSky.start(folder)
		local outer = Route.make(131, 185, 10)
		local inner = Route.make(121, 175, 10)
		local cars: { Motion } = {}
		for i = 1, 9 do
			local t = if i <= 5 then outer else inner
			local slot = if i <= 5 then i - 1 else i - 6
			local n = if i <= 5 then 5 else 4
			table.insert(cars, {
				Car = makeCar(i, folder),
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
					other:PivotTo(F(-83, 122, 193) * body:GetPivot().Rotation)
					other.Parent = folder
					table.insert(skyBodies, other)
					for n, rig in { body, other } do
						local envelope = rig:FindFirstChild("Main envelope")
						if envelope and envelope:IsA("BasePart") then
							for _, side in { -1, 1 } do
								local placard = Decor.part(
									rig,
									"Airship placard",
									V(12, 1.8, 0.12),
									envelope.CFrame * F(0, 0, side * (envelope.Size.Z / 2 + 0.07)),
									C("6A496E")
								)
								Decor.sign(
									placard,
									if n == 1 then "CELEBA CITY" else "FESTIVAL",
									C("FFECC9"),
									if side == 1 then Enum.NormalId.Back else Enum.NormalId.Front,
									460
								)
							end
						end
					end
					break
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
				local pos = V(x, 0.015, z)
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
		end)
	end)
end
return NewTraffic
