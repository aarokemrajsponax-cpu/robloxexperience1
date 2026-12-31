--!strict
-- What there is to find in the owner's shows and on the holidays (Shared/Hunts): a carved pumpkin, a present on a
-- parachute, a love letter with wings, a clover, a painted egg, a turkey. Each stands at the middle, facing -Z,
-- between three and five studs tall. (The raccoons are the game's own: client/Views/PetView; their bag's here.)

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)

local Find = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local PLAIN: Kit.Look = { shadow = false }

-- `joint`: which of Built.joints it moves with (and `off` is from there).
export type Piece = { part: BasePart, off: CFrame, size: Vector3, fade: number, joint: string? }
export type Built = { model: Model, pieces: { Piece }, joints: { [string]: CFrame }, high: number }

type Maker = (m: Model, joint: (name: string, at: CFrame) -> (() -> ()), gold: boolean, seed: number) -> number

-- A golden one's the same, all in gold.
local GILT = { rgb(250, 186, 40), rgb(255, 212, 92), rgb(222, 142, 22), rgb(255, 238, 176) }
local function shine(gold: boolean): Kit.Look
	return if gold then { shine = 0.16, shadow = false } else PLAIN
end

local MAKE: { [string]: Maker } = {}

function MAKE.Pumpkins(m, _joint, gold)
	local look = shine(gold)
	local skin, deep = if gold then GILT[1] else rgb(240, 126, 34), if gold then GILT[3] else rgb(214, 98, 24)
	for k = 0, 8 do
		-- (Fat ribs, all round.)
		local a = k / 9 * math.pi * 2 + math.pi / 9
		Kit.egg(m, "Rib", V(2.1, 3.1, 2.3), A(0, a, 0) * CF(0, 1.62, -1.12), if k % 2 == 0 then skin else deep, look)
	end
	Kit.egg(m, "Inside", V(3.5, 2.7, 3.5), CF(0, 1.6, 0), deep, look)
	Kit.cylinder(m, "Stem", 0.62, 0.9, CF(0, 3.2, 0) * A(0, 0, -0.14), rgb(96, 122, 52), PLAIN)
	Kit.cylinder(m, "Stem", 0.46, 0.7, CF(0.24, 3.76, 0) * A(0, 0, -0.62), rgb(116, 146, 62), PLAIN)
	Kit.egg(m, "Leaf", V(1.3, 0.16, 0.8), CF(-0.7, 3.2, -0.2) * A(0.1, 0.4, 0.3), rgb(104, 152, 66), PLAIN)
	-- Its face, lit from inside.
	local lit = if gold then rgb(255, 252, 226) else rgb(255, 222, 104)
	for _, x in { -1, 1 } do
		local z = -2.27
		Kit.triangle(m, "Eye", V(x * 0.36, 1.9, z), V(x * 1.14, 1.96, z + 0.2), V(x * 0.8, 2.62, z + 0.12), 0.3, lit, NEON)
	end
	Kit.triangle(m, "Nose", V(-0.24, 1.5, -2.36), V(0.24, 1.5, -2.36), V(0, 1.86, -2.36), 0.3, lit, NEON)
	-- (A grin, with two teeth in it.)
	for k = -3, 3 do
		local x = k * 0.36
		local bite = k == -1 or k == 2
		Kit.block(m, "Grin", V(0.4, if bite then 0.22 else 0.5, 0.3), CF(x, 0.82 + math.abs(k) ^ 1.7 * 0.075 - (if bite then 0.14 else 0), -2.3 + math.abs(k) * 0.075) * A(0, x * 0.24, k * 0.14), lit, NEON)
	end
	return 4
end

