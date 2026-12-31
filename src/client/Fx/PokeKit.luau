--!strict
-- What the owner's pokes are made with (Config.Shows.Pokes): what each has to work with while it's on, and a few
-- things they share. There are three files of them in Fx/Poke; client/Views/PokeView runs them. A poke is
-- drawn from how long ago it was set off and its number (seed), round the middle of wherever this player is. It
-- makes everything it needs at the start, in its own folder, and that's thrown away when it's over.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)

local PokeKit = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon

-- Somebody in the same place as this player. `fighting`: in the battle, not only watching it.
export type Person = { model: Model, root: BasePart, id: string, me: boolean, bot: boolean, fighting: boolean }
export type Stage = {
	f: Folder, -- where it all goes
	C: Vector3, -- the middle of the place, on the ground
	wide: number, -- from there to the edge
	home: boolean, -- on the island...
	battle: boolean, -- ...or where nothing may be in the way of a fight
	low: number, -- how high the sea is, or the clouds
	at: Vector3, -- where this player stood as it began, on the ground
	way: Vector3, -- and which way they were looking, level: what's far off comes up there (clear of the elevator)
	front: Vector3, -- where one big thing goes: before their eyes on the island, or over the middle of a battle
	random: Random,
	seed: number,
	seconds: number, -- how long it's on (Config)
	colour: Color3,
	calm: boolean, -- this player has asked for less of everything
	people: () -> { Person },
	owner: () -> Person?, -- whose it is, if they're here
	me: () -> BasePart?,
	-- Does something once, so far into it.
	when: (t: number, fn: () -> ()) -> (),
	-- Where a part goes this time. (They're all moved together.)
	put: (p: BasePart, cf: CFrame) -> (),
	-- How far down all the lights are, until it's said again: 0 to 1.
	dark: (much: number) -> (),
	-- (These are the poke's own to give, if it needs them.) How everybody stands, just after their own animations
	-- have had their say; and what's to be put right when it's over, or cut short.
	poses: ((now: number, t: number) -> ())?,
	done: (() -> ())?,
}
export type Draw = (t: number, dt: number) -> ()
export type Poke = (s: Stage) -> Draw

-- This player's thrown straight up, so fast. (Set by Controllers/Home: only on the island, and only when they've
-- nothing else on.)
PokeKit.onThrow = function(_up: number) end
PokeKit.SKY = 118 -- (how fast that is for "sky high": they float down from it)

function PokeKit.smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- In at the start of `long` seconds and out at the end of them: 0 to 1.
function PokeKit.fade(t: number, long: number, come: number, go: number): number
	return math.clamp(math.min(t / come, (long - t) / go), 0, 1)
end
-- Somewhere on the ground, `turn` round from the middle.
function PokeKit.out(s: Stage, turn: number, far: number): Vector3
	return s.C + V(math.sin(turn) * far, 0, math.cos(turn) * far)
end
-- Where they were looking, so far from the middle of the place: out at sea, down in the clouds.
function PokeKit.beyond(s: Stage, far: number): Vector3
	local gap = s.at - s.C
	local along = gap:Dot(s.way)
	local spot = s.at + s.way * (math.sqrt(math.max(0, along * along + far * far - gap:Dot(gap))) - along)
	return V(spot.X, s.low, spot.Z)
end
-- How far round from the middle `way` is.
function PokeKit.turn(way: Vector3): number
	return math.atan2(way.X, way.Z)
end

-- A great hoop that's used over and over: say where, how wide, how thick and how faint each time.
export type Hoop = (cf: CFrame, across: number, thick: number, high: number, fade: number) -> ()
function PokeKit.hoop(s: Stage, name: string, colour: Color3, bars: number): Hoop
	local parts: { Part } = {}
	for _ = 1, bars do
		table.insert(parts, Kit.block(s.f, name, V(1, 1, 1), CF(0, -440, 0), colour, { material = NEON, fade = 1, shadow = false }))
	end
	return function(cf, across, thick, high, fade)
		local long = math.pi * across / bars * 1.1
		for k, p in parts do
			p.Transparency = fade
			if fade < 1 then
				p.Size = V(long, high, thick)
				s.put(p, cf * A(0, k / bars * math.pi * 2, 0) * CF(0, 0, across / 2))
			end
		end
	end
end

-- Bits thrown up from `from`, tumbling, that fall back to the ground and are gone there.
type Bit = { p: Part, from: Vector3, v: Vector3, spin: Vector3, size: Vector3, late: number, down: number }
export type Bits = { list: { Bit }, gravity: number }
function PokeKit.bits(gravity: number): Bits
	return { list = {}, gravity = gravity }
end
function PokeKit.throw(b: Bits, p: Part, from: Vector3, v: Vector3, spin: number, random: Random, late: number, drop: number?)
	local down = (v.Y + math.sqrt(v.Y * v.Y + 2 * b.gravity * (drop or 0.5))) / b.gravity
	p.Transparency = 1
	table.insert(b.list, { p = p, from = from, v = v, spin = V(random:NextNumber(-spin, spin), random:NextNumber(-spin, spin), random:NextNumber(-spin, spin)), size = p.Size, late = late, down = down })
end
function PokeKit.fly(s: Stage, b: Bits, t: number)
	for _, x in b.list do
		local k = t - x.late
		local here = k >= 0 and k < x.down
		x.p.Transparency = if here then 0 else 1
		if here then
			s.put(x.p, CF(x.from + x.v * k - V(0, b.gravity * k * k / 2, 0)) * A(x.spin.X * k, x.spin.Y * k, x.spin.Z * k))
		end
	end
end

return PokeKit
