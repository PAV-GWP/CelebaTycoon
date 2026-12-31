--!strict
-- Local and permanent intro audio only.
-- Only fill the blank strings with moderated IDs belonging to the game owner.
local RunService = game:GetService("RunService")
local Masters = {}
local ids: {[string]: string} = {
    intro = "", -- Night Arrival / 96 BPM
}
function Masters.resolve(key: string, defaultId: string?): string
    local configured = ids[key]
    if configured and configured:match("^rbxassetid://%d+$") then return configured end
    if defaultId and defaultId:match("^rbxassetid://%d+$") then return defaultId end
    if RunService:IsStudio() and configured ~= nil then
        local v = script:GetAttribute("Session_"..key)
        if typeof(v)=="string" and v:match("^rbxtemp://") then return v end
    end
    return ""
end
return table.freeze(Masters)