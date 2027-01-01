--!strict
-- How every ability looks, the moment it's used; and how it looks to have it used on you.
--
-- Each has a sign of its own, which turns on the floor in a ring as it's done; two colours and black that are its
-- and nobody else's; and a shape in the air that couldn't be another's. First it gathers (a tenth of a second, no
-- more: it's already happened), then it goes, and then there's a little left over.
--
-- What lasts (a bubble, a pool, a block of ice) is Views/AbilityView's. How far one really reached is what's drawn on
-- the floor, so anybody can see whether they were near enough.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Blows = require(script.Parent.Blows)
local Effects = require(script.Parent.Effects)
local Ink = require(script.Parent.Ink)
local Marks = require(script.Parent.Marks)
local Slashes = require(script.Parent.Slashes)

local Casts = {}

local V, rgb = Vector3.new, Color3.fromRGB
local TAU = math.pi * 2
local WHITE, BLACK = Palette.White, Ink.BLACK

-- { one colour, the other }
local COLOURS: { [string]: { Color3 } } = {
	Dash = { rgb(40, 150, 255), rgb(190, 232, 255) },
	Repel = { rgb(255, 112, 30), rgb(255, 222, 90) },
	Magnet = { rgb(232, 34, 48), rgb(226, 236, 246) },
	Hop = { rgb(54, 220, 150), rgb(222, 255, 238) },
	Wind = { rgb(150, 232, 40), rgb(240, 255, 206) },
	Hook = { rgb(240, 176, 40), rgb(198, 206, 220) },
	Shield = { rgb(70, 176, 255), rgb(226, 246, 255) },
	Trap = { rgb(255, 172, 26), rgb(255, 232, 140) },
	Decoy = { rgb(140, 78, 236), rgb(226, 206, 255) },
	Swap = { rgb(255, 84, 176), rgb(70, 214, 236) },
	Grip = { rgb(255, 128, 32), rgb(206, 212, 224) },
	Helper = { rgb(255, 208, 44), rgb(86, 200, 255) },
	Comet = { rgb(255, 92, 24), rgb(255, 224, 110) },
	Guard = { rgb(255, 200, 60), rgb(168, 112, 255) },
	Glitch = { rgb(160, 60, 255), rgb(60, 240, 220) },
	Freeze = { rgb(112, 196, 255), rgb(236, 250, 255) },
}
Casts.COLOURS = COLOURS

-- What each has on the floor: lines in a circle that's 1 across from the middle, { from x, y, to x, y, how fat at the end }.
local function round(n: number, lines: { { number } }): Marks.Sign
	local all: Marks.Sign = {}
	for k = 0, n - 1 do
		local c, s = math.cos(k / n * TAU), math.sin(k / n * TAU)
		for _, l in lines do
			table.insert(all, { l[1] * c - l[2] * s, l[1] * s + l[2] * c, l[3] * c - l[4] * s, l[3] * s + l[4] * c, l[5] or 1 })
		end
	end
	return all
end
local SIGNS: { [string]: Marks.Sign } = {
	Dash = { { -0.5, -0.5, 0, 0.05 }, { 0.5, -0.5, 0, 0.05 }, { -0.5, 0, 0, 0.55 }, { 0.5, 0, 0, 0.55 } },
	Repel = round(8, { { 0.28, 0, 0.82, 0, 0 } }),
	Magnet = { { -0.5, 0.6, -0.5, 0 }, { -0.5, 0, -0.3, -0.42 }, { -0.3, -0.42, 0.3, -0.42 }, { 0.3, -0.42, 0.5, 0 }, { 0.5, 0, 0.5, 0.6 } },
	Hop = { { 0, -0.6, 0, 0.4 }, { -0.5, 0.05, 0, 0.65 }, { 0.5, 0.05, 0, 0.65 }, { -0.5, -0.62, 0.5, -0.62 } },
	Wind = { { -0.6, 0.34, 0.35, 0.34 }, { 0.35, 0.34, 0.55, 0.56, 0.3 }, { -0.45, 0, 0.62, 0 }, { -0.6, -0.34, 0.25, -0.34 }, { 0.25, -0.34, 0.45, -0.58, 0.3 } },
	Hook = { { 0, 0.66, 0, -0.3 }, { 0, -0.3, -0.24, -0.54 }, { -0.24, -0.54, -0.5, -0.36 }, { -0.5, -0.36, -0.5, -0.05, 0 }, { -0.22, 0.66, 0.22, 0.66 } },
	Shield = Marks.poly(6, 0.7),
	Trap = round(6, { { 0.42, 0, 0.21, 0.364 }, { 0.42, 0, 0.8, 0 } }),
	Decoy = { { -0.62, 0, -0.2, 0.5 }, { -0.2, 0.5, 0.22, 0 }, { 0.22, 0, -0.2, -0.5 }, { -0.2, -0.5, -0.62, 0 }, { 0.1, 0.4, 0.2, 0.5 }, { 0.2, 0.5, 0.62, 0 }, { 0.62, 0, 0.2, -0.5 }, { 0.2, -0.5, 0.1, -0.4 } },
	Swap = { { -0.55, 0.24, 0.5, 0.24 }, { 0.5, 0.24, 0.2, 0.52 }, { 0.55, -0.24, -0.5, -0.24 }, { -0.5, -0.24, -0.2, -0.52 } },
	Grip = { { -0.45, 0.1, 0.45, 0.1 }, { 0.45, 0.1, 0.45, -0.55 }, { 0.45, -0.55, -0.45, -0.55 }, { -0.45, -0.55, -0.45, 0.1 }, { -0.28, 0.1, -0.28, 0.45 }, { -0.28, 0.45, 0.28, 0.45 }, { 0.28, 0.45, 0.28, 0.1 }, { 0, -0.1, 0, -0.36 } },
	Helper = round(6, { { 0.44, 0, 0.22, 0.381 }, { 0.44, 0, 0.72, 0, 1.3 } }),
	Comet = round(4, { { 0.24, 0, 0.84, 0, 0 }, { 0.5, 0, 0.35, 0.35 }, { 0.35, 0.35, 0, 0.5 } }),
	Guard = { { -0.52, 0.5, 0.52, 0.5 }, { 0.52, 0.5, 0.52, -0.02 }, { 0.52, -0.02, 0, -0.64 }, { 0, -0.64, -0.52, -0.02 }, { -0.52, -0.02, -0.52, 0.5 }, { -0.3, -0.06, 0, 0.24 }, { 0.3, -0.06, 0, 0.24 } },
	Glitch = { { -0.55, 0.5, 0.1, 0.5 }, { 0.3, 0.36, 0.56, 0.36 }, { 0.56, 0.36, 0.56, -0.1 }, { 0.42, -0.24, 0.42, -0.54 }, { 0.42, -0.54, -0.2, -0.54 }, { -0.4, -0.4, -0.66, -0.4 }, { -0.66, -0.4, -0.66, 0.1 }, { -0.5, 0.2, -0.5, 0.5 } },
	Freeze = round(6, { { 0, 0, 0.8, 0 }, { 0.5, 0, 0.66, 0.2 }, { 0.5, 0, 0.66, -0.2 } }),
}
Casts.SIGNS = SIGNS

