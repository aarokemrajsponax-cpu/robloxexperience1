--!strict
-- The Phase 0 room, as plain numbers: the server builds it from these, and the computer players
-- find their way by them. The floor is at y = 0 and the middle of the room is 0, 0.

local Room = {}

export type Block = { x: number, z: number, w: number, d: number, h: number, kind: "wall" | "low" | "deck" }
export type Ramp = { x: number, z: number, w: number, d: number, h: number, up: "+x" | "-x" | "+z" | "-z" }

Room.SIZE = 160
Room.WALL = 22

-- wall: too tall to climb. low: a player can jump over it. deck: a floor you can stand on.
Room.Blocks = {
	{ x = 0, z = 0, w = 32, d = 32, h = 6, kind = "deck" }, -- the middle
	{ x = -60, z = 60, w = 24, d = 24, h = 6, kind = "deck" },
	{ x = 60, z = -60, w = 24, d = 24, h = 6, kind = "deck" },

	{ x = 40, z = 40, w = 16, d = 4, h = 14, kind = "wall" },
	{ x = 46, z = 46, w = 4, d = 16, h = 14, kind = "wall" },
	{ x = -40, z = -40, w = 16, d = 4, h = 14, kind = "wall" },
	{ x = -46, z = -46, w = 4, d = 16, h = 14, kind = "wall" },
	{ x = 36, z = -28, w = 8, d = 8, h = 14, kind = "wall" },
	{ x = -36, z = 28, w = 8, d = 8, h = 14, kind = "wall" },
	{ x = 8, z = 56, w = 20, d = 4, h = 14, kind = "wall" },
	{ x = -8, z = -56, w = 20, d = 4, h = 14, kind = "wall" },

	{ x = 60, z = 8, w = 4, d = 20, h = 4, kind = "low" },
	{ x = -60, z = -8, w = 4, d = 20, h = 4, kind = "low" },
	{ x = 26, z = 24, w = 12, d = 4, h = 4, kind = "low" },
	{ x = -26, z = -24, w = 12, d = 4, h = 4, kind = "low" },
} :: { Block }

-- (w and d are the footprint; the ramp rises from 0 to h in the direction it says. Edges sit on
-- multiples of 4, the path-finding grid's lines, so a square is never half on a ramp.)
Room.Ramps = {
	{ x = 0, z = 26, w = 16, d = 20, h = 6, up = "-z" },
	{ x = 0, z = -26, w = 16, d = 20, h = 6, up = "+z" },
	{ x = -38, z = 62, w = 20, d = 12, h = 6, up = "-x" },
	{ x = 38, z = -62, w = 20, d = 12, h = 6, up = "+x" },
} :: { Ramp }

-- Where fighters arrive: round the edge, apart from each other, clear of every object.
Room.Arrivals = {
	Vector3.new(74, 0, 30),
	Vector3.new(-74, 0, -30),
	Vector3.new(30, 0, 74),
	Vector3.new(-30, 0, -74),
	Vector3.new(74, 0, -36),
	Vector3.new(-74, 0, 36),
	Vector3.new(-16, 0, 74),
	Vector3.new(16, 0, -74),
}

-- Where objects can start. Each round uses some of them.
Room.Spots = {
	Vector3.new(0, 6, 0),
	Vector3.new(-60, 6, 60),
	Vector3.new(60, 6, -60),
	Vector3.new(56, 0, 56),
	Vector3.new(-56, 0, -56),
	Vector3.new(40, 0, 8),
	Vector3.new(-40, 0, -8),
	Vector3.new(16, 0, 44),
	Vector3.new(-16, 0, -44),
	Vector3.new(30, 0, -44),
	Vector3.new(-30, 0, 44),
}

-- The balcony over the south wall, for anyone waiting for the next round.
Room.Balcony = { x = 0, y = Room.WALL, z = 92, w = 80, d = 20 }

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
			height = math.max(height, ramp.h * math.clamp(t, 0, 1))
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

-- Whether one fighter could see another: no wall between them taller than they are.
function Room.sees(a: Vector3, b: Vector3): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local steps = math.ceil(math.sqrt(dx * dx + dz * dz))
	local eyes = math.max(a.Y, b.Y) + 5
	for k = 1, steps - 1 do
		local x, z = a.X + dx * k / steps, a.Z + dz * k / steps
		for _, block in Room.Blocks do
			if block.h > eyes and inside(x, z, block) then
				return false
			end
		end
	end
	return true
end

return Room