function MAKE.Eggs(m, _joint, gold, seed)
	local look = shine(gold)
	-- (Two colours and white: each one's its own.)
	local sets = { { rgb(255, 158, 186), rgb(255, 232, 150) }, { rgb(126, 196, 250), rgb(255, 255, 255) }, { rgb(178, 150, 246), rgb(255, 214, 236) }, { rgb(134, 218, 158), rgb(255, 246, 190) }, { rgb(255, 190, 110), rgb(255, 255, 255) } }
	local two = if gold then { GILT[1], GILT[4] } else sets[seed % #sets + 1]
	local WIDE, TALL, MID = 3.1, 4.1, 2.3
	Kit.egg(m, "Egg", V(WIDE, TALL, WIDE), CF(0, MID, 0), two[1], look)
	local function round(y: number): number
		return WIDE * math.sqrt(math.max(0, 1 - (y / (TALL / 2)) ^ 2))
	end
	for _, y in { -0.72, 0.72 } do
		Kit.cylinder(m, "Band", round(y) + 0.09, 0.34, CF(0, MID + y, 0), two[2], look)
	end
	-- (A zigzag round the middle, and dots over it.)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		Kit.block(m, "Zig", V(0.98, 0.24, 0.16), A(0, a, 0) * CF(0, MID, -round(0) / 2 - 0.01) * A(0, 0, if k % 2 == 0 then 0.6 else -0.6), two[2], look)
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		Kit.egg(m, "Dot", V(0.46, 0.46, 0.2), A(0, a, 0) * CF(0, MID + 1.24, -round(1.24) / 2) * A(0.62, 0, 0), two[2], look)
	end
	-- In a nest of new grass.
	for k = 0, 8 do
		Kit.egg(m, "Grass", V(0.5, 1.5 + k % 3 * 0.35, 0.26), A(0, k / 9 * math.pi * 2, 0) * CF(0, 0.45, -1.34) * A(-0.5, 0, 0), if k % 2 == 0 then rgb(112, 190, 86) else rgb(88, 164, 74), PLAIN)
	end
	return 4.4
end

function MAKE.Gifts(m, joint, gold, seed)
	local look = shine(gold)
	local sets = { { rgb(214, 48, 60), rgb(255, 246, 226) }, { rgb(38, 132, 92), rgb(255, 214, 120) }, { rgb(62, 118, 206), rgb(244, 248, 255) }, { rgb(250, 246, 236), rgb(214, 48, 60) } }
	local two = if gold then { GILT[1], rgb(214, 48, 60) } else sets[seed % #sets + 1]
	Kit.block(m, "Box", V(3.1, 2.5, 3.1), CF(0, 1.3, 0), two[1], look)
	Kit.block(m, "Lid", V(3.5, 0.72, 3.5), CF(0, 2.76, 0), Palette.shade(two[1], if gold then 0.25 else 0.1), look)
	Kit.block(m, "Ribbon", V(0.7, 3.16, 3.62), CF(0, 1.6, 0), two[2], PLAIN)
	Kit.block(m, "Ribbon", V(3.62, 3.16, 0.7), CF(0, 1.6, 0), two[2], PLAIN)
	for _, x in { -1, 1 } do
		Kit.egg(m, "Bow", V(1.6, 0.94, 0.8), CF(x * 0.76, 3.62, 0) * A(0, 0, x * 0.5), two[2], PLAIN)
		Kit.egg(m, "Loop", V(0.86, 0.44, 0.9), CF(x * 0.84, 3.68, 0) * A(0, 0, x * 0.5), Palette.shade(two[2], -0.25), PLAIN)
		Kit.block(m, "Tail", V(0.46, 1.2, 0.1), CF(x * 0.5, 3.2, -1.1) * A(-1.1, x * 0.5, 0), two[2], PLAIN)
	end
	Kit.ball(m, "Knot", 0.72, CF(0, 3.42, 0), Palette.shade(two[2], -0.08), PLAIN)
	-- What it comes down on.
	local done = joint("chute", CF(0, 3.2, 0))
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		Kit.egg(m, "Silk", V(2.9, 0.5, 4.5), A(0, a, 0) * CF(0, 9.1, -2.3) * A(-0.52, 0, 0), if k % 2 == 0 then two[1] else rgb(255, 250, 240), PLAIN)
		if k % 2 == 0 then
			local from, to = V(0, 3.3, 0), (A(0, a, 0) * CF(0, 8.1, -4)).Position
			Kit.block(m, "Cord", V(0.09, 0.09, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), rgb(250, 244, 230), PLAIN)
		end
	end
	Kit.egg(m, "Cap", V(2.6, 0.9, 2.6), CF(0, 10.1, 0), two[2], PLAIN)
	done()
	return 4.4
end

-- A heart, flat, `wide` across, facing -Z.
function Find.heart(m: Instance, at: CFrame, wide: number, colour: Color3, look: Kit.Look): { BasePart }
	return {
		Kit.egg(m, "Heart", V(0.62, 0.98, 0.3) * wide, at * CF(-0.185 * wide, 0, 0) * A(0, 0, 0.72), colour, look),
		Kit.egg(m, "Heart", V(0.62, 0.98, 0.3) * wide, at * CF(0.185 * wide, 0, 0) * A(0, 0, -0.72), colour, look),
		Kit.egg(m, "Heart", V(0.4, 0.5, 0.28) * wide, at * CF(0, -0.14 * wide, 0), colour, look),
	}
end

function MAKE.Letters(m, joint, gold)
	local look = shine(gold)
	local paper, edge, red = if gold then GILT[4] else rgb(255, 250, 244), if gold then GILT[1] else rgb(255, 150, 176), if gold then GILT[3] else rgb(226, 48, 86)
	local at = CF(0, 2.7, 0) * A(-0.12, 0, 0)
	Kit.block(m, "Edge", V(4.5, 3.1, 0.34), at, edge, look)
	Kit.block(m, "Paper", V(4.2, 2.8, 0.46), at, paper, look)
	-- (The flap, folded down over it: a darker one behind for its shadow.)
	for k, x in { { drop = -0.34, z = -0.26, tint = edge }, { drop = -0.14, z = -0.32, tint = Palette.shade(paper, -0.05) } } do
		local z = x.z
		local a, b, c = at * V(-2.08, 1.36, z), at * V(2.08, 1.36, z), at * V(0, x.drop, z)
		Kit.triangle(m, if k == 1 then "Fold" else "Flap", a, b, c, 0.12, x.tint, look)
	end
	Find.heart(m, at * CF(0, -0.14, -0.46), if gold then 2.3 else 1.9, red, if gold then { shine = 0.2, shadow = false } else PLAIN)
	for _, x in { -1, 1 } do
		-- A small wing at each side.
		local done = joint(if x < 0 then "wingL" else "wingR", CF(x * 2.1, 3.1, 0.1))
		for n, f in { { 0.75, 1.0, 2.2, 0.35 }, { 0.95, 0.42, 1.8, -0.02 }, { 0.8, -0.06, 1.3, -0.36 } } do
			Kit.egg(m, "Feather", V(f[3], 0.62, 0.2), CF(x * (2.1 + f[1]), 3.1 + f[2] * 0.7, 0.1 + n * 0.04) * A(0, 0, x * f[4]), if gold then GILT[2] elseif n == 1 then Palette.White else rgb(255, 226, 234), look)
		end
		done()
	end
	return 4.6
end

function MAKE.Clovers(m, _joint, gold)
	local look = shine(gold)
	local leaf, pale, stem = if gold then GILT[1] else rgb(64, 174, 82), if gold then GILT[4] else rgb(150, 226, 134), if gold then GILT[3] else rgb(48, 136, 66)
	local count = if gold then 4 else 3
	local mid = CF(0, 3.1, 0)
	Kit.cylinder(m, "Stem", 0.34, 1.7, CF(0.1, 2.0, 0.06) * A(0, 0, 0.1), stem, look)
	Kit.cylinder(m, "Stem", 0.38, 1.6, CF(0.02, 0.8, 0.06) * A(0, 0, -0.06), stem, look)
	for k = 0, count - 1 do
		-- (Each leaf's a heart, its point in the middle; four of them make the lucky one.)
		local turn = mid * A(0, 0, k / count * math.pi * 2 + (if count == 4 then math.pi / 4 else 0))
		local wide = if count == 4 then 1.02 else 1.34
		local tint = if gold and k % 2 == 1 then GILT[2] else leaf
		for _, x in { -1, 1 } do
			Kit.egg(m, "Leaf", V(wide, 1.86, 0.42), turn * CF(x * wide * 0.32, 1.24, 0) * A(0, 0, -x * 0.52), tint, look)
		end
		Kit.egg(m, "Leaf", V(wide * 0.66, 1.6, 0.46), turn * CF(0, 0.86, 0), tint, look)
		-- (And a paler line across it, pointing out.)
		for _, x in { -1, 1 } do
			Kit.egg(m, "Vein", V(0.2, 0.8, 0.16), turn * CF(x * 0.2, 1.0, -0.23) * A(0, 0, -x * 0.5), pale, look)
		end
	end
	Kit.ball(m, "Middle", 0.5, mid * CF(0, 0, -0.14), pale, look)
	for k = 0, 4 do
		Kit.egg(m, "Grass", V(0.42, 1.2 + k % 2 * 0.4, 0.22), A(0, k / 5 * math.pi * 2 + 0.4, 0) * CF(0, 0.35, -0.6) * A(-0.62, 0, 0), if k % 2 == 0 then rgb(112, 190, 86) else rgb(88, 164, 74), PLAIN)
	end
	return 5
end

function MAKE.Turkeys(m, joint, gold)
	local look = shine(gold)
	local brown, dark, cream = if gold then GILT[1] else rgb(134, 80, 48), if gold then GILT[3] else rgb(98, 56, 38), if gold then GILT[4] else rgb(246, 224, 184)
	Kit.egg(m, "Body", V(2.7, 2.6, 3.3), CF(0, 2.3, 0.1) * A(0.14, 0, 0), brown, look)
	Kit.egg(m, "Breast", V(2.2, 2.1, 1.8), CF(0, 2.2, -0.86), if gold then GILT[2] else rgb(168, 108, 66), look)
	-- Its tail, spread: that's how you know it from across the island.
	local done = joint("tail", CF(0, 2.5, 1.3))
	for k = -4, 4 do
		local turn = CF(0, 2.3, 1.45) * A(0.16, 0, k * 0.36)
		Kit.egg(m, "Feather", V(1.02, 3.3, 0.3), turn * CF(0, 1.75, 0), if k % 2 == 0 then dark else brown, look)
		Kit.egg(m, "Stripe", V(0.94, 1.1, 0.34), turn * CF(0, 2.72, 0), if gold then GILT[2] else rgb(226, 128, 48), look)
		Kit.egg(m, "Tip", V(0.86, 0.6, 0.36), turn * CF(0, 3.12, 0), cream, look)
	end
	done()
	done = joint("head", CF(0, 3.0, -1.1))
	Kit.egg(m, "Neck", V(0.84, 2.1, 0.9), CF(0, 3.7, -1.3) * A(0.2, 0, 0), brown, look)
	Kit.egg(m, "Head", V(1.2, 1.16, 1.26), CF(0, 4.7, -1.44), if gold then GILT[2] else rgb(196, 134, 88), look)
	Kit.egg(m, "Beak", V(0.46, 0.38, 0.9), CF(0, 4.62, -2.14) * A(0.14, 0, 0), rgb(255, 184, 62), PLAIN)
	Kit.egg(m, "Wattle", V(0.38, 0.92, 0.4), CF(0.12, 4.1, -2.02), rgb(222, 52, 52), PLAIN)
	for _, x in { -1, 1 } do
		Kit.egg(m, "Eye", V(0.3, 0.38, 0.2), CF(x * 0.42, 4.86, -1.92) * A(0, -x * 0.42, 0), Palette.Ink, PLAIN)
		Kit.ball(m, "Light", 0.11, CF(x * 0.4, 4.95, -2.03), Palette.White, PLAIN)
	end
	done()
	for _, x in { -1, 1 } do
		done = joint(if x < 0 then "wingL" else "wingR", CF(x * 1.2, 2.9, -0.1))
		Kit.egg(m, "Wing", V(0.5, 1.5, 2.3), CF(x * 1.36, 2.3, 0.26) * A(0.3, 0, x * 0.12), dark, look)
		Kit.egg(m, "WingTip", V(0.4, 0.8, 1.3), CF(x * 1.44, 2.0, 1.1) * A(0.4, 0, x * 0.12), if gold then GILT[2] else rgb(226, 128, 48), look)
		done()
		done = joint(if x < 0 then "legL" else "legR", CF(x * 0.62, 1.3, 0.1))
		Kit.cylinder(m, "Leg", 0.26, 1.3, CF(x * 0.62, 0.72, 0.1), rgb(255, 184, 62), PLAIN)
		Kit.egg(m, "Foot", V(0.72, 0.24, 1.1), CF(x * 0.62, 0.14, -0.2), rgb(255, 184, 62), PLAIN)
		done()
	end
	return 5.4
end

-- A bag of somebody's money, for a raccoon `size` times as big as they come: over its shoulder.
function Find.bag(m: Instance, at: CFrame, size: number, gold: boolean): { BasePart }
	local cloth = if gold then GILT[1] else rgb(222, 178, 120)
	local parts: { BasePart } = {}
	local function add(p: BasePart)
		table.insert(parts, p)
	end
	local mid = at * CF(V(0, 3.0, 1.5) * size) * A(-0.35, 0, 0.12)
	add(Kit.egg(m, "Sack", V(2.7, 2.6, 2.4) * size, mid, cloth, PLAIN))
	add(Kit.egg(m, "Shoulder", V(1.5, 1.4, 1.4) * size, mid * CF(V(0, 1.1, 0) * size), cloth, PLAIN))
	add(Kit.cylinder(m, "Tie", 0.86 * size, 0.3 * size, mid * CF(V(0, 1.62, 0) * size), rgb(214, 52, 60), PLAIN))
	add(Kit.egg(m, "Frill", V(1.2, 0.6, 1.1) * size, mid * CF(V(0, 1.96, 0) * size), Palette.shade(cloth, -0.14), PLAIN))
	for _, z in { -1, 1 } do
		local face = mid * A(0, z * math.pi / 2, 0) * CF(V(0, 0.1, 1.24) * size) * A(math.pi / 2, 0, 0)
		add(Kit.cylinder(m, "Mark", 1.3 * size, 0.24 * size, face, Palette.Gold, { shine = 0.16, shadow = false }))
		add(Kit.block(m, "Stud", V(0.46, 0.34, 0.46) * size, face * A(0, math.pi / 4, 0), Palette.shade(Palette.Gold, 0.5), PLAIN))
	end
	return parts
end

-- `seed`: which colours it's in.
function Find.build(hunt: string, gold: boolean, seed: number): Built
	local m = Kit.model(nil, hunt)
	local joints: { [string]: CFrame } = {}
	local of: { [BasePart]: string } = {}
	local high = MAKE[hunt](m, function(name, at)
		joints[name] = at
		local before = #m:GetChildren()
		return function()
			for k, p in m:GetChildren() do
				if k > before and p:IsA("BasePart") then
					of[p] = name
				end
			end
		end
	end, gold, seed)
	local pieces: { Piece } = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			local joint = of[p]
			table.insert(pieces, { part = p, off = if joint then joints[joint]:Inverse() * p.CFrame else p.CFrame, size = p.Size, fade = p.Transparency, joint = joint })
		end
	end
	return { model = m, pieces = pieces, joints = joints, high = high }
end

return Find
