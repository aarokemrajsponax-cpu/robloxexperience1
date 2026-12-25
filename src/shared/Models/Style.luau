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

-- What circles somebody in one of these: a flake, a leaf, a flame. About a stud across, at `at`.
local LIT: Kit.Look = { material = NEON, shadow = false }
local PLAIN: Kit.Look = { shadow = false, shine = 0.05 }
Style.pieces = {} :: { [string]: (m: Instance, at: CFrame, a: Color3, b: Color3) -> () }
local function flake(m: Instance, at: CFrame, a: Color3, _b: Color3)
	for k = 0, 2 do
		Kit.block(m, "Arm", V(0.13, 1.05, 0.13), at * A(0, 0, k * math.pi / 3), a, LIT)
	end
	Kit.ball(m, "Heart", 0.3, at, Palette.White, LIT)
end
Style.pieces.Blizzard, Style.pieces.Snowfall = flake, flake
-- A cut stone, held in gold.
function Style.pieces.Emerald(m, at, a, b)
	Kit.block(m, "Stone", V(0.5, 0.5, 0.34), at * A(0, 0, math.rad(45)), b, { shine = 0.35, shadow = false })
	Kit.block(m, "Stone", V(0.34, 0.34, 0.4), at * A(0, 0, math.rad(45)), a, LIT)
	Kit.block(m, "Claw", V(0.2, 0.12, 0.44), at * CF(0, 0.36, 0), Palette.Gold, { shine = 0.12, shadow = false })
	Kit.block(m, "Claw", V(0.2, 0.12, 0.44), at * CF(0, -0.36, 0), Palette.Gold, { shine = 0.12, shadow = false })
end
function Style.pieces.Lucky(m, at, a, _b)
	for k = 0, 3 do
		local turn = math.rad(45 + k * 90)
		Kit.egg(m, "Leaf", V(0.46, 0.46, 0.16), at * CF(math.cos(turn) * 0.26, math.sin(turn) * 0.26, 0), Color3.fromRGB(62, 172, 84), PLAIN)
	end
	Kit.ball(m, "Bead", 0.2, at, a, LIT)
end
function Style.pieces.Petalfall(m, at, _a, _b)
	Kit.egg(m, "Petal", V(0.62, 0.9, 0.14), at, Color3.fromRGB(250, 190, 208), PLAIN)
	Kit.egg(m, "Petal", V(0.34, 0.5, 0.18), at * CF(0, -0.12, 0), Color3.fromRGB(255, 232, 236), PLAIN)
end
function Style.pieces.Windfall(m, at, a, b)
	Kit.egg(m, "Leaf", V(0.6, 1, 0.13), at, b, PLAIN)
	Kit.egg(m, "Vein", V(0.08, 1.1, 0.17), at, a, PLAIN)
end
function Style.pieces.Sunbeams(m, at, a, _b)
	Kit.egg(m, "Beam", V(0.2, 1.7, 0.2), at, a, LIT)
end
function Style.pieces.Spirits(m, at, a, b)
	Kit.egg(m, "Wisp", V(0.56, 0.7, 0.56), at, a, { material = NEON, fade = 0.15, shadow = false })
	Kit.egg(m, "Tail", V(0.36, 0.7, 0.36), at * CF(0.1, -0.44, 0) * A(0, 0, 0.3), b, { material = NEON, fade = 0.45, shadow = false })
	for _, x in { -0.12, 0.12 } do
		Kit.ball(m, "Eye", 0.13, at * CF(x, 0.08, -0.25), Palette.Ink, PLAIN)
	end
end

-- A ring of light behind the head, with rays: the Halo aura. `at`: the middle of the head.
function Style.halo(parent: Instance, at: CFrame, a: Color3)
	local flat = at * CF(0, 0.1, 0.75) * A(math.rad(90), 0, 0)
	Kit.ring(parent, "Halo", 2.9, 0.12, 0.1, flat, { a }, 22, LIT)
	for k = 0, 9 do
		local long = if k % 2 == 0 then 0.7 else 0.4
		Kit.egg(parent, "Ray", V(0.2, 0.1, long), flat * A(0, k / 10 * math.pi * 2, 0) * CF(0, 0, 1.62), a, LIT)
	end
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
		if about.price == 0 then
			-- (The ones that are earned leave sparks as well.)
			local random = Random.new(#name * 7)
			for k = 0, 13 do
				local s = random:NextNumber(0.16, 0.36)
				Kit.block(m, "Mote", V(s, s, s), run * CF(random:NextNumber(-1.3, 1.3), random:NextNumber(-1.7, 1.9), 1.2 + k * 0.42) * A(0.8, 0.6, 0.7), if k % 3 == 0 then Palette.White else a, LIT)
			end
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
		elseif name == "Halo" then
			Style.halo(m, CF(0, 1.32, 0) * A(0, 0.3, 0), a)
		end
		local piece = Style.pieces[name]
		for k = 0, if piece then 4 else -1 do
			local turn = k * math.pi * 2 / 5 + 0.5
			piece(m, CF(math.sin(turn) * 2.05, 0.2 + math.sin(turn * 2.3) * 1.3, -math.cos(turn) * 1.2) * A(0.2, 0.3, turn), a, b)
		end
		for _ = 1, if name == "Crowned" or name == "Halo" or piece then 9 else 16 do
			local s = random:NextNumber(0.16, 0.4)
			local at = CF(random:NextNumber(-2.1, 2.1), random:NextNumber(-2, 2.4), random:NextNumber(-1.2, 0.8))
			Kit.block(m, "Mote", V(s, s, s) * (if name == "Cinders" then 0.8 else 1), at * A(random:NextNumber(0, 3), random:NextNumber(0, 3), 0.8), a:Lerp(b, random:NextNumber()), { material = NEON, fade = random:NextNumber(0, 0.4), shadow = false })
		end
	end
	m.Parent = parent
	return m
end

return Style
