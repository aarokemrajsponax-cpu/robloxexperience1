--!strict
-- What a pet is drawn with (Models/Pet and its neighbours): joints, and round shapes hung from them. Every
-- shape goes on the joint named last, so whatever moves together is drawn together; and a joint has its own
-- size, so the same face fits a hamster and a moose.

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Pets = require(script.Parent.Parent.Pets)
local Wings = require(script.Parent.Wings)

local PetPen = {}

export type Limb = { part: BasePart, offset: CFrame } -- offset from its joint
export type Joint = { base: CFrame, limbs: { Limb }, size: number } -- base: where the joint is, from the pet's middle
type Shape = (name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, colour: Color3, look: Kit.Look?, turn: CFrame?) -> BasePart
export type Pen = {
	pet: Pets.Pet,
	look: Pets.Look,
	show: number, -- how much of a fuss is made of it, 0 to 4
	finish: string?,
	mutation: string?,
	joints: { [string]: Joint },
	gait: string, -- how it gets about (client/Views/PetView)
	fur: Color3,
	dark: Color3, -- the fur in shade
	mark: Color3,
	lit: Color3, -- its light
	deep: (Color3) -> Color3,
	joint: (name: string, base: CFrame, size: number?) -> (),
	on: (name: string) -> (), -- back to a joint already made
	egg: Shape,
	block: Shape,
	bone: (name: string, a: Vector3, b: Vector3, thick: number, colour: Color3, look: Kit.Look?) -> BasePart,
	chain: (name: string, points: { Vector3 }, thick: number, thin: number, from: Color3, to: Color3?, look: Kit.Look?) -> (),
	skin: (name: string, a: Vector3, b: Vector3, c: Vector3, colour: Color3, look: Kit.Look?) -> (),
	stone: (name: string, x: number, y: number, z: number, across: number, colour: Color3, look: Kit.Look?) -> (),
	jewel: (x: number, y: number, z: number, across: number, colour: Color3, turn: CFrame?) -> (),
	hoop: (name: string, across: number, thick: number, at: CFrame, colour: Color3, bars: number, look: Kit.Look?) -> (),
	disc: (name: string, across: number, high: number, at: CFrame, colour: Color3, look: Kit.Look?) -> BasePart,
	wing: (side: number, span: number, colours: Wings.Colours, detail: number) -> (), -- a butterfly's
}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Neon = Enum.Material.Neon
PetPen.LIT = { material = Neon, shadow = false } :: Kit.Look
PetPen.METAL = { shine = 0.15, shadow = false } :: Kit.Look
PetPen.SOFT = { shadow = false } :: Kit.Look
-- (Ice shines; it doesn't glow. A whole dragon's back of light would only be a white blur.)
PetPen.ICE = { shine = 0.22, fade = 0.12, shadow = false } :: Kit.Look