local ARROW: Marks.Sign = { { -1, -0.7, 0, 0.5 }, { 1, -0.7, 0, 0.5 } }

type Cast = {
	kind: string, s: Ink.Show, at: Vector3, look: Vector3, turn: number, level: number, own: boolean, a: Color3, b: Color3,
	g: Ink.Group, up: Ink.Group, foot: Ink.Group, reach: number, root: BasePart?,
}
-- How far something's true reach is, in one stroke round the floor as it goes by.
local function wave(c: Cast, r: number, colour: Color3, life: number, w: number?, wait: number?)
	Marks.ring(c.foot, { r0 = 2, r1 = r, w = w or 1.2, colour = colour, life = life, edge = 0.5, wait = wait })
end
-- Links, one after another, between two places.
local function chain(c: Cast, from: Vector3, to: Vector3, n: number, life: number, out: number)
	local g = Ink.group(c.s, CFrame.new(from))
	local gap = to - from
	for k = 1, n do
		local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, if k % 2 == 0 then c.a else c.b, nil, 1.3)
		if under and one then
			local p, q = gap * ((k - 1) / n), gap * ((k - 0.25) / n)
			Ink.each(c.s, function(t)
				local u = Marks.part(t - k / n * out, life)
				if t < k / n * out or u >= 1 then
					Ink.hide(one)
					Ink.hide(under)
					return
				end
				-- (It snaps tight, and hums.)
				local shake = V(0, math.sin(t * 60 + k * 2) * 0.35 * (1 - u), 0)
				local w = (if k % 2 == 0 then 0.95 else 0.42) * (1 - u ^ 3)
				Ink.line(one, p + shake + V(0, 0.06, 0), q + shake + V(0, 0.06, 0), w, w)
				Ink.line(under, p + shake, q + shake, w + 0.4, w + 0.4)
			end)
		end
	end
end
-- Squares, on and off, never where they were.
local function squares(c: Cast, n: number, r: number, high: number, life: number)
	for k = 1, n do
		local p = Ink.part(c.s, "Chip", if k % 4 == 0 then BLACK elseif k % 2 == 0 then c.b else c.a, k % 4 ~= 0)
		if p then
			local beat = -1
			Ink.each(c.s, function(t)
				local u = Marks.part(t, life)
				local now = math.floor(t / 0.06)
				if u >= 1 then
					p.Transparency = 1
				elseif now ~= beat then
					beat = now
					local a = (k * 0.618 + now * 0.37) * TAU
					local far = r * math.floor((0.25 + 0.75 * Marks.out(u)) * 6 * (0.6 + 0.4 * ((k * 0.37 + now * 0.19) % 1))) / 6
					local size = (0.5 + 1.5 * ((k * 0.73 + now * 0.31) % 1)) * (1 - 0.6 * u)
					p.Size = V(size * 1.6, size * 0.7, size * 0.5)
					p.CFrame = c.up.at * CFrame.new(math.cos(a) * far, 0.6 + high * ((k * 0.29 + now * 0.43) % 1), math.sin(a) * far)
					p.Transparency = if (k + now) % 5 == 0 then 1 else 0
				end
			end)
		end
	end
end

