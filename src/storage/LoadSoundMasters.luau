--!nonstrict
-- Studio only. Select Night_Arrival.ogg in the SoundMasters folder.
local keep
return function()
 local run=game:GetService("RunService")
 assert(run:IsStudio() and not run:IsRunning(),"Run in Studio Edit")
 local file=keep
 for _,f in _G.CelebaMasterHandles or {} do
  if f.Name=="Night_Arrival.ogg" then file=f;break end
 end
 if not file then
  local files=game:GetService("StudioService"):PromptImportFilesAsync({"ogg"})
  for _,f in files or {} do if f.Name=="Night_Arrival.ogg" then file=f;break end end
 end
 if not file then return "Select Night_Arrival.ogg" end
 local clip=Instance.new("Sound")
 clip.Volume=0;clip.SoundId=file:GetTemporaryId();clip.Parent=game.SoundService
 game:GetService("ContentProvider"):PreloadAsync({clip})
 local untilTime=os.clock()+4
 while not clip.IsLoaded and os.clock()<untilTime do task.wait(.1) end
 local valid=clip.IsLoaded and clip.TimeLength>=21.4 and clip.SoundId:match("^rbxtemp://")
 local id=clip.SoundId
 clip:Destroy()
 if not valid then return "Intro not loaded" end
 keep=file;_G.CelebaMasterHandles={file}
 game.ReplicatedStorage.Shared.Config.MusicMasters:SetAttribute("Session_intro",id)
 return "Night Arrival loaded"
end