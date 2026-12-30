--!nonstrict
local Brand=require(game:GetService("ReplicatedStorage").Shared.Config.BrandConfig)
local players = game:GetService("Players")
local user = players.LocalPlayer
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local rep = game:GetService("ReplicatedStorage")
local grid = require(rep.Shared.Systems.Placement)
local artists = require(rep.Shared.Config.CelebConfig)
local loc = require(rep.Shared.Config.Localization)
local V, F, C, U = Vector3.new, CFrame.new, Color3.fromHex, UDim2.fromScale
local Prism=require(script.Parent.PrismUI)
local upgrade=require(rep.Shared.Config.UpgradeConfig)
local TRACKS=artists.TracksPerArtist or artists.MaxTracksPerCeleb or 5
local function plot()
	local plots = workspace:FindFirstChild("Plots")
	if plots then
		for _, m in plots:GetChildren() do
			if m:GetAttribute("OwnerUserId") == user.UserId then
				return m
			end
		end
	end
	return nil
end
local function button(parent, name, pos, size, fn, tint)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = name
	b.Position = pos
	b.Size = size
	b.TextWrapped = true
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.BackgroundColor3 = C(tint or "283450")
	b.TextColor3 = C("FFF4D9")
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = b
	b.Activated:Connect(fn)
	return b
