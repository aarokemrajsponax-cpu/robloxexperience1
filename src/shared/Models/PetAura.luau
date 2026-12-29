--!strict
-- What's round a fine pet: something on the ground under it, a few small things going round it, and for some
-- of the finest something standing behind. It suits the pet (ice for the ice dragon, tide for the turtle),
-- and it's always the same few shapes in the pet's own light, so none of them turns into a firework.
--
-- "ring" lies on the ground and turns slowly; "aura" stands up from it; "orbit" goes round; "halo" is behind
-- and turns, "rays" are behind and don't. (client/Views/PetView moves them, and leaves "aura" and "orbit"
-- off the pets at the back.)

local Palette = require(script.Parent.Parent.Palette)
local PetPen = require(script.Parent.PetPen)

local PetAura = {}

type Pen = PetPen.Pen
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos = math.rad, math.sin, math.cos
local shade = Palette.shade
local Neon = Enum.Material.Neon
local LIT, METAL, SOFT = PetPen.LIT, PetPen.METAL, PetPen.SOFT
local TAU = math.pi * 2

-- (`light`: if it isn't the pet's own.)
type Suits = { on: string, round: string, behind: string?, light: Color3? }
local SUITS: { [string]: Suits } = {
	panther = { on = "ring", round = "ember" },
	stag = { on = "ring", round = "mote" },
	lynx = { on = "curtain", round = "star" },
	kitsune = { on = "ring", round = "wisp" },
	griffin = { on = "ring", round = "feather" },
	lion = { on = "sun", round = "star" },
	tiger = { on = "ring", round = "leaf" },
	pegasus = { on = "cloud", round = "star" },
	dragon = { on = "flames", round = "ember" },
	phoenix = { on = "dawn", round = "feather" },
	glacier = { on = "ice", round = "snow" },
	qilin = { on = "cloud", round = "jade" },
	unicorn = { on = "moon", round = "star" },
	eclipse = { on = "ring", round = "ember", behind = "corona" },
	whale = { on = "water", round = "drop", behind = "planet" },
	nova = { on = "swirl", round = "star", behind = "nova" },
	raven = { on = "ink", round = "feather" },
	kraken = { on = "ink", round = "drop" },
	manta = { on = "water", round = "fish" },
	jelly = { on = "water", round = "bubble" },
	lamb = { on = "cloud", round = "star" },
	swan = { on = "water", round = "star", behind = "dawn" },
	duskmoth = { on = "ring", round = "moth" },
	lunamoth = { on = "ring", round = "moth" },
	monarch = { on = "ring", round = "moth" },
	peacock = { on = "ring", round = "star" },
	leopard = { on = "ring", round = "snow" },
	lovebird = { on = "ring", round = "heart" },
	hare = { on = "ring", round = "leaf" },
	fawn = { on = "petals", round = "petal" },
	ram = { on = "ring", round = "bolt" },
	turtle = { on = "water", round = "bubble", light = Color3.fromRGB(130, 232, 226) },
	toucan = { on = "sun", round = "leaf" },
	wolf = { on = "ring", round = "star" },
	squirrel = { on = "ring", round = "leaf" },
	bat = { on = "ring", round = "moth" },
	moose = { on = "ring", round = "leaf" },
	reindeer = { on = "ring", round = "snow" },
}

