--!strict
-- A single authoritative 8-sector draw. Purchases belong to the commerce receipt
-- handler; the only player-callable mutation here is a free spin every five hours.
local RS = game:GetService("ReplicatedStorage")
local Data = require(script.Parent.DataService)
local Economy = require(script.Parent.EconomyService)
local Levels = require(script.Parent.LevelService)
local Rules = require(script.Parent.CommerceRules)
local Cards = require(RS.Shared.Config.FanCodexConfig)
local Math = require(RS.Shared.Math.EconomyMath)
local P = require(script.Parent.PotionService)
local W = {}
local random = Random.new()
-- Weights are tenths of a percent. W.Info and the draw share this list.
local odds = table.freeze({ 10, 200, 300, 130, 150, 65, 15, 130 })
local total=0
for _,weight in odds do total+=weight end
assert(total==1000, "Invalid wheel total")
local cooldown = 18000
local function nextCard(p: any): any?
	for _, rarity in { "Rare", "Epic" } do
		for _, card in Cards.List do
			if card.Rarity == rarity and not p.UnlockedFans[card.Id] then
				return card
			end
		end
	end
	return nil
end
local function need(p: any): number
	return math.max(100, Economy.GetReferenceNeed(p))
end
local function amount(ref: number, k: number): number
	-- Same representable wallet award ceiling as CommerceRules.cash.
	return math.floor(math.min(1e15, ref * k))
end
local function dollars(v: number): string
	return "+$" .. Math.formatNumber(v, 2)
end
function W.Info(p: any): { any }
	local ref = need(p)
	local xp, goal = Levels.PreviewLevels(p, 1)
	local card = nextCard(p)
	local labels = {
		if p.SkateOwned or (p.Passes and p.Passes.Skateboard)
			then "Скейт (повтор): " .. dollars(amount(ref, 1))
			else "Скейтборд навсегда",
		"Зелье скорости +50% · 20 мин",
		"Джекпот " .. dollars(amount(ref, 0.5)),
		if goal > p.ManagerLevel
			then "+1 уровень · +" .. Math.formatNumber(xp, 2) .. " XP"
			else "Макс. уровень: " .. dollars(amount(ref, 0.5)),
		"Зелье кассы ×2 · 20 мин",
		if card
			then card.NameRu .. " (" .. (if card.Rarity == "Rare" then "редкий" else "эпический") .. ")"
			else "Кодекс собран: " .. dollars(amount(ref, 0.5)),
		"Суперджекпот " .. dollars(amount(ref, 1.5)) .. " + эликсир ×2 · 30 мин",
		"Зелье хитов ×2 · 20 мин + 1 вращение",
	}
	local out = {}
	for i, probability in ipairs(odds) do
		out[i] = { Name = labels[i], Odds = probability/10 }
	end
	return out
end
local function draw(): number
	local roll = random:NextInteger(1, 1000)
	local cumulative = 0
	for i, weight in ipairs(odds) do
		cumulative += weight
		if roll <= cumulative then
			return i
		end
	end
	error("Invalid wheel roll")
end
local function grant(player: Player, p: any, index: number, _now: number): string
	local ref = need(p)
	if index == 1 then
		if p.SkateOwned or (p.Passes and p.Passes.Skateboard) then
			return "Повтор скейтборда: " .. dollars(Rules.cash(p, amount(ref, 1)))
		end
		p.SkateOwned = true
		return "Скейтборд навсегда!"
	elseif index == 2 then
		P.Add(p, "Speed")
		return "Зелье скорости • +50% на 20 мин"
	elseif index == 3 then
		return "Джекпот: " .. dollars(Rules.cash(p, amount(ref, 0.5)))
	elseif index == 4 then
		local xp, goal = Levels.PreviewLevels(p, 1)
		if goal <= p.ManagerLevel then
			return "Макс. уровень: " .. dollars(Rules.cash(p, amount(ref, 0.5)))
		end
		Levels.GrantLevels(player, p, 1)
		return "+" .. Math.formatNumber(xp, 2) .. " XP · Lv." .. p.ManagerLevel .. "!"
	elseif index == 5 then
		P.Add(p, "Cash2x")
		return "Зелье кассы ×2 на 20 мин"
	elseif index == 6 then
		local card = nextCard(p)
		if card then
			p.UnlockedFans[card.Id] = true
			return "Новый фанат: " .. card.NameRu .. "!"
		end
		return "Кодекс собран: " .. dollars(Rules.cash(p, amount(ref, 0.5)))
	end
	if index == 8 then
		P.Add(p, "Streams2x")
		p.SpinCredits += 1
		return "Зелье хитов ×2 и +1 вращение!"
	end
	local cash = Rules.cash(p, amount(ref, 1.5))
	P.Add(p, "MegaAll2x")
	return "Суперджекпот " .. dollars(cash) .. " + Эликсир Магната!"
