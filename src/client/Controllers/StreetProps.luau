--!strict
local P = {}
local F, A, V, C = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromHex
local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: string,
	base: BasePart?,
	lit: boolean?,
	cyl: boolean?
)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = not base
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	if cyl then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = C(color)
	p.Size = size
	p.CFrame = if base then base.CFrame * cf else cf
	p.Parent = parent
	if base then
		local j = Instance.new("Weld")
		j.Part0 = base
		j.Part1 = p
		j.C0 = cf
		j.Parent = p
	end
	return p
end
local black, cream = "202139", "FFF0CE"
local function cup(root: Instance, cf: CFrame, base: BasePart?)
	local function ring(y: number, h: number, w: number, col: string)
		part(root, "Espresso", V(h, w, w), cf * F(0, y, 0) * A(0, 0, math.pi / 2), col, base, false, true)
	end
	ring(0.29, 0.58, 0.41, cream)
	ring(0.29, 0.27, 0.429, "CC6942")
	ring(0.595, 0.1, 0.475, black)
end
function P.tabletop(folder: Instance, at: Vector3, s: number)
	local cf = F(at) * A(0, s * 0.7, 0)
	cup(folder, cf * F(1.34, 0, 0.4))
	local b = cf * F(-1.25, 0, -0.52)
	part(folder, "Burger Box", V(1.2, 0.43, 1), b * F(0, 0.22, 0), "E88432")
	part(folder, "Fold", V(1.24, 0.11, 1.05), b * F(0, 0.43, 0), cream)
	for i = -1, 1 do
		part(folder, "Print", V(0.13, 0.02, 0.56), b * F(i * 0.25, 0.5, 0), "C04436")
	end
end
function P.dress(e: any)
	local m = e.m
	local k = e.k
	local h = m.RightHand
	local r = m.PrimaryPart
	if k == "Photo" or k == "Phone" then
		local cf = F(0, -0.13, -0.39) * A(-2.08, 0, 0)
		part(m, "Phone", V(0.54, 0.91, 0.095), cf, black, h)
		part(m, "Screen", V(0.46, 0.79, 0.023), cf * F(0, 0, 0.055), "6CFBFC", h, true)
		local lens = part(m, "Lens", V(0.12, 0.12, 0.02), cf * F(-0.14, 0.32, -0.06), "62558B", h)
		if k == "Photo" then
			local l = Instance.new("PointLight")
			l.Enabled = false
			l.Color = C("FFF5DF")
			l.Brightness = 2
			l.Range = 9
			l.Shadows = false
			l.Parent = lens
			e.flash = l
		end
	elseif k == "Coffee" then
		cup(m, F(0, -0.16, -0.29) * A(-2.01, 0, 0), h)
	elseif k == "Skate" then
		local cf = F(0, -e.foot - 0.09, 0) * A(0, -0.78, 0)
		part(m, "Longboard", V(1.26, 0.16, 4.35), cf, black, r)
		part(m, "Pinstripe", V(1.28, 0.07, 4.37), cf * F(0, -0.075, 0), "48F6CE", r, true)
		for _, z in { -1, 1 } do
			part(m, "Kick", V(1.25, 0.16, 0.48), cf * F(0, 0.09, z * 2.35) * A(-z * 0.36, 0, 0), "B86FF5", r)
			for _, x in { -0.54, 0.54 } do
				part(m, "Wheel", V(0.26, 0.41, 0.41), cf * F(x, -0.29, z * 1.54), "FFB64F", r, false, true)
			end
		end
	elseif k == "MC" then
		part(m, "Mic", V(0.78, 0.16, 0.16), F(0, -0.2, -0.37) * A(0, 1.57, 0), black, h, false, true)
		part(m, "Capsule", V(0.29, 0.3, 0.3), F(0, -0.2, -0.79) * A(0, 1.57, 0), "FFD261", h, false, true)
	elseif k == "Vendor" then
		local cf = F(0.44, 0.22, -0.54)
		part(m, "Staff pass", V(0.55, 0.32, 0.045), cf, e.accent, m.UpperTorso)
		part(m, "Badge", V(0.3, 0.06, 0.02), cf * F(0, 0, -0.03), black, m.UpperTorso)
	elseif k == "Pose" then
		for _, i in { -1, 1 } do
			part(m, "Peace", V(0.16, 0.54, 0.2), F(0.17 * i, -0.37, 0) * A(0, 0, i * 0.32), "FFE374", h)
		end
	end
end
function P.box(parent: Instance, cf: CFrame)
	local folder = Instance.new("Folder")
	folder.Name = "SidewalkStudio"
	folder.Parent = parent
	part(folder, "Cabinet", V(3.9, 1.96, 1.42), cf * F(0, 0.99, 0), black)
	for _, x in { -1, 1 } do
		part(folder, "Handle", V(0.14, 0.43, 0.22), cf * F(0.9 * x, 2.1, 0), black)
		for i, d in { 1.38, 1.24, 0.51 } do
			part(
				folder,
				"Speaker",
				V(0.08, d, d),
				cf * F(1.06 * x, 0.99, -0.7 - i * 0.06) * A(0, 1.57, 0),
				({ "49F2DE", "363451", "FFB444" })[i],
				nil,
				i == 1,
				true
			)
		end
	end
	part(folder, "Handle", V(1.92, 0.14, 0.22), cf * F(0, 2.33, 0), black)
	local notes = {}
	for i = 1, 3 do
		local p = part(folder, "Beat", V(0.1, 0.1, 0.1), cf * F(0, 2, 0), black)
		p.Transparency = 1
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromScale(1.3, 1.3)
		g.MaxDistance = 95
		g.Parent = p
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.TextScaled = true
		l.TextColor3 = C(({ "FEBE4D", "FF78C2", "52FFF1" })[i])
		l.Text = if i == 2 then "♫" else "♪"
		l.Parent = g
		table.insert(notes, { gui = g, text = l })
	end
	return notes
end
return P
