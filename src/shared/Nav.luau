--!strict
--!native
-- Finds a way round the arena for the computer players: A* over a grid of the arena's own numbers.
-- They walk up ramps, drop off ledges and use the launch pads and the secret ways through, but
-- don't hop the pillars, ride the platforms or take the portal (people can, and that's an edge
-- they have).

local Room = require(script.Parent.Room)

local Nav = {}

local CELL = 4
local N = Room.SIZE // CELL
local HALF = Room.SIZE / 2
local CLIMB = 1.9 -- the most one square may be above the next
local LEDGE = 1.1 -- the most the ground may rise at once: a ramp from the front, never from its side
local DROP = 2.6 -- a fall of more than this is a ledge...
local SIDE = 1.7 -- ...and a straight line keeps this far from one
local BODY = 1.6 -- kept clear of anything solid by this much

type Flight = { cell: number, at: Vector3, to: Vector3 }
type Grid = {
	height: { number },
	blocked: { boolean },
	flights: { [number]: Flight },
	east: { boolean }, -- whether you can walk from a square to the next one along x...
	west: { boolean }, -- ...and back
	north: { boolean }, -- (the same along z)
	south: { boolean },
}
local grids: { [string]: Grid } = {} -- one for each arena, worked out the first time it's used
local known = ""
local height: { number } = {}
local blocked: { boolean } = {}
local flights: { [number]: Flight } = {} -- the launch pads, by the cell each one is in
local east: { boolean }, west: { boolean }, north: { boolean }, south: { boolean } = {}, {}, {}, {}

local function index(cx: number, cz: number): number
	return (cz - 1) * N + cx
end
local function middle(c: number): number
	return -HALF + (c - 0.5) * CELL
end
local function cellOf(v: number): number
	return math.clamp(math.floor((v + HALF) / CELL) + 1, 1, N)
end

-- (`rest`: called every so often on the way through, for somebody whose screen mustn't stop for it. False from
-- that: never mind.)
local function survey(rest: (() -> boolean)?): Grid?
	local grid: Grid = { height = {}, blocked = {}, flights = {}, east = {}, west = {}, north = {}, south = {} }
	for cz = 1, N do
		for cx = 1, N do
			local x, z = middle(cx), middle(cz)
			local h, shut = Room.ground(x, z)
			if not shut then
				for _, o in { { BODY, 0 }, { -BODY, 0 }, { 0, BODY }, { 0, -BODY } } do
					local _, near = Room.ground(x + o[1], z + o[2])
					shut = shut or near
				end
			end
			grid.height[index(cx, cz)] = h
			grid.blocked[index(cx, cz)] = shut
		end
		if rest and not rest() then
			return nil
		end
	end
	-- (Stud by stud between the middles of two squares: whether anything rises like a step.)
	local function between(x: number, z: number, dx: number, dz: number): (boolean, boolean)
		local up, down = true, true
		local last = (Room.ground(x, z))
		for k = 1, CELL do
			local h = (Room.ground(x + dx * k, z + dz * k))
			up = up and h - last <= LEDGE
			down = down and last - h <= LEDGE
			last = h
		end
		return up, down
	end
	for cz = 1, N do
		for cx = 1, N do
			local i = index(cx, cz)
			if not grid.blocked[i] then
				if cx < N then
					grid.east[i], grid.west[index(cx + 1, cz)] = between(middle(cx), middle(cz), 1, 0)
				end
				if cz < N then
					grid.north[i], grid.south[index(cx, cz + 1)] = between(middle(cx), middle(cz), 0, 1)
				end
			end
		end
		if rest and not rest() then
			return nil
		end
	end
	for _, pad in Room.Pads do
		grid.flights[index(cellOf(pad.at.X), cellOf(pad.at.Z))] = { cell = index(cellOf(pad.to.X), cellOf(pad.to.Z)), at = pad.at, to = pad.to }
	end
	return grid
end

-- Finds its way round whichever arena is being used now.
function Nav.sync()
	if known == Room.map then
		return
	end
	known = Room.map
	local grid = grids[known] or survey() :: Grid
	grids[known] = grid
	height, blocked, flights = grid.height, grid.blocked, grid.flights
	east, west, north, south = grid.east, grid.west, grid.north, grid.south