end
local function attach(
	hud: ScreenGui,
	remote: RemoteEvent,
	launch: (string) -> (),
	get: () -> any,
	tablet: any,
	live: () -> boolean,
 toast: (string) -> (), toggleKit: () -> (), hasTablet: (any) -> boolean
)
	local layer = Instance.new("ScreenGui")
	layer.Name = "VenueActions"
	layer.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.ResetOnSpawn = false
	layer.DisplayOrder = 35
	layer.Parent = user.PlayerGui
	local function slate(frame)
  frame.BackgroundColor3=C("182032")
  frame.BackgroundTransparency=.08
  frame.BorderSizePixel=0
  local rc=Instance.new("UICorner")
  rc.CornerRadius=UDim.new(0,14)
  rc.Parent=frame
  local border=Instance.new("UIStroke")
  border.Color,border.Thickness,border.Transparency=C("3B4A68"),1.5,.25
  border.Parent=frame
 end
 local window=Instance.new("Frame")
 window.Name="BuildWindow"
 window.AnchorPoint=Vector2.new(.5,.5)
 window.Position=U(.5,.5)
 window.Size=U(.91,.82)
 window.Visible=false
 window.Parent=layer
 slate(window)
 local cap=Instance.new("UISizeConstraint")
 cap.MaxSize=Vector2.new(402,490)
 cap.Parent=window
 local header=Instance.new("Frame")
 header.Name="Header"
 header.BackgroundTransparency=1
 header.Size=UDim2.new(1,0,0,54)
 header.Parent=window
 local title=Instance.new("TextLabel")
 title.Size=UDim2.new(1,-124,1,0)
 title.Position=UDim2.fromOffset(14,0)
 title.BackgroundTransparency=1
 title.TextXAlignment=Enum.TextXAlignment.Left
 title.Font=Enum.Font.GothamBold
 title.TextColor3=C("E8EEF8")
 title.TextSize=16
 title.Parent=header
 local panel=Instance.new("ScrollingFrame")
 panel.BackgroundTransparency=1
 panel.BorderSizePixel=0
 panel.ScrollingEnabled=true
 panel.ScrollingDirection=Enum.ScrollingDirection.Y
 panel.Active=true
 panel.ClipsDescendants=true
 panel.ScrollBarThickness=5
 panel.ScrollBarImageColor3=C("829DCC")
 panel.CanvasSize=UDim2.fromOffset(0,0)
 panel.AutomaticCanvasSize=Enum.AutomaticSize.Y
 panel.Position=UDim2.fromOffset(4,54)
 panel.Size=UDim2.new(1,-8,1,-62)
 panel.Parent=window
 local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = panel
 layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
  panel.CanvasSize=UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+20)
 end)
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.new(0.94, 0, 0, 48)
	local barLimit = Instance.new("UISizeConstraint")
	barLimit.MaxSize = Vector2.new(610, 100)
	barLimit.Parent = bar
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = U(0.5, 0.97)
	bar.Parent = layer
	local order = 0
	local function row(name, fn, color)
		order += 1
		local b = button(panel, name, U(0, 0), UDim2.new(0.96, 0, 0, 46), fn, color)
		b.LayoutOrder = order
		return b
	end
	local intro = Instance.new("Frame")
	intro.Name = "IntroCard"
	intro.Visible = false
	intro.AnchorPoint = Vector2.new(0.5, 1)
	intro.Position = U(0.5, 0.96)
	intro.Size = U(0.92, 0.49)
	intro.BackgroundColor3 = C("11192C")
	intro.BackgroundTransparency = 0.04
	intro.Parent = layer
	local introLimit = Instance.new("UISizeConstraint")
	introLimit.MaxSize = Vector2.new(780, 292)
	introLimit.Parent = intro
	local introCorner = Instance.new("UICorner")
	introCorner.CornerRadius = UDim.new(0, 18)
	introCorner.Parent = intro
	local function introText(name, value, y, h, font, max)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Text = value
		label.Position = U(0.06, y)
		label.Size = U(0.88, h)
		label.Font = font
		label.TextColor3 = C("FFF4D9")
		label.TextWrapped = true
		label.TextScaled = true
		label.BackgroundTransparency = 1
		label.Parent = intro
		local size = Instance.new("UITextSizeConstraint")
		size.MaxTextSize = max
		size.Parent = label
	end
	introText("IntroBrand",Brand.GameTitleRu,.028,.102,Enum.Font.GothamBlack,22)
 intro.IntroBrand.TextColor3=C("62FFE2")
 introText(
  "IntroTitle",
		"С коробки на улице",
  0.145,
  0.21,
		Enum.Font.GothamBold,
		52
	)
	introText(
		"IntroStory",
		"Ни гроша, одна коробка и мечта собрать главный стадион "..Brand.CityNameRu..".",
		0.34,
		0.36,
		Enum.Font.GothamMedium,
		34
	)
	local current, ghost, origin, save, auto, showAtStart, rotate, caption
	local choice, studioRefresh, refreshPlacement
 local hiddenBuildParts={}
	local pendingSubject = false
 local showWasLive=false
	local angle, height, radius, opened = 0, 17, 42, 0
	local function humanoid()
		local character = user.Character
		return character and character:FindFirstChildOfClass("Humanoid")
	end
	local function exit()
		local snapshot = save
		-- End ownership before touching camera properties or GUI.
		save = nil
		if snapshot then
			local cam = workspace.CurrentCamera
			local subject = humanoid()
			pendingSubject = not (cam and subject)
			if cam then
				cam.FieldOfView = snapshot.fov
				cam.CFrame = snapshot.cf
				if subject then
					cam.CameraSubject = subject
				elseif snapshot.subject and snapshot.subject.Parent then
					cam.CameraSubject = snapshot.subject
				end
				-- The saved mode can already be Scriptable during early join.
				cam.CameraType = Enum.CameraType.Custom
			end
		end
        for part,previous in hiddenBuildParts do
            if part.Parent then part.LocalTransparencyModifier=previous end
        end
        table.clear(hiddenBuildParts)
        refreshPlacement=nil
		intro.Visible = false
		if choice then choice.Visible=false end
		studioRefresh=nil
		window.Visible = false
		for _, action in bar:GetChildren() do
			if action:IsA("GuiButton") then action:Destroy() end
		end
		if ghost then
			ghost:Destroy()
			ghost = nil
		end
		rotate = nil
		current = nil
		caption = nil
	end
	local skip =
		button(intro, "Пропустить ›", U(0.30, 0.74), U(0.40, 0.20), exit, "FED583")
	skip.TextColor3 = C("11192C")
	skip.TextScaled = true
	local skipLimit = Instance.new("UITextSizeConstraint")
	skipLimit.MaxTextSize = 25
	skipLimit.Parent = skip
	button(header,"Закрыть ×",UDim2.new(1,-105,0,7),UDim2.fromOffset(96,40),exit)
 local previews={}
 local function modal(name)
		exit()
		current = "menu"
		window.Visible = true
  Prism.panel(window,true)
		panel.CanvasPosition = Vector2.zero
  for _,view in previews do view.Parent=nil end
		for _, b in panel:GetChildren() do
			if b:IsA("TextButton") then
				b:Destroy()
			end
		end
		order = 0
		title.Text=name
	end
	local function tools(list)
		for i, v in list do
			local key = button(bar, v[1], U(0,0), U(0,0), v[2], v[3] or "182032")
			local function resize()
				local cols = if bar.AbsoluteSize.X < #list * 84 then #list / 2 else #list
				key.Position = U(((i-1)%cols)/cols, math.floor((i-1)/cols))
				key.Size = UDim2.new(1/cols,-3,1,-4)
				key.TextSize = if bar.AbsoluteSize.X / cols < 95 then 12 else 14
				bar.Position = UDim2.new(.5,0,1,if cols == #list then -6 else -54)
			end
			key:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if key.Parent then resize() end
			end)
			resize()
		end
	end
	local function view(mode)
		exit()
		local m = plot()
		if not m then
			return false
		end
		local cf = m:GetAttribute("YardOrigin")
		if not cf then
			return false
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return false
		end
		current = mode
		origin = cf * F(0, 1, 0)
		pendingSubject = false
		save = {
			camera = cam,
			subject = cam.CameraSubject,
			cf = cam.CFrame,
			fov = cam.FieldOfView,
		}
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 68
		auto = true
		angle = 0
		height = 17
		radius = 42
		opened = os.clock()
		showAtStart = live()
		return true
	end
	local function drone()
		if not view("drone") then
			return
		end
		local function shift(a, h)
			auto = false
			angle += a
			height = math.clamp(height + h, 4, 48)
		end
		tools({
			{
				"Влево",
				function()
					shift(-0.26, 0)
				end,
			},
			{
				"Вверх",
				function()
					shift(0, 4)
				end,
			},
			{
				"Авто-облёт",
				function()
					auto = not auto
				end,
			},
			{
				"Вниз",
				function()
					shift(0, -4)
				end,
			},
			{
				"Вправо",
				function()
					shift(0.26, 0)
				end,
			},
			{ "Выход", exit, "944563" },
		})
	end
	local function build(id, index)
		if not view("build") then
			return
		end
		local x, z, r = 0, 0, 0
        local own=plot()
        local existing=index>0 and get().Career.Items[index]
        if existing and existing.LocalX then x,z,r=existing.LocalX,existing.LocalZ,existing.RotY or 0 end
		local item = grid.items[id]
        for _,object in own:GetDescendants() do
            if object:IsA("BasePart") and object:FindFirstAncestor("OrbitCrown") then
                hiddenBuildParts[object]=object.LocalTransparencyModifier
                object.LocalTransparencyModifier=1
            end
        end
		ghost = Instance.new("Part")
		ghost.Name = "PlacementPreview"
		ghost.CanQuery = false
		ghost.CanCollide = false
		ghost.CanTouch = false
		ghost.Anchored = true
		ghost.Transparency = 0.24
        ghost.Material=Enum.Material.Neon
		ghost.CastShadow = false
		ghost.Size = V(item[1], 0.4, item[2])
		ghost.Parent = workspace
		local preview = Instance.new("Model")
		preview.Name = "Ghost"
		preview.WorldPivot = F()
		grid.draw(id, preview, F())
		local parts = {}
		for _, piece in preview:GetDescendants() do
			if piece:IsA("BasePart") then
				piece.CanCollide = false
				piece.CanQuery = false
				piece.CanTouch = false
				piece.CastShadow = false
				if piece.Transparency < 1 then piece.Transparency = 0.38 end
				table.insert(parts,piece)
			end
		end
		for _, effect in preview:GetDescendants() do
			if effect:IsA("Light") then effect:Destroy() end
		end
		preview.Parent = ghost
		local camera = workspace.CurrentCamera
        local zones=Instance.new("Folder")
        zones.Name="ValidPlacementCells"
        zones.Parent=ghost
        local lastKey
        -- The server's placement predicate is the sole source of truth. Green
        -- tiles describe legal snapped item centres, not the item's outline.
        local function refreshZones(initial)
            local state=get()
            if not state or not state.Career then return end
            local key={tostring(r),tostring(state.Upgrades.Stage),tostring(state.Upgrades.Cars),tostring(state.Upgrades.Promo),tostring(state.Upgrades.Studio),tostring(state.Passes and state.Passes.Legend)}
            for _,artist in state.OwnedCelebs do table.insert(key,tostring(artist.TracksReleased)) end
            for _,decor in state.Career.Items do
                table.insert(key,table.concat({decor.ItemId,tostring(decor.LocalX),tostring(decor.LocalZ),tostring(decor.RotY)},":"))
            end
            key=table.concat(key,";")
            if key==lastKey then return end
            lastKey=key
            zones:ClearAllChildren()
            local nearest,nearestX,nearestZ
            local function strip(first,last,z)
                local tile=Instance.new("Part")
                tile.Name="FreeRow";tile.Size=V(last-first+1.91,.04,1.91)
                tile.CFrame=origin*F((first+last)/2,.095,z)
                tile.Anchored=true;tile.CanCollide=false;tile.CanQuery=false;tile.CanTouch=false;tile.CastShadow=false
                tile.Material=Enum.Material.Neon;tile.Color=C("34CE52");tile.Transparency=.7;tile.Parent=zones
            end
            local edge=if state.Upgrades.Stage>=6 then 58 else 50
            for zz=-96,36,2 do
                local first
                for xx=-edge,edge,2 do
                    local valid=grid.valid(state,id,xx,zz,r,index)
                    if valid then
                        first=first or xx
                        local distance=xx*xx+(zz-24)^2
                        if not nearest or distance<nearest then nearest,nearestX,nearestZ=distance,xx,zz end
                    elseif first then
                        strip(first,xx-2,zz);first=nil
                    end
                end
                if first then strip(first,edge,zz) end
            end
            if initial and not (existing and existing.LocalX) and nearest then x,z=nearestX,nearestZ end
        end
		local function paint()
			ghost.CFrame = origin * F(x, 0.3, z) * CFrame.Angles(0, math.rad(r), 0)
			ghost.Color = C(if grid.valid(get(), id, x, z, r, index) then "22DC92" else "FD4760")
			preview:PivotTo(ghost.CFrame * F(0,-.3,0))
			for _, piece in parts do piece.Color = ghost.Color end
		end
		rotate = function()
			r = (r + 90) % 360
            refreshZones(false)
			paint()
		end
		local function aim(point)
			local ray = camera:ScreenPointToRay(point.X, point.Y)
			if ray.Direction.Y >= -0.01 then
				return
			end
			local pos = origin:PointToObjectSpace(
				ray.Origin + ray.Direction * ((origin.Y - ray.Origin.Y) / ray.Direction.Y)
			)
			x = 2 * math.round(pos.X / 2)
			z = 2 * math.round(pos.Z / 2)
			paint()
		end
		local a = input.InputBegan:Connect(function(i, processed)
			if
				not processed
				and (
					i.UserInputType == Enum.UserInputType.Touch
					or i.UserInputType == Enum.UserInputType.MouseButton1
				)
			then
				aim(i.Position)
			end
		end)
		local b = input.InputChanged:Connect(function(i, processed)
			if
				not processed
				and (
					i.UserInputType == Enum.UserInputType.Touch
					or (
						i.UserInputType == Enum.UserInputType.MouseMovement
						and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
					)
				)
			then
				aim(i.Position)
			end
		end)
		ghost.Destroying:Connect(function()
			a:Disconnect()
			b:Disconnect()
		end)
		local gridFrame = Instance.new("Part")
		gridFrame.Name = "Grid"
		gridFrame.Anchored = true
		gridFrame.CanCollide = false
		gridFrame.CanTouch = false
		gridFrame.CanQuery = false
		gridFrame.CastShadow = false
		gridFrame.Transparency = 1
		local floor = plot().FloorBase
		gridFrame.Size = V(floor.Size.X, 0.06, floor.Size.Z)
		gridFrame.CFrame = floor.CFrame * F(0, floor.Size.Y / 2 + 0.06, 0)
		gridFrame.Parent = ghost
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Top
		surface.CanvasSize = Vector2.new(gridFrame.Size.X * 12, gridFrame.Size.Z * 12)
		surface.Parent = gridFrame
		for _, horizontal in { true, false } do
			local size = if horizontal then gridFrame.Size.Z else gridFrame.Size.X
			for i = 0, size, 2 do
				local line = Instance.new("Frame")
				line.BackgroundColor3 = C("E1F7FF")
				line.BackgroundTransparency = 0.68
				line.BorderSizePixel = 0
				line.Position = if horizontal then U(0, i / size) else U(i / size, 0)
				line.Size = if horizontal then UDim2.new(1, 0, 0, 1) else UDim2.new(0, 1, 1, 0)
				line.Parent = surface
			end
		end
		local function zoom()
			local focus = gridFrame.Position
			local distance =
				math.max(48,gridFrame.Size.Z*.92,gridFrame.Size.X*camera.ViewportSize.Y/math.max(1,camera.ViewportSize.X)*.92)
			camera.CFrame = CFrame.lookAt(focus + V(0, distance, 0), focus, origin.LookVector)
		end
        local resizeView=camera:GetPropertyChangedSignal("ViewportSize"):Connect(zoom)
        ghost.Destroying:Connect(function() resizeView:Disconnect() end)
        refreshPlacement=function() refreshZones(false);paint() end
		zoom()
        refreshZones(true)
		paint()
		tools({
			{ "Повернуть", rotate },
			{
				"Поставить",
				function()
					if grid.valid(get(), id, x, z, r, index) then
						remote:FireServer("Build", id, x, z, r, index)
						exit()
					else
						toast(
							"Красная зона • выбери свободное место"
						)
					end
				end,
				"12755D",
			},
			{
				"Убрать",
				function()
					if index > 0 then
						remote:FireServer("Build", id, nil, nil, nil, index)
					end
					exit()
				end,
			},
			{ "Выход", exit },
		})
		toast(
			"Зелёные клетки • доступно для установки. Нажми или перетащи объект"
		)
	end
	local function preview(parent, id, pos, size)
  local key=parent.Name
  if previews[key] then previews[key].Parent=parent; return end
		local frame = Instance.new("ViewportFrame")
		if parent.Parent==panel then previews[key]=frame end
  frame.Name = id .. "Preview"
		frame.BackgroundTransparency = 1
		frame.Position, frame.Size = pos, size
		frame.Ambient = C("D4DFFF")
		frame.LightColor = C("FFF2DD")
		frame.LightDirection = V(-1,-2,-1)
		frame.Active = false
		frame.Parent = parent
		local model = Instance.new("Model")
		grid.draw(id, model, F())
		model.Parent = frame
		local cam = Instance.new("Camera")
		cam.FieldOfView = 36
		local center, bounds = model:GetBoundingBox()
		local direction = if id=="Hammer" then V(.16,.2,1) else V(.4,.38,1)
		local distance = math.max(bounds.X,bounds.Y,bounds.Z)*2
		cam.CFrame = CFrame.lookAt(center.Position + direction.Unit*distance,center.Position)
		cam.Parent = frame
		frame.CurrentCamera = cam
	end
	local function label(parent,value,pos,size,color,pixels)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position, l.Size, l.Text = pos, size, value
		l.Font = Enum.Font.GothamBold
		l.TextColor3 = C(color)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextScaled = true
		l.Parent = parent
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = pixels
		limit.Parent = l
		return l
	end
	local function inventory()
		local state = get()
		if not state or not state.Career or live() then return end
		local specials=0
        for _,it in state.Career.Items do if it.Variant then specials+=1 end end
        modal("Стройка   " .. (#state.Career.Items-specials) .. "/12"..(if specials>0 then "   ★ "..specials.."/4" else ""))
		local function card(id,index,stored)
			local item = grid.items[id]
			local card = row("",function() build(id,index) end,"212E46")
			card.Name = id .. index
			card.Size = UDim2.new(1,-12,0,110)
			preview(card,id,U(.01,.03),U(.34,.94))
			local special=index>0 and state.Career.Items[index].Variant
            local titles={NeonStatue="Неон • +10%",LaserArch="Лазер • +12%",GoldenPalm="Золото • +15%",MythicStatue="Миф • +20%"}
            label(card,if special then "★ "..(titles[special] or item[4]) else item[4],U(.36,.08),U(.61,.26),if special then "FFCB68" else "FCF8EF",18)
			if id == "Merch" or id == "Lounge" then
				local badge = Instance.new("Frame")
				badge.Size, badge.Position = UDim2.fromOffset(24,24), U(.36,.37)
				badge.BackgroundColor3 = C(if id == "Merch" then "FFCB68" else "68E9CE")
				badge.Parent = card
				Instance.new("UICorner",badge).CornerRadius = UDim.new(1,0)
				if id == "Merch" then
					local coin = label(badge,"$",U(0,0),U(1,1),"694324",18)
					coin.TextXAlignment = Enum.TextXAlignment.Center
				else
					for n,h in {7,13,17,11,7} do
						local line = Instance.new("Frame")
						line.BackgroundColor3 = C("0C5448")
						line.BorderSizePixel = 0
						line.Size = UDim2.fromOffset(2,h)
						line.Position = UDim2.fromOffset(n*3+2,12-h/2)
						line.Parent = badge
					end
				end
			end
			label(card,item[5],if id=="Merch" or id=="Lounge" then U(.46,.37) else U(.36,.37),U(.51,.23),"6BF6CC",16)
			local action = if index == 0 then "$" .. item[3] .. "   /   Купить"
				elseif stored then "Из инвентаря" else "Перенести или убрать"
			label(card,action,U(.36,.66),U(.61,.24),"FFD17D",16)
		end
		for i,v in state.Career.Items do card(v.ItemId,i,v.LocalX == nil) end
		for _,id in {"Merch","Lounge","Boombox","AirDancer","Arch","Statue","Light","Art"} do
			card(id,0,false)
		end
	end
	choice = Instance.new("Frame")
	choice.Name="ChoiceSheet"
	choice.Visible=false
	choice.BackgroundColor3=C("182032")
	choice.AnchorPoint=Vector2.new(.5,.5)
	choice.Parent=layer
	local function openChoice(name,solo)
		tablet.SetOpen(false)
		exit()
		current="menu"
		choice:ClearAllChildren()
		local w,h=layer.AbsoluteSize.X,layer.AbsoluteSize.Y
		local slim=w<560 and not solo
		choice.Size=UDim2.fromOffset(math.min(w-18,if solo then 435 else 764),math.min(h-18,if slim then 493 else 358))
		choice.Position=U(.5,.5)
		choice.Visible=true
		slate(choice)
  Prism.panel(choice,true)
  label(choice,name,U(.04,.018),U(.78,.117),"E8EEF8",23)
		button(choice,"×",UDim2.new(1,-46,0,6),UDim2.fromOffset(38,36),exit)
		
		return slim
	end
	local function centered(parent,text,x,y,w,h,tint,max)
		local l=label(parent,text,U(x,y),U(w,h),tint,max)
		l.TextXAlignment=Enum.TextXAlignment.Center
		l.TextWrapped=true
		return l
	end
	local function choose(name,rows,submit)
		local slim=openChoice(name,false)
		for i,item in rows do
			local key,title,benefit,hint,tint,disabled=unpack(item)
			local pos=if slim then U(.035,.154+(i-1)*.278) else U(.022+(i-1)*.323,.16)
			local size=if slim then U(.93,.257) else U(.309,.79)
			local card=button(choice,"",pos,size,function()
				if disabled then toast(disabled); return end
				exit()
				submit(key)
			end,"20293D")
			card.Name=key
			local art=if slim then .28 else 0
   Prism.icon(card,key,if slim then U(.01,.08) else U(.17,.015),if slim then U(.26,.84) else U(.66,.38))
			local x=art+.035
			local w=.93-art
			centered(card,title,x,if slim then .045 else .399,w,.148,"E8EEF8",20)
			centered(card,benefit,x,if slim then .215 else .55,w,if slim then .235 else .115,tint,18)
			centered(card,disabled or hint,x,if slim then .46 else .677,w,if slim then .175 else .111,"ABBCD5",13)
			local go=centered(card,if disabled then "ПОКА ЗАКРЫТО" else (if get().Settings.Language=="EN" then "START" else "ПОЕХАЛИ!"),x,if slim then .684 else .812,w,if slim then .264 else .148,"0E1320",16)
			go.BackgroundColor3=C(if disabled then "8291AC" else tint)
			go.BackgroundTransparency=0
			Instance.new("UICorner",go).CornerRadius=UDim.new(0,10)
		end
	end
	local function campaign(id)
		local s=get()
		if not s or not s.OwnedCelebs[id] then return end
		local d=s.OwnedCelebs[id]
		local c=s.Career
		if c.Campaigns[id] then
			toast("Промо закончится через "..math.max(0,c.Campaigns[id].Ends-os.time()).." с")
			return
		end
		if live() and s.ActiveStageCeleb==id then toast("Дождись конца шоу"); return end
		local slot=d.TracksReleased
		local pending=s.Music.Artists[id].Tracks[slot+1]
		local clip=if slot>=TRACKS then "Все хиты записаны" elseif pending and pending.Status=="Ready" then "Сначала выпусти хит" elseif c.PressUsed and c.PressUsed[id]==slot+1 then "Клип уже снят" else nil
		choose("Реклама  /  30 секунд",{
			{"Teaser","Позвать на шоу","+25% к кассе","На следующем шоу","51E1AC",if c.Tickets then "Сначала сыграй шоу" else nil},
			{"Air","Хит в Спотикайф","+50% за стримы","Последний хит на 2 минуты","79B6FF",if slot<1 then "Сначала выпусти хит" elseif c.Radio and c.Radio.Ends>os.time() then "Хит уже в эфире" else nil},
			{"Press","Снять клип","+слушатели сразу","Запись короче на 30%","F9B843",clip},
		},function(goal)
			remote:FireServer("Campaign",id,goal,if goal=="Teaser" then 0 elseif goal=="Air" then slot else slot+1)
		end)
	end
	local function studio(id,send)
		local s=get()
		if not s or not s.OwnedCelebs[id] then return end
		if s.Career.Campaigns[id] then toast("Сначала закончим рекламу"); return end
		if live() and s.ActiveStageCeleb==id then toast("Дождись конца шоу"); return end
		local artist=artists.ById[id]
		openChoice("Студия  /  "..loc.Get("RU",artist.NameKey),true)
		grid.icon(choice,"Portrait",U(.19,.132),U(.62,.425),rep.CustomAssets.Artists:FindFirstChild(artist.CustomAssetName))
		local stripe=Instance.new("Frame")
		stripe.Size,stripe.Position=U(.8,.024),U(.1,.66)
		stripe.BackgroundColor3=C("33415C")
		stripe.BorderSizePixel=0
		stripe.Parent=choice
		local fill=stripe:Clone()
		fill.BackgroundColor3=C("10B981")
		fill.Position=U(0,0)
		fill.Parent=stripe
		local progress=centered(choice,"",.06,.55,.88,.09,"E8EEF8",16)
		local action=button(choice,"",U(.055,.74),U(.89,.2),function()
			local owner=get().OwnedCelebs[id]
			local index=owner.TracksReleased+1
			local song=get().Music.Artists[id].Tracks[index]
			if song and song.Status=="Ready" then
				exit()
				send("Drop",index)
			elseif not owner.StudioFinishTime and index<=TRACKS then
				local busy=0
    for _,member in get().OwnedCelebs do if member.State=="Studio" then busy+=1 end end
    if busy>=(get().StudioSlots or 1) then toast("Все места заняты. Дождись конца записи"); return end
    send("Studio",index)
			end
		end,"10B981")
		action.Name="RecordHit"
		action.TextColor3=C("0E1320")
		action.TextScaled=true
		Instance.new("UITextSizeConstraint",action).MaxTextSize=18
  local fast=button(choice,"Ускорить запись →",U(.64,.74),U(.31,.2),function()
   local channel=user.PlayerGui:FindFirstChild("FestivalAction")
   if channel and channel:IsA("BindableEvent") then
    exit()
    channel:Fire("FinishTrack")
   end
  end,"6D4EC0")
  fast.Visible=false
  fast.TextScaled=true
  Instance.new("UITextSizeConstraint",fast).MaxTextSize=15
  local canFast=script.Parent:FindFirstChild("FestivalPanels")~=nil
  studioRefresh=function()
			local snapshot=get()
			local who=snapshot.OwnedCelebs[id]
			local count=who.TracksReleased
			local song=snapshot.Music.Artists[id].Tracks[count+1]
			local ready=song and song.Status=="Ready"
			local duration=who.StudioRemainingSec or snapshot.RecordSeconds[id] or artist.StudioDurationSec
			local left=who.StudioFinishTime and math.max(0,who.StudioFinishTime-os.time())
   fast.Visible=canFast and type(left)=="number" and not ready and left>0
   action.Size=U(if fast.Visible then .56 else .89,.20)
   progress.Text=math.min(TRACKS,count+(if ready then 1 else 0)).." / "..TRACKS.." хитов"
			fill.Size=U((count+(if ready then 1 elseif left then math.clamp(1-left/duration,0,1) else 0))/TRACKS,1)
			action.Text=if ready then "ВЫПУСТИТЬ ХИТ!" elseif left then "Идёт запись  /  "..left.." с" elseif count>=TRACKS then "Все хиты выпущены" else "ЗАПИСАТЬ ХИТ ("..duration.." сек)"
			action.BackgroundColor3=C(if ready then "53F4AD" elseif left then "90BCFF" else "10B981")
		end
		studioRefresh()
	end
	local function program()
		local s=get()
		if live() or not s then return end
  if (s.ConcertCooldownEndsAt or 0)>os.time() then toast("Дождись следующего шоу"); return end
  if not s.ActiveStageCeleb then toast("Сначала поставь артиста на сцену"); return end
		if s.OnboardingStep<4 then
			tablet.SetOpen(false)
			exit()
			launch("Cash")
			return
		end
		local ru=s.Settings.Language~="EN"
        local fmt=require(rep.Shared.Math.EconomyMath).formatNumber
        local rows={}
        for _,info in {{"Cash","КАССА","CASH","56E1AC"},{"Hype","ХАЙП","HYPE","79B6FF"},{"XP","ОПЫТ","XP","F9B843"}} do
            local q=s.Forecasts[info[1]]
            if not q then
                toast(if ru then "Выбери артиста" else "Select an artist")
                return
            end
            table.insert(rows,{info[1],(if ru then info[2] else info[3]).." · "..q.Seats.."/"..s.Capacity,
                "$"..fmt(q.Low).."–$"..fmt(q.High).." · "..fmt(q.XP).." XP",
                "+"..q.MinFans.."–"..q.MaxFans..(if ru then " слушателей" else " listeners"),info[4]})
        end
        choose(if ru then "Программа · прогноз по качеству шоу" else "Program · estimated by performance",rows,launch)
	end
 local festival=require(script.Parent.FestivalHUD).mount(layer,hud,{
  get=get,live=live,plot=plot,toast=toast,tablet=tablet,remote=remote,build=inventory,
  toggle=toggleKit,hasTablet=hasTablet,
  fly=function() if current=="drone" then exit() else drone() end end,
 })
 Prism.watch(layer)








































	local settings = hud:FindFirstChild("SettingsPanel")
	local toggles = {}
	if settings then
		local close = settings:FindFirstChild("CloseSettings")
		if close then
			close.Position = UDim2.new(.68,0,0,234)
			close.Size = UDim2.new(.32,0,0,40)
		end
		for i,key in {"Light","NoFlight"} do
			local switch = button(settings,key,UDim2.new((i-1)*.335,3,0,235),UDim2.new(.335,-4,0,38),
				function() remote:FireServer(key) end)
			switch.TextSize = 11
			switch.ZIndex = settings.ZIndex+1
			toggles[key] = switch
		end
	end
	remote.OnClientEvent:Connect(toast)
	user.CharacterRemoving:Connect(function()
		exit()

	end)
	input.InputBegan:Connect(function(i, used)
		if used or input:GetFocusedTextBox() then
			return
		end
		if current=="frontrow" and (i.UserInputType==Enum.UserInputType.MouseButton2 or i.KeyCode==Enum.KeyCode.W or i.KeyCode==Enum.KeyCode.S or i.KeyCode==Enum.KeyCode.A or i.KeyCode==Enum.KeyCode.D) then exit();return end
  if i.KeyCode == Enum.KeyCode.R and rotate then
			rotate()
		elseif i.KeyCode == Enum.KeyCode.Escape then
			exit()
		end
	end)
	local lastStage
	local function sync(s)
  festival.sync(s)
  if refreshPlacement then refreshPlacement() end
  if not s.Career then
			return
		end
		workspace:SetAttribute("LightMode", s.Career.Light)
		if toggles.Light then
			local ru = not s.Settings or s.Settings.Language ~= "EN"
			toggles.Light.Text = if ru then (if s.Career.Light then "Эффекты: мин" else "Эффекты: все") else (if s.Career.Light then "FX: low" else "FX: full")
			toggles.NoFlight.Text = if ru then (if s.Career.NoFlight then "Пролёт: нет" else "Пролёт: да") else (if s.Career.NoFlight then "Flyby: off" else "Flyby: on")
		end
		local stage = s.Upgrades.Stage
		if not lastStage and not s.Career.Seen and s.OnboardingStep == 0 then
			if not view("intro") then
				return
			end
			remote:FireServer("Seen")
			intro.Visible = true
   Prism.panel(intro,true)
		elseif lastStage and stage > lastStage then
			toast("Глава " .. stage .. " • " .. (upgrade.Visuals.Stage[stage] and upgrade.Visuals.Stage[stage].DisplayName or tostring(stage)))
			if not s.Career.NoFlight and not current and not tablet.IsOpen() and not live() then
				view("flight")
			end
		end
		lastStage = stage
	end
	run.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if save and save.camera ~= cam then
			exit()
		elseif pendingSubject and not save and cam then
			local subject = humanoid()
			if subject then
				cam.CameraSubject = subject
				cam.CameraType = Enum.CameraType.Custom
				pendingSubject = false
			end
		end
		local settings = hud:FindFirstChild("SettingsPanel") :: Frame?
  local blocked=tablet.IsOpen() or (settings and settings.Visible) or user.PlayerGui:GetAttribute("FestivalModal")==true or hud.OfflineModal.Visible
		if current == "menu" and blocked then
			exit()
		end
		if save and (blocked or (showAtStart and not live()) or (not showAtStart and live())) then
			exit()
		end
		local state = get()
  local nowLive=live()
  if nowLive and not showWasLive and not current and not blocked and state and state.Upgrades.Stage>=8 and not state.Career.NoFlight then
   view("frontrow")
  end
  showWasLive=nowLive
  if current=="frontrow" and (not nowLive or not user.Character or not humanoid() or humanoid().Health<=0) then exit() end
  festival.update(state~=nil and (not current or current=="drone" or current=="frontrow") and not blocked,current=="drone")

		hud:SetAttribute("FocusMenu", blocked or window.Visible or choice.Visible or current == "build")
		if studioRefresh then studioRefresh() end
		if caption then
			local left = math.max(0, caption:GetAttribute("Ends") - os.time())
			caption.Text = caption.Name .. " • " .. left .. " с"
			if left == 0 then
				exit()
			end
		end
		if not save or current == "build" then
			return
		end
		local t = os.clock() - opened
		if current=="frontrow" then
   cam.FieldOfView=if cam.ViewportSize.X<cam.ViewportSize.Y then 76 else 62
   local venue=plot()
   local vip=venue and (venue:GetAttribute("ShowAttendance") or 0)>80
   if vip and t<5.7 and not game:GetService("GuiService").ReducedMotionEnabled then
    local angle=.31-t*.082
    cam.CFrame=origin*CFrame.lookAt(V(88*math.sin(angle),47-t*1.6,88*math.cos(angle)),V(0,27,-3))
    return
   end
   local zoom=math.clamp((t-(if vip then 5.7 else 0))/5,0,1)
   cam.CFrame=origin*CFrame.lookAt(V(-2.2+math.sin(t*.23)*2,15-zoom*5,-3-zoom*14),V(0,10,-63))
   return
  elseif current == "drone" then
   if not input:GetFocusedTextBox() then
				for _, key in { "A", "D", "W", "S" } do
					if input:IsKeyDown(Enum.KeyCode[key]) then
						auto = false
						angle += dt * (if key == "A" then -1 elseif key == "D" then 1 else 0)
						height = math.clamp(
							height + dt * (if key == "W" then 14 elseif key == "S" then -14 else 0),
							4,
							48
						)
					end
				end
			end
			if auto then
				angle += dt * 0.22
			end
		else
			local dur = if current == "intro" then 11 else 1.65
			if t >= dur then
				exit()
				return
			end
			angle = 0.42 * (1 - t / dur)
			height = 7 + 10 * (1 - t / dur)
			radius = 44 - 16 * t / dur
		end
		cam.CFrame = origin
			* CFrame.lookAt(
				V(math.sin(angle)*radius,height,math.cos(angle)*radius+(if state and state.Upgrades.Stage>=8 then -26 else 0)),
    if state and state.Upgrades.Stage>=8 then V(0,7,-46) else V(0, 5, -6)
			)
	end)
	return { studio = studio, program = program, campaign = campaign, sync = sync, exit = exit }
end
return attach