-- What's its own, in the air. (The sign on the floor's done for all of them.)
local SHOWS: { [string]: (c: Cast) -> () } = {
	-- Gone, before you've looked: a lance of it all the way they went, and arrowheads hung along it.
	Dash = function(c)
		local g = Ink.group(c.s, CFrame.lookAt(c.at, c.at + c.look))
		for k = -1, 1 do
			local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, if k == 0 then WHITE else c.a, c.b, if k == 0 then 2 else 1.3)
			if under and one then
				Ink.each(c.s, function(t)
					local u = Marks.part(t, 0.42)
					local far, near = -c.reach * Marks.out(math.min(1, u * 2.4)), -c.reach * u * u * 0.9
					local x, y, w = k * 1.5, if k == 0 then 0 else -1.1, (if k == 0 then 1.5 else 0.8) * (1 - u)
					Ink.line(one, V(x, y + 0.08, near), V(x * 0.4, y + 0.08, far), w, 0)
					Ink.line(under, V(x, y, near + 0.4), V(x * 0.4, y, far - 1), w + 0.5 * (1 - u), 0)
				end)
			end
		end
		for k = 1, if c.level == 3 then 5 else 3 do
			-- (Flat on the floor, like the ones on a road, and lit one after another.)
			local spot = c.at - V(0, 2.3, 0) + c.look * (k * c.reach * 0.19 + 1)
			Marks.held(Ink.group(c.s, Ink.floor(spot, c.turn + math.pi)), { sign = ARROW, r = 3.3 - k * 0.2, w = 1.35, colour = if k % 2 == 0 then c.b else c.a, tip = WHITE, life = 0.5, wait = k * 0.03, grow = 0.1, edge = 0.5 })
		end
		Marks.puffs(c.g, { n = if c.level == 3 then 5 else 3, r = 1.5, colour = WHITE, pale = c.b, spread = 2.4, life = 0.4, flat = 0.3 })
	end,
	-- Everything away from them, all round: in for a moment, and then a wall of it going out as far as it goes.
	Repel = function(c)
		Marks.ring(c.g, { r0 = 6, r1 = 1, w = 0.9, colour = c.b, life = 0.12, inward = true })
		Marks.wall(c.up, { n = if c.level == 3 then 18 else 10, r0 = 2, r1 = c.reach, high = 5, w = 2.1, colour = c.a, pale = c.b, life = 0.5, lean = 0.75, wait = 0.05 })
		wave(c, c.reach, c.a, 0.5, 1.5, 0.05)
		wave(c, c.reach * 0.72, WHITE, 0.45, 0.8, 0.12)
		Marks.star(c.g, { n = 12, r0 = 2, r1 = 7.5, w = 0.9, colour = c.a, base = c.b, life = 0.32, wait = 0.05, even = true })
	end,
	-- A great red horseshoe over their head, sparks across the ends, and everything coming in.
	Magnet = function(c)
		local y = 7.4
		local shoe = Ink.group(c.s, c.g.at * CFrame.new(0, y - 1.4, 0))
		for n, colour in { BLACK, c.a, c.b } do
			for side = -1, 1, 2 do
				local bow, leg = Ink.stroke(shoe, colour), Ink.stroke(shoe, colour)
				if bow and leg then
					local more, z = if n == 1 then 0.55 else 0, (n - 1) * -0.1
					Ink.each(c.s, function(t)
						local u = Marks.part(t, 0.9)
						local r, w = 1.9 * (if t < 0.12 then 0.5 + 0.55 * Marks.pop(t / 0.12) else 1.05), 1.25 * (1 - u ^ 4)
						local buzz = math.sin(t * 70) * 0.06 * (1 - u)
						-- (Upside down, with its two ends to the floor; and the ends are white.)
						if n < 3 then
							Ink.arc(bow, buzz, 0, z, r, math.pi / 2, math.pi / 2 - side * math.pi / 2, w + more, w + more)
							Ink.line(leg, V(side * r + buzz, 0, z), V(side * r + buzz, -2 - more * 0.5, z), w + more, w + more)
						else
							Ink.hide(bow)
							Ink.line(leg, V(side * r + buzz, -1.3, z), V(side * r + buzz, -2, z), w, w)
						end
					end)
				end
			end
		end
		Marks.bolt(shoe, { from = V(-1.9, -2.3, -0.3), to = V(1.9, -2.3, -0.3), legs = 4, jag = 0.8, w = 0.4, colour = c.b, life = 0.7, again = 0.06 })
		for k = 1, if c.level == 3 then 3 else 2 do
			Marks.ring(c.foot, { r0 = math.min(c.reach, 18), r1 = 1.5, w = 1, colour = if k == 2 then c.b else c.a, life = 0.5, wait = (k - 1) * 0.14, inward = true })
		end
	end,
	-- A spring, let go.
	Hop = function(c)
		Marks.wall(c.up, { n = if c.level == 3 then 12 else 7, r0 = 1, r1 = 7, high = 2.6, w = 1.5, colour = c.a, pale = c.b, life = 0.4, lean = 1.1 })
		Marks.coil(c.up, { n = if c.level == 3 then 6 else 4, r = 2.5, high = 13, w = 1.2, colour = c.a, pale = c.b, life = 0.7, spin = 11, flare = -0.5 })
		for k = 1, if c.level == 3 then 3 else 2 do
			Marks.held(c.g, { sign = { { -1, -0.6, 0, 0.4 }, { 1, -0.6, 0, 0.4 } }, r = 2.1, w = 0.9, colour = if k == 2 then c.b else c.a, tip = WHITE, life = 0.42, y = k * 2.6, rise = 5, wait = k * 0.05 })
		end
		wave(c, 8, c.b, 0.4, 0.9)
	end,
	-- Green ribbons winding up round them, and going with them for a while.
	Wind = function(c)
		local root = c.root
		if root then
			Ink.each(c.s, function()
				if root.Parent then
					Ink.turn(c.up, CFrame.new(root.CFrame.Position - V(0, 2.75, 0)) * c.up.at.Rotation)
				end
			end)
		end
		Marks.coil(c.up, { n = if c.level == 3 then 8 else 4, r = 3, high = 8, w = 1.1, colour = c.a, pale = c.b, life = 1.25, spin = 12, flare = 0.5 })
		Marks.swirl(c.foot, { n = 4, r = 5, w = 1.1, colour = c.a, life = 0.6, spin = 5, sweep = 1.7 })
		Marks.ring(c.g, { r0 = 1.5, r1 = 6, w = 0.8, colour = c.b, life = 0.35 })
	end,
	-- (Out goes the line. What's on the end of it is ON.hooked's.)
	Hook = function(c)
		chain(c, c.at, c.at + c.look * c.reach * 0.62, if c.level == 3 then 11 else 6, 0.34, 0.12)
		Marks.star(c.g, { n = 7, r0 = 1, r1 = 4, w = 0.7, colour = c.a, life = 0.24 })
	end,
	-- Plates of it, slamming shut round them.
	Shield = function(c)
		Marks.held(c.g, { sign = SIGNS.Shield, r = 7.6, w = 0.7, colour = c.a, tip = c.b, life = 0.6, grow = -0.18, turn = math.pi / 6 })
		for k = 1, if c.level == 3 then 6 else 3 do
			local a = k / 6 * TAU + math.pi / 6
			Marks.held(c.g, { sign = SIGNS.Shield, r = 2, w = 0.36, colour = WHITE, tip = c.a, life = 0.5, x = math.cos(a) * 4.1, y = math.sin(a) * 4.1, wait = 0.04 + k * 0.025, turn = math.pi / 6, edge = 0.26 })
		end
		wave(c, 8, c.b, 0.4)
	end,
	-- A splat, and the honeycomb it's out of.
	Trap = function(c)
		for k = 1, if c.level == 3 then 9 else 5 do
			local a = k / 9 * TAU * (if c.level == 3 then 1 else 9 / 5)
			local under, one = Ink.stroke(c.up, BLACK), Ink.stroke(c.up, c.a, c.b, 1.2)
			if under and one then
				local way = V(math.cos(a), 0, math.sin(a))
				Ink.each(c.s, function(t)
					local u = Marks.part(t, 0.55)
					local far = way * (1 + 5 * Marks.out(u))
					-- (Up and over and down again, in strings, with a fat drop on the end.)
					local high = 4 * u * (1 - u) * (2.6 + k % 3) + 0.25
					local w = 1.15 * (1 - u ^ 3)
					Ink.curve(one, way * 0.6 + V(0, 0.35, -0.12), V(0, high * 0.9, 0), far + V(0, high, -0.12), way * 1.6 + V(0, 0.2 - u * 2, 0), 0.1, w)
					Ink.curve(under, way * 0.6 + V(0, 0.3, 0), V(0, high * 0.9, 0), far * 1.04 + V(0, high, 0), way * 1.6 + V(0, 0.2 - u * 2, 0), 0.35, w + 0.4)
				end)
			end
		end
		wave(c, c.reach + 1, c.a, 0.45, 1.3)
	end,
	-- A puff of purple, and two of them come out of it.
	Decoy = function(c)
		Marks.puffs(c.g, { n = if c.level == 3 then 9 else 5, r = 3, colour = c.a, pale = c.b, spread = 3.1, life = 0.75, rise = 1.6 })
		for side = -1, 1, 2 do
			local g = Ink.group(c.s, c.g.at)
			local from = c.g.at
			Ink.each(c.s, function(t)
				Ink.turn(g, from * CFrame.new(side * (0.5 + 4.6 * Marks.out(Marks.part(t, 0.5))), 0, -0.5))
			end)
			Marks.ring(g, { r0 = 3.4, r1 = 3, w = 0.75, colour = if side < 0 then c.b else c.a, life = 0.6 })
			Marks.held(g, { sign = { { -0.5, 0.15, -0.16, 0.15 }, { 0.16, 0.15, 0.5, 0.15 }, { -0.35, -0.4, 0.35, -0.4 } }, r = 2, w = 0.5, colour = WHITE, life = 0.55, edge = 0.28 })
		end
	end,
	-- A ring round this one, and a ring round that one. (Casts.swapped draws the other, and what's between.)
	Swap = function(c)
		Marks.swirl(c.g, { n = 2, r = 4.2, w = 1.3, colour = c.a, life = 0.5, spin = 6, sweep = 1.9 })
		Marks.swirl(c.g, { n = 2, r = 3.1, w = 1, colour = c.b, life = 0.5, spin = -6, sweep = 1.9, z = -0.2 })
	end,
	-- Iron, clapped on from both sides; and a padlock.
	Grip = function(c)
		local high = 4.6
		for side = -1, 1, 2 do
			for k, l in { { 1, 1.9, 1, -1.9 }, { 1, 1.9, 0.35, 1.9 }, { 1, -1.9, 0.35, -1.9 } } do
				local under, one = Ink.stroke(c.g, BLACK), Ink.stroke(c.g, if k == 1 then c.b else c.a, nil, 1.2)
				if under and one then
					Ink.each(c.s, function(t)
						local u = Marks.part(t, 0.75)
						local shut = Marks.part(t, 0.1) ^ 2
						local x = (7 - 4.1 * shut + 0.3 * math.sin(t * 50) * math.exp(-t * 14)) * side
						local w = 0.95 * (1 - u ^ 4)
						local p, q = V(x * l[1], l[2] + high, -0.2), V(x * l[3], l[4] + high, -0.2)
						Ink.line(one, p, q, w, w)
						Ink.line(under, p + V(0, 0, 0.2), q + V(0, 0, 0.2), w + 0.5 * (1 - u ^ 4), w + 0.5 * (1 - u ^ 4))
					end)
				end
			end
		end
		local top = Ink.group(c.s, c.g.at * CFrame.new(0, high, -0.4))
		Marks.star(top, { n = 10, r0 = 1.2, r1 = 5.5, w = 0.7, colour = c.a, life = 0.3, wait = 0.08, even = true })
		Marks.held(top, { sign = SIGNS.Grip, r = 2.6, w = 0.5, colour = c.b, tip = WHITE, life = 0.6, wait = 0.1 })
		wave(c, 7, c.a, 0.4)
	end,
	-- Beamed down, in front of a turning cog.
	Helper = function(c)
		Marks.pillar(c.up, { r = 1.5, high = 46, colour = c.b, life = 0.6 })
		Marks.held(c.g, { sign = SIGNS.Helper, r = 5.4, w = 0.95, colour = c.a, tip = c.b, life = 0.75, spin = 2.6, y = 1 })
		Marks.ring(c.g, { r0 = 1.2, r1 = 1.5, w = 0.8, colour = c.a, life = 0.7, y = 1 })
		wave(c, 8, c.a, 0.45)
	end,
	-- They've called it: a line of fire going up to fetch it.
	Comet = function(c)
		local under, one = Ink.stroke(c.up, BLACK), Ink.stroke(c.up, c.b, c.a, 1.8)
		if under and one then
			Ink.each(c.s, function(t)
				local u = Marks.part(t, 0.5)
				local near, far = 60 * u * u, 4 + 56 * Marks.out(math.min(1, u * 1.8))
				local w = 1.6 * (1 - u)
				Ink.line(one, V(0, near, -0.2), V(0, far, -0.2), w * 0.3, w)
				Ink.line(under, V(0, near, 0), V(0, far + 1, 0), w * 0.3 + 0.3, w + 0.5)
			end)
		end
		Marks.wall(c.up, { n = if c.level == 3 then 10 else 6, r0 = 2.6, r1 = 3.4, high = 4.4, w = 1.5, colour = c.a, pale = c.b, life = 0.6, lean = 0.1 })
		Marks.star(c.g, { n = 9, r0 = 1.2, r1 = 5, w = 0.8, colour = c.a, base = c.b, life = 0.3 })
	end,
	-- A sword of light, down out of the sky, point first.
	Guard = function(c)
		local g = Ink.group(c.s, c.up.at * CFrame.new(0, 0, -0.5))
		for _, l in { { 0, 1.2, 0, 11, 0.2, 2.3 }, { -2.6, 11, 2.6, 11, 1.1, 1.1 }, { 0, 11, 0, 13.6, 0.9, 0.9 } } do
			local blade = l[5] < 1 and l[6] > 2
			local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, if blade then WHITE else c.a, if blade then c.b else c.a, if blade then 1.9 else 1.3)
			if under and one then
				Ink.each(c.s, function(t)
					local u = Marks.part(t, 0.95)
					local down = 34 * (1 - Marks.part(t, 0.13)) ^ 1.5
					local thin = 1 - u ^ 3
					local p, q = V(l[1], l[2] + down, -0.2), V(l[3], l[4] + down, -0.2)
					Ink.line(one, p, q, l[5] * thin, l[6] * thin)
					Ink.line(under, p + V(0, -0.5, 0.2), q + V(0, 0.25, 0.2), (l[5] + 0.5) * thin, (l[6] + 0.55) * thin)
				end)
			end
		end
		Marks.cracks(c.foot, { n = if c.level == 3 then 7 else 4, r = 7, w = 0.45, colour = c.b, life = 0.9, wait = 0.12 })
		Marks.star(Ink.group(c.s, c.g.at * CFrame.new(0, -1.8, 0)), { n = 9, r0 = 0.8, r1 = 5.5, w = 0.7, colour = c.a, life = 0.3, wait = 0.12 })
		wave(c, 9, c.a, 0.45, 1, 0.12)
	end,
	-- The picture's broken. Square, in steps, and the colours have come apart.
	Glitch = function(c)
		squares(c, if c.level == 3 then 20 else 9, math.min(c.reach, 15), 6, 0.75)
		for n, colour in { BLACK, c.a, c.b } do
			for k = 0, 7 do
				local one = Ink.stroke(c.foot, colour, nil, if n == 1 then 1 else 1.5)
				if one then
					local p, q = (k + 0.5) / 8 * TAU, (k + 1.5) / 8 * TAU
					Ink.each(c.s, function(t)
						local u = Marks.part(t - n * 0.03, 0.55)
						-- (Corners, and it gets bigger in eight jumps, not smoothly: but it stops where the real thing does.)
						local r = c.reach * 1.04 * math.ceil(Marks.out(u) * 8) / 8
						local off = V(if n == 2 then -0.7 elseif n == 3 then 0.7 else 0, 0, -0.1 * (n - 1))
						local w = (if n == 1 then 2 else 0.8) * (1 - u)
						Ink.line(one, V(math.cos(p) * r, math.sin(p) * r, 0) + off, V(math.cos(q) * r, math.sin(q) * r, 0) + off, w, w)
					end)
				end
			end
		end
		for k = 1, if c.level == 3 then 6 else 3 do
			local under, one = Ink.stroke(c.g, BLACK), Ink.stroke(c.g, if k % 2 == 0 then c.b else c.a, nil, 1.6)
			if under and one then
				Ink.each(c.s, function(t)
					local u = Marks.part(t, 0.5)
					local beat = math.floor(t / 0.06)
					local y, x = -2.4 + 5.6 * ((k * 0.41 + beat * 0.23) % 1), 2.6 * ((k * 0.67 + beat * 0.39) % 1) - 1.3
					local long, w = (1.4 + 3 * ((k * 0.3 + beat * 0.7) % 1)) * (1 - u * 0.5), 0.55 * (if u >= 1 then 0 else 1 - u * 0.6)
					if u >= 1 then
						Ink.hide(one)
						Ink.hide(under)
					else
						Ink.line(one, V(x - long, y, -0.6), V(x + long, y, -0.6), w, w)
						Ink.line(under, V(x - long - 0.25, y, -0.4), V(x + long + 0.25, y, -0.4), w + 0.4, w + 0.4)
					end
				end)
			end
		end
	end,
	-- Winter: a flake as big as a house for a moment, and ice running out along the floor as far as it goes.
	Freeze = function(c)
		Marks.held(c.g, { sign = SIGNS.Freeze, r = 7.5, w = 0.62, colour = WHITE, tip = c.a, life = 0.55, spin = 0.5, grow = 0.3 })
		Marks.wall(c.up, { n = if c.level == 3 then 22 else 10, r0 = 3, r1 = c.reach, high = 5.5, w = 1.9, colour = c.a, pale = c.b, life = 0.8, lean = 0.28, stay = 0.5 })
		wave(c, c.reach, c.b, 0.55, 1.4)
		wave(c, c.reach * 0.6, c.a, 0.5, 0.8, 0.08)
	end,
}
local LIFE: { [string]: number } = { Wind = 1.3, Guard = 1.3, Freeze = 1.3, Magnet = 1.1 }

