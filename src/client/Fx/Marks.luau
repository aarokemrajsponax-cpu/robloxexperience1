--!strict
-- The marks a blow or an ability is made up of, each drawn with Fx/Ink: a star of needles, black swirling round it,
-- a ring, a glint, sparks, cracks in the floor, a bolt, a pillar of light, a circle of runes. Every one has black under
-- it, so it reads on grass, on snow and at night. Each is there, whole, the moment it's asked for (that's the
-- beat that's held), and only then flies apart.

local Ink = require(script.Parent.Ink)

local Marks = {}

local V = Vector3.new
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local BLACK = Ink.BLACK
-- (One in front of another: black, then colour, then white.)
local MID, TOP = -0.22, -0.44
local random = Random.new()

local function out(x: number): number
	return 1 - (1 - x) ^ 3
end
local function part(t: number, life: number): number
	return math.clamp(t / life, 0, 1)
end
-- There at once, past its size, and back.
local function pop(x: number): number
	return 1 + 2.9 * (x - 1) ^ 3 + 1.9 * (x - 1) ^ 2
end
Marks.out, Marks.pop, Marks.part = out, pop, part

export type Star = {
	n: number, r0: number, r1: number, w: number, colour: Color3, base: Color3?, life: number, edge: number?,
	turn: number?, even: boolean?, dir: number?, bias: number?, wait: number?, z: number?, bright: number?,
}
-- Needles, from near the middle out. `dir` and `bias`: longer on that side. `even`: all one length, none out of place.
function Marks.star(g: Ink.Group, o: Star)
	local edge, z = o.edge or 0.34, o.z or 0
	local list = {}
	local start = o.turn or random:NextNumber(0, TAU)
	for k = 1, o.n do
		local a = start + (k + (if o.even then 0 else random:NextNumber(-0.24, 0.24))) / o.n * TAU
		local long = o.r1 * (if o.even then 1 elseif k % 3 == 0 then random:NextNumber(0.92, 1.12) elseif k % 3 == 1 then random:NextNumber(0.5, 0.64) else random:NextNumber(0.68, 0.84))
		if o.dir and o.bias then
			long *= 1 + o.bias * math.cos(a - o.dir)
		end
		local under = if edge > 0 then Ink.stroke(g, BLACK) else nil
		local one = Ink.stroke(g, o.base or WHITE, o.colour, o.bright or 1.3)
		if not one then
			break
		end
		table.insert(list, { one = one, under = under, way = V(math.cos(a), math.sin(a), 0), long = math.max(long, o.r0 + 0.3), wide = o.w * (if o.even then 1 else random:NextNumber(0.75, 1.2)) })
	end
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		for _, n in list do
			if t < 0 or u >= 1 then
				Ink.hide(n.one)
				if n.under then
					Ink.hide(n.under)
				end
				continue
			end
			local far = n.long * (0.8 + 0.34 * out(u))
			local near = o.r0 + (far - o.r0) * u * u * 0.96
			local w = n.wide * (1 - 0.8 * u)
			Ink.line(n.one, n.way * near + V(0, 0, z + MID), n.way * far + V(0, 0, z + MID), w, 0)
			if n.under then
				Ink.line(n.under, n.way * (near - edge * 0.6) + V(0, 0, z), n.way * (far + edge * 1.8) + V(0, 0, z), w + edge * 1.7 * (1 - u * 0.5), 0)
			end
		end
	end)
end

