--!strict
-- The strange ones: what a Celestial cocoon goes up through (Shared/Climb). Each is one thing, a great deal too
-- big, and most of them are looking back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local R = require(script.Parent.Parent.RealmKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT, SOFT = R.LIT, R.SOFT
local WHITE = rgb(255, 255, 255)
local TAU = math.pi * 2

local Strange: { [string]: R.Realm } = {}

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
-- How high the middle of something enormous is, if it's to stay in the picture: most of the way up with the cocoon.
local function beside(s: R.Scene, pace: number): number
	return 30 + 75 * (1 - pace) + s.at.Y * pace
end
-- How far through it anybody's ever been: what has opened stays open, for the way down.
local function furthest(s: R.Scene, t: number): number
	s.things.most = math.max(s.things.most or 0, t)
	return s.things.most
end
-- Parts of something that's moved as one: `build` makes them round the middle it's given.
local function group(s: R.Scene, at: CFrame, build: (on: Model, at: CFrame) -> ()): any
	R.turning(s, s.base * at, {}, build)
	return s.turners[#s.turners]
end
-- Some of a circle, in bars, round the look of `cf`. `from`, `to`: degrees, from straight up.
local function curve(on: Instance, cf: CFrame, far: number, from: number, to: number, thick: number, bars: number, colour: Color3, look: Kit.Look?)
	local step = math.rad(to - from) / bars
	for k = 1, bars do
		local a = math.rad(from) + step * (k - 0.5)
		Kit.block(on, "Curve", V(far * math.abs(step) * 1.1, thick, thick), cf * A(0, 0, a) * CF(0, far, 0), colour, look or LIT)
	end
end

---------------------------------------------------------------------------------------------------
-- Ribbons: night, and two great ribbons of light wound round each other, climbing with it
---------------------------------------------------------------------------------------------------

-- One of them: a flat band going round and up, from `low` to `high` of `at`. Its edge is a line of white.
local function ribbon(on: Instance, at: CFrame, about: { far: number, pitch: number, low: number, high: number, wide: number, bars: number, turn: number, edge: number?, trim: Color3? }, colours: { Color3 })
	local function where(x: number): Vector3
		local y = about.low + (about.high - about.low) * x
		local a = about.turn + y / about.pitch * TAU
		return V(math.sin(a) * about.far, y, math.cos(a) * about.far)
	end
	for k = 1, about.bars do
		local a, b = where((k - 1) / about.bars), where(k / about.bars)
		local mid = (a + b) / 2
		local cf = at * CFrame.lookAt(mid, b, V(mid.X, 0, mid.Z).Unit)
		local x = (k - 1) / math.max(1, about.bars - 1) * (#colours - 1)
		local n = math.min(math.floor(x) + 1, #colours - 1)
		local long = (b - a).Magnitude * 1.1
		Kit.block(on, "Ribbon", V(about.wide, about.wide * 0.05, long), cf, colours[n]:Lerp(colours[n + 1], x - n + 1), LIT)
		if about.edge then
			Kit.block(on, "Edge", V(about.edge, about.wide * 0.07, long), cf * CF(about.wide * 0.5, 0, 0), about.trim or WHITE, LIT)
		end
	end
end

Strange.Ribbons = {
	name = "THE LIGHT TWISTERS",
	sky = { top = rgb(6, 4, 30), mid = rgb(18, 12, 74), low = rgb(38, 20, 120), stars = 70, bands = { rgb(70, 30, 170), rgb(20, 90, 160) } },
	light = R.light(rgb(150, 150, 220), rgb(200, 240, 255), { bright = 2.2, bloom = 0.4 }),
	skin = { wrap = rgb(206, 240, 255), edge = rgb(90, 110, 230), glow = rgb(120, 255, 240) },
	lines = rgb(150, 255, 244),
	shot = "side",
	build = function(s)
		local TEAL, BLUE, VIOLET, PINK = rgb(0, 168, 150), rgb(10, 60, 190), rgb(74, 14, 190), rgb(170, 20, 190)
		s.things.great = group(s, CF(0, 75, 100), function(on, at)
			for side = 0, 1 do
				ribbon(on, at, { far = 48, pitch = 170, low = -92, high = 92, wide = 36, bars = 17, turn = side * math.pi, edge = 2.4, trim = if side == 0 then rgb(120, 255, 240) else rgb(255, 150, 255) }, if side == 0 then { BLUE, TEAL, TEAL, TEAL, BLUE } else { VIOLET, PINK, VIOLET, PINK, VIOLET })
			end
		end)
		-- (And two thin ones, plaited, that it trails behind it.)
		s.things.close = group(s, CF(0, 0, 0), function(on, at)
			for side = 0, 1 do
				for k = 1, 8 do
					local a = k * 0.72 + side * math.pi
					Kit.egg(on, "Plait", V(3.2, 8.5, 3.2), at * CF(math.sin(a) * 2.9, -4 - k * 3.1, math.cos(a) * 2.9) * A(0, a, 0) * A(0, 0, 0.62), if side == 0 then TEAL else PINK, LIT)
				end
			end
		end)
	end,
	path = function(s, t, now)
		return CF(math.sin(now * 2) * 1.5, s.high * (t + 0.11 * math.sin(t * TAU)), 0) * A(math.sin(now * 5) * 0.12, now * 5, 0)
	end,
	view = function(_, t, _, cocoon)
		return cocoon + V(-9 + t * 18, 9 - t * 6, -26), cocoon + V(0, -1.5, 0)
	end,
	step = function(s, _, now)
		-- (A screw that turns is a screw that climbs.)
		s.things.great.at = s.base * CF(0, beside(s, 0.9), 100) * A(0, -now * 2.2, 0)
		s.things.close.at = s.base * CF(s.at) * A(0, -now * 9, 0)
	end,
}

---------------------------------------------------------------------------------------------------
-- Bubbles: as big as houses, with somewhere in every one of them
---------------------------------------------------------------------------------------------------

local function bubble(s: R.Scene, at: Vector3, across: number, rim: Color3, tint: Color3, inside: string)
	local clear = { shadow = false, fade = 0.3 }
	local root = R.turning(s, s.base * CF(at), {}, function(on, cf)
		R.plate(on, cf * CF(0, 0, across * 0.3), across * 1.05, 0.6, rim, SOFT)
		R.plate(on, cf * CF(0, 0, across * 0.29), across * 0.97, 0.6, tint, SOFT)
		R.plate(on, cf * CF(0, 0, across * 0.28), across * 0.78, 0.6, tint:Lerp(WHITE, 0.45), clear)
		-- (The curve of light there is on any bubble anybody's ever drawn.)
		curve(on, cf, across * 0.42, -70, -18, across * 0.05, 3, WHITE)
		Kit.egg(on, "Glint", V(across * 0.1, across * 0.07, 0.6), cf * CF(-across * 0.26, -across * 0.3, -across * 0.1) * A(0, 0, 0.8), WHITE, LIT)
		if inside == "planet" then
			local ball = cf * A(0.35, 0, 0.35)
			Kit.ball(on, "World", across * 0.42, cf, rgb(255, 60, 150), SOFT)
			Kit.cylinder(on, "Band", across * 0.424, across * 0.08, ball, rgb(255, 190, 80), SOFT)
			Kit.cylinder(on, "Belt", across * 0.78, across * 0.012, ball, rgb(120, 70, 230), SOFT)
		elseif inside == "fish" then
			local w = across * 0.56
			Kit.egg(on, "Fish", V(w, w * 0.62, w * 0.34), cf, rgb(255, 190, 30), SOFT)
			Kit.egg(on, "Stripe", V(w * 0.17, w * 0.6, w * 0.36), cf * CF(w * 0.06, 0, 0), WHITE, SOFT)
			for _, up in { -1, 1 } do
				Kit.wedge(on, "Tail", V(w * 0.06, w * 0.36, w * 0.36), cf * CF(w * 0.52, up * w * 0.16, 0) * A(0, math.pi / 2, 0) * A(0, 0, if up < 0 then math.pi else 0), rgb(255, 50, 140), SOFT)
			end
			Kit.egg(on, "Fin", V(w * 0.34, w * 0.3, w * 0.06), cf * CF(w * 0.08, w * 0.3, 0) * A(0, 0, -0.5), rgb(255, 50, 140), SOFT)
			Kit.ball(on, "Eye", w * 0.2, cf * CF(-w * 0.28, w * 0.07, -w * 0.1), WHITE, SOFT)
			Kit.ball(on, "Eye", w * 0.12, cf * CF(-w * 0.3, w * 0.07, -w * 0.17), R.BLACK, SOFT)
		elseif inside == "jelly" then
			local w = across * 0.44
			Kit.egg(on, "Jelly", V(w, w * 0.72, w * 0.7), cf * CF(0, w * 0.28, 0), rgb(150, 70, 240), SOFT)
			for n = -1, 1 do
				Kit.egg(on, "Arm", V(w * 0.16, w * 0.9, w * 0.16), cf * CF(n * w * 0.28, -w * 0.32, 0) * A(0, 0, n * 0.2), rgb(120, 220, 255), SOFT)
			end
		end
	end)
	table.insert(s.things.bubbles, { root = root, at = at, turner = s.turners[#s.turners] })
end

Strange.Bubbles = {
	name = "BUBBLE WORLDS",
	sky = { top = rgb(30, 150, 240), mid = rgb(255, 130, 206), low = rgb(255, 60, 150), disc = { colour = rgb(255, 250, 236), size = 0.2, x = 0.16, y = 0.2, ring = rgb(255, 214, 240) } },
	light = R.light(rgb(216, 206, 232), rgb(255, 244, 250), { bright = 2.4, bloom = 0.35 }),
	skin = { wrap = rgb(255, 120, 206), edge = rgb(40, 150, 240), glow = WHITE },
	lines = WHITE,
	shot = "side",
	build = function(s)
		local AQUA, PINK = rgb(90, 226, 246), rgb(255, 150, 216)
		s.things.bubbles = {}
		bubble(s, V(50, 64, 62), 74, rgb(20, 120, 220), AQUA, "fish")
		bubble(s, V(-62, 108, 84), 88, rgb(214, 30, 150), PINK, "planet")
		bubble(s, V(-44, 18, 56), 50, rgb(20, 120, 220), AQUA, "planet")
		bubble(s, V(44, 166, 80), 76, rgb(214, 30, 150), PINK, "fish")
		bubble(s, V(24, -4, 120), 70, rgb(214, 30, 150), PINK, "jelly")
		bubble(s, V(18, 124, 160), 60, rgb(20, 120, 220), AQUA, "planet")
		R.around(s, 9, -80, 80, 24, 54, function(cf, k)
			Kit.ball(s.home, "Froth", 4 + k % 4 * 2, cf, if k % 2 == 0 then rgb(255, 120, 210) else rgb(90, 220, 250), { shadow = false, fade = 0.25, shine = 0.1 })
		end)
	end,
	step = function(s, _, now)
		-- (Whichever way it's seen from, the light's on the same side of it.)
		for k, b in s.things.bubbles do
			local at = b.at + V(math.sin(now * 1.1 + k * 2) * 3, math.sin(now * 1.7 + k) * 3, 0)
			b.turner.at = s.base * CFrame.lookAt(at, s.at + V(0, -2, -22))
		end
	end,
}

---------------------------------------------------------------------------------------------------
-- Cells: inside something alive
---------------------------------------------------------------------------------------------------

Strange.Cells = {
	name = "INSIDE SOMETHING ALIVE",
	sky = { top = rgb(90, 0, 110), mid = rgb(150, 0, 130), low = rgb(70, 0, 110) },
	light = R.light(rgb(216, 170, 216), rgb(255, 220, 250), { bright = 2, bloom = 0.35 }),
	skin = { wrap = rgb(255, 90, 200), edge = rgb(130, 10, 120), glow = rgb(200, 255, 60) },
	lines = rgb(190, 255, 70),
	shot = "side",
	build = function(s)
		local LIME, PINK, HOT = rgb(70, 190, 0), rgb(230, 0, 140), rgb(226, 10, 150)
		for row = 0, 4 do
			-- (Every row breathes by itself.)
			s.things["row" .. row] = group(s, CF(0, row * 48 - 18, 100), function(on, at)
				for col = 0, 3 do
					local k = row * 4 + col
					local wide, tall = 76 + (k * 7) % 15, 58 + (k * 5) % 13
					local x = (col - 1.5) * 70 + (if row % 2 == 0 then 17 else -17) + (k * 13) % 9 - 4
					local c = at * CF(x, (k * 11) % 13 - 6, -math.abs(x) * 0.34 + k % 3 * 4) * A(0, 0, (k % 5 - 2) * 0.2)
					local odd = k % 5 == 2
					Kit.egg(on, "Skin", V(wide, tall, 8), c, if odd then PINK else LIME, LIT)
					Kit.egg(on, "Cell", V(wide * 0.95, tall * 0.94, 11), c, if odd then rgb(60, 170, 10) else HOT, SOFT)
					Kit.egg(on, "Heart", V(tall * 0.4, tall * 0.34, 6), c * CF((k % 3 - 1) * 12, (k % 4 - 1.5) * 6, -6) * A(0, 0, k), if odd then PINK else LIME, LIT)
				end
			end)
		end
		-- (Nerves: a bright middle, and arms that fork, out of the near walls.)
		for k, x in { V(44, 50, 46), V(-44, 108, 50) } do
			R.turning(s, s.base * CF(x), { sway = V(0.05, 0.1, 0.08), rate = 0.7 }, function(on, at)
				Kit.egg(on, "Nerve", V(11, 9, 8), at, rgb(190, 230, 90), LIT)
				for n = 1, 5 do
					local a = n / 5 * TAU + k
					R.arm(on, at * A(0, 0, a) * CF(0, 3, 0), 3.6, 34 + n * 2, if n % 2 == 0 then 0.5 else -0.4, 2, rgb(130, 210, 30), LIME, LIT)
				end
			end)
		end
	end,
	step = function(s, _, now)
		for row = 0, 4 do
			s.things["row" .. row].at = s.base * CF(math.sin(now * 1.9 + row) * 3, row * 48 - 62 + beside(s, 0.5) - 30 + math.sin(now * 3.1 + row * 1.3) * 3, 100) * A(0, 0, math.sin(now * 2.3 + row * 2) * 0.03)
		end
	end,
}

---------------------------------------------------------------------------------------------------
-- Redeye: it fills the sky, and it watches
---------------------------------------------------------------------------------------------------

Strange.Redeye = {
	name = "IT SEES YOU",
	sky = { top = rgb(120, 0, 8), mid = rgb(226, 20, 10), low = rgb(120, 0, 10) },
	light = R.light(rgb(170, 90, 80), rgb(255, 120, 80), { bright = 1.8, bloom = 0.45 }),
	skin = { wrap = rgb(70, 8, 16), edge = rgb(20, 2, 8), glow = rgb(255, 60, 20) },
	lines = rgb(255, 90, 50),
	shot = "side",
	build = function(s)
		local LID, HEM, VEIN = rgb(16, 2, 8), rgb(236, 50, 10), rgb(110, 0, 8)
		local function hem(x: number): number
			return 100 * (1 - (x / 240) ^ 2)
		end
		for k, up in { 1, -1 } do
			s.things["lid" .. k] = group(s, CF(0, 75, 150), function(on, at)
				for n = 1, 9 do
					local a, b = (n - 5.5) * 58, (n - 4.5) * 58
					local from, to = V(a, hem(a), 0), V(b, hem(b), 0)
					local mid = (from + to) / 2
					local long = (to - from).Magnitude
					local cf = at * A(0, 0, if up > 0 then 0 else math.pi) * CF(mid.X, mid.Y, 0) * A(0, 0, math.atan2(to.Y - from.Y, to.X - from.X))
					Kit.block(on, "Lid", V(long * 1.9, 170, 4), cf * CF(0, 86.5, -24 - n % 2), LID, SOFT)
					Kit.block(on, "Hem", V(long * 1.06, 4.5, 4), cf * CF(0, 1, -23), HEM, LIT)
				end
			end)
		end
		s.things.iris = group(s, CF(0, 75, 140), function(on, at)
			R.plate(on, at * CF(0, 0, 6), 222, 4, rgb(24, 0, 6), SOFT)
			R.plate(on, at * CF(0, 0, 4), 206, 4, rgb(120, 6, 0))
			for n = 1, 28 do
				local long = if n % 2 == 0 then 82 else 58
				Kit.egg(on, "Blade", V(if n % 2 == 0 then 15 else 12, long, 4), at * A(0, 0, n / 28 * TAU) * CF(0, 100 - long / 2, if n % 2 == 0 then 2 else 0), if n % 2 == 0 then rgb(190, 30, 0) else rgb(236, 110, 0), LIT)
			end
			R.plate(on, at, 84, 4, rgb(240, 170, 20))
		end)
		s.things.rim = Kit.egg(s.home, "Rim", V(50, 176, 8), s.base * CF(0, 75, 137), rgb(120, 6, 0), SOFT)
		s.things.slit = Kit.egg(s.home, "Slit", V(44, 170, 8), s.base * CF(0, 75, 136), rgb(6, 0, 4), SOFT)
		s.things.glint = Kit.egg(s.home, "Glint", V(34, 20, 3), s.base * CF(0, 75, 130), WHITE, LIT)
		s.things.veins = group(s, CF(0, 75, 150), function(on, _)
			for n = 1, 8 do
				local side = if n % 2 == 0 then 1 else -1
				local a = V(side * 225, 75 + (n - 4.5) * 4, 150)
				local b = V(side * (170 - n % 3 * 11), 75 + (n - 4.5) * 15, 150)
				local c = V(side * (118 + n % 4 * 8), 75 + (n - 4.5) * 18 + (n % 3 - 1) * 14, 150)
				R.rod(s, on, a, b, 3.6, 1, VEIN, SOFT)
				R.rod(s, on, b, c, 2, 1, VEIN, SOFT)
			end
		end)
	end,
	view = function(_, t, now, cocoon)
		-- (Off to one side of it, so that the slit's never behind the cocoon.)
		return cocoon + V(-6 - t * 3, -2 - t * 2, -24 + math.sin(now * 1.3)), cocoon + V(-3.5, 1.5, 0)
	end,
	step = function(s, t, now)
		local open = ease(furthest(s, t) / 0.14)
		local y = beside(s, 0.72) - 12
		for k, up in { 1, -1 } do
			s.things["lid" .. k].at = s.base * CF(0, y - up * (1 - open) * 100, 150)
		end
		s.things.veins.at = s.base * CF(0, y, 150)
		-- (Where it's looking: at the cocoon, whatever that does; and never quite still.)
		local dart = math.floor(now * 6) % 4 - 1.5
		local look = V(-34 + s.at.X * 2 + dart, math.clamp((s.at.Y + 14 - y) * 0.6, -30, 30), 0)
		local eye = s.base * CF(look.X, y + look.Y, 140) * A(-look.Y * 0.005, 0, 0)
		s.things.iris.at = eye * A(0, 0, now * 0.1)
		local wide = 62 - 42 * ease((furthest(s, t) - 0.2) / 0.5) + math.sin(now * 9) * 1.5
		s.things.slit.CFrame, s.things.slit.Size = eye * CF(0, 0, -5), V(wide, 184, 8)
		s.things.rim.CFrame, s.things.rim.Size = eye * CF(0, 0, -4), V(wide + 9, 190, 8)
		s.things.glint.CFrame = eye * CF(50, 52, -10) * A(0, 0, 0.6)
	end,
}

---------------------------------------------------------------------------------------------------
-- Glitch: somebody's broken it
---------------------------------------------------------------------------------------------------

local CYAN, MAGENTA, GREEN = rgb(0, 150, 190), rgb(200, 0, 140), rgb(0, 180, 60)

Strange.Glitch = {
	name = "ERROR 404: NO WORLD",
	sky = { top = rgb(2, 2, 8), mid = rgb(8, 6, 22), low = rgb(0, 24, 26) },
	light = R.light(rgb(170, 170, 190), WHITE, { bright = 1.8, bloom = 0.4 }),
	skin = { wrap = rgb(30, 30, 44), edge = rgb(0, 200, 220), glow = rgb(255, 0, 190) },
	lines = GREEN,
	shot = "side",
	build = function(s)
		s.things.bars, s.things.tiles, s.things.ghosts, s.things.tears = {}, {}, {}, {}
		for k = 1, 22 do
			local left = k <= 11
			local x = if left then 26 + k * 8 else -(26 + (k - 11) * 8)
			s.things.bars[k] = { p = Kit.block(s.home, "Bar", V(5.6, 20, 2), s.base * CF(x, 0, 74), ({ GREEN, CYAN, rgb(210, 220, 230) })[k % 3 + 1], LIT), x = x }
		end
		for row = 0, 4 do
			for col = 0, 6 do
				if (row + col) % 2 == 0 then
					table.insert(s.things.tiles, { p = Kit.block(s.home, "Tile", V(25, 25, 2), s.base * CF(0, 75, 150), MAGENTA, LIT), x = col, y = row })
				end
			end
		end
		-- (The shape of a cocoon, twice over, and never where it was.)
		for k, colour in { CYAN, MAGENTA } do
			s.things.ghosts[k] = group(s, CF(0, 75, 100), function(on, at)
				local function where(n: number): Vector3
					local a = n / 14 * TAU
					return V(math.sin(a) * 46 * (1 - 0.18 * math.cos(a)), math.cos(a) * 62, 0)
				end
				for n = 1, 14 do
					local a, b = where(n - 1), where(n)
					Kit.block(on, "Outline", V(4, 2, (b - a).Magnitude * 1.1), at * CFrame.lookAt((a + b) / 2, b, V(0, 0, 1)), colour, LIT)
				end
			end)
		end
		for k = 1, 5 do
			s.things.tears[k] = Kit.block(s.home, "Tear", V(300, 1 + k % 3, 1), s.base * CF(0, 75, 64), if k % 2 == 0 then CYAN else MAGENTA, LIT)
		end
	end,
	path = function(s, t, now)
		-- (It skips.)
		local skip = math.floor(now * 9)
		return CF(math.noise(skip * 0.73, 3) * 7, s.high * (t + 0.11 * math.sin(t * TAU)), 0) * A(math.noise(skip * 0.37, 9) * 0.5, now * 5, 0)
	end,
	view = function(_, t, now, cocoon)
		return V(-5 + t * 10, cocoon.Y - 2 - t * 3, -22 + math.sin(now * 1.3)), V(0, cocoon.Y + 2.5, 0)
	end,
	step = function(s, _, now)
		local parts, to = {}, {}
		local beat = math.floor(now * 14)
		for k, b in s.things.bars do
			local high = 12 + 110 * math.abs(math.noise(beat * 0.37, k * 0.61))
			b.p.Size = V(5.6, high, 2)
			table.insert(parts, b.p)
			table.insert(to, s.base * CF(b.x, s.at.Y - 34 + high / 2, 74))
		end
		for k, x in s.things.tiles do
			-- (Whole at one end of it. Not at the other.)
			local loose = math.max(0, x.x - 2) ^ 1.5
			table.insert(parts, x.p)
			table.insert(to, s.base * CF(0, beside(s, 0.7) + 34, 150) * A(0, 0, 0.16) * CF(-(x.x - 3) * 25 - loose * 9, (x.y - 2) * 25 + loose * 7 * math.sin(k * 2.3 + now), 0) * A(loose * 0.16 * k, 0, loose * 0.12 * k))
		end
		for k, x in s.things.tears do
			local on = math.noise(beat * 0.61, k * 5.7) > 0.05
			table.insert(parts, x)
			table.insert(to, s.base * CF(math.noise(beat * 0.3, k) * 120, s.at.Y + 24 + math.noise(beat * 0.83, k * 3.1) * 90, if on then 64 else -400))
		end
		for k, g in s.things.ghosts do
			local off = math.noise(beat * 0.9, k * 7.3) * 20
			g.at = s.base * CF(off + (k - 1.5) * 9, beside(s, 0.8) + math.noise(beat * 0.7, k) * 8, 100)
		end
		Workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
	end,
}

---------------------------------------------------------------------------------------------------
-- Wheel: wheels inside wheels, and eyes all the way round them
---------------------------------------------------------------------------------------------------

Strange.Wheel = {
	name = "THE WATCHING WHEELS",
	sky = { top = rgb(150, 50, 0), mid = rgb(250, 150, 20), low = rgb(255, 226, 150), disc = { colour = WHITE, size = 0.3, x = 0.5, y = 0.42, ring = rgb(255, 226, 120) } },
	light = R.light(rgb(216, 190, 150), rgb(255, 236, 180), { bright = 2.6, bloom = 0.4 }),
	skin = { wrap = rgb(255, 190, 50), edge = rgb(130, 60, 0), glow = WHITE },
	lines = rgb(255, 246, 200),
	shot = "side",
	build = function(s)
		local GOLD, DEEP, CREAM = rgb(255, 170, 0), rgb(232, 126, 0), rgb(255, 240, 200)
		s.things.wheels = {}
		for k, w in { { 206, 26, 16, 8 }, { 138, 19, 13, 6 }, { 82, 12, 10, 0 } } do
			s.things.wheels[k] = group(s, CF(0, 75, 120), function(on, at)
				R.hoop(on, at, w[1], w[2], 14, if k == 2 then { CREAM, rgb(250, 216, 150) } else { GOLD, DEEP }, w[3], SOFT)
				for n = 1, w[4] do
					local cf = at * A(0, 0, n / w[4] * TAU) * CF(0, w[1] / 2, -7)
					Kit.egg(on, "White", V(w[2] * 1.7, w[2] * 1, 5), cf, WHITE, SOFT)
					Kit.egg(on, "Iris", V(w[2] * 0.8, w[2] * 0.9, 5), cf * CF(0, 0, -1.4), rgb(0, 110, 200), LIT)
					Kit.egg(on, "Pupil", V(w[2] * 0.3, w[2] * 0.62, 5), cf * CF(0, 0, -2.6), rgb(20, 10, 40), SOFT)
				end
			end)
		end
		s.things.rays = group(s, CF(0, 75, 170), function(on, at)
			for n = 1, 5 do
				Kit.block(on, "Ray", V(600, if n % 2 == 0 then 9 else 4, 1), at * A(0, 0, n / 5 * math.pi), rgb(255, 214, 90), LIT)
			end
		end)
	end,
	step = function(s, _, now)
		local y = beside(s, 0.75)
		s.things.rays.at = s.base * CF(0, y, 170) * A(0, 0, now * -0.25)
		for k, x in s.things.wheels do
			x.at = s.base * CF(0, y, 120) * A(math.sin(now * 0.8 + k) * 0.16, ({ 0.14, -0.8, 1.1 })[k] + now * ({ 0, 0.3, -0.7 })[k], now * ({ 0.35, -0.6, 0.9 })[k])
		end
	end,
}

---------------------------------------------------------------------------------------------------
-- Nest: as big as a town; and she's home
---------------------------------------------------------------------------------------------------

Strange.Nest = {
	name = "THE SKY BIRD'S NEST",
	sky = { top = rgb(4, 8, 60), mid = rgb(6, 30, 150), low = rgb(10, 70, 210), stars = 50 },
	light = R.light(rgb(130, 150, 216), rgb(190, 230, 255), { bright = 2.2, bloom = 0.45 }),
	skin = { wrap = rgb(120, 200, 255), edge = rgb(20, 50, 170), glow = rgb(255, 236, 150) },
	lines = rgb(190, 236, 255),
	shot = "side",
	build = function(s)
		local PALE, SKY, BLUE, GOLD = rgb(150, 200, 220), rgb(10, 130, 200), rgb(10, 50, 190), rgb(240, 150, 10)
		for k, side in { 1, -1 } do
			s.things["wing" .. k] = group(s, CF(side * 16, 0, 0), function(on, at)
				-- (Out along the arm, up; and from the wrist of it, the long ones, fanned.)
				local wrist = at * CF(side * 78, 46, 0)
				local function feather(from: CFrame, turn: number, long: number, wide: number, colour: Color3, deep: number)
					Kit.egg(on, "Feather", V(wide, long, 4), from * CF(0, 0, deep) * A(0, 0, -side * math.rad(turn)) * CF(0, long * 0.44, 0), colour, LIT)
				end
				for n = 1, 8 do
					feather(wrist, 28 + n * 17, 124 - n * 6, 17, if n % 2 == 0 then SKY else PALE, n)
				end
				for n = 1, 5 do
					feather(at * CF(side * (74 - n * 14), 44 - n * 8, 0), 168 - n * 2, 74 - n * 5, 18, if n % 2 == 0 then SKY else BLUE, 9 + n)
				end
				for n = 1, 4 do
					feather(at * CF(side * (82 - n * 18), 52 - n * 10, 0), 160, 36, 17, PALE, -3 - n)
				end
				Kit.egg(on, "Arm", V(104, 20, 12), at * CF(side * 38, 26, -2) * A(0, 0, side * 0.53), PALE, LIT)
			end)
		end
		s.things.body = group(s, CF(0, 0, 0), function(on, at)
			Kit.egg(on, "Body", V(46, 92, 30), at * CF(0, -14, 0), SKY, LIT)
			for n = 1, 3 do
				Kit.egg(on, "Breast", V(34 - n * 5, 44, 12), at * CF(0, 2 - n * 15, -11 - n), if n % 2 == 0 then SKY else PALE, LIT)
			end
			for n = -1, 1 do
				Kit.egg(on, "Tail", V(20, 92, 6), at * A(0, 0, n * 0.34) * CF(0, -84, 8), if n == 0 then PALE else BLUE, LIT)
			end
		end)
		s.things.head = group(s, CF(0, 0, 0), function(on, at)
			Kit.egg(on, "Neck", V(22, 40, 18), at * CF(0, -18, 6), PALE, LIT)
			Kit.egg(on, "Head", V(26, 26, 32), at, PALE, LIT)
			R.spike(on, at * CF(0, -3, -12) * A(-2.3, 0, 0), 12, 24, GOLD, LIT)
			for _, side in { -1, 1 } do
				Kit.egg(on, "Brow", V(11, 3.4, 6), at * CF(side * 7.5, 5.4, -13) * A(0, 0, side * 0.5), BLUE, SOFT)
				Kit.egg(on, "Eye", V(6.4, 5, 5), at * CF(side * 7.5, 2, -13), rgb(8, 8, 50), SOFT)
				Kit.ball(on, "Spark", 2, at * CF(side * 7.5, 2.6, -16), GOLD, LIT)
			end
			for n = -1, 1 do
				Kit.egg(on, "Crest", V(6, 40, 4), at * A(0, 0, n * 0.42) * CF(0, 28, 4), if n == 0 then GOLD else SKY, LIT)
			end
		end)
		s.things.nest = group(s, CF(0, 20, 84), function(on, at)
			for k = 1, 24 do
				local a = k * 0.618034 * TAU
				local cf = CF(0, (k % 5) * 5 - 20, 0) * A(0, a, 0) * CF(0, 0, 74 + (k % 3) * 5 + (k % 5) * 3) * A((k % 7 - 3) * 0.1, 0, (k % 5 - 2) * 0.13)
				Kit.block(on, "Branch", V(76, 4.4, 4.4), at * cf, ({ rgb(64, 30, 120), rgb(20, 60, 170), rgb(190, 110, 10), rgb(0, 140, 190) })[k % 4 + 1], if k % 4 < 2 then SOFT else LIT)
			end
			for k = -1, 1 do
				Kit.egg(on, "Egg", V(30, 40, 30), at * CF(k * 32, 2, 8 - math.abs(k) * 14) * A(0, 0, -k * 0.2), if k == 0 then rgb(60, 170, 220) else rgb(90, 60, 220), LIT)
			end
		end)
	end,
	view = function(_, t, _, cocoon)
		return cocoon + V(-5 + t * 10, 2, -27), cocoon + V(0, 4.5, 0)
	end,
	step = function(s, _, now)
		local y = beside(s, 0.8) + 2
		local beat = math.sin(now * 3)
		for k, side in { 1, -1 } do
			s.things["wing" .. k].at = s.base * CF(side * 12, y + beat * 2, 150) * A(0, side * 0.12, side * (0.04 + 0.12 * beat))
		end
		s.things.body.at = s.base * CF(0, y + beat * 2, 146)
		s.things.nest.at = s.base * CF(0, beside(s, 0.8) - 54, 122)
		-- (She looks at it, all the way up.)
		s.things.head.at = s.base * CF(0, y + 42 + beat * 2, 138) * A(-0.22, math.sin(now * 1.1) * 0.12, math.sin(now * 1.7) * 0.06)
	end,
}

---------------------------------------------------------------------------------------------------
-- Aurora: the very top
---------------------------------------------------------------------------------------------------

Strange.Aurora = {
	name = "THE TOP OF THE WORLD",
	sky = { top = rgb(8, 2, 34), mid = rgb(16, 6, 60), low = rgb(0, 50, 70), stars = 90 },
	light = R.light(rgb(110, 120, 170), rgb(170, 255, 220), { bright = 1.8, bloom = 0.4 }),
	skin = { wrap = rgb(190, 255, 226), edge = rgb(70, 50, 190), glow = rgb(140, 255, 190) },
	lines = rgb(170, 255, 214),
	shot = "side",
	build = function(s)
		local GREEN, TEAL, VIOLET, RED = rgb(70, 255, 130), rgb(0, 230, 160), rgb(150, 50, 255), rgb(255, 30, 90)
		-- A curtain of light: green at the hem of it, and redder and fainter the higher it goes.
		local function curtain(name: string, folds: number, high: number, wave: (x: number) -> Vector3)
			s.things[name] = group(s, CF(), function(on, cf)
				for k = 1, folds do
					local a, b = wave((k - 1) / folds), wave(k / folds)
					local flat = V(b.X - a.X, 0, b.Z - a.Z)
					-- (Where it's folded away from whoever's looking there's more of it to see through, and it's brighter.)
					-- (And it thins out to nothing at both ends.)
					local thin = math.min(0.7, 0.3 * math.abs(flat.X) / flat.Magnitude + (k * 0.618034 % 1) * 0.18 + 0.5 * math.abs(2 * k / folds - 1) ^ 5)
					R.veil(on, cf * CFrame.lookAt((a + b) / 2, (a + b) / 2 + flat:Cross(V(0, 1, 0)) * (if flat.X < 0 then 1 else -1)), flat.Magnitude * 1.02, high * (0.8 + (k * 0.4142 % 1) * 0.4), { GREEN, GREEN, TEAL, TEAL, TEAL, VIOLET, VIOLET, VIOLET, RED, RED, RED }, { 1, thin * 0.7, 0.05 + thin, 0.14 + thin, 0.22 + thin, 0.3 + thin, 0.3 + thin, 0.3 + thin, 0.34 + thin * 0.9, 0.7 + thin * 0.3, 1 })
				end
			end)
		end
		curtain("near", 20, 210, function(x)
			return V(250 - x * 520, math.sin(x * 9) * 16 + x * 44, 150 + math.sin(x * 15 + 0.6) * 38 - x * 50)
		end)
		curtain("far", 14, 170, function(x)
			return V(-380 + x * 760, math.sin(x * 9 + 2) * 14, 250 + math.sin(x * 12) * 40)
		end)
		s.things.world = group(s, CF(0, 0, 160), function(on, at)
			for k = -4, 4 do
				local cf = at * CF(0, -560, 0) * A(0, 0, k * 0.115) * CF(0, 560, 0)
				Kit.block(on, "World", V(90, 220, 30), cf * CF(0, -110, k % 2 * 0.3), rgb(4, 7, 30), SOFT)
				Kit.block(on, "Air", V(65.5, 1.8, 30), cf * CF(0, 1, 1), rgb(60, 190, 210), LIT)
			end
			for k = 1, 30 do
				-- (Towns: thick in the middle, and roads of light out of them.)
				local town = k % 5
				local far = (k // 5) * 3.4
				local a = k * 2.4 + town
				Kit.ball(on, "Town", 3.4 - (k // 5) * 0.35, at * CF((town - 2) * 66 + math.cos(a) * far * 1.7, -24 - (town * 23) % 31 + math.sin(a) * far * 0.6, -16), rgb(230, 130, 20), LIT)
			end
		end)
	end,
	view = function(_, t, _, cocoon)
		return cocoon + V(-7 + 14 * t, 4, -29), cocoon + V(0, 2.5, 0)
	end,
	step = function(s, _, now)
		local y = s.at.Y - 46
		s.things.world.at = s.base * CF(0, y, 160)
		s.things.near.at = s.base * CF(math.sin(now * 0.9) * 12, y + 24 + math.sin(now * 1.3) * 5, 0) * A(0, 0, math.sin(now * 0.8) * 0.03)
		s.things.far.at = s.base * CF(math.sin(now * 0.7 + 2) * 12, y + 4 + math.sin(now * 1.1 + 1) * 5, 0)
	end,
}

return Strange
