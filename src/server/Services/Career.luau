--!nonstrict
local CelebConfig=require(game:GetService("ReplicatedStorage").Shared.Config.CelebConfig)
local Players = game:GetService("Players")
local Grid = require(game:GetService("ReplicatedStorage").Shared.Systems.Placement)
local Data = require(script.Parent.DataService)
local Plots = require(script.Parent.PlotService)
local Artists = require(script.Parent.CelebService)
local Economy = require(script.Parent.EconomyService)
local Level = require(script.Parent.LevelService)
local C = {}
local placement
local remote
local nextEvent = {}
local function tell(player, msg)
	remote:FireClient(player, msg)
end
local function part(parent, cf, name, x, y, z, w, h, d, color, solid, lit)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = p.CanCollide
	p.CastShadow = p.CanCollide
	p.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.CFrame = cf * CFrame.new(x, y, z)
	p.Size = Vector3.new(w, h, d)
	p.Color = Color3.fromHex(color)
	p.Name = name
	p.Parent = parent
	return p
end
local function draw(plot, p)
	local root = plot.Model
	local old = root:FindFirstChild("VenueExtras")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VenueExtras"
	folder.Parent = root
	local cf = plot.Origin
	Grid.media(folder,cf,if p.Upgrades.Stage>=10 then 5 else 3)
 for _, v in p.Career.Items do
		if not v.LocalX then
			continue
		end
		local f = cf * CFrame.new(v.LocalX, 0, v.LocalZ) * CFrame.Angles(0, math.rad(v.RotY), 0)
		local copy=placement[v.ItemId]:Clone()
  local accent=({NeonStatue="D17BFF",LaserArch="2AF9FF",GoldenPalm="FFCA36",MythicStatue="FFD1F5"})[v.Variant or ""]
  if accent then
   local c=Color3.fromHex(accent)
   copy:SetAttribute("CaseVariant",v.Variant)
   local light=Instance.new("Highlight")
   light.Name="CaseAura";light.FillColor=c;light.OutlineColor=c;light.FillTransparency=.68;light.OutlineTransparency=.25
   light.DepthMode=Enum.HighlightDepthMode.Occluded;light.Parent=copy
  end
  copy:PivotTo(f)
  copy.Parent=folder
	end
end
local function reconcile(player, plot, p)
	local relocated = false
	local c = p.Career
	local key = table.concat({
		p.Upgrades.Stage,
		p.Upgrades.Promo,
		p.Upgrades.Cars,
        if p.Passes and p.Passes.Legend then 1 else 0,
		plot.Model:GetAttribute("StudioArtTier") or 0,
	}, ":")
	if
		plot.Model:GetAttribute("LayoutStamp") == key and plot.Model:FindFirstChild("VenueExtras")
	then
		return
	end
	for i, v in c.Items do
		if v.LocalX and not Grid.valid(p, v.ItemId, v.LocalX, v.LocalZ, v.RotY, i) then
			relocated = true
			c.Items[i] = { ItemId = v.ItemId, Variant=v.Variant }
			tell(player, "Декор в инвентаре • выбери новое место")
		end
	end
	if relocated then
		Economy.PushState(player, true)
	end
	plot.Model:SetAttribute("LayoutStamp", key)
	draw(plot, p)
end
local function launch(player, p, id, goal, slot)
	local c = p.Career
	local d = p.OwnedCelebs[id]
	if
		not d
		or c.Campaigns[id]
		or not table.find({ "Air", "Press", "Teaser" }, goal)
		or type(slot) ~= "number"
		or slot % 1 ~= 0
		or slot < 0
		or slot > CelebConfig.MaxTracksPerCeleb
	then
		return false
	end
	if goal == "Press" and c.PressUsed and c.PressUsed[id] == slot then
		return false
	end
	local a = p.Music.Artists[id]
	local track = a and a.Tracks[slot]
	if slot > 0 and not track and goal ~= "Press" then
		return false
	end
	if
		goal == "Air"
		and (not track or track.Status ~= "Live" or (c.Radio and c.Radio.Ends > os.time()))
	then
		return false
	end
	if
		goal == "Press"
		and (
			slot ~= d.TracksReleased + 1
			or d.TracksReleased >= CelebConfig.MaxTracksPerCeleb
			or (track and track.Status == "Ready")
		)
	then
		return false
	end
	local n = 0
	for _, job in c.Campaigns do
		n += 1
		if job.Goal == goal and goal ~= "Press" then
			return false
		end
	end
	if n >= #CelebConfig.List or (goal == "Teaser" and c.Tickets) then
		return false
	end
	if d.State ~= "Ads" and not Artists.SetCelebState(player, id, "Ads") then
		return false
	end
	if goal=="Press" then
		d.Listeners += 25 * math.max(1,p.Upgrades.Stage) * Economy.FanMult()
	end
	c.Campaigns[id] = { Goal = goal, Slot = slot, Ends = os.time() + 30 }
	return true