-- The shape a comic puts behind a big one: fat points, all one colour, with a black edge right round it. It's there,
-- and then it's sucked in from the middle.
export type Bang = { n: number, r: number, colour: Color3, life: number, z: number?, edge: number?, dir: number?, bias: number?, wait: number? }
function Marks.bang(g: Ink.Group, o: Bang)
	local edge, z = o.edge or 0.45, o.z or 0.5
	local list = {}
	local start = random:NextNumber(0, TAU)
	for k = 1, o.n do
		local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, o.colour, nil, 1.1)
		if not under or not one then
			break
		end
		local a = start + (k + random:NextNumber(-0.16, 0.16)) / o.n * TAU
		local long = o.r * (if k % 2 == 0 then random:NextNumber(0.9, 1.12) else random:NextNumber(0.58, 0.72)) * (if o.dir and o.bias then 1 + o.bias * math.cos(a - o.dir) else 1)
		table.insert(list, { one = one, under = under, way = V(math.cos(a), math.sin(a), 0), long = long, wide = o.r * 0.78 * 9 / o.n * random:NextNumber(0.85, 1.15) })
	end
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		for _, n in list do
			if t < 0 or u >= 1 then
				Ink.hide(n.one)
				Ink.hide(n.under)
				continue
			end
			local far = n.long * (0.86 + 0.28 * out(u))
			local near = far * 0.92 * u ^ 1.5
			local w = n.wide * (1 - u) ^ 0.7
			Ink.line(n.one, n.way * near + V(0, 0, z + MID), n.way * far + V(0, 0, z + MID), w, 0)
			Ink.line(n.under, n.way * (near - edge * 0.4) + V(0, 0, z), n.way * (far + edge * 2) + V(0, 0, z), w + edge * 2 * (1 - u * 0.6), 0)
		end
	end)
end

export type Swirl = { n: number, r: number, w: number, colour: Color3?, life: number, sweep: number?, spin: number?, grow: number?, flat: number?, wait: number?, z: number?, turn: number? }
-- Brush strokes going round and round it, sharp at the tail, fat in the shoulder, sharp again at the head.
function Marks.swirl(g: Ink.Group, o: Swirl)
	local list = {}
	for k = 1, o.n do
		local tail, head = Ink.stroke(g, o.colour or BLACK), Ink.stroke(g, o.colour or BLACK)
		if not tail or not head then
			break
		end
		local lane = (k - 0.5) / o.n
		table.insert(list, {
			tail = tail, head = head, a = (o.turn or 0) + k * 2.39996, r = o.r * (0.72 + 0.62 * ((k * 0.618) % 1)),
			sweep = (o.sweep or 1.9) * random:NextNumber(0.75, 1.15), w = o.w * random:NextNumber(0.55, 1.15),
			spin = (o.spin or 3) * (1.25 - 0.5 * lane), x = random:NextNumber(-0.12, 0.12) * o.r, y = random:NextNumber(-0.12, 0.12) * o.r,
		})
	end
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		local e = out(u)
		for _, n in list do
			if t < 0 or u >= 1 then
				Ink.hide(n.tail)
				Ink.hide(n.head)
				continue
			end
			local r, a = n.r * (1 + (o.grow or 0.7) * e), n.a + n.spin * e
			local long = n.sweep * (1 - 0.55 * u * u)
			local w = n.w * (1 - u) ^ 0.8
			local joint = a + long * 0.68
			Ink.arc(n.tail, n.x, n.y, o.z or 0, r, a, joint, 0, w)
			Ink.arc(n.head, n.x, n.y, o.z or 0, r, joint, a + long, w, 0)
		end
	end)
end

export type Ring = { r0: number, r1: number, w: number, colour: Color3, life: number, edge: number?, wait: number?, inner: Color3?, x: number?, y: number?, z: number?, inward: boolean? }
-- A ring, spreading, in three strokes of the brush, each fat at one end; with black either side of it.
function Marks.ring(g: Ink.Group, o: Ring)
	local list = {}
	local edge, start = o.edge or 0.3, random:NextNumber(0, TAU)
	for k = 0, 2 do
		local under = if edge > 0 then Ink.stroke(g, BLACK) else nil
		local one = Ink.stroke(g, o.colour, nil, 1.2)
		if not one then
			break
		end
		table.insert(list, { one = one, under = under, a = k / 3 * TAU })
	end
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		local r = o.r0 + (o.r1 - o.r0) * (if o.inward then u * u else out(u))
		local w = o.w * (if o.inward then 0.35 + 0.65 * u else 1 - u)
		for _, n in list do
			if t < 0 or u >= 1 then
				Ink.hide(n.one)
				if n.under then
					Ink.hide(n.under)
				end
				continue
			end
			local a = start + n.a + 1.1 * u
			local rim = edge * (1 - u * 0.6)
			Ink.arc(n.one, o.x or 0, o.y or 0, (o.z or 0) + MID, r, a, a + TAU / 3 + 0.3, w * 1.25, 0)
			if n.under then
				Ink.arc(n.under, o.x or 0, o.y or 0, o.z or 0, r, a - 0.05, a + TAU / 3 + 0.36, w * 1.25 + rim * 1.5, rim * 0.4)
			end
		end
	end)
