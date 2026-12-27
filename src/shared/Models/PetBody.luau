--!strict
-- The bodies pets come in: one that trots, one that sits, one that floats, each drawn round the same face
-- (Models/PetFace). A pet's look names its body (Shared/Pets), and nearly every pet has one to itself: what
-- they share is how a leg is made, or a wing (Models/PetLimbs), not how they stand.
--
-- Feet at nought, facing -Z, about three and a half studs tall. What moves is a joint: head, eyes, ears,
-- tail, wings, and legs (legFL, legFR, legBL, legBR) or arms (armL, armR). `P.gait` says how it gets about.

local Palette = require(script.Parent.Parent.Palette)
local PetFace = require(script.Parent.PetFace)
local PetLimbs = require(script.Parent.PetLimbs)
local PetPen = require(script.Parent.PetPen)

type Pen = PetPen.Pen
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos = math.rad, math.sin, math.cos
local rgb = Color3.fromRGB
local shade = Palette.shade
local Neon = Enum.Material.Neon
local LIT, METAL, SOFT = PetPen.LIT, PetPen.METAL, PetPen.SOFT
local SIDES = { -1, 1 }
local four, trunk, paw, hoof, neck, along, curve, coat = PetLimbs.four, PetLimbs.trunk, PetLimbs.paw, PetLimbs.hoof, PetLimbs.neck, PetLimbs.along, PetLimbs.curve, PetLimbs.coat

local plans: { [string]: (P: Pen) -> () } = {}

-- Common: small, plain and dear.

-- Sat down, leaning a little to one side to hear you better. (It gets up to walk: client/Views/PetView.)
function plans.pup(P)
	P.gait = "sit"
	P.joint("body", CF(0, 0.55, 0.62))
	P.egg("Body", 0, 0.62, -0.36, 1.42, 2.0, 1.44, P.fur, nil, A(rad(-20), 0, 0))
	P.egg("Belly", 0, 0.72, -0.62, 1.12, 1.5, 1.12, P.look.belly, SOFT, A(rad(-16), 0, 0))
	P.disc("Band", 1.24, 0.2, CF(0, 1.3, -0.72) * A(rad(-16), 0, 0), P.look.band or P.mark, SOFT)
	P.egg("Tag", 0, 1.02, -1.38, 0.32, 0.34, 0.12, Palette.Gold, METAL)
	for n, side in SIDES do
		P.joint(if n == 1 then "legFL" else "legFR", CF(side * 0.36, 1.35, 0.02))
		P.bone("Leg", V(0, -0.05, -0.05), V(0, -1.1, -0.42), 0.46, P.fur)
		P.egg("Foot", 0, -1.17, -0.56, 0.52, 0.36, 0.68, P.look.belly)
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.6, 0.5, 0.72))
		P.egg("Leg", side * 0.04, 0.02, -0.2, 0.72, 0.94, 1.16, P.fur)
		P.egg("Foot", side * 0.12, -0.32, -0.84, 0.5, 0.36, 0.72, P.look.belly)
	end
	P.joint("tail", CF(0, 0.5, 1.12))
	along(P, "Tail", curve(V(0, 0, -0.1), V(0, 0.1, 0.5), V(0, 0.5, 0.75), V(0, 0.95, 0.6), 3), function(t)
		return 0.42 - t * 0.1
	end, function()
		return P.fur
	end)
	PetFace.build(P, CF(0, 2.5, -0.34) * A(0, 0, rad(7)), 0.98)
	P.on("head")
	P.egg("Tongue", -0.08, -0.74, -1.0, 0.3, 0.42, 0.12, rgb(238, 118, 128), SOFT, A(rad(12), 0, 0))
end

-- Tucked up like a loaf.
function plans.bunny(P)
	P.gait = "hop"
	trunk(P, { { 0.86, 0.42, 1.72, 1.56, 2.2 } })
	P.egg("Belly", 0, 0.8, -0.34, 1.24, 1.2, 1.1, P.look.belly, SOFT)
	for n, side in SIDES do
		P.egg("Foot", side * 0.32, 0.2, -0.76, 0.42, 0.4, 0.6, P.look.belly)
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.7, 0.68, 0.8))
		P.egg("Leg", 0, 0, 0, 0.74, 1.1, 1.3, P.fur)
		P.egg("Foot", side * 0.04, -0.52, -0.5, 0.42, 0.32, 1.24, P.look.belly)
	end
	P.joint("tail", CF(0, 0.9, 1.4))
	P.egg("Tail", 0, 0.05, 0.16, 0.86, 0.86, 0.8, Palette.White)
	PetFace.build(P, CF(0, 1.98, -0.62), 0.92)
end

-- Up on its toes with its tail in a hook: it's seen you, and it may come over.
function plans.tabby(P)
	local t = four(P, {
		high = 1.16, front = V(1.16, 1.16, 1.7), hind = V(1.12, 1.16, 1.7), z = { -0.3, 0.74 }, legs = { 0.36, 0.44, 0.36 }, foot = paw(P, 0.44),
		stance = { { 8, 4 }, { -8, -4 }, { 14, -14 }, { -2, -10 } },
	})
	coat(P, t, -0.95, 1.4)
	P.joint("tail", CF(0, 1.4, 1.16))
	local n = 4
	along(P, "Tail", curve(V(0, -0.1, -0.1), V(0, 1.3, 0.9), V(0, 2.3, 0.5), V(0, 1.7, -0.4), n), function(t_)
		return 0.4 - t_ * 0.06
	end, function(t_)
		return if t_ > 0.9 or math.abs(t_ - 0.33) < 0.05 then P.mark else P.fur
	end)
	PetFace.build(P, CF(0, 2.02, -0.86), 0.9)
end

-- A barrel on four little pegs.
function plans.piglet(P)
	local t = four(P, {
		high = 1.14, front = V(1.72, 1.6, 1.7), hind = V(1.78, 1.64, 1.7), z = { -0.1, 0.52 }, legs = { 0.5, 0.52, 0.44 },
		foot = { size = V(0.46, 0.34, 0.5), colour = P.look.sock or P.dark, look = SOFT },
		stance = { { 6, 2 }, { -6, -2 }, { 4, -4 }, { 10, 2 } },
	})
	local p = t.at(1.36, 0)
	P.joint("tail", CF(0, p.Y - 0.1, 1.3))
	for k = 0, 4 do
		local a = k / 4 * math.pi * 1.9
		P.egg("Tail", cos(a) * 0.19, 0.1 + sin(a) * 0.19, 0.04 + k * 0.09, 0.26, 0.26, 0.26, P.look.accent, SOFT)
	end
	PetFace.build(P, CF(0, 1.72, -0.96), 0.94)
end

-- All cheeks: the head is the hamster. It has a seed, and it isn't sharing.
function plans.hamster(P)
	local L = P.look
	P.gait = "scurry"
	P.joint("body", CF(0, 0.6, 0))
	for n, side in SIDES do
		P.egg("Foot", side * 0.56, -0.44, -0.62, 0.52, 0.3, 0.76, L.sock or Palette.Pink, SOFT)
		P.joint(if n == 1 then "armL" else "armR", CF(side * 0.66, 0.86, -0.78))
		P.bone("Arm", V(0, 0, 0), V(side * -0.3, -0.06, -0.42), 0.4, P.fur)
		P.egg("Hand", side * -0.38, -0.06, -0.5, 0.32, 0.3, 0.3, L.sock or Palette.Pink, SOFT)
	end
	P.on("body")
	P.egg("Seed", 0, 0.3, -1.42, 0.5, 0.74, 0.3, rgb(66, 58, 62), nil, A(rad(-12), 0, 0))
	for _, x in { -0.1, 0.1 } do
		P.egg("Seed", x, 0.3, -1.5, 0.07, 0.6, 0.2, rgb(238, 230, 214), SOFT, A(rad(-12), 0, 0))
	end
	P.joint("tail", CF(0, 0.7, 1.1))
	P.egg("Tail", 0, 0, 0, 0.34, 0.34, 0.4, Palette.Pink, SOFT)
	PetFace.build(P, CF(0, 1.4, 0), 1.12)
	P.on("head")
	P.egg("Body", 0, -0.22, 0.06, 2.42, 1.78, 2.16, P.fur)
	P.egg("Belly", 0, -0.62, -0.2, 1.84, 1.0, 1.72, L.belly, SOFT)
	for _, side in SIDES do
		P.egg("Cheek", side * 0.8, -0.4, -0.62, 0.86, 0.76, 0.76, L.belly, SOFT)
	end
end


-- Something upright, on two feet: a pear of a body, and arms from the shoulders to wherever the hands are.
type Upright = { body: Vector3, y: number, belly: Vector3, feet: { number }, foot: Vector3, shoulder: Vector3, hands: { Vector3 }, arm: number }
local function upright(P: Pen, s: Upright)
	P.gait = "waddle"
	P.joint("body", CF(0, s.y, 0.1))
	P.egg("Body", 0, 0, 0, s.body.X, s.body.Y, s.body.Z, P.fur)
	P.egg("Belly", 0, -0.08, -s.body.Z * 0.17, s.belly.X, s.belly.Y, s.belly.Z, P.look.belly, SOFT)
	local limb = P.look.sock or P.fur
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * s.feet[1], s.foot.Y * 0.5 + 0.2, s.feet[2]))
		P.egg("Foot", 0, -0.2, 0, s.foot.X, s.foot.Y, s.foot.Z, limb)
		P.joint(if n == 1 then "armL" else "armR", CF(side * s.shoulder.X, s.shoulder.Y, s.shoulder.Z))
		local hand = s.hands[n] - V(side * s.shoulder.X, s.shoulder.Y, s.shoulder.Z)
		P.bone("Arm", V(0, 0, 0), hand, s.arm, limb)
		P.egg("Hand", hand.X, hand.Y, hand.Z, s.arm * 1.12, s.arm * 1.06, s.arm * 1.12, limb, SOFT)
	end
	P.on("body")
end

-- Uncommon.

-- Up on its hind legs, with the honey.
function plans.bear(P)
	upright(P, { body = V(1.96, 2.0, 1.8), y = 1.24, belly = V(1.5, 1.56, 1.3), feet = { 0.56, -0.24 }, foot = V(0.78, 0.5, 1.02), shoulder = V(0.84, 1.72, -0.16), hands = { V(-0.5, 1.12, -1.06), V(0.5, 1.12, -1.06) }, arm = 0.56 })
	-- (Its pot, a little over full.)
	local clay = rgb(196, 112, 62)
	P.egg("Pot", 0, -0.34, -1.24, 0.98, 0.88, 0.94, clay)
	P.disc("Rim", 0.84, 0.16, CF(0, 0.06, -1.24), shade(clay, 0.2), SOFT)
	P.egg("Honey", 0, 0.12, -1.24, 0.68, 0.24, 0.66, Palette.Yellow, METAL)
	P.egg("Honey", 0.2, -0.14, -1.64, 0.2, 0.48, 0.14, Palette.Yellow, METAL)
	P.joint("tail", CF(0, 0.9, 0.98))
	P.egg("Tail", 0, 0, 0, 0.54, 0.54, 0.5, P.dark)
	PetFace.build(P, CF(0, 2.76, -0.18), 1.0)
