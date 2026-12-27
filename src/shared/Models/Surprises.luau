--!strict
-- What a round's surprise is made of (Config.Surprises): the golden moth, a whirlwind of petals or of
-- dust, and a small star with the mark it falls on. Each is drawn round its root, and says which parts
-- turn together (client/Views/Rig moves them).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Wings = require(script.Parent.Wings)

local Models = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

export type Joint = { base: CFrame, parts: { BasePart } }
export type Built = { model: Model, root: BasePart, joints: { [string]: Joint } }

Models.GOLD = rgb(255, 206, 84)
Models.WIND = {
	-- (Deeper than the trees and the sand behind them, or they'd be lost in front of them.)
	Petals = { rgb(236, 96, 156), rgb(255, 170, 204), rgb(186, 44, 108) },
	Dust = { rgb(198, 142, 78), rgb(232, 194, 132), rgb(132, 86, 44) },
} :: { [string]: { Color3 } }
Models.STAR = rgb(255, 226, 130)

local MOTH = 1.45 -- (big enough to be looked for from the far side of the arena)
local function big(x: number, y: number, z: number): Vector3
	return V(x, y, z) * MOTH
end
local function off(x: number, y: number, z: number): CFrame
	return CF(x * MOTH, y * MOTH, z * MOTH)
end

-- Nine studs from tip to tip, with a coin's shine on her.
function Models.moth(): Built
	local m = Kit.model(nil, "GoldenMoth")
	local root = Kit.block(m, "Root", V(1, 1, 1), CF(), Models.GOLD, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local dark, pale = rgb(150, 88, 24), rgb(255, 240, 190)
	Kit.egg(m, "Body", big(1, 1, 2.5), off(0, 0, 0.2), rgb(222, 150, 34), { shine = 0.15, shadow = false })
	for k = 0, 2 do
		Kit.egg(m, "Band", big(1.08 - k * 0.14, 1.06 - k * 0.14, 0.24), off(0, 0, 0.2 + k * 0.42), dark, { shadow = false })
	end
	Kit.egg(m, "Ruff", big(1.4, 1.3, 0.95), off(0, 0.06, -0.72), pale, { shadow = false })
	Kit.egg(m, "Head", big(0.92, 0.86, 0.84), off(0, 0.14, -1.26), rgb(232, 160, 40), { shine = 0.15, shadow = false })
	for _, x in { -1, 1 } do
		Kit.egg(m, "Eye", big(0.32, 0.4, 0.24), off(x * 0.26, 0.24, -1.6), Palette.Ink, { shine = 0.3, shadow = false })
		Kit.egg(m, "Feeler", big(0.12, 0.12, 1.15), off(x * 0.4, 0.78, -1.66) * A(0.7, x * -0.4, 0), pale, { shadow = false })
	end
	local joints: { [string]: Joint } = {}
	for _, x in { -1, 1 } do
		local at = off(x * 0.3, 0.24, -0.2)
		local up, low = Wings.side(m, at * A(math.rad(-90), 0, 0) * A(0, 0, x * -0.3), x, 3.1 * MOTH, { edge = dark, near = rgb(244, 168, 36), far = rgb(255, 222, 110), spot = Palette.White, eye = pale }, 1)
		local parts: { BasePart } = {}
		for _, half in { up, low } do
			for _, p in half.parts do
				table.insert(parts, p)
			end
		end
		joints[if x < 0 then "wingL" else "wingR"] = { base = at, parts = parts }
	end
	return { model = m, root = root, joints = joints }
end

-- A funnel, the way anybody would draw one: soft rounds, one on another, wider as they go up, each with a
-- lick of wind round it and something it has picked up. They turn at their own pace; the joints are ring1
-- (at the bottom) to ring8, and `mark`, the edge of what it can touch.
Models.RINGS = 8
Models.TALL = 1.25 -- from one round to the next
function Models.whirl(kind: string, reach: number): Built
	local m = Kit.model(nil, "Whirl")
	local colours = Models.WIND[kind] or Models.WIND.Dust
	local root = Kit.block(m, "Root", V(1, 1, 1), CF(), colours[1], { fade = 1, shadow = false })
	m.PrimaryPart = root
	local joints: { [string]: Joint } = {}
	for k = 1, Models.RINGS do
		local y = 0.6 + (k - 1) * Models.TALL
		local wide = 0.8 + ((k - 1) / (Models.RINGS - 1)) ^ 1.4 * (reach - 0.9)
		local parts: { BasePart } = { Kit.egg(m, "Round", V(wide * 2, 1.7, wide * 2), CF(0, y, 0), colours[(k % 2) + 1], { fade = 0.12, shadow = k == Models.RINGS }) }
		-- (Two licks, opposite each other: what shows that it's turning.)
		for b = 0, 1 do
			local turn = k * 0.9 + b * math.pi
			for n = 0, 2 do
				local out = wide * 0.99
				table.insert(parts, Kit.egg(m, "Lick", V(0.3, 0.44 - n * 0.1, wide * 0.52), CF(0, y - 0.14 + n * 0.13, 0) * A(0, turn + n * 0.42, 0) * CF(out, 0, 0), if k % 2 == 0 then Palette.White else colours[3], { shadow = false }))
			end
		end
		local at = CF(0, y + 0.3, 0) * A(0, k * 2.4, 0) * CF(wide + 0.9, 0, 0) * A(k, k * 2, 0.6)
		table.insert(parts, if kind == "Petals" then Kit.egg(m, "Petal", V(1.1, 0.18, 0.7), at, colours[3], { shadow = false }) else Kit.block(m, "Grit", V(0.55, 0.55, 0.55), at, colours[3], { shadow = false }))
		joints["ring" .. k] = { base = CF(0, y, 0), parts = parts }
	end
	local mark: { BasePart } = {}
	for _, p in Kit.ring(m, "Mark", reach * 2, 0.34, 0.14, CF(0, 0.12, 0), { colours[2] }, 20, { material = NEON, fade = 0.35, shadow = false }) do
		table.insert(mark, p)
	end
	joints.mark = { base = CF(), parts = mark }
	return { model = m, root = root, joints = joints }
end

-- A falling star, tail up.
function Models.star(): Built
	local m = Kit.model(nil, "FallingStar")
	local root = Kit.block(m, "Star", V(1.7, 1.7, 1.7), CF() * A(0.6, 0.6, 0), Models.STAR, { material = NEON, shadow = false })
	m.PrimaryPart = root
	Kit.block(m, "Star", V(1.7, 1.7, 1.7), CF() * A(0.6, 0.6, 0.785), Palette.White, { material = NEON, shadow = false })
	for k = 0, 2 do
		Kit.egg(m, "Tail", V(1.5 - k * 0.4, 5, 1.5 - k * 0.4), CF(0, 2.4 + k * 2.6, 0), if k == 0 then Palette.White else Models.STAR, { material = NEON, fade = 0.4 + k * 0.17, shadow = false })
	end
	return { model = m, root = root, joints = {} }
end

-- Where it's going to land: the edge of it, and the middle that fills in (the last part).
function Models.mark(parent: Instance, at: Vector3, across: number): { BasePart }
	local out: { BasePart } = {}
	for _, p in Kit.ring(parent, "StarMark", across, 0.42, 0.16, CF(at + V(0, 0.16, 0)), { Models.STAR }, 20, { material = NEON, fade = 0.1, shadow = false }) do
		table.insert(out, p)
	end
	table.insert(out, Kit.cylinder(parent, "StarMark", across, 0.12, CF(at + V(0, 0.1, 0)), Palette.Orange, { material = NEON, fade = 0.8, shadow = false }))
	return out
end

return Models
