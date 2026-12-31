--!nonstrict
local CelebConfig=require(game:GetService("ReplicatedStorage").Shared.Config.CelebConfig)
local EconomyConfig=require(game:GetService("ReplicatedStorage").Shared.Config.EconomyConfig)
local EconomyMath=require(game:GetService("ReplicatedStorage").Shared.Math.EconomyMath)
local Players = game:GetService("Players")
local Grid = require(game:GetService("ReplicatedStorage").Shared.Systems.Placement)
local Data = require(script.Parent.DataService)
local Plots = require(script.Parent.PlotService)
local Artists = require(script.Parent.CelebService)
local Economy = require(script.Parent.EconomyService)
local Level = require(script.Parent.LevelService)
local C = {}
local Streaming = require(script.Parent.Streaming)
local Localization = require(game:GetService("ReplicatedStorage").Shared.Config.Localization)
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

local function mediaUnlocked(p)
	if next(p.OwnedCelebs) == nil then
		return false
	end
	local c = p.Career
	if c.PromoSeen == true then
		return true
	end
	if (p.Upgrades.Promo or 0) > 0 or next(c.Campaigns) ~= nil
		or c.Tickets or c.Radio or (c.PressUsed and next(c.PressUsed) ~= nil)
	then
		c.PromoSeen = true
		return true
	end
	for id in p.OwnedCelebs do
		local artist = p.Music and p.Music.Artists and p.Music.Artists[id]
		if artist and artist.Tracks then
			for _, track in artist.Tracks do
				if (track.Promo or 0) > 0 then
					c.PromoSeen = true
					return true
				end
			end
		end
	end
	return false
end

local function starterGear(folder, cf)
	local gear = Instance.new("Folder")
	gear.Name = "StarterGear"
	gear.Parent = folder
	for _, x in {12.4, 15.6} do
		part(gear, cf, "PalletRunner", x, .19, 22, .42, .38, 3.8, "815B3B")
	end
	for i = 0, 4 do
		part(gear, cf, "PalletSlat", 14, .48, 20.45 + i * .78, 4.3, .2, .65,
			if i % 2 == 0 then "B98757" else "A6764D")
	end
	part(gear, cf, "StandBase", 14, .69, 22, 1.65, .22, 1.4, "484849")
	part(gear, cf, "StandPole", 14, 2.26, 22, .13, 3.1, .13, "666669")
	part(gear, cf, "StandClamp", 14, 3.8, 22, .62, .2, .26, "29292E")
	part(gear, cf, "Mic", 14.28, 3.86, 22, .42, .27, .29, "47474A")
	part(gear, cf, "Cable", 16.65, .08, 23.7, .1, .1, 3.6, "252529")
	part(gear, cf, "Cable", 15.1, .08, 25.45, 3.2, .1, .1, "252529")
	part(gear, cf, "Cable", 13.55, .08, 24.7, .1, .1, 1.6, "252529")
