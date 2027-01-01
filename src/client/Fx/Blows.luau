--!strict
-- How a blow looks. A light one's small and over in a quarter of a second; a heavy one, or the third in a row, is a good
-- deal more; and at the top are the three that matter: a cocoon knocked loose, somebody knocked out, and a cocoon
-- taken out of somebody's hands, which is the biggest thing in the game for whoever does it and whoever it's done to.
--
-- Every weapon has a shape of its own in two or three colours, so you know what hit you: a hand, a gong, a crescent, a
-- splash. All of them have the same bones: white hot in the middle, needles, black brush strokes behind, a beat
-- while it hangs there (Ink.hold; nobody's legs wait for it), and then it lets go.
--
-- This player's own are drawn whole. Near them, other people's have less to them; across the arena they're a spark.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Effects)
local Ink = require(script.Parent.Ink)
local Marks = require(script.Parent.Marks)
local Slashes = require(script.Parent.Slashes)

local Blows = {}

local V, rgb = Vector3.new, Color3.fromRGB
local TAU = math.pi * 2
local WHITE, BLACK = Palette.White, Ink.BLACK
local FEET = V(0, 2.75, 0)
local NEAR, FAR = 42, 105 -- studs from the camera: whole, less, a spark, and nothing at all

-- How much of it there is to be: 3 this player's own (or done to them), 2 near, 1 a spark, 0 nothing.
function Blows.level(at: Vector3, close: boolean): number
	if close then
		return 3
	end
	local camera = Workspace.CurrentCamera
	local far = if camera then (camera.CFrame.Position - at).Magnitude else 0
	return if far < NEAR then 2 elseif far < FAR then 1 else 0
end

type Blow = { s: Ink.Show, g: Ink.Group, at: Vector3, size: number, heavy: boolean, level: number, dir: number, bias: number, way: Vector3?, look: Look }
type Look = { main: Color3, pale: Color3, deep: Color3, needles: number, long: number, wide: number, draw: (b: Blow) -> () }

local function floor(b: Blow, turn: number?): Ink.Group
	return Ink.group(b.s, Ink.floor(b.at - FEET, turn))
end
-- A soft round puff with a black rim, growing and gone.
local function puffs(b: Blow, n: number, r: number, colour: Color3, spread: number)
	for k = 1, n do
		local ball, under = Ink.part(b.s, "Lozenge", if k % 3 == 0 then b.look.pale else colour), Ink.part(b.s, "Lozenge", BLACK)
		if not ball or not under then
			break
		end
		local a = k / n * TAU + 0.4
		local way, size = V(math.cos(a), math.sin(a) * 0.8, 0), r * (0.75 + 0.5 * ((k * 0.618) % 1))
		Ink.each(b.s, function(t)
			local u = Marks.part(t, 0.3 + 0.1 * (k % 3))
			local e = Marks.out(u)
			local w = size * (0.75 + 0.5 * e) * (1 - u ^ 4)
			local at = way * spread * (0.35 + 0.75 * e)
			ball.CFrame, under.CFrame = b.g.at * CFrame.new(at), b.g.at * CFrame.new(at + V(0, 0, 0.5))
			ball.Size, under.Size = V(w, w, w * 0.4), V(w + 0.5, w + 0.5, w * 0.3)
			local gone = u >= 1
			ball.Transparency, under.Transparency = if gone then 1 else 0, if gone then 1 else 0
		end)
	end
end
-- A flat shape out of lozenges, with black under it, stamped there and gone: { x, y, wide, high, lean }.
local function stamp(b: Blow, shape: { { number } }, scale: number, colour: Color3, life: number, lean: number?)
	local list = {}
	for _, x in shape do
		local top, under = Ink.part(b.s, "Lozenge", colour, true), Ink.part(b.s, "Lozenge", BLACK)
		if top and under then
			table.insert(list, { top = top, under = under, x = x })
		end
	end
	Ink.each(b.s, function(t)
		local u = Marks.part(t, life)
		local size = scale * (if t < 0.1 then 0.8 + 0.25 * Marks.pop(t / 0.1) else 1.05) * (1 - 0.3 * u)
		local fade = math.max(0, u - 0.45) / 0.55
		local mid = b.g.at * CFrame.Angles(0, 0, lean or 0)
		for _, n in list do
			local x = n.x
			local cf = CFrame.new(x[1] * size, x[2] * size, -0.9) * CFrame.Angles(0, 0, x[5] or 0)
			n.top.CFrame, n.under.CFrame = mid * cf, mid * CFrame.new(0, 0, 0.6) * cf
			n.top.Size, n.under.Size = V(x[3] * size, x[4] * size, 0.35), V(x[3] * size + 0.55, x[4] * size + 0.55, 0.3)
			n.top.Transparency, n.under.Transparency = fade, if u >= 1 then 1 else fade
		end
	end)
end
-- Every hit has these: the needles, and the white of it.
local function bones(b: Blow, life: number)
	local l, far = b.look, b.level == 1
	local n = if far then 5 elseif b.heavy then l.needles + 5 else l.needles
	if Effects.calm or b.level == 2 then
		n = math.ceil(n * 0.65)
	end
	if b.level == 3 and not Effects.calm then
		Marks.bang(b.g, { n = if b.heavy then 11 else 8, r = l.long * (if b.heavy then 0.86 else 0.74) * b.size, colour = l.main, life = life * 0.8, dir = b.dir, bias = b.bias * 0.7, edge = 0.4 * b.size })
	end
	Marks.star(b.g, { n = n, r0 = 0.9 * b.size, r1 = l.long * b.size * 1.12, w = l.wide * b.size, colour = l.main, base = if b.level == 3 then WHITE else l.pale, life = life, edge = if far then 0 else 0.3 * b.size, dir = b.dir, bias = b.bias })
	Marks.core(b.g, { r = (if b.heavy then 1.5 else 1.05) * b.size, life = if b.heavy then 0.2 else 0.13, rim = if far then 0 else 0.35 })
end

type Layer = { colour: Color3, w: number, z: number, bright: number }
-- (Black, the night's blue, and white: each a crescent, a little thinner than the last.)
local CUT: { Layer } = {
	{ colour = BLACK, w = 2.5, z = 0, bright = 1 }, { colour = rgb(64, 52, 168), w = 1.9, z = -0.15, bright = 1.1 },
	{ colour = rgb(150, 176, 255), w = 1.35, z = -0.3, bright = 1.1 }, { colour = WHITE, w = 0.75, z = -0.45, bright = 2.6 },
}
local CROWN = { { -1.7, 0, -2.1, 2.1 }, { -2.1, 2.1, -0.95, 1 }, { -0.95, 1, 0, 2.7 }, { 0, 2.7, 0.95, 1 }, { 0.95, 1, 2.1, 2.1 }, { 2.1, 2.1, 1.7, 0 }, { 1.7, 0, -1.7, 0 } }
local HAND = { { 0, -0.3, 2.3, 2.5 }, { -0.95, 1.55, 0.72, 2.1, 0.2 }, { -0.3, 1.95, 0.74, 2.5, 0.06 }, { 0.4, 1.9, 0.74, 2.4, -0.08 }, { 1.05, 1.45, 0.68, 1.9, -0.24 }, { 1.6, 0.05, 0.8, 1.9, -0.95 } }

-- `long`: how far its needles go; `draw`: what's its own.
local LOOKS: { [string]: Look } = {
	-- Out of the park: everything goes the way it was hit, and a ring where it was.
	Bat = { main = Palette.Orange, pale = Palette.Yellow, deep = rgb(168, 62, 18), needles = 9, long = 4.4, wide = 0.85, draw = function(b)
		Marks.ring(b.g, { r0 = 1.4 * b.size, r1 = 4.2 * b.size, w = 0.7 * b.size, colour = Palette.Yellow, life = 0.24 })
		if b.way then
			-- (Lines running on past them: that's where it's gone.)
			local g = Ink.group(b.s, CFrame.new(b.at))
			local side = b.way:Cross(Vector3.yAxis)
			for k = -1, 1 do
				local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, WHITE, Palette.Orange, 1.6)
				if under and one then
					local off = side * k * 1.1 + V(0, (k * k) * -0.7 + 0.3, 0)
					Ink.each(b.s, function(t)
						local u = Marks.part(t, 0.3)
						local a, c = off + b.way * (0.6 + 7 * u * u) * b.size, off + b.way * (4 + 5 * Marks.out(u)) * b.size
						local w = (if k == 0 then 0.9 else 0.55) * (1 - u) * b.size
						Ink.line(one, a, c, w, 0)
						Ink.line(under, a - b.way * 0.1, c + b.way * 0.5, w + 0.32, 0)
					end)
				end
			end
		end
	end },
	-- Hardly there, and very pleased with itself: a fat little star with a squeak coming off either side.
	Squeaker = { main = Palette.Red, pale = Palette.Yellow, deep = rgb(150, 24, 28), needles = 5, long = 2.7, wide = 1.15, draw = function(b)
		for side = 0, 1 do
			for k = 1, if b.level == 3 then 3 else 2 do
				local under, one = Ink.stroke(b.g, BLACK), Ink.stroke(b.g, if k % 2 == 0 then Palette.Yellow else WHITE, nil, 1.5)
				if under and one then
					Ink.each(b.s, function(t)
						local u = Marks.part(t - (k - 1) * 0.03, 0.22)
						local r, mid = (2.1 + k * 0.85 + 0.7 * u) * b.size, side * math.pi + 0.25
						local w = 0.42 * (1 - u) * b.size
						Ink.arc(one, 0, 0, -0.2, r, mid - 0.42, mid + 0.42, w, w)
						Ink.arc(under, 0, 0, 0, r, mid - 0.47, mid + 0.47, w + 0.26 * (1 - u), w + 0.26 * (1 - u))
					end)
				end
			end
		end
	end },
	-- It gives: no needles to speak of, puffs, and then the feathers.
	Pillow = { main = rgb(120, 190, 255), pale = rgb(214, 234, 255), deep = Palette.Blue, needles = 6, long = 3.4, wide = 0.5, draw = function(b)
		puffs(b, if b.level == 3 then 7 else 4, 2.1 * b.size, WHITE, 2.4 * b.size)
	end },
	-- A hand. There's no doubt about it.
	Slap = { main = Palette.Yellow, pale = WHITE, deep = Palette.Red, needles = 10, long = 6.4, wide = 0.8, draw = function(b)
		if b.level >= 2 then
			stamp(b, HAND, 1.35 * b.size, Palette.Yellow, 0.5, b.dir * 0.12)
		end
		Marks.ring(b.g, { r0 = 3 * b.size, r1 = 7.5 * b.size, w = 0.8, colour = Palette.Red, life = 0.3 })
	end },
	-- A splash: up and out in a crown, curling over, and a ring of it on the floor.
	Trout = { main = rgb(36, 190, 200), pale = rgb(190, 244, 246), deep = rgb(255, 128, 92), needles = 5, long = 3, wide = 0.6, draw = function(b)
		local n = if b.level == 3 then 8 else 5
		for k = 1, n do
			local under, one = Ink.stroke(b.g, BLACK), Ink.stroke(b.g, b.look.main, WHITE, 1.3)
			if under and one then
				local x = (k - 0.5) / n * 2 - 1
				local tall = (3.4 + 1.5 * ((k * 0.618) % 1)) * (1.15 - 0.45 * x * x)
				Ink.each(b.s, function(t)
					local u = Marks.part(t, 0.38)
					local e = Marks.out(u)
					local foot = V(x * (1 + 1.4 * u), -0.8 - 1.6 * u * u, -0.2) * b.size
					local top = V(x * (2 + 2.2 * e), tall * (0.75 + 0.35 * e) - 3.4 * u * u, -0.2) * b.size
					local w = 1.0 * (1 - u * u) * b.size
					-- (Thin where it left, and a fat drop at the top of it.)
					Ink.curve(one, foot, V(x * 0.3, 1.8, 0) * b.size, top, V(x * 1.9, -0.7 * e, 0.01) * b.size, 0.08, w)
					Ink.curve(under, foot, V(x * 0.3, 1.8, 0) * b.size, top + V(x * 0.16, 0.1, 0.25), V(x * 1.9, -0.7 * e, 0.01) * b.size, 0.3 * (1 - u), w + 0.42 * (1 - u))
				end)
			end
		end
		if b.level == 3 then
			Marks.ring(floor(b), { r0 = 1, r1 = 5.5 * b.size, w = 0.5, colour = b.look.pale, life = 0.4 })
		end
	end },
	-- Three rings, one through another, down the way the spring went.
	Glove = { main = Palette.Red, pale = WHITE, deep = rgb(140, 20, 34), needles = 8, long = 3.9, wide = 1, draw = function(b)
		if b.way and b.level >= 2 then
			for k = 1, 3 do
				local g = Ink.group(b.s, CFrame.lookAt(b.at + b.way * (k * 2.4 - 2) * b.size, b.at - b.way * 20))
				Marks.ring(g, { r0 = 1.2 * b.size, r1 = (5.6 - k * 0.9) * b.size, w = 1.05 * b.size, colour = if k == 2 then Palette.Red else WHITE, life = 0.34, wait = (k - 1) * 0.045, edge = 0.4 })
			end
		end
	end },
	-- A pinwheel of sugar: it goes round once, and snaps.
	Lolly = { main = rgb(255, 78, 152), pale = WHITE, deep = Palette.Mint, needles = 6, long = 4, wide = 0.55, draw = function(b)
		local n = if b.level == 3 then 8 else 4
		for k = 1, n do
			local under, one = Ink.stroke(b.g, BLACK), Ink.stroke(b.g, if k % 2 == 0 then WHITE else b.look.main, nil, 1.35)
			if under and one then
				Ink.each(b.s, function(t)
					local u = Marks.part(t, 0.34)
					local a = k / n * TAU + 2.6 * Marks.out(u)
					local r0, r1 = (0.7 + 2.4 * u * u) * b.size, (3.1 + 0.9 * u) * b.size
					local p, q = V(math.cos(a), math.sin(a), 0), V(math.cos(a + 0.85), math.sin(a + 0.85), 0)
					local round = V(-math.sin(a + 0.85), math.cos(a + 0.85), 0)
					local w = 1.5 * (1 - u * u) * b.size
					Ink.curve(one, p * r0 + V(0, 0, -0.2), p * 1.1 * b.size, q * r1 + V(0, 0, -0.2), round * 1.7 * b.size, 0.1, w)
					Ink.curve(under, p * r0, p * 1.1 * b.size, q * r1 + round * 0.25, round * 1.7 * b.size, 0.3 * (1 - u), w + 0.45 * (1 - u))
				end)
			end
		end
	end },
	-- A gong: it goes on ringing after it's landed.
	Pan = { main = rgb(255, 150, 40), pale = rgb(255, 226, 150), deep = rgb(60, 62, 76), needles = 11, long = 6.2, wide = 0.75, draw = function(b)
		for k = 1, if b.level == 3 then 4 else 2 do
			Marks.ring(b.g, { r0 = 1.6 * b.size, r1 = (3.2 + k * 1.5) * b.size, w = (1.25 - k * 0.18) * b.size, colour = if k % 2 == 0 then b.look.pale else b.look.main, life = 0.34 + k * 0.05, wait = (k - 1) * 0.05, edge = 0.4 })
		end
	end },
	-- All the weight there is, straight down: the floor goes, and the sea comes up through it.
	Anchor = { main = rgb(40, 110, 220), pale = rgb(150, 216, 255), deep = rgb(20, 38, 96), needles = 9, long = 6, wide = 1.05, draw = function(b)
		if b.level >= 2 then
			Marks.cracks(floor(b), { n = if b.level == 3 then 7 else 4, r = 7.5 * b.size, w = 0.5, colour = b.look.pale, life = 0.9 })
			local g = Ink.group(b.s, CFrame.new(b.at - FEET) * b.g.at.Rotation)
			for k = -2, 2 do
				local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, b.look.main, WHITE, 1.3)
				if under and one then
					local tall = (7.5 - math.abs(k) * 1.5) * b.size
					Ink.each(b.s, function(t)
						local u = Marks.part(t - math.abs(k) * 0.02, 0.5)
						local up = tall * 4 * (0.22 + u * 0.6) * (1 - (0.22 + u * 0.6))
						local x, w = k * (1 + 0.6 * u) * b.size, (1.5 - math.abs(k) * 0.2) * (1 - u) * b.size
						Ink.line(one, V(x, 0, -0.2), V(x * 1.35, math.max(0.2, up), -0.2), w, w * 0.25)
						Ink.line(under, V(x, 0, 0), V(x * 1.37, math.max(0.2, up) + 0.4, 0), w + 0.5 * (1 - u), w * 0.25 + 0.3 * (1 - u))
					end)
				end
			end
		end
	end },
	-- A star drawn in the air in one go, and little ones off it.
	Wand = { main = rgb(255, 206, 70), pale = rgb(255, 244, 190), deep = rgb(176, 120, 240), needles = 5, long = 2.9, wide = 0.45, draw = function(b)
		local star = Marks.poly(5, 1, 2, math.pi / 2)
		for k, l in star do
			local under, one = Ink.stroke(b.g, BLACK), Ink.stroke(b.g, WHITE, b.look.main, 1.9)
			if under and one then
				Ink.each(b.s, function(t)
					local u = Marks.part(t, 0.42)
					local turn, r = 1.1 * u, (3.3 + 1.1 * Marks.out(u)) * b.size
					local c, s = math.cos(turn) * r, math.sin(turn) * r
					local p, q = V(l[1] * c - l[2] * s, l[1] * s + l[2] * c, -0.2), V(l[3] * c - l[4] * s, l[3] * s + l[4] * c, -0.2)
					local x = math.clamp(t / 0.1 * 5 - (k - 1) + 3, 0, 1)
					local w = 0.5 * (1 - u * u) * b.size
					Ink.line(one, p, p:Lerp(q, x), w, w)
					Ink.line(under, p + V(0, 0, 0.2), p:Lerp(q, x) + V(0, 0, 0.2), w + 0.34 * (1 - u), w + 0.34 * (1 - u))
				end)
			end
		end
		for k = 1, if b.level == 3 then 3 else 0 do
			local a = k / 3 * TAU + 0.5
			Marks.glint(b.g, { r = 1.5 * b.size, w = 0.5, life = 0.26, colour = if k == 2 then b.look.deep else b.look.main, tall = 1, x = math.cos(a) * 4.4 * b.size, y = math.sin(a) * 3.6 * b.size, wait = 0.04 + k * 0.05, edge = 0.2 })
		end
	end },
	-- A crown, for a moment, over whoever got it; and the jewel's red in the rays.
	Scepter = { main = rgb(255, 186, 44), pale = rgb(255, 238, 176), deep = rgb(214, 30, 62), needles = 9, long = 5, wide = 0.8, draw = function(b)
		local up = 3.9 * b.size
		for _, l in CROWN do
			local under, one = Ink.stroke(b.g, BLACK), Ink.stroke(b.g, b.look.main, b.look.pale, 1.6)
			if under and one then
				Ink.each(b.s, function(t)
					local u = Marks.part(t, 0.55)
					local r = (if t < 0.1 then Marks.pop(t / 0.1) * 0.5 + 0.55 else 1.05) * b.size
					local lift = up + 1.2 * u
					local w = 0.46 * (1 - u * u) * b.size
					local p, q = V(l[1] * r, l[2] * r + lift, -0.3), V(l[3] * r, l[4] * r + lift, -0.3)
					Ink.line(one, p, q, w, w)
					Ink.line(under, p + V(0, 0, 0.2), q + V(0, 0, 0.2), w + 0.36 * (1 - u * u), w + 0.36 * (1 - u * u))
				end)
			end
		end
		Marks.ring(b.g, { r0 = 1.5 * b.size, r1 = 5 * b.size, w = 0.6, colour = b.look.deep, life = 0.28 })
	end },
	-- Money, everywhere. (To look at: there's none in it.)
	Loot = { main = Palette.Gold, pale = rgb(255, 236, 150), deep = rgb(120, 74, 30), needles = 7, long = 4.2, wide = 0.7, draw = function(b)
		for k = 1, if b.level == 3 then 3 else 1 do
			local a = k / 3 * TAU + b.dir
			Marks.glint(b.g, { r = 2.1 * b.size, w = 0.55, life = 0.3, colour = b.look.main, tall = 0.7, x = math.cos(a) * 2.6 * b.size, y = math.sin(a) * 2.2 * b.size, wait = k * 0.05 })
		end
	end },
	-- A cut: one clean crescent, right through them, and the night behind it.
	Moon = { main = rgb(150, 176, 255), pale = rgb(222, 232, 255), deep = rgb(64, 52, 168), needles = 5, long = 4.4, wide = 0.4, draw = function(b)
		local lean = math.random() * 0.7 - 0.35
		for k = 1, if b.heavy then 2 else 1 do
			for _, c in CUT do
				local tail, head = Ink.stroke(b.g, c.colour, nil, c.bright), Ink.stroke(b.g, c.colour, nil, c.bright)
				if tail and head then
					local way = if k == 1 then 1 else -1
					Ink.each(b.s, function(t)
						local u = Marks.part(t - (k - 1) * 0.05, 0.34)
						local r = (8 + 1.6 * u) * b.size
						local mid, half = lean + (if k == 1 then 0 else 1.1) + 0.35 * Marks.out(u) * way, 0.95 * (1 - 0.35 * u)
						local w = c.w * (1 - u) ^ 0.7 * b.size
						local x, y = -math.cos(mid) * r * 0.86, -math.sin(mid) * r * 0.86
						Ink.arc(tail, x, y, c.z, r, mid - half, mid, 0, w)
						Ink.arc(head, x, y, c.z, r, mid, mid + half, w, 0)
					end)
				end
			end
		end
		-- (And the line it was cut along.)
		local a = lean + math.pi / 2
		local way = V(math.cos(a), math.sin(a), 0)
		local under, one, two = Ink.stroke(b.g, BLACK), Ink.stroke(b.g, WHITE, nil, 2.6), Ink.stroke(b.g, WHITE, nil, 2.6)
		if under and one and two then
			Ink.each(b.s, function(t)
				local u = Marks.part(t, 0.24)
				local long, w = (6.5 + 4 * Marks.out(u)) * b.size, 0.42 * (1 - u) * b.size
				Ink.line(one, V(0, 0, -0.6), way * long + V(0, 0, -0.6), w, 0)
				Ink.line(two, V(0, 0, -0.6), way * -long + V(0, 0, -0.6), w, 0)
				Ink.line(under, way * -long * 1.05, way * long * 1.05, w * 0.5 + 0.2, w * 0.5 + 0.2)
			end)
		end
	end },
	-- Down out of the sky, and along the floor.
	Storm = { main = rgb(86, 178, 255), pale = rgb(206, 236, 255), deep = Palette.Gold, needles = 8, long = 5.6, wide = 0.7, draw = function(b)
		if b.level >= 2 then
			local g = Ink.group(b.s, CFrame.new(b.at) * b.g.at.Rotation)
			Marks.bolt(g, { from = V(3.5, 26, 0) * b.size, to = V(0, -1.5, 0), legs = 6, jag = 2.2 * b.size, w = 1.5 * b.size, colour = b.look.main, life = 0.3, edge = 0.5 })
		end
		for k = 1, if b.level == 3 then 4 else 2 do
			local a = k / 4 * TAU + 0.6
			Marks.bolt(b.g, { from = V(math.cos(a), math.sin(a), 0) * 1.4 * b.size, to = V(math.cos(a), math.sin(a) * 0.8, 0) * 7.6 * b.size, legs = 3, jag = 1 * b.size, w = 0.66 * b.size, colour = b.look.main, life = 0.3 })
		end
		if b.level == 3 then
			Marks.cracks(floor(b), { n = 6, r = 7, w = 0.42, colour = Palette.Gold, life = 0.8 })
		end
	end },
}
Blows.LOOKS = LOOKS
local HEAVY = { Pan = true, Slap = true, Storm = true, Anchor = true }
-- (How big each is beside the rest: a squeak's a squeak.)
local SIZE: { [string]: number } = { Squeaker = 0.85, Pan = 1.05, Anchor = 1.1, Storm = 1.1, Slap = 1.05 }

-- A weapon has met somebody. `way`: which way it sent them. `more`: the third in a row, or the like.
-- `close`: it's this player's, or it was done to them.
function Blows.hit(kind: string, at: Vector3, way: Vector3?, close: boolean, more: boolean?): number
	local level = Blows.level(at, close)
	if level == 0 then
		return 0
	end
	local look = LOOKS[kind] or LOOKS.Bat
	local heavy = HEAVY[kind] == true or more == true
	local life = if level == 1 then 0.3 elseif heavy then 0.95 else 0.5
	local s = Ink.begin(life, level)
	if not s then
		return 0
	end
	local g = Ink.group(s, Ink.facing(at) * CFrame.new(0, 0, -1.3))
	local dir, bias = 0, 0
	if way then
		local v = g.at:VectorToObjectSpace(way)
		dir, bias = math.atan2(v.Y, v.X), 0.55 * math.min(1, math.sqrt(v.X * v.X + v.Y * v.Y))
	end
	local size = (SIZE[kind] or 1) * (if level == 1 then 0.8 elseif level == 2 then 0.85 elseif more and not HEAVY[kind] then 1.42 else 1.1) * (if Effects.calm then 0.8 else 1)
	local b: Blow = { s = s, g = g, at = at, size = size, heavy = heavy, level = level, dir = dir, bias = bias, way = way, look = look }
	if level == 1 then
		bones(b, 0.24)
		return level
	end
	Ink.hold(s, if Effects.calm then 0 elseif heavy then 0.1 else 0.045)
	-- (The black first: it's under everything.)
	if not Effects.calm then
		Marks.swirl(g, { n = if heavy then (if level == 3 then 6 else 3) elseif level == 3 then 3 else 1, r = (if heavy then 4.2 else 2.9) * size, w = (if heavy then 1.25 else 0.8) * size, life = if heavy then 0.46 else 0.3, spin = 2.2 })
	end
	look.draw(b)
	bones(b, if heavy then 0.34 else 0.24)
	if level == 3 then
		Marks.sparks(g, { n = if heavy then 9 else 5, speed = if heavy then 34 else 24, w = 0.42, colour = look.main, tip = look.pale, life = if heavy then 0.5 else 0.36, edge = heavy, dir = if way and bias > 0.2 then dir else nil, spread = 2.6 })
		if heavy then
			Marks.glint(g, { r = 8.5 * size, w = 0.85 * size, life = 0.2, colour = look.main, tall = 0.42 })
			Marks.ring(floor(b), { r0 = 1.5, r1 = 10 * size, w = 0.9, colour = look.main, life = 0.42, edge = 0.4 })
		end
	end
	return level
end

---------------------------------------------------------------------------------------------------
-- The swing itself: an arc of light with a dark edge, ahead of whatever's in their hand
---------------------------------------------------------------------------------------------------
-- How each goes: round, over the top, or straight out. From where to where (as the joint turns), and how fat.
type Arc = { how: string, from: number, to: number, r: number, w: number, tilt: number? }
local ARCS: { [string]: Arc } = {
	Bat = { how = "round", from = 0.35, to = -2.7, r = 5.4, w = 1.5, tilt = 0.18 },
	Slap = { how = "round", from = 0.7, to = -3, r = 6, w = 2.4, tilt = 0.08 },
	Pillow = { how = "round", from = 0.3, to = -2.7, r = 5.4, w = 2.1, tilt = 0.36 },
	Moon = { how = "round", from = 0.5, to = -3, r = 6.4, w = 1.5, tilt = 0.3 },
	Scepter = { how = "round", from = 0.4, to = -2.8, r = 5.8, w = 1.5, tilt = 0.14 },
	Anchor = { how = "round", from = 0.9, to = -3.1, r = 6.4, w = 2.3, tilt = 0.05 },
	Loot = { how = "round", from = 0.2, to = -2.6, r = 5.2, w = 1.8, tilt = 0.4 },
	Trout = { how = "round", from = -3.4, to = -0.4, r = 5.2, w = 1.5, tilt = -0.15 },
	Squeaker = { how = "over", from = 1.9, to = -0.35, r = 4.4, w = 1, tilt = 0 },
	Lolly = { how = "over", from = 2.2, to = -0.6, r = 5.2, w = 1.6, tilt = 0.35 },
	Pan = { how = "over", from = 2.5, to = -0.75, r = 5.6, w = 2.1, tilt = 0 },
	Storm = { how = "over", from = 2.6, to = -0.8, r = 6.4, w = 2.5, tilt = 0.12 },
	Glove = { how = "out", from = 1.5, to = 10.5, r = 0.9, w = 1 },
	Wand = { how = "out", from = 1.5, to = 7, r = 0.6, w = 0.6 },
}
Blows.ARCS = ARCS
-- `root`: whoever's swinging. It goes round with them.
function Blows.swing(kind: string, root: BasePart, close: boolean)
	local level = Blows.level(root.CFrame.Position, close)
	if level < 2 then
		return
	end
	local about, look, arc = Config.Weapons[kind], LOOKS[kind] or LOOKS.Bat, ARCS[kind] or ARCS.Bat
	local lands = if about then about.lands else 0.13
	local long = lands + 0.2
	local s = Ink.begin(long, level)
	if not s then
		return
	end
	local round = arc.how == "round"
	local function there(): CFrame
		local cf = root.CFrame * CFrame.new(0.3, 0.5, 0)
		if round then
			return cf * CFrame.Angles(math.pi / 2 + (arc.tilt or 0), (arc.tilt or 0) * 0.8, 0)
		end
		return cf * CFrame.Angles(0, math.pi / 2 + (arc.tilt or 0), 0)
	end
	local g = Ink.group(s, there())
	if arc.how == "out" then
		-- (Straight at them, and lines left hanging along the way it went.)
		for k = -1, 1 do
			local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, look.main, WHITE, 1.5)
			if under and one then
				Ink.each(s, function(t)
					local x = math.clamp((t - lands * 0.25) / (lands * 0.9), 0, 1)
					local gone = math.clamp((t - lands) / (long - lands), 0, 1)
					if x <= 0 then
						Ink.hide(one)
						Ink.hide(under)
						return
					end
					local y = k * arc.r
					local a, b = arc.from + (arc.to - arc.from) * gone * 0.9, arc.from + (arc.to - arc.from) * Marks.out(x)
					local w = arc.w * (if k == 0 then 1 else 0.55) * (1 - gone)
					Ink.turn(g, there())
					Ink.line(one, V(a, y, 0), V(b, y * 0.7, 0), 0, w)
					Ink.line(under, V(a - 0.3, y, 0), V(b + 0.25, y * 0.7, 0), 0, w + 0.36 * (1 - gone))
				end)
			end
		end
		return
	end
	-- (Black, its own colour, and a white edge to it that only this player's own has.)
	for n = 1, level do
		local colour, bright = if n == 1 then BLACK elseif n == 2 then look.main else WHITE, if n == 3 then 2.4 else 1.1
		local tail, head = Ink.stroke(g, colour, nil, bright), Ink.stroke(g, colour, nil, bright)
		if not tail or not head then
			break
		end
		Ink.each(s, function(t)
			if n == 1 then
				Ink.turn(g, there())
			end
			-- (The head's where the weapon is; the tail catches up with it once it's landed.)
			local x = math.clamp((t - lands * 0.3) / (lands * 0.95), 0, 1)
			local gone = math.clamp((t - lands * 1.05) / (long - lands * 1.05), 0, 1)
			if x <= 0 or gone >= 1 then
				Ink.hide(tail)
				Ink.hide(head)
				return
			end
			local to = arc.from + (arc.to - arc.from) * Marks.out(x)
			local from = arc.from + (arc.to - arc.from) * math.max(0, (x - 0.55) * 0.5 + 0.72 * Marks.out(gone))
			local w = arc.w * (if n == 1 then 1 elseif n == 2 then 0.78 else 0.3) * (1 - gone ^ 2) + (if n == 1 then 0.35 * (1 - gone) else 0)
			local mid = from + (to - from) * 0.72
			local r = arc.r + (if n == 3 then arc.w * 0.26 else 0)
			if math.abs(to - from) < 0.06 then
				Ink.hide(tail)
				Ink.hide(head)
				return
			end
			Ink.arc(tail, 0, 0, -0.12 * n, r, from, mid, 0, w)
			Ink.arc(head, 0, 0, -0.12 * n, r, mid, to, w, w * 0.16)
		end)
	end
end

---------------------------------------------------------------------------------------------------
-- The ones that matter
---------------------------------------------------------------------------------------------------
-- The colour goes out of everything for a beat. (Once a second at the very most; Effects has the last word.)
local blank = -math.huge
function Blows.blank(colour: Color3): boolean
	local now = os.clock()
	if now - blank < 1.05 then
		return false
	end
	blank = now
	Effects.impact(colour)
	return true
end

type Top = { s: Ink.Show, g: Ink.Group, ground: Ink.Group, up: Ink.Group }
-- White hot, black going round it, needles to the edge of the screen, and the floor in pieces.
local function top(at: Vector3, feet: Vector3, colour: Color3, pale: Color3, level: number, size: number, life: number): Top?
	local s = Ink.begin(life, level)
	if not s then
		return nil
	end
	local g = Ink.group(s, Ink.facing(at) * CFrame.new(0, 0, -1.6))
	local ground, up = Ink.group(s, Ink.floor(feet + V(0, 0.25, 0))), Ink.group(s, CFrame.new(feet) * CFrame.Angles(0, math.atan2(g.at.LookVector.X, g.at.LookVector.Z) + math.pi, 0))
	local calm = Effects.calm
	Ink.hold(s, if calm then 0 elseif level == 3 then 0.14 else 0.06)
	Marks.cracks(ground, { n = if level == 3 then 8 else 4, r = 9 * size, w = 0.55, colour = colour, life = 1.1 })
	if not calm then
		Marks.swirl(g, { n = if level == 3 then 9 else 4, r = 4.6 * size, w = 1.7 * size, life = 0.62, spin = 3.4, sweep = 2.1, grow = 0.95 })
		Marks.swirl(g, { n = if level == 3 then 3 else 1, r = 3.7 * size, w = 0.9 * size, life = 0.5, spin = 4, sweep = 1.8, colour = pale, z = -0.3, grow = 0.8 })
	end
	Marks.star(g, { n = if calm then 8 elseif level == 3 then 17 else 9, r0 = 2 * size, r1 = 11.5 * size, w = 0.95 * size, colour = colour, life = 0.42, edge = 0.4 })
	Marks.core(g, { r = 2.7 * size, life = 0.3, rim = 0.6, swell = 0.35 })
	Marks.ring(ground, { r0 = 2, r1 = 15 * size, w = 1.3, colour = pale, life = 0.55, edge = 0.5 })
	if level == 3 then
		Marks.sparks(g, { n = if calm then 4 else 12, speed = 44, w = 0.6, colour = colour, tip = pale, life = 0.75, edge = true, r0 = 2 })
	end
	return { s = s, g = g, ground = ground, up = up }
end
-- Small ones, going off in the air round it for a while after.
local function after(t: Top, n: number, high: number, wide: number, colour: Color3, from: number, long: number)
	for k = 1, n do
		local a = k * 2.39996
		Marks.glint(t.up, { r = 1.5 + k % 3 * 0.5, w = 0.55, life = 0.32, colour = colour, tall = 1, x = math.cos(a) * wide * (0.4 + (k % 4) * 0.2), y = high * ((k * 0.618) % 1), wait = from + k / n * long, edge = 0.22 })
	end
end

-- A cocoon's been knocked out of somebody's hands: light where it went up. `colour`: how rare it is.
function Blows.loose(at: Vector3, colour: Color3, close: boolean, own: boolean)
	local level = Blows.level(at, close)
	if level == 0 then
		return
	end
	local feet = at - FEET
	local t = top(at + V(0, 3.4, 0), feet, colour, WHITE, level, if level == 3 then 0.72 elseif level == 2 then 0.55 else 0.42, 1.25)
	if t then
		Marks.pillar(t.up, { r = if level == 3 then 2 else 1.1, high = 70, colour = colour, life = 0.75 })
		if level == 3 then
			after(t, 4, 12, 4, colour, 0.25, 0.5)
		end
	end
	if own then
		Slashes.cut(WHITE, 4, 0.8)
	end
end

-- Knocked out. `way`: where they've gone. `own`: this player did it; `me`: it was done to this player.
local KO = rgb(255, 196, 40)
function Blows.out(at: Vector3, way: Vector3?, own: boolean, me: boolean, more: number?)
	local level = Blows.level(at, own or me)
	if level == 0 then
		return
	end
	local colour = if me then Palette.Red else KO
	local many = math.clamp(more or 1, 1, 4)
	local t = top(at, at - FEET, colour, rgb(255, 240, 190), level, (if level == 3 then 0.9 elseif level == 2 then 0.6 else 0.42) * (1 + (many - 1) * 0.1), 1.3)
	if t and way and level >= 2 then
		-- (Right out of it, and up: three lines behind them as they go.)
		local g = Ink.group(t.s, CFrame.new(at))
		for k = -1, 1 do
			local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, colour, WHITE, 1.5)
			if under and one then
				local side = way:Cross(Vector3.yAxis) * k * 0.9
				Ink.each(t.s, function(x)
					local u = Marks.part(x, 0.5)
					local to, w = side + way * 3 * u + V(0, 1 + 8 * Marks.out(u), 0), (if k == 0 then 1.3 else 0.7) * (1 - u)
					Ink.line(one, side + V(0, 7 * u * u, 0), to, 0, w)
					Ink.line(under, side + V(0, 7 * u * u - 0.4, 0), to + V(0, 0.3, 0), 0, w + 0.45 * (1 - u))
				end)
			end
		end
	end
	if own or me then
		Blows.blank(colour)
		Slashes.cut(if me then rgb(255, 214, 210) else WHITE, if own then 6 + many else 5, 1)
		Slashes.ink(if own then 1 else 0.8)
	end
end
-- And where they've come down: a thump, and stars going round their head for as long as they're lying there.
-- `where`: wherever they are by then.
function Blows.dizzy(where: () -> Vector3?, seconds: number, close: boolean)
	local at = where()
	local level = if at then Blows.level(at, close) else 0
	if not at or level < 2 then
		return
	end
	local s = Ink.begin(seconds, level)
	if not s then
		return
	end
	Marks.ring(Ink.group(s, Ink.floor(at - V(0, 2.5, 0))), { r0 = 1, r1 = 7, w = 0.8, colour = Palette.Cream, life = 0.4 })
	local spot = at
	for k = 1, 3 do
		local g = Ink.group(s, CFrame.new(at))
		local points = {}
		for n = 0, 4 do
			local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, KO, rgb(255, 236, 150), 1.5)
			if under and one then
				local a = n / 5 * TAU + math.pi / 2
				table.insert(points, { one = one, under = under, way = V(math.cos(a), math.sin(a), 0) })
			end
		end
		local drawn = -1
		Ink.each(s, function(t)
			if k == 1 then
				spot = where() or spot
			end
			local a = t * 4.4 + k / 3 * TAU
			local middle = spot + V(math.cos(a) * 2.3, 0.6 + math.sin(t * 7 + k) * 0.2, math.sin(a) * 2.3)
			Ink.turn(g, Ink.facing(middle) * CFrame.Angles(0, 0, t * 2.6))
			local size = math.floor(math.min(1, t * 6, (seconds - t) * 5) * 12 + 0.5) / 12
			if size ~= drawn then
				drawn = size
				for _, p in points do
					Ink.line(p.one, V(0, 0, -0.1), p.way * 0.72 * size + V(0, 0, -0.1), 0.62 * size, 0)
					Ink.line(p.under, V(0, 0, 0), p.way * 1.08 * size, 0.98 * size, 0)
				end
			end
		end)
	end
end

-- Taken, right out of their hands. `from`: where whoever lost it is. `colour`: how rare it is.
-- `own`: this player took it. `me`: it was this player's.
local STAR = Marks.poly(5, 0.72, 2, math.pi / 2)
function Blows.steal(at: Vector3, from: Vector3?, colour: Color3, own: boolean, me: boolean)
	local close = own or me
	local level = Blows.level(at, close)
	if level == 0 then
		return
	end
	local feet = at - FEET
	local glow = if me then Palette.Red elseif own then KO else colour
	local t = top(at + V(0, 3.6, 0), feet, glow, colour, level, if level == 3 then 1.12 elseif level == 2 then 0.7 else 0.45, if level == 3 then 2 else 1.2)
	if t then
		Marks.pillar(t.up, { r = if level == 3 then 3 else 1.5, high = 95, colour = colour, life = if level == 3 then 1.15 else 0.8 })
		if level == 3 then
			Marks.rune(t.s, feet + V(0, 0.3, 0), { r = 9.5, colour = glow, pale = colour, sign = STAR, life = 1.8, spin = 1.8, w = 0.42 })
			Marks.coil(t.up, { n = 6, r = 3.4, high = 15, w = 1.2, colour = glow, life = 1, wait = 0.1 })
			after(t, 9, 15, 7, colour, 0.3, 1.1)
		end
	end
	local gap = if from then from - at else Vector3.zero
	if close and from and gap.Magnitude > 2 and gap.Magnitude < 70 then
		-- (From their hands to yours; and when it's yours that's gone, the way it went.)
		local s = Ink.begin(if me then 1.5 else 0.6, 3)
		if s then
			local g = Ink.group(s, CFrame.new(at + V(0, 2.5, 0)))
			local under, one = Ink.stroke(g, BLACK), Ink.stroke(g, WHITE, colour, 1.8)
			if under and one then
				Ink.each(s, function(x)
					local u = Marks.part(x, 0.5)
					local a = gap * (1 - u * u) + V(0, 2.5 * u, 0)
					local w = 2 * (1 - u)
					Ink.curve(one, a, -gap * 0.25 + V(0, gap.Magnitude * 0.22, 0), Vector3.zero, -gap * 0.25 - V(0, gap.Magnitude * 0.15, 0), 0.1, w)
					Ink.curve(under, a, -gap * 0.25 + V(0, gap.Magnitude * 0.22, 0), Vector3.zero, -gap * 0.25 - V(0, gap.Magnitude * 0.15, 0), 0.5 * (1 - u), w + 0.7 * (1 - u))
				end)
			end
			if me then
				-- (Arrowheads along the floor from you to them, one after another: that way!)
				local flat = V(-gap.X, 0, -gap.Z)
				local along = flat.Unit
				local road = Ink.group(s, CFrame.lookAt(from - FEET + V(0, 0.35, 0), from - FEET + V(0, 0.35, 0) + along) * CFrame.Angles(math.pi / 2, 0, 0))
				local n = math.clamp(math.floor(flat.Magnitude / 3.4), 1, 7)
				for k = 1, n do
					for side = -1, 1, 2 do
						local dark, lit = Ink.stroke(road, BLACK), Ink.stroke(road, Palette.Red, nil, 1.5)
						if dark and lit then
							Ink.each(s, function(x)
								local beat = math.clamp(math.sin((x * 2.6 - k / n) * TAU) * 0.5 + 0.5, 0, 1) * (1 - Marks.part(x - 1.1, 0.4))
								local y = -(k * flat.Magnitude / (n + 0.6))
								local w = 0.25 + 0.6 * beat
								Ink.line(lit, V(0, y - 0.9, -0.2), V(side * 1.3, y + 0.5, -0.2), w, w * 0.7)
								Ink.line(dark, V(0, y - 1.15, 0), V(side * 1.5, y + 0.7, 0), w + 0.34, w * 0.7 + 0.34)
							end)
						end
					end
				end
			end
		end
	end
	if close then
		Blows.blank(if own then KO else Palette.Red)
		Slashes.cut(if own then WHITE else rgb(255, 196, 190), if own then 11 else 8, 1.25)
		Slashes.ink(if own then 1.3 else 1.2)
	end
end

-- One that was nobody's, picked up.
function Blows.grab(at: Vector3, colour: Color3, close: boolean)
	local level = Blows.level(at, close)
	local s = if level > 0 then Ink.begin(0.8, level) else nil
	if not s then
		return
	end
	local g, up = Ink.group(s, Ink.facing(at + V(0, 4, 0))), Ink.group(s, CFrame.new(at - FEET))
	Marks.star(g, { n = if level == 3 then 10 else 5, r0 = 2.4, r1 = if level == 3 then 6 else 4, w = 0.6, colour = colour, life = 0.34, edge = if level == 1 then 0 else 0.3, even = true })
	if level >= 2 then
		Ink.turn(up, CFrame.new(at - FEET) * CFrame.Angles(0, math.atan2(g.at.LookVector.X, g.at.LookVector.Z) + math.pi, 0))
		Marks.coil(up, { n = 4, r = 2.6, high = 8, w = 0.8, colour = colour, life = 0.6 })
		Marks.ring(Ink.group(s, Ink.floor(at - FEET + V(0, 0.25, 0))), { r0 = 8, r1 = 1.5, w = 0.8, colour = colour, life = 0.3, inward = true })
	end
end

-- Whoever it was, for an instant: a black shape with a white edge to it, and nothing else.
local shade: Highlight? = nil
local shadeTo = 0
function Blows.shade(model: Model, seconds: number?)
	if Effects.calm then
		return
	end
	local h = shade
	if not h or not h.Parent then
		local new = Instance.new("Highlight")
		new.Name = "Shade"
		new.DepthMode = Enum.HighlightDepthMode.Occluded
		new.FillTransparency, new.OutlineTransparency = 0, 0
		new.FillColor, new.OutlineColor = BLACK, WHITE
		new.Parent = Workspace
		shade, h = new, new
	end
	if h then
		h.Adornee = model
		h.Enabled = true
		shadeTo = os.clock() + (seconds or 0.11)
	end
end

function Blows.step()
	local h = shade
	if h and h.Enabled and os.clock() >= shadeTo then
		h.Enabled = false
		h.Adornee = nil
	end
end
-- Nothing left of any of it.
function Blows.clear()
	blank = -math.huge
	if shade then
		shade:Destroy()
		shade = nil
	end
	Slashes.clear()
	Ink.away()
end

return Blows