end

-- A boat with a beak.
function plans.duck(P)
	P.gait = "waddle"
	P.joint("body", CF(0, 1.0, 0.3))
	P.egg("Body", 0, 0, 0.08, 1.72, 1.36, 2.2, P.fur)
	P.egg("Breast", 0, 0.12, -0.6, 1.5, 1.5, 1.36, P.fur, SOFT)
	P.egg("Belly", 0, -0.12, -0.72, 1.16, 1.12, 1.16, P.look.belly, SOFT)
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.42, 0.42, 0.06))
		P.bone("Leg", V(0, 0.1, 0), V(0, -0.24, 0), 0.2, Palette.Orange, SOFT)
		P.egg("Foot", 0, -0.34, -0.26, 0.6, 0.15, 0.74, Palette.Orange, SOFT)
		PetLimbs.folded(P, side, CF(side * 0.84, 1.2, 0.42) * A(rad(14), 0, 0), V(0.34, 0.92, 1.5))
	end
	P.joint("tail", CF(0, 1.3, 1.2))
	P.egg("Tail", 0, 0.1, 0.12, 0.84, 0.56, 1.04, P.fur, nil, A(rad(-40), 0, 0))
	P.egg("Tail", 0, 0.54, 0.24, 0.36, 0.6, 0.4, P.look.belly, SOFT, A(rad(-14), 0, 0))
	PetFace.build(P, CF(0, 2.24, -0.58), 0.9, "bird")
	P.on("head")
	-- (One curl that won't lie down.)
	P.bone("Tuft", V(0, 0.9, 0.05), V(0, 1.3, 0.2), 0.22, P.fur, SOFT)
	P.egg("Tuft", 0, 1.38, 0.02, 0.24, 0.24, 0.42, P.fur, SOFT, A(rad(-24), 0, 0))
end

-- Fine legs in black stockings, and more tail than fox.
function plans.fox(P)
	four(P, {
		high = 1.34, front = V(1.02, 1.08, 1.5), hind = V(0.96, 1.0, 1.5), z = { -0.36, 0.66 }, legs = { 0.3, 0.38, 0.29 }, foot = paw(P, 0.36),
		stance = { { 10, 2 }, { -4, 0 }, { 18, -18 }, { 4, -14 } },
	})
	P.egg("Ruff", 0, 1.5, -0.86, 0.8, 1.06, 0.56, P.look.ruff or P.look.belly, SOFT, A(rad(14), 0, 0))
	P.joint("tail", CF(0, 1.5, 1.06))
	along(P, "Tail", curve(V(0, 0, 0), V(0, -0.3, 1.1), V(0, 1.0, 1.6), V(0, 1.9, 1.0), 4), PetLimbs.fluff(0.5, 0.52), function(t)
		return if t > 0.9 then P.look.belly else P.fur
	end)
	PetFace.build(P, CF(0, 2.3, -0.84), 0.88, "dog")
end

-- One egg, two flippers and a scarf.
function plans.penguin(P)
	local L = P.look
	P.gait = "waddle"
	P.joint("body", CF(0, 1.36, 0))
	P.egg("Body", 0, 0, 0.04, 2.08, 2.6, 1.9, P.fur)
	P.egg("Belly", 0, -0.14, -0.26, 1.68, 2.08, 1.56, L.belly, SOFT)
	P.egg("Tail", 0, -0.98, 0.94, 0.62, 0.34, 0.9, P.dark, nil, A(rad(26), 0, 0))
	PetLimbs.neckwear(P, CF(0, 0.72, -0.08), 1.74)
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.46, 0.34, -0.3))
		P.egg("Foot", 0, -0.2, -0.16, 0.66, 0.28, 0.82, Palette.Orange, SOFT)
		P.joint(if n == 1 then "wingL" else "wingR", CF(side * 0.92, 1.86, 0.02) * A(0, 0, side * rad(36)))
		P.egg("Flipper", side * 0.06, -0.62, 0, 0.3, 1.56, 0.74, P.fur)
		P.egg("Flipper", side * -0.06, -0.64, 0, 0.24, 1.3, 0.54, P.dark, SOFT)
	end
	PetFace.build(P, CF(0, 2.62, -0.1), 0.98, "bird")
end

-- Caught with the coin, and holding on to it.
function plans.raccoon(P)
	local L = P.look
	upright(P, { body = V(1.74, 1.86, 1.62), y = 1.16, belly = V(1.3, 1.46, 1.2), feet = { 0.5, -0.24 }, foot = V(0.62, 0.42, 0.92), shoulder = V(0.72, 1.6, -0.2), hands = { V(-0.44, 1.18, -1.0), V(0.44, 1.18, -1.0) }, arm = 0.42 })
	P.disc("Coin", 0.92, 0.18, CF(0, 0.02, -1.2) * A(rad(80), 0, 0), Palette.Gold, METAL)
	P.disc("Coin", 0.66, 0.24, CF(0, 0.02, -1.2) * A(rad(80), 0, 0), shade(Palette.Gold, 0.35), METAL)
	-- (Out to one side, where you can count the rings.)
	P.joint("tail", CF(-0.3, 0.7, 0.9))
	along(P, "Tail", curve(V(0, 0, 0), V(-1.0, -0.4, 0.6), V(-2.0, 0.5, 0.2), V(-1.6, 1.9, 0.0), 5), PetLimbs.fluff(0.56, 0.34), function(t)
		return if math.floor(t * 4 + 0.5) % 2 == 0 then L.accent else P.fur
	end)
	PetFace.build(P, CF(0, 2.6, -0.24), 0.98)
end

-- Rare.

-- Broad as a barrel, all brow and no neck.
function plans.owl(P)
	local L = P.look
	P.gait = "waddle"
	P.joint("body", CF(0, 1.46, 0.1))
	P.egg("Body", 0, 0, 0, 2.24, 2.56, 2.0, P.fur)
	P.egg("Belly", 0, -0.18, -0.3, 1.72, 1.96, 1.6, L.belly, SOFT)
	-- (Feathers down the chest, in rows.)
	for _, s in { { -0.36, 0.02 }, { 0.36, 0.02 }, { 0, -0.3 }, { -0.54, -0.42 }, { 0.54, -0.42 }, { -0.28, -0.72 }, { 0.28, -0.72 } } do
		local z = -0.3 - 0.8 * math.sqrt(math.max(0, 1 - (s[1] / 0.86) ^ 2 - ((s[2] + 0.18) / 0.98) ^ 2))
		P.egg("Fleck", s[1], s[2], z, 0.34, 0.24, 0.14, L.accent, SOFT)
	end
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.46, 0.34, -0.42))
		for k = -1, 1 do
			P.egg("Foot", k * 0.17, -0.2, -0.12, 0.2, 0.22, 0.54, Palette.Yellow, SOFT, A(0, k * -0.35, 0))
		end
		PetLimbs.folded(P, side, CF(side * 1.06, 1.6, 0.24) * A(rad(-52), side * 0.1, side * rad(8)), V(0.44, 1.24, 2.0))
	end
	P.joint("tail", CF(0, 0.7, 0.9))
	P.egg("Tail", 0, -0.2, 0.2, 0.9, 0.24, 1.0, P.dark, nil, A(rad(40), 0, 0))
	PetFace.build(P, CF(0, 2.62, -0.12), 1.08, "bird")
end

-- Long and low, on elbows, with a paddle behind.
function plans.axolotl(P)
	local L = P.look
	P.gait = "wriggle"
	trunk(P, { { 0.72, -0.05, 1.42, 1.08, 1.9 }, { 0.68, 0.95, 1.06, 0.9, 1.7 } })
	P.egg("Belly", 0, 0.6, 0.05, 1.24, 0.94, 2.0, L.belly, SOFT)
	for _, s in { { 0.5, 1.12, 0.1 }, { -0.4, 1.1, 0.5 }, { 0.2, 1.06, 0.95 }, { -0.12, 1.2, -0.05 } } do
		P.egg("Spot", s[1], s[2], s[3], 0.28, 0.24, 0.28, P.mark, SOFT)
	end
	for k, name in { "legFL", "legFR", "legBL", "legBR" } do
		local side = if k % 2 == 1 then -1 else 1
		local z = if k <= 2 then -0.3 else 1.0
		P.joint(name, CF(side * 0.58, 0.6, z))
		P.bone("Leg", V(0, 0, 0), V(side * 0.42, -0.4, -0.08), 0.36, P.fur)
		for n = -1, 1 do
			P.egg("Toe", side * 0.52 + n * 0.15, -0.5, -0.24, 0.16, 0.16, 0.34, P.fur, SOFT, A(0, n * -0.4, 0))
		end
	end
	P.joint("tail", CF(0, 0.74, 1.6))
	P.egg("Tail", 0, 0, 0.3, 0.58, 0.6, 1.4, P.fur)
	P.egg("Fin", 0, 0.24, 0.7, 0.18, 1.3, 1.9, L.accent, SOFT, A(rad(-10), 0, 0))
	P.egg("Fin", 0, 0.24, 0.62, 0.24, 0.86, 1.5, P.fur, SOFT, A(rad(-10), 0, 0))
	PetFace.build(P, CF(0, 1.36, -1.0), 1.0, "flat")
end

-- Sat on its bottom with its feet out, eating.
function plans.panda(P)
	local L = P.look
	upright(P, { body = V(2.16, 2.0, 1.9), y = 1.0, belly = V(1.72, 1.6, 1.4), feet = { 0.74, -0.96 }, foot = V(0.72, 0.8, 0.86), shoulder = V(0.86, 1.6, -0.16), hands = { V(-0.62, 1.36, -1.08), V(0.6, 1.2, -1.08) }, arm = 0.54 })
	P.gait = "roll"
	for _, side in SIDES do
		-- (The soles of its feet.)
		P.on(if side < 0 then "legBL" else "legBR")
		P.bone("Leg", V(side * -0.04, -0.1, 0.8), V(0, -0.14, 0.1), 0.66, L.sock or P.fur)
		P.egg("Pad", 0, -0.2, -0.36, 0.44, 0.48, 0.24, rgb(112, 108, 118), SOFT)
	end
	P.on("body")
	local stalk = rgb(112, 186, 84)
	P.bone("Bamboo", V(-1.24, 0.5, -1.2), V(1.1, 0.06, -1.2), 0.2, stalk, SOFT)
	for _, k in { -0.92, 0.0, 0.92 } do
		P.egg("Knot", k, 0.27 - k * 0.19, -1.2, 0.12, 0.27, 0.27, shade(stalk, -0.2), SOFT)
	end
	for k, l in { { -1.36, 0.82, 0.7 }, { -1.62, 0.5, 1.5 }, { -1.3, 0.24, 2.4 } } do
		P.egg("Leaf", l[1], l[2], -1.2, 0.26, 0.72, 0.1, if k == 2 then shade(stalk, 0.16) else stalk, SOFT, A(0, 0, l[3]))
	end
	P.joint("tail", CF(0, 0.5, 1.0))
	P.egg("Tail", 0, 0, 0, 0.5, 0.5, 0.44, P.fur)
	PetFace.build(P, CF(0, 2.56, -0.22), 1.08)
