--!strict
-- The shell of a cocoon that's being broken open: something moves in there with every heartbeat, a crack runs
-- across it, a piece of it flies off past whoever's looking, light comes out of the hole; and for a fine one an
-- eye opens in the last of them, looks about, and looks at you. Controllers/Reveal says when; how each of the
-- finest does it is in Views/Films.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local CocoonView = require(script.Parent.CocoonView)
local Rays = require(script.Parent.Rays)
local Rig = require(script.Parent.Rig)

local Shell = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local DARK = Color3.fromRGB(16, 12, 22)
local NEON = Enum.Material.Neon

type Paint = { p: BasePart, fade: number }
type Piece = { k: number, at: Vector3, away: Vector3, spin: Vector3, seed: number, off: number? } -- (`off`: when it came away)
type Line = { p: BasePart, at: Vector3, born: number }
type Hole = { at: Vector3, rays: Rays.Rays, born: number, lamp: SpotLight, aim: BasePart }
type Eye = { ball: BasePart, iris: BasePart, pupil: BasePart, glint: BasePart, face: BasePart, welds: { [string]: Weld }, slit: boolean }

export type Shell = {
	view: CocoonView.View,
	home: Instance,
	size: number,
	pieces: { Piece },
	front: { { list: { Paint }, much: number } }, -- the ones that light shows through, and how much
	rest: { BasePart }, -- all of it that isn't a piece
	stir: { Weld },
	lines: { Line },
	holes: { Hole },
	eye: Eye?,
	look: Eyes?,
	full: boolean, -- it's as big as it'll be, and there's something in it to see
	light: Color3,
	from: Color3, -- on its way from this light to that...
	turned: number, -- ...since then
	seen: number, -- how far it shows through, as last drawn
	broken: number?, -- when it burst
	gone: boolean,
}
-- What's behind the shell, close up: the colour of it, of its eyes, and whether they're slits.
export type Eyes = { fur: Color3, iris: Color3, slit: boolean }

-- How far out the shell stands at that height, petals and all (Shared/Models/Cocoon).
local function out(y: number): number
	local k = if y < -0.35 then math.sqrt(math.max(0, 1 - ((-0.35 - y) / 1.75) ^ 2)) else math.max(0, 1 - ((y + 0.35) / 2.7) ^ 2) ^ 0.8
	return 1.42 * k + 0.42
end
-- A place on it: `a` round from the front, `y` up from the middle.
local function on(a: number, y: number, more: number?): Vector3
	local r = out(y) + (more or 0)
	return V(math.sin(a) * r, y, -math.cos(a) * r)
end

-- Where each crack runs: round from the front and up, said from one end to the other. The last is the one it
-- all comes out of, and the hole's in the middle of each.
local CRACKS: { { { number } } } = {
	{ { -0.95, 1.5 }, { -0.62, 1.12 }, { -0.74, 0.8 }, { -0.36, 0.5 }, { -0.5, 0.12 }, { -0.2, -0.1 }, { -0.34, -0.42 } },
	{ { 1.05, 0.7 }, { 0.72, 0.62 }, { 0.8, 0.2 }, { 0.5, 0.02 }, { 0.62, -0.42 }, { 0.26, -0.62 }, { 0.34, -1.1 }, { 0.02, -1.3 } },
	{ { -1.1, -0.3 }, { -0.8, 0.2 }, { -0.56, 0.1 }, { -0.24, 0.66 }, { 0.06, 0.5 }, { 0.3, 1.05 }, { 0.56, 0.9 }, { 0.7, 1.3 }, { 1.05, 1.42 } },
}
local EYE = V(0, 0.72, -0.34) -- (over whatever goes round the middle of it, and out in front of that)
local HOLES = { V(-0.62, 0.62, -1), V(0.74, -0.22, -1), V(0, 0.7, -1) }