end

export type Glint = { r: number, w: number, life: number, colour: Color3?, tall: number?, turn: number?, edge: number?, wait: number?, x: number?, y: number?, spin: number? }
-- Four points of light, long ones across and shorter ones up.
function Marks.glint(g: Ink.Group, o: Glint)
	local list = {}
	local edge = o.edge or 0.3
	for k = 0, 3 do
		local under = if edge > 0 then Ink.stroke(g, BLACK) else nil
		local one = Ink.stroke(g, WHITE, o.colour or WHITE, 2.4)
		if not one then
			break
		end
		table.insert(list, { one = one, under = under, a = (o.turn or 0) + k * math.pi / 2, long = o.r * (if k % 2 == 0 then 1 else o.tall or 0.5) })
	end
	local mid = V(o.x or 0, o.y or 0, 0)
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		for _, n in list do
			if t < 0 or u >= 1 then
				Ink.hide(n.one)
				if n.under then
					Ink.hide(n.under)
				end
				continue
			end
			local a = n.a + (o.spin or 0) * u
			local way = V(math.cos(a), math.sin(a), 0)
			local w, long = o.w * (1 - u * u), n.long * (0.85 + 0.3 * out(u)) * (1 - u ^ 4)
			Ink.line(n.one, mid + V(0, 0, TOP), mid + way * long + V(0, 0, TOP), w, 0)
			if n.under then
				Ink.line(n.under, mid, mid + way * (long + edge * 2), w + edge * 1.6, 0)
			end
		end
	end)
end

export type Sparks = { n: number, speed: number, w: number, colour: Color3, tip: Color3?, life: number, fall: number?, dir: number?, spread: number?, r0: number?, wait: number?, edge: boolean? }
-- Flung off it: long while they're quick, and they fall.
function Marks.sparks(g: Ink.Group, o: Sparks)
	local list = {}
	for k = 1, o.n do
		local under = if o.edge then Ink.stroke(g, BLACK) else nil
		local one = Ink.stroke(g, o.colour, o.tip or WHITE, 1.8)
		if not one then
			break
		end
		local a = if o.dir then o.dir + random:NextNumber(-0.5, 0.5) * (o.spread or 2) else (k + random:NextNumber(-0.3, 0.3)) / o.n * TAU
		table.insert(list, { one = one, under = under, way = V(math.cos(a), math.sin(a), 0), speed = o.speed * random:NextNumber(0.55, 1.15), long = o.life * random:NextNumber(0.65, 1), w = o.w * random:NextNumber(0.6, 1.2) })
	end
	local fall = o.fall or 26
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		for _, n in list do
			local u = t / n.long
			if u < 0 or u >= 1 then
				Ink.hide(n.one)
				if n.under then
					Ink.hide(n.under)
				end
				continue
			end
			-- (Fast, and the air stops them.)
			local far = (o.r0 or 0) + n.speed * (1 - math.exp(-3.2 * t)) / 3.2
			local at = n.way * far - V(0, fall * t * t / 2, 0)
			local now = n.way * n.speed * math.exp(-3.2 * t) - V(0, fall * t, 0)
			local back = at - now * 0.055 - n.way * 0.2
			local w = n.w * (1 - u * u)
			Ink.line(n.one, back + V(0, 0, TOP), at + V(0, 0, TOP), 0, w)
			if n.under then
				Ink.line(n.under, back - (at - back) * 0.15, at + (at - back).Unit * 0.14, 0, w + 0.24)
			end
		end
	end)
end

