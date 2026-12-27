--!strict
-- The arenas, as plain numbers: the server builds them from these, and the computer players find
-- their way by them. The floor is at y = 0 and the middle is 0, 0. Turned half way round each is the
-- same arena, so no arrival point is better than another. Rounds take turns with them:
-- Room.use(name) is what makes one of them "the arena" for everything that asks.
--
-- The Garden
--   The middle     a wide deck with a crown on top of it, a ramp on every side
--   Two high gardens (corners), reached by a long ramp, a launch pad, or hopping up the pillars
--   Two power corners, each with a power station
--   Two hedge walls with a secret way through: the leaves in the middle aren't solid
--   A portal at each side, joined to each other. It works once a round, for whoever is first
--   Two moving platforms between the middle and the power corners
--
-- The Observatory
--   The middle     a low dais with a great turning star-globe over it: open, with nowhere to hide
--   Two long terraces down the sides, high enough to see from, each with a power station
--   Two star decks at the ends, behind a tall screen, with one ramp and one launch pad each
--   A narrow way behind each terrace, for slipping round the back
--   A portal in two corners, launch pads in the other two, and two moving platforms
--
-- The Oasis
--   The middle     a spring on a low round terrace, between two long market roofs
--   Two roofs to run along, reached by a stair, a launch pad, or hopping up the crates
--   Two corner courts, each with a power station, and a moving platform from each to a roof's end
--   Lanes: one either side of each roof, and one behind each house, where nobody can see you
--   A portal at each end

local Room = {}

export type Block = { x: number, z: number, w: number, d: number, h: number, kind: "wall" | "low" | "deck", look: string? }
export type Ramp = { x: number, z: number, w: number, d: number, h: number, base: number, up: "+x" | "-x" | "+z" | "-z" }
export type Pad = { at: Vector3, to: Vector3 }
export type Mover = { from: Vector3, to: Vector3, time: number }
export type Map = {
	title: string,
	line: string, -- what's special about it
	Blocks: { Block },
	Ramps: { Ramp },
	Pads: { Pad },
	Portals: { { at: Vector3, look: Vector3 } },
	Stations: { Vector3 },
	Movers: { Mover },
	Arrivals: { Vector3 },
	Spots: { Vector3 },
}

Room.SIZE = 176
Room.WALL = 70 -- (seen as a low stone wall; the rest of the height is invisible)

-- Everything twice, turned half way round.
local function both<T>(list: { T & { x: number, z: number } }): { T }
	local out: { any } = {}
	for _, b: any in list do
		table.insert(out, b)
		if b.x ~= 0 or b.z ~= 0 then
			local other = table.clone(b)
			other.x, other.z = -b.x, -b.z
			if b.up then
				other.up = (if string.sub(b.up, 1, 1) == "+" then "-" else "+") .. string.sub(b.up, 2)
			end
			table.insert(out, other)
		end
	end
	return out
end
local function twice(list: { Vector3 }): { Vector3 }
	local out = {}
	for _, p in list do
		table.insert(out, p)
		if p.X ~= 0 or p.Z ~= 0 then
			table.insert(out, Vector3.new(-p.X, p.Y, -p.Z))
		end
	end
	return out
end

-- Where people wait and watch when they're not in the round. (The same for every arena.)
Room.Stand = { x = 0, z = 122, y = 16, w = 72, d = 28 }