end

-- Mostly ears.
function plans.koala(P)
	upright(P, { body = V(1.7, 1.7, 1.56), y = 1.06, belly = V(1.26, 1.3, 1.16), feet = { 0.56, -0.3 }, foot = V(0.62, 0.46, 0.8), shoulder = V(0.72, 1.52, -0.14), hands = { V(-0.36, 1.12, -0.88), V(0.36, 1.12, -0.88) }, arm = 0.46 })
	PetLimbs.chest(P, 0, 0.3, -0.66, 0.8)
	PetFace.build(P, CF(0, 2.5, -0.16), 1.06)
end

-- The biggest it can make itself: arms up, on tiptoe.
function plans.redpanda(P)
	local L = P.look
	upright(P, { body = V(1.56, 1.92, 1.44), y = 1.22, belly = V(1.18, 1.56, 1.06), feet = { 0.42, -0.2 }, foot = V(0.56, 0.4, 0.86), shoulder = V(0.56, 1.72, -0.06), hands = { V(-1.36, 2.42, -0.3), V(1.36, 2.42, -0.3) }, arm = 0.46 })
	PetLimbs.neckwear(P, CF(0, 0.72, -0.1), 1.24)
	P.joint("tail", CF(0, 0.6, 0.7))
	along(P, "Tail", curve(V(0, 0, 0), V(0.2, -0.5, 1.0), V(1.2, -0.3, 1.7), V(1.5, 0.9, 1.4), 6), PetLimbs.fluff(0.5, 0.36), function(t)
		return if math.floor(t * 5 + 0.5) % 2 == 1 then L.accent else P.fur
	end)
	PetFace.build(P, CF(0, 2.74, -0.24), 0.98)
end

-- Epic: from here on they're something to see.

-- Low to the ground, one paw ahead of the other. You never hear it.
function plans.panther(P)
	local t = four(P, {
		high = 1.22, front = V(1.24, 1.2, 1.5), hind = V(1.16, 1.16, 1.5), z = { -0.42, 0.98 }, legs = { 0.4, 0.46, 0.38 }, foot = paw(P, 0.46), drop = 0.04,
		stance = { { 34, 16 }, { -16, -20 }, { 30, -26 }, { -18, -34 } },
	})
	coat(P, t, -1.1, 1.7)
	P.joint("tail", CF(0, 1.4, 1.6))
	along(P, "Tail", curve(V(0, 0, 0), V(0, -0.7, 1.1), V(0.1, 0.4, 1.9), V(0.5, 1.7, 1.2), 5), function(k)
		return 0.36 - k * 0.04
	end, function(k)
		return if k > 0.9 then P.look.accent else P.fur
	end, function(k)
		return if k > 0.9 then LIT else nil
	end)
	PetFace.build(P, CF(0, 1.86, -1.26), 0.94)
	P.on("body")
	PetLimbs.neckwear(P, CF(0, 1.42, -0.92) * A(rad(-62), 0, 0), 1.12)
end

-- Head up, listening, with half the evening caught in its antlers.
function plans.stag(P)
	local t = four(P, {
		high = 1.84, front = V(1.08, 1.16, 1.2), hind = V(1.0, 1.04, 1.24), z = { -0.36, 0.68 }, legs = { 0.32, 0.42, 0.24 }, foot = hoof(P, 0.32),
		stance = { { 4, 0 }, { -6, 4 }, { 20, -18 }, { 6, -16 } },
	})
	coat(P, t, -0.9, 1.3)
	neck(P, V(0, 2.12, -0.62), V(0, 2.96, -0.96), 0.86, 0.74, 0.06)
	PetLimbs.chest(P, 0, 2.18, -0.98, 0.92)
	P.joint("tail", CF(0, 2.02, 1.2))
	P.egg("Tail", 0, 0.12, 0.1, 0.4, 0.6, 0.4, P.look.belly, SOFT, A(rad(-24), 0, 0))
	PetFace.build(P, CF(0, 3.18, -1.12), 0.82, "long")
end

-- Sat up straight with its ruff out, watching the sky.
function plans.lynx(P)
	local L = P.look
	P.gait = "sit"
	P.joint("body", CF(0, 0.55, 0.62))
	P.egg("Body", 0, 0.76, -0.4, 1.46, 2.3, 1.46, P.fur, nil, A(rad(-14), 0, 0))
	P.egg("Belly", 0, 0.84, -0.66, 1.14, 1.8, 1.1, L.belly, SOFT, A(rad(-12), 0, 0))
	PetLimbs.chest(P, 0, 1.2, -1.2, 1.1)
	for _, s in { { 0.52, 1.24, -0.2 }, { 0.66, 0.84, 0.0 }, { 0.44, 0.96, 0.24 }, { 0.6, 0.4, -0.1 } } do
		for _, side in SIDES do
			P.egg("Spot", side * s[1], s[2], s[3], 0.3, 0.3, 0.3, P.mark, SOFT)
		end
	end
	for _, side in SIDES do
		for n, b in { { 0.3, -0.08, 0.5 }, { 0.02, 0.04, -0.7 }, { -0.26, 0.2, 0.5 } } do
			P.block("Bolt", side * 0.98, 0.1 + b[1], b[2] - 0.02, 0.12, 0.44, 0.16, L.accent, LIT, A(b[3], 0, 0))
		end
	end
	local f = paw(P, 0.54)
	for n, side in SIDES do
		P.joint(if n == 1 then "legFL" else "legFR", CF(side * 0.38, 1.5, 0.0))
		P.bone("Leg", V(0, -0.05, -0.05), V(0, -1.25, -0.4), 0.48, P.fur)
		P.egg("Foot", 0, -1.33, -0.52, f.size.X, f.size.Y, f.size.Z, L.belly)
		for k = -1, 1 do
			P.egg("Claw", k * 0.15, -1.38, -0.88, 0.12, 0.14, 0.24, L.claws or Palette.White, METAL)
		end
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.62, 0.54, 0.7))
		P.egg("Leg", side * 0.04, 0.04, -0.18, 0.76, 1.04, 1.24, P.fur)
		P.egg("Foot", side * 0.12, -0.36, -0.86, 0.54, 0.38, 0.76, L.belly)
	end
	P.joint("tail", CF(0, 0.7, 1.24))
	P.egg("Tail", 0, 0.1, 0.1, 0.5, 0.5, 0.6, P.fur)
	P.egg("Tail", 0, 0.26, 0.34, 0.42, 0.42, 0.36, P.mark, SOFT)
	PetFace.build(P, CF(0, 2.78, -0.3), 1.0)
end

-- Five tails up behind it, each with a flame of its own.
function plans.kitsune(P)
	four(P, {
		high = 1.38, front = V(1.02, 1.08, 1.24), hind = V(0.96, 1.0, 1.2), z = { -0.34, 0.6 }, legs = { 0.3, 0.38, 0.29 }, foot = paw(P, 0.36),
		stance = { { 26, -34, true }, { -4, 0 }, { 20, -20 }, { 4, -14 } },
	})
	PetLimbs.neckwear(P, CF(0, 1.72, -0.66) * A(rad(-34), 0, 0), 0.98)
	P.joint("tail", CF(0, 1.42, 0.92))
	PetLimbs.tails(P, 5, 2.1, 1.05)
	PetFace.build(P, CF(0, 2.38, -0.84), 0.9, "dog")
end

-- Legendary.

-- Sat like a statue on a gate, and about to leave it.
function plans.griffin(P)
	local L = P.look
	P.gait = "soar"
	P.joint("body", CF(0, 0.55, 0.62))
	P.egg("Body", 0, 0.86, -0.36, 1.6, 2.4, 1.6, P.fur, nil, A(rad(-16), 0, 0))
	-- (Eagle in front, down to the claws; lion behind.)
	for k, r in { { 1.72, -0.86, 1.3 }, { 1.3, -1.0, 1.36 }, { 0.86, -0.98, 1.24 } } do
		P.egg("Breast", 0, r[1], r[2], r[3], 0.86, 0.8, if k % 2 == 1 then L.belly else L.belly:Lerp(P.fur, 0.18), SOFT, A(rad(16), 0, 0))
	end
	for n, side in SIDES do
		P.joint(if n == 1 then "legFL" else "legFR", CF(side * 0.44, 1.6, 0.0))
		P.bone("Leg", V(0, 0, 0), V(0, -0.8, -0.3), 0.62, L.belly:Lerp(P.fur, 0.18))
		P.bone("Leg", V(0, -0.7, -0.26), V(0, -1.36, -0.46), 0.3, Palette.Gold, METAL)
		for k = -1, 1 do
			P.egg("Claw", k * 0.17, -1.48, -0.66, 0.2, 0.22, 0.6, Palette.Gold, METAL, A(0, k * -0.4, 0))
		end
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.68, 0.58, 0.72))
		P.egg("Leg", side * 0.04, 0.06, -0.16, 0.84, 1.14, 1.34, P.fur)
		P.egg("Foot", side * 0.12, -0.38, -0.9, 0.56, 0.4, 0.82, P.fur)
		PetLimbs.feathers(P, side, CF(side * 0.52, 2.1, 0.62), { count = 6, long = 3.1, from = 14, step = 17, shrink = 0.24, sweep = -16 })
	end
	P.joint("tail", CF(0, 0.6, 1.3))
	along(P, "Tail", curve(V(0, 0, 0), V(0, -0.2, 0.9), V(0.9, 0.2, 1.3), V(1.3, 1.0, 0.7), 4), function()
		return 0.3
	end, function()
		return P.fur
	end)
	P.egg("Tuft", 1.36, 1.24, 0.6, 0.56, 0.86, 0.56, P.dark, nil, A(0, 0, -0.3))
	PetFace.build(P, CF(0, 2.96, -0.36), 0.94, "bird")
end

