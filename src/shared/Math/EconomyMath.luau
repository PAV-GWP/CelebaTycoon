--!strict
-- Pure Luau math for CelebaTycoon (runs unchanged under Roblox and Lune).

local EconomyMath = {}

EconomyMath.SUFFIXES = {
	"K",
	"M",
	"B",
	"T",
	"Qa",
	"Qi",
	"Sx",
	"Sp",
	"Oc",
	"No",
	"Dc",
	"Ud",
	"Dd",
	"Td",
	"Qad",
	"Qid",
	"Sxd",
	"Spd",
	"Ocd",
	"Nod",
	"Vg",
}

local function isFinite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

function EconomyMath.isFinite(value: number): boolean
	return isFinite(value)
end

function EconomyMath.spendQuote(profile: any, price: number, purpose: string?): (boolean, number, string?)
	local cash = profile.Cash
	if type(cash) ~= "number" or not isFinite(cash) or cash < 0 then
		return false, 0, "InvalidBalance"
	end
	local reserved = purpose ~= "SignCeleb:twelve_twelve"
		and (not profile.OwnedCelebs or profile.OwnedCelebs.twelve_twelve == nil)
	local available = math.max(0, cash - (if reserved then 100 else 0))
	if type(price) ~= "number" or not isFinite(price) or price < 0 then
		return false, available, "InvalidPrice"
	end
	if price == 0 then
		return true, available, nil
	end
	if price > cash then
		return false, available, "InsufficientCash"
	end
	if reserved and (price > available or cash - price < 100) then
		return false, available, "ContractReserve"
	end
	return true, available, nil
end

function EconomyMath.reserveText(p: any): string
	local _, available = EconomyMath.spendQuote(p, 0)
	local amount = tostring(math.floor(available))
	if p.Settings and p.Settings.Language == "EN" then
		return "Keep $100 for the 12:12 contract first (you can spend up to $" .. amount .. ")"
	end
	return "Сначала оставь $100 на контракт 12:12 (можно потратить до $" .. amount .. ")"
end

-- Retain the legacy numeric level boundary for existing profiles.
local late=100000*1.19^34
local lastPriceLevel=50+math.floor((math.log(1.7976931348623157e308)-math.log(late))/math.log(1.31))
function EconomyMath.fanLevel(value:unknown):number
 return math.min(lastPriceLevel+1,EconomyMath.sanitizeAmount(value))
end
-- Four seat upgrades per reference stage. Ticket values account for the
-- additional arena seats at the corresponding progression milestones.
local referenceTickets={16,32,73,151,341,703,1583,3168,7142,14170,31984,63430,143231,322400,641000}
local stageSeats={1,4,4,10,10,20,20,40,40,70,70,110,110,110,160}
function EconomyMath.fanCapacity(level:number):number
 local n=EconomyMath.sanitizeAmount(level)
 if n<2 then return 1+2*n end
 return 5*(math.min(n,1.7976931348623157e308/5)-1)
end

function EconomyMath.capacity(stage:number,level:number):number
 local n=EconomyMath.sanitizeAmount(level)
 local base=stageSeats[math.clamp(math.floor(stage),1,15)]
 -- First two expansions add 2 each. From the third, unlock whole rows of five.
 return base+(if n<=2 then 2*n else EconomyMath.fanCapacity(n))
end

function EconomyMath.fanPrice(level:number):number
 local n=EconomyMath.fanLevel(level)
 if n>lastPriceLevel then return math.huge end
 local added=EconomyMath.capacity(1,n+1)-EconomyMath.capacity(1,n)
 local reference=if n<4 then ({3,7,7,10})[n+1] else referenceTickets[math.min(15,1+math.floor(n/4))]
 return math.round(added*reference*10)
end

