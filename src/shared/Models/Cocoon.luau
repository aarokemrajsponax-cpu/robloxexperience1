--!strict
-- A cocoon: a cut crystal egg over a glowing core, so light shows through every join between its
-- facets. Each rarity is its own stone, and wears something of its own, so it can be told across the
-- arena by its outline as well as its colour:
--   Common     plain pearl                         Uncommon  jade, in a cradle of leaves
--   Rare       sapphire, in a skirt of crystals    Epic      amethyst, with shards circling it
--   Legendary  gold, with a crown and halos        Mythic    ruby, on black spines, in embers
--   Celestial  pearl, with wings, inside two turning rings
--   Dusk       Vespera's: dusk violet, folded in a butterfly's wings
-- A season's own (Shared/SeasonList) wears a gold band, stands in something of the season's and has its
-- sign on top.
--
-- Built standing at `at` (its middle), about four and a half studs tall. `facets` can be pushed
-- outwards to open it; `orbit` and `halos` are what a screen turns (client/Views/CocoonView).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Seasons = require(script.Parent.Parent.Seasons)
local Wings = require(script.Parent.Wings)

local Cocoon = {}

export type Facet = { parts: { BasePart }, out: Vector3, colour: Color3 }
export type Built = {
	model: Model,
	core: Part,
	facets: { Facet },
	orbit: { { part: BasePart, radius: number, high: number, turn: number, speed: number, tilt: number } },
	halos: { { parts: { Part }, offsets: { CFrame }, speed: number, tilt: number } },
	light: PointLight,
}

local Neon = Enum.Material.Neon
local Glass = Enum.Material.Glass

-- The cut: three rings of six points between two tips, each ring turned half a step from the last.
local SIDES = 6
local RINGS = { { -1.28, 1.18 }, { -0.05, 1.62 }, { 1.2, 1.14 } } -- { height, radius }
local BOTTOM, TOP = -2.15, 2.3
local GAP = 0.95 -- how much of its place each facet fills: the rest is light

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT: Kit.Look = { material = Neon, shadow = false }
local METAL: Kit.Look = { shine = 0.18, shadow = false }

-- What a season's cocoon has on top: about a stud and a half across, standing on `at`, seen from any side.
local SIGNS: { [string]: (m: Instance, at: CFrame, glow: Color3) -> () } = {}
function SIGNS.star(m, at, glow)
	for turn = 0, 1 do
		for k = 0, 4 do
			Kit.egg(m, "Point", V(0.36, 0.95, 0.24), at * A(0, turn * math.pi / 2, 0) * CF(0, 0.75, 0) * A(0, 0, k * math.pi * 2 / 5) * CF(0, 0.38, 0), glow, LIT)
		end
	end
	Kit.ball(m, "Heart", 0.5, at * CF(0, 0.75, 0), Palette.White, LIT)
end
function SIGNS.crystal(m, at, glow)
	for k = 0, 4 do
		local cf = at * A(0, k * math.pi * 2 / 5, 0) * A(math.rad(if k == 0 then 0 else 24), 0, 0)
		local long = if k == 0 then 1.7 else 1.05
		Kit.block(m, "Ice", V(0.36, long, 0.36), cf * CF(0, long / 2 - 0.1, 0) * A(0, 0.78, 0), if k % 2 == 0 then glow else Palette.shade(glow, -0.12), { material = Glass, fade = 0.1, shine = 0.2, shadow = false })
	end
end
function SIGNS.heart(m, at, glow)
	local red = rgb(214, 46, 76)
	for _, x in { -0.32, 0.32 } do
		Kit.egg(m, "Heart", V(0.78, 0.84, 0.56), at * CF(x, 0.98, 0) * A(0, 0, x * 0.8), red, METAL)
	end
	Kit.block(m, "Heart", V(0.74, 0.74, 0.4), at * CF(0, 0.68, 0) * A(0, 0, math.rad(45)), red, METAL)
	Kit.ball(m, "Glint", 0.18, at * CF(-0.4, 1.16, -0.24), glow, LIT)
