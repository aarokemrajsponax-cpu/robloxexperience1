--!strict
-- The Monarch's Domain as numbers: where everything is, for the server that builds it, the rules
-- that fight in it, and the screens that bring it to life. Everything here is measured from the
-- middle of the great floor, which is level: +Z is where people come in, -Z is the palace.

local Domain = {}

local V = Vector3.new

Domain.CENTRE = V(0, 300, -3600) -- (far from the island and the arena: never loaded with them)
Domain.RADIUS = 84 -- the great floor
Domain.INNER = 58 -- what's left of it in the last phase
Domain.GATE = { turn = 0, far = 203 } -- the gate, on the island (Plot.around)

-- The garden terrace, where a group gathers.
Domain.Terrace = { at = V(0, 0, 150), wide = 64, deep = 44 }

-- Where the moonblooms grow.
Domain.Blooms = {} :: { Vector3 }
for k = 1, 4 do
	local a = math.rad(k * 90 - 45)
	table.insert(Domain.Blooms, V(math.sin(a) * 42, 0, math.cos(a) * 42))
end
-- (Two at a time: across from each other.)
Domain.BLOOMS = { { 1 }, { 1, 3 }, { 1, 3, 2 }, { 1, 3, 2, 4 } }

function Domain.flat(at: Vector3): number
	return Vector3.new(at.X, 0, at.Z).Magnitude
end

-- Is there floor here? `reach`: how much of the great floor is left.
function Domain.floor(at: Vector3, reach: number): boolean
	local t = Domain.Terrace
	return Domain.flat(at) <= reach + 1 or (math.abs(at.X - t.at.X) <= t.wide / 2 + 1 and math.abs(at.Z - t.at.Z) <= t.deep / 2 + 1)
end

-- The same spot, brought in to `reach` from the middle.
function Domain.within(at: Vector3, reach: number): Vector3
	local far = Domain.flat(at)
	return if far <= reach then at else V(at.X * reach / far, at.Y, at.Z * reach / far)
end

-- Where the k-th of n people comes in: an arc on the near side, facing her.
function Domain.arrive(k: number, n: number): Vector3
	local a = math.rad((k - (n + 1) / 2) * 15)
	return V(math.sin(a) * 40, 0, math.cos(a) * 40)
end
-- Where they wait on the terrace.
function Domain.wait_(k: number): Vector3
	local col, row = (k - 1) % 4, (k - 1) // 4
	return Domain.Terrace.at + V((col - 1.5) * 9, 0, 4 + row * 9)
end

return Domain
