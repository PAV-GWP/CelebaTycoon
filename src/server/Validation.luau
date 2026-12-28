--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared

local CelebConfig = require(Shared.Config.CelebConfig)
local CustomizationConfig = require(Shared.Config.CustomizationConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local FanCodexConfig = require(Shared.Config.FanCodexConfig)
local UpgradeConfig = require(Shared.Config.UpgradeConfig)
local EconomyMath = require(Shared.Math.EconomyMath)

local Validation = {}

local VALID_TRASH: { [string]: boolean } = {}
for _, trashId in EconomyConfig.TrashIds do
	VALID_TRASH[trashId] = true
end

local VALID_CELEB_STATES: { [string]: boolean } = {
	OnStage = true,
	Ads = true,
	Studio = true,
}

local VALID_LANGS: { [string]: boolean } = {
	RU = true,
	EN = true,
}

function Validation.IsTrashId(value: unknown): string?
	if type(value) ~= "string" or not VALID_TRASH[value] then
		return nil
	end
	return value
end

function Validation.IsUpgradeId(value: unknown): UpgradeConfig.UpgradeId?
	if type(value) ~= "string" or not (UpgradeConfig.ById :: any)[value] then
		return nil
	end
	return value :: UpgradeConfig.UpgradeId
end

function Validation.IsCelebId(value: unknown): string?
	if type(value) ~= "string" or not CelebConfig.ById[value] then
		return nil
	end
	return value
end

function Validation.IsCelebState(value: unknown): ("OnStage" | "Ads" | "Studio")?
	if type(value) ~= "string" or not VALID_CELEB_STATES[value] then
		return nil
	end
	return value :: "OnStage" | "Ads" | "Studio"
end

function Validation.IsConcertProgram(value: unknown): EconomyConfig.ConcertProgramId?
	if type(value) ~= "string" or not (EconomyConfig.ConcertPrograms :: any)[value] then
		return nil
	end
	return value :: EconomyConfig.ConcertProgramId
end

function Validation.IsPositiveInt(value: unknown): number?
	if type(value) ~= "number" or not EconomyMath.isFinite(value) then
		return nil
	end
	local floored = math.floor(value)
	if floored ~= value or floored < 1 then
		return nil
	end
	return floored
end

function Validation.IsColorPreset(value: unknown): string?
	if type(value) ~= "string" or not CustomizationConfig.ColorPresets[value] then
		return nil
	end
	return value
end

function Validation.IsThemeId(value: unknown): string?
	if type(value) ~= "string" or not CustomizationConfig.Themes[value] then
		return nil
	end
	return value
end

function Validation.IsVolume(value: unknown): number?
	if type(value) ~= "number" or not EconomyMath.isFinite(value) then
		return nil
	end
	return math.clamp(value, 0, 1)
end

function Validation.IsLang(value: unknown): ("RU" | "EN")?
	if type(value) ~= "string" or not VALID_LANGS[value] then
		return nil
	end
	return value :: "RU" | "EN"
end

function Validation.IsLevel(value: unknown, maxLevel: number): number?
	if type(value) ~= "number" or not EconomyMath.isFinite(value) then
		return nil
	end
	local floored = math.floor(value)
	if floored ~= value or floored < 1 or floored > maxLevel then
		return nil
	end
	return floored
end

function Validation.IsFanCodexId(value: unknown): string?
	if type(value) ~= "string" or not FanCodexConfig.ById[value] then
		return nil
	end
	return value
end

return Validation