-- Somebody's used one. `look`: the way they're facing. `root`: them, if what it draws goes along with them.
function Casts.cast(kind: string, at: Vector3, look: Vector3, own: boolean, root: BasePart?): number
	local show = SHOWS[kind]
	local level = Blows.level(at, own)
	if not show or level == 0 then
		return 0
	end
	local s = Ink.begin(LIFE[kind] or 1.1, level)
	if not s then
		return 0
	end
	local flat = V(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else V(0, 0, -1)
	local g, feet = Ink.group(s, Ink.facing(at) * CFrame.new(0, 0, -1)), at - V(0, 2.5, 0)
	local away = g.at.LookVector
	local turn = math.atan2(-flat.X, -flat.Z)
	local c: Cast = {
		kind = kind, s = s, at = at, look = flat, turn = turn, level = level, own = own, a = COLOURS[kind][1], b = COLOURS[kind][2], g = g,
		up = Ink.group(s, CFrame.new(feet) * CFrame.Angles(0, math.atan2(away.X, away.Z) + math.pi, 0)), foot = Ink.group(s, Ink.floor(feet + V(0, 0.1, 0))),
		reach = (Config.Abilities[kind].reach or 8) :: number, root = root,
	}
	if level == 1 then
		-- (Across the arena: a ring in its colour, and a wink of it.)
		Marks.ring(c.foot, { r0 = 1, r1 = 6, w = 1, colour = c.a, life = 0.5, edge = 0.4 })
		Marks.star(g, { n = 5, r0 = 0.8, r1 = 3.6, w = 0.7, colour = c.a, base = c.b, life = 0.28, edge = 0 })
		return level
	end
	local flies = kind == "Dash" or kind == "Hook"
	Marks.rune(s, feet, { r = if level == 3 then 5.6 else 4.4, colour = c.a, pale = c.b, sign = SIGNS[kind], life = if level == 3 then 1.05 else 0.75, spin = if flies then 0 else 1.3, ticks = if level == 3 then 10 else 6, w = 0.36 }, turn + math.pi)
	if not Effects.calm then
		Marks.swirl(g, { n = if level == 3 then 3 else 1, r = 4, w = 1, life = 0.4, spin = 2.6 })
	end
	Marks.core(g, { r = 1.3, life = 0.13, rim = 0.35 })
	show(c)
	return level
end

-- ...and it's got somebody. `from`: whoever did it. Whoever it was done to sees it all the way round their screen.
function Casts.met(kind: string, there: Vector3, from: Vector3?, own: boolean, me: boolean)
	local level = Blows.level(there, own or me)
	local s = if level > 0 then Ink.begin(1, level) else nil
	if not s then
		return
	end
	local colours = COLOURS[kind] or COLOURS.Repel
	local a, b = colours[1], colours[2]
	local g, feet = Ink.group(s, Ink.facing(there) * CFrame.new(0, 0, -1.3)), there - V(0, 2.5, 0)
	local up, foot = Ink.group(s, CFrame.new(feet)), Ink.group(s, Ink.floor(feet + V(0, 0.1, 0)))
	local away = g.at.LookVector
	Ink.turn(up, CFrame.new(feet) * CFrame.Angles(0, math.atan2(away.X, away.Z) + math.pi, 0))
	if level == 1 then
		Marks.star(g, { n = 5, r0 = 0.8, r1 = 3.4, w = 0.7, colour = a, base = b, life = 0.28, edge = 0 })
		return
	end
	Ink.hold(s, if Effects.calm then 0 else 0.05)
	-- (Its sign, slapped on them: there's no asking what that was.)
	Marks.held(g, { sign = SIGNS[kind], r = if me then 4.4 else 3.6, w = 0.5, colour = WHITE, tip = a, life = 0.55, y = if me then 0 else 1, grow = 0.25 })
	Marks.star(g, { n = if level == 3 then 11 else 6, r0 = 1.4, r1 = 5.6, w = 0.8, colour = a, base = b, life = 0.32 })
	if not Effects.calm then
		Marks.swirl(g, { n = if level == 3 then 4 else 2, r = 3.6, w = 1.1, life = 0.42, spin = 3 })
	end
	if kind == "Freeze" then
		Marks.wall(up, { n = if level == 3 then 11 else 6, r0 = 3.4, r1 = 2.6, high = 6, w = 1.7, colour = a, pale = b, life = 0.9, lean = -0.05, stay = 0.6 })
	elseif kind == "Trap" then
		for k = 1, if level == 3 then 7 else 4 do
			local way = V(math.cos(k / 7 * TAU), 0, math.sin(k / 7 * TAU))
			local under, one = Ink.stroke(up, BLACK), Ink.stroke(up, a, b, 1.2)
			if under and one then
				Ink.each(s, function(t)
					-- (Strings of it, off the floor and up to their knees; they stretch, and hold.)
					local u = Marks.part(t, 0.85)
					local y = 2.6 + math.sin(t * 16 + k) * 0.5 * (1 - u)
					local w = 0.9 * (1 - u ^ 3)
					Ink.curve(one, way * 3.3 + V(0, 0.2, -0.15), way * -1.4, way * 0.9 + V(0, y, -0.15), V(0, 1.6, 0), w, w * 0.25)
					Ink.curve(under, way * 3.5 + V(0, 0.15, 0), way * -1.4, way * 0.9 + V(0, y + 0.1, 0), V(0, 1.6, 0), w + 0.4, w * 0.25 + 0.3)
				end)
			end
		end
	elseif kind == "Hook" and from then
		local c = { kind = kind, s = s, at = from, look = Vector3.zAxis, turn = 0, level = level, own = own, a = a, b = b, g = g, up = up, foot = foot, reach = 0, root = nil } :: Cast
		chain(c, from, there, if level == 3 then 14 else 7, 0.42, 0.05)
	elseif kind == "Glitch" then
		local c = { kind = kind, s = s, at = there, look = Vector3.zAxis, turn = 0, level = level, own = own, a = a, b = b, g = g, up = up, foot = foot, reach = 0, root = nil } :: Cast
		squares(c, if level == 3 then 12 else 6, 3.6, 6, 0.6)
	end
	Marks.ring(foot, { r0 = 1.5, r1 = 7, w = 0.9, colour = a, life = 0.4, edge = 0.4 })
	if me then
		Slashes.ink(0.7)
	end
end

-- Two of them have changed places: what's between them goes both ways at once.
function Casts.swapped(a: Vector3, b: Vector3, close: boolean)
	local middle = (a + b) / 2
	local level = math.max(Blows.level(a, close), Blows.level(b, close))
	local s = if level > 0 then Ink.begin(0.95, level) else nil
	if not s then
		return
	end
	local pink, blue = COLOURS.Swap[1], COLOURS.Swap[2]
	local gap = b - a
	local side = V(-gap.Z, 0, gap.X) * 0.22
	local g = Ink.group(s, CFrame.new(middle))
	for n, way in { 1, -1 } do
		local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, WHITE, if n == 1 then pink else blue, 1.6)
		if under and one then
			Ink.each(s, function(t)
				local u = Marks.part(t, 0.55)
				local from, to = -gap / 2 * way, gap / 2 * way
				local lift = V(0, 3 + gap.Magnitude * 0.12, 0)
				local w = 2.1 * (1 - u * u)
				Ink.curve(one, from + V(0, 0.1, 0), side * way * 2 + lift, to + V(0, 0.1, 0), -side * way * 2 - lift, 0.1, w)
				Ink.curve(under, from, side * way * 2 + lift, to, -side * way * 2 - lift, 0.5 * (1 - u), w + 0.7 * (1 - u))
			end)
		end
	end
	for n, p in { a, b } do
		local colour = if n == 1 then blue else pink
		local face = Ink.group(s, Ink.facing(p) * CFrame.new(0, 0, -1.2))
		Marks.star(face, { n = if level == 3 then 10 else 5, r0 = 1.4, r1 = 6, w = 0.8, colour = colour, life = 0.32, even = true })
		Marks.swirl(face, { n = 3, r = 3.8, w = 1.2, colour = colour, life = 0.5, spin = if n == 1 then 6 else -6, sweep = 1.9 })
		if level >= 2 then
			Marks.rune(s, p - V(0, 2.6, 0), { r = 5, colour = colour, pale = if n == 1 then pink else blue, sign = SIGNS.Swap, life = 0.9, spin = if n == 1 then 3 else -3, ticks = 6 })
			local away = face.at.LookVector
			local up = Ink.group(s, CFrame.new(p - V(0, 2.6, 0)) * CFrame.Angles(0, math.atan2(away.X, away.Z) + math.pi, 0))
			Marks.pillar(up, { r = 1.3, high = 30, colour = colour, life = 0.45 })
		end
	end
end

-- The comet's down. `wide`: how far from the middle it hits.
function Casts.crash(at: Vector3, wide: number, close: boolean)
	local level = Blows.level(at, close)
	local s = if level > 0 then Ink.begin(1.35, level) else nil
	if not s then
		return
	end
	local fire, pale = COLOURS.Comet[1], COLOURS.Comet[2]
	local g, foot = Ink.group(s, Ink.facing(at + V(0, 2.5, 0))), Ink.group(s, Ink.floor(at + V(0, 0.25, 0)))
	local away = g.at.LookVector
	local up = Ink.group(s, CFrame.new(at) * CFrame.Angles(0, math.atan2(away.X, away.Z) + math.pi, 0))
	Ink.hold(s, if Effects.calm then 0 else 0.08)
	local k = if level == 1 then 0.6 else 1
	Marks.cracks(foot, { n = if level == 3 then 9 elseif level == 2 then 6 else 3, r = wide * 1.15, w = 0.6, colour = pale, life = 1.3 })
	if not Effects.calm then
		Marks.swirl(g, { n = if level == 3 then 8 else 4, r = 5.5 * k, w = 2 * k, life = 0.6, spin = 3, sweep = 2 })
	end
	Marks.star(g, { n = if level == 3 then 16 else 8, r0 = 2.4, r1 = 13 * k, w = 1.1, colour = fire, base = pale, life = 0.42, edge = 0.4 })
	Marks.core(g, { r = 3.2 * k, life = 0.22, rim = 0.6, swell = 0.5 })
	Marks.wall(up, { n = if level == 3 then 16 elseif level == 2 then 10 else 6, r0 = 2, r1 = wide, high = 7.5 * k, w = 2.4, colour = fire, pale = pale, life = 0.65, lean = 0.5 })
	Marks.puffs(g, { n = if level == 3 then 8 else 4, r = 3.2, colour = rgb(52, 40, 56), pale = fire, spread = 5, life = 1.1, rise = 7, flat = 0.5, wait = 0.1 })
	Marks.ring(foot, { r0 = 2, r1 = wide, w = 1.5, colour = pale, life = 0.5, edge = 0.5 })
	if level == 3 then
		Marks.sparks(g, { n = 10, speed = 40, w = 0.6, colour = fire, tip = pale, life = 0.8, edge = true, r0 = 2 })
	end
end

-- A cocoon on its way to whoever's pulled it: rings down the line, smaller and smaller.
function Casts.pulled(from: Vector3, to: Vector3, close: boolean)
	local level = Blows.level(to, close)
	local s = if level >= 2 then Ink.begin(0.7, level) else nil
	if not s then
		return
	end
	local red, pale = COLOURS.Magnet[1], COLOURS.Magnet[2]
	local g = Ink.group(s, CFrame.new(from))
	local gap = to - from
	for side = -1, 1, 2 do
		local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, if side < 0 then red else pale, WHITE, 1.5)
		if under and one then
			local out = V(-gap.Z, gap.Magnitude * 0.4, gap.X) * 0.18 * side
			Ink.each(s, function(t)
				local u = Marks.part(t, 0.5)
				local w = 1.3 * (1 - u)
				local start = gap * u * u
				Ink.curve(one, start + V(0, 0.1, 0), (gap * 0.3 + out) * (1 - u), gap + V(0, 0.1, 0), gap * 0.3 - out, w, 0.1)
				Ink.curve(under, start, (gap * 0.3 + out) * (1 - u), gap, gap * 0.3 - out, w + 0.45 * (1 - u), 0.35 * (1 - u))
			end)
		end
	end
	if gap.Magnitude > 1 then
		for k = 1, if level == 3 then 4 else 2 do
			Marks.ring(Ink.group(s, CFrame.lookAt(from + gap * (k / 5), to)), { r0 = 3.6 - k * 0.5, r1 = 1, w = 0.6, colour = if k % 2 == 0 then pale else red, life = 0.3, wait = k * 0.06, inward = true })
		end
	end
