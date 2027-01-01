--!strict
-- What the realms a cocoon flies through are made with (Views/Ride): a column of scenery `high` studs tall that
-- it goes up the middle of, and the sky behind all of it. A realm is built once, out of sight, a few parts a
-- frame, and stands still while the cocoon and whoever's watching fly past it: only what turns or sways is moved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Mood = require(script.Parent.Mood)
local Rig = require(script.Parent.Rig)

local RealmKit = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local Neon = Enum.Material.Neon

RealmKit.LIT = { material = Neon, shadow = false } :: Kit.Look
RealmKit.SOFT = { shadow = false } :: Kit.Look
RealmKit.BLACK = rgb(10, 8, 16)

-- Something that turns about its own middle, or sways: one root, and everything else hung from it.
type Turner = { root: BasePart, at: CFrame, spin: Vector3, sway: Vector3, rate: number, seed: number, rise: number, with: number }
export type Scene = {
	home: Folder,
	base: CFrame, -- the foot of the column: +Y up it, and whoever's looking is towards -Z
	high: number,
	random: Random,
	turners: { Turner },
	things: { [string]: any }, -- whatever a realm of its own needs to find again
	at: Vector3, -- where the cocoon is, this frame (from `base`)
	falling: boolean, -- it's on its way down
}

-- How a cocoon looks while it's in there.
export type Skin = { wrap: Color3, edge: Color3, glow: Color3, material: Enum.Material? }
-- The sky: three colours down the screen, something round in it, and stars. (Where that is: across and down the
-- screen, 0 to 1. `size`: of the screen's height.)
export type Sky = { top: Color3, mid: Color3, low: Color3, disc: { colour: Color3, size: number, x: number, y: number, ring: Color3? }?, stars: number?, bands: { Color3 }? }
export type Shot = "side" | "under" | "over" | "front"
export type Realm = {
	name: string, -- on the screen, in capitals
	sky: Sky,
	light: Mood.Light,
	skin: Skin,
	lines: Color3, -- what rushes past, and the light it climbs on
	shot: Shot,
	long: number?, -- times as long as usual
	build: (s: Scene) -> (),
	-- Each frame, if it has anything to move by itself. `t`: 0 to 1 through it.
	step: ((s: Scene, t: number, now: number) -> ())?,
	-- Where the cocoon is instead of straight up the middle; and where whoever's looking is, and what at (all from `base`).
	path: ((s: Scene, t: number, now: number) -> CFrame)?,
	view: ((s: Scene, t: number, now: number, cocoon: Vector3) -> (Vector3, Vector3))?,
	fall: ((s: Scene, t: number, now: number, cocoon: Vector3) -> (Vector3, Vector3))?, -- and the same on the way down
	sound: { name: string, pitch: number?, volume: number? }?,
}

local BASE: Mood.Light = { time = 12, bright = 2.2, ambient = rgb(120, 118, 130), outdoor = rgb(140, 138, 150), top = rgb(255, 255, 255), exposure = 0.05, air = 0, haze = 0, airColour = rgb(200, 210, 230), airFade = rgb(120, 130, 160), tint = rgb(255, 255, 255), contrast = 0.16, bloom = 0.55 }
-- The light in there: what's different from a clear noon.
function RealmKit.light(ambient: Color3, top: Color3?, over: { [string]: any }?): Mood.Light
	local new: any = table.clone(BASE)
	new.ambient, new.outdoor = ambient, ambient:Lerp(Color3.new(1, 1, 1), 0.08)
	new.top = top or new.top
	for name, x in over or ({} :: { [string]: any }) do
		new[name] = x
	end
	return new
end

-- A place `far` from the middle and `y` up, facing it. `turn`: degrees round, 0 straight behind the cocoon, 90 to
-- the right of whoever's looking, 180 behind them.
function RealmKit.at(s: Scene, turn: number, far: number, y: number): CFrame
	local a = math.rad(turn)
	local out = V(-math.sin(a) * far, y, math.cos(a) * far)
	return s.base * CFrame.lookAt(out, V(0, y, 0))
end
-- `count` places all round it, evenly and a bit out of line: fn(where, k). `from`, `to`: degrees round; never in
-- between whoever's looking and the cocoon unless it's asked for.
function RealmKit.around(s: Scene, count: number, from: number, to: number, near: number, far: number, fn: (cf: CFrame, k: number) -> ())
	for k = 1, count do
		local x = (k - 0.5) / count
		-- (Up it in order, round it in leaps: no two neighbours are side by side.)
		local round = (k * 0.618034) % 1
		fn(RealmKit.at(s, from + (to - from) * round + s.random:NextNumber(-6, 6), s.random:NextNumber(near, far), s.high * (x + s.random:NextNumber(-0.3, 0.3) / count)), k)
	end
end

-- Hangs everything that `build` makes from a middle, and has it turn (`spin`: radians a second about each axis)
-- or sway (`sway`: radians either way, `rate` times a second). `with`: how much of the climb it goes up too, 0 to 1:
-- what's enormous and a long way off hardly seems to move.
function RealmKit.turning(s: Scene, at: CFrame, about: { spin: Vector3?, sway: Vector3?, rate: number?, rise: number?, with: number? }, build: (on: Model, at: CFrame) -> ()): BasePart
	local m = Kit.model(s.home, "Turner")
	local root = Kit.block(m, "Middle", V(0.2, 0.2, 0.2), at, RealmKit.BLACK, { fade = 1, shadow = false })
	build(m, at)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			Rig.hang(root, d)
		end
	end
	table.insert(s.turners, { root = root :: BasePart, at = at, spin = about.spin or Vector3.zero, sway = about.sway or Vector3.zero, rate = about.rate or 0.5, rise = about.rise or 0, with = about.with or 0, seed = #s.turners * 1.7 })
	return root
end
-- The same, for a realm that says for itself where its middle is (change `at` in what's handed back).
function RealmKit.group(s: Scene, at: CFrame, build: (on: Model, at: CFrame) -> ()): Turner
	RealmKit.turning(s, s.base * at, {}, build)
	return s.turners[#s.turners]
end
-- How high the middle of something enormous is, if it's to stay in the picture: some of the way up with the cocoon.
function RealmKit.beside(s: Scene, pace: number): number
	return 30 + s.high / 2 * (1 - pace) + s.at.Y * pace
end
-- How far through it anybody's ever been: what has opened stays open, for the way down.
function RealmKit.furthest(s: Scene, t: number): number
	s.things.most = math.max(s.things.most or 0, t)
	return s.things.most
end
function RealmKit.ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
function RealmKit.step(s: Scene, now: number)
	for _, x in s.turners do
		local w = math.sin(now * x.rate * math.pi * 2 + x.seed)
		x.root.CFrame = (s.base * CF(0, s.at.Y * x.with, 0) * s.base:Inverse()) * x.at * CF(0, w * x.rise, 0) * A(x.spin.X * now + x.sway.X * w, x.spin.Y * now + x.sway.Y * w, x.spin.Z * now + x.sway.Z * w)
	end
end

-- A bar from one place to another (both from `base`), `wide` as it's seen and `deep` the other way.
function RealmKit.rod(s: Scene, on: Instance, a: Vector3, b: Vector3, wide: number, deep: number, colour: Color3, look: Kit.Look?): Part
	local along = (b - a).Unit
	return Kit.block(on, "Rod", V(wide, deep, (b - a).Magnitude), s.base * CFrame.lookAt((a + b) / 2, b, if math.abs(along.Z) > 0.9 then V(0, 1, 0) else V(0, 0, 1)), colour, look or RealmKit.LIT)
end
-- A flat round plate, facing along `cf`'s look.
function RealmKit.plate(on: Instance, cf: CFrame, across: number, thick: number, colour: Color3, look: Kit.Look?): Part
	return Kit.cylinder(on, "Plate", across, thick, cf * A(math.pi / 2, 0, 0), colour, look or RealmKit.LIT)
end

-- Light standing on `cf` with nothing holding it up: brightest along its foot, and fading away to nothing. One
-- part that isn't seen, painted on the side that whoever's looking is on. `colours` and `fades` go up it.
function RealmKit.veil(on: Instance, cf: CFrame, wide: number, high: number, colours: { Color3 }, fades: { number }): Part
	local p = Kit.block(on, "Veil", V(wide, high, 0.2), cf * CF(0, high / 2, 0), colours[1], { fade = 1, shadow = false })
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Paint"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(50, 200)
	gui.LightInfluence = 0
	gui.MaxDistance = 2000
	local light = Instance.new("Frame")
	light.Name = "Light"
	light.Size = UDim2.fromScale(1, 1)
	light.BorderSizePixel = 0
	light.BackgroundColor3 = Color3.new(1, 1, 1)
	local shade = Instance.new("UIGradient")
	shade.Rotation = -90
	local c, f = {}, {}
	for k, x in colours do
		c[k] = ColorSequenceKeypoint.new((k - 1) / (#colours - 1), x)
	end
	for k, x in fades do
		f[k] = NumberSequenceKeypoint.new((k - 1) / (#fades - 1), x)
	end
	shade.Color, shade.Transparency = ColorSequence.new(c), NumberSequence.new(f)
	shade.Parent = light
	light.Parent = gui
	gui.Parent = p
	return p
end

-- A spike standing on `cf`, its point `long` up. (`thin`: one blade of it, for far away; otherwise two, crossed.)
function RealmKit.spike(on: Instance, cf: CFrame, wide: number, long: number, colour: Color3, look: Kit.Look?, thin: boolean?)
	local l = look or RealmKit.SOFT
	for n = 0, if thin then 0 else 1 do
		for side = 0, 1 do
			Kit.wedge(on, "Spike", V(wide * 0.62, long, wide / 2), cf * A(0, n * math.pi / 2 + side * math.pi, 0) * CF(0, long / 2, wide / 4), if side == 0 then colour else colour:Lerp(RealmKit.BLACK, 0.16), l)
		end
	end
end
-- A crystal: a spike each way from the middle.
function RealmKit.crystal(on: Instance, cf: CFrame, wide: number, long: number, colour: Color3, look: Kit.Look?)
	RealmKit.spike(on, cf, wide, long * 0.68, colour, look, true)
	RealmKit.spike(on, cf * A(math.pi, 0, 0), wide, long * 0.32, colour:Lerp(Color3.new(1, 1, 1), 0.2), look, true)
end
-- A ring to fly through or look at, facing along `cf`'s look. (Lying on its back it's Kit.ring.)
function RealmKit.hoop(on: Instance, cf: CFrame, across: number, thick: number, deep: number, colours: { Color3 }, bars: number, look: Kit.Look?): { Part }
	return Kit.ring(on, "Hoop", across, thick, deep, cf * A(math.pi / 2, 0, 0), colours, bars, look or RealmKit.LIT)
end
-- A cog: a ring with teeth, facing along `cf`'s look.
function RealmKit.cog(on: Instance, cf: CFrame, across: number, thick: number, colour: Color3, teeth: number, look: Kit.Look?)
	RealmKit.hoop(on, cf, across, thick, thick * 0.8, { colour }, teeth, look or RealmKit.SOFT)
	for k = 1, teeth do
		local a = (k - 0.5) / teeth * math.pi * 2
		Kit.block(on, "Tooth", V(across * 0.09, thick * 1.1, thick * 0.9), cf * A(0, 0, a) * CF(0, across / 2 + thick * 0.8, 0), colour, look or RealmKit.SOFT)
	end
end
-- An arm that tapers and curls, from `cf` along its up. `bend`: radians from one piece to the next.
function RealmKit.arm(on: Instance, cf: CFrame, wide: number, long: number, bend: number, pieces: number, colour: Color3, tip: Color3, look: Kit.Look?)
	local at = cf
	for k = 1, pieces do
		local x = (k - 1) / math.max(1, pieces - 1)
		local w, l = wide * (1 - x * 0.8), long / pieces
		Kit.egg(on, "Arm", V(w, l * 1.7, w), at * CF(0, l / 2, 0), colour:Lerp(tip, x), look or RealmKit.SOFT)
		at = at * CF(0, l, 0) * A(bend * (0.5 + x), 0, 0)
	end
end
-- A cloud, or a puff of anything: a few balls together.
function RealmKit.puff(on: Instance, cf: CFrame, wide: number, colour: Color3, look: Kit.Look?)
	for k, x in { { 0, 0, 0, 1 }, { -0.62, -0.1, 0.1, 0.7 }, { 0.64, -0.12, -0.05, 0.74 }, { 0.24, 0.3, 0.12, 0.66 } } do
		Kit.egg(on, "Puff", V(wide * x[4], wide * x[4] * 0.66, wide * x[4]), cf * CF(x[1] * wide, x[2] * wide, x[3] * wide), if k % 2 == 1 then colour else colour:Lerp(RealmKit.BLACK, 0.06), look or RealmKit.SOFT)
	end
end
-- A planet: a ball with a bright edge behind it; and with a ring, if it's given the colour of one.
function RealmKit.planet(on: Instance, cf: CFrame, across: number, colour: Color3, glow: Color3, ring: Color3?)
	Kit.ball(on, "Planet", across, cf, colour, RealmKit.SOFT)
	Kit.ball(on, "Glow", across * 1.1, cf * CF(0, 0, across * 0.16), glow, { material = Neon, shadow = false, fade = 0.35 })
	if ring then
		Kit.ring(on, "Belt", across * 1.9, across * 0.24, across * 0.02, cf * A(0.5, 0, 0.3), { ring }, 24, { shadow = false, fade = 0.15 })
	end
end

-- A bar of it from one place to another. (`round`: a long thin egg, like something grown or something shining.)
function RealmKit.bar(on: Instance, a: Vector3, b: Vector3, wide: number, colour: Color3, look: Kit.Look?, round: boolean?): Part
	local cf = CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.99 then V(1, 0, 0) else V(0, 1, 0))
	local size = V(wide, wide, (b - a).Magnitude)
	return if round then Kit.egg(on, "Bar", size, cf, colour, look or RealmKit.LIT) else Kit.block(on, "Bar", size, cf, colour, look or RealmKit.LIT)
end
-- A flat round plate, facing along `cf`'s look. One a little smaller in front of it makes it a ring, and as clean a
-- one as there is: two parts instead of thirty.
function RealmKit.disc(on: Instance, cf: CFrame, across: number, colour: Color3, look: Kit.Look?, deep: number?): Part
	return Kit.cylinder(on, "Disc", across, deep or 1, cf * A(math.pi / 2, 0, 0), colour, look or RealmKit.LIT)
end
-- A planet with stripes: eggs inside one another, each a little wider and a good deal flatter than the last, so that
-- it comes out of it only round the middle. `to`: how far from the middle each stripe goes, in degrees, widest first.
function RealmKit.striped(on: Instance, cf: CFrame, across: number, pole: Color3, stripes: { { colour: Color3, to: number } }, look: Kit.Look?)
	Kit.egg(on, "Planet", V(across, across, across), cf, pole, look or RealmKit.SOFT)
	local wide, flat = 1, 1
	for _, x in stripes do
		-- (As far out as the last one is, just there.)
		local a = math.rad(x.to)
		local c, n = math.cos(a) ^ 2, math.sin(a) ^ 2
		local out = c / wide ^ 2 + n / flat ^ 2
		wide *= 1.007
		flat = math.sqrt(n / (out - c / wide ^ 2))
		Kit.egg(on, "Stripe", V(across * wide, across * flat, across * wide), cf, x.colour, look or RealmKit.SOFT)
	end
end

return RealmKit
