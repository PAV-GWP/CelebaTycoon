--!strict

export type ColorPresetDef = {
	read Id: string,
	read Color: { read number }, -- RGB 0..255 (сериализуемо и работает вне Roblox в Lune)
	read RequiresVip: boolean,
}

export type ThemeDef = {
	read Id: string,
	read RequiredLevel: number,
}

local COLOR_PRESETS: { [string]: ColorPresetDef } = {
	Red = table.freeze({ Id = "Red", Color = table.freeze({ 235, 64, 52 }), RequiresVip = false }),
	Blue = table.freeze({
		Id = "Blue",
		Color = table.freeze({ 52, 149, 235 }),
		RequiresVip = false,
	}),
	Purple = table.freeze({
		Id = "Purple",
		Color = table.freeze({ 155, 89, 255 }),
		RequiresVip = false,
	}),
	Lime = table.freeze({
		Id = "Lime",
		Color = table.freeze({ 88, 224, 110 }),
		RequiresVip = false,
	}),
	Orange = table.freeze({
		Id = "Orange",
		Color = table.freeze({ 255, 152, 48 }),
		RequiresVip = false,
	}),
	Pink = table.freeze({
		Id = "Pink",
		Color = table.freeze({ 255, 102, 196 }),
		RequiresVip = false,
	}),
	Gold = table.freeze({ Id = "Gold", Color = table.freeze({ 255, 204, 51 }), RequiresVip = true }),
}

local THEMES: { [string]: ThemeDef } = {
	street = table.freeze({ Id = "street", RequiredLevel = 1 }),
	pop_fest = table.freeze({ Id = "pop_fest", RequiredLevel = 5 }),
	premium = table.freeze({ Id = "premium", RequiredLevel = 8 }),
}

local CustomizationConfig = {
	DefaultColorPreset = "Purple",
	DefaultThemeId = "street",
	ColorPresets = table.freeze(COLOR_PRESETS),
	Themes = table.freeze(THEMES),
}

return table.freeze(CustomizationConfig)