-- Blocks: `wall` is too tall to climb; `low` a player can jump over or onto; `deck` is a floor you can
-- stand on. (Edges sit on multiples of 4, the path-finding grid's lines, so a square is never half on
-- one.) Ramps: w and d are the footprint, and one rises from `base` to `h` in the direction it says.
-- Pads: launch pads, and where each one lands you. Portals: its two ends, and the way each faces.
-- Movers: moving platforms, from and to (their tops), and how long one way takes. Arrivals: round the
-- edge, apart from each other, clear of every cocoon. Spots: where cocoons can start; each round uses
-- some of them.
Room.MAPS = {
	Garden = {
		title = "The Garden",
		line = "Hedges to hide in, and a crown to climb",
		Blocks = both({
			{ x = 0, z = 0, w = 48, d = 40, h = 6, kind = "deck", look = "middle" },
			{ x = 0, z = 0, w = 16, d = 16, h = 12, kind = "deck", look = "crown" },
			{ x = 64, z = -64, w = 32, d = 32, h = 10, kind = "deck", look = "garden" },
			{ x = 66, z = 66, w = 28, d = 28, h = 6, kind = "deck", look = "power" },
		
			-- The hedge, in two halves: the way through is between them.
			{ x = 50, z = -16, w = 12, d = 24, h = 14, kind = "wall", look = "hedge" },
			{ x = 50, z = 16, w = 12, d = 24, h = 14, kind = "wall", look = "hedge" },
		
			-- The pillars up to the high garden, for whoever can hop.
			{ x = 84, z = -22, w = 8, d = 4, h = 2.5, kind = "low", look = "hop" },
			{ x = 84, z = -30, w = 8, d = 4, h = 5, kind = "low", look = "hop" },
			{ x = 84, z = -38, w = 8, d = 4, h = 7.5, kind = "low", look = "hop" },
		
			{ x = 16, z = -58, w = 16, d = 4, h = 3.5, kind = "low", look = "fence" },
			{ x = 30, z = 58, w = 4, d = 12, h = 3.5, kind = "low", look = "fence" },
			{ x = 38, z = -50, w = 4, d = 4, h = 12, kind = "wall", look = "tree" },
			{ x = -18, z = -70, w = 4, d = 4, h = 12, kind = "wall", look = "tree" },
			{ x = 70, z = 38, w = 4, d = 4, h = 12, kind = "wall", look = "tree" },
		} :: { any }) :: { Block },
		Ramps = both({
			{ x = 0, z = 30, w = 16, d = 20, h = 6, base = 0, up = "-z" },
			{ x = 16, z = 0, w = 16, d = 8, h = 12, base = 6, up = "-x" },
			{ x = 34, z = -66, w = 28, d = 12, h = 10, base = 0, up = "+x" },
			{ x = 62, z = 42, w = 12, d = 20, h = 6, base = 0, up = "+z" },
		} :: { any }) :: { Ramp },
		Pads = {
			{ at = Vector3.new(34, 0, -34), to = Vector3.new(58, 10, -58) },
			{ at = Vector3.new(-34, 0, 34), to = Vector3.new(-58, 10, 58) },
			{ at = Vector3.new(38, 0, 42), to = Vector3.new(14, 6, 12) },
			{ at = Vector3.new(-38, 0, -42), to = Vector3.new(-14, 6, -12) },
		},
		Portals = {
			{ at = Vector3.new(82, 0, 0), look = Vector3.new(-1, 0, 0) },
			{ at = Vector3.new(-82, 0, 0), look = Vector3.new(1, 0, 0) },
		},
		Stations = twice({ Vector3.new(66, 6, 66) }),
		Movers = {
			{ from = Vector3.new(31, 8, 14), to = Vector3.new(46, 8, 60), time = 5 },
			{ from = Vector3.new(-31, 8, -14), to = Vector3.new(-46, 8, -60), time = 5 },
		},
		Arrivals = twice({
			Vector3.new(38, 0, 80),
			Vector3.new(10, 0, -82),
			Vector3.new(80, 0, 24),
			Vector3.new(66, 0, -40),
		}),
		Spots = twice({
			Vector3.new(0, 12, 0),
			Vector3.new(66, 10, -66),
			Vector3.new(18, 6, -14),
			Vector3.new(34, 0, 20),
			Vector3.new(14, 0, 56),
			Vector3.new(68, 0, -14),
			Vector3.new(58, 6, 74),
		}),
	},
	Observatory = {
		title = "The Observatory",
		line = "An open middle, and long terraces above it",
		Blocks = both({
			{ x = 0, z = 0, w = 32, d = 32, h = 4, kind = "deck", look = "dais" },
			{ x = 0, z = 0, w = 8, d = 8, h = 14, kind = "wall", look = "globe" },
			{ x = 68, z = 0, w = 24, d = 88, h = 8, kind = "deck", look = "terrace" },
			{ x = 0, z = 66, w = 32, d = 20, h = 6, kind = "deck", look = "stars" },

			-- The tall screens between the middle and the star decks, and pillars to duck behind.
			{ x = 0, z = 38, w = 24, d = 4, h = 10, kind = "wall", look = "screen" },
			{ x = 30, z = 30, w = 4, d = 4, h = 12, kind = "wall", look = "pillar" },
			{ x = 30, z = -34, w = 4, d = 4, h = 12, kind = "wall", look = "pillar" },
			{ x = 50, z = 62, w = 4, d = 4, h = 12, kind = "wall", look = "pillar" },

			-- A step up onto each terrace for whoever can hop, and low walls to jump.
			{ x = 52, z = 32, w = 8, d = 8, h = 4, kind = "low", look = "step" },
			{ x = 38, z = 2, w = 4, d = 12, h = 3.5, kind = "low", look = "fence" },
			{ x = 32, z = -58, w = 16, d = 4, h = 3.5, kind = "low", look = "fence" },
		} :: { any }) :: { Block },
		Ramps = both({
			{ x = 0, z = 22, w = 16, d = 12, h = 4, base = 0, up = "-z" },
			{ x = 22, z = 0, w = 12, d = 16, h = 4, base = 0, up = "-x" },
			{ x = 46, z = -22, w = 20, d = 12, h = 8, base = 0, up = "+x" },
			{ x = 68, z = 54, w = 16, d = 20, h = 8, base = 0, up = "-z" },
			{ x = 26, z = 66, w = 20, d = 12, h = 6, base = 0, up = "-x" },
		} :: { any }) :: { Ramp },
		Pads = {
			{ at = Vector3.new(68, 0, -62), to = Vector3.new(68, 8, -34) },
			{ at = Vector3.new(-68, 0, 62), to = Vector3.new(-68, 8, 34) },
			{ at = Vector3.new(-36, 0, 76), to = Vector3.new(-9, 6, 66) },
			{ at = Vector3.new(36, 0, -76), to = Vector3.new(9, 6, -66) },
		},
		Portals = {
			{ at = Vector3.new(-77, 0, 77), look = Vector3.new(1, 0, -1).Unit },
			{ at = Vector3.new(77, 0, -77), look = Vector3.new(-1, 0, 1).Unit },
		},
		Stations = twice({ Vector3.new(68, 8, 0) }),
		Movers = {
			{ from = Vector3.new(-22, 8, 62), to = Vector3.new(-50, 8, 36), time = 4.5 },
			{ from = Vector3.new(22, 8, -62), to = Vector3.new(50, 8, -36), time = 4.5 },
		},
		Arrivals = twice({
			Vector3.new(20, 0, 82),
			Vector3.new(84, 0, 34),
			Vector3.new(52, 0, -78),
			Vector3.new(84, 0, -46),
		}),
		Spots = twice({
			Vector3.new(0, 4, 11),
			Vector3.new(0, 6, 66),
			Vector3.new(68, 8, 30),
			Vector3.new(66, 8, -26),
			Vector3.new(20, 0, -46),
			Vector3.new(84, 0, -10),
			Vector3.new(28, 0, 46),
		}),
	},
	Oasis = {
		title = "The Oasis",
		line = "Rooftops to run along, and lanes between them",
		Blocks = both({
			{ x = 0, z = 0, w = 32, d = 24, h = 4, kind = "deck", look = "spring" },
			{ x = 36, z = -20, w = 16, d = 56, h = 10, kind = "deck", look = "roof" },
			{ x = 66, z = 64, w = 36, d = 32, h = 6, kind = "deck", look = "court" },
			{ x = 64, z = -28, w = 8, d = 24, h = 14, kind = "wall", look = "house" },

			-- Crates up the side of each roof, for whoever can hop.
			{ x = 46, z = -12, w = 4, d = 8, h = 2.5, kind = "low", look = "hop" },
			{ x = 46, z = -20, w = 4, d = 8, h = 5, kind = "low", look = "hop" },
			{ x = 46, z = -28, w = 4, d = 8, h = 7.5, kind = "low", look = "hop" },

			{ x = 0, z = -62, w = 16, d = 4, h = 3.5, kind = "low", look = "fence" },
			{ x = 78, z = 10, w = 12, d = 4, h = 3.5, kind = "low", look = "fence" },
			{ x = 14, z = -38, w = 4, d = 4, h = 12, kind = "wall", look = "palm" },
			{ x = 54, z = 14, w = 4, d = 4, h = 12, kind = "wall", look = "palm" },
			{ x = 26, z = -74, w = 4, d = 4, h = 12, kind = "wall", look = "palm" },
		} :: { any }) :: { Block },
		Ramps = both({
			{ x = 0, z = 18, w = 16, d = 12, h = 4, base = 0, up = "-z" },
			{ x = 36, z = 22, w = 16, d = 28, h = 10, base = 0, up = "-z" },
			{ x = 64, z = 38, w = 16, d = 20, h = 6, base = 0, up = "+z" },
			{ x = 38, z = 66, w = 20, d = 12, h = 6, base = 0, up = "+x" },
		} :: { any }) :: { Ramp },
		Pads = {
			{ at = Vector3.new(64, 0, -56), to = Vector3.new(37, 10, -28) },
			{ at = Vector3.new(-64, 0, 56), to = Vector3.new(-37, 10, 28) },
			{ at = Vector3.new(22, 0, 48), to = Vector3.new(55, 6, 56) },
			{ at = Vector3.new(-22, 0, -48), to = Vector3.new(-55, 6, -56) },
		},
		Portals = {
			{ at = Vector3.new(0, 0, 82), look = Vector3.new(0, 0, -1) },
			{ at = Vector3.new(0, 0, -82), look = Vector3.new(0, 0, 1) },
		},
		Stations = twice({ Vector3.new(66, 6, 64) }),
		Movers = {
			{ from = Vector3.new(36, 8, -54), to = Vector3.new(-42, 8, -54), time = 7 },
			{ from = Vector3.new(-36, 8, 54), to = Vector3.new(42, 8, 54), time = 7 },
		},
		Arrivals = twice({
			Vector3.new(24, 0, 80),
			Vector3.new(84, 0, 28),
			Vector3.new(58, 0, -80),
			Vector3.new(82, 0, -54),
		}),
		Spots = twice({
			Vector3.new(0, 4, 0),
			Vector3.new(36, 10, -42),
			Vector3.new(74, 6, 74),
			Vector3.new(78, 0, -26),
			Vector3.new(22, 0, -22),
			Vector3.new(54, 0, -40),
			Vector3.new(6, 0, 44),
		}),
	},
} :: { [string]: Map }
Room.ORDER = { "Garden", "Observatory", "Oasis" }

