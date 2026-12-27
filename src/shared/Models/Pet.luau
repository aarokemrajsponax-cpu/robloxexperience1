--!strict
-- Builds a pet from its look (Shared/Pets): a big-headed little animal, about three and a half studs
-- tall, facing -Z. Its moving parts are handed back by name, so a screen can flap the wings, wag the
-- tail and blink the eyes (client/Views/PetView).
--
-- The rarest stand on a pool of light in a fine ring, with little stars circling them. A pet can come in a finish: Gold (cast
-- in it from nose to tail) or Starlit (night blue, full of stars).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Pets = require(script.Parent.Parent.Pets)
local Wings = require(script.Parent.Wings)

local Pet = {}

export type Limb = { part: BasePart, offset: CFrame } -- offset from its joint
export type Joint = { base: CFrame, limbs: { Limb } } -- base: where the joint is, from the pet's middle
export type Built = { model: Model, root: Part, joints: { [string]: Joint } }

local Neon = Enum.Material.Neon

-- How light a colour looks, 0 to 1.
local function light(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end
local function between(stops: { Color3 }, at: number): Color3
	local x = math.clamp(at, 0, 1) * (#stops - 1)
	local k = math.min(#stops - 1, math.floor(x) + 1)
	return stops[k]:Lerp(stops[k + 1], x - (k - 1))
end
local rgb = Color3.fromRGB
-- What each finish turns a colour into: the same light and shade, in one metal or one night sky.
local TONES: { [string]: { plain: { Color3 }, lit: Color3, shine: number } } = {
	Gold = { plain = { rgb(112, 62, 8), rgb(196, 124, 16), rgb(246, 182, 38), rgb(255, 222, 122) }, lit = rgb(255, 246, 200), shine = 0.28 },
	Starlit = { plain = { rgb(16, 18, 44), rgb(34, 40, 92), rgb(66, 80, 156), rgb(150, 170, 232) }, lit = rgb(206, 226, 255), shine = 0.08 },
}

local function noseOf(look: Pets.Look): Color3
	return if look.inner and look.inner ~= Palette.Ink then Palette.shade(look.inner, -0.1) else Palette.Pink
end

function Pet.build(id: string, at: CFrame, parent: Instance?, finish: string?): Built
	local pet = Pets.byId[id] or Pets.list[1]
	local L = pet.look
	local tone = if finish then TONES[finish] else nil
	local show = Pets.show(pet.id, finish)
	local m = Kit.model(nil, "Pet")
	m:SetAttribute("Pet", pet.id)
	m:SetAttribute("Finish", finish)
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
		if tone and p.Name ~= "Eye" and p.Name ~= "Glint" and p.Name ~= "Pupil" and p.Name ~= "Star" then
			-- (What was lit stays lit; the rest keeps its own light and shade.)
			if p.Material == Neon then
				p.Color = tone.lit
			else
				p.Color = between(tone.plain, light(p.Color) ^ 0.8)
				p.Reflectance = math.max(p.Reflectance, tone.shine)
			end
		end
		table.insert(current.limbs, { part = p, offset = (at * current.base):Inverse() * p.CFrame })
		return p
	end
	local function egg(name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, colour: Color3, look: Kit.Look?, turn: CFrame?)
		return add(Kit.egg(m, name, Vector3.new(sx, sy, sz), at * current.base * CFrame.new(x, y, z) * (turn or CFrame.new()), colour, look))
	end
	local LIT: Kit.Look = { material = Neon, shadow = false }
	local METAL: Kit.Look = { shine = 0.15, shadow = false }
	local SOFT: Kit.Look = { shadow = false }
	-- A cut stone, corner up.
	local function stone(name: string, x: number, y: number, z: number, across: number, colour: Color3, look: Kit.Look?)
		return add(Kit.block(m, name, Vector3.new(across, across, across * 0.5), at * current.base * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(45)), colour, look or LIT))
	end
	-- A smooth stone in a gold setting, facing the way the joint does.
	local function jewel(x: number, y: number, z: number, across: number, colour: Color3, turn: CFrame?)
		local cf = CFrame.new(x, y, z) * (turn or CFrame.new())
		local function on(name: string, dx: number, dy: number, dz: number, size: Vector3, c: Color3, look: Kit.Look)
			add(Kit.egg(m, name, size, at * current.base * cf * CFrame.new(dx, dy, dz), c, look))
		end
		on("Setting", 0, 0, 0, Vector3.new(across * 1.45, across * 1.6, across * 0.6), Palette.Gold, METAL)
		on("Gem", 0, 0, -across * 0.14, Vector3.new(across, across * 1.15, across * 0.8), colour, { shine = 0.3, shadow = false })
		on("Glint", across * 0.17, across * 0.24, -across * 0.48, Vector3.new(across * 0.28, across * 0.34, 0.09), Palette.White, LIT)
	end
	-- A little four-pointed star.
	local function twinkle(x: number, y: number, z: number, size: number, colour: Color3)
		local thin = math.max(0.09, size * 0.17)
		egg("Spark", x, y, z, thin, size, thin, colour, LIT)
		egg("Spark", x, y, z, size * 0.66, thin, thin, colour, LIT)
	end
	-- A long thin piece from one point to another, both from the joint.
	local function bone(name: string, a: Vector3, b: Vector3, thick: number, colour: Color3, look: Kit.Look?)
		local middle, way = (a + b) / 2, b - a
		local up = if math.abs(way.Unit.Y) > 0.95 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
		return add(Kit.egg(m, name, Vector3.new(thick, thick, way.Magnitude * 1.4), at * current.base * CFrame.lookAt(middle, b, up), colour, look))
	end
	local function skin(name: string, a: Vector3, b: Vector3, c: Vector3, colour: Color3)
		local o = at * current.base
		for _, p in Kit.triangle(m, name, o * a, o * b, o * c, 0.09, colour, { shadow = false }) do
			add(p)
		end
	end
	local dark = Palette.shade(L.fur, -0.22)
	local mark = L.mark or dark
	local about = Palette.Rarity[pet.rarity]
	-- (A stone's own deep colour: the light ones are for what glows.)
	local function deep(c: Color3): Color3
		return c:Lerp(about.main, 0.4)
	end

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
	elseif L.marks == "rosettes" then
		for _, s in { { 0.78, 0.3, 0.0 }, { -0.78, 0.3, 0.05 }, { 0.8, 0.08, 0.45 }, { -0.8, 0.05, 0.5 }, { 0.45, 0.66, 0.35 }, { -0.45, 0.66, 0.4 }, { 0.62, 0.4, 0.72 }, { -0.62, 0.4, 0.75 }, { 0.74, -0.3, 0.2 }, { -0.74, -0.3, 0.25 } } do
			egg("Spot", s[1], s[2], s[3], 0.36, 0.36, 0.36, mark, { shadow = false })
			egg("Spot", s[1] * 1.06, s[2] * 1.05, s[3], 0.22, 0.22, 0.24, L.fur, { shadow = false })
		end
	elseif L.marks == "spots" then
		for _, s in { { 0.72, 0.35, 0.2 }, { -0.72, 0.35, 0.35 }, { 0.3, 0.7, 0.45 }, { -0.35, 0.66, 0.7 }, { 0.62, 0.1, 0.72 } } do
			egg("Spot", s[1], s[2], s[3], 0.46, 0.46, 0.46, mark, { shadow = false })
		end
	end

	if L.claws then
		for _, x in { -0.5, 0.5 } do
			for n = -1, 1 do
				egg("Claw", x + n * 0.19, -0.84, -0.86, 0.15, 0.17, 0.32, L.claws, METAL)
			end
		end
	end
	if L.ruff then
		-- (Thick fur down the chest, longest in the middle.)
		for _, r in { { 0, 0.34, -0.72, 0.62, 0.95 }, { -0.36, 0.42, -0.62, 0.5, 0.74 }, { 0.36, 0.42, -0.62, 0.5, 0.74 }, { 0, -0.08, -0.82, 0.46, 0.7 } } do
			egg("Ruff", r[1], r[2], r[3], r[4], r[5], 0.5, L.ruff, { shadow = false }, CFrame.Angles(math.rad(16), 0, r[1] * 0.7))
		end
	end
	if L.wool then
		for _, w in { { 0, 0.62, 0.1, 1.0 }, { -0.62, 0.36, 0.1, 0.9 }, { 0.62, 0.36, 0.1, 0.9 }, { 0, 0.56, 0.66, 0.95 }, { -0.6, 0.22, 0.62, 0.86 }, { 0.6, 0.22, 0.62, 0.86 }, { 0, 0.2, 0.9, 0.9 }, { -0.7, -0.12, 0.3, 0.76 }, { 0.7, -0.12, 0.3, 0.76 } } do
			egg("Wool", w[1], w[2], w[3], w[4], w[4], w[4], if w[1] == 0 then Palette.shade(L.wool, 0.1) else L.wool)
		end
	end
	if L.shell then
		egg("Shell", 0, 0.34, 0.22, 2.3, 1.75, 2.35, L.shell[1])
		egg("Rim", 0, 0.06, 0.22, 2.55, 0.5, 2.6, L.shell[2])
		for k = 0, 6 do
			local a = k / 6 * math.pi * 2
			local out = if k == 6 then 0 else 0.68
			egg("Scute", math.sin(a) * out, if k == 6 then 1.12 else 0.86, 0.22 + math.cos(a) * out, 0.64, 0.42, 0.64, L.shell[2], { shine = 0.08, shadow = false })
			egg("Scute", math.sin(a) * out, if k == 6 then 1.24 else 0.98, 0.22 + math.cos(a) * out, 0.36, 0.3, 0.36, Palette.shade(L.shell[2], 0.35), { shadow = false })
		end
	end
	if L.bolts then
		-- (A bolt of light down each side.)
		for _, side in { -1, 1 } do
			for n, z in { { 0.3, -0.18, 0.5 }, { 0.02, 0.1, -0.7 }, { -0.26, 0.32, 0.5 } } do
				local out = if n == 2 then 0.96 else 0.92
				add(Kit.block(m, "Bolt", Vector3.new(0.12, 0.46, 0.17), at * current.base * CFrame.new(side * out * (if L.wool then 1.12 else 0.93), z[1], z[2] + 0.12) * CFrame.Angles(z[3], 0, 0), L.bolts, LIT))
			end
		end
	end
	if L.plates then
		for k = 0, 4 do
			egg("Plate", 0, 0.86 - ((k - 1.5) * 0.17) ^ 2 - 0.02 * k, -0.35 + k * 0.32, 0.15, 0.62 - math.abs(k - 1.5) * 0.09, 0.36, L.plates, LIT, CFrame.Angles(math.rad(24), 0, 0))
		end
	end
	if L.collar then
		local c = CFrame.new(0, 0.44, -0.18) * CFrame.Angles(math.rad(12), 0, 0)
		add(Kit.cylinder(m, "Collar", 1.82, 0.16, at * current.base * c, Palette.Gold, METAL))
		add(Kit.cylinder(m, "Collar", 1.88, 0.09, at * current.base * c, Palette.shade(Palette.Gold, 0.45), METAL))
		jewel(0, 0.12, -1.1, 0.32, deep(L.collar), CFrame.Angles(math.rad(12), 0, 0))
	end
	if L.scarf then
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			egg("Scarf", math.sin(a) * 0.8, 0.52 - math.cos(a) * -0.14, -0.2 + math.cos(a) * 0.74, 0.56, 0.42, 0.44, L.scarf[k % 2 + 1], { shadow = false }, CFrame.Angles(0, a, 0))
		end
		for k = 0, 2 do
			egg("Scarf", 0.42 + k * 0.03, 0.18 - k * 0.3, -0.92 + k * 0.04, 0.42, 0.42, 0.22, L.scarf[k % 2 + 1], { shadow = false }, CFrame.Angles(math.rad(-6), 0, 0.12))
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
		egg("Tail", 0, 0.2, 0.7, 0.24, 1.0, 1.5, L.accent)
		egg("Tail", 0, 0.25, 1.15, 0.2, 1.4, 0.7, Palette.shade(L.accent, -0.15))
	elseif L.tail == "tuft" then
		egg("Tail", 0, 0.25, 0.35, 0.28, 0.4, 0.9, L.fur, nil, CFrame.Angles(math.rad(-35), 0, 0))
		egg("Tail", 0, 0.65, 0.8, 0.6, 0.75, 0.6, if L.mane then L.mane[1] else Palette.Orange)
	elseif L.tail == "streamer" then
		-- (Three long plumes, sweeping back and up, lit at the ends.)
		local a, b = if L.crest then L.crest[1] else L.fur, if L.crest then L.crest[2] else L.accent
		for side = -1, 1 do
			for k = 0, 5 do
				local t = k / 5
				local size = 0.62 - t * 0.2
				egg("Plume", side * (0.1 + t * 0.95), 0.05 + t * t * 1.5 + (if side == 0 then t * 0.35 else 0), 0.2 + math.sin(t * 1.9) * 1.55, size, size * 0.8, 0.78, a:Lerp(b, t), if k == 5 then LIT else nil, CFrame.Angles(math.rad(-30 - t * 50), side * 0.3, 0))
			end
			egg("Eyelet", side * 1.08, 1.86 + (if side == 0 then 0.36 else 0), 1.72, 0.44, 0.58, 0.24, L.accent, LIT)
		end
	elseif L.tail == "fan" then
		for k = -4, 4 do
			local turn = CFrame.Angles(math.rad(-16), 0, math.rad(-k * 19)) * CFrame.new(0, 0, math.abs(k) * 0.03)
			local far = 3.2 - math.abs(k) * 0.16
			local function on(name: string, y: number, z: number, w: number, h: number, d: number, colour: Color3, look: Kit.Look?)
				local p = turn * CFrame.new(0, y, z)
				egg(name, p.X, p.Y, p.Z, w, h, d, colour, look, turn)
			end
			on("Quill", far * 0.5, 0, 0.62, far, 0.12, if k % 2 == 0 then L.fur else Palette.shade(L.fur, 0.14))
			on("Vane", far * 0.86, -0.05, 0.78, 0.98, 0.16, L.belly, { shadow = false })
			on("Eyelet", far * 0.88, -0.12, 0.5, 0.62, 0.16, Palette.Gold, METAL)
			on("Pupil", far * 0.9, -0.19, 0.26, 0.34, 0.14, L.iris or L.accent, LIT)
		end
	elseif L.tail == "squirrel" then
		for k = 0, 6 do
			local t = k / 6
			local size = 0.8 + math.sin(t * 2.6) * 0.75
			egg("Tail", 0, 0.05 + t * 2.7, 0.5 + math.sin(t * 2.5) * 0.75 - t * 0.1, size * 0.92, size * 0.9, size, if k >= 5 then L.belly elseif k % 2 == 0 then L.fur else Palette.shade(L.fur, 0.1))
		end
	elseif L.tail == "comet" then
		for k = 0, 6 do
			local t = k / 6
			local size = 1.0 - t * 0.72
			egg("Tail", 0, 0.1 + t * 1.25, 0.25 + t * 2.5, size, size, size * 1.15, L.accent:Lerp(L.fur, t * 0.75), { material = Neon, fade = t * 0.45, shadow = false }, CFrame.Angles(math.rad(-26), 0, 0))
		end
		stone("Spark", 0.42, 0.95, 1.5, 0.22, L.accent)
		stone("Spark", -0.46, 1.3, 2.1, 0.17, L.accent)
	elseif L.tail == "curl" then
		for k = 0, 8 do
			local a = k / 8 * math.pi * 3
			egg("Tail", math.cos(a) * 0.2, 0.2 + math.sin(a) * 0.2, 0.02 + k * 0.05, 0.2, 0.2, 0.2, L.accent, SOFT)
		end
	elseif L.tail == "ringed" then
		for k = 0, 6 do
			local t = k / 6
			local size = 0.62 + math.sin(t * 2.5) * 0.42
			egg("Tail", math.sin(t * 2) * 0.3, 0.05 + t * 1.75, 0.35 + math.sin(t * 2.2) * 0.85, size, size * 0.72, size, if k == 6 then L.muzzle or mark elseif k % 2 == 1 then (if L.muzzle then L.accent else mark) else L.fur, nil, CFrame.Angles(math.rad(-40 + t * 60), 0, 0))
		end
	elseif L.tail == "kitsune" then
		-- (A fan of soft tails, each dipped in light.)
		local n = L.tails or 5
		for i = 1, n do
			local lean = (i - (n + 1) / 2) / ((n - 1) / 2)
			local long = 1 - math.abs(lean) * 0.16
			for k = 0, 5 do
				local t = k / 5
				local size = (0.42 + math.sin(0.35 + t * 2.3) * 0.5) * (if n > 5 then 0.84 else 1)
				local out = (0.15 + t * 2.7) * long
				local up = CFrame.Angles(0, 0, -lean * (if n > 5 then 1.32 else 1.05)) * CFrame.new(0, out, 0.3 + math.sin(t * 2.4) * 0.72 + (i % 2) * 0.16)
				local colour = if k >= 4 then L.accent elseif k == 3 then L.fur:Lerp(L.accent, 0.55) else L.fur:Lerp(L.belly, (i % 2) * 0.3)
				egg("Tail", up.X, up.Y, up.Z, if k == 5 then size * 0.62 else size, size * 1.35, size * 0.86, colour, if k == 5 then LIT elseif k == 4 then SOFT else nil, CFrame.Angles(0, 0, -lean * (if n > 5 then 1.32 else 1.05)))
			end
		end
	elseif L.tail == "fluke" then
		for k = 0, 2 do
			egg("Tail", 0, k * 0.24, 0.3 + k * 0.52, 0.98 - k * 0.24, 0.86 - k * 0.2, 0.96, L.fur)
		end
		for _, side in { -1, 1 } do
			egg("Fluke", side * 0.72, 0.86, 1.72, 1.7, 0.24, 0.9, L.fur:Lerp(L.accent, 0.25), METAL, CFrame.Angles(math.rad(-20), side * -0.5, side * 0.34))
			egg("Fluke", side * 0.92, 0.95, 1.86, 1.2, 0.2, 0.46, L.accent, LIT, CFrame.Angles(math.rad(-20), side * -0.5, side * 0.34))
		end
	elseif L.tail == "dragon" then
		for k = 0, 3 do
			egg("Tail", 0, k * 0.1, 0.3 + k * 0.42, 0.8 - k * 0.15, 0.75 - k * 0.14, 0.75, L.fur)
			egg("Spine", 0, 0.38 + k * 0.06, 0.3 + k * 0.42, 0.18, 0.42, 0.34, L.accent)
		end
		egg("Flame", 0, 0.5, 1.95, 0.5, 0.75, 0.5, Palette.Orange, { material = Neon, shadow = false })
	end

	-- Wings, for the ones that have them: feathers, longest at the top (and more of them, tipped with
	-- light, on the rarest), or a bat's, skin stretched over long fingers.
	local wings = L.wings
	if wings then
		local fine = show >= 2
		for _, side in { -1, 1 } do
			joint(if side < 0 then "wingL" else "wingR", CFrame.new(side * 0.5, 1.5, 0.5))
			if L.wing == "bat" then
				local function v(x: number, y: number, z: number): Vector3
					return Vector3.new(side * x, y, z)
				end
				local s0, elbow, foot = v(0, 0, 0), v(1.15, 1.35, 0.15), v(0.3, -0.75, 0.25)
				local tips = { v(3.3, 2.05, 0.4), v(3.25, 0.45, 0.5), v(2.3, -0.75, 0.45) }
				local function notch(a: Vector3, c: Vector3): Vector3
					return ((a + c) / 2):Lerp(elbow, 0.3)
				end
				local n1, n2, n3 = notch(tips[1], tips[2]), notch(tips[2], tips[3]), notch(tips[3], foot)
				local fold = Palette.shade(wings[2], -0.18)
				skin("Skin", elbow, tips[1], n1, wings[2])
				skin("Skin", elbow, n1, tips[2], fold)
				skin("Skin", elbow, tips[2], n2, wings[2])
				skin("Skin", elbow, n2, tips[3], fold)
				skin("Skin", elbow, tips[3], n3, wings[2])
				skin("Skin", elbow, n3, foot, fold)
				skin("Skin", elbow, foot, s0, wings[2])
				bone("Bone", s0, elbow, 0.36, wings[1])
				for _, tip in tips do
					bone("Bone", elbow, tip, 0.2, wings[1])
				end
				egg("Hook", elbow.X, elbow.Y + 0.2, elbow.Z, 0.2, 0.5, 0.2, L.accent, LIT)
			elseif L.wing == "flipper" then
				-- (Held out a little from the sides; a grand one's are long, with a lit edge.)
				local long = if fine then 2.5 else 1.35
				local turn = CFrame.new(side * 0.42, -0.42, -0.45) * CFrame.Angles(0, side * 0.35, side * (if fine then -1.75 else -2.45)) * CFrame.new(0, long * 0.42, 0)
				local p = turn
				egg("Flipper", p.X, p.Y, p.Z, if fine then 1.0 else 0.62, long, 0.26, wings[1], nil, turn.Rotation)
				p = turn * CFrame.new(0, long * 0.06, -0.08)
				egg("Flipper", p.X, p.Y, p.Z, if fine then 0.7 else 0.4, long * 0.8, 0.22, wings[2], SOFT, turn.Rotation)
				if fine then
					p = turn * CFrame.new(side * 0.4, long * 0.05, -0.04)
					egg("Edge", p.X, p.Y, p.Z, 0.12, long * 0.74, 0.12, L.accent, LIT, turn.Rotation * CFrame.Angles(0, 0, side * -0.12))
				end
			elseif L.wing == "butterfly" then
				-- (Swept back a little, so they frame the head from the front.)
				local grand = pet.id == "monarch"
				local up, low = Wings.side(m, at * current.base * CFrame.new(side * -0.1, 0.2, 0.1) * CFrame.Angles(0, side * math.rad(-20), 0), side, if grand then 3.9 else 3.2, {
					edge = Palette.shade(wings[1], -0.55),
					near = wings[1],
					far = wings[2],
					spot = L.accent,
					eye = L.gem or L.accent,
				}, if grand then 2 else 1)
				for _, h in { up, low } do
					for _, p in h.parts do
						add(p)
					end
				end
			else
				-- (Long feathers fanned out, deep at the root and bright at the tip; a row of short ones over
				-- them; and down on the shoulder.)
				local count = if fine then 6 else 4
				for k = 0, count do
					local turn = CFrame.Angles(0, side * math.rad(-14), side * math.rad(-26 - k * (if fine then 17 else 21)))
					local long = (if fine then 3.6 else 2.6) - k * (if fine then 0.32 else 0.3)
					local p = turn * CFrame.new(0, long * 0.52, k * 0.05)
					egg("Feather", p.X, p.Y, p.Z, 0.62, long, 0.15, wings[1]:Lerp(wings[2], k / count * 0.35), METAL, turn)
					-- (Two steps of colour to the tip, so it runs rather than stops.)
					local tip = if fine then L.accent else wings[2]
					p = turn * CFrame.new(0, long * 0.74, k * 0.05)
					egg("Quill", p.X, p.Y, p.Z, 0.54, long * 0.56, 0.17, wings[1]:Lerp(tip, 0.42), METAL, turn)
					p = turn * CFrame.new(0, long * 0.87, k * 0.05)
					egg("Quill", p.X, p.Y, p.Z, 0.4, long * 0.34, 0.2, wings[1]:Lerp(tip, 0.9), METAL, turn)
					if show >= 3 and k < 4 then
						p = turn * CFrame.new(0, long * 1.03, k * 0.05)
						egg("Lit", p.X, p.Y, p.Z, 0.13, 0.36, 0.13, L.accent, LIT, turn)
					end
				end
				for k = 0, count - 1 do
					local turn = CFrame.Angles(0, side * math.rad(-14), side * math.rad(-32 - k * (if fine then 18 else 23)))
					local long = (if fine then 2 else 1.5) - k * 0.14
					local p = turn * CFrame.new(0, long * 0.52, -0.1 + k * 0.04)
					egg("Down", p.X, p.Y, p.Z, 0.56, long, 0.2, if k % 2 == 0 then wings[2] else wings[2]:Lerp(wings[1], 0.22), METAL, turn)
				end
				egg("Shoulder", side * 0.16, 0.12, -0.04, 0.8, 0.8, 0.5, wings[2])
			end
		end
	end

	-- Head.
	joint("head", CFrame.new(0, 2.2, -0.35))
	if L.mane then
		local n = 11
		for k = 1, n do
			local a = k / n * math.pi * 2
			egg("Mane", math.sin(a) * 1.12, math.cos(a) * 1.05 + 0.02, 0.42, 1.0, 1.15, 0.8, if L.bright then L.fur else L.mane[(k - 1) % #L.mane + 1], nil, CFrame.Angles(0, 0, -a))
			if L.bright then
				-- (Rays of light round a dark face.)
				local long = if k % 2 == 0 then 1.35 else 0.95
				egg("Ray", math.sin(a) * (1.25 + long * 0.32), math.cos(a) * (1.2 + long * 0.32), 0.5, if k % 2 == 0 then 0.3 else 0.2, long, 0.18, if k % 2 == 0 then L.accent else L.mane[k % #L.mane + 1], if k % 2 == 0 then METAL else LIT, CFrame.Angles(0, 0, -a))
			end
		end
	end
	if L.crest then
		for k = 0, 5 do
			local t = k / 5
			egg("Crest", math.sin(k * 1.7) * 0.12, 1.02 - t * t * 1.7, 0.05 + math.sin(t * 2.2) * 1.05, 0.5, 0.95 - t * 0.2, 0.7, L.crest[k % 2 + 1], METAL, CFrame.Angles(math.rad(20 + t * 55), 0, 0))
		end
		for _, side in { -1, 1 } do
			egg("Crest", side * 0.3, 0.98, -0.45, 0.4, 0.62, 0.6, L.crest[1], METAL, CFrame.Angles(math.rad(-34), 0, side * 0.5))
		end
		if L.bright then
			-- (Flames standing up from the brow, lit inside.)
			for k = -2, 2 do
				local tall = 1.15 - math.abs(k) * 0.22
				local turn = CFrame.Angles(math.rad(14), 0, math.rad(-k * 20))
				egg("Crest", k * 0.24, 1.0 + tall * 0.36, -0.3, 0.44, tall, 0.3, L.crest[1], METAL, turn)
				egg("Flame", k * 0.24, 0.94 + tall * 0.36, -0.42, 0.2, tall * 0.7, 0.2, L.crest[2], LIT, turn)
			end
		end
	end
	if L.ruff then
		for _, side in { -1, 1 } do
			egg("Cheek", side * 1.02, -0.34, -0.2, 0.5, 0.78, 0.62, L.ruff, { shadow = false }, CFrame.Angles(0, 0, side * 0.62))
			egg("Cheek", side * 0.92, -0.62, -0.28, 0.4, 0.62, 0.52, L.ruff, { shadow = false }, CFrame.Angles(0, 0, side * 0.95))
		end
	end
	if L.gem then
		jewel(0, 0.6, -0.86, 0.36, deep(L.gem), CFrame.Angles(math.rad(30), 0, 0))
		if show >= 3 then
			-- (On a fine gold band across the brow.)
			for _, side in { -1, 1 } do
				for k = 1, 4 do
					local a = side * k * 0.3
					egg("Diadem", math.sin(a) * 1.02, 0.6 + k * 0.035, -math.cos(a) * 0.84 - 0.02, 0.32, 0.1, 0.1, Palette.Gold, METAL, CFrame.Angles(0, -a, side * 0.12))
				end
			end
		end
	end
	egg("Head", 0, 0, 0, 2.3, 2.0, 2.0, L.fur)
	egg("Cheeks", 0, -0.26, 0.02, 2.5, 1.46, 1.94, L.fur, SOFT)
	if not (L.horns or L.top or L.crest or L.mane) and L.ears ~= "none" then
		-- (A tuft of hair, falling forward.)
		for k = -1, 1 do
			egg("Tuft", k * 0.17, 1.0 - math.abs(k) * 0.05, -0.4, 0.24, 0.58 - math.abs(k) * 0.12, 0.26, Palette.shade(L.fur, 0.1), SOFT, CFrame.Angles(math.rad(-38), 0, -k * 0.5))
		end
	end
	if not L.shell and L.snout ~= "toucan" then
		local fair = light(L.fur) > 0.35
		for _, side in { -1, 1 } do
			egg("Blush", side * 0.95, -0.34, -0.66, 0.42, 0.24, 0.16, L.fur:Lerp(rgb(255, 122, 138), if fair then 0.55 else 0.4), SOFT, CFrame.Angles(0, side * -0.86, 0))
		end
	end
	if L.marks == "mask" then
		for _, x in { -0.45, 0.45 } do
			egg("Mask", x, -0.12, -0.42, 1.0, 1.15, 1.2, mark, { shadow = false })
		end
	elseif L.marks == "patches" then
		do
			for _, x in { -0.52, 0.52 } do
				egg("Patch", x, 0.02, -0.66, 0.78, 0.86, 0.6, mark, { shadow = false }, CFrame.Angles(0, 0, x * 0.5))
			end
		end
	elseif L.marks == "stripes" then
		for _, x in { -0.34, 0, 0.34 } do
			egg("Stripe", x, 0.74, -0.42, 0.17, 0.5, 0.7, mark, { shadow = false }, CFrame.Angles(math.rad(-28), 0, 0))
		end
		-- (Two on each cheek.)
		for _, side in { -1, 1 } do
			for k = 0, 1 do
				egg("Stripe", side * (1.1 - k * 0.03), 0.06 - k * 0.3, -0.36, 0.34, 0.14, 0.5, mark, { shadow = false }, CFrame.Angles(0, side * -0.3, side * (0.3 - k * 0.34)))
			end
		end
	elseif L.marks == "rosettes" then
		for _, s in { { 0.42, 0.8, -0.42 }, { -0.42, 0.8, -0.42 }, { 0, 0.92, -0.2 }, { 0.86, 0.46, -0.3 }, { -0.86, 0.46, -0.3 }, { 0.98, 0.0, -0.32 }, { -0.98, 0.0, -0.32 }, { 0.5, 0.86, 0.15 }, { -0.5, 0.86, 0.15 } } do
			egg("Spot", s[1], s[2], s[3], 0.32, 0.3, 0.32, mark, { shadow = false })
			egg("Spot", s[1] * 1.05, s[2] * 1.04, s[3] - 0.03, 0.17, 0.17, 0.2, L.fur, { shadow = false })
		end
	elseif L.marks == "spots" then
		for _, s in { { 0.72, 0.62, 0 }, { -0.62, 0.7, -0.1 }, { 0.1, 0.92, 0.1 } } do
			egg("Spot", s[1], s[2], s[3], 0.44, 0.4, 0.44, mark, { shadow = false })
		end
	end

	-- Snout.
	local muzzle = L.muzzle or L.belly
	if L.snout == "cat" then
		for _, side in { -1, 1 } do
			egg("Snout", side * 0.18, -0.4, -0.9, 0.48, 0.4, 0.44, muzzle, SOFT)
		end
		egg("Chin", 0, -0.56, -0.84, 0.36, 0.26, 0.34, muzzle, SOFT)
		egg("Nose", 0, -0.24, -1.1, 0.24, 0.17, 0.15, noseOf(L), { shine = 0.08, shadow = false })
	elseif L.snout == "big" then
		egg("Snout", 0, -0.36, -0.86, 0.98, 0.68, 0.6, muzzle)
		egg("Nose", 0, -0.18, -1.13, 0.34, 0.24, 0.18, Palette.Ink)
	elseif L.snout == "wolf" then
		egg("Snout", 0, -0.32, -0.98, 0.74, 0.54, 0.92, muzzle)
		egg("Snout", 0, -0.14, -0.94, 0.5, 0.36, 0.86, L.fur)
		egg("Nose", 0, -0.14, -1.38, 0.28, 0.2, 0.18, Palette.Ink, { shine = 0.1 })
	elseif L.snout == "pig" then
		egg("Snout", 0, -0.3, -1.0, 0.86, 0.62, 0.46, muzzle)
		for _, side in { -1, 1 } do
			egg("Nostril", side * 0.17, -0.27, -1.22, 0.15, 0.24, 0.1, Palette.shade(muzzle, -0.45), SOFT)
			egg("Smile", side * 0.14, -0.68, -0.9, 0.3, 0.09, 0.12, Palette.shade(muzzle, -0.45), SOFT, CFrame.Angles(0, 0, side * 0.42))
		end
	elseif L.snout == "koala" then
		egg("Snout", 0, -0.42, -0.84, 0.8, 0.5, 0.44, muzzle, SOFT)
		egg("Nose", 0, -0.14, -1.06, 0.46, 0.72, 0.32, rgb(48, 54, 74), { shine = 0.1, shadow = false })
		egg("Shine", -0.1, 0.02, -1.2, 0.12, 0.2, 0.08, rgb(150, 162, 190), SOFT)
	elseif L.snout == "bill" then
		egg("Bill", 0, -0.3, -1.12, 0.95, 0.26, 0.8, Palette.Orange)
		egg("Bill", 0, -0.42, -1.06, 0.78, 0.2, 0.62, Palette.shade(Palette.Orange, -0.12))
	elseif L.snout == "toucan" then
		for k = 0, 4 do
			egg("Bill", 0, -0.12 - k * k * 0.035, -1.0 - k * 0.34, 0.62 - k * 0.07, 0.86 - k * 0.1, 0.62, if k == 4 then Palette.Ink elseif k == 0 then muzzle else Palette.Orange:Lerp(Palette.Yellow, k / 4), { shine = 0.06 })
		end
	elseif L.snout == "beak" then
		egg("Beak", 0, -0.24, -1.02, 0.4, 0.42, 0.5, Palette.Yellow, nil, CFrame.Angles(math.rad(24), 0, 0))
		egg("Beak", 0, -0.4, -1.12, 0.24, 0.36, 0.26, Palette.Orange, { shadow = false }, CFrame.Angles(math.rad(-14), 0, 0))
	else
		for _, side in { -1, 1 } do
			egg("Smile", side * 0.13, -0.42, -0.96, 0.3, 0.09, 0.12, Palette.shade(L.fur, -0.5), SOFT, CFrame.Angles(0, 0, side * 0.42))
		end
	end

	if L.nose then
		egg("Nose", 0, -0.18, -1.17, 0.42, 0.34, 0.26, L.nose, LIT)
	end

	-- Eyes.
	joint("eyes", CFrame.new(0, 2.24, -1.22))
	-- (Big and dark, a ring of colour in them, lighter at the foot where the light comes through.)
	local iris = if tone then tone.lit else L.iris or (if L.fur.R > L.fur.B + 0.06 then rgb(134, 84, 48) else L.fur:Lerp(rgb(70, 92, 150), 0.6))
	local bright = tone ~= nil or L.iris ~= nil
	for _, x in { -0.52, 0.52 } do
		local side = if x < 0 then -1 else 1
		egg("Eye", x, 0, 0.03, 0.56, 0.78, 0.3, Palette.Ink, { shine = 0.1, shadow = false })
		egg("Iris", x, -0.06, -0.035, 0.44, 0.6, 0.25, if tone then iris else iris:Lerp(if bright then about.main else Palette.Ink, 0.22), { shine = 0.05, shadow = false })
		egg("Pupil", x, 0.03, -0.075, 0.3, 0.44, 0.22, Palette.Ink, { shine = 0.1, shadow = false })
		egg("Iris", x, -0.215, -0.095, 0.27, 0.15, 0.15, iris:Lerp(Palette.White, 0.3), if bright then LIT else SOFT)
		egg("Glint", x + 0.09, 0.18, -0.15, 0.2, 0.24, 0.12, Palette.White, LIT)
		egg("Glint", x - 0.1, -0.08, -0.17, 0.09, 0.1, 0.08, Palette.White, LIT)
		if show >= 2 then
			-- (Lashes.)
			egg("Lash", x + side * 0.27, 0.24, -0.02, 0.24, 0.08, 0.1, Palette.Ink, SOFT, CFrame.Angles(0, side * -0.4, side * 0.55))
		end
	end

	-- Ears.
	for _, side in { -1, 1 } do
		joint(if side < 0 then "earL" else "earR", CFrame.new(side * 0.72, 2.95, -0.2))
		local inner = L.inner or L.belly
		if L.ears == "cat" then
			egg("Ear", side * 0.12, 0.2, 0, 0.74, 1.15, 0.42, L.fur, nil, CFrame.Angles(0, 0, side * math.rad(-16)))
			egg("Ear", side * 0.12, 0.16, -0.14, 0.42, 0.78, 0.26, inner, { shadow = false }, CFrame.Angles(0, 0, side * math.rad(-16)))
		elseif L.ears == "tuft" then
			-- (Tall and pointed, with a long dark tuft standing up from the tip.)
			egg("Ear", side * 0.14, 0.24, 0, 0.74, 1.28, 0.42, L.fur, nil, CFrame.Angles(0, 0, side * math.rad(-18)))
			egg("Ear", side * 0.14, 0.2, -0.14, 0.4, 0.86, 0.26, inner, LIT, CFrame.Angles(0, 0, side * math.rad(-18)))
			egg("Tuft", side * 0.4, 1.0, 0.02, 0.18, 0.72, 0.18, mark, SOFT, CFrame.Angles(0, 0, side * math.rad(-22)))
		elseif L.ears == "koala" then
			egg("Ear", side * 0.42, -0.1, 0, 1.24, 1.2, 0.5, L.fur)
			for k = -1, 1 do
				egg("Ear", side * (0.5 + math.abs(k) * -0.06), -0.12 + k * 0.28, -0.18, 0.72, 0.4, 0.3, inner, SOFT, CFrame.Angles(0, 0, side * k * 0.5))
			end
		elseif L.ears == "bunny" then
			egg("Ear", side * 0.1, 0.72, 0, 0.62, 1.95, 0.38, L.fur, nil, CFrame.Angles(0, 0, side * math.rad(-14)))
			egg("Ear", side * 0.1, 0.7, -0.13, 0.34, 1.5, 0.24, inner, { shadow = false }, CFrame.Angles(0, 0, side * math.rad(-14)))
		elseif L.ears == "round" then
			egg("Ear", side * 0.14, 0.04, 0, 0.8, 0.8, 0.42, if L.marks == "mask" or L.marks == "patches" then mark else L.fur)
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
	if L.horns == "small" then
		for _, x in { -0.42, 0.42 } do
			egg("Horn", x, 0.1, -0.1, 0.3, 0.66, 0.3, Palette.Gold, { shine = 0.15 }, CFrame.Angles(math.rad(14), 0, -x * 0.5))
		end
	elseif L.horns == "antlers" then
		for _, x in { -1, 1 } do
			egg("Horn", x * 0.5, 0.35, 0, 0.24, 1.2, 0.24, Palette.Gold, { shine = 0.15 }, CFrame.Angles(0, 0, -x * 0.45))
			egg("Horn", x * 0.98, 0.72, 0, 0.2, 0.75, 0.2, Palette.Gold, { shine = 0.15 }, CFrame.Angles(0, 0, -x * 1.2))
			egg("Horn", x * 0.62, 1.0, 0, 0.2, 0.7, 0.2, Palette.Gold, { shine = 0.15 }, CFrame.Angles(0, 0, x * 0.35))
			egg("Bud", x * 0.52, 1.36, 0, 0.26, 0.26, 0.26, L.accent, { material = Neon, shadow = false })
			egg("Bud", x * 1.32, 0.86, 0, 0.26, 0.26, 0.26, L.accent, { material = Neon, shadow = false })
		end
	elseif L.horns == "crown" then
		for _, p in Kit.ring(m, "Crown", 1.12, 0.14, 0.3, at * current.base * CFrame.new(0, 0.08, 0.15), { Palette.Gold }, 10, METAL) do
			add(p)
		end
		for k = 1, 7 do
			local a = k / 7 * math.pi * 2
			egg("Crown", math.sin(a) * 0.54, 0.34, math.cos(a) * 0.54 + 0.15, 0.24, 0.66, 0.24, Palette.Gold, METAL)
			egg("Gem", math.sin(a) * 0.54, 0.7, math.cos(a) * 0.54 + 0.15, 0.2, 0.22, 0.2, Palette.Red, LIT)
		end
	elseif L.horns == "twin" then
		-- (Long, swept back, glowing at the tips.)
		for _, side in { -1, 1 } do
			local last = Vector3.new(side * 0.5, -0.1, -0.05)
			for k = 1, 4 do
				local t = k / 4
				local to = Vector3.new(side * (0.5 + t * 0.55), -0.1 + math.sin(t * 1.7) * 0.95, -0.05 + t * 1.25)
				bone("Horn", last, to, 0.42 - t * 0.24, if k == 4 then L.accent else Palette.shade(L.fur, 0.16 + t * 0.3), if k == 4 then LIT else METAL)
				last = to
			end
			egg("Horn", side * 0.98, -0.32, 0.1, 0.24, 0.62, 0.24, Palette.shade(L.fur, 0.3), METAL, CFrame.Angles(math.rad(50), 0, side * -0.9))
		end
	elseif L.horns == "unicorn" then
		local turn = CFrame.Angles(math.rad(-26), 0, 0)
		for k = 0, 5 do
			local p = turn * CFrame.new(0, 0.1 + k * 0.27, -0.42)
			local size = 0.44 - k * 0.062
			egg("Horn", p.X, p.Y, p.Z, size, 0.46, size, if k == 5 then L.accent elseif k % 2 == 0 then Palette.Gold else Palette.shade(Palette.Gold, 0.5), if k == 5 then LIT else METAL, turn * CFrame.Angles(0, 0, 0.3))
		end
	elseif L.horns == "ram" then
		for _, side in { -1, 1 } do
			-- (From the brow, up and back, down behind the ear, and round to the front.)
			for k = 0, 11 do
				local t = k / 11
				local a = math.rad(75 + t * 330)
				local out = 0.74 - t * 0.4
				local size = 0.62 - t * 0.34
				egg("Horn", side * (0.92 + t * 0.5), -0.62 + math.sin(a) * out, 0.12 - math.cos(a) * out, size, size, size, if k == 11 then L.accent elseif k % 2 == 0 then rgb(222, 200, 152) else rgb(188, 160, 108), if k == 11 then LIT else METAL)
			end
		end
	elseif L.horns == "lights" or L.horns == "leaves" then
		-- (Branching antlers, hung with lanterns or red leaves.)
		local wood = if L.horns == "lights" then rgb(214, 184, 140) else rgb(178, 138, 98)
		for _, x in { -1, 1 } do
			local root0, fork, top = Vector3.new(x * 0.4, -0.1, 0), Vector3.new(x * 0.85, 0.75, 0.05), Vector3.new(x * 0.95, 1.7, 0.1)
			bone("Horn", root0, fork, 0.26, wood)
			bone("Horn", fork, top, 0.2, wood)
			local ends = { top, Vector3.new(x * 1.62, 1.12, 0.05), Vector3.new(x * 0.38, 1.35, -0.1), Vector3.new(x * 1.3, 0.35, -0.12) }
			bone("Horn", fork, ends[2], 0.19, wood)
			bone("Horn", fork, ends[3], 0.17, wood)
			bone("Horn", Vector3.new(x * 0.66, 0.38, 0.02), ends[4], 0.16, wood)
			for n, e in ends do
				if L.horns == "lights" then
					egg("Cap", e.X, e.Y - 0.02, e.Z, 0.2, 0.14, 0.2, Palette.Gold, METAL)
					egg("Lamp", e.X, e.Y - 0.2, e.Z, 0.27, 0.34, 0.27, if n % 2 == 0 then L.accent else rgb(255, 150, 90), LIT)
				else
					for k = -1, 1 do
						egg("Leaf", e.X + k * 0.2, e.Y + 0.12 - math.abs(k) * 0.08, e.Z, 0.28, 0.48, 0.14, if (n + k) % 2 == 0 then L.accent else rgb(206, 60, 36), { shadow = false }, CFrame.Angles(0, 0, -k * 0.75))
					end
				end
			end
		end
	elseif L.horns == "feelers" then
		-- (Up and out from the brow, curling over, lit at the ends.)
		for _, side in { -1, 1 } do
			local last = Vector3.new(side * 0.3, -0.25, -0.35)
			for k = 1, 5 do
				local t = k / 5
				local to = Vector3.new(side * (0.3 + t * 0.95), -0.25 + math.sin(t * 2) * 1.35, -0.35 - t * 0.35)
				bone("Feeler", last, to, 0.15 - t * 0.04, Palette.shade(L.fur, -0.3))
				last = to
			end
			egg("Bead", last.X, last.Y, last.Z, 0.26, 0.26, 0.26, L.accent, LIT)
		end
	elseif L.horns == "spout" then
		-- (A little fountain of light, falling in stars.)
		for k = 0, 2 do
			egg("Spout", 0, 0.05 + k * 0.32, 0.1, 0.26 + k * 0.05, 0.5, 0.26 + k * 0.05, L.accent:Lerp(Palette.White, k * 0.25), { material = Neon, fade = 0.15, shadow = false })
		end
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			for n = 0, 2 do
				local t = n / 2
				egg("Drop", math.sin(a) * (0.2 + t * 0.62), 1.02 + math.sin(0.5 + t * 2.2) * 0.4 - 0.14, 0.1 + math.cos(a) * (0.2 + t * 0.62), 0.24 - n * 0.03, 0.24 - n * 0.03, 0.24 - n * 0.03, L.accent:Lerp(Palette.White, 0.4), { material = Neon, fade = n * 0.18, shadow = false })
			end
			stone("Star", math.sin(a) * 0.98, 0.62, 0.1 + math.cos(a) * 0.98, 0.17, Palette.shade(Palette.Gold, 0.3))
		end
	elseif L.horns == "plume" then
		for k = -1, 1 do
			bone("Quill", Vector3.new(k * 0.12, -0.1, -0.1), Vector3.new(k * 0.42, 0.72 - math.abs(k) * 0.12, 0.12), 0.1, L.fur)
			egg("Bead", k * 0.44, 0.8 - math.abs(k) * 0.12, 0.13, 0.28, 0.34, 0.2, L.accent, LIT)
		end
	end

	-- Something on the head.
	if L.top == "clover" then
		for k = 0, 3 do
			local a = math.rad(45 + k * 90)
			egg("Leaf", 0.55 + math.cos(a) * 0.24, 0.12 + math.sin(a) * 0.24, -0.52, 0.42, 0.42, 0.16, rgb(48, 150, 70), { shadow = false })
		end
		stone("Bead", 0.55, 0.12, -0.62, 0.15, Palette.Gold)
	elseif L.top == "sprig" then
		for k = -1, 1 do
			egg("Leaf", 0.5 + k * 0.24, 0.14 + (1 - math.abs(k)) * 0.16, -0.42, 0.24, 0.66, 0.12, if k == 0 then Palette.shade(L.accent, 0.16) else L.accent, SOFT, CFrame.Angles(0, 0, -k * 0.75 - 0.2))
		end
		egg("Bud", 0.5, -0.1, -0.52, 0.24, 0.24, 0.2, rgb(255, 226, 150), SOFT)
	elseif L.top == "flowers" then
		for k = 0, 6 do
			local a = (k / 7 + 0.07) * math.pi * 2
			local x, z = math.sin(a) * 0.82, math.cos(a) * 0.72 + 0.1
			for n = 0, 3 do
				local b = n * math.pi / 2
				egg("Petal", x + math.sin(b) * 0.13, -0.22, z + math.cos(b) * 0.13, 0.26, 0.17, 0.26, if k % 2 == 0 then rgb(250, 222, 228) else L.accent, { shadow = false })
			end
			egg("Heart", x, -0.13, z, 0.16, 0.15, 0.16, Palette.Yellow, LIT)
		end
	elseif L.top == "acorn" then
		egg("Nut", 0.5, 0.02, -0.4, 0.46, 0.56, 0.46, rgb(206, 146, 72), METAL, CFrame.Angles(0.2, 0, -0.4))
		egg("Cup", 0.58, 0.24, -0.35, 0.54, 0.3, 0.54, rgb(104, 66, 38), nil, CFrame.Angles(0.2, 0, -0.4))
		egg("Stem", 0.66, 0.42, -0.32, 0.12, 0.24, 0.12, rgb(84, 54, 32), nil, CFrame.Angles(0.2, 0, -0.4))
	elseif L.top == "pumpkin" then
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			egg("Pumpkin", math.sin(a) * 0.24, 0.12, math.cos(a) * 0.24 - 0.02, 0.5, 0.62, 0.5, if k % 2 == 0 then rgb(236, 124, 36) else rgb(214, 102, 26))
		end
		egg("Stem", 0.04, 0.5, 0, 0.15, 0.34, 0.15, rgb(80, 120, 52), nil, CFrame.Angles(0, 0, -0.3))
		for _, x in { -0.16, 0.16 } do
			stone("Face", x, 0.18, -0.48, 0.13, rgb(255, 226, 120))
		end
		egg("Face", 0, 0.0, -0.47, 0.3, 0.09, 0.12, rgb(255, 226, 120), LIT)
	end

	if L.cloud then
		current = joints.body
		for n, p in { { -0.5, -0.5 }, { 0.5, -0.5 }, { -0.5, 0.55 }, { 0.5, 0.55 } } do
			for k = 0, 2 do
				local a = k * 2.1 + n
				egg("Cloud", p[1] * 1.12 + math.sin(a) * 0.26, -1.0 - (k % 2) * 0.06, p[2] + math.cos(a) * 0.26, 0.62, 0.4, 0.62, if k == 1 then L.cloud else L.cloud:Lerp(Palette.White, 0.4), { fade = 0.12, shadow = false })
			end
		end
	end

	-- Starlit, or made of the night: stars all over it.
	if finish == "Starlit" or L.sky then
		current = joints.body
		for _, p in { { 0.72, 0.42, -0.1 }, { -0.76, 0.3, 0.2 }, { 0.6, 0.5, 0.6 }, { -0.5, 0.62, 0.55 }, { 0.84, 0.0, 0.4 }, { -0.84, -0.05, 0.55 }, { 0.1, 0.8, 0.3 } } do
			stone("Star", p[1], p[2], p[3], 0.13, Palette.White)
		end
		current = joints.head
		for _, p in { { 0.74, 0.56, -0.42 }, { -0.7, 0.62, -0.35 }, { 0.98, 0.1, -0.35 }, { -1.02, -0.06, -0.25 }, { 0.3, 0.92, -0.2 }, { -0.35, 0.9, 0.15 }, { 0.0, 0.7, -0.68 } } do
			stone("Star", p[1], p[2], p[3], 0.12, Palette.White)
		end
	end

	-- The rarest have a ring of light under them, sparks going round, and (the very rarest) a halo behind the head.
	local lit = if tone then tone.lit elseif pet.rarity == "Celestial" then L.accent else about.glow
	-- (What glows is its own colour, not nearly white.)
	local ray = if tone then tone.lit else lit:Lerp(about.main, if pet.rarity == "Celestial" then 0 else 0.3)
	-- (An Epic's is only a soft pool with a thin edge.)
	if show == 1 and not finish then
		joint("ring", CFrame.new(0, if L.float then -0.72 else 0.06, 0))
		add(Kit.cylinder(m, "Pool", 3.8, 0.08, at * current.base, ray, { material = Neon, fade = 0.86, shadow = false }))
		for _, p in Kit.ring(m, "Ring", 3.9, 0.07, 0.08, at * current.base, { ray }, 20, LIT) do
			add(p)
		end
		joint("orbit", CFrame.new(0, 1.7, 0))
		for k = 1, 3 do
			local a = k / 3 * math.pi * 2
			twinkle(math.sin(a) * 2.3, math.sin(k * 2.4) * 0.9, math.cos(a) * 2.3, 0.4, lit)
		end
	end
	-- (Round the finest, tongues of light stand up from the ground and lick at the air.)
	if show >= 3 then
		joint("aura", CFrame.new(0, if L.float then -0.72 else 0.06, 0))
		for k = 1, 14 do
			local a = k / 14 * math.pi * 2
			local tall = 1.15 + math.sin(k * 2.7) * 0.45
			local cf = at * current.base * CFrame.Angles(0, a, 0) * CFrame.new(0, tall * 0.42, 2.02) * CFrame.Angles(math.rad(-9), 0, math.sin(k * 1.9) * 0.16)
			add(Kit.egg(m, "Aura", Vector3.new(0.5, tall, 0.2), cf, about.main:Lerp(ray, 0.35), { material = Neon, fade = 0.62, shadow = false }))
			add(Kit.egg(m, "Aura", Vector3.new(0.24, tall * 0.62, 0.14), cf * CFrame.new(0, -tall * 0.12, 0), ray, { material = Neon, fade = 0.35, shadow = false }))
		end
	end
	if show >= 2 then
		joint("ring", CFrame.new(0, if L.float then -0.72 else 0.06, 0))
		add(Kit.cylinder(m, "Pool", 4.2, 0.09, at * current.base, ray, { material = Neon, fade = 0.9, shadow = false }))
		for _, p in Kit.ring(m, "Ring", 4.4, 0.08, 0.09, at * current.base, { ray }, 22, LIT) do
			add(p)
		end
		local points = if show >= 3 then 8 else 4
		for k = 1, points do
			local turn = CFrame.Angles(0, k / points * math.pi * 2, 0)
			add(Kit.block(m, "Point", Vector3.new(0.26, 0.12, 0.26), at * current.base * turn * CFrame.new(0, 0, 2.2) * CFrame.Angles(0, math.rad(45), 0), Palette.Gold, METAL))
			if show >= 3 then
				-- (Petals of light opening inside it.)
				add(Kit.egg(m, "Petal", Vector3.new(0.42, 0.1, 1.15), at * current.base * turn * CFrame.Angles(0, math.rad(22.5), 0) * CFrame.new(0, 0, 1.42), about.main:Lerp(ray, 0.4), { material = Neon, fade = 0.25, shadow = false }))
			end
		end
	end
	if show >= 2 or finish then
		joint("orbit", CFrame.new(0, 1.7, 0))
		local count = if show >= 4 then 7 elseif show >= 3 then 6 else 4
		for k = 1, count do
			local a = k / count * math.pi * 2
			local far = if show >= 3 then 2.7 else 2.4
			twinkle(math.sin(a) * far, math.sin(k * 2.4) * 1.05, math.cos(a) * far, if k % 2 == 0 then 0.42 else 0.62, if k % 3 == 0 and not tone then Palette.shade(Palette.Gold, 0.3) else lit)
		end
		if show >= 4 then
			-- (Standing behind the head, like the sun behind a mountain.)
			joint("halo", CFrame.new(0, 2.45, 0.95) * CFrame.Angles(math.rad(82), 0, 0))
			for _, p in Kit.ring(m, "Halo", 4.0, 0.08, 0.09, at * current.base, { lit }, 26, LIT) do
				add(p)
			end
			for _, p in Kit.ring(m, "Halo", 3.5, 0.07, 0.07, at * current.base, { Palette.Gold }, 22, METAL) do
				add(p)
			end
			for k = 0, 11 do
				local cf = at * current.base * CFrame.Angles(0, k / 12 * math.pi * 2, 0)
				local long = if k % 3 == 0 then 1.25 else 0.62
				add(Kit.egg(m, "HaloRay", Vector3.new(0.17, 0.1, long), cf * CFrame.new(0, 0, 2.08 + long / 2), if k % 3 == 0 then lit else Palette.shade(Palette.Gold, 0.3), if k % 3 == 0 then LIT else METAL))
			end
		end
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