-- All chest and mane, with the crown on straight.
function plans.lion(P)
	local L = P.look
	four(P, {
		high = 1.42, front = V(1.5, 1.6, 1.5), hind = V(1.16, 1.2, 1.4), z = { -0.3, 0.84 }, drop = 0.12, legs = { 0.46, 0.56, 0.48 }, foot = paw(P, 0.6),
		stance = { { 14, 2 }, { -6, -4 }, { 20, -20 }, { 0, -18 } },
	})
	local c = L.mane or { P.dark, P.dark }
	for _, s in { { 0, 1.72, -0.98, 1.3, 1.3 }, { -0.56, 1.9, -0.66, 1.0, 1.2 }, { 0.56, 1.9, -0.66, 1.0, 1.2 }, { 0, 2.36, 0.1, 1.5, 1.3 } } do
		P.egg("Mane", s[1], s[2], s[3], s[4], s[5], 0.9, c[1])
	end
	P.joint("tail", CF(0, 1.62, 1.44))
	along(P, "Tail", curve(V(0, 0, 0), V(0, -0.5, 1.0), V(0, 0.6, 1.6), V(0, 1.5, 1.1), 4), function()
		return 0.3
	end, function()
		return P.fur
	end)
	P.egg("Tuft", 0, 1.8, 0.96, 0.66, 0.96, 0.66, c[1])
	local face = CF(0, 2.62, -0.92)
	P.joint("mane", face, 0.98)
	for k = 1, 11 do
		local a = k / 11 * math.pi * 2
		P.egg("Mane", sin(a) * 1.12, cos(a) * 1.06, 0.3, 0.96, 1.3, 0.8, c[k % 2 + 1], nil, A(0, 0, -a))
	end
	PetFace.build(P, face, 0.98)
end

-- Heavy in the shoulder, with two long jade teeth.
function plans.tiger(P)
	local L = P.look
	local t = four(P, {
		high = 1.36, front = V(1.6, 1.56, 1.66), hind = V(1.4, 1.36, 1.6), z = { -0.36, 1.0 }, drop = 0.08, legs = { 0.52, 0.62, 0.54 }, foot = paw(P, 0.64),
		stance = { { 24, 4 }, { -10, -12 }, { 26, -22 }, { -8, -26 } },
	})
	coat(P, t, -1.15, 1.8)
	P.egg("Shoulder", 0, 2.0, -0.26, 1.2, 0.7, 1.1, P.fur)
	P.joint("tail", CF(0, 1.6, 1.7))
	along(P, "Tail", curve(V(0, 0, 0), V(0, 0.2, 0.9), V(0, 1.7, 1.3), V(0, 2.0, 0.3), 6), function()
		return 0.42
	end, function(k)
		return if math.floor(k * 5 + 0.5) % 2 == 1 then P.mark else P.fur
	end)
	PetFace.build(P, CF(0, 2.24, -1.2), 1.04)
	P.on("head")
	for _, side in SIDES do
		P.bone("Fang", V(side * 0.32, -0.5, -0.98), V(side * 0.3, -1.12, -1.0), 0.2, L.accent, LIT)
	end
	P.on("body")
	PetLimbs.neckwear(P, CF(0, 1.62, -0.92) * A(rad(-52), 0, 0), 1.36)
end

-- Up on its hind legs with its wings open: it was leaving anyway.
function plans.pegasus(P)
	local L = P.look
	local t = four(P, {
		high = 1.66, front = V(1.1, 1.16, 1.24), hind = V(1.04, 1.1, 1.26), z = { -0.42, 0.62 }, legs = { 0.32, 0.42, 0.26 }, foot = hoof(P, 0.34), pitch = 24,
		stance = { { 78, -24, true }, { 46, -46, true }, { 26, -16 }, { 8, -10 } },
	})
	local up = t.base
	local from, to = up * V(0, 1.96, -0.72), up * V(0, 2.62, -1.24)
	P.joint("neck", CF())
	P.chain("Neck", { from, (from + to) / 2 + V(0, 0.04, 0.02), to }, 0.92, 0.74, P.fur)
	local c = L.crest or { P.dark, P.dark }
	local head = to + V(0, 0.24, -0.22)
	PetLimbs.stream(P, "Mane", {
		{ head + V(0, 0.5, 0.3), head + V(0.1, 0.7, 1.0), head + V(0.3, 0.1, 1.3), head + V(0.5, -0.1, 1.9) },
		{ head + V(0, 0.1, 0.5), head + V(-0.1, 0.1, 1.1), head + V(-0.2, -0.6, 1.2), head + V(-0.4, -0.7, 1.8) },
	}, 0.56, c[1], c[2], METAL)
	P.joint("tail", CF(0, 1.76, 1.16))
	PetLimbs.stream(P, "Tail", {
		{ V(0, 0, 0), V(0, 0.7, 0.9), V(0.2, -0.3, 1.6), V(0.5, -1.0, 1.9) },
		{ V(0, 0, 0), V(-0.1, 0.4, 0.8), V(-0.3, -0.7, 1.2), V(-0.5, -1.3, 1.5) },
	}, 0.56, c[1], c[2], METAL)
	for _, side in SIDES do
		PetLimbs.feathers(P, side, CF(up * V(side * 0.42, 2.05, 0.1)), { count = 6, long = 3.3, from = 20, step = 16, shrink = 0.3, sweep = -24 })
	end
	PetFace.build(P, CF(head), 0.82, "long")
end

-- Mythic: creatures out of stories.

-- Sat up on its tail like the first dragon anybody drew.
function plans.dragon(P)
	local L = P.look
	P.gait = "soar"
	P.joint("body", CF(0, 0.5, 0.5))
	P.egg("Body", 0, 0.92, -0.12, 1.7, 2.3, 1.7, P.fur, nil, A(rad(-12), 0, 0))
	for k = 0, 3 do
		-- (Broad plates down the belly.)
		P.egg("Belly", 0, 1.66 - k * 0.42, -0.62 - sin(k * 0.9) * 0.16, 1.12 + sin(k * 1.0) * 0.18, 0.54, 1.0, L.belly:Lerp(Palette.Orange, 0.08 + (k % 2) * 0.14), SOFT, A(rad(14), 0, 0))
	end
	P.chain("Neck", { V(0, 1.7, -0.2), V(0, 2.3, -0.1), V(0, 2.75, -0.42) }, 1.1, 0.92, P.fur)
	for k = 0, 4 do
		local y, z = 0.7 + k * 0.52, 0.86 - k * 0.16 - (if k > 3 then 0.16 else 0)
		P.egg("Plate", 0, y, z, 0.18, 0.62, 0.5, L.accent, LIT, A(rad(58 - k * 8), 0, 0))
	end
	for n, side in SIDES do
		P.joint(if n == 1 then "armL" else "armR", CF(side * 0.66, 1.72, -0.2))
		P.bone("Arm", V(0, 0, 0), V(side * 0.06, -0.52, -0.62), 0.44, P.fur)
		for k = -1, 1 do
			P.egg("Claw", side * 0.06 + k * 0.13, -0.62, -0.82, 0.13, 0.15, 0.3, L.claws or Palette.White, METAL)
		end
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.78, 0.66, 0.46))
		P.egg("Leg", side * 0.04, 0.0, -0.1, 0.94, 1.24, 1.42, P.fur)
		P.egg("Foot", side * 0.14, -0.46, -0.84, 0.66, 0.42, 0.96, P.fur)
		for k = -1, 1 do
			P.egg("Claw", side * 0.14 + k * 0.2, -0.52, -1.32, 0.16, 0.18, 0.32, L.claws or Palette.White, METAL)
		end
		PetLimbs.leather(P, side, CF(side * 0.5, 2.3, 0.6), 0.74, 16)
	end
	P.joint("tail", CF(0, 0.5, 1.1))
	local line = curve(V(0, 0, 0), V(0, -0.36, 1.8), V(2.4, -0.26, 1.6), V(2.1, 0.0, -0.4), 6)
	along(P, "Tail", line, function(t)
		return 0.92 - t * 0.6
	end, function()
		return P.fur
	end)
	P.egg("Flame", 2.06, 0.3, -0.74, 0.5, 0.9, 0.5, Palette.Orange, { material = Neon, shadow = false })
	P.egg("Flame", 2.06, 0.22, -0.78, 0.28, 0.54, 0.4, Palette.Yellow, LIT)
	PetFace.build(P, CF(0, 3.3, -0.62), 0.92)
end

-- A bird made of the first five minutes of the day.
function plans.phoenix(P)
	local L = P.look
	local c = L.crest or { P.dark, L.accent }
	P.gait = "soar"
	P.joint("body", CF(0, 1.5, 0.1))
	P.egg("Body", 0, 0, 0, 1.34, 1.8, 1.36, P.fur, nil, A(rad(-14), 0, 0))
	for k = 0, 2 do
		P.egg("Breast", 0, 0.44 - k * 0.4, -0.42 + k * 0.06, 1.12 - k * 0.12, 0.66, 0.76, L.belly:Lerp(L.accent, k * 0.25), SOFT, A(rad(16), 0, 0))
	end
	P.chain("Neck", { V(0, 0.6, -0.1), V(0, 1.2, -0.3) }, 0.9, 0.86, P.fur)
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.34, 0.9, 0.1))
		P.bone("Leg", V(0, 0, 0), V(0, -0.5, 0.1), 0.2, Palette.Gold, METAL)
		for k = -1, 1 do
			P.egg("Claw", k * 0.13, -0.64, -0.06, 0.14, 0.16, 0.46, Palette.Gold, METAL, A(rad(24), k * -0.4, 0))
		end
		PetLimbs.feathers(P, side, CF(side * 0.44, 2.05, 0.3), { count = 6, long = 3.5, from = 22, step = 17, shrink = 0.34, sweep = -18, lit = true })
	end
	-- (Five long plumes, falling away behind it and lifting at the ends.)
	P.joint("tail", CF(0, 1.0, 0.7))
	for k = -2, 2 do
		local far = 1 - math.abs(k) * 0.1
		local line = curve(V(k * 0.1, 0, 0), V(k * 0.3, -0.9, 0.7), V(k * 0.75, -1.1, 1.6 * far), V(k * 0.98, 0.3, 2.3 * far), 4)
		along(P, "Plume", line, function(t)
			return 0.4 + t * 0.12
		end, function(t)
			return c[1]:Lerp(c[2], t)
		end, function()
			return METAL
		end)
		local tip = line[5]
		P.egg("Eyelet", tip.X, tip.Y + 0.22, tip.Z + 0.04, 0.5, 0.72, 0.3, L.accent, LIT)
	end
	PetFace.build(P, CF(0, 2.92, -0.34), 0.92, "bird")
end