-- (Made while the cocoon's still the size it was built, for when it's `size` times that.)
function Shell.make(view: CocoonView.View, home: Instance, size: number, look: Eyes?): Shell
	local s: Shell = {
		view = view, home = home, size = size, pieces = {}, front = {}, rest = {}, stir = {}, lines = {}, holes = {}, eye = nil, look = look, full = false,
		light = Palette.White, from = Palette.White, turned = 1, seen = 0, broken = nil, gone = false,
	}
	local root = view.rig.root
	local taken: { [BasePart]: boolean } = {}
	for k, f in view.built.facets do
		local first = f.parts[1]
		if not first then
			continue
		end
		local at = root.CFrame:PointToObjectSpace(first.CFrame.Position)
		local list = {}
		for _, p in f.parts do
			taken[p] = true
			table.insert(list, { p = p, fade = p.Transparency })
		end
		local seed = k * 0.618 % 1
		table.insert(s.pieces, { k = k, at = at, away = (V(at.X, 0, at.Z) * 0.8 + V(0, at.Y * 0.4 + 0.5 + seed * 0.4, 0) + V(0, 0, -0.35)).Unit, spin = V(seed * 9 - 4, 6 - seed * 9, seed * 5 - 2), seed = seed })
		if at.Z < -0.2 then
			table.insert(s.front, { list = list, much = math.clamp(-at.Z / 1.2, 0.3, 1) })
		end
	end
	for _, d in view.built.model:GetDescendants() do
		if d:IsA("BasePart") and not taken[d] and d.Name ~= "Glory" then
			table.insert(s.rest, d)
		end
	end
	-- (Whatever it is, curled up in there, with its back to us: a shadow against the light and no more. It's the
	-- same for all of them, so it says nothing.)
	for _, x in { { V(1.15, 1.7, 0.4), V(0.05, -0.35, -1.16) }, { V(0.85, 0.8, 0.36), V(-0.18, 0.72, -1.14) }, { V(0.3, 0.9, 0.3), V(0.6, -0.5, -1.12) } } do
		local p = Kit.egg(view.built.model, "Stir", x[1] :: Vector3, root.CFrame * CF(x[2] :: Vector3), DARK, { shadow = false, fade = 1 })
		table.insert(s.stir, Rig.hang(root, p :: BasePart))
		table.insert(s.rest, p :: BasePart)
	end
	return s
end

-- Another light in it from now on.
function Shell.tint(s: Shell, light: Color3)
	s.from, s.light, s.turned = s.from:Lerp(s.light, math.min(1, s.turned)), light, 0
	for _, h in s.holes do
		h.lamp.Color = light
		Rays.tint(h.rays, light)
	end
end

