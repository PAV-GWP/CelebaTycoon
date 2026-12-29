-- Run after rojo build default.project.json -o check.rbxlx
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local I, C = r.Instance.new, r.CFrame.new
local place = r.deserializePlace(fs.readFile(require("@lune/process").args[1] or "check.rbxlx"))
local rep = place.ReplicatedStorage
local modules = {}
local function load(module)
	local fn = assert(loadstring(module.Source, "@" .. module.Name))
	setfenv(
		fn,
		setmetatable({
			game = place,
			script = module,
			require = function(m)
				return assert(modules[m], m.Name)
			end,
		}, {
			__index = function(_, k)
				return r[k] or getfenv()[k]
			end,
		})
	)
	modules[module] = fn()
	return modules[module]
end
-- Minimal engine shims for Lune. No physics, networking or Studio rendering.
r.implementMethod("Model", "GetPivot", function(m)
	local root = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	return root.CFrame * root.PivotOffset
end)
r.implementMethod("Model", "PivotTo", function(m, at)
	local delta = at * m:GetPivot():Inverse()
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = delta * p.CFrame
		end
	end
end)
load(rep.Shared.Systems.DuskLighting)
local assets = load(rep.Shared.Systems.UpgradeAssets)
local shared = place.ServerScriptService.Server.Systems
local visuals = load(shared.UpgradeVisuals)
local yard = load(shared.StarterYard)
local catalog = rep.CustomAssets.Upgrades
local n = 0
for _, folder in catalog:GetChildren() do
	for _, m in folder:GetChildren() do
		local copy = assert(assets.clone(m, C()), m.Name)
		for _, p in copy:GetDescendants() do
			if p:IsA("BasePart") then
				assert(p.Anchored and not p.CastShadow and not p.CanTouch)
				assert(p.Transparency < 1 or not p.CanCollide)
				if p.Material == r.Enum.Material.Neon then
					local _, _, v = p.Color:ToHSV()
					assert(v <= 0.78001)
				end
			elseif p:IsA("Light") then
				assert(not p.Shadows)
			end
		end
		n += 1
	end
end
assert(n == 27)
for _, sign in { -1, 1 } do
	local origin = C(-78 * sign, 0, 120) * r.CFrame.Angles(0, sign * math.pi / 2, 0)
	local plot = {
		Origin = origin,
		Installed = {},
		Sources = {},
		Frames = {},
		Model = I("Model"),
		CollectPad = I("Part"),
		CashStacks = {},
		StarterYard = yard.build(origin),
	}
	plot.Pallets = plot.StarterYard.Pallets
	for i = 1, 12 do
		table.insert(plot.CashStacks, I("Part"))
	end
	for _, name in
		{ "Stage", "StageStep", "DJDesk", "DJPanel", "BoomArm", "BoomPost", "BoomBeacon" }
	do
		local p = I("Part")
		p.Name = name
		p.Parent = plot.Model
	end
	for stage = 1, 5 do
		local studio = math.min(2, stage - 1)
		local set, rec, sound, fx, ad = visuals.apply(plot, stage, studio, stage, stage, stage, 3)
		assert(set and rec and sound and fx and ad and plot.Installed.Gate)
		assert(plot.Model.Stage.Transparency == 1 and plot.Pallets.Parent == nil)
		assert(
			math.abs(
				set.Deck.CFrame.Position.Y
					+ set.Deck.Size.Y / 2
					- (if stage == 1 then 1.42 else 2.2)
			) < 0.001
		)
		assert(
			math.abs(
				sound.MicStand.Foot.CFrame.Position.Y - 0.06 - (if stage == 1 then 1.42 else 2.2)
			) < 0.001
		)
		assert(math.abs(plot.CashStacks[1].CFrame.Position.Y - 3.99) < 0.001)
		assert(
			plot.Installed.Gate.BoomArm
				:GetPivot().Position
				:FuzzyEq((origin * C(47.2, 3.6, -2.5)).Position, 0.001)
		)
		assert(visuals.apply(plot, stage, studio, stage, stage, stage, 3) == set)
	end
	for i, z in { 0.1, 7.3, 14.5 } do
		local target = origin * C(33, 0.08, z) * r.CFrame.Angles(0, -math.pi / 2, 0)
		local car = assert(visuals.install(plot, "Car" .. i, "Cars", "Car_" .. i, target))
		assert(car:GetPivot().Position:FuzzyEq(target.Position, 0.001))
		local at = origin:ToObjectSpace(car:GetPivot())
		assert((at * r.Vector3.new(0, 0, 1)).X < 33)
	end
	local bad = catalog.Stage.Stage_2:Clone()
	bad.Name = "Stage_2"
	local original = catalog.Stage.Stage_2
	original.Parent = nil
	bad.Parent = catalog.Stage
	I("Script").Parent = bad
	assert(not visuals.apply(plot, 2, 0, 0, 0, 0, 0))
	assert(plot.Model.Stage.Transparency == 0 and plot.Model.Stage.CanCollide)
	bad:Destroy()
	original.Parent = catalog.Stage
	local first = catalog.Stage.Stage_1
	first.Parent = nil
	assert(not visuals.apply(plot, 1, 0, 0, 0, 0, 0) and plot.Pallets.Parent == plot.StarterYard)
	first.Parent = catalog.Stage
