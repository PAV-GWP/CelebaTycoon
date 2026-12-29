--!strict
local Route = {}
local halfPi = math.pi * 0.5
export type Segment = { Number: number, Length: number, Cx: number, Cz: number, Angle: number? }
export type Loop = { Total: number, Segments: { Segment }, A: number, B: number, R: number }
function Route.make(a: number, b: number, r: number): Loop
	assert(a > r and b > r and r > 0)
	local segments: { Segment } = {
		{ Number = 1, Length = 2 * (a - r), Cx = -a + r, Cz = -b },
		{ Number = 2, Length = r * halfPi, Cx = a - r, Cz = -b + r, Angle = -halfPi },
		{ Number = 3, Length = 2 * (b - r), Cx = a, Cz = -b + r },
		{ Number = 4, Length = r * halfPi, Cx = a - r, Cz = b - r, Angle = 0 },
		{ Number = 5, Length = 2 * (a - r), Cx = a - r, Cz = b },
		{ Number = 6, Length = r * halfPi, Cx = -a + r, Cz = b - r, Angle = halfPi },
		{ Number = 7, Length = 2 * (b - r), Cx = -a, Cz = b - r },
		{ Number = 8, Length = r * halfPi, Cx = -a + r, Cz = -b + r, Angle = math.pi },
	}
	local total = 0
	for _, s in segments do
		total += s.Length
	end
	return { A = a, B = b, R = r, Segments = segments, Total = total }
end
function Route.sample(route: Loop, distance: number): (number, number, number, number)
	local d = distance % route.Total
	for _, s in route.Segments do
		if d < s.Length then
			if s.Angle ~= nil then
				local angle = s.Angle + d / route.R
				local co, si = math.cos(angle), math.sin(angle)
				return s.Cx + co * route.R, s.Cz + si * route.R, -si, co
			elseif s.Number == 1 then
				return s.Cx + d, s.Cz, 1, 0
			elseif s.Number == 3 then
				return s.Cx, s.Cz + d, 0, 1
			elseif s.Number == 5 then
				return s.Cx - d, s.Cz, -1, 0
			else
				return s.Cx, s.Cz - d, 0, -1
			end
		end
		d -= s.Length
	end
	return -route.A + route.R, -route.B, 1, 0
end
return Route
