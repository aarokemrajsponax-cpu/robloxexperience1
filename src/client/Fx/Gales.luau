--!strict
-- Vespera's big ones, as they land: drawn with the same brush as everybody else's blows, in rose, violet and teal.
-- Only the landing's here. What she's about to do, and exactly where, is Views/HazardView's, and none of this stays on
-- the floor long enough to be in the way of the next one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Effects)
local Ink = require(script.Parent.Ink)
local Marks = require(script.Parent.Marks)
local Slashes = require(script.Parent.Slashes)

local Gales = {}

local V, rgb = Vector3.new, Color3.fromRGB
local WHITE, BLACK = Palette.White, Ink.BLACK
local ROSE, PINK, TEAL, VIOLET = rgb(255, 72, 140), rgb(255, 176, 208), rgb(90, 232, 226), rgb(150, 84, 255)

-- Upright where it lands, turned to whoever's looking.
local function standing(s: Ink.Show, at: Vector3): Ink.Group
	local away = Ink.facing(at + V(0, 3, 0)).LookVector
	return Ink.group(s, CFrame.new(at) * CFrame.Angles(0, math.atan2(away.X, away.Z) + math.pi, 0))
end

-- A cut across everything round her: three crescents, one in another, and another the other way.
function Gales.slash(at: Vector3, reach: number)
	local s = Ink.begin(0.9, 3)
	if not s then
		return
	end
	Ink.hold(s, if Effects.calm then 0 else 0.06)
	local g = Ink.group(s, Ink.facing(at + V(0, 3.5, 0)) * CFrame.new(0, 0, -1.5))
	for way = -1, 1, 2 do
		for n, colour in { BLACK, VIOLET, if way > 0 then ROSE else TEAL, WHITE } do
			local tail, head = Ink.stroke(g, colour, nil, if n == 4 then 2.4 else 1.1), Ink.stroke(g, colour, nil, if n == 4 then 2.4 else 1.1)
			if tail and head then
				local fat = ({ 3.4, 2.6, 1.8, 0.9 })[n]
				Ink.each(s, function(t)
					local u = Marks.part(t - (if way > 0 then 0 else 0.07), 0.45)
					local r, mid = reach * (0.95 + 0.2 * u), (if way > 0 then 0.5 else 2.5) + 0.5 * Marks.out(u) * way
					local half, w = 1 - 0.4 * u, fat * (1 - u) ^ 0.7
					local x, y = -math.cos(mid) * r * 0.75, -math.sin(mid) * r * 0.75
					Ink.arc(tail, x, y, -0.15 * n, r, mid - half, mid, 0, w)
					Ink.arc(head, x, y, -0.15 * n, r, mid, mid + half, w, 0)
				end)
			end
		end
	end
	Marks.star(g, { n = 11, r0 = 1.6, r1 = reach * 0.8, w = 1, colour = ROSE, life = 0.34, edge = 0.4 })
	if not Effects.calm then
		Marks.swirl(g, { n = 5, r = reach * 0.55, w = 1.8, life = 0.5, spin = 3 })
	end
	Marks.core(g, { r = 1.8, life = 0.16, rim = 0.5 })
	Slashes.cut(rgb(255, 224, 238), 4, 0.8)
end

