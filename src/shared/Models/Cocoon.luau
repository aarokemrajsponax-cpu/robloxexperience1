--!strict
-- A cocoon: a shell of petals folded over a glowing core, row over row from the foot to the tip, deep
-- at the bottom and light at the top. Each rarity wears something of its own, so it can be told across
-- the arena by its outline as well as its colour:
--   Common     plain pearl                         Uncommon  jade leaves, folded like a bud
--   Rare       sapphire, in a skirt of crystals    Epic      amethyst, wound in ribbons of light
--   Legendary  gold, crowned, on a gold lotus      Mythic    a dragon's: black and ruby scales, in
--                                                            claws, with horns
--   Celestial  pearl, winged, inside two fine rings, with the moon over it
--   Secret     black lacquer, locked: a shackle over it, latches round it, a chain across it, and a
--              keyhole of violet light with something looking out
--   Ethereal   clear water: one great drop caught as it lands, a light swimming about inside it
--   Blessed    white and gold, a sun standing behind it, and two small wings folded round it
--   Dusk       Vespera's: dusk violet, folded in a butterfly's wings
-- A season's own (Shared/SeasonList) wears a gold band set with stones, stands in something of the
-- season's and has its sign on top.
--
-- Built standing at `at` (its middle), about four and a half studs tall. `facets` can be pushed
-- outwards to open it; `orbit` and `halos` are what a screen turns (client/Views/CocoonView).

local Config = require(script.Parent.Parent.Config)
local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Seasons = require(script.Parent.Parent.Seasons)
local Again = require(script.Parent.Again)
local Wings = require(script.Parent.Wings)

local Cocoon = {}