end

-- Whether the ground lets you walk from a square to the one beside it.
local function walks(cell: number, dx: number, dz: number): boolean
	return if dx > 0 then east[cell] == true elseif dx < 0 then west[cell] == true elseif dz > 0 then north[cell] == true else south[cell] == true
end

local FLIGHT = 5 -- what a flight costs, in cells walked

-- The nearest open cell to a point (at about its height: beside a ledge isn't on it).
local function openCell(x: number, z: number, y: number?): (number, number)
	local cx, cz = cellOf(x), cellOf(z)
	local function open(tx: number, tz: number): boolean
		local i = index(tx, tz)
		return not blocked[i] and (y == nil or math.abs(height[i] - y) <= CLIMB)
	end
	if open(cx, cz) then
		return cx, cz
	end
	for ring = 1, 6 do
		local bestX, bestZ, best = nil :: number?, nil :: number?, math.huge
		for dz = -ring, ring do
			for dx = -ring, ring do
				local tx, tz = cx + dx, cz + dz
				if tx >= 1 and tx <= N and tz >= 1 and tz <= N and open(tx, tz) then
					local d = (middle(tx) - x) ^ 2 + (middle(tz) - z) ^ 2
					if d < best then
						bestX, bestZ, best = tx, tz, d
					end
				end
			end
		end
		if bestX and bestZ then
			return bestX, bestZ
		end
	end
	return cx, cz
end

-- The same, ahead of time and a little in each frame, for a player's own screen. (It's a tenth of a second's
-- work: all at once, everything would stop for it.) Until then, Nav.ready() is false.
local begun: { [string]: boolean } = {}
function Nav.prepare(rest: () -> ())
	local name = Room.map
	if grids[name] or begun[name] then
		return
	end
	begun[name] = true
	local grid = survey(function(): boolean
		rest()
		return Room.map == name
	end)
	begun[name] = nil
	if grid then
		grids[name] = grid
	end
end
function Nav.ready(): boolean
	return grids[Room.map] ~= nil
end

-- The nearest point someone can stand on, at floor height.
function Nav.safe(x: number, z: number): Vector3
	Nav.sync()
	local h, shut = Room.ground(x, z)
	if not shut then
		return Vector3.new(x, h, z)
	end
	local cx, cz = openCell(x, z)
	return Vector3.new(middle(cx), height[index(cx, cz)], middle(cz))
end

