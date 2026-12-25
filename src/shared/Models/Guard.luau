--!strict
-- The Bodyguard: a knight with no legs to speak of, floating on its own light. Slate armour edged in
-- gold, a lit slit for eyes, a round shield on one arm and a blade in the other.

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Helper = require(script.Parent.Helper)

local Guard = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon
local GOLD: Kit.Look = { shine = 0.15, shadow = false }
local LIT = Color3.fromRGB(178, 156, 255)

-- Where its arms and its ring turn, from its middle.
Guard.JOINTS = { spin = CF(0, -2.1, 0), left = CF(-1.35, 0.75, 0), right = CF(1.35, 0.75, 0) }

-- Its middle is at `at`; it faces -Z.
function Guard.build(at: CFrame, parent: Instance?): Helper.Built
	local m = Kit.model(nil, "GuardBot")
	local plate: Kit.Look = { shine = 0.08, shadow = false }
	local core = Kit.egg(m, "Chest", V(2.3, 2.2, 1.7), at * CF(0, 0.2, 0), Palette.Slate, { shine = 0.08 })
	m.PrimaryPart = core
	Kit.egg(m, "Plate", V(1.7, 1.6, 0.8), at * CF(0, 0.32, -0.56), Palette.SlateLight, plate)
	Kit.block(m, "Crest", V(0.42, 0.42, 0.14), at * CF(0, 0.42, -0.96) * A(0, 0, math.rad(45)), Palette.Gold, GOLD)
	Kit.ring(m, "Belt", 1.7, 0.2, 0.26, at * CF(0, -0.68, 0), { Palette.Gold }, 10, GOLD)
	-- The skirt of its armour, tapering into light.
	for k = 0, 2 do
		Kit.cylinder(m, "Skirt", 1.6 - k * 0.34, 0.5, at * CF(0, -1.0 - k * 0.42, 0), if k % 2 == 0 then Palette.Slate else Palette.SlateLight, plate)
	end
	Kit.egg(m, "Light", V(0.7, 1.3, 0.7), at * CF(0, -2.35, 0), LIT, { material = NEON, fade = 0.25, shadow = false })
	-- A helmet: a slit of light, a gold brow, and a plume.
	local head = at * CF(0, 1.85, 0)
	Kit.egg(m, "Helm", V(1.35, 1.45, 1.4), head, Palette.SlateLight, { shine = 0.1 })
	Kit.block(m, "Slit", V(0.95, 0.17, 0.3), head * CF(0, 0.06, -0.6), LIT, { material = NEON, shadow = false })
	Kit.block(m, "Brow", V(1.12, 0.16, 0.36), head * CF(0, 0.28, -0.54), Palette.Gold, GOLD)
	Kit.block(m, "Nose", V(0.16, 0.66, 0.3), head * CF(0, -0.1, -0.66), Palette.Gold, GOLD)
	for k = 0, 3 do
		Kit.egg(m, "Plume", V(0.26, 0.86 - k * 0.1, 0.5), head * CF(0, 0.86 - k * 0.2, 0.1 + k * 0.34) * A(0.5 + k * 0.34, 0, 0), Palette.Purple, { shadow = false })
	end
	-- A short cape.
	for _, s in { -1, 0, 1 } do
		Kit.block(m, "Cape", V(0.74, 2.5 - math.abs(s) * 0.3, 0.1), at * CF(s * 0.66, -0.4 + math.abs(s) * 0.12, 0.98 - math.abs(s) * 0.12) * A(0.16, s * -0.2, 0), if s == 0 then Palette.Purple else Palette.shade(Palette.Purple, -0.18), { shadow = false })
	end
	local spin: { BasePart } = {}
	for k = 0, 3 do
		table.insert(spin, Kit.egg(m, "Mote", V(0.24, 0.24, 0.6), at * Guard.JOINTS.spin * A(0, k * math.pi / 2, 0) * CF(0, 0, -1.15) * A(0, math.pi / 2, 0), LIT, { material = NEON, shadow = false }))
	end
	local function arm(s: number): { BasePart }
		local j = at * (if s < 0 then Guard.JOINTS.left else Guard.JOINTS.right)
		return {
			Kit.egg(m, "Shoulder", V(1.02, 0.86, 1.06), j, Palette.SlateLight, plate) :: BasePart,
			Kit.ring(m, "Rim", 0.9, 0.12, 0.14, j * CF(s * 0.06, -0.2, 0), { Palette.Gold }, 8, GOLD)[1],
			Kit.cylinder(m, "Arm", 0.44, 1, j * CF(s * 0.1, -0.62, -0.28) * A(0.6, 0, 0), Palette.Deep, plate),
			Kit.ball(m, "Gauntlet", 0.62, j * CF(s * 0.1, -1.05, -0.62), Palette.Gold, GOLD),
		}
	end
	local left, right = arm(-1), arm(1)
	-- (The other bars of each shoulder's rim stay where they are.)
	local shield = at * CF(-1.62, -0.35, -1.08)
	local flat = A(math.rad(90), 0, 0)
	for _, p in {
		Kit.cylinder(m, "Shield", 2, 0.2, shield * flat, Palette.Slate, plate),
		Kit.cylinder(m, "Boss", 0.6, 0.36, shield * flat, Palette.Gold, GOLD),
	} do
		table.insert(left, p)
	end
	for _, p in Kit.ring(m, "ShieldRim", 2, 0.2, 0.26, shield * flat, { Palette.Gold }, 14, GOLD) do
		table.insert(left, p)
	end
	local hand = at * CF(1.45, -0.3, -0.62) * A(-0.5, 0, 0)
	for _, p in {
		Kit.block(m, "Hilt", V(0.9, 0.18, 0.24), hand * CF(0, 0.34, 0), Palette.Gold, GOLD),
		Kit.block(m, "Blade", V(0.16, 2.5, 0.42), hand * CF(0, 1.66, 0), Color3.fromRGB(214, 220, 244), { shine = 0.25, shadow = false }),
		Kit.block(m, "Edge", V(0.08, 2.5, 0.1), hand * CF(0, 1.66, -0.24), LIT, { material = NEON, shadow = false }),
	} do
		table.insert(right, p)
	end
	m.Parent = parent
	return { model = m, core = core, spin = spin, left = left, right = right }
end

return Guard
