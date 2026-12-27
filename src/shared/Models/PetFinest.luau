--!strict
-- The three finest kinds, two of each, built with nothing borrowed: nobody will see many of these, and
-- whoever does should know at once that it's one of them. Secret is black lacquer with a violet light
-- inside; Ethereal is clear glass with the sea in it; Blessed is white and gold.

local Palette = require(script.Parent.Parent.Palette)
local PetFace = require(script.Parent.PetFace)
local PetLimbs = require(script.Parent.PetLimbs)
local PetPen = require(script.Parent.PetPen)

type Pen = PetPen.Pen
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos = math.rad, math.sin, math.cos
local rgb = Color3.fromRGB
local shade = Palette.shade
local Neon = Enum.Material.Neon
local LIT, METAL, SOFT = PetPen.LIT, PetPen.METAL, PetPen.SOFT
local SIDES = { -1, 1 }
local along, curve = PetLimbs.along, PetLimbs.curve
local LACQUER = { shine = 0.12 }
local GLASS = { fade = 0.3, shine = 0.12, shadow = false }

local plans: { [string]: (P: Pen) -> () } = {}

-- A raven in a porcelain mask, wrapped in its own wings. Nobody's seen the face behind it.
function plans.raven(P)
	local L = P.look
	local c = L.wings or { P.fur, P.dark }
	local bone = rgb(240, 234, 232)
	P.gait = "glide"
	P.joint("body", CF(0, 1.5, 0.1))
	P.egg("Body", 0, 0.1, 0, 1.4, 2.4, 1.3, P.fur, LACQUER)
	-- (The light it keeps in there, where the cloak doesn't quite meet.)
	P.egg("Light", 0, -0.3, -0.28, 0.8, 1.7, 0.86, P.lit, { material = Neon, fade = 0.1, shadow = false })
	P.egg("Light", 0, -1.06, 0, 1.6, 0.5, 1.6, P.lit, { material = Neon, fade = 0.35, shadow = false })
	-- The cloak: long feathers from the shoulders to the ground, no two rows the same length.
	for n, side in SIDES do
		P.joint(if n == 1 then "wingL" else "wingR", CF(side * 0.4, 2.3, 0.1))
		for k = 0, 5 do
			local tall = 2.6 - (k % 2) * 0.4 + (if k > 3 then 0.3 else 0)
			-- (Round from the front, and out as they fall.)
			local turn = A(0, -side * rad(26 + k * 28), 0) * A(rad(21), 0, 0)
			local p = CF(side * -0.4, 0, 0) * A(0, -side * rad(26 + k * 28), 0) * CF(0, 0.1, -0.46) * A(rad(21), 0, 0) * CF(0, -tall / 2, 0)
			P.egg("Feather", p.X, p.Y, p.Z, 0.98, tall, 0.24, if k % 2 == 0 then c[1] else c[1]:Lerp(c[2], 0.4), LACQUER, turn)
			p = p * CF(0, -tall * 0.28, -0.06)
			P.egg("Quill", p.X, p.Y, p.Z, 0.46, tall * 0.42, 0.18, c[2], METAL, turn)
			if k % 2 == 1 then
				p = p * CF(0, -tall * 0.12, -0.06)
				P.egg("Lit", p.X, p.Y, p.Z, 0.12, 0.5, 0.12, P.lit, LIT, turn)
			end
		end
		-- (Shoulders like a coat's.)
		P.egg("Shoulder", side * 0.24, -0.02, 0, 1.0, 0.7, 1.1, c[1], LACQUER, A(0, 0, side * -0.5))
	end
	P.joint("tail", CF(0, 0.8, 0.8))
	for k = -1, 1 do
		P.egg("Tail", k * 0.3, -0.24, 0.6, 0.5, 0.14, 1.8, if k == 0 then c[1] else c[2], METAL, A(rad(20), k * 0.24, 0))
	end
	-- (Its collar stands up round the mask.)
	P.on("body")
	for k = 0, 6 do
		local a = rad(-150 + k * 50) + math.pi
		local turn = A(0, a, 0) * A(rad(-50), 0, 0)
		local p = CF(0, 0.94, -0.05) * turn * CF(0, 0.7, 0)
		P.egg("Collar", p.X, p.Y, p.Z, 0.62, 1.2, 0.18, if k % 2 == 0 then c[1] else c[2], METAL, turn)
	end
	local head = CF(0, 3.06, -0.2)
	PetFace.build(P, head, 1.02, "bird")
	P.on("head")
	local CHINA = { shine = 0.1, shadow = false }
	P.egg("Mask", 0, -0.1, -0.46, 1.74, 1.58, 1.26, bone, CHINA)
	for _, side in SIDES do
		-- (Painted: a dark rim to each eye, and a lit line falling from it.)
		P.egg("Paint", side * 0.49, 0.05, -0.76, 0.7, 0.92, 0.3, P.fur, SOFT)
		P.egg("Lit", side * 0.6, -0.56, -0.86, 0.09, 0.44, 0.12, P.lit, LIT, A(rad(24), 0, side * 0.16))
	end
	-- (A beak as long as the rest of its head.)
	P.egg("Beak", 0, -0.24, -1.16, 0.66, 0.78, 1.5, bone, CHINA, A(rad(-6), 0, 0))
	P.egg("Beak", 0, -0.38, -1.76, 0.48, 0.58, 1.5, bone, CHINA, A(rad(-16), 0, 0))
	P.egg("Beak", 0, -0.7, -2.36, 0.32, 0.4, 1.0, P.fur, LACQUER, A(rad(-38), 0, 0))
	P.egg("Paint", 0, 0.02, -1.4, 0.1, 0.4, 1.1, P.fur, SOFT, A(rad(-12), 0, 0))
	for k = -1, 1 do
		P.bone("Crest", V(k * 0.16, 0.7, 0.1), V(k * 0.5, 1.2 - math.abs(k) * 0.2, 1.3), 0.3, if k == 0 then c[1] else c[2], METAL)
	end
end

-- It lives in the inkwell. It writes, too: nobody's been able to read it.
function plans.kraken(P)
	local L = P.look
	P.gait = "swirl"
	P.joint("body", CF(0, 0, 0))
	-- The well: a squat black jar, brim full of light.
	P.egg("Well", 0, 0.62, 0.1, 2.5, 1.3, 2.5, P.fur, LACQUER)
	P.disc("Well", 1.9, 0.5, CF(0, 1.1, 0.1), P.dark, METAL)
	P.hoop("Rim", 1.96, 0.16, CF(0, 1.34, 0.1), Palette.Gold, 12)
	P.disc("Ink", 1.8, 0.1, CF(0, 1.36, 0.1), P.lit, LIT)
	for k = 0, 2 do
		P.stone("Star", (k - 1) * 0.62, 0.66 - math.abs(k - 1) * 0.02, -1.13 + math.abs(k - 1) * 0.16, if k == 1 then 0.3 else 0.17, P.lit)
	end
	-- The arms, over the rim, down, and curling up again.
	for k = 0, 7 do
		local a = rad(22.5 + k * 45)
		local out = V(sin(a), 0, -cos(a))
		local round = V(cos(a), 0, sin(a)) * (if k % 2 == 0 then 1 else -1)
		local front = k == 0
		P.joint("sway" .. (k + 1), CF(out * 0.78 + V(0, 1.3, 0.1)))
		local line = {}
		if front then
			line = curve(V(0, 0, 0), out * 0.9 + V(0, 0.1, 0), out * 1.1 + V(0.1, 0.7, 0), out * 0.72 + V(0.3, 1.24, -0.1), 4)
		else
			-- (Each ends in a curl, held up off the ground.)
			local far = if k % 2 == 0 then 1 else 0.86
			for _, p in { { 0, 0 }, { 0.56, 0.14 }, { 1.0, -0.34 }, { 1.4, -0.84 }, { 1.9, -0.7 }, { 2.06, -0.2 }, { 1.76, 0.06 }, { 1.52, -0.18 } } do
				table.insert(line, out * (p[1] * far) + V(0, p[2] + (1 - far) * 0.9 * p[1], 0) + round * (p[1] * p[1] * 0.06))
			end
		end
		along(P, "Arm", line, function(t)
			return 0.62 - t * 0.34
		end, function(t)
			return P.fur:Lerp(L.belly, t * 0.7)
		end, function()
			return METAL
		end)
		for n = 2, 3 do
			local p = line[n + 1]
			P.egg("Sucker", p.X + out.X * 0.17, p.Y + 0.13, p.Z + out.Z * 0.17, 0.19, 0.19, 0.19, P.lit, LIT)
		end
		if front then
			-- (Its pen.)
			local p = line[5]
			P.bone("Pen", p + V(-0.2, -0.5, -0.12), p + V(0.24, 0.9, 0.1), 0.09, Palette.Gold, METAL)
			P.egg("Feather", p.X + 0.36, p.Y + 1.16, p.Z + 0.16, 0.5, 1.5, 0.12, rgb(236, 226, 255), SOFT, A(rad(8), 0, -0.3))
			P.egg("Quill", p.X + 0.3, p.Y + 1.02, p.Z + 0.12, 0.16, 1.2, 0.16, P.lit, LIT, A(rad(8), 0, -0.3))
		end
	end
	-- The head: a face, and a great dome leaning back over it.
	local head = CF(0, 2.14, -0.06)
	P.joint("head", head)
	P.egg("Head", 0, 0, 0, 2.06, 1.7, 1.86, P.fur, LACQUER)
	P.egg("Dome", 0, 0.94, 0.34, 2.16, 2.4, 2.2, P.fur, LACQUER, A(rad(26), 0, 0))
	for _, side in SIDES do
		-- (Fins, like the head of an arrow.)
		P.egg("Fin", side * 0.8, 1.76, 0.84, 1.3, 0.9, 0.24, L.belly, METAL, A(rad(26), side * 0.3, side * 0.7))
		P.egg("Edge", side * 1.06, 2.02, 0.96, 1.0, 0.14, 0.16, P.lit, LIT, A(rad(26), side * 0.3, side * 0.86))
	end
	-- (Lights under the skin, in a pattern like a sky.)
	for _, s in { { 0, 1.36, -0.66, 0.42 }, { 0.5, 1.12, -0.6, 0.3 }, { -0.5, 1.12, -0.6, 0.3 }, { 0.36, 1.78, -0.36, 0.26 }, { -0.36, 1.78, -0.36, 0.26 }, { 0.8, 0.8, -0.36, 0.22 }, { -0.8, 0.8, -0.36, 0.22 } } do
		P.egg("Spot", s[1], s[2], s[3], s[4] * 0.6, s[4] * 0.6, s[4] * 0.6, P.lit, LIT)
	end
	for _, side in SIDES do
		P.egg("Smile", side * 0.13, -0.42, -0.86, 0.3, 0.09, 0.12, P.lit, LIT, A(0, 0, side * 0.42))
	end
	PetFace.blush(P, 0.86, -0.3, -0.56)
	PetFace.eyes(P, head * CF(0, 0.06, -0.82), 1.06, 0.5)
end

-- A ray made of clear water, with a light it carries over its own head.
function plans.manta(P)
	local L = P.look
	local c = L.wings or { P.fur, L.belly }
	P.gait = "ray"
	P.joint("body", CF(0, 1.5, 0))
	P.egg("Body", 0, 0, 0.3, 1.7, 0.86, 2.7, P.fur, GLASS)
	P.egg("Light", 0, 0.04, 0.5, 0.5, 0.36, 1.7, P.lit, { material = Neon, fade = 0.15, shadow = false })
	P.egg("Head", 0, 0.1, -0.76, 1.96, 1.4, 1.5, P.fur:Lerp(L.belly, 0.3), { fade = 0.08, shine = 0.08, shadow = false })
	P.egg("Belly", 0, -0.14, -0.72, 1.7, 1.0, 1.36, L.belly, SOFT)
	for _, side in SIDES do
		-- (The two horns it steers its supper with.)
		P.chain("Horn", { V(side * 0.72, 0.06, -1.1), V(side * 0.96, -0.02, -1.6), V(side * 0.72, -0.14, -2.0) }, 0.42, 0.3, P.fur, L.belly)
		P.egg("Smile", side * 0.13, -0.3, -1.46, 0.3, 0.09, 0.12, shade(c[1], -0.5), SOFT, A(0, 0, side * 0.42))
	end
	PetFace.blush(P, 0.76, -0.14, -1.16)
	for _, side in SIDES do
		P.joint(if side < 0 then "wingL" else "wingR", CF(side * 0.6, 1.56, 0) * A(rad(-20), 0, 0))
		local function v(x: number, y: number, z: number): Vector3
			return V(side * x, y, z)
		end
		-- (A sail of glass: out, up, and back to a point.)
		local edge = { v(0, 0, -0.9), v(0.9, 0.24, -0.78), v(1.72, 0.64, -0.3), v(2.3, 1.2, 0.5) }
		local rear = { v(0, 0, 1.4), v(0.8, 0.2, 0.86), v(1.6, 0.56, 0.66) }
		for k = 1, 3 do
			local colour = c[1]:Lerp(c[2], (k - 1) / 2)
			P.skin("Wing", edge[k], edge[k + 1], rear[k], colour, GLASS)
			if k < 3 then
				P.skin("Wing", edge[k + 1], rear[k + 1], rear[k], colour, GLASS)
			end
			P.bone("Edge", edge[k], edge[k + 1], 0.15 - k * 0.02, P.lit, LIT)
		end
		-- (Light running out along it, and a row of lamps.)
		P.bone("Vein", v(0.1, 0.06, 0.1), v(2.0, 0.84, 0.36), 0.05, P.lit, LIT)
		P.bone("Vein", v(0.1, 0.06, 0.5), v(1.3, 0.46, 0.62), 0.05, P.lit, LIT)
		for k = 0, 2 do
			P.egg("Spot", side * (0.5 + k * 0.52), 0.2 + k * 0.2, -0.4 + k * 0.2, 0.3 - k * 0.05, 0.1, 0.3 - k * 0.05, Palette.White, LIT, A(0, 0, side * 0.4))
		end
	end
	-- (The tail goes up and over, and the light hangs from the end of it.)
	P.joint("tail", CF(0, 1.6, 1.5))
	local line = curve(V(0, 0, 0), V(0, 0.2, 1.9), V(0, 2.9, 1.7), V(0, 2.3, -1.0), 7)
	along(P, "Tail", line, function(t)
		return 0.3 - t * 0.18
	end, function(t)
		return P.fur:Lerp(P.lit, t)
	end, function()
		return SOFT
	end)
	local tip = line[8]
	P.egg("Lamp", tip.X, tip.Y - 0.24, tip.Z - 0.1, 0.42, 0.56, 0.42, Palette.White, LIT)
	P.egg("Lamp", tip.X, tip.Y - 0.2, tip.Z - 0.1, 0.8, 0.96, 0.8, P.lit, { material = Neon, fade = 0.62, shadow = false })
	PetFace.eyes(P, CF(0, 1.78, -1.36), 1.0, 0.56)
end

-- A bell of clear glass over a small bright heart, and yards and yards of veil.
function plans.jelly(P)
	local L = P.look
	P.gait = "pulse"
	local pearl = L.belly
	P.joint("body", CF(0, 2.9, 0))
	P.egg("Bell", 0, 0, 0, 3.0, 2.5, 3.0, P.fur, GLASS)
	P.egg("Bell", 0, -0.12, 0, 2.5, 1.96, 2.5, P.fur:Lerp(pearl, 0.4), { fade = 0.3, shadow = false })
	P.egg("Heart", 0, 0.42, 0.2, 1.0, 0.76, 1.0, P.lit, { material = Neon, fade = 0.05, shadow = false })
	-- (Four petals of light on the crown of it.)
	for k = 0, 3 do
		local a = rad(45 + k * 90)
		P.egg("Petal", sin(a) * 0.6, 1.06, cos(a) * 0.6, 0.62, 0.12, 0.62, P.lit, LIT, A(cos(a) * 0.44, 0, sin(a) * -0.44))
	end
	-- (The hem: a frill all the way round, lit along the edge.)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		P.egg("Frill", sin(a) * 1.36, -0.66, cos(a) * 1.36, 0.86, 0.56, 0.3, if k % 2 == 0 then pearl else P.fur, { fade = 0.12, shadow = false }, A(0, a, 0))
	end
	P.hoop("Hem", 2.76, 0.09, CF(0, -0.84, 0), P.lit, 16, LIT)
	for _, side in SIDES do
		P.egg("Smile", side * 0.13, -0.42, -1.4, 0.3, 0.09, 0.12, shade(P.fur, -0.5), SOFT, A(0, 0, side * 0.42))
	end
	PetFace.blush(P, 0.92, -0.32, -1.1)
	PetFace.eyes(P, CF(0, 2.94, -1.34), 1.12, 0.52)
	-- The veils: broad and soft, each on a wave of its own.
	for k = 0, 4 do
		local a = rad(36 + k * 72)
		P.joint("sway" .. (k + 1), CF(sin(a) * 0.56, 2.2, -cos(a) * 0.56 + 0.1))
		for n = 0, 4 do
			local t = n / 4
			local wave = sin(n * 1.7 + k * 1.3)
			P.egg("Veil", wave * 0.13 + sin(a) * t * 0.4, -0.2 - n * 0.42, -cos(a) * t * 0.4, 0.9 - t * 0.44, 0.9, 0.2, if n % 2 == 0 then pearl else P.fur:Lerp(pearl, 0.6), { fade = 0.08 + t * 0.4, shadow = false }, A(0, -a, wave * 0.42))
		end
	end
	-- (And fine lit threads outside them.)
	for k = 0, 5 do
		local a = rad(k * 60)
		local out = V(sin(a), 0, cos(a))
		P.joint("sway" .. (k + 6), CF(out * 1.2 + V(0, 2.1, 0)))
		along(P, "Thread", curve(V(0, 0, 0), out * 0.24 + V(0, -0.8, 0), out * -0.1 + V(0, -1.3, 0), out * 0.24 + V(0, -2.0 - (k % 2) * 0.3, 0), 3), function()
			return 0.09
		end, function()
			return P.lit
		end, function(t)
			return { material = Neon, fade = t * 0.4, shadow = false }
		end)
		P.egg("Bead", out.X * 0.24, -2.04 - (k % 2) * 0.3, out.Z * 0.24, 0.17, 0.22, 0.17, Palette.White, LIT)
	end
end

-- The smallest of them all, and the best. It has no idea about the halo.
function plans.lamb(P)
	local L = P.look
	local wool = L.wool or Palette.White
	P.gait = "trot"
	local foot: PetLimbs.Foot = { size = V(0.34, 0.32, 0.4), colour = Palette.Gold, look = METAL }
	local t = PetLimbs.four(P, {
		high = 1.1, front = V(1.14, 1.1, 1.16), hind = V(1.1, 1.06, 1.16), z = { -0.1, 0.5 }, legs = { 0.36, 0.38, 0.32 }, foot = foot,
		stance = { { 6, 0 }, { -6, 0 }, { 6, -6 }, { -4, -6 } },
	})
	for k, s in { { -0.24, 0 }, { 0.36, 0 }, { 0.92, 0 }, { -0.1, 60 }, { 0.6, 60 }, { -0.3, 92 }, { 0.26, 104 }, { 0.86, 92 } } do
		for n = if s[2] == 0 then 1 else -1, 1, 2 do
			local p = t.at(s[1], n * s[2], 0.92)
			P.egg("Wool", p.X, p.Y, p.Z, 0.96, 0.94, 0.96, if k % 2 == 0 then wool else wool:Lerp(rgb(255, 232, 196), 0.3))
		end
	end
	P.joint("tail", CF(0, 1.26, 1.16))
	P.egg("Tail", 0, 0, 0.14, 0.54, 0.54, 0.54, wool)
	-- (Wings no bigger than your hand.)
	for _, side in SIDES do
		P.joint(if side < 0 then "wingL" else "wingR", CF(side * 0.56, 1.76, 0.5))
		for k = 0, 3 do
			local turn = A(0, side * rad(24), side * rad(-40 - k * 21))
			local long = 1.8 - k * 0.24
			local p = turn * CF(0, long * 0.5, k * 0.05)
			P.egg("Feather", p.X, p.Y, p.Z, 0.44, long, 0.16, if k % 2 == 0 then Palette.White else (L.wings or { wool })[1], METAL, turn)
		end
	end
	local head = CF(0, 2.06, -0.8) * A(0, 0, rad(6))
	PetFace.build(P, head, 1.1)
	P.on("head")
	for k, s in { { 0, 1.0, -0.18, 0.86 }, { -0.5, 0.88, -0.1, 0.72 }, { 0.5, 0.88, -0.1, 0.72 }, { -0.26, 0.98, 0.42, 0.8 }, { 0.28, 0.98, 0.42, 0.8 }, { 0, 0.8, -0.6, 0.6 } } do
		P.egg("Wool", s[1], s[2], s[3], s[4], s[4] * 0.86, s[4], if k % 2 == 0 then wool else wool:Lerp(rgb(255, 232, 196), 0.3), SOFT)
	end
	-- (A bell, so it can't be lost.)
	P.egg("Bell", 0, -1.02, -0.62, 0.42, 0.42, 0.42, Palette.Gold, METAL)
	P.egg("Bell", 0, -1.18, -0.76, 0.12, 0.14, 0.12, Palette.Ink, SOFT)
	-- (One halo, for a much larger angel.)
	P.joint("halo", CF(0, 4.0, -0.3) * A(rad(-20), 0, rad(-9)))
	P.hoop("Halo", 3.1, 0.24, CF(), Palette.Gold, 22)
	P.hoop("Halo", 2.82, 0.1, CF(0, 0.02, 0), rgb(255, 244, 206), 20, LIT)
end

-- A swan at the moment the sun comes up behind it.
function plans.swan(P)
	P.gait = "glide"
	P.joint("body", CF(0, 1.0, 0.3))
	P.egg("Body", 0, 0, 0.1, 1.94, 1.36, 2.7, P.fur)
	P.egg("Breast", 0, 0.1, -0.8, 1.6, 1.46, 1.36, P.fur, SOFT)
	-- The neck: forward, back, and forward again.
	local neck = curve(V(0, 0.3, -0.9), V(0, 1.1, -2.2), V(0, 1.8, 0.1), V(0, 2.74, -0.96), 5)
	along(P, "Neck", neck, function(t)
		return 0.92 - t * 0.36
	end, function()
		return P.fur
	end)
	P.joint("tail", CF(0, 1.3, 1.5))
	for k = -1, 1 do
		P.egg("Tail", k * 0.24, 0.2, 0.3, 0.44, 0.2, 1.4, if k == 0 then P.fur else rgb(255, 238, 200), nil, A(rad(-34), k * 0.3, 0))
	end
	-- The wings: arched up over its back like a harp, gold at every tip.
	for _, side in SIDES do
		P.joint(if side < 0 then "wingL" else "wingR", CF(side * 0.66, 1.5, 0.0))
		for k = 0, 6 do
			local u = k / 6
			local long = 3.0 - u * 1.3
			local turn = A(0, side * rad(34), 0) * A(rad(6 + u * 74), 0, side * rad(-34 + u * 8))
			local p = turn * CF(0, long * 0.5, 0)
			P.egg("Feather", p.X, p.Y, p.Z, 0.24, long, 0.74, P.fur, METAL, turn)
			p = turn * CF(side * 0.03, long * 0.84, 0)
			P.egg("Quill", p.X, p.Y, p.Z, 0.24, long * 0.36, 0.56, Palette.Gold:Lerp(Palette.White, 0.15), METAL, turn)
			if k < 5 then
				p = turn * CF(0, long * 1.02, 0)
				P.egg("Lit", p.X, p.Y, p.Z, 0.14, 0.4, 0.16, P.lit, LIT, turn)
			end
		end
		for k = 0, 3 do
			local turn = A(0, side * rad(34), 0) * A(rad(14 + k * 24), 0, side * rad(-28))
			local p = turn * CF(side * 0.1, 0.74 - k * 0.06, 0)
			P.egg("Down", p.X, p.Y, p.Z, 0.3, 1.5 - k * 0.14, 0.66, if k % 2 == 0 then Palette.White else rgb(255, 240, 206), SOFT, turn)
		end
	end
	PetFace.build(P, CF(0, 3.84, -0.92), 0.76, "bird")
end

return plans
