local c = require("../../src/shared/Config/FanCodexConfig")
local counts = {}
local cash = { Common = 150, Rare = 600, Epic = 2500, Legendary = 12000 }
local distinct = {}
local all = {}
for _, def in c.List do
	assert(not distinct[def.Id])
	distinct[def.Id] = true
	all[def.Id] = true
	counts[def.Rarity] = (counts[def.Rarity] or 0) + 1
	assert(cash[def.Rarity] == def.RewardCash)
end
assert(
	#c.List == 20
		and counts.Common == 8
		and counts.Rare == 6
		and counts.Epic == 4
		and counts.Legendary == 2
)
assert(math.abs(c.PassiveBonus(all) - 0.63) < 1e-6)
assert(c.PassiveBonus({ unlisted = true }) == 0)
print("20 unique cards, 4 reward tiers, passive bonus, and retired ID exclusion passed")
