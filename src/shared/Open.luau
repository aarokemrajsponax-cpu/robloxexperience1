--!strict
--!native
-- Where in each arena there's open, level ground: for whatever comes down in the owner's shows (Shared/Shows) to
-- land on somewhere that can be got to, and to lie flat there. It's worked out from an arena's own numbers
-- (Shared/Room), and not from whichever one is out: so the server and every screen find the same places in it,
-- whenever they ask.

local Room = require(script.Parent.Room)

local Open = {}

local V = Vector3.new
local STEP = 4 -- one every so many studs
local PAD = 4.5 -- launch pads, portals and power stations have this much round them to themselves

-- How far outside the edge of a block or a ramp somewhere is; less than nothing: that far inside.
local function off(x: number, z: number, b: { x: number, z: number, w: number, d: number }): number
	return math.max(math.abs(x - b.x) - b.w / 2, math.abs(z - b.z) - b.d / 2)
end

-- The ground there, if it's level for `room` studs all round, and there's nothing on it.
local function level(map: Room.Map, x: number, z: number, room: number): number?
	local high = 0
	for _, b in map.Blocks do
		local gap = off(x, z, b)
		if gap < room then
			if b.kind ~= "deck" or gap > -room then
				return nil
			end
			high = math.max(high, b.h)
		end
	end
	for _, r in map.Ramps do
		if off(x, z, r) < room then
			return nil
		end
	end
	local at = V(x, high, z)
	for _, list in { map.Pads :: { any }, map.Portals } do
		for _, p in list do
			if (p.at - at).Magnitude < room + PAD then
				return nil
			end
		end
	end
	for _, station in map.Stations do
		if (station - at).Magnitude < room + PAD then
			return nil
		end
	end
	return high
end

local found: { [string]: { Vector3 } } = {}
-- All of them, in the arena called `name`.
function Open.spots(name: string, room: number): { Vector3 }
	local key = name .. room
	if found[key] then
		return found[key]
	end
	local list: { Vector3 } = {}
	found[key] = list
	local most = math.floor((Room.SIZE / 2 - room - 1) / STEP) * STEP
	-- (Half of it's enough: turned half way round, each arena's the same.)
	for x = 0, most, STEP do
		for z = -most, most, STEP do
			local high = level(Room.MAPS[name], x, z, room)
			if high then
				table.insert(list, V(x, high, z))
				if x > 0 then
					table.insert(list, V(-x, high, -z))
				end
			end
		end
	end
	return list
end

-- The nearest of them to a place, `apart` studs or more from everything in `taken`.
function Open.near(name: string, room: number, x: number, z: number, taken: { Vector3 }, apart: number): Vector3
	local best, gap = Vector3.zero, math.huge
	for _, spot in Open.spots(name, room) do
		local sx, sz = spot.X, spot.Z
		local far = (sx - x) * (sx - x) + (sz - z) * (sz - z)
		if far < gap then
			local free = true
			for _, other in taken do
				local dx, dz = other.X - sx, other.Z - sz
				free = free and dx * dx + dz * dz >= apart * apart
			end
			if free then
				best, gap = spot, far
			end
		end
	end
	return best
end
-- Any of them: `k` (0 to 1) says which.
function Open.any(name: string, room: number, k: number): Vector3
	local list = Open.spots(name, room)
	return list[math.min(#list, math.floor(k % 1 * #list) + 1)]
end

return Open
