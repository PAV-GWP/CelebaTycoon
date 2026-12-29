--!strict
-- All animated hardware is local. ShowTiming results arrive from ConcertService.
local Rep = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local World = game:GetService("Workspace")
local Artists = require(Rep.Shared.Config.CelebConfig)
local Localization = require(Rep.Shared.Config.Localization)
local Effects = {}
local cache: { [Model]: any } = {}
local colors = {
	Smoke = "A3CFE3",
	Spark = "FFBE52",
	Flame = "FF7435",
	Confetti = "39D8DE",
	Firework = "E99950",
}
local function nozzle(a: Attachment, kind: string)
	local p = Instance.new("ParticleEmitter")
	p.Name = "Show" .. kind
	p.Enabled = false
	p.Rate = 0
	p.LightEmission = if kind == "Spark" then 0.65 else 0.28
	p.Color = ColorSequence.new(
		Color3.fromHex(colors[kind]),
		Color3.fromHex(if kind == "Confetti" then "FF509D" else "FFD190")
	)
	p.EmissionDirection = Enum.NormalId.Top
	p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	p.Lifetime = NumberRange.new(0.45, 0.7)
	p.Speed = NumberRange.new(16, 23)
	p.Acceleration = Vector3.new(0, -29, 0)
	p.SpreadAngle = Vector2.new(9, 9)
	p.Size = NumberSequence.new(0.32, 0.08)
	if kind == "Smoke" then
		p.Texture = "rbxasset://textures/particles/smoke_main.dds"
		p.Size = NumberSequence.new(0.8, 3.8)
		p.Transparency = NumberSequence.new(0.38, 1)
		p.Acceleration = Vector3.zero
	elseif kind == "Flame" then
		p.Texture = "rbxasset://textures/particles/fire_main.dds"
		p.Size = NumberSequence.new(1.7, 0.35)
		p.Lifetime = NumberRange.new(0.22, 0.42)
		p.Acceleration = Vector3.zero
	elseif kind == "Confetti" or kind == "Firework" then
		p.SpreadAngle = Vector2.new(32, 32)
		p.Lifetime = NumberRange.new(1, 1.5)
		p.RotSpeed = NumberRange.new(-220, 220)
		p.Size = NumberSequence.new(0.48, 0.28)
	end
	p.Parent = a
	return p
end
local function attach(r: any, a: Attachment)
	local kind, index = a.Name:match("^(%a+)_(%d+)$")
	if not kind then
		return
	end
	if colors[kind] then
		local p = nozzle(a, kind)
		r.jets[p] = kind
		table.insert(r.created, p)
		return
	end
	local lens = a.Parent
	if not lens or not lens:IsA("BasePart") then
		return
	end
	if kind == "PAR" then
		local light = Instance.new("SpotLight")
		light.Angle = 52
		light.Range = 32
		light.Brightness = 1.1
		light.Shadows = false
		light.Color = Color3.fromHex("FFCF98")
		light.Parent = a
		table.insert(r.created, light)
		table.insert(r.par, light)
	elseif kind == "Beam" or kind == "Laser" then
		local laser = kind == "Laser"
		local target = Instance.new("Attachment")
		target.Name = "RayEnd"
		target.CFrame = a.CFrame * CFrame.new(0, 0, -29)
		target.Parent = lens
		local b = Instance.new("Beam")
		b.Attachment0 = a
		b.Attachment1 = target
		b.FaceCamera = true
		b.Segments = 1
		b.Width0 = if laser then 0.06 else 0.64
		b.Width1 = if laser then 0.11 else 4.2
		b.Transparency = NumberSequence.new(0.72, 1)
		b.LightEmission = 0.3
		b.Color = ColorSequence.new(lens.Color)
		b.Parent = a
		table.insert(r.created, b)
		table.insert(r.created, target)
		local mount = lens.Parent
		local head = mount and mount:FindFirstChild("Head")
		if not laser and head and head:IsA("BasePart") then
			table.insert(r.heads, {
				head = head,
				base = head.CFrame,
				lens = lens,
				rel = head.CFrame:ToObjectSpace(lens.CFrame),
				phase = tonumber(index),
			})
		end
	end
end
local function clear(plot: Model)
	local r = cache[plot]
	if not r then
		return
	end
	cache[plot] = nil
	for _, d in r.created do
		d:Destroy()
	end
	for _, h in r.heads do
		h.head.CFrame = h.base
		h.lens.CFrame = h.base * h.rel
	end
	for led, color in r.led do
		led.Color = color
	end
	for bar, size in r.bars do
		bar.Size = size
	end
	for label, original in r.signs do
		label.Text = original
	end
