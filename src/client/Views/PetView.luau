--!strict
-- A pet that's alive: it breathes, looks about, blinks, wags and flaps, and gets about the way its kind
-- does (a pony trots, a hare bounds, a penguin waddles, a jellyfish blooms). Moved by a few joints rather
-- than part by part, so a base full of them costs little. The rarest are lit, and sparkle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Rig = require(script.Parent.Rig)
local Shaft = require(script.Parent.Shaft)

local PetView = {}
PetView.calm = false -- (Settings: fewer sparks)

local sin, cos = math.sin, math.cos
local STILL = CFrame.new()
local HEAD = { "head", "eyes", "earL", "earR", "horns", "mane", "crown" }
local GROUND = { ring = true, aura = true, shaft = true, orbit = true }

-- An arm or a ribbon that sways about where it hangs from: `out` leans it away from the middle.
type Sway = { weld: Weld, base: CFrame, out: Vector3, late: number }
export type View = {
	model: Model, rig: Rig.Rig, seed: number, id: string, finish: string?, float: number, size: number, sparks: ParticleEmitter?, rate: number,
	gait: string,
	top: number, -- how high it reaches
	wag: number, -- how far its tail swings: a fan of tails less than a thin one
	blink: number, -- how far the eyes sink to shut
	head: { Rig.Joint }, -- what turns with its head...
	neck: CFrame?, -- ...and about where
	sways: { Sway },
	last: number, -- when it was last moved
	roll: number, -- (the panda's: how far over it is)
	moved: boolean, -- its legs aren't where they rest
	heed: number, -- how far it has turned to look at you, 0 to 1...
	aim: Vector2, -- ...where you are from its nose (across, up)...
	glad: number, -- ...and when it last jumped up at seeing you
}
-- `lit`: with its light and sparks, if it's fine enough to have any. `shaft`: with a pillar of light
-- this tall. `size`: times as big.
-- `soft`: that pillar half as bright (on the stands, where they're side by side).
-- `plain`: without what goes round it and stands up from its ring (for the ones at the back).
export type How = { lit: boolean?, shaft: number?, soft: boolean?, size: number?, plain: boolean? }

-- The light a pet gives off.
function PetView.glow(id: string, coat: string?): Color3
	local finish, mutation = Pets.split(coat)
	local f = if mutation then Palette.Mutation[mutation].main elseif finish == "Gold" then Palette.Yellow elseif finish == "Starlit" then Color3.fromRGB(170, 196, 255) else nil
	local pet = Pets.byId[id]
	return f or (if pet then Palette.Rarity[pet.rarity].glow else Palette.White)
end

function PetView.make(id: string, parent: Instance?, finish: string?, how: How?): View
	local built = Pet.build(id, CFrame.new(), nil, finish)
	local h: How = how or {}
	local size = h.size or 1
	local show, colour = Pets.show(id, finish), PetView.glow(id, finish)
	if h.plain then
		for _, name in { "aura", "orbit" } do
			local j = built.joints[name]
			if j then
				for _, limb in j.limbs do
					limb.part:Destroy()
				end
				built.joints[name] = nil
			end
		end
	end
	if size ~= 1 then
		for _, d in built.model:GetDescendants() do
			if d:IsA("BasePart") then
				-- (Never thinner than Roblox makes anything.)
				d.Size = (d.Size * size):Max(Vector3.one * 0.05)
				d.CFrame = d.CFrame - d.CFrame.Position * (1 - size)
			end
		end
	end
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	for name, j in built.joints do
		local parts: { BasePart } = {}
		for _, limb in j.limbs do
			table.insert(parts, limb.part)
		end
		joints[name] = { base = j.base - j.base.Position * (1 - size), parts = parts }
	end
	local sparks: ParticleEmitter? = nil
	if h.shaft and show >= 2 then
		-- (Behind it: a white pet with a light through the middle of it is only a white light.)
		joints.shaft = { base = CFrame.new(0, 0, 1.7 * size), parts = { Shaft.make(built.model, colour, 2.2 + show * 0.3, h.shaft, if h.soft then "soft" else nil).part } }
	end
	if h.lit and show >= 1 then
		Kit.light(built.root, colour, 0.5 + math.min(show, 2) * 0.3, 7 + show * 2)
		local box = Kit.block(built.model, "Glory", Vector3.new(4.4, 4.6, 4.4) * size, CFrame.new(0, 2.2 * size, 0), colour, { fade = 1, shadow = false })
		local e = Instance.new("ParticleEmitter")
		e.Name = "Sparks"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(colour, Palette.White)
		e.LightEmission = 0.9
		e.Lifetime = NumberRange.new(0.9, 1.7)
		e.Speed = NumberRange.new(0.3, 1.2)
		e.Acceleration = Vector3.new(0, 1.6, 0)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.34 * size), NumberSequenceKeypoint.new(1, 0) })
		e.Rate = 2 + show * 4
		e.Parent = box
		sparks = e
		-- Its aura: a slow mist of light, rising off it.
		if show >= 2 then
			local mist = Instance.new("ParticleEmitter")
			mist.Name = "Aura"
			mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
			mist.Color = ColorSequence.new(colour, Palette.Rarity[(Pets.byId[id] or Pets.list[1]).rarity].main)
			mist.LightEmission = 1
			mist.LightInfluence = 0
			mist.Lifetime = NumberRange.new(1.2, 2)
			mist.Speed = NumberRange.new(0.6, 1.4)
			mist.SpreadAngle = Vector2.new(14, 14)
			mist.Rotation = NumberRange.new(0, 360)
			mist.RotSpeed = NumberRange.new(-24, 24)
			mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * size), NumberSequenceKeypoint.new(0.5, 2.3 * size), NumberSequenceKeypoint.new(1, 1.4 * size) })
			mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(1, 1) })
			mist.Rate = show * 2
			mist.ZOffset = -1.5
			mist.Parent = box
		end
	end
	local rig = Rig.bind(built.model, built.root, joints)
	built.model.Parent = parent
	local about = Pets.byId[id]
	local head: { Rig.Joint } = {}
	for _, name in HEAD do
		if rig.joints.head and rig.joints[name] then
			table.insert(head, rig.joints[name])
		end
	end
	local sways: { Sway } = {}
	for name, joint in rig.joints do
		local n = tonumber(string.match(name, "^sway(%d+)$"))
		if n then
			local p = joint.base.Position
			local flat = Vector3.new(p.X, 0, p.Z)
			local out = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
			table.insert(sways, { weld = joint.weld, base = joint.base, out = Vector3.new(-out.Z, 0, out.X), late = n * 0.9 })
		end
	end
	local wide, tail = 0, built.joints.tail
	if tail then
		for _, limb in tail.limbs do
			wide = math.max(wide, math.abs(limb.offset.Position.X))
		end
	end
	return {
		model = built.model, rig = rig, seed = math.random() * 20, id = id, finish = finish, float = if about and about.look.float then 0.85 * size else 0, size = size, sparks = sparks, rate = 2 + show * 4,
		gait = built.gait, top = built.top * size, wag = if wide > 1 then 0.4 else 1, blink = (if built.joints.eyes then built.joints.eyes.size else 1) * 0.36 * size,
		head = head, neck = if rig.joints.head then rig.joints.head.base else nil, sways = sways, last = 0, roll = 0, moved = true, heed = 0, aim = Vector2.zero, glad = -math.huge,
	}
