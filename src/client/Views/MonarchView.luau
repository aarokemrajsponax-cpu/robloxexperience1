--!strict
-- Vespera and her moths, on this screen: where the server says she is, moving the way she moves.
-- She never walks: she hovers, and her wings, gown, hair and hands each keep their own time. Every
-- attack has a pose of its own, held while its warning is on the floor, so it can be read from her
-- as well as from the ground.
--
-- (All of it is worked out here, joint by joint: nothing is uploaded, so nothing can fail to load.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Domain = require(ReplicatedStorage.Shared.Domain)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Monarch = require(ReplicatedStorage.Shared.Models.Monarch)
local Rig = require(script.Parent.Rig)
local Shaft = require(script.Parent.Shaft)

local MonarchView = {}

local A = CFrame.Angles
local HOVER = 0.9

-- How she's holding herself. Arms: `f` forward and up, `o` out to the side, `b` the elbow. Wings:
-- `fold` back (minus is spread wide and forward), `lift` tips up. `lean` is forward.
type Pose = { [string]: number }
local PARTS = { "lean", "roll", "turn", "rise", "rf", "ro", "rb", "lf", "lo", "lb", "fold", "lift", "nod", "tilt", "face", "flare", "beat", "speed", "feel" }
MonarchView.PARTS = PARTS

local IDLE: Pose = { rf = 0.55, ro = 0.3, rb = 0.75, lf = 0.12, lo = 0.55, lb = 0.35, fold = 0.28, lift = 0.04, beat = 0.26, speed = 1.9 }

local function pose(with: Pose): Pose
	local p: Pose = {}
	for _, name in PARTS do
		p[name] = with[name] or 0
	end
	return p
end
-- What an attack looks like, moment by moment: { how far through the warning (1 is when it lands), pose }.
type Key = { t: number, pose: Pose }
local function keys(list: { { any } }): { Key }
	local out: { Key } = {}
	for _, k in list do
		table.insert(out, { t = k[1], pose = pose(k[2]) })
	end
	return out
end

local WIDE: Pose = { rf = 0.3, ro = 1.5, rb = 0.2, lf = 0.3, lo = 1.5, lb = 0.2, fold = -0.12, lift = 0.16, beat = 0.1, speed = 3, lean = -0.16, nod = 0.2 }
local ACTS: { [string]: { Key } } = {
	-- Coming in: folded up tight in her own wings, high over the floor. They open one after the other.
	-- (All of it in the film: Controllers/Court.)
	Enter = keys({
		{ 0, { rf = 2.0, ro = -0.35, rb = 1.5, lf = 2.0, lo = -0.35, lb = 1.5, fold = 1.25, lift = -0.1, nod = -0.5, rise = 34, turn = 7.5, beat = 0.02, speed = 1 } },
		{ 0.32, { rf = 2.0, ro = -0.35, rb = 1.5, lf = 2.0, lo = -0.35, lb = 1.5, fold = 1.2, lift = -0.1, nod = -0.5, rise = 7, turn = 0.6, beat = 0.02, speed = 1 } },
		{ 0.45, { rf = 1.6, ro = 0.2, rb = 1.2, lf = 1.6, lo = 0.2, lb = 1.2, fold = 1.0, nod = -0.35, rise = 4, beat = 0.02, speed = 1, lean = 0.12 } },
		{ 0.53, { rf = 0.5, ro = 1.75, rb = 0.1, lf = 0.5, lo = 1.75, lb = 0.1, fold = -0.3, lift = 0.3, nod = 0.35, rise = 4.6, beat = 0.04, speed = 5, lean = -0.24, flare = 0.3, feel = 0.3 } },
		{ 0.76, { rf = 0.5, ro = 1.6, rb = 0.2, lf = 0.5, lo = 1.6, lb = 0.2, fold = -0.15, lift = 0.2, nod = 0.2, rise = 2, beat = 0.1, speed = 3, lean = -0.14, flare = 0.2 } },
		{ 1, { rf = 0.55, ro = 0.3, rb = 0.75, lf = 0.12, lo = 0.55, lb = 0.35, fold = 0.28, beat = 0.26, speed = 1.9 } },
	}),
	-- One arm drawn right back, then all the way round.
	Slash = keys({
		{ 0.25, { rf = 0.6, ro = 2.0, rb = 0.6, lf = 0.9, lo = 0.2, lb = 0.9, turn = -0.7, fold = 0.5, lean = -0.1, beat = 0.05, speed = 2 } },
		{ 0.85, { rf = 0.7, ro = 2.25, rb = 0.8, lf = 1.0, lo = 0.1, lb = 1.0, turn = -0.95, fold = 0.7, lean = -0.14, beat = 0.05, speed = 2 } },
		{ 1, { rf = 1.5, ro = 0.9, rb = 0.1, lf = 0.2, lo = 1.0, lb = 0.2, turn = 2.4, fold = -0.2, lean = 0.2, flare = 0.35, beat = 0.05, speed = 2 } },
		{ 1.2, { rf = 1.4, ro = -0.3, rb = 0.4, lf = 0.1, lo = 1.0, lb = 0.2, turn = 6.28, fold = 0, lean = 0.12, flare = 0.2, beat = 0.05, speed = 2 } },
	}),
	-- Both palms up, letting them fall.
	Petals = keys({
		{ 0.2, { rf = 2.2, ro = 0.5, rb = 0.6, lf = 2.2, lo = 0.5, lb = 0.6, fold = 0.1, lift = 0.1, nod = 0.35, rise = 0.6, beat = 0.24, speed = 5 } },
		{ 0.6, { rf = 2.6, ro = 0.7, rb = 0.3, lf = 2.6, lo = 0.7, lb = 0.3, fold = 0, lift = 0.16, nod = 0.42, rise = 1, beat = 0.24, speed = 5 } },
		{ 1, { rf = 1.3, ro = 1.1, rb = 0.1, lf = 1.3, lo = 1.1, lb = 0.1, fold = 0.2, nod = -0.1, rise = 0.2, beat = 0.24, speed = 4 } },
	}),
	-- Wings right back, then one beat with everything behind it.
	Gust = keys({
		{ 0.3, { rf = -0.5, ro = 0.7, rb = 0.5, lf = -0.5, lo = 0.7, lb = 0.5, fold = 1.05, lift = 0.1, lean = -0.24, nod = 0.24, rise = 0.6, beat = 0, speed = 1 } },
		{ 0.88, { rf = -0.7, ro = 0.8, rb = 0.6, lf = -0.7, lo = 0.8, lb = 0.6, fold = 1.3, lift = 0.16, lean = -0.32, nod = 0.3, rise = 0.9, beat = 0, speed = 1 } },
		{ 1, { rf = 1.55, ro = 0.5, rb = 0.05, lf = 1.55, lo = 0.5, lb = 0.05, fold = -0.75, lean = 0.4, nod = -0.2, flare = 0.4, beat = 0, speed = 1 } },
		{ 1.3, { rf = 1.3, ro = 0.5, rb = 0.2, lf = 1.3, lo = 0.5, lb = 0.2, fold = -0.4, lean = 0.26, nod = -0.2, flare = 0.2, beat = 0.05, speed = 2 } },
	}),
	-- Up, and down hard: the waves run out from where she lands.
	Ring = keys({
		{ 0.3, { rf = 2.7, ro = 0.4, rb = 0.5, lf = 2.7, lo = 0.4, lb = 0.5, rise = 3, fold = 0.5, lift = 0.3, nod = 0.2, beat = 0.1, speed = 6 } },
		{ 0.85, { rf = 2.9, ro = 0.3, rb = 0.3, lf = 2.9, lo = 0.3, lb = 0.3, rise = 4.6, fold = 0.35, lift = 0.36, nod = 0.24, beat = 0.1, speed = 6 } },
		{ 1, { rf = 0.5, ro = 0.8, rb = 0, lf = 0.5, lo = 0.8, lb = 0, rise = -0.5, fold = -0.1, lift = -0.16, lean = 0.2, nod = -0.4, flare = 0.45, beat = 0, speed = 1 } },
	}),
	-- A hand to her lips, and then to them.
	Brood = keys({
		{ 0.35, { rf = 1.5, ro = -0.25, rb = 1.6, lf = 0.3, lo = 0.9, lb = 0.4, tilt = 0.24, nod = -0.1, fold = 0.5, beat = 0.16, speed = 3 } },
		{ 1, { rf = 1.5, ro = 0.5, rb = 0.1, lf = 0.3, lo = 1.1, lb = 0.2, tilt = -0.1, nod = 0.1, fold = 0.1, lift = 0.1, beat = 0.2, speed = 6 } },
	}),
	-- Arms straight out, turning on the spot with the light.
	Beams = keys({
		{ 0.12, { rf = 0.1, ro = 1.57, rb = 0, lf = 0.1, lo = 1.57, lb = 0, rise = 1.4, nod = 0.2, fold = 0, lift = 0.1, beat = 0.05, speed = 3 } },
		{ 1, { rf = 0.1, ro = 1.57, rb = 0, lf = 0.1, lo = 1.57, lb = 0, rise = 1.4, nod = 0.2, fold = 0, lift = 0.1, beat = 0.05, speed = 3 } },
	}),
	-- One long finger.
	Mark = keys({
		{ 0.4, { rf = 1.6, ro = 0.15, rb = 0, lf = 0.9, lo = -0.1, lb = 1.5, tilt = 0.2, lean = 0.08, fold = 0.6, beat = 0.08, speed = 2 } },
		{ 1, { rf = 1.62, ro = 0.15, rb = 0, lf = 0.9, lo = -0.1, lb = 1.5, tilt = 0.26, lean = 0.1, fold = 0.6, beat = 0.08, speed = 2 } },
	}),
	-- Drawing something up out of the ground.
	Thorns = keys({
		{ 0.35, { rf = 0.7, ro = 0.3, rb = 0.2, lf = 0.7, lo = 0.3, lb = 0.2, lean = 0.34, nod = -0.3, fold = 0.7, beat = 0.06, speed = 2 } },
		{ 0.9, { rf = 0.8, ro = 0.4, rb = 0.4, lf = 0.8, lo = 0.4, lb = 0.4, lean = 0.36, nod = -0.3, fold = 0.8, beat = 0.06, speed = 2 } },
		{ 1, { rf = 2.3, ro = 0.6, rb = 0.7, lf = 2.3, lo = 0.6, lb = 0.7, lean = -0.2, nod = 0.3, fold = 0, lift = 0.2, beat = 0.1, speed = 4 } },
	}),
	-- Head down, hands back, wings swept: an arrow.
	Dive = keys({
		{ 0.35, { rf = -0.7, ro = 0.5, rb = 0.2, lf = -0.7, lo = 0.5, lb = 0.2, lean = -0.3, fold = 0.2, lift = 0.3, nod = 0.2, beat = 0.3, speed = 7 } },
		{ 0.9, { rf = -0.9, ro = 0.4, rb = 0.1, lf = -0.9, lo = 0.4, lb = 0.1, lean = 0.5, fold = 0.9, nod = 0.4, beat = 0.02, speed = 1 } },
		{ 1, { rf = -1.0, ro = 0.3, rb = 0, lf = -1.0, lo = 0.3, lb = 0, lean = 1.15, fold = 1.15, nod = 0.7, flare = -0.3, beat = 0.02, speed = 1 } },
		{ 1.35, { rf = 0.3, ro = 1.2, rb = 0.2, lf = 0.3, lo = 1.2, lb = 0.2, lean = -0.2, fold = -0.2, nod = 0, flare = 0.2, beat = 0.1, speed = 3 } },
	}),
	-- A hand held out for it, right back over her shoulder, and thrown.
	Light = keys({
		{ 0.14, { rf = 1.55, ro = 0.1, rb = 0.1, lf = 0.3, lo = 1.0, lb = 0.3, lean = 0.16, tilt = 0.14, fold = 0.35, beat = 0.06, speed = 2 } },
		{ 0.34, { rf = 2.9, ro = 0.35, rb = 0.45, lf = 1.35, lo = 0.25, lb = 0.2, lean = -0.24, nod = 0.3, turn = -0.4, fold = 0.6, rise = 1, beat = 0.05, speed = 2 } },
		{ 0.42, { rf = 1.35, ro = -0.05, rb = 0, lf = -0.5, lo = 0.9, lb = 0.3, lean = 0.36, nod = -0.1, turn = 0.3, fold = -0.25, flare = 0.3, rise = 0.6, beat = 0.05, speed = 2 } },
		{ 0.7, { rf = 1.3, ro = 0, rb = 0.1, lf = -0.3, lo = 0.8, lb = 0.3, lean = 0.2, turn = 0.15, fold = 0, flare = 0.1, beat = 0.1, speed = 2 } },
		{ 1, { rf = 0.9, ro = 0.5, rb = 0.4, lf = 0.2, lo = 0.7, lb = 0.3, lean = 0.1, tilt = 0.2, fold = 0.1, beat = 0.14, speed = 2.4 } },
	}),
	-- It came back: she turns, and strikes it away again with the back of her hand.
	Return = keys({
		{ 0.1, { rf = 1.2, ro = -0.5, rb = 1.2, lf = 0.4, lo = 1.1, lb = 0.2, turn = 0.8, lean = -0.1, fold = 0.5, beat = 0.05, speed = 3 } },
		{ 0.22, { rf = 1.5, ro = 1.7, rb = 0, lf = 0.2, lo = 0.6, lb = 0.6, turn = -0.7, lean = 0.2, fold = -0.2, flare = 0.4, beat = 0.05, speed = 3 } },
		{ 1, { rf = 0.9, ro = 1.0, rb = 0.4, lf = 0.2, lo = 0.6, lb = 0.4, turn = -0.1, lean = 0.08, fold = 0.1, beat = 0.14, speed = 2.4 } },
	}),
	-- Waited for by nobody: she shakes her wings out, and is ready.
	Wake = keys({
		{ 0, { rf = 1.8, ro = 0, rb = 1.3, lf = 1.8, lo = 0, lb = 1.3, fold = 1.1, nod = -0.4, rise = 4, beat = 0.02, speed = 2 } },
		{ 0.4, { rf = 0.5, ro = 1.75, rb = 0.1, lf = 0.5, lo = 1.75, lb = 0.1, fold = -0.3, lift = 0.3, nod = 0.35, rise = 2.6, beat = 0.04, speed = 5, lean = -0.24, flare = 0.3 } },
		{ 1, { rf = 0.55, ro = 0.3, rb = 0.75, lf = 0.12, lo = 0.55, lb = 0.35, fold = 0.28, beat = 0.26, speed = 1.9 } },
	}),
	-- High over everything, arms wide, slowly turning.
	Storm = keys({
		{ 0.1, WIDE },
		{ 0.5, { rf = 2.8, ro = 0.5, rb = 0.1, lf = 0.3, lo = 1.5, lb = 0.2, fold = -0.12, lift = 0.2, turn = 3.1, nod = 0.1, beat = 0.1, speed = 3 } },
		{ 1, { rf = 0.3, ro = 1.5, rb = 0.2, lf = 2.8, lo = 0.5, lb = 0.1, fold = -0.12, lift = 0.2, turn = 6.28, nod = 0.1, beat = 0.1, speed = 3 } },
	}),
	-- Wrapped in her wings, out of reach.
	Guard = keys({
		{ 0.05, { rf = 1.9, ro = -0.3, rb = 1.6, lf = 1.9, lo = -0.3, lb = 1.6, fold = -1.25, nod = -0.2, beat = 0.05, speed = 1.4 } },
		{ 1, { rf = 1.9, ro = -0.3, rb = 1.6, lf = 1.9, lo = -0.3, lb = 1.6, fold = -1.25, nod = -0.2, beat = 0.05, speed = 1.4 } },
	}),
	-- The moon held between her hands, over her head.
	Eclipse = keys({
		{ 0.06, { rf = 2.9, ro = 0.35, rb = 0.35, lf = 2.9, lo = 0.35, lb = 0.35, fold = -0.25, lift = 0.34, nod = 0.5, lean = -0.1, beat = 0.14, speed = 4 } },
		{ 1, { rf = 3.0, ro = 0.3, rb = 0.2, lf = 3.0, lo = 0.3, lb = 0.2, fold = -0.3, lift = 0.4, nod = 0.55, lean = -0.16, beat = 0.2, speed = 9 } },
	}),
	-- Changing: she curls in, and tears open.
	Rage = keys({
		{ 0.25, { rf = 1.8, ro = -0.2, rb = 1.8, lf = 1.8, lo = -0.2, lb = 1.8, fold = 1.2, nod = -0.6, lean = 0.3, rise = 1, beat = 0.02, speed = 1 } },
		{ 0.6, { rf = 1.9, ro = -0.2, rb = 1.9, lf = 1.9, lo = -0.2, lb = 1.9, fold = 1.3, nod = -0.7, lean = 0.36, rise = 3, beat = 0.05, speed = 12 } },
		{ 0.7, { rf = 0.4, ro = 1.8, rb = 0, lf = 0.4, lo = 1.8, lb = 0, fold = -0.35, lift = 0.34, nod = 0.6, lean = -0.34, rise = 4, flare = 0.5, beat = 0.08, speed = 10 } },
		{ 1, { rf = 0.4, ro = 1.5, rb = 0.2, lf = 0.4, lo = 1.5, lb = 0.2, fold = -0.1, lift = 0.2, nod = 0.2, lean = -0.1, rise = 1, flare = 0.2, beat = 0.16, speed = 4 } },
	}),
	-- Falling: struck, holding the hollow in her chest, and sinking with her wings coming down round her.
	Fall = keys({
		{ 0.08, { rf = 0.6, ro = 1.4, rb = 0.4, lf = 0.6, lo = 1.4, lb = 0.4, fold = 0.2, nod = 0.8, lean = -0.5, rise = 1.4, beat = 0.06, speed = 14 } },
		{ 0.35, { rf = 1.5, ro = -0.3, rb = 1.9, lf = 1.4, lo = -0.25, lb = 2.0, fold = 0.7, nod = -0.5, lean = 0.2, rise = 1.6, beat = 0.05, speed = 6 } },
		{ 0.7, { rf = 0.4, ro = 0.9, rb = 0.4, lf = 0.4, lo = 0.9, lb = 0.4, fold = 0.3, lift = -0.3, nod = 0.3, lean = -0.2, rise = 0.2, flare = 0.4, beat = 0.03, speed = 2 } },
		{ 1, { rf = 0.3, ro = 0.7, rb = 0.3, lf = 0.3, lo = 0.7, lb = 0.3, fold = 0.7, lift = -0.5, nod = -0.6, lean = 0.1, rise = -2.2, flare = 0.7, beat = 0.02, speed = 1 } },
	}),
	-- She has won, and she isn't surprised.
	Triumph = keys({
		{ 0.2, { rf = 0.5, ro = 1.5, rb = 0.3, lf = 0.5, lo = 1.5, lb = 0.3, fold = -0.2, lift = 0.24, nod = 0.4, lean = -0.2, rise = 3, beat = 0.14, speed = 2.4 } },
		{ 0.6, { rf = 1.6, ro = -0.2, rb = 1.6, lf = 0.3, lo = 1.1, lb = 0.2, fold = 0.1, tilt = 0.26, nod = 0.1, rise = 6, beat = 0.2, speed = 2.4 } },
		{ 1, { rf = 0.5, ro = 1.5, rb = 0.3, lf = 0.5, lo = 1.5, lb = 0.3, fold = 0.2, lift = 0.24, nod = 0.4, lean = -0.2, rise = 40, beat = 0.4, speed = 6 } },
	}),
	-- Her guard down.
	Tired = keys({
		{ 0.12, { rf = 0.25, ro = 0.25, rb = 0.5, lf = 0.5, lo = 0.1, lb = 1.2, fold = 0.75, lift = -0.34, nod = -0.45, lean = 0.32, rise = -0.4, beat = 0.05, speed = 5, feel = -0.5 } },
		{ 1, { rf = 0.25, ro = 0.25, rb = 0.5, lf = 0.5, lo = 0.1, lb = 1.2, fold = 0.7, lift = -0.3, nod = -0.4, lean = 0.28, rise = -0.4, beat = 0.05, speed = 5, feel = -0.5 } },
	}),
	Stunned = keys({
		{ 0.05, { rf = 0.1, ro = 1.0, rb = 0.7, lf = 0.1, lo = 1.0, lb = 0.7, fold = 1.0, lift = -0.5, nod = 0.7, lean = -0.3, rise = -0.6, beat = 0.03, speed = 14, feel = -0.8 } },
		{ 0.2, { rf = 0.5, ro = 0.2, rb = 1.4, lf = 0.5, lo = 0.2, lb = 1.4, fold = 1.0, lift = -0.55, nod = -0.7, lean = 0.46, rise = -0.7, beat = 0.05, speed = 3, feel = -0.8 } },
		{ 1, { rf = 0.5, ro = 0.2, rb = 1.4, lf = 0.5, lo = 0.2, lb = 1.4, fold = 0.9, lift = -0.5, nod = -0.6, lean = 0.42, rise = -0.6, beat = 0.05, speed = 3, feel = -0.8 } },
	}),
}
ACTS.Transform = ACTS.Rage
ACTS.Last = ACTS.Light
MonarchView.ACTS = ACTS
-- (How long after it lands a pose goes on.)
local AFTER = 0.55

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- What she's holding herself like, `now`: the idle, with things of her own now and then.
local function idle(now: number): Pose
	local p = pose(IDLE)
	-- (Every so often she looks somebody over, and turns a hand as if to say: go on, then.)
	local t = now % 9
	local much = if t > 5.6 and t < 8.4 then math.sin((t - 5.6) / 2.8 * math.pi) else 0
	p.tilt = math.sin(now * 0.5) * 0.06 + much * 0.24
	p.face = math.sin(now * 0.37) * 0.16 - much * 0.12
	p.nod = math.sin(now * 0.9) * 0.04 + much * 0.06
	p.rf += much * 0.75 + math.sin(now * 0.8) * 0.05
	p.ro += much * 0.16
	p.rb += math.sin(now * 1.1) * 0.06 - much * 0.35
	p.lf += math.sin(now * 0.7 + 1) * 0.06
	p.lo += math.sin(now * 0.6 + 2) * 0.05
	p.lean = 0.02 + math.sin(now * 0.8) * 0.02
	return p
end

-- A pose from a list, `t` of the way through it, starting from and going back to `rest`.
local function along(list: { Key }, t: number, rest: Pose): Pose
	local from, to: Key = { t = 0, pose = rest }, list[#list]
	if list[1].t <= 0 then
		from = list[1]
	end
	for _, k in list do
		if k.t <= t then
			from = k
		else
			to = k
			break
		end
	end
	local last = list[#list]
	if t >= last.t then
		from, to = last, last
	end
	local x = smooth((t - from.t) / math.max(1e-3, to.t - from.t))
	local out: Pose = {}
	for _, name in PARTS do
		out[name] = from.pose[name] + (to.pose[name] - from.pose[name]) * x
	end
	return out
end

type Her = {
	built: Monarch.Built,
	rig: Rig.Rig,
	at: CFrame,
	pose: Pose,
	act: string?,
	since: number,
	time: number,
	phase: number, -- where the wings are in their beat
	risen: boolean,
	hurt: number,
	glow: Highlight,
	cells: { { part: BasePart, colour: Color3, lit: boolean } }, -- the panes of her wings, as they are at rest
	hot: number, -- how brightly they're burning, in steps (HEAT is all the way)
	shaft: Shaft.Shaft, -- the moon, on her
	goneAt: number?, -- she has begun to come apart
	goneIn: number,
	gone: number,
}
local her: Her? = nil

-- Puts every part of her where a pose says. (Everything hangs from her root, so what's carried by an
-- arm or her head is carried here.)
-- (`jolt`: how much of a blow she's still feeling.)
local function set(rig: Rig.Rig, p: Pose, at: CFrame, beat: number, now: number, jolt: number?)
	local hit = (jolt or 0) ^ 2
	rig.root.CFrame = at * CFrame.new(0, HOVER + p.rise + math.sin(now * 1.35) * 0.22, hit * 1.1) * A(0, p.turn, 0) * CFrame.new(0, 5.4, 0) * A(hit * 0.2 - p.lean, 0, p.roll) * CFrame.new(0, -5.4, 0)
	for _, side in { -1, 1 } do
		local letter = if side < 0 then "L" else "R"
		local f, o, b = if side < 0 then p.lf else p.rf, if side < 0 then p.lo else p.ro, if side < 0 then p.lb else p.rb
		local by = A(f, 0, 0) * A(0, 0, side * o)
		Rig.turn(rig, "arm" .. letter, by)
		local shoulder, elbow = rig.joints["arm" .. letter].base, rig.joints["fore" .. letter].base
		Rig.turn(rig, "fore" .. letter, elbow:Inverse() * shoulder * by * shoulder:Inverse() * elbow * A(b, 0, 0))
		local fold, tail = p.fold + math.sin(beat) * p.beat, p.fold * 0.92 + math.sin(beat - 0.7) * p.beat * 0.9
		Rig.turn(rig, "wing" .. letter, A(0, -side * fold, 0) * A(0, 0, side * (p.lift + math.sin(beat - 0.4) * p.beat * 0.16)))
		Rig.turn(rig, "tail" .. letter, A(0, -side * tail, 0) * A(0, 0, side * (p.lift * 0.6 + math.sin(beat - 1.1) * p.beat * 0.16)))
	end
	local neck = rig.joints.head.base
	local head = A(p.nod + hit * 0.3, p.face, p.tilt)
	Rig.turn(rig, "head", head)
	for _, name in { "feelL", "feelR", "hair" } do
		local base = rig.joints[name].base
		local own = if name == "hair" then A(-p.lean * 0.7 - p.nod * 0.6 + math.sin(now * 1.2) * 0.05, 0, math.sin(now * 0.9) * 0.04)
			else A(p.feel + math.sin(now * 2.1 + (if name == "feelL" then 0 else 0.8)) * 0.07, 0, math.sin(now * 1.7) * 0.04)
		Rig.turn(rig, name, base:Inverse() * neck * head * neck:Inverse() * base * own)
	end
	for row = 1, 3 do
		-- (Each row a moment after the one under it, like something under water.)
		local late = now * 1.5 - row * 0.6
		Rig.turn(rig, "gown" .. row, A(math.sin(late) * 0.05 + p.lean * 0.5, math.sin(late * 0.6) * 0.09 + p.turn * -0.08, math.cos(late * 0.8) * 0.045) * CFrame.new(0, -p.flare * 0.3, 0))
	end
end

-- Her wings fill with light while she's about to do something, and it goes out of them as it lands: so it can
-- be seen coming from anywhere on the floor. (In steps: a few times a second is plenty.)
local HEAT = 6
local OPEN, COLD = ColorSequence.new(Color3.fromRGB(255, 220, 130)), ColorSequence.new(Color3.fromRGB(190, 200, 255))
local QUIET = { Enter = true, Fall = true, Triumph = true, Tired = true, Stunned = true, Wake = true, Guard = true }
local BEFORE, SINCE = Color3.fromRGB(150, 250, 246), Color3.fromRGB(255, 232, 160)
local function panes(built: Monarch.Built): { { part: BasePart, colour: Color3, lit: boolean } }
	local out = {}
	for _, name in { "wingL", "wingR", "tailL", "tailR" } do
		for _, p in built.joints[name].parts do
			if p.Name == "Cell" then
				table.insert(out, { part = p, colour = p.Color, lit = p.Material == Enum.Material.Neon })
			end
		end
	end
	return out
end
local function light(cells: { { part: BasePart, colour: Color3, lit: boolean } }, q: number, risen: boolean)
	for _, c in cells do
		c.part.Color = c.colour:Lerp(if risen then SINCE else BEFORE, q * 0.42)
		c.part.Material = if c.lit or q >= 0.5 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end
local function burn(h: Her, much: number)
	local step = math.floor(math.clamp(much, 0, 1) * HEAT + 0.5)
	if step ~= h.hot then
		h.hot = step
		light(h.cells, step / HEAT, h.risen)
	end
end
-- (For drawing one still.)
function MonarchView.lit(built: Monarch.Built, much: number)
	light(panes(built), much, false)
end

-- For drawing one still (tests/look.luau), and used every frame below.
function MonarchView.still(built: Monarch.Built, name: string?, t: number, at: CFrame): Rig.Rig
	local rig = Rig.bind(built.model, built.root, built.joints)
	local rest = idle(1)
	local list = if name then ACTS[name] else nil
	set(rig, if list then along(list, t, rest) else rest, at, 0.6, 1)
	return rig
end

local function make(at: CFrame): Her
	local built = Monarch.build(nil)
	local rig = Rig.bind(built.model, built.root, built.joints)
	local glow = Instance.new("Highlight")
	glow.Name = "Struck"
	glow.FillColor = Color3.fromRGB(255, 255, 255)
	glow.FillTransparency = 1
	glow.OutlineColor = Color3.fromRGB(255, 214, 120)
	glow.OutlineTransparency = 1
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = built.model
	Kit.light(built.heart, built.heart.Color, 1.6, 26)
	built.model.Parent = Workspace
	local new: Her = { built = built, rig = rig, at = at, pose = idle(0), act = nil, since = 0, time = 1, phase = 0, risen = false, hurt = 0, glow = glow, cells = panes(built), hot = 0, shaft = Shaft.make(built.model, Color3.fromRGB(190, 200, 255), 15, 70, "strong"), goneAt = nil, goneIn = 1, gone = 0 }
	her = new
	return new
end

---------------------------------------------------------------------------------------------------
-- Her moths, and helpers brought here
---------------------------------------------------------------------------------------------------
type Moth = { built: Monarch.Built, rig: Rig.Rig, at: CFrame, born: number, phase: number, bite: number, hurt: number }
local moths: { [BasePart]: Moth } = {}

local function moth(part: BasePart, now: number): Moth
	local built = Monarch.moth(nil)
	local new: Moth = { built = built, rig = Rig.bind(built.model, built.root, built.joints), at = part.CFrame, born = now, phase = math.random() * 6, bite = -10, hurt = -10 }
	built.model.Parent = Workspace
	moths[part] = new
	return new
end

---------------------------------------------------------------------------------------------------
-- What she does (Controllers/Court says)
---------------------------------------------------------------------------------------------------
-- `time`: how long until it lands. `late`: how long ago she began.
function MonarchView.act(name: string, time: number, late: number?)
	local h = her
	if h and ACTS[name] then
		h.act, h.time, h.since = name, math.max(0.1, time), os.clock() - (late or 0)
	end
end
function MonarchView.hush()
	local h = her
	if h then
		h.act = nil
	end
end
function MonarchView.struck()
	if her then
		her.hurt = 1
	end
end
function MonarchView.rise()
	local h = her
	if h and not h.risen then
		burn(h, 0)
		h.risen = true
		Monarch.rise(h.built)
		h.cells = panes(h.built)
	end
end
function MonarchView.risen(): boolean
	return her ~= nil and her.risen
end
-- Where her heart is, for what comes out of it.
function MonarchView.heart(): Vector3?
	return if her then her.rig.root.CFrame * Vector3.new(0, 7.2, -0.6) else nil
end
-- Where she is, and which way she's facing.
function MonarchView.at(): CFrame?
	return if her then her.rig.root.CFrame else nil
end
-- She comes apart: gone, over this long.
function MonarchView.dissolve(seconds: number)
	local h = her
	if h then
		h.goneAt, h.goneIn = os.clock(), seconds
	end
end
-- How far off the floor she is: too high to hit?
function MonarchView.high(): number
	return if her then her.at.Position.Y - Domain.CENTRE.Y else 0
end
function MonarchView.model(): Model?
	return if her then her.built.model else nil
end
function MonarchView.mothAt(id: number): Vector3?
	for part, m in moths do
		if part.Name == "Moth" .. id then
			return m.rig.root.CFrame.Position
		end
	end
	return nil
end
function MonarchView.mothHurt(id: number, bite: boolean?)
	for part, m in moths do
		if part.Name == "Moth" .. id then
			if bite then
				m.bite = os.clock()
			else
				m.hurt = os.clock()
			end
		end
	end
end

function MonarchView.clear()
	if her then
		her.built.model:Destroy()
		her = nil
	end
	for part, m in moths do
		m.built.model:Destroy()
		moths[part] = nil
	end
end

function MonarchView.step(now: number, dt: number)
	local folder = Workspace:FindFirstChild("Court")
	local mark = folder and folder:FindFirstChild("Vespera")
	if not mark or not mark:IsA("BasePart") then
		if her then
			MonarchView.clear()
		end
		return
	end
	local h = her or make(mark.CFrame)
	-- (The server says where she is a few times a second; in between, she glides.)
	local far = (mark.CFrame.Position - h.at.Position).Magnitude
	h.at = if far > 90 then mark.CFrame else h.at:Lerp(mark.CFrame, math.min(1, dt * (if far > 12 then 16 else 9)))
	local rest = idle(now)
	local want = rest
	local list = if h.act then ACTS[h.act] else nil
	if list then
		local t = (now - h.since) / h.time
		local over = math.max(list[#list].t, 1)
		if (now - h.since) > h.time * over + AFTER then
			-- (A full turn is where she started.)
			h.pose.turn = (h.pose.turn + math.pi) % (math.pi * 2) - math.pi
			h.act = nil
		else
			want = along(list, t, rest)
		end
	end
	local close = 1 - math.exp(-dt * (if h.act then 16 else 5))
	for _, name in PARTS do
		h.pose[name] += (want[name] - h.pose[name]) * close
	end
	h.phase += dt * h.pose.speed
	local toCome = if h.act and not QUIET[h.act] then (now - h.since) / h.time else 0
	burn(h, if h.goneAt then 0 elseif toCome <= 1 then toCome * toCome * (0.86 + 0.14 * math.sin(now * 14)) else 1 - (toCome - 1) * h.time / 0.5)
	set(h.rig, h.pose, h.at, h.phase, now, h.hurt)
	h.hurt = math.max(0, h.hurt - dt * 5)
	local goneAt = h.goneAt
	if goneAt then
		local much = math.clamp((now - goneAt) / h.goneIn, 0, 1)
		if much ~= h.gone then
			h.gone = much
			for _, p in h.built.model:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = much
				elseif p:IsA("ParticleEmitter") then
					p.Enabled = false
				elseif p:IsA("PointLight") then
					p.Enabled = false
				end
			end
		end
	end
	local state = ReplicatedStorage:FindFirstChild("Vespera")
	local openTo = state and state:GetAttribute("OpenTo")
	local open = type(openTo) == "number" and openTo > Workspace:GetServerTimeNow()
	-- (The moon finds her when there's something to see: while she changes, and when her guard's down.)
	local seen = not h.goneAt and (open or h.act == "Transform" or h.act == "Rage" or h.act == "Enter")
	h.shaft.part.CFrame = CFrame.new(h.at.Position)
	for _, b in h.shaft.part:GetChildren() do
		if b:IsA("Beam") then
			b.Enabled = seen
			b.Color = if open then OPEN else COLD
		end
	end
	h.glow.FillTransparency = 1 - h.hurt * 0.55
	h.glow.OutlineTransparency = if open then 0.1 + math.sin(now * 8) * 0.1 else 1
	h.glow.Enabled = open or h.hurt > 0.02
	-- (Her heart beats; faster, once she has changed.)
	local beat = math.max(0, math.sin(now * (if h.risen then 7 else 3.6))) ^ 4
	h.built.heart.Transparency = 0.25 - beat * 0.25

	for part, m in moths do
		if part.Parent ~= folder then
			m.built.model:Destroy()
			moths[part] = nil
		end
	end
	if not folder then
		return
	end
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 4) == "Moth" then
			local m = moths[part] or moth(part, now)
			m.at = m.at:Lerp(part.CFrame, math.min(1, dt * 9))
			local age = now - m.born
			local lunge = math.max(0, 1 - math.abs(now - m.bite - 0.15) / 0.2)
			local flinch = math.max(0, 1 - (now - m.hurt) / 0.3)
			local up = 2.9 + math.sin(now * 3 + m.phase) * 0.5 + math.max(0, 1 - age / 0.6) * -2.6
			m.rig.root.CFrame = m.at * CFrame.new(math.sin(now * 2.2 + m.phase) * 0.5, up - lunge * 0.8, -lunge * 2 + flinch * 1.2) * A(-0.18 - lunge * 0.5 + flinch * 0.6, math.sin(now * 1.7 + m.phase) * 0.12, math.sin(now * 2.6 + m.phase) * 0.14)
			local flap = math.sin(now * 17 + m.phase)
			Rig.turn(m.rig, "wingL", A(0, 0, -0.2 - flap * 0.75))
			Rig.turn(m.rig, "wingR", A(0, 0, 0.2 + flap * 0.75))
		end
	end
end

return MonarchView
