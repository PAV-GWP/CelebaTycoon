local Layout = require("../../src/shared/Systems/HudLayout")
for _, size in { { 320, 711 }, { 360, 800 }, { 390, 867 }, { 800, 360 }, { 932, 420 } } do
	local w, h = size[1], size[2]
	local l = Layout.resolve(w, h, true)
	assert(l.Mobile and l.TabletGap == 120)
	assert(w - l.TabletGap - l.TabletWidth > 0)
	assert(24 + (238 + 232) * l.Scale <= w)
	assert(l.Top + 122 * l.Scale < h * 0.5)
	if w < 560 then
		assert(l.Top > 8 + 46 * l.Scale)
	end
end
assert(not Layout.resolve(1280, 720, false).Mobile)
print("Safe horizontal bounds on five portrait/landscape mobile sizes")
