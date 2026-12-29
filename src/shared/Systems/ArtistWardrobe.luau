--!strict
-- Recovered catalogue recipes from the team's original five R15 prototypes.
-- These are in-game fictional artist IDs; no real names or audio are added.
local Players = game:GetService("Players")

type Look = {
	hair: string,
	shirt: number,
	pants: number,
	hat: string?,
	waist: string?,
	face: string?,
	jacket: number?,
	lightSkin: boolean?,
	lightFabric: boolean?,
}

local LOOKS: { [string]: Look } = {
	twelve_twelve = {
		hair = "113701690323815",
		shirt = 8415319009,
		pants = 6051565823,
		hat = "101468061750527",
		waist = "92890793133757",
		lightFabric = true,
	},
	gloom_lord = {
		hair = "105478222759386",
		shirt = 0,
		pants = 9882508338,
		jacket = 76753284489749,
	},
	crazy_k1d = {
		hair = "78239503111136",
		shirt = 1715211693,
		pants = 398633812,
		face = "11486319750",
		lightSkin = true,
	},
	igor_kryp = { hair = "90693899828905", shirt = 0, pants = 8639706123, jacket = 134440920188931 },
	bratan = { hair = "14022927544", shirt = 0, pants = 398633812, jacket = 13366458116 },
}

local templates: { [string]: Model } = {}
local retryAfter: { [string]: number } = {}
local ArtistWardrobe = {}

function ArtistWardrobe.CreateDescription(celebId: string): HumanoidDescription?
	local look = LOOKS[celebId]
	if not look then
		return nil
	end
	local desc = Instance.new("HumanoidDescription")
	local skin = if look.lightSkin
		then Color3.fromRGB(235, 211, 197)
		else Color3.fromRGB(232, 208, 193)
	local fabric = if look.lightSkin
		then skin
		elseif look.lightFabric then Color3.fromRGB(243, 239, 231)
		else Color3.fromRGB(25, 25, 29)
	desc.HeadColor = skin
	desc.TorsoColor = fabric
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.LeftLegColor = fabric
	desc.RightLegColor = fabric
	desc.HairAccessory = look.hair
	desc.Shirt = look.shirt
	desc.Pants = look.pants
	desc.HatAccessory = look.hat or ""
	desc.WaistAccessory = look.waist or ""
	desc.FaceAccessory = look.face or ""
	if look.jacket then
		desc:SetAccessories({
			{
				AssetId = look.jacket,
				AccessoryType = Enum.AccessoryType.Jacket,
				IsLayered = true,
				Order = 1,
				Puffiness = 0,
			},
		}, false)
	end
	return desc
end

function ArtistWardrobe.Create(celebId: string): Model?
	local cached = templates[celebId]
	if cached then
		return cached:Clone()
	end
	if (retryAfter[celebId] or 0) > os.clock() then
		return nil
	end

	local ok, result = pcall(function(): Model?
		local desc = ArtistWardrobe.CreateDescription(celebId)
		if not desc then
			return nil
		end
		local model =
			Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
		desc:Destroy()
		return model
	end)
	if not ok or not result then
		retryAfter[celebId] = os.clock() + 60
		warn("[ArtistWardrobe] Catalogue request failed; using existing fallback for " .. celebId)
		return nil
	end
	-- Require real catalogue accessories, not a silently incomplete blank rig.
	local look = LOOKS[celebId]
	local count = 0
	for _, child in result:GetChildren() do
		if child:IsA("Accessory") then
			count += 1
		end
	end
	local expected = 1
		+ (if look.jacket then 1 else 0)
		+ (if look.hat then 1 else 0)
		+ (if look.waist then 1 else 0)
		+ (if look.face then 1 else 0)
	if count == 0 then
		result:Destroy()
		retryAfter[celebId] = os.clock() + 60
		warn("[ArtistWardrobe] Incomplete outfit; using existing fallback for " .. celebId)
		return nil
	end
	result:SetAttribute(
		"WardrobeSource",
		if count < expected then "CataloguePrototypePartial" else "CataloguePrototype"
	)
	if count < expected then
		warn("[ArtistWardrobe] Some catalogue accessories unavailable for " .. celebId)
	end
	-- Cache only complete originals; callers receive independent rigs.
	for _, child in result:GetDescendants() do
		if child:IsA("LuaSourceContainer") then
			child:Destroy()
		end
	end
	templates[celebId] = result
	return result:Clone()
end

return ArtistWardrobe