end
local function bind(plot: Model)
	local stage = plot:FindFirstChild("InstalledStage")
	local fx = plot:FindFirstChild("InstalledLightsFX")
	local sound = plot:FindFirstChild("InstalledMicSound")
	local ad = plot:FindFirstChild("InstalledPromo")
	local id = plot:GetAttribute("ActiveArtistId")
	local r = cache[plot]
	if r and r.stage == stage and r.fx == fx and r.sound == sound and r.ad == ad and r.id == id then
		return r
	end
	clear(plot)
	local artist = if typeof(id) == "string" then Artists.ById[id] else nil
	local title = if artist then Localization.Get("EN", artist.NameKey) else "CELEBA"
	local rig: any = {
		stage = stage,
		fx = fx,
		sound = sound,
		ad = ad,
		id = id,
		created = {},
		heads = {},
		led = {},
		bars = {},
		jets = {},
		par = {},
		signs = {},
		flash = 0,
		bpm = if artist then artist.BPM or 110 else 110,
		title = title,
	}
	cache[plot] = rig
	for _, m in { stage, fx, sound, ad } do
		if m then
			for _, d in m:GetDescendants() do
				if d:IsA("Attachment") then
					attach(rig, d)
				elseif d:IsA("Frame") and d.Name:match("^Bar_") then
					rig.bars[d] = d.Size
				elseif d:IsA("BasePart") and d.Name == "PulseLED" then
					rig.led[d] = d.Color
				elseif
					d:IsA("TextLabel")
					and (
						d.Name == "ArtistLabel"
						or d.Name == "PortalLabel"
						or d.Name == "ArtistName"
					)
				then
					rig.signs[d] = d.Text
					d.Text = title
				end
			end
		end
	end
	return rig
end
function Effects.hit(plot: Model?, result: string, hype: number)
	if not plot or plot:GetAttribute("IsConcertActive") ~= true then
		return
	end
	local r = bind(plot)
	for label in r.signs do
		if label.Name == "ArtistLabel" then
			label.Text = string.format(
				"%s • LV %d • ×%.2f",
				r.title,
				(plot:GetAttribute("StageLevel") :: number?) or 1,
				hype
			)
		end
	end
	if result == "Miss" then
		return
	end
	r.flash = os.clock() + 0.18
	for p, kind in r.jets do
		if kind == "Smoke" then
			p:Emit(9)
		elseif kind == "Spark" and result == "Perfect" then
			p:Emit(18)
		elseif kind == "Flame" and result == "Perfect" then
			p:Emit(14)
		elseif (kind == "Confetti" or kind == "Firework") and hype >= 2 then
			p:Emit(18)
		end
	end
end
local function update(r: any, t: number)
	local beat = t * r.bpm / 60
	for _, h in r.heads do
		local swing = math.sin(t * 1.35 + h.phase * 1.6)
		local at = h.base * CFrame.Angles(0.17 + 0.11 * math.sin(t + h.phase), 0.54 * swing, 0)
		h.head.CFrame = at
		h.lens.CFrame = at * h.rel
	end
	local pulse = 0.72 + 0.28 * math.cos(beat * math.pi * 2)
	for led, c in r.led do
		led.Color = Color3.new(c.R * pulse, c.G * pulse, c.B * pulse)
	end
	for bar, size in r.bars do
		bar.Size = UDim2.fromScale(
			size.X.Scale,
			0.13 + 0.68 * math.abs(math.sin(beat * 2 + bar.Position.X.Scale * 9))
		)
	end
	for _, lamp in r.par do
		lamp.Brightness = if t < r.flash then 1.65 else 0.85 + 0.28 * pulse
	end
end
local nextFrame, scan = 0, 0
Run.Heartbeat:Connect(function()
	local t = os.clock()
	if t < nextFrame then
		return
	end
	nextFrame = t + 1 / 30
	if t >= scan then
		scan = t + 0.25
		local plots = World:FindFirstChild("Plots")
		local camera = World.CurrentCamera
		if plots and camera then
			for _, plot in plots:GetChildren() do
				local anchor = plot:FindFirstChild("ArtistAnchor")
				if plot:IsA("Model") and anchor and anchor:IsA("BasePart") then
					if
						plot:GetAttribute("IsConcertActive") == true
						and (anchor.Position - camera.CFrame.Position).Magnitude < 165
					then
						bind(plot)
					else
						clear(plot)
					end
				end
			end
		end
	end
	for plot, r in cache do
		if not plot.Parent or plot:GetAttribute("IsConcertActive") ~= true then
			clear(plot)
		else
			update(r, t)
		end
	end
end)
return Effects