-- Her wings, and everything in front of them: ribbons of it, curling up at the ends.
function Gales.gale(at: Vector3, look: Vector3, wide: number, reach: number)
	local s = Ink.begin(0.8, 3)
	if not s then
		return
	end
	local g = Ink.group(s, CFrame.new(at))
	for k = 0, 8 do
		local a = math.rad((k / 8 * 2 - 1) * wide * 0.92)
		local way = CFrame.Angles(0, a, 0):VectorToWorldSpace(look)
		local side = V(-way.Z, 0, way.X)
		local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, if k % 3 == 0 then WHITE elseif k % 3 == 1 then TEAL else VIOLET, PINK, 1.3)
		if under and one then
			local high, bend = 1.6 + k % 3 * 1.7, (if k % 2 == 0 then 1 else -1) * (2 + k % 3)
			Ink.each(s, function(t)
				local u = Marks.part(t - (k % 4) * 0.02, 0.6)
				local from, to = way * (2 + reach * 0.85 * u ^ 3) + V(0, high, 0), way * (5 + (reach - 4) * Marks.out(u)) + side * bend * u + V(0, high + 2.5 * u, 0)
				local w = 2 * (1 - u * u)
				Ink.curve(one, from + V(0, 0.15, 0), way * reach * 0.3 - side * bend * 0.6, to + V(0, 0.15, 0), way * reach * 0.22 + side * bend * 0.6 + V(0, 2.5, 0), 0.1, w)
				Ink.curve(under, from, way * reach * 0.3 - side * bend * 0.6, to + way * 0.5, way * reach * 0.22 + side * bend * 0.6 + V(0, 2.5, 0), 0.4, w + 0.6 * (1 - u))
			end)
		end
	end
	local face = Ink.group(s, Ink.facing(at + V(0, 4, 0) + look * 3))
	Marks.ring(face, { r0 = 2, r1 = 9, w = 1.4, colour = TEAL, life = 0.4, edge = 0.5 })
	if not Effects.calm then
		Marks.swirl(face, { n = 4, r = 6, w = 1.7, life = 0.5, spin = 4 })
	end
end

-- Thorns, up through a slice of the garden. (The thorns themselves are HazardView's: this is the floor giving way.)
function Gales.thorns(at: Vector3, look: Vector3, wide: number, reach: number)
	local s = Ink.begin(0.8, 3)
	if not s then
		return
	end
	local g = Ink.group(s, CFrame.new(at))
	for k = 1, 14 do
		local a = math.rad(((k * 0.7549) % 1 * 2 - 1) * wide * 0.9)
		local way = CFrame.Angles(0, a, 0):VectorToWorldSpace(look)
		local spot = way * (9 + ((k * 0.5698) % 1) * (reach - 14))
		local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, if k % 2 == 0 then ROSE else VIOLET, WHITE, 1.3)
		if under and one then
			Ink.each(s, function(t)
				local u = Marks.part(t - (k % 5) * 0.03, 0.45)
				local tall, w = (9 + k % 4 * 2) * math.min(1, u * 5) * (1 - u ^ 3), 2.4 * (1 - u)
				Ink.line(one, spot + V(0, 0.3, 0) + look * -0.2, spot + way * tall * 0.25 + V(0, tall, 0), w, 0)
				Ink.line(under, spot, spot + way * tall * 0.28 + V(0, tall * 1.08, 0), w + 0.6 * (1 - u), 0)
			end)
		end
	end
	Marks.ring(Ink.group(s, Ink.facing(at + look * reach * 0.5 + V(0, 3, 0))), { r0 = 2, r1 = 8, w = 1.3, colour = ROSE, life = 0.35, edge = 0.5 })
end

-- Straight through the middle of it: where she went, in one stroke, and where she stopped.
function Gales.dive(at: Vector3, look: Vector3, reach: number, wide: number)
	local s = Ink.begin(0.95, 3)
	if not s then
		return
	end
	local side = V(-look.Z, 0, look.X)
	local g = Ink.group(s, CFrame.new(at))
	for k = -1, 1 do
		local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, if k == 0 then WHITE else VIOLET, if k == 0 then PINK else TEAL, if k == 0 then 2 else 1.3)
		if under and one then
			local off = side * k * wide * 0.34 + V(0, 3.4 - math.abs(k) * 1.6, 0)
			Ink.each(s, function(t)
				local u = Marks.part(t, 0.55)
				local from, to = off + look * reach * u * u * 0.95, off + look * reach * Marks.out(math.min(1, u * 2.6))
				local w = (if k == 0 then wide * 0.5 else wide * 0.24) * (1 - u)
				Ink.line(one, from + V(0, 0.2, 0), to + V(0, 0.2, 0), w * 0.15, w)
				Ink.line(under, from, to + look, w * 0.15 + 0.3 * (1 - u), w + 0.9 * (1 - u))
			end)
		end
	end
	local last = at + look * reach * 0.94
	local face = Ink.group(s, Ink.facing(last + V(0, 4, 0)))
	Marks.star(face, { n = 13, r0 = 2, r1 = 11, w = 1.2, colour = ROSE, base = PINK, life = 0.4, wait = 0.1, edge = 0.45 })
	Marks.wall(standing(s, last), { n = 12, r0 = 2, r1 = 9, high = 5, w = 2, colour = VIOLET, pale = PINK, life = 0.5, lean = 0.7, wait = 0.1 })
	if not Effects.calm then
		Marks.swirl(face, { n = 5, r = 6, w = 2, life = 0.5, spin = 3, wait = 0.1 })
	end