-- No legs to speak of, and no end to it: a river that froze standing up.
function plans.glacier(P)
	local L = P.look
	P.gait = "coil"
	P.joint("body", CF(0, 0, 0))
	-- (Once round on the ground, then up through the middle.)
	local line: { Vector3 } = {}
	for k = 0, 9 do
		local a = rad(-70 + k * 41)
		table.insert(line, V(sin(a) * (1.62 - k * 0.03), 0.24 + k * 0.05, 0.3 + cos(a) * (1.36 - k * 0.03)))
	end
	for _, p in { V(-0.72, 1.24, 0.62), V(-0.2, 1.75, 0.86), V(0.06, 2.4, 0.44), V(0.02, 2.92, -0.14) } do
		table.insert(line, p)
	end
	along(P, "Body", line, function(t)
		return 0.46 + math.min(1, t * 1.7) * 0.6
	end, function(t)
		return P.dark:Lerp(P.fur, math.min(1, t * 1.4))
	end)
	for k = 0, 3 do
		P.egg("Belly", 0.02 - k * 0.09, 2.66 - k * 0.36, -0.34 + sin(k * 1.1) * 0.44, 0.86, 0.46, 0.66, L.belly, SOFT, A(rad(24 - k * 18), 0, 0))
	end
	-- (Ice standing along its back.)
	for k = 3, #line - 1 do
		local p, q = line[k], line[k + 1]
		local up = if k < 11 then V(0, 1, 0) else V(0, 0.35, 0.94)
		local tall = 0.5 + (k % 3) * 0.2
		local at = CFrame.lookAt(p + up * (0.36 + tall * 0.36), p + up * (0.36 + tall * 0.36) + up, q - p) * A(rad(-90), 0, 0)
		P.block("Ice", at.X, at.Y, at.Z, 0.24, tall, 0.24, if k % 2 == 0 then L.accent else shade(L.accent, 0.4), PetPen.ICE, at.Rotation * A(rad(18), rad(45), 0))
	end
	local tip = line[1]
	for k = -1, 1 do
		P.block("Ice", tip.X - 0.1 + k * 0.2, tip.Y + 0.2, tip.Z - 0.34, 0.24, 0.9 - math.abs(k) * 0.24, 0.24, L.accent, PetPen.ICE, A(rad(-40), 0, -k * 0.5) * A(0, rad(45), 0))
	end
	-- (Two small hands, and the pearl it keeps.)
	for n, side in SIDES do
		P.joint(if n == 1 then "armL" else "armR", CF(side * 0.42, 2.0, 0.2))
		P.bone("Arm", V(0, 0, 0), V(side * 0.06, -0.3, -0.72), 0.32, P.fur)
		for k = -1, 1 do
			P.egg("Claw", side * 0.02 + k * 0.1, -0.34, -0.96, 0.1, 0.12, 0.26, L.claws or Palette.White, METAL)
		end
	end
	P.on("body")
	P.egg("Pearl", 0, 1.86, -1.02, 0.66, 0.66, 0.66, shade(L.accent, 0.4), { material = Neon, fade = 0.1, shadow = false })
	PetFace.build(P, CF(0, 3.34, -0.44), 0.94)
	P.on("head")
	for _, side in SIDES do
		P.chain("Whisker", { V(side * 0.42, -0.34, -1.24), V(side * 0.96, -0.56, -1.3), V(side * 1.36, -0.3, -1.1) }, 0.1, 0.08, L.accent, nil, LIT)
	end
end

-- Half deer, half dragon, and careful where it puts its feet: it won't tread on a blade of grass.
function plans.qilin(P)
	local L = P.look
	local c = L.crest or { L.accent, L.accent }
	local t = four(P, {
		high = 1.8, front = V(1.36, 1.4, 1.4), hind = V(1.16, 1.2, 1.36), z = { -0.36, 0.76 }, drop = 0.06, legs = { 0.4, 0.52, 0.34 }, foot = hoof(P, 0.42),
		stance = { { 4, 0 }, { 66, -44, true }, { 22, -20 }, { 2, -16 } },
	})
	coat(P, t, -0.95, 1.5)
	-- (Scales of jade and gold down each side.)
	for _, side in SIDES do
		for k = 0, 6 do
			local p = t.at(-0.7 + (k // 2) * 0.46 + (k % 2) * 0.23, side * (if k % 2 == 0 then 58 else 84), 0.99)
			P.egg("Scale", p.X, p.Y, p.Z, 0.12, 0.34, 0.42, if k % 2 == 0 then shade(P.fur, 0.3) else P.fur:Lerp(L.accent, 0.5), METAL, A(0, 0, side * -0.4))
		end
	end
	neck(P, V(0, 2.2, -0.62), V(0, 3.0, -0.92), 1.04, 0.86, 0.1)
	for k = 0, 2 do
		P.egg("Belly", 0, 2.76 - k * 0.38, -1.22 + k * 0.1, 0.72 + k * 0.1, 0.46, 0.5, L.belly, SOFT, A(rad(20), 0, 0))
	end
	P.joint("mane", CF(0, 2.6, -0.3))
	for k = 0, 4 do
		-- (Fire down the neck, standing in a wind nobody else can feel.)
		local turn = A(rad(50 + k * 9), 0, (k % 2 - 0.5) * 0.3)
		local p = CF(0, 0.78 - k * 0.36, 0.02 + k * 0.1) * turn * CF(0, 0.6, 0)
		P.egg("Crest", p.X, p.Y, p.Z, 0.56, 1.5 - k * 0.1, 0.44, c[1], METAL, turn)
		P.egg("Flame", p.X, p.Y + 0.06, p.Z, 0.6, 0.9 - k * 0.06, 0.24, c[2], LIT, turn)
	end
	P.joint("tail", CF(0, 1.98, 1.38))
	for k = -1, 1 do
		local turn = A(rad(38 - math.abs(k) * 14), 0, k * 0.44)
		local p = turn * CF(0, 0.95, 0)
		P.egg("Crest", p.X, p.Y, p.Z, 0.6, 2.1 - math.abs(k) * 0.4, 0.46, c[1], METAL, turn)
		P.egg("Flame", p.X, p.Y + 0.12, p.Z, 0.64, 1.3 - math.abs(k) * 0.3, 0.26, c[2], LIT, turn)
	end
	PetFace.build(P, CF(0, 3.28, -1.12), 0.88)
	P.on("head")
	for _, side in SIDES do
		P.chain("Whisker", { V(side * 0.44, -0.4, -1.24), V(side * 0.94, -0.72, -1.2), V(side * 1.2, -0.42, -0.9) }, 0.11, 0.08, L.accent, nil, METAL)
	end
end

-- Celestial: things seen in the sky.

-- Tall, still, and all neck, with a mane like spilt moonlight.
function plans.unicorn(P)
	local L = P.look
	local c = L.crest or { P.dark, P.dark }
	four(P, {
		high = 1.86, front = V(1.08, 1.2, 1.2), hind = V(1.02, 1.1, 1.26), z = { -0.36, 0.72 }, legs = { 0.32, 0.44, 0.26 }, foot = hoof(P, 0.34),
		stance = { { 4, 0 }, { 40, -40, true }, { 20, -18 }, { 4, -16 } },
	})
	P.chain("Neck", { V(0, 2.1, -0.58), V(0, 2.74, -0.62), V(0, 3.24, -0.86) }, 0.94, 0.74, P.fur)
	local head = V(0, 3.44, -1.12)
	P.joint("mane", CF(head))
	PetLimbs.stream(P, "Mane", {
		{ V(0, 0.76, 0.1), V(0.1, 1.0, 1.0), V(0.5, -0.4, 1.0), V(0.62, -1.5, 1.2) },
		{ V(0, 0.4, 0.6), V(-0.1, 0.4, 1.3), V(-0.3, -0.7, 1.2), V(-0.34, -1.5, 1.7) },
	}, 0.62, c[1], c[2], METAL)
	P.joint("tail", CF(0, 2.0, 1.26))
	PetLimbs.stream(P, "Tail", {
		{ V(0, 0, 0), V(0, 0.8, 0.9), V(0.3, -0.7, 1.2), V(0.4, -1.5, 1.7) },
		{ V(0, 0, 0), V(-0.1, 0.4, 0.8), V(-0.4, -1.2, 0.7), V(-0.4, -1.8, 1.2) },
	}, 0.6, c[1], c[2], METAL)
	PetFace.build(P, CF(head), 0.82, "long")
end

-- A wolf with the sun behind it.
function plans.eclipse(P)
	local L = P.look
	local c = L.mane or { L.accent, L.accent }
	four(P, {
		high = 1.6, front = V(1.36, 1.46, 1.42), hind = V(1.06, 1.1, 1.36), z = { -0.34, 0.82 }, drop = 0.1, legs = { 0.4, 0.5, 0.38 }, foot = paw(P, 0.5),
		stance = { { 10, 0 }, { -6, -2 }, { 22, -22 }, { 2, -18 } },
	})
	P.chain("Neck", { V(0, 1.9, -0.5), V(0, 2.5, -0.84) }, 1.2, 1.1, P.fur)
	-- (Dark fur standing up round the neck, each lock with an edge of light.)
	P.joint("mane", CF(0, 2.6, -0.62))
	for k = 0, 8 do
		local a = rad(-128 + k * 32)
		local turn = A(rad(16), 0, -a)
		local p = turn * CF(0, 1.06, 0.1)
		P.egg("Mane", p.X, p.Y, p.Z, 0.66, 1.36, 0.6, if k % 2 == 0 then P.fur else P.dark, nil, turn)
		p = turn * CF(0, 1.34, 0.26)
		P.egg("Ray", p.X, p.Y, p.Z, 0.44, 1.36, 0.3, c[k % 2 + 1], LIT, turn)
	end
	P.on("body")
	for k = 0, 2 do
		P.egg("Ruff", (k - 1) * 0.3, 1.78 - (if k == 1 then 0.24 else 0), -0.98, 0.56, 1.0, 0.46, L.belly, SOFT, A(rad(12), 0, (k - 1) * 0.3))
	end
	P.joint("tail", CF(0, 1.66, 1.4))
	-- (Burning, like the mane: three tongues of dark with the light at their tips.)
	P.bone("Tail", V(0, 0, -0.1), V(0, 0.5, 0.7), 0.6, P.fur)
	for k, s in { { 0, 1.7, 0.7 }, { -0.42, 1.24, 0.56 }, { 0.42, 1.3, 0.56 } } do
		local turn = A(rad(20), 0, -s[1])
		local p = CF(0, 0.5, 0.66) * turn * CF(0, s[2] * 0.44, 0)
		P.egg("Tail", p.X, p.Y, p.Z, s[3], s[2], s[3], if k == 1 then P.fur else P.dark, nil, turn)
		p = p * CF(0, s[2] * 0.44, 0)
		P.egg("Flame", p.X, p.Y, p.Z, s[3] * 0.46, s[2] * 0.62, s[3] * 0.46, L.accent, LIT, turn)
	end
	PetFace.build(P, CF(0, 2.82, -1.0), 0.94, "dog")
end

-- A whole whale, level in the air, with the night on its back.
function plans.whale(P)
	local L = P.look
	P.gait = "swim"
	local t = trunk(P, { { 1.36, -0.3, 2.9, 2.4, 3.1 }, { 1.46, 1.0, 1.9, 1.56, 2.5 } })
	P.egg("Belly", 0, 1.02, -0.4, 2.62, 1.8, 2.84, L.belly, SOFT)
	for k = -3, 3 do
		P.egg("Smile", k * 0.3, 1.16 + k * k * 0.03, -1.85 + k * k * 0.075, 0.4, 0.1, 0.16, shade(P.fur, -0.7), SOFT, A(0, k * -0.2, k * 0.1))
	end
	PetFace.blush(P, 1.1, 1.18, -1.32)
	coat(P, t, -1.5, 2.2)
	for _, side in SIDES do
		P.joint(if side < 0 then "wingL" else "wingR", CF(side * 1.2, 1.0, -0.2))
		P.egg("Flipper", side * 0.72, -0.28, 0.34, 1.9, 0.22, 0.86, P.fur, nil, A(0, side * -0.5, side * -0.4))
		P.egg("Flipper", side * 0.74, -0.34, 0.32, 1.56, 0.2, 0.6, (L.wings or { P.fur, P.fur })[2], SOFT, A(0, side * -0.5, side * -0.4))
	end
	P.joint("tail", CF(0, 1.54, 1.9))
	along(P, "Tail", { V(0, 0, 0), V(0, 0.36, 0.56), V(0, 0.92, 0.88) }, function(k)
		return 0.96 - k * 0.34
	end, function()
		return P.fur
	end)
	for _, side in SIDES do
		P.egg("Fluke", side * 0.72, 1.16, 1.06, 1.76, 0.24, 0.86, P.fur, nil, A(rad(-24), side * -0.5, side * 0.3))
		P.egg("Fluke", side * 0.92, 1.24, 1.24, 1.3, 0.2, 0.4, L.accent, LIT, A(rad(-24), side * -0.5, side * 0.3))
	end
	PetFace.eyes(P, CF(0, 1.56, -1.36), 1.06, 0.92)
	P.joint("horns", CF(0, 2.44, -0.5), 1.05)
	PetFace.crown(P)
end

-- Sat in the middle of nine tails, like a star with a face.
function plans.nova(P)
	local L = P.look
	P.gait = "soar"
	P.joint("body", CF(0, 0.55, 0.5))
	P.egg("Body", 0, 0.76, -0.36, 1.32, 2.2, 1.3, P.fur, nil, A(rad(-14), 0, 0))
	P.egg("Belly", 0, 0.9, -0.6, 1.0, 1.6, 0.98, L.belly, SOFT, A(rad(-12), 0, 0))
	PetLimbs.chest(P, 0, 1.24, -1.04, 0.96)
	for n, side in SIDES do
		P.joint(if n == 1 then "legFL" else "legFR", CF(side * 0.32, 1.4, -0.06))
		P.bone("Leg", V(0, -0.05, -0.05), V(0, -1.16, -0.36), 0.38, P.fur)
		P.egg("Foot", 0, -1.22, -0.48, 0.42, 0.32, 0.6, L.accent, LIT)
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.52, 0.5, 0.5))
		P.egg("Leg", side * 0.04, 0.02, -0.12, 0.64, 0.92, 1.1, P.fur)
		P.egg("Foot", side * 0.1, -0.32, -0.76, 0.42, 0.32, 0.62, L.accent, LIT)
	end
	P.joint("tail", CF(0, 0.95, 0.9))
	PetLimbs.tails(P, 9, 2.5, 1.7)
	PetFace.build(P, CF(0, 2.7, -0.4), 0.96, "dog")
