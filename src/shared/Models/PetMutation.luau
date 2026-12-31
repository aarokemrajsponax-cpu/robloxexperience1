--!strict
-- What one of the owner's shows leaves on a pet (Config.Mutations): bolts and a storm-dark coat, ice growing
-- out of its back, cracks with fire in them, or a ring and stars of its own; bubbles and a starfish, icing, flowers,
-- ghost fire and a pair of bat's wings, or a pair of antennae. It goes on over whatever the pet
-- is, golden and starlit ones too, wherever there's room for it: never on the face, which stays the pet's.

local Palette = require(script.Parent.Parent.Palette)
local PetPen = require(script.Parent.PetPen)

local PetMutation = {}

type Pen = PetPen.Pen
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local rad, sin, cos = math.rad, math.sin, math.cos
local LIT, ICE = PetPen.LIT, PetPen.ICE

local WHERE = { Body = true, Head = true, Dome = true, Bell = true, Shell = true, Well = true }
type Spot = { at: CFrame, size: Vector3, head: boolean, scale: number }

-- The great round shapes it's made of, joint by joint.
local function each(P: Pen, act: (s: Spot, n: number, joint: string) -> ())
	local names = {}
	for name in P.joints do
		table.insert(names, name)
	end
	table.sort(names)
	local n = 0
	for _, name in names do
		local joint = P.joints[name]
		local seen: { Spot } = {}
		for _, limb in joint.limbs do
			local s = limb.part.Size
			if WHERE[limb.part.Name] and s.X > 0.9 * joint.size then
				table.insert(seen, { at = limb.offset, size = s, head = limb.part.Name == "Head", scale = joint.size })
			end
		end
		for _, s in seen do
			P.on(name)
			n += 1
			act(s, n, name)
		end
	end
end

-- On the skin of a round shape, `way` from its middle: standing straight out of it, up its own Y.
local function skin(s: Spot, way: Vector3): CFrame
	local out = way.Unit
	local r = s.size / 2
	-- (Where the line out meets the shape, and which way that bit of it faces.)
	local far = 1 / math.sqrt((out.X / r.X) ^ 2 + (out.Y / r.Y) ^ 2 + (out.Z / r.Z) ^ 2)
	local at = out * far
	local face = V(at.X / r.X ^ 2, at.Y / r.Y ^ 2, at.Z / r.Z ^ 2).Unit
	local side = if math.abs(face.Z) > 0.9 then V(1, 0, 0) else V(0, 0, 1)
	local right = side:Cross(face).Unit
	local cf = s.at * CFrame.fromMatrix(at, right, face)
	return CF(cf.Position / s.scale) * cf.Rotation
end

local DRAW: { [string]: (P: Pen) -> () } = {}

-- A zigzag from one place to the next, each piece on the skin.
local function zigzag(P: Pen, s: Spot, name: string, ways: { Vector3 }, thick: number, colour: Color3)
	for k = 1, #ways - 1 do
		local a, b = skin(s, ways[k]), skin(s, ways[k + 1])
		local cf = CFrame.lookAt((a.Position + b.Position) / 2, b.Position, a.UpVector)
		local wide = thick * (1 - (k - 1) * 0.16)
		P.block(name, cf.X, cf.Y, cf.Z, wide, wide * 0.8, (b.Position - a.Position).Magnitude * 1.12, colour, LIT, cf.Rotation)
	end
end

