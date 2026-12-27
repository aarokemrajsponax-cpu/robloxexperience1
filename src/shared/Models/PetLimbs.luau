--!strict
-- What the pets' bodies are made of (Models/PetBody): legs, trunks, coats, tails, wings. Everything is said
-- from the pet's middle on the ground, facing -Z.

local Palette = require(script.Parent.Parent.Palette)
local PetPen = require(script.Parent.PetPen)

local PetLimbs = {}

type Pen = PetPen.Pen
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos = math.rad, math.sin, math.cos
local rgb = Color3.fromRGB
local shade = Palette.shade
local LIT, METAL, SOFT = PetPen.LIT, PetPen.METAL, PetPen.SOFT

-- Legs -------------------------------------------------------------------------------------------------

export type Foot = { size: Vector3, colour: Color3, look: any }
function PetLimbs.paw(P: Pen, wide: number): Foot
	return { size = V(wide, wide * 0.66, wide * 1.32), colour = P.look.sock or P.fur, look = nil }
end
function PetLimbs.hoof(P: Pen, wide: number): Foot
	return { size = V(wide, wide * 0.95, wide * 1.1), colour = P.look.hoof or rgb(62, 48, 52), look = METAL }
end

-- One leg from the hip to the ground: `a` is how far the thigh leans forward, `b` the shin, in degrees.
-- `lifted`: it's held up instead.
function PetLimbs.leg(P: Pen, name: string, hip: Vector3, a: number, b: number, thick: number, thin: number, foot: Foot, lifted: boolean?)
	P.joint(name, CF(hip))
	local reach = hip.Y - foot.size.Y * 0.5
	local long = if lifted then reach * 0.46 else reach / (cos(rad(a)) + cos(rad(b)))
	local function down(turn: number): Vector3
		return V(0, -cos(rad(turn)), -sin(rad(turn))) * long
	end
	local knee = down(a)
	local ankle = knee + down(b)
	if long < 0.5 and not P.look.sock then
		-- (Too short for a knee.)
		P.bone("Leg", V(0, thick * 0.1, 0), ankle, thick, P.fur)
	else
		P.bone("Leg", V(0, thick * 0.1, 0), knee, thick, P.fur)
		P.bone("Leg", knee, ankle, thin, P.look.sock or P.fur)
	end
	local s = foot.size
	P.egg("Foot", 0, ankle.Y, ankle.Z - s.Z * 0.16, s.X, s.Y, s.Z, foot.colour, foot.look)
	if P.look.claws and string.sub(name, 4, 4) == "F" and foot.look == nil then
		for k = -1, 1 do
			P.egg("Claw", k * s.X * 0.28, ankle.Y - s.Y * 0.16, ankle.Z - s.Z * 0.62, 0.13, 0.15, 0.26, P.look.claws :: Color3, METAL)
		end
	end
	if P.look.cloud then
		-- (It walks on a little cloud of its own.)
		for k = 0, 1 do
			P.egg("Cloud", (k - 0.5) * 0.3, ankle.Y - 0.2 - k * 0.04, ankle.Z + (k - 0.5) * 0.3, s.X * 1.7, s.Y * 1.1, s.X * 1.7, (P.look.cloud :: Color3):Lerp(Palette.White, k * 0.4), { fade = 0.1, shadow = false })
		end
	end
end

-- Trunks -----------------------------------------------------------------------------------------------

-- A body of a few eggs in a row, and where its skin is: `at(z, turn)` is the place on it `turn` degrees
-- round from the top, and `girth(z)` how wide, how tall and how high up it is there.
export type Trunk = { base: CFrame, at: (z: number, turn: number, out: number?) -> Vector3, girth: (z: number) -> (number, number, number) }
function PetLimbs.trunk(P: Pen, eggs: { { any } }, base: CFrame?): Trunk
	P.joint("body", base or CF())
	for _, e in eggs do
		P.egg("Body", 0, e[1], e[2], e[3], e[4], e[5], e[6] or P.fur)
	end
	local function girth(z: number): (number, number, number)
		local wide, high, y = 0, 0, eggs[1][1]
		for _, e in eggs do
			local far = 1 - ((z - e[2]) / (e[5] / 2)) ^ 2
			local r = if far > 0 then math.sqrt(far) else 0
			if e[4] * r > high then
				wide, high, y = e[3] * r, e[4] * r, e[1]
			end
		end
		return wide, high, y
	end
	return {
		base = base or CF(),
		girth = girth,
		at = function(z, turn, out)
			local wide, high, y = girth(z)
			local k = out or 1
			return V(sin(rad(turn)) * wide / 2 * k, y + cos(rad(turn)) * high / 2 * k, z)
		end,
	}
