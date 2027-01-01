--!strict
-- What the giants' own attacks are drawn with (Views/SignatureView): a show is a list of acts, each with its own pieces,
-- its own beginning and its own end, all on one clock. The pieces come out of a pool and go back in it, so a storm of
-- stars makes nothing new after the first one.
--
-- It's drawn the way a comic is: big plain shapes in two or three strong colours, with black behind them. (A black one
-- a little larger is set just behind a bright one, seen from the camera: that's an edge all the way round it.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Room = require(ReplicatedStorage.Shared.Room)
local Look = require(script.Parent.Parent.UI.Look)
local Effects = require(script.Parent.Effects)

local Blast = {}
Blast.few = false -- (a phone: about half the pieces)
Blast.crowded = false -- (and fewer again, with more than one of these on at once)
Blast.eye = Vector3.new(0, 20, 60) -- where the camera is,
Blast.own = nil :: Vector3? -- and this player, if they're there to be seen

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TAU, NEON, PLAIN = math.pi * 2, Enum.Material.Neon, Enum.Material.SmoothPlastic
local BLACK = Color3.fromRGB(10, 6, 18)
local WHITE = Color3.new(1, 1, 1)
Blast.BLACK, Blast.WHITE = BLACK, WHITE

export type Shape = "Block" | "Ball" | "Egg" | "Rod" | "Wedge"
export type Spec = { shape: Shape, colour: Color3, plain: boolean? }
type Step = (parts: { BasePart }, k: number, s: number) -> ()
type Act = { from: number, life: number, specs: { Spec }, step: Step, done: (() -> ())?, parts: { BasePart }? }
type Cue = { at: number, go: () -> (), done: boolean }
export type Show = { began: number, acts: { Act }, cues: { Cue }, rest: number, holdAt: number, hold: number }

-- The pool ---------------------------------------------------------------------------------------------------

