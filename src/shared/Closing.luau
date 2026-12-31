--!strict
-- The last stretch: a wall of wind comes in from the edge of the arena and stops with a third of it left, so
-- the end of a battle is everybody in one place. How big the ring is comes from the seconds left and nothing
-- else, so the server and every screen have it in the same place. (Extra Time opens it up again.)

local Config = require(script.Parent.Config)
local C = Config.Closing

local Closing = {}

-- How far from the middle the wall stands, with this many seconds left; nil while there isn't one.
function Closing.radius(left: number): number?
	if left > C.from then
		return nil
	end
	local x = math.clamp((C.from - left) / (C.from - C.by), 0, 1)
	return C.wide + (C.ring - C.wide) * x
end

-- How far outside it somewhere is: nought or less is inside.
function Closing.outside(at: Vector3, left: number): number
	local radius = Closing.radius(left)
	return if radius then math.sqrt(at.X * at.X + at.Z * at.Z) - radius else -math.huge
end

-- The same place, or the nearest one that's inside by `spare`.
function Closing.inside(at: Vector3, left: number, spare: number): Vector3
	local radius = Closing.radius(left)
	local far = math.sqrt(at.X * at.X + at.Z * at.Z)
	if not radius or far <= radius - spare then
		return at
	end
	local share = (radius - spare) / far
	return Vector3.new(at.X * share, at.Y, at.Z * share)
end

return Closing