end
local function refreshWork(plot, p, now)
	local venue = plot.Model:FindFirstChild("VenueExtras")
	if not venue then return end
	local work = venue:FindFirstChild("ArtistWork")
	if not work then
		work = Instance.new("Folder")
		work.Name = "ArtistWork"
		work.Parent = venue
	end
	local keep = {}
	local lang = p.Settings.Language
	local ru = lang == "RU"
	local lit = Plots.AccentLights(plot,p)
	local function artistName(id)
		local def = id and CelebConfig.ById[id]
		return if def then Localization.Get(lang,def.NameKey) else ""
	end
	local function display(key, cf, kind, id, first, last, ready)
		keep[key] = true
		local booth = kind == "Studio"
		local caption = artistName(id)
		if ready then
			caption ..= (if id then "\n" else "") .. "READY · " .. artistName(ready)
		end
		local bonus = if kind == "Teaser" then (if ru then "Тизер · касса +25%" else "Teaser · gate +25%")
			elseif kind == "Press" then (if ru then "Клип · время записи −30%" else "Video · recording time −30%")
			elseif kind == "Air" then (if ru then "Эфир · стримы +50%" else "Broadcast · streams +50%")
			elseif kind == "Radio" then (if ru then "Стримы +50%" else "Streams +50%")
			else ""
		local signature = kind .. "|" .. caption .. "|" .. bonus .. "|" .. tostring(lit)
		local old = work:FindFirstChild(key)
		if old and old:GetAttribute("Frame") == cf and old:GetAttribute("Signature") == signature then
			local panel = old:FindFirstChild("Panel")
			if panel then
				panel:SetAttribute("Starts",first)
				panel:SetAttribute("Ends",last)
				return
			end
		end
		if old then old:Destroy() end
		local group = Instance.new("Folder")
		group.Name = key
		group:SetAttribute("Frame",cf)
		group:SetAttribute("Signature",signature)
		local color = if booth then (if id then "FFB663" elseif ready then "54EE9A" else "343847")
			elseif kind == "Teaser" then "FFD45A" elseif kind == "Press" then "9BDCFF" else "FF487A"
		local panel = part(group,cf,"Panel",0,if booth then 5.7 else 2.6,-1.55,
			if booth then 3.5 else 2.5,.18,.22,color,false,lit and (id or ready) ~= nil)
		if booth then
			local glass = part(group,cf,"BoothGlass",0,3,-1.55,3.5,5.15,.06,color,false,false)
			glass.Transparency = if id or ready then .87 else .94
			if id and lit then
				local lamp = Instance.new("PointLight")
				lamp.Color = panel.Color
				lamp.Range = 5
				lamp.Brightness = 1.15
				lamp.Parent = panel
			end
		elseif kind == "Teaser" then
			for i = 0,2 do
				local ticket = part(group,cf,if i == 2 then "Flyer" else "Ticket",-.5+i*.42,3.05,-1.6,.72,.42,.055,
					if i == 1 then "FFF6CC" else color,false,false)
				ticket.CFrame *= CFrame.Angles(0,0,(i-1)*.28)
			end
		elseif kind == "Press" then
			part(group,cf,"Slate",0,3.15,-1.55,1.9,1,.15,"202431",false,false)
			local clap = part(group,cf,"Clapper",0,3.85,-1.55,2,.22,.18,"EFF5FF",false,false)
			clap.CFrame *= CFrame.Angles(0,0,.2)
			for i = -1,1 do
				local stripe = part(group,clap.CFrame,"Stripe",i*.56,0,-.1,.2,.23,.04,"202431",false,false)
				stripe.CFrame *= CFrame.Angles(0,0,-.35)
			end
			part(group,cf,"Camera",1.3,3.2,-2.4,.74,.55,.65,"252B38",false,false)
			part(group,cf,"Flash",1.3,3.6,-2.4,.52,.2,.25,"DDF5FF",false,lit)
		else
			part(group,cf,"RadioDesk",0,1.3,-1.55,2.5,2.45,.75,"252637",false,false)
			part(group,cf,"MicStand",.65,3.05,-1.55,.09,.9,.09,"9296A8",false,false)
			part(group,cf,"MicHead",.65,3.55,-1.55,.32,.5,.32,color,false,lit)
		end
		if id or ready then
			panel:SetAttribute("Kind",kind)
			panel:SetAttribute("Starts",first)
			panel:SetAttribute("Ends",last)
			panel:SetAttribute("Caption",caption)
			panel:SetAttribute("Bonus",bonus)
			panel:SetAttribute("Lit",lit)
			local gui = Instance.new("BillboardGui")
			gui.Name = "WorkSign"
			gui.Size = UDim2.fromOffset(184,52)
			gui.StudsOffsetWorldSpace = Vector3.new(0,if booth then .9 else 4,0)
			gui.MaxDistance = 75
			gui.Parent = panel
			local label = Instance.new("TextLabel")
			label.Name = "Caption"
			label.Size = UDim2.fromScale(1,.9)
			label.BackgroundColor3 = Color3.fromHex("151A29")
			label.BackgroundTransparency = .16
			label.TextColor3 = if ready then Color3.fromHex("68FFAE") else panel.Color
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.Text = caption .. (if bonus ~= "" then "\n" .. bonus else "")
			label.Parent = gui
			if booth and id then
				local bar = Instance.new("Frame")
				bar.Name = "Progress"
				bar.Position = UDim2.fromScale(0,.9)
				bar.Size = UDim2.fromScale(0,.1)
				bar.BorderSizePixel = 0
				bar.BackgroundColor3 = panel.Color
				bar.Parent = gui
			end
			panel:AddTag("CareerWorkPanel")
		end
		group.Parent = work
	end
	if plot.Installed.Studio then
		for slot = 1,Streaming.capacity(p) do
			local view = Streaming.getSlotView(p,slot,now)
			if view then
				local ready = view.ReadyArtistId or (if view.State == "Ready" then view.ArtistId else nil)
				local id = if view.State ~= "Ready" and (view.ReadyAt or 0) > now then view.ArtistId else nil
				display("Booth_"..slot,Plots.StudioSeat(plot,slot),"Studio",id,
					if id then view.StartedAt else nil,if id then view.ReadyAt else nil,ready)
			end
		end
	end
	for id,job in p.Career.Campaigns do
		local m = plot.ArtistModels[id]
		if m and m:GetAttribute("ArtistMode") == "Promo" and job.Ends > now then
			local cf = m:GetPivot() * CFrame.new(0,-(m:GetAttribute("FootOffset") or 3),0)
			display("Campaign_"..id,cf,job.Goal,id,nil,job.Ends,nil)
		end
	end
	local radio = p.Career.Radio
	if radio and radio.Id and p.OwnedCelebs[radio.Id] and (radio.Ends or 0) > now then
		local cf = Grid.adFrame(plot.Origin,1,Streaming.adCapacity(p.Upgrades.Stage))
		display("Broadcast",cf*CFrame.new(0,0,4),"Radio",radio.Id,nil,radio.Ends,nil)
	end
	for _,group in work:GetChildren() do
		if not keep[group.Name] then group:Destroy() end
	end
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
	if mediaUnlocked(p) then
		Grid.media(folder, cf, if p.Upgrades.Stage >= 10 then 5 else 3)
	else
		starterGear(folder, cf)
	end
 for _, v in p.Career.Items do
		if not v.LocalX then
			continue
		end
		local f = cf * CFrame.new(v.LocalX, 0, v.LocalZ) * CFrame.Angles(0, math.rad(v.RotY), 0)
		local copy=placement[v.ItemId]:Clone()
		if v.BonusActive~=nil then copy:SetAttribute("BonusActive",v.BonusActive) end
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
	refreshWork(plot,p,os.time())