end
function SIGNS.clover(m, at, glow)
	for k = 0, 3 do
		local a = math.rad(45 + k * 90)
		Kit.egg(m, "Leaf", V(0.74, 0.74, 0.26), at * CF(math.cos(a) * 0.42, 0.86 + math.sin(a) * 0.42, 0), rgb(56, 170, 78), { shadow = false })
	end
	Kit.ball(m, "Bead", 0.32, at * CF(0, 0.86, 0), glow, LIT)
	Kit.block(m, "Stem", V(0.14, 0.6, 0.14), at * CF(0, 0.2, 0), rgb(42, 120, 60), { shadow = false })
end
function SIGNS.flower(m, at, glow)
	for ring = 0, 1 do
		for k = 0, 5 do
			local cf = at * CF(0, 0.2 + ring * 0.22, 0) * A(0, (k + ring / 2) * math.pi / 3, 0) * A(math.rad(-62 + ring * 26), 0, 0)
			Kit.egg(m, "Petal", V(0.62, 1.05 - ring * 0.25, 0.18), cf * CF(0, 0.5, 0), if ring == 0 then rgb(238, 160, 184) else rgb(252, 224, 228), { shadow = false })
		end
	end
	Kit.ball(m, "Heart", 0.42, at * CF(0, 0.62, 0), Palette.shade(Palette.Yellow, 0.2), LIT)
	local _ = glow
end
function SIGNS.bolt(m, at, glow)
	for _, b in { { 0.18, 1.5, 0.45 }, { 0, 0.98, -0.95 }, { -0.18, 0.46, 0.45 } } do
		Kit.block(m, "Bolt", V(0.34, 0.86, 0.3), at * CF(b[1], b[2], 0) * A(0, 0, -b[3]), glow, LIT)
	end
end
function SIGNS.shell(m, at, glow)
	for k = -3, 3 do
		local turn = at * CF(0, 0.12, 0) * A(0, 0, -k * 0.36)
		Kit.egg(m, "Rib", V(0.4, 1.4 - math.abs(k) * 0.09, 0.34), turn * CF(0, 0.68, 0), if k % 2 == 0 then rgb(250, 206, 186) else rgb(240, 158, 132), { shadow = false })
	end
	Kit.ball(m, "Pearl", 0.42, at * CF(0, 0.34, -0.22), glow, LIT)
end
function SIGNS.sun(m, at, glow)
	Kit.ball(m, "Sun", 0.82, at * CF(0, 0.92, 0), glow, LIT)
	for k = 0, 7 do
		Kit.egg(m, "Ray", V(0.24, 0.62, 0.2), at * CF(0, 0.92, 0) * A(0, 0, k * math.pi / 4) * CF(0, 0.72, 0), Palette.Gold, METAL)
	end
end
function SIGNS.comet(m, at, glow)
	Kit.ball(m, "Comet", 0.72, at * CF(0.3, 1.0, 0), Palette.White, LIT)
	for k = 1, 4 do
		Kit.egg(m, "Tail", V(0.62 - k * 0.11, 0.62 - k * 0.11, 0.6), at * CF(0.3 - k * 0.36, 1.0 + k * 0.2, 0) * A(0, math.pi / 2, 0), glow:Lerp(rgb(70, 96, 190), k / 5), { material = Neon, fade = k * 0.12, shadow = false })
	end
end
function SIGNS.acorn(m, at, _glow)
	Kit.egg(m, "Nut", V(0.86, 1.1, 0.86), at * CF(0, 0.55, 0), rgb(206, 142, 66), METAL)
	Kit.egg(m, "Cup", V(1.02, 0.56, 1.02), at * CF(0, 1.0, 0), rgb(104, 66, 38), { shadow = false })
	Kit.egg(m, "Stem", V(0.18, 0.5, 0.18), at * CF(0, 1.36, 0) * A(0, 0, 0.3), rgb(84, 54, 32), { shadow = false })
