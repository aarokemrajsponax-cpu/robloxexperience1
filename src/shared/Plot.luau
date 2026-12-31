--!strict
-- The lobby as numbers: where everything is, for the server that builds it and the screens that
-- bring it to life. A round island with the elevator in the middle and eight bases round the edge.
--
-- A base's own places are said from the middle of its front edge: +Z is out towards the elevator,
-- -Z is into the building, and +X is to the right as you walk in... seen from inside looking out,
-- so left as you walk in is -X.

local Plot = {}

local V = Vector3.new

Plot.CENTRE = V(0, 0, 1400)
Plot.ISLAND = 216 -- how far out the grass goes
Plot.PLAZA = 46
Plot.ROAD = 100 -- the road that runs past every base
Plot.FRONT = 112 -- where the bases begin
Plot.COUNT = 8

-- The base building.
Plot.WIDE = 76
Plot.DEEP = 84
Plot.FLOOR = 2 -- its floor is up four steps
Plot.HALL = { left = -34, right = 34, front = -20, back = -76, high = 20 }

Plot.Pad = V(17, 0, -9) -- money waits here
Plot.Arrive = V(0, 2, -28) -- where its owner appears, looking in
Plot.Sign = V(-24, 0, -6)

-- Four training stations down the left wall, ten nests down the right.
Plot.Stations = {
	{ kind = "speed", at = V(-27, 2, -31) },
	{ kind = "strength", at = V(-27, 2, -41) },
	{ kind = "power", at = V(-27, 2, -51) },
	{ kind = "grip", at = V(-27, 2, -61) },
}
-- Where someone training stands, and which way they face (both from the base's own frame).
function Plot.stand(kind: string): (Vector3, Vector3)
	for _, s in Plot.Stations do
		if s.kind == kind then
			return s.at + V(if kind == "power" then 3.4 else 0.6, if kind == "speed" then 1.2 else 0.4, 0), V(if kind == "power" then -1 else 1, 0, 0)
		end
	end
	return Plot.Arrive, V(0, 0, -1)
end
-- Two rows of five: the second up a step behind the first, and looking out between them.
Plot.STEP = 3 -- how much higher the second row is
Plot.Nests = {} :: { Vector3 }
for n = 0, 4 do
	table.insert(Plot.Nests, V(22.6, 2.6, -28.4 - n * 7.6))
end
for n = 0, 4 do
	table.insert(Plot.Nests, V(29.9, 2.6 + Plot.STEP, -32.2 - n * 7.6))
end
function Plot.raised(nest: number): boolean -- in the second row?
	return nest > 5
end

-- Where pets stand: three rows at the back, twenty in all, best in front.
Plot.Rows = { { z = -61, high = 1.2, count = 6 }, { z = -66.5, high = 4.4, count = 7 }, { z = -72, high = 7.6, count = 7 } }
Plot.APART = 6.3 -- between one stand and the next
Plot.Spots = {} :: { Vector3 }
for _, row in Plot.Rows do
	for k = 1, row.count do
		table.insert(Plot.Spots, V((k - (row.count + 1) / 2) * Plot.APART, Plot.FLOOR + row.high + 0.5, row.z))
	end
end

-- The direction out from the middle at `turn` degrees from the welcome arch, going towards +X.
function Plot.out(turn: number): Vector3
	local a = math.rad(turn)
	return V(math.sin(a), 0, math.cos(a))
end

-- A place on the island, facing the middle.
function Plot.around(turn: number, far: number): CFrame
	local out = Plot.out(turn)
	local at = Plot.CENTRE + out * far
	return CFrame.lookAt(at, at + out)
end

-- Under a base's roof?
function Plot.indoors(at: Vector3): boolean
	local gap = at - Plot.CENTRE
	if math.abs(gap.Y) > 60 or gap.Magnitude > Plot.ISLAND + 40 then
		return false
	end
	local k = math.floor(math.deg(math.atan2(gap.X, gap.Z)) % 360 / 40 + 0.5)
	if k < 1 or k > Plot.COUNT then
		return false
	end
	local p = Plot.around(k * 40, Plot.FRONT):PointToObjectSpace(at)
	local h = Plot.HALL
	return p.X > h.left - 2 and p.X < h.right + 2 and p.Z < h.front and p.Z > h.back - 2 and p.Y < h.high
end

function Plot.turnOf(k: number): number
	return k * 40
end

function Plot.frame(k: number): CFrame
	return Plot.around(Plot.turnOf(k), Plot.FRONT)
end

export type Shop = { name: string, title: string, turn: number, far: number, menu: string?, ask: string? }

-- The lobby's buildings: which way round the island each one is, and the menu it opens.
Plot.Shops = {
	{ name = "Guide", title = "HOW TO PLAY", turn = 60, far = 70, menu = "Guide", ask = "How to play" },
	{ name = "Style", title = "TRAILS & AURAS", turn = 100, far = 72, menu = "Style", ask = "Trails and auras" },
	{ name = "Abilities", title = "ABILITIES", turn = 140, far = 72, menu = "Abilities", ask = "Look at abilities" },
	{ name = "Weapons", title = "WEAPONS", turn = 220, far = 72, menu = "Weapons", ask = "Look at weapons" },
	{ name = "Event", title = "WHAT'S ON", turn = 300, far = 70, menu = "Calendar", ask = "See what's on" },
	{ name = "Leaders", title = "TOP PLAYERS", turn = 260, far = 72 },
} :: { Shop }

-- The big stand, with the rarest pet anybody here has on it (client/Views/RarestView): where, how high its top
-- is, and how many times its own size a pet is up there.
Plot.Rarest = { turn = 180, far = 71, high = 5.6, size = 2.7 }

-- What there is to see on the island, for somebody who hasn't been out of their base much (Shared/Ideas): where
-- to stand to look at it, and how near that has to be to count. `deep`: out past the shops, by the avenue.
export type Sight = { id: string, at: Vector3, near: number, deep: boolean }
Plot.Sights = {} :: { Sight }
for _, s in Plot.Shops do
	-- (How to play is for asking, not for seeing.)
	if s.name ~= "Guide" then
		table.insert(Plot.Sights, { id = s.name, at = Plot.around(s.turn, s.far) * V(0, 0, 13), near = 15, deep = false })
	end
end
table.insert(Plot.Sights, { id = "Gate", at = Plot.around(0, 203) * V(0, 0, 24), near = 30, deep = true })
table.insert(Plot.Sights, { id = "Pond", at = Plot.around(0, 142) * V(-48, 0, 12), near = 20, deep = true })
table.insert(Plot.Sights, { id = "Summerhouse", at = Plot.around(0, 142) * V(50, 0, 13), near = 20, deep = true })

return Plot
