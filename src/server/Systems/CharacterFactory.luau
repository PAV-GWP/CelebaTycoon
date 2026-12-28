--!strict

-- Серверная точка входа к нативной R15 фабрике персонажей.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CharacterFactory = require(Shared.Systems.CharacterFactory)

return CharacterFactory