-- Bolts on its sides and its chest, and three more standing in the air round it.
function DRAW.Shocked(P)
	local main, glow = Palette.Mutation.Shocked.main, Palette.Mutation.Shocked.glow
	each(P, function(s)
		local big = math.min(s.size.X, s.size.Z) / s.scale
		for side = -1, 1, 2 do
			if s.head then
				zigzag(P, s, "Bolt", { V(side * 0.7, 1, 0.3), V(side * 1, 0.5, 0.2), V(side * 0.84, 0.36, 0.6), V(side * 0.96, -0.2, 0.36) }, big * 0.09, glow)
			else
				zigzag(P, s, "Bolt", { V(side * 0.6, 0.8, -0.7), V(side * 0.9, 0.26, -0.72), V(side * 0.7, 0.16, -0.3), V(side * 1, -0.34, -0.2) }, big * 0.11, glow)
				zigzag(P, s, "Bolt", { V(side * 0.7, 0.8, 0.4), V(side * 1, 0.3, 0.7), V(side * 0.96, 0.1, 0.3), V(side * 0.8, -0.4, 0.7) }, big * 0.11, main)
			end
		end
	end)
	P.joint("coat", CF(0, 1.6, 0), 1 / (P.look.size or 1))
	for k = 0, 2 do
		local a = CFrame.Angles(0, k * rad(120) + 0.5, 0) * CF(0, 0, -2.5)
		local at = { V(0.3, 1.15, 0), V(-0.22, 0.28, 0), V(0.24, 0.12, 0), V(-0.3, -0.95, 0) }
		for j = 1, 3 do
			local from, to = a * at[j], a * at[j + 1]
			local cf = CFrame.lookAt((from + to) / 2, to, a.LookVector)
			P.block("Bolt", cf.X, cf.Y, cf.Z, 0.2 - j * 0.03, 0.1, (to - from).Magnitude * 1.12, if j == 2 then glow else main, LIT, cf.Rotation)
		end
	end
end

-- Ice, in clusters, along its back and between its ears.
local SHARDS: { { any } } = {
	{ V(0, 1, 0.16), 1, 0 }, { V(0.42, 0.95, 0.4), 0.62, 0.2 }, { V(-0.45, 0.92, 0.3), 0.7, -0.24 }, { V(0.16, 0.8, 0.85), 0.8, 0.1 },
	{ V(-0.3, 0.72, 0.95), 0.5, -0.2 }, { V(0.88, 0.5, 0.3), 0.46, 0.2 }, { V(-0.9, 0.46, 0.2), 0.42, -0.1 },
}
-- (And more of it round its feet.)
local ROUND = { { 0.5, 1.15 }, { 1.05, 0.7 }, { 1.7, 0.95 }, { 2.5, 0.66 }, { 3.6, 1.05 }, { 4.2, 0.6 }, { 4.9, 0.9 }, { 5.6, 0.7 } }
function DRAW.Frozen(P)
	each(P, function(s)
		local big = math.min(s.size.X, s.size.Y, s.size.Z) / s.scale
		for k, x in SHARDS do
			if not s.head or k <= 4 then
				local high = big * 0.42 * x[2] * (if s.head then 0.8 else 1)
				local cf = skin(s, x[1]) * A(x[3], 0, x[3]) * CF(0, high * 0.32, 0)
				P.block("Ice", cf.X, cf.Y, cf.Z, high * 0.36, high, high * 0.36, Palette.Mutation.Frozen.glow:Lerp(Palette.Mutation.Frozen.main, k % 3 * 0.3), ICE, cf.Rotation * A(0, rad(45), 0))
				-- (Its point: a smaller one, turned.)
				local tip = cf * CF(0, high * 0.56, 0)
				P.block("Ice", tip.X, tip.Y, tip.Z, high * 0.2, high * 0.34, high * 0.2, Palette.White, ICE, cf.Rotation)
			end
		end
	end)
	local whole = P.look.size or 1
	P.joint("frost", CF(0, (if P.look.float then -0.8 else 0.02) / whole, 0), 1 / whole)
	for k, x in ROUND do
		local cf = A(0, x[1], 0) * CF(0, x[2] * 0.36, -2.05) * A(rad(24), 0, 0)
		P.block("Ice", cf.X, cf.Y, cf.Z, x[2] * 0.3, x[2], x[2] * 0.3, Palette.Mutation.Frozen.glow:Lerp(Palette.Mutation.Frozen.main, k % 3 * 0.34), ICE, cf.Rotation * A(0, rad(45), 0))
	end
end

