--!strict
-- Builds a pet from its look (Shared/Pets): a big-headed little animal, about three and a half studs
-- tall, facing -Z, with feelers and a butterfly's wings. Its moving parts are handed back by name,
-- so a screen can flap the wings, wag the tail and blink the eyes (client/Views/PetView).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Pets = require(script.Parent.Parent.Pets)

local Pet = {}

export type Limb = { part: BasePart, offset: CFrame } -- offset from its joint
export type Joint = { base: CFrame, limbs: { Limb } } -- base: where the joint is, from the pet's middle
export type Built = { model: Model, root: Part, joints: { [string]: Joint } }

local Neon = Enum.Material.Neon

local function noseOf(look: Pets.Look): Color3
	return if look.inner and look.inner ~= Palette.Ink then Palette.shade(look.inner, -0.1) else Palette.Pink
end

function Pet.build(id: string, at: CFrame, parent: Instance?): Built
	local pet = Pets.byId[id] or Pets.list[1]
	local L = pet.look
	local m = Kit.model(nil, "Pet")
	m:SetAttribute("Pet", pet.id)
	local root = Kit.block(m, "Root", Vector3.new(1, 1, 1), at, Palette.White, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local joints: { [string]: Joint } = {}
	local current: Joint

	-- Everything after this moves with the joint named, whose middle is `base` from the root.
	local function joint(name: string, base: CFrame)
		current = { base = base, limbs = {} }
		joints[name] = current
	end
	local function add(p: BasePart): BasePart
		table.insert(current.limbs, { part = p, offset = (at * current.base):Inverse() * p.CFrame })
		return p
	end
	local function egg(name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, colour: Color3, look: Kit.Look?, turn: CFrame?)
		return add(Kit.egg(m, name, Vector3.new(sx, sy, sz), at * current.base * CFrame.new(x, y, z) * (turn or CFrame.new()), colour, look))
	end
	local dark = Palette.shade(L.fur, -0.22)
	local mark = L.mark or dark

	-- Body and paws.
	joint("body", CFrame.new(0, 0.95, 0.15))
	egg("Body", 0, 0, 0, 1.75, 1.6, 1.85, L.fur)
	egg("Belly", 0, -0.08, -0.32, 1.35, 1.25, 1.35, L.belly)
	for _, x in { -0.5, 0.5 } do
		egg("Paw", x, -0.72, -0.5, 0.66, 0.52, 0.8, L.fur)
		egg("Paw", x, -0.74, 0.55, 0.62, 0.48, 0.72, dark)
	end
	if L.marks == "stripes" then
		for k = 0, 2 do
			egg("Stripe", 0, 0.1 - k * 0.04, 0.05 + k * 0.42, 1.8 - k * 0.22, 1.62 - k * 0.18, 0.2, mark, { shadow = false })
		end
	elseif L.marks == "spots" then
		for _, s in { { 0.72, 0.35, 0.2 }, { -0.72, 0.35, 0.35 }, { 0.3, 0.7, 0.45 }, { -0.35, 0.66, 0.7 }, { 0.62, 0.1, 0.72 } } do
			egg("Spot", s[1], s[2], s[3], 0.46, 0.46, 0.46, mark, { shadow = false })
		end
	end

	-- Tail.
	joint("tail", CFrame.new(0, 1.0, 1.0))
	if L.tail == "puff" then
		egg("Tail", 0, 0.15, 0.2, 0.8, 0.8, 0.8, Palette.shade(L.fur, 0.3))
	elseif L.tail == "cat" then
		for k = 0, 3 do
			egg("Tail", 0, k * 0.32, 0.25 + math.sin(k * 0.7) * 0.4, 0.36, 0.5, 0.42, if k == 3 then mark else L.fur)
		end
	elseif L.tail == "bush" then
		egg("Tail", 0, 0.35, 0.5, 0.85, 1.1, 1.1, if L.mane then L.mane[1] else L.fur, nil, CFrame.Angles(math.rad(-30), 0, 0))
		egg("Tail", 0, 0.95, 0.85, 0.75, 1.05, 0.85, if L.mane then L.mane[3] else L.belly, { material = if L.glow then Neon else nil }, CFrame.Angles(math.rad(-10), 0, 0))
	elseif L.tail == "fin" then
		egg("Tail", 0, 0.2, 0.7, 0.24, 1.0, 1.5, L.wings[2])
		egg("Tail", 0, 0.25, 1.15, 0.2, 1.4, 0.7, L.wings[1])
	elseif L.tail == "tuft" then
		egg("Tail", 0, 0.25, 0.35, 0.28, 0.4, 0.9, L.fur, nil, CFrame.Angles(math.rad(-35), 0, 0))
		egg("Tail", 0, 0.65, 0.8, 0.6, 0.75, 0.6, if L.mane then L.mane[1] else Palette.Orange)
	elseif L.tail == "dragon" then
		for k = 0, 3 do
			egg("Tail", 0, k * 0.1, 0.3 + k * 0.42, 0.8 - k * 0.15, 0.75 - k * 0.14, 0.75, L.fur)
			egg("Spine", 0, 0.38 + k * 0.06, 0.3 + k * 0.42, 0.18, 0.42, 0.34, L.wings[1])
		end
		egg("Flame", 0, 0.5, 1.95, 0.5, 0.75, 0.5, Palette.Yellow, { material = Neon, shadow = false })
	end

	-- Wings: two a side, each in rings of colour from the edge in, like stained glass.
	for _, side in { -1, 1 } do
		joint(if side < 0 then "wingL" else "wingR", CFrame.new(side * 0.42, 1.45, 0.62))
		local edge, middle, eye = L.wings[1], L.wings[2], L.wings[3]
		local lit: Kit.Look = { material = if L.glow then Neon else nil, shadow = false, fade = if L.glow then 0.1 else 0 }
		local upper = CFrame.Angles(0, 0, side * math.rad(-34))
		egg("Wing", side * 1.18, 0.78, 0, 1.55, 2.35, 0.16, edge, nil, upper)
		egg("Wing", side * 1.12, 0.74, 0, 1.2, 1.9, 0.22, middle, lit, upper)
		egg("Wing", side * 1.24, 0.98, 0, 0.58, 0.86, 0.28, eye, lit, upper)
		local lower = CFrame.Angles(0, 0, side * math.rad(34))
		egg("Wing", side * 0.98, -0.5, 0.06, 1.15, 1.6, 0.14, edge, nil, lower)
		egg("Wing", side * 0.94, -0.46, 0.06, 0.84, 1.22, 0.2, middle, lit, lower)
		egg("Wing", side * 1.02, -0.62, 0.06, 0.38, 0.5, 0.26, eye, lit, lower)
	end

	-- Head.
	joint("head", CFrame.new(0, 2.2, -0.35))
	if L.mane then
		local n = 11
		for k = 1, n do
			local a = k / n * math.pi * 2
			egg("Mane", math.sin(a) * 1.12, math.cos(a) * 1.05 + 0.02, 0.42, 1.0, 1.15, 0.8, L.mane[(k - 1) % #L.mane + 1], nil, CFrame.Angles(0, 0, -a))
		end
	end
	egg("Head", 0, 0, 0, 2.3, 2.0, 2.0, L.fur)
	if L.marks == "mask" then
		if pet.id == "pandamoth" then
			for _, x in { -0.52, 0.52 } do
				egg("Patch", x, 0.02, -0.66, 0.78, 0.86, 0.6, mark, { shadow = false }, CFrame.Angles(0, 0, x * 0.5))
			end
		else
			for _, x in { -0.45, 0.45 } do
				egg("Mask", x, -0.12, -0.42, 1.0, 1.15, 1.2, mark, { shadow = false })
			end
		end
	elseif L.marks == "stripes" then
		for _, x in { -0.34, 0, 0.34 } do
			egg("Stripe", x, 0.74, -0.42, 0.17, 0.5, 0.7, mark, { shadow = false }, CFrame.Angles(math.rad(-28), 0, 0))
		end
	elseif L.marks == "spots" then
		for _, s in { { 0.72, 0.62, 0 }, { -0.62, 0.7, -0.1 }, { 0.1, 0.92, 0.1 } } do
			egg("Spot", s[1], s[2], s[3], 0.44, 0.4, 0.44, mark, { shadow = false })
		end
	end

	-- Snout.
	if L.snout == "cat" then
		egg("Snout", 0, -0.36, -0.86, 0.72, 0.5, 0.46, L.belly)
		egg("Nose", 0, -0.22, -1.08, 0.22, 0.16, 0.14, noseOf(L))
	elseif L.snout == "big" then
		egg("Snout", 0, -0.36, -0.86, 0.98, 0.68, 0.6, L.belly)
		egg("Nose", 0, -0.18, -1.13, 0.34, 0.24, 0.18, Palette.Ink)
	elseif L.snout == "bill" then
		egg("Bill", 0, -0.3, -1.12, 0.95, 0.26, 0.8, Palette.Orange)
		egg("Bill", 0, -0.42, -1.06, 0.78, 0.2, 0.62, Palette.shade(Palette.Orange, -0.12))
	elseif L.snout == "beak" then
		egg("Beak", 0, -0.24, -1.02, 0.36, 0.42, 0.42, Palette.Yellow, nil, CFrame.Angles(math.rad(24), 0, 0))
	else
		egg("Smile", 0, -0.4, -0.93, 0.5, 0.1, 0.14, Palette.shade(L.fur, -0.4), { shadow = false })
	end

	-- Cheeks and eyes.
	for _, x in { -1, 1 } do
		egg("Cheek", x * 0.78, -0.32, -0.7, 0.36, 0.24, 0.22, Palette.Pink, { shadow = false })
	end
	joint("eyes", CFrame.new(0, 2.24, -1.22))
	for _, x in { -0.5, 0.5 } do
		egg("Eye", x, 0, 0.03, 0.46, 0.66, 0.3, Palette.Ink, { shine = 0.1, shadow = false })
		egg("Glint", x + 0.08, 0.15, -0.1, 0.17, 0.2, 0.12, Palette.White, { material = Neon, shadow = false })
		egg("Glint", x - 0.08, -0.13, -0.1, 0.09, 0.1, 0.1, Palette.White, { material = Neon, shadow = false })
	end

	-- Ears.
	for _, side in { -1, 1 } do
		joint(if side < 0 then "earL" else "earR", CFrame.new(side * 0.72, 2.95, -0.2))
		local inner = L.inner or L.belly
		if L.ears == "cat" then
			egg("Ear", side * 0.12, 0.2, 0, 0.74, 1.15, 0.42, L.fur, nil, CFrame.Angles(0, 0, side * math.rad(-16)))
			egg("Ear", side * 0.12, 0.16, -0.14, 0.42, 0.78, 0.26, inner, { shadow = false }, CFrame.Angles(0, 0, side * math.rad(-16)))
		elseif L.ears == "bunny" then
			egg("Ear", side * 0.1, 0.72, 0, 0.62, 1.95, 0.38, L.fur, nil, CFrame.Angles(0, 0, side * math.rad(-14)))
			egg("Ear", side * 0.1, 0.7, -0.13, 0.34, 1.5, 0.24, inner, { shadow = false }, CFrame.Angles(0, 0, side * math.rad(-14)))
		elseif L.ears == "round" then
			egg("Ear", side * 0.14, 0.04, 0, 0.8, 0.8, 0.42, if L.marks == "mask" then mark else L.fur)
			egg("Ear", side * 0.14, 0.02, -0.13, 0.46, 0.46, 0.26, inner, { shadow = false })
		elseif L.ears == "flop" then
			egg("Ear", side * 0.42, -0.42, 0, 0.5, 1.15, 0.7, if L.marks == "spots" and pet.rarity == "Common" then mark else dark, nil, CFrame.Angles(0, 0, side * math.rad(24)))
		elseif L.ears == "fin" then
			for k = -1, 1 do
				egg("Frill", side * 0.62, -0.42 + k * 0.42, 0.1, 1.0, 0.28, 0.26, inner, nil, CFrame.Angles(0, 0, side * math.rad(24 * k + 8)))
			end
		end
	end

	-- Horns, a crown.
	joint("horns", CFrame.new(0, 3.1, -0.3))
	if L.horns == "one" then
		for k = 0, 4 do
			egg("Horn", 0, 0.1 + k * 0.27, -0.25 - k * 0.09, 0.46 - k * 0.085, 0.36, 0.46 - k * 0.085, Palette.Rainbow[(k * 2) % 9 + 1], { material = Neon, shadow = false })
		end
	elseif L.horns == "small" then
		for _, x in { -0.42, 0.42 } do
			egg("Horn", x, 0.1, -0.1, 0.3, 0.66, 0.3, Palette.Gold, { shine = 0.15 }, CFrame.Angles(math.rad(14), 0, -x * 0.5))
		end
	elseif L.horns == "antlers" then
		for _, x in { -1, 1 } do
			egg("Horn", x * 0.5, 0.35, 0, 0.24, 1.2, 0.24, Palette.Gold, { shine = 0.15 }, CFrame.Angles(0, 0, -x * 0.45))
			egg("Horn", x * 0.98, 0.72, 0, 0.2, 0.75, 0.2, Palette.Gold, { shine = 0.15 }, CFrame.Angles(0, 0, -x * 1.2))
			egg("Horn", x * 0.62, 1.0, 0, 0.2, 0.7, 0.2, Palette.Gold, { shine = 0.15 }, CFrame.Angles(0, 0, x * 0.35))
			egg("Bud", x * 0.52, 1.36, 0, 0.3, 0.3, 0.3, Palette.Pink, { material = Neon, shadow = false })
			egg("Bud", x * 1.32, 0.86, 0, 0.3, 0.3, 0.3, Palette.Yellow, { material = Neon, shadow = false })
		end
	elseif L.horns == "crown" then
		for k = 1, 7 do
			local a = k / 7 * math.pi * 2
			egg("Crown", math.sin(a) * 0.52, 0.22, math.cos(a) * 0.52 + 0.15, 0.3, 0.72, 0.3, Palette.Gold, { shine = 0.2 })
			egg("Gem", math.sin(a) * 0.52, 0.62, math.cos(a) * 0.52 + 0.15, 0.24, 0.24, 0.24, Palette.Rainbow[k], { material = Neon, shadow = false })
		end
	end

	-- Feelers: what they all have in common.
	for _, side in { -1, 1 } do
		joint(if side < 0 then "feelerL" else "feelerR", CFrame.new(side * 0.26, 3.12, -0.55))
		for k = 0, 2 do
			egg("Feeler", side * (0.06 + k * 0.13), 0.12 + k * 0.27, -0.03 - k * 0.09, 0.11, 0.36, 0.11, Palette.Ink, { shadow = false }, CFrame.Angles(math.rad(16), 0, side * math.rad(-20 - k * 6)))
		end
		egg("Bulb", side * 0.47, 0.98, -0.3, 0.32, 0.32, 0.32, L.wings[2], { material = Neon, shadow = false })
	end
	if parent then
		m.Parent = parent
	end
	return { model = m, root = root, joints = joints }
end

-- Puts a pet at `at`, with each joint turned by `pose` (a joint it doesn't name stays as built).
function Pet.pose(built: Built, at: CFrame, pose: { [string]: CFrame })
	built.root.CFrame = at
	for name, joint in built.joints do
		local turn = pose[name]
		local cf = at * joint.base * (turn or CFrame.new())
		for _, limb in joint.limbs do
			limb.part.CFrame = cf * limb.offset
		end
	end
end

return Pet
