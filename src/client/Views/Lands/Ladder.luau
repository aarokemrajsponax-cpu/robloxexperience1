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
local function still(y: number?, from: number?, to: number?): (s: R.Scene, t: number, now: number, cocoon: Vector3) -> (Vector3, Vector3)
	local a, b, high = from or 82, to or 66, y or 0
	return function(_s, t, _now, _cocoon)
		return V(0, UP + high, -(a + (b - a) * t)), V(0, UP + high * 0.4, 0)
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
	Kit.ball(s.home, "Glow", 8, at * CF(0, 0, -2), rgb(150, 190, 255), { material = Enum.Material.Neon, shadow = false, fade = 0.6 })
end)

Ladder.D1 = rung("1D: A LINE", rgb(40, 110, 255), function(s, colour)
	local at = face(s, 0, 0, 0)
	s.things.line = line(s.home, at, V(-90, 0, 0), V(90, 0, 0), 1.8, colour)
	s.things.core = line(s.home, at, V(-90, 0, 0.8), V(90, 0, 0.8), 0.7, WHITE)
	s.things.ends = {}
	for k = 1, 2 do
		s.things.ends[k] = Kit.ball(s.home, "End", 5, at, WHITE, LIT)
	end
end)
Ladder.D1.step = function(s, t, _now)
	-- (The point, pulled out both ways.)
	local long = 6 + 104 * ease(t / 0.5)
	s.things.line.Size = V(1.8, long, 1.8)
	s.things.core.Size = V(0.7, long, 0.7)
	for k, p in s.things.ends do
		p.CFrame = face(s, (if k == 1 then -1 else 1) * long / 2, 0, 0)
	end
end