-- The small things, each round its own middle, `s` across.
type Draw = (piece: (name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, look: any, turn: CFrame?) -> (), s: number, c: Color3, P: Pen) -> ()
local SMALL: { [string]: Draw } = {
	star = function(piece, s, c)
		local thin = math.max(0.09, s * 0.17)
		piece("Spark", 0, 0, 0, thin, s, thin, c, LIT)
		piece("Spark", 0, 0, 0, s * 0.66, thin, thin, c, LIT)
	end,
	ember = function(piece, s, c)
		piece("Ember", 0, 0, 0, s * 0.36, s * 0.7, s * 0.36, c, LIT)
	end,
	mote = function(piece, s, c)
		piece("Mote", 0, 0, 0, s * 0.3, s * 0.3, s * 0.3, shade(c, 0.5), LIT)
		piece("Mote", 0, 0, 0, s * 0.7, s * 0.7, s * 0.7, c, { material = Neon, fade = 0.7, shadow = false })
	end,
	wisp = function(piece, s, c)
		piece("Wisp", 0, 0, 0, s * 0.62, s * 1.1, s * 0.62, c, { material = Neon, fade = 0.3, shadow = false })
		piece("Wisp", 0, -s * 0.14, 0, s * 0.34, s * 0.56, s * 0.66, Palette.White, LIT)
		piece("Wisp", s * 0.12, s * 0.6, 0, s * 0.24, s * 0.5, s * 0.24, c, LIT, A(0, 0, -0.5))
	end,
	feather = function(piece, s, c, P)
		local wing = P.look.wings or { P.fur, P.look.belly }
		local turn = A(0, 0, 0.6)
		piece("Feather", 0, 0, 0, s * 0.4, s * 1.4, s * 0.12, wing[1], METAL, turn)
		piece("Quill", 0, 0, 0, s * 0.12, s * 1.5, s * 0.16, c, LIT, turn)
	end,
	leaf = function(piece, s, c, P)
		local green = P.pet.id == "tiger" or P.pet.id == "hare" or P.pet.id == "toucan"
		local colour = if green then Color3.fromRGB(60, 170, 92) else c
		piece("Leaf", 0, 0, 0, s * 0.44, s * 1.1, s * 0.12, colour, SOFT, A(0.3, 0, 0.7))
		piece("Leaf", 0, 0, 0, s * 0.09, s * 1.2, s * 0.16, shade(colour, -0.2), SOFT, A(0.3, 0, 0.7))
	end,
	petal = function(piece, s, c)
		piece("Petal", 0, 0, 0, s * 0.6, s * 0.86, s * 0.12, c, SOFT, A(0.5, 0, 0.6))
	end,
	snow = function(piece, s, c)
		for k = 0, 2 do
			piece("Snow", 0, 0, 0, s * 0.13, s * 0.96, s * 0.13, shade(c, 0.4), LIT, A(0, 0, k * math.pi / 3))
		end
	end,
	heart = function(piece, s, c)
		for side = -1, 1, 2 do
			piece("Heart", side * s * 0.15, 0, 0, s * 0.42, s * 0.74, s * 0.24, c, LIT, A(0, 0, side * -0.6))
		end
	end,
	bubble = function(piece, s, c)
		piece("Bubble", 0, 0, 0, s * 0.6, s * 0.6, s * 0.6, c, { fade = 0.55, shine = 0.2, shadow = false })
		piece("Glint", -s * 0.12, s * 0.14, -s * 0.2, s * 0.14, s * 0.14, s * 0.1, Palette.White, LIT)
	end,
	drop = function(piece, s, c)
		piece("Drop", 0, 0, 0, s * 0.4, s * 0.44, s * 0.4, c, LIT)
		piece("Drop", 0, s * 0.24, 0, s * 0.18, s * 0.5, s * 0.18, c, LIT)
	end,
	bolt = function(piece, s, c)
		piece("Bolt", s * 0.1, s * 0.26, 0, s * 0.2, s * 0.66, s * 0.14, c, LIT, A(0, 0, -0.4))
		piece("Bolt", -s * 0.1, -s * 0.26, 0, s * 0.2, s * 0.66, s * 0.14, c, LIT, A(0, 0, -0.4))
	end,
	jade = function(piece, s, c, P)
		-- (A coin of jade with gold in the middle of it.)
		piece("Jade", 0, 0, 0, s * 0.8, s * 0.8, s * 0.18, P.deep(Color3.fromRGB(70, 220, 160)):Lerp(Color3.fromRGB(70, 220, 160), 0.8), METAL)
		piece("Jade", 0, 0, 0, s * 0.3, s * 0.3, s * 0.24, c, LIT)
	end,
	moth = function(piece, s, c, P)
		piece("Moth", 0, 0, 0, s * 0.12, s * 0.5, s * 0.12, P.dark, SOFT)
		for side = -1, 1, 2 do
			piece("Moth", side * s * 0.28, s * 0.08, 0, s * 0.52, s * 0.66, s * 0.08, c, LIT, A(0, side * 0.5, side * -0.6))
		end
	end,
	fish = function(piece, s, c)
		piece("Fish", 0, 0, 0, s * 0.9, s * 0.4, s * 0.24, shade(c, 0.3), LIT)
		piece("Fish", s * 0.5, 0, 0, s * 0.2, s * 0.44, s * 0.1, c, LIT)
	end,
}