function EconomyMath.demandHint(demand:number,capacity:number,en:boolean):string
 if demand*5<capacity*4 then
  return if en then "Empty seats — run an ad or release a track!" else "Зал не полон — запусти рекламу или релиз!"
 elseif demand>capacity then
  local extra=tostring(demand-capacity)
  return if en then "Sold out! +"..extra.." fans missed out — add seats!" else "Аншлаг! Не влезло +"..extra.." фанатов — расширь места!"
 end
 return ""
end

-- A show locks both attendance and ticket value at booking.
function EconomyMath.ticket(base:number, stage:number, stageBonus:number, micBonus:number):number
 local reference=referenceTickets[math.clamp(math.floor(stage),1,15)]
 return base*(1+stageBonus)*(reference/referenceTickets[1])*(1+micBonus)
end
function EconomyMath.showPay(fans:number, ticket:number, combo:number, program:number, mult:number):number
 return math.floor(fans*ticket*math.clamp(combo,1,2.2)*program*mult)
end

-- Generic simulator helpers (preserved & tested)
function EconomyMath.levelCost(base: number, growth: number, level: number): number
	return math.floor(base * growth ^ level)
end

function EconomyMath.cumulativeCost(base: number, growth: number, from: number, to: number): number
	if to <= from then
		return 0
	end
	if growth == 1 then
		return base * (to - from)
	end
	return base * growth ^ from * (growth ^ (to - from) - 1) / (growth - 1)
end

function EconomyMath.cumulativeCostExact(
	base: number,
	growth: number,
	from: number,
	to: number
): number
	local total = 0
	for level = from, to - 1 do
		total += EconomyMath.levelCost(base, growth, level)
	end
	return total
end

function EconomyMath.maxAffordable(
	base: number,
	growth: number,
	owned: number,
	money: number,
	maxLevel: number
): (number, number)
	if not isFinite(money) or not isFinite(maxLevel) then
		error("maxAffordable: money and maxLevel must be finite numbers", 2)
	end
	local count, spent = 0, 0
	while owned + count < maxLevel do
		local price = EconomyMath.levelCost(base, growth, owned + count)
		if price < 1 then
			error("maxAffordable: every price must be at least 1 (raise baseCost)", 2)
		end
		if spent + price > money then
			break
		end
		spent += price
		count += 1
	end
	return count, spent
end

function EconomyMath.rebirthRequirement(base: number, growth: number, done: number): number
	return math.floor(base * growth ^ done)
end

function EconomyMath.rebirthMultiplier(perRebirth: number, done: number): number
	return 1 + done * perRebirth
end

function EconomyMath.secondsToEarn(amount: number, perSecond: number): number
	if not (perSecond > 0) then
		return math.huge
	end
	return amount / perSecond
end

function EconomyMath.offlineIncome(
	secondsAway: number,
	perSecond: number,
	maxHours: number,
	efficiency: number
): number
	if not (secondsAway > 0) or not (perSecond > 0) then
		return 0
	end
	local counted = math.min(secondsAway, maxHours * 3600)
	return math.floor(counted * perSecond * efficiency)
end

-- CelebaTycoon unified economy formulas
function EconomyMath.listenerBonus(
	listeners: number,
	logScale: number,
	halfPoint: number,
	cap: number
): number
	if not (listeners > 0) or not isFinite(listeners) then
		return 0
	end
	return math.min(cap, logScale * math.log(1 + listeners / halfPoint))
end

function EconomyMath.externalMult(
	hasDoubleIncome: boolean,
	serverHypeActive: boolean,
	cap: number
): number
	local mult = 1.0
	if hasDoubleIncome then
		mult *= 2.0
	end
	if serverHypeActive then
		mult *= 2.0
	end
	return math.min(cap, mult)
end

function EconomyMath.studioDurationSec(
	baseDurationSec: number,
	roleDurationMult: number,
	levelSpeedBonus: number
): number
	local reduced = baseDurationSec * roleDurationMult * math.max(0.25, 1 - levelSpeedBonus)
	return math.max(15, math.floor(reduced + 0.5))
