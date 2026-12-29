--!strict

-- Безопасная подгрузка ручных моделей из ReplicatedStorage/CustomAssets.
-- Если модели нет — возвращается nil и используется качественная процедурная сборка.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetHelper = {}

function AssetHelper.TryCloneCustomAsset(
	assetName: string,
	groundCF: CFrame,
	parent: Instance
): Model?
	local folder = ReplicatedStorage:FindFirstChild("CustomAssets")
	if not folder then
		return nil
	end
	local src = folder:FindFirstChild(assetName)
	if not src then
		return nil
	end

	local wrapper: Model
	if src:IsA("Model") then
		wrapper = src:Clone()
	elseif src:IsA("BasePart") then
		wrapper = Instance.new("Model")
		wrapper.Name = assetName
		local p = src:Clone()
		p.Parent = wrapper
		wrapper.PrimaryPart = p
	else
		return nil
	end

	-- Срезаем любые сторонние скрипты ради безопасности (защита от бэкдоров из Toolbox)
	for _, d in wrapper:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			d.Shadows = false
		end
	end

	-- Ставим нижнюю грань модели ровно на groundCF (Y = 0 относительно площадки)
	local cf, sz = wrapper:GetBoundingBox()
	local pivot = wrapper:GetPivot()
	local bottomOffset = pivot.Position.Y - (cf.Position.Y - sz.Y * 0.5)
	wrapper:PivotTo(groundCF * CFrame.new(0, bottomOffset, 0))
	wrapper.Parent = parent
	return wrapper
end

return AssetHelper
