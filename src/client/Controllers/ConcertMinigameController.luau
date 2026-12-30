--!nonstrict
local Context = game:GetService("ContextActionService")
local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Timing = require(game:GetService("ReplicatedStorage").Shared.Systems.ShowTiming)
local EconomyMath = require(game:GetService("ReplicatedStorage").Shared.Math.EconomyMath)
local Audio = require(script.Parent.AudioController)
local Minigame = {}
local C,U,S = Color3.fromHex,UDim2.new,UDim2.fromScale
local keys = {Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four}
local palette = {"36D7EC","588CFF","23E7BB","56BCFF"}
local function box(parent,name,pos,size,hex,r)
	local f = Instance.new("Frame")
	f.Name,f.Position,f.Size = name,pos,size
	f.BorderSizePixel = 0
	f.BackgroundColor3 = C(hex)
	if r then Instance.new("UICorner",f).CornerRadius = UDim.new(0,r) end
	f.Parent = parent
	return f
end
local function label(parent,name,pos,size,maxSize)
	local f = Instance.new("TextLabel")
	f.Name,f.Position,f.Size = name,pos,size
	f.BackgroundTransparency = 1
	f.TextScaled,f.Text,f.Font=true,"",Enum.Font.GothamBlack
	f.TextColor3=C("F4FEFF")
	Instance.new("UITextSizeConstraint",f).MaxTextSize=maxSize
	f.Parent=parent
	return f
