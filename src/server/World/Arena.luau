--!strict
-- Builds every arena from Shared/Room, and puts out whichever one the next round is in. (The others
-- wait in ReplicatedStorage: every screen already has them, so a change of arena sends next to
-- nothing.) Nothing is placed by hand in Studio. How each looks is in World/Maps; what they all have (pads, the portal,
-- power stations) is in World/Gadgets, and the stand people watch from never moves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Nav = require(ReplicatedStorage.Shared.Nav)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Gadgets = require(script.Parent.Gadgets)
local Garden = require(script.Parent.Maps.Garden)
local Oasis = require(script.Parent.Maps.Oasis)
local Observatory = require(script.Parent.Maps.Observatory)
local Scenery = require(script.Parent.Scenery)

local Arena = {}

local V, CF = Vector3.new, CFrame.new
local shade = Palette.shade

type Look = { build: (folder: Instance) -> (), theme: Gadgets.Theme }
local LOOKS: { [string]: Look } = { Garden = Garden, Observatory = Observatory, Oasis = Oasis }

local store = Instance.new("Folder")
store.Name = "Arenas"
store.Parent = ReplicatedStorage
local built: { [string]: { folder: Model, wake: { () -> () } } } = {}
local home: Instance? = nil

-- Where everyone waits and watches: over the wall at one end, and the same for every arena.
local function stand(parent: Instance)
	local s = Room.Stand
	local c = CF(s.x, s.y, s.z)
	Kit.block(parent, "Stand", V(s.w - 0.1, 4, s.d - 0.1), c * CF(0, -2, 0), Palette.SlateLight, { solid = true })
	Kit.block(parent, "StandBand", V(s.w + 0.8, 0.8, s.d + 0.8), c * CF(0, -0.8, 0), Palette.Gold, { shadow = false })
	Kit.block(parent, "StandUnder", V(s.w - 10, 5, s.d - 8), c * CF(0, -6, 0), Palette.Slate, { shadow = false })
	Kit.block(parent, "StandUnder", V(s.w - 30, 5, s.d - 16), c * CF(0, -10.6, 0), Palette.Deep, { shadow = false })
	for k = 0, 8 do
		Kit.block(parent, "StandTop", V(s.w / 9, 0.3, s.d), c * CF(-s.w / 2 + (k + 0.5) * s.w / 9, 0, 0), if k % 2 == 0 then Palette.Floor else Palette.FloorLight, { studs = "T", solid = true, shadow = false })
	end
	Kit.block(parent, "StandRunnerEdge", V(s.w - 7.2, 0.34, 7), c * CF(0, 0.01, 2), Palette.Gold, { shadow = false })
	Kit.block(parent, "StandRunner", V(s.w - 8, 0.34, 6.2), c * CF(0, 0.03, 2), shade(Palette.Violet, -0.5), { shadow = false })
	Kit.cylinder(parent, "StandRound", 11.6, 0.34, c * CF(0, 0.05, 2), Palette.Gold, { shadow = false })
	Kit.cylinder(parent, "StandRound", 10.8, 0.34, c * CF(0, 0.07, 2), shade(Palette.Violet, -0.6), { shadow = false })
	Scenery.emblem(parent, c * CF(0, 0.23, 2), 5.6)
	-- Boxes of flowers hung on the outside of the front rail, low enough to see over.
	for k = -3, 3 do
		local box = c * CF(k * 9.6, 0.6, -s.d / 2 - 1.2)
		Kit.block(parent, "Box", V(7.6, 1.2, 1.6), box, Palette.Trim, { shadow = false })
		Kit.block(parent, "BoxLine", V(7.8, 0.3, 1.8), box * CF(0, 0.5, 0), Palette.Gold, { shine = 0.12, shadow = false })
		for n = -1, 1 do
			Kit.egg(parent, "Bush", V(3, 1.6, 1.9), box * CF(n * 2.4, 0.8, 0), shade(Palette.Leaf, 0.08 + (n % 2) * 0.08), { shadow = false })
			Kit.ball(parent, "Flower", 0.9, box * CF(n * 2.4 + 0.6, 1.5, 0.1), if (n + k) % 2 == 0 then Palette.Blossom else Palette.White, { shadow = false })
		end
	end
	for k = 0, 4 do
		for _, z in { -1, 1 } do
			local post = c * CF((k - 2) * s.w / 4, 0, z * s.d / 2)
			Kit.block(parent, "RailPost", V(1.2, 3.6, 1.2), post * CF(0, 1.8, 0), Palette.Trim, { shadow = false })
			Kit.ball(parent, "RailBall", 1.1, post * CF(0, 4, 0), Palette.Gold, { shine = 0.12, shadow = false })
		end
	end
	for _, e in { { 0, -s.d / 2, s.w, 0.6 }, { 0, s.d / 2, s.w, 0.6 }, { -s.w / 2, 0, 0.6, s.d }, { s.w / 2, 0, 0.6, s.d } } do
		Kit.block(parent, "Rail", V(e[3], 3, e[4]), c * CF(e[1], 1.6, e[2]), Palette.White, { material = Enum.Material.Glass, fade = 0.6, shadow = false })
		Kit.block(parent, "RailTop", V(e[3] + 0.4, 0.5, e[4] + 0.4), c * CF(e[1], 3.2, e[2]), Palette.Trim, { shadow = false })
		local stop = Kit.block(parent, "RailAir", V(math.max(1, e[3]), 40, math.max(1, e[4])), c * CF(e[1], 20, e[2]), Palette.White, { fade = 1, solid = true, shadow = false })
		stop.CanQuery = false
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Scenery.lamp(parent, c * CF(x * (s.w / 2 - 2), 0, z * (s.d / 2 - 2)), true)
		end
		Scenery.bench(parent, c * CF(x * 16, 0, 8))
		Scenery.plant(parent, c * CF(x * 26, 0, 10), 1.2)
	end
	Scenery.cloud(parent, V(s.x, s.y - 28, s.z), 40, shade(Palette.Cloud, 0.3))
