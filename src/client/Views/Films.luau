--!strict
-- How each of the finer cocoons opens. A Legendary, a Mythic and a Celestial one open where they lie,
-- each in a light of its own: gold petals, a heartbeat and embers, the stars coming out. The three over
-- them have a stage to themselves, far under the island with a painted sky behind it: a lock in the dark,
-- a drop of still water, and a sunrise. Controllers/Reveal says when, and has the camera and the card.
-- Everything here is worked out from how long it's been going, so a press can skip to any of it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local CocoonView = require(script.Parent.CocoonView)
local PetView = require(script.Parent.PetView)
local Rig = require(script.Parent.Rig)

local Films = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT: Kit.Look = { material = Enum.Material.Neon, shadow = false }

-- A part, and how it was before any of this touched it.
type Paint = { p: BasePart, colour: Color3, fade: number, shine: number, size: Vector3, lit: boolean }
-- Something small in the air: where it starts, how fast it falls (or rises), when.
type Mote = { p: BasePart, at: Vector3, fall: number, sway: number, seed: number, born: number, life: number, size: Vector3 }
type Sky = { top: Color3, middle: Color3, low: Color3, floor: Color3 }

export type Set = {
	feet: CFrame, -- where the pet will stand: it looks along -X, at the camera
	egg: CFrame, -- the middle of the cocoon, facing the camera
	home: Folder,
	cocoon: CocoonView.View,
	pet: PetView.View,
	glow: Color3,
	shell: { Paint },
	skin: { Paint }, -- the pet's
	motes: { Mote },
	sky: UIGradient?,
	floor: BasePart?,
	things: { [string]: any }, -- whatever else this one made
}
export type Film = {
	away: boolean, -- on the stage under the island
	veil: Color3, -- what the screen goes to on the way there and back
	burst: number, -- when it's open
	flash: number, -- how bright that is, 0 to 1
	tint: Color3?, -- the light in the world meanwhile, for one that opens where it lies
	deep: number?, -- and how dark
	build: (s: Set) -> (),
	-- What happens once, and when: said in order.
	cues: { { at: number, act: (s: Set) -> () } },
	move: (s: Set, t: number, now: number) -> (), -- until it's open
	open: (s: Set) -> (), -- the moment it is
	after: (s: Set, t: number, now: number) -> CFrame, -- `t` since then. Where the pet is
	-- Where the camera is: how far round, how far off, how high, and how high it looks.
	eye: ((t: number) -> (number, number, number, number))?,
}

Films.DEEP = 160 -- how far under the nest the stage is (near enough that the base above stays filled)

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
local function part(t: number, from: number, to: number): number
	return ease((t - from) / (to - from))
end

local function paints(model: Instance): { Paint }
	local list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(list, { p = d :: BasePart, colour = d.Color, fade = d.Transparency, shine = d.Reflectance, size = d.Size, lit = d.Material == Enum.Material.Neon })
		end
	end
	return list
end
-- Everything that doesn't shine by itself, towards the dark: 0 is `night`, 1 is as it was.
local function dim(list: { Paint }, much: number, night: Color3)
	for _, x in list do
		if not x.lit then
			x.p.Color = night:Lerp(x.colour, much)
			x.p.Reflectance = x.shine * much
		end
	end
end
local function vanish(x: Paint, much: number)
	x.p.Transparency = x.fade + (1 - x.fade) * much
end

-- The stage: a wall of sky a long way behind, painted, so no light falls on it; and a floor, that does
-- have the light of whatever stands on it.
local function scene(s: Set, sky: Sky)
	local wall = Kit.block(s.home, "Sky", V(1, 90, 240), s.feet * CF(36, 34, 0), sky.low, { shadow = false })
	s.floor = Kit.block(s.home, "Floor", V(110, 1, 240), s.feet * CF(-19, -0.5, 0), sky.floor, { shadow = false })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Left
	g.LightInfluence = 0
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 4
	g.Parent = wall
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Palette.White
	f.Size = UDim2.fromScale(1, 1)
	f.Parent = g
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Parent = f
	s.sky = shade
end
local function light(s: Set, a: Sky, b: Sky, much: number)
	if s.sky then
		s.sky.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, a.top:Lerp(b.top, much)),
			ColorSequenceKeypoint.new(0.36, a.top:Lerp(b.top, much)),
			ColorSequenceKeypoint.new(0.72, a.middle:Lerp(b.middle, much)),
			ColorSequenceKeypoint.new(0.88, a.low:Lerp(b.low, much)),
			ColorSequenceKeypoint.new(1, a.floor:Lerp(b.floor, much)),
		})
	end
	if s.floor then
		s.floor.Color = a.floor:Lerp(b.floor, much)
	end
end
-- A pool of light on the floor, in steps.
local function pool(s: Set, colour: Color3): { Paint }
	local list = {}
	for k = 1, 4 do
		local p = Kit.cylinder(s.home, "Pool", 4 + k * k * 1.3, 0.04, s.feet * CF(0, 0.12 - k * 0.02, 0), colour, { material = Enum.Material.Neon, shadow = false, fade = 0.885 + k * 0.022 })
		table.insert(list, { p = p :: BasePart, colour = colour, fade = p.Transparency, shine = 0, size = p.Size, lit = true })
	end
	return list