-- Cracks with fire in them, and flames off its back.
local CRACKS = {
	{ V(0.9, 0.62, -0.2), V(1, 0.12, 0.1), V(0.86, -0.36, -0.2) }, { V(-0.9, 0.6, 0), V(-1, 0.05, -0.24), V(-0.86, -0.4, 0.06) },
	{ V(0.5, 0.9, 0.5), V(0.1, 0.86, 0.8), V(0.4, 0.5, 1) }, { V(-0.4, 0.95, 0.1), V(-0.66, 0.72, 0.5), V(-0.4, 0.4, 1) },
	{ V(0.1, 0.72, -0.9), V(-0.24, 0.3, -1), V(0.16, -0.1, -1), V(-0.1, -0.5, -0.9) }, { V(-0.24, 0.3, -1), V(-0.66, 0.1, -0.8) }, { V(0.16, -0.1, -1), V(0.6, 0.06, -0.8) },
}
function DRAW.Molten(P)
	local hot, glow = Palette.Mutation.Molten.main, Palette.Mutation.Molten.glow
	each(P, function(s)
		local big = math.min(s.size.X, s.size.Y, s.size.Z) / s.scale
		for k, line in CRACKS do
			-- (The last three are down its chest.)
			if not s.head or k <= 4 then
				zigzag(P, s, "Crack", line, big * 0.1, if k % 2 == 0 then hot else glow)
			end
		end
		for k, way in { V(0, 1, 0.1), V(0.24, 1, 0.55), V(-0.26, 1, 0.5), V(0, 0.8, 1) } do
			local high = big * (if k == 1 then 0.5 else 0.34) * (if s.head then 0.7 else 1)
			local cf = skin(s, way) * CF(0, high * 0.3, 0)
			P.egg("Flame", cf.X, cf.Y, cf.Z, high * 0.46, high, high * 0.46, hot, LIT, cf.Rotation)
			local core = cf * CF(0, -high * 0.06, 0)
			P.egg("Flame", core.X, core.Y, core.Z, high * 0.3, high * 0.74, high * 0.56, glow, LIT, cf.Rotation)
		end
	end)
end

-- Stars on it, and a ring of its own with two small worlds going round.
local STARS = { V(0.6, 0.72, 0.1), V(-0.72, 0.62, 0.2), V(0.95, 0.1, 0.1), V(-0.95, 0.24, 0.3), V(0.2, 0.96, 0.3), V(0.78, 0.4, 0.68), V(-0.5, 0.74, 0.64), V(0.1, 0.4, 1) }
function DRAW.Cosmic(P)
	local main, glow = Palette.Mutation.Cosmic.main, Palette.Mutation.Cosmic.glow
	each(P, function(s, n)
		for k, way in STARS do
			local cf = skin(s, way)
			local wide = (if (k + n) % 3 == 0 then 0.24 else 0.13)
			P.block("Star", cf.X, cf.Y, cf.Z, wide, 0.05, wide, if k % 2 == 0 then Palette.White else glow, LIT, cf.Rotation * A(0, rad(45), 0))
		end
	end)
	local whole = P.look.size or 1
	P.joint("coat", CF(0, 1.35, 0.1) * A(rad(-15), 0, rad(9)), 1 / whole)
	P.hoop("Orbit", 5.3, 0.12, CF(), main, 22, LIT)
	P.hoop("Orbit", 4.7, 0.06, CF(), glow, 22, LIT)
	for k, s in { 0.52, 0.34 } do
		local a = k * 2.5
		P.egg("World", sin(a) * 2.65, 0, cos(a) * 2.65, s, s, s, if k == 1 then Palette.Gold else glow, if k == 1 then PetPen.METAL else LIT)
	end
end