end
print("27 models, both orientations, tiers 1-5, cash, gate, fallback and reuse passed")
-- Drive the installed client FX with local timing results and inspect requested bursts.
local calls = {}
r.implementMethod("ParticleEmitter", "Emit", function(p, count)
	calls[p.Name] = (calls[p.Name] or 0) + count
end)
local beat
local world = place.Workspace
local mockGame = {
	GetService = function(_, name)
		if name == "RunService" then
			return { Heartbeat = {
				Connect = function(_, cb)
					beat = cb
				end,
			} }
		end
		return place:GetService(name)
	end,
}
local stageFX = place.StarterPlayer.StarterPlayerScripts.Client.Controllers.StageEffects
local run = assert(loadstring(stageFX.Source, "@StageEffects"))
local clock = 1
setfenv(
	run,
	setmetatable({
		os = {
			clock = function()
				return clock
			end,
		},
		game = mockGame,
		require = function(m)
			if m.Name == "CelebConfig" then
				return { ById = { demo = { NameKey = "DEMO", BPM = 110 } } }
			end
			return {
				Get = function()
					return "12:12"
				end,
			}
		end,
	}, {
		__index = function(_, k)
			return r[k] or getfenv()[k]
		end,
	})
)
local effects = run()
local plot = I("Model")
plot.Parent = world
plot:SetAttribute("ActiveArtistId", "demo")
plot:SetAttribute("StageLevel", 5)
plot:SetAttribute("IsConcertActive", true)
for _, branch in { "Stage", "MicSound", "LightsFX", "Promo" } do
	local copy = assets.clone(catalog[branch][branch .. "_5"], C())
	copy.Name = "Installed" .. branch
	copy.Parent = plot
end
effects.hit(plot, "Miss", 1)
assert(next(calls) == nil)
assert(plot:FindFirstChild("ArtistName", true).Text == "12:12")
local beams = 0
for _, d in plot:GetDescendants() do
	if d:IsA("Beam") then
		beams += 1
	end
end
assert(beams == 6)
effects.hit(plot, "Good", 1.3)
assert(
	calls.ShowSmoke == 36 and not calls.ShowSpark and not calls.ShowFlame and not calls.ShowConfetti
)
effects.hit(plot, "Perfect", 2)
assert(
	calls.ShowSmoke == 72
		and calls.ShowSpark == 72
		and calls.ShowFlame == 56
		and calls.ShowConfetti == 36
)
local head = plot.InstalledLightsFX.MovingHead_1.Head
local rest = head.CFrame
beat()
assert(head.CFrame ~= rest)
clock += 1
plot:SetAttribute("IsConcertActive", false)
beat()
assert(not plot:FindFirstChildWhichIsA("Beam", true) and head.CFrame == rest)
print("Stage FX timing, label, six beams, jets, combo and teardown passed")