end

-- The wave's away: what it came out of.
function Gales.wave(at: Vector3)
	local s = Ink.begin(0.7, 3)
	if not s then
		return
	end
	Marks.wall(standing(s, at), { n = 14, r0 = 2, r1 = 11, high = 7, w = 2.4, colour = ROSE, pale = PINK, life = 0.5, lean = 0.45 })
	local face = Ink.group(s, Ink.facing(at + V(0, 4, 0)))
	Marks.star(face, { n = 12, r0 = 2, r1 = 10, w = 1.1, colour = VIOLET, base = PINK, life = 0.36, even = true })
	if not Effects.calm then
		Marks.swirl(face, { n = 4, r = 6, w = 1.9, life = 0.5, spin = 3 })
	end
end

-- Light out of the sky. (A good many of these at a time: each is small, and there's only so much for all of them.)
function Gales.storm(at: Vector3, reach: number)
	local s = Ink.begin(0.45, 2)
	if not s then
		return
	end
	Marks.bolt(standing(s, at), { from = V(3, 34, 0), to = V(0, 0.4, 0), legs = 6, jag = 2.4, w = 1.5, colour = VIOLET, life = 0.3, edge = 0.5 })
	Marks.star(Ink.group(s, Ink.facing(at + V(0, 1.6, 0))), { n = 7, r0 = 0.8, r1 = reach * 0.9, w = 0.8, colour = TEAL, life = 0.28, edge = 0.3 })
end

-- A petal, down: a pink star on the floor.
function Gales.petal(at: Vector3, reach: number)
	local s = Ink.begin(0.35, 2)
	if s then
		Marks.star(Ink.group(s, Ink.facing(at + V(0, 1.2, 0))), { n = 6, r0 = 0.6, r1 = reach * 0.85, w = 0.8, colour = ROSE, base = PINK, life = 0.28, edge = 0.28 })
	end
end

-- Her own light, sent back to her. `whole`: everybody who was meant to has swung.
function Gales.returned(at: Vector3, whole: boolean)
	local s = Ink.begin(1.3, 3)
	if not s then
		return
	end
	local gold, pale = Palette.Gold, rgb(255, 240, 190)
	local k = if whole then 1.5 else 1
	Ink.hold(s, if Effects.calm then 0 else 0.1)
	local g = Ink.group(s, Ink.facing(at) * CFrame.new(0, 0, -3))
	if not Effects.calm then
		Marks.bang(g, { n = 13, r = 12 * k, colour = gold, life = 0.4, edge = 0.7 })
		Marks.swirl(g, { n = 7, r = 7.5 * k, w = 2.6 * k, life = 0.6, spin = 3.2, sweep = 2 })
	end
	Marks.star(g, { n = 16, r0 = 2.6 * k, r1 = 17 * k, w = 1.5 * k, colour = gold, life = 0.45, edge = 0.55 })
	Marks.core(g, { r = 3.4 * k, life = 0.2, rim = 0.8, swell = 0.4 })
	Marks.ring(g, { r0 = 4, r1 = 18 * k, w = 1.7, colour = pale, life = 0.5, edge = 0.6 })
	Marks.sparks(g, { n = 10, speed = 50, w = 0.9, colour = gold, tip = pale, life = 0.8, edge = true, r0 = 3 })
	if whole then
		Effects.impact(gold)
		Slashes.cut(WHITE, 8, 1)
	end
end

return Gales