-- Antennae, soft round spots that glow, and a small ring of light under it, as if it had only just been put down.
local SPOTS: { { any } } = {
	{ V(0.86, 0.6, 0.1), 0.3 }, { V(0.96, 0.12, 0.42), 0.2 }, { V(0.62, 0.86, 0.5), 0.17 }, { V(-0.9, 0.42, -0.08), 0.27 }, { V(-0.7, 0.8, 0.34), 0.2 },
	{ V(-0.98, -0.06, 0.36), 0.16 }, { V(0.2, 0.62, 1), 0.3 }, { V(-0.42, 0.3, 1), 0.2 }, { V(0.5, 0.1, 1), 0.15 },
}
function DRAW.Alien(P)
	local main, glow = Palette.Mutation.Alien.main, Palette.Mutation.Alien.glow
	local top: Spot? = nil
	local joint = ""
	each(P, function(s, n, name)
		local big = math.min(s.size.X, s.size.Y, s.size.Z) / s.scale
		for k, x in SPOTS do
			if not s.head or k == 3 or k == 5 or k >= 7 then
				local cf = skin(s, x[1])
				local wide = big * x[2] * (if s.head then 0.7 else 1)
				P.egg("Spot", cf.X, cf.Y, cf.Z, wide, wide * 0.24, wide, if (k + n) % 3 == 0 then glow else main, LIT, cf.Rotation)
			end
		end
		-- (On its head, or on whatever's highest.)
		if s.head or not top then
			top, joint = s, name
		end
	end)
	if top then
		P.on(joint)
		local s = top :: Spot
		local big = math.min(s.size.X, s.size.Y, s.size.Z) / s.scale
		for side = -1, 1, 2 do
			local foot = skin(s, V(side * 0.3, 1, -0.14))
			local function at(x: number, y: number, z: number): Vector3
				return foot.Position + V(side * x, y, z) * big
			end
			P.chain("Stalk", { at(0, -0.06, 0), at(0.08, 0.24, -0.02), at(0.2, 0.44, -0.1), at(0.36, 0.54, -0.2) }, big * 0.1, big * 0.07, P.dark, nil, PetPen.SOFT)
			local tip = at(0.42, 0.58, -0.24)
			P.egg("Bobble", tip.X, tip.Y, tip.Z, big * 0.27, big * 0.27, big * 0.27, glow, LIT)
		end
	end
	-- (With the ring a fine pet has already, or where it would be: it stays on the ground, whatever the pet does.)
	if P.joints.ring then
		P.on("ring")
	else
		local whole = P.look.size or 1
		P.joint("ring", CF(0, (if P.look.float then -0.78 else 0.06) / whole, 0), 1 / whole)
	end
	P.hoop("Orbit", 4.4, 0.13, CF(), main, 24, LIT)
	P.hoop("Orbit", 3.5, 0.07, CF(0, 0.02, 0), glow, 20, LIT)
end

-- Bubbles on it and round it, and a starfish that's come along. (Everything from here on is called "Trim": it
-- keeps its own colour, whatever the pet's cast in.)
local CLEAR = { fade = 0.42, shine = 0.28, shadow = false }
local function trim(P: Pen, cf: CFrame, x: number, y: number, z: number, colour: Color3, look: any)
	P.egg("Trim", cf.X, cf.Y, cf.Z, x, y, z, colour, look, cf.Rotation)
end
local function bubble(P: Pen, at: CFrame, wide: number)
	trim(P, at, wide, wide, wide, Palette.Mutation.Bubbly.glow, CLEAR)
	trim(P, at * CF(-wide * 0.2, wide * 0.3, -wide * 0.2), wide * 0.24, wide * 0.24, wide * 0.24, Palette.White, LIT)
end
local BUBBLES: { { any } } = {
	{ V(-0.6, 0.95, 0), 0.34 }, { V(-0.86, 0.6, 0.1), 0.22 }, { V(-0.3, 1, 0.26), 0.2 }, { V(0.3, 0.9, 0.7), 0.3 }, { V(-0.5, 0.7, 0.8), 0.36 }, { V(0.95, 0.4, 0.5), 0.24 }, { V(-0.95, 0.2, 0.4), 0.3 },
}
function DRAW.Bubbly(P)
	each(P, function(s)
		local big = math.min(s.size.X, s.size.Y, s.size.Z) / s.scale
		for k, x in BUBBLES do
			if not s.head or k <= 5 then
				bubble(P, skin(s, x[1]) * CF(0, big * x[2] * 0.2, 0), big * x[2])
			end
		end
		if s.head then
			local star = skin(s, V(0.72, 0.9, -0.12)) * CF(0, big * 0.03, 0)
			for k = 1, 5 do
				trim(P, star * A(0, k * rad(72), 0) * CF(0, 0, -big * 0.12) * A(rad(-10), 0, 0), big * 0.15, big * 0.12, big * 0.32, Palette.Orange, PetPen.SOFT)
			end
			trim(P, star * CF(0, big * 0.04, 0), big * 0.1, big * 0.1, big * 0.1, Palette.Yellow, PetPen.SOFT)
		end
	end)
	P.joint("coat", CF(0, 1.5, 0), 1 / (P.look.size or 1))
	for k, x in { { 0.6, 0.5 }, { -0.3, 0.32 }, { 1, 0.4 }, { 0.1, 0.24 }, { -0.7, 0.44 }, { 1.4, 0.26 } } do
		bubble(P, A(0, k * rad(60), 0) * CF(0, x[1], -2.4 + k % 2 * 0.4), x[2])
	end
end

-- Icing, run down over the top of it, with sprinkles; and a lollipop behind its ear.
local SPRINKLES = { V(0.3, 1, -0.1), V(-0.34, 1, 0.1), V(0.5, 0.8, 0.5), V(-0.1, 0.9, 0.5), V(-0.6, 0.76, 0.4), V(0.16, 0.7, 0.9), V(0.66, 0.9, 0), V(-0.7, 0.9, -0.1), V(0, 1, -0.3) }
function DRAW.Candied(P)
	local icing, pink = Palette.Mutation.Candied.glow, Palette.Mutation.Candied.main
	local tints = { rgb(120, 226, 190), Palette.Yellow, rgb(232, 62, 82) }
	each(P, function(s)
		local r = s.size / 2 / s.scale
		local big = math.min(r.X, r.Y, r.Z) * 2
		local mid = CF(s.at.Position / s.scale) * s.at.Rotation
		-- (On its head it stops short of the brow.)
		local cap = mid * CF(0, r.Y * (if s.head then 0.42 else 0.22), r.Z * (if s.head then 0.06 else 0))
		trim(P, cap, r.X * (if s.head then 1.72 else 1.93), r.Y * (if s.head then 1.34 else 1.68), r.Z * (if s.head then 1.76 else 1.93), icing, PetPen.SOFT)
		for k = 1, 9 do
			local a = k * rad(40) + 0.2
			local low = if s.head then (if cos(a) < -0.3 then 0.95 else 0.55) else 0.32
			trim(P, skin(s, V(sin(a), low - k % 2 * 0.08, cos(a))), big * 0.2, big * 0.13, big * (if k % 2 == 0 then 0.32 else 0.22), icing, PetPen.SOFT)
		end
		for k, way in SPRINKLES do
			local cf = skin(s, way) * CF(0, big * 0.05, 0) * A(0, k * 1.7, 0)
			P.block("Trim", cf.X, cf.Y, cf.Z, big * 0.055, big * 0.05, big * 0.17, tints[k % 3 + 1], PetPen.SOFT, cf.Rotation)
		end
		if s.head then
			local pop = skin(s, V(0.66, 0.9, 0.24)) * CF(0, -big * 0.04, 0)
			trim(P, pop * CF(0, big * 0.16, 0), big * 0.05, big * 0.5, big * 0.05, Palette.White, PetPen.SOFT)
			trim(P, pop * CF(0, big * 0.44, 0), big * 0.4, big * 0.4, big * 0.12, pink, PetPen.SOFT)
			for k = 1, 3 do
				trim(P, pop * CF(0, big * 0.44, 0) * A(0, 0, k * rad(60)), big * 0.05, big * 0.37, big * 0.14, Palette.White, PetPen.SOFT)
			end
		end
	end)
end

-- Flowers and leaves growing on its back, and a crown of petals.
local function flower(P: Pen, at: CFrame, wide: number, petal: Color3)
	for k = 1, 5 do
		trim(P, at * A(0, k * rad(72), 0) * CF(0, wide * 0.1, -wide * 0.29) * A(rad(24), 0, 0), wide * 0.36, wide * 0.1, wide * 0.46, petal, PetPen.SOFT)
	end
	trim(P, at * CF(0, wide * 0.1, 0), wide * 0.26, wide * 0.2, wide * 0.26, Palette.Yellow, PetPen.SOFT)
end
local GROWS: { { any } } = { { V(0.1, 1, 0.1), 0.56 }, { V(-0.62, 0.8, 0.5), 0.46 }, { V(0.6, 0.72, 0.66), 0.5 }, { V(0.96, 0.4, -0.1), 0.42 }, { V(-0.96, 0.36, -0.2), 0.42 } }
function DRAW.Blooming(P)
	local main, pale = Palette.Mutation.Blooming.main, Palette.Mutation.Blooming.glow
	local leaf = rgb(104, 182, 92)
	each(P, function(s)
		local big = math.min(s.size.X, s.size.Y, s.size.Z) / s.scale
		local function sprig(at: CFrame, wide: number, petal: Color3, turn: number)
			flower(P, at, wide, petal)
			for side = -1, 1, 2 do
				trim(P, at * A(0, turn + side * 0.9, 0) * CF(0, wide * 0.04, -wide * 0.62), wide * 0.26, wide * 0.1, wide * 0.66, leaf, PetPen.SOFT)
			end
		end
		if s.head then
			local top = skin(s, V(0, 1, 0.1))
			for k = 1, 7 do
				trim(P, top * A(0, k * rad(360 / 7), 0) * CF(0, big * 0.13, -big * 0.22) * A(rad(-26), 0, 0), big * 0.19, big * 0.36, big * 0.07, if k % 2 == 0 then pale else main, PetPen.SOFT)
			end
			sprig(skin(s, V(-0.72, 0.8, -0.16)), big * 0.44, main, 1.9)
			return
		end
		for k, x in GROWS do
			sprig(skin(s, x[1]), big * x[2], if k % 2 == 0 then pale else main, k)
		end
	end)
end

-- Ghost fire off its back, a small pair of bat's wings, and a ghost no bigger than an apple that follows it about.
function DRAW.Haunted(P)
	local hot, cold = Palette.Mutation.Haunted.main, Palette.Mutation.Haunted.glow
	local dark = rgb(62, 44, 92)
	local winged = false
	each(P, function(s)
		local big = math.min(s.size.X, s.size.Y, s.size.Z) / s.scale
		for k, way in { V(0, 1, 0.3), V(0.5, 0.8, 0.8), V(-0.5, 0.8, 0.7), V(0.06, 0.5, 1) } do
			if not s.head or k == 1 then
				local high = big * (if k == 1 then 0.5 else 0.36)
				local cf = skin(s, way) * CF(0, high * 0.3, 0)
				trim(P, cf, high * 0.44, high, high * 0.44, if k % 2 == 1 then rgb(96, 226, 140) else hot, LIT)
				trim(P, cf * CF(0, -high * 0.08, 0), high * 0.3, high * 0.66, high * 0.52, if k % 2 == 1 then cold else Palette.Yellow, LIT)
			end
		end
		if not s.head and not winged then
			winged = true
			for side = -1, 1, 2 do
				local at, w = skin(s, V(side * 0.62, 0.9, 0.1)).Position, big * 0.66
				local up, tip, low = at + V(side * 0.5, 1.05, 0.25) * w, at + V(side * 1.5, 0.72, 0.5) * w, at + V(side * 0.72, 0.16, 0.45) * w
				P.skin("Trim", at, up, low, dark)
				P.skin("Trim", up, tip, low, dark)
				P.bone("Trim", at, up, w * 0.13, dark, PetPen.SOFT)
				P.bone("Trim", up, tip, w * 0.1, dark, PetPen.SOFT)
			end
		end
	end)
	P.joint("coat", CF(0, 0.9, 0), 1 / (P.look.size or 1))
	local ghost = CF(0, 0, -2.4) * A(0, rad(25), 0)
	trim(P, ghost, 0.66, 0.78, 0.66, Palette.White, PetPen.SOFT)
	for k = -1, 1 do
		trim(P, ghost * CF(k * 0.21, -0.36, 0.04), 0.24, 0.42, 0.32, Palette.White, PetPen.SOFT)
	end
	for side = -1, 1, 2 do
		trim(P, ghost * CF(side * 0.14, 0.06, -0.3), 0.13, 0.22, 0.1, Palette.Ink, PetPen.SOFT)
	end
end

function PetMutation.build(P: Pen)
	local draw = if P.mutation then DRAW[P.mutation] else nil
	if draw then
		draw(P)
	end
end

return PetMutation