-- What's under it. Each is given the light, and the colour of its kind.
local GROUND: { [string]: (P: Pen, lit: Color3, main: Color3) -> () } = {}
local function pool(P: Pen, colour: Color3, fade: number)
	P.disc("Pool", 4.2, 0.08, CF(), colour, { material = Neon, fade = fade, shadow = false })
end
local function ring(P: Pen, across: number, colour: Color3)
	P.hoop("Ring", across, 0.08, CF(), colour, 16, LIT)
end
function GROUND.ring(P, lit)
	pool(P, lit, 0.86)
	ring(P, 4.2, lit)
	if P.show >= 2 then
		for k = 0, 3 do
			local a = k / 4 * TAU
			P.stone("Point", sin(a) * 2.1, 0.02, cos(a) * 2.1, 0.2, Palette.Gold, METAL)
		end
	end
end
function GROUND.water(P, lit)
	-- (Three ripples, going out.)
	pool(P, lit, 0.8)
	ring(P, 4.2, lit)
	P.hoop("Ring", 3.1, 0.06, CF(0, 0.03, 0), shade(lit, 0.4), 12, LIT)
end
function GROUND.ink(P, lit)
	-- (Black, and lit from under its own edge.)
	P.disc("Pool", 4.2, 0.1, CF(), Color3.fromRGB(20, 14, 34), { shine = 0.25, shadow = false })
	ring(P, 4.24, lit)
end
function GROUND.sun(P, lit)
	pool(P, lit, 0.8)
	for k = 0, 11 do
		local a = k / 12 * TAU
		local long = if k % 2 == 0 then 0.96 else 0.6
		P.egg("Ray", sin(a) * (1.36 + long / 2), 0.02, cos(a) * (1.36 + long / 2), 0.26, 0.1, long, if k % 2 == 0 then lit else Palette.Gold, if k % 2 == 0 then LIT else METAL, A(0, a, 0))
	end
end
function GROUND.cloud(P, lit)
	pool(P, lit, 0.86)
	local c = P.look.cloud or P.look.wool or Palette.White
	for k = 0, 9 do
		local a = k / 10 * TAU
		local s = 0.9 + (k % 3) * 0.22
		P.egg("Cloud", sin(a) * 1.78, 0.1, cos(a) * 1.78, s, 0.5 + (k % 2) * 0.16, s, c:Lerp(Palette.White, (k % 2) * 0.5), { fade = 0.1, shadow = false })
	end
end
function GROUND.petals(P, lit)
	pool(P, lit, 0.84)
	for k = 0, 9 do
		local a = k / 10 * TAU
		P.egg("Petal", sin(a) * 1.84, 0.05, cos(a) * 1.84, 0.62, 0.1, 0.86, if k % 2 == 0 then lit else shade(lit, 0.45), SOFT, A(0, a + 0.5, 0))
	end
end
function GROUND.swirl(P, lit, main)
	-- (Two arms of a galaxy.)
	pool(P, main, 0.8)
	for arm = 0, 1 do
		for k = 0, 6 do
			local a = arm * math.pi + k * 0.5
			local far = 0.9 + k * 0.2
			local s = 0.86 - k * 0.09
			P.egg("Swirl", sin(a) * far, 0.03, cos(a) * far, s * 1.5, 0.08, s * 0.6, lit:Lerp(Palette.White, k / 9), { material = Neon, fade = k * 0.07, shadow = false }, A(0, a - 0.3, 0))
		end
	end
end
function GROUND.moon(P, lit)
	-- (A crescent, lying down for it to walk on.)
	pool(P, lit, 0.82)
	for k = 0, 10 do
		-- (Fat in the middle, and down to nothing at the horns.)
		local t = k / 10
		local a = rad(20 + t * 250)
		local wide = 0.12 + sin(t * math.pi) * 0.8
		local far = 2.1 - wide / 2
		P.egg("Moon", sin(a) * far, 0.04, cos(a) * far, 1.06, 0.12, wide, shade(lit, 0.5), LIT, A(0, a, 0))
	end
end
function GROUND.curtain(P, lit)
	-- (The northern lights, a little one, standing round its back.)
	pool(P, lit, 0.86)
	ring(P, 4.2, lit)
	P.joint("aura", P.joints.ring.base, P.joints.ring.size)
	for k = 0, 8 do
		local a = rad(k * 40)
		local tall = 1.3 + sin(k * 2.2) * 0.4
		P.egg("Aurora", sin(a) * 1.96, tall * 0.4, cos(a) * 1.96, 0.8, tall, 0.1, lit:Lerp(Color3.fromRGB(120, 130, 255), (k % 3) * 0.3), { material = Neon, fade = 0.72, shadow = false }, A(0, a + 0.4, 0))
	end