end

-- Dynamic offline income capped by both time AND next goal cost
function EconomyMath.offlineCashDynamic(
	secondsAway: number,
	perSecond: number,
	maxHours: number,
	efficiency: number,
	nextGoalCost: number,
	goalCapFraction: number,
	minCapCash: number
): number
	local raw = EconomyMath.offlineIncome(secondsAway, perSecond, maxHours, efficiency)
	local cap = math.max(minCapCash, math.floor(nextGoalCost * goalCapFraction))
	return math.min(raw, cap)
end

function EconomyMath.prBoostCost(nextGoalCost: number, fraction: number, minCost: number): number
	return math.max(minCost, math.floor(nextGoalCost * fraction))
end

function EconomyMath.trySpend(wallet: { [string]: number }, costs: { [string]: number }): boolean
	for currency, cost in costs do
		if not isFinite(cost) or cost < 0 then
			return false
		end
		if (wallet[currency] or 0) < cost then
			return false
		end
	end
	for currency, cost in costs do
		wallet[currency] = (wallet[currency] or 0) - cost
	end
	return true
end

function EconomyMath.sanitizeAmount(value: unknown): number
	if type(value) ~= "number" or not isFinite(value) or value < 0 then
		return 0
	end
	return math.floor(value)
end

function EconomyMath.sanitizeExactNonNeg(value: unknown): number
	if type(value) ~= "number" or not isFinite(value) or value < 0 then
		return 0
	end
	return value
end

function EconomyMath.sanitizeLevel(value: unknown, maxLevel: number): number
	return math.min(EconomyMath.sanitizeAmount(value), maxLevel)
end

export type WeightedOutcome = { id: string, weight: number }

local function totalWeight(outcomes: { WeightedOutcome }): number
	if #outcomes == 0 then
		error("weighted outcomes: the list is empty", 3)
	end
	local total = 0
	for _, outcome in outcomes do
		if
			type(outcome.weight) ~= "number"
			or not isFinite(outcome.weight)
			or outcome.weight <= 0
		then
			error(`weighted outcomes: "{outcome.id}" needs a finite weight above 0`, 3)
		end
		total += outcome.weight
	end
	return total
end

function EconomyMath.oddsPercent(outcomes: { WeightedOutcome }): { [string]: number }
	local total = totalWeight(outcomes)
	local percents: { [string]: number } = {}
	for _, outcome in outcomes do
		percents[outcome.id] = outcome.weight / total * 100
	end
	return percents
end

function EconomyMath.pickWeighted(outcomes: { WeightedOutcome }, unit: number): string
	local target = unit * totalWeight(outcomes)
	local running = 0
	for _, outcome in outcomes do
		running += outcome.weight
		if target < running then
			return outcome.id
		end
	end
	return outcomes[#outcomes].id
end

function EconomyMath.formatNumber(value: number, decimals: number?): string
	local places = decimals or 1
	if value ~= value then
		return "nan"
	elseif value == math.huge then
		return "∞"
	elseif value == -math.huge then
		return "-inf"
	end
	local sign = if value < 0 then "-" else ""
	local scaled = math.abs(value)
	if scaled < 1000 then
		return sign .. string.format("%d", math.floor(scaled))
	end
	local tier = 0
	while scaled >= 1000 and tier < #EconomyMath.SUFFIXES do
		scaled /= 1000
		tier += 1
	end
	if scaled >= 1000 then
		return sign .. string.format("%.2e", math.abs(value))
	end
	local factor = 10 ^ places
	local rounded = math.floor(scaled * factor + 0.5) / factor
	if rounded >= 1000 then
		if tier == #EconomyMath.SUFFIXES then
			return sign .. string.format("%.2e", math.abs(value))
		end
		rounded /= 1000
		tier += 1
	end
	return sign .. string.format("%." .. places .. "f", rounded) .. EconomyMath.SUFFIXES[tier]
end

return EconomyMath
