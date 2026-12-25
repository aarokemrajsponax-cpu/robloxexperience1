--!strict
-- The Helper Bot: a round little robot with a propeller, two padded mitts and a face made of light.

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)

local Helper = {}

export type Built = { model: Model, core: BasePart, spin: { BasePart }, left: { BasePart }, right: { BasePart } }

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

-- Its middle is at `at`; it faces -Z.
function Helper.build(at: CFrame, parent: Instance?): Built
	local m = Kit.model(nil, "HelperBot")
	local shine = { shine = 0.06, shadow = false }
	local core = Kit.egg(m, "Body", V(2.3, 2.2, 2.1), at, Palette.Trim, { shine = 0.06 })
	m.PrimaryPart = core
	Kit.egg(m, "Belly", V(2.36, 0.9, 2.16), at * CF(0, -0.62, 0), Palette.Slate, shine)
	Kit.egg(m, "Visor", V(1.7, 0.95, 0.8), at * CF(0, 0.22, -0.72), Palette.Ink, { shadow = false })
	for _, s in { -1, 1 } do
		Kit.egg(m, "Eye", V(0.3, 0.44, 0.16), at * CF(s * 0.36, 0.26, -1.08), Color3.fromRGB(150, 226, 255), { material = Enum.Material.Neon, shadow = false })
		Kit.cylinder(m, "Ear", 0.7, 0.3, at * CF(s * 1.12, 0.2, 0) * A(0, 0, math.rad(90)), Palette.Gold, shine)
	end
	Kit.egg(m, "Jet", V(0.9, 0.8, 0.9), at * CF(0, -1.2, 0), Palette.Glow, { material = Enum.Material.Neon, fade = 0.3, shadow = false })
	Kit.cylinder(m, "Mast", 0.22, 0.7, at * CF(0, 1.32, 0), Palette.Slate, shine)
	local spin = { Kit.ball(m, "Hub", 0.42, at * CF(0, 1.68, 0), Palette.Gold, shine) :: BasePart }
	for k = 0, 2 do
		table.insert(spin, Kit.block(m, "Blade", V(1.5, 0.08, 0.36), at * CF(0, 1.7, 0) * A(0, k * math.pi * 2 / 3, 0) * CF(0.75, 0, 0) * A(0.25, 0, 0), Palette.Trim, shine))
	end
	local function mitt(s: number): { BasePart }
		return {
			Kit.egg(m, "Mitt", V(0.95, 0.95, 1.1), at * CF(s * 1.35, -0.35, -0.75), Palette.Red, shine) :: BasePart,
			Kit.egg(m, "Cuff", V(0.7, 0.7, 0.4), at * CF(s * 1.32, -0.35, -0.2), Palette.White, shine),
		}
	end
	local left, right = mitt(-1), mitt(1)
	m.Parent = parent
	return { model = m, core = core, spin = spin, left = left, right = right }
end

return Helper