end
-- (Tongues of light, standing up from the ground and licking at the air.)
local function tongues(P: Pen, count: number, tall: number, lean: number, outer: Color3, inner: Color3)
	for k = 0, count - 1 do
		local a = k / count * TAU
		local high = tall * (1 + sin(k * 2.7) * 0.32)
		local cf = A(0, a, 0) * CF(0, high * 0.42, 1.94) * A(rad(-10), 0, lean + sin(k * 1.9) * 0.14)
		P.egg("Aura", cf.X, cf.Y, cf.Z, 0.62, high, 0.24, outer, { material = Neon, fade = 0.5, shadow = false }, cf.Rotation)
		cf = cf * CF(0, high * -0.14, 0)
		P.egg("Aura", cf.X, cf.Y, cf.Z, 0.3, high * 0.6, 0.3, inner, { material = Neon, fade = 0.2, shadow = false }, cf.Rotation)
	end
end
function GROUND.flames(P, lit, main)
	pool(P, lit, 0.8)
	ring(P, 4.2, lit)
	P.joint("aura", P.joints.ring.base, P.joints.ring.size)
	tongues(P, 10, 1.3, 0, main:Lerp(lit, 0.5), Palette.Orange:Lerp(Palette.Yellow, 0.4))
end
function GROUND.dawn(P, lit)
	-- (Slow fire, all leaning one way, gold inside rose.)
	pool(P, lit, 0.78)
	ring(P, 4.2, Palette.Gold)
	P.joint("aura", P.joints.ring.base, P.joints.ring.size)
	tongues(P, 9, 1.5, 0.5, Color3.fromRGB(255, 128, 104), lit)
end
function GROUND.ice(P, lit)
	pool(P, shade(lit, 0.4), 0.7)
	ring(P, 4.2, shade(lit, 0.4))
	P.joint("aura", P.joints.ring.base, P.joints.ring.size)
	for k = 0, 8 do
		local a = k / 9 * TAU + 0.2
		local tall = 0.8 + (k % 3) * 0.34
		local cf = A(0, a, 0) * CF(0, tall * 0.4, 1.96) * A(rad(16), 0, sin(k * 2.1) * 0.24)
		P.block("Shard", cf.X, cf.Y, cf.Z, 0.3, tall, 0.3, if k % 2 == 0 then lit else shade(lit, 0.45), PetPen.ICE, cf.Rotation * A(0, rad(45), 0))
	end
end

-- What's behind it.
local BEHIND: { [string]: (P: Pen, lit: Color3, main: Color3) -> () } = {}
function BEHIND.corona(P, lit)
	-- (The sun with the moon in front of it.)
	P.joint("halo", CF(0, 2.6, 1.0) * A(rad(84), 0, 0))
	P.disc("Moon", 4.3, 0.1, CF(), Color3.fromRGB(20, 20, 40), SOFT)
	P.hoop("Halo", 4.36, 0.13, CF(), shade(lit, 0.3), 22, LIT)
	for k = 0, 11 do
		local a = k / 12 * TAU
		local long = if k % 3 == 0 then 1.4 else 0.8
		P.egg("Ray", sin(a) * (2.0 + long / 2), 0, cos(a) * (2.0 + long / 2), 0.2, 0.1, long, lit, LIT, A(0, a, 0))
	end
end
function BEHIND.nova(P, lit)
	-- (A star going off.)
	P.joint("halo", CF(0, 2.5, 1.7) * A(rad(84), 0, 0))
	for k = 0, 7 do
		local a = k / 8 * TAU
		local long = if k % 2 == 0 then 3.0 else 1.7
		P.egg("Ray", sin(a) * long / 2, 0, cos(a) * long / 2, if k % 2 == 0 then 0.3 else 0.2, 0.12, long, if k % 2 == 0 then lit else Palette.White, LIT, A(0, a, 0))
	end
	P.hoop("Halo", 3.6, 0.07, CF(), lit, 18, LIT)
