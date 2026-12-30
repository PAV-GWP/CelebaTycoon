--!strict

-- Единый источник правды для цели игрока (HUD справа сверху + виджет «Следующая цель» в планшете).
-- Полностью исключает рассинхрон между интерфейсами и тупики в первые 3 минуты.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CelebConfig = require(Shared.Config.CelebConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local EconomyMath=require(game.ReplicatedStorage.Shared.Math.EconomyMath)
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
			TitleRu = "Подготовь площадку",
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
		if not profile.ActiveStageCeleb or not profile.OwnedCelebs[profile.ActiveStageCeleb] then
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
				TitleRu = "Лови ноты!",
				TitleEn = "Catch the notes",
				SubRu = "Жми клавишу, когда нота на линии",
				SubEn = "Press the key as the note hits the line",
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
			TitleRu = "Запусти первый концерт",
			TitleEn = "Start your first concert",
			SubRu = "Планшет [F] → Шоу или нажми [C]",
			SubEn = "Tablet [F] → Show or press [C]",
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
		(player:GetAttribute("FirstShowAtBooth") == true or (profile.OnboardingStep==4 and profile.Cash<1))
		and profile.RegisterCash >= 1
		and not (isInConcertFn and isInConcertFn(player))
	then
		return {
			Id = "collect_show",
			TitleRu = "Забери выручку из кассы",
			TitleEn = "Collect the show takings",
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
	local status = UpgradeConfig.StageStatus(profile.Upgrades)
	local debut = profile.OwnedCelebs.twelve_twelve
	if debut and debut.TracksReleased==0 and (status.Count>0 or profile.Upgrades.Stage>1 or profile.OnboardingStep>=5) then
		local artist=profile.Music.Artists.twelve_twelve
		local track=artist and artist.Tracks[1]
		local ready=track and track.Status=="Ready"
		local busy=debut.State=="Studio"
		return {
			Id="release",
			TitleRu=if ready then "Выпусти первый хит!" elseif busy then "Хит записывается" else "Запиши первый хит",
			TitleEn=if ready then "Release your first hit" elseif busy then "Recording" else "Record your first hit",
			SubRu="Открой Спотикайф", SubEn="Open Spotikaif",
			Progress=if ready then 1 else 0, Target=1,
			StatusRu=if busy then "Идёт запись" else "Студия", StatusEn="Studio",
			ActionTab="Music", Ready=not busy,CelebId="twelve_twelve",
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
   if status.NextItem and not allMet then continue end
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
				TitleRu = "Подпиши " .. ((celeb :: any).NameRu or labelName),
				TitleEn = "Sign " .. ((celeb :: any).NameEn or enName),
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

	local item = status.NextItem
	if item then
		local stage = profile.Upgrades.Stage
		local price = UpgradeConfig.ById[item.Branch].Prices[item.Level]
		local ready = profile.Cash >= price
		local collect = not ready and profile.RegisterCash + profile.Cash >= price
		return {
			Id = if status.Complete then "stage_upgrade" else "stage_item",
			TitleRu = if status.Complete
				then "Улучши сцену до этапа " .. item.Level
				else "Этап " .. stage .. " · " .. item.DisplayName,
			TitleEn = if status.Complete
				then "Upgrade to stage " .. item.Level
				else "Stage " .. stage .. " · " .. item.NameEn,
			SubRu = if ready
				then "Планшет → Арена"
				elseif collect then "Забери деньги в кассе"
				else "Повтори шоу и забери выручку",
			SubEn = if ready
				then "Tablet → Venue"
				elseif collect then "Collect from the till"
				else "Play more shows and collect",
			Progress = status.Count,
			Target = status.Total,
			StatusRu = if ready
				then "Можно купить"
				else "Не хватает $" .. EconomyMath.formatNumber(price-profile.Cash),
			StatusEn = if ready then "Ready" else "Need $" .. EconomyMath.formatNumber(price-profile.Cash),
			ActionTab = "Venue",
			Price = price,
			Ready = ready,
		}
	end

	return {
		Id = "all_done",
		TitleRu = "Топ-лейбл собран!",
		TitleEn = "Top label built!",
		SubRu = "Качай уровни, треки и новые концерты",
		SubEn = "Level up, drop tracks & run shows",
		Progress = #CelebConfig.List,
		Target = #CelebConfig.List,
		StatusRu = "MAX",
		StatusEn = "MAX",
		ActionTab = "Codex",
		Price = nil,
		Ready = false,
		CelebId = nil,
	}
end

return QuestService