-- Whether two points can be walked between in a straight line.
function Nav.clear(from: Vector3, to: Vector3): boolean
	Nav.sync()
	local dx, dz = to.X - from.X, to.Z - from.Z
	local length = math.sqrt(dx * dx + dz * dz)
	local steps = math.max(1, math.ceil(length / 1.5))
	local last = (Room.ground(from.X, from.Z))
	-- (A little to each side as well: a line that skims a ledge isn't one to walk.)
	local ox, oz = -dz / math.max(length, 0.01) * SIDE, dx / math.max(length, 0.01) * SIDE
	for k = 1, steps do
		local x, z = from.X + dx * k / steps, from.Z + dz * k / steps
		local i = index(cellOf(x), cellOf(z))
		local h, shut = Room.ground(x, z)
		if shut or blocked[i] or h - last > LEDGE then
			return false
		end
		for s = -1, 1, 2 do
			local beside = index(cellOf(x + ox * s), cellOf(z + oz * s))
			if not blocked[beside] and height[beside] < h - DROP then
				return false
			end
		end
		last = h
	end
	return true
end

-- The way from one point to another, as points to walk through (the last is the goal).
function Nav.path(from: Vector3, to: Vector3): { Vector3 }
	Nav.sync()
	if Nav.clear(from, to) then
		return { to }
	end
	local sx, sz = openCell(from.X, from.Z, from.Y)
	local gx, gz = openCell(to.X, to.Z, to.Y)
	local start, goal = index(sx, sz), index(gx, gz)
	local cost: { [number]: number } = { [start] = 0 }
	local came: { [number]: number } = {}
	local flew: { [number]: boolean } = {} -- cells reached off a pad
	local done: { [number]: boolean } = {}
	-- (A binary heap of { score, cell }.)
	local heap: { { number } } = { { 0, start } }
	local function push(score: number, cell: number)
		table.insert(heap, { score, cell })
		local i = #heap
		while i > 1 do
			local up = i // 2
			if heap[up][1] <= heap[i][1] then
				break
			end
			heap[up], heap[i] = heap[i], heap[up]
			i = up
		end
	end
	local function pop(): number
		local first = heap[1][2]
		local last = table.remove(heap) :: { number }
		if #heap > 0 then
			heap[1] = last
			local i = 1
			while true do
				local l, r, least = i * 2, i * 2 + 1, i
				if heap[l] and heap[l][1] < heap[least][1] then
					least = l
				end
				if heap[r] and heap[r][1] < heap[least][1] then
					least = r
				end
				if least == i then
					break
				end
				heap[least], heap[i] = heap[i], heap[least]
				i = least
			end
		end
		return first
	end
	while #heap > 0 do
		local cell = pop()
		if cell == goal then
			break
		end
		if not done[cell] then
			done[cell] = true
			local flight = flights[cell]
			if flight and not done[flight.cell] and cost[cell] + FLIGHT < (cost[flight.cell] or math.huge) then
				local to_ = flight.cell
				cost[to_] = cost[cell] + FLIGHT
				came[to_] = cell
				flew[to_] = true
				local hx, hz = math.abs((to_ - 1) % N + 1 - gx), math.abs((to_ - 1) // N + 1 - gz)
				push(cost[to_] + (math.max(hx, hz) + 0.414 * math.min(hx, hz)) * 0.7, to_)
			end
			local cx, cz = (cell - 1) % N + 1, (cell - 1) // N + 1
			for dz = -1, 1 do
				for dx = -1, 1 do
					local tx, tz = cx + dx, cz + dz
					if (dx ~= 0 or dz ~= 0) and tx >= 1 and tx <= N and tz >= 1 and tz <= N then
						local to_ = index(tx, tz)
						local ok = not blocked[to_] and not done[to_] and height[to_] - height[cell] <= CLIMB
						-- (No cutting a corner.)
						if ok and (dx == 0 or dz == 0) then
							ok = walks(cell, dx, dz)
						elseif ok then
							local a, b = index(cx + dx, cz), index(cx, cz + dz)
							ok = walks(cell, dx, 0) and walks(cell, 0, dz) and walks(a, 0, dz) and walks(b, dx, 0)
							ok = ok and not blocked[a] and not blocked[b] and height[a] - height[cell] <= CLIMB and height[b] - height[cell] <= CLIMB and height[cell] - math.min(height[a], height[b]) <= DROP
						end
						if ok then
							local c = cost[cell] + (if dx ~= 0 and dz ~= 0 then 1.414 else 1)
							if c < (cost[to_] or math.huge) then
								cost[to_] = c
								came[to_] = cell
								flew[to_] = false
								local hx, hz = math.abs(tx - gx), math.abs(tz - gz)
								push(c + (math.max(hx, hz) + 0.414 * math.min(hx, hz)) * 0.7, to_)
							end
						end
					end
				end
			end
		end
	end
	if not came[goal] and start ~= goal then
		return { to }
	end
	-- (Backwards from the goal. `pad`: from here they fly to the next point.)
	local back: { { at: Vector3, pad: boolean } } = { { at = to, pad = false } }
	local at = goal
	while at ~= start do
		local flight = if flew[at] then flights[came[at]] else nil
		table.insert(back, 1, { at = if flight then flight.to else Vector3.new(middle((at - 1) % N + 1), height[at], middle((at - 1) // N + 1)), pad = false })
		if flight then
			table.insert(back, 1, { at = flight.at, pad = true })
		end
		at = came[at]
	end
	-- Straightened: go as far as can be seen from each point (but on to every pad, and to where it lands).
	local out: { Vector3 } = {}
	local here, k = from, 1
	while k <= #back do
		local far = k
		while far < #back and not back[far].pad and not (k > 1 and back[k - 1].pad and far == k) and Nav.clear(here, back[far + 1].at) do
			far += 1
		end
		table.insert(out, back[far].at)
		here = back[far].at
		k = far + 1
	end
	return out
end

return Nav