end
function BEHIND.planet(P, lit)
	-- (Its own ring, like Saturn's, with a few moons on it.)
	-- (Low in front, so it never crosses the eyes.)
	P.joint("halo", CF(0, 1.3, 0.2) * A(rad(-16), 0, rad(-7)))
	P.hoop("Halo", 5.2, 0.08, CF(), shade(lit, 0.4), 20, LIT)
	for k, s in { 0.4, 0.26, 0.32 } do
		local a = k * 2.2
		P.egg("Planet", sin(a) * 2.6, 0, cos(a) * 2.6, s, s, s, if k == 1 then Palette.Gold else shade(lit, 0.2), if k == 1 then METAL else LIT)
	end
end
function BEHIND.dawn(P, lit)
	-- (The first rays, fanning up behind it before the sun itself is out.)
	P.joint("rays", CF(0, 1.5, 1.9))
	for k = 0, 8 do
		local a = rad(26 + k * 16)
		local long = if k % 2 == 0 then 2.3 else 1.4
		P.egg("Ray", cos(a) * (1.7 + long / 2), sin(a) * (1.7 + long / 2), 0, long, if k % 2 == 0 then 0.2 else 0.13, 0.08, if k % 2 == 0 then lit else Palette.Gold, { material = if k % 2 == 0 then Neon else nil, fade = 0.15, shadow = false }, A(0, 0, a))
	end
end

-- (Starlit: stars on whatever it's made of, wherever there's room for them.)
local WHERE = { Body = true, Head = true, Dome = true, Bell = true, Shell = true, Well = true, Leg = true }
local STARS = { V(0.6, 0.72, -0.35), V(-0.72, 0.62, -0.3), V(0.95, 0.1, -0.3), V(-0.95, 0.24, 0.16), V(0.2, 0.96, 0.2), V(0.78, 0.4, 0.48), V(-0.5, 0.74, 0.44) }
local function starry(P: Pen)
	local names = {}
	for name in P.joints do
		table.insert(names, name)
	end
	for _, name in names do
		P.on(name)
		local seen = {}
		for _, limb in P.joints[name].limbs do
			local s = limb.part.Size
			if WHERE[limb.part.Name] and s.X > 0.9 then
				table.insert(seen, { size = s, at = limb.offset, head = limb.part.Name == "Head" })
			end
		end
		for n, b in seen do
			for k, way in STARS do
				if b.head or (k + n) % 2 == 0 then
					local out = way.Unit
					local cf = b.at * CF(out.X * b.size.X / 2, out.Y * b.size.Y / 2, out.Z * b.size.Z / 2)
					local size = P.joints[name].size
					local face = CFrame.lookAt(Vector3.zero, cf.Position - b.at.Position)
					local wide = if k % 3 == 0 then 0.2 else 0.13
					P.block("Star", cf.X / size, cf.Y / size, cf.Z / size, wide, wide, 0.06, Palette.White, LIT, face * A(0, 0, rad(45)))
				end
			end
		end
	end
end

function PetAura.build(P: Pen, whole: number)
	if P.finish == "Starlit" then
		starry(P)
	end
	if P.show < 1 and not P.finish then
		return
	end
	local about = Palette.Rarity[P.pet.rarity]
	local suits: Suits = SUITS[P.pet.id] or { on = "ring", round = "star" }
	local lit = if P.finish or P.mutation then P.lit else suits.light or P.lit
	local main = if P.finish or P.mutation then P.lit else about.main
	-- (The same size round every pet, so it always fits a stand.)
	P.joint("ring", CF(0, (if P.look.float then -0.78 else 0.06) / whole, 0), 1 / whole)
	GROUND[suits.on](P, lit, main)
	local behind = suits.behind
	if behind then
		BEHIND[behind](P, lit, main)
	end
	P.joint("orbit", CF(0, 1.8, 0))
	local count = P.show + 2
	local draw = SMALL[suits.round]
	for k = 1, count do
		local a = k / count * TAU
		local far = 2.45 / whole
		local cf = A(0, a, 0) * CF(0, sin(k * 2.4) * 1.05, -far)
		draw(function(name, x, y, z, sx, sy, sz, c, look, turn)
			local p = cf * CF(x, y, z)
			P.egg(name, p.X, p.Y, p.Z, sx, sy, sz, c, look, cf.Rotation * (turn or CF()))
		end, if k % 2 == 0 then 0.46 else 0.64, lit, P)
	end
end

return PetAura
