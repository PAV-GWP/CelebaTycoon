local fs = require("@lune/fs")
local E = { TrashIds = { "mic", "tablet", "cable" }, TrashRewardCash = 50 }
local C = { ById = { twelve_twelve = { Id = "twelve_twelve", ContractPrice = 100 } }, List = {} }
local U = require("../../src/shared/Config/UpgradeConfig")
local asset = { Shared = { Config = { CelebConfig = C, EconomyConfig = E, UpgradeConfig = U } } }
local qModule = assert(loadstring(fs.readFile("src/server/Services/QuestService.luau")))
setfenv(
	qModule,
	setmetatable({
		game = {
			GetService = function()
				return asset
			end,
		},
		require = function(v)
			return v
		end,
	}, { __index = getfenv() })
)
local Quest = qModule()
local active = false
Quest.SetConcertGuard(function()
	return active
end)
local player = {
	FirstShowAtBooth = false,
	GetAttribute = function(self, k)
		return self[k]
	end,
}
local p = {
	Cash = 0,
	Upgrades = { Stage = 1 },
	TrashCleared = {},
	OnboardingStep = 0,
	OwnedCelebs = {},
	RegisterCash = 0,
}
assert(Quest.Compute(player, p).Id == "prep_venue")
for i, id in E.TrashIds do
	p.TrashCleared[id] = true
	p.Cash += E.TrashRewardCash
	if i < 3 then
		assert(Quest.Compute(player, p).Progress == i)
	end
end
local goal = Quest.Compute(player, p)
assert(goal.Id == "sign_first" and goal.Ready and goal.Price == 100 and p.Cash == 150)
p.Cash -= goal.Price
p.ActiveStageCeleb = "twelve_twelve"
p.OwnedCelebs.twelve_twelve = { TracksReleased = 0 }
assert(Quest.Compute(player, p).Id == "first_concert")
active = true
assert(Quest.Compute(player, p).Id == "first_concert_fx")
active = false
p.OnboardingStep, p.RegisterCash, player.FirstShowAtBooth = 4, 200, true
assert(Quest.Compute(player, p).Id == "collect_show")
p.RegisterCash, player.FirstShowAtBooth = 0, false
assert(Quest.Compute(player, p).ActionTab == "Venue")
print("Quest snapshots from $0 through gear, hire, show, till and venue passed")
