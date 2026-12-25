--!strict
-- A cocoon: a cut crystal egg over a glowing core, so light shows through every join between its
-- facets. Each rarity is its own stone, and wears something of its own, so it can be told across the
-- arena by its outline as well as its colour:
--   Common     plain pearl                         Uncommon  jade, in a cradle of leaves
--   Rare       sapphire, in a skirt of crystals    Epic      amethyst, with shards circling it
--   Legendary  gold, with a crown and a halo       Mythic    ruby, on black spines, in embers
--
-- Built standing at `at` (its middle), about four and a half studs tall. `facets` can be pushed
-- outwards to open it; `orbit` and `halos` are what a screen turns (client/Views/CocoonView).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)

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

function Cocoon.build(rarity: string, at: CFrame, parent: Instance?): Built
	local look = Palette.Rarity[rarity] or Palette.Rarity.Common
	local m = Kit.model(nil, "Cocoon")
	local w = look.wraps
	local finest = rarity == "Mythic" or rarity == "Legendary"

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
	elseif rarity == "Mythic" then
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
