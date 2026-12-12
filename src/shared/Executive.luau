--!strict
-- (Build 115) The Executive Suite: THE HOURLY HEIST. Shared by the server, which runs it, and every
-- screen. Positions are from the Suite's origin (shared/Attractions.origin("executive")); the way
-- runs along +Z:
--
--   the private lift lobby   where the guests who joined wait for the hour (from 5 minutes before)
--   the lift car             all of them, doors closed, a short cinematic descent
--   the Grand Hall           an executive residence's entrance: gather, then the maze gate rises
--   the maze                 a security corridor down the middle, laser gates across it, and seven
--                            rooms off it, each with its own look, cameras, a guard, and a clue to
--                            the vault's ten-digit code (each a different kind of task)
--   the vault door           its two keypads: the code, checked by the server
--   the Suite                his residence: his treasury (each guest's own), then his surprise,
--                            the showdown (control points, the master key, his scans, his
--                            bodyguards), and the lift out, with the results report on the way up
--
-- Everything that decides anything (walls, cover, rooms, zones) is drawn here as boxes on the
-- floor, so the server judges sight and cover the same way every screen draws them, and tests can
-- check it without a physics engine. Nothing here pays anything: the server pays, and its ledger is
-- what every screen shows.

local Fortune = require(script.Parent.Fortune)
local Executive = {}

---------------------------------------------------------------------------------------------------
-- The hour
---------------------------------------------------------------------------------------------------
Executive.PERIOD = 3600 -- a heist at the top of every hour
Executive.WINDOW = 300 -- joining opens this long before it
Executive.CAPACITY = 20 -- guests in one heist (a second copy of the Suite takes the next twenty)

export type Schedule = { start: number, opensAt: number, open: boolean, startsIn: number }
-- The next heist from `now` (server time, seconds): when it starts, when joining opens, whether
-- joining is open now. `offset`: seconds past the hour it starts (Config; 0 = on the hour).
function Executive.schedule(now: number, offset: number?): Schedule
	local o = offset or 0
	local start = math.floor((now - o) / Executive.PERIOD) * Executive.PERIOD + o
	if start <= now then
		start += Executive.PERIOD
	end
	local opensAt = start - Executive.WINDOW
	return { start = start, opensAt = opensAt, open = now >= opensAt and now < start, startsIn = start - now }
end

function Executive.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- How long each part lasts (seconds). The maze and the showdown end in failure if not done in time.
Executive.Timing = {
	descent = 12,
	hall = 20,
	maze = 14 * 60,
	treasure = 120, -- (two minutes for fourteen pieces: few take them all)
	toLift = 20,
	surprise = 8,
	showdown = 8 * 60,
	exitRun = 5,
	extract = 90,
	results = 14,
}

-- (Build 133) Tips from the inside: a slow group isn't left with nothing for fourteen minutes.
-- When this share of the maze's time has gone and the code still isn't complete, the house's man
-- on the inside sends the digits of one clue nobody has found yet (on every screen, the lowest
-- such clue; nobody is paid for it, and the quickness bonus is untouched). Three tips at most:
-- a group still finds four clues itself.
Executive.Tips = { 0.5, 0.7, 0.85 }
Executive.TIP_BY = "a tip from the inside"
-- The clue a tip gives: the lowest one not yet found (nil once the code is complete).
function Executive.tipClue(found: { [number]: any }): number?
	for n = 1, #Executive.Clues do
		if not found[n] then
			return n
		end
	end
	return nil
end

---------------------------------------------------------------------------------------------------
-- The places (boxes on the floor: minX, minZ, maxX, maxZ)
---------------------------------------------------------------------------------------------------
export type Box = { number }
Executive.Lobby = { -30, -452, 30, -400 } :: Box
Executive.Arrival = Vector3.new(0, 0, -432)
Executive.Car = { -16, -398, 16, -374 } :: Box
Executive.Hall = { -48, -372, 48, -284 } :: Box
Executive.Maze = { -88, -282, 88, -34 } :: Box
Executive.Corridor = { -12, -282, 12, -34 } :: Box
Executive.Suite = { -72, -30, 72, 112 } :: Box
Executive.Lift = { -10, 112, 10, 126 } :: Box
Executive.HEIGHT = 30 -- the Suite's ceiling (the maze's rooms are 18, the Hall 36)

-- Twenty places in the car (five across, four deep), facing the hall's doors.
Executive.CarSpots = {} :: { Vector3 }
for row = 0, 3 do
	for col = -2, 2 do
		table.insert(Executive.CarSpots, Vector3.new(col * 6, 0, -394 + row * 5))
	end
end
Executive.HallCheckpoint = Vector3.new(0, 0, -330) -- where a guest tagged in the maze is taken
Executive.SuiteEntry = Vector3.new(0, 0, -20) -- where a guest tagged in the Suite is taken
Executive.LiftCall = Vector3.new(0, 0, 108) -- the lift's call panel (the master key is brought here)