-- (A cocoon, as it's drawn: round it once.)
local EGG = { 0, 1, 0.34, 0.86, 0.62, 0.52, 0.76, 0.1, 0.74, -0.34, 0.52, -0.74, 0.2, -0.95, -0.2, -0.95, -0.52, -0.74, -0.74, -0.34, -0.76, 0.1, -0.62, 0.52, -0.34, 0.86 }
Ladder.D2 = rung("2D: FLAT", rgb(0, 190, 255), function(s, colour)
	R.turning(s, face(s, 0, -4, 0) * A(-1.05, 0, 0), { spin = V(0, 0, 0.9) }, function(on, at)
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

-- (And there's you, all the way round, holding it up.)
Ladder.D3 = rung("3D: YOU", rgb(50, 110, 255), function(s, colour)
	R.turning(s, face(s, 0, -29, 0), { spin = V(0, 2.4, 0) }, function(on, at)
		local pale = rgb(150, 200, 255)
		local function box(cf: CFrame, size: Vector3)
			local h = size / 2
			for x = -1, 1, 2 do
				for z = -1, 1, 2 do
					line(on, cf, V(x * h.X, -h.Y, z * h.Z), V(x * h.X, h.Y, z * h.Z), 0.75, pale)
				end
			end
			for y = -1, 1, 2 do
				draw(on, cf * CF(0, y * h.Y, 0) * FLAT, { -h.X, -h.Z, h.X, -h.Z, h.X, h.Z, -h.X, h.Z }, 1, 0.75, pale, true)
			end
		end
		box(at * CF(0, 35, 0), V(9, 9, 9))
		box(at * CF(0, 22, 0), V(15, 15, 7.5))
		for side = -1, 1, 2 do
			box(at * CF(side * 3.9, 7, 0), V(6.6, 14, 6.6))
			box(at * CF(side * 12.6, 33, 0) * A(0, 0, -side * 0.35), V(5.6, 17, 5.6))
		end
	end)
	for k = 1, 2 do
		Kit.ring(s.home, "Ring", 18 + k * 20, 1.1, 1.1, face(s, 0, -28 - k * 3, 0), { colour }, 20, LIT)
	end
end)
Ladder.D3.view = still(8)

-- (Little, grown, and old with a stick.)
Ladder.D4 = rung("4D: TIME", rgb(30, 220, 90), function(s, colour)
	somebody(s.home, face(s, -36, -18, 0), 2.1, 0.9, colour)
	somebody(s.home, face(s, 0, -18, 0), 3.9, 1.1, colour)
	somebody(s.home, face(s, 36, -18, 0) * A(0, 0, -0.12), 3.1, 0.9, colour)
	draw(s.home, face(s, 46, -18, 1), { 0, 0, 0.6, 13, -1.2, 14.6, -3, 13.4 }, 1, 1, colour)
	-- (His beard.)
	draw(s.home, face(s, 38.6, 3.4, 1), { -2.4, 0, 0.4, -7, 3.2, 0 }, 1, 0.8, WHITE)
	for k = 1, 2 do
		local at = face(s, if k == 1 then -19 else 19, 0, 0)
		draw(s.home, at, { -5, 0, 5, 0 }, 1, 1.3, WHITE)
		draw(s.home, at, { 1.6, 3.4, 5, 0, 1.6, -3.4 }, 1, 1.3, WHITE)
	end
end)

-- (Whichever way you go.)
Ladder.D5 = rung("5D: CHOICE", rgb(150, 235, 20), function(s, colour)
	somebody(s.home, face(s, 0, -24, -4), 2.3, 0.9, WHITE)
	for side = -1, 1, 2 do
		for k = 1, 6 do
			local u = k / 6
			-- (Arrows, bending away and up.)
			local x, y = side * (6 + 36 * u ^ 0.8), -12 + 27 * u ^ 1.5
			local turn = -side * (1.25 - u * 0.75)
			draw(s.home, face(s, x, y, u * 10) * A(0, 0, turn), { -4.4, -3, 0, 2, 4.4, -3 }, 0.8 + u * 0.35, 1.3, colour:Lerp(rgb(60, 130, 0), if side < 0 then 0 else 0.35))
		end
		local door = face(s, side * 46, 12, 12)
		draw(s.home, door, { -7.5, 0, -7.5, 19, 7.5, 19, 7.5, 0 }, 1, 1.4, if side < 0 then WHITE else colour, true)
		Kit.ball(s.home, "Knob", 2.4, door * CF(4.4, 8.6, 0.6), colour, LIT)
	end
end)

-- (A king, somebody in a rocket, a star.)
Ladder.D6 = rung("6D: OTHER LIVES", rgb(255, 214, 0), function(s, colour)
	somebody(s.home, face(s, 0, -22, 0), 2.7, 0.9, WHITE)
	local at = { face(s, -36, -3, 0), face(s, 36, -3, 0), face(s, 0, 20, 0) }
	for k, cf in at do
		circle(s.home, cf, if k == 3 then 24 else 30, 1.2, colour)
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

Ladder.D7 = rung("7D: OTHER WORLDS", rgb(255, 130, 0), function(s, colour)
	-- (Each a ball of light with a black one over all but the edge of it.)
	for k, x in { { -30, 8, 14, 30 }, { 30, -8, 4, 24 }, { 12, 21, 40, 16 }, { -10, -17, -6, 12 }, { 50, 20, 30, 15 }, { -56, -14, 30, 17 } } do
		local at = face(s, x[1], x[2], x[3])
		Kit.ball(s.home, "World", x[4], at, if k % 2 == 0 then rgb(255, 84, 0) else colour, LIT)
		Kit.ball(s.home, "Dark", x[4], at * CF(x[4] * 0.1, x[4] * 0.08, x[4] * 0.16), BLACK, LIT)
		if k <= 2 then
			R.turning(s, at * A(0.42, 0, if k == 1 then 0.35 else -0.4), { spin = V(0, 1, 0) }, function(on, cf)
				Kit.ring(on, "Belt", x[4] * 1.75, 1, 1, cf, { rgb(255, 190, 70) }, 22, LIT)
			end)
		end
	end
end)

Ladder.D8 = rung("8D: LAYERS", rgb(255, 80, 0), function(s, colour)
	for k = 1, 7 do
		local at = face(s, 0, (k - 4) * 10, 0) * A(0, PI / 4, 0) * FLAT
		draw(s.home, at, { -24, -24, 24, -24, 24, 24, -24, 24 }, 1, 1, colour:Lerp(rgb(255, 180, 40), (k - 1) / 6), true)
		Kit.block(s.home, "Sheet", V(48, 48, 0.3), at, colour, { material = Enum.Material.Neon, shadow = false, fade = 0.86 })
	end
end)
Ladder.D8.skin = { wrap = rgb(255, 190, 90), edge = rgb(200, 70, 0), glow = WHITE, material = Enum.Material.Neon }
Ladder.D8.path = function(_s, t, now)
	return CF(0, UP - 36 + 76 * t, 0) * A(0, now * 6, 0)
end
Ladder.D8.view = still(30, 84, 70)

-- (Twenty sides; and the wind it's in.)
Ladder.D9 = rung("9D: EVERY ENDING", rgb(255, 20, 30), function(s, colour)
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
			for k = j + 1, 12 do
				if (dots[j] - dots[k]).Magnitude < 2.1 then
					line(on, at, dots[j] * 12.5, dots[k] * 12.5, 1.1, colour)
				end
			end
		end
	end)
	for arm = 1, 3 do
		R.turning(s, face(s, 0, 0, 14) * A(-0.9, 0, 0), { spin = V(0, 0, -2.6) }, function(on, at)
			local was: Vector3? = nil
			for k = 0, 9 do
				local turn, far = arm / 3 * PI * 2 + k * 0.34, 25 + k * 4.6
				local dot = V(math.cos(turn) * far, math.sin(turn) * far, 0)
				if was then
					line(on, at, was, dot, 1.5 - k * 0.12, colour:Lerp(rgb(255, 110, 60), k / 9))
				end
				was = dot
			end
		end)
	end
end)

Ladder.D10 = rung("10D: EVERYTHING", rgb(255, 30, 200), function(s, colour)
	for k, x in { { 0, 2, 0, 30 }, { -37, 12, 10, 22 }, { 36, 14, 14, 20 }, { -28, -16, -6, 16 }, { 29, -14, -4, 19 }, { 62, -4, 30, 20 }, { -66, -8, 30, 22 } } do
		local at = face(s, x[1], x[2], x[3])
		circle(s.home, at, x[4], if k == 1 then 1 else 0.8, colour)
		-- (A bit of shine on it.)
		Kit.egg(s.home, "Shine", V(x[4] * 0.2, x[4] * 0.07, 0.5), at * CF(-x[4] * 0.24, x[4] * 0.32, 0.8) * A(0, 0, 0.65), WHITE, LIT)
		R.turning(s, at * CF(0, 0, 1.4) * A(-0.9, 0.3 * k, 0), { spin = V(0, 0, 3 + k * 0.2) }, function(on, cf)
			local big = x[4] * 0.36
			Kit.ball(on, "Heart", big * 0.36, cf, WHITE, LIT)
			for arm = 0, 1 do
				draw(on, cf * A(0, 0, arm * PI), { 0.1, 0.05, 0.5, 0.06, 0.74, 0.42, 0.62, 0.84 }, big, big * 0.13, rgb(200, 90, 255))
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
	Kit.ball(s.home, "Heart", 17, at, WHITE, LIT)
end)
Ladder.D11.step = function(s, t, now)
	local at = face(s, 0, 0, 0)
	for k, x in s.things.rays do
		local long = (16 + k * 7 % 5 * 9) * ease(t * 2.2 + 0.1) + 3 * math.sin(now * 20 + k)
		x.p.Size = V(1, long, 1)
		x.p.CFrame = x.turn + (at * (x.out * (8 + long / 2)))
	end
end

return Ladder