end
local function tween(obj,duration,props)
	Tween:Create(obj,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function badge(parent,gold)
	local glyph=box(parent,"Badge",S(.5,.5),UDim2.fromOffset(15,15),"101E39")
	glyph.AnchorPoint=Vector2.new(.5,.5)
	glyph.BackgroundTransparency=1
	if gold then
		for i=0,4 do
			local angle=i*math.pi*.4
			local ray=box(glyph,"Ray",S(.5+math.sin(angle)*.23,.5-math.cos(angle)*.23),S(.39,.65),"784212",2)
			ray.AnchorPoint=Vector2.new(.5,.5)
			ray.Rotation=i*72
		end
	else
		box(glyph,"Head",S(.1,.57),S(.54,.42),"122442",6)
		box(glyph,"Stem",S(.45,.06),S(.18,.72),"122442",1)
		box(glyph,"Flag",S(.55,.06),S(.42,.2),"122442",1).Rotation=17
	end
end
function Minigame.mount(screen: ScreenGui,request: (number,number,number) -> (),russian: () -> boolean,predict: (number,string,string) -> ())
	local root=box(screen,"PianoBeat",U(.5,0,1,-7),S(.58,.4),"111726",16)
	root.Visible=false
	root.AnchorPoint=Vector2.new(.5,1)
	root.BackgroundTransparency=.68
	root.ZIndex=9
	local outline=Instance.new("UIStroke",root)
	outline.Thickness=2
    local autoBadge=box(root,"AutoBeatBadge",U(.5,0,0,-6),U(.76,0,0,25),"125B46",9)
    autoBadge.AnchorPoint=Vector2.new(.5,1)
    autoBadge.ZIndex=10
    local autoCaption=label(autoBadge,"Caption",S(.04,0),S(.92,1),13)
    autoCaption.TextColor3=C("8FFFE0")
    autoCaption.ZIndex=11
    local function syncAutoBadge()
        autoBadge.Visible=game:GetService("Players").LocalPlayer:GetAttribute("AutoBeat")==true
        autoCaption.Text=if russian() then "АВТО-БИТ ВКЛ" else "AUTO BEAT ON"
    end
    syncAutoBadge()
    game:GetService("Players").LocalPlayer:GetAttributeChangedSignal("AutoBeat"):Connect(syncAutoBadge)
	local meter=label(root,"Energy",S(.02,.012),S(.36,.135),16)
	local sum=label(root,"Extra",S(.68,.079),S(.55,.14),26)
	sum.AnchorPoint=Vector2.new(.5,.5)
	local scale=Instance.new("UIScale",sum)
	local bounce=Tween:Create(scale,TweenInfo.new(.099,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,true),{Scale=1.18})
	local rail=box(root,"Rail",S(.04,.155),S(.92,.032),"344568",6)
	local fill=box(rail,"Fill",S(0,0),S(0,1),"31E8DE",6)
	local field=box(root,"Tracks",S(.014,.205),S(.972,.78),"111726",10)
	field.BackgroundTransparency=1
	field.ClipsDescendants=true
	local result=label(root,"Result",S(.025,.25),S(.95,.18),27)
	result.TextStrokeTransparency=.23
	result.ZIndex=6
	local sparks={}
	for i=1,16 do
		local spark=box(root,"Spark",S(0,0),UDim2.fromOffset(5,9),"FFDA65",3)
		spark.Visible=false
		spark.ZIndex=5
		sparks[i]=spark
	end
	local mobile=false
	local waves,combo,bank={ },0,0
	local id,startAt,endAt,lights,n=0,0,0,0,3
	local notes,tiles,pads,pressed,predictions={},{},{},{},{}
	local last,feverEnd,lastNote={},0,0
	local conn
	local function locked()
		local settings=screen:FindFirstChild("SettingsPanel") :: Frame?
		return screen:GetAttribute("FocusMenu")==true or (settings and settings.Visible)
			or Input:GetFocusedTextBox()~=nil or Gui.MenuIsOpen
	end
	local function resize(small)
		mobile=small
		local w=screen.AbsoluteSize.X
		local width=if small then math.min(w-20,math.max(192,math.floor(w*.58))) else math.min(340,w-28)
		local side=w>=800 and screen.AbsoluteSize.Y>=370
  root.AnchorPoint=if side then Vector2.new(1,1) else Vector2.new(.5,1)
  root.Position=if side then U(1,-14,1,-12) else U(.5,0,1,-7)
  root.Size=U(0,math.max(1,if side then math.min(width,math.floor(w*.26),308) else width),if side then .47 else .4,0)
  root.BackgroundTransparency=if side then .28 else .5
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() resize(mobile) end)
	local function stop()
		if conn then conn:Disconnect(); conn=nil end
		for i=1,4 do Context:UnbindAction("PianoBeat"..i) end
		id=0
		field:ClearAllChildren()
		waves,combo,bank={},0,0
		bounce:Cancel()
		scale.Scale=1
		root.Visible=false
		for _,v in sparks do v.Visible=false end
		tiles,pads,pressed,predictions={},{},{},{}
	end
	local function flash(lane,color)
		local pad=pads[lane]
		pad.BackgroundColor3=C(color)
		tween(pad,.25,{BackgroundColor3=C("274266")})
	end
	local function impact(lane,kind,color)
		local pad,wave=pads[lane],waves[lane]
		local tint=if kind=="Gold" then "FFCF57" elseif kind=="Long" then "CA88FF" else color
		pad.Position=U(0,0,.69,-6)
		tween(pad,.17,{Position=S(0,.69)})
		wave.BackgroundColor3=C(tint)
		wave.BackgroundTransparency=.12
		wave.Position=S(.04,.67)
		tween(wave,.27,{Position=S(.04,0),BackgroundTransparency=1})
		-- Two banks let the previous hit finish without allocating UI on input.
		local count=if mobile or workspace:GetAttribute("LightMode") then 6 else 8
		local x=(lane-.5)/n
		for j=1,count do
			local f=sparks[bank*8+j]
			f.Visible=true
			f.Position=S(x,.73)
			f.Rotation=0
			f.BackgroundTransparency=0
			f.BackgroundColor3=C(if j%3==0 then "FFFFFF" else tint)
			local theta=math.pi*j/(count+1)
			tween(f,.31+j*.008,{Position=S(x+.17*math.cos(theta),.73-.32*math.sin(theta)),Rotation=j*53,BackgroundTransparency=1})
		end
		bank=1-bank
		bounce:Cancel()
		scale.Scale=1
		bounce:Play()
	end
	local function attempt(lane)
		local now=workspace:GetServerTimeNow()
		if id==0 or locked() or now>=endAt then return end
		local elapsed=now-startAt
		local i,delta=Timing.nearest(elapsed,notes,lane)
		if now-(last[lane] or -math.huge)<Timing.Cooldown or i<=lastNote or delta>Timing.InputWindow or pressed[i] then
			-- Free key response between notes, never send a duplicate hit.
			pads[lane].Position=U(0,5,.69,0)
			tween(pads[lane],.14,{Position=S(0,.69)})
			flash(lane,palette[lane])
			return
		end
		local cue=notes[i]
		last[lane]=now
		local likely=if lane==cue.Lane then Timing.judge(delta,lights,n) else "Miss"
		flash(lane,if likely=="Miss" then "FF6283" else palette[lane])
		if likely~="Miss" then
			pressed[i]=true
			predictions[i]=likely
			impact(lane,cue.Kind,if likely=="Perfect" then "FFE08E" else palette[lane])
			predict(lane,likely,cue.Kind)
		end
		request(id,lane,i)
	end
	local function begin(key,at,deadline,level,chart,lanes)
		stop()
        syncAutoBadge()
		id,startAt,endAt,lights,notes,n=key,at,deadline,level,chart,lanes
		last,feverEnd,lastNote={},0,0
		outline.Color=C("468BBD")
		meter.Text=if russian() then "ЭНЕРГИЯ 0%" else "ENERGY 0%"
		fill.Size=S(0,1)
		sum.Text=if russian() then "ЭТО ШОУ  +$0" else "SHOW  +$0"
		result.Text=if russian() then "Лови на линии клавиш" else "Tap at the key line"
		result.TextTransparency=0
		result.Position=S(.025,.24)
		tween(result,2,{TextTransparency=1})
		resize(mobile)
		local columns={}
		for i=1,n do
			local column=box(field,"Lane"..i,U((i-1)/n,1,0,0),U(1/n,-2,1,0),"182845",6)
			column.BackgroundTransparency=.35
			local glass=Instance.new("UIGradient",column)
			glass.Rotation=90
			glass.Color=ColorSequence.new(C("AECFFF"),C("FFFFFF"))
			glass.Transparency=NumberSequence.new(.35,0)
			local wave=box(column,"LightWave",S(.04,.67),U(.92,0,0,6),palette[i],3)
			wave.BackgroundTransparency=1
			wave.ZIndex=4
			waves[i]=wave
			columns[i]=column
			box(column,"Glow",S(0,0),U(0,1,1,0),palette[i]).BackgroundTransparency=.45
			local pad=box(column,"Key",S(0,.69),S(1,.31),"274266",8)
			pad.ZIndex=3
			pads[i]=pad
			box(pad,"Strike",S(0,0),U(1,0,0,4),palette[i],2)
			label(pad,"Number",S(.12,.08),S(.76,.86),26).Text=tostring(i)
			local tap=Instance.new("TextButton")
			tap.Name="Hit"..i
			tap.BackgroundTransparency,tap.Text,tap.Size,tap.ZIndex=1,"",S(1,1),5
			tap.Parent=column
			tap.InputBegan:Connect(function(evt)
				if key==id and (evt.UserInputType==Enum.UserInputType.Touch or evt.UserInputType==Enum.UserInputType.MouseButton1) then
					attempt(i)
				end
			end)
			Context:BindActionAtPriority("PianoBeat"..i,function(_,state)
				if id~=key or locked() then return Enum.ContextActionResult.Pass end
				if state==Enum.UserInputState.Begin then attempt(i) end
				return Enum.ContextActionResult.Sink
			end,false,Enum.ContextActionPriority.High.Value+50,keys[i])
		end
		for i,note in notes do
			local tint=if note.Kind=="Gold" then "FFCA41" elseif note.Kind=="Long" then "B27BFF" else palette[note.Lane]
			local tile=box(columns[note.Lane],note.Kind..i,S(.06,0),U(.88,0,.135,6),tint,7)
			tile.Visible=false
			tile.AnchorPoint=Vector2.new(0,.5)
			tile.ZIndex=2
			if note.Kind=="Long" then
				local trail=box(tile,"Trail",S(.16,-1.55),S(.68,1.63),"9C61FF",7)
				local grad=Instance.new("UIGradient",trail)
				grad.Rotation=90
				grad.Transparency=NumberSequence.new(1,.16)
			end
			box(tile,"Gloss",S(.1,.09),U(.8,0,0,2),"FFFFFF",2).BackgroundTransparency=.36
			badge(tile,note.Kind=="Gold")
			tiles[i]=tile
		end
		root.Visible=not locked()
		conn=Run.RenderStepped:Connect(function()
			local now=workspace:GetServerTimeNow()
			if now>=endAt then stop(); return end
			root.Visible=not locked()
			if not root.Visible then return end
			local elapsed=now-startAt
			local lead=if n==3 then 2.15 else 1.52
			for i,tile in tiles do
				local remaining=notes[i].Time-elapsed
				tile.Visible=not pressed[i] and i>lastNote and remaining<lead+.22 and remaining>-.27
				if tile.Visible then tile.Position=S(.06,.69*(1-remaining/lead)) end
			end
			if feverEnd>0 and now>=feverEnd then
				feverEnd=0
				outline.Color=C("468BBD")
				fill.BackgroundColor3=C("31E8DE")
				fill.Size=S(0,1)
				meter.Text=if russian() then "ЭНЕРГИЯ 0%" else "ENERGY 0%"
			end
		end)
	end
	local function feedback(payload)
		if id==0 or payload.ConcertId~=id then return false end
		local i,lane=payload.Note,payload.Lane
		local miss=payload.Result=="Miss"
		combo=payload.Combo or 0
		local predicted=predictions[i]~=nil
		predictions[i]=nil
		local color=if miss then "FF547A" elseif payload.Result=="Perfect" then "FFD05C" else "42ECF4"
		flash(lane,color)
		local pad=pads[lane]
		if miss then
			pressed[i]=nil
			pad.Position=U(0,5,.69,0)
			tween(pad,.14,{Position=S(0,.69)})
		else
			lastNote=i
   if payload.Kind=="Gold" or payload.Ignition or (payload.Combo>0 and payload.Combo%5==0) then
    Audio.PlaySfx("CrowdCheer")
   else
    Audio.PlayPianoNote(lane,payload.Kind,payload.Combo)
   end
			tiles[i].Visible=false
			if not predicted then impact(lane,payload.Kind,color) end
		end
		local ru=russian()
		local grade=if miss then (if ru then "МИМО" else "MISS") elseif payload.Result=="Perfect" then (if ru then "ИДЕАЛ!" else "PERFECT!") else (if ru then "ЧЁТКО!" else "GOOD!")
		if payload.Fever and not miss then grade="FEVER!" end
		result.Text=grade..(if miss then "" else "  +$"..EconomyMath.formatNumber(payload.ExtraCash).."    x"..payload.Combo.." COMBO")
		result.TextColor3=C(color)
		result.TextTransparency=0
		result.Position=S(.025,.46)
		tween(result,.62,{TextTransparency=1,Position=S(.025,.23)})
		sum.Text=(if ru then "ЭТО ШОУ  +$" else "SHOW  +$")..EconomyMath.formatNumber(payload.Extra)
		feverEnd=if payload.Fever then payload.FeverEndsAt else 0
		meter.Text=if payload.Fever then (if ru then "АНШЛАГ!" else "FEVER!") else (if ru then "ЭНЕРГИЯ " else "ENERGY ")..payload.Energy.."%"
		outline.Color=C(if payload.Fever then "FFCA41" else "468BBD")
		fill.BackgroundColor3=C(if payload.Fever then "FFCA41" else "31E8DE")
		tween(fill,.13,{Size=S(payload.Energy/100,1)})
		return predicted and not miss
	end
	return {start=begin,stop=stop,feedback=feedback,mobile=resize}
end
return Minigame