-- The doors the server opens: the car's (lobby side and hall side), the maze gate, the vault door,
-- the lift's.
Executive.Doors = {
	carLobby = { -16, -400, 16, -398 },
	carHall = { -16, -374, 16, -372 },
	mazeGate = { -12, -284, 12, -282 },
	vault = { -8, -34, 8, -30 },
	lift = { -10, 111, 10, 113 },
} :: { [string]: Box }

function Executive.inBox(p: Vector3, b: Box, margin: number?): boolean
	local m = margin or 0
	return p.X >= b[1] - m and p.X <= b[3] + m and p.Z >= b[2] - m and p.Z <= b[4] + m
end

---------------------------------------------------------------------------------------------------
-- The maze: the corridor and seven rooms
---------------------------------------------------------------------------------------------------
export type Room = {
	id: string,
	name: string,
	theme: string,
	box: Box,
	door: number, -- the z (or for side rooms the z) of its doorway onto the corridor
	glyph: string,
	colour: Color3,
}
local rgb = Color3.fromRGB
Executive.Rooms = {
	{ id = "gallery", name = "The Portrait Gallery", theme = "Oil portraits of the Executive's ancestors, lit like a museum.", box = { -88, -280, -16, -222 }, door = -251, glyph = "🖼️", colour = rgb(214, 176, 110) },
	{ id = "servers", name = "The Server Vault", theme = "Humming racks in cold blue light: the house's secrets on file.", box = { 16, -280, 88, -206 }, door = -243, glyph = "🗄️", colour = rgb(110, 170, 255) },
	{ id = "sculpture", name = "The Sculpture Court", theme = "Marble figures under a skylight, a raised walk round the top.", box = { -88, -218, -16, -160 }, door = -189, glyph = "🗿", colour = rgb(236, 230, 214) },
	{ id = "cellar", name = "The Wine Cellar", theme = "Barrel-vaulted brick, amber light, three great valves.", box = { 16, -202, 88, -128 }, door = -165, glyph = "🍷", colour = rgb(196, 110, 60) },
	{ id = "observatory", name = "The Observatory", theme = "A dome of stars over a brass telescope.", box = { -88, -156, -16, -98 }, door = -127, glyph = "🔭", colour = rgb(150, 130, 255) },
	{ id = "trading", name = "The Trading Floor", theme = "Green tickers scrolling the Executive's fortune, wall to wall.", box = { 16, -124, 88, -36 }, door = -80, glyph = "📈", colour = rgb(90, 230, 140) },
	{ id = "archive", name = "The Archive", theme = "Shelves of red ledgers to the ceiling: one of them is the one.", box = { -88, -94, -16, -36 }, door = -65, glyph = "📚", colour = rgb(220, 70, 70) },
} :: { Room }
Executive.roomById = {} :: { [string]: Room }
for i, r in Executive.Rooms do
	Executive.roomById[r.id] = r
end
-- (The doorways between rooms: other ways round. Each is a gap in the wall between two rooms.)
Executive.InnerDoors = {
	{ between = { "gallery", "sculpture" }, at = Vector3.new(-60, 0, -220) },
	{ between = { "observatory", "archive" }, at = Vector3.new(-40, 0, -96) },
	{ between = { "servers", "cellar" }, at = Vector3.new(62, 0, -204) },
	{ between = { "cellar", "trading" }, at = Vector3.new(40, 0, -126) },
} :: { { between: { string }, at: Vector3 } }

-- Which part of the place a point is in: "lobby", "car", "hall", a room's id, "corridor",
-- "suite", "lift", or nil (outside it all).
function Executive.where(p: Vector3): string?
	if Executive.inBox(p, Executive.Lift) then
		return "lift"
	elseif Executive.inBox(p, Executive.Suite) then
		return "suite"
	elseif Executive.inBox(p, Executive.Corridor) then
		return "corridor"
	end
	for _, r in Executive.Rooms do
		if Executive.inBox(p, r.box) then
			return r.id
		end
	end
	if Executive.inBox(p, Executive.Hall) then
		return "hall"
	elseif Executive.inBox(p, Executive.Car) then
		return "car"
	elseif Executive.inBox(p, Executive.Lobby) then
		return "lobby"
	end
	return nil
end

function Executive.inMaze(p: Vector3): boolean
	local w = Executive.where(p)
	return w ~= nil and (w == "corridor" or Executive.roomById[w] ~= nil)
end

