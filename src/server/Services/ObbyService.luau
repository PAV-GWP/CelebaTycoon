--!strict
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Data = require(script.Parent.DataService)
local Eco = require(script.Parent.EconomyService)
local Level = require(script.Parent.LevelService)
local Rule = require(script.Parent.CommerceRules)
local Wheel = require(script.Parent.FortuneWheelService)
local Move = require(script.Parent.MobilityService)
local Pot = require(script.Parent.PotionService)
local B = require(script.Parent.ObbyBuilder)
local Service = {}
local function fmt(n: number)
	return string.format("%02d:%02d.%02d", n // 60000, n // 1000 % 60, n // 10 % 100)
end
function Service.Init()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "ObbyRun"
	remote.Parent = RS
	local owners: any = {}
	local cancelByMode: any = {}
	local function abort(pl: Player)
		local k = owners[pl]
		if k then
			cancelByMode[k](pl)
		end
	end
	Move.CancelRun = abort
	Pot.CancelRun = abort
	local function setup(mode: string)
		local course = B.Build(mode)
		local hard = mode == "Hard"
		local bestKey = "Obby" .. mode .. "BestMs"
		local timeKey = "Obby" .. mode .. "RewardAt"
		local storeKey = if hard then "CelebaObbyHard_v1" else "CelebaObbyEasy_v1"
		local runs, finish, waitUntil, limits = {}, {}, {}, {}
		local names, localBest, global, pending = {}, {}, {}, {}
		local steps = course.Steps
		local V = Vector3.new
		local function pos(i: number)
			return steps[i].Position + V(0, 0.35, 0)
		end
		local store: any = nil
		if not Run:IsStudio() and not Data.IsMockMode() then
			pcall(function()
				store = game:GetService("DataStoreService"):GetOrderedDataStore(storeKey)
			end)
		end
		local function name(id: number)
			if not names[id] then
				local ok, n = pcall(function()
					return Players:GetNameFromUserIdAsync(id)
				end)
				if ok then
					names[id] = n
				end
			end
			return names[id] or ("Игрок " .. id)
		end
		local fresh = false
		local function render()
			local all = table.clone(global)
			for id, ms in localBest do
				all[id] = math.min(all[id] or math.huge, ms)
			end
			local keys = {}
			for id in all do
				table.insert(keys, id)
			end
			table.sort(keys, function(a, b)
				return all[a] < all[b]
			end)
			course.Board.Mode.Text = if fresh
				then "МИРОВОЙ РЕЙТИНГ  •  ОБНОВЛЕНИЕ 60 С"
				else "ЛОКАЛЬНЫЕ РЕЗУЛЬТАТЫ"
			for i = 1, 10 do
				local id = keys[i]
				course.Rows[i].Text = if id
					then string.format(" %02d   %s   •   %s", i, name(id), fmt(all[id]))
					else string.format(" %02d    ·    —", i)
			end
		end
		local function push(id: number, ms: number)
			if not store or id <= 0 then
				return
			end
			pending[id] = math.min(pending[id] or math.huge, ms)
			local ok = pcall(function()
				store:UpdateAsync(tostring(id), function(old: any)
					if type(old) == "number" and old > 0 and old <= ms then
						return nil
					end
					return ms
				end)
			end)
			if ok and pending[id] == ms then
				pending[id] = nil
			end
		end
		task.spawn(function()
			while true do
				if store then
					for id, ms in pending do
						push(id, ms)
					end
					local ok, page = pcall(function()
						return store:GetSortedAsync(true, 10):GetCurrentPage()
					end)
					fresh = ok
					if ok then
						global = {}
						for _, e in page do
							if tonumber(e.key) and e.value >= 15000 then
								global[tonumber(e.key)] = e.value
							end
						end
					end
				end
				render()
				task.wait(60)
			end
		end)
		local function sync(pl: Player)
			local session = Data.GetSession(pl)
			if not session then
				return
			end
			local ms = session.Profile[bestKey]
			pl:SetAttribute(bestKey, ms)
			names[pl.UserId] = pl.Name
			if ms > 0 then
				localBest[pl.UserId] = ms
				task.spawn(render)
				task.spawn(push, pl.UserId, ms)
			end
		end
		local function warp(pl: Player, i: number)
			local char = pl.Character
			if not char then
				return
			end
			local r = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not r then
				return
			end
			local cf = steps[i].CFrame
			local here = if i == 1 then pos(i) - cf.LookVector * 9 else pos(i)
			if runs[pl] then
				here = pos(i)
				runs[pl].grace = os.clock() + 0.85
				runs[pl].sample = here
				runs[pl].at = os.clock()
			end
			char:PivotTo(CFrame.lookAt(here + V(0, 3.8, 0), here + V(0, 3.8, 0) + cf.LookVector))
			r.AssemblyLinearVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
		end
		local function stop(pl: Player, msg: string?, home: boolean?)
			local run = runs[pl]
			if not run then
				return
			end
			runs[pl] = nil
			owners[pl] = nil
			waitUntil[pl] = os.clock() + 1.2
			pl:SetAttribute("ObbyRunning", false)
			pl:SetAttribute("ObbyStart", nil)
			if run.h.Parent then
				run.h.JumpPower = run.jump
				run.h.UseJumpPower = run.use
			end
			Move.Refresh(pl)
			if home then
				warp(pl, 1)
			end
			if msg then
				remote:FireClient(pl, "End", msg)
			end
		end
		local function cancel(pl: Player)
			stop(pl, "Спидран сброшен: используй только бег и прыжки!", false)
		end
		cancelByMode[mode] = cancel
		local function begin(pl: Player, h: Humanoid)
			if not Data.GetSession(pl) or h.Health <= 0 or h.Sit then
				return
			end
			if owners[pl] then
				return
			end
			owners[pl] = mode
			pl:SetAttribute("ObbyMode", mode)
			Move.Unmount(pl)
			local now = os.clock()
			local run = {
				start = now,
				cp = 0,
				index = 1,
				last = now,
				h = h,
				jump = h.JumpPower,
				use = h.UseJumpPower,
				sample = pos(1),
				at = now,
				grace = now + 0.65,
				air = 0,
			}
			runs[pl] = run
			finish[pl] = nil
			pl:SetAttribute("ObbyRunning", true)
			pl:SetAttribute("ObbyCheckpoint", 0)
			pl:SetAttribute("ObbyStart", workspace:GetServerTimeNow())
			h.WalkSpeed = 16
			h.UseJumpPower = true
			h.JumpPower = 50
			remote:FireClient(
				pl,
				"Start",
				"Режим спидрана: транспорт и ускорение отключены до финиша!"
			)
		end
		local function complete(pl: Player, r: any, ms: number)
			if r.cp ~= course.N or ms < (if hard then 36000 else 21000) then
				cancel(pl)
				return
			end
			local session = Data.GetSession(pl)
			if not session then
				stop(pl, "Профиль закрыт", true)
				return
			end
			local p = session.Profile
			local first = p[bestKey] == 0
			local best = first or p[bestKey] > ms
			local now = os.time()
			local bonus = first or now - p[timeKey] >= 600
			local msg = if best then "★ НОВЫЙ ЛИЧНЫЙ РЕКОРД: " else "ФИНИШ: "
			msg ..= fmt(ms)
			if best then
				p[bestKey] = ms
				pl:SetAttribute(bestKey, ms)
				localBest[pl.UserId] = ms
				names[pl.UserId] = pl.Name
			end
			stop(pl, nil, false)
			finish[pl] = true
			if bonus then
				p[timeKey] = now
				if first then
					p.SpinCredits += if hard then 2 else 1
					Pot.Add(p, "Cash2x")
					msg ..= if hard
						then "\n+2 вращения • Зелье кассы ×2"
						else "\n+1 вращение • Зелье кассы ×2"
				elseif hard then
					Pot.Add(p, "Cash2x")
					msg ..= "\nЗелье кассы ×2"
				end
				local amount = Rule.cash(
					p,
					(if hard then 2 else 1)
						* math.max(
							if first then 500 else 120,
							math.floor(Eco.GetReferenceNeed(p) * (if first then 0.18 else 0.045))
						)
				)
				local old = p.XP
				Level.AddXp(pl, p, (if hard then 2 else 1) * (if first then 120 else 35))
				msg ..= "\n+$" .. require(RS.Shared.Math.EconomyMath).formatNumber(amount) .. " • +" .. (p.XP - old) .. " XP"
				Wheel.Sync(pl, p)
			else
				local left = 600 - (now - p[timeKey])
				msg ..= string.format("\nДо бонуса %d:%02d • время учтено", left // 60, left % 60)
			end
			if bonus or best then
				task.spawn(Data.SavePlayer, pl, false)
			end
			if best then
				task.spawn(render)
				task.spawn(push, pl.UserId, ms)
			end
			remote:FireClient(pl, "Finish", msg)
		end
		local function reset(pl: Player, r: any)
			local step = if r.cp == 0 then steps[1] else course.Checks[r.cp]
			r.index = step:GetAttribute("Step") + 1
			r.air = 0
			warp(pl, r.index)
		end
		course.Portal.Triggered:Connect(function(pl)
			local char = pl.Character
			if finish[pl] and char and (char:GetPivot().Position - pos(#steps)).Magnitude < 14 then
				finish[pl] = nil
				warp(pl, 1)
				remote:FireClient(pl, "End", "Ты в переулке")
			end
		end)
		remote.OnServerEvent:Connect(function(pl, op)
			if pl:GetAttribute("ObbyMode") ~= mode then
				return
			end
			if typeof(op) ~= "string" or os.clock() < (limits[pl] or 0) then
				return
			end
			limits[pl] = os.clock() + 0.45
			local r = runs[pl]
			if r and op == "Exit" then
				stop(pl, "Забег завершён", true)
			elseif r and op == "Restart" then
				stop(pl, nil, false)
				begin(pl, r.h)
				if runs[pl] then
					warp(pl, 1)
				end
			elseif r and op == "Back" then
				reset(pl, r)
			elseif (op == "Again" or op == "Return") and finish[pl] and not r then
				finish[pl] = nil
				warp(pl, 1)
				if op == "Again" and pl.Character then
					local h = pl.Character:FindFirstChildOfClass("Humanoid")
					if h and not h.Sit and h.Health > 0 then
						begin(pl, h)
						if runs[pl] then
							warp(pl, 1)
						end
					end
				else
					remote:FireClient(pl, "End", "Ты в переулке")
				end
			end
		end)
		Players.PlayerRemoving:Connect(function(pl)
			runs[pl] = nil
			owners[pl] = nil
			finish[pl] = nil
			waitUntil[pl] = nil
			limits[pl] = nil
		end)
		local function stepPlayer(pl: Player, now: number, dt: number)
			local char = pl.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local r = runs[pl]
			if not h or h.Health <= 0 or not root or (r and h ~= r.h) then
				if r then
					stop(pl, "Забег окончен", false)
				end
				finish[pl] = nil
				return
			end
			if pl:GetAttribute(bestKey) == nil then
				sync(pl)
			end
			local v = root.Position
			local foot = v - V(0, h.HipHeight + root.Size.Y / 2, 0)
			if not r then
				if owners[pl] or now < (waitUntil[pl] or 0) then
					return
				end
				local delta = foot - pos(1)
				if math.abs(delta.X) < 5.6 and math.abs(delta.Z) < 4.8 and math.abs(delta.Y) < 1.9 then
					begin(pl, h)
				end
				return
			end
			if now - r.start > 900 then
				stop(pl, "Время забега истекло", false)
				return
			end
			if h.WalkSpeed > 16.2 or h.JumpPower > 50.2 or h.PlatformStand or root.Anchored or h.Sit then
				cancel(pl)
				return
			end
			h.WalkSpeed = 16
			h.JumpPower = 50
			h.UseJumpPower = true
			if now - r.at >= 0.32 then
				local delta = (v - r.sample) * V(1, 0, 1)
				if now > r.grace and delta.Magnitude > 22 * (now - r.at) + 6 then
					cancel(pl)
					return
				end
				r.sample = v
				r.at = now
			end
			if now < r.grace - 0.44 then
				return
			end
			-- Free fall: only manual Back, Restart or Exit moves a player.
			local function stood(p: BasePart)
				local d = p.CFrame:PointToObjectSpace(foot)
				return math.abs(d.X) <= p.Size.X * 0.5 + 0.42
					and math.abs(d.Z) <= p.Size.Z * 0.5 + 0.42
					and math.abs(d.Y - 0.35) < 1.14
					and math.abs(root.AssemblyLinearVelocity.Y) < 19
			end
			local target = course.Checks[r.cp + 1] or steps[#steps]
			if stood(target) then
				local prior = course.Checks[r.cp] or steps[1]
				local separation = ((prior.Position - target.Position) * V(1, 0, 1)).Magnitude
				if now - r.last < math.max(0.15, separation / 23 - 0.48) then
					cancel(pl)
					return
				end
				if r.cp == course.N then
					complete(pl, r, math.floor((now - r.start) * 1000))
					return
				end
				r.cp += 1
				r.last = now
				pl:SetAttribute("ObbyCheckpoint", r.cp)
				remote:FireClient(pl, "Check", r.cp)
			end
			for _, p in course.Jumps do
				if now > (r.nextJump or 0) and stood(p) then
					r.nextJump = now + 0.9
					local speed = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = V(speed.X, 55, speed.Z)
					remote:FireClient(pl, "Bounce", true)
				end
			end
			for _, p in course.Fades do
				if not p:GetAttribute("FadeUntil") and stood(p) then
					p:SetAttribute("FadeUntil", now + 3.35)
				end
			end
			if now > (r.nextBump or 0) then
				for _, row in course.Spinners do
					local b = row[1]
					local d = b.CFrame:PointToObjectSpace(foot)
					if math.abs(d.X) < 6.4 and math.abs(d.Z) < 0.92 and d.Y >= -1.6 and d.Y < 0.35 then
						r.nextBump = now + 0.55
						root:ApplyImpulse((b.CFrame.LookVector * math.sign(d.X) * 17 + V(0, 8, 0)) * root.AssemblyMass)
						remote:FireClient(pl, "Push", b.CFrame.LookVector * math.sign(d.X))
					end
				end
			end
		end
		local acc = 0
		Run.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.032 then
				return
			end
			local now = os.clock()
			for i, m in course.Moving do
				m[1]:PivotTo(m[2] * CFrame.new(1.38 * math.sin(1.65 * now + i), 0, 0))
			end
			for _, row in course.Spinners do
				row[1].CFrame = row[2] * CFrame.Angles(0, now * 1.77, 0)
			end
			for _, p in course.Fades do
				local untilTime = p:GetAttribute("FadeUntil")
				if untilTime then
					local left = untilTime - now
					local gone = left > 0 and left <= 2.5
					p.CanCollide = not gone
					local alpha = if gone then 0.85 elseif left > 2.5 and math.floor(left * 10) % 2 == 1 then 0.45 else 0
					for _, q in p.Parent:GetChildren() do
						if q:IsA("BasePart") then
							q.Transparency = alpha
						end
					end
					if left <= 0 then
						p:SetAttribute("FadeUntil", nil)
					end
				end
			end
			for _, pl in Players:GetPlayers() do
				stepPlayer(pl, now, acc)
			end
			acc = 0
		end)
	end
	setup("Easy")
	setup("Hard")
end
return Service