end

-- What the coat has on it, over a trunk that runs from `from` to `to`.
function PetLimbs.coat(P: Pen, t: Trunk, from: number, to: number)
	local L = P.look
	local long = to - from
	if L.marks == "stripes" then
		local count = if P.show > 0 then 4 else 3
		for k = 0, count - 1 do
			local z = from + long * (0.24 + k * 0.6 / (count - 1))
			local wide, high, y = t.girth(z)
			P.egg("Stripe", 0, y + 0.05, z, wide + 0.06, high + 0.02, 0.17, P.mark, SOFT)
		end
	elseif L.marks == "rosettes" then
		for _, s in { { 0.3, 62 }, { 0.46, 30 }, { 0.6, 74 }, { 0.74, 38 }, { 0.86, 70 } } do
			for _, side in { -1, 1 } do
				local p = t.at(from + long * s[1], side * s[2], 0.93)
				P.egg("Spot", p.X, p.Y, p.Z, 0.34, 0.34, 0.34, P.mark, SOFT)
				P.egg("Spot", p.X * 1.07, p.Y + 0.03, p.Z, 0.2, 0.2, 0.22, P.fur, SOFT)
			end
		end
	elseif L.marks == "spots" then
		for _, s in { { 0.42, 40 }, { 0.56, -28 }, { 0.62, 72 }, { 0.72, -62 }, { 0.78, 16 }, { 0.88, 58 }, { 0.5, -76 } } do
			local p = t.at(from + long * s[1], s[2], 0.94)
			P.egg("Spot", p.X, p.Y, p.Z, 0.27, 0.27, 0.27, P.mark, SOFT)
		end
	end
	if L.bolts then
		-- (A bolt of light down each side.)
		local middle = from + long * 0.56
		for _, side in { -1, 1 } do
			for n, b in { { 58, -0.16, 0.5 }, { 82, 0.06, -0.7 }, { 106, 0.26, 0.5 } } do
				local p = t.at(middle + b[2], side * b[1], if n == 2 then 1.03 else 1)
				P.block("Bolt", p.X, p.Y, p.Z, 0.12, 0.46, 0.17, L.bolts, LIT, A(b[3], 0, 0))
			end
		end
	end
	if L.plates then
		-- (Lit plates down the back, tallest at the shoulder.)
		for k = 0, 4 do
			local p = t.at(from + long * (0.24 + k * 0.17), 0)
			P.egg("Plate", 0, p.Y + 0.06, p.Z, 0.16, 0.66 - math.abs(k - 1) * 0.1, 0.4, L.plates, LIT, A(rad(26), 0, 0))
		end
	end
	if L.sky then
		for k, s in { { 0.3, 40 }, { 0.42, 78 }, { 0.5, 20 }, { 0.62, 60 }, { 0.74, 32 }, { 0.84, 76 } } do
			for _, side in { -1, 1 } do
				local p = t.at(from + long * s[1] + side * 0.1, side * s[2], 1.01)
				P.stone("Star", p.X, p.Y, p.Z, if k % 3 == 0 then 0.18 else 0.12, Palette.White)
			end
		end
	end
end

-- What hangs at the neck: a gold collar and its stone, a plain band, or a scarf. `at`: the middle of it,
-- leaning the way the neck does.
function PetLimbs.neckwear(P: Pen, at: CFrame, across: number)
	local L = P.look
	local function piece(name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, look: any, turn: CFrame?)
		local p = at * CF(x, y, z)
		P.egg(name, p.X, p.Y, p.Z, sx, sy, sz, c, look, at.Rotation * (turn or CF()))
	end
	if L.collar then
		P.disc("Collar", across, 0.18, at, Palette.Gold, METAL)
		P.disc("Collar", across * 1.03, 0.09, at, shade(Palette.Gold, 0.45), METAL)
		P.jewel(at.X, at.Y - 0.06, at.Z - across * 0.52, 0.34, P.deep(L.collar))
	elseif L.band then
		P.disc("Band", across, 0.2, at, L.band, SOFT)
		piece("Tag", 0, -0.2, -across * 0.5, 0.3, 0.32, 0.12, Palette.Gold, METAL)
	elseif L.scarf then
		for k = 0, 8 do
			local a = k / 9 * math.pi * 2
			piece("Scarf", sin(a) * across * 0.45, 0, cos(a) * across * 0.45, across * 0.42, 0.42, 0.42, L.scarf[k % 2 + 1], SOFT, A(0, a, 0))
		end
		for k = 0, 2 do
			piece("Scarf", across * 0.24 + k * 0.03, -0.3 - k * 0.27, -across * 0.5 - 0.02, 0.4, 0.4, 0.22, L.scarf[k % 2 + 1], SOFT, A(0, 0, 0.12))
		end
	end