-- How light a colour looks, 0 to 1.
local function light(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end
PetPen.light = light
local function between(stops: { Color3 }, at: number): Color3
	local x = math.clamp(at, 0, 1) * (#stops - 1)
	local k = math.min(#stops - 1, math.floor(x) + 1)
	return stops[k]:Lerp(stops[k + 1], x - (k - 1))
end
local rgb = Color3.fromRGB
-- What each finish turns a colour into: the same light and shade, in one metal or one night sky.
local TONES: { [string]: { plain: { Color3 }, lit: Color3, shine: number } } = {
	Gold = { plain = { rgb(112, 62, 8), rgb(196, 124, 16), rgb(246, 182, 38), rgb(255, 222, 122) }, lit = rgb(255, 234, 164), shine = 0.28 },
	Starlit = { plain = { rgb(16, 18, 44), rgb(34, 40, 92), rgb(66, 80, 156), rgb(150, 170, 232) }, lit = rgb(206, 226, 255), shine = 0.08 },
}
PetPen.TONES = TONES
-- And what each mutation does, over the top of that: the same, but only so far (`much`).
local MUTATED: { [string]: { plain: { Color3 }, lit: Color3, shine: number, much: number } } = {
	Shocked = { plain = { rgb(12, 14, 40), rgb(26, 30, 88), rgb(50, 58, 146), rgb(140, 152, 236) }, lit = rgb(255, 226, 64), shine = 0, much = 0.88 },
	Frozen = { plain = { rgb(18, 62, 140), rgb(42, 118, 212), rgb(96, 178, 246), rgb(196, 234, 255) }, lit = rgb(170, 230, 255), shine = 0.14, much = 0.88 },
	Molten = { plain = { rgb(12, 7, 10), rgb(26, 14, 18), rgb(46, 24, 26), rgb(96, 44, 34) }, lit = rgb(255, 128, 30), shine = 0, much = 0.93 },
	Cosmic = { plain = { rgb(20, 8, 46), rgb(56, 22, 108), rgb(112, 52, 184), rgb(212, 158, 255) }, lit = rgb(255, 160, 242), shine = 0.05, much = 0.82 },
	Alien = { plain = { rgb(8, 42, 48), rgb(18, 88, 84), rgb(52, 156, 122), rgb(176, 244, 190) }, lit = rgb(142, 240, 116), shine = 0.06, much = 0.8 },
	Bubbly = { plain = { rgb(8, 62, 92), rgb(18, 124, 150), rgb(66, 196, 206), rgb(206, 248, 246) }, lit = rgb(170, 246, 250), shine = 0.12, much = 0.84 },
	Candied = { plain = { rgb(136, 34, 84), rgb(228, 82, 140), rgb(255, 142, 184), rgb(255, 226, 238) }, lit = rgb(255, 214, 228), shine = 0.1, much = 0.86 },
	Blooming = { plain = { rgb(204, 128, 146), rgb(255, 192, 194), rgb(255, 228, 220), rgb(255, 252, 246) }, lit = rgb(255, 176, 200), shine = 0, much = 0.8 },
	Haunted = { plain = { rgb(66, 58, 104), rgb(146, 138, 186), rgb(212, 210, 236), rgb(250, 250, 255) }, lit = rgb(255, 160, 72), shine = 0, much = 0.86 },
}
PetPen.MUTATED = MUTATED
-- (These keep their own colour in any finish.)
local KEEP = { Eye = true, Glint = true, Pupil = true, Star = true, Bolt = true, Ice = true, Crack = true, Flame = true, Orbit = true, World = true, Trim = true }

-- `whole`: how big the pet is, against what it's drawn at.
function PetPen.new(m: Model, at: CFrame, pet: Pets.Pet, coat: string?, whole: number): Pen
	local L = pet.look
	local finish, mutation = Pets.split(coat)
	local change = if mutation then MUTATED[mutation] else nil
	local tone = if finish then TONES[finish] else nil
	local about = Palette.Rarity[pet.rarity]
	local dark = Palette.shade(L.fur, -0.22)
	local P = { pet = pet, look = L, show = Pets.show(pet.id, finish), finish = finish, mutation = mutation, joints = {}, gait = "waddle", fur = L.fur, dark = dark, mark = L.mark or dark, lit = if change then change.lit elseif tone then tone.lit else L.accent } :: Pen
	local current: Joint
	local size = whole
	function P.joint(name, base, s)
		size = whole * (s or 1)
		current = { base = base - base.Position * (1 - whole), limbs = {}, size = size }
		P.joints[name] = current
	end
	function P.on(name)
		current = P.joints[name]
		size = current.size
	end
	local function add(p: BasePart): BasePart
		if tone and not KEEP[p.Name] then
			-- (What was lit stays lit; the rest keeps its own light and shade.)
			if p.Material == Neon then
				p.Color = tone.lit
			else
				p.Color = between(tone.plain, light(p.Color) ^ 0.8)
				p.Reflectance = math.max(p.Reflectance, tone.shine)
			end
		end
		if change and not KEEP[p.Name] then
			if p.Material == Neon then
				p.Color = change.lit
			else
				p.Color = p.Color:Lerp(between(change.plain, light(p.Color) ^ 0.8), change.much)
				p.Reflectance = math.max(p.Reflectance, change.shine)
			end
		end
		table.insert(current.limbs, { part = p, offset = (at * current.base):Inverse() * p.CFrame })
		return p
	end
	-- (Roblox makes nothing thinner than a twentieth of a stud.)
	local function sized(x: number, y: number, z: number): Vector3
		return V(math.max(0.05, x * size), math.max(0.05, y * size), math.max(0.05, z * size))
	end
	local function spot(x: number, y: number, z: number, turn: CFrame?): CFrame
		return at * current.base * CF(x * size, y * size, z * size) * (turn or CF())
	end
	function P.egg(name, x, y, z, sx, sy, sz, colour, look, turn)
		return add(Kit.egg(m, name, sized(sx, sy, sz), spot(x, y, z, turn), colour, look))
	end
	function P.block(name, x, y, z, sx, sy, sz, colour, look, turn)
		return add(Kit.block(m, name, sized(sx, sy, sz), spot(x, y, z, turn), colour, look))
	end
	-- A long thin piece from one point to another, both from the joint.
	function P.bone(name, a, b, thick, colour, look)
		local middle, way = (a + b) / 2, b - a
		local up = if math.abs(way.Unit.Y) > 0.95 then V(0, 0, 1) else V(0, 1, 0)
		return P.egg(name, middle.X, middle.Y, middle.Z, thick, thick, way.Magnitude * 1.4, colour, look, CFrame.lookAt(Vector3.zero, way, up))
	end
	-- A neck, a tail, an arm: one bone after another through `points`, running from thick to thin.
	function P.chain(name, points, thick, thin, from, to, look)
		local n = #points - 1
		for k = 1, n do
			local t = if n > 1 then (k - 1) / (n - 1) else 0
			P.bone(name, points[k], points[k + 1], thick + (thin - thick) * t, from:Lerp(to or from, t), look)
		end
	end
	function P.skin(name, a, b, c, colour, look)
		local o = at * current.base
		for _, p in Kit.triangle(m, name, o * (a * size), o * (b * size), o * (c * size), 0.09, colour, look or PetPen.SOFT) do
			add(p)
		end
	end
	-- A cut stone, corner up.
	function P.stone(name, x, y, z, across, colour, look)
		P.block(name, x, y, z, across, across, across * 0.5, colour, look or PetPen.LIT, A(0, 0, math.rad(45)))
	end
	-- A smooth stone in a gold setting, facing the way the joint does.
	function P.jewel(x, y, z, across, colour, turn)
		local cf = CF(x, y, z) * (turn or CF())
		local function piece(name: string, dx: number, dy: number, dz: number, sx: number, sy: number, sz: number, c: Color3, look: Kit.Look)
			local p = cf * CF(dx, dy, dz)
			P.egg(name, p.X, p.Y, p.Z, sx, sy, sz, c, look, cf.Rotation)
		end
		piece("Setting", 0, 0, 0, across * 1.45, across * 1.6, across * 0.6, Palette.Gold, PetPen.METAL)
		piece("Gem", 0, 0, -across * 0.14, across, across * 1.15, across * 0.8, colour, { shine = 0.3, shadow = false })
		piece("Glint", across * 0.17, across * 0.24, -across * 0.48, across * 0.28, across * 0.34, 0.09, Palette.White, PetPen.LIT)
	end
	-- A ring of bars, lying round the Y axis of `turn`.
	function P.hoop(name, across, thick, turn, colour, bars, look)
		for _, p in Kit.ring(m, name, across * size, math.max(0.05, thick * size), math.max(0.05, thick * size), spot(turn.X, turn.Y, turn.Z, turn.Rotation), { colour }, bars, look or PetPen.METAL) do
			add(p)
		end
	end
	function P.disc(name, across, high, turn, colour, look)
		return add(Kit.cylinder(m, name, across * size, math.max(0.05, high * size), spot(turn.X, turn.Y, turn.Z, turn.Rotation), colour, look))
	end
	function P.wing(side, span, colours, detail)
		local up, low = Wings.side(m, at * current.base, side, span * size, colours, detail)
		for _, h in { up, low } do
			for _, p in h.parts do
				add(p)
			end
		end
	end
	-- (A stone's own deep colour: the light ones are for what glows.)
	function P.deep(c)
		return c:Lerp(about.main, 0.4)
	end
	return P
end

return PetPen
