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
		if laser then b.Enabled=false; table.insert(r.dome,b) end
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
 if r.crown and r.crown.Parent then r.crown:PivotTo(r.crownBase) end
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
	local title = if artist then Localization.Get("EN", artist.NameKey) else "Скоро шоу"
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
	rig.dome = {}
 rig.washes={}
 if stage and (plot:GetAttribute("StageLevel") or 0)>=8 and not World:GetAttribute("LightMode") then
  local deck=stage:FindFirstChild("Deck")
  if deck and deck:IsA("BasePart") then
   local crown=stage:FindFirstChild("OrbitCrown")
   if crown and crown:IsA("Model") then rig.crown=crown;rig.crownBase=crown:GetPivot() end
   for _,part in stage:GetChildren() do
    if part.Name~="PARMount" or not part:IsA("BasePart") then continue end
    local source=Instance.new("Attachment",part)
    local target=Instance.new("Attachment",deck)
    local beam=Instance.new("Beam")
    local x=deck.CFrame:PointToObjectSpace(part.Position).X
    local tint=Color3.fromHex(if math.abs(x)>19 then "FFD491" elseif x<0 then "80E2FF" else "E3B2FF")
    beam.Color=ColorSequence.new(tint)
    beam.Width0=.7;beam.Width1=5.1;beam.FaceCamera=true;beam.Segments=2
    beam.LightEmission=.94;beam.LightInfluence=0
    beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.27),NumberSequenceKeypoint.new(.16,.76),NumberSequenceKeypoint.new(1,.96)})
    beam.Attachment0=source;beam.Attachment1=target;beam.Parent=part
    table.insert(rig.washes,{target=target,x=x})
    table.insert(rig.created,beam);table.insert(rig.created,source);table.insert(rig.created,target)
   end
  end
 end
	local anchor=plot:FindFirstChild("ArtistAnchor")
	if anchor and anchor:IsA("BasePart") then
		local roof=Instance.new("Attachment")
		local level=math.clamp((plot:GetAttribute("StageLevel") :: number?) or 1,1,15)
		local roofHeight=if stage then stage:GetAttribute("RoofHeight") else nil
		roof.Position=Vector3.new(0,if typeof(roofHeight)=="number" then roofHeight else ({4,7,14,16,30})[math.min(level,5)],0)
		roof.Parent=anchor
		rig.roof=nozzle(roof,"Firework")
		rig.rain=nozzle(roof,"Confetti")
		local jet=Instance.new("Attachment")
		jet.Position=Vector3.new(-3,0,0)
		jet.Parent=anchor
		rig.spark=nozzle(jet,"Spark")
		local light=Instance.new("PointLight")
		light.Brightness=0
		light.Range=16
		light.Shadows=false
		light.Parent=jet
		rig.keyLight=light
		table.insert(rig.created,roof)
		table.insert(rig.created,jet)
	end
	local floor = plot:FindFirstChild("FloorBase")
	local origin = plot:GetAttribute("YardOrigin")
	if
		floor
		and floor:IsA("BasePart")
		and typeof(origin) == "CFrame"
		and ((plot:GetAttribute("StageLevel") :: number?) or 1) >= 10
	then
		for i = 1, 8 do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent = floor
			b.Parent = floor
			a.WorldPosition = origin:PointToWorldSpace(
				Vector3.new(if i % 2 == 0 then 41 else -41, 12, -50 + i * 5)
			)
			b.WorldPosition = origin:PointToWorldSpace(
				Vector3.new(if i % 2 == 0 then -41 else 41, 12, -50 + i * 5)
			)
			a.Axis = Vector3.yAxis
			b.Axis = -Vector3.yAxis
			local beam = Instance.new("Beam")
			beam.Attachment0 = a
			beam.Attachment1 = b
			beam.CurveSize0 = 26
			beam.CurveSize1 = 26
			beam.Segments = 16
			beam.FaceCamera = true
			beam.Width0 = 0.11
			beam.Width1 = 0.11
			beam.Enabled = false
			beam.LightEmission = 0.65
			beam.Color =
				ColorSequence.new(Color3.fromHex(if i % 2 == 0 then "FF579F" else "46FFF2"))
			beam.Parent = a
			table.insert(rig.created, a)
			table.insert(rig.created, b)
			table.insert(rig.dome, beam)
		end
	end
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
local lanes = {"36D7EC","588CFF","23E7BB","56BCFF"}
function Effects.hit(plot:Model?,result:string,hype:number?,lane:number,kind:string,ignition:boolean)
	if not plot or plot:GetAttribute("IsConcertActive")~=true then return end
	local r=bind(plot)
	if hype then
		for label in r.signs do
			if label.Name=="ArtistLabel" then label.Text=string.format("%s • ×%.2f",r.title,hype) end
		end
	end
	if result=="Miss" or (result=="Confirmed" and not ignition) then return end
	local gold=ignition or kind=="Gold"
	r.flash=os.clock()+(if gold then .32 else .17)
	r.tint=Color3.fromHex(if gold then "FFD05C" else lanes[lane])
	local simple=World:GetAttribute("LightMode")
	local budget=if simple then 8 elseif gold then 82 else 36
	local level=(plot:GetAttribute("LightsLevel") :: number?) or 0
	if not simple and gold and r.roof then
		r.roof:Emit(if ignition then 30 else 14)
		r.rain:Emit(if ignition then 20 else 8)
	end
	if ignition then
		for _,beam in r.dome do beam.Enabled=not simple end
	end
	for p,jet in r.jets do
		local count=if jet=="Smoke" then 3
			elseif jet=="Spark" then 6
			elseif jet=="Flame" and level>=3 and (gold or result=="Perfect") then 7
			elseif gold and (jet=="Firework" or jet=="Confetti") then 10 else 0
		if count>0 and budget>0 then p:Emit(math.min(count,budget)); budget-=count end
	end
	if r.spark then r.spark:Emit(if simple then 3 elseif gold then 18 else 7) end
