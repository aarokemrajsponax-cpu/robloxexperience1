--!strict
-- Orin, on this screen only: every player has their own, so nobody waits for him or hears what he
-- says to somebody else. He hovers where he's put, flies to the next place when it changes, turns to
-- whoever is near, and does things with his hands when he's asked to.
--
-- (Worked out here, joint by joint, like Vespera: nothing is uploaded, so nothing can fail to load.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Orin = require(ReplicatedStorage.Shared.Models.Orin)
local Look = require(script.Parent.Parent.UI.Look)
local Spare = require(script.Parent.Parent.Spare)

local OrinView = {}

-- (No spins, and slower wings.)
OrinView.calm = false

local A = CFrame.Angles
local FAR = 200 -- further than this from the camera, he isn't there at all
local JUMP = 70 -- further than this from where he's wanted, he doesn't fly: he appears
local NEAR = 26 -- as close as this, he turns to you
local SPEED = 26
local MIDDLE = 3 -- what he leans about
local POP = 0.45

-- How he's holding himself. Arms: `f` forward and up, `o` out to the side. Legs: `legs` back, `kick`
-- one before the other. Wings: `fold` back, `lift` tips up. `lean` is forward.
type Pose = { [string]: number }
local PARTS = { "lean", "roll", "turn", "rise", "rf", "ro", "lf", "lo", "legs", "kick", "fold", "lift", "nod", "tilt", "face", "beat", "speed", "feel", "tail" }

local IDLE: Pose = { rf = 0.1, ro = 0.2, lf = 0.1, lo = 0.2, legs = 0.08, fold = 0.34, beat = 0.24, speed = 5 }
local FLY: Pose = { lean = 0.62, rf = -0.5, ro = 0.35, lf = -0.5, lo = 0.35, legs = 0.35, kick = 0.14, fold = 0.42, lift = 0.1, nod = 0.42, beat = 0.55, speed = 24, feel = -0.5, tail = 0.5 }

local function pose(with: Pose): Pose
	local p: Pose = {}
	for _, name in PARTS do
		p[name] = with[name] or IDLE[name] or 0
	end
	return p
end
-- A gesture, moment by moment: { seconds in, pose }. What a pose doesn't say is as it is at rest.
type Key = { t: number, pose: Pose }
type Act = { keys: { Key }, long: number }
local function act(long: number, list: { { any } }): Act
	local out: { Key } = {}
	for _, k in list do
		table.insert(out, { t = k[1], pose = pose(k[2]) })
	end
	return { keys = out, long = long }
end

local SPIN = math.pi * 2
local function wave(o: number): Pose
	return { rf = 0.3, ro = o, lo = 0.3, tilt = -0.14, roll = 0.05, nod = 0.06, lift = 0.08, beat = 0.3, speed = 8, feel = 0.1 }
end
local ACTS: { [string]: Act } = {
	Wave = act(1.8, { { 0.25, wave(2.35) }, { 0.5, wave(1.8) }, { 0.75, wave(2.4) }, { 1.0, wave(1.8) }, { 1.25, wave(2.4) }, { 1.5, wave(2) } }),
	-- Down a little, then up with both arms, all the way round.
	Cheer = act(1.8, {
		{ 0.2, { rise = -0.25, rf = -0.4, lf = -0.4, ro = 0.4, lo = 0.4, lean = 0.16, nod = -0.15, fold = 0.7, legs = 0.2, beat = 0.05 } },
		{ 0.6, { rise = 1.5, ro = 2.35, lo = 2.35, turn = SPIN * 0.6, nod = 0.25, lean = -0.1, fold = 0.1, lift = 0.24, kick = 0.35, beat = 0.3, speed = 20, feel = 0.25, tail = 0.4 } },
		{ 0.95, { rise = 1.2, ro = 2.45, lo = 2.45, turn = SPIN, nod = 0.2, lean = -0.08, fold = 0.1, lift = 0.24, kick = -0.3, beat = 0.3, speed = 20, feel = 0.25, tail = 0.4 } },
		{ 1.2, { rise = 0.1, ro = 2.1, lo = 2.1, turn = SPIN, nod = 0.1, fold = 0.2, lift = 0.14, beat = 0.3, speed = 14, tail = -0.2 } },
		{ 1.55, { rise = 0.35, ro = 2.4, lo = 2.4, turn = SPIN, nod = 0.14, fold = 0.2, lift = 0.14, beat = 0.3, speed = 12 } },
	}),
	-- A hand held out to it, and a look the same way.
	Point = act(1.7, {
		{ 0.18, { rf = 0.7, ro = 0.1, lo = 0.25, nod = 0.05 } },
		{ 0.4, { rf = 1.55, ro = 0.72, lf = -0.15, lo = 0.35, lean = 0.12, face = -0.34, tilt = -0.06, fold = 0.42, speed = 7 } },
		{ 1.4, { rf = 1.5, ro = 0.72, lf = -0.15, lo = 0.35, lean = 0.1, face = -0.28, tilt = -0.08, fold = 0.42, speed = 7 } },
	}),
	Think = act(2, {
		{ 0.35, { rf = 1.95, ro = -0.72, lf = 0.75, lo = -0.45, tilt = 0.2, nod = 0.1, face = 0.14, fold = 0.5, beat = 0.14, speed = 3, feel = 0.12 } },
		{ 1.1, { rf = 1.98, ro = -0.72, lf = 0.75, lo = -0.45, tilt = 0.24, nod = 0.16, face = 0.2, fold = 0.5, beat = 0.14, speed = 3, feel = 0.2 } },
		{ 1.7, { rf = 1.95, ro = -0.72, lf = 0.75, lo = -0.45, tilt = 0.16, nod = 0.08, face = 0.05, fold = 0.5, beat = 0.14, speed = 3, feel = 0.05 } },
	}),
	Sad = act(2, {
		{ 0.45, { rise = -0.22, rf = 0.35, ro = 0.02, lf = 0.35, lo = 0.02, lean = 0.12, nod = -0.26, tilt = 0.08, fold = 0.85, lift = -0.34, beat = 0.05, speed = 2, feel = -0.55, legs = 0 } },
		{ 1.65, { rise = -0.28, rf = 0.4, ro = 0.02, lf = 0.4, lo = 0.02, lean = 0.14, nod = -0.3, tilt = 0.1, face = 0.12, fold = 0.9, lift = -0.38, beat = 0.05, speed = 2, feel = -0.65, legs = 0 } },
	}),
	Urgent = act(1.6, {
		{ 0.18, { rise = 0.35, rf = 0.9, ro = 0.5, lf = 0.9, lo = 0.5, lean = 0.3, nod = 0.24, fold = 0.12, lift = 0.3, legs = 0.25, beat = 0.34, speed = 26, feel = 0.35 } },
		{ 0.6, { rise = 0.2, rf = 1.2, ro = 0.35, lf = 1.2, lo = 0.35, lean = 0.36, nod = 0.2, fold = 0.12, lift = 0.3, legs = 0.25, beat = 0.34, speed = 26, feel = 0.4 } },
		{ 0.95, { rise = 0.35, rf = 0.9, ro = 0.5, lf = 0.9, lo = 0.5, lean = 0.3, nod = 0.28, fold = 0.12, lift = 0.32, legs = 0.25, beat = 0.34, speed = 26, feel = 0.35 } },
		{ 1.35, { rise = 0.2, rf = 1.2, ro = 0.35, lf = 1.2, lo = 0.35, lean = 0.34, nod = 0.2, fold = 0.12, lift = 0.3, legs = 0.25, beat = 0.34, speed = 26, feel = 0.4 } },
	}),
	-- Down low with his fists at his sides, gathering it all up; and higher and higher as it comes.
	Power = act(2.6, {
		{ 0.3, { rise = -0.35, rf = 0.5, lf = 0.5, ro = 0.5, lo = 0.5, lean = 0.4, nod = -0.3, fold = 0.85, lift = -0.2, legs = 0.35, beat = 0.05, speed = 4, feel = -0.4 } },
		{ 0.8, { rise = 0.1, rf = -0.3, lf = -0.3, ro = 0.85, lo = 0.85, lean = 0.12, nod = -0.05, fold = 0.2, lift = 0.1, legs = 0.2, kick = 0.2, beat = 0.14, speed = 30, feel = 0.2 } },
		{ 1.3, { rise = 0.9, rf = -0.35, lf = -0.35, ro = 1.0, lo = 1.0, lean = -0.12, nod = 0.24, fold = 0.04, lift = 0.36, legs = 0.24, kick = 0.24, beat = 0.16, speed = 44, feel = 0.5 } },
		{ 2.3, { rise = 1.5, rf = -0.4, lf = -0.4, ro = 1.15, lo = 1.15, lean = -0.2, nod = 0.34, fold = 0.02, lift = 0.4, legs = 0.28, kick = 0.26, beat = 0.18, speed = 52, feel = 0.6 } },
	}),
	-- What he does to start one of the owner's shows. In every one of them it happens 1.5 seconds in.
	Slam = act(4.6, {
		{ 0.3, { rise = -0.3, rf = -0.5, lf = -0.5, ro = 0.3, lo = 0.3, lean = 0.24, nod = 0.1, fold = 0.75, legs = 0.2, beat = 0.05 } },
		{ 0.95, { rise = 1.5, rf = 2.85, lf = 2.85, ro = 0.1, lo = 0.1, lean = -0.26, nod = 0.2, fold = 0.06, lift = 0.34, kick = 0.3, legs = 0.3, beat = 0.34, speed = 26, feel = 0.3 } },
		{ 1.36, { rise = 1.75, rf = 3.0, lf = 3.0, ro = 0.1, lo = 0.1, lean = -0.3, nod = 0.14, fold = 0.04, lift = 0.36, kick = 0.3, legs = 0.34, beat = 0.34, speed = 26, feel = 0.4 } },
		{ 1.5, { rise = -0.15, rf = 1.02, lf = 1.02, ro = -0.12, lo = -0.12, lean = 0.5, nod = -0.1, fold = 0.8, lift = 0.1, legs = 0.5, beat = 0.05, speed = 20, feel = -0.6 } },
		{ 2.1, { rise = -0.1, rf = 1.0, lf = 1.0, ro = -0.1, lo = -0.1, lean = 0.44, nod = 0.1, fold = 0.5, legs = 0.4, beat = 0.1, feel = -0.2 } },
		{ 2.7, { rise = 1.1, rf = 0.4, lf = 0.4, ro = 2.3, lo = 2.3, nod = 0.24, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 18, feel = 0.2 } },
		{ 4.3, { rise = 1.0, rf = 0.4, lf = 0.4, ro = 2.4, lo = 2.4, nod = 0.24, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 14, feel = 0.2 } },
	}),
	-- Both hands on it, a lean back, and down it comes.
	Pull = act(4.6, {
		{ 0.6, { rise = 0.6, rf = 2.35, lf = 2.35, ro = -0.14, lo = -0.14, lean = 0.12, nod = 0.2, fold = 0.3, beat = 0.3, speed = 12 } },
		{ 1.25, { rise = 0.7, rf = 2.4, lf = 2.4, ro = -0.14, lo = -0.14, lean = -0.06, nod = 0.22, fold = 0.12, lift = 0.24, beat = 0.34, speed = 24, legs = 0.3 } },
		{ 1.5, { rise = -0.2, rf = 1.2, lf = 1.2, ro = -0.14, lo = -0.14, lean = -0.22, nod = -0.16, fold = 0.7, legs = -0.3, kick = 0.16, beat = 0.1, feel = -0.5 } },
		{ 2.1, { rise = -0.15, rf = 1.15, lf = 1.15, ro = -0.12, lo = -0.12, lean = -0.18, nod = 0.1, fold = 0.5, legs = -0.2, beat = 0.14 } },
		{ 2.7, { rise = 1.0, rf = 0.4, lf = 0.4, ro = 2.3, lo = 2.3, nod = 0.26, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 18 } },
		{ 4.3, { rise = 0.9, rf = 0.4, lf = 0.4, ro = 2.4, lo = 2.4, nod = 0.26, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 14 } },
	}),
	-- A careful reach, and then well out of the way with his arms over his head.
	Spark = act(4.6, {
		{ 0.35, { rf = 1.3, ro = 0, lf = -0.2, lo = 0.5, lean = 0.4, nod = -0.2, fold = 0.6, legs = 0.2, beat = 0.1 } },
		{ 0.7, { rf = 1.34, ro = 0, lf = -0.2, lo = 0.5, lean = 0.42, nod = -0.2, fold = 0.6, legs = 0.2, beat = 0.1 } },
		{ 1.05, { rise = 0.5, rf = 2.2, ro = 0.8, lf = 2.2, lo = 0.8, lean = -0.4, nod = 0.1, fold = 0.2, legs = -0.2, beat = 0.34, speed = 26, feel = -0.4 } },
		{ 1.5, { rise = 0.2, rf = 2.5, ro = 0.7, lf = 2.5, lo = 0.7, lean = -0.44, nod = -0.2, fold = 0.75, legs = -0.1, beat = 0.05, feel = -0.6 } },
		{ 2.0, { rise = 0.3, rf = 1.2, ro = 0.5, lf = 0.3, lo = 0.4, lean = -0.2, nod = 0.5, fold = 0.3, beat = 0.2 } },
		{ 2.7, { rise = 1.0, rf = 2.6, ro = 0.3, lf = 0.3, lo = 0.5, nod = 0.44, lean = -0.16, fold = 0.08, lift = 0.26, beat = 0.34, speed = 18 } },
		{ 4.3, { rise = 0.9, rf = 2.6, ro = 0.3, lf = 0.3, lo = 0.5, nod = 0.4, lean = -0.16, fold = 0.08, lift = 0.26, beat = 0.34, speed = 14 } },
	}),
	Shake = act(4.6, {
		{ 0.2, { rf = 1.2, lf = 1.2, ro = 0.3, lo = 0.3, nod = -0.12, fold = 0.3 } },
		{ 0.4, { rise = 0.4, roll = 0.2, rf = 1.4, lf = 1.2, ro = 0.3, lo = 0.3, nod = -0.1, fold = 0.2, speed = 16 } },
		{ 0.6, { rise = 0.1, roll = -0.2, rf = 1.15, lf = 1.4, ro = 0.3, lo = 0.3, nod = -0.1, fold = 0.2, speed = 16 } },
		{ 0.8, { rise = 0.5, roll = 0.24, rf = 1.45, lf = 1.2, ro = 0.3, lo = 0.3, nod = -0.1, fold = 0.2, speed = 20 } },
		{ 1.0, { rise = 0.1, roll = -0.24, rf = 1.15, lf = 1.45, ro = 0.3, lo = 0.3, nod = -0.1, fold = 0.2, speed = 20 } },
		{ 1.2, { rise = 0.4, roll = 0.1, rf = 1.5, lf = 1.4, ro = 0.3, lo = 0.3, nod = 0, fold = 0.2, speed = 22 } },
		{ 1.5, { rise = 1.3, rf = 2.8, lf = 2.8, ro = 0.3, lo = 0.3, nod = 0.4, lean = -0.12, fold = 0.06, lift = 0.3, beat = 0.34, speed = 22 } },
		{ 4.3, { rise = 1.2, rf = 2.8, lf = 2.8, ro = 0.3, lo = 0.3, nod = 0.4, lean = -0.12, fold = 0.06, lift = 0.3, beat = 0.34, speed = 14 } },
	}),
	Tug = act(4.6, {
		{ 0.6, { rise = 0.9, rf = 2.9, ro = 0.3, lf = 0.2, lo = 0.5, nod = 0.3, fold = 0.12, lift = 0.24, beat = 0.34, speed = 18 } },
		{ 1.3, { rise = 1.05, rf = 2.95, ro = 0.3, lf = 0.2, lo = 0.6, nod = 0.34, face = 0.14, fold = 0.1, lift = 0.26, beat = 0.34, speed = 18 } },
		{ 1.5, { rise = -0.4, rf = 2.6, ro = 0.3, lf = -0.2, lo = 0.7, nod = 0.05, lean = 0.1, fold = 0.7, legs = 0.4, beat = 0.06 } },
		{ 2.1, { rise = 0.1, rf = 1.4, ro = 0.4, lf = 0.1, lo = 0.4, nod = 0.46, fold = 0.3 } },
		{ 2.8, { rise = 0.9, rf = 0.4, lf = 0.4, ro = 2.0, lo = 2.0, nod = 0.46, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 12 } },
		{ 4.3, { rise = 0.9, rf = 0.4, lf = 0.4, ro = 2.0, lo = 2.0, nod = 0.46, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 10 } },
	}),
	Twist = act(4.6, {
		{ 0.2, { rf = 1.8, ro = 0.1, lf = 1.2, lo = 0.1, roll = 0.1, lean = 0.16, fold = 0.4 } },
		{ 0.6, { rf = 1.2, ro = 0.1, lf = 1.8, lo = 0.1, roll = -0.24, lean = 0.2, fold = 0.5, legs = 0.2 } },
		{ 0.85, { rf = 1.8, ro = 0.1, lf = 1.2, lo = 0.1, roll = 0.24, lean = 0.2, fold = 0.4, legs = 0.2 } },
		{ 1.3, { rf = 1.1, ro = 0.1, lf = 1.9, lo = 0.1, roll = -0.3, lean = 0.24, fold = 0.6, legs = 0.3 } },
		{ 1.5, { rise = 0.5, rf = 0.6, lf = 0.6, ro = 1.5, lo = 1.5, nod = 0.2, lean = -0.24, fold = 0.1, lift = 0.24, beat = 0.34, speed = 22 } },
		{ 2.4, { rise = 1.0, rf = 0.4, lf = 0.4, ro = 2.4, lo = 2.4, nod = 0.24, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 18 } },
		{ 4.3, { rise = 0.9, rf = 0.4, lf = 0.4, ro = 2.3, lo = 2.3, nod = 0.24, lean = -0.12, fold = 0.08, lift = 0.26, beat = 0.34, speed = 14 } },
	}),
	-- His hands to his chest; and what's in them, let go.
	Release = act(5.6, {
		{ 0.5, { rf = 1.5, lf = 1.5, ro = -0.6, lo = -0.6, nod = -0.3, lean = 0.1, fold = 0.7, lift = -0.1, beat = 0.05, speed = 3 } },
		{ 1.2, { rise = 0.3, rf = 1.52, lf = 1.52, ro = -0.62, lo = -0.62, nod = -0.34, lean = 0.12, fold = 0.75, lift = -0.1, beat = 0.05, speed = 3 } },
		{ 1.5, { rise = 0.8, rf = 1.8, lf = 1.8, ro = 0.5, lo = 0.5, nod = 0.24, lean = -0.1, fold = 0.1, lift = 0.26, beat = 0.3, speed = 12 } },
		{ 2.6, { rise = 0.9, rf = 1.6, lf = 1.6, ro = 0.8, lo = 0.8, nod = 0.36, lean = -0.1, fold = 0.1, lift = 0.28, beat = 0.3, speed = 9 } },
		{ 5.3, { rise = 0.7, rf = 0.4, lf = 0.4, ro = 1.8, lo = 1.8, nod = 0.4, lean = -0.12, fold = 0.08, lift = 0.28, beat = 0.3, speed = 9 } },
	}),
	Nod = act(0.95, { { 0.18, { nod = -0.3, lean = 0.05 } }, { 0.36, { nod = 0.08 } }, { 0.56, { nod = -0.26, lean = 0.04 } }, { 0.78, { nod = 0.04 } } }),
}
OrinView.ACTS = ACTS

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- At rest: hovering, with a look round or a stretch of his own now and then.
local function idle(now: number): Pose
	local p = pose(IDLE)
	local t = now % 13
	local round = if t > 6 and t < 9 then math.sin((t - 6) / 3 * math.pi * 2) * math.sin((t - 6) / 3 * math.pi) else 0
	local s = now % 31
	local stretch = if s > 20 and s < 22.6 then math.sin((s - 20) / 2.6 * math.pi) ^ 0.7 else 0
	p.face = round * 0.6
	p.nod = math.sin(now * 1.1) * 0.03 + stretch * 0.22
	p.tilt = math.sin(now * 0.6) * 0.05 + round * 0.08
	p.lean = math.sin(now * 0.8) * 0.02 - stretch * 0.1
	p.rf += math.sin(now * 1.3) * 0.06
	p.lf += math.sin(now * 1.3 + 0.9) * 0.06
	p.ro += math.sin(now * 0.9) * 0.04 + stretch * 2.3
	p.lo += math.sin(now * 0.9 + 0.7) * 0.04 + stretch * 2.3
	p.kick = math.sin(now * 1.2) * 0.06
	p.lift = stretch * 0.22
	p.fold -= stretch * 0.24
	return p
end

-- Part way through a gesture, `t` seconds in, starting from and going back to `rest`.
local function along(a: Act, t: number, rest: Pose): Pose
	local from: Key, to: Key = { t = 0, pose = rest }, { t = a.long, pose = rest }
	for _, k in a.keys do
		if k.t <= t then
			from = k
		else
			to = k
			break
		end
	end
	local x = smooth((t - from.t) / math.max(1e-3, to.t - from.t))
	local out: Pose = {}
	for _, name in PARTS do
		-- (A full turn is where he started.)
		local target = if name == "turn" and to.t >= a.long then from.pose.turn else to.pose[name]
		out[name] = from.pose[name] + (target - from.pose[name]) * x
	end
	return out
end

---------------------------------------------------------------------------------------------------
-- Moving him: every part has a place in its joint, and all of them are put there in one go
---------------------------------------------------------------------------------------------------
type Limb = { name: string, base: CFrame, first: number, last: number }
type Puppet = { built: Orin.Built, parts: { BasePart }, from: { CFrame }, to: { CFrame }, limbs: { Limb }, base: { [string]: CFrame } }

local function puppet(built: Orin.Built): Puppet
	local p: Puppet = { built = built, parts = { built.root }, from = { CFrame.identity }, to = { CFrame.identity }, limbs = {}, base = {} }
	local home = built.root.CFrame:Inverse()
	for name, j in built.joints do
		local first = #p.parts + 1
		local back = j.base:Inverse() * home
		for _, part in j.parts do
			table.insert(p.parts, part)
			table.insert(p.from, back * part.CFrame)
			table.insert(p.to, part.CFrame)
		end
		p.base[name] = j.base
		table.insert(p.limbs, { name = name, base = j.base, first = first, last = #p.parts })
	end
	return p
end

-- Works out where everything goes. `at`: the ground under him. `beat`: where his wings are in theirs.
local function set(p: Puppet, q: Pose, at: CFrame, beat: number, now: number): CFrame
	local root = at * CFrame.new(0, q.rise + math.sin(now * 1.9) * 0.13, 0) * A(0, q.turn, 0) * CFrame.new(0, MIDDLE, 0) * A(-q.lean, 0, q.roll) * CFrame.new(0, -MIDDLE, 0)
	local base = p.base
	local by: { [string]: CFrame } = {}
	by.RightArm = A(q.rf, 0, 0) * A(0, 0, q.ro)
	by.LeftArm = A(q.lf, 0, 0) * A(0, 0, -q.lo)
	by.RightLeg = A(-q.legs + q.kick, 0, 0.03)
	by.LeftLeg = A(-q.legs * 0.7 - q.kick, 0, -0.03)
	by.Tails = A(-0.04 - q.tail * 0.6 + math.sin(now * 1.9 - 0.9) * 0.07, 0, math.sin(now * 1.3) * 0.03)
	local head = A(q.nod, q.face, q.tilt)
	by.Head = head
	-- (Carried by his head, and a moment behind it.)
	by.Feelers = base.Feelers:Inverse() * base.Head * head * base.Head:Inverse() * base.Feelers * A(q.feel - q.nod * 0.25 + math.sin(now * 2.3) * 0.06, 0, math.sin(now * 1.7) * 0.05)
	for _, side in { -1, 1 } do
		local letter = if side < 0 then "Left" else "Right"
		local fold, tail = q.fold + math.sin(beat) * q.beat, q.fold * 0.9 + math.sin(beat - 0.8) * q.beat * 0.85
		by[letter .. "Wing"] = A(0, -side * fold, 0) * A(0, 0, side * (q.lift + math.sin(beat - 0.4) * q.beat * 0.2))
		by[letter .. "Tail"] = A(0, -side * tail, 0) * A(0, 0, side * (q.lift * 0.6 + math.sin(beat - 1.2) * q.beat * 0.2))
	end
	local to, from = p.to, p.from
	to[1] = root
	for _, limb in p.limbs do
		local turn = by[limb.name]
		local cf = if turn then root * limb.base * turn else root * limb.base
		for k = limb.first, limb.last do
			to[k] = cf * from[k]
		end
	end
	return root
end

-- For drawing one still (tests/look.luau): `t` seconds into a gesture, or nil for how he is at rest.
function OrinView.still(built: Orin.Built, name: string?, t: number, at: CFrame)
	local p = puppet(built)
	local rest = idle(1)
	local a = if name then ACTS[name] else nil
	set(p, if name == "Fly" then pose(FLY) elseif a then along(a, t, rest) else rest, at, 0.4, 1)
	for k, part in p.parts do
		part.CFrame = p.to[k]
	end
end

-- Another of him, for a scene (Controllers/ShowScene), held moment by moment however the scene says.
export type Actor = {
	model: Model,
	play: (act: string?, t: number, at: CFrame, now: number) -> CFrame,
	face: (mood: string, talking: boolean, now: number) -> (),
}
function OrinView.actor(parent: Instance): Actor
	local built = Orin.build(parent)
	local p = puppet(built)
	local beat, was, shown = 0, 0, ""
	return {
		model = built.model,
		play = function(name, t, at, now)
			local rest = idle(now)
			local a = if name then ACTS[name] else nil
			local q = if name == "Fly" then pose(FLY) elseif a and t >= 0 and t < a.long then along(a, t, rest) else rest
			beat += math.clamp(now - was, 0, 0.1) * q.speed
			was = now
			local root = set(p, q, at, beat, now)
			Workspace:BulkMoveTo(p.parts, p.to, Enum.BulkMoveMode.FireCFrameChanged)
			return root
		end,
		face = function(mood, talking, now)
			local say = talking and now % 0.24 < 0.12
			local shut = not talking and now % 3.7 < 0.13
			local key = mood .. tostring(say) .. tostring(shut)
			if key ~= shown then
				shown = key
				Orin.mood(built, mood, shut, say)
			end
		end,
	}
end

---------------------------------------------------------------------------------------------------
-- Him
---------------------------------------------------------------------------------------------------
type Him = {
	puppet: Puppet,
	root: CFrame, -- where his root was last put
	spot: Vector3, -- the ground under him, now
	yaw: number,
	goal: CFrame,
	going: boolean,
	gone: number, -- how much of a flight is behind him
	speed: number,
	pose: Pose,
	act: Act?,
	since: number, -- seconds into it
	age: number,
	beat: number,
	shown: string, -- the face he has on
	model: Model,
}
local him: Him? = nil
local mood, talking = "Happy", false

local function yawOf(way: Vector3): number
	return math.atan2(-way.X, -way.Z)
end
local function turned(from: number, to: number): number
	return (to - from + math.pi) % (math.pi * 2) - math.pi
end

local function make(at: CFrame)
	local built = Orin.build(nil)
	Kit.light(built.badge, Orin.GLOW, 0.7, 9)
	local p = puppet(built)
	him = {
		puppet = p,
		root = at,
		spot = at.Position,
		yaw = yawOf(at.LookVector),
		goal = at,
		going = false,
		gone = 0,
		speed = 0,
		pose = idle(0),
		act = nil,
		since = 0,
		age = 0,
		beat = 0,
		shown = "",
		model = built.model,
	}
end

-- Where he should be: the ground there, facing the way it looks. nil: nowhere.
function OrinView.put(at: CFrame?)
	if not at then
		OrinView.clear()
		return
	end
	local h = him
	if not h then
		Spare.make("Orin", function(): boolean
			make(at)
			return true
		end)
		return
	end
	local far = (at.Position - h.spot).Magnitude
	if far > JUMP then
		h.goal, h.spot, h.yaw = at, at.Position, yawOf(at.LookVector)
		h.going, h.gone, h.speed, h.age = false, 0, 0, 0
		return
	end
	h.goal = at
	if not h.going and far > 0.5 then
		h.going, h.gone, h.speed = true, 0, 0
	end
end

function OrinView.act(name: string)
	local h = him
	local a = ACTS[name]
	if h and a then
		-- (Cut short, a spin still ends facing the right way.)
		h.pose.turn = turned(0, h.pose.turn)
		h.act, h.since = a, 0
	end
end

function OrinView.mood(name: string)
	mood = if Orin.MOODS[name] then name else "Happy"
end

function OrinView.talk(on: boolean)
	talking = on
end

-- His chest, for whatever points at him.
function OrinView.at(): Vector3?
	return if him then him.root * Orin.CHEST else nil
end
function OrinView.moving(): boolean
	return him ~= nil and him.going
end

function OrinView.clear()
	if him then
		him.model:Destroy()
		him = nil
	end
end

-- True while he's in a scene somewhere else (Controllers/ShowScene): there's only the one of him.
OrinView.elsewhere = false
function OrinView.step(now: number, dt: number, eye: Vector3, to: Vector3?)
	local h = him
	if not h then
		return
	end
	if OrinView.elsewhere or (h.spot - eye).Magnitude > FAR then
		if h.model.Parent then
			h.model.Parent = nil
		end
		-- (Nobody sees him go, so he's there.)
		h.spot, h.yaw, h.going = h.goal.Position, yawOf(h.goal.LookVector), false
		h.root = CFrame.new(h.spot) * A(0, h.yaw, 0)
		return
	end
	dt = math.min(dt, 0.1)
	h.age += dt
	local calm = OrinView.calm

	-- Along the ground, and over it: quickest in the middle, slowing as he gets there.
	local up = 0
	local left = h.goal.Position - h.spot
	local far = left.Magnitude
	if h.going then
		h.speed = math.min(h.speed + 60 * dt, SPEED, math.sqrt(2 * 34 * far) + 1)
		local go = h.speed * dt
		if go >= far or far < 0.05 then
			h.spot, h.going = h.goal.Position, false
		else
			h.spot += left.Unit * go
			h.gone += go
			far -= go
			local whole = h.gone + far
			local q = h.gone / whole
			up = 4 * q * (1 - q) * math.min(4, whole * 0.14)
		end
	else
		h.spot = h.goal.Position
	end
	local flying = if h.going then math.clamp(math.min(h.speed / 14, far / 5), 0, 1) else 0

	-- Which way he faces: where he's going, or whoever is near, or the way he was put.
	local want = yawOf(h.goal.LookVector)
	local face, nod = 0, 0
	if h.going and Vector3.new(left.X, 0, left.Z).Magnitude > 1 then
		want = yawOf(left)
	elseif to then
		local see = to - h.spot
		local flat = Vector3.new(see.X, 0, see.Z).Magnitude
		if flat < NEAR and flat > 0.5 then
			want = yawOf(see)
			face = math.clamp(turned(h.yaw, want), -0.6, 0.6) * 0.7
			nod = math.clamp(math.atan2(see.Y - 3.4, flat) * 0.5, -0.3, 0.3)
		end
	end
	h.yaw += turned(h.yaw, want) * (1 - math.exp(-dt * (if h.going then 9 else 4.5)))

	-- How he holds himself.
	local rest = idle(now)
	local aim = rest
	local a = h.act
	if a then
		h.since += dt
		if h.since >= a.long then
			h.act = nil
			h.pose.turn = turned(0, h.pose.turn)
		else
			aim = along(a, h.since, rest)
			if calm then
				aim.turn = 0
			end
		end
	end
	local close = 1 - math.exp(-dt * (if h.act then 18 elseif h.going then 9 else 6))
	for _, name in PARTS do
		local target = aim[name]
		if flying > 0 and name ~= "turn" then
			target += ((FLY[name] or 0) - target) * flying
		end
		if name == "face" then
			target += face
		elseif name == "nod" then
			target += nod * (1 - flying) + (if talking then math.sin(now * 9) * 0.05 + math.sin(now * 5.3) * 0.03 else 0)
		elseif name == "tilt" and talking then
			target += math.sin(now * 3.1) * 0.05
		end
		h.pose[name] += (target - h.pose[name]) * close
	end
	h.beat += dt * h.pose.speed * (if calm then 0.5 else 1)
	if h.age < POP then
		-- (Up out of nowhere, a little too far, and back.)
		local x = h.age / POP - 1
		up += (x * x * (2.7 * x + 1.7)) * 1.1
	end

	-- His face. (Only touched when it changes.)
	local shut = now % 4.3 < 0.13 or now % 11.7 < 0.12
	local say = talking and math.sin(now * 19) + math.sin(now * 12.3) > 0.1
	local shown = mood .. (if shut then "1" else "0") .. (if say then "1" else "0")
	if shown ~= h.shown then
		h.shown = shown
		Orin.mood(h.puppet.built, mood, shut, say)
	end

	h.root = set(h.puppet, h.pose, CFrame.new(h.spot + Vector3.new(0, up, 0)) * A(0, h.yaw, 0), h.beat, now)
	Workspace:BulkMoveTo(h.puppet.parts, h.puppet.to, Enum.BulkMoveMode.FireCFrameChanged)
	if not h.model.Parent then
		h.model.Parent = Workspace
	end
end

-- All of him, small, on the screen itself: to fly about it and point things out (client/UI/Pointer).
-- `way`: how far he's flying, 0 to 1. `turn`: which way he looks, from -1 (left) to 1 (right).
-- `aim`: what he points at, as so far across and down from him; nil: his hands are free.
export type Sprite = { view: ViewportFrame, step: (now: number, dt: number, way: number, turn: number, aim: Vector2?, talking: boolean) -> (), act: (name: string) -> () }
function OrinView.sprite(parent: Instance): Sprite
	local built: Orin.Built
	local view = Look.model(parent, "Orin", function(world)
		built = Orin.build(nil)
		built.model.Parent = world
	end, Vector3.new(0, 3.6, -21), Vector3.new(0, 3.35, 0), 26)
	view.Ambient = Color3.fromRGB(206, 202, 214)
	local p = puppet(built)
	local q, beat, yaw = idle(0), 0, 0
	local doing: Act?, since = nil, 0
	local shown, rest_ = "", 1
	return {
		view = view,
		act = function(name: string)
			doing, since = ACTS[name], 0
		end,
		step = function(now: number, dt: number, way: number, turn: number, aim: Vector2?, talks: boolean)
			dt = math.min(dt, 0.1)
			local want = idle(now)
			local a = doing
			if a and not aim then
				since += dt
				if since >= a.long then
					doing = nil
					q.turn = turned(0, q.turn)
				else
					want = along(a, since, want)
					want.turn = if OrinView.calm then 0 else want.turn
				end
			elseif a then
				doing = nil
				q.turn = turned(0, q.turn)
			end
			if aim then
				-- (The arm on that side, out to it, with a little prod now and then; the other on his hip.)
				local prod = math.max(0, math.sin(now * 5)) * 0.16
				local lift = math.atan2(math.abs(aim.X), aim.Y)
				if aim.X < 0 then
					want.ro, want.rf, want.lo, want.lf = lift - prod * 0.4, 0.3 + prod, 0.5, 0.35
				else
					want.lo, want.lf, want.ro, want.rf = lift - prod * 0.4, 0.3 + prod, 0.5, 0.35
				end
				want.lean, want.fold, want.speed = 0.06, 0.2, 9
				want.tilt = if aim.X < 0 then 0.1 else -0.1
				want.nod += math.clamp(-aim.Y / 300, -0.2, 0.25)
			end
			if way > 0 then
				for _, name in PARTS do
					if name ~= "turn" then
						want[name] += ((FLY[name] or 0) - want[name]) * way
					end
				end
			end
			want.nod += if talks then math.sin(now * 9) * 0.05 + math.sin(now * 5.3) * 0.03 else 0
			local close = 1 - math.exp(-dt * 13)
			for _, name in PARTS do
				q[name] += (want[name] - q[name]) * close
			end
			yaw += (turn * -(0.42 + way * 0.75) - yaw) * (1 - math.exp(-dt * 9))
			beat += dt * q.speed * (if OrinView.calm then 0.5 else 1)
			local shut = now % 4.3 < 0.13
			local say = talks and math.sin(now * 19) + math.sin(now * 12.3) > 0.1
			local face = (if shut then "1" else "0") .. (if say then "1" else "0")
			if face ~= shown then
				shown = face
				Orin.mood(built, "Happy", shut, say)
			end
			-- (Thirty times a second is plenty, for something this size.)
			rest_ += dt
			if rest_ >= 1 / 32 then
				rest_ = 0
				set(p, q, A(0, yaw, 0), beat, now)
				for k, part in p.parts do
					part.CFrame = p.to[k]
				end
			end
		end,
	}
end

-- Head and shoulders, for the corner of a panel. What comes with it changes his face.
function OrinView.portrait(parent: Instance): (ViewportFrame, (mood: string) -> ())
	local built: Orin.Built
	local view = Look.model(parent, "Orin", function(world)
		built = Orin.bust(nil)
		OrinView.still(built, nil, 0, CFrame.new(0, -4.6, 0))
		built.model.Parent = world
	end, Vector3.new(-2.6, 0.94, -8.4), Vector3.new(0, 0.82, 0), 29.6)
	-- (Its box is 1.3 times as tall as it's wide. The picture's square, and what sticks out at the sides is cut off.)
	view.AnchorPoint = Vector2.new(0.5, 0)
	view.Position = UDim2.fromScale(0.5, 0)
	view.Size = UDim2.fromScale(1.3, 1)
	return view, function(name: string)
		Orin.mood(built, name)
	end
end

return OrinView
