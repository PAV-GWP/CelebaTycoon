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
	local namesEN={Art="Vinyl",Merch="Merch kiosk",Lounge="Lounge",Boombox="Boombox",AirDancer="Air dancer",Arch="Neon arch",Statue="Golden statue",Light="Neon palm",RoofTrophy="Rooftop Trophy"}
	local function buildQuote(state,id,source)
		local price,reason=grid.quote(state,id,source)
		local en=state.Settings and state.Settings.Language=="EN"
		local explanation=if reason then grid.message(state,id,reason) else ""
		if not reason and price>0 and not state.OwnedCelebs.twelve_twelve then
			explanation=if en then "$100 reserved for the 12:12 contract" else "$100 останется на контракт 12:12"
		end
		return price,state.Cash-price,reason==nil,explanation,en
	end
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
	local closeButton=button(header,"Закрыть ×",UDim2.new(1,-105,0,7),UDim2.fromOffset(96,40),exit)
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
		title.TextWrapped=true
		local state=get()
		closeButton.Text=if state and state.Settings and state.Settings.Language=="EN" then "Close ×" else "Закрыть ×"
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
	local function build(id,index,source,uid)
		local initialState=get()
		if not initialState or not initialState.Career or live() then return end
		local selected=initialState.Career.Items[index]
		if index>0 and (not selected or selected.ItemId~=id or (uid and grid.uid(selected,index)~=uid)) then return end
		source=source or (if index>0 then "Storage" elseif (initialState.Career.FreeDecor[id] or 0)>0 then "FreeDecor" else "Purchase")
		uid=uid or (if selected then grid.uid(selected,index) else id)
		local requestId=game:GetService("HttpService"):GenerateGUID(false)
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
		local freeRows={}
		local hint=Instance.new("Part")
		hint.Name="NearestValidCell"
		hint.Anchored=true
		hint.CanCollide,hint.CanQuery,hint.CanTouch,hint.CastShadow=false,false,false,false
		hint.Material=Enum.Material.Neon
		hint.Color=C("83FFE0")
		hint.Size=V(1.95,.08,1.95)
		hint.Transparency=1
		hint.Parent=ghost
		local warning=Instance.new("BillboardGui")
		warning.Size=UDim2.fromOffset(238,44)
		warning.StudsOffsetWorldSpace=origin.LookVector*4
		warning.AlwaysOnTop=true
		warning.Parent=ghost
		local explanation=Instance.new("TextLabel")
		explanation.Size=U(1,1)
		explanation.BackgroundColor3=C("401F32")
		explanation.BackgroundTransparency=.12
		explanation.TextColor3=C("FFE7DD")
		explanation.Font=Enum.Font.GothamBold
		explanation.TextSize=13
		explanation.TextWrapped=true
		explanation.Parent=warning
		Instance.new("UICorner",explanation).CornerRadius=UDim.new(0,10)
        -- The server's placement predicate is the sole source of truth. Green
        -- tiles describe legal snapped item centres, not the item's outline.
        local function refreshZones(initial)
            local state=get()
            if not state or not state.Career then return end
            local key={tostring(r),tostring(state.Upgrades.Stage),tostring(state.Upgrades.Cars),tostring(state.Upgrades.Promo),tostring(state.Upgrades.Studio),tostring(state.Passes and state.Passes.Legend)}
            for _,artist in state.OwnedCelebs do table.insert(key,tostring(artist.TracksReleased)) end
            for _,decor in state.Career.Items do
				table.insert(key,table.concat({decor.ItemId,decor.Variant or "",tostring(decor.LocalX),tostring(decor.LocalZ),tostring(decor.RotY)},":"))
            end
            key=table.concat(key,";")
            if key==lastKey then return end
            lastKey=key
			zones:ClearAllChildren()
			table.clear(freeRows)
			local check=grid.checker(state,id,r,index)
            local nearest,nearestX,nearestZ
			local function strip(first,last,z)
				table.insert(freeRows,{first,last,z})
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
					local valid=check(xx,zz)==nil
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
			local state=get()
			if not state or not state.Career then return end
			local ok,reason,nearest=grid.valid(state,id,x,z,r,index,freeRows)
			local _,denied=grid.quote(state,id,source)
			local actual=state.Career.Items[index]
			if index>0 and (not actual or grid.uid(actual,index)~=uid) then denied="Unavailable" end
			if denied and reason~="DecorLimit" then ok,reason,nearest=false,denied,nil end
			ghost.Color=C(if ok then "22DC92" else "FD4760")
			warning.Enabled=not ok
			explanation.Text=if ok then "" else grid.message(state,id,reason)
			hint.Transparency=if nearest then .32 else 1
			if nearest then hint.CFrame=origin*F(nearest.X,.18,nearest.Z) end
			preview:PivotTo(ghost.CFrame * F(0,-.3,0))
			for _, piece in parts do piece.Color = ghost.Color end
		end
		local confirmation=nil
		local refreshConfirmation=nil
		local lastRotation=-1
		rotate = function()
			if confirmation or os.clock()-lastRotation<.08 then return end
			lastRotation=os.clock()
			r = (r + 90) % 360
            refreshZones(false)
			paint()
		end
		local function aim(point)
			if confirmation then return end
			local ray = camera:ScreenPointToRay(point.X, point.Y)
			if ray.Direction.Y >= -0.01 then
				return
			end
			local pos = origin:PointToObjectSpace(
				ray.Origin + ray.Direction * ((origin.Y - ray.Origin.Y) / ray.Direction.Y)
			)
			local nextX,nextZ=2*math.round(pos.X/2),2*math.round(pos.Z/2)
			if nextX==x and nextZ==z then return end
			x,z=nextX,nextZ
			paint()
		end
		local pinned=false
		local a = input.InputBegan:Connect(function(i, processed)
			if not processed and i.KeyCode==Enum.KeyCode.R and rotate then rotate();return end
			if
				not processed
				and (
					i.UserInputType == Enum.UserInputType.Touch
					or i.UserInputType == Enum.UserInputType.MouseButton1
				)
			then
				pinned=true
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
						and (not pinned or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
					)
				)
			then
				aim(i.Position)
			end
		end)
		ghost.Destroying:Connect(function()
			a:Disconnect()
			b:Disconnect()
			if confirmation then confirmation:Destroy();confirmation=nil end
			refreshConfirmation=nil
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
        refreshPlacement=function()
            refreshZones(false)
            paint()
            if refreshConfirmation then refreshConfirmation() end
        end
		zoom()
        refreshZones(true)
		paint()
		local function submitPlacement()
			local state=get()
			if not state or not state.Career or live() then return end
			local reason=grid.checker(state,id,r,index)(x,z)
			local _,denied=grid.quote(state,id,source)
			if reason or denied then
				toast(grid.message(state,id,reason or denied))
				return
			end
			if index>0 then
				remote:FireServer("Build",uid,source,{X=x,Z=z},r,requestId)
				exit()
				return
			end
			if confirmation then return end
			local shade=Instance.new("TextButton")
			shade.Name="BuildConfirmation"
			shade.Size=U(1,1)
			shade.Text=""
			shade.AutoButtonColor=false
			shade.BackgroundColor3=C("091222")
			shade.BackgroundTransparency=.38
			shade.BorderSizePixel=0
			shade.Active=true
			shade.ZIndex=40
			shade.Parent=layer
			confirmation=shade
			local sheet=Instance.new("Frame")
			sheet.Name="Purchase"
			sheet.AnchorPoint=Vector2.new(.5,.5)
			sheet.Position=U(.5,.5)
			sheet.Size=UDim2.new(1,-24,1,-24)
			sheet.BackgroundColor3=C("182032")
			sheet.BorderSizePixel=0
			sheet.Active=true
			sheet.ZIndex=41
			sheet.Parent=shade
			local constraint=Instance.new("UISizeConstraint")
			constraint.MaxSize=Vector2.new(390,246)
			constraint.Parent=sheet
			Instance.new("UICorner",sheet).CornerRadius=UDim.new(0,18)
			local function line(name,y,height,color,limit)
				local text=Instance.new("TextLabel")
				text.Name=name
				text.Position=U(.05,y)
				text.Size=U(.9,height)
				text.BackgroundTransparency=1
				text.Font=Enum.Font.GothamBold
				text.TextScaled=true
				text.TextWrapped=true
				text.TextColor3=C(color)
				text.ZIndex=42
				text.Parent=sheet
				Instance.new("UITextSizeConstraint",text).MaxTextSize=limit
				return text
			end
			local heading=line("Item",.04,.16,"F3FAFF",21)
			local amount=line("Price",.21,.12,"E8EEF8",17)
			local balanceText=line("BalanceAfter",.34,.14,"6BF6CC",19)
			local reason=line("Reserve",.49,.22,"FFD17D",15)
			local function dismiss()
				if confirmation~=shade then return end
				confirmation=nil
				refreshConfirmation=nil
				shade:Destroy()
			end
			local quotedPrice=nil
			local cancel=button(sheet,"Cancel",U(.05,.75),U(.425,.2),dismiss)
			cancel.ZIndex=42
			local accept=button(sheet,"Confirm",U(.525,.75),U(.425,.2),function()
				if confirmation~=shade then return end
				local latest=get()
				if not latest or not latest.Career or live() then dismiss();return end
				local price,_,allowed,message=buildQuote(latest,id,source)
				if price~=quotedPrice then
					if refreshConfirmation then refreshConfirmation() end
					return
				end
				if not allowed then
					if refreshConfirmation then refreshConfirmation() end
					toast(message)
					return
				end
				local invalid=grid.checker(latest,id,r,index)(x,z)
				if invalid then
					dismiss()
					toast(grid.message(latest,id,invalid))
					return
				end
				dismiss()
				remote:FireServer("Build",uid,source,{X=x,Z=z},r,requestId)
				exit()
			end,"12755D")
			accept.ZIndex=42
			shade.Activated:Connect(dismiss)
			refreshConfirmation=function()
				if confirmation~=shade then return end
				local latest=get()
				if not latest or not latest.Career then dismiss();return end
				local price,balance,allowed,message,isEnglish=buildQuote(latest,id,source)
				quotedPrice=price
				heading.Text=if isEnglish then "Place "..namesEN[id].."?" else "Установить «"..grid.items[id][4].."»?"
				amount.Text=if price==0 then (if isEnglish then "Free placement · $0" else "Бесплатная установка · $0")
					else (if isEnglish then "Price $" else "Цена $")..price
				balanceText.Text=(if isEnglish then "Balance after placement " else "Остаток после установки ")
					..(if balance<0 then "−$"..(-balance) else "$"..balance)
				balanceText.TextColor3=C(if allowed then "6BF6CC" else "FF9A9A")
				reason.Text=message
				cancel.Text=if isEnglish then "Cancel" else "Отмена"
				accept.Text=if allowed then (if isEnglish then "Confirm" else "Подтвердить")
					else (if isEnglish then "Unavailable" else "Недоступно")
				accept.BackgroundColor3=C(if allowed then "12755D" else "493344")
				accept.AutoButtonColor=allowed
			end
			refreshConfirmation()
		end
		local buildState=get()
		local buildEnglish=buildState and buildState.Settings and buildState.Settings.Language=="EN"
		tools({
			{ if buildEnglish then "Rotate (R)" else "Повернуть (R)", rotate },
			{
				if buildEnglish then "Place" else "Поставить",
				submitPlacement,
				"12755D",
			},
			{
				if existing and existing.LocalX~=nil then (if buildEnglish then "Store" else "На склад") else (if buildEnglish then "Cancel" else "Отмена"),
				function()
					if existing and existing.LocalX~=nil and not live() then
						remote:FireServer("Build",uid,"Storage",nil,nil,requestId)
					end
					exit()
				end,
			},
			{ if buildEnglish then "Exit" else "Выход", exit },
		})
		toast(
			if buildEnglish then "Green cells are available • tap or drag to place" else "Зелёные клетки • доступно для установки. Нажми или перетащи объект"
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
	local function inventory(tab)
		local state = get()
		if not state or not state.Career or live() then return end
		local placed,stored,specials=0,0,0
		local career=state.Career
		local credits=career.FreeDecor or {}
		local catalog={"Art","Boombox","Light","AirDancer","Merch","Lounge","Arch","Statue"}
		for _,v in career.Items do
			if v.LocalX==nil then stored+=1
			elseif v.Variant then specials+=1
			else placed+=1 end
		end
		local storageIds=table.clone(catalog)
		table.insert(storageIds,"RoofTrophy")
		for _,id in storageIds do
			local n=credits[id]
			stored+=if n==true then 1 else n or 0
		end
		local en=state.Settings and state.Settings.Language=="EN"
		local mine=tab=="Storage" or (tab~="Purchase" and stored+placed+specials>0)
		modal((if en then "Yard: " else "На дворе: ")..placed.."/12 · ★ "..specials.."/4\n"..(if en then "In storage: " else "На складе: ")..stored)
		local tabs=row("",function() end,"182032")
		tabs.AutoButtonColor=false
		button(tabs,if en then "Mine" else "Моё",U(0,0),U(.49,1),function() inventory("Storage") end,if mine then "12755D" else "283450")
		button(tabs,if en then "Buy" else "Купить",U(.51,0),U(.49,1),function() inventory("Purchase") end,if mine then "283450" else "12755D")
		local function card(id,index,storedItem,source,quantity)
			local item=grid.items[id]
			local uid=if index>0 then grid.uid(career.Items[index],index) else id
			local card=row("",function() build(id,index,source,uid) end,"212E46")
			card.Name = id .. index
			local bonus=id=="Merch" or id=="Lounge"
			card.Size=UDim2.new(1,-12,0,if bonus then 142 else 110)
			preview(card,id,U(.01,.03),U(.34,.94))
			local special=index>0 and state.Career.Items[index].Variant
			local titles=if en then {NeonStatue="Neon · +10%",LaserArch="Laser · +12%",GoldenPalm="Gold · +15%",MythicStatue="Mythic · +20%"}
				else {NeonStatue="Неон · +10%",LaserArch="Лазер · +12%",GoldenPalm="Золото · +15%",MythicStatue="Миф · +20%"}
			local name=if special then "★ "..titles[special] elseif en then namesEN[id] else item[4]
			if quantity then name..=" ×"..quantity end
			label(card,name,U(.36,.04),U(.61,.24),if special then "FFCB68" else "FCF8EF",18)
			if id == "Merch" or id == "Lounge" then
				local badge = Instance.new("Frame")
				badge.Size,badge.Position=UDim2.fromOffset(24,24),U(.36,.28)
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
			local description=if en then ({Merch="+5% show cash",Lounge="+5% listeners",Light="Lighting",Arch="Lighting"})[id] or "Decor" else item[5]
			label(card,description,if bonus then U(.46,.28) else U(.36,.34),U(.51,.19),"6BF6CC",16)
			if bonus then
				local note=if en then "Duplicates do not stack (max. 1 active bonus)" else "Бонус не суммируется от дублей (макс. 1 активный бонус)"
				local detail=label(card,note,U(.36,.48),U(.61,.26),"B9C9E6",13)
				detail.TextWrapped=true
			end
			local price,balance,allowed=buildQuote(state,id,source)
			local action
			if index==0 then
				local cost=if price==0 then (if en then "Free" else "Бесплатно") else "$"..price
				local after=if balance<0 then "−$"..(-balance) else "$"..balance
				action=cost..(if en then " · Left " else " · Остаток ")..after
			elseif storedItem then
				action=(if en then "Storage · $0 · Left $" else "Склад · $0 · Остаток $")..balance
			else
				action=if en then "Move or remove" else "Перенести или убрать"
			end
			label(card,action,U(.36,if bonus then .76 else .65),U(.61,.2),if allowed then "FFD17D" else "FF9A9A",16)
		end
		if mine then
			for _,id in storageIds do
				local n=if credits[id]==true then 1 else credits[id] or 0
				if n>0 then card(id,0,true,"FreeDecor",n) end
			end
			for _,onYard in {false,true} do
				for i,v in career.Items do
					if (v.LocalX~=nil)==onYard then card(v.ItemId,i,not onYard,"Storage") end
				end
			end
			if stored+placed+specials==0 then
				row(if en then "Storage is empty · Browse catalog" else "Склад пуст · Открыть каталог",function() inventory("Purchase") end)
			end
		else
			for _,id in catalog do card(id,0,false,"Purchase") end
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
	local function wording(ru,en)
		local state=get()
		return if state and state.Settings.Language=="EN" then en else ru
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
			local go=centered(card,if disabled then wording("ПОКА ЗАКРЫТО","LOCKED") else wording("ЗАПУСТИТЬ","START"),x,if slim then .684 else .812,w,if slim then .264 else .148,"0E1320",16)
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
			toast(wording("Кампания артиста закончится через ","Artist campaign ends in ")..math.max(0,c.Campaigns[id].Ends-os.time())..wording(" с","s"))
			return
		end
		if live() and s.ActiveStageCeleb==id then toast(wording("Дождись конца шоу","Wait for the show to end")); return end
		local slot=d.TracksReleased
		local pending=s.Music.Artists[id].Tracks[slot+1]
		local releaseFirst=wording("Сначала выпусти хит","Release a hit first")
		local clip=if slot>=TRACKS then wording("Все хиты выпущены","All hits released") elseif pending and pending.Status=="Ready" then releaseFirst elseif c.PressUsed and c.PressUsed[id]==slot+1 then wording("Клип уже снят","Video already filmed") else nil
		choose(wording("Кампания артиста  /  30 секунд","Artist campaign  /  30 seconds"),{
			{"Teaser",wording("Тизер","Teaser"),wording("+25% к кассе","+25% ticket earnings"),wording("На следующем шоу","Next show"),"51E1AC",if c.Tickets then wording("Сначала сыграй шоу","Play a show first") else nil},
			{"Air",wording("Эфир","On air"),wording("+50% за стримы","+50% stream earnings"),wording("Последний хит на 2 минуты","Latest hit for 2 minutes"),"79B6FF",if slot<1 then releaseFirst elseif c.Radio and c.Radio.Ends>os.time() then wording("Хит уже в эфире","Already on air") else nil},
			{"Press",wording("Клип","Video"),wording("+слушатели сразу","Instant listeners"),wording("Время в студии −30%","Studio time −30%"),"F9B843",clip},
		},function(goal)
			remote:FireServer("Campaign",id,goal,if goal=="Teaser" then 0 elseif goal=="Air" then slot else slot+1)
		end)
	end
	local function studio(id,send)
		local s=get()
		if not s or not s.OwnedCelebs[id] then return end
		if s.Career.Campaigns[id] then toast(wording("Дождись конца кампании артиста","Wait for the artist campaign to end")); return end
		if live() and s.ActiveStageCeleb==id then toast(wording("Дождись конца шоу","Wait for the show to end")); return end
		local artist=artists.ById[id]
		openChoice(wording("Студия  /  ","Studio  /  ")..loc.Get(s.Settings.Language,artist.NameKey),true)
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
    if busy>=(get().StudioSlots or 1) then toast(wording("Все места заняты. Дождись конца записи","Studio full. Wait for a recording to finish")); return end
    send("Studio",index)
			end
		end,"10B981")
		action.Name="RecordHit"
		action.TextColor3=C("0E1320")
		action.TextScaled=true
		Instance.new("UITextSizeConstraint",action).MaxTextSize=18
  local fast=button(choice,wording("Ускорить запись →","Speed up recording →"),U(.64,.74),U(.31,.2),function()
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
			local duration=who.StudioRemainingSec or (snapshot.RecordSeconds and snapshot.RecordSeconds[id]) or artist.StudioDurationSec
			local left=who.StudioFinishTime and math.max(0,who.StudioFinishTime-os.time())
   fast.Visible=canFast and type(left)=="number" and not ready and left>0
   action.Size=U(if fast.Visible then .56 else .89,.20)
   progress.Text=wording("Выпущено: ","Released: ")..count.." / "..TRACKS.." · +"..(count*15)..wording("% к базе концерта","% base concert earnings")..(if ready then wording(" · 1 готов к релизу!"," · 1 ready to release!") else "")
			fill.Size=U((count+(if ready then 1 elseif left then math.clamp(1-left/math.max(1,duration),0,1) else 0))/TRACKS,1)
			action.Text=if ready then wording("Релиз: стримы и +15% к базе концерта","Release: streams and +15% base concert earnings") elseif left then wording("Запись  /  ","Recording  /  ")..left..wording(" с","s") elseif count>=TRACKS then wording("Все хиты выпущены","All hits released") else wording("Записать хит (","Record hit (")..duration..wording(" сек)","s)")
			action.BackgroundColor3=C(if ready then "53F4AD" elseif left then "90BCFF" else "10B981")
		end
		studioRefresh()
	end
	local function program()
		local s=get()
		if live() or not s then return end
  local ru=s.Settings.Language~="EN"
  if (s.ConcertCooldownEndsAt or 0)>os.time() then toast(if ru then "Дождись следующего шоу" else "Wait for the next show"); return end
  if not s.ActiveStageCeleb then toast(if ru then "Сначала поставь артиста на сцену" else "Put an artist on stage first"); return end
  local economy=require(rep.Shared.Math.EconomyMath)
  local function showTier(state)
   local stage=state.Upgrades.Stage
   if stage<=2 then return wording("Грув · 3 дорожки","Groove · 3 lanes") end
   if stage<=6 then return wording("Ответ зала · золотые ноты · с этапа 3 — 4 дорожки","Crowd response · gold notes · 4 lanes from stage 3") end
   if stage<=11 then return wording("Соло-припев · комбо ×1,5 · 4 дорожки","Solo chorus · ×1.5 combo · 4 lanes") end
   return wording("Финальный энкор · 4 дорожки","Final encore · 4 lanes")
  end
  local function studioJobs(state)
   local jobs=0
   local now=os.time()
   for _,member in state.OwnedCelebs do
    if member.State=="Studio" and (member.StudioFinishTime or 0)>now then jobs+=1 end
   end
   if jobs==0 then return wording("Запусти запись в студии, чтобы ускорить её на шоу!","Start a studio recording to speed it up during the show!") end
   return wording("Ускорит активных записей в студии: ","Active studio recordings accelerated: ")..jobs..wording(" (−3с за Perfect)"," (−3s per Perfect)")
  end
  local function audienceText(q,state)
   local demand=q.Demand or q.Seats
   local cap=q.Capacity or state.Capacity
   local lines={
    if ru then "Спрос: "..demand.." фанатов" else "Demand: "..demand.." fans",
    if ru then "Вместимость зала: "..cap.." мест" else "Venue capacity: "..cap.." seats",
   }
   local hint=economy.demandHint(demand,cap,not ru)
   if hint~="" then table.insert(lines,hint) end
   if q.FanWave then
    table.insert(lines,if ru then "Фан-волна · +35% к спросу · шанс редкого гостя ×1,5" else "Fan Wave · +35% demand · rare guest chance ×1.5")
   end
   if state.ActiveStageCeleb=="crazy_k1d" then table.insert(lines,studioJobs(state)) end
   return table.concat(lines,"\n")
  end
  local function startProgram(key)
   local latest=get()
   local forecast=latest and latest.Forecasts and latest.Forecasts[key]
   if forecast then toast(showTier(latest).."\n"..audienceText(forecast,latest)) end
   launch(key)
  end
		if s.OnboardingStep<4 then
			tablet.SetOpen(false)
			exit()
			startProgram("Cash")
			return
		end
  local fmt=economy.formatNumber
  local forecasts=s.Forecasts
  if not forecasts or not forecasts.Cash or not forecasts.Hype or not forecasts.XP then
   toast(wording("Выбери артиста","Select an artist"))
   return
  end
  local maxLevel=s.ManagerLevel>=30
  local reputation=(s.Career and s.Career.TourReputation) or 0
  local slim=openChoice(wording("Программа · ","Program · ")..showTier(s),false)
  local audience=audienceText(forecasts.Cash,s)
  local _,breaks=string.gsub(audience,"\n","")
  local summaryHeight=.105+breaks*.032
  local summary=centered(choice,audience,.035,.137,.93,summaryHeight,if forecasts.Cash.FanWave then "FFD778" else "87F9DF",15)
  summary.Name="AudienceForecast"
  local top=.15+summaryHeight
  local height=.975-top
  local programs={
   {"Cash",wording("КАССА","CASH"),wording("Собрать кассу","Collect takings"),"56E1AC"},
   {"Hype",wording("ХАЙП","HYPE"),wording("Разогнать хайп","Build hype"),"79B6FF"},
   {"XP",if maxLevel then wording("Репутация тура · MAX LV","Tour reputation · MAX LV") else wording("ОПЫТ","XP"),if maxLevel then wording("Тур-престиж","Tour prestige") else wording("Качать уровень","Level up"),"F9B843"},
  }
  for i,info in programs do
   local key,title,caption,tint=unpack(info)
   local q=forecasts[key]
   local cash="$"..fmt(q.Low).."–$"..fmt(q.High)
   local fans="+"..fmt(q.MinFans).."–"..fmt(q.MaxFans)..wording(" слушателей"," listeners")
   local xp=if maxLevel then "" else "+"..fmt(q.XP).." XP"
   local primary,detail
   if key=="Cash" then
    primary=cash
    detail=fans..(if maxLevel then "" else " · "..xp)
   elseif key=="Hype" then
    primary=fans
    detail=cash..(if maxLevel then "" else " · "..xp).."\n"..wording("Фан-волна · +35% спроса на следующее шоу","Fan Wave · +35% demand next show")
   else
    primary=if maxLevel then wording("+1 престиж","+1 prestige") else xp
    detail=cash.." · "..fans
    if maxLevel then
     detail..="\n"..wording("До бесплатного прокрута: ","Prestige to free spin: ")..(3-reputation%3).."/3"
    end
   end
   local pos=if slim then U(.035,top+(i-1)*height/3) else U(.022+(i-1)*.323,top)
   local size=if slim then U(.93,height/3-.01) else U(.309,height)
   local card=button(choice,"",pos,size,function()
    exit()
    startProgram(key)
   end,"20293D")
   card.Name=key
   local x=if slim then .27 else .035
   local w=if slim then .70 else .93
   Prism.icon(card,key,if slim then U(.045,.035) else U(.08,.265),if slim then U(.17,.55) else U(.22,.19))
   centered(card,title,if slim then .012 else .31,if slim then .59 else .265,if slim then .25 else .65,if slim then .36 else .19,"E8EEF8",15)
   centered(card,primary,x,.025,w,if slim then .30 else .235,tint,24)
   centered(card,detail,x,if slim then .33 else .465,w,if slim then .32 else .265,"B8C8DF",13)
   local go=centered(card,caption,x,if slim then .675 else .755,w,if slim then .285 else .205,"0E1320",16)
   go.BackgroundColor3=C(tint)
   go.BackgroundTransparency=0
   Instance.new("UICorner",go).CornerRadius=UDim.new(0,10)
  end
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
		if lastStage and stage > lastStage then
			toast("Глава " .. stage .. " • " .. (upgrade.Visuals.Stage[stage] and upgrade.Visuals.Stage[stage].DisplayName or tostring(stage)))
			if not s.Career.NoFlight and not current and not tablet.IsOpen() and not live() then
				view("flight")
			end
		end
		lastStage = stage
	end
	run.RenderStepped:Connect(function(dt)
		if user.PlayerGui:GetAttribute("CityIntro") then return end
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
  local venue = if nowLive and (not showWasLive or current == "frontrow") then plot() else nil
  local flightProgress = nil
  if venue then
   local audioStartAt = venue:GetAttribute("AudioStartAt")
   local flightEndAt = venue:GetAttribute("FlightEndAt")
   local playAt = venue:GetAttribute("PlayAt")
   local serverNow = workspace:GetServerTimeNow()
   if typeof(audioStartAt) == "number" and typeof(flightEndAt) == "number"
    and typeof(playAt) == "number" and serverNow >= audioStartAt then
    local deadline = math.min(flightEndAt, playAt - 3)
    if deadline > audioStartAt then
     flightProgress = math.clamp((serverNow - audioStartAt) / (deadline - audioStartAt), 0, 1)
    end
   end
  end
  if nowLive and not showWasLive and flightProgress and flightProgress < 1
   and not current and not blocked and state and state.Upgrades.Stage >= 8
   and state.Career and not state.Career.NoFlight then
   view("frontrow")
  end
  showWasLive = nowLive and (showWasLive or flightProgress ~= nil)
  if current == "frontrow" then
   local subject = humanoid()
   if not nowLive or not venue or not flightProgress or not user.Character
    or not subject or subject.Health <= 0 or (state and state.Career and state.Career.NoFlight) then
    exit()
   end
  end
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
		if current == "frontrow" then
   cam.FieldOfView = if cam.ViewportSize.X < cam.ViewportSize.Y then 76 else 62
   local vip = venue and (venue:GetAttribute("ShowAttendance") or 0) > 80
   local reduced = game:GetService("GuiService").ReducedMotionEnabled
   local progress = if reduced then 1 else (flightProgress or 1)
   local settled = origin * CFrame.lookAt(V(-2.2,10,-17), V(0,10,-63))
   if vip and progress < 1 then
    local orbit = .31 - progress * .46
    local wide = origin * CFrame.lookAt(
     V(88 * math.sin(orbit),47 - progress * 9,88 * math.cos(orbit)), V(0,27,-3))
    local blend = math.clamp((progress - .38) / .62, 0, 1)
    cam.CFrame = wide:Lerp(settled, blend * blend * (3 - 2 * blend))
   elseif progress < 1 then
    local approach = origin * CFrame.lookAt(V(-2.2,15,-3), V(0,10,-63))
    cam.CFrame = approach:Lerp(settled, progress * (2 - progress))
   else
    cam.CFrame = settled
   end
   return
  end
  local t = os.clock() - opened
  if current == "drone" then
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
			local dur = 1.65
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
