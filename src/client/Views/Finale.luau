--!strict
-- The last of a hatch, between the last crack and the burst: whatever's in there, as a black shape with the light
-- behind it. It comes up a blow at a time, and with every blow the odds of it go up, to exactly what they are
-- (Pets.oneIn) and never past it. Each kind has a place of its own for it:
--   Rays    the sun going round behind it, in its own colour (an ordinary one)
--   Gate    fire, and a ring of signs as big as a town, turning (Legendary, Mythic)
--   Wheels  gold wheels inside wheels, with eyes in them (Celestial)
--   Broken  the picture itself comes apart (Secret)
--   Tint    the whole world one colour, and another with every blow (Ethereal)
--   Dawn    planets going round it, wings of light opening (Blessed)
-- Then it goes dark, the finest of them more than once; and it opens. (Controllers/Reveal says when; the numbers and
-- the words are in UI/Ascent.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Short = require(ReplicatedStorage.Shared.Short)
local Buzz = require(script.Parent.Parent.Fx.Buzz)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Ascent = require(script.Parent.Parent.UI.Ascent)
local Backdrop = require(script.Parent.Backdrop)
local Mood = require(script.Parent.Mood)
local PetView = require(script.Parent.PetView)
local RealmKit = require(script.Parent.RealmKit)
local Swell = require(script.Parent.Swell)

local Finale = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local WHITE, BLACK = Palette.White, rgb(0, 0, 0)
local LIT, SOFT = RealmKit.LIT, RealmKit.SOFT

local OVER = 1700 -- over the base, like the ride's
local TALL = 15 -- how tall it is by the last blow, in studs
-- How many blows, by how fine a kind it is, and how far apart the first two and the last two are.
local BLOWS = { 2, 2, 3, 3, 4, 5, 5, 6, 6, 7 }
local GAP = { 0.5, 0.34 }
local HOLD = 0.42 -- the last of them, before it opens
local DARK = { from = 5, long = 0.55, twice = 9, line = 1.15 } -- from this kind up it goes dark first; and from this one it says so
Finale.NOT_YET = "IT'S NOT OVER YET..."

-- What's said of odds like that.
Finale.WORDS = { { 1e9, "IMPOSSIBLE!!!" }, { 1e8, "OUT OF THIS WORLD!" }, { 1e7, "COSMIC LUCK!" }, { 1e6, "GODLY!" }, { 1e5, "ULTRA LUCKY!" }, { 1e4, "MEGA LUCKY!" }, { 1e3, "SUPER LUCKY!" }, { 100, "LUCKY!" } } :: { { any } }
local COLOURS = Ascent.LUCKS

type Blow = { at: number, odds: number?, word: string?, colour: Color3, size: number, dark: boolean? }
type Place = {
	light: Mood.Light,
	sky: (k: number, colour: Color3) -> RealmKit.Sky, -- as it is from the `k`th blow on
	build: (s: RealmKit.Scene, main: Color3, glow: Color3) -> (),
	-- `since` the last blow, in seconds; `k`: which that was; `far`: 0 to 1 through all of it.
	step: ((s: RealmKit.Scene, k: number, since: number, far: number, now: number) -> ())?,
	white: boolean?, -- it's a white shape on every other blow
}
export type Finale = {
	home: Folder,
	stage: CFrame,
	scene: RealmKit.Scene,
	place: Place,
	sky: Backdrop.Backdrop,
	pet: PetView.View,
	body: Swell.Swell,
	top: number, -- how tall it is at its own size
	blows: { Blow },
	k: number,
	t: number,
	long: number,
	size: number, was: number,
	since: number,
	ink: { { p: BasePart, colour: Color3, material: Enum.Material, shine: number } },
	off: { any },
	eyes: { BasePart },
	bright: number,
	light: Mood.Light,
	asked: number,
	main: Color3,
}

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
local function night(over: { [string]: any }?): Mood.Light
	local about: { [string]: any } = { bright = 0, exposure = 0, contrast = 0.2, bloom = 0.7 }
	for name, x in over or ({} :: { [string]: any }) do
		about[name] = x
	end
	return RealmKit.light(rgb(18, 16, 24), WHITE, about)
end

---------------------------------------------------------------------------------------------------
-- The places. (The shape stands at the foot of the scene, facing -Z; they're behind it and round it.)
---------------------------------------------------------------------------------------------------

local PLACES: { [string]: Place } = {}

-- Long wedges of light from a middle, going round. `n` of them, `long` studs, each `wide` of its share.
local function sunburst(s: RealmKit.Scene, at: CFrame, n: number, long: number, wide: number, colours: { Color3 }, spin: number, fade: number?)
	RealmKit.turning(s, at, { spin = V(0, 0, spin) }, function(on, middle)
		for k = 1, n do
			local a, half = k / n * math.pi * 2, math.pi / n * wide
			local function out(x: number, far: number): Vector3
				return (middle * CF(math.cos(x) * far, math.sin(x) * far, 0)).Position
			end
			Kit.triangle(on, "Ray", middle.Position, out(a - half, long), out(a + half, long), 0.4, colours[(k - 1) % #colours + 1], { material = Enum.Material.Neon, shadow = false, fade = fade or 0 })
		end
	end)
end

PLACES.Rays = {
	light = night(),
	sky = function(k, colour)
		local deep = colour:Lerp(BLACK, 0.55)
		return { top = deep, mid = colour:Lerp(BLACK, 0.15 + 0.1 * (k % 2)), low = deep }
	end,
	build = function(s, main, glow)
		-- (Its own colour, deep and bright by turns, and a white heart to it: pale all over and the shape's lost.)
		sunburst(s, s.base * CF(0, TALL * 0.5, 60), 14, 170, 1, { main:Lerp(BLACK, 0.12), main:Lerp(BLACK, 0.52) }, 0.9)
		sunburst(s, s.base * CF(0, TALL * 0.5, 57), 9, 40, 0.5, { glow }, -1.4, 0.2)
		Kit.cylinder(s.home, "Floor", 30, 0.6, s.base * CF(0, -0.4, 4), BLACK, SOFT)
		RealmKit.hoop(s.home, s.base * CF(0, 0, 4) * A(-math.pi / 2, 0, 0), 31, 0.9, 0.5, { glow }, 24)
	end,
}

PLACES.Gate = {
	light = night(),
	sky = function(k, _)
		return { top = BLACK, mid = rgb(30 + k * 14, 8 + k * 4, 4), low = rgb(255, 104, 16), disc = { colour = rgb(255, 176, 50), size = 0.3 + k * 0.05, x = 0.5, y = 0.48, ring = rgb(255, 84, 10) } }
	end,
	build = function(s, _main, glow)
		local at = s.base * CF(0, TALL * 0.55, 46)
		local fire, gold = rgb(255, 92, 14), rgb(255, 208, 92)
		-- (Three rings, one inside another, with signs cut in the widest.)
		RealmKit.turning(s, at, { spin = V(0, 0, 0.28) }, function(on, m)
			RealmKit.hoop(on, m, 84, 1.5, 1.5, { gold }, 22)
			RealmKit.hoop(on, m, 68, 0.9, 1, { fire }, 18)
			for k = 1, 11 do
				local cf = m * A(0, 0, k / 11 * math.pi * 2) * CF(0, 38, 0)
				Kit.block(on, "Sign", V(0.9, 5.6, 0.8), cf, gold, LIT)
				Kit.block(on, "Sign", V(4.4, 0.9, 0.8), cf * CF(0, (k % 3 - 1) * 1.9, 0) * A(0, 0, (k % 2) * 0.7), gold, LIT)
			end
		end)
		RealmKit.turning(s, at * CF(0, 0, -3), { spin = V(0, 0, -0.62) }, function(on, m)
			RealmKit.hoop(on, m, 48, 1.1, 1, { glow }, 16)
			for k = 1, 8 do
				RealmKit.spike(on, m * A(0, 0, k / 8 * math.pi * 2) * CF(0, 24, 0), 4, 9, gold, LIT, true)
			end
		end)
		sunburst(s, at * CF(0, 0, 8), 10, 150, 0.34, { fire, rgb(200, 40, 8) }, 0.16, 0.25)
		Kit.cylinder(s.home, "Beam", 7, 260, s.base * CF(0, 60, 20), gold, { material = Enum.Material.Neon, shadow = false, fade = 0.55 })
		Kit.cylinder(s.home, "Beam", 2.6, 260, s.base * CF(0, 60, 19), WHITE, LIT)
		Kit.cylinder(s.home, "Floor", 40, 1, s.base * CF(0, -0.6, 4), rgb(20, 12, 12), SOFT)
		RealmKit.hoop(s.home, s.base * CF(0, 0, 4) * A(-math.pi / 2, 0, 0), 41, 1, 0.6, { fire }, 24)
	end,
}

PLACES.Wheels = {
	light = night(),
	sky = function(k, _)
		return { top = rgb(8, 10, 46), mid = rgb(26 + k * 10, 32 + k * 8, 110 + k * 12), low = rgb(236, 150, 120), stars = 60, disc = { colour = rgb(255, 232, 170), size = 0.3 + k * 0.04, x = 0.5, y = 0.46, ring = rgb(255, 214, 120) } }
	end,
	build = function(s, main, _)
		local at = s.base * CF(0, TALL * 0.55, 34)
		local gold, cream = rgb(255, 206, 96), rgb(255, 246, 214)
		for n, x in { { 76, V(0.5, 0.16, 0) }, { 60, V(-0.34, 0.5, 0) }, { 45, V(0.2, -0.7, 0.3) } } :: { { any } } do
			RealmKit.turning(s, at * A(n * 0.9, n * 0.7, 0), { spin = x[2] }, function(on, m)
				RealmKit.hoop(on, m, x[1], 2.6, 2.6, { if n == 2 then cream else gold }, 18)
				for k = 1, 6 do
					-- (Eyes, all round the rim, and every one of them open.)
					local cf = m * A(0, 0, (k + n * 0.3) / 6 * math.pi * 2) * CF(0, x[1] / 2, 0)
					Kit.egg(on, "White", V(5.4, 3.6, 3.4), cf, WHITE, LIT)
					Kit.ball(on, "Iris", 2.3, cf * CF(0, 0, -1.3), main, LIT)
					Kit.ball(on, "Pupil", 1.2, cf * CF(0, 0, -2.1), BLACK, SOFT)
				end
			end)
		end
		sunburst(s, at * CF(0, 0, 40), 12, 190, 0.3, { gold }, -0.12, 0.72)
	end,
}

PLACES.Broken = {
	light = night(),
	sky = function(k, _)
		local pairs_ = { { rgb(30, 0, 50), rgb(200, 40, 255) }, { rgb(0, 30, 40), rgb(0, 255, 240) }, { rgb(50, 0, 20), rgb(255, 30, 120) } }
		local c = pairs_[(k - 1) % 3 + 1]
		return { top = BLACK, mid = c[1], low = BLACK, bands = { c[2], c[2] } }
	end,
	build = function(s, _, glow)
		local bars, slabs = {}, {}
		for _, side in { -1, 1 } do
			for k = 1, 11 do
				table.insert(bars, Kit.block(s.home, "Bar", V(3, 10, 1), s.base * CF(side * (14 + k * 4.2), 6, 30), ({ rgb(0, 255, 240), glow, rgb(255, 30, 150) })[k % 3 + 1], LIT))
			end
		end
		for k = 1, 16 do
			table.insert(slabs, Kit.block(s.home, "Slab", V(10 + k % 5 * 7, 0.8 + k % 3 * 0.8, 0.6), s.base * CF(0, k * 1.6 - 4, 24), if k % 2 == 0 then rgb(0, 255, 240) else rgb(255, 30, 150), { material = Enum.Material.Neon, shadow = false, fade = 0.15 }))
		end
		-- (A floor in squares, black and violet, coming apart at the edges.)
		for x = -3, 3 do
			for z = 0, 3 do
				if (x + z) % 2 == 0 then
					Kit.block(s.home, "Square", V(9, 0.5, 9), s.base * CF(x * 9, -0.6 - math.abs(x) * (z % 2) * 1.2, z * 9 - 4), rgb(110, 30, 190), LIT)
				end
			end
		end
		s.things.bars, s.things.slabs = bars, slabs
	end,
	step = function(s, k, since, _, now)
		local loud = math.max(0.25, 1 - since * 1.6)
		for n, b in s.things.bars do
			local high = 4 + 34 * loud * math.abs(math.noise(n * 0.7, now * 3.1, k))
			b.Size = V(3, high, 1)
			b.CFrame = s.base * CF((if n <= 11 then -1 else 1) * (14 + ((n - 1) % 11 + 1) * 4.2), high / 2 - 1, 30)
		end
		-- (They only jump a few times a second: it's a picture breaking, not a light flashing.)
		local beat = math.floor(now * 7)
		for n, b in s.things.slabs do
			local on = math.noise(n * 3.3, beat * 0.71) > 0.5 - loud * 0.7
			b.CFrame = if on then s.base * CF(math.noise(n, beat * 0.37) * 44, n * 1.6 - 4 + math.noise(beat * 0.9, n) * 3, 24) else CF(0, -440, 0)
		end
	end,
}

PLACES.Tint = {
	light = night(),
	white = true,
	sky = function(k, colour)
		-- (One flat colour, edge to edge.)
		return { top = colour, mid = colour, low = colour:Lerp(BLACK, 0.12 + 0.02 * k), disc = { colour = colour:Lerp(WHITE, 0.55), size = 0.5 + 0.06 * k, x = 0.5, y = 0.5, ring = colour:Lerp(WHITE, 0.25) } }
	end,
	build = function(s, _, _)
		for n = 1, 4 do
			RealmKit.turning(s, s.base * CF(0, TALL * 0.5, 30 + n * 8), { spin = V(0, 0, (if n % 2 == 0 then -1 else 1) * 0.5) }, function(on, m)
				-- (Broken rings of ink, one behind another.)
				for k = 1, 10 do
					if (k + n) % 5 ~= 0 then
						Kit.block(on, "Ink", V((26 + n * 16) * math.pi / 10 * 0.86, 1.1 + n * 0.5, 0.6), m * A(0, 0, k / 10 * math.pi * 2) * CF(0, 13 + n * 8, 0), BLACK, SOFT)
					end
				end
			end)
		end
		sunburst(s, s.base * CF(0, TALL * 0.5, 74), 12, 190, 0.22, { BLACK }, 0.2)
	end,
}

PLACES.Dawn = {
	light = night({ bloom = 0.9 }),
	sky = function(k, _)
		-- (Night, rose, gold, white: by way of each other, never by way of brown.)
		local hours = { rgb(44, 20, 120), rgb(120, 36, 190), rgb(226, 50, 160), rgb(255, 92, 110), rgb(255, 150, 60), rgb(255, 196, 70), rgb(255, 236, 170) }
		local n = math.clamp(k, 1, #hours)
		return { top = hours[math.max(1, n - 2)]:Lerp(BLACK, 0.45 - n * 0.05), mid = hours[n], low = hours[math.min(#hours, n + 1)], stars = 80, disc = { colour = WHITE, size = 0.3 + k * 0.07, x = 0.5, y = 0.45, ring = rgb(255, 224, 140) } }
	end,
	build = function(s, _, glow)
		local at = s.base * CF(0, TALL * 0.55, 30)
		local gold = rgb(255, 204, 96)
		sunburst(s, at * CF(0, 0, 50), 14, 200, 0.34, { glow, gold }, 0.1, 0.6)
		-- (Rings round it, and worlds on them.)
		for n, across in { 58, 84 } do
			RealmKit.turning(s, at * A(1.2, 0, n * 0.5 - 0.7), { spin = V(0, 0.9 - n * 0.3, 0) }, function(on, m)
				Kit.ring(on, "Orbit", across, 0.7, 0.5, m, { gold }, 22, LIT)
				for k = 1, 2 + n do
					local cf = m * A(0, k / (2 + n) * math.pi * 2, 0) * CF(0, 0, across / 2)
					Kit.ball(on, "World", 4 + k % 2 * 2.4, cf, ({ rgb(90, 170, 255), rgb(255, 130, 90), rgb(190, 130, 255), rgb(110, 220, 160) })[k], SOFT)
					Kit.ball(on, "World", 4.5 + k % 2 * 2.6, cf * CF(0, 0, 0.5), WHITE, { material = Enum.Material.Neon, shadow = false, fade = 0.6 })
				end
			end)
		end
		-- (Wings, folded till the end: nine feathers a side.)
		local wings = {}
		for _, side in { -1, 1 } do
			for k = 1, 9 do
				table.insert(wings, { p = Kit.egg(s.home, "Feather", V(3.4, 20 + k * 2.6, 1), CF(0, -440, 0), if k % 3 == 0 then gold else WHITE, LIT), side = side, k = k })
			end
		end
		s.things.wings = wings
		RealmKit.turning(s, s.base * CF(0, TALL * 1.3, 3) * A(0.3, 0, 0), { spin = V(0, 1.1, 0) }, function(on, m)
			Kit.ring(on, "Halo", 11, 0.9, 0.9, m, { rgb(255, 240, 180) }, 16, LIT)
		end)
	end,
	step = function(s, _, _, far, now)
		local open = ease((far - 0.35) / 0.6)
		for _, w in s.things.wings do
			local beat = math.sin(now * 3) * 0.05
			local a = (0.35 + (w.k - 1) * 0.2) * open + beat * open + 0.1
			local long = w.p.Size.Y
			w.p.CFrame = s.base * CF(w.side * 2, TALL * 0.62, 9 + w.k * 0.2) * A(0, 0, -w.side * a) * CF(0, long / 2 * (0.3 + 0.7 * open), 0)
		end
	end,
}

local WHERE = { Legendary = "Gate", Mythic = "Gate", Celestial = "Wheels", Secret = "Broken", Ethereal = "Tint", Blessed = "Dawn" } :: { [string]: string }
Finale.PLACES, Finale.WHERE = PLACES, WHERE
local TINTS = { rgb(30, 110, 255), rgb(150, 50, 240), rgb(255, 180, 20), rgb(240, 40, 50), rgb(0, 220, 200), rgb(255, 60, 170), rgb(250, 250, 255) }

---------------------------------------------------------------------------------------------------

-- The blows, with what each of them says: up to `one` (1 in so many), and if it's come out bigger than usual, a size at
-- a time up to that. Nothing it isn't is ever said.
function Finale.blows(rarity: string, one: number?, size: string?): ({ Blow }, number)
	local about = Config.Rarities[rarity]
	local order = if about.chance > 0 then math.clamp(about.order, 1, #BLOWS) else 5
	local sizes: { string } = {}
	local all: any = (Config :: any).Sizes
	if size and all and all[size] then
		for name, x in all do
			if x.order <= all[size].order then
				table.insert(sizes, name)
			end
		end
		table.sort(sizes, function(a, b)
			return all[a].order < all[b].order
		end)
	end
	local n = math.max(BLOWS[order], #sizes + 1)
	local list: { Blow } = {}
	local t = 0.12
	for k = 1, n do
		local x = if n > 1 then (k - 1) / (n - 1) else 1
		-- (As even a climb as there is, from 1 in 2 or so.)
		local odds = if one then (if k == n then one else math.max(2, math.floor(math.max(one, 4) ^ (0.16 + 0.84 * x)))) else nil
		local word: string? = nil
		local s = sizes[k - (n - #sizes)]
		if s then
			word = string.upper(s) .. "!"
		elseif odds then
			for _, w in Finale.WORDS do
				if odds >= w[1] then
					word = w[2]
					break
				end
			end
		end
		table.insert(list, { at = t, odds = odds, word = word, colour = COLOURS[math.clamp(math.floor(1 + (order - 1) * x * 0.8 + 0.5), 1, #COLOURS)], size = 0.42 + 0.58 * x })
		t += GAP[1] + (GAP[2] - GAP[1]) * x
	end
	-- (And for the finer ones it goes dark before the last: once it's silent, and the last is the real one.)
	if order >= DARK.from then
		local last = list[#list]
		last.dark = true
		last.at += if order >= DARK.twice then DARK.line else DARK.long
		t = last.at + GAP[2]
	end
	return list, t + HOLD - GAP[2]
end

function Finale.make(rarity: string, one: number?, size: string?, base: CFrame, home: Folder, pet: PetView.View, body: Swell.Swell): Finale
	local blows, long = Finale.blows(rarity, one, size)
	local place = PLACES[WHERE[rarity] or "Rays"]
	local main, glow = Palette.Rarity[rarity].main, Palette.Rarity[rarity].glow
	local stage = base * CF(0, OVER, 0) * A(0, math.pi, 0)
	local folder = Instance.new("Folder")
	folder.Name = "Finale"
	folder.Parent = home
	local scene: RealmKit.Scene = { home = folder, base = stage, high = 60, random = Random.new(5), turners = {}, things = {}, at = Vector3.zero, falling = false }
	place.build(scene, main, glow)
	local f: Finale = {
		home = folder, stage = stage, scene = scene, place = place, sky = Backdrop.make(folder), pet = pet, body = body, top = pet.top / body.by,
		blows = blows, k = 0, t = 0, long = long, size = 0.3, was = 0.3, since = 9, ink = {}, off = {}, eyes = {}, bright = 0, light = place.light, asked = 0, main = main,
	}
	-- (Two slanted eyes, for the dark.)
	for side = -1, 1, 2 do
		table.insert(f.eyes, Kit.wedge(folder, "Eye", V(0.5, 1.15, 3.6), CF(0, -440, 0), WHITE, LIT) :: BasePart)
	end
	Backdrop.paint(f.sky, place.sky(1, main))
	return f
end

-- Now: and whatever's in there is only a shape.
function Finale.begin(f: Finale)
	for _, d in f.pet.model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(f.ink, { p = d, colour = d.Color, material = d.Material, shine = d.Reflectance })
			d.Color, d.Material, d.Reflectance = BLACK, Enum.Material.SmoothPlastic, 0
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			if (d :: any).Enabled then
				table.insert(f.off, d);
				(d :: any).Enabled = false
			end
		end
	end
end

function Finale.press(f: Finale)
	f.asked = math.min(f.asked + 1, 2)
end
function Finale.done(f: Finale): boolean
	return f.t >= f.long
end

local function blow(f: Finale)
	f.k += 1
	local b = f.blows[f.k]
	local last = f.k == #f.blows
	f.was, f.size, f.since = f.size, b.size, 0
	local colour = if f.place.white then TINTS[if last then #TINTS else (f.k - 1) % (#TINTS - 1) + 1] else b.colour
	Backdrop.paint(f.sky, f.place.sky(f.k, if f.place.white then colour else f.main))
	if f.place.white then
		-- (Black on a colour, white on the next.)
		for _, x in f.ink do
			x.p.Color = if f.k % 2 == 0 and not last then WHITE else BLACK
		end
	end
	Ascent.hide("line")
	if b.odds then
		Ascent.say("odds", "1 IN " .. Short.count(b.odds), b.colour, 0.72 + 0.28 * b.size)
	end
	Ascent.say("word", b.word, b.colour, 0.7 + 0.3 * b.size)
	local foot = (f.stage * CF(0, 1, -2)).Position
	Effects.hoop(foot, b.colour, 40 + f.k * 8, 0.5)
	Effects.bits((f.stage * CF(0, TALL * 0.5, -3)).Position, { b.colour, WHITE, f.main }, 8 + f.k * 2, 46, 1, 0.9)
	Effects.shake(0.35 + 0.6 * b.size)
	Effects.punch(0.5 + 0.5 * b.size)
	Buzz.now(0.4 + 0.5 * b.size, 0.14)
	Sounds.play("landBoom", { pitch = 1.25 - 0.5 * b.size, volume = 0.4 + 0.5 * b.size })
	Sounds.play("ding", { pitch = 0.6 + 0.16 * f.k, volume = 0.7 })
	if last then
		Sounds.play("crash", { pitch = 0.7 })
	end
	f.bright = if last then 0.75 else 0.26
end

-- A frame: where whoever's looking is.
function Finale.step(f: Finale, now: number, dt: number): CFrame
	f.t += dt
	f.since += dt
	local next = f.blows[f.k + 1]
	if f.asked > 0 and f.since > 0.14 then
		f.asked -= 1
		f.t = if next then math.max(f.t, next.at) else f.long
	end
	local dark = false
	if next then
		if f.t >= next.at then
			blow(f)
			next = f.blows[f.k + 1]
		elseif next.dark and f.since > GAP[2] then
			dark = true
		end
	end
	local far = math.clamp(f.t / f.long, 0, 1)
	local s = f.scene
	RealmKit.step(s, now)
	if f.place.step then
		f.place.step(s, f.k, f.since, far, now)
	end
	-- The dark before the last: nothing at all but two eyes, and for the finest a line to say so.
	if dark and not s.things.dark then
		s.things.dark = true
		for _, d in s.home:GetChildren() do
			if d ~= f.sky.part and d.Name ~= "Eye" then
				(d :: any).Parent = nil
				table.insert(f.off, d)
			end
		end
		Backdrop.paint(f.sky, { top = BLACK, mid = BLACK, low = BLACK })
		Ascent.hide("odds")
		Ascent.hide("word")
		Sounds.play("beat", { pitch = 0.55, volume = 1 })
		if next and next.at - f.t > DARK.long * 0.9 + 0.2 then
			Ascent.say("line", Finale.NOT_YET, WHITE)
		end
	elseif not dark and s.things.dark then
		s.things.dark = nil
		for k = #f.off, 1, -1 do
			local d = f.off[k]
			if not d:IsA("ParticleEmitter") and not d:IsA("Beam") and not d:IsA("Trail") and not d:IsA("Light") then
				d.Parent = s.home
				table.remove(f.off, k)
			end
		end
	end
	local left = if dark and next then next.at - f.t else 0
	local wide = if dark then ease((0.42 - left) / 0.12) else 0
	for k, p in f.eyes do
		local side = if k == 1 then -1 else 1
		p.Size = V(0.5, math.max(0.06, 1.5 * wide), 4.2)
		p.CFrame = if wide > 0.02 then f.stage * CF(side * 3.7, TALL * 0.62, -4) * A(0, 0, side * 0.3) * A(0, side * -math.pi / 2, 0) else CF(0, -440, 0)
	end
	-- It: from the size it was, past the size it is, and back.
	local size = f.was + (f.size - f.was) * Effects.pop(math.clamp(f.since / 0.22, 0, 1))
	Swell.to(f.body, TALL / f.top * size)
	local lift = math.sin(now * 2) * 0.15
	PetView.pose(f.pet, if dark then CF(0, -440, 0) else f.stage * CF(0, lift, 0) * A(0, math.sin(now * 1.4) * 0.16, 0), now, 0.3)
	-- (In with every blow, and slowly nearer in between.)
	local near = 25 - 2.4 * f.since - far * 3 + 5 * math.max(0, 1 - f.since / 0.12)
	local eye = V(math.sin(now * 0.8) * 1.2, TALL * 0.34, -math.max(17, near))
	local cam = CFrame.lookAt((f.stage * CF(eye)).Position, (f.stage * CF(0, TALL * 0.47, 0)).Position)
	Backdrop.follow(f.sky, cam)
	return cam
end

-- Its own colours again, and everything of this is gone.
function Finale.clear(f: Finale)
	for _, x in f.ink do
		x.p.Color, x.p.Material, x.p.Reflectance = x.colour, x.material, x.shine
	end
	for _, d in f.off do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			d.Enabled = true
		else
			d:Destroy()
		end
	end
	f.home:Destroy()
	for _, what in { "odds", "word", "line", "luck" } :: { any } do
		Ascent.hide(what)
	end
end

return Finale
