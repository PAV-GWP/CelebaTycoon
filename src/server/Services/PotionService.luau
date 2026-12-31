--!strict
local P: any = {}
local keys = { Speed = "Speed", Cash2x = "Cash", Streams2x = "Streams", MegaAll2x = "All" }
function P.Add(p: any, k: string)
	assert(keys[k], "Invalid potion")
	p.Potions[k] += 1
end
function P.Sync(pl: Player, p: any)
	local total = 0
	for k, n in p.Potions do
		total += n
		pl:SetAttribute("Bag" .. k, n)
	end
	pl:SetAttribute("PotionCount", total)
	pl:SetAttribute("SpinCredits", p.SpinCredits)
end
function P.Drink(pl: Player, p: any, k: any): (boolean, string)
	if type(k) ~= "string" or not keys[k] then
		return false, "Неизвестное зелье"
	end
	if (k == "Speed" or k == "MegaAll2x") and pl:GetAttribute("ObbyRunning") then
		return false, if p.Settings and p.Settings.Language == "EN"
			then "Speed boosts are disabled during the run. Potion kept."
			else "Ускорение отключено до конца забега. Зелье сохранено."
	end
	if p.Potions[k] < 1 then
		return false, "Зелье закончилось"
	end
	local now = os.time()
	local prev = math.max(p.Boosts.Streams, p.Boosts.All, now)
	p.Potions[k] -= 1
	if k == "Speed" then
		p.SpeedBoostUntil = math.max(now, p.SpeedBoostUntil) + 1200
	else
		local b = keys[k]
		p.Boosts[b] = math.max(now, p.Boosts[b]) + (if b == "All" then 1800 else 1200)
	end
	local expiry = math.max(p.Boosts.Streams, p.Boosts.All, now)
	if expiry > prev then
		for _, a in p.OwnedCelebs do
			if a.State == "Studio" and a.StudioFinishTime and a.StudioFinishTime > prev then
				local left = a.StudioFinishTime - prev
				a.StudioFinishTime -= math.min(math.floor(left / 2), expiry - prev)
			end
		end
	end
	local torso = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
	if torso then
		local tint =
			Color3.fromHex(({ Speed = "45EFFF", Cash2x = "38FF91", Streams2x = "DE69FF", MegaAll2x = "FFCC34" })[k])
		local chime = Instance.new("Sound")
		chime.SoundId = "rbxassetid://9116395089"
		chime.Volume = 0.45
		chime.Parent = torso
		chime:Play()
		game.Debris:AddItem(chime, 3)
		for i = 1, 16 do
			local a = math.pi * i / 8
			local at = Instance.new("Attachment")
			at.Position = Vector3.new(2 * math.cos(a), -2, 2 * math.sin(a))
			at.Parent = torso
			local e = Instance.new("ParticleEmitter")
			e.Rate = 0
			e.LightEmission = 0.85
			e.Color = ColorSequence.new(tint)
			e.Size = NumberSequence.new(0.68, 0)
			e.Lifetime = NumberRange.new(1, 1.5)
			e.Speed = NumberRange.new(1.7, 4.2)
			e.Parent = at
			e:Emit(4)
			game.Debris:AddItem(at, 1.6)
		end
	end
	return true, "Эффект активирован!"
end
return P