end
local function update(r: any, t: number)
	if r.crown and r.crown.Parent then r.crown:PivotTo(r.crownBase*CFrame.Angles(0,t*.32,0)) end
 for i,w in r.washes do
  w.target.Position=Vector3.new(w.x*.52+math.sin(t*1.35+i)*6,.8,11+math.cos(t+i*1.4)*7)
 end
 local beat = t * r.bpm / 60 * (if r.peak then 1.65 else 1)
	for _, h in r.heads do
		local swing = math.sin(t * 1.35 + h.phase * 1.6)
		local at = h.base * CFrame.Angles(0.17 + 0.11 * math.sin(t + h.phase), 0.54 * swing, 0)
		h.head.CFrame = at
		h.lens.CFrame = at * h.rel
	end
	local pulse = 0.72 + 0.28 * math.cos(beat * math.pi * 2)
	for led, c in r.led do
		led.Color = if t<r.flash then r.tint else Color3.new(c.R * pulse, c.G * pulse, c.B * pulse)
	end
	for bar, size in r.bars do
		bar.Size = UDim2.fromScale(
			size.X.Scale,
			0.055 + 0.28 * math.abs(math.sin(beat * 2 + bar.Position.X.Scale * 9))
		)
	end
	if r.keyLight then
		r.keyLight.Brightness=if t<r.flash then 1.4 else 0
		if r.tint then r.keyLight.Color=r.tint end
	end
	for _, lamp in r.par do
		lamp.Color=if t<r.flash then r.tint else Color3.fromHex("FFCF98")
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
			local deadline = plot:GetAttribute("ConcertEndTime")
			if typeof(deadline) == "number" then
				local now = World:GetServerTimeNow()
				r.peak = deadline - now < 4
					or ((plot:GetAttribute("FeverUntil") :: number?) or 0) > now
				for _, beam in r.dome do
					beam.Enabled = r.peak and not World:GetAttribute("LightMode")
				end
			end
			update(r, t)
		end
	end
end)
return Effects