end

-- Small things in the air, `count` of them (a third of that for whoever has asked for calm).
local function motes(s: Set, name: string, count: number, about: { size: Vector3, colours: { Color3 }, look: Kit.Look, wide: number, from: number, to: number, fall: number, sway: number, born: number, over: number, life: number })
	for k = 1, if Effects.calm then math.ceil(count / 3) else count do
		local size = about.size * (0.75 + 0.5 * math.random())
		local round, far = k * 2.4, about.wide * (0.35 + 0.65 * math.random())
		local p = Kit.egg(s.home, name, size, CF(0, -440, 0), about.colours[(k - 1) % #about.colours + 1], about.look)
		table.insert(s.motes, {
			p = p :: BasePart,
			at = V(math.cos(round) * far, about.from + (about.to - about.from) * math.random(), math.sin(round) * far),
			fall = about.fall * (0.8 + 0.4 * math.random()),
			sway = about.sway,
			seed = k * 1.7,
			born = about.born + about.over * k / count,
			life = about.life,
			size = size,
		})
	end
end
local function drift(s: Set, t: number)
	for _, m in s.motes do
		local x = t - m.born
		if x < 0 or x > m.life then
			m.p.CFrame = CF(0, -440, 0)
			continue
		end
		local high = m.at.Y - m.fall * x
		if m.fall > 0 then
			high = math.max(high, 0.1) -- (it lies where it lands)
		end
		local loose = if m.fall > 0 and high <= 0.1 then 0 else 1
		local at = V(m.at.X + math.sin(x * 1.5 + m.seed) * m.sway, high, m.at.Z + math.cos(x * 1.2 + m.seed) * m.sway)
		m.p.CFrame = s.feet * CF(at) * A(loose * math.sin(x * 1.9 + m.seed) * 0.9 + (1 - loose) * math.pi / 2, m.seed + x * 0.6 * loose, loose * math.cos(x * 1.4 + m.seed) * 0.7)
		m.p.Size = m.size * math.max(0.03, math.min(1, x * 4, (m.life - x) * 2))
	end
end

-- Falling, and one small bounce: how far down it is after `t`, and how much of the way over.
local function tumble(t: number, far: number): (number, number)
	local down = math.sqrt(far / 26)
	if t < down then
		return 26 * t * t, t / down
	end
	local hop = (t - down) / 0.22
	return far - (if hop < 1 then math.sin(hop * math.pi) * 0.3 else 0), 1
end

-- Down from a jump and settled, as every pet has always come out.
local function hopping(s: Set, t: number): CFrame
	local hop = math.clamp(t / 0.6, 0, 1)
	return s.feet * CF(0, math.sin(hop * math.pi) * 3.2, 0) * A(0, math.pi / 2 + (1 - hop) ^ 2 * math.pi * 2, 0)
end
-- Down slowly from where the cocoon was, hardly weighing anything.
local function floating(s: Set, t: number, from: number, long: number): CFrame
	local down = 1 - (1 - math.clamp(t / long, 0, 1)) ^ 3
	return s.feet * CF(0, from * (1 - down), 0) * A(0, math.pi / 2 + (1 - down) * 0.7, 0)
end
local function rest(s: Set)
	CocoonView.pose(s.cocoon, s.feet * CF(0, -240, 0), 0, 0)
end
-- The shell off in all directions, and gone.
local function burst(s: Set, t: number, now: number)
	CocoonView.crack(s.cocoon, 0.3 + math.min(1, t / 0.45) * 7)
	if t < 0.4 then
		CocoonView.pose(s.cocoon, s.egg, now, 3)
	else
		rest(s)
	end
end
-- Rocking, harder with every crack: `cracks` of them so far, out of `of`.
local function rocking(s: Set, now: number, cracks: number, of: number)
	local rock = (0.03 + cracks * 0.05) * math.sin(now * (24 + cracks * 8))
	CocoonView.crack(s.cocoon, 0.03 + cracks * (0.27 / of) + math.sin(now * 20) * 0.015)
	CocoonView.pose(s.cocoon, s.egg * A(rock, now * 0.5, rock * 0.8), now, 1.5 + cracks * 1.6)
end
local function crack(s: Set, k: number)
	s.things.cracks = k
	Sounds.play("crack", { pitch = 0.9 + k * 0.1 })
	Effects.sparkle(s.egg.Position, s.glow, 7 * k, 12 + k * 4, 0.6)
	Effects.shake(0.12 * k)
	Effects.ring(s.egg.Position - V(0, 2.4, 0), s.glow, 8 + k * 4, 0.5)
end
local function crackAt(at: number, k: number, also: ((s: Set) -> ())?): { at: number, act: (s: Set) -> () }
	return {
		at = at,
		act = function(s)
			crack(s, k)
			if also then
				also(s)
			end
		end,
	}
end

local NOTES = { 1, 1.122, 1.26, 1.498, 1.682, 2, 2.245, 2.52 } -- a scale with no wrong notes in it
local function note(k: number, volume: number)
	Sounds.play("ding", { pitch = 0.7 * NOTES[(k - 1) % #NOTES + 1], volume = volume })
end

Films.list = {} :: { [string]: Film }

-- Gold: every crack a note higher, and then petals coming down.
Films.list.Legendary = {
	away = false,
	veil = Palette.White,
	burst = 2.7,
	flash = 1,
	tint = rgb(255, 232, 186),
	deep = 0.8,
	build = function(s)
		motes(s, "Petal", 26, { size = V(0.5, 0.74, 0.1), colours = { Palette.Gold, rgb(255, 226, 150), s.glow }, look = { shine = 0.15, shadow = false }, wide = 6, from = 7, to = 12, fall = 2.7, sway = 0.7, born = 2.75, over = 0.9, life = 6 })
	end,
	cues = {
		crackAt(0.8, 1, function()
			note(1, 0.5)
		end),
		crackAt(1.45, 2, function()
			note(3, 0.55)
		end),
		crackAt(1.95, 3, function()
			note(4, 0.6)
		end),
		crackAt(2.35, 4, function()
			note(6, 0.65)
		end),
	},
	move = function(s, t, now)
		rocking(s, now, s.things.cracks or 0, 4)
		drift(s, t)
	end,
	open = function(s)
		Effects.column(s.egg.Position - V(0, 3, 0), s.glow, 1.2)
	end,
	after = function(s, t, now)
		burst(s, t, now)
		drift(s, t + 2.7)
		return hopping(s, t)
	end,
}

-- Fire: a heart beating inside it, faster and faster, embers going up, and a ring of flame.
Films.list.Mythic = {
	away = false,
	veil = Palette.White,
	burst = 3.2,
	flash = 0.8,
	tint = rgb(255, 176, 150),
	deep = 1.5,
	build = function(s)
		motes(s, "Ember", 34, { size = V(0.24, 0.24, 0.24), colours = { rgb(255, 140, 54), rgb(255, 84, 44), rgb(255, 206, 110) }, look = LIT, wide = 5, from = -1, to = 1, fall = -3.4, sway = 0.5, born = 0.5, over = 4.4, life = 2.6 })
		s.things.beats = { 0.5, 1.2, 1.8, 2.25, 2.6, 2.85, 3.05 }
	end,
	cues = {
		{ at = 0.5, act = function()
			Sounds.play("beat", { volume = 0.9 })
		end },
		crackAt(1.2, 1, function()
			Sounds.play("beat", { volume = 1 })
		end),
		crackAt(1.8, 2, function()
			Sounds.play("beat", { volume = 1.1 })
		end),
		crackAt(2.25, 3, function()
			Sounds.play("beat", { volume = 1.2, pitch = 1.05 })
		end),
		crackAt(2.6, 4, function()
			Sounds.play("beat", { volume = 1.3, pitch = 1.12 })
		end),
		crackAt(2.85, 5, nil),
	},
	move = function(s, t, now)
		-- (It swells with every beat, and hardly rocks.)
		local thump = 0
		for _, at in s.things.beats do
			local x = t - at
			thump = math.max(thump, if x >= 0 then math.max(0, 1 - x / 0.34) else 0)
		end
		local cracks = s.things.cracks or 0
		CocoonView.crack(s.cocoon, 0.03 + cracks * 0.05 + thump * 0.13)
		CocoonView.pose(s.cocoon, s.egg * CF(0, thump * 0.12, 0) * A(0, now * 0.3, math.sin(now * 30) * 0.012 * cracks), now, 1 + cracks * 0.8 + thump * 4)
		drift(s, t)
	end,
	open = function(s)
		Sounds.play("landBoom", { volume = 0.7 })
		local foot = s.feet.Position + V(0, 0.3, 0)
		Effects.ring(foot, rgb(255, 96, 40), 40, 0.9)
		Effects.ring(foot, rgb(255, 196, 96), 26, 0.7)
	end,
	after = function(s, t, now)
		burst(s, t, now)
		drift(s, t + 3.2)
		return hopping(s, t)
	end,
}

-- Night: the stars come out round it one by one; when it opens they fall, and the pet comes down as if it
-- weighed nothing.
Films.list.Celestial = {
	away = false,
	veil = Palette.White,
	burst = 3.4,
	flash = 0.8,
	tint = rgb(176, 188, 255),
	deep = 2,
	build = function(s)
		local stars = {}
		for k = 1, if Effects.calm then 10 else 24 do
			local round, high = k * 2.4, ((k * 0.755) % 1) * 9 - 1
			local size = if k % 4 == 0 then 0.42 else 0.24
			-- (Four points: two thin lights across each other.)
			local at = s.feet * CF(math.cos(round) * (4.4 + k % 3), high, math.sin(round) * (4.8 + k % 4))
			for n = 0, 1 do
				table.insert(stars, { k = k, at = at, turn = n * math.pi / 2, size = size, p = Kit.egg(s.home, "Star", V(size * 0.3, size * 2.4, size * 0.3), CF(0, -440, 0), if k % 3 == 0 then s.glow else Palette.White, LIT) })
			end
		end
		s.things.stars = stars
	end,
	cues = {
		{ at = 0.5, act = function()
			Sounds.play("bloomWake", { volume = 0.7 })
		end },
		crackAt(1.0, 1, function()
			note(6, 0.4)
		end),
		crackAt(1.7, 2, function()
			note(5, 0.45)
		end),
		crackAt(2.3, 3, function()
			note(7, 0.5)
		end),
		crackAt(2.85, 4, function()
			note(8, 0.55)
		end),
	},
	move = function(s, t, now)
		local cracks = s.things.cracks or 0
		-- (It lifts, and turns, instead of rocking.)
		local up = part(t, 0.4, 3.3)
		CocoonView.crack(s.cocoon, 0.03 + cracks * 0.07 + math.sin(now * 3) * 0.02)
		CocoonView.pose(s.cocoon, s.egg * CF(0, up * 0.9, 0) * A(math.sin(now * 1.4) * 0.06, now * (0.4 + up), math.sin(now * 1.1) * 0.06), now, 1.2 + cracks * 1.2)
		for _, x in s.things.stars do
			local on = math.clamp((t - 0.4 - x.k * 0.1) * 5, 0, 1)
			local wink = (0.8 + 0.2 * math.sin(now * 3 + x.k)) * on
			x.p.Size = V(x.size * 0.3, x.size * 2.4, x.size * 0.3) * math.max(0.03, wink)
			x.p.CFrame = x.at * A(x.turn, 0, 0)
		end
	end,
	open = function(s)
		Effects.dome(s.egg.Position, s.glow, 30, 0.8)
	end,
	after = function(s, t, now)
		burst(s, t, now)
		for _, x in s.things.stars do
			-- (One after another, slantwise, and out before they land.)
			local down = math.max(0, t - 0.1 - x.k * 0.045)
			local gone = math.clamp(down / 0.8, 0, 1)
			x.p.CFrame = if gone < 1 then x.at * CF(0, -9 * down * down, down * 5) * A(x.turn, 0, 0) else CF(0, -440, 0)
			x.p.Size = V(x.size * 0.3, x.size * (2.4 + gone * 4), x.size * 0.3) * math.max(0.03, 1 - gone * gone)
		end
		return floating(s, t, 3, 1.7)
	end,
}

-- A lock in the dark. The light goes out, and there's only the keyhole. The latches fall one by one, the
-- chain drops, the shackle springs. The keyhole goes out. Two eyes open. Then the light comes up.
local BLACK = rgb(5, 4, 9)
local HIDING: Sky = { top = rgb(5, 4, 10), middle = rgb(9, 7, 17), low = rgb(17, 12, 31), floor = rgb(10, 8, 19) }
local FOUND: Sky = { top = rgb(36, 22, 74), middle = rgb(74, 44, 140), low = rgb(142, 92, 220), floor = rgb(50, 32, 98) }
local LATCHES = { 1.2, 1.75, 2.2, 2.5 }
Films.list.Secret = {
	away = true,
	veil = Color3.new(0, 0, 0),
	burst = 5.2,
	flash = 0,
	build = function(s)
		scene(s, HIDING)
		s.things.pool = pool(s, s.glow)
		local eyes = {}
		for _, side in { -1, 1 } do
			local at = s.feet * CF(-2.9, 3.5, side * 0.78) * A(side * math.rad(20), 0, 0)
			table.insert(eyes, { at = at, p = Kit.egg(s.home, "Eyes", V(0.12, 0.62, 1.12), at, s.glow, LIT), look = Kit.egg(s.home, "Eyes", V(0.12, 0.5, 0.2), at, BLACK, { shadow = false }) })
		end
		s.things.eyes = eyes
		s.things.keys = {}
		for _, x in s.shell do
			if x.lit then
				table.insert(s.things.keys, x)
			end
		end
	end,
	cues = {
		{ at = 0.05, act = function()
			Sounds.play("gateShut", { pitch = 1.3, volume = 0.7 })
		end },
		{ at = 0.75, act = function()
			Sounds.play("beat")
		end },
		{ at = 1.2, act = function()
			Sounds.play("guardOff", { pitch = 0.9 })
		end },
		{ at = 1.75, act = function()
			Sounds.play("guardOff", { pitch = 1 })
		end },
		{ at = 2.2, act = function()
			Sounds.play("guardOff", { pitch = 1.1 })
			Sounds.play("beat")
		end },
		{ at = 2.5, act = function()
			Sounds.play("guardOff", { pitch = 1.22 })
		end },
		{ at = 2.8, act = function()
			Sounds.play("trap", { pitch = 0.8 })
			Sounds.play("guard", { pitch = 0.9, volume = 0.6 })
		end },
		{ at = 3.3, act = function()
			Sounds.play("beat", { volume = 0.8 })
		end },
		{ at = 3.95, act = function()
			Sounds.play("beat", { volume = 1.1, pitch = 0.9 })
		end },
	},
	move = function(s, t, now)
		local rig = s.cocoon.rig
		-- (Just enough light to make out that there's something there.)
		local seen = 0.16 + 0.2 * part(t, 1.1, 2.8)
		local key = 1 - part(t, 3.2, 3.5)
		dim(s.shell, seen * key, BLACK)
		for _, x in s.things.keys do
			x.p.Color = BLACK:Lerp(x.colour, key * (0.86 + 0.14 * math.sin(now * 2.6)))
		end
		light(s, HIDING, FOUND, 0.05 * part(t, 1.1, 2.8) * key)
		for _, x in s.things.pool do
			vanish(x, 1 - 0.35 * key)
		end
		CocoonView.crack(s.cocoon, 0.02 + 0.05 * part(t, 2.8, 3.1))
		CocoonView.pose(s.cocoon, s.egg, now, 0.7 * key)
		-- (After it's been posed: that has it knocking, and here the pieces come off for good.)
		for k, at in LATCHES do
			local x = t - at
			if x > 0 then
				local down, over = tumble(x, 1.85)
				Rig.turn(rig, "Latch" .. k, CF(0, -down, -0.3 - over * 0.9) * A(over * math.pi / 2, 0, 0))
			else
				local shiver = math.max(0, 1 + x / 0.3) * math.sin(now * 60) * 0.06
				Rig.turn(rig, "Latch" .. k, A(shiver, 0, 0))
			end
		end
		local slack = math.max(0, t - 2.5)
		Rig.turn(rig, "Chain", CF(0, -math.min(4.4, 13 * slack * slack), 0) * A(0, slack * 0.8, 0))
		local spring = part(t, 2.78, 2.88)
		Rig.turn(rig, "Shackle", CF(0, spring * 0.7, 0) * A(0, part(t, 2.88, 3.2) * -0.9, 0))
		-- The eyes: open slowly, look one way and the other, then straight at you; and shut.
		local wide = part(t, 3.75, 4.05) * (1 - part(t, 4.42, 4.5) + part(t, 4.52, 4.62)) * (1 - part(t, 5.05, 5.18))
		local aside = part(t, 4.1, 4.2) * 0.3 - part(t, 4.3, 4.4) * 0.6 + part(t, 4.52, 4.56) * 0.3
		for _, e in s.things.eyes do
			local high = math.max(0.02, 0.62 * wide)
			local there = if wide > 0.03 then e.at else CF(0, -440, 0)
			e.p.CFrame, e.p.Size = there, V(0.12, high, 1.12)
			e.look.CFrame, e.look.Size = there * CF(-0.05, 0, aside), V(0.12, high * 0.86, 0.22)
		end
	end,
	open = function(s)
		for _, e in s.things.eyes do
			e.p:Destroy()
			e.look:Destroy()
		end
		for _, x in s.things.keys do
			x.p.Color = x.colour
		end
	end,
	after = function(s, t, now)
		local up = part(t, 0, 0.7)
		light(s, HIDING, FOUND, up)
		for _, x in s.things.pool do
			vanish(x, 1 - up)
		end
		-- (The shell just goes: the light's what matters.)
		CocoonView.crack(s.cocoon, 0.3 + math.min(1, t / 0.5) * 3)
		if t < 0.5 then
			CocoonView.pose(s.cocoon, s.egg, now, 2 * (1 - t / 0.5))
			dim(s.shell, 0.3 + 0.5 * up, BLACK)
			for _, x in s.shell do
				vanish(x, part(t, 0.02, 0.42))
			end
		else
			rest(s)
		end
		if t < 1.4 then
			dim(s.skin, up, BLACK)
		end
		-- (Two steps forward, out of the dark.)
		local walk = math.clamp(t / 1, 0, 1)
		return s.feet * CF(2.6 * (1 - ease(walk)), math.abs(math.sin(walk * math.pi * 2)) * 0.35 * (1 - walk), 0) * A(0, math.pi / 2, 0)
	end,
	eye = function(t)
		-- (Close to the keyhole; back, as things begin to fall.)
		local back = part(t, 0.9, 3.4)
		return 6 - back * 2 + part(t, 5.2, 9) * -8, 6.6 + back * 2.6 + part(t, 5.2, 6.2) * 0.8, 5.7 + part(t, 1, 5.4) * 1.5, 5.4 - part(t, 4.9, 5.9) * 1.9
	end,
}

-- A drop of still water. It drips, three times; then the shell lets go, and hangs in the air in drops
-- round the lights that were inside it. Nothing moves. Then it all falls at once.
local DEEP: Sky = { top = rgb(6, 26, 50), middle = rgb(12, 60, 88), low = rgb(74, 160, 176), floor = rgb(16, 72, 96) }
local CLEAR: Sky = { top = rgb(16, 74, 116), middle = rgb(48, 148, 172), low = rgb(176, 238, 232), floor = rgb(46, 138, 156) }
local DRIPS = { 0.95, 1.5, 1.95 }
local FALL = 4.55
local function ripple(s: Set, at: Vector3, across: number, long: number, born: number)
	table.insert(s.things.ripples, { at = at, across = across, long = long, born = born, p = Kit.ring(s.home, "Ripple", 1, 0.06, 0.05, CF(0, -440, 0), { s.glow }, if across > 6 then 30 else 16, { material = Enum.Material.Neon, shadow = false, fade = 0.3 }) })
end
-- (Rings of light going out over the water, each thinner as it goes.)
local function ripples(s: Set, t: number)
	for _, r in s.things.ripples do
		local x = (t - r.born) / r.long
		local on = x >= 0 and x < 1
		local across = 0.6 + r.across * (1 - (1 - math.clamp(x, 0, 1)) ^ 2)
		local n = #r.p
		for k, bar in r.p do
			local a = (k - 1) / n * math.pi * 2
			if on then
				bar.Size = V(across * math.pi / n * 1.06, 0.05, 0.07)
				bar.CFrame = s.feet * CF(r.at) * A(0, a, 0) * CF(0, 0, -across / 2)
				bar.Transparency = 0.25 + 0.75 * x
			else
				bar.CFrame = CF(0, -440, 0)
			end
		end
	end
end
Films.list.Ethereal = {
	away = true,
	veil = rgb(10, 44, 72),
	burst = 5.1,
	flash = 0.3,
	build = function(s)
		scene(s, DEEP)
		for _, x in pool(s, s.glow) do
			vanish(x, 0.45)
		end
		-- (One drop for every pane of the shell.)
		local drops = {}
		local root = s.cocoon.rig.root.CFrame
		for k, f in s.cocoon.built.facets do
			local from = root:PointToObjectSpace(f.parts[1].CFrame.Position)
			local flat = V(from.X, 0, from.Z)
			local out = if flat.Magnitude > 0.05 then flat.Unit else V(0, 0, 1)
			local size = 0.6 + (k * 0.618 % 1) * 0.5
			table.insert(drops, {
				k = k,
				from = from,
				to = out * (2.5 + (k * 0.38 % 1) * 1.9) + V(0, from.Y * 1.5 + 0.5, 0),
				size = size,
				ball = Kit.ball(s.home, "Drop", size, CF(0, -440, 0), Palette.Rarity.Ethereal.wraps[1], { shine = 0.18, shadow = false, fade = 0.2 }),
				glint = Kit.ball(s.home, "Glint", size * 0.24, CF(0, -440, 0), Palette.White, LIT),
			})
		end
		s.things.drops = drops
		s.things.bead = Kit.egg(s.home, "Drop", V(0.4, 0.6, 0.4), CF(0, -440, 0), Palette.Rarity.Ethereal.wraps[1], { shine = 0.18, shadow = false, fade = 0.15 })
		s.things.ripples = {}
		s.things.lands = {}
		-- (The panes, and everything else of it that's water: all but its heart and the lights.)
		local pane: { [BasePart]: number } = {}
		for k, f in s.cocoon.built.facets do
			for _, p in f.parts do
				pane[p] = k
			end
		end
		s.things.pane = pane
	end,
	cues = {
		{ at = 0.1, act = function()
			Sounds.play("bloomWake", { pitch = 0.8, volume = 0.6 })
		end },
		{ at = DRIPS[1] + 0.42, act = function()
			note(6, 0.35)
		end },
		{ at = DRIPS[2] + 0.42, act = function()
			note(4, 0.35)
		end },
		{ at = DRIPS[3] + 0.42, act = function()
			note(5, 0.35)
		end },
		{ at = 2.35, act = function()
			Sounds.play("heal", { pitch = 0.75, volume = 0.5 })
		end },
		{ at = FALL + 0.38, act = function()
			Sounds.play("thaw", { pitch = 0.85 })
			note(8, 0.4)
		end },
	},
	move = function(s, t, now)
		light(s, DEEP, CLEAR, 0.4 * part(t, 2.2, 4.4))
		local lift = 0.7 * part(t, 0.4, 2)
		local egg = s.egg * CF(0, lift, 0) * A(0, now * 0.12, 0)
		CocoonView.pose(s.cocoon, egg, now, 0.8 + part(t, 2.4, 4) * 1.4)
		for _, x in s.shell do
			if not x.lit then
				local k = s.things.pane[x.p]
				vanish(x, if k then part(t, 2.2 + k * 0.035, 2.8 + k * 0.035) else part(t, 2.5, 3.4))
			elseif x.p.Name == "Glint" then
				vanish(x, part(t, 2.2, 2.6))
			end
		end
		-- The three drips.
		local bead: BasePart = s.things.bead
		bead.CFrame = CF(0, -440, 0)
		for k, at in DRIPS do
			local x = t - at
			if x > 0 and x < 0.42 then
				bead.CFrame = s.feet * CF(-3.1, 6.6 - 6.5 * (x / 0.42) ^ 2, (k - 2) * 1.5)
			elseif x >= 0.42 and not s.things.lands[k] then
				s.things.lands[k] = true
				ripple(s, V(-3.1, 0.1, (k - 2) * 1.5), 9, 2.4, at + 0.42)
			end
		end
		for _, d in s.things.drops do
			local on = part(t, 2.2 + d.k * 0.035, 2.9 + d.k * 0.035)
			local fall = math.max(0, t - FALL - (d.k * 0.618 % 1) * 0.12)
			local out = part(t, 2.3 + d.k * 0.035, 3.9)
			local at = (egg * CF(d.from:Lerp(d.to, out))).Position + V(0, math.sin(now * 1.1 + d.k) * 0.08 * out - 20 * fall * fall, 0)
			local floor = s.feet.Position.Y
			if at.Y <= floor + 0.1 and not s.things.lands[d.k + 10] then
				s.things.lands[d.k + 10] = true
				if d.k % 3 == 1 then
					ripple(s, s.feet:PointToObjectSpace(V(at.X, floor + 0.1, at.Z)), 5, 1.3, t)
				end
			end
			local there = on > 0.02 and at.Y > floor
			d.ball.Size = V(d.size, d.size, d.size) * math.max(0.05, on)
			d.ball.CFrame = if there then CF(at) else CF(0, -440, 0)
			d.glint.Size = V(1, 1, 1) * d.size * 0.24 * math.max(0.05, on)
			d.glint.CFrame = if there then CF(at) * s.feet.Rotation * CF(-d.size * 0.4, d.size * 0.2, -d.size * 0.16) else CF(0, -440, 0)
		end
		ripples(s, t)
	end,
	open = function(s)
		s.things.bead:Destroy()
		for _, d in s.things.drops do
			d.ball:Destroy()
			d.glint:Destroy()
		end
		table.clear(s.things.drops)
		for _, x in s.shell do
			if not x.lit then
				vanish(x, 1)
			end
		end
		-- (One wide ring, where it all came down.)
		ripple(s, V(0, 0.1, 0), 30, 2.6, 5.1)
		ripple(s, V(0, 0.1, 0), 20, 3.4, 5.4)
	end,
	after = function(s, t, now)
		light(s, DEEP, CLEAR, 0.4 + 0.6 * part(t, 0, 1.2))
		-- (The lights that were in it go out as it comes down.)
		if t < 0.5 then
			for _, x in s.shell do
				if x.lit then
					vanish(x, part(t, 0, 0.45))
				end
			end
			CocoonView.pose(s.cocoon, s.egg * CF(0, 0.7, 0), now, 2 * (1 - t / 0.5))
		else
			rest(s)
		end
		ripples(s, t + 5.1)
		return floating(s, t, 2.4, 2.2)
	end,
	eye = function(t)
		return 14 - t * 2.4, 10.4 - part(t, 0.4, 5) * 0.6, 6.4 + part(t, 2, 6) * 1, 5.7 - part(t, 4.8, 6) * 2.2
	end,
}
-- Sunrise. It stands against the night; the sky warms, the sun comes up behind it, and its rays open one
-- after another, each a note higher. The wings unfold. And afterwards, feathers.
local NIGHT: Sky = { top = rgb(20, 22, 62), middle = rgb(52, 44, 104), low = rgb(122, 82, 128), floor = rgb(58, 46, 92) }
local DAWN: Sky = { top = rgb(66, 100, 186), middle = rgb(206, 122, 142), low = rgb(250, 180, 100), floor = rgb(170, 108, 116) }
local SHADE = rgb(40, 34, 78)
local RAYS = 1.5 -- when the first opens
local EACH = 0.3
-- (How far up the sun is, 0 to 1, and how warm the clouds are.)
local function sunrise(s: Set, day: number)
	for k, p in s.things.suns do
		p.CFrame = s.feet * CF(33 - k * 0.3, -12 + day * 17, 0)
	end
	for k, p in s.things.clouds do
		p.Color = rgb(78, 60, 110):Lerp(if k % 2 == 0 then rgb(255, 206, 160) else rgb(246, 180, 150), day)
	end
end
Films.list.Blessed = {
	away = true,
	veil = rgb(24, 24, 66),
	burst = 5.2,
	flash = 0.6,
	build = function(s)
		scene(s, NIGHT)
		s.things.pool = pool(s, s.glow)
		local suns = {}
		for k, about in { { 17, 0 }, { 23, 0.72 }, { 32, 0.86 } } do
			table.insert(suns, Kit.cylinder(s.home, "Dawn", about[1], 0.1, CF(0, -440, 0), if k == 1 then rgb(255, 214, 124) else rgb(255, 190, 104), { material = Enum.Material.Neon, shadow = false, fade = about[2] }))
		end
		s.things.suns = suns
		-- (A bank of cloud along the foot of the sky.)
		local clouds = {}
		for k = 1, 14 do
			local side = if k % 2 == 0 then 1 else -1
			local wide = 15 + (k * 0.618 % 1) * 12
			table.insert(clouds, Kit.egg(s.home, "Cloud", V(6, wide * 0.36, wide), s.feet * CF(27 + k % 3 * 1.5, -0.4, side * (6 + k * 4.6)), Palette.White, { shadow = false }))
		end
		s.things.clouds = clouds
		-- The rays, in the order they open: from the foot, up both sides at once, and the top one last.
		local rays, sun = {}, {}
		local all: { [BasePart]: Paint } = {}
		for _, x in s.shell do
			all[x.p] = x
		end
		for _, h in s.cocoon.built.halos do
			local k = 0
			for _, p in h.parts do
				sun[p] = true
				if p.Name == "Ray" then
					if not (p.Material == Enum.Material.Neon) then
						k += 1
					end
					local turn = k / 16 -- (of the way round from the foot: 0 and 1 are both the foot of it)
					local step = math.floor(math.abs(((turn + 0.5) % 1) - 0.5) * 16 + 0.5)
					table.insert(rays, { x = all[p], step = step })
				end
			end
		end
		s.things.rays, s.things.sun = rays, sun
		s.things.stood = if s.cocoon.halos[1] then s.cocoon.halos[1].base else CF()
		motes(s, "Feather", 18, { size = V(0.34, 1.15, 0.07), colours = { Palette.White, rgb(255, 246, 224) }, look = { shadow = false }, wide = 7, from = 8, to = 13, fall = 1.7, sway = 1.1, born = 5.3, over = 1.6, life = 9 })
	end,
	cues = {
		{ at = 0.3, act = function()
			Sounds.play("bloomWake", { volume = 0.6 })
		end },
		{ at = 4.05, act = function()
			Sounds.play("bloomLit", { volume = 0.7 })
		end },
	},
	move = function(s, t, now)
		local day = part(t, 0.7, 4.8)
		light(s, NIGHT, DAWN, day)
		dim(s.shell, 0.25 + 0.75 * part(t, 1.4, 4.6), SHADE)
		sunrise(s, day)
		for _, x in s.things.pool do
			vanish(x, 1 - day)
		end
		CocoonView.crack(s.cocoon, 0.02 + 0.3 * part(t, 4.5, 5.2))
		for _, h in s.cocoon.halos do
			-- (The ring of it comes up over the shell as the sun does.)
			h.base = CF(0, 0.95 * day, 0) * s.things.stood
		end
		CocoonView.pose(s.cocoon, s.egg * CF(0, 0.5 * day, 0), 0, 0.5 + day * 2)
		for _, r in s.things.rays do
			local on = part(t, RAYS + r.step * EACH - 0.02, RAYS + r.step * EACH + 0.4)
			r.x.p.Size = r.x.size * V(1, 1, 1.25) * math.max(0.02, on)
		end
		local open = part(t, 4, 5) + math.sin(now * 2) * 0.03
		Rig.turn(s.cocoon.rig, "WingL", A(0, open * 0.75, 0) * A(0, 0, -open * 0.35))
		Rig.turn(s.cocoon.rig, "WingR", A(0, -open * 0.75, 0) * A(0, 0, open * 0.35))
	end,
	open = function(s)
		for _, r in s.things.rays do
			r.x.p.Size = r.x.size * V(1, 1, 1.25)
		end
		dim(s.shell, 1, SHADE)
	end,
	after = function(s, t, now)
		light(s, NIGHT, DAWN, 1)
		sunrise(s, 1)
		-- (The shell goes; the ring that stood behind it stays a moment longer, behind the pet.)
		CocoonView.crack(s.cocoon, 0.3 + math.min(1, t / 0.5) * 5)
		CocoonView.pose(s.cocoon, s.egg * CF(0, 0.5, 0), now, math.max(0.6, 3 - t * 3))
		if t < 2 then
			for _, x in s.shell do
				vanish(x, if s.things.sun[x.p] then part(t, 1, 1.8) else part(t, 0.05, 0.5))
			end
			if s.cocoon.glints then
				s.cocoon.glints.Enabled = false
			end
		end
		drift(s, t + 5.2)
		return floating(s, t, 1.6, 1.4)
	end,
	eye = function(t)
		return -10 + part(t, 0.4, 5.2) * 10 - part(t, 5.2, 10) * 7, 10.6 - part(t, 0.4, 5) * 0.6, 4.4 + part(t, 0.6, 5.6) * 2.4, 6 - part(t, 4.8, 6.2) * 2.5
	end,
}
for k = 0, 8 do
	table.insert(Films.list.Blessed.cues, k + 2, {
		at = RAYS + k * EACH,
		act = function()
			note(k + 1, 0.4 + k * 0.03)
		end,
	})
end
-- Sets one up. `feet`: where the pet will stand (looking along its -X).
function Films.make(rarity: string, feet: CFrame, home: Instance, cocoon: CocoonView.View, pet: PetView.View): Set?
	local film = Films.list[rarity]
	if not film then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "Film"
	local s: Set = {
		feet = feet,
		egg = feet * CF(0, 2.5, 0) * A(0, math.pi / 2, 0),
		home = folder,
		cocoon = cocoon,
		pet = pet,
		glow = Palette.Rarity[rarity].glow,
		shell = paints(cocoon.built.model),
		skin = paints(pet.model),
		motes = {},
		things = {},
	}
	film.build(s)
	folder.Parent = home
	return s
end

return Films