end

-- Something they'd put there is over: a bubble, a copy, a robot, a pool, a block of ice.
local ENDS: { [string]: string } = { Shield = "Shield", Decoy = "Decoy", Helper = "Helper", Guard = "Guard", Trap = "Trap", Freeze = "Freeze" }
function Casts.over(kind: string, at: Vector3)
	local level = Blows.level(at, false)
	local s = if level >= 2 and ENDS[kind] then Ink.begin(0.6, level) else nil
	if not s then
		return
	end
	local a, b = COLOURS[ENDS[kind]][1], COLOURS[ENDS[kind]][2]
	local g = Ink.group(s, Ink.facing(at))
	if kind == "Decoy" then
		Marks.puffs(g, { n = 6, r = 2.4, colour = a, pale = b, spread = 2.4, life = 0.5, rise = 1.5 })
	else
		-- (Broken: the pieces of its edge, going every way.)
		Marks.sparks(g, { n = 7, speed = 20, w = 0.7, colour = a, tip = b, life = 0.5, edge = true, r0 = 2.4 })
		Marks.ring(g, { r0 = 3.4, r1 = 5.2, w = 0.6, colour = b, life = 0.28 })
	end
end

-- For a picture of one (tests/look.luau): it, and who it's used on.
function Casts.still(kind: string, e: { at: Vector3, look: Vector3, own: boolean, targets: { Vector3 }, root: BasePart? })
	if kind == "Crash" then
		Casts.crash(e.targets[1] - V(0, 2.8, 0), 9, e.own)
	elseif kind == "Swapped" then
		Casts.swapped(e.at, e.targets[1] + e.look * 9, e.own)
	elseif string.sub(kind, 1, 2) == "On" then
		Casts.met(string.sub(kind, 3), e.targets[1], e.at, e.own, false)
	else
		Casts.cast(kind, e.at, e.look, e.own, e.root)
	end
end

return Casts
