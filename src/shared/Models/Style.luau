--!strict
-- Small pictures of each trail and aura for the shop: a little figure running with the trail behind
-- it, or standing in the aura. (On a real character they're drawn by client/Views/StyleView.)

local Config = require(script.Parent.Parent.Config)
local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)

local Style = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon

-- A crown: a band, five points and a jewel. Also worn over the head by the Crowned aura.
function Style.crown(parent: Instance, at: CFrame, across: number): { BasePart }
	local out: { BasePart } = {}
	local u = across / 2
	for _, p in Kit.ring(parent, "Band", across, 0.14 * u, 0.34 * u, at, { Palette.Gold }, 12, { shine = 0.12, shadow = false }) do
		table.insert(out, p)
	end
	for k = 0, 4 do
		local turn = at * A(0, k * math.pi * 2 / 5, 0) * CF(0, 0, -across / 2)
		table.insert(out, Kit.block(parent, "Point", V(0.34 * u, 0.62 * u, 0.12 * u), turn * CF(0, 0.32 * u, 0), Palette.Gold, { shine = 0.12, shadow = false }))
		table.insert(out, Kit.ball(parent, "Tip", 0.26 * u, turn * CF(0, 0.7 * u, 0), Palette.shade(Palette.Gold, 0.4), { shine = 0.12, shadow = false }))
	end
	table.insert(out, Kit.ball(parent, "Jewel", 0.3 * u, at * CF(0, 0, -across / 2 - 0.05), Palette.Red, { shadow = false }))
	return out
end

local function figure(m: Instance, at: CFrame, running: boolean)
	local coat, dark = Palette.Lining, Palette.SlateLight
	local lean = if running then A(-0.2, 0, 0) else CF()
	local c = at * lean
	Kit.block(m, "Torso", V(1.5, 1.6, 0.8), c, coat, { shadow = false })
	Kit.block(m, "Head", V(1, 0.95, 0.95), c * CF(0, 1.32, 0), Palette.Trim, { shadow = false })
	local s = if running then 0.8 else 0.08
	for _, x in { -1, 1 } do
		Kit.block(m, "Arm", V(0.6, 1.5, 0.6), c * CF(x * 1.08, 0.7, 0) * A(-x * s, 0, x * 0.08) * CF(0, -0.75, 0), dark, { shadow = false })
		Kit.block(m, "Leg", V(0.66, 1.5, 0.66), c * CF(x * 0.38, -0.8, 0) * A(x * s, 0, 0) * CF(0, -0.75, 0), dark, { shadow = false })
	end
end

function Style.build(name: string, parent: Instance): Model
	local about = Config.Styles[name]
	local m = Kit.model(nil, "Style")
	local a, b = about.colour, about.to
	if about.kind == "trail" then
		-- (Coming towards you, with the ribbon falling away behind.)
		local run = CF(0, 0, -1.6)
		figure(m, run, true)
		for k = 0, 11 do
			local t = k / 11
			Kit.block(m, "Ribbon", V(0.16, 2.7 * (1 - t * 0.6), 0.6), run * CF(math.sin(t * 5) * 0.3, 0.1 + t * 0.3, 0.9 + k * 0.56), a:Lerp(b, t), { material = NEON, fade = 0.05 + t * 0.7, shadow = false })
		end
	else
		figure(m, CF(0, 0, 0) * A(0, 0.3, 0), false)
		local random = Random.new(about.order * 31)
		if name == "Orbit" then
			for k = 0, 2 do
				local turn = k * math.pi * 2 / 3 + 1.2
				local at = CF(math.sin(turn) * 2.1, 0.3 + math.sin(turn * 2) * 0.4, -math.cos(turn) * 1.4)
				Kit.block(m, "Shard", V(0.5, 0.5, 0.5), at * A(0.8, 0.6, 0.6), a:Lerp(b, k / 3), { material = NEON, shadow = false })
				Kit.block(m, "Shard", V(0.3, 1.1, 0.3), at * A(0.2, turn, 0.2), b, { shine = 0.1, shadow = false })
			end
			m.Parent = parent
			return m
		elseif name == "Crowned" then
			Style.crown(m, CF(0, 2.55, 0) * A(-0.12, 0.3, 0), 1.7)
		end
		for _ = 1, if name == "Crowned" then 9 else 16 do
			local s = random:NextNumber(0.16, 0.4)
			local at = CF(random:NextNumber(-2.1, 2.1), random:NextNumber(-2, 2.4), random:NextNumber(-1.2, 0.8))
			Kit.block(m, "Mote", V(s, s, s) * (if name == "Cinders" then 0.8 else 1), at * A(random:NextNumber(0, 3), random:NextNumber(0, 3), 0.8), a:Lerp(b, random:NextNumber()), { material = NEON, fade = random:NextNumber(0, 0.4), shadow = false })
		end
	end
	m.Parent = parent
	return m
end

return Style
