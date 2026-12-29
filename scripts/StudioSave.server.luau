--!strict
-- Included by smoke.project.json only. Never exercise live persistence.
local players = game:GetService("Players")
if not game:GetService("RunService"):IsStudio() or game.GameId ~= 0 then
	return
end
local services =
	game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local data = require(services:WaitForChild("DataService"))
local econ = require(services:WaitForChild("EconomyService"))
local plots = require(services:WaitForChild("PlotService"))
local function test(p: Player)
	local deadline = os.clock() + 260
	while p.Parent and os.clock() < deadline do
		task.wait(1)
		local session = data.GetSession(p)
		if not session or not session.UseMock then
			continue
		end
		local a = session.Profile.Music.Artists.twelve_twelve
		if not a or not a.Tracks[1] or a.Tracks[1].Promo ~= 1 then
			continue
		end
		local prior = session.Profile
		local version = session.SyncVersion
		local plot = plots.GetPlot(p)
		assert(plot and plot.Owner == p, "owner")
		for _, other in players:GetPlayers() do
			local second = data.GetSession(other)
			if other ~= p and second then
				assert(
					plots.GetPlot(other) ~= plot and second.Profile.Music ~= prior.Music,
					"isolation"
				)
				print(
					"SpotQA isolated",
					p.Name,
					plot.Index,
					other.Name,
					plots.GetPlot(other).Index,
					second.Profile.Music.Levels.Recommendations
				)
			end
		end
		assert(data.SavePlayer(p, true), "save")
		local loaded = data.LoadPlayer(p)
		assert(loaded and loaded.UseMock, "mock reload")
		loaded.SyncVersion = version
		local profile = loaded.Profile
		assert(
			profile.XP == prior.XP
				and profile.Cash == prior.Cash
				and profile.OwnedCelebs.twelve_twelve.Listeners
					== prior.OwnedCelebs.twelve_twelve.Listeners,
			"progress"
		)
		assert(
			profile.Music.Artists.twelve_twelve.Tracks[1].Promo == 1
				and profile.Music.Levels.Recommendations == 1,
			"catalogue"
		)
		-- Backdate both clocks to represent an absence without a long real-time wait.
		profile.LastLogoutTime = os.time() - 300
		local t = profile.Music.Artists.twelve_twelve.Tracks[1]
		t.Released -= 300
		econ.ApplyOfflineIncomeOnJoin(p)
		local owed = profile.PendingOfflineCash
		assert(owed > 0, "offline")
		econ.ApplyOfflineIncomeOnJoin(p)
		assert(profile.PendingOfflineCash == owed, "double settlement")
		assert(econ.ClaimOfflineCash(p) and not econ.ClaimOfflineCash(p), "duplicate claim")
		assert(data.SavePlayer(p, false), "autosave")
		local again = data.LoadPlayer(p)
		assert(
			again and again.Profile.PendingOfflineCash == 0 and again.Profile.LastLogoutTime == 0,
			"consumed"
		)
		again.SyncVersion = loaded.SyncVersion
		econ.ApplyOfflineIncomeOnJoin(p)
		assert(again.Profile.PendingOfflineCash == 0, "offline replay")
		print("SpotQA persistence PASS", p.Name, math.floor(owed), again.Profile.Cash)
		return
	end
end
players.PlayerAdded:Connect(function(p)
	task.spawn(test, p)
end)
for _, p in players:GetPlayers() do
	task.spawn(test, p)
end