-- The one being used, and its numbers.
Room.map = ""
Room.Blocks = {} :: { Block }
Room.Ramps = {} :: { Ramp }
Room.Pads = {} :: { Pad }
Room.Portals = {} :: { { at: Vector3, look: Vector3 } }
Room.Stations = {} :: { Vector3 }
Room.Movers = {} :: { Mover }
Room.Arrivals = {} :: { Vector3 }
Room.Spots = {} :: { Vector3 }

function Room.use(name: string)
	local map = Room.MAPS[name]
	if map and Room.map ~= name then
		Room.map = name
		Room.Blocks, Room.Ramps, Room.Pads, Room.Portals = map.Blocks, map.Ramps, map.Pads, map.Portals
		Room.Stations, Room.Movers, Room.Arrivals, Room.Spots = map.Stations, map.Movers, map.Arrivals, map.Spots
	end
end
Room.use("Garden")

local function inside(x: number, z: number, b: { x: number, z: number, w: number, d: number }): boolean
	return math.abs(x - b.x) <= b.w / 2 and math.abs(z - b.z) <= b.d / 2
end

-- How high the ground is at a point, and whether something too tall to walk onto stands there.
function Room.ground(x: number, z: number): (number, boolean)
	local half = Room.SIZE / 2
	if math.abs(x) > half or math.abs(z) > half then
		return 0, true
	end
	local height = 0
	for _, ramp in Room.Ramps do
		if inside(x, z, ramp) then
			local t = if ramp.up == "+x"
				then (x - ramp.x) / ramp.w + 0.5
				elseif ramp.up == "-x" then 0.5 - (x - ramp.x) / ramp.w
				elseif ramp.up == "+z" then (z - ramp.z) / ramp.d + 0.5
				else 0.5 - (z - ramp.z) / ramp.d
			height = math.max(height, ramp.base + (ramp.h - ramp.base) * math.clamp(t, 0, 1))
		end
	end
	for _, block in Room.Blocks do
		if inside(x, z, block) then
			if block.kind ~= "deck" then
				return block.h, true
			end
			height = math.max(height, block.h)
		end
	end
	return height, false