end

-- A joint moved about its pet's own middle (`by`), and then about itself.
local function put(joint: Rig.Joint?, by: CFrame, turn: CFrame)
	if joint then
		joint.weld.C0 = by * joint.base * turn
	end
end
local function step(joint: Rig.Joint?, swing: number)
	if joint then
		joint.weld.C0 = joint.base * CFrame.Angles(swing, 0, 0)
	end
end
local function lift(joint: Rig.Joint?, high: number)
	if joint then
		joint.weld.C0 = joint.base * CFrame.new(0, high, 0)
	end
end

-- How each kind gets about --------------------------------------------------------------------------------

-- `step`: how quick its steps are. `bob`: how far each one lifts it. `rock`: how it tips from side to side,
-- `dip`: and to and fro. `lean`: how far it leans into a run, `rise`: and takes off for it.
-- `beat`, `span`: its wings, how quick and how wide, at rest and on the go. `turn`: they fan like a moth's
-- (the rest rise and fall).
type Gait = { step: number, bob: number, rock: number?, dip: number?, lean: number?, rise: number?, beat: { number }?, span: { number }?, turn: boolean? }
local GAITS: { [string]: Gait } = {
	trot = { step = 10, bob = 0.14, dip = 0.03, beat = { 2.2, 9 }, span = { 0.08, 0.34 } },
	sit = { step = 9, bob = 0.8, dip = 0.17 },
	hop = { step = 8.4, bob = 1.1, dip = 0.2, beat = { 2.2, 16 }, span = { 0.04, 0.24 } },
	scurry = { step = 17, bob = 0.14, rock = 0.07 },
	waddle = { step = 9, bob = 0.12, rock = 0.15, beat = { 2, 9 }, span = { 0.06, 0.24 } },
	roll = { step = 7, bob = 0.1 },
	wriggle = { step = 9, bob = 0.05 },
	soar = { step = 5, bob = 0.16, lean = 0.2, rise = 0.9, beat = { 2.2, 10 }, span = { 0.09, 0.42 } },
	flutter = { step = 4, bob = 0.2, lean = 0.12, beat = { 4.4, 15 }, span = { 0.24, 0.6 }, turn = true },
	glide = { step = 3, bob = 0.12, lean = 0.13, rise = 0.2, beat = { 1.6, 5 }, span = { 0.05, 0.22 } },
	ray = { step = 3, bob = 0.2, lean = 0.12, beat = { 1.7, 4.6 }, span = { 0.17, 0.32 } },
	swim = { step = 4, bob = 0.16, dip = 0.08, rise = 0.3, beat = { 1.8, 6 }, span = { 0.12, 0.4 } },
	coil = { step = 6, bob = 0.05, rock = 0.05 },
	pulse = { step = 3, bob = 0.3, lean = 0.16 },
	swirl = { step = 3, bob = 0.14, lean = 0.12 },
}

