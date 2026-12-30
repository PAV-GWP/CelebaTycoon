--!strict
-- Resolution-independent, layered enamel glyphs. No third-party scripts or remote images.
local Tween = game:GetService("TweenService")
local Gui = game:GetService("GuiService")
local Audio = require(script.Parent.AudioController)
local S, C = UDim2.fromScale, Color3.fromHex
local P = {}
local tones: {[string]: string} = {
 Tablet="42D6FF", Shop="3AF5A6", Hammer="FFB941", Drone="A68AFF", Daily="FF6689",
 Invite="B7F453", Artists="FF6A9E", Venue="AD88FF", Home="52C7FF", Music="3AF2AD",
 Codex="FFC139", Hype="FF6C46", Cash="4DEDAB", XP="FFBA34",
}
function P.tone(id:string):Color3
 return C(tones[id] or "78CCFF")
end
function P.round(o:GuiObject,r:number)
 local c=Instance.new("UICorner")
 c.CornerRadius=UDim.new(r,0)
 c.Parent=o
end
function P.fit(o:GuiObject)
 if o:IsA("ImageLabel") or o:IsA("ImageButton") then (o :: any).ScaleType=Enum.ScaleType.Fit end
 local c=o:FindFirstChildOfClass("UIAspectRatioConstraint") or Instance.new("UIAspectRatioConstraint")
 c.AspectType=Enum.AspectType.FitWithinMaxSize
 c.AspectRatio=1
 c.Parent=o
end
function P.gradient(parent:GuiObject, a:Color3,b:Color3,rot:number?)
 local g=Instance.new("UIGradient")
 g.Color=ColorSequence.new(a,b)
 g.Rotation=rot or 68
 g.Parent=parent
 return g
end
function P.tile(button:GuiObject,id:string)
 local tone=P.tone(id)
 button.BackgroundColor3=Color3.new(1,1,1)
 P.gradient(button,tone:Lerp(C("171F36"),.30),tone:Lerp(C("10152D"),.84),80)
 local border=Instance.new("UIStroke")
 border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 border.Color=tone
 border.Transparency=.35
 border.Parent=button
end
function P.spring(btn:GuiButton,silent:boolean?)
 if btn:GetAttribute("PrismSpring") then return end
 btn:SetAttribute("PrismSpring",true)
 local sc=btn:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
 sc.Parent=btn
 local hovering=false
 local liveTween:Tween?=nil
 local function set(value:number)
  if Gui.ReducedMotionEnabled then sc.Scale=1;return end
  if liveTween then liveTween:Cancel() end
  liveTween=Tween:Create(sc,TweenInfo.new(.14,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=value})
  liveTween:Play()
 end
 btn.MouseEnter:Connect(function() hovering=true;set(1.07) end)
 btn.MouseLeave:Connect(function() hovering=false;set(1) end)
 btn.MouseButton1Down:Connect(function() set(if hovering then .96 else 1.07) end)
 btn.MouseButton1Up:Connect(function() set(if hovering then 1.07 else 1) end)
 btn.Activated:Connect(function()
  if not silent then Audio.PlaySfx("UiClick") end
  if not hovering then set(1) end
 end)
end
function P.watch(root:Instance)
 local function inspect(obj:Instance)
  if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then P.fit(obj :: GuiObject) end
  if obj:IsA("GuiButton") and not string.match(obj.Name,"^Hit[1-4]$") and obj.Active then P.spring(obj) end
 end
 for _,obj in root:GetDescendants() do inspect(obj) end
 root.DescendantAdded:Connect(inspect)