end

-- The highest thing anyone standing here could have under a foot (they can stand with a toe on an
-- edge, or on a moving platform).
function Room.footing(x: number, z: number): number
	local best = 0
	for _, p in { { 0, 0 }, { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 } } do
		best = math.max(best, (Room.ground(x + p[1], z + p[2])))
	end
	for _, m in Room.Movers do
		local way = Vector3.new(m.to.X - m.from.X, 0, m.to.Z - m.from.Z)
		local at = Vector3.new(x - m.from.X, 0, z - m.from.Z)
		local along = math.clamp(at:Dot(way) / way:Dot(way), 0, 1)
		if (at - way * along).Magnitude < 9 then
			best = math.max(best, m.from.Y)
		end
	end
	return best
end

-- Whether someone at a point is riding a moving platform.
function Room.riding(at: Vector3): boolean
	for _, m in Room.Movers do
		if math.abs(at.Y - m.from.Y) < 1.6 and (Room.ground(at.X, at.Z)) < m.from.Y - 1.5 then
			return true
		end
	end
	return false
end

-- Whether one fighter could see another: no wall between them taller than they are.
function Room.sees(a: Vector3, b: Vector3): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local steps = math.ceil(math.sqrt(dx * dx + dz * dz))
	local eyes = math.max(a.Y, b.Y) + 5
	for k = 1, steps - 1 do
		local x, z = a.X + dx * k / steps, a.Z + dz * k / steps
		for _, block in Room.Blocks do
			if block.kind == "wall" and block.h > eyes and inside(x, z, block) then
				return false
			end
		end
	end
	return true
end

-- Whether a point is inside something solid and tall: where nobody on foot could be.
function Room.walled(at: Vector3): boolean
	for _, block in Room.Blocks do
		if block.kind == "wall" and at.Y < block.h - 1.5 and math.abs(at.X - block.x) < block.w / 2 - 0.6 and math.abs(at.Z - block.z) < block.d / 2 - 0.6 then
			for _, ramp in Room.Ramps do
				if inside(at.X, at.Z, ramp) then
					return false
				end
			end
			return true
		end
	end
	return false
end

-- The speed that carries someone from a pad to where it lands, `time` seconds later.
function Room.fling(from: Vector3, to: Vector3, time: number, gravity: number): Vector3
	return Vector3.new((to.X - from.X) / time, (to.Y - from.Y) / time + gravity * time / 2, (to.Z - from.Z) / time)
end

return Room