-- Holds its wings this far up (below nought: down), for one that's being flown by hand. (For client/Phone.)
function PetView.flap(view: View, lift: number)
	local g = GAITS[view.gait] or GAITS.waddle
	if view.rig.joints.wingL then
		if g.turn then
			Rig.turn(view.rig, "wingL", CFrame.Angles(0, lift * 0.8, 0))
			Rig.turn(view.rig, "wingR", CFrame.Angles(0, -lift * 0.8, 0))
		else
			Rig.turn(view.rig, "wingL", CFrame.Angles(0, 0, -math.max(lift, -0.35)))
			Rig.turn(view.rig, "wingR", CFrame.Angles(0, 0, math.max(lift, -0.35)))
		end
	end
end

-- `at`: where its feet are, and which way it faces. `joy`: 0 at rest, up to 0.7 on the go (0.7 is a run), and
-- 1 jumping about. `you`: somebody's face, for it to look up at once they're near.
local NOTICE, TURN = 15, 2 -- how near, and how far round it can see
function PetView.pose(view: View, at: CFrame, now: number, joy: number?, you: Vector3?)
	local rig = view.rig
	local joints = rig.joints
	local g = GAITS[view.gait] or GAITS.waddle
	local t, j = now + view.seed, joy or 0
	local dt = math.clamp(now - view.last, 0, 0.1)
	view.last = now
	local happy = math.clamp((j - 0.72) / 0.28, 0, 1)
	local walk = math.min(1, j / 0.7) * (1 - happy)
	-- (Left to itself it does a little of it all the same, every quarter of a minute or so.)
	local whim = (t * 0.062) % 1
	if whim < 0.08 and walk < 0.1 then
		happy = math.max(happy, sin(whim / 0.08 * math.pi) * 0.75)
	end
	-- (Somebody's there: it turns to them, and the first it sees of them it jumps up.)
	local seen = 0
	if you then
		local p = at:PointToObjectSpace(you)
		local flat = math.sqrt(p.X * p.X + p.Z * p.Z)
		local across = math.atan2(-p.X, -p.Z)
		if flat < NOTICE * math.max(1, view.size) and flat > 0.5 and math.abs(across) < TURN then
			seen = 1
			local want = Vector2.new(math.clamp(across, -1.05, 1.05), math.clamp(math.atan2(p.Y - view.top * 0.7, flat), -0.35, 0.5))
			view.aim = if view.heed < 0.05 then want else view.aim:Lerp(want, math.min(1, dt * 7))
			if view.heed < 0.05 and now - view.glad > 20 then
				view.glad = now
				if view.sparks then
					view.sparks:Emit(if PetView.calm then 3 else 10)
				end
			end
		end
	end
	view.heed += (seen - view.heed) * math.min(1, dt * 5)
	if now - view.glad < 0.95 and walk < 0.1 then
		happy = math.max(happy, sin((now - view.glad) / 0.95 * math.pi))
	end
	if view.sparks then
		view.sparks.Rate = if PetView.calm then view.rate / 3 else view.rate
	end
	local breath = sin(t * 2.2)
	local s = t * g.step
	local swing = sin(s)
	local hop = math.abs(sin(t * 7)) * happy
	local bound = view.gait == "hop" or view.gait == "sit"

	-- Where it is, and how it leans.
	local up = hop * 0.9 + math.abs(swing) * g.bob * walk + (g.rise or 0) * walk
	if view.float > 0 then
		up += view.float / view.size + sin(t * 1.6) * 0.16
	end
	up *= view.size
	local pitch = (g.dip or 0) * walk * (if bound then cos(s) * math.sign(swing) else sin(s * 2)) - (g.lean or 0) * walk
	local tip = swing * (g.rock or 0) * walk + sin(t * 7) * happy * 0.06
	-- (It looks somewhere new every few seconds.)
	local beat = t * 0.45
	local from, to = math.noise(math.floor(beat) * 7.13, view.seed) * 1.3, math.noise(math.floor(beat + 1) * 7.13, view.seed) * 1.3
	local x = math.clamp((beat % 1) * 5, 0, 1)
	local look = (from + (to - from) * x * x * (3 - 2 * x)) * (1 - math.max(walk, happy) * 0.7)
	local raise = view.aim.Y * view.heed * (1 - walk)
	look += (view.aim.X - look) * view.heed * (1 - walk)
	local neck = view.neck
	-- (No neck to speak of: the whole of it turns.)
	local face = if neck then 0 else look * 0.45
	if view.gait == "wriggle" or view.gait == "scurry" then
		face += sin(s * 0.5) * 0.14 * walk
	end
	local lean = CFrame.new(0, up, 0) * CFrame.Angles(pitch, face, tip)
	rig.root.CFrame = at * lean

	-- What's round it stays level, and on the ground, whatever it does.
	if joints.ring or joints.shaft then
		local level = lean:Inverse()
		local ground = level * CFrame.new(0, view.float, 0)
		put(joints.ring, ground, CFrame.Angles(0, t * 0.5, 0))
		put(joints.aura, ground * CFrame.new(0, sin(t * 2.6) * 0.1 - 0.05, 0), CFrame.Angles(0, -t * 0.7, 0))
		put(joints.shaft, level, STILL)
		put(joints.orbit, level * CFrame.new(0, up + sin(t * 1.4) * 0.12, 0), CFrame.Angles(0, -t * 0.9, 0))
	end
	Rig.turn(rig, "coat", CFrame.new(0, sin(t * 1.4) * 0.1, 0) * CFrame.Angles(0, t * 0.8, 0))
	Rig.turn(rig, "halo", CFrame.new(0, sin(t * 1.9) * 0.08, 0) * CFrame.Angles(0, t * 0.5, 0))
	Rig.turn(rig, "body", CFrame.new(0, breath * 0.025 * view.size, 0))

	-- Everything on the head turns about the head's own middle.
	if neck then
		local nod = breath * 0.03 - hop * 0.14 - pitch * 0.6 + raise
		local about = neck * CFrame.Angles(nod, look, sin(t * 0.9) * 0.05 * (1 + view.heed * 1.6) - tip * 0.7) * neck:Inverse()
		for _, joint in view.head do
			joint.weld.C0 = about * joint.base
		end
	end
	local flick = math.max(0, sin(t * 1.3)) ^ 12 * 0.25 + (hop + math.abs(swing) * walk * 0.5) * 0.2
	local ears, eyes = joints, joints.eyes
	if ears.earL then
		ears.earL.weld.C0 *= CFrame.Angles(0, 0, flick)
	end
	if ears.earR then
		ears.earR.weld.C0 *= CFrame.Angles(0, 0, -flick)
	end
	-- (A blink: the eyes sink into the face for a moment.)
	if eyes and (t * 0.31) % 1 < 0.035 then
		eyes.weld.C0 = (if neck then eyes.weld.C0 else eyes.base) * CFrame.new(0, 0, view.blink)
	elseif eyes and not neck then
		eyes.weld.C0 = eyes.base
	end

	-- Its tail: wagged, or for a swimmer beaten up and down.
	if view.gait == "swim" then
		Rig.turn(rig, "tail", CFrame.Angles(sin(t * (2 + walk * 5)) * (0.12 + walk * 0.16), 0, 0))
	else
		local most = view.wag * (0.3 + walk * 0.1 + happy * 0.3)
		Rig.turn(rig, "tail", CFrame.Angles(0, (sin(t * 3) * (1 - math.max(walk, happy)) + sin(t * 9) * walk * (1 - happy) + sin(t * 13) * happy) * most, 0))
	end

	-- Its wings. (Rest and flight are two beats, one fading into the other: a beat that changed its pace
	-- would stutter.)
	local pace, span = g.beat, g.span
	if pace and span and joints.wingL then
		local go = math.max(walk, happy)
		local flap = sin(t * pace[1]) * span[1] * (1 - go) + sin(t * pace[2]) * span[2] * go
		if g.turn then
			Rig.turn(rig, "wingL", CFrame.Angles(0, flap, 0))
			Rig.turn(rig, "wingR", CFrame.Angles(0, -flap, 0))
		else
			-- (Never down through its own side.)
			local lift = flap + span[2] * go * 0.6
			Rig.turn(rig, "wingL", CFrame.Angles(0, 0, -lift))
			Rig.turn(rig, "wingR", CFrame.Angles(0, 0, lift))
		end
	end

	-- Its legs and arms, only while they've something to do.
	local busy = walk > 0.02 or happy > 0.02 or view.float > 0
	if busy or view.moved then
		view.moved = busy
		if bound then
			-- (Together: the front ones reach, and the back ones push.)
			local reach = cos(s) * math.sign(swing) * walk * 0.5
			step(joints.legFL, reach)
			step(joints.legFR, reach)
			step(joints.legBL, -reach * 0.7)
			step(joints.legBR, -reach * 0.7)
		elseif view.gait == "waddle" then
			lift(joints.legBL, math.max(0, swing) * walk * 0.26 * view.size)
			lift(joints.legBR, math.max(0, -swing) * walk * 0.26 * view.size)
		else
			-- (Corner to corner; and one that floats paddles a little even so.)
			local stride = swing * walk * 0.55 + (if view.float > 0 then sin(t * 1.7) * 0.1 * (1 - walk) else 0) + sin(t * 14) * happy * 0.2
			step(joints.legFL, stride)
			step(joints.legBR, stride)
			step(joints.legFR, -stride)
			step(joints.legBL, -stride)
		end
		local wave = sin(t * 14) * happy * 0.3
		step(joints.armL, swing * walk * 0.12 + wave)
		step(joints.armR, swing * walk * -0.12 + wave)
	end

	-- Tentacles and ribbons, one a little after another.
	for _, a in view.sways do
		local wave = if view.gait == "pulse" then sin(t * 3 - a.late * 0.2) * 0.1 + happy * 0.16 else sin(t * 1.5 + a.late) * (0.09 + happy * 0.12)
		a.weld.C0 = a.base * CFrame.fromAxisAngle(a.out, wave) * CFrame.Angles(walk * 0.24, sin(t * 1.1 + a.late * 1.7) * 0.12, 0)
	end

	-- A panda doesn't walk. It goes head over heels, and always finishes the one it's started.
	if view.gait == "roll" and (walk > 0.15 or happy > 0.1 or view.roll > 0) then
		view.roll += dt * (4.5 + walk * 3)
		if view.roll >= math.pi * 2 then
			view.roll = if walk > 0.15 then view.roll - math.pi * 2 else 0
		end
		local over = CFrame.new(0, 1.7 * view.size, 0) * CFrame.Angles(-view.roll, 0, 0) * CFrame.new(0, -1.7 * view.size, 0)
		for name, joint in joints do
			if not GROUND[name] then
				joint.weld.C0 = over * joint.weld.C0
			end
		end
	end
end

return PetView