end

local function make(name: string): { folder: Model, wake: { () -> () } }
	local was = Room.map
	Room.use(name)
	local look = LOOKS[name]
	local folder = Kit.place("Arena")
	folder:SetAttribute("Map", name)
	look.build(folder)
	for _, r in Room.Ramps do
		Gadgets.ramp(folder, r, look.theme)
	end
	for k, p in Room.Pads do
		Gadgets.pad(folder, k, p, look.theme)
	end
	for k, p in Room.Portals do
		Gadgets.portal(folder, k, p.at, p.look, look.theme)
	end
	for k, at in Room.Stations do
		Gadgets.station(folder, k, at, look.theme)
	end
	local wake = {}
	for _, m in Room.Movers do
		table.insert(wake, Gadgets.mover(folder, m, look.theme))
	end
	for _, at in Room.Spots do
		Gadgets.nest(folder, at, look.theme)
	end
	for _, at in Room.Arrivals do
		Gadgets.arrival(folder, at, look.theme)
	end
	Kit.tidy(folder, Vector3.zero, 700)
	-- (Where a computer player can walk in it, worked out now. Left till somebody's in there, the whole server stops for it.)
	Nav.sync()
	Room.use(was)
	return { folder = folder, wake = wake }
end

-- Makes this the arena: it comes into the world, and the other goes out of it.
function Arena.show(name: string)
	if not LOOKS[name] then
		return
	end
	Room.use(name)
	for other, b in built do
		if other ~= name then
			b.folder.Parent = store
		end
	end
	local mine = built[name]
	if mine and mine.folder.Parent ~= home then
		mine.folder.Parent = home
		for _, wake in mine.wake do
			wake()
		end
	end
end

function Arena.build(parent: Instance): Model
	home = parent
	local seats = Kit.place("ArenaStand")
	stand(seats)
	seats.Parent = parent
	for _, name in Room.ORDER do
		built[name] = make(name)
		built[name].folder.Parent = store
	end
	Arena.show(Room.map)
	return built[Room.map].folder
end

return Arena