end
local lastBase=setmetatable({},{__mode="k"})
function C.request(player: Player, ...: any)
	local op, id, x, z, r, index = ...
	local session = Data.GetSession(player)
	local plot = Plots.GetPlot(player)
	if not session or not plot or plot.Owner ~= player then
		return
	end
	local p = session.Profile
	local c = p.Career
 if op=="Base" and select("#",...)==1 then
  local now=os.clock()
  if now-(lastBase[player] or -10)<2 then return end
  local avatar=player.Character
  local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
  local hum=avatar and avatar:FindFirstChildOfClass("Humanoid")
  if not root or not hum or hum.Health<=0 or hum.SeatPart or not plot.Spawn or not plot.Spawn.Parent then return end
  local delta=root.Position-plot.Spawn.Position
  if Vector2.new(delta.X,delta.Z).Magnitude<=70 then return end
  lastBase[player]=now
  avatar:PivotTo(plot.Spawn.CFrame*CFrame.new(0,3,0))
  root.AssemblyLinearVelocity=Vector3.zero
  root.AssemblyAngularVelocity=Vector3.zero
  return
 elseif op == "Pause" and type(id) == "string" then
		Artists.SetCelebState(player, id, "Ads")
		return
	elseif op == "Seen" then
		c.Seen = true
	elseif op == "Light" or op == "NoFlight" then
		c[op] = not c[op]
	elseif op == "Campaign" and type(id) == "string" then
		if not launch(player, p, id, x, z) then
			tell(player, "Проверь роль, трек и активные кампании")
			return
		end
		tell(player, "Кампания запущена • 30 с")
	elseif op == "Build" and type(id) == "string" then
		if not Grid.place(p, id, x, z, r, index) then
			tell(player, "Проверь место, баланс и лимит 12")
			return
		end
		Level.SyncLeaderstats(player, p)
	else
		return
	end
	Plots.ApplyProfileVisuals(player, p)
	draw(plot, p)
	Economy.PushState(player, true)
end
local function tickPlayer(player, p, plot, now)
	local c = p.Career
	reconcile(player, plot, p)
	for id, job in c.Campaigns do
		if now < job.Ends then
			continue
		end
		c.Campaigns[id] = nil
		local d = p.OwnedCelebs[id]
		if job.Goal == "Teaser" then
			c.Tickets = id
			tell(
				player,
				"Фанаты приглашены! +25% зрителей до заполнения зала"
			)
		elseif job.Goal == "Press" then
			c.PressUsed = c.PressUsed or {}
			c.PressUsed[id] = job.Slot
			d.StudioRemainingSec = math.max(
				1,
				math.ceil(
					(
						d.StudioRemainingSec
						or require(game.ReplicatedStorage.Shared.Config.CelebConfig).ById[id].StudioDurationSec
					) * 0.7
				)
			)
			tell(player, "Клип готов! Запишем хит быстрее")
		else
			c.Radio = { Id = id, Slot = job.Slot, Ends = now + 120 }
			tell(player, "Хит в эфире! +50% за стримы на 2 минуты")
		end
		if not p.ActiveStageCeleb then Artists.SetCelebState(player,id,"OnStage") end
		Plots.ApplyProfileVisuals(player, p)
		draw(plot, p)
		Economy.PushState(player, true)
	end
	if p.OnboardingStep < 5 then
		return
	end
	nextEvent[player] = nextEvent[player] or now + math.random(180, 300)
	if now < nextEvent[player] then
		return
	end
	local id = next(c.Campaigns)
	if plot.Model:GetAttribute("IsConcertActive") then
		p.RegisterCash += 50
		tell(player, "Визит VIP • $50 в кассе")
		local vip = Instance.new("Model")
		vip.Name = "VIP"
		vip.Parent = plot.Model
		local f = plot.Origin * CFrame.new(7, 0, 27)
		for _, x in { -0.48, 0.48 } do
			part(vip, f, "Boot", x, 1, 0, 0.82, 2, 0.9, "252635")
		end
		part(vip, f, "Suit", 0, 3, 0, 2, 2, 0.95, "7C4369")
		part(vip, f, "Head", 0, 4.7, 0, 1.38, 1.4, 1.3, "EAB48D")
		part(vip, f, "Glasses", 0, 4.8, -0.67, 1.5, 0.36, 0.1, "161624")
		part(vip, f, "Hat", 0, 5.5, 0, 1.9, 0.35, 1.66, "F7C557")
		game:GetService("Debris"):AddItem(
			vip,
			math.max(0.1, plot.Model:GetAttribute("ConcertEndTime") - workspace:GetServerTimeNow())
		)
	elseif id then
		c.Campaigns[id].Ends = now
		tell(player, "Папарацци • промо завершается досрочно")
	else
		local found = false
		for key, d in p.OwnedCelebs do
			if d.TracksReleased > 0 then
				local gain = 25 * Economy.FanMult()
				d.Listeners += gain
				found = true
				tell(player, "Тренд в Спотикайфе • +"..gain.." слушателей")
				break
			end
		end
		if not found then
			return
		end
	end
	Plots.ApplyProfileVisuals(player, p)
	nextEvent[player] = now + math.random(180, 300)
	Economy.PushState(player, true)
end
function C.start(event)
	remote = event
 placement=Grid.templates(game:GetService("ReplicatedStorage"):WaitForChild("CustomAssets"))
	Players.PlayerRemoving:Connect(function(p)
		nextEvent[p] = nil
	end)
	task.spawn(function()
		while task.wait(1) do
			for _, player in Players:GetPlayers() do
				local session = Data.GetSession(player)
				local plot = Plots.GetPlot(player)
				if session and plot and plot.Owner == player and Data.CanMutate(player) then
					tickPlayer(player, session.Profile, plot, os.time())
				end
			end
		end
	end)
end
return C