end

-- Thick fur down the chest, longest in the middle. `at`: the middle of the chest's front.
function PetLimbs.chest(P: Pen, x: number, y: number, z: number, size: number)
	local fur = P.look.ruff
	if fur then
		for _, r in { { 0, 0.22, 0, 0.66, 1.0 }, { -0.34, 0.3, 0.12, 0.54, 0.8 }, { 0.34, 0.3, 0.12, 0.54, 0.8 }, { 0, -0.18, 0.0, 0.5, 0.8 } } do
			P.egg("Ruff", x + r[1] * size, y + r[2] * size, z + r[3] * size, r[4] * size, r[5] * size, 0.5 * size, fur, SOFT, A(rad(14), 0, r[1] * 0.7))
		end
	end
end

-- Tails ------------------------------------------------------------------------------------------------

-- A tail that thins or swells along a line. `thick` is asked how thick it is at each step from 0 to 1.
function PetLimbs.along(P: Pen, name: string, points: { Vector3 }, thick: (number) -> number, colour: (number) -> Color3, look: ((number) -> any)?)
	local n = #points - 1
	for k = 1, n do
		local t = if n > 1 then (k - 1) / (n - 1) else 0
		-- (Well over each other, so it's one tail and not a string of beads.)
		local a, b = points[k], points[k + 1]
		local more = (b - a) * 0.16
		P.bone(name, a - more, b + more, thick(t), colour(t), if look then look(t) else nil)
	end
end
-- `count` points on a smooth line through four.
function PetLimbs.curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, count: number): { Vector3 }
	local out = {}
	for k = 0, count do
		local t = k / count
		local u = 1 - t
		out[k + 1] = a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t)
	end
	return out
end
function PetLimbs.fluff(from: number, most: number): (number) -> number
	return function(t)
		return from + sin(t * 2.6) * most
	end
end

-- A fan of soft tails, each dipped in light.
function PetLimbs.tails(P: Pen, count: number, long: number, spread: number)
	local L = P.look
	for i = 1, count do
		local lean = (i - (count + 1) / 2) / ((count - 1) / 2)
		local turn = A(0, 0, -lean * spread)
		local far = long * (1 - math.abs(lean) * 0.12)
		for k = 0, 3 do
			local t = k / 3
			local size = (0.42 + sin(0.3 + t * 2.3) * 0.52) * (if count > 5 then 0.82 else 1)
			local p = turn * CF(0, 0.2 + t * far, 0.25 + sin(t * 2.4) * 0.62 + (i % 2) * 0.16)
			local colour = if k == 3 then L.accent elseif k == 2 then P.fur:Lerp(L.accent, 0.6) else P.fur:Lerp(L.belly, (i % 2) * 0.3)
			P.egg("Tail", p.X, p.Y, p.Z, if k == 3 then size * 0.7 else size, far * 0.46, size * 0.86, colour, if k == 3 then LIT elseif k == 2 then SOFT else nil, turn)
		end
	end
end

-- Hair like a flame or a stream: long locks from one point. `locks`: how far each leans.
function PetLimbs.stream(P: Pen, name: string, to: { { Vector3 } }, thick: number, a: Color3, b: Color3, look: any)
	for n, line in to do
		PetLimbs.along(P, name, PetLimbs.curve(line[1], line[2], line[3], line[4], 4), function(t)
			return thick * (0.72 + sin(0.5 + t * 2.4) * 0.42)
		end, function(t)
			return a:Lerp(b, math.clamp(t * 0.9 + (n % 2) * 0.12, 0, 1))
		end, function(t)
			-- (A tail's tips are lit; a mane's would shine up into the face.)
			return if t >= 1 and name == "Tail" then LIT else look
		end)
	end
