--!strict
-- What one of the owner's shows leaves on a pet (Config.Mutations): bolts and a storm-dark coat, ice growing
-- out of its back, cracks with fire in them, or a ring and stars of its own. It goes on over whatever the pet
-- is, golden and starlit ones too, wherever there's room for it: never on the face, which stays the pet's.

local Palette = require(script.Parent.Parent.Palette)
local PetPen = require(script.Parent.PetPen)

local PetMutation = {}

type Pen = PetPen.Pen
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos = math.rad, math.sin, math.cos
local LIT, ICE = PetPen.LIT, PetPen.ICE

local WHERE = { Body = true, Head = true, Dome = true, Bell = true, Shell = true, Well = true }
type Spot = { at: CFrame, size: Vector3, head: boolean, scale: number }

-- The great round shapes it's made of, joint by joint.
local function each(P: Pen, act: (s: Spot, n: number) -> ())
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
			act(s, n)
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

function PetMutation.build(P: Pen)
	local draw = if P.mutation then DRAW[P.mutation] else nil
	if draw then
		draw(P)
	end
end

return PetMutation