end
function P.icon(parent:Instance,id:string,pos:UDim2,size:UDim2,_source:Instance?):Frame
 local wrap=Instance.new("Frame")
 wrap.Name="Prism_"..id
 wrap.Position,wrap.Size=pos,size
 wrap.BackgroundTransparency=1
 wrap.Parent=parent
 local canvas=Instance.new("Frame")
 canvas.AnchorPoint=Vector2.new(.5,.5)
 canvas.Position=S(.5,.5)
 canvas.Size=S(.93,.93)
 canvas.BackgroundTransparency=1
 P.fit(canvas)
 canvas.Parent=wrap
 local ink,ice,cream,gold,sky,plum,mint="101B37","F4FCFF","FFF3AE","FFB32C","53E5FF","935BFF","55FFB6"
 local function shape(x:number,y:number,w:number,h:number,color:string,r:number?,angle:number?,shade:string?):Frame
  local a=Instance.new("Frame")
  a.Name="Enamel"
  a.BorderSizePixel=0
  a.AnchorPoint=Vector2.new(.5,.5)
  a.Position=S(x/100,y/100)
  a.Size=S(w/100,h/100)
  a.Rotation=angle or 0
  a.BackgroundColor3=C(color)
  if shade then a.BackgroundColor3=C(ice); P.gradient(a,C(color),C(shade)) end
  if r~=0 then P.round(a,r or .5) end
  a.Parent=canvas
  return a
 end
 local function line(x:number,y:number,w:number,h:number,color:string,angle:number?)
  shape(x,y,w,h,color,.42,angle)
 end
 if id=="Tablet" then
  canvas.Rotation=-9
  shape(50,53,72,92,ink,.2);shape(50,49,67,88,ice,.18,0,sky)
  shape(50,48,57,72,"275EE7",.14,0,"8E42DD")
  for i,h in {19,33,42,27} do line(21+12*i,69-h/2,8,h,({sky,mint,gold,"FF79C6"})[i]) end
  line(50,89,13,4,ink);line(32,22,12,4,ice)
 elseif id=="Shop" then
  shape(50,58,81,69,ink,.14);shape(50,56,71,59,cream,.10,0,gold)
  shape(37,61,29,25,sky,.15,0,"2280D7");line(34,58,16,5,ice,-43)
  shape(67,68,17,34,"184578",.12)
  shape(50,28,92,31,ink,.2)
  for i=0,4 do shape(16+i*17,29,17,31,if i%2==0 then mint else ice,.3,0,if i%2==0 then "00BB82" else "96EAF4") end
  line(50,88,88,8,ice)
 elseif id=="Daily" then
  for _,s in {-1,1} do shape(50+s*14,22,34,22,gold,.5,s*-32);shape(50+s*14,22,17,9,"AF3B37",.5,s*-32) end
  shape(50,63,79,64,ink,.15);shape(50,63,72,56,"FF8AAC",.11,0,"E81E56")
  shape(50,41,88,21,"FFBECD",.23,0,"FF3653");shape(50,61,14,60,cream,.1,0,gold)
  line(23,40,16,4,ice)
 elseif id=="Invite" then
  shape(62,60,50,37,"6AF5FF",.44,0,"1D8FFC");shape(62,32,31,31,cream,.5,0,gold)
  shape(35,69,53,41,"DEFF76",.47,0,"29C675");shape(35,37,39,39,cream,.5,0,gold)
  shape(80,67,39,39,ink);line(80,67,27,8,mint);line(80,67,8,27,mint)
 elseif id=="Hammer" then
  canvas.Rotation=40
  shape(50,57,23,80,ink,.26);shape(50,57,16,73,cream,.25,0,"F58236")
  shape(50,75,18,28,"F75E39",.26);line(50,72,16,4,gold)
  shape(50,28,76,34,ink,.25);shape(50,27,69,26,ice,.23,0,"5698CC")
  shape(19,27,15,37,sky,.22,0,"2480DE");line(47,20,27,5,ice)
 elseif id=="Drone" then
  for _,s in {-1,1} do
   line(50+28*s,44,37,11,sky,-26*s);line(50+31*s,30,9,20,ice)
   line(50+30*s,22,39,9,"C096FF");line(50+25*s,71,9,25,ice,-23*s)
  end
  shape(50,52,54,33,ice,.4,0,plum);shape(50,65,35,30,ink,.4);shape(50,65,20,20,sky);shape(49,65,11,11,"20528F");shape(46,62,5,5,ice)
 elseif id=="Home" then
  shape(50,61,65,56,ice,.15,0,sky);shape(50,43,43,43,ice,.07,45)
  for _,s in {-1,1} do line(50+s*20,32,61,15,"FF665F",s*40) end
  shape(50,72,19,34,"2252B9",.18);shape(54,73,5,5,gold)
 elseif id=="Artists" or id=="Air" then
  canvas.Rotation=if id=="Artists" then 30 else 0
  line(50,72,11,39,ice);line(50,91,40,7,sky)
  shape(50,51,61,43,sky,.48);shape(50,44,48,42,ink)
  shape(50,35,39,53,"FFB9EA",.49,0,"F33588")
  for j=0,2 do line(50,24+10*j,19,4,ink) end
 elseif id=="Venue" then
  for _,s in {-1,1} do
   line(50+s*38,50,8,63,"FFD267");line(50+s*17,43,12,43,sky,24*s)
   shape(50+s*25,25,19,13,"FF4BA2",.3,25*s)
  end
  line(50,14,91,10,ice);shape(50,78,94,15,"EAB2FF",.31,0,plum);line(50,89,58,7,sky)
 elseif id=="Music" then
  shape(50,51,88,88,mint,.5,0,"05BFA1")
  for i,h in {22,39,57,32,21} do line(50+(i-3)*14,51,8,h,ink) end
 elseif id=="Codex" then
  for _,s in {-1,1} do shape(50+s*28,37,34,38,gold);shape(50+s*28,36,19,22,ink) end
  line(50,71,12,25,gold);shape(50,41,53,55,cream,.44,0,"FF8D0C")
  line(50,18,63,10,cream);line(39,36,7,18,ice);line(50,84,40,9,gold);line(50,91,55,7,cream)
 elseif id=="Cash" then
  canvas.Rotation=-11
  for j=2,0,-1 do
   shape(50,43+j*7,88,53,ink,.16);shape(50,43+j*7,82,47,if j==0 then mint else "24B584",.14,0,"009D72")
  end
  shape(50,43,68,35,"08785A",.18);shape(50,43,33,33,cream,.5,0,gold)
  for _,s in {-1,1} do shape(50+s*25,43,7,7,mint) end
  local dollar=Instance.new("TextLabel")
  dollar.BackgroundTransparency=1;dollar.Text="$";dollar.Font=Enum.Font.GothamBlack;dollar.TextScaled=true;dollar.TextColor3=C("673C0B")
  dollar.Position=S(.38,.30);dollar.Size=S(.24,.26);dollar.Parent=canvas
 elseif id=="Hype" then
  shape(50,61,69,67,"FF8634",.5,0,"F32247");shape(56,42,44,53,"FF7424",.17,37)
  shape(46,31,22,44,"FF7424",.2,-26);shape(27,54,20,30,"FF8338",.23,-26)
  shape(49,72,40,42,cream,.5,0,gold);shape(50,62,28,29,cream,.18,45);shape(48,81,17,20,ice)
 elseif id=="XP" then
  local star=Instance.new("TextLabel")
  star.Size=S(1,1);star.BackgroundTransparency=1;star.Font=Enum.Font.GothamBlack
  star.Text="★";star.TextScaled=true;star.TextColor3=Color3.new(1,1,1)
  star.TextStrokeTransparency=.1;star.TextStrokeColor3=C("AC5723")
  P.gradient(star,C("FFFFAD"),C("FF940C"),86);star.Parent=canvas
  line(45,42,11,4,ice,-32)
 elseif id=="Lock" then
  shape(50,38,53,57,ice);shape(50,38,34,39,ink);shape(50,62,72,53,cream,.18,0,gold);line(50,62,10,21,ink)
 elseif id=="Settings" then
  for j=0,3 do shape(50,50,22,87,sky,.22,j*45) end
  shape(50,50,67,67,ice,.5,0,"4D93FF");shape(50,50,34,34,ink)
 elseif id=="Press" then
  shape(50,30,33,25,gold,.24);shape(50,55,86,56,"DCADFF",.25,0,plum)
  shape(50,54,42,42,ink);shape(50,54,27,27,sky);shape(45,50,10,10,ice);line(78,36,9,5,gold)
 else
  line(27,51,24,29,sky);shape(44,51,25,53,ice,.27,0,sky)
  for i,h in {23,42,60} do line(53+i*10,50,6,h,if i==3 then gold else mint) end
 end
 return wrap