local AWAY = CF(0, 2000, 0)
local folder: Folder? = nil
local spare: { [string]: { BasePart } } = {}
type Rune = { rim: BasePart, star: BasePart }
local runes: { [string]: { Rune } } = {}
local shows: { Show } = {}
local idle = 0
local function home(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Blast"
	new.Parent = Workspace
	folder = new
	return new
end

local MAKE: { [Shape]: (Folder) -> BasePart } = {
	Block = function(f)
		return Kit.block(f, "Block", V(1, 1, 1), AWAY, WHITE, { shadow = false })
	end,
	Ball = function(f)
		return Kit.ball(f, "Ball", 1, AWAY, WHITE, { shadow = false })
	end,
	Egg = function(f)
		return Kit.egg(f, "Egg", V(1, 1, 1), AWAY, WHITE, { shadow = false })
	end,
	Rod = function(f)
		return Kit.cylinder(f, "Rod", 1, 1, AWAY, WHITE, { shadow = false })
	end,
	Wedge = function(f)
		return Kit.wedge(f, "Wedge", V(1, 1, 1), AWAY, WHITE, { shadow = false })
	end,
}
local function take(spec: Spec): BasePart
	local list = spare[spec.shape]
	local p = if list then table.remove(list) else nil
	local part = p or MAKE[spec.shape](home())
	part.Color = spec.colour
	part.Material = if spec.plain then PLAIN else NEON
	part.Transparency = 0
	return part
end
local function give(p: BasePart)
	local list = spare[p.Name] or {}
	spare[p.Name] = list
	p.Transparency = 1
	p.CFrame = AWAY
	table.insert(list, p)
end

-- Shows ------------------------------------------------------------------------------------------------------

function Blast.show(began: number): Show
	local show: Show = { began = began, acts = {}, cues = {}, rest = 0, holdAt = math.huge, hold = 0 }
	table.insert(shows, show)
	return show
end

-- So many seconds in, for so long: these pieces, moved by `step` (how far through it is, and how many seconds in).
-- `done`: for whatever it made of its own.
function Blast.add(show: Show, from: number, life: number, specs: { Spec }, step: Step, done: (() -> ())?)
	table.insert(show.acts, { from = from, life = life, specs = specs, step = step, done = done, parts = nil })
	show.rest = math.max(show.rest, from + life)
end

-- ...or something that's only done once.
function Blast.cue(show: Show, at: number, go: () -> ())
	table.insert(show.cues, { at = at, go = go, done = false })
	show.rest = math.max(show.rest, at)
end

-- Everything in it stands still for a moment: the breath before it lands.
function Blast.hold(show: Show, at: number, seconds: number)
	show.holdAt, show.hold = at, if Effects.calm then 0 else seconds
end

-- `n` pieces, all the same or each its own.
function Blast.many(n: number, each: (k: number) -> Spec): { Spec }
	local list: { Spec } = table.create(n)
	for k = 1, n do
		list[k] = each(k)
	end
	return list
end
-- How many of something there are, on a phone or not.
function Blast.count(n: number): number
	return math.ceil(n * (if Blast.few or Effects.calm then 0.5 else 1) * (if Blast.crowded then 0.6 else 1))
end

local function finish(act: Act)
	local parts = act.parts
	if parts then
		for _, p in parts do
			give(p)
		end
		act.parts = nil
		if act.done then
			act.done()
		end
	end
end
local function over(show: Show)
	for _, act in show.acts do
		finish(act)
	end
	table.clear(show.acts)
	table.clear(show.cues)
end
Blast.over = over

function Blast.step(now: number, dt: number, eye: Vector3?, own: Vector3?)
	Blast.eye, Blast.own = eye or Blast.eye, own
	for i = #shows, 1, -1 do
		local show = shows[i]
		local t = now - show.began
		for k = 1, #show.cues do
			local cue = show.cues[k]
			if cue and not cue.done and t >= cue.at then
				cue.done = true
				-- (Whoever's only just arrived doesn't get all of it at once.)
				if t < cue.at + 0.5 then
					cue.go()
				end
			end
		end
		if t >= show.holdAt and t < show.holdAt + show.hold then
			t = show.holdAt
		end
		for k = #show.acts, 1, -1 do
			local act = show.acts[k]
			local s = t - act.from
			if s >= act.life then
				finish(act)
				table.remove(show.acts, k)
			elseif s >= 0 then
				local parts = act.parts
				if not parts then
					local new: { BasePart } = table.create(#act.specs)
					for n, spec in act.specs do
						new[n] = take(spec)
					end
					act.parts = new
					parts = new
				end
				act.step(parts :: { BasePart }, s / act.life, s)
			end
		end
		if t >= show.rest then
			over(show)
			table.remove(shows, i)
		end
	end
	-- (Nothing on for a while: the pool goes too.)
	idle = if #shows > 0 then 0 else idle + dt
	if idle > 5 and next(spare) then
		Blast.clear()
	end
end

-- Whether anything's on.
function Blast.busy(): boolean
	return #shows > 0
end

function Blast.clear()
	for _, show in shows do
		over(show)
	end
	table.clear(shows)
	table.clear(spare)
	table.clear(runes)
	local f = folder
	if f then
		f:Destroy()
		folder = nil
	end
end

-- Helpers ----------------------------------------------------------------------------------------------------

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
Blast.smooth = smooth
Blast.out = Effects.out
function Blast.pop(x: number): number
	return Effects.pop(math.clamp(x, 0, 1))
end
-- Up, along, and down again: nought at both ends.
function Blast.swell(k: number, up: number, down: number): number
	return math.min(1, k / up) * math.min(1, (1 - k) / down)
end

function Blast.ground(x: number, z: number, from: number): number
	local y, shut = Room.ground(x, z)
	return if shut then from else y
end
-- From straight above: this far that way.
function Blast.round(at: Vector3, angle: number, far: number): Vector3
	return V(at.X + math.sin(angle) * far, at.Y, at.Z + math.cos(angle) * far)
end
-- How hard this screen feels something, by how far off it is.
function Blast.near(at: Vector3): number
	return math.clamp(1.25 - (Blast.eye - at).Magnitude / 100, 0, 1)
end
-- Turned to face the camera.
function Blast.facing(at: Vector3): CFrame
	return if (Blast.eye - at).Magnitude > 0.5 then CFrame.lookAt(at, Blast.eye) else CF(at)
end
-- Whether something this wide, standing here, is between the camera and this player: they have to see where they are.
function Blast.blocks(at: Vector3, wide: number): boolean
	local own = Blast.own
	if not own then
		return false
	end
	local eye = Blast.eye
	local x, z = own.X - eye.X, own.Z - eye.Z
	local along = math.clamp(((at.X - eye.X) * x + (at.Z - eye.Z) * z) / math.max(0.01, x * x + z * z), 0, 1)
	local dx, dz = eye.X + x * along - at.X, eye.Z + z * along - at.Z
	return along < 0.9 and dx * dx + dz * dz < wide * wide
end
-- Out of sight, for a piece that has nothing to do just now.
function Blast.hide(p: BasePart)
	p.CFrame = AWAY
end

-- `back`: a black one, `edge` wider all round, straight behind `p`.
function Blast.behind(back: BasePart, p: BasePart, edge: number, deep: number?)
	local at = p.CFrame.Position
	local way = at - Blast.eye
	way = if way.Magnitude > 0.5 then way.Unit else V(0, 0, -1)
	back.Size = p.Size + V(edge, edge, edge) * 2
	back.CFrame = p.CFrame + way * (deep or edge * 2.6)
	back.Transparency = p.Transparency
end

-- A spike, of two wedges, standing on its foot: `cf` is the middle of the foot, its up the way the spike points.
function Blast.blade(a: BasePart, b: BasePart, cf: CFrame, wide: number, tall: number, thick: number)
	a.Size, b.Size = V(thick, tall, wide / 2), V(thick, tall, wide / 2)
	a.CFrame = cf * CF(0, tall / 2, -wide / 4)
	b.CFrame = cf * CF(0, tall / 2, wide / 4) * A(0, math.pi, 0)
end
-- A foot for one on the floor: leaning `lean` out towards `angle`, with its broad side turned to the camera.
function Blast.foot(at: Vector3, angle: number, lean: number): CFrame
	local gap = Blast.eye - at
	return CF(at) * A(0, angle, 0) * A(lean, 0, 0) * A(0, math.atan2(gap.X, gap.Z) - angle - math.pi / 2, 0)
end

-- A beam from one place to another.
function Blast.beam(p: BasePart, from: Vector3, to: Vector3, wide: number)
	local gap = to - from
	p.Size = V(gap.Magnitude, wide, wide)
	p.CFrame = CFrame.lookAt(from + gap / 2, to) * A(0, math.pi / 2, 0)
end

-- Ready-made acts ----------------------------------------------------------------------------------------------

-- The burst of a comic: spikes flying out of the middle of it, facing the camera, white and a colour in turns, with
-- black behind.
function Blast.star(show: Show, from: number, life: number, at: Vector3 | (() -> Vector3), across: number, points: number, colour: Color3, second: Color3?)
	local n = Blast.count(points)
	local turn = show.rest * 7 % 1
	local specs = Blast.many(n * 4, function(k)
		return { shape = "Wedge", colour = if k > n * 2 then BLACK elseif math.ceil(k / 2) % 2 == 0 then WHITE else (if second and math.ceil(k / 2) % 4 == 1 then second else colour) }
	end)
	Blast.add(show, from, life, specs, function(parts, k)
		local spot = if typeof(at) == "Vector3" then at else (at :: () -> Vector3)()
		local face = Blast.facing(spot)
		local open, thin = Effects.out(math.min(1, k * 2.4)), 1 - smooth((k - 0.35) / 0.65)
		for i = 1, n do
			local long = across / 2 * (if i % 2 == 0 then 0.62 else 1) * (0.86 + 0.28 * ((i * 0.618 + turn) % 1))
			-- (The far end goes out first, and the near end goes after it.)
			local near = across * 0.3 * math.max(0, k - 0.3)
			local wide = across * 2.1 / n * thin
			local cf = face * A(0, 0, (i + turn) / n * TAU) * CF(0, near, 0) * A(0, math.pi / 2, 0)
			Blast.blade(parts[i * 2 - 1], parts[i * 2], cf, math.max(0.05, wide), math.max(0.05, long * open), 0.3)
			local more = across * 0.016 + 0.25
			Blast.blade(parts[n * 2 + i * 2 - 1], parts[n * 2 + i * 2], cf * CF(-more * 1.5, -more, 0), math.max(0.05, wide + more * 3 * thin), math.max(0.05, long * open + more * 4 * thin), 0.3)
		end
	end)
end

-- Fins of it, running out over the floor in a ring, up steps and down them, black at their backs.
function Blast.surge(show: Show, from: number, life: number, at: Vector3, near: number, far: number, high: number, colour: Color3, lip: Color3?)
	local n = Blast.count(34)
	local specs = Blast.many(n * 2, function(k)
		return { shape = "Wedge", colour = if k > n then BLACK elseif lip and k % 3 == 0 then lip else colour }
	end)
	Blast.add(show, from, life, specs, function(parts, k)
		local r = near + (far - near) * Effects.out(k)
		local tall = math.max(0.1, high * math.min(1, k * 9) * (1 - k) ^ 1.3)
		for i = 1, n do
			local a = i / n * TAU
			local p = Blast.round(at, a, r)
			local y = Blast.ground(p.X, p.Z, at.Y)
			local wide = TAU * r / n
			local cf = CF(p.X, y, p.Z) * A(0, a, 0) * A(0.5, 0, 0) * A(0, math.pi / 2, 0)
			local tooth = if i % 2 == 0 then 1 else 0.62
			local deep = 0.3 + high * 0.08 * (1 - k)
			parts[i].Size = V(deep, tall * tooth, wide * 1.7)
			parts[i].CFrame = cf * CF(0, tall * tooth / 2, 0)
			local b, more = parts[n + i], high * 0.13 * (1 - k)
			b.Size = V(deep, tall * tooth + more * 2, wide * 1.7 + more * 2)
			b.CFrame = cf * CF(if (Blast.eye - p):Dot(V(math.sin(a), 0, math.cos(a))) > 0 then deep * 1.6 else -deep * 1.6, tall * tooth / 2, 0)
		end
	end)
end

-- A ball of light that swells and is gone, with a black rim.
function Blast.ball(show: Show, from: number, life: number, at: Vector3, across: number, colour: Color3, fade: number?)
	Blast.add(show, from, life, { { shape = "Ball", colour = colour }, { shape = "Ball", colour = WHITE } }, function(parts, k)
		local w = math.max(0.2, across * Effects.out(k))
		parts[1].Size = V(w, w, w)
		parts[1].CFrame = CF(at)
		parts[1].Transparency = (fade or 0.35) + (1 - (fade or 0.35)) * k
		local c = math.max(0.2, w * 0.72 * (1 - k))
		parts[2].Size = V(c, c, c)
		parts[2].CFrame = CF(at)
	end)
end

-- Light standing up out of the floor: a white heart, its colour, and black down both sides.
function Blast.pillar(show: Show, from: number, life: number, at: Vector3, wide: number, tall: number, colour: Color3, outer: Color3?)
	Blast.add(show, from, life, {
		{ shape = "Rod", colour = WHITE }, { shape = "Rod", colour = colour }, { shape = "Rod", colour = outer or colour }, { shape = "Block", colour = BLACK },
	}, function(parts, k, s)
		local open = Blast.pop(k * 7) * (1 - smooth((k - 0.45) / 0.55))
		local w = math.max(0.05, wide * open * (1 + 0.07 * math.sin(s * 46)))
		local up = tall * math.min(1, k * 9)
		local cf = CF(at.X, at.Y + up / 2, at.Z)
		local gap = Blast.eye - at
		local yaw = A(0, math.atan2(gap.X, gap.Z), 0)
		for i, share in { 0.36, 0.7, 1 } do
			-- (Each a little in front of the next, or only the widest would be seen.)
			parts[i].Size = V(up, math.max(0.05, w * share), math.max(0.05, w * share))
			parts[i].CFrame = cf * yaw * CF(0, 0, (1 - share) * w * 0.6) * A(0, 0, math.pi / 2)
			parts[i].Transparency = if i == 3 then 0.35 else 0
		end
		parts[4].Size = V(w * 1.14, up, 0.2)
		parts[4].CFrame = cf * yaw * CF(0, 0, -w * 0.3)
	end)
end

-- What it leaves: a black burn, and cracks in the floor with its light in them, that cools.
function Blast.scar(show: Show, from: number, life: number, at: Vector3, reach: number, colour: Color3, lines: number)
	local n = Blast.count(lines)
	local legs: { { from: Vector3, to: Vector3, wide: number } } = {}
	local r = Random.new(math.floor(at.X * 7 + at.Z * 13) + lines)
	for k = 1, n do
		local a, p = (k + r:NextNumber(-0.3, 0.3)) / n * TAU, at
		for step = 1, 3 do
			local turn = a + r:NextNumber(-0.5, 0.5)
			local to = Blast.round(p, turn, reach * r:NextNumber(0.3, 0.42))
			to = V(to.X, Blast.ground(to.X, to.Z, p.Y), to.Z)
			-- (Over a step it stops: a crack doesn't hang in the air.)
			if math.abs(to.Y - p.Y) > 1.6 then
				break
			end
			table.insert(legs, { from = p, to = to, wide = (1.35 - step * 0.32) * (0.5 + reach / 18) })
			p = to
		end
	end
	local specs = Blast.many(#legs * 2, function(k)
		return { shape = "Block", colour = if k > #legs then colour else BLACK, plain = k <= #legs }
	end)
	table.insert(specs, { shape = "Rod", colour = BLACK, plain = true })
	Blast.add(show, from, life, specs, function(parts, k, s)
		local open, cool, gone = smooth(s / 0.12), smooth(k / 0.75), smooth((k - 0.82) / 0.18)
		for i, leg in legs do
			local gap = leg.to - leg.from
			local long = gap.Magnitude * open
			local cf = CFrame.lookAt(leg.from + gap / 2, leg.to) * CF(0, 0.08 + i % 3 * 0.02, 0)
			parts[i].Size = V(leg.wide * open, 0.12, long + leg.wide * 0.4)
			parts[i].CFrame = cf
			parts[i].Transparency = gone
			local lit = parts[#legs + i]
			lit.Size = V(math.max(0.05, leg.wide * 0.55 * (1 - cool)), 0.16, long + leg.wide * 0.2)
			lit.CFrame = cf
			lit.Transparency = cool
		end
		local burn = parts[#legs * 2 + 1]
		burn.Size = V(0.1, reach * 0.95, reach * 0.95)
		burn.CFrame = CF(at + V(0, 0.1, 0)) * A(0, 0, math.pi / 2)
		burn.Transparency = 0.35 + 0.65 * math.max(gone, smooth(k))
	end)
end

-- Sparks in the air. `way`: below nought they're drawn in to the middle of it, above it they're thrown out and up.
function Blast.motes(show: Show, from: number, life: number, at: Vector3, reach: number, way: number, count: number, colour: Color3, size: number)
	local n = Blast.count(count)
	local specs = Blast.many(n, function(k)
		return { shape = "Egg", colour = if k % 3 == 0 then WHITE else colour }
	end)
	Blast.add(show, from, life, specs, function(parts, k, s)
		for i = 1, n do
			local a, high = i * 2.39996, (i * 0.618) % 1
			if way < 0 then
				-- (Over and over, quicker and quicker.)
				local t = (k * k * 3.2 + k + i * 0.377) % 1
				local far = reach * (1 - t) ^ 1.4
				local p = Blast.round(at, a + t * 1.3, far) + V(0, (high - 0.3) * far * 0.8, 0)
				local to = at - p
				local long = math.max(0.1, size * (2 + 5 * t) * math.min(1, (1 - t) * 5) * math.min(1, k * 6))
				parts[i].Size = V(size * 0.42, size * 0.42, long)
				parts[i].CFrame = if to.Magnitude > 0.1 then CFrame.lookAt(p, at) else CF(p)
			else
				local late = high * 0.25
				local t = math.clamp((k - late) / (1 - late), 0, 1)
				local far = reach * (0.25 + 0.75 * ((i * 0.37) % 1)) * Effects.out(math.min(1, t * 1.6))
				local p = Blast.round(at, a, far)
				local up = way * (0.5 + high) * (1.6 * t - 0.6 * t * t)
				local w = size * (1 - t) * (0.75 + 0.25 * math.sin(s * 22 + i * 3))
				parts[i].Size = V(w, w * 1.5, w)
				parts[i].CFrame = CF(p.X + math.sin(s * 3 + i) * 0.8, at.Y + up, p.Z) * A(s * 3 + i, a, 0)
			end
		end
	end)
end

-- Light that falls on everything round it, for as long as `much` says so.
function Blast.lamp(show: Show, from: number, life: number, at: Vector3 | (() -> Vector3), colour: Color3, range: number, bright: number)
	local lamp: PointLight? = nil
	Blast.add(show, from, life, { { shape = "Block", colour = colour } }, function(parts, k)
		local p = parts[1]
		if not lamp then
			local new = Instance.new("PointLight")
			new.Color, new.Range, new.Shadows = colour, range, false
			new.Parent = p
			lamp = new
		end
		p.Transparency = 1
		p.Size = V(0.1, 0.1, 0.1)
		p.CFrame = CF(if typeof(at) == "Vector3" then at else (at :: () -> Vector3)());
		(lamp :: PointLight).Brightness = bright * Blast.swell(k, 0.08, 0.6)
	end, function()
		if lamp then
			lamp:Destroy()
		end
	end)
end

-- What a giant's blow did to somebody: slammed down in front of everybody, and the worse it was the bigger, and the
-- hotter its colour. (Only what came off them: the same number as their health went down by.)
local WORSE: { { number | Color3 } } = {
	{ 12, Color3.fromRGB(255, 255, 255) }, { 17, Color3.fromRGB(255, 232, 92) }, { 23, Color3.fromRGB(255, 176, 32) },
	{ 31, Color3.fromRGB(255, 92, 36) }, { math.huge, Color3.fromRGB(226, 84, 255) },
}
function Blast.worse(n: number): (Color3, number)
	for _, step in WORSE do
		if n <= step[1] :: number then
			return step[2] :: Color3, math.floor(36 + math.min(n, 45) * 1.1)
		end
	end
	return WHITE, 36
end
function Blast.number(n: number, at: Vector3)
	local colour, size = Blast.worse(n)
	local p = Kit.block(home(), "Number", V(0.2, 0.2, 0.2), CF(at), colour, { fade = 1, shadow = false })
	local gui = Instance.new("BillboardGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Size = UDim2.fromOffset(200, 120)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 130
	gui.Parent = p
	local t = Look.text(gui, "Text", size, true, colour)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = tostring(math.floor(n + 0.5))
	local edge = Look.outline(t, 5)
	edge.Color = BLACK
	local show = Blast.show(os.clock())
	Blast.add(show, 0, 1.05, {}, function(_, k)
		-- (Down on them from twice the size, a shiver, and away up.)
		local land = math.min(1, k / 0.12)
		t.TextSize = math.max(1, size * (2.1 - 1.1 * land))
		t.Position = UDim2.fromOffset(if k < 0.3 and land >= 1 then math.sin(k * 130) * 5 * (1 - k / 0.3) else 0, -46 * smooth((k - 0.35) / 0.65))
		t.TextTransparency = math.max(1 - land, smooth((k - 0.7) / 0.3))
		edge.Transparency = t.TextTransparency
	end, function()
		p:Destroy()
	end)
end

-- The circle on the floor, with a star in it, and everything turning. -------------------------------------------

-- Drawn once as a picture on a flat piece, and from then on only the piece turns. One for each rarity: the finer, the
-- more points to the star.
local DRAWN = 600
local function dot(parent: Instance, at: Vector2, across: number, colour: Color3, hollow: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(at.X, at.Y)
	f.Size = UDim2.fromScale(across, across)
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = f
	if hollow then
		f.BackgroundTransparency = 1
		local line = Instance.new("UIStroke")
		line.Thickness = hollow
		line.Color = colour
		line.Parent = f
	end
	f.Parent = parent
	return f
end
local function line(parent: Instance, a: Vector2, b: Vector2, thick: number, colour: Color3)
	local gap = (b - a) * DRAWN
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	f.Size = UDim2.fromOffset(gap.Magnitude, thick)
	f.Rotation = math.deg(math.atan2(gap.Y, gap.X))
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	f.Parent = parent
end
local MIDDLE = Vector2.new(0.5, 0.5)
local function spoke(k: number, of: number, far: number): Vector2
	local a = k / of * TAU
	return MIDDLE + Vector2.new(math.sin(a), -math.cos(a)) * far
end
local function picture(name: string): (BasePart, SurfaceGui)
	local p = Kit.block(home(), name, V(1, 0.05, 1), AWAY, BLACK, { fade = 1, shadow = false })
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Drawn"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(DRAWN, DRAWN)
	gui.LightInfluence = 0
	gui.Brightness = 1.5
	gui.Parent = p
	return p, gui
end
local function draw(points: number, colour: Color3, glow: Color3): Rune
	local rim, back = picture("Rim")
	dot(back, MIDDLE, 0.97, BLACK).BackgroundTransparency = 0.38
	dot(back, MIDDLE, 0.95, colour, 15)
	dot(back, MIDDLE, 0.88, WHITE, 4)
	dot(back, MIDDLE, 0.7, colour, 7)
	local ticks = points * 4
	for k = 1, ticks do
		local big = k % 4 == 0
		line(back, spoke(k, ticks, if big then 0.365 else 0.385), spoke(k, ticks, 0.43), if big then 15 else 6, if big then WHITE else glow)
	end
	local star, front = picture("Star")
	local skip = if points < 5 then 1 elseif points < 7 then 2 else 3
	for k = 1, points do
		line(front, spoke(k, points, 0.345), spoke(k + skip, points, 0.345), 9, if points % 2 == 0 and k % 2 == 0 then WHITE else glow)
	end
	for k = 1, points do
		dot(front, spoke(k, points, 0.345), 0.075, BLACK)
		dot(front, spoke(k, points, 0.345), 0.05, if k % 2 == 0 then WHITE else colour)
	end
	dot(front, MIDDLE, 0.2, colour, 9)
	dot(front, MIDDLE, 0.09, WHITE)
	return { rim = rim, star = star }
end
function Blast.rune(show: Show, from: number, life: number, at: Vector3, across: number, points: number, colour: Color3, glow: Color3, spin: number?)
	local name = points .. colour:ToHex() .. glow:ToHex()
	local mine: Rune? = nil
	Blast.add(show, from, life, {}, function(_, k, s)
		local r = mine
		if not r then
			local list = runes[name] or {}
			runes[name] = list
			r = table.remove(list)
			if not r or r.rim.Parent == nil then
				r = draw(points, colour, glow)
			end
			mine = r
		end
		local open = Blast.pop(s / 0.28) * (1 - smooth((k - 0.9) / 0.1))
		local w = math.max(0.05, across * open)
		-- (Quicker and quicker, till it goes off.)
		local turn = (spin or 1) * (s * 0.9 + k * k * 2.6);
		(r :: Rune).rim.Size, (r :: Rune).star.Size = V(w, 0.05, w), V(w, 0.05, w);
		(r :: Rune).rim.CFrame = CF(at + V(0, 0.16, 0)) * A(0, turn, 0);
		(r :: Rune).star.CFrame = CF(at + V(0, 0.24, 0)) * A(0, -turn * 1.4, 0)
	end, function()
		local r = mine
		if r and r.rim.Parent then
			r.rim.CFrame, r.star.CFrame = AWAY, AWAY
			table.insert(runes[name], r)
		end
		mine = nil
	end)
end

return Blast
