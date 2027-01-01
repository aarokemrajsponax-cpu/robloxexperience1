--!strict
-- What the fighting is drawn with: brush strokes. A stroke's a flat ribbon that always faces whoever's looking,
-- straight or bent, thick at one end and sharp at the other; a few dozen of those with a black one under each is a
-- drawing out of a comic, and it reads against any floor there is. There are balls, chips and lozenges to go with them.
--
-- All of it is made ahead of time (Ink.ready, a little a frame, as a round begins) and used over and over: a blow
-- makes nothing. Whatever's going on borrows what it needs and hands it back when it's done. There's only so much:
-- this player's own blows come first, then what's close by, and what's going on across the arena has what's left.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Effects)

local Ink = {}

Ink.few = false -- (a phone: a little over half of everything)
Ink.BLACK = Color3.fromRGB(10, 9, 20)

export type Stroke = { beam: Beam, a: Attachment, b: Attachment, faded: number, bent: boolean }
type Board = { part: BasePart, strokes: { Stroke } }
-- Strokes that move as one: `turn` it, and everything drawn on it goes round.
export type Group = { show: Show, boards: { Board }, used: number, at: CFrame }
export type Show = {
	born: number, life: number, rank: number, groups: { Group }, steps: { (t: number) -> () },
	parts: { [string]: { BasePart } }, held: number,
}

local EACH = 8 -- strokes to a board
-- How many of each there are to go round: on a computer, and on a phone.
local MOST: { [string]: { number } } = { Board = { 40, 24 }, Ball = { 26, 16 }, Chip = { 30, 16 }, Lozenge = { 26, 18 } }
Ink.MOST = MOST
-- How much has to be left over before somebody else's gets any (1: far away, 2: near, 3: this player's own).
local SPARE = { 0.45, 0.2, 0 }
-- And how many there can be at once.
local AT_ONCE = { { 5, 7, 40 }, { 3, 5, 40 } }

local folder: Folder? = nil
local free: { [string]: { any } } = { Board = {}, Ball = {}, Chip = {}, Lozenge = {} }
local made: { [string]: number } = { Board = 0, Ball = 0, Chip = 0, Lozenge = 0 }
local live: { Show } = {}
local clock = 0
Ink.peek = function(): { live: { Show }, free: { [string]: { any } }, made: { [string]: number } }
	return { live = live, free = free, made = made }
end

-- (Nothing here is ever a new one each frame: how see-through a stroke is comes in steps, made once.)
local FADES: { NumberSequence } = {}
for k = 0, 20 do
	FADES[k] = NumberSequence.new(k / 20)
end