end
local function reconcile(player, plot, p, force)
	local relocated = false
	local c = p.Career
	local releases=0
	for _,artist in p.OwnedCelebs do releases+=artist.TracksReleased end
	local key = table.concat({
		player.UserId,
		if releases>0 then 1 else 0,
		p.Upgrades.Studio or 0,
		p.Upgrades.Stage,
		p.Upgrades.Promo,
		p.Upgrades.Cars,
        if p.Passes and p.Passes.Legend then 1 else 0,
		plot.Model:GetAttribute("StudioArtTier") or 0,
		if mediaUnlocked(p) then 1 else 0,
	}, ":")
	if
		not force and plot.Model:GetAttribute("LayoutStamp") == key and plot.Model:FindFirstChild("VenueExtras")
	then
		return
	end
	for i, v in c.Items do
		if v.LocalX~=nil and Grid.checker(p,v.ItemId,v.RotY,i,true)(v.LocalX,v.LocalZ) then
			relocated = true
			v.LocalX,v.LocalZ,v.RotY=nil,nil,nil
		end
	end
	Grid.compact(c)
	if relocated then
		tell(player,if p.Settings.Language=="EN" then "Decor moved to storage after the arena expansion" else "Декор убран на склад из-за расширения арены")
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
	c.PromoSeen = true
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
	elseif op == "Seen" and select("#",...)==1 then
 if p.IntroSeen then return end
 p.IntroSeen=true
 task.defer(Data.SavePlayer,player,false)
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
		if not Data.CanMutate(player) then return end
		local placed, reason = Grid.place(p, id, x, z, r, index)
		if not placed then
			if reason~="Repeat" then tell(player,Grid.message(p,id,reason)) end
			return
		end
		Level.SyncLeaderstats(player, p)
	else
		return
	end
	Plots.ApplyProfileVisuals(player, p)
	reconcile(player,plot,p,true)
	Economy.PushState(player, true)
end
local rescueCrates = {}
local rescueGeneration = 0
local rescueDistance = math.min(10, EconomyConfig.TrashDistanceStuds)

local function rescueAmount(p)
	if type(p.Cash) ~= "number" or not EconomyMath.isFinite(p.Cash)
		or p.Cash < 0 or p.Cash >= 100
		or type(p.TotalEarned) ~= "number" or not EconomyMath.isFinite(p.TotalEarned)
		or type(p.OwnedCelebs) ~= "table" or next(p.OwnedCelebs) ~= nil
		or type(p.TrashCleared) ~= "table" or #EconomyConfig.TrashIds < 3
	then
		return 0
	end
	for _, trashId in EconomyConfig.TrashIds do
		if p.TrashCleared[trashId] ~= true then
			return 0
		end
	end
	return math.min(50, 100 - p.Cash)
end

local function removeRescue(player)
	local entry = rescueCrates[player]
	if not entry then
		return
	end
	rescueCrates[player] = nil
	entry.Connection:Disconnect()
	entry.Part:Destroy()
end

local function liveRescue(entry, player, p, plot)
	return entry.Profile == p
		and entry.Plot == plot
		and plot.Owner == player
		and entry.Model == plot.Model
		and entry.Model:IsDescendantOf(workspace)
		and entry.Model:GetAttribute("OwnerUserId") == player.UserId
		and entry.Part.Parent == entry.Model
		and entry.Part.Anchored
		and entry.Part:GetAttribute("OwnerUserId") == player.UserId
		and entry.Part:GetAttribute("CrateId") == entry.Id
		and entry.Prompt.Parent == entry.Part
		and entry.Prompt.Enabled