end
function SIGNS.pumpkin(m, at, glow)
	for k = 0, 7 do
		Kit.egg(m, "Rib", V(0.72, 1.02, 0.72), at * CF(0, 0.55, 0) * A(0, k * math.pi / 4, 0) * CF(0, 0, 0.4), if k % 2 == 0 then rgb(238, 126, 36) else rgb(212, 100, 24), { shadow = false })
	end
	Kit.egg(m, "Stem", V(0.22, 0.62, 0.22), at * CF(0.04, 1.2, 0) * A(0, 0, -0.35), rgb(76, 116, 48), { shadow = false })
	for _, x in { -0.26, 0.26 } do
		Kit.block(m, "Eye", V(0.22, 0.22, 0.14), at * CF(x, 0.7, -0.72) * A(0, 0, 0.78), glow, LIT)
	end
	Kit.egg(m, "Grin", V(0.62, 0.16, 0.16), at * CF(0, 0.36, -0.73), glow, LIT)
end
function SIGNS.leaf(m, at, glow)
	for k = -2, 2 do
		Kit.egg(m, "Lobe", V(0.46, 1.25 - math.abs(k) * 0.16, 0.18), at * CF(0, 0.32, 0) * A(0, 0, -k * 0.72) * CF(0, 0.56, 0), if k % 2 == 0 then rgb(222, 92, 36) else rgb(238, 140, 50), { shadow = false })
	end
	Kit.egg(m, "Vein", V(0.1, 1.2, 0.24), at * CF(0, 0.7, 0), glow, LIT)
end
function SIGNS.lantern(m, at, glow)
	Kit.cylinder(m, "Foot", 0.66, 0.14, at * CF(0, 0.1, 0), Palette.Gold, METAL)
	Kit.egg(m, "Flame", V(0.5, 0.78, 0.5), at * CF(0, 0.56, 0), glow, LIT)
	for k = 0, 3 do
		Kit.block(m, "Rod", V(0.08, 0.86, 0.08), at * A(0, k * math.pi / 2, 0) * CF(0.3, 0.56, 0), Palette.Gold, METAL)
	end
	Kit.cylinder(m, "Lid", 0.74, 0.16, at * CF(0, 1.04, 0), Palette.Gold, METAL)
	Kit.egg(m, "Cap", V(0.44, 0.4, 0.44), at * CF(0, 1.18, 0), Palette.Gold, METAL)
	Kit.ball(m, "Ring", 0.2, at * CF(0, 1.44, 0), Palette.Gold, METAL)
end

-- A season's sign on its own.
function Cocoon.sign(kind: string, parent: Instance, at: CFrame, glow: Color3)
	local make = SIGNS[kind]
	if make then
		make(parent, at, glow)
	end
end

