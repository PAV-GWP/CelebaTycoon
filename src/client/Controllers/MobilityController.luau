-- Z: skateboard, X: carpet. Touch: bottom bar and held altitude arrows.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Concert=require(script.Parent.ConcertController)
local player=Players.LocalPlayer
local M={}
local active=false

local controlsModule
local poses={}
local function animate(pl,dt)
 local char=pl.Character
 local prop=char and char:FindFirstChild("PulseRide")
 local pose=poses[pl]
 if pose and (pose.prop~=prop or pl:GetAttribute("MobilityMode")~="Skate") then
  for joint,base in pose.base do if joint.Parent then joint.C0=base end end
  poses[pl]=nil; pose=nil
 end
 if not prop or pl:GetAttribute("MobilityMode")~="Skate" then return end
 if not pose then
  pose={prop=prop,angle=0,wheels={},base={}}
  for _,joint in char:GetDescendants() do
   if not joint:IsA("Motor6D") then continue end
   if joint.Name=="PulseWheel" then table.insert(pose.wheels,joint)
   elseif joint.Name=="Root" or joint.Name=="RootJoint" then
    pose.base[joint]=joint.C0
    joint.C0=CFrame.Angles(0,math.rad(73),0)*joint.C0
   elseif joint.Name=="Neck" or joint.Name=="Waist" then
    pose.base[joint]=joint.C0
    joint.C0=joint.C0*CFrame.Angles(0,math.rad(-32),0)
   elseif joint.Name=="LeftHip" or joint.Name=="RightHip" then
    pose.base[joint]=joint.C0
    joint.C0=joint.C0*CFrame.Angles(-.18,0,joint.Name=="LeftHip" and -.19 or .19)
   end
  end
  poses[pl]=pose
 end
 local root=char:FindFirstChild("HumanoidRootPart")
 if root then
  pose.angle=(pose.angle-root.AssemblyLinearVelocity:Dot(root.CFrame.LookVector)*dt/.175)%(2*math.pi)
  for _,motor in pose.wheels do motor.Transform=CFrame.Angles(pose.angle,0,0) end
 end
end

local function direction(vertical)
 local cam=workspace.CurrentCamera
 local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 if not cam or not h then return Vector3.zero end
 local cf=cam.CFrame
 local right=Vector3.new(cf.RightVector.X,0,cf.RightVector.Z)
 if right.Magnitude<.01 then return Vector3.zero end
 right=right.Unit
 local forward=Vector3.new(0,1,0):Cross(right)
 local move=h.MoveDirection
 local x,z=move:Dot(right),move:Dot(forward)
 -- Read the same raw axes as Roblox's keyboard and dynamic thumbstick.
 -- MoveDirection can be zero in PlatformStand under server ownership.
 if controlsModule then
  local axes=controlsModule:GetMoveVector()
  if axes.Magnitude>.01 then x,z=axes.X,-axes.Z end
 end
 local v=cf.LookVector*z+right*x+Vector3.yAxis*vertical
 return v.Magnitude>1 and v.Unit or v
end