end

-- Dusk: Vespera's own.

-- A small furry body hung between wings. Where the wings go is each one's own affair.
local function moth(P: Pen, y: number)
	local L = P.look
	P.gait = "flutter"
	P.joint("body", CF(0, y, 0))
	P.egg("Body", 0, 0, 0, 1.2, 1.26, 1.16, P.fur)
	-- (Rings of fur down its tail end.)
	for k = 0, 2 do
		P.egg("Belly", 0, -0.42 - k * 0.32, 0.12 + k * 0.16, 0.98 - k * 0.2, 0.5, 0.94 - k * 0.2, if k % 2 == 0 then L.belly else P.fur, SOFT, A(rad(-24), 0, 0))
	end
	for k = 0, 4 do
		local a = rad(-100 + k * 50)
		P.egg("Ruff", sin(a) * 0.56, 0.42, -cos(a) * 0.5, 0.66, 0.62, 0.6, L.ruff or L.belly, SOFT)
	end
	for _, side in SIDES do
		P.egg("Hand", side * 0.3, 0.0, -0.58, 0.24, 0.24, 0.34, P.dark, SOFT)
		P.egg("Foot", side * 0.24, -0.5, -0.36, 0.24, 0.34, 0.26, P.dark, SOFT)
	end
	PetFace.build(P, CF(0, y + 1.1, -0.2), 0.94)
end

-- Wings spread flat like a cloak on a wall, with a moon on each.
function plans.duskmoth(P)
	local L = P.look
	local c = L.wings or { P.dark, P.fur }
	moth(P, 1.5)
	for _, side in SIDES do
		P.joint(if side < 0 then "wingL" else "wingR", CF(side * 0.3, 1.7, 0.4) * A(0, side * rad(-14), 0))
		local function cell(name: string, x: number, y: number, z: number, w: number, h: number, turn: number, colour: Color3, look: any)
			P.egg(name, side * x, y, z, w, h, 0.12, colour, look or SOFT, A(0, 0, side * rad(turn)))
		end
		cell("Wing", 1.1, -0.66, 0.1, 2.1, 1.7, -40, c[1], nil)
		cell("Wing", 1.0, -0.6, 0.04, 1.5, 1.1, -40, c[2], nil)
		cell("Wing", 1.5, 0.2, 0.0, 3.0, 1.4, -14, shade(c[1], -0.25), nil)
		cell("Wing", 1.4, 0.22, -0.06, 2.6, 1.1, -14, c[1], nil)
		cell("Band", 1.9, 0.08, -0.1, 0.34, 1.12, -14, c[2], nil)
		cell("Eyelet", 1.3, 0.24, -0.12, 0.66, 0.66, 0, L.accent, METAL)
		cell("Eyelet", 1.38, 0.28, -0.17, 0.5, 0.5, 0, c[1], nil)
		cell("Eyelet", 1.1, -0.72, -0.02, 0.4, 0.4, 0, L.accent, METAL)
	end
end

-- Pale green, with two long ribbons to every beat.
function plans.lunamoth(P)
	local L = P.look
	local c = L.wings or { P.dark, P.fur }
	moth(P, 1.8)
	for _, side in SIDES do
		P.joint(if side < 0 then "wingL" else "wingR", CF(side * 0.3, 2.1, 0.36) * A(0, side * rad(-20), 0))
		local function cell(name: string, x: number, y: number, z: number, w: number, h: number, turn: number, colour: Color3, look: any)
			P.egg(name, side * x, y, z, w, h, 0.12, colour, look or SOFT, A(0, 0, side * rad(turn)))
		end
		cell("Wing", 1.42, 0.84, 0, 3.1, 1.56, 34, c[1], nil)
		cell("Wing", 1.38, 0.76, -0.06, 2.76, 1.22, 34, c[2], nil)
		cell("Wing", 0.94, -0.42, 0.08, 1.9, 1.44, -40, c[1], nil)
		cell("Wing", 0.9, -0.4, 0.02, 1.56, 1.12, -40, c[2], nil)
		-- (The ribbons, each with a twist at the end.)
		along(P, "Ribbon", curve(V(side * 1.3, -0.8, 0.12), V(side * 2.1, -1.3, 0.5), V(side * 1.2, -1.6, 1.2), V(side * 2.0, -2.2, 1.6), 4), function(t)
			return 0.3 - t * 0.12
		end, function(t)
			return c[2]:Lerp(c[1], t)
		end, function()
			return SOFT
		end)
		cell("Eyelet", 1.7, 0.98, -0.12, 0.52, 0.52, 0, L.gem or L.accent, LIT)
		cell("Eyelet", 1.76, 0.98, -0.17, 0.27, 0.27, 0, P.dark, nil)
		cell("Eyelet", 1.0, -0.48, -0.04, 0.34, 0.34, 0, L.accent, LIT)
	end
end

