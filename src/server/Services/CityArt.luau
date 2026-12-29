--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Rep = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.DataService)
local EconomyMath = require(Rep.Shared.Math.EconomyMath)
local CitySigns = require(script.Parent.CitySigns)
type RankEntry = { Id: number, Name: string, Metrics: { [string]: number } }
local function numeric(value: unknown): number
	return if typeof(value) == "number" then value else 0
end
local CityArt = {}
function CityArt.start(): boolean
	local decor = Workspace:FindFirstChild("CelebaCityDecor")
	local hall = decor and decor:FindFirstChild("HallOfFame")
	if not decor or not hall then
		return false
	end
	CitySigns.start()
	local boards: { SurfaceGui } = {}
	for _, x in hall:GetDescendants() do
		if x:IsA("SurfaceGui") and x:GetAttribute("RankMetric") then
			table.insert(boards, x)
		end
	end
	local function set(g: SurfaceGui, key: string, s: string)
		local x = g:FindFirstChild(key)
		if x and x:IsA("TextLabel") then
			x.Text = s
		end
	end
	task.spawn(function()
		while decor.Parent ~= nil do
			local entries: { RankEntry } = {}
			for _, p in Players:GetPlayers() do
				local session = DataService.GetSession(p)
				if not session then
					continue
				end
				local profile = session.Profile
				local fans = 0
				for _, a in profile.OwnedCelebs do
					fans += a.Listeners
				end
				local entry: RankEntry = {
					Id = p.UserId,
					Name = p.DisplayName,
					Metrics = {
						Fans = fans,
						Income = profile.TotalEarned,
						Shows = numeric(p:GetAttribute("ShowsThisServer")),
						Attendance = numeric(p:GetAttribute("BestAttendanceThisServer")),
					},
				}
				table.insert(entries, entry)
			end
			for _, board in boards do
				local metric = board:GetAttribute("RankMetric") :: string
				table.sort(entries, function(a: RankEntry, b: RankEntry)
					if a.Metrics[metric] == b.Metrics[metric] then
						return a.Id < b.Id
					end
					return (a.Metrics[metric] or 0) > (b.Metrics[metric] or 0)
				end)
				for i = 1, 6 do
					local row = entries[i]
					local v = if row then (row.Metrics[metric] or 0) else 0
					set(board, "Player_" .. i, if v > 0 then row.Name else "—")
					set(
						board,
						"Value_" .. i,
						if v > 0
							then (if metric == "Income" then "$" else "") .. EconomyMath.formatNumber(
								v
							)
							else "—"
					)
				end
			end
			task.wait(8)
		end
	end)
	return true
end
return CityArt