end
function W.Spin(player: Player, p: any, count: number, free: boolean): (boolean, string, { any }?)
	if (count ~= 1 and count ~= 5) or type(free) ~= "boolean" or (free and count ~= 1) then
		return false, "Количество прокрутов недопустимо", nil
	end
	local session = Data.GetSession(player)
	if not session or session.Profile ~= p then
		return false, "Профиль не загружен", nil
	end
	local now = os.time()
	if free then
		local last = p.LastFreeSpinAt or 0
		if last > 0 and now - last < cooldown then
			if p.SpinCredits <= 0 then
				return false, "Бесплатный прокрут ещё недоступен", nil
			end
			p.SpinCredits -= 1
		else
			-- No yielding calls in this block; concurrent requests cannot claim it twice.
			p.LastFreeSpinAt = now
		end
	end
	local results = {}
	for i = 1, count do
		local index = draw()
		results[i] = { Index = index, Text = grant(player, p, index, now) }
	end
	return true, if count == 1 then results[1].Text else "Сделано 5 прокрутов!", results
end
function W.Sync(player: Player, p: any)
	local session = Data.GetSession(player)
	if not session or session.Profile ~= p then
		return
	end
	P.Sync(player, p)
	player:SetAttribute("SkateOwned", p.SkateOwned == true)
	player:SetAttribute("SpeedBoostUntil", p.SpeedBoostUntil or 0)
	for _, key in { "Cash", "Streams", "All" } do
		player:SetAttribute(key .. "BoostUntil", p.Boosts[key] or 0)
	end
	player:SetAttribute("FestivalRevision", (player:GetAttribute("FestivalRevision") or 0) + 1)
	Levels.SyncLeaderstats(player, p)
	Economy.PushState(player, true)
end
local function state(p: any, ok: boolean, message: string, results: { any }?): any
	return {
		Potions = p.Potions,
		SpinCredits = p.SpinCredits,
		Cash = p.Cash,
		ok = ok,
		message = message,
		Results = results or {},
		Sectors = W.Info(p),
		LastFreeSpinAt = p.LastFreeSpinAt or 0,
		SkateOwned = p.SkateOwned == true,
		SpeedBoostUntil = p.SpeedBoostUntil or 0,
	}
end
local initialized = false
function W.Init()
	if initialized then
		return
	end
	initialized = true
	local calls: any = setmetatable({}, { __mode = "k" })
	local remote = Instance.new("RemoteFunction")
	remote.Name = "FortuneWheel"
	remote.OnServerInvoke = function(player: Player, op: unknown, k: unknown)
		local now = os.clock()
		local quota = calls[player] or { time = now, left = 8 }
		quota.left = math.min(8, quota.left + 4 * (now - quota.time))
		quota.time = now
		calls[player] = quota
		if quota.left < 1 then
			return { ok = false, message = "Секунду…" }
		end
		quota.left -= 1
		local session = Data.GetSession(player)
		if not session then
			return { ok = false, message = "Профиль загружается" }
		end
		local p = session.Profile
		if op == "State" then
			return state(p, true, "", nil)
		end
		if op == "Drink" then
			local ok, msg = P.Drink(player, p, k)
			if ok then
				W.Sync(player, p)
				task.spawn(Data.SavePlayer, player, false)
			end
			return state(p, ok, msg, nil)
		end
		if op ~= "Free" then
			return { ok = false, message = "Платные прокруты выдаются через чек Roblox" }
		end
		local ok, msg, results = W.Spin(player, p, 1, true)
		if ok then
			W.Sync(player, p)
			task.spawn(Data.SavePlayer, player, false)
		end
		return state(p, ok, msg, results)
	end
	remote.Parent = RS
end
return W
