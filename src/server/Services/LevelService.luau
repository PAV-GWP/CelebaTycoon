--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local LevelConfig = require(Shared.Config.LevelConfig)
local DataService = require(script.Parent.DataService)

local LevelService = {}

function LevelService.SyncLeaderstats(player: Player, profile: DataService.PlayerProfile)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		local folder = Instance.new("Folder")
		folder.Name = "leaderstats"

		local cashVal = Instance.new("IntValue")
		cashVal.Name = "Cash"
		cashVal.Value = math.floor(profile.Cash)
		cashVal.Parent = folder

		local lvlVal = Instance.new("IntValue")
		lvlVal.Name = "Level"
		lvlVal.Value = profile.ManagerLevel
		lvlVal.Parent = folder

		folder.Parent = player
		return
	end

	local cashVal = leaderstats:FindFirstChild("Cash")
	if cashVal and cashVal:IsA("IntValue") then
		cashVal.Value = math.floor(profile.Cash)
	end
	local lvlVal = leaderstats:FindFirstChild("Level")
	if lvlVal and lvlVal:IsA("IntValue") then
		lvlVal.Value = profile.ManagerLevel
	end
end

function LevelService.GetLevelDef(profile: DataService.PlayerProfile): LevelConfig.LevelDef
	local idx = math.clamp(profile.ManagerLevel, 1, LevelConfig.MaxLevel)
	return LevelConfig.List[idx]
end

-- Возвращает true, если открылся хотя бы один новый уровень.
function LevelService.AddXp(
	player: Player,
	profile: DataService.PlayerProfile,
	amount: number
): boolean
	if not (amount > 0) then
		return false
	end
	profile.XP += math.floor(amount)

	local leveledUp = false
	while
		profile.ManagerLevel < LevelConfig.MaxLevel
		and profile.XP >= LevelConfig.List[profile.ManagerLevel + 1].XpRequired
	do
		profile.ManagerLevel += 1
		leveledUp = true
	end

	LevelService.SyncLeaderstats(player, profile)
	return leveledUp
end

function LevelService.ClaimReward(player: Player, level: number): (boolean, string?)
	local session = DataService.GetSession(player)
	if not session then
		return false, "no_session"
	end
	local profile = session.Profile
	if level < 1 or level > profile.ManagerLevel then
		return false, "level_locked"
	end
	local key = tostring(level)
	if profile.ClaimedLevels[key] then
		return false, "already_claimed"
	end

	local def = LevelConfig.List[level]
	if not def then
		return false, "invalid_level"
	end

	profile.ClaimedLevels[key] = true
	if def.CashReward > 0 then
		profile.Cash += def.CashReward
		profile.TotalEarned += def.CashReward
	end
	LevelService.SyncLeaderstats(player, profile)
	return true, nil
end

return LevelService