end
-- A separate motion multiplier leaves responsive layout UIScales alone.
local motion: {[GuiObject]:Tween} = setmetatable({}, {__mode="k"}) :: any
function P.panel(node:GuiObject, opening:boolean, done:(()->())?)
 local old=motion[node]
 if old then old:Cancel();motion[node]=nil end
 local found=node:FindFirstChild("PrismMotion")
 local sc=if found and found:IsA("UIScale") then found else Instance.new("UIScale")
 sc.Name="PrismMotion";sc.Parent=node
 if Gui.ReducedMotionEnabled then
  sc.Scale=1
  if done then done() end
  return
 end
 if opening then sc.Scale=.92 end
 local tw=Tween:Create(sc,TweenInfo.new(.18,if opening then Enum.EasingStyle.Back else Enum.EasingStyle.Quad,if opening then Enum.EasingDirection.Out else Enum.EasingDirection.In),{Scale=if opening then 1 else .92})
 motion[node]=tw
 tw.Completed:Once(function(state)
  if motion[node]~=tw then return end
  motion[node]=nil
  if state==Enum.PlaybackState.Completed and done then done() end
 end)
 tw:Play()
end
function P.observeOpen(node:GuiObject)
 if node.Visible then P.panel(node,true) end
 node:GetPropertyChangedSignal("Visible"):Connect(function()
  if node.Visible then P.panel(node,true) end
 end)
end
function P.motionWrapper(parent:GuiObject):Frame
 local host=Instance.new("Frame");host.Name="MotionHost";host.AnchorPoint=Vector2.new(.5,.5)
 host.Position=S(.5,.5);host.Size=S(1,1);host.BorderSizePixel=0;host.BackgroundTransparency=1
 host.Parent=parent;return host
end
return table.freeze(P)
