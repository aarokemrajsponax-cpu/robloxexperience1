--!strict
-- Vespera, the Hollow Monarch, built from code: a queen in a gown of petals, eleven studs tall, with
-- a butterfly's wings and feelers, a gold mask, and a lit hollow where her heart should be. She faces
-- -Z and hovers. Her moving parts are handed back by joint, for a screen to move (client/Views/MonarchView).
--
-- `after`: what each part looks like once she has changed, for the last phase.

local Kit = require(script.Parent.Parent.Kit)
local Wings = require(script.Parent.Wings)

local Monarch = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

export type Joint = { base: CFrame, parts: { BasePart } }
export type After = { part: BasePart, colour: Color3, lit: boolean }
export type Built = { model: Model, root: Part, joints: { [string]: Joint }, after: { After }, heart: BasePart }

-- Her colours: before, and once she has changed.
local C = {
	skin = rgb(214, 200, 236),
	gown = { rgb(44, 28, 84), rgb(70, 42, 128), rgb(104, 62, 176) },
	trim = rgb(214, 172, 92),
	hair = rgb(30, 20, 58),
	streak = rgb(92, 214, 222),
	glow = rgb(120, 240, 236),
	lip = rgb(112, 44, 118),
}
local GOLD: Kit.Look = { shine = 0.2, shadow = false }
local LIT: Kit.Look = { material = NEON, shadow = false }
local CLOTH: Kit.Look = { material = Enum.Material.Fabric }

Monarch.SHOULDER = V(1.12, 7.7, 0.05)
Monarch.ELBOW = V(1.55, 6.05, -0.05)
Monarch.WING = V(0.35, 7.1, 0.75)
Monarch.NECK = V(0, 8.55, 0)
Monarch.SPAN = 9.4

