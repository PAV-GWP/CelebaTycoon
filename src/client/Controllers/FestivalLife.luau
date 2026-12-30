--!strict
local Rep = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Factory = require(Rep.Shared.Systems.CharacterFactory)
local Decor = require(Rep.Shared.Systems.FestivalDecor)
local Life = {}
local F, V, A, C = CFrame.new, Vector3.new, CFrame.Angles, Color3.fromHex
local pi = math.pi
local dark, gold, cyan, pink = C("23203C"), C("FFC467"), C("46DFF2"), C("FF5191")
local neon = Enum.Material.Neon
local p = Decor.part
local function disc(
	parent: Instance,
	at: CFrame,
	d: number,
	h: number,
	col: Color3,
	lit: boolean?
): Part
	local part = p(
		parent,
		"Record",
		V(h, d, d),
		at * A(0, pi / 2, 0),
		col,
		if lit then neon else Enum.Material.Metal
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end
local function roof(city: Instance, id: number): CFrame
	local block = city:WaitForChild("BrickQuarter"):WaitForChild("Street block " .. id)
	local top = block:WaitForChild("Roof parapet") :: BasePart
	local xyz = top.CFrame.Position
	local dir = if math.abs(xyz.Z) > 200
		then V(0, 0, -math.sign(xyz.Z))
		else V(-math.sign(xyz.X), 0, 0)
	return CFrame.lookAt(xyz + V(0, 0.3, 0), xyz + V(0, 0.3, 0) + dir)
		* F(0, 0, -top.Size.Z / 2 + 2)
end
local function skyline(parent: Instance, city: Instance): (Model, CFrame)
	local at = roof(city, 20) * F(0, 12, 0)
	local vinyl = Instance.new("Model")
	vinyl.Name, vinyl.Parent = "Vinyl", parent
	vinyl.PrimaryPart = disc(vinyl, at, 21, 1, pink, true)
	disc(vinyl, at * F(0, 0, -0.17), 20, 0.96, dark)
	disc(vinyl, at * F(0, 0, -0.67), 7, 0.27, gold, true)
	disc(vinyl, at * F(0, 0, -0.88), 1, 0.2, dark)
	for _, x in { -1, 1 } do
		for i = 1, 3 do
			p(
				vinyl,
				"Glint",
				V(0.19, 4.7, 0.1),
				at * A(0, 0, x * pi / 2 + i * 0.065) * F(0, 6.8, -0.72),
				C("897CB6")
			)
		end
	end
	local hp = roof(city, 27)
	local function arc(i: number): Vector3
		return (
			hp:PointToWorldSpace(V(10 * math.cos(i * pi / 20), 9 + 10 * math.sin(i * pi / 20), 0))
		)
	end
	for i = 1, 20 do
		Decor.rod(parent, arc(i - 1), arc(i), 1.68, dark)
		Decor.rod(parent, arc(i - 1) + hp.LookVector, arc(i) + hp.LookVector, 0.54, cyan, true)
	end
	for _, s in { -1, 1 } do
		for j, col in { dark, cyan, dark } do
			disc(
				parent,
				hp * F(s * (6 + j * 1.6), 5, 0) * A(0, pi / 2, 0),
				if j == 2 then 9.5 else 9,
				1.69,
				col,
				j == 2
			)
		end
	end
	local radio = roof(city, 5) * F(0, 6, 0)
	p(parent, "Cassette deck", V(23, 12, 4), radio, dark)
	p(parent, "Tuning scale", V(21, 0.5, 0.5), radio * F(0, 4.9, -2), pink, neon)
	p(parent, "Handle", V(11, 1, 1), radio * F(0, 9, 0), cyan, neon)
	for _, s in { -1, 1 } do
		p(parent, "Bracket", V(1, 3, 1), radio * F(s * 5, 7.5, 0), dark)
		for i, c in { gold, dark, cyan } do
			disc(
				parent,
				radio * F(s * 6.9, -0.6, -2 - i * 0.23),
				({ 8, 7.3, 2.4 })[i],
				0.52,
				c,
				i ~= 2
			)
		end
	end
	for j = 1, 6 do
		p(parent, "EQ", V(0.54, 2 + j % 3, 0.3), radio * F((j - 3.5) * 0.81, 0, -2.16), gold, neon)
	end
	local guitar = roof(city, 13) * F(0, 7, 0) * A(0, 0, -0.52)
	for _, xy in { V(0, 0, 0), V(-2, 4, 0), V(2, 3, 0) } do
		disc(parent, guitar * F(xy), if xy.Y == 0 then 11 else 7, 1.44, pink, true)
	end
	p(parent, "Fretboard", V(2.4, 18, 1), guitar * F(0, 9, -1), dark)
	for i = 1, 12 do
		p(parent, "Fret", V(2.4, 0.15, 0.28), guitar * F(0, 4 + i, -1.52), gold, neon)
	end
	for j = -1, 1 do
		p(parent, "String", V(0.11, 21, 0.14), guitar * F(j * 0.48, 7.5, -1.68), cyan, neon)
	end
	p(parent, "Headstock", V(3.4, 5, 1.5), guitar * F(0, 19, -1) * A(0, 0, 0.19), gold, neon)
	local mic = roof(city, 8)
	p(parent, "Trophy base", V(10, 2, 7), mic * F(0, 1, 0), dark)
	p(parent, "Stem", V(2, 9, 2), mic * F(0, 6, 0), gold)
	local capsule = mic * F(0, 12, 0) * A(0.36, 0, 0)
	p(parent, "Golden microphone", V(6, 9, 6), capsule, gold, neon).Shape = Enum.PartType.Ball
	for i = -2, 2 do
		p(parent, "Grille", V(4.2, 0.32, 0.4), capsule * F(0, i, -2.86 + i * i * 0.085), dark)
	end
	return vinyl, at
end
function Life.start(parent: Instance)
	local city = parent.Parent
	if not city then
		return
	end
	local vinyl, rest = skyline(parent, city)
	local fans = Rep:WaitForChild("CustomAssets"):WaitForChild("Fans")
	local function npc(
		index: number,
		name: string,
		cf: CFrame,
		scale: number
	): (Model, Factory.RigJoints, number)
		local source = fans:WaitForChild(
			({ "Fan_Green", "Fan_Lilac", "Fan_Skater", "Fan_Stripes" })[index % 4 + 1]
		) :: Model
		local rig = source:Clone()
		rig.Name = name
		Factory.OptimizeNpcHumanoid(rig, false)
		rig:ScaleTo(scale)
		local foot = Factory.GetFootOffset(rig)
		rig:PivotTo(cf * F(0, foot, 0))
		rig.Parent = parent
		return rig, Factory.GetRigJoints(rig), foot
	end
	for i, s in { -1, 1 } do
		npc(
			i,
			"Продавец",
			F(14 * s, 2, -66 * s) * A(0, -s * pi / 2, 0) * F(-2, 0, 1) * A(0, pi, 0),
			0.78
		)
	end
	local walkers: { { rig: Model, joints: Factory.RigJoints, foot: number } } = {}
	for i = 1, 8 do
		local rig, joints, foot = npc(i, "Гость", F(0, 0, 34), 0.95 + i % 3 * 0.045)
		table.insert(walkers, { rig = rig, joints = joints, foot = foot })
	end
	for i, id in { 10, 2 } do
		local at = roof(city, id) * F(0, 0, -1)
		local hero, joints = npc(
			i,
			if i == 1 then "Ночной Страж Бита" else "Акробат",
			at,
			1.55
		)
		for _, d in hero:GetDescendants() do
			if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("Accessory") or d:IsA("Decal") then
				d:Destroy()
			elseif d:IsA("BasePart") and d.Parent == hero then
				d.Color = if i == 1
					then dark
					elseif d.Name:find("Leg") or d.Name:find("Arm") then C("3952B4")
					else C("DE4A47")
			end
		end
		local head = hero:FindFirstChild("Head") :: BasePart
		if i == 1 then
			for j = -2, 2 do
				p(
					parent,
					"Cape",
					V(1, 6, 0.22),
					at * F(j * 0.82, 3, 1.35) * A(-0.23, j * 0.08, j * 0.13),
					dark
				)
			end
			local lens = disc(parent, at * F(-6, 2, 0) * A(pi / 2, 0, 0), 3, 3, gold, true)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = lens, lens
			b.Position = lens.CFrame:VectorToObjectSpace(V(0, 76, 0))
			local beam = Instance.new("Beam")
			beam.FaceCamera, beam.Width0, beam.Width1, beam.Color, beam.Transparency =
				true, 2, 21, ColorSequence.new(gold), NumberSequence.new(0.59, 0.91)
			beam.Attachment0, beam.Attachment1, beam.Parent = a, b, lens
			local note = at * F(-6, 78, 0)
			disc(parent, note, 7, 1, gold, true)
			p(parent, "Note stem", V(1.3, 14, 1), note * F(2.88, 6, 0), gold, neon)
			p(parent, "Flag", V(7, 2, 1), note * F(6, 12, 0) * A(0, 0, -0.2), gold, neon)
		else
			hero:PivotTo(hero:GetPivot() * F(0, -1.24, 0))
			Factory.SetJointTransform(joints.Waist, A(-0.58, 0, 0))
			Factory.SetJointTransform(joints.LeftHip, A(1.13, 0, 0))
			Factory.SetJointTransform(joints.RightHip, A(1.13, 0, 0))
			for _, side in { "Left", "Right" } do
				local knee = hero:FindFirstChild(side .. "Knee", true)
				if knee and knee:IsA("Motor6D") then
					knee.Transform = A(-1.48, 0, 0)
				end
			end
			local antenna = p(parent, "Antenna", V(0.29, 17, 0.29), at * F(12, 8.5, 5), dark)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = hero:FindFirstChild("LeftHand"), antenna
			b.Position = V(0, 8, 0)
			local rope = Instance.new("RopeConstraint")
			rope.Attachment0, rope.Attachment1, rope.Length, rope.Visible, rope.Thickness, rope.Color =
				a, b, 23, true, 0.12, BrickColor.new("Institutional white")
			rope.Parent = antenna
		end
		local visor = p(
			hero,
			"Visor",
			V(1.69, 0.55, 0.44),
			head.CFrame * F(0, 0.15, -0.88),
			if i == 1 then gold else cyan,
			neon
		)
		visor.Anchored, visor.Massless = false, true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = head, visor, visor
	end
	-- Show only the closest inscription when a low camera foreshortens the paving.
	local plates: { BasePart } = {}
	local plaza = city:FindFirstChild("FestivalPlaza")
	local walk = plaza and plaza:FindFirstChild("Walk of Fame")
	if walk then
		for _, tile in walk:GetChildren() do
			local plate = tile:FindFirstChild("Artist inlay")
			if plate and plate:IsA("BasePart") then
				table.insert(plates, plate)
			end
		end
	end
	local caption = Instance.new("BillboardGui")
	caption.Name = "NearbyArtist"
	caption.Enabled = false
	caption.Size = UDim2.fromOffset(174, 30)
	caption.StudsOffsetWorldSpace = V(0, 1.65, 0)
	caption.LightInfluence = 0
	caption.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = C("142339")
	label.BackgroundTransparency = 0.13
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = C("FFF1C0")
	label.AutoLocalize = false
	label.Parent = caption
	Instance.new("UICorner", label)
	local function updateCaption(camera: Camera?)
		if not camera then
			return
		end
		local nearest: BasePart? = nil
		local limit = 23
		for _, plate in plates do
			local delta = plate.CFrame.Position - camera.CFrame.Position
			local distance = delta.Magnitude
			if
				distance < limit
				and distance > 1
				and math.abs(delta.Y) < distance * 0.62
				and delta.Unit:Dot(camera.CFrame.LookVector) > 0.88
			then
				limit = distance
				nearest = plate
			end
		end
		if not nearest then
			caption.Enabled = false
		elseif not caption.Enabled or caption.Adornee ~= nearest then
			caption.Adornee = nearest
			local inscription = nearest and nearest:FindFirstChildWhichIsA("TextLabel", true)
			caption.Enabled = inscription ~= nil
			if inscription then
				label.Text = inscription.Text
			end
		end
	end
	local elapsed = 0
	local connection: RBXScriptConnection?
	connection = Run.Heartbeat:Connect(function(dt)
		if not parent.Parent then
			if connection then
				connection:Disconnect()
			end
			return
		end
		elapsed += dt
		if elapsed < 1 / 24 then
			return
		end
		elapsed = 0
		local t = Workspace:GetServerTimeNow() % 3600
		updateCaption(Workspace.CurrentCamera)
		vinyl:PivotTo(rest * A(0, pi / 2, 0) * A(t * 0.62, 0, 0))
		for i, w in walkers do
			local s = if i % 2 == 0 then 1 else -1
			local phase = t * 0.126 + i * 0.7854
			local x = (5 + 2 * math.cos(phase)) * (if i % 4 < 2 then 1 else -1)
			local z = s * (55 + 26 * math.sin(phase))
			local stride = 0.48 * math.sin(t * 5 + i)
			local pos = V(x, w.foot + 0.08 * math.abs(stride), z)
			w.rig:PivotTo(
				CFrame.lookAt(
					pos,
					pos
						+ V(
							-math.sin(phase) * (if i % 4 < 2 then 1 else -1),
							0,
							s * 13 * math.cos(phase)
						)
				)
			)
			Factory.SetJointTransform(w.joints.LeftHip, A(stride, 0, 0))
			Factory.SetJointTransform(w.joints.RightHip, A(-stride, 0, 0))
			Factory.SetJointTransform(w.joints.LeftShoulder, A(-stride * 0.8, 0, 0))
			Factory.SetJointTransform(w.joints.RightShoulder, A(stride * 0.8, 0, 0))
		end
	end)
end
return Life
