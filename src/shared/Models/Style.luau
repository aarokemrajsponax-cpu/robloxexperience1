--!strict
-- Small pictures of what there is to wear, for the shop: a little figure running with a trail behind
-- it, standing in an aura, or with wings on its back. (On a real character they're drawn by client/Views/StyleView.)

local Config = require(script.Parent.Parent.Config)
local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Wings = require(script.Parent.Wings)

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
type Piece = (m: Instance, at: CFrame, a: Color3, b: Color3) -> ()
Style.pieces = {} :: { [string]: Piece }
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

-- The seasons' premium auras.
function Style.pieces.Starburst(m, at, a, b)
	for k = 0, 3 do
		Kit.egg(m, "Ray", V(0.14, if k % 2 == 0 then 1.35 else 0.85, 0.14), at * A(0, 0, k * math.pi / 4), if k % 2 == 0 then a else b, LIT)
	end
	Kit.ball(m, "Heart", 0.34, at, Palette.White, LIT)
end
function Style.pieces.Heartbeat(m, at, a, b)
	for _, s in { -1, 1 } do
		Kit.egg(m, "Lobe", V(0.52, 0.86, 0.3), at * CF(s * 0.17, 0.04, 0) * A(0, 0, s * 0.62), b, PLAIN)
	end
	Kit.egg(m, "Glint", V(0.14, 0.26, 0.12), at * CF(-0.22, 0.2, -0.13) * A(0, 0, -0.6), a, LIT)
end
function Style.pieces.Tempest(m, at, a, b)
	for k, p in { { 0.16, 0.42, -0.5 }, { 0, 0, 1.0 }, { -0.16, -0.42, -0.5 } } do
		Kit.block(m, "Bolt", V(0.2, if k == 2 then 0.5 else 0.62, 0.16), at * CF(p[1], p[2], 0) * A(0, 0, p[3]), if k == 2 then Palette.White else a, LIT)
	end
	Kit.egg(m, "Cloud", V(0.9, 0.42, 0.5), at * CF(0.1, 0.78, 0), Palette.shade(b, -0.1), PLAIN)
end
function Style.pieces.Lagoon(m, at, a, b)
	-- (A drop, with a light in it.)
	Kit.ball(m, "Drop", 0.62, at * CF(0, -0.14, 0), b, { shine = 0.3, shadow = false })
	Kit.egg(m, "Tip", V(0.34, 0.8, 0.34), at * CF(0, 0.24, 0), b, { shine = 0.3, shadow = false })
	Kit.egg(m, "Glint", V(0.16, 0.26, 0.12), at * CF(-0.14, 0, -0.27), a, LIT)
end
function Style.pieces.Stardust(m, at, a, b)
	-- (A small world with a ring.)
	Kit.ball(m, "World", 0.66, at, b, { shine = 0.1, shadow = false })
	Kit.ring(m, "Ring", 1.2, 0.12, 0.05, at * A(0.5, 0, 0.35), { a }, 12, LIT)
end
function Style.pieces.Bonfire(m, at, a, b)
	Kit.egg(m, "Flame", V(0.6, 1.05, 0.5), at, b, LIT)
	Kit.egg(m, "Heart", V(0.36, 0.66, 0.56), at * CF(0, -0.14, 0), a, LIT)
	Kit.egg(m, "Lick", V(0.2, 0.5, 0.2), at * CF(0.2, 0.46, 0) * A(0, 0, -0.3), b, LIT)
end
-- And the ring of light each of those stands in. `at`: on the ground.
function Style.floor(parent: Instance, at: CFrame, a: Color3, b: Color3)
	Kit.ring(parent, "Floor", 5.6, 0.16, 0.06, at, { b }, 26, LIT)
	Kit.ring(parent, "Floor", 4.5, 0.08, 0.06, at, { a }, 22, LIT)
	for k = 0, 5 do
		Kit.egg(parent, "Mark", V(0.26, 0.06, 0.8), at * A(0, k * math.pi / 3, 0) * CF(0, 0, 2.52), a, LIT)
	end
end
-- Whether a style is one of the seasons' premium ones: they have more to them.
function Style.grand(name: string): boolean
	local x = Config.Styles[name]
	return x ~= nil and x.premium == true and x.season ~= nil
end

-- The Crown of Vespera: tall gold points, hung with lights, a small wing at each side.
function Style.monarch(parent: Instance, at: CFrame, across: number): { BasePart }
	local out: { BasePart } = {}
	local u = across / 2
	local gold: Kit.Look = { shine = 0.2, shadow = false }
	local pale, teal, violet = Color3.fromRGB(226, 190, 104), Color3.fromRGB(120, 240, 236), Color3.fromRGB(190, 130, 255)
	for _, p in Kit.ring(parent, "Band", across, 0.14 * u, 0.26 * u, at, { pale }, 12, gold) do
		table.insert(out, p)
	end
	for k = -4, 4 do
		local turn = at * A(0, k * 0.56, 0) * CF(0, 0, -across / 2)
		local tall = (1.7 - math.abs(k) * 0.24) * u
		table.insert(out, Kit.egg(parent, "Point", V(0.2 * u, tall, 0.15 * u), turn * CF(0, tall / 2, 0), pale, gold))
		table.insert(out, Kit.egg(parent, "Light", V(0.22 * u, 0.28 * u, 0.22 * u), turn * CF(0, tall, 0), if k % 2 == 0 then teal else violet, LIT))
	end
	table.insert(out, Kit.egg(parent, "Jewel", V(0.36 * u, 0.46 * u, 0.2 * u), at * CF(0, 0.02, -across / 2 - 0.05 * u), teal, LIT))
	for _, x in { -1, 1 } do
		for k = 0, 1 do
			local turn = at * CF(x * u * 1.02, 0.1 * u, 0) * A(0, x * 0.5, x * (-0.7 - k * 0.75))
			table.insert(out, Kit.egg(parent, "Wing", V(0.4 * u, (1.05 - k * 0.3) * u, 0.1 * u), turn * CF(0, 0.5 * u, 0), if k == 0 then violet else Wings.Vespera.far, { shine = 0.1, shadow = false }))
		end
	end
	return out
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

-- An aura as a small picture: what circles you, close to, with two more behind it. Looked at from
-- straight in front (from -Z), this far away:
function Style.far(name: string): number
	return if name == "Halo" then 11.5 else 4.6
end
local function mote(to: Instance, at: CFrame, a: Color3, b: Color3)
	Kit.block(to, "Mote", V(0.62, 0.62, 0.62), at * A(0.62, 0.78, 0), a, LIT)
	Kit.block(to, "Mote", V(0.7, 0.7, 0.5), at * A(0.62, 0.78, 0), a:Lerp(b, 0.7), { material = NEON, fade = 0.35, shadow = false })
end
local function shard(to: Instance, at: CFrame, a: Color3, b: Color3)
	Kit.block(to, "Shard", V(0.42, 1.1, 0.42), at * A(0, 0.7, 0), b, { shine = 0.1, shadow = false })
	Kit.block(to, "Shard", V(0.26, 0.9, 0.46), at * A(0, 0.7, 0), a, LIT)
end
function Style.token(name: string, parent: Instance)
	local about = Config.Styles[name]
	local m = Kit.model(nil, "Style")
	local a, b = about.colour, about.to
	if name == "Crowned" then
		Style.crown(m, CF(0, -0.18, 0) * A(-0.3, 0.3, 0), 1.35)
	elseif name == "Halo" then
		Style.halo(m, CF(0, -0.1, -0.75) * A(0, 0.3, 0), a)
	else
		local piece: Piece = if name == "Orbit" then shard elseif Style.pieces[name] then Style.pieces[name] else mote
		piece(m, CF(0, 0, 0) * A(0, 0.2, 0.12), a, b)
		piece(m, CF(1.05, -0.92, 3.2) * A(0, 0, 0.5), a, b)
		piece(m, CF(-1.1, 0.98, 3.6) * A(0, 0, -0.4), a, b)
	end
	m.Parent = parent
end

-- `bare`: without the figure in it.
function Style.build(name: string, parent: Instance, bare: boolean?): Model
	local about = Config.Styles[name]
	local m = Kit.model(nil, "Style")
	local a, b = about.colour, about.to
	if about.kind == "wings" then
		if not bare then
			figure(m, CF(0, 0, 0) * A(0, 0.35, 0), false)
		end
		for _, x in { -1, 1 } do
			Wings.side(m, CF(0, 0.45, 0) * A(0, 0.35, 0) * CF(x * 0.2, 0, 0.55) * A(0, x * -0.3, 0), x, 3.3, Wings.Vespera, 2)
		end
	elseif about.kind == "crown" then
		-- (The head and shoulders, close to.)
		local at = CF(0, -1.5, 0) * A(0, 0.35, 0)
		if bare then
			Style.monarch(m, CF(0, 1.95, 0) * A(-0.08, 0.35, 0), 1.25)
		else
			Kit.block(m, "Torso", V(3, 1.6, 1.6), at * CF(0, -0.9, 0), Palette.Lining, { shadow = false })
			Kit.block(m, "Head", V(2, 1.9, 1.9), at * CF(0, 1.05, 0), Palette.Trim, { shadow = false })
			Style.monarch(m, at * CF(0, 2.2, 0) * A(-0.08, 0, 0), 2.1)
		end
	elseif about.kind == "trail" then
		-- (Coming towards you, with the ribbon falling away behind.)
		local run = CF(0, 0, -1.6)
		if not bare then
			figure(m, run, true)
		end
		for k = 0, 11 do
			local t = k / 11
			Kit.block(m, "Ribbon", V(0.16, 2.7 * (1 - t * 0.6), 0.6), run * CF(math.sin(t * 5) * 0.3, 0.1 + t * 0.3, 0.9 + k * 0.56), a:Lerp(b, t), { material = NEON, fade = 0.05 + t * 0.7, shadow = false })
		end
		if Style.grand(name) then
			-- (A second ribbon, lying flat through the first.)
			for k = 0, 11 do
				local t = k / 11
				Kit.block(m, "Ribbon", V(2.5 * (1 - t * 0.5), 0.12, 0.6), run * CF(math.sin(t * 5) * 0.3, -0.1 + t * 0.3, 0.9 + k * 0.56), Palette.shade(a, 0.35):Lerp(a, t), { material = NEON, fade = 0.15 + t * 0.7, shadow = false })
			end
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
		if not bare then
			figure(m, CF(0, 0, 0) * A(0, 0.3, 0), false)
		end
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
		if Style.grand(name) then
			Style.floor(m, CF(0, -2.3, 0), a, b)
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