end

local function claimRescueCrate(player, crateId)
	local entry = rescueCrates[player]
	if not entry or entry.Id ~= crateId or player.Parent ~= Players or not Data.CanMutate(player) then
		return
	end
	local session = Data.GetSession(player)
	local plot = Plots.GetPlot(player)
	if not session or session.Player ~= player or not plot or not plot.Model
		or not liveRescue(entry, player, session.Profile, plot)
	then
		return
	end
	local p = session.Profile
	if not Economy.CanReachPlotItem(player, plot.Model, entry.Part, rescueDistance) then
		return
	end
	local amount = rescueAmount(p)
	if amount <= 0 or rescueCrates[player] ~= entry then
		return
	end
	rescueCrates[player] = nil
	p.Cash = math.min(100, p.Cash + amount)
	p.TotalEarned += amount
	entry.Connection:Disconnect()
	entry.Part:Destroy()
	Level.SyncLeaderstats(player, p)
	Economy.PushState(player, true)
	local label = if p.Settings.Language == "EN" then "Spare prop crate" else "Запасной ящик реквизита"
	tell(player, label .. " • +$" .. tostring(amount))
end

local function updateRescue(player, p, plot)
	local amount = rescueAmount(p)
	if amount <= 0 or not plot.Model or not plot.Model:IsDescendantOf(workspace)
		or plot.Owner ~= player or plot.Model:GetAttribute("OwnerUserId") ~= player.UserId
	then
		removeRescue(player)
		return
	end
	local entry = rescueCrates[player]
	if entry and not liveRescue(entry, player, p, plot) then
		removeRescue(player)
		entry = nil
	end
	if not entry then
		rescueGeneration += 1
		local crateId = rescueGeneration
		local cf = plot.Origin
		local crate = part(plot.Model, cf, "RescueCrate", 12, 1.25, 28, 3.3, 2.5, 2.8, "AA7546")
		crate:SetAttribute("OwnerUserId", player.UserId)
		crate:SetAttribute("CrateId", crateId)
		part(crate, cf, "Lid", 12, 2.57, 28, 3.5, .2, 3, "C9965C")
		for _, x in {10.95, 13.05} do
			part(crate, cf, "Strap", x, 1.29, 28, .23, 2.58, 2.86, "544838")
			part(crate, cf, "StrapTop", x, 2.69, 28, .23, .08, 3.02, "544838")
		end
		part(crate, cf, "Latch", 12, 2.05, 29.44, .54, .58, .12, "FFD064", false, true)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ClaimRescueCrate"
		prompt.AutoLocalize = false
		prompt.MaxActivationDistance = rescueDistance
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = .35
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.Parent = crate
		entry = {
			Id = crateId,
			Profile = p,
			Plot = plot,
			Model = plot.Model,
			Part = crate,
			Prompt = prompt,
		}
		entry.Connection = prompt.Triggered:Connect(function(claimant)
			if claimant == player then
				claimRescueCrate(claimant, crateId)
			end
		end)
		rescueCrates[player] = entry
	end
	local english = p.Settings.Language == "EN"
	local prompt = entry.Prompt
	prompt.ObjectText = if english then "Spare prop crate" else "Запасной ящик реквизита"
	prompt.ActionText = (if english then "Collect +$" else "Забрать +$") .. tostring(amount)
end

local function tickPlayer(player, p, plot, now)
	updateRescue(player, p, plot)
	local c = p.Career
	reconcile(player, plot, p)
	refreshWork(plot,p,now)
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
				"Фанаты приглашены! +25% к кассе следующего шоу"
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
		reconcile(player,plot,p,true)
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
	reconcile(player,plot,p,true)
	Economy.PushState(player, true)
end
function C.start(event)
	remote = event
	Economy.BindCareerNotice(tell)
 placement=Grid.templates(game:GetService("ReplicatedStorage"):WaitForChild("CustomAssets"))
	Players.PlayerRemoving:Connect(function(p)
		nextEvent[p] = nil
		removeRescue(p)
	end)
	task.spawn(function()
		while task.wait(1) do
			for _, player in Players:GetPlayers() do
				local session = Data.GetSession(player)
				local plot = Plots.GetPlot(player)
				if session and plot and plot.Owner == player and Data.CanMutate(player) then
					tickPlayer(player, session.Profile, plot, os.time())
				elseif rescueCrates[player] then
					removeRescue(player)
				end
			end
		end
	end)
end
return C
