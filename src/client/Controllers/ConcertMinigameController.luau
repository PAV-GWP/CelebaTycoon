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
	local countdownLayer=Instance.new("ScreenGui")
	countdownLayer.Name="ConcertCountdownLayer"
	countdownLayer.ResetOnSpawn=false
	countdownLayer.DisplayOrder=math.max(1000,screen.DisplayOrder+1)
	countdownLayer.Enabled=false
	screen.Destroying:Once(function() countdownLayer:Destroy() end)
	local countdown=label(countdownLayer,"ConcertCountdown",S(.5,.36),UDim2.fromOffset(68,68),48)
	countdown.BackgroundColor3=C("111C32")
	countdown.BackgroundTransparency=.16
	countdown.TextScaled=false
	countdown.Font=Enum.Font.GothamBold
	Instance.new("UICorner",countdown).CornerRadius=UDim.new(1,0)
	countdown.AnchorPoint=Vector2.new(.5,.5)
	countdown.TextColor3=C("FFF1A0")
	countdown.TextStrokeColor3=C("182845")
	countdown.TextStrokeTransparency=.12
	countdown.ZIndex=100
	countdown.Visible=false
	local summaryCard=nil
	local function clearSummary()
		if summaryCard then
			summaryCard:Destroy()
			summaryCard=nil
		end
	end
	local function summary(payload)
		clearSummary()
		local ru=russian()
		local card=box(screen,"ConcertSummary",S(.5,.46),U(1,-24,1,-24),"111C32",18)
		summaryCard=card
		card.AnchorPoint=Vector2.new(.5,.5)
		card.ZIndex=20
		local limit=Instance.new("UISizeConstraint",card)
		limit.MaxSize=Vector2.new(452,280)
		local border=Instance.new("UIStroke",card)
		border.Color=C("42DCCB")
		border.Thickness=2
		local function textLine(name,text,pos,size,fontSize,color,alignment)
			local item=label(card,name,pos,size,fontSize)
			item.Text=text
			item.TextColor3=C(color)
			item.TextXAlignment=alignment
			item.ZIndex=21
			return item
		end
		local left=Enum.TextXAlignment.Left
		local right=Enum.TextXAlignment.Right
		textLine("Title",if ru then "ИТОГИ ШОУ" else "SHOW RESULTS",
			S(.05,.022),U(.95,-54,.135,0),23,"F4FEFF",left)
		local close=Instance.new("TextButton")
		close.Name="Close"
		close.Size=UDim2.fromOffset(44,44)
		close.Position=U(1,-48,0,2)
		close.BackgroundTransparency=1
		close.Font=Enum.Font.GothamBold
		close.Text="×"
		close.TextSize=30
		close.TextColor3=C("D6E8FF")
		close.ZIndex=22
		close.Parent=card
		local function dismiss()
			if summaryCard==card then clearSummary() end
		end
		close.Activated:Connect(dismiss)
		local function amountRow(name,caption,value,y,color,fontSize)
			textLine(name,caption,S(.05,y),S(.58,.105),fontSize,color,left)
			textLine(name.."Amount",string.format("$%.0f",value),S(.64,y),S(.31,.105),fontSize,color,right)
		end
		amountRow("BaseTickets",if ru then "База шоу (билеты)" else "Base ticket sales",
			payload.BaseTickets,.18,"E0ECFF",17)
		amountRow("NoteBonus",if ru then "Бонус за ноты" else "Note bonus",
			payload.NoteBonus,.295,"E0ECFF",17)
		amountRow("GoldEarned",if ru then "Золотые ноты" else "Gold notes",
			payload.GoldEarned,.41,"FFDB78",17)
		textLine("GoldCredit",if ru then "Уже начислено в кассу" else "Already credited to the register",
			S(.05,.51),S(.9,.075),13,"FFDB78",left)
		local divider=box(card,"Divider",S(.05,.61),U(.9,0,0,1),"456080")
		divider.ZIndex=21
		amountRow("Total",if ru then "ИТОГО" else "TOTAL",payload.Total,.635,"77F5C9",22)
		textLine("Attendance",string.format(
			if ru then "Зрители %d/%d  ·  Ноты %d/%d" else "Attendance %d/%d  ·  Notes %d/%d",
			payload.Attendance,payload.Capacity,payload.SuccessfulTaps,payload.TotalCues),
			S(.05,.77),S(.9,.09),15,"C4D7F5",left)
		textLine("Rewards",string.format(
			if ru then "+%d XP  ·  +%d слушателей" else "+%d XP  ·  +%d listeners",
			payload.XpGain,payload.ListenersGain),
			S(.05,.87),S(.9,.09),15,"C4D7F5",left)
		task.delay(10,dismiss)
	end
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
	local sum=label(root,"Extra",S(.685,.079),S(.59,.14),22)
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
		local diameter=math.clamp(math.floor(math.min(w,screen.AbsoluteSize.Y)*.15),44,68)
		countdown.Size=UDim2.fromOffset(diameter,diameter)
		countdown.TextSize=math.floor(diameter*.7)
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
		countdown.Visible=false
		countdownLayer.Enabled=false
		countdownLayer.Parent=nil
		countdown.Text=""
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
		local tint=if kind=="Gold" then "FFCF57" elseif kind=="Accent" then "EC9AFF" else color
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
		if id==0 or locked() or now<startAt or now>=endAt then return end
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
		clearSummary()
        syncAutoBadge()
		id,startAt,endAt,lights,notes,n=key,at,deadline,level,chart,lanes
		last,feverEnd,lastNote={},0,0
		outline.Color=C("468BBD")
		meter.Text=if russian() then "ЭНЕРГИЯ 0%" else "ENERGY 0%"
		fill.Size=S(0,1)
		sum.Text=if russian() then "БОНУС ЗА НОТЫ +$0" else "NOTE BONUS +$0"
		result.Text=if russian() then "Лови на линии клавиш" else "Tap at the key line"
		result.TextTransparency=0
		result.Position=S(.025,.24)
		local hintPending=true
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
				local inputTime=workspace:GetServerTimeNow()
				if id~=key or inputTime<startAt or inputTime>=endAt or locked() then
					return Enum.ContextActionResult.Pass
				end
				if state==Enum.UserInputState.Begin then attempt(i) end
				return Enum.ContextActionResult.Sink
			end,false,Enum.ContextActionPriority.High.Value+50,keys[i])
		end
		local encoreAt,encorePeriod=math.huge,1
		for i,note in notes do
			if note.Section=="Encore" and encoreAt==math.huge then
				encoreAt=note.Time
				if notes[i+1] then encorePeriod=notes[i+1].Time-note.Time end
			end
			local tint=if note.Kind=="Gold" then "FFCA41" elseif note.Kind=="Accent" then "DA88FF" else palette[note.Lane]
			local tile=box(columns[note.Lane],note.Kind..i,S(.06,0),U(.88,0,.135,6),tint,7)
			tile.Visible=false
			tile.AnchorPoint=Vector2.new(0,.5)
			tile.ZIndex=2
			if note.Kind=="Accent" then
				local rim=Instance.new("UIStroke",tile)
				rim.Color=C("FFF0FF")
				rim.Thickness=2
				local shine=Instance.new("UIGradient",tile)
				shine.Rotation=90
				shine.Color=ColorSequence.new(C("FFFFFF"),C("DBB0FF"))
			end
			box(tile,"Gloss",S(.1,.09),U(.8,0,0,2),"FFFFFF",2).BackgroundTransparency=.36
			if note.Section=="Solo" then
				local multiplier=label(tile,"Solo",S(.05,.08),S(.9,.84),17)
				multiplier.Text="×1.5"
				multiplier.TextColor3=C("39185D")
				multiplier.ZIndex=3
			else
				badge(tile,note.Kind=="Gold")
			end
			tiles[i]=tile
		end
		local function render()
			if id~=key then return end
			local now=workspace:GetServerTimeNow()
			if now>=endAt then stop(); return end
			local remainingToPlay=startAt-now
			local counting=remainingToPlay>0 and remainingToPlay<=Timing.Countdown
			root.Visible=remainingToPlay<=Timing.Countdown and screen.Enabled and not locked()
			local showCountdown=counting and root.Visible
			if showCountdown then
				countdown.Text=tostring(math.clamp(math.ceil(remainingToPlay),1,Timing.Countdown))
				if countdownLayer.Parent~=screen.Parent then
					countdownLayer.Parent=screen.Parent
				end
			elseif countdown.Visible then
				countdown.Text=""
				countdownLayer.Parent=nil
			end
			countdown.Visible=showCountdown
			countdownLayer.Enabled=showCountdown
			if not root.Visible or remainingToPlay>0 then return end
			if hintPending then
				hintPending=false
				tween(result,2,{TextTransparency=1})
			end
			local elapsed=now-startAt
			local lead=if n==3 then 2.15 else 1.52
			if elapsed>=encoreAt-lead then
				local phase=(elapsed-encoreAt)/(encorePeriod*2)
				for lane,column in columns do
					local crest=math.max(0,math.cos(2*math.pi*(phase-(lane-1)/n)))^3
					column.BackgroundColor3=C("182845"):Lerp(C("FFB63F"),crest*.65)
					column.BackgroundTransparency=.35-.25*crest
				end
			end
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
		end
		conn=Run.RenderStepped:Connect(render)
		render()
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
		local credit=if payload.Kind=="Gold" then (if ru then " в кассу" else " to register") else ""
		result.Text=grade..(if miss then "" else "  +$"..EconomyMath.formatNumber(payload.ExtraCash)..credit.."    x"..payload.Combo.." COMBO")
		result.TextColor3=C(color)
		result.TextTransparency=0
		result.Position=S(.025,.46)
		tween(result,.62,{TextTransparency=1,Position=S(.025,.23)})
		sum.Text=(if ru then "БОНУС ЗА НОТЫ +$" else "NOTE BONUS +$")..EconomyMath.formatNumber(payload.NoteBonus)
		feverEnd=if payload.Fever then payload.FeverEndsAt else 0
		meter.Text=if payload.Fever then (if ru then "АНШЛАГ!" else "FEVER!") else (if ru then "ЭНЕРГИЯ " else "ENERGY ")..payload.Energy.."%"
		outline.Color=C(if payload.Fever then "FFCA41" else "468BBD")
		fill.BackgroundColor3=C(if payload.Fever then "FFCA41" else "31E8DE")
		tween(fill,.13,{Size=S(payload.Energy/100,1)})
		return predicted and not miss
	end
	return {start=begin,stop=stop,feedback=feedback,mobile=resize,summary=summary}
end
return Minigame