-- The walls inside the maze that block sight (and the builder raises): each room's walls onto the
-- corridor and its neighbours, less its doorways, and partitions inside each room. Built once.
-- Partitions inside the rooms (lower than the walls; cover from the cameras and the guard).
Executive.Partitions = {
	{ -60, -262, -56, -238 }, -- gallery: a freestanding picture wall
	{ -40, -246, -30, -242 },
	{ 34, -268, 38, -250 }, -- servers: racks
	{ 50, -238, 54, -218 },
	{ 66, -268, 70, -250 },
	{ -50, -196, -30, -192 }, -- sculpture: plinth bases
	{ -66, -176, -62, -166 },
	{ 34, -180, 38, -150 }, -- cellar: barrel stacks
	{ 56, -196, 60, -176 },
	{ 60, -150, 72, -146 },
	{ -64, -142, -60, -112 }, -- observatory: the telescope's dais
	{ -40, -120, -32, -116 },
	{ 30, -110, 50, -106 }, -- trading: desks
	{ 30, -96, 50, -92 },
	{ 60, -64, 80, -60 },
	{ -76, -84, -72, -50 }, -- archive: shelves
	{ -60, -84, -56, -50 },
	{ -44, -84, -40, -50 },
} :: { Box }
local WALL = 2
Executive.Walls = {} :: { Box }
do
	local walls = Executive.Walls
	local function add(b: Box)
		table.insert(walls, b)
	end
	-- A wall along x = `x` from z0 to z1, with gaps (z centres, 8 wide).
	local function zWall(x: number, z0: number, z1: number, gaps: { number })
		table.sort(gaps)
		local from = z0
		for _, g in gaps do
			if g - 4 > from then
				add({ x - WALL / 2, from, x + WALL / 2, g - 4 })
			end
			from = g + 4
		end
		if from < z1 then
			add({ x - WALL / 2, from, x + WALL / 2, z1 })
		end
	end
	-- A wall along z = `z` from x0 to x1, with gaps (x centres, 8 wide).
	local function xWall(z: number, x0: number, x1: number, gaps: { number })
		table.sort(gaps)
		local from = x0
		for _, g in gaps do
			if g - 4 > from then
				add({ from, z - WALL / 2, g - 4, z + WALL / 2 })
			end
			from = g + 4
		end
		if from < x1 then
			add({ from, z - WALL / 2, x1, z + WALL / 2 })
		end
	end
	-- The corridor's sides, a doorway into each room.
	local leftGaps, rightGaps = {}, {}
	for _, r in Executive.Rooms do
		if r.box[1] < 0 then
			table.insert(leftGaps, r.door)
		else
			table.insert(rightGaps, r.door)
		end
	end
	zWall(-14, -282, -34, leftGaps)
	zWall(14, -282, -34, rightGaps)
	-- Between rooms (each side), an inner doorway where there is one.
	xWall(-220, -88, -16, { -60 })
	xWall(-158, -88, -16, {})
	xWall(-96, -88, -16, { -40 })
	xWall(-204, 16, 88, { 62 })
	xWall(-126, 16, 88, { 40 })
	-- Partitions inside the rooms: cover from the cameras and the guard.
	for _, b in Executive.Partitions do
		add(b)
	end
	-- The maze's outer walls.
	add({ -90, -284, -12, -282 }) -- (the maze gate between: Doors.mazeGate)
	add({ 12, -284, 90, -282 })
	add({ -90, -36, -8, -34 })
	add({ 8, -36, 90, -34 })
	add({ -90, -282, -88, -34 })
	add({ 88, -282, 90, -34 })
end

-- Whether the segment a→b on the floor passes through a box (sight blocked).
function Executive.blocks(a: Vector3, b: Vector3, box: Box): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local t0, t1 = 0, 1
	for _, axis in { { dx, a.X, box[1], box[3] }, { dz, a.Z, box[2], box[4] } } do
		local d, p, lo, hi = axis[1], axis[2], axis[3], axis[4]
		if math.abs(d) < 1e-9 then
			if p < lo or p > hi then
				return false
			end
		else
			local ta, tb = (lo - p) / d, (hi - p) / d
			if ta > tb then
				ta, tb = tb, ta
			end
			t0 = math.max(t0, ta)
			t1 = math.min(t1, tb)
			if t0 > t1 then
				return false
			end
		end
	end
	return t1 > 1e-6 and t0 < 1 - 1e-6
end

function Executive.clear(a: Vector3, b: Vector3, boxes: { Box }): boolean
	for _, box in boxes do
		if Executive.blocks(a, b, box) then
			return false
		end
	end
	return true
end

-- Whether an eye looking along `look` sees a point on the floor (walls aside): within `range`,
-- within `angle` degrees either side of where it looks.
function Executive.inSight(eye: Vector3, look: Vector3, range: number, angle: number, at: Vector3): boolean
	local to = Vector3.new(at.X - eye.X, 0, at.Z - eye.Z)
	if to.Magnitude > range then
		return false
	end
	if to.Magnitude < 1e-3 then
		return true
	end
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		return false
	end
	return flat.Unit:Dot(to.Unit) >= math.cos(math.rad(angle))
end

