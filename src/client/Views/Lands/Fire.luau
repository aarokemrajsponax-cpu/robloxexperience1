--!strict
-- The high realms: what an Epic, a Legendary or a Mythic cocoon goes up through. Each of them is one enormous
-- thing, and most of those go up a little slower than the cocoon does, so they're behind it the whole way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local R = require(script.Parent.Parent.RealmKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT, SOFT = R.LIT, R.SOFT
local WHITE = rgb(255, 255, 255)
local PI = math.pi

local Fire: { [string]: R.Realm } = {}

-- A place as whoever's looking sees it: `x` to their right, `y` up it, `z` away from them. (What's made there has
-- its own right the same as theirs, and its front, +Z, towards them.)
local function face(s: R.Scene, x: number, y: number, z: number): CFrame
	return s.base * CF(-x, y, z) * A(0, PI, 0)
end
-- Something standing on `foot` and reaching for `to` (both as they're seen), its front (-Z) as near to whoever's
-- looking as that lets it be; and how long that makes it.
local function reach(s: R.Scene, foot: Vector3, to: Vector3): (CFrame, number)
	local a, b = V(-foot.X, foot.Y, foot.Z), V(-to.X, to.Y, to.Z)
	local up = (b - a).Unit
	local back = V(0, 0, 1)
	back = (back - up * back:Dot(up)).Unit
	return s.base * CFrame.fromMatrix(a, up:Cross(back), up, back), (b - a).Magnitude
end

-- How far up a realm the cocoon is, `t` of the way through it (as Views/Ride has it).
local function climb(t: number): number
	return t + 0.11 * math.sin(t * PI * 2)
end
local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
-- What's just been hung (RealmKit.turning) goes up with the cocoon, `share` as fast as it does. (So it's moved by
-- `follow` and not with everything else that turns, or it'd be a frame behind where it ought to be.)
type Goes = { turner: any, at: CFrame, share: number }
local function goes(s: R.Scene, share: number): Goes
	local turner = table.remove(s.turners) :: any
	local mine: R.Scene = s.things.mine or table.clone(s)
	if not s.things.mine then
		mine.turners, s.things.mine, s.things.goes = {}, mine, {}
	end
	turner.seed = #mine.turners * 1.7
	table.insert(mine.turners, turner)
	local g: Goes = { turner = turner, at = turner.at, share = share }
	table.insert(s.things.goes, g)
	return g
end
-- `also`: whatever else there is to do to any of them, before they're put where they are.
local function follow(s: R.Scene, t: number, now: number, also: (() -> ())?)
	for _, g: Goes in s.things.goes do
		g.turner.at = g.at + V(0, (climb(t) - 0.5) * s.high * g.share, 0)
	end
	if also then
		also()
	end
	R.step(s.things.mine, now)
end

-- A flat blade standing on `cf`, its point `long` up and its front towards +Z: a tongue of fire, a ray.
local function blade(on: Instance, cf: CFrame, wide: number, long: number, colour: Color3, shade: Color3)
	for side = 0, 1 do
		Kit.wedge(on, "Blade", V(1.6, long, wide / 2), cf * A(0, (side - 0.5) * PI, 0) * CF(0, long / 2, wide / 4), if side == 0 then colour else shade, LIT)
	end
end

-- A crystal as it's drawn: two long faces that meet down the middle of it, one light and one dark, and a point.
local function gem(on: Instance, cf: CFrame, wide: number, long: number, light: Color3, dark: Color3)
	local deep, body = wide * 0.3, long * 0.72
	for side = -1, 1, 2 do
		local a, b = V(side * wide / 2, 0, 0), V(0, 0, -deep)
		local mid, along = (a + b) / 2, (b - a).Unit
		local up = V(0, 1, 0)
		local colour = if side < 0 then light else dark
		Kit.block(on, "Face", V((b - a).Magnitude, body, 0.8), cf * CFrame.fromMatrix(mid + up * body / 2, along, up, along:Cross(up)), colour, LIT)
		local high, point = up * body, V(-side * 0, long, 0)
		Kit.triangle(on, "Point", (cf * CF(a + high)).Position, (cf * CF(b + high)).Position, (cf * CF(point)).Position, 0.8, if side < 0 then light:Lerp(WHITE, 0.45) else dark:Lerp(light, 0.5), LIT)
	end
end

-- A cave of them: violet down one side, teal down the other, and two behind as tall as the whole of it.
Fire.Crystal = {
	name = "THE CRYSTAL CAVES",
	sky = { top = rgb(14, 4, 44), mid = rgb(74, 24, 150), low = rgb(6, 60, 92), disc = { colour = rgb(236, 220, 255), size = 0.2, x = 0.5, y = 0.44, ring = rgb(170, 110, 255) } },
	light = R.light(rgb(120, 90, 180), rgb(210, 200, 255), { bright = 2 }),
	skin = { wrap = rgb(176, 96, 255), edge = rgb(54, 20, 130), glow = rgb(120, 255, 240), material = Enum.Material.Glass },
	lines = rgb(190, 255, 250),
	shot = "side",
	build = function(s)
		local violet, plum = rgb(168, 72, 255), rgb(74, 18, 150)
		local teal, sea = rgb(30, 220, 214), rgb(6, 84, 124)
		-- (The two behind, leaning apart.)
		local cf, long = reach(s, V(24, -70, 120), V(-66, 176, 120))
		gem(s.home, cf, 62, long, rgb(116, 44, 214), rgb(52, 14, 118))
		cf, long = reach(s, V(-24, -70, 132), V(70, 168, 132))
		gem(s.home, cf, 58, long, rgb(18, 150, 168), rgb(6, 60, 98))
		-- (And out of the walls, all pointing in and up.)
		for k = 1, 10 do
			local side = if k % 2 == 0 then 1 else -1
			local y, far = (k - 1) * 17 - 26, 14 + (k * 7) % 5 * 9
			cf, long = reach(s, V(side * (58 + far * 0.5), y, far), V(side * (17 + k % 3 * 7), y + 32 + k % 4 * 9, far + 4))
			gem(s.home, cf, 12 + k % 3 * 5, long, if side < 0 then violet else teal, if side < 0 then plum else sea)
		end
	end,
}

-- An arm, as it's seen from in front: eggs run together, narrower and shorter to the end of it, curling over as it
-- goes (`bend`: radians at every joint), with suckers down the inside.
local function tentacle(on: Instance, cf: CFrame, wide: number, long: number, bend: number, pieces: number, suckers: number, colour: Color3, tip: Color3, sucker: Color3)
	local at, all = cf, 0
	for k = 1, pieces do
		all += 1.12 - 0.84 * (k - 1) / (pieces - 1)
	end
	for k = 1, pieces do
		local x = (k - 1) / (pieces - 1)
		local w, l = wide * (1 - x * 0.84), long * (1.12 - 0.84 * x) / all
		Kit.egg(on, "Arm", V(w, l * 1.75, w), at * CF(0, l / 2, 0), colour:Lerp(tip, x), SOFT)
		if k > 1 and k <= suckers + 1 then
			Kit.cylinder(on, "Sucker", w * 0.46, w * 0.2, at * CF(-math.sign(bend) * w * 0.2, l / 2, w * 0.44) * A(PI / 2, 0, 0), sucker, LIT)
		end
		at = at * CF(0, l, 0) * A(0, 0, bend)
	end
end

-- The bottom of the sea, and what lives there. It opens its eye.
Fire.Deep = {
	name = "THE KRAKEN'S LAIR",
	sky = { top = rgb(0, 40, 34), mid = rgb(0, 18, 20), low = rgb(0, 2, 8) },
	light = R.light(rgb(92, 150, 124), rgb(190, 255, 214), { bright = 2.4 }),
	skin = { wrap = rgb(16, 120, 92), edge = rgb(2, 30, 36), glow = rgb(190, 255, 70) },
	lines = rgb(150, 255, 170),
	shot = "side",
	build = function(s)
		local hide, tip, acid = rgb(12, 92, 78), rgb(70, 214, 130), rgb(104, 190, 24)
		local mid = s.high / 2
		-- (All of it behind the cocoon: first the eye.)
		R.turning(s, face(s, 0, mid + 30, 116), { sway = V(0.02, 0.03, 0), rate = 0.3 }, function(on, at)
			Kit.egg(on, "White", V(150, 108, 26), at, rgb(120, 200, 20), LIT)
			Kit.cylinder(on, "Iris", 88, 3, at * CF(0, 0, 13) * A(PI / 2, 0, 0), rgb(10, 50, 16), LIT)
			Kit.cylinder(on, "Iris", 78, 3, at * CF(0, 0, 14.5) * A(PI / 2, 0, 0), rgb(240, 130, 0), LIT)
			Kit.cylinder(on, "Iris", 54, 3, at * CF(0, 0, 16) * A(PI / 2, 0, 0), rgb(220, 46, 0), LIT)
			Kit.egg(on, "Slit", V(17, 74, 6), at * CF(0, 0, 18), rgb(0, 2, 4), LIT)
			Kit.ball(on, "Glint", 11, at * CF(-18, 21, 18), WHITE, LIT)
		end)
		goes(s, 0.84)
		-- (Its lids: they draw back as it sees you.)
		s.things.lids = {}
		for side = -1, 1, 2 do
			R.turning(s, face(s, 0, mid + 30, 98), {}, function(on, at)
				Kit.egg(on, "Lid", V(176, 110, 40), at * CF(0, side * 55, 0), rgb(8, 70, 60), SOFT)
			end)
			s.things.lids[if side < 0 then 1 else 2] = goes(s, 0.84)
		end
		-- (And its arms, in from every side.)
		for k, x in { { 62, -66, 36, 0.45, -0.52, 26, 150, 9, 4 }, { 108, 46, 52, -2.25, 0.5, 26, 140, 8, 3 }, { 32, 104, 70, 1.9, 0.55, 22, 130, 8, 3 } } do
			for side = -1, 1, 2 do
				R.turning(s, face(s, side * x[1], mid + x[2] + side * 2, x[3] - side * 2), { sway = V(0, 0, 0.08), rate = 0.6 }, function(on, at)
					tentacle(on, at * A(0, 0, -side * x[4]), x[6], x[7], -side * x[5], x[8], x[9], hide, tip, acid)
				end)
				goes(s, 0.92 - k * 0.03)
			end
		end
	end,
	step = function(s, t, now)
		follow(s, t, now, function()
			local open = ease((t - 0.06) / 0.16)
			for k, g: Goes in s.things.lids do
				g.turner.at += V(0, (if k == 1 then -1 else 1) * (2 + open * 44), 0)
			end
		end)
	end,
}

-- A fair at night: a wheel as tall as a tower behind, and it goes up through the middle of great striped rings.
Fire.Carnival = {
	name = "THE MIDNIGHT CARNIVAL",
	sky = { top = rgb(12, 6, 58), mid = rgb(70, 16, 142), low = rgb(255, 46, 150), stars = 40 },
	light = R.light(rgb(150, 110, 200), rgb(255, 210, 250), { bright = 2.2 }),
	skin = { wrap = rgb(255, 92, 190), edge = rgb(150, 20, 130), glow = rgb(60, 240, 255) },
	lines = rgb(255, 224, 90),
	shot = "side",
	build = function(s)
		local pink, cyan, gold = rgb(232, 8, 116), rgb(0, 140, 226), rgb(240, 150, 6)
		R.turning(s, face(s, 0, s.high / 2 + 10, 118), { spin = V(0, 0, 0.9) }, function(on, at)
			R.hoop(on, at, 168, 9, 4, { pink, cyan }, 18, LIT)
			R.hoop(on, at, 78, 4, 3, { gold }, 10, LIT)
			for k = 1, 5 do
				Kit.block(on, "Spoke", V(2.6, 166, 2), at * A(0, 0, k / 5 * PI), rgb(90, 24, 200), LIT)
			end
			for k = 1, 10 do
				local cf = at * A(0, 0, (k - 0.5) / 10 * PI * 2) * CF(0, 84, 5)
				Kit.ball(on, "Car", 20, cf, if k % 2 == 0 then gold else rgb(236, 226, 255), LIT)
			end
			Kit.cylinder(on, "Hub", 20, 6, at * CF(0, 0, 3) * A(PI / 2, 0, 0), gold, LIT)
		end)
		goes(s, 0.72)
		for k = 1, 3 do
			local two = ({ { pink, rgb(236, 226, 255) }, { cyan, rgb(40, 20, 150) }, { gold, pink } })[k]
			R.turning(s, s.base * CF(0, s.high * (k * 0.3 - 0.12), 0) * A(0.42, k * 2.1, 0), { spin = V(0, if k % 2 == 0 then -1.2 else 1.2, 0) }, function(on, at)
				Kit.ring(on, "Hoop", 66, 3, 8, at, two, 14, LIT)
			end)
		end
	end,
	step = function(s, t, now)
		follow(s, t, now)
	end,
}

-- A cog a house wide: a plate, and bars right across it for teeth (two to a bar).
local function wheel(on: Instance, at: CFrame, across: number, deep: number, teeth: number, colour: Color3, dark: Color3)
	local flat = A(PI / 2, 0, 0)
	for k = 1, teeth do
		Kit.block(on, "Teeth", V(across * 0.11, across * 1.2, deep * 0.9), at * A(0, 0, k / teeth * PI), colour, SOFT)
	end
	Kit.cylinder(on, "Plate", across, deep, at * flat, colour, SOFT)
	Kit.cylinder(on, "Well", across * 0.76, deep, at * CF(0, 0, 0.5) * flat, dark, SOFT)
	for k = 1, 2 do
		Kit.block(on, "Spoke", V(across * 0.13, across * 0.84, deep), at * CF(0, 0, 0.9) * A(0, 0, k / 2 * PI), colour, SOFT)
	end
	Kit.cylinder(on, "Boss", across * 0.3, deep, at * CF(0, 0, 1.6) * flat, colour:Lerp(WHITE, 0.3), SOFT)
end

-- Inside a clock that's as big as a mountain.
Fire.Clockwork = {
	name = "INSIDE THE GIANT CLOCK",
	sky = { top = rgb(38, 16, 6), mid = rgb(150, 74, 14), low = rgb(40, 14, 4) },
	light = R.light(rgb(176, 130, 84), rgb(255, 224, 150), { bright = 2.8 }),
	skin = { wrap = rgb(255, 196, 64), edge = rgb(168, 84, 16), glow = rgb(255, 250, 210), material = Enum.Material.Metal },
	lines = rgb(255, 232, 150),
	shot = "side",
	build = function(s)
		local gold, bronze, ink = rgb(240, 170, 48), rgb(150, 84, 26), rgb(50, 22, 10)
		local flat = A(PI / 2, 0, 0)
		R.turning(s, face(s, 0, s.high / 2 + 4, 128), {}, function(on, at)
			Kit.cylinder(on, "Rim", 186, 6, at * CF(0, 0, -4) * flat, gold, SOFT)
			Kit.cylinder(on, "Rim", 166, 6, at * CF(0, 0, -2) * flat, ink, SOFT)
			Kit.cylinder(on, "Face", 158, 6, at * flat, rgb(255, 214, 130), LIT)
			for k = 1, 12 do
				local main = k % 3 == 0
				Kit.block(on, "Hour", V(if main then 9 else 5, if main then 24 else 15, 2), at * A(0, 0, k / 12 * PI * 2) * CF(0, if main then 62 else 66, 3.4), ink, SOFT)
			end
		end)
		goes(s, 0.78)
		-- (Its hands.)
		for k = 1, 2 do
			R.turning(s, face(s, 0, s.high / 2 + 4, 120 - k * 2), { spin = V(0, 0, if k == 1 then -0.7 else -5) }, function(on, at)
				local long = if k == 1 then 44 else 70
				Kit.block(on, "Hand", V(9 - k * 2, long, 2), at * CF(0, long / 2 - 8, 0), rgb(170, 20, 24), LIT)
				R.spike(on, at * CF(0, long - 8, 0) * A(0, PI / 2, 0), 20 - k * 4, 16, rgb(170, 20, 24), LIT, true)
				Kit.cylinder(on, "Pin", 18 - k * 3, 3, at * flat, ink, SOFT)
			end)
			goes(s, 0.78)
		end
		-- (The works.)
		for k, x in { { -62, 14, 46, 60 }, { 66, 34, 38, 66 }, { -58, 74, 30, 48 }, { 60, 96, 52, 58 }, { -66, 130, 44, 66 } } do
			R.turning(s, face(s, x[1], x[2], x[3]), { spin = V(0, 0, if k % 2 == 0 then -1.1 else 1.3) }, function(on, at)
				wheel(on, at, x[4], 9, 6, if k % 2 == 0 then gold else rgb(214, 128, 40), if k % 2 == 0 then bronze else ink)
			end)
		end
	end,
	step = function(s, t, now)
		follow(s, t, now)
	end,
}

-- The gate: a ring with signs cut in it that the light comes through, and two doors of gold, shut till the cocoon's
-- nearly there.
local SIGNS = { -- (each a few strokes: from, to, across a square one wide. They don't say anything.)
	{ { -0.45, -0.1, 0, 0.5 }, { 0, 0.5, 0.45, -0.1 }, { -0.2, -0.45, 0.2, -0.45 } },
	{ { -0.1, 0.5, -0.35, 0 }, { -0.35, 0, 0.35, 0 }, { 0.35, 0, 0.1, -0.5 } },
	{ { 0, 0.5, 0.4, 0 }, { 0.4, 0, 0, -0.5 }, { -0.4, -0.3, -0.4, 0.3 } },
	{ { -0.45, 0.35, 0, -0.1 }, { 0, -0.1, 0.45, 0.35 }, { 0, -0.1, 0, -0.5 } },
}
local function stroke(on: Instance, at: CFrame, a: Vector3, b: Vector3, thick: number, colour: Color3)
	local d = b - a
	Kit.block(on, "Sign", V(thick, d.Magnitude + thick * 0.7, 1), at * CF((a + b) / 2) * A(0, 0, math.atan2(-d.X, d.Y)), colour, LIT)
end
local function sign(on: Instance, at: CFrame, big: number, thick: number, n: number, colour: Color3)
	for _, l in SIGNS[(n - 1) % #SIGNS + 1] do
		stroke(on, at, V(l[1], l[2], 0) * big, V(l[3], l[4], 0) * big, thick, colour)
	end
end
Fire.Goldgate = {
	name = "THE FORBIDDEN GATE",
	sky = { top = rgb(3, 1, 3), mid = rgb(26, 4, 2), low = rgb(196, 54, 2) },
	light = R.light(rgb(170, 116, 76), rgb(255, 214, 140), { bright = 3 }),
	skin = { wrap = rgb(255, 196, 60), edge = rgb(150, 70, 10), glow = rgb(255, 130, 20), material = Enum.Material.Metal },
	lines = rgb(255, 170, 50),
	shot = "side",
	build = function(s)
		local gold, old, glow, black = rgb(255, 190, 60), rgb(190, 112, 26), rgb(240, 120, 0), rgb(22, 8, 6)
		local flat = A(PI / 2, 0, 0)
		local mid = s.high / 2 + 8
		R.turning(s, face(s, 0, mid, 116), { spin = V(0, 0, 0.5) }, function(on, at)
			-- (What sticks out all round it: two to a bar.)
			for k = 1, 8 do
				Kit.block(on, "Ray", V(if k % 2 == 0 then 7 else 4, if k % 2 == 0 then 216 else 190, 2), at * CF(0, 0, -6) * A(0, 0, k / 8 * PI), if k % 2 == 0 then gold else glow, if k % 2 == 0 then SOFT else LIT)
			end
			Kit.cylinder(on, "Ring", 168, 6, at * CF(0, 0, -2) * flat, glow, LIT)
			Kit.cylinder(on, "Ring", 161, 6, at * CF(0, 0, -1) * flat, black, SOFT)
			Kit.cylinder(on, "Ring", 119, 6, at * flat, glow, LIT)
			for k = 1, 9 do
				sign(on, at * A(0, 0, (k - 1) / 9 * PI * 2) * CF(0, 70, 2.6), 15, 2.6, k, rgb(255, 176, 30))
			end
			-- (What's behind it.)
			Kit.cylinder(on, "Sun", 112, 6, at * CF(0, 0, 1) * flat, rgb(220, 60, 0), LIT)
			Kit.cylinder(on, "Sun", 88, 6, at * CF(0, 0, 2) * flat, rgb(255, 150, 10), LIT)
			Kit.cylinder(on, "Sun", 62, 6, at * CF(0, 0, 3) * flat, rgb(255, 240, 200), LIT)
		end)
		goes(s, 0.8)
		-- (The doors: each hung by its outside edge.)
		s.things.doors = {}
		for side = -1, 1, 2 do
			R.turning(s, face(s, side * 58, mid, 106), {}, function(on, at)
				for k = 1, 4 do
					local x = (k - 0.5) * 14.5
					Kit.block(on, "Door", V(14.5, 2 * math.sqrt(59 ^ 2 - (58 - x) ^ 2), 5 + k % 2 * 2), at * CF(-side * x, 0, 0), if k % 2 == 0 then gold else old, SOFT)
				end
				-- (Half an eye on each of them.)
				stroke(on, at * CF(0, 0, 4.4), V(-side * 56, 34, 0), V(-side * 14, 0, 0), 5, glow)
				stroke(on, at * CF(0, 0, 4.4), V(-side * 56, -34, 0), V(-side * 14, 0, 0), 5, glow)
				stroke(on, at * CF(0, 0, 4.4), V(-side * 53, 13, 0), V(-side * 53, -13, 0), 8, rgb(255, 60, 0))
			end)
			s.things.doors[if side < 0 then 1 else 2] = goes(s, 0.8)
		end
		-- (And fire, up both sides of it.)
		for k = 1, 6 do
			local side = if k % 2 == 0 then 1 else -1
			local out = 36 + (k - 1) // 2 * 26
			R.turning(s, face(s, side * out, mid - 82, 64 + k % 3 * 8), { sway = V(0, 0, 0.1), rate = 1.4, rise = 7 }, function(on, at)
				local long = 44 + out * 0.46
				blade(on, at * A(0, 0, -side * 0.12), 44, long, rgb(190, 26, 0), rgb(160, 14, 0))
				blade(on, at * CF(side * 3, 0, 1.2) * A(0, 0, side * 0.1), 24, long * 0.62, rgb(255, 128, 0), rgb(240, 96, 0))
			end)
			goes(s, 0.8)
		end
	end,
	step = function(s, t, now)
		follow(s, t, now, function()
			local open = ease((t - 0.3) / 0.36)
			for k, g: Goes in s.things.doors do
				g.turner.at *= A(0, (if k == 1 then -1 else 1) * open * 1.9, 0)
			end
		end)
	end,
}

-- The skull of the biggest thing there ever was, and it isn't as dead as all that.
Fire.Dragonbone = {
	name = "THE DRAGON'S JAWS",
	sky = { top = rgb(2, 2, 10), mid = rgb(4, 8, 30), low = rgb(6, 40, 100), stars = 26 },
	light = R.light(rgb(166, 164, 176), rgb(255, 248, 232), { bright = 3 }),
	skin = { wrap = rgb(232, 224, 204), edge = rgb(70, 64, 84), glow = rgb(60, 220, 255), material = Enum.Material.Limestone },
	lines = rgb(110, 226, 255),
	shot = "under",
	build = function(s)
		local bone, old, pit = rgb(255, 240, 204), rgb(206, 182, 146), rgb(4, 3, 12)
		local blue, pale = rgb(0, 110, 255), rgb(120, 230, 255)
		local function tooth(on: Instance, at: CFrame, wide: number, long: number)
			R.spike(on, at * A(0, PI / 2, 0), wide, long, bone, SOFT, true)
		end
		R.turning(s, face(s, 0, 92, 92), { sway = V(0.03, 0.05, 0), rate = 0.35 }, function(on, at)
			Kit.egg(on, "Skull", V(124, 84, 70), at * CF(0, 30, -22), old, SOFT)
			Kit.wedge(on, "Snout", V(36, 50, 56), at * CF(0, 16, 24) * A(0, PI, 0), bone, SOFT)
			Kit.block(on, "Lip", V(70, 16, 44), at * CF(0, -6, 18), old, SOFT)
			for side = -1, 1, 2 do
				Kit.egg(on, "Nose", V(22, 17, 24), at * CF(side * 10, 0, 46), bone, SOFT)
				Kit.egg(on, "Nostril", V(3.4, 9, 6), at * CF(side * 10, 1, 57) * A(0, 0, -side * 0.7), pit, LIT)
				Kit.block(on, "Brow", V(60, 13, 26), at * CF(side * 36, 46, 14) * A(0, side * 0.25, side * 0.46), bone, SOFT)
				Kit.egg(on, "Socket", V(46, 34, 20), at * CF(side * 35, 24, 12), pit, LIT)
				Kit.ball(on, "Eye", 20, at * CF(side * 32, 24, 20), blue, LIT)
				Kit.ball(on, "Eye", 11, at * CF(side * 31, 23, 27), WHITE, LIT)
				-- (What's burning in there.)
				for k = 1, 2 do
					R.spike(on, at * CF(side * 36, 25, 25 - k) * A(0, 0, -side * (1.35 - k * 0.45)) * A(0, PI / 2, 0), 20, 36 + k * 12, if k == 1 then blue else pale, LIT, true)
				end
				-- (Teeth, and two that are a good deal more than that.)
				for k, x in { { 9, 41, 7, 16 }, { 21, 40, 11, 36 }, { 32, 30, 8, 18 }, { 34, 14, 8, 15 } } do
					tooth(on, at * CF(side * x[1], -12, x[2]) * A(PI, 0, 0), x[3], x[4])
				end
				-- (A frill of spines, and horns.)
				for k = 1, 2 do
					tooth(on, at * CF(side * 50, 22 - k * 16, -20) * A(0, 0, -side * (1.3 + k * 0.28)), 18, 62 - k * 12)
				end
				local horn = at * CF(side * 40, 62, -20) * A(0, 0, -side * 0.9)
				for k = 1, 5 do
					local w = 27 - k * 4.2
					Kit.egg(on, "Horn", V(w, 48, w), horn * CF(0, 12, 0), bone:Lerp(pit, k / 9), SOFT)
					horn = horn * CF(0, 22, 0) * A(0, 0, side * 0.3)
				end
			end
		end)
		-- (The bottom jaw, on a hinge at the back.)
		R.turning(s, face(s, 0, 70, 120), {}, function(on, at)
			for side = -1, 1, 2 do
				Kit.block(on, "Jaw", V(13, 17, 80), at * CF(side * 30, 0, 38) * A(0, -side * 0.24, 0), old, SOFT)
				for k = 1, 3 do
					tooth(on, at * CF(side * (38 - k * 6), 6, 8 + k * 20), 10, if k == 3 then 28 else 15)
				end
			end
			Kit.egg(on, "Chin", V(50, 20, 26), at * CF(0, 0, 76), bone, SOFT)
			Kit.egg(on, "Throat", V(74, 62, 16), at * CF(0, 6, -6), blue, LIT)
			Kit.egg(on, "Throat", V(44, 36, 16), at * CF(0, 6, 2), pale, LIT)
		end)
		s.things.jaw = goes(s, 0)
	end,
	step = function(s, t, now)
		follow(s, t, now, function()
			-- (Wide open, and shut behind it.)
			s.things.jaw.turner.at *= A(0.68 - 0.5 * ease((t - 0.84) / 0.14), 0, 0)
		end)
	end,
	path = function(_s, t, now)
		local k = ease(t)
		return CF(math.sin(now * 3) * 0.7, 42 + 18 * t, -40 + 128 * k * t) * A(0.3 + math.sin(now * 5) * 0.12, now * 6, 0)
	end,
	view = function(_s, t, _now, _cocoon)
		return V(18 - 16 * t, 50 + 8 * t, -76 + 34 * ease(t)), V(0, 90 - 14 * t, 60)
	end,
}

-- Where they come from: cloud behind cloud behind cloud, each a colour of its own, like paper cut out and lit from
-- behind; and right down the middle of them, a new one.
Fire.Nebula = {
	name = "WHERE STARS ARE BORN",
	sky = { top = rgb(20, 10, 110), mid = rgb(255, 176, 60), low = rgb(60, 10, 120), disc = { colour = rgb(255, 250, 226), size = 0.3, x = 0.5, y = 0.42, ring = rgb(255, 224, 140) } },
	light = R.light(rgb(170, 130, 190), rgb(255, 220, 220), { bright = 2.4 }),
	skin = { wrap = rgb(255, 110, 220), edge = rgb(120, 30, 190), glow = rgb(255, 236, 150) },
	lines = rgb(255, 214, 240),
	shot = "side",
	build = function(s)
		local mid = s.high / 2 + 12
		-- (Nearest last: how far off it is, how high the hole in it is, and the two shades of it.)
		for k, x in {
			{ 168, 58, rgb(240, 110, 4), rgb(255, 146, 16) }, { 128, 62, rgb(210, 10, 96), rgb(240, 34, 126) },
			{ 88, 56, rgb(110, 6, 168), rgb(140, 16, 200) }, { 50, 54, rgb(12, 12, 120), rgb(22, 30, 170) },
		} :: { { any } } do
			R.turning(s, face(s, 0, mid, x[1]), { sway = V(0, 0, 0.05), rate = 0.3 + k * 0.05 }, function(on, at)
				for n = 1, 14 do
					local turn = (n + k * 0.37) / 14 * PI * 2
					local fat = x[2] * (0.72 + (n * 7 + k * 3) % 5 * 0.1)
					local out = x[2] * (1 + 0.1 * math.sin(n * 2.3 + k)) + fat * 0.4
					-- (Wider than it's high, as the screen is.)
					Kit.egg(on, "Cloud", V(fat * 1.15, fat, 8), at * CF(math.cos(turn) * out * 1.42, math.sin(turn) * out, n % 3 * 2), if n % 2 == 0 then x[3] else x[4], LIT)
				end
			end)
			goes(s, 0.9 - k * 0.035)
		end
		R.turning(s, face(s, 0, mid, 190), { spin = V(0, 0, 0.5) }, function(on, at)
			for k = 1, 4 do
				local long = if k % 2 == 0 then 190 else 96
				Kit.egg(on, "Ray", V(long * 0.06, long, 4), at * A(0, 0, k * PI / 4), rgb(255, 236, 170), LIT)
			end
			Kit.ball(on, "New", 36, at, WHITE, LIT)
		end)
		goes(s, 0.9)
		for k = 1, 5 do
			local side = if k % 2 == 0 then 1 else -1
			local cf, long = face(s, side * (20 + k * 31 % 22), k * 29 - 10, 30 + k * 13 % 30), 7 + k % 3 * 4
			Kit.egg(s.home, "Star", V(long * 0.14, long * 2, long * 0.14), cf, WHITE, LIT)
			Kit.egg(s.home, "Star", V(long * 2, long * 0.14, long * 0.14), cf, WHITE, LIT)
		end
	end,
	step = function(s, t, now)
		follow(s, t, now)
	end,
}

-- A star going off: small and quiet, and then not.
Fire.Nova = {
	name = "THE EXPLODING STAR",
	sky = { top = rgb(0, 0, 4), mid = rgb(6, 2, 14), low = rgb(0, 0, 4), stars = 90 },
	light = R.light(rgb(150, 110, 90), rgb(255, 230, 190), { bright = 2.4 }),
	skin = { wrap = rgb(56, 14, 20), edge = rgb(12, 2, 10), glow = rgb(255, 150, 20) }, -- (black, with all that behind it)
	lines = rgb(255, 236, 190),
	shot = "side",
	build = function(s)
		s.things.shells = {}
		-- (Every shell of it is always there, a long way off: what bursts is how fast it comes.)
		local function shell(spin: number, slow: number, near: number, build: (on: Model, at: CFrame) -> ())
			R.turning(s, face(s, 0, s.high / 2 + 4, 0), { spin = V(0, 0, spin) }, build)
			table.insert(s.things.shells, { g = goes(s, 0.86), slow = slow, near = near })
		end
		local function rays(on: Model, at: CFrame, count: number, from: number, long: number, wide: number, colour: Color3, shade: Color3, turn: number)
			for k = 1, count do
				local cf = at * A(0, 0, (k + turn) / count * PI * 2) * CF(0, from, 0)
				blade(on, cf, wide, long * (if k % 2 == 0 then 1 else 0.66), colour, shade)
			end
		end
		shell(0.25, 0.2, 128, function(on, at)
			rays(on, at, 12, 20, 150, 44, rgb(206, 22, 4), rgb(140, 4, 10), 0)
		end)
		shell(-0.3, 0.14, 120, function(on, at)
			rays(on, at, 12, 14, 104, 36, rgb(246, 96, 0), rgb(220, 50, 0), 0.5)
		end)
		shell(0.4, 0.08, 112, function(on, at)
			rays(on, at, 8, 14, 66, 32, rgb(255, 190, 40), rgb(250, 150, 10), 0)
			Kit.ball(on, "Heart", 70, at, rgb(255, 250, 232), LIT)
		end)
		shell(0.6, 0, 30, function(on, at)
			R.hoop(on, at, 132, 3.4, 3.4, { rgb(0, 90, 230), rgb(60, 170, 255) }, 20, LIT)
		end)
	end,
	step = function(s, t, now)
		follow(s, t, now, function()
			for _, x in s.things.shells do
				-- (How big it looks, out of one: a spark, and then nearly all of it at once.)
				local k = math.clamp((t - 0.14 - x.slow * 0.3) / (0.34 + x.slow), 0, 1)
				local size = 0.3 + 0.7 * (1 - (1 - k) ^ 3) + t * 0.16
				x.g.turner.at *= CF(0, 0, -((x.near + 22) / size - 22))
			end
		end)
	end,
}

return Fire
