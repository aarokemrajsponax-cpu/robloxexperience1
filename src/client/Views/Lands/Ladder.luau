--!strict
-- The dimensions: what the rarest pets of all go on through once they're out of the top of everything else, half a
-- second of each. Nothing but lines of light on black, each in the next colour along, and each made out of the one
-- before it: a point, drawn out into a line, drawn out into a flat shape, and so on up to what nobody can draw.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local R = require(script.Parent.Parent.RealmKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT = R.LIT
local WHITE = rgb(255, 255, 255)
local BLACK = Color3.new(0, 0, 0)
local PI = math.pi
local UP = 75 -- how far up it all is
local FLAT = A(PI / 2, 0, 0)

local Ladder: { [string]: R.Realm } = {}

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return 1 - (1 - k) ^ 3
end
-- A place as whoever's looking sees it: `x` to their right, `y` up from the middle of the screen, `z` away from
-- them; its front (+Z) towards them.
local function face(s: R.Scene, x: number, y: number, z: number): CFrame
	return s.base * CF(-x, UP + y, z) * A(0, PI, 0)
end

-- A line of light, from `a` to `b` (both from `at`).
local function line(on: Instance, at: CFrame, a: Vector3, b: Vector3, thick: number, colour: Color3): Part
	local d = b - a
	local up = d.Unit
	local side = if math.abs(up.Z) > 0.99 then V(1, 0, 0) else V(0, 0, 1)
	local right = up:Cross(side).Unit
	return Kit.block(on, "Line", V(thick, d.Magnitude + thick * 0.8, thick), at * CFrame.fromMatrix((a + b) / 2, right, up, right:Cross(up)), colour, LIT)
end
-- Lines through all of `dots` (x, y, x, y ...), `big` times the size.
local function draw(on: Instance, at: CFrame, dots: { number }, big: number, thick: number, colour: Color3, shut: boolean?)
	local n = #dots // 2
	for k = 1, if shut then n else n - 1 do
		local j = k % n + 1
		line(on, at, V(dots[k * 2 - 1], dots[k * 2], 0) * big, V(dots[j * 2 - 1], dots[j * 2], 0) * big, thick, colour)
	end
end
-- A circle drawn in one line: a plate of light with a black one just in front of it.
local function circle(on: Instance, at: CFrame, across: number, thick: number, colour: Color3)
	Kit.cylinder(on, "Circle", across, 0.4, at * FLAT, colour, LIT)
	Kit.cylinder(on, "Dark", across - thick * 2, 0.4, at * CF(0, 0, 0.3) * FLAT, BLACK, LIT)
end

-- Somebody, in outline, as Roblox makes people: about nine high, standing on `at`. `lift`: how far up their arms
-- are (0 down by their sides, 1 straight up).
local function somebody(on: Instance, at: CFrame, big: number, thick: number, colour: Color3, lift: number?)
	circle(on, at * CF(0, 8 * big, 0), 2.9 * big, thick, colour)
	draw(on, at, { -1.3, 6.1, 1.3, 6.1, 1.3, 3, -1.3, 3 }, big, thick, colour, true)
	for side = -1, 1, 2 do
		draw(on, at, { side * 1.3, 3, side * 1.3, 0, side * 0.2, 0, side * 0.2, 3 }, big, thick, colour)
		local arm = at * CF(side * 1.9 * big, 5.8 * big, 0) * A(0, 0, side * (0.16 + (lift or 0) * 2.5))
		draw(on, arm, { -0.5, 0.2, -0.5, -3, 0.5, -3, 0.5, 0.2 }, big, thick, colour, true)
	end
end

-- Most of them are looked at from straight in front, a long way off, and closer and closer: the cocoon's put away
-- behind, unless it's in the drawing.
local function hidden(_s: R.Scene, _t: number, _now: number): CFrame
	return CF(0, UP, -260)
end
-- (`far`: how near it gets; `tall`: how far over it whoever's looking is; `lift`: how much higher up the screen the
-- drawing is, clear of what's written along the bottom.)
local function still(far: number?, tall: number?, lift: number?): (s: R.Scene, t: number, now: number, cocoon: Vector3) -> (Vector3, Vector3)
	local near, high, mid = far or 68, tall or 0, UP - 4 - (lift or 0)
	return function(_s, t, _now, _cocoon)
		-- (In a rush, and then hardly at all.)
		return V(0, mid + high, -(near + 40 * (1 - ease(t * 1.6)) - 5 * t)), V(0, mid, 0)
	end
end
local function rung(name: string, colour: Color3, build: (s: R.Scene, colour: Color3) -> ()): R.Realm
	return {
		name = name,
		sky = { top = BLACK, mid = BLACK, low = BLACK },
		light = R.light(rgb(90, 90, 100), WHITE, { bright = 1.4, contrast = 0.2 }),
		skin = { wrap = BLACK, edge = BLACK, glow = colour },
		lines = colour,
		shot = "front",
		build = function(s)
			build(s, colour)
		end,
		path = hidden,
		view = still(),
	}
end

Ladder.D0 = rung("0D: A POINT", WHITE, function(s, _colour)
	local at = face(s, 0, 0, 0)
	Kit.ball(s.home, "Point", 5, at, WHITE, LIT)
	for k = 1, 3 do
		Kit.ball(s.home, "Glow", 5 + k * 3, at, rgb(120, 170, 255), { material = Enum.Material.Neon, shadow = false, fade = 0.7 + k * 0.07 })
	end
end)

Ladder.D1 = rung("1D: A LINE", rgb(40, 110, 255), function(s, colour)
	local at = face(s, 0, 0, 0)
	s.things.line = line(s.home, at, V(-90, 0, 0), V(90, 0, 0), 2.6, rgb(0, 56, 255))
	s.things.core = line(s.home, at, V(-90, 0, 1.4), V(90, 0, 1.4), 0.5, WHITE)
	s.things.ends = {}
	for k = 1, 2 do
		s.things.ends[k] = Kit.ball(s.home, "End", 5, at, WHITE, LIT)
	end
end)
Ladder.D1.step = function(s, t, _now)
	-- (The point, pulled out both ways.)
	local long = 6 + 116 * ease(t / 0.6)
	s.things.line.Size = V(2.6, long, 2.6)
	s.things.core.Size = V(0.5, long, 0.5)
	for k, p in s.things.ends do
		p.CFrame = face(s, (if k == 1 then -1 else 1) * long / 2, 0, 0)
	end
end

-- (A cocoon, as it's drawn: round it once.)
local EGG = { 0, 1.24, 0.34, 1.02, 0.62, 0.52, 0.76, 0.1, 0.74, -0.34, 0.52, -0.74, 0.2, -0.95, -0.2, -0.95, -0.52, -0.74, -0.74, -0.34, -0.76, 0.1, -0.62, 0.52, -0.34, 1.02 }
Ladder.D2 = rung("2D: FLAT", rgb(0, 190, 255), function(s, colour)
	R.turning(s, face(s, 0, -2, 0) * A(-0.98, 0, 0.3), { sway = V(0, 0, 0.16), rate = 0.8 }, function(on, at)
		draw(on, at, { -34, -34, 34, -34, 34, 34, -34, 34 }, 1, 0.9, rgb(0, 90, 200), true)
		for k = -2, 2 do
			line(on, at, V(k * 11.3, -34, 0), V(k * 11.3, 34, 0), 0.3, rgb(0, 50, 140))
			line(on, at, V(-34, k * 11.3, 0), V(34, k * 11.3, 0), 0.3, rgb(0, 50, 140))
		end
		draw(on, at * CF(0, 0, 0.4), EGG, 27, 1.7, colour, true)
		draw(on, at * CF(0, 0, 0.4), { -0.74, 0.16, -0.5, 0.32, -0.25, 0.08, 0, 0.32, 0.25, 0.08, 0.5, 0.32, 0.74, 0.16 }, 27, 1.2, WHITE)
		draw(on, at * CF(0, 0, 0.4), { -0.72, -0.4, -0.5, -0.24, -0.25, -0.48, 0, -0.24, 0.25, -0.48, 0.5, -0.24, 0.72, -0.4 }, 27, 1.2, WHITE)
	end)
end)
Ladder.D2.view = still(70, 0, 9)

-- (And there's you, all the way round, with your arms up.)
Ladder.D3 = rung("3D: YOU", rgb(50, 110, 255), function(s, colour)
	R.turning(s, face(s, 0, -27, 0) * A(0, 0.55, 0), { sway = V(0, 0.3, 0), rate = 0.9 }, function(on, at)
		local pale, deep = rgb(190, 226, 255), rgb(0, 12, 84)
		-- (Full of a deeper light, so nothing's seen through it but the edges that are nearest.)
		local function box(cf: CFrame, size: Vector3)
			local h = size / 2
			Kit.block(on, "Full", size, cf, deep, LIT)
			draw(on, cf * CF(0, 0, h.Z), { -h.X, -h.Y, h.X, -h.Y, h.X, h.Y, -h.X, h.Y }, 1, 1, pale, true)
			for x = -1, 1, 2 do
				line(on, cf, V(x * h.X, h.Y, -h.Z), V(x * h.X, h.Y, h.Z), 0.8, colour)
			end
			line(on, cf, V(-h.X, h.Y, -h.Z), V(h.X, h.Y, -h.Z), 0.8, colour)
		end
		box(at * CF(0, 32, 0), V(9, 9, 9))
		box(at * CF(0, 19.5, 0), V(14, 14, 7))
		for side = -1, 1, 2 do
			box(at * CF(side * 3.6, 6, 0), V(6, 12, 6))
			box(at * CF(side * 13.4, 29.5, 0) * A(0, 0, -side * 0.62), V(5.4, 15, 5.4))
		end
	end)
	for k = 1, 2 do
		Kit.cylinder(s.home, "Ring", 22 + k * 20, 0.5, face(s, 0, -26.8 - k, 0), colour, LIT)
		Kit.cylinder(s.home, "Dark", 20.4 + k * 20, 0.5, face(s, 0, -26.5 - k, 0), BLACK, LIT)
	end
end)
Ladder.D3.view = still(68, 12, 11)

-- (Little, grown, and old with a stick.)
Ladder.D4 = rung("4D: TIME", rgb(30, 220, 90), function(s, colour)
	somebody(s.home, face(s, -38, -22, 0), 2.2, 0.9, colour)
	somebody(s.home, face(s, 0, -22, 0), 4.2, 1.1, colour)
	local old = face(s, 37, -22, 0) * A(0, 0, -0.16)
	somebody(s.home, old, 3.3, 0.9, colour)
	-- (A balloon for one of them; a stick and a beard for the other.)
	circle(s.home, face(s, -48, 12, 0), 10, 0.9, WHITE)
	draw(s.home, face(s, -48, 7, 0), { 0, 0, 1, -8, 4.6, -18 }, 1, 0.6, WHITE)
	draw(s.home, face(s, 52, -22, 1), { 0, 0, 0.6, 14, -1.4, 16, -3.6, 14.6 }, 1, 1, WHITE)
	draw(s.home, old * CF(0, 26.4, 1.4), { -4.4, 0, -3.4, -6, 0, -12.5, 3.4, -6, 4.4, 0 }, 1, 1, WHITE)
	for k = 1, 2 do
		local at = face(s, if k == 1 then -20 else 19, -2, 0)
		draw(s.home, at, { -5, 0, 5, 0 }, 1, 1.3, WHITE)
		draw(s.home, at, { 1.6, 3.4, 5, 0, 1.6, -3.4 }, 1, 1.3, WHITE)
	end
end)

-- (Whichever way you go.)
Ladder.D5 = rung("5D: CHOICE", rgb(150, 235, 20), function(s, colour)
	somebody(s.home, face(s, 0, -26, -4), 2.7, 1, WHITE)
	for side = -1, 1, 2 do
		for k = 1, 5 do
			local u = (k - 0.4) / 5
			-- (Arrows, bending away and up.)
			local x, y = side * (9 + 34 * u ^ 0.85), -14 + 25 * u ^ 1.6
			local turn = -side * (1.3 - u * 0.75)
			draw(s.home, face(s, x, y, u * 10) * A(0, 0, turn), { -4.6, -3, 0, 2.4, 4.6, -3 }, 0.85 + u * 0.4, 1.5, colour:Lerp(rgb(60, 130, 0), if side < 0 then 0 else 0.35))
		end
		local door = face(s, side * 48, 7, 12)
		draw(s.home, door, { -8.5, 0, -8.5, 23, 8.5, 23, 8.5, 0 }, 1, 1.5, if side < 0 then WHITE else colour, true)
		Kit.ball(s.home, "Knob", 2.6, door * CF(5, 10, 0.6), colour, LIT)
	end
end)

-- (A king, somebody in a rocket, a star.)
Ladder.D6 = rung("6D: OTHER LIVES", rgb(255, 214, 0), function(s, colour)
	somebody(s.home, face(s, 0, -28, 0), 2.6, 0.9, WHITE)
	local at = { face(s, -38, -4, 0), face(s, 38, -4, 0), face(s, 0, 12.5, 0) }
	for k, cf in at do
		circle(s.home, cf, if k == 3 then 25 else 32, 1.2, colour)
	end
	draw(s.home, at[1] * CF(0, 0, 1), { -8, -6, -9, 5, -4, 0, 0, 8, 4, 0, 9, 5, 8, -6 }, 1, 1.1, colour, true)
	draw(s.home, at[2] * CF(0, 0, 1) * A(0, 0, -0.5), { -3.4, -6, -3.4, 4, 0, 10, 3.4, 4, 3.4, -6 }, 1, 1, colour, true)
	draw(s.home, at[2] * CF(0, 0, 1) * A(0, 0, -0.5), { -3.4, -1, -7, -8, -3.4, -6 }, 1, 1, colour)
	draw(s.home, at[2] * CF(0, 0, 1) * A(0, 0, -0.5), { 3.4, -1, 7, -8, 3.4, -6 }, 1, 1, colour)
	local star = {}
	for k = 0, 9 do
		local far = if k % 2 == 0 then 8.6 else 3.6
		table.insert(star, math.sin(k / 10 * PI * 2) * far)
		table.insert(star, math.cos(k / 10 * PI * 2) * far)
	end
	draw(s.home, at[3] * CF(0, 0, 1), star, 1, 1, colour, true)
end)
Ladder.D6.view = still(68, 0, 2)

Ladder.D7 = rung("7D: OTHER WORLDS", rgb(255, 130, 0), function(s, colour)
	local deep, pale = rgb(240, 60, 0), rgb(255, 190, 70)
	-- (Each a black ball in front of a bright plate, so there's an edge all round and more of it on one side; and plates
	-- right through it, a hair wider than it is, are the lines on it.)
	for k, x in { { -32, 3, 8, 36, 3 }, { 30, -8, 0, 28, 2 }, { 9, 20, 40, 18, 1 }, { -4, -23, -6, 11, 0 }, { 56, 17, 30, 19, 1 }, { -70, -18, 30, 20, 1 } } do
		local at, big = face(s, x[1], x[2], x[3]), x[4]
		local shade = if k % 2 == 0 then deep else colour
		local ball = big * 0.9
		local mid = at * CF(big * 0.034, big * 0.022, 0)
		Kit.cylinder(s.home, "World", big, 0.4, at * FLAT, shade, LIT)
		Kit.ball(s.home, "Dark", ball, mid, BLACK, LIT)
		mid = mid * A(0.42, 0, if k % 2 == 0 then -0.4 else 0.35)
		for n = 1, x[5] do
			local y = (n - (x[5] + 1) / 2) * 0.27
			Kit.cylinder(s.home, "Stripe", ball * math.sqrt(1 - 4 * y * y) + 0.5, big * 0.03, mid * CF(0, y * ball, 0), shade, LIT)
		end
		if k <= 2 then
			R.turning(s, mid, { spin = V(0, 1, 0) }, function(on, cf)
				Kit.ring(on, "Belt", big * 1.7, 1.2, 0.8, cf, { pale }, 24, LIT)
			end)
		end
	end
end)

Ladder.D8 = rung("8D: LAYERS", rgb(255, 84, 0), function(s, _colour)
	for k = 1, 7 do
		local at = face(s, 0, (k - 4) * 9, 0) * A(0, PI / 4, 0) * FLAT
		local shade = rgb(230, 20, 0):Lerp(rgb(255, 170, 0), (k - 1) / 6)
		draw(s.home, at, { -25, -25, 25, -25, 25, 25, -25, 25 }, 1, 1.1, shade, true)
		Kit.block(s.home, "Sheet", V(50, 50, 0.3), at, shade, { material = Enum.Material.Neon, shadow = false, fade = 0.88 })
	end
	s.things.way = Kit.block(s.home, "Way", V(1.6, 10, 1.6), face(s, 0, -60, 0), WHITE, LIT)
end)
Ladder.D8.skin = { wrap = rgb(255, 220, 150), edge = rgb(255, 150, 40), glow = WHITE, material = Enum.Material.Neon }
Ladder.D8.path = function(_s, t, now)
	return CF(0, UP - 30 + 74 * t, 0) * A(0, now * 6, 0)
end
Ladder.D8.step = function(s, t, _now)
	-- (Where it's been.)
	local long = 30 + 74 * t
	s.things.way.Size = V(1.6, long, 1.6)
	s.things.way.CFrame = face(s, 0, -60 + long / 2, 0)
end
Ladder.D8.view = still(76, 50, 6)

-- (Twenty sides; and the wind it's in.)
Ladder.D9 = rung("9D: EVERY ENDING", rgb(236, 0, 22), function(s, colour)
	R.turning(s, face(s, 0, 0, 0) * A(0.3, 0, 0.2), { spin = V(0.5, 2.2, 0) }, function(on, at)
		local g, dots = (1 + math.sqrt(5)) / 2, {} :: { Vector3 }
		for a = -1, 1, 2 do
			for b = -1, 1, 2 do
				table.insert(dots, V(0, a, b * g))
				table.insert(dots, V(a, b * g, 0))
				table.insert(dots, V(a * g, 0, b))
			end
		end
		for j = 1, 12 do
			Kit.ball(on, "Corner", 3.4, at * CF(dots[j] * 13), rgb(255, 150, 130), LIT)
			for k = j + 1, 12 do
				if (dots[j] - dots[k]).Magnitude < 2.1 then
					line(on, at, dots[j] * 13, dots[k] * 13, 1.1, colour)
				end
			end
		end
	end)
	for arm = 1, 4 do
		R.turning(s, face(s, 0, 0, 10) * A(-1.02, 0, 0), { spin = V(0, 0, -2.6) }, function(on, at)
			local was: Vector3? = nil
			for k = 0, 7 do
				local turn, far = arm / 4 * PI * 2 + k * 0.3, 32 + k * 6.5
				local dot = V(math.cos(turn) * far, math.sin(turn) * far, 0)
				if was then
					line(on, at, was, dot, 2 - k * 0.2, colour:Lerp(rgb(255, 90, 0), k / 9))
				end
				was = dot
			end
		end)
	end
end)

Ladder.D10 = rung("10D: EVERYTHING", rgb(255, 20, 190), function(s, colour)
	for k, x in { { 0, 1, 0, 42 }, { -41, 10, 10, 30 }, { 41, 12, 14, 28 }, { -34, -20, 0, 21 }, { 37, -19, 2, 24 }, { 78, -6, 34, 24 } } do
		local at = face(s, x[1], x[2], x[3])
		circle(s.home, at, x[4], if k == 1 then 1.2 else 0.9, colour)
		-- (A bit of shine on it.)
		Kit.egg(s.home, "Shine", V(x[4] * 0.2, x[4] * 0.06, 0.5), at * CF(-x[4] * 0.27, x[4] * 0.33, 0.8) * A(0, 0, 0.7), WHITE, LIT)
		R.turning(s, at * CF(0, 0, x[4] * 0.24) * A(-0.75, 0.25 * (k % 3 - 1), 0), { spin = V(0, 0, 3 + k * 0.2) }, function(on, cf)
			local big = x[4] * 0.34
			Kit.ball(on, "Heart", big * 0.34, cf, WHITE, LIT)
			local arms, pieces = if k == 1 then 3 else 2, if k == 1 then 5 else 4
			for arm = 1, arms do
				local was: Vector3? = nil
				for n = 0, pieces do
					local turn, far = arm / arms * PI * 2 + n * 0.62, big * (0.14 + 0.86 * n / pieces)
					local dot = V(math.cos(turn) * far, math.sin(turn) * far, 0)
					if was then
						line(on, cf, was, dot, big * (0.15 - 0.02 * n), rgb(255, 170, 255):Lerp(rgb(150, 40, 255), n / pieces))
					end
					was = dot
				end
			end
		end)
	end
end)

Ladder.D11 = rung("11D: ???", rgb(200, 150, 255), function(s, _colour)
	s.things.rays = {}
	local at = face(s, 0, 0, 0)
	for k = 1, 54 do
		-- (Evenly all over a ball.)
		local y = 1 - (k - 0.5) / 54 * 2
		local round = k * 2.39996
		local out = V(math.cos(round) * math.sqrt(1 - y * y), y, math.sin(round) * math.sqrt(1 - y * y))
		local p = line(s.home, at, out * 10, out * 40, 1, ({ rgb(140, 40, 255), rgb(30, 90, 255), rgb(190, 130, 255) })[k % 3 + 1])
		s.things.rays[k] = { p = p, out = out, turn = p.CFrame.Rotation }
	end
	s.things.heart = Kit.ball(s.home, "Heart", 17, at, WHITE, LIT)
end)
Ladder.D11.step = function(s, t, now)
	local at = face(s, 0, 0, 0)
	s.things.heart.Size = V(1, 1, 1) * (15 + 16 * t * t + math.sin(now * 30))
	for k, x in s.things.rays do
		local long = (18 + k * 7 % 5 * 9) * ease(t * 2.2 + 0.1) + 3 * math.sin(now * 20 + k)
		x.p.Size = V(1, long, 1)
		x.p.CFrame = x.turn + (at * (x.out * (8 + long / 2)))
	end
end

return Ladder