-- (`parts`: all of it. `skin`: what's the shell's own colour, and can smoulder.)
export type Facet = { parts: { BasePart }, skin: { BasePart }, out: Vector3, colour: Color3 }
export type Built = {
	model: Model,
	core: Part,
	facets: { Facet },
	-- (The first part of each stands at the middle of it.)
	-- (`swim`: it faces the way it's going, and rises and falls more.)
	orbit: { { parts: { BasePart }, radius: number, high: number, turn: number, speed: number, tilt: number, tumble: boolean, swim: boolean } },
	halos: { { parts: { BasePart }, base: CFrame, speed: number } },
	-- What else moves, by name: where it turns about, and what goes with it (Views/CocoonView, and
	-- Views/Films when it's opened).
	joints: { [string]: { base: CFrame, parts: { BasePart } } },
	light: PointLight,
}

local Neon = Enum.Material.Neon
local Glass = Enum.Material.Glass

-- The shape: an egg, widest a little under the middle.
local BOTTOM, WIDE, TOP = -2.1, -0.35, 2.35
local ROUND = 1.42
local function radius(y: number): number
	if y < WIDE then
		return ROUND * math.sqrt(math.max(0, 1 - ((WIDE - y) / (WIDE - BOTTOM)) ^ 2))
	end
	return ROUND * math.max(0, 1 - ((y - WIDE) / (TOP - WIDE)) ^ 2) ^ 0.8
end
-- How far it leans out there (radians): out going up below the middle, in above it.
local function slope(y: number): number
	return math.atan2(radius(y + 0.2) - radius(y - 0.2), 0.4)
end

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT: Kit.Look = { material = Neon, shadow = false }
local METAL: Kit.Look = { shine = 0.2, shadow = false }
local SOFT: Kit.Look = { shadow = false }
local PALE_GOLD = rgb(255, 226, 150)
local STEEL = rgb(98, 90, 126) -- the fittings on the black one: a violet steel, so gold stays the others'

-- A petal's row: { height of its middle, how many, how long, how wide against its share, how far its
-- tip stands off (degrees) }.
type Row = { number }
local PETALS: { Row } = { { -1.42, 6, 1.75, 1.34, 13 }, { -0.66, 7, 1.7, 1.3, 9 }, { 0.2, 7, 1.7, 1.3, 9 }, { 0.98, 6, 1.6, 1.36, 6 }, { 1.62, 5, 1.4, 1.5, 3 } }
local LEAVES: { Row } = { { -1.15, 5, 2.3, 1.36, 15 }, { -0.05, 5, 2.4, 1.36, 10 }, { 1.05, 5, 2.2, 1.45, 3 } }
local PLATES: { Row } = { { -1.2, 6, 2.2, 1.2, 9 }, { 0.12, 6, 2.5, 1.22, 5 }, { 1.4, 5, 1.8, 1.36, 2 } }
local PANES: { Row } = { { -0.95, 5, 2.7, 1.3, 7 }, { 0.75, 5, 2.9, 1.34, 3 } }
local LILY: { Row } = { { -1.25, 6, 2.0, 1.36, 13 }, { -0.1, 6, 2.5, 1.34, 8 }, { 1.2, 5, 2.0, 1.46, 3 } }
local SCALES: { Row } = { { -1.55, 7, 1.15, 1.2, 18 }, { -0.98, 8, 1.15, 1.2, 16 }, { -0.38, 8, 1.15, 1.2, 15 }, { 0.24, 8, 1.15, 1.2, 13 }, { 0.84, 7, 1.15, 1.2, 11 }, { 1.38, 6, 1.15, 1.25, 8 }, { 1.84, 4, 1.05, 1.4, 2 } }

-- A long shape through some points, thinner as it goes: a claw, a horn, a ribbon.
local function limb(m: Instance, name: string, points: { CFrame }, from: number, to: number, colour: (t: number) -> Color3, look: (t: number) -> Kit.Look?)
	for k = 1, #points - 1 do
		local a, b = points[k].Position, points[k + 1].Position
		local t = (k - 1) / math.max(1, #points - 2)
		local thick = from + (to - from) * t
		local up = if math.abs((b - a).Unit.Y) > 0.95 then V(0, 0, 1) else V(0, 1, 0)
		Kit.egg(m, name, V(thick, thick, (b - a).Magnitude * 1.9), CFrame.lookAt((a + b) / 2, b, up), colour(t), look(t))
	end
end
-- A cut stone in a gold setting, facing out along -Z.
local function jewel(m: Instance, at: CFrame, across: number, colour: Color3)
	Kit.egg(m, "Setting", V(across * 1.5, across * 1.5, across * 0.6), at, Palette.Gold, METAL)
	Kit.egg(m, "Jewel", V(across, across, across * 0.9), at * CF(0, 0, -across * 0.12), colour, { shine = 0.3, shadow = false })
	Kit.egg(m, "Glint", V(across * 0.3, across * 0.36, across * 0.2), at * CF(across * 0.16, across * 0.2, -across * 0.5), Palette.White, LIT)
end

-- What a season's cocoon has on top: about a stud and a half across, standing on `at`, seen from any side.
local SIGNS: { [string]: (m: Instance, at: CFrame, glow: Color3) -> () } = {}
function SIGNS.star(m, at, glow)
	-- (Gold, cut, with a light at its heart.)
	for k = 0, 9 do
		local a, b = k * math.pi / 5, (k + 1) * math.pi / 5
		local function point(turn: number, n: number, z: number): Vector3
			local far = if n % 2 == 0 then 0.92 else 0.4
			return (at * CF(math.sin(turn) * far, 0.82 + math.cos(turn) * far, z)).Position
		end
		for _, side in { -1, 1 } do
			Kit.triangle(m, "Point", (at * CF(0, 0.82, side * 0.24)).Position, point(a, k, 0), point(b, k + 1, 0), 0.1, if k % 2 == 0 then Palette.Gold else PALE_GOLD, METAL)
		end
	end
	Kit.ball(m, "Heart", 0.34, at * CF(0, 0.82, 0) , glow, LIT)
end
function SIGNS.crystal(m, at, glow)
	for k = 0, 4 do
		local cf = at * A(0, k * math.pi * 2 / 5, 0) * A(math.rad(if k == 0 then 0 else 24), 0, 0)
		local long = if k == 0 then 1.7 else 1.05
		local ice, look = if k % 2 == 0 then glow else Palette.shade(glow, -0.12), { material = Glass, fade = 0.08, shine = 0.25, shadow = false }
		Kit.block(m, "Ice", V(0.34, long, 0.34), cf * CF(0, long / 2 - 0.1, 0) * A(0, 0.785, 0), ice, look)
		Kit.block(m, "Ice", V(0.245, 0.245, 0.245), cf * CF(0, long - 0.1, 0) * A(math.rad(45), 0, math.rad(35)), Palette.White, look)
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
	local function p(x: number, y: number): Vector3
		return (at * CF(x, y, 0)).Position
	end
	Kit.triangle(m, "Bolt", p(0.46, 1.95), p(-0.46, 0.84), p(0.16, 0.9), 0.32, glow, LIT)
	Kit.triangle(m, "Bolt", p(-0.36, 0), p(0.5, 1.14), p(-0.14, 1.06), 0.32, glow, LIT)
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

-- The moon, on its back a little, open to one side.
local function moon(m: Instance, at: CFrame, across: number, colour: Color3, lit: Color3)
	for k = 0, 16 do
		local t = k / 16
		local a = math.rad(-128 + t * 256)
		local fat = math.sin(t * math.pi) ^ 0.7
		local size = across * (0.06 + fat * 0.17)
		Kit.egg(m, "Moon", V(size, across * 0.3, size * 0.8), at * A(0, 0, a) * CF(-across * 0.42 + fat * across * 0.03, 0, 0), if k % 16 == 0 then lit else colour, if k % 16 == 0 then LIT else METAL)
	end
end

local function make(rarity: string, at: CFrame): Built
	local look = Palette.Rarity[rarity] or Palette.Rarity.Common
	local m = Kit.model(nil, "Cocoon")
	local w = look.wraps
	local season = Seasons.byCocoon[rarity]
	local finest = season ~= nil or rarity == "Dusk" or (Config.Rarities[rarity] ~= nil and Config.Rarities[rarity].order >= 5)
	local clear = rarity == "Ethereal"

	-- (The one that's clear has only a small light at the heart of it, so there's something to see through to.)
	local core = Kit.egg(m, "Core", if clear then V(0.5, 0.74, 0.5) else V(2.3, 3.75, 2.3), at * CF(0, 0.05, 0), look.glow, { material = Neon, shadow = false })
	m.PrimaryPart = core

	-- What it wears, from the darkest of its four colours at the foot to the lightest at the tip.
	local order = table.clone(w)
	table.sort(order, function(a, b)
		return a.R * 0.3 + a.G * 0.59 + a.B * 0.11 < b.R * 0.3 + b.G * 0.59 + b.B * 0.11
	end)
	local function tone(t: number): Color3
		local x = math.clamp(t, 0, 1) * 3
		local k = math.min(2, math.floor(x))
		return order[k + 1]:Lerp(order[k + 2], x - k)
	end

	local facets: { Facet } = {}
	local rows: { Row } = if rarity == "Uncommon" then LEAVES elseif rarity == "Mythic" then SCALES elseif rarity == "Secret" then PLATES elseif clear then PANES elseif rarity == "Blessed" then LILY else PETALS
	local shine = if rarity == "Common" then 0.04 elseif rarity == "Uncommon" then 0.02 elseif rarity == "Secret" then 0.22 elseif finest then 0.14 else 0.1
	-- (Each petal is edged: in its own light, or on the finest in gold.)
	local hem = if rarity == "Rare" or rarity == "Epic" or rarity == "Dusk" then look.glow:Lerp(look.main, 0.25) elseif rarity == "Legendary" then rgb(255, 240, 196) elseif rarity == "Secret" then STEEL else Palette.Gold
	-- (Clear by being see-through, not made of Glass: Roblox doesn't draw anything see-through behind Glass.)
	local shell: Kit.Look = { shine = shine, shadow = false, fade = if clear then 0.6 else nil }
	local function petal(cf: CFrame, wide: number, long: number, deep: number, colour: Color3, out: Vector3, level: number)
		local parts: { BasePart } = {}
		local skin = Kit.egg(m, "Petal", V(wide, long, deep), at * cf, colour, shell)
		table.insert(parts, skin)
		local function on(name: string, x: number, y: number, z: number, size: Vector3, c: Color3, l: Kit.Look)
			table.insert(parts, Kit.egg(m, name, size, at * cf * CF(x, y, z), c, l))
		end
		if rarity == "Uncommon" then
			on("Vein", 0, -long * 0.04, -deep * 0.36, V(0.09, long * 0.8, deep * 0.4), tone(1), SOFT)
		elseif rarity == "Mythic" then
			-- (Every scale burns along its edge.)
			on("Edge", 0, long * 0.075, deep * 0.12, V(wide * 0.94, long * 0.96, deep * 0.55), look.glow, LIT)
		elseif clear then
			-- (A streak of daylight down each pane: it's what says glass, or water.)
			on("Glint", -wide * 0.24, long * 0.14, -deep * 0.34, V(0.1, long * 0.36, 0.1), Palette.White, { material = Neon, shadow = false, fade = 0.25 })
		elseif rarity ~= "Common" then
			on("Hem", 0, long * 0.05, deep * 0.12, V(wide * 0.98, long * 0.98, deep * 0.6), hem, METAL)
		end
		table.insert(facets, { parts = parts, skin = { skin }, out = V(out.X, level * 0.45, out.Z).Unit, colour = colour })
	end
	for k, row in rows do
		local y, n, long = row[1], row[2], row[3]
		local t = (k - 1) / (#rows - 1)
		-- (Each row's tucked inside the one under it.)
		local far = radius(y) + 0.02 + (1 - t) * 0.16
		local lean = slope(y) + math.rad(row[5])
		for i = 1, n do
			local a = (i + (k % 2) / 2) / n * math.pi * 2
			local cf = A(0, a, 0) * CF(0, y, -far) * A(-lean, 0, 0)
			local wide = math.pi * 2 * math.max(0.62, radius(y)) / n * row[4]
			petal(cf, wide, long, 0.34, Palette.shade(tone(t * 0.92 + 0.04), if i % 2 == 0 then 0.05 else -0.03), A(0, a, 0).LookVector, y)
		end
	end
	-- (And the point of it.)
	petal(CF(0, 1.9, 0), 0.62, 1.25, 0.62, tone(1), V(0, 0, -0.01), 2.3)

	local built: Built = {
		model = m,
		core = core,
		facets = facets,
		orbit = {},
		halos = {},
		joints = {},
		light = Kit.light(core, look.glow, if finest then 2.4 else 1.3, if finest then 18 else 11),
	}

	-- Things standing up round the foot of it.
	local function round(count: number, tilt: number, out: number, each: (cf: CFrame, k: number) -> ())
		for k = 1, count do
			each(at * CF(0, -2.3, 0) * A(0, k / count * math.pi * 2, 0) * CF(0, 0, -out) * A(math.rad(-tilt), 0, 0), k)
		end
	end
	local function leaf(cf: CFrame, long: number, colour: Color3)
		Kit.egg(m, "Leaf", V(long * 0.48, long, 0.2), cf * CF(0, long / 2, 0), colour)
		Kit.egg(m, "Vein", V(0.09, long * 0.8, 0.24), cf * CF(0, long / 2, 0), Palette.shade(colour, 0.35), SOFT)
	end
	-- A fine ring of light turning round it, with beads on it.
	local function halo(across: number, y: number, colour: Color3, speed: number, tilt: number, beads: number)
		local cf = at * CF(0, y, 0) * A(tilt, 0, tilt * 0.5)
		local list: { BasePart } = {}
		for _, p in Kit.ring(m, "Halo", across, 0.09, 0.11, cf, { colour }, 26, LIT) do
			table.insert(list, p)
		end
		for k = 1, beads do
			local spot = cf * A(0, k / beads * math.pi * 2, 0) * CF(0, 0, across / 2)
			table.insert(list, Kit.ball(m, "Bead", 0.36, spot, Palette.Gold, METAL))
			table.insert(list, Kit.egg(m, "Bead", V(0.16, 0.44, 0.44), spot * A(0, math.pi / 2, 0), colour, LIT))
		end
		table.insert(built.halos, { parts = list, base = cf, speed = speed })
	end
	local function circle(parts: { BasePart }, far: number, high: number, turn: number, speed: number, tilt: number, tumble: boolean?, swim: boolean?)
		local to = at * A(tilt, turn, 0) * CF(0, high, -far) * (if swim then A(0, math.pi / 2, 0) else CF())
		local from = parts[1].CFrame
		for _, p in parts do
			p.CFrame = to * from:ToObjectSpace(p.CFrame)
		end
		table.insert(built.orbit, { parts = parts, radius = far, high = high, turn = turn, speed = speed, tilt = tilt, tumble = tumble == true, swim = swim == true })
	end
	-- Something on it that moves by itself, turning about `base`: made of whatever's put in what this returns.
	local loose: { { name: string, base: CFrame, model: Model } } = {}
	local function joint(name: string, base: CFrame): Model
		local group = Kit.model(m, name)
		table.insert(loose, { name = name, base = base, model = group })
		return group
	end
	-- Little four-pointed stars going round.
	local function twinkles(count: number, far: number, high: number, colours: { Color3 }, speed: number)
		for k = 1, count do
			local size = if k % 2 == 0 then 0.62 else 0.86
			local c = colours[k % #colours + 1]
			circle({
				Kit.egg(m, "Star", V(0.13, size, 0.13), at, c, LIT),
				Kit.egg(m, "Star", V(size * 0.66, 0.13, 0.13), at, c, LIT),
			}, far, math.sin(k * 2.2) * high, k / count * math.pi * 2, speed, math.rad(9))
		end
	end
	-- A gold band round its middle, set with stones.
	local function band(y: number, across: number, stones: number, colour: Color3)
		Kit.cylinder(m, "Band", across, 0.26, at * CF(0, y, 0), Palette.Gold, METAL)
		for _, side in { -1, 1 } do
			Kit.cylinder(m, "Band", across + 0.1, 0.07, at * CF(0, y + side * 0.15, 0), PALE_GOLD, METAL)
		end
		for k = 1, stones do
			jewel(m, at * CF(0, y, 0) * A(0, k / stones * math.pi * 2, 0) * CF(0, 0, -across / 2), 0.36, colour)
		end
	end

	if rarity == "Common" then
		-- A small nest of silk.
		round(6, 62, 0.35, function(cf, k)
			Kit.egg(m, "Silk", V(1.05, 1.5, 0.3), cf * CF(0, 0.7, 0), if k % 2 == 0 then w[2] else w[1], SOFT)
		end)
	elseif rarity == "Uncommon" then
		round(6, 56, 0.45, function(cf, k)
			leaf(cf, 2.1, if k % 2 == 0 then Palette.Leaf else rgb(86, 166, 74))
		end)
		-- (Budding: a small white flower at the tip.)
		for k = 1, 5 do
			Kit.egg(m, "Bloom", V(0.4, 0.62, 0.14), at * CF(0, 2.35, 0) * A(0, k / 5 * math.pi * 2, 0) * A(math.rad(-48), 0, 0) * CF(0, 0.3, 0), rgb(250, 252, 240), SOFT)
		end
		Kit.ball(m, "Pollen", 0.3, at * CF(0, 2.45, 0), Palette.Yellow, LIT)
	elseif rarity == "Rare" then
		round(8, 34, 0.95, function(cf, k)
			local long = if k % 2 == 0 then 2.3 else 1.45
			local ice = if k % 2 == 0 then rgb(150, 218, 255) else rgb(84, 160, 246)
			Kit.block(m, "Crystal", V(0.46, long, 0.46), cf * CF(0, long / 2 - 0.2, 0) * A(0, math.rad(45), 0), ice, { material = Glass, fade = 0.12, shine = 0.25, shadow = false })
			Kit.block(m, "Tip", V(0.33, 0.33, 0.33), cf * CF(0, long - 0.2, 0) * A(math.rad(45), 0, math.rad(35)), rgb(210, 240, 255), { material = Glass, fade = 0.05, shine = 0.25, shadow = false })
		end)
		-- (And a few more growing from the tip.)
		for k = 0, 4 do
			local cf = at * CF(0, 1.95, 0) * A(0, k * math.pi / 2, 0) * A(math.rad(if k == 4 then 0 else 27), 0, 0)
			local long = if k == 4 then 1.5 else 0.95
			Kit.block(m, "Crystal", V(0.3, long, 0.3), cf * CF(0, long / 2, 0) * A(0, math.rad(45), 0), if k == 4 then rgb(196, 236, 255) else rgb(120, 194, 255), { material = Glass, fade = 0.08, shine = 0.25, shadow = false })
			Kit.block(m, "Tip", V(0.215, 0.215, 0.215), cf * CF(0, long, 0) * A(math.rad(45), 0, math.rad(35)), rgb(210, 240, 255), { material = Glass, fade = 0.05, shine = 0.25, shadow = false })
		end
		twinkles(3, 2.35, 1.1, { look.glow }, 0.7)
	elseif rarity == "Epic" then
		-- Two ribbons of light winding up it, and cut stones going round.
		for side = 0, 1 do
			local points = {}
			for k = 0, 15 do
				local t = k / 15
				local y = -1.95 + t * 3.95
				table.insert(points, at * A(0, side * math.pi + t * math.pi * 2.1, 0) * CF(0, y, -(radius(y) + 0.52)))
			end
			limb(m, "Ribbon", points, 0.2, 0.1, function(t)
				return look.main:Lerp(look.glow, t)
			end, function()
				return LIT
			end)
		end
		round(6, 46, 0.6, function(cf, k)
			local long = if k % 2 == 0 then 1.9 else 1.35
			Kit.egg(m, "Claw", V(0.5, long, 0.34), cf * CF(0, long / 2, 0), if k % 2 == 0 then w[1] else w[4], METAL)
		end)
		for k = 1, 4 do
			circle({
				Kit.egg(m, "Shard", V(0.42, 1.05, 0.42), at, look.main, { shine = 0.28, shadow = false }),
				Kit.egg(m, "Glint", V(0.16, 1.2, 0.16), at, look.glow, LIT),
			}, 2.75, (k % 2 - 0.5) * 1.1, k / 4 * math.pi * 2, 0.9, math.rad(12))
		end
	elseif rarity == "Legendary" then
		-- On a gold lotus, belted, and under a crown.
		round(8, 52, 0.55, function(cf, k)
			local long = if k % 2 == 0 then 2.1 else 1.6
			Kit.egg(m, "Lotus", V(1.05, long, 0.24), cf * CF(0, long / 2, 0), if k % 2 == 0 then Palette.Gold else PALE_GOLD, METAL)
			Kit.ball(m, "Pearl", 0.26, cf * CF(0, long * 0.98, 0), rgb(255, 250, 236), METAL)
		end)
		band(-0.2, 3.84, 6, rgb(214, 44, 62))
		Kit.cylinder(m, "Crown", 2.2, 0.34, at * CF(0, 1.5, 0), Palette.Gold, METAL)
		for _, side in { -1, 1 } do
			Kit.cylinder(m, "Crown", 2.3, 0.08, at * CF(0, 1.5 + side * 0.18, 0), PALE_GOLD, METAL)
		end
		for k = 1, 8 do
			local tall = k % 2 == 0
			local cf = at * CF(0, 1.6, 0) * A(0, k / 8 * math.pi * 2, 0) * CF(0, 0, -1.03) * A(math.rad(-15), 0, 0)
			Kit.egg(m, "Crown", V(if tall then 0.78 else 0.6, if tall then 1.5 else 0.95, 0.2), cf * CF(0, if tall then 0.45 else 0.2, 0), Palette.Gold, METAL)
			Kit.ball(m, "Pearl", if tall then 0.3 else 0.22, cf * CF(0, if tall then 1.2 else 0.7, 0), if tall then look.glow else rgb(255, 250, 236), if tall then LIT else METAL)
			if tall then
				Kit.egg(m, "Jewel", V(0.26, 0.4, 0.2), cf * CF(0, 0.42, -0.08), rgb(214, 44, 62), { shine = 0.3, shadow = false })
			end
		end
		halo(4.9, -0.1, rgb(255, 206, 92), 0.6, math.rad(16), 3)
		twinkles(4, 2.7, 1.5, { look.glow, Palette.Gold }, 0.7)
	elseif rarity == "Mythic" then
		-- Held in a dragon's claws, and horned.
		for k = 1, 5 do
			local points = {}
			for n = 0, 6 do
				local t = n / 6
				local up = -2.35 + t * 2.75
				table.insert(points, at * A(0, k / 5 * math.pi * 2, 0) * CF(0, up, -(0.35 + math.sin(math.min(1, t * 1.25) * math.pi * 0.62) * 1.72)))
			end
			limb(m, "Claw", points, 0.62, 0.16, function(t)
				return if t > 0.9 then look.glow else rgb(34, 28, 36):Lerp(rgb(92, 60, 62), t)
			end, function(t)
				return if t > 0.9 then LIT else METAL
			end)
		end
		for _, side in { -1, 1 } do
			local points = {}
			for n = 0, 9 do
				local t = n / 9
				table.insert(points, at * CF(side * (0.45 + math.sin(t * 2.1) * 1.15), 1.55 + t * 2.0, 0.15 + math.sin(t * math.pi) * 0.45))
			end
			limb(m, "Horn", points, 0.56, 0.14, function(t)
				return if t > 0.85 then look.glow else rgb(40, 32, 40):Lerp(rgb(150, 112, 96), t)
			end, function(t)
				return if t > 0.85 then LIT else METAL
			end)
		end
		jewel(m, at * CF(0, 1.52, 0) * A(0, 0, 0) * CF(0, 0, -1.02) * A(math.rad(32), 0, 0), 0.5, look.main)
		halo(5.3, -0.9, look.glow, 0.7, math.rad(-9), 0)
		twinkles(6, 2.75, 1.7, { look.glow, rgb(255, 184, 96) }, 1.1)
	elseif rarity == "Celestial" then
		-- Wings half spread, the moon over it with a star in its arms, and two fine rings turning about
		-- it like a gyroscope.
		local far = look.main
		for _, side in { -1, 1 } do
			for k = 0, 6 do
				local turn = at * CF(side * 1.2, 0.1, 0.6) * A(0, side * math.rad(-24), side * math.rad(-14 - k * 17))
				local long = 3.5 - k * 0.34
				Kit.egg(m, "Feather", V(0.66, long, 0.14), turn * CF(0, long * 0.55, k * 0.05), order[4]:Lerp(far, 0.12 + k * 0.05), METAL)
				Kit.egg(m, "Plume", V(0.42, long * 0.42, 0.18), turn * CF(0, long * 0.86, k * 0.05), look.main:Lerp(Palette.White, 0.25), METAL)
			end
			for k = 0, 5 do
				local turn = at * CF(side * 1.15, 0.1, 0.48) * A(0, side * math.rad(-24), side * math.rad(-20 - k * 18))
				local long = 2 - k * 0.16
				Kit.egg(m, "Down", V(0.62, long, 0.18), turn * CF(0, long * 0.55, k * 0.04), if k % 2 == 0 then Palette.White else order[4], METAL)
			end
			Kit.egg(m, "Shoulder", V(0.95, 0.95, 0.5), at * CF(side * 1.35, 0.2, 0.42), order[4], METAL)
		end
		band(-0.2, 3.84, 6, look.main)
		moon(m, at * CF(0, 3.15, 0) * A(0, 0, math.rad(-62)), 1.75, PALE_GOLD, look.glow)
		Kit.egg(m, "Star", V(0.2, 1.0, 0.2), at * CF(0, 3.3, 0), look.glow, LIT)
		Kit.egg(m, "Star", V(0.7, 0.2, 0.2), at * CF(0, 3.3, 0), look.glow, LIT)
		round(8, 48, 0.6, function(cf, k)
			local long = if k % 2 == 0 then 1.9 else 1.45
			Kit.egg(m, "Lotus", V(0.95, long, 0.24), cf * CF(0, long / 2, 0), if k % 2 == 0 then order[2] else PALE_GOLD, METAL)
		end)
		halo(5.6, 0, rgb(186, 202, 255), 0.8, math.rad(62), 2)
		halo(5.2, 0, PALE_GOLD, -1, math.rad(-58), 2)
		twinkles(6, 3.1, 1.9, { look.glow, PALE_GOLD }, 0.6)
	elseif rarity == "Secret" then
		-- Locked: a shackle over the top of it, like a padlock's; a band with four latches; a chain from
		-- shoulder to foot; and before and behind, a plate with a keyhole of light. (Something in there is
		-- looking out.)
		local bright, black = Palette.shade(STEEL, 0.3), rgb(26, 22, 40)
		local shackle = joint("Shackle", CF(1.02, 1.7, 0))
		for k = 1, 11 do
			local a = math.pi * (k - 0.5) / 11
			Kit.cylinder(shackle, "Hoop", 0.44, 0.42, at * CF(-math.cos(a) * 1.02, 2.2, 0) * CF(0, math.sin(a) * 1.02, 0) * A(0, 0, -a), STEEL:Lerp(bright, math.sin(a)), METAL)
		end
		for _, x in { -1.02, 1.02 } do
			Kit.cylinder(shackle, "Post", 0.44, 1.0, at * CF(x, 1.75, 0), STEEL, METAL)
			Kit.cylinder(m, "Collar", 0.78, 0.4, at * CF(x, 1.6, 0), bright, METAL)
		end
		Kit.cylinder(m, "Band", 3.5, 0.42, at * CF(0, -0.5, 0), rgb(58, 50, 84), METAL)
		for _, side in { -1, 1 } do
			Kit.cylinder(m, "Band", 3.6, 0.09, at * CF(0, -0.5 + side * 0.24, 0), STEEL, METAL)
		end
		for k = 1, 4 do
			local cf = CF(0, -0.5, 0) * A(0, (k * 2 - 1) * math.pi / 4, 0) * CF(0, 0, -1.88)
			local latch = joint("Latch" .. k, cf)
			Kit.block(latch, "Hasp", V(0.7, 1.3, 0.26), at * cf, STEEL, METAL)
			Kit.cylinder(latch, "Pin", 0.3, 0.96, at * cf * CF(0, 0.56, -0.06) * A(0, 0, math.pi / 2), bright, METAL)
			Kit.egg(latch, "Catch", V(0.46, 0.62, 0.44), at * cf * CF(0, -0.26, -0.12), bright, METAL)
		end
		local chain = joint("Chain", CF())
		local function spot(t: number): Vector3
			local y = 1.75 - t * 3.5
			return (at * A(0, 0.9 + t * math.pi * 2.6, 0) * CF(0, y, -(radius(y) + 0.46))).Position
		end
		for k = 0, 29 do
			-- (Every link the other way round from the last.)
			local here, flat = spot(k / 29), k % 2 == 0
			local cf = CFrame.lookAt(here, spot(k / 29 + 0.02), here - (at * CF(0, at:PointToObjectSpace(here).Y, 0)).Position) * A(0, 0, if flat then 0 else math.pi / 2)
			Kit.egg(chain, "Link", V(0.46, 0.18, 0.72), cf, if flat then STEEL else bright, METAL)
			if flat then
				Kit.egg(chain, "Gap", V(0.18, 0.22, 0.36), cf, black, SOFT)
			end
		end
		for side = 1, 2 do
			local cf = CF(0, 0.15, 0) * A(0, side * math.pi, 0) * CF(0, 0, -1.86)
			local lock = joint("Lock" .. side, cf)
			Kit.cylinder(lock, "Plate", 2.0, 0.3, at * cf * A(math.pi / 2, 0, 0), bright, METAL)
			Kit.cylinder(lock, "Plate", 1.7, 0.4, at * cf * A(math.pi / 2, 0, 0), black, METAL)
			for k = 0, 5 do
				Kit.ball(lock, "Rivet", 0.2, at * cf * A(0, 0, k * math.pi / 3) * CF(0, 0.92, -0.14), STEEL, METAL)
			end
			-- (A round hole, and a slot under it that widens to the foot.)
			Kit.cylinder(lock, "Key", 0.74, 0.12, at * cf * CF(0, 0.24, -0.2) * A(math.pi / 2, 0, 0), look.glow, LIT)
			Kit.triangle(lock, "Key", (at * cf * CF(0, 0.5, -0.2)).Position, (at * cf * CF(-0.3, -0.64, -0.2)).Position, (at * cf * CF(0.3, -0.64, -0.2)).Position, 0.12, look.glow, LIT)
			local eye = cf * CF(0, 0.24, -0.25)
			Kit.egg(joint("Eye" .. side, eye), "Eye", V(0.18, 0.46, 0.1), at * eye, black, SOFT)
		end
		round(7, 50, 0.6, function(cf, k)
			local long = if k % 2 == 0 then 1.9 else 1.4
			Kit.egg(m, "Claw", V(0.8, long, 0.26), cf * CF(0, long / 2, 0), if k % 2 == 0 then order[2] else order[4], METAL)
		end)
	elseif rarity == "Ethereal" then
		-- One great drop of water, caught as it lands: a crown of splashes round the foot, a last bead
		-- parting from the tip, and a few drops hanging in the air. Clear all through: another skin inside
		-- it, and two small lights swimming round its heart.
		local water: Kit.Look = { shine = 0.18, shadow = false, fade = 0.25 }
		Kit.egg(m, "Skin", V(2.1, 3.4, 2.1), at * CF(0, -0.05, 0), order[1], { shine = 0.1, shadow = false, fade = 0.62 })
		for k, about in { { 1.15, 1.7, 2.3 }, { 0.62, 1.9, 2.85 }, { 0.26, 1.3, 3.2 } } do
			Kit.egg(m, "Neck", V(about[1], about[2], about[1]), at * CF((k - 1) * 0.05, about[3] - about[2] / 2 + 0.35, 0) * A(0, 0, (k - 1) * -0.06), order[k + 1], water)
		end
		local tip = joint("Tip", CF(0.2, 3.75, 0))
		Kit.egg(tip, "Bead", V(0.42, 0.5, 0.42), at * CF(0.2, 3.75, 0), order[3], water)
		Kit.ball(tip, "Glint", 0.13, at * CF(0.11, 3.85, -0.17), Palette.White, LIT)
		round(10, 24, 1.3, function(cf, k)
			local long = if k % 3 == 0 then 1.8 elseif k % 3 == 1 then 1.05 else 1.4
			Kit.egg(m, "Splash", V(0.74, 1.1, 0.3), cf * CF(0, 0.1, 0), order[2], water)
			Kit.egg(m, "Splash", V(0.3, long * 1.3, 0.26), cf * CF(0, long * 0.5, 0), order[3], water)
			Kit.ball(m, "Bead", if k % 3 == 0 then 0.44 else 0.32, cf * CF(0, long * 1.15 + 0.2, 0), Palette.White, { shine = 0.2, shadow = false, fade = 0.15 })
		end)
		for k = 1, 2 do
			Kit.cylinder(m, "Ripple", 2.6 + k * 1.5, 0.06, at * CF(0, -2.2 - k * 0.07, 0), order[k + 1], { shine = 0.1, shadow = false, fade = 0.4 + k * 0.16 })
		end
		for k = 1, 2 do
			-- (A bright head and a tail of beads after it.)
			local fish: { BasePart } = {}
			table.insert(fish, Kit.egg(m, "Light", V(0.4, 0.3, 0.72), at, Palette.White, LIT))
			for n = 1, 5 do
				local size = 0.32 - n * 0.045
				table.insert(fish, Kit.ball(m, "Light", size, at * CF(n * n * -0.018, 0, 0.24 + n * 0.2), look.glow, LIT))
			end
			circle(fish, 0.95, (k - 1.5) * 1.3, k * math.pi, 0.8, math.rad(24), false, true)
		end
		for k = 1, 7 do
			local size = if k % 3 == 0 then 0.6 elseif k % 3 == 1 then 0.42 else 0.3
			circle({
				Kit.ball(m, "Drop", size, at, order[2], water),
				Kit.egg(m, "Drop", V(size * 0.8, size * 1.5, size * 0.8), at * CF(0, size * 0.32, 0), order[2], water),
				Kit.ball(m, "Glint", size * 0.26, at * CF(-size * 0.2, size * 0.16, -size * 0.34), Palette.White, LIT),
			}, 2.5 + (k % 3) * 0.34, math.sin(k * 2.4) * 1.9 + 0.2, k / 7 * math.pi * 2, 0.16, 0)
		end
	elseif rarity == "Blessed" then
		-- A sun stands behind it, slowly turning; two small wings are folded about it, and it sits in a cup
		-- of gold leaves.
		local face = CF(0, 0.35, 1.15) * A(-math.pi / 2, 0, 0)
		local sun: { BasePart } = {}
		for _, p in Kit.ring(m, "Sun", 4.1, 0.2, 0.16, at * face, { Palette.Gold }, 28, METAL) do
			table.insert(sun, p)
		end
		for _, p in Kit.ring(m, "Sun", 3.64, 0.09, 0.2, at * face, { look.glow }, 24, LIT) do
			table.insert(sun, p)
		end
		for k = 1, 16 do
			local far = k % 2 == 0
			local long = if far then 1.35 else 0.8
			local cf = at * face * A(0, k / 16 * math.pi * 2, 0) * CF(0, 0, -2.1 - long / 2)
			table.insert(sun, Kit.egg(m, "Ray", V(if far then 0.42 else 0.3, 0.14, long * 1.25), cf, if far then Palette.Gold else PALE_GOLD, METAL))
			if far then
				table.insert(sun, Kit.egg(m, "Ray", V(0.14, 0.2, long * 1.05), cf * CF(0, 0, 0.06), look.glow, LIT))
			end
		end
		table.insert(built.halos, { parts = sun, base = at * face, speed = 0.14 })
		for _, side in { -1, 1 } do
			-- (Draped from the shoulder, and swept forward: as if it were holding the egg.)
			local cf = CF(side * 1.2, 0.85, 0.75) * A(0, side * math.rad(46), 0)
			local wing = joint(if side < 0 then "WingL" else "WingR", cf)
			for k = 0, 6 do
				local long = 2.75 - k * 0.2
				local turn = at * cf * A(0, 0, side * math.rad(-58 - k * 15))
				Kit.egg(wing, "Feather", V(0.68, long, 0.16), turn * CF(0, long * 0.55, k * 0.05), if k % 2 == 0 then Palette.White else order[2], METAL)
				Kit.egg(wing, "Tip", V(0.44, long * 0.36, 0.2), turn * CF(0, long * 0.88, k * 0.05), Palette.Gold, METAL)
			end
			for k = 0, 5 do
				local long = 1.6 - k * 0.1
				Kit.egg(wing, "Down", V(0.62, long, 0.2), at * cf * A(0, 0, side * math.rad(-62 - k * 16)) * CF(0, long * 0.55, k * 0.04 - 0.14), if k % 2 == 0 then order[3] else order[2], METAL)
			end
			Kit.egg(wing, "Shoulder", V(0.95, 0.95, 0.5), at * cf * CF(side * 0.12, 0, -0.12), order[3], METAL)
		end
		round(8, 46, 0.6, function(cf, k)
			local long = if k % 2 == 0 then 1.8 else 1.35
			Kit.egg(m, "Leaf", V(0.9, long, 0.24), cf * CF(0, long / 2, 0), if k % 2 == 0 then Palette.Gold else PALE_GOLD, METAL)
		end)
		twinkles(4, 3.1, 1.6, { look.glow, PALE_GOLD }, 0.45)
	elseif rarity == "Dusk" then
		-- Wings folded round it, half open, and a crown of petals under it.
		for _, side in { -1, 1 } do
			Wings.side(m, at * CF(side * 0.95, -0.1, 0.75) * A(0, side * math.rad(-26), 0), side, 3.3, Wings.Vespera, 2)
		end
		band(-0.2, 3.84, 6, rgb(70, 206, 214))
		round(8, 48, 0.6, function(cf, k)
			local long = if k % 2 == 0 then 2 else 1.5
			Kit.egg(m, "Petal", V(1.05, long, 0.24), cf * CF(0, long / 2, 0), if k % 2 == 0 then w[3] else w[1], METAL)
			Kit.egg(m, "Tip", V(0.22, 0.34, 0.26), cf * CF(0, long * 0.94, 0), look.glow, LIT)
		end)
		twinkles(5, 2.9, 1.5, { Palette.Gold, look.glow }, 0.7)
	elseif season then
		band(-0.2, 3.84, 6, look.glow:Lerp(look.main, 0.55))
		if season.skirt == "leaves" then
			round(7, 52, 0.5, function(cf, k)
				leaf(cf, 2.1, if k % 2 == 0 then w[1] else w[3])
			end)
		elseif season.skirt == "petals" then
			round(8, 52, 0.5, function(cf, k)
				Kit.egg(m, "Petal", V(1.2, 1.9, 0.24), cf * CF(0, 0.9, 0), if k % 2 == 0 then w[3] else Palette.shade(w[3], 0.35), SOFT)
			end)
		elseif season.skirt == "waves" then
			round(8, 52, 0.7, function(cf, k)
				Kit.egg(m, "Wave", V(1.2, 1.7, 0.5), cf * CF(0, 0.75, 0), if k % 2 == 0 then w[1] else w[3], METAL)
				Kit.ball(m, "Foam", 0.5, cf * CF(0.1, 1.6, -0.1), Palette.White, SOFT)
				Kit.ball(m, "Foam", 0.34, cf * CF(-0.34, 1.4, -0.1), Palette.White, SOFT)
			end)
		elseif season.skirt == "spines" then
			round(8, 40, 0.8, function(cf, k)
				local long = if k % 2 == 0 then 2.3 else 1.6
				Kit.egg(m, "Spine", V(0.5, long, 0.42), cf * CF(0, long / 2, 0), order[1], METAL)
				Kit.egg(m, "Tip", V(0.17, 0.36, 0.17), cf * CF(0, long * 0.98, 0), look.glow, LIT)
			end)
		else
			round(8, 36, 0.9, function(cf, k)
				local long = if k % 2 == 0 then 2.2 else 1.45
				local ice = if k % 2 == 0 then look.glow:Lerp(w[3], 0.35) else w[3]
				Kit.block(m, "Crystal", V(0.46, long, 0.46), cf * CF(0, long / 2 - 0.2, 0) * A(0, 0.785, 0), ice, { material = Glass, fade = 0.12, shine = 0.25, shadow = false })
				Kit.block(m, "Tip", V(0.33, 0.33, 0.33), cf * CF(0, long - 0.2, 0) * A(math.rad(45), 0, math.rad(35)), ice, { material = Glass, fade = 0.05, shine = 0.25, shadow = false })
			end)
		end
		local sign = SIGNS[season.top]
		if sign then
			sign(m, at * CF(0, 2.1, 0), look.glow)
		end
		twinkles(4, 2.7, 1.4, { look.glow, Palette.Gold }, 0.75)
	end
	for _, j in loose do
		local parts: { BasePart } = {}
		for _, p in j.model:GetChildren() do
			if p:IsA("BasePart") then
				table.insert(parts, p)
			end
		end
		built.joints[j.name] = { base = j.base, parts = parts }
	end
	return built
end
function Cocoon.build(rarity: string, at: CFrame, parent: Instance?): Built
	local built = if at == CFrame.identity then Again.make("cocoon " .. rarity, function(): Built
		return make(rarity, at)
	end) else make(rarity, at)
	if parent then
		built.model.Parent = parent
	end
	return built
end

return Cocoon