local function home(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Ink"
	new.Parent = Workspace
	folder = new
	return new
end

local MAKE: { [string]: () -> any } = {
	Board = function(): Board
		local part = Kit.block(home(), "Board", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, Palette.White, { fade = 1, shadow = false })
		local strokes: { Stroke } = {}
		for k = 1, EACH do
			local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
			a.Parent, b.Parent = part, part
			beam.Name = "Stroke"
			beam.Attachment0, beam.Attachment1 = a, b
			beam.FaceCamera = true
			beam.LightEmission, beam.LightInfluence = 0, 0
			beam.Transparency = FADES[0]
			beam.Segments = 1
			beam.Enabled = false
			beam.Parent = part
			strokes[k] = { beam = beam, a = a, b = b, faded = 0, bent = false }
		end
		return { part = part, strokes = strokes }
	end,
	Ball = function(): BasePart
		return Kit.ball(home(), "Ball", 1, CFrame.identity, Palette.White, { material = Enum.Material.Neon, fade = 1, shadow = false })
	end,
	Chip = function(): BasePart
		return Kit.block(home(), "Chip", Vector3.one, CFrame.identity, Palette.White, { fade = 1, shadow = false })
	end,
	Lozenge = function(): BasePart
		return Kit.egg(home(), "Lozenge", Vector3.one, CFrame.identity, Palette.White, { fade = 1, shadow = false })
	end,
}
local function most(what: string): number
	return MOST[what][if Ink.few then 2 else 1]
end

-- A little of it made, if it isn't all there yet. (Every frame, from when a round begins.)
function Ink.ready()
	for what in MOST do
		if made[what] < most(what) then
			for _ = 1, if what == "Board" then 1 else 3 do
				if made[what] < most(what) then
					made[what] += 1
					table.insert(free[what], MAKE[what]())
				end
			end
			return
		end
	end
end

local function close(s: Show)
	for _, g in s.groups do
		for _, b in g.boards do
			for k = 1, EACH do
				b.strokes[k].beam.Enabled = false
			end
			table.insert(free.Board, b)
		end
	end
	for what, list in s.parts do
		for _, p in list do
			p.Transparency = 1
			table.insert(free[what], p)
		end
	end
	table.clear(s.groups)
	table.clear(s.parts)
	table.clear(s.steps)
end
-- Room made for something that matters more: the least of them goes, and the oldest of those. (Never one that began
-- this very moment: that's the other half of the same thing.)
local function spare(for_: Show): boolean
	local worst: number? = nil
	for k, s in live do
		if s ~= for_ and (s.rank < for_.rank or (s.rank == for_.rank and s.born < for_.born)) and (not worst or s.rank < live[worst].rank) then
			worst = k
		end
	end
	if worst then
		close(table.remove(live, worst) :: Show)
		return true
	end
	return false
end
local function borrow(s: Show, what: string): any
	local left = #free[what] + math.max(0, most(what) - made[what])
	if left <= most(what) * SPARE[s.rank] then
		if s.rank < 3 or not spare(s) then
			return nil
		end
	end
	local one = table.remove(free[what])
	if not one and made[what] < most(what) then
		made[what] += 1
		one = MAKE[what]()
	end
	return one
end

-- Something new to draw, for so many seconds. nil: there's too much going on already for one that matters as little.
-- `rank`: 3 this player's own (or done to them), 2 close by, 1 far off.
function Ink.begin(life: number, rank: number): Show?
	local n = 0
	for _, s in live do
		n += if s.rank == rank then 1 else 0
	end
	if n >= AT_ONCE[if Ink.few then 2 else 1][rank] then
		return nil
	end
	local s: Show = { born = clock, life = life, rank = rank, groups = {}, steps = {}, parts = {}, held = 0 }
	table.insert(live, s)
	return s
end
-- What it does, `t` seconds in.
function Ink.each(s: Show, step: (t: number) -> ())
	table.insert(s.steps, step)
	step(0)
end
-- It hangs for so long as it lands: everything in it all but stops, and then lets go.
function Ink.hold(s: Show, seconds: number)
	s.held = seconds
end

-- Flat out, and facing them: x is to the right, y is up, and a bit of -z is in front.
function Ink.group(s: Show, at: CFrame): Group
	local g: Group = { show = s, boards = {}, used = 0, at = at }
	table.insert(s.groups, g)
	return g
end
function Ink.turn(g: Group, at: CFrame)
	g.at = at
	for _, b in g.boards do
		b.part.CFrame = at
	end
end
-- Standing up, looking at whoever's looking.
function Ink.facing(at: Vector3): CFrame
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else at + Vector3.new(0, 4, 10)
	return CFrame.lookAt(at, if (eye - at).Magnitude > 0.5 then eye else at + Vector3.zAxis)
end
-- Flat on the floor: in front is up.
function Ink.floor(at: Vector3, turn: number?): CFrame
	return CFrame.new(at) * CFrame.Angles(0, turn or 0, 0) * CFrame.Angles(math.pi / 2, 0, 0)
end

-- One stroke. `tip`: the colour at its far end, if that's another.
function Ink.stroke(g: Group, colour: Color3, tip: Color3?, bright: number?): Stroke?
	if g.used >= #g.boards * EACH then
		local b: Board? = borrow(g.show, "Board")
		if not b then
			return nil
		end
		b.part.CFrame = g.at
		table.insert(g.boards, b)
	end
	g.used += 1
	local one = g.boards[#g.boards].strokes[(g.used - 1) % EACH + 1]
	one.beam.Color = if tip then ColorSequence.new(colour, tip) else ColorSequence.new(colour)
	one.beam.Brightness = bright or 1
	one.faded = 0
	one.beam.Transparency = FADES[0]
	return one
end
function Ink.part(s: Show, what: string, colour: Color3, neon: boolean?): BasePart?
	local p: BasePart? = borrow(s, what)
	if p then
		s.parts[what] = s.parts[what] or {}
		table.insert(s.parts[what], p)
		p.Color = colour
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	return p
end

function Ink.fade(one: Stroke, much: number)
	local k = math.clamp(math.floor(much * 20 + 0.5), 0, 20)
	if k ~= one.faded then
		one.faded = k
		one.beam.Transparency = FADES[k]
	end
end
function Ink.hide(one: Stroke)
	if one.beam.Enabled then
		one.beam.Enabled = false
	end
end
local function bend(one: Stroke, bent: boolean)
	if one.bent ~= bent then
		one.bent = bent
		one.beam.Segments = if bent then 12 else 1
		if not bent then
			one.beam.CurveSize0, one.beam.CurveSize1 = 0, 0
		end
	end
	if not one.beam.Enabled then
		one.beam.Enabled = true
	end
end
-- Straight, `w0` wide where it starts and `w1` where it stops.
function Ink.line(one: Stroke, from: Vector3, to: Vector3, w0: number, w1: number)
	bend(one, false)
	one.a.CFrame, one.b.CFrame = CFrame.new(from), CFrame.new(to)
	one.beam.Width0, one.beam.Width1 = math.max(0, w0), math.max(0, w1)
end
-- Part of a circle round (x, y), from one angle to another: no more than a third of the way round in one.
function Ink.arc(one: Stroke, x: number, y: number, z: number, r: number, from: number, to: number, w0: number, w1: number)
	bend(one, true)
	local c0, s0, c1, s1 = math.cos(from), math.sin(from), math.cos(to), math.sin(to)
	local way = if to >= from then 1 else -1
	local pull = 4 / 3 * math.tan(math.abs(to - from) / 4) * r
	one.a.CFrame = CFrame.fromMatrix(Vector3.new(x + c0 * r, y + s0 * r, z), Vector3.new(-s0 * way, c0 * way, 0), Vector3.new(-c0 * way, -s0 * way, 0))
	one.b.CFrame = CFrame.fromMatrix(Vector3.new(x + c1 * r, y + s1 * r, z), Vector3.new(-s1 * way, c1 * way, 0), Vector3.new(-c1 * way, -s1 * way, 0))
	one.beam.CurveSize0, one.beam.CurveSize1 = pull, pull
	one.beam.Width0, one.beam.Width1 = math.max(0, w0), math.max(0, w1)
end
-- Any bend at all: it sets off along `out0` and comes in along `in1`.
local function along(at: Vector3, way: Vector3): CFrame
	local x = way.Unit
	local y = (if math.abs(x.Z) < 0.9 then Vector3.zAxis else Vector3.yAxis):Cross(x).Unit
	return CFrame.fromMatrix(at, x, y)
end
function Ink.curve(one: Stroke, from: Vector3, out0: Vector3, to: Vector3, in1: Vector3, w0: number, w1: number)
	bend(one, true)
	one.a.CFrame, one.b.CFrame = along(from, out0), along(to, in1)
	one.beam.CurveSize0, one.beam.CurveSize1 = out0.Magnitude, in1.Magnitude
	one.beam.Width0, one.beam.Width1 = math.max(0, w0), math.max(0, w1)
end

function Ink.step(dt: number)
	clock += dt * Effects.slow()
	for k = #live, 1, -1 do
		local s = live[k]
		local t = clock - s.born
		-- (While it hangs there it's still creeping: nothing looks worse than a thing that's simply stopped.)
		local held = s.held
		t = if t < held then t * 0.25 else t - held * 0.75
		if t >= s.life then
			table.remove(live, k)
			close(s)
		else
			for _, step in s.steps do
				step(t)
			end
		end
	end
end
-- Whatever's going on is over.
function Ink.clear()
	for _, s in live do
		close(s)
	end
	table.clear(live)
end
-- ...and all of it thrown away: they're home, where nobody fights.
function Ink.away()
	if folder then
		Ink.clear()
		folder:Destroy()
		folder = nil
		for what in MOST do
			table.clear(free[what])
			made[what] = 0
		end
	end
end

return Ink
