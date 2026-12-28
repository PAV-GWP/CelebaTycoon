--!strict

-- Единый источник правды для цели игрока (HUD справа сверху + виджет «Следующая цель» в планшете).
-- Полностью исключает рассинхрон между интерфейсами и тупики в первые 3 минуты.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local UpgradeConfig = require(Shared.Config.UpgradeConfig)

export type QuestSnapshot = {
	Id: string,
	TitleRu: string,
	TitleEn: string,
	SubRu: string,
	SubEn: string,
	Progress: number,
	Target: number,
	StatusRu: string,
	StatusEn: string,
	ActionTab: string,
	Price: number?,
	Ready: boolean,
	CelebId: string?,
}

local QuestService = {}
local isInConcertFn: ((player: Player) -> boolean)? = nil

function QuestService.SetConcertGuard(fn: (player: Player) -> boolean)
	isInConcertFn = fn
end

function QuestService.Compute(player: Player, profile: any): QuestSnapshot
	local clearedCount = 0
	for _, tid in EconomyConfig.TrashIds do
		if profile.TrashCleared[tid] == true then
			clearedCount += 1
		end
	end

	-- Starter kit
	if clearedCount < #EconomyConfig.TrashIds and profile.OnboardingStep < 2 then
		return {
			Id = "prep_venue",
			TitleRu = "Собери оборудование",
			TitleEn = "Collect stage gear",
			SubRu = "Микрофон, планшет и кабель. Нажми E или коснись подсказки.",
			SubEn = "Mic, tablet and cable. Press E or tap the prompt.",

			Progress = clearedCount,
			Target = #EconomyConfig.TrashIds,
			StatusRu = string.format("+$%d за ящик", EconomyConfig.TrashRewardCash),
			StatusEn = string.format("+$%d per crate", EconomyConfig.TrashRewardCash),
			ActionTab = "Home",
			Price = nil,
			Ready = false,
			CelebId = nil,
		}
	end

	-- Шаг 2: сразу подписываем первого артиста (12:12, $100, без тупиковых условий!)
	if not profile.OwnedCelebs.twelve_twelve then
		local firstDef = CelebConfig.ById.twelve_twelve
		local ready = profile.Cash >= firstDef.ContractPrice
		return {
			Id = "sign_first",
			TitleRu = "Подпиши 12:12",
			TitleEn = "Sign 12:12",
			SubRu = "Открой планшет [F] → Артисты",
			SubEn = "Open tablet [F] → Artists",
			Progress = if ready then 1 else 0,
			Target = 1,
			StatusRu = if ready
				then "Готово к найму!"
				else ("Нужно $" .. firstDef.ContractPrice),
			StatusEn = if ready then "Ready to sign!" else ("Need $" .. firstDef.ContractPrice),
			ActionTab = "Artists",
			Price = firstDef.ContractPrice,
			Ready = ready,
			CelebId = firstDef.Id,
		}
	end

	-- Шаг 3: первый концерт (и подсказка FX прямо во время шоу)
	if profile.OnboardingStep < 4 then
		local live = isInConcertFn ~= nil and isInConcertFn(player)
		if not profile.ActiveStageCeleb then
			return {
				Id = "assign_stage",
				TitleRu = "Назначь артиста на сцену",
				TitleEn = "Assign an artist",
				SubRu = "Артисты → На сцену",
				SubEn = "Artists → On stage",
				Progress = 0,
				Target = 1,
				StatusRu = "Артисты",
				StatusEn = "Artists",
				ActionTab = "Artists",
				Ready = false,
			}
		end
		if live then
			return {
				Id = "first_concert_fx",
				TitleRu = "Поймай момент FX",
				TitleEn = "Time your FX",
				SubRu = "Каждое попадание +25% к хайпу шоу",
				SubEn = "Each hit boosts show hype +25%",
				Progress = 1,
				Target = 1,
				StatusRu = "LIVE ШОУ",
				StatusEn = "LIVE SHOW",
				ActionTab = "Home",
				Price = nil,
				Ready = true,
				CelebId = profile.ActiveStageCeleb,
			}
		end
		return {
			Id = "first_concert",
			TitleRu = "Начни шоу у пульта",
			TitleEn = "Start at the stage desk",
			SubRu = "Подойди к пульту или запусти шоу здесь",
			SubEn = "Go to the desk or start here",
			Progress = 0,
			Target = 1,
			StatusRu = "Готово!",
			StatusEn = "Ready!",
			ActionTab = "Home",
			Price = nil,
			Ready = true,
			CelebId = profile.ActiveStageCeleb,
		}
	end

	if
		player:GetAttribute("FirstShowAtBooth") == true
		and profile.RegisterCash >= 1
		and not (isInConcertFn and isInConcertFn(player))
	then
		return {
			Id = "collect_show",
			TitleRu = "Касса у входа",
			TitleEn = "Entrance till",
			SubRu = "Подойди к кассе за выручкой",
			SubEn = "Walk to the till to collect",
			Progress = 0,
			Target = 1,
			StatusRu = "К выдаче $" .. math.floor(profile.RegisterCash),
			StatusEn = "Available $" .. math.floor(profile.RegisterCash),
			ActionTab = "Home",
			Ready = true,
		}
	end
	-- Шаг 4: улучши Сцену до Lv.2 ИЛИ отправь артиста в Студию
	local hasStudio = false
	for _, owned in profile.OwnedCelebs do
		if owned.State == "Studio" or (owned.TracksReleased or 0) > 0 then
			hasStudio = true
			break
		end
	end
	if (profile.Upgrades.Stage or 1) < 2 and not hasStudio then
		local stageDef = UpgradeConfig.ById.Stage
		local stagePrice = stageDef.Prices[2] or 250
		return {
			Id = "upgrade_or_studio",
			TitleRu = "Расширь двор или запиши трек",
			TitleEn = "Expand or record a track",
			SubRu = "Сцена Lv.2 откроет больше места и студию",
			SubEn = "Stage Lv.2 opens more space and studio",
			Progress = 0,
			Target = 1,
			StatusRu = "Прогресс",
			StatusEn = "Next step",
			ActionTab = "Venue",
			Price = stagePrice,
			Ready = profile.Cash >= stagePrice,
			CelebId = nil,
		}
	end

	-- Шаг 5+: подписываем следующего артиста по прогрессии
	for _, celeb in CelebConfig.List do
		if not profile.OwnedCelebs[celeb.Id] then
			local total = 1
			local met = if profile.ManagerLevel >= celeb.Requirements.ManagerLevel then 1 else 0
			for _, uid in UpgradeConfig.Order do
				local req = (celeb.Requirements :: any)[uid]
				if req then
					total += 1
					if (profile.Upgrades[uid] or 0) >= req then
						met += 1
					end
				end
			end
			local allMet = met >= total
			local canSign = allMet and profile.Cash >= celeb.ContractPrice
			local labelName = if celeb.Id == "gloom_lord"
				then "Мрачного Лорда"
				elseif celeb.Id == "igor_kryp" then "Игоря Крипа"
				else celeb.Id
			if celeb.Id == "crazy_k1d" then
				labelName = "CrazyK1d"
			elseif celeb.Id == "bratan" then
				labelName = "BRATAN"
			end
			local enName = if celeb.Id == "gloom_lord"
				then "Gloom Lord"
				elseif celeb.Id == "igor_kryp" then "Igor Kryp"
				elseif celeb.Id == "crazy_k1d" then "CrazyK1d"
				else "BRATAN"
			return {
				Id = "sign_" .. celeb.Id,
				TitleRu = "Подпиши " .. labelName,
				TitleEn = "Sign " .. enName,
				SubRu = string.format("Условия: %d / %d", met, total),
				SubEn = string.format("Reqs: %d / %d", met, total),
				Progress = met,
				Target = total,
				StatusRu = if canSign
					then "Готово к найму"
					else string.format("%d/%d", met, total),
				StatusEn = if canSign then "Ready to sign" else string.format("%d/%d", met, total),
				ActionTab = "Artists",
				Price = celeb.ContractPrice,
				Ready = canSign,
				CelebId = celeb.Id,
			}
		end
	end

	return {
		Id = "all_done",
		TitleRu = "Топ-лейбл собран!",
		TitleEn = "Top label built!",
		SubRu = "Качай уровни, треки и новые концерты",
		SubEn = "Level up, drop tracks & run shows",
		Progress = 5,
		Target = 5,
		StatusRu = "MAX",
		StatusEn = "MAX",
		ActionTab = "Career",
		Price = nil,
		Ready = false,
		CelebId = nil,
	}
end

return QuestService