-- White hot, in the middle. (With a black rim: on a pale floor, a white ball is nothing.)
export type Core = { r: number, life: number, colour: Color3?, rim: number?, wait: number?, swell: number? }
function Marks.core(g: Ink.Group, o: Core)
	local ball = Ink.part(g.show, "Ball", o.colour or WHITE, true)
	local rim: { Ink.Stroke } = {}
	if (o.rim or 0) > 0 then
		for _ = 1, 3 do
			local s = Ink.stroke(g, BLACK)
			if s then
				table.insert(rim, s)
			end
		end
	end
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		local r = o.r * (1 + (o.swell or 0.15) * out(u)) * (1 - u ^ 3)
		if t < 0 then
			r = 0
		end
		if ball then
			ball.Transparency = if r <= 0.03 then 1 else 0
			ball.Size = V(r * 2, r * 2, r * 2)
			ball.CFrame = g.at
		end
		for k, s in rim do
			if r <= 0.05 then
				Ink.hide(s)
			else
				local w = (o.rim :: number) * (1 - u)
				Ink.arc(s, 0, 0, 0, r + w * 0.3, k / 3 * TAU, (k + 1) / 3 * TAU + 0.02, w, w)
			end
		end
	end)
end

export type Bolt = { from: Vector3, to: Vector3, legs: number, jag: number, w: number, colour: Color3, life: number, wait: number?, edge: number?, again: number? }
-- A crooked line of light. It's somewhere else every so often, while it lasts.
function Marks.bolt(g: Ink.Group, o: Bolt)
	local edge = o.edge or 0.34
	local legs = {}
	for _ = 1, o.legs do
		local under, one = if edge > 0 then Ink.stroke(g, BLACK) else nil, Ink.stroke(g, WHITE, o.colour, 2.4)
		if not one then
			break
		end
		table.insert(legs, { under = under, one = one })
	end
	local spots: { Vector3 } = table.create(o.legs + 1, Vector3.zero)
	local n = #legs
	local way = o.to - o.from
	local side = if math.abs(way.Z) < way.Magnitude * 0.9 then V(-way.Y, way.X, 0).Unit else Vector3.xAxis
	local function crook()
		for k = 0, n do
			local x = k / math.max(1, n)
			local off = if k == 0 or k == n then 0 else (if k % 2 == 0 then 1 else -1) * o.jag * random:NextNumber(0.45, 1)
			spots[k + 1] = o.from + way * x + side * off
		end
	end
	crook()
	local moved = 0
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		local beat = math.floor(t / (o.again or 0.07))
		if beat ~= moved and t > 0 then
			moved = beat
			crook()
		end
		for k, l in legs do
			if t < 0 or u >= 1 then
				Ink.hide(l.one)
				if l.under then
					Ink.hide(l.under)
				end
				continue
			end
			local a, b = spots[k], spots[k + 1]
			local taper0, taper1 = 1 - 0.5 * (k - 1) / n, if k == n then 0.12 else 1 - 0.5 * k / n
			local w = o.w * (1 - u * u)
			Ink.line(l.one, a + V(0, 0, TOP), b + V(0, 0, TOP), w * taper0, w * taper1)
			if l.under then
				Ink.line(l.under, a, b, w * taper0 + edge, w * taper1 + edge)
			end
		end
	end)
end

export type Cracks = { n: number, r: number, w: number, colour: Color3, life: number, wait: number? }
-- The floor gives: black, crooked, with light down in it. (For a group that's flat on the floor.)
function Marks.cracks(g: Ink.Group, o: Cracks)
	local list = {}
	local start = random:NextNumber(0, TAU)
	for k = 1, o.n do
		local a = start + (k + random:NextNumber(-0.25, 0.25)) / o.n * TAU
		local long = o.r * random:NextNumber(0.7, 1.1)
		local was, legs = V(math.cos(a), math.sin(a), 0) * o.r * 0.12, {}
		for n = 1, 2 do
			local b = a + (if n % 2 == 0 then 1 else -1) * random:NextNumber(0.1, 0.32)
			local at = V(math.cos(b), math.sin(b), 0) * long * (if n == 1 then 0.55 else 1)
			local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, o.colour, nil, 1.5)
			if not under or not one then
				break
			end
			table.insert(legs, { under = under, one = one, a = was, b = at, w = if n == 1 then 1 else 0.6 })
			was = at
		end
		table.insert(list, legs)
	end
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		local run = out(part(t, 0.16))
		for _, legs in list do
			for n, l in legs do
				local x = math.clamp(run * 2 - (n - 1), 0, 1)
				if t < 0 or u >= 1 or x <= 0 then
					Ink.hide(l.one)
					Ink.hide(l.under)
					continue
				end
				local b = l.a:Lerp(l.b, x)
				local w = o.w * l.w
				local tip = if n == 2 then 0 else 0.6
				Ink.line(l.under, l.a, b, w + 0.35, (w + 0.35) * tip)
				Ink.fade(l.under, math.max(0, u - 0.6) / 0.4)
				-- (The light in it goes before the crack does.)
				local lit = w * math.max(0, 1 - u * 1.7)
				Ink.line(l.one, l.a + V(0, 0, MID), b + V(0, 0, MID), lit, lit * tip)
			end
		end
	end)