end

-- Wings ------------------------------------------------------------------------------------------------

export type Spread = { count: number, long: number, from: number, step: number, shrink: number, sweep: number, lit: boolean? }
-- Open feathers, one side: long ones fanned out, bright at the tip; a row of short ones over them; and down
-- on the shoulder. `from`: how far the first leans from straight up; `step`: how much more each one after.
function PetLimbs.feathers(P: Pen, side: number, at: CFrame, o: Spread)
	local L = P.look
	local c = L.wings or { P.dark, L.belly }
	P.joint(if side < 0 then "wingL" else "wingR", at)
	for k = 0, o.count - 1 do
		local turn = A(0, side * rad(-o.sweep), side * rad(-o.from - k * o.step))
		local long = o.long - k * o.shrink
		local t = k / math.max(1, o.count - 1)
		local p = turn * CF(0, long * 0.5, k * 0.05)
		P.egg("Feather", p.X, p.Y, p.Z, 0.64, long, 0.15, c[1]:Lerp(c[2], t * 0.35), METAL, turn)
		p = turn * CF(0, long * 0.76, k * 0.05)
		P.egg("Quill", p.X, p.Y, p.Z, 0.5, long * 0.5, 0.19, c[1]:Lerp(if P.show >= 2 then L.accent else c[2], 0.72), METAL, turn)
		if o.lit and k < 4 then
			p = turn * CF(0, long * 1.02, k * 0.05)
			P.egg("Lit", p.X, p.Y, p.Z, 0.14, 0.4, 0.14, L.accent, LIT, turn)
		end
	end
	for k = 0, o.count - 2 do
		local turn = A(0, side * rad(-o.sweep), side * rad(-o.from - 5 - k * o.step))
		local long = o.long * 0.56 - k * o.shrink * 0.4
		local p = turn * CF(0, long * 0.5, -0.1 + k * 0.04)
		P.egg("Down", p.X, p.Y, p.Z, 0.6, long, 0.2, if k % 2 == 0 then c[2] else c[2]:Lerp(c[1], 0.22), METAL, turn)
	end
	P.egg("Shoulder", side * 0.14, 0.1, -0.04, 0.78, 0.78, 0.5, c[2])
end

-- A wing folded against the side. `size`: how thick, how tall, how long; the tips point back and down.
function PetLimbs.folded(P: Pen, side: number, at: CFrame, size: Vector3)
	local c = P.look.wings or { P.dark, P.dark }
	P.joint(if side < 0 then "wingL" else "wingR", at)
	P.egg("Wing", side * 0.05, 0, 0, size.X, size.Y, size.Z, c[1], nil)
	for k = 0, 2 do
		P.egg("Quill", side * (0.02 - k * 0.02), -size.Y * (0.1 + k * 0.13), size.Z * (0.46 - k * 0.12), size.X * 0.7, size.Y * 0.34, size.Z * 0.62, if k == 1 then c[2] else c[1], SOFT, A(rad(-8 - k * 9), 0, 0))
	end
	P.egg("Down", side * 0.12, size.Y * 0.14, -size.Z * 0.14, size.X * 0.84, size.Y * 0.62, size.Z * 0.6, c[2], SOFT)
end

-- A bat's, or a dragon's: skin stretched over long fingers.
function PetLimbs.leather(P: Pen, side: number, at: CFrame, size: number, sweep: number)
	local c = P.look.wings or { P.dark, P.fur }
	P.joint(if side < 0 then "wingL" else "wingR", at * A(0, side * rad(-sweep), 0), size)
	local function v(x: number, y: number, z: number): Vector3
		return V(side * x, y, z)
	end
	local s0, elbow, foot = v(0, 0, 0), v(1.15, 1.35, 0.15), v(0.3, -0.75, 0.25)
	local tips = { v(3.3, 2.05, 0.4), v(3.25, 0.45, 0.5), v(2.3, -0.75, 0.45) }
	local function notch(a: Vector3, b: Vector3): Vector3
		return ((a + b) / 2):Lerp(elbow, 0.3)
	end
	local n1, n2, n3 = notch(tips[1], tips[2]), notch(tips[2], tips[3]), notch(tips[3], foot)
	local fold = shade(c[2], -0.18)
	P.skin("Skin", elbow, tips[1], n1, c[2])
	P.skin("Skin", elbow, n1, tips[2], fold)
	P.skin("Skin", elbow, tips[2], n2, c[2])
	P.skin("Skin", elbow, n2, tips[3], fold)
	P.skin("Skin", elbow, tips[3], n3, c[2])
	P.skin("Skin", elbow, n3, foot, fold)
	P.skin("Skin", elbow, foot, s0, c[2])
	P.bone("Bone", s0, elbow, 0.36, c[1])
	for _, tip in tips do
		P.bone("Bone", elbow, tip, 0.2, c[1])
	end
	P.egg("Hook", elbow.X, elbow.Y + 0.2, elbow.Z, 0.2, 0.5, 0.2, P.look.accent, LIT)
