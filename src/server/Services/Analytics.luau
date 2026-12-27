--!strict

local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local Analytics = {}

-- Воронка онбординга (в неопубликованном Studio-плейсе тихо пропускается без ошибок)
local FUNNEL_STEPS = {
	TrashCleared = 1,
	FirstMic = 2,
	SignedFirstCeleb = 3,
	FirstConcertDone = 4,
	SignedSecondCeleb = 5,
}

function Analytics.LogOnboardingStep(player: Player, stepName: string)
	local stepIndex = FUNNEL_STEPS[stepName]
	if not stepIndex then
		return
	end
	if RunService:IsStudio() and game.GameId == 0 then
		return
	end
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, stepIndex, stepName)
	end)
end

function Analytics.LogEconomyEvent(
	player: Player,
	flowType: Enum.AnalyticsEconomyFlowType,
	amount: number,
	endingBalance: number,
	transactionType: string,
	itemSku: string?
)
	if RunService:IsStudio() and game.GameId == 0 then
		return
	end
	if not (amount > 0) then
		return
	end
	pcall(function()
		AnalyticsService:LogEconomyEvent(
			player,
			flowType,
			"Cash",
			math.floor(amount),
			math.floor(endingBalance),
			transactionType,
			itemSku
		)
	end)
end

return Analytics