end

export type Pillar = { r: number, high: number, colour: Color3, life: number, wait: number?, edge: number?, foot: number? }
-- Up out of the floor, and as high as anybody can see: black at the sides, colour, white down the middle.
-- (For a group standing up, `at` the floor.)
function Marks.pillar(g: Ink.Group, o: Pillar)
	local under, one, core = Ink.stroke(g, BLACK), Ink.stroke(g, o.colour, nil, 1.3), Ink.stroke(g, WHITE, nil, 2.6)
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		if not under or not one or not core then
			return
		end
		if t < 0 or u >= 1 then
			Ink.hide(under)
			Ink.hide(one)
			Ink.hide(core)
			return
		end
		local up = o.high * out(part(t, 0.12))
		local w = o.r * 2 * (if t < 0.1 then 0.7 + 0.5 * pop(t / 0.1) else 1.2 - 1.2 * out((t - 0.1) / math.max(0.05, o.life - 0.1)) ^ 2)
		local foot = w * (o.foot or 1.25)
		Ink.line(under, V(0, 0, 0.3), V(0, up, 0.3), foot + (o.edge or 0.6), w * 0.8 + (o.edge or 0.6) * 0.6)
		Ink.fade(under, 0.25 + 0.75 * u)
		Ink.line(one, V(0, 0, MID), V(0, up, MID), foot, w * 0.8)
		Ink.fade(one, 0.1 + 0.9 * u * u)
		Ink.line(core, V(0, 0, TOP), V(0, up, TOP), foot * 0.5, w * 0.34)
		Ink.fade(core, u * u)
	end)
end