-- The nearest pieces to a place on it come away.
local function loosen(s: Shell, at: Vector3, count: number, now: number)
	local list = {}
	for _, p in s.pieces do
		if not p.off then
			table.insert(list, p)
		end
	end
	local want = at.Unit
	table.sort(list, function(a, b)
		return a.at.Unit:Dot(want) > b.at.Unit:Dot(want)
	end)
	for k = 1, math.min(count, #list) do
		local p = list[k]
		-- (Past whoever's looking, to one side of them, and not all the same way.)
		p.off = now
		p.away = (V(p.at.X * 0.9 + (if k % 2 == 0 then -0.5 else 0.5), 0.35 + p.at.Y * 0.2, -2.6)).Unit
	end
end

-- Crack number `k`, of which the last is always the one across the middle. `wide`: how many pieces come off.
function Shell.crack(s: Shell, k: number, of: number, now: number, wide: number)
	local root = s.view.rig.root
	local which = if k == of then 3 else k
	local size, line = s.size, CRACKS[which]
	local born = now
	local function stroke(a: Vector3, b: Vector3, thick: number, k_: number)
		local at, long = (a + b) / 2, (b - a).Magnitude
		local face = CFrame.lookAt(at, at + V(at.X, 0, at.Z), b - a)
		for n, colour in { DARK, s.light } do
			-- (Dark at the edges and lit all down the middle: broken, not drawn on.)
			local w = if n == 1 then thick * 2.1 else thick
			local p = Kit.block(s.home, if n == 1 then "Split" else "Crack", V(w, long * 1.16 + w * 0.3, 0.12) * size, root.CFrame * CF(at * size) * face.Rotation * CF(0, 0, if n == 1 then 0.06 * size else 0), colour, { material = if n == 1 then nil else NEON, shadow = false, fade = 1 })
			Rig.hang(root, p)
			table.insert(s.lines, { p = p :: BasePart, at = at, born = born + k_ * 0.012 })
		end
	end
	local middle = (#line + 1) / 2
	for n = 1, #line - 1 do
		local a, b = line[n], line[n + 1]
		local near = 1 - math.abs(n + 0.5 - middle) / middle
		stroke(on(a[1], a[2]), on(b[1], b[2]), 0.05 + near * 0.12, math.abs(n + 0.5 - middle))
		-- (A few small ones off it.)
		if n % 2 == 0 then
			local way = if n % 4 == 0 then 1 else -1
			stroke(on(b[1], b[2]), on(b[1] + 0.24 * way, b[2] + 0.34), 0.045, 3 + n)
		end
	end
	local hole = HOLES[which]
	loosen(s, hole, wide, now)
	local rays = Rays.make(s.home, s.light)
	local aim = Kit.block(s.home, "Aim", V(0.2, 0.2, 0.2), root.CFrame, s.light, { fade = 1, shadow = false })
	local lamp = Instance.new("SpotLight")
	lamp.Color, lamp.Range, lamp.Angle, lamp.Brightness, lamp.Face = s.light, 60, 62, 0, Enum.NormalId.Front
	lamp.Parent = aim
	table.insert(s.holes, { at = hole.Unit * (out(hole.Y) - 0.3), rays = rays, born = now, lamp = lamp, aim = aim :: BasePart })
end

-- The eye, in the last hole. (It's looked through, so it's big: one of them is nearly as tall as you.)
function Shell.wake(s: Shell)
	local look = s.look
	if s.eye or not look then
		return
	end
	local root, size = s.view.rig.root, s.size
	local welds = {}
	local function put(name: string, wide: Vector3, z: number, colour: Color3, kit: Kit.Look?): BasePart
		local p = Kit.egg(s.home, name, wide * size, root.CFrame * CF((EYE + V(0, 0, z)) * size), colour, kit or { shadow = false }) :: BasePart
		welds[name] = Rig.hang(root, p)
		return p
	end
	s.eye = {
		face = put("Face", V(2.1, 1.75, 0.9), -1.16, look.fur:Lerp(DARK, 0.45)),
		ball = put("Ball", V(1.36, 0.05, 0.4), -1.5, look.iris, { material = NEON, shadow = false }),
		iris = put("Iris", V(1.02, 0.05, 0.3), -1.63, look.iris:Lerp(DARK, 0.42), { shadow = false }),
		pupil = put("Pupil", if look.slit then V(0.3, 0.05, 0.2) else V(0.66, 0.05, 0.2), -1.74, DARK, { shadow = false }),
		glint = put("Spark", V(0.2, 0.05, 0.1), -1.86, Palette.White, { material = NEON, shadow = false }),
		welds = welds,
		slit = look.slit,
	}
	for _, x in s.stir do
		local p = x.Part1
		if p then
			p.Transparency = 1
		end
	end
	-- (Nothing across it: that's all hole, there, and what goes round the cocoon is out of the way.)
	local round = {}
	for _, h in s.view.built.halos do
		table.insert(round, h.parts)
	end
	for _, o in s.view.built.orbit do
		table.insert(round, o.parts)
	end
	for _, list in round do
		local across = false
		for _, p in list do
			across = across or root.CFrame:PointToObjectSpace(p.CFrame.Position).Z < -size
		end
		if across then
			for _, p in list do
				p.Transparency = 1
			end
		end
	end
	for _, l in s.lines do
		local at = l.at - EYE
		if math.abs(at.X) < 1.05 and math.abs(at.Y) < 0.85 then
			l.born = math.huge
			l.p.Transparency = 1
		end
	end
end
-- `wide`: 0 shut, 1 open. `aside`: where it's looking, -1 to 1 (0: at you). `awe`: how far it's opened at the
-- sight of you, 0 to 1.
function Shell.stare(s: Shell, wide: number, aside: number, awe: number)
	local e = s.eye
	if not e then
		return
	end
	local size = s.size
	local high = math.max(0.03, wide)
	local function put(name: string, p: BasePart, size_: Vector3, x: number, y: number, z: number)
		p.Size = size_ * size
		e.welds[name].C0 = CF((EYE + V(x, y, z)) * size)
	end
	put("Ball", e.ball, V(1.36, 1.12 * high, 0.4), 0, 0, -1.5)
	put("Iris", e.iris, V(1.02, 1.0 * high, 0.3), aside * 0.16, 0, -1.63)
	put("Pupil", e.pupil, V(if e.slit then 0.26 + awe * 0.32 else 0.6 + awe * 0.12, 0.86 * high, 0.2), aside * 0.24, 0, -1.74)
	put("Spark", e.glint, V(0.22, 0.24 * high, 0.1), aside * 0.24 + 0.18, 0.22 * high, -1.86)
	local shown = if wide > 0.02 then 0 else 1
	e.iris.Transparency, e.pupil.Transparency, e.glint.Transparency = shown, shown, shown
end

-- Everything of it, for this frame, once it's as big as it was made for. `root`: where its middle is, facing whoever's looking. `beat`: a heartbeat,
-- 1 as it comes and dying away. `cracks`: how many there have been. `still`: it's holding its breath.
function Shell.step(s: Shell, root: CFrame, now: number, dt: number, beat: number, cracks: number, still: boolean, eye: Vector3)
	if s.gone then
		return
	end
	local view, size = s.view, s.size
	s.turned += dt * 5
	local light = s.from:Lerp(s.light, math.min(1, s.turned))
	view.built.core.Color = light
	view.built.light.Color = light
	local broken = s.broken
	if not s.full then
		s.full = true
		for _, w in s.stir do
			local p = w.Part1
			if p then
				p.Transparency = 0
			end
		end
	end
	if not broken then
		CocoonView.pose(view, root, now, 1)
		view.built.light.Brightness = 0.7 + cracks * 0.7 + beat * 2.2
	end
	-- (Seen through, at each beat, and more with every crack; in steps, so it costs nothing between them.)
	local seen = if broken then 0 else math.floor((beat * (0.34 + cracks * 0.05) + cracks * 0.03) * 12 + 0.5) / 12
	if seen ~= s.seen then
		s.seen = seen
		for _, f in s.front do
			for _, x in f.list do
				x.p.Transparency = x.fade + (1 - x.fade) * seen * f.much
			end
		end
	end
	for k, w in s.stir do
		local kick = if still then 0 else math.sin(now * (1.3 + k * 0.4) + k * 2) * 0.12
		local base = ({ V(0.05, -0.35, -1.16), V(-0.18, 0.72, -1.14), V(0.6, -0.5, -1.12) })[k]
		w.C0 = CF((base + V(kick, beat * 0.1 * k, 0)) * size) * A(0, 0, kick * 2 + (if k == 3 then 0.5 + beat * 0.7 else 0))
	end
	for _, p in s.pieces do
		local off = p.off
		if not off and broken then
			off = broken
		end
		if off then
			-- (Come away: out fast, slower, down, and over and over.)
			local t = now - off
			local far = if broken and not p.off then 30 * (1 - math.exp(-t * 3)) else 44 * (1 - math.exp(-t * 2.4))
			local at = p.at * size + p.away * far - V(0, 13 * t * t, 0)
			Rig.turn(view.rig, "facet" .. p.k, (if t < 1.05 then CF(at) else CF(0, -440, 0)) * A(p.spin.X * t, p.spin.Y * t, p.spin.Z * t) * CF(-p.at * size))
		else
			-- (It gives a little at every beat, where whatever's in there pushes; and never goes quite back.)
			local push = 0.02 + cracks * 0.035 + beat * (0.07 + 0.13 * (if math.floor(now * 1.1) % 3 == p.k % 3 then 1 else 0))
			Rig.turn(view.rig, "facet" .. p.k, CF(p.at.Unit * push * size))
		end
	end
	for _, l in s.lines do
		if l.p.Transparency == 1 and now >= l.born and not broken then
			l.p.Transparency = 0
		end
		if l.p.Name == "Crack" and not broken then
			l.p.Color = light:Lerp(Palette.White, 0.25 + beat * 0.5)
		end
	end
	for n, h in s.holes do
		local t = now - h.born
		local at = root * CF(h.at * size)
		local toward = eye - at.Position
		toward = if toward.Magnitude > 0.1 then toward.Unit else V(0, 0, 1)
		-- (Bursting out, and then what's left of it.)
		local long = (if broken then 0 elseif s.eye then 7 else 5 + 13 * math.exp(-t * 3.2) + beat * 2.5) * Effects.pop(math.clamp(t / 0.16, 0, 1))
		Rays.pose(h.rays, CFrame.lookAt(at.Position + toward * 0.6, at.Position + toward * 4), long, now * 0.3 + n, if s.eye then 0.86 elseif Effects.calm then 0.5 else 0.12)
		-- (And over the ground: from one side to the other, and then on you.)
		local swing = math.clamp(t / 0.5, 0, 1)
		local way = (1 - swing * swing * (3 - 2 * swing)) * (if n % 2 == 0 then 1.1 else -1.1)
		h.aim.CFrame = at * A(0, way, 0) * A(-0.42, 0, 0)
		h.lamp.Brightness = if broken then 0 else (2.4 + 5 * math.exp(-t * 4)) * (if Effects.calm then 0.5 else 1)
	end
	if broken and now - broken > 1.1 then
		Shell.clear(s)
	end
end

-- It bursts.
function Shell.burst(s: Shell, now: number)
	s.broken = now
	for _, p in s.rest do
		p.Transparency = 1
	end
	for _, l in s.lines do
		l.p.Transparency = 1
	end
	local e = s.eye
	if e then
		for _, p in { e.face, e.ball, e.iris, e.pupil, e.glint } do
			p.Transparency = 1
		end
	end
	for _, f in s.front do
		for _, x in f.list do
			x.p.Transparency = x.fade
		end
	end
	s.view.built.light.Enabled = false
	if s.view.glints then
		s.view.glints.Enabled = false
	end
end

function Shell.clear(s: Shell)
	if s.gone then
		return
	end
	s.gone = true
	s.view.built.model:Destroy()
	for _, l in s.lines do
		l.p:Destroy()
	end
	for _, h in s.holes do
		h.rays.part:Destroy()
		h.aim:Destroy()
	end
	local e = s.eye
	if e then
		for _, p in { e.face, e.ball, e.iris, e.pupil, e.glint } do
			p:Destroy()
		end
	end
end

return Shell
