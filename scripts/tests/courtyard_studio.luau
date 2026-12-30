--!nonstrict
-- Appended to Server only in the local --qa copy.
return function(server)
	local players = game:GetService("Players")
	local data = require(server.Services.DataService)
	local eco = require(server.Services.EconomyService)
	local concerts = require(server.Services.ConcertService)
	local artists = require(server.Services.CelebService)
	local plots = require(server.Services.PlotService)
	local config = game.ReplicatedStorage.Shared.Config
	local fan = require(config.FanCodexConfig).List[1].Id
	local id = "twelve_twelve"
	local function test(pl)
		local timeout = os.clock() + 100
		while
			os.clock() < timeout
			and not (
				pl.Character
				and pl.Character:FindFirstChild("HumanoidRootPart")
				and data.GetSession(pl)
				and plots.GetPlot(pl)
			)
		do
			task.wait(0.5)
		end
		task.wait(4)
		local session = data.GetSession(pl)
		assert(session and session.UseMock, "mock only")
		local p = session.Profile
		local plot = plots.GetPlot(pl)
		print("CourtQA start", pl.Name, p.Cash, p.RegisterCash, p.XP, plot.Index)
		assert(p.Cash == 0 and p.RegisterCash == 0 and p.XP == 0, "dirty profile")
		for _, stage in { 3, 5, 15 } do
			local raw = data.TestCopy(p)
			raw.Cash = 76543
			raw.RegisterCash = 55.5
			raw.Upgrades.Stage = stage
			raw.Upgrades.MicSound = stage - 1
			raw.UnlockedFans[fan] = true
			raw.ClaimedCodexRewards[fan] = true
			raw.OwnedCelebs[id] = {
				State = "Studio",
				StudioFinishTime = os.time() + 100,
				Listeners = 567,
				TracksReleased = 2,
			}
			local copy = data.TestCopy(raw)
			assert(
				copy.Upgrades.Stage == stage
					and copy.Upgrades.MicSound == stage - 1
					and copy.Cash == 76543
					and copy.RegisterCash == 55.5,
				"assets"
			)
			assert(
				copy.UnlockedFans[fan]
					and copy.ClaimedCodexRewards[fan]
					and copy.OwnedCelebs[id].Listeners == 567
					and copy.Music.Artists[id].Tracks[3].Status == "Recording",
				"restore"
			)
		end
		print("CourtQA old profiles PASS", pl.Name)
		for _, key in { "Trash_1", "Trash_2", "Trash_3" } do
			local part = plot.TrashParts[key]
			if part then
				pl.Character:PivotTo(part.CFrame + CFrame.new(0, 3, 0).Position)
			end
			assert(eco.ClearTrash(pl, key), "pickup " .. key)
			task.wait(0.7)
		end
		if not p.OwnedCelebs[id] then
			assert(artists.SignCeleb(pl, id), "sign")
		end
		local q = eco.BuildClientSnapshot(session).Forecasts.Cash
		assert(concerts.StartConcert(pl, "Cash"), "show")
		print("CourtQA show", q.Low, q.High, q.XP)
		task.wait(27)
		local best = p.Music.Artists[id].Best
		assert(best and best.Cash >= q.Low and best.Cash <= q.High, "bounds")
		assert(artists.SetCelebState(pl, id, "Studio"), "record")
		eco.MusicAction(pl, "DropAll", "all", 1)
		assert(p.Music.Artists[id].Tracks[1].Status == "Recording", "early")
		p.OwnedCelebs[id].StudioFinishTime = os.time() + 3
		task.wait(6)
		eco.MusicAction(pl, "DropAll", "all", 1)
		eco.MusicAction(pl, "DropAll", "all", 1)
		assert(p.OwnedCelebs[id].TracksReleased == 1, "drop")
		local copy = data.TestCopy(p)
		assert(
			copy.Music.Artists[id].Best.Cash == best.Cash
				and copy.Music.Artists[id].Tracks[1].Status == "Live",
			"reload"
		)
		for _, other in players:GetPlayers() do
			if other ~= pl and plots.GetPlot(other) then
				local second = data.GetSession(other).Profile
				assert(
					plots.GetPlot(other) ~= plot
						and plot.Owner == pl
						and second.Music ~= p.Music
						and second.OwnedCelebs ~= p.OwnedCelebs,
					"owners"
				)
				local board = plots.GetPlot(other).Model:FindFirstChild("FanCapacityBoard")
				if board then
					pl.Character:PivotTo(board.Screen.CFrame + Vector3.new(0, 3, 0))
					local ok, why = eco.BuyFanCapacity(pl)
					assert(not ok and why == "TooFar", "foreign stand")
					print("CourtQA isolation PASS", pl.Name, other.Name)
				end
			end
		end
		pl.Character:PivotTo(plot.Model.FanCapacityBoard.Screen.CFrame + Vector3.new(0, 3, 0))
		eco.CollectRegister(pl, false)
		if p.Cash >= 60 then
			assert(eco.BuyFanCapacity(pl), "own stand")
		end
		p.LastLogoutTime = os.time() - 300
		p.Music.Artists[id].Tracks[1].Released = os.time() - 300
		eco.ApplyOfflineIncomeOnJoin(pl)
		local owed = p.PendingOfflineCash
		eco.ApplyOfflineIncomeOnJoin(pl)
		assert(owed > 0 and p.PendingOfflineCash == owed, "double settlement")
		eco.PushState(pl, true)
		print("CourtQA PASS", pl.Name, p.Upgrades.FanCapacity, owed, best.Cash)
		task.wait(3)
		assert(eco.ClaimOfflineCash(pl) and not eco.ClaimOfflineCash(pl), "claim replay")
		local before, version = p.Cash, session.SyncVersion
		assert(data.SavePlayer(pl, true), "save")
		task.wait(4)
		local loaded = data.LoadPlayer(pl)
		assert(loaded and loaded.UseMock and loaded.Profile.Cash == before, "rejoin")
		loaded.SyncVersion = version + 1
		local restored = loaded.Profile
		assert(
			restored.Music.Artists[id].Best.Cash == best.Cash
				and restored.Music.Artists[id].Tracks[1].Status == "Live",
			"record after rejoin"
		)
		assert(restored.PendingOfflineCash == 0 and restored.Upgrades.FanCapacity == 1, "replay")
		restored.LastLogoutTime = 0
		eco.PushState(pl, true)
		print("CourtQA rejoin PASS", pl.Name)
	end
	players.PlayerAdded:Connect(test)
	for _, pl in players:GetPlayers() do
		task.spawn(test, pl)
	end
end