function Monarch.build(parent: Instance?): Built
	local m = Kit.model(nil, "Vespera")
	local root = Kit.block(m, "Root", V(1, 1, 1), CF(0, 0, 0), C.glow, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local joints: { [string]: Joint } = {}
	local after: { After } = {}
	local now: Joint

	local function joint(name: string, base: CFrame)
		now = { base = base, parts = {} }
		joints[name] = now
	end
	-- (`risen`: its colour after she changes; lit then if `burn`.)
	local function add<T>(p: T & BasePart, risen: Color3?, burn: boolean?): T
		table.insert(now.parts, p)
		if risen then
			table.insert(after, { part = p, colour = risen, lit = burn == true })
		end
		return p
	end
	local function egg(name: string, at: CFrame, size: Vector3, colour: Color3, look: Kit.Look?, risen: Color3?, burn: boolean?)
		return add(Kit.egg(m, name, size, at, colour, look or CLOTH), risen, burn)
	end
	local function bone(name: string, a: Vector3, b: Vector3, thick: number, colour: Color3, look: Kit.Look?, risen: Color3?, burn: boolean?)
		local up = if math.abs((b - a).Unit.Y) > 0.95 then V(0, 0, 1) else V(0, 1, 0)
		return add(Kit.egg(m, name, V(thick, thick, (b - a).Magnitude * 1.18), CFrame.lookAt((a + b) / 2, b, up), colour, look or CLOTH), risen, burn)
	end

	-- The gown: petals, three rows deep, opening like a flower turned over. Its hem never touches the
	-- ground. (The rows sway one after another.)
	for row = 1, 3 do
		joint("gown" .. row, CF(0, 5.3, 0))
		local count = ({ 11, 9, 7 })[row]
		local long = ({ 5.2, 3.9, 2.7 })[row]
		local tilt = ({ 33, 41, 52 })[row]
		for k = 1, count do
			local turn = (k + row * 0.5) / count * math.pi * 2
			local cf = CF(0, 5.25 - row * 0.06, 0) * A(0, turn, 0) * A(math.rad(180 - tilt), 0, 0)
			local wide = long * 0.52
			egg("Petal", cf * CF(0, long / 2, 0), V(wide, long, 0.34), C.gown[row], CLOTH, ({ rgb(18, 10, 36), rgb(40, 14, 74), rgb(74, 20, 130) })[row])
			egg("Vein", cf * CF(0, long * 0.56, 0.1), V(0.09, long * 0.72, 0.32), if row == 3 then C.trim else C.gown[math.min(3, row + 1)], GOLD, C.glow, row ~= 1)
			egg("Hem", cf * CF(0, long * 0.97, 0.02), V(wide * 0.36, 0.34, 0.36), if row == 2 then C.trim else C.glow, if row == 2 then GOLD else LIT)
		end
	end

	-- Waist, bodice, and the hollow.
	joint("body", CF(0, 5.3, 0))
	egg("Waist", CF(0, 5.5, 0), V(1.35, 1.5, 1.05), C.gown[2], CLOTH, rgb(40, 14, 74))
	for _, p in Kit.ring(m, "Belt", 1.42, 0.14, 0.24, CF(0, 5.42, 0), { C.trim }, 12, GOLD) do
		add(p)
	end
	egg("Bodice", CF(0, 6.75, 0), V(1.95, 2.6, 1.35), C.gown[1], CLOTH, rgb(18, 10, 36))
	egg("Chest", CF(0, 7.45, 0), V(2.2, 1.3, 1.3), C.gown[2], CLOTH, rgb(40, 14, 74))
	for _, x in { -1, 1 } do
		egg("Seam", CF(x * 0.56, 6.5, -0.5) * A(0, 0, x * 0.2), V(0.1, 1.9, 0.3), C.trim, GOLD, C.glow, true)
	end
	-- (A cut all the way in, with light at the bottom of it.)
	egg("Hollow", CF(0, 7.2, -0.5), V(0.86, 1.36, 0.5), C.trim, GOLD)
	egg("Dark", CF(0, 7.2, -0.58), V(0.66, 1.12, 0.46), rgb(12, 6, 26), { shadow = false })
	local heart = egg("Heart", CF(0, 7.2, -0.7), V(0.3, 0.66, 0.34), C.glow, LIT)
	egg("Neck", CF(0, 8.35, 0.02), V(0.52, 1, 0.52), C.skin, CLOTH)
	-- A collar of petals behind her head, like the back of a throne.
	for k = -3, 3 do
		local cf = CF(0, 7.9, 0.5) * A(math.rad(-20), 0, math.rad(-k * 23))
		local long = 2.5 - math.abs(k) * 0.16
		egg("Collar", cf * CF(0, long / 2, 0), V(0.86, long, 0.16), if k % 2 == 0 then C.gown[1] else C.gown[3], CLOTH, if k % 2 == 0 then rgb(18, 10, 36) else rgb(96, 24, 168))
		egg("Collar", cf * CF(0, long * 0.93, -0.03), V(0.3, 0.5, 0.2), C.trim, GOLD, C.glow, true)
	end

	-- Arms: bare above the elbow, long petal sleeves below, and gold at her fingertips.
	for _, x in { -1, 1 } do
		local s, e = V(x * Monarch.SHOULDER.X, Monarch.SHOULDER.Y, Monarch.SHOULDER.Z), V(x * Monarch.ELBOW.X, Monarch.ELBOW.Y, Monarch.ELBOW.Z)
		local side = if x < 0 then "L" else "R"
		joint("arm" .. side, CFrame.new(s))
		egg("Shoulder", CFrame.new(s) * A(0, 0, x * -0.5), V(1.0, 0.8, 0.9), C.gown[3], CLOTH, rgb(96, 24, 168))
		for k = 0, 2 do
			egg("Plate", CFrame.new(s) * A(0, 0, x * (-0.55 - k * 0.42)) * CF(0, 0.56, 0), V(0.52, 1.1, 0.8 - k * 0.14), if k == 1 then C.gown[2] else C.trim, if k == 1 then CLOTH else GOLD)
		end
		bone("Upper", s, e, 0.52, C.skin)
		joint("fore" .. side, CFrame.new(e))
		local w = V(x * 1.95, 4.5, -0.45)
		bone("Fore", e, w, 0.44, C.gown[1], CLOTH, rgb(18, 10, 36))
		for _, p in Kit.ring(m, "Cuff", 0.62, 0.1, 0.2, CFrame.lookAt(e:Lerp(w, 0.2), w) * A(math.rad(90), 0, 0), { C.trim }, 8, GOLD) do
			add(p)
		end
		for k = -1, 1 do
			local at = CFrame.new(w:Lerp(e, 0.15)) * A(math.rad(14), k * 0.7, x * 0.2 + k * 0.16)
			egg("Sleeve", at * CF(0, -1.05, 0.2), V(0.66, 2.4, 0.16), if k == 0 then C.gown[3] else C.gown[2], CLOTH, rgb(74, 20, 130))
			egg("Sleeve", at * CF(0, -2.15, 0.2), V(0.24, 0.4, 0.18), C.glow, LIT)
		end
		egg("Hand", CFrame.new(w + V(x * 0.08, -0.22, -0.08)), V(0.42, 0.62, 0.34), C.skin)
		for k = -1, 1 do
			bone("Claw", w + V(x * 0.1 + k * 0.13, -0.42, -0.12), w + V(x * 0.16 + k * 0.2, -1.02, -0.3), 0.12, C.trim, GOLD, C.glow, true)
		end
	end

	-- Head: a pale face behind a gold butterfly mask, and dark hair falling back to her waist.
	joint("head", CFrame.new(Monarch.NECK))
	local h = CF(0, 9.35, -0.05)
	egg("Face", h, V(1.26, 1.6, 1.3), C.skin)
	egg("Chin", h * CF(0, -0.5, -0.14), V(0.76, 0.72, 0.86), C.skin)
	egg("Lips", h * CF(0, -0.46, -0.58), V(0.3, 0.1, 0.12), C.lip, { shadow = false })
	egg("Nose", h * CF(0, -0.14, -0.66), V(0.13, 0.32, 0.16), C.skin)
	for _, x in { -1, 1 } do
		-- (The mask: two small wings meeting on the bridge of her nose.)
		egg("Mask", h * CF(x * 0.33, 0.2, -0.56) * A(0, x * -0.42, x * 0.5), V(0.74, 0.42, 0.16), C.trim, GOLD)
		egg("Mask", h * CF(x * 0.42, 0.42, -0.52) * A(0, x * -0.5, x * 0.95), V(0.62, 0.26, 0.14), C.trim, GOLD)
		egg("Mask", h * CF(x * 0.34, -0.02, -0.57) * A(0, x * -0.42, x * -0.5), V(0.4, 0.2, 0.13), C.trim, GOLD)
		egg("Eye", h * CF(x * 0.31, 0.15, -0.65) * A(0, x * -0.42, x * 0.34), V(0.4, 0.21, 0.12), rgb(16, 8, 30), { shadow = false })
		egg("Iris", h * CF(x * 0.31, 0.15, -0.7) * A(0, x * -0.42, x * 0.34), V(0.28, 0.12, 0.1), C.glow, LIT, rgb(255, 240, 190), true)
	end
	egg("Hair", h * CF(0, 0.3, 0.24), V(1.5, 1.5, 1.34), C.hair)
	for _, x in { -1, 1 } do
		egg("Hair", h * CF(x * 0.6, 0.02, -0.12) * A(0, 0, x * 0.1), V(0.34, 1.55, 0.62), C.hair)
		bone("Lock", V(x * 0.66, 8.9, -0.2), V(x * 0.86, 7.6, -0.42), 0.26, C.hair)
		bone("Lock", V(x * 0.86, 7.7, -0.42), V(x * 0.74, 6.6, -0.62), 0.19, C.hair, nil, C.streak, true)
	end
	-- The crown: tall thin points, the tallest in the middle.
	for _, p in Kit.ring(m, "Crown", 1.34, 0.12, 0.2, h * CF(0, 0.78, 0.04) * A(math.rad(-8), 0, 0), { C.trim }, 12, GOLD) do
		add(p)
	end
	for k = -3, 3 do
		local turn = h * CF(0, 0.8, 0.04) * A(math.rad(-8), 0, 0) * A(0, -k * 0.5, 0) * CF(0, 0, -0.66)
		local tall = 1.4 - math.abs(k) * 0.26
		egg("Point", turn * A(math.rad(6), 0, 0) * CF(0, tall / 2, 0), V(0.17, tall, 0.15), C.trim, GOLD)
		egg("Gem", turn * A(math.rad(6), 0, 0) * CF(0, tall + 0.02, 0), V(0.2, 0.24, 0.2), if k % 2 == 0 then C.glow else rgb(190, 130, 255), LIT)
	end
	egg("Jewel", h * CF(0, 0.72, -0.66), V(0.28, 0.36, 0.18), C.glow, LIT)

	-- Feelers, from the brow: long, curving out and forward, lit at the ends.
	for _, x in { -1, 1 } do
		joint(if x < 0 then "feelL" else "feelR", CF(x * 0.34, 10.05, -0.35))
		local last = V(x * 0.34, 10.05, -0.35)
		for k = 1, 8 do
			local t = k / 8
			local to = V(x * (0.34 + t * 1.7 + math.sin(t * 3) * 0.2), 10.05 + math.sin(t * 2.1) * 1.95, -0.35 - t * t * 1.1)
			bone("Feeler", last, to, 0.17 - t * 0.07, if k >= 6 then C.streak else C.hair, if k >= 6 then LIT else CLOTH)
			last = to
		end
		egg("Lamp", CFrame.new(last), V(0.38, 0.46, 0.38), C.glow, LIT, rgb(255, 240, 190), true)
	end

	-- The rest of her hair, down her back.
	joint("hair", CF(0, 9.2, 0.6))
	for k = -2, 2 do
		local x = k * 0.32
		local p = { V(x, 9.4, 0.6), V(x * 1.5, 7.9, 1.05), V(x * 2.1, 6.3, 1.25), V(x * 2.3, 4.9, 1.1) }
		for n = 1, 3 do
			local lit = k % 2 ~= 0 and n == 3
			bone("Hair", p[n], p[n + 1], 0.62 - n * 0.1, if lit then C.streak else C.hair, if lit then LIT else CLOTH)
		end
	end

	-- Wings: two each side, so they can beat one after the other.
	local risen = Wings.Risen
	local plain = Wings.Vespera
	for _, x in { -1, 1 } do
		local side = if x < 0 then "L" else "R"
		local at = CFrame.new(x * Monarch.WING.X, Monarch.WING.Y, Monarch.WING.Z)
		local up, low = Wings.side(m, at, x, Monarch.SPAN, plain, 3)
		for n, half in { up, low } do
			joint((if n == 1 then "wing" else "tail") .. side, at)
			for _, p in half.parts do
				local to = if p.Name == "Cell" then (if p.Color.R > 0.4 then risen.near else risen.far) elseif p.Name == "Vein" then risen.edge elseif p.Name == "Spot" then risen.spot else nil
				add(p, to, p.Name == "Spot" or (p.Name == "Cell" and to == risen.far))
			end
		end
	end
	if parent then
		m.Parent = parent
	end
	return { model = m, root = root, joints = joints, after = after, heart = heart }
end

-- One of her moths: `at` is where it flies.
function Monarch.moth(parent: Instance?): Built
	local m = Kit.model(nil, "Moth")
	local root = Kit.block(m, "Root", V(1, 1, 1), CF(0, 0, 0), C.glow, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local joints: { [string]: Joint } = {}
	local body: { BasePart } = {}
	table.insert(body, Kit.egg(m, "Body", V(0.9, 0.9, 2.1), CF(0, 0, 0.1), rgb(58, 44, 92), CLOTH))
	table.insert(body, Kit.egg(m, "Ruff", V(1.15, 1.1, 0.8), CF(0, 0.05, -0.62), rgb(188, 172, 220), { shadow = false }))
	table.insert(body, Kit.egg(m, "Head", V(0.8, 0.76, 0.74), CF(0, 0.12, -1.08), rgb(44, 32, 74), CLOTH))
	for _, x in { -1, 1 } do
		table.insert(body, Kit.egg(m, "Eye", V(0.27, 0.32, 0.2), CF(x * 0.2, 0.2, -1.38), rgb(255, 128, 196), LIT))
		table.insert(body, Kit.egg(m, "Feeler", V(0.1, 0.1, 0.95), CF(x * 0.34, 0.66, -1.44) * A(0.7, x * -0.4, 0), rgb(188, 172, 220), { shadow = false }))
	end
	joints.body = { base = CF(), parts = body }
	for _, x in { -1, 1 } do
		-- (Laid flat, out to the sides.)
		local at = CF(x * 0.25, 0.2, -0.2)
		local up, low = Wings.side(m, at * A(math.rad(-90), 0, 0) * A(0, 0, x * -0.35), x, 2.7, { edge = rgb(30, 22, 54), near = rgb(96, 74, 150), far = rgb(158, 136, 204), spot = rgb(255, 150, 206), eye = rgb(255, 190, 226) }, 1)
		local parts: { BasePart } = {}
		for _, half in { up, low } do
			for _, p in half.parts do
				table.insert(parts, p)
			end
		end
		joints[if x < 0 then "wingL" else "wingR"] = { base = at, parts = parts }
	end
	if parent then
		m.Parent = parent
	end
	return { model = m, root = root, joints = joints, after = {}, heart = root }
end

-- As she looks once she has changed (or back again).
function Monarch.rise(built: Built)
	for _, a in built.after do
		a.part.Color = a.colour
		if a.lit then
			a.part.Material = NEON
		end
	end
end

return Monarch