function M.Init()
 if active then return end
 active=true
 task.spawn(function()
  local module=player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule",10)
  if not module then return end
  local ok,controls=pcall(function() return require(module):GetControls() end)
  if ok and controls and type(controls.GetMoveVector)=="function" then controlsModule=controls end
 end)
 task.spawn(function()
  local remote=RS:WaitForChild("PulseMobility")
  local pg=player:WaitForChild("PlayerGui")
  local hud=pg:WaitForChild("CelebaTycoonHUD")
  local gui=Instance.new("ScreenGui")
  gui.Name="PulseTransport"; gui.ResetOnSpawn=false; gui.DisplayOrder=1; gui.Parent=pg
  local function button(name,x,y,width)
   local b=Instance.new("TextButton")
   b.Name=name; b.AnchorPoint=Vector2.new(.5,1)
   b.Position=UDim2.new(.5,x,1,y)
   b.Size=UDim2.fromOffset(width,39)
   b.BackgroundColor3=Color3.fromRGB(21,32,55)
   b.TextColor3=Color3.fromRGB(243,248,255)
   b.Font=Enum.Font.GothamBold; b.TextSize=14; b.Text=name
   local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,12); c.Parent=b
   b.Visible=false; b.Parent=gui
   return b
  end
  local board=button("Скейт",-52,-8,98)
  local rug=button("Ковёр",52,-8,98)
  local timer=button("Boost",0,-51,113)
  timer.Active=false; timer.AutoButtonColor=false; timer.TextColor3=Color3.fromRGB(97,250,195)
  timer.Size=UDim2.fromOffset(113,25)
  local held={}
  local flight=false
  local function blocked()
   local tablet=hud:FindFirstChild("CelebaTablet")
   return (tablet and tablet:IsA("GuiObject") and tablet.Visible) or hud:GetAttribute("FocusMenu")==true or pg:GetAttribute("FestivalModal")==true or Concert.IsActive()
  end
  local function toggle(mode)
   if not blocked() and not UIS:GetFocusedTextBox() then remote:FireServer(mode) end
  end
  board.Activated:Connect(function() toggle("Skate") end)
  rug.Activated:Connect(function() toggle("Carpet") end)
  UIS.InputBegan:Connect(function(input,used)
   if used then return end
   if input.KeyCode==Enum.KeyCode.Z then toggle("Skate")
   elseif input.KeyCode==Enum.KeyCode.X then toggle("Carpet") end
  end)
  local function altitude(action,state,input)
   if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
   local key=input.KeyCode==Enum.KeyCode.Unknown and action or input.KeyCode
   if state==Enum.UserInputState.Begin then held[key]=action=="PulseRise" and 1 or -1
   elseif state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then held[key]=nil end
   return Enum.ContextActionResult.Sink
  end
  UIS.WindowFocusReleased:Connect(function() table.clear(held) end)
  local function controls(enabled)
   table.clear(held)
   if not enabled then
    CAS:UnbindAction("PulseRise"); CAS:UnbindAction("PulseDrop")
    return
   end
   CAS:BindActionAtPriority("PulseRise",altitude,true,3100,Enum.KeyCode.Space)
   CAS:BindActionAtPriority("PulseDrop",altitude,true,3100,Enum.KeyCode.C,Enum.KeyCode.LeftControl,Enum.KeyCode.RightControl)
   CAS:SetTitle("PulseRise","▲"); CAS:SetTitle("PulseDrop","▼")
   CAS:SetPosition("PulseRise",UDim2.new(1,-80,1,-208))
   CAS:SetPosition("PulseDrop",UDim2.new(1,-144,1,-208))
  end
  Players.PlayerRemoving:Connect(function(pl) poses[pl]=nil end)
  local tickAt=0
  Run.PreSimulation:Connect(function(dt)
   for _,pl in Players:GetPlayers() do animate(pl,dt) end
   if os.clock()<tickAt then return end
   tickAt=os.clock()+.05
   local mode=player:GetAttribute("MobilityMode")
   local hide=blocked()
   local flying=mode=="Carpet" and not hide
   if flying~=flight then flight=flying; controls(flight) end
   if flight then
    local vertical=0
    for _,value in held do vertical+=value end
    remote:FireServer("Input",UIS:GetFocusedTextBox() and Vector3.zero or direction(math.clamp(vertical,-1,1)))
   end
   gui.Enabled=not hide
   board.Visible=player:GetAttribute("CanSkate")==true and mode~="Carpet"
   rug.Visible=player:GetAttribute("CanFly")==true
   local key=UIS.KeyboardEnabled
   board.Text=(key and "Z · " or "")..(mode=="Skate" and "Снять" or "Скейт")
   rug.Text=(key and "X · " or "")..(mode=="Carpet" and "Посадка" or "Ковёр")
   local touch=UIS.TouchEnabled
   local w=gui.AbsoluteSize.X
   local center=if touch then math.clamp(w*.5-44,115,math.max(115,w-378)) else w*.5
   local short=touch and w<665
   local y=if short then -104 else -8
   if touch and w<510 then center=w*.5 end
   board.Position=UDim2.new(0,center-(rug.Visible and 52 or 0),1,y)
   rug.Position=UDim2.new(0,center+(board.Visible and 52 or 0),1,y)
   timer.Position=UDim2.new(0,center,1,y-44)
   local left=math.ceil((player:GetAttribute("SpeedBoostUntil") or 0)-workspace:GetServerTimeNow())
   timer.Visible=not player:GetAttribute("ObbyRunning") and left>0 and mode=="Walk"
   if timer.Visible then timer.Text=string.format("×1.5  %02d:%02d",left//60,left%60) end
  end)
 end)
end
return M