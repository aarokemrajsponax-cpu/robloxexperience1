--!strict
-- (Build 148) Somewhere to sit in the two great halls off the Foyer.
--
-- The Executive's Anteroom and the Basement Stair grew to ninety-six studs by sixty-eight (World/Grand)
-- and held only their entrance at the far end: a guest walked into a lit, empty box. A guest who
-- played the game said the house "looks AI-made", and rooms with nothing in them were part of why.
-- Each hall now has a lounge in its free half, the way a real hall in a real house would: a rug, two
-- sofas facing over a low table, an armchair at each end, a reading lamp by each sofa, a fig at two
-- corners and a painting on the wall behind. The sofas and chairs are real seats (the Furniture
-- library's SitSpots: World/Seating sits guests in them), so friends waiting for a heist or a run
-- have a place to sit together.
--
-- Built at the grown size (this runs after World/Grand): the pieces keep their true size. The lamps'
-- bulbs glow but carry no light of their own: the house is near its light budget (tests/smoke), and
-- the rooms' fill light (World/Fill) already lights them. Every spot stays clear of the ways a guest
-- walks: from the Foyer's door to each hall's entrance, desk, boards and lectern.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Furniture = require(ReplicatedStorage.Shared.Furniture)
local Layout = require(ReplicatedStorage.Shared.Layout) -- (the grown house)
local Kit = require(script.Parent.Kit)

local Lounges = {}

local rgb = Color3.fromRGB

export type Style = {
	rug: { [string]: any },
	sofa: { [string]: any },
	chair: { [string]: any },
	table: { [string]: any },
	art: { [string]: any },
}

-- A lounge round `centre` on the floor at `y`, its sofas along X; the painting hangs on the wall at
-- `wallZ` (the side the lounge's back is to), facing into the room.
function Lounges.lounge(parent: Instance, name: string, centre: Vector3, wallZ: number, style: Style): Model
	local m = Kit.model(parent, name)
	local function put(kind: string, at: Vector3, toward: Vector3, st: { [string]: any })
		Furniture.build(kind, m, CFrame.lookAt(at, Vector3.new(toward.X, at.Y, toward.Z)), st, false)
	end
	local c = centre
	local rugStyle = table.clone(style.rug)
	rugStyle.width, rugStyle.depth = 24, 17
	put("rug", c, c + Vector3.new(0, 0, -1), rugStyle)
	put("coffeeTable", c, c + Vector3.new(0, 0, -1), style.table)
	-- The sofas face each other across the table; an armchair closes each end.
	put("sofa", c + Vector3.new(0, 0, -5.6), c, style.sofa)
	put("sofa", c + Vector3.new(0, 0, 5.6), c, style.sofa)
	put("chair", c + Vector3.new(-7.4, 0, 0), c, style.chair)
	put("chair", c + Vector3.new(7.4, 0, 0), c, style.chair)
	-- A reading lamp at one end of each sofa, a fig at the two other corners. (Figs, not palms: a
	-- palm is seventy fronds, a fig a dozen leaves, and the house keeps to its part budget.)
	put("lamp", c + Vector3.new(-5.8, 0, -6.4), c, { model = "brass" })
	put("lamp", c + Vector3.new(5.8, 0, 6.4), c, { model = "brass" })
	put("plant", c + Vector3.new(11, 0, -7.6), c, { model = "fiddle" })
	put("plant", c + Vector3.new(-11, 0, 7.6), c, { model = "fiddle" })
	-- The painting on the wall behind, above the panels' lower moulding, standing just clear of the
	-- mouldings (and of a shared wall's facing).
	local into = if wallZ > c.Z then -1 else 1
	local hang = Vector3.new(c.X, c.Y + 16, wallZ + into * 0.75)
	local art = table.clone(style.art)
	art.width, art.height = art.width or 13, art.height or 8.5
	Furniture.build("painting", m, CFrame.lookAt(hang, hang + Vector3.new(0, 0, into)), art, false)
	return m
end

function Lounges.build(root: Instance): Model
	local m = Kit.model(root, "Lounges")
	local y = Layout.FLOOR
	-- The Executive's Anteroom: navy silk, cognac leather, a night city over the sofas. The lounge
	-- is in the north half; the entrance, the desk and the boards are on the south wall.
	local A = Layout.Midnight
	Lounges.lounge(m, "AnteroomLounge", Vector3.new((A.minX + A.maxX) / 2 + 4, y, A.maxZ - 22), A.maxZ, {
		rug = { model = "persian", colour = rgb(112, 30, 40), accent = rgb(206, 170, 104) },
		sofa = { model = "chesterfield", colour = rgb(132, 74, 42), material = "Leather" },
		chair = { model = "wing", colour = rgb(226, 216, 194), material = "Fabric" },
		table = { model = "marble" },
		art = { art = "night", colour = rgb(30, 38, 72) },
	})
	-- The Basement Stair: charcoal stone, a green velvet lounge, a landscape. The lounge is in the
	-- south half, east of the Foyer's door; the way down and its boards are on the north wall.
	local B = Layout.Obsidian
	Lounges.lounge(m, "StairLounge", Vector3.new((B.minX + B.maxX) / 2 + 10, y, B.minZ + 16), B.minZ, {
		rug = { model = "persian", colour = rgb(36, 60, 52), accent = rgb(196, 160, 96) },
		sofa = { model = "chesterfield", colour = rgb(40, 88, 66), material = "Fabric" },
		chair = { model = "club", colour = rgb(120, 70, 42), material = "Leather" },
		table = { model = "marble" },
		art = { art = "landscape" },
	})
	return m
end

return Lounges