-- The cameras: on the maze's walls, each sweeping back and forth across its room (or the corridor).
export type Camera = { id: string, room: string, at: Vector3, face: Vector3, sweep: number, period: number, phase: number }
Executive.Cameras = {} :: { Camera }
do
	local function cam(room: string, x: number, z: number, fx: number, fz: number, sweep: number, period: number, phase: number)
		table.insert(Executive.Cameras, { id = room .. #Executive.Cameras, room = room, at = Vector3.new(x, 12, z), face = Vector3.new(fx, 0, fz).Unit, sweep = sweep, period = period, phase = phase })
	end
	cam("gallery", -86, -270, 1, 0.6, 40, 7, 0)
	cam("gallery", -20, -226, -1, -0.8, 35, 6, 0.5)
	cam("servers", 86, -278, -1, 0.7, 40, 6.5, 0.2)
	cam("servers", 20, -210, 1, -0.6, 35, 7, 0.7)
	cam("sculpture", -86, -162, 1, -0.5, 45, 8, 0.3)
	cam("sculpture", -20, -214, -1, 0.7, 35, 6, 0.8)
	cam("cellar", 86, -130, -1, -0.8, 40, 7.5, 0.1)
	cam("cellar", 20, -198, 1, 0.5, 35, 6.5, 0.6)
	cam("observatory", -86, -100, 1, -0.7, 45, 8, 0.4)
	cam("observatory", -20, -152, -1, 0.6, 35, 6, 0.9)
	cam("trading", 86, -40, -1, -0.6, 40, 7, 0.25)
	cam("trading", 20, -120, 1, 0.8, 40, 7, 0.75)
	cam("archive", -86, -38, 1, -0.6, 40, 6.5, 0.15)
	cam("archive", -20, -90, -1, 0.7, 35, 6, 0.65)
	cam("corridor", 0, -280, 0, 1, 18, 5, 0)
	cam("corridor", -11, -160, 1, 0.3, 50, 6, 0.5)
	cam("corridor", 11, -100, -1, 0.3, 50, 6, 0)
end

-- Where a camera looks at time t (its sweep, back and forth).
function Executive.cameraLook(c: Camera, t: number): Vector3
	local swing = math.sin(((t / c.period) + c.phase) * 2 * math.pi) * math.rad(c.sweep)
	local cos, sin = math.cos(swing), math.sin(swing)
	return Vector3.new(c.face.X * cos - c.face.Z * sin, 0, c.face.X * sin + c.face.Z * cos)
end

-- The corridor's laser gates: across it at each z, on for `on` seconds then off for `off`.
export type Gate = { z: number, on: number, off: number, phase: number }
Executive.LaserGates = {
	{ z = -236, on = 2.5, off = 2.2, phase = 0 },
	{ z = -176, on = 2.5, off = 2.0, phase = 1.1 },
	{ z = -116, on = 3.0, off = 2.0, phase = 0.4 },
	{ z = -60, on = 3.0, off = 1.8, phase = 1.6 },
} :: { Gate }
function Executive.gateOn(g: Gate, t: number): boolean
	local cycle = g.on + g.off
	return ((t + g.phase) % cycle) < g.on
end

-- The guards' rounds (one in each room to begin with; the alarm brings more down the corridor).
Executive.GuardRounds = {
	gallery = { Vector3.new(-80, 0, -272), Vector3.new(-24, 0, -272), Vector3.new(-24, 0, -230), Vector3.new(-80, 0, -230) },
	servers = { Vector3.new(24, 0, -274), Vector3.new(80, 0, -274), Vector3.new(80, 0, -212), Vector3.new(24, 0, -212) },
	sculpture = { Vector3.new(-80, 0, -212), Vector3.new(-24, 0, -166), Vector3.new(-80, 0, -166), Vector3.new(-24, 0, -212) },
	cellar = { Vector3.new(24, 0, -196), Vector3.new(80, 0, -196), Vector3.new(80, 0, -134), Vector3.new(24, 0, -134) },
	observatory = { Vector3.new(-80, 0, -150), Vector3.new(-24, 0, -150), Vector3.new(-24, 0, -104), Vector3.new(-80, 0, -104) },
	trading = { Vector3.new(24, 0, -118), Vector3.new(80, 0, -118), Vector3.new(80, 0, -42), Vector3.new(24, 0, -42) },
	archive = { Vector3.new(-80, 0, -88), Vector3.new(-24, 0, -88), Vector3.new(-24, 0, -42), Vector3.new(-80, 0, -42) },
	corridor = { Vector3.new(0, 0, -270), Vector3.new(0, 0, -44) },
} :: { [string]: { Vector3 } }
Executive.MAX_MAZE_GUARDS = 13 -- seven on their rounds, and two more for each alarm level (three)

---------------------------------------------------------------------------------------------------
-- The seven clues and the code
---------------------------------------------------------------------------------------------------
-- Each clue's task: "hold" a prompt; "hack" a prompt held without being seen; "stand" on a spot
-- (raised: `minY`) for `seconds`; "parts" (each of `parts` prompts, any order); "pick" the right
-- one of `parts` prompts (which one is chosen each heist).
export type Clue = {
	room: string,
	n: number,
	kind: string,
	action: string,
	at: Vector3,
	hold: number?,
	seconds: number?,
	radius: number?,
	minY: number?,
	parts: { Vector3 }?,
	digits: number,
	line: string,
}
Executive.Clues = {
	{ room = "gallery", n = 1, kind = "hold", action = "Inspect the portrait", at = Vector3.new(-82, 0, -252), hold = 2.5, digits = 2, line = "Two digits are painted into the ancestor's signet ring." },
	{ room = "servers", n = 2, kind = "hack", action = "Crack the terminal", at = Vector3.new(82, 0, -244), hold = 4, digits = 1, line = "Hold still out of sight while it decrypts: a camera on you breaks the connection." },
	{ room = "sculpture", n = 3, kind = "stand", action = "Stand on the high plinth", at = Vector3.new(-74, 8, -176), seconds = 2.5, radius = 4, minY = 6, digits = 2, line = "Up the ramp to the raised walk: from the plinth, two digits read in the skylight's lead." },
	{ room = "cellar", n = 4, kind = "parts", action = "Turn the valve", at = Vector3.new(52, 0, -165), parts = { Vector3.new(24, 0, -196), Vector3.new(84, 0, -168), Vector3.new(30, 0, -134) }, digits = 1, line = "Three brass valves, any order: the gauge shows the digit when all three are open." },
	{ room = "observatory", n = 5, kind = "hold", action = "Align the telescope", at = Vector3.new(-50, 0, -128), hold = 3, digits = 2, line = "Through the eyepiece, two digits drawn in the stars." },
	{ room = "trading", n = 6, kind = "stand", action = "Read the ticker", at = Vector3.new(54, 0, -78), seconds = 3, radius = 7, digits = 1, line = "Stand at the big board for a full cycle: one figure flashes red." },
	{ room = "archive", n = 7, kind = "pick", action = "Pull the ledger", at = Vector3.new(-52, 0, -66), parts = { Vector3.new(-80, 0, -78), Vector3.new(-80, 0, -56), Vector3.new(-64, 0, -78), Vector3.new(-64, 0, -56), Vector3.new(-48, 0, -78), Vector3.new(-48, 0, -56) }, digits = 1, line = "Six red ledgers: the right one has the last digit on its spine. A wrong one only costs a second." },
} :: { Clue }
Executive.clueByRoom = {} :: { [string]: Clue }
-- Where each clue's digits sit in the code (first, last): 1-2, 3, 4-5, 6, 7-8, 9, 10.
Executive.Spans = {} :: { { number } }
do
	local at = 1
	for _, c in Executive.Clues do
		Executive.clueByRoom[c.room] = c
		table.insert(Executive.Spans, { at, at + c.digits - 1 })
		at += c.digits
	end
	assert(at - 1 == 10, "the seven clues must hold the code's ten digits")
end
Executive.CODE_LENGTH = 10

-- A heist's code: ten digits from the server's own randomness, the same for everyone in that heist.
function Executive.makeCode(rng: Random): string
	local out = table.create(10)
	for i = 1, 10 do
		out[i] = tostring(rng:NextInteger(0, 9))
	end
	return table.concat(out)
end

-- The digits clue `n` reveals.
function Executive.digitsOf(code: string, n: number): string
	local s = Executive.Spans[n]
	return string.sub(code, s[1], s[2])
end

-- The code as far as it's known: found clues' digits, "_" for the rest.
function Executive.partial(code: string, found: { [number]: boolean }): string
	local out = {}
	for n, s in Executive.Spans do
		for i = s[1], s[2] do
			table.insert(out, if found[n] then string.sub(code, i, i) else "_")
		end
	end
	return table.concat(out)
end

Executive.Keypads = { Vector3.new(-14, 0, -40), Vector3.new(14, 0, -40) } :: { Vector3 }
Executive.KEYPAD_COOLDOWN = 2 -- after a wrong code, that guest waits this long

---------------------------------------------------------------------------------------------------
-- The Suite: his treasury, the cover, the showdown
---------------------------------------------------------------------------------------------------
-- (Each guest finds every piece for themselves: what one takes, nobody else loses.) `value` is the
-- base figure; what's paid is Executive.scaled(value) (the house's payout scale, and the
-- Executive's own multiple, Config.Gilt.gameScale.executive): 45,000 here, so 900,000 Gilt at the
-- live scale (Build 118: doubled).
export type Treasure = { id: string, name: string, action: string, at: Vector3, hold: number, value: number, hidden: boolean? }
Executive.Treasures = {
	{ id = "bullion", name = "The bullion trolley", action = "Load up", at = Vector3.new(-62, 0, 52), hold = 2.5, value = 6000 },
	{ id = "artsafe", name = "The safe behind the Monet", action = "Crack the safe", at = Vector3.new(-70, 0, 20), hold = 3, value = 7500, hidden = true },
	{ id = "jewels", name = "The jewellery vitrine", action = "Lift the necklaces", at = Vector3.new(62, 0, 52), hold = 2, value = 5000 },
	{ id = "shelfsafe", name = "The safe in the bookcase", action = "Pull the false spine", at = Vector3.new(70, 0, 96), hold = 2.5, value = 5500, hidden = true },
	{ id = "watches", name = "The watch case", action = "Open the case", at = Vector3.new(30, 0, 6), hold = 2, value = 4000 },
	{ id = "drawers", name = "His desk drawers", action = "Rifle through", at = Vector3.new(8, 0, 64), hold = 1.5, value = 3000 },
	{ id = "briefcase", name = "A briefcase of bearer bonds", action = "Take the briefcase", at = Vector3.new(-30, 0, 6), hold = 1.5, value = 2500 },
	{ id = "globe", name = "The globe bar", action = "Open the globe", at = Vector3.new(-30, 0, 96), hold = 1.5, value = 2000 },
	{ id = "wine", name = "The wine fridge", action = "Take the vintages", at = Vector3.new(-62, 0, 88), hold = 1.5, value = 2000 },
	{ id = "aquarium", name = "The chest in the aquarium", action = "Fish it out", at = Vector3.new(30, 0, 96), hold = 2, value = 2000, hidden = true },
	{ id = "humidor", name = "The humidor", action = "Empty the humidor", at = Vector3.new(62, 0, 20), hold = 1, value = 1500 },
	{ id = "sculpture", name = "The gilt sculpture", action = "Lift the sculpture", at = Vector3.new(0, 0, 24), hold = 2, value = 1500 },
	{ id = "piano", name = "The piano bench", action = "Lift the seat", at = Vector3.new(-13, 0, 46), hold = 1, value = 1000, hidden = true },
	{ id = "crown", name = "His crown, on its cushion", action = "Take the crown", at = Vector3.new(12, 0, 40), hold = 1.5, value = 1500 },
} :: { Treasure }
Executive.treasureById = {} :: { [string]: Treasure }
Executive.TREASURE_BASE = 0
for _, t in Executive.Treasures do
	Executive.treasureById[t.id] = t
	Executive.TREASURE_BASE += t.value
end
assert(Executive.TREASURE_BASE == 45000, "his treasury holds 45,000 (900,000 Gilt at the live scale)")

-- The furniture you can hide behind in the Suite (from his scans and his bodyguards), drawn and
-- judged as boxes: sofas, pillars, bookcases, the piano, the bar, the desk.
Executive.Cover = {
	{ -40, -10, -34, 8 }, -- pillars down the hall's length
	{ 34, -10, 40, 8 },
	{ -40, 30, -34, 48 },
	{ 34, 30, 40, 48 },
	{ -40, 70, -34, 88 },
	{ 34, 70, 40, 88 },
	{ -58, 30, -46, 36 }, -- sofas
	{ 46, 30, 58, 36 },
	{ -58, 64, -46, 70 },
	{ 46, 64, 58, 70 },
	{ -20, 50, -6, 56 }, -- the piano
	{ -6, 72, 6, 78 }, -- the desk
	{ -24, 100, -14, 106 }, -- the bar
	{ 14, 100, 24, 106 }, -- a bookcase
	{ -66, -6, -60, 8 }, -- the study's screens
	{ 60, -6, 66, 8 },
} :: { Box }

-- The four control points (one in each quarter of the Suite): stand in its ring to take it.
export type Point = { id: string, name: string, at: Vector3, radius: number }
Executive.Points = {
	{ id = "A", name = "the Study", at = Vector3.new(-50, 0, 0), radius = 7 },
	{ id = "B", name = "the Gallery", at = Vector3.new(50, 0, 0), radius = 7 },
	{ id = "C", name = "the Bar", at = Vector3.new(-50, 0, 80), radius = 7 },
	{ id = "D", name = "the Library", at = Vector3.new(50, 0, 80), radius = 7 },
} :: { Point }
Executive.CAPTURE_SECONDS = 8 -- one guest in the ring; more take it faster (up to 2.5 times)
Executive.KeyAt = Vector3.new(0, 0, 68) -- the master key, on his desk, once all four are taken
Executive.BossSpots = { Vector3.new(0, 0, 40), Vector3.new(-25, 0, 25), Vector3.new(25, 0, 25), Vector3.new(-25, 0, 62), Vector3.new(25, 0, 62), Vector3.new(0, 0, 90), Vector3.new(0, 0, 10) } :: { Vector3 }
Executive.GuardDoors = { Vector3.new(-70, 0, 40), Vector3.new(70, 0, 40), Vector3.new(-70, 0, 92), Vector3.new(70, 0, 92) } :: { Vector3 }
Executive.ExitDoor = Vector3.new(70, 0, 110) -- where he runs, beaten
Executive.WAVES = 4 -- bodyguard waves, two each, 90 seconds apart: eight at most
Executive.WAVE_SIZE = 2
Executive.WAVE_GAP = 90

-- Which quarter of the Suite a point is in ("A".."D"): the rooms the lockdowns close.
function Executive.quarterOf(p: Vector3): string
	if p.Z < 40 then
		return if p.X < 0 then "A" else "B"
	end
	return if p.X < 0 then "C" else "D"
end

Executive.Lines = {
	surprise = "Leaving so soon? You haven't met the host.",
	showdown = "My house. My rules. Let's see you take it back.",
	scan = "I see you.",
	wave = "Gentlemen. Show our guests out.",
	beaten = "Well played. The lift is yours. For now.",
	exit = "Alright, alright, you got me. Until next hour...",
	escaped = "Too slow. Do come again.",
}

---------------------------------------------------------------------------------------------------
-- The Stealth Toolkit: optional, kept for every heist, nothing needed to finish one
---------------------------------------------------------------------------------------------------
-- (Build 137) `short`: each level in a word, for its pill on the card; `unit`: what those words measure.
export type Tool = { id: string, name: string, glyph: string, line: string, levels: { string }, short: { string }, unit: string, prices: { number }, effect: { number } }
Executive.Toolkit = {
	{ id = "veil", name = "Shadow Veil", glyph = "◐", line = "Cameras take longer to notice you.", levels = { "+25% before an alarm", "+50% before an alarm", "+75% before an alarm" }, short = { "+25%", "+50%", "+75%" }, unit = "more time unseen", prices = { 45000, 120000, 300000 }, effect = { 1.25, 1.5, 1.75 } },
	{ id = "decoy", name = "Decoy Chime", glyph = "✦", line = "Toss a chime: guards nearby turn to it. Once a minute.", levels = { "6 seconds", "9 seconds", "12 seconds" }, short = { "6 s", "9 s", "12 s" }, unit = "guards turned away", prices = { 60000, 150000, 360000 }, effect = { 6, 9, 12 } },
	{ id = "recovery", name = "Quiet Recovery", glyph = "◌", line = "Out of the light, your detection drains faster.", levels = { "1.5× as fast", "2× as fast", "3× as fast" }, short = { "1.5×", "2×", "3×" }, unit = "faster cool-off", prices = { 35000, 90000, 220000 }, effect = { 1.5, 2, 3 } },
	{ id = "compass", name = "Clue Compass", glyph = "➶", line = "Points to the nearest clue you haven't found.", levels = { "8 seconds a room", "14 seconds a room", "20 seconds a room" }, short = { "8 s", "14 s", "20 s" }, unit = "of pointing a room", prices = { 45000, 110000, 260000 }, effect = { 8, 14, 20 } },
	{ id = "warning", name = "Early Warning", glyph = "◎", line = "A ring at your feet glows as a camera's gaze nears.", levels = { "3 studs ahead", "5 studs ahead", "8 studs ahead" }, short = { "3", "5", "8" }, unit = "studs of warning", prices = { 35000, 80000, 200000 }, effect = { 3, 5, 8 } },
	{ id = "mirror", name = "Mirror Coat", glyph = "◇", line = "A guard's tag shrugged off, a few times a heist.", levels = { "Once a heist", "Twice a heist", "Three times a heist" }, short = { "1", "2", "3" }, unit = "tags shrugged off", prices = { 150000, 400000, 900000 }, effect = { 1, 2, 3 } },
} :: { Tool }
Executive.toolById = {} :: { [string]: Tool }
for _, t in Executive.Toolkit do
	-- (Build 117) At the house's Gilt prices (shared/Fortune.raise: 7.5 times what they were).
	t.prices = Fortune.raiseAll(t.prices)
	Executive.toolById[t.id] = t
end
-- What a tool does at a level (0: nothing; the neutral figure).
function Executive.toolEffect(id: string, level: number): number
	local t = Executive.toolById[id]
	if not t or level <= 0 then
		return if id == "veil" or id == "recovery" then 1 else 0
	end
	return t.effect[math.clamp(level, 1, #t.effect)]
end
-- (The gear bought before Build 115 counts toward the toolkit: each a first level.)
Executive.OldGear = { disguise = "veil", decoy = "decoy", scanner = "compass", vest = "mirror" } :: { [string]: string }

---------------------------------------------------------------------------------------------------
-- Detection and security
---------------------------------------------------------------------------------------------------
Executive.Security = {
	cameraRange = 34,
	cameraAngle = 28,
	noticeSeconds = 2.4, -- in a camera's light this long fills the meter (more with the Veil)
	drain = 0.22, -- out of the light, the meter drains this much a second (more with Recovery)
	gateHit = 0.5, -- crossing a laser gate while it's on
	alarmDecay = 75, -- an alarm level calms after this long without another
	afterAlarm = 0.35, -- the meter of whoever set it off drops to this
	guardRange = 30,
	guardAngle = 55,
	guardSpeed = 10,
	chaseSpeed = 17, -- a guest walks faster than this: a chase can be got away from
	chaseFor = 6, -- seconds a guard keeps after someone it lost sight of
	tagRange = 3.5,
	tagHold = 2, -- held still this long after a tag, then free at the checkpoint
}

---------------------------------------------------------------------------------------------------
-- Rewards (base figures; each paid at Fortune.scaled, the house's payout scale: ×10 live)
---------------------------------------------------------------------------------------------------
-- A. The maze and security: each clue you found yourself; being there, playing, when the vault
--    opened; a quiet run (no alarm of yours, with a clue found); the maze done quickly.
-- B. His treasury: what you found (45,000 at most).
-- C. The showdown and extraction: your part in each control point taken; bringing the master key
--    to the lift; not tagged in the showdown; the showdown done quickly; the heist completed
--    (you took part, and you extracted); the extraction itself.
-- Every figure is paid as it's earned (each once, by its own key), so leaving early keeps what was
-- earned and nothing is ever paid twice. A completed run by a guest who took part pays between
-- 200,000 and 2,000,000 Gilt at the live scale (`least` tops it up at the lift); one who did nothing
-- at all gets a quarter of the completion bonus and the extraction. (Every figure here added up is
-- 96,500 at most, under the cap.)
Executive.Rewards = {
	clue = 1500,
	vault = 3000,
	quiet = 2000,
	mazeFast = 2500, -- in full within `mazeFastFrom`, nothing at `mazeFastTo`
	mazeFastFrom = 4 * 60,
	mazeFastTo = 14 * 60,
	point = 1500,
	key = 2000,
	untagged = 3000,
	showdownFast = 4000, -- in full within `showFastFrom`, nothing at `showFastTo`
	showFastFrom = 4 * 60,
	showFastTo = 8 * 60,
	complete = 12000,
	idleComplete = 0.25, -- of `complete`, for a guest who did nothing at all
	extract = 3000,
	least = 10000, -- a guest who took part and got out never leaves with less (200,000 live)
	cap = 100000, -- never more than this in one heist (2,000,000 Gilt at the live scale)
}

-- A bonus for speed: in full up to `from` seconds, falling to nothing at `to`.
function Executive.fastBonus(full: number, seconds: number, from: number, to: number): number
	if seconds <= from then
		return full
	elseif seconds >= to then
		return 0
	end
	return math.floor(full * (to - seconds) / (to - from) + 0.5)
end

-- The ledger's categories, in the order the results report shows them.
Executive.Categories = {
	{ id = "maze", name = "The maze & security" },
	{ id = "treasure", name = "His treasury" },
	{ id = "showdown", name = "The showdown" },
	{ id = "extract", name = "Extraction" },
} :: { { id: string, name: string } }

-- (Build 118) What a base figure pays at the house's scale now: the payout scale and the
-- Executive's own multiple (Config.Gilt.gameScale.executive), the same sum on the server and on a
-- screen that quotes it.
function Executive.scale(): number
	return Fortune.scale() * Fortune.gameScale("executive")
end
function Executive.scaled(base: number): number
	return math.floor(base * Executive.scale() + 0.5)
end

-- A rating from the run's Gilt (as a share of the most a heist can pay).
function Executive.rating(total: number, scale: number): (string, string)
	local most = Executive.Rewards.cap * math.max(1e-6, scale)
	local f = total / most
	if f >= 0.75 then
		return "S", "Mastermind"
	elseif f >= 0.55 then
		return "A", "Professional"
	elseif f >= 0.35 then
		return "B", "Accomplice"
	end
	return "C", "Apprentice"
end

-- The most Gilt a heist's treasury pays a guest at the house's scale now.
function Executive.treasureMost(): number
	local sum = 0
	for _, t in Executive.Treasures do
		sum += Executive.scaled(t.value)
	end
	return sum
end

---------------------------------------------------------------------------------------------------
-- The showdown's difficulty: shared by everyone in it, read from how the group is doing
---------------------------------------------------------------------------------------------------
-- `p` (0..1): how well the group is doing (taking points quickly, rarely tagged, dodging scans).
-- Doing well makes him sharper (shorter gaps between scans and lockdowns, quicker bodyguards);
-- struggling eases him off. Never changes a reward.
function Executive.difficulty(p: number): number
	return 0.8 + 0.4 * math.clamp(p, 0, 1)
end
Executive.SCAN_GAP = 13 -- seconds between scans at difficulty 1 (÷ difficulty)
Executive.SCAN_WINDUP = 2
Executive.SCAN_RANGE = 52
Executive.SCAN_ANGLE = 32
Executive.LOCKDOWN_GAP = 45
Executive.LOCKDOWN_WARN = 3
Executive.LOCKDOWN_SECONDS = 10
Executive.BODYGUARD_SPEED = 15 -- × difficulty, never above the chase speed's 18

-- Whether a point is out of his sight behind the Suite's furniture.
function Executive.covered(eye: Vector3, p: Vector3): boolean
	return not Executive.clear(eye, p, Executive.Cover)
end

---------------------------------------------------------------------------------------------------
-- The season's dressing (as before Build 115): the holiday's own, else the house's season, else
-- summer in the summer months; nil out of season.
---------------------------------------------------------------------------------------------------
Executive.HouseSeasons = {
	hallows = "halloween",
	harvest = "autumn",
	longtable = "thanksgiving",
	yule = "christmas",
	toast = "newYear",
	frost = "winter",
	rose = "valentine",
	emerald = "stPatrick",
	bloom = "spring",
	summer = "summer",
	-- (Build 116) The new moods: Easter's own, the long June evenings, the quiet winter weeks.
	easter = "easter",
	sunlit = "summer",
	winter = "winter",
} :: { [string]: string }
function Executive.seasonOf(holiday: string?, month: number, house: string?): string?
	if holiday then
		return holiday
	end
	if house and Executive.HouseSeasons[house] then
		return Executive.HouseSeasons[house]
	end
	if month >= 6 and month <= 8 then
		return "summer"
	end
	return nil
end

return Executive