-- The queen's own butterfly, in her colours and a crown.
function plans.monarch(P)
	local L = P.look
	moth(P, 1.7)
	P.on("body")
	PetLimbs.neckwear(P, CF(0, 0.5, -0.12), 1.16)
	for _, side in SIDES do
		PetLimbs.petals(P, side, CF(side * 0.3, 2.1, 0.44) * A(0, side * rad(-22), 0), 3.4, 1)
		local c = L.wings or { P.dark, L.belly }
		-- (An eye on each half, ringed like a peacock's, and a tail to the lower one.)
		for _, e in { { 2.06, 1.72, 0.8 }, { 1.7, -0.8, 0.66 } } do
			P.egg("Eyelet", side * e[1], e[2], -0.02, e[3], e[3], 0.2, shade(c[1], -0.55), SOFT)
			P.egg("Eyelet", side * e[1], e[2], -0.05, e[3] * 0.76, e[3] * 0.76, 0.2, L.accent, LIT)
			P.egg("Eyelet", side * e[1], e[2], -0.08, e[3] * 0.5, e[3] * 0.5, 0.2, shade(c[1], -0.55), SOFT)
			P.egg("Eyelet", side * e[1], e[2] + 0.02, -0.11, e[3] * 0.26, e[3] * 0.26, 0.2, L.gem or L.accent, LIT)
		end
		P.egg("Vein", side * 1.86, -1.76, 0.12, 0.44, 1.5, 0.12, shade(c[1], -0.55), SOFT, A(0, 0, side * 0.24))
		P.egg("Cell", side * 1.86, -1.76, 0.07, 0.24, 1.2, 0.12, c[2], SOFT, A(0, 0, side * 0.24))
	end
	P.joint("crown", CF(0, 2.8, -0.2), 0.94)
	P.hoop("Crown", 1.0, 0.16, CF(0, 0.9, 0.1), Palette.Gold, 10)
	for k = -1, 1 do
		P.egg("Crown", k * 0.36, 1.2 - math.abs(k) * 0.1, -0.36 + math.abs(k) * 0.14, 0.26, 0.76, 0.24, Palette.Gold, METAL)
		P.egg("Gem", k * 0.36, 1.62 - math.abs(k) * 0.14, -0.36 + math.abs(k) * 0.14, 0.24, 0.26, 0.2, L.accent, LIT)
	end
end

-- The seasons' own.

-- Hardly there at all in front of what it's brought with it.
function plans.peacock(P)
	local L = P.look
	P.gait = "waddle"
	P.joint("body", CF(0, 1.28, 0))
	P.egg("Body", 0, 0, 0.14, 1.4, 1.36, 1.86, P.fur)
	P.chain("Neck", { V(0, 0.14, -0.5), V(0, 0.74, -0.72), V(0, 1.4, -0.66) }, 0.94, 0.64, L.belly:Lerp(P.fur, 0.5), P.fur)
	P.egg("Breast", 0, 0.06, -0.62, 1.04, 1.0, 0.86, L.belly, SOFT)
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.34, 0.8, 0.1))
		P.bone("Leg", V(0, 0, 0), V(0, -0.68, -0.04), 0.18, Palette.Gold, METAL)
		for k = -1, 1 do
			P.egg("Foot", k * 0.13, -0.73, -0.2, 0.14, 0.14, 0.46, Palette.Gold, METAL, A(0, k * -0.5, 0))
		end
		PetLimbs.folded(P, side, CF(side * 0.66, 1.42, 0.3) * A(rad(-10), 0, 0), V(0.3, 0.8, 1.5))
	end
	P.joint("tail", CF(0, 1.2, 0.86) * A(rad(10), 0, 0))
	for k = -4, 4 do
		local turn = A(0, 0, rad(-k * 21)) * CF(0, 0, math.abs(k) * 0.04)
		local far = 3.1 - math.abs(k) * 0.12
		local function on(name: string, y: number, z: number, w: number, h: number, d: number, colour: Color3, look: any)
			local p = turn * CF(0, y, z)
			P.egg(name, p.X, p.Y, p.Z, w, h, d, colour, look, turn.Rotation)
		end
		on("Quill", far * 0.5, 0, 0.78, far, 0.12, if k % 2 == 0 then P.fur else shade(P.fur, 0.16), nil)
		on("Vane", far * 0.86, -0.05, 0.92, 1.04, 0.16, L.belly, SOFT)
		on("Eyelet", far * 0.88, -0.12, 0.56, 0.68, 0.16, Palette.Gold, METAL)
		on("Pupil", far * 0.9, -0.19, 0.28, 0.36, 0.14, L.iris or L.accent, LIT)
	end
	PetFace.build(P, CF(0, 3.0, -0.76), 0.78, "bird")
end

-- Lying down, with more tail than it knows what to do with.
function plans.leopard(P)
	local L = P.look
	P.gait = "hop"
	local t = trunk(P, { { 0.86, -0.1, 1.5, 1.4, 1.8 }, { 0.8, 0.9, 1.4, 1.3, 1.7 } })
	coat(P, t, -1.0, 1.7)
	PetLimbs.chest(P, 0, 1.0, -0.96, 1.0)
	for n, side in SIDES do
		P.egg("Leg", side * 0.44, 0.28, -1.1, 0.5, 0.46, 1.3, P.fur)
		P.egg("Foot", side * 0.44, 0.26, -1.66, 0.56, 0.42, 0.56, L.belly)
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.68, 0.6, 1.06))
		P.egg("Leg", 0, 0, 0, 0.7, 1.1, 1.2, P.fur)
		P.egg("Foot", side * 0.12, -0.38, -0.6, 0.46, 0.36, 0.9, L.belly)
	end
	P.joint("tail", CF(0.2, 0.6, 1.6))
	along(P, "Tail", curve(V(0, 0, 0), V(1.0, -0.4, 1.0), V(2.3, -0.4, -0.4), V(1.7, 0.2, -2.1), 7), function(k)
		return 0.6 + sin(k * 2.2) * 0.14
	end, function(k)
		return if k > 0.95 or math.abs(k - 0.66) < 0.04 or math.abs(k - 0.33) < 0.04 then P.mark else P.fur
	end)
	PetFace.build(P, CF(0, 2.0, -0.74), 1.0)
end

-- Its wings make a heart. It's been practising.
function plans.lovebird(P)
	local L = P.look
	P.gait = "hop"
	P.joint("body", CF(0, 1.2, 0))
	P.egg("Body", 0, 0, 0, 1.56, 1.8, 1.5, P.fur, nil, A(rad(-10), 0, 0))
	P.egg("Belly", 0, -0.04, -0.26, 1.2, 1.4, 1.14, L.belly, SOFT, A(rad(-8), 0, 0))
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.34, 0.36, -0.16))
		for k = -1, 1 do
			P.egg("Foot", k * 0.13, -0.24, -0.14, 0.16, 0.18, 0.44, rgb(232, 150, 130), SOFT, A(0, k * -0.4, 0))
		end
		P.bone("Leg", V(0, 0.2, 0.06), V(0, -0.2, 0), 0.2, rgb(232, 150, 130), SOFT)
		-- (Half a heart to each.)
		local c = L.wings or { P.dark, L.belly }
		P.joint(if side < 0 then "wingL" else "wingR", CF(side * 0.3, 0.9, 0.62))
		for k, s in { { 2.0, 3.1 }, { 1.6, 2.6 }, { 1.1, 2.0 } } do
			local turn = A(0, 0, side * rad(-36))
			local p = turn * CF(0, 1.56 - k * 0.08, (k - 1) * -0.08)
			P.egg("Heart", p.X, p.Y, p.Z, s[1], s[2], 0.16, c[1]:Lerp(c[2], (k - 1) / 2), METAL, turn)
		end
	end
	P.joint("tail", CF(0, 0.7, 0.8))
	for _, x in { -0.14, 0.14 } do
		P.egg("Tail", x, -0.24, 0.3, 0.32, 0.18, 1.1, P.dark, nil, A(rad(36), x * 1.4, 0))
	end
	PetFace.build(P, CF(0, 2.46, -0.2), 1.0, "bird")
end

-- Tall and long in the foot, under a clover it found. Four leaves, naturally.
function plans.hare(P)
	local L = P.look
	upright(P, { body = V(1.24, 2.0, 1.16), y = 1.3, belly = V(0.92, 1.56, 0.86), feet = { 0.36, -0.34 }, foot = V(0.44, 0.34, 1.36), shoulder = V(0.5, 1.92, -0.12), hands = { V(-0.42, 1.28, -0.56), V(0.98, 1.74, -0.62) }, arm = 0.36 })
	P.gait = "hop"
	PetLimbs.chest(P, 0, 0.42, -0.5, 0.74)
	local leaf = rgb(48, 150, 70)
	P.on("armR")
	-- (Held in one paw, so it goes where the paw goes.)
	P.chain("Stem", { V(0.48, -0.7, -0.54), V(0.6, 0.6, -0.5), V(0.74, 1.9, -0.36) }, 0.15, 0.12, shade(leaf, -0.2))
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		local turn = A(rad(-24), 0, 0)
		local p = CF(0.76, 2.2, -0.4) * turn * CF(cos(a) * 0.52, sin(a) * 0.52, 0)
		P.egg("Leaf", p.X, p.Y, p.Z, 0.98, 0.98, 0.18, if k % 2 == 0 then leaf else shade(leaf, 0.14), SOFT, turn)
	end
	P.egg("Bead", 0.76, 2.2, -0.54, 0.3, 0.3, 0.2, Palette.Gold, METAL)
	P.joint("tail", CF(0, 0.7, 0.66))
	P.egg("Tail", 0, 0, 0.1, 0.6, 0.6, 0.56, L.belly)
	PetFace.build(P, CF(0, 2.88, -0.24), 0.86)
end

-- All knees. It has been standing for nearly a day now.
function plans.fawn(P)
	local t = four(P, {
		high = 1.5, front = V(0.94, 1.0, 1.06), hind = V(0.92, 0.96, 1.06), z = { -0.28, 0.5 }, legs = { 0.3, 0.32, 0.22 }, foot = hoof(P, 0.28),
		stance = { { 26, -4 }, { -10, 12 }, { 20, -34 }, { -14, -22 } },
	})
	coat(P, t, -0.75, 1.05)
	neck(P, V(0, 1.76, -0.46), V(0, 2.26, -0.62), 0.78, 0.72)
	P.joint("tail", CF(0, 1.72, 0.96))
	P.egg("Tail", 0, 0.16, 0.1, 0.44, 0.7, 0.42, Palette.White, SOFT, A(rad(-20), 0, 0))
	PetFace.build(P, CF(0, 2.66, -0.72), 1.0, "long")
end

-- A storm cloud with horns.
function plans.ram(P)
	local L = P.look
	local wool = L.wool or P.dark
	local t = four(P, {
		high = 1.4, front = V(1.6, 1.5, 1.5), hind = V(1.56, 1.46, 1.5), z = { -0.2, 0.72 }, legs = { 0.44, 0.46, 0.38 }, foot = hoof(P, 0.44),
		stance = { { 8, 0 }, { -6, -2 }, { 12, -12 }, { -2, -10 } },
	})
	for k, s in { { -0.3, 0 }, { 0.45, 0 }, { 1.05, 0 }, { -0.05, 58 }, { 0.65, 62 }, { -0.4, 82 }, { 0.3, 98 }, { 1.05, 80 } } do
		for n = if s[2] == 0 then 1 else -1, 1, 2 do
			local p = t.at(s[1], n * s[2], 0.9)
			P.egg("Wool", p.X, p.Y, p.Z, 0.98, 0.94, 0.98, if k % 2 == 0 then shade(wool, 0.12) else wool)
		end
	end
	for _, side in SIDES do
		for n, b in { { 1.72, 0.1, 0.5 }, { 1.42, 0.38, -0.7 }, { 1.14, 0.6, 0.5 } } do
			P.block("Bolt", side * (if n == 2 then 1.28 else 1.24), b[1], b[2], 0.14, 0.5, 0.18, L.bolts or L.accent, LIT, A(b[3], 0, 0))
		end
	end
	P.joint("tail", CF(0, 1.5, 1.5))
	P.egg("Tail", 0, 0, 0, 0.6, 0.6, 0.5, wool)
	PetFace.build(P, CF(0, 2.0, -1.12), 0.92)
	P.on("head")
	for k = -1, 1 do
		P.egg("Wool", k * 0.42, 0.86 - math.abs(k) * 0.14, 0.0, 0.76, 0.62, 0.86, if k == 0 then shade(wool, 0.12) else wool, SOFT)
	end
end

