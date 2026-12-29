--!strict
local Layout = {}

function Layout.resolve(width: number, height: number, touch: boolean)
	width = if width > 0 then width else 1024
	local mobile = touch or width < 880
	local scale = if mobile then math.clamp((width - 32) / 800, 0.51, 0.92) else 1
	local top = if mobile and width < 560 then 44 else 12
	local gap = if touch then 120 else 18
	local tabletWidth = if mobile then math.clamp(width - gap - 112, 96, 156) else 208
	return { Mobile = mobile, Scale = scale, Top = top, TabletGap = gap, TabletWidth = tabletWidth }
end
return Layout