-- Ribbons going up round it, one after another.
export type Coil = { n: number, r: number, high: number, w: number, colour: Color3, life: number, wait: number?, turns: number?, edge: number?, down: boolean? }
function Marks.coil(g: Ink.Group, o: Coil)
	local list = {}
	local edge = o.edge or 0.24
	for k = 1, o.n do
		local under = if edge > 0 then Ink.stroke(g, BLACK) else nil
		local one = Ink.stroke(g, o.colour, WHITE, 1.5)
		if not one then
			break
		end
		table.insert(list, { one = one, under = under, k = k })
	end
	Ink.each(g.show, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		for _, n in list do
			-- (Each is a third of a turn round, seen from the side: it goes in front, and up.)
			local x = u * 1.5 - (n.k - 1) / #list * 0.5
			if t < 0 or x <= 0 or x >= 1 then
				Ink.hide(n.one)
				if n.under then
					Ink.hide(n.under)
				end
				continue
			end
			local way = if n.k % 2 == 0 then 1 else -1
			local y = o.high * (if o.down then 1 - x else x)
			local r = o.r * (0.55 + 0.75 * math.sin(x * math.pi))
			local a, b = V(-r * way, y, 0), V(r * way, y + r * 0.75, 0)
			local w = o.w * math.sin(math.min(1, x * 1.15) * math.pi)
			Ink.curve(n.one, a + V(0, 0, TOP), V(r * 0.5 * way, -r * 0.95, 0), b + V(0, 0, TOP), V(r * 0.2 * way, r * 1.1, 0), 0, w)
			if n.under then
				Ink.curve(n.under, a, V(r * 0.5 * way, -r * 0.95, 0), b, V(r * 0.2 * way, r * 1.1, 0), 0.06, w + edge * 1.6)
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- A circle of runes, turning on the floor. What's in the middle of it says whose it is.
---------------------------------------------------------------------------------------------------
-- Lines in a circle one across either way: { x0, y0, x1, y1, how wide it ends (1) }.
export type Sign = { { number } }
local function poly(n: number, r: number, skip: number?, turn: number?): Sign
	local list = {}
	for k = 0, n - 1 do
		local a, b = (turn or 0) + k / n * TAU, (turn or 0) + (k + (skip or 1)) / n * TAU
		table.insert(list, { math.cos(a) * r, math.sin(a) * r, math.cos(b) * r, math.sin(b) * r, 1 })
	end
	return list
end
Marks.poly = poly
export type Rune = { r: number, colour: Color3, pale: Color3, sign: Sign, life: number, spin: number?, ticks: number?, wait: number?, plain: boolean?, w: number? }
function Marks.rune(s: Ink.Show, at: Vector3, o: Rune, turn: number?)
	-- (Two that turn against each other: the rim, and what's in it.)
	local rim, mid = Ink.group(s, Ink.floor(at, turn)), Ink.group(s, Ink.floor(at, turn))
	local w = o.w or 0.34
	local rings, ticks, sign = {}, {}, {}
	for k = 0, 2 do
		local under, one = Ink.stroke(rim, BLACK), Ink.stroke(rim, o.colour, nil, 1.5)
		if one and under then
			table.insert(rings, { one = one, under = under, a = k / 3 * TAU })
		end
	end
	for k = 1, if o.plain then 0 else o.ticks or 8 do
		local one = Ink.stroke(rim, o.pale, nil, 1.5)
		if one then
			table.insert(ticks, { one = one, a = k / (o.ticks or 8) * TAU, long = if k % 2 == 0 then 0.16 else 0.09 })
		end
	end
	for _, l in o.sign do
		local under, one = Ink.stroke(mid, BLACK), Ink.stroke(mid, o.pale, nil, 1.7)
		if one and under then
			table.insert(sign, { one = one, under = under, l = l })
		end
	end
	local spin, drawn = o.spin or 1.4, -1
	Ink.each(s, function(t)
		t -= o.wait or 0
		local u = part(t, o.life)
		if t < 0 or u >= 1 then
			if drawn ~= -1 then
				drawn = -1
				for _, list in { rings, sign } :: { { any } } do
					for _, x in list do
						Ink.hide(x.one)
						Ink.hide(x.under)
					end
				end
				for _, x in ticks do
					Ink.hide(x.one)
				end
			end
			return
		end
		-- (Flung open, and it slows down.)
		local a = (turn or 0) + spin * (t + 1.6 * out(part(t, 0.5)))
		Ink.turn(rim, Ink.floor(at, a))
		Ink.turn(mid, Ink.floor(at, -a * 0.8))
		local size = pop(part(t, 0.2))
		local gone = math.max(0, (u - 0.72) / 0.28)
		local k = math.floor((size - gone * 0.3) * 40 + 0.5)
		if k == drawn then
			return
		end
		drawn = k
		local r, x = o.r * (k / 40), w * (1 - gone)
		for _, n in rings do
			Ink.arc(n.one, 0, 0, MID, r, n.a, n.a + TAU / 3 + 0.02, x, x)
			Ink.arc(n.under, 0, 0, 0, r, n.a, n.a + TAU / 3 + 0.02, x + 0.34 * (1 - gone), x + 0.34 * (1 - gone))
		end
		for _, n in ticks do
			local way = V(math.cos(n.a), math.sin(n.a), 0)
			Ink.line(n.one, way * r * (0.97 - n.long) + V(0, 0, MID), way * r * 0.93 + V(0, 0, MID), x * 0.5, x * 1.1)
		end
		for _, n in sign do
			local l = n.l
			local p, q = V(l[1] * r, l[2] * r, 0), V(l[3] * r, l[4] * r, 0)
			local tip = l[5] or 1
			Ink.line(n.one, p + V(0, 0, MID), q + V(0, 0, MID), x * 0.95, x * 0.95 * tip)
			Ink.line(n.under, p, q, x * 0.95 + 0.3 * (1 - gone), (x * 0.95 + 0.3 * (1 - gone)) * tip)
		end
	end)
end

return Marks
