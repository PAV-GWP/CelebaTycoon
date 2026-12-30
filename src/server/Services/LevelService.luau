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

		local cashVal = Instance.new("NumberValue")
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
	if cashVal and cashVal:IsA("NumberValue") then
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
local function addRawXp(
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
        local key=tostring(profile.ManagerLevel)
        local def=LevelConfig.List[profile.ManagerLevel]
        if not profile.ClaimedLevels[key] then
            profile.ClaimedLevels[key]=true
            local cash=def.CashReward or 0
            profile.Cash+=cash
            profile.TotalEarned+=cash
        end
		leveledUp = true
	end

	LevelService.SyncLeaderstats(player, profile)
	return leveledUp
end

function LevelService.XpFactor(profile:any):number
 local factor=if profile.Boosts and (profile.Boosts.All or 0)>os.time() then 2 else 1
 if profile.Passes and profile.Passes.DoubleXP then factor*=2 end
 return factor
end
function LevelService.AddXp(player: Player, profile: DataService.PlayerProfile, amount: number): boolean
 return addRawXp(player,profile,amount*LevelService.XpFactor(profile))
end

function LevelService.PreviewLevels(profile: DataService.PlayerProfile,count:number): (number,number)
 local goal=math.min(LevelConfig.MaxLevel,profile.ManagerLevel+math.max(0,math.floor(count)))
 return math.max(0,LevelConfig.List[goal].XpRequired-profile.XP),goal
end

-- Level awards are absolute, deliberately exempt from earned XP multipliers.
function LevelService.GrantLevels(player:Player,profile:DataService.PlayerProfile,count:number,minimumXP:number?):boolean
 local xp,goal=LevelService.PreviewLevels(profile,count)
 if goal<=profile.ManagerLevel then return false end
 local leveled=addRawXp(player,profile,math.max(xp,minimumXP or 0))
 if leveled then player:SetAttribute("XPLevelUpPulse",workspace:GetServerTimeNow()) end
 return leveled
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