end

-- A butterfly's or a moth's (Models/Wings).
function PetLimbs.petals(P: Pen, side: number, at: CFrame, span: number, detail: number)
	local L = P.look
	local c = L.wings or { P.dark, L.belly }
	P.joint(if side < 0 then "wingL" else "wingR", at)
	P.wing(side, span, { edge = shade(c[1], -0.55), near = c[1], far = c[2], spot = L.accent, eye = L.gem or L.accent }, detail)
end

-- Four legs --------------------------------------------------------------------------------------------

export type Four = {
	high: number, -- the middle of the chest, from the ground
	front: Vector3, -- the chest: wide, tall, long
	hind: Vector3, -- the rump
	z: { number }, -- where each is
	drop: number?, -- how much lower the rump is
	legs: { number }, -- how far apart, how thick at the top and at the bottom
	foot: Foot,
	stance: { { any } }, -- front left, front right, back left, back right: thigh, shin, lifted?
	pitch: number?, -- rearing up: the whole trunk leans back this far
}
local LEGS = { "legFL", "legFR", "legBL", "legBR" }
function PetLimbs.four(P: Pen, s: Four): Trunk
	local drop = s.drop or 0
	local y1 = s.high - drop
	local eggs = {
		{ s.high, s.z[1], s.front.X, s.front.Y, s.front.Z },
		{ y1, s.z[2], s.hind.X, s.hind.Y, s.hind.Z },
	}
	if s.z[2] - s.z[1] > (s.front.Z + s.hind.Z) * 0.36 then
		table.insert(eggs, { (s.high + y1) / 2, (s.z[1] + s.z[2]) / 2, math.min(s.front.X, s.hind.X) * 0.95, math.min(s.front.Y, s.hind.Y) * 0.94, (s.z[2] - s.z[1]) * 1.5 })
	end
	-- (Rearing, it all turns about the rump.)
	local base = CF(0, y1, s.z[2]) * A(rad(s.pitch or 0), 0, 0) * CF(0, -y1, -s.z[2])
	local t = PetLimbs.trunk(P, eggs, base)
	P.egg("Belly", 0, s.high - s.front.Y * 0.08, s.z[1] - s.front.Z * 0.14, s.front.X * 0.82, s.front.Y * 0.82, s.front.Z * 0.84, P.look.belly, SOFT)
	for k, name in LEGS do
		local side = if k % 2 == 1 then -1 else 1
		local fore = k <= 2
		local z = if fore then s.z[1] - s.front.Z * 0.08 else s.z[2] + s.hind.Z * 0.1
		local w = s.stance[k]
		PetLimbs.leg(P, name, base * V(side * s.legs[1] * (if fore then 1 else 0.96), (if fore then s.high else y1) - 0.12, z), w[1], w[2], s.legs[2] * (if fore then 1 else 1.18), s.legs[3], s.foot, w[3])
	end
	P.on("body")
	P.gait = "trot"
	return t
end

function PetLimbs.neck(P: Pen, from: Vector3, to: Vector3, thick: number, thin: number, bend: number?)
	P.on("body")
	local middle = (from + to) / 2 + V(0, 0, bend or 0)
	P.chain("Neck", { from, middle, to }, thick, thin, P.fur)
end

-- Hair down the back of a neck and over the brow.
function PetLimbs.mane(P: Pen, points: { Vector3 }, size: number)
	local c = P.look.crest or { P.dark, P.dark }
	for k = 1, #points - 1 do
		P.bone("Mane", points[k], points[k + 1], size * (0.8 + sin(k * 1.9) * 0.16), c[k % 2 + 1], METAL)
	end
end

return PetLimbs