function Cocoon.build(rarity: string, at: CFrame, parent: Instance?): Built
	local look = Palette.Rarity[rarity] or Palette.Rarity.Common
	local m = Kit.model(nil, "Cocoon")
	local w = look.wraps
	local season = Seasons.byCocoon[rarity]
	local finest = season ~= nil or rarity == "Dusk" or rarity == "Mythic" or rarity == "Legendary" or rarity == "Celestial"

	local core = Kit.egg(m, "Core", Vector3.new(2.16, 3.3, 2.16), at, look.glow, { material = Neon, shadow = false })
	m.PrimaryPart = core

	local points: { { Vector3 } } = {}
	for k, ring in RINGS do
		points[k] = {}
		for n = 0, SIDES - 1 do
			local a = (n + k / 2) / SIDES * math.pi * 2
			points[k][n + 1] = Vector3.new(math.sin(a) * ring[2], ring[1], math.cos(a) * ring[2])
		end
	end
	local facets: { Facet } = {}
	local function facet(a: Vector3, b: Vector3, c: Vector3)
		local middle = (a + b + c) / 3
		local n = #facets + 1
		-- (Neighbours catch the light differently, as cut stone does.)
		local colour = Palette.shade(w[(n * 5) % #w + 1], ((n * 7) % 5) * 0.05 - 0.06)
		local function drawn(p: Vector3): Vector3
			return at * (middle + (p - middle) * GAP)
		end
		local parts = Kit.triangle(m, "Facet", drawn(a), drawn(b), drawn(c), 0.16, colour, { shine = if finest then 0.12 else 0.06, shadow = false })
		table.insert(facets, { parts = parts :: { any }, out = Vector3.new(middle.X, middle.Y * 0.45, middle.Z).Unit, colour = colour })
	end
	for n = 1, SIDES do
		local after = n % SIDES + 1
		facet(Vector3.new(0, BOTTOM, 0), points[1][n], points[1][after])
		for k = 1, #RINGS - 1 do
			facet(points[k][n], points[k][after], points[k + 1][n])
			facet(points[k + 1][n], points[k + 1][after], points[k][after])
		end
		facet(Vector3.new(0, TOP, 0), points[#RINGS][n], points[#RINGS][after])
	end

	local built: Built = {
		model = m,
		core = core,
		facets = facets,
		orbit = {},
		halos = {},
		light = Kit.light(core, look.glow, if finest then 2.4 else 1.3, if finest then 18 else 11),
	}

	-- Things standing up round the foot of it.
	local function round(count: number, tilt: number, out: number, each: (cf: CFrame, k: number) -> ())
		for k = 1, count do
			each(at * CF(0, -2.3, 0) * A(0, k / count * math.pi * 2, 0) * CF(0, 0, -out) * A(math.rad(-tilt), 0, 0), k)
		end
	end
	local function leaf(cf: CFrame, long: number, colour: Color3)
		Kit.egg(m, "Leaf", Vector3.new(long * 0.48, long, 0.2), cf * CFrame.new(0, long / 2, 0), colour)
		Kit.egg(m, "Vein", Vector3.new(0.1, long * 0.8, 0.24), cf * CFrame.new(0, long / 2, 0), Palette.shade(colour, 0.35), { shadow = false })
	end
	local function halo(across: number, y: number, colours: { Color3 }, speed: number, tilt: number, bars: number)
		local cf = at * CFrame.new(0, y, 0) * CFrame.Angles(tilt, 0, tilt * 0.5)
		local list = Kit.ring(m, "Halo", across, 0.2, 0.26, cf, colours, bars, { material = Neon, shadow = false })
		local offsets = {}
		for _, p in list do
			table.insert(offsets, cf:Inverse() * p.CFrame)
		end
		table.insert(built.halos, { parts = list, offsets = offsets, speed = speed, tilt = tilt })
	end
	local function circle(part: BasePart, radius: number, high: number, turn: number, speed: number, tilt: number)
		part.CFrame = at * CFrame.Angles(tilt, turn, 0) * CFrame.new(0, high, -radius)
		table.insert(built.orbit, { part = part, radius = radius, high = high, turn = turn, speed = speed, tilt = tilt })
	end

	if rarity == "Uncommon" then
		for k = 1, 5 do
			leaf(at * CFrame.new(0, -2.35, 0) * CFrame.Angles(0, k / 5 * math.pi * 2, 0) * CFrame.new(0, 0, -0.6) * CFrame.Angles(math.rad(-46), 0, 0), 2.2, if k % 2 == 0 then Palette.Leaf else Color3.fromRGB(86, 166, 74))
		end
	elseif rarity == "Rare" then
		for k = 1, 7 do
			local long = if k % 2 == 0 then 2.3 else 1.6
			local cf = at * CFrame.new(0, -2.2, 0) * CFrame.Angles(0, k / 7 * math.pi * 2, 0) * CFrame.new(0, 0, -0.85) * CFrame.Angles(math.rad(-38), k, 0)
			Kit.block(m, "Crystal", Vector3.new(0.5, long, 0.5), cf * CFrame.new(0, long / 2, 0) * CFrame.Angles(0, math.rad(45), 0), if k % 2 == 0 then Color3.fromRGB(176, 240, 255) else Color3.fromRGB(110, 190, 255), { material = Glass, fade = 0.15, shine = 0.2 })
			Kit.block(m, "Tip", Vector3.new(0.35, 0.35, 0.35), cf * CFrame.new(0, long, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0), Palette.White, { material = Neon, shadow = false })
		end
	elseif rarity == "Epic" then
		for k = 1, 4 do
			local s = Kit.block(m, "Shard", Vector3.new(0.36, 0.95, 0.36), at, look.glow, { material = Neon, shadow = false })
			circle(s, 2.55, (k % 2 - 0.5) * 1.1, k / 4 * math.pi * 2, 1.1, math.rad(14))
		end
	elseif rarity == "Legendary" then
		for k = 1, 6 do
			local cf = at * CFrame.new(0, 1.75, 0) * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(0, 0, -0.72) * CFrame.Angles(math.rad(-20), 0, 0)
			Kit.egg(m, "Spike", Vector3.new(0.42, 1.7, 0.42), cf * CFrame.new(0, 0.6, 0), Palette.Gold, { shine = 0.2 })
			Kit.ball(m, "Gem", 0.34, cf * CFrame.new(0, 1.5, 0), look.glow, { material = Neon, shadow = false })
		end
		halo(4.6, -0.2, { Palette.Gold }, 0.7, math.rad(14), 18)
		halo(4.1, -0.2, { look.glow }, -1.1, math.rad(-18), 14)
		for k = 1, 4 do
			local s = Kit.block(m, "Spark", V(0.26, 0.26, 0.16), at, look.glow, LIT)
			circle(s, 2.75, math.sin(k * 2.2) * 1.4, k / 4 * math.pi * 2, 0.8, math.rad(8))
		end
	elseif rarity == "Celestial" then
		-- Wings half spread, a star over it, and two rings turning about it like a gyroscope.
		for _, side in { -1, 1 } do
			for k = 0, 4 do
				local turn = at * CF(side * 1.15, 0.35, 0.45) * A(0, side * math.rad(-22), side * math.rad(-24 - k * 23))
				local long = 3.3 - k * 0.45
				Kit.egg(m, "Feather", V(0.82, long, 0.2), turn * CF(0, long * 0.52, k * 0.06), if k % 2 == 0 then w[1] else w[3], { shine = 0.1, shadow = false })
				Kit.egg(m, "Tip", V(0.4, 0.7, 0.24), turn * CF(0, long * 0.92, k * 0.06), look.main, LIT)
				Kit.egg(m, "Down", V(0.6, long * 0.55, 0.22), turn * CF(0, long * 0.32, k * 0.06 - 0.08), w[2], { shadow = false })
			end
		end
		SIGNS.star(m, at * CF(0, 2.15, 0), look.main)
		halo(5.4, 0, { look.glow }, 0.9, math.rad(62), 22)
		halo(5.0, 0, { look.main }, -1.2, math.rad(-58), 22)
		round(8, 30, 0.8, function(cf, k)
			local long = if k % 2 == 0 then 1.9 else 1.3
			Kit.egg(m, "Prong", V(0.4, long, 0.3), cf * CF(0, long / 2, 0), if k % 2 == 0 then Palette.Gold else w[4], METAL)
		end)
		for k = 1, 6 do
			local s = Kit.block(m, "Star", V(0.28, 0.28, 0.16), at, if k % 2 == 0 then look.main else look.glow, LIT)
			circle(s, 3.1, math.sin(k * 1.9) * 1.8, k / 6 * math.pi * 2, 0.7, math.rad(-12))
		end
	elseif rarity == "Dusk" then
		-- Wings folded round it, half open, and a crown of petals under it.
		for _, side in { -1, 1 } do
			Wings.side(m, at * CF(side * 0.95, -0.1, 0.75) * A(0, side * math.rad(-26), 0), side, 3.3, Wings.Vespera, 2)
		end
		Kit.ring(m, "Band", 3.42, 0.2, 0.3, at * CF(0, -0.05, 0), { Palette.Gold }, 18, METAL)
		round(8, 44, 0.7, function(cf, k)
			local long = if k % 2 == 0 then 2 else 1.45
			Kit.egg(m, "Petal", V(1, long, 0.24), cf * CF(0, long / 2, 0), if k % 2 == 0 then w[3] else w[1], { shadow = false })
			Kit.egg(m, "Tip", V(0.3, 0.42, 0.26), cf * CF(0, long * 0.94, 0), look.glow, LIT)
		end)
		for k = 1, 5 do
			local s = Kit.block(m, "Spark", V(0.26, 0.26, 0.16), at, if k % 2 == 0 then Palette.Gold else look.glow, LIT)
			circle(s, 2.9, math.sin(k * 2.2) * 1.5, k / 5 * math.pi * 2, 0.8, math.rad(10))
		end
	elseif season then
		-- The gold band every season's cocoon wears.
		Kit.ring(m, "Band", 3.42, 0.22, 0.34, at * CF(0, -0.05, 0), { Palette.Gold }, 18, METAL)
		for k = 0, 5 do
			local cf = at * CF(0, -0.05, 0) * A(0, k * math.pi / 3, 0) * CF(0, 0, -1.78)
			Kit.block(m, "Stud", V(0.4, 0.4, 0.16), cf * A(0, 0, 0.785), look.glow, LIT)
		end
		if season.skirt == "leaves" then
			round(6, 46, 0.6, function(cf, k)
				leaf(cf, 2.2, if k % 2 == 0 then w[1] else w[3])
			end)
		elseif season.skirt == "petals" then
			round(7, 50, 0.6, function(cf, k)
				Kit.egg(m, "Petal", V(1.25, 1.9, 0.24), cf * CF(0, 0.9, 0), if k % 2 == 0 then w[3] else Palette.shade(w[3], 0.35), { shadow = false })
			end)
		elseif season.skirt == "waves" then
			round(8, 52, 0.7, function(cf, k)
				Kit.egg(m, "Wave", V(1.2, 1.7, 0.5), cf * CF(0, 0.75, 0), if k % 2 == 0 then w[1] else w[3], { shadow = false })
				Kit.ball(m, "Foam", 0.5, cf * CF(0.1, 1.6, -0.1), Palette.White, { shadow = false })
				Kit.ball(m, "Foam", 0.34, cf * CF(-0.34, 1.4, -0.1), Palette.White, { shadow = false })
			end)
		elseif season.skirt == "spines" then
			round(7, 34, 0.9, function(cf, k)
				local long = if k % 2 == 0 then 2.3 else 1.6
				Kit.egg(m, "Spine", V(0.46, long, 0.46), cf * CF(0, long / 2, 0), w[4], METAL)
				Kit.egg(m, "Tip", V(0.2, 0.46, 0.2), cf * CF(0, long, 0), look.glow, LIT)
			end)
		else
			round(7, 38, 0.85, function(cf, k)
				local long = if k % 2 == 0 then 2.2 else 1.5
				Kit.block(m, "Crystal", V(0.48, long, 0.48), cf * CF(0, long / 2, 0) * A(0, 0.785, 0), if k % 2 == 0 then look.glow else w[3], { material = Glass, fade = 0.12, shine = 0.2 })
			end)
		end
		local sign = SIGNS[season.top]
		if sign then
			sign(m, at * CF(0, 2.05, 0), look.glow)
		end
		for k = 1, 4 do
			local s = Kit.block(m, "Spark", V(0.26, 0.26, 0.16), at, look.glow, LIT)
			circle(s, 2.7, math.sin(k * 2.2) * 1.3, k / 4 * math.pi * 2, 0.9, math.rad(10))
		end
	elseif rarity == "Mythic" then
		halo(4.8, -0.6, { look.glow }, 0.8, math.rad(-12), 20)
		-- Spines sweeping up from under it, and embers going round.
		for k = 1, 6 do
			local cf = at * CFrame.Angles(0, (k + 0.5) / 6 * math.pi * 2, 0) * CFrame.new(0, -1.7, -1.15) * CFrame.Angles(math.rad(34), 0, 0)
			for n = 0, 3 do
				Kit.egg(m, "Spine", Vector3.new(0.6 - n * 0.13, 1.15, 0.6 - n * 0.13), cf * CFrame.Angles(math.rad(-n * 17), 0, 0) * CFrame.new(0, 0.3 + n * 0.72, 0), if n == 3 then look.glow else w[3], { shine = 0.06, material = if n == 3 then Neon else nil })
			end
		end
		for k = 1, 5 do
			local s = Kit.block(m, "Ember", Vector3.new(0.24, 0.24, 0.24), at, look.glow, { material = Neon, shadow = false })
			circle(s, 2.7, math.sin(k * 2) * 1.2, k / 5 * math.pi * 2, 1.2, math.rad(10))
		end
	end
	if parent then
		m.Parent = parent
	end
	return built
end

return Cocoon