-- An island with a face.
function plans.turtle(P)
	local L = P.look
	local shell = L.shell or { P.dark, P.fur }
	P.gait = "swim"
	P.joint("body", CF(0, 0.9, 0.3))
	P.egg("Belly", 0, -0.16, 0, 2.3, 0.9, 2.5, L.belly)
	P.egg("Shell", 0, 0.24, 0.04, 2.76, 2.1, 2.96, shell[1])
	P.egg("Rim", 0, 0.0, 0.04, 3.0, 0.5, 3.2, shell[2])
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		P.egg("Scute", sin(a) * 0.86, 0.94, 0.04 + cos(a) * 0.92, 0.76, 0.42, 0.8, shell[2], METAL, A(cos(a) * 0.62, 0, sin(a) * -0.62))
	end
	P.egg("Scute", 0, 1.24, 0.04, 0.86, 0.2, 0.9, shade(shell[2], 0.2), METAL)
	-- (Coral has moved in on top.)
	local function branch(x: number, z: number, tall: number, colour: Color3)
		P.bone("Coral", V(x, 1.0, z), V(x * 1.2, 1.0 + tall, z), 0.28, colour)
		P.bone("Coral", V(x * 1.1, 1.0 + tall * 0.5, z), V(x * 1.2 + 0.3, 1.0 + tall * 0.94, z - 0.1), 0.2, colour)
		P.bone("Coral", V(x * 1.1, 1.0 + tall * 0.4, z), V(x * 1.2 - 0.3, 1.0 + tall * 0.8, z + 0.1), 0.2, colour)
	end
	branch(0.34, 0.3, 1.14, L.accent)
	branch(-0.46, 0.1, 0.8, shade(L.accent, 0.3))
	branch(0.02, -0.4, 0.62, shade(L.accent, -0.14))
	for n, side in SIDES do
		-- (Long flippers in front, short ones behind.)
		P.joint(if n == 1 then "wingL" else "wingR", CF(side * 1.0, 0.74, -0.6))
		P.egg("Flipper", side * 0.7, -0.2, -0.04, 1.9, 0.26, 0.8, P.fur, nil, A(0, side * 0.5, side * -0.3))
		for k = 0, 1 do
			P.egg("Spot", side * (0.5 + k * 0.5), -0.03 - k * 0.14, -0.16 - k * 0.24, 0.36, 0.14, 0.32, P.mark, SOFT, A(0, side * 0.5, side * -0.3))
		end
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.9, 0.66, 1.4))
		P.egg("Flipper", side * 0.26, -0.18, 0.22, 0.9, 0.24, 0.66, P.fur, nil, A(0, side * -0.8, side * -0.3))
	end
	P.joint("tail", CF(0, 0.7, 1.8))
	P.egg("Tail", 0, 0, 0.14, 0.36, 0.28, 0.6, P.fur)
	PetFace.build(P, CF(0, 1.5, -1.62), 0.92)
end

-- Mostly beak. It's worked out how to stand up.
function plans.toucan(P)
	local L = P.look
	P.gait = "hop"
	P.joint("body", CF(0, 1.36, 0.1))
	P.egg("Body", 0, 0, 0, 1.4, 2.0, 1.4, P.fur, nil, A(rad(-20), 0, 0))
	P.egg("Belly", 0, 0.42, -0.42, 1.12, 1.06, 0.92, L.belly, SOFT, A(rad(-16), 0, 0))
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.32, 0.6, 0.08))
		P.bone("Leg", V(0, 0, 0), V(0, -0.42, -0.04), 0.2, rgb(110, 150, 196), SOFT)
		for k = -1, 1 do
			P.egg("Foot", k * 0.14, -0.52, -0.18, 0.17, 0.17, 0.5, rgb(110, 150, 196), SOFT, A(0, k * -0.4, 0))
		end
		PetLimbs.folded(P, side, CF(side * 0.68, 1.42, 0.3) * A(rad(-46), 0, 0), V(0.3, 0.9, 1.7))
	end
	P.joint("tail", CF(0, 0.76, 0.8))
	for k = -1, 1 do
		P.egg("Tail", k * 0.18, -0.16, 0.56, 0.34, 0.16, 1.6, if k == 0 then P.fur else L.accent, SOFT, A(rad(24), k * 0.16, 0))
	end
	PetFace.build(P, CF(0, 2.72, -0.36), 0.94, "bird")
end

-- Flat out, with its own light streaming off behind.
function plans.wolf(P)
	local L = P.look
	local t = four(P, {
		high = 1.28, front = V(1.2, 1.22, 1.5), hind = V(1.0, 1.02, 1.5), z = { -0.5, 0.78 }, legs = { 0.36, 0.44, 0.34 }, foot = paw(P, 0.44),
		stance = { { 58, 30 }, { 34, 12 }, { -26, -52 }, { -44, -62 } },
	})
	coat(P, t, -1.2, 1.5)
	PetLimbs.chest(P, 0, 1.42, -1.14, 0.94)
	P.joint("tail", CF(0, 1.44, 1.4))
	for k = 0, 5 do
		local u = k / 5
		local size = 0.96 - u * 0.62
		P.egg("Tail", 0, 0.06 + u * 1.5, 0.2 + u * 1.7, size, size, size * 1.3, L.accent:Lerp(P.fur, 0.5 - u * 0.5), { material = Neon, fade = u * 0.4, shadow = false }, A(rad(-40), 0, 0))
	end
	P.stone("Spark", 0.46, 1.1, 1.3, 0.24, L.accent)
	P.stone("Spark", -0.44, 1.6, 1.8, 0.18, L.accent)
	PetFace.build(P, CF(0, 2.06, -1.3), 0.94, "dog")
end

-- A nut, a scarf, and a tail that keeps the rain off both.
function plans.squirrel(P)
	local L = P.look
	upright(P, { body = V(1.46, 1.66, 1.4), y = 1.06, belly = V(1.12, 1.32, 1.06), feet = { 0.48, -0.26 }, foot = V(0.46, 0.38, 1.0), shoulder = V(0.6, 1.46, -0.16), hands = { V(-0.38, 1.1, -0.96), V(0.38, 1.1, -0.96) }, arm = 0.36 })
	P.gait = "hop"
	P.egg("Nut", 0, 0.0, -1.16, 0.72, 0.84, 0.7, rgb(206, 146, 72), METAL)
	P.egg("Cup", 0, 0.32, -1.16, 0.84, 0.42, 0.82, rgb(104, 66, 38))
	P.bone("Stem", V(0, 0.46, -1.16), V(0.06, 0.72, -1.12), 0.14, rgb(84, 54, 32))
	PetLimbs.neckwear(P, CF(0, 0.62, -0.14), 1.24)
	P.joint("tail", CF(0, 0.5, 0.7))
	along(P, "Tail", curve(V(0, 0, 0), V(0, 0.2, 2.2), V(0, 2.5, 1.6), V(0, 3.5, 0.4), 6), function(t)
		return 0.7 + sin(t * 2.5) * 0.66
	end, function(t)
		return if t > 0.9 then L.belly elseif t > 0.7 then P.fur:Lerp(L.belly, 0.4) else P.fur
	end)
	P.egg("Tail", 0, 3.3, -0.1, 0.96, 0.8, 0.96, L.belly)
	PetFace.build(P, CF(0, 2.36, -0.24), 0.94)
end

-- A plum with wings, in a hat it won't take off.
function plans.bat(P)
	local L = P.look
	P.gait = "flutter"
	P.joint("body", CF(0, 1.2, 0.1))
	P.egg("Body", 0, 0, 0, 1.24, 1.3, 1.16, P.fur)
	P.egg("Belly", 0, 0.0, -0.2, 0.94, 1.0, 0.86, L.belly, SOFT)
	for n, side in SIDES do
		P.joint(if n == 1 then "legBL" else "legBR", CF(side * 0.28, 0.66, -0.06))
		P.egg("Foot", 0, -0.12, 0, 0.32, 0.34, 0.42, P.dark)
		for k = -1, 1, 2 do
			P.egg("Claw", k * 0.08, -0.26, -0.14, 0.1, 0.14, 0.2, L.claws or Palette.White, METAL)
		end
		PetLimbs.leather(P, side, CF(side * 0.42, 1.5, 0.3), 0.8, 14)
	end
	PetFace.build(P, CF(0, 2.24, -0.14), 1.04)
	P.on("head")
	for _, side in SIDES do
		P.egg("Fang", side * 0.17, -0.66, -0.94, 0.13, 0.24, 0.1, Palette.White, SOFT)
	end
end

-- The size of a shed, and very sorry about the lamp.
function plans.moose(P)
	local L = P.look
	four(P, {
		high = 1.84, front = V(1.54, 1.7, 1.56), hind = V(1.2, 1.24, 1.44), z = { -0.36, 0.92 }, drop = 0.16, legs = { 0.42, 0.54, 0.36 }, foot = hoof(P, 0.46),
		stance = { { 6, 0 }, { -6, 2 }, { 18, -16 }, { 2, -14 } },
	})
	P.egg("Hump", 0, 2.5, -0.26, 1.16, 0.96, 1.3, P.dark)
	P.chain("Neck", { V(0, 2.2, -0.7), V(0, 2.56, -1.1) }, 1.2, 1.06, P.fur)
	P.egg("Beard", 0, 1.7, -1.42, 0.4, 0.96, 0.4, L.ruff or P.dark, SOFT)
	PetLimbs.neckwear(P, CF(0, 2.2, -0.86) * A(rad(-46), 0, 0), 1.24)
	P.joint("tail", CF(0, 1.96, 1.6))
	P.egg("Tail", 0, 0, 0, 0.34, 0.5, 0.34, P.dark)
	PetFace.build(P, CF(0, 2.86, -1.34), 0.92, "long")
end

-- Knows the way, and has brought its own lights.
function plans.reindeer(P)
	local L = P.look
	four(P, {
		high = 1.58, front = V(1.24, 1.3, 1.34), hind = V(1.12, 1.16, 1.34), z = { -0.34, 0.72 }, legs = { 0.36, 0.44, 0.32 }, foot = hoof(P, 0.42),
		stance = { { 32, -34, true }, { -4, 0 }, { 18, -16 }, { 4, -14 } },
	})
	-- (A blanket for the cold.)
	local c = L.scarf or { P.dark, L.belly }
	P.egg("Rug", 0, 1.68, 0.3, 1.36, 1.24, 1.0, c[1], SOFT)
	P.egg("Rug", 0, 1.66, 0.3, 1.33, 1.22, 1.2, c[2], SOFT)
	P.chain("Neck", { V(0, 1.86, -0.62), V(0, 2.42, -0.9) }, 1.0, 0.9, P.fur)
	PetLimbs.chest(P, 0, 1.86, -1.06, 1.0)
	P.joint("tail", CF(0, 1.76, 1.36))
	P.egg("Tail", 0, 0.1, 0.06, 0.44, 0.56, 0.42, L.belly, SOFT)
	PetFace.build(P, CF(0, 2.7, -1.06), 0.94, "long")
end

return plans
