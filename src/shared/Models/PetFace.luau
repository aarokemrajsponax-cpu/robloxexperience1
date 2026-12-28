--!strict
-- A pet's face: the head, the great dark eyes they all have, and whatever snout, ears, horns and hats its
-- look says (Shared/Pets). The same eyes on every head is what makes a moose and a jellyfish one family.
-- Everything is drawn from the middle of a head about two studs across; `size` makes it more or less.

local Palette = require(script.Parent.Parent.Palette)
local PetPen = require(script.Parent.PetPen)

local PetFace = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local rgb = Color3.fromRGB
local shade = Palette.shade
local Neon = Enum.Material.Neon
local LIT, METAL, SOFT = PetPen.LIT, PetPen.METAL, PetPen.SOFT

-- The heads: how big, and where the eyes, ears and horns sit on each. (`eyes`: apart, up, out.)
type Shape = { head: Vector3, cheeks: { number }?, eyes: Vector3, ears: Vector3, horns: Vector3 }
local SHAPES: { [string]: Shape } = {
	ball = { head = V(2.3, 2.0, 2.0), cheeks = { -0.26, 0.02, 2.5, 1.46, 1.94 }, eyes = V(0.52, 0.04, -0.87), ears = V(0.72, 0.75, 0.15), horns = V(0, 0.9, 0.05) },
	-- (Narrower, for a dog's muzzle.)
	dog = { head = V(2.1, 1.86, 1.95), cheeks = { -0.28, 0.0, 2.16, 1.2, 1.8 }, eyes = V(0.49, 0.06, -0.84), ears = V(0.62, 0.7, 0.12), horns = V(0, 0.86, 0.05) },
	-- (Tall, for a long nose to hang from.)
	long = { head = V(1.86, 1.9, 1.9), eyes = V(0.5, 0.14, -0.76), ears = V(0.66, 0.66, 0.2), horns = V(0, 0.84, 0.0) },
	bird = { head = V(2.06, 2.0, 1.96), eyes = V(0.5, 0.06, -0.9), ears = V(0.66, 0.74, 0.1), horns = V(0, 0.9, 0.05) },
	-- (Wide and low, with the eyes far apart.)
	flat = { head = V(2.9, 1.56, 2.1), cheeks = { -0.2, -0.04, 2.7, 1.1, 2.2 }, eyes = V(0.8, 0.22, -0.78), ears = V(1.2, 0.2, 0.3), horns = V(0, 0.7, 0.05) },
}

local function noseOf(P: PetPen.Pen): Color3
	local inner = P.look.inner
	return if inner and inner ~= Palette.Ink then shade(inner, -0.1) else Palette.Pink
end

-- The markings, and what frames the face.
local function markings(P: PetPen.Pen, bird: boolean)
	local L, egg, mark = P.look, P.egg, P.mark
	if L.marks == "mask" then
		-- (A bird's lies flatter, so its eyes stand clear of it.)
		for _, x in { -0.45, 0.45 } do
			egg("Mask", x, -0.12, if bird then -0.34 else -0.42, 1.0, 1.15, if bird then 1.08 else 1.2, mark, SOFT)
		end
	elseif L.marks == "patches" then
		for _, x in { -0.52, 0.52 } do
			egg("Patch", x, 0.02, -0.66, 0.78, 0.86, 0.6, mark, SOFT, A(0, 0, x * 0.5))
		end
	elseif L.marks == "patch" then
		-- (Round one eye only.)
		egg("Patch", -0.52, 0.1, -0.56, 0.98, 1.08, 0.84, mark, SOFT, A(0, 0, -0.3))
	elseif L.marks == "stripes" then
		for _, x in { -0.34, 0, 0.34 } do
			egg("Stripe", x, 0.74, -0.42, 0.17, 0.5, 0.7, mark, SOFT, A(rad(-28), 0, 0))
		end
		-- (And on each cheek.)
		for _, side in { -1, 1 } do
			for k = 0, math.min(1, P.show) do
				egg("Stripe", side * (1.1 - k * 0.03), 0.06 - k * 0.3, -0.36, 0.34, 0.14, 0.5, mark, SOFT, A(0, side * -0.3, side * (0.3 - k * 0.34)))
			end
		end
	elseif L.marks == "rosettes" then
		for _, s in { { 0.42, 0.8, -0.42 }, { -0.42, 0.8, -0.42 }, { 0, 0.92, -0.2 }, { 0.98, 0.0, -0.32 }, { -0.98, 0.0, -0.32 } } do
			egg("Spot", s[1], s[2], s[3], 0.32, 0.3, 0.32, mark, SOFT)
			egg("Spot", s[1] * 1.05, s[2] * 1.04, s[3] - 0.03, 0.17, 0.17, 0.2, L.fur, SOFT)
		end
	elseif L.marks == "spots" then
		for _, s in { { 0.72, 0.62, 0 }, { -0.62, 0.7, -0.1 }, { 0.1, 0.92, 0.1 } } do
			egg("Spot", s[1], s[2], s[3], 0.44, 0.4, 0.44, mark, SOFT)
		end
	end
	if L.ruff then
		for _, side in { -1, 1 } do
			egg("Cheek", side * 1.02, -0.34, -0.2, 0.5, 0.78, 0.62, L.ruff, SOFT, A(0, 0, side * 0.62))
			egg("Cheek", side * 0.92, -0.62, -0.28, 0.4, 0.62, 0.52, L.ruff, SOFT, A(0, 0, side * 0.95))
		end
	end
end

-- (`out`: how much further forward a flat head comes.)
local function snout(P: PetPen.Pen, out: number)
	local L, egg = P.look, P.egg
	local kind = L.snout
	local muzzle = L.muzzle or L.belly
	if kind == "cat" then
		for _, side in { -1, 1 } do
			egg("Snout", side * 0.18, -0.4, -0.9, 0.48, 0.4, 0.44, muzzle, SOFT)
		end
		egg("Chin", 0, -0.56, -0.84, 0.36, 0.26, 0.34, muzzle, SOFT)
		egg("Nose", 0, -0.24, -1.1, 0.24, 0.17, 0.15, noseOf(P), { shine = 0.08, shadow = false })
	elseif kind == "big" then
		egg("Snout", 0, -0.36, -0.86, 0.98, 0.68, 0.6, muzzle)
		egg("Nose", 0, -0.18, -1.13, 0.34, 0.24, 0.18, Palette.Ink)
	elseif kind == "wolf" then
		egg("Snout", 0, -0.32, -0.98, 0.74, 0.54, 0.92, muzzle)
		egg("Snout", 0, -0.14, -0.94, 0.5, 0.36, 0.86, L.fur)
		egg("Nose", 0, -0.14, -1.38, 0.28, 0.2, 0.18, Palette.Ink, { shine = 0.1 })
	elseif kind == "fox" then
		-- (Fine and pointed, turning up a little.)
		egg("Snout", 0, -0.34, -0.96, 0.6, 0.44, 1.0, muzzle, nil, A(rad(6), 0, 0))
		egg("Snout", 0, -0.18, -0.92, 0.4, 0.3, 0.92, L.fur, SOFT, A(rad(6), 0, 0))
		egg("Nose", 0, -0.22, -1.42, 0.24, 0.2, 0.18, Palette.Ink, { shine = 0.1, shadow = false })
	elseif kind == "deer" then
		egg("Snout", 0, -0.42, -0.86, 0.86, 0.72, 1.02, muzzle, nil, A(rad(-12), 0, 0))
		egg("Nose", 0, -0.32, -1.36, 0.36, 0.26, 0.2, Palette.Ink, { shine = 0.1, shadow = false })
	elseif kind == "horse" then
		-- (Long and fine, falling away from the brow. Nostrils in front would make a pig of it: they're small,
		-- and round the sides.)
		egg("Snout", 0, -0.3, -0.84, 0.76, 0.84, 1.7, L.fur, nil, A(rad(-35), 0, 0))
		egg("Snout", 0, -0.62, -1.24, 0.54, 0.58, 1.0, muzzle, SOFT, A(rad(-40), 0, 0))
		for _, side in { -1, 1 } do
			egg("Nostril", side * 0.215, -0.72, -1.4, 0.06, 0.07, 0.14, shade(L.fur:Lerp(P.lit, 0.3), -0.25), SOFT, A(rad(-40), side * -0.2, 0))
			egg("Smile", side * 0.09, -0.97, -1.5, 0.2, 0.05, 0.08, shade(L.fur:Lerp(P.lit, 0.3), -0.45), SOFT, A(0, side * -0.3, side * 0.42))
		end
	elseif kind == "moose" then
		-- (Long and soft, hanging over at the end.)
		egg("Snout", 0, -0.42, -0.9, 0.96, 0.92, 1.4, L.fur, nil, A(rad(-20), 0, 0))
		egg("Snout", 0, -0.68, -1.4, 1.14, 0.94, 0.94, muzzle, nil, A(rad(-26), 0, 0))
		for _, side in { -1, 1 } do
			egg("Nostril", side * 0.26, -0.56, -1.84, 0.17, 0.24, 0.1, shade(muzzle, -0.55), SOFT)
		end
	elseif kind == "dragon" then
		egg("Snout", 0, -0.3, -0.9, 1.12, 0.66, 1.2, L.fur, nil, A(rad(-6), 0, 0))
		egg("Chin", 0, -0.56, -0.82, 0.94, 0.42, 1.0, muzzle, SOFT)
		for _, side in { -1, 1 } do
			egg("Nostril", side * 0.24, -0.12, -1.4, 0.2, 0.18, 0.2, shade(L.fur, 0.14), SOFT)
			P.egg("Fang", side * 0.36, -0.6, -1.18, 0.13, 0.3, 0.13, Palette.White, SOFT)
		end
	elseif kind == "pig" then
		egg("Snout", 0, -0.3, -1.0, 0.86, 0.62, 0.46, muzzle)
		for _, side in { -1, 1 } do
			egg("Nostril", side * 0.17, -0.27, -1.22, 0.15, 0.24, 0.1, shade(muzzle, -0.45), SOFT)
			egg("Smile", side * 0.14, -0.68, -0.9, 0.3, 0.09, 0.12, shade(muzzle, -0.45), SOFT, A(0, 0, side * 0.42))
		end
	elseif kind == "koala" then
		egg("Snout", 0, -0.42, -0.84, 0.8, 0.5, 0.44, muzzle, SOFT)
		egg("Nose", 0, -0.14, -1.06, 0.46, 0.72, 0.32, rgb(48, 54, 74), { shine = 0.1, shadow = false })
		egg("Shine", -0.1, 0.02, -1.2, 0.12, 0.2, 0.08, rgb(150, 162, 190), SOFT)
	elseif kind == "bill" then
		egg("Bill", 0, -0.3, -1.12, 0.95, 0.26, 0.8, Palette.Orange)
		egg("Bill", 0, -0.42, -1.06, 0.78, 0.2, 0.62, shade(Palette.Orange, -0.12))
	elseif kind == "swan" then
		egg("Lore", 0, -0.08, -0.94, 0.5, 0.42, 0.3, rgb(40, 34, 46), SOFT)
		egg("Bill", 0, -0.24, -1.26, 0.5, 0.36, 1.0, rgb(250, 156, 50), { shine = 0.08, shadow = false }, A(rad(-8), 0, 0))
		egg("Bill", 0, -0.36, -1.3, 0.4, 0.2, 0.84, rgb(226, 124, 40), SOFT, A(rad(-4), 0, 0))
	elseif kind == "lamb" then
		egg("Snout", 0, -0.36, -0.86, 0.76, 0.54, 0.5, muzzle, SOFT)
		egg("Nose", 0, -0.22, -1.1, 0.26, 0.16, 0.12, rgb(240, 150, 150), SOFT)
		for _, side in { -1, 1 } do
			egg("Smile", side * 0.08, -0.4, -1.1, 0.18, 0.06, 0.08, rgb(196, 120, 118), SOFT, A(0, 0, side * 0.46))
		end
	elseif kind == "toucan" then
		-- (As big as the rest of the bird.)
		egg("Bill", 0, -0.14, -1.0, 0.7, 1.0, 0.7, muzzle, { shine = 0.06 })
		egg("Bill", 0, -0.1, -1.5, 0.62, 0.92, 1.7, Palette.Orange, { shine = 0.06 }, A(rad(-6), 0, 0))
		egg("Bill", 0, -0.2, -2.0, 0.56, 0.74, 1.5, Palette.Yellow, { shine = 0.06 }, A(rad(-16), 0, 0))
		egg("Bill", 0, -0.42, -2.52, 0.4, 0.5, 0.84, Palette.Ink, { shine = 0.06 }, A(rad(-34), 0, 0))
		egg("Smile", 0, -0.28, -1.62, 0.66, 0.06, 1.5, shade(Palette.Orange, -0.45), SOFT, A(rad(-12), 0, 0))
	elseif kind == "beak" then
		egg("Beak", 0, -0.24, -1.02, 0.4, 0.42, 0.5, Palette.Yellow, nil, A(rad(24), 0, 0))
		egg("Beak", 0, -0.4, -1.12, 0.24, 0.36, 0.26, Palette.Orange, SOFT, A(rad(-14), 0, 0))
	elseif kind == "hook" then
		-- (An eagle's: strong, and turned down at the end.)
		egg("Beak", 0, -0.2, -1.04, 0.56, 0.54, 0.86, Palette.Gold, METAL, A(rad(12), 0, 0))
		egg("Beak", 0, -0.42, -1.4, 0.3, 0.56, 0.32, shade(Palette.Gold, -0.18), METAL, A(rad(-10), 0, 0))
	elseif kind == "smile" then
		-- (Wide, and pleased with itself.)
		for k = -2, 2 do
			egg("Smile", k * 0.24, -0.4 + k * k * 0.045 + out * 0.8, -1.0 + k * k * 0.035 - out * 0.8, 0.3, 0.09, 0.14, shade(L.fur, -0.6), SOFT, A(0, k * -0.16, k * 0.2))
		end
	elseif kind ~= "mask" then
		for _, side in { -1, 1 } do
			egg("Smile", side * 0.13, -0.42, -0.96, 0.3, 0.09, 0.12, shade(L.fur, -0.5), SOFT, A(0, 0, side * 0.42))
		end
	end
	if L.nose then
		egg("Nose", 0, -0.3, -1.4, 0.46, 0.4, 0.34, L.nose, LIT)
	end
end

local function ears(P: PetPen.Pen, side: number)
	local L, egg = P.look, P.egg
	local kind, inner = L.ears, L.inner or L.belly
	local lean = A(0, 0, side * rad(-16))
	if kind == "cat" then
		egg("Ear", side * 0.12, 0.2, 0, 0.74, 1.15, 0.42, L.fur, nil, lean)
		egg("Ear", side * 0.12, 0.16, -0.14, 0.42, 0.78, 0.26, inner, SOFT, lean)
	elseif kind == "point" then
		-- (A fox's or a wolf's: big, and drawn up to a tip.)
		egg("Ear", side * 0.1, 0.24, 0, 0.86, 1.1, 0.42, L.fur, nil, lean)
		egg("Ear", side * 0.22, 0.72, 0, 0.5, 0.92, 0.34, if inner == Palette.Ink then inner else L.fur, nil, A(0, 0, side * rad(-14)))
		egg("Ear", side * 0.12, 0.3, -0.15, 0.48, 0.92, 0.26, if inner == Palette.Ink then L.belly else inner, SOFT, lean)
	elseif kind == "tuft" then
		-- (Tall and pointed, with a long dark tuft standing up from the tip.)
		egg("Ear", side * 0.14, 0.24, 0, 0.74, 1.28, 0.42, L.fur, nil, A(0, 0, side * rad(-18)))
		egg("Ear", side * 0.14, 0.2, -0.14, 0.4, 0.86, 0.26, inner, LIT, A(0, 0, side * rad(-18)))
		egg("Tuft", side * 0.46, 1.08, 0.02, 0.2, 0.96, 0.2, P.mark, SOFT, A(0, 0, side * rad(-24)))
	elseif kind == "feather" then
		-- (An owl's brows, sweeping up and out.)
		egg("Ear", side * 0.02, 0.14, -0.3, 0.5, 1.5, 0.46, L.fur, nil, A(rad(12), 0, side * rad(-42)))
		egg("Ear", side * 0.06, 0.12, -0.5, 0.26, 1.2, 0.3, inner, SOFT, A(rad(12), 0, side * rad(-42)))
	elseif kind == "koala" then
		egg("Ear", side * 0.5, -0.1, 0, 1.4, 1.36, 0.5, L.fur)
		for k = -1, 1 do
			egg("Ear", side * (0.6 + math.abs(k) * -0.06), -0.12 + k * 0.3, -0.18, 0.84, 0.46, 0.3, inner, SOFT, A(0, 0, side * k * 0.5))
		end
	elseif kind == "bunny" or (kind == "lop" and side < 0) then
		egg("Ear", side * 0.1, 0.72, 0, 0.62, 1.95, 0.38, L.fur, nil, A(0, 0, side * rad(-14)))
		egg("Ear", side * 0.1, 0.7, -0.13, 0.34, 1.5, 0.24, inner, SOFT, A(0, 0, side * rad(-14)))
	elseif kind == "lop" then
		-- (The other one never would stand up.)
		egg("Ear", 0.06, 0.36, 0, 0.6, 1.2, 0.38, L.fur, nil, A(0, 0, rad(-20)))
		egg("Ear", 0.52, 0.52, -0.12, 0.58, 1.3, 0.34, L.fur, nil, A(0, 0, rad(-128)))
		egg("Ear", 0.54, 0.46, -0.26, 0.32, 0.92, 0.2, inner, SOFT, A(0, 0, rad(-128)))
	elseif kind == "hare" then
		egg("Ear", side * -0.1, 1.0, 0.1, 0.56, 2.5, 0.36, L.fur, nil, A(rad(8), 0, side * rad(-7)))
		egg("Ear", side * -0.1, 0.96, -0.03, 0.3, 1.9, 0.24, inner, SOFT, A(rad(8), 0, side * rad(-7)))
		egg("Ear", side * 0.04, 2.0, 0.26, 0.34, 0.6, 0.3, P.dark, SOFT, A(rad(8), 0, side * rad(-7)))
	elseif kind == "round" then
		egg("Ear", side * 0.14, 0.04, 0, 0.8, 0.8, 0.42, if L.marks == "mask" or L.marks == "patches" then P.mark else L.fur)
		egg("Ear", side * 0.14, 0.02, -0.13, 0.46, 0.46, 0.26, inner, SOFT)
	elseif kind == "flop" then
		egg("Ear", side * 0.42, -0.42, 0, 0.5, 1.15, 0.7, if L.marks == "patch" then P.mark else P.dark, nil, A(0, 0, side * rad(24)))
	elseif kind == "pig" then
		egg("Ear", side * 0.06, 0.06, -0.2, 0.74, 0.86, 0.3, L.fur, nil, A(rad(-26), 0, side * rad(-24)))
		egg("Ear", side * 0.04, -0.12, -0.44, 0.5, 0.56, 0.22, inner, SOFT, A(rad(-58), 0, side * rad(-24)))
	elseif kind == "deer" then
		-- (Leaves, held out to the sides.)
		egg("Ear", side * 0.52, -0.02, 0.05, 1.3, 0.62, 0.36, L.fur, nil, A(0, side * rad(14), side * rad(20)))
		egg("Ear", side * 0.56, -0.02, -0.1, 0.94, 0.38, 0.22, inner, SOFT, A(0, side * rad(14), side * rad(20)))
	elseif kind == "lamb" then
		-- (Out to the sides, and a little sorry for themselves.)
		egg("Ear", side * 0.62, -0.42, 0, 1.2, 0.56, 0.36, L.fur, nil, A(0, side * rad(10), side * rad(-20)))
		egg("Ear", side * 0.66, -0.46, -0.12, 0.84, 0.32, 0.2, inner, SOFT, A(0, side * rad(10), side * rad(-20)))
	elseif kind == "horse" then
		egg("Ear", side * -0.1, 0.3, 0, 0.44, 0.96, 0.36, L.fur, nil, A(0, 0, side * rad(-12)))
		egg("Ear", side * -0.1, 0.28, -0.13, 0.24, 0.66, 0.2, inner, SOFT, A(0, 0, side * rad(-12)))
	elseif kind == "bat" then
		egg("Ear", side * 0.22, 0.46, 0, 1.08, 1.7, 0.4, L.fur, nil, A(0, 0, side * rad(-24)))
		egg("Ear", side * 0.22, 0.4, -0.14, 0.68, 1.2, 0.26, inner, SOFT, A(0, 0, side * rad(-24)))
	elseif kind == "frill" then
		-- (Gills: three soft feathers a side.)
		for k = -1, 1 do
			local turn = A(0, 0, side * rad(30 * k + 10))
			local p = turn * CF(side * 0.6, 0, 0)
			egg("Stalk", p.X, p.Y, p.Z + 0.1, 1.3, 0.26, 0.24, inner, nil, turn)
			egg("Frill", p.X * 1.3, p.Y * 1.3, p.Z + 0.14, 0.9, 0.5, 0.12, shade(inner, -0.16), SOFT, turn)
		end
	elseif kind == "fin" then
		-- (A dragon's: webbed, swept back.)
		for k = 0, 2 do
			egg("Frill", side * (0.5 + k * 0.08), 0.1 - k * 0.42, 0.24, 1.15 - k * 0.16, 0.3, 0.2, if k == 1 then shade(inner, 0.2) else inner, METAL, A(0, side * rad(-36), side * rad(38 - k * 26)))
		end
	end
end

local function antlers(P: PetPen.Pen, wood: Color3, points: { { Vector3 } }, ends: (Vector3, number) -> ())
	for _, x in { -1, 1 } do
		local n = 0
		for _, line in points do
			for k = 1, #line - 1 do
				P.bone("Horn", V(line[k].X * x, line[k].Y, line[k].Z), V(line[k + 1].X * x, line[k + 1].Y, line[k + 1].Z), 0.27 - k * 0.03, wood, METAL)
			end
			n += 1
			local e = line[#line]
			ends(V(e.X * x, e.Y, e.Z), n)
		end
	end
end

local function horns(P: PetPen.Pen)
	local L, egg, bone = P.look, P.egg, P.bone
	local kind = L.horns
	if kind == "antlers" then
		-- (A stag's: wide, and forked, lit at every point.)
		antlers(P, Palette.Gold, {
			{ V(0.42, -0.1, 0), V(0.86, 0.66, 0.1), V(1.34, 1.2, 0.05), V(1.3, 2.0, -0.1) },
			{ V(0.78, 0.5, 0.05), V(0.6, 1.5, -0.2) },
			{ V(1.3, 1.1, 0.05), V(2.0, 1.6, 0) },
		}, function(e, _)
			egg("Bud", e.X, e.Y, e.Z, 0.3, 0.3, 0.3, L.accent, LIT)
		end)
	elseif kind == "swept" then
		-- (A qilin's: back over the neck, like branches in a wind.)
		antlers(P, Palette.Gold, {
			{ V(0.4, -0.1, 0), V(0.6, 0.62, 0.5), V(0.78, 1.0, 1.2), V(0.7, 1.6, 1.8) },
			{ V(0.58, 0.55, 0.45), V(0.72, 1.36, 0.3) },
			{ V(0.76, 0.98, 1.15), V(1.24, 1.1, 1.75) },
		}, function(e, _)
			egg("Bud", e.X, e.Y, e.Z, 0.24, 0.24, 0.24, L.accent, LIT)
		end)
	elseif kind == "lights" then
		-- (Lanterns, hung from every branch.)
		antlers(P, rgb(214, 184, 140), {
			{ V(0.4, -0.1, 0), V(0.85, 0.75, 0.05), V(0.95, 1.7, 0.1) },
			{ V(0.85, 0.75, 0.05), V(1.62, 1.12, 0.05) },
			{ V(0.66, 0.38, 0.02), V(1.36, 0.42, -0.12) },
		}, function(e, n)
			egg("Cap", e.X, e.Y - 0.02, e.Z, 0.22, 0.14, 0.22, Palette.Gold, METAL)
			egg("Lamp", e.X, e.Y - 0.24, e.Z, 0.32, 0.42, 0.32, if n == 2 then L.accent else rgb(255, 150, 90), LIT)
		end)
	elseif kind == "leaves" then
		-- (A moose's: great flat hands, edged with red leaves.)
		local wood = rgb(178, 138, 98)
		for _, x in { -1, 1 } do
			bone("Horn", V(x * 0.4, -0.2, 0), V(x * 1.2, 0.4, 0.1), 0.34, wood)
			egg("Palm", x * 1.6, 0.84, 0.1, 1.5, 1.0, 0.24, wood, nil, A(0, x * -0.3, x * 0.7))
			for k = 0, 3 do
				local a = rad(100 - k * 34)
				local e = V(x * (1.55 + math.cos(a) * 0.84), 0.92 + math.sin(a) * 0.8, 0.1 - math.cos(a) * 0.2)
				bone("Horn", V(x * 1.6, 0.9, 0.1), e, 0.2, wood)
				egg("Leaf", e.X, e.Y + 0.08, e.Z, 0.44, 0.56, 0.16, if k % 2 == 0 then L.accent else rgb(206, 60, 36), SOFT, A(0, 0, x * (a - math.pi / 2)))
			end
		end
	elseif kind == "crown" then
		P.hoop("Crown", 1.12, 0.2, CF(0, 0.08, 0.15), Palette.Gold, 10)
		for k = 1, 5 do
			local a = k / 5 * math.pi * 2
			egg("Crown", math.sin(a) * 0.54, 0.34, math.cos(a) * 0.54 + 0.15, 0.26, 0.72, 0.26, Palette.Gold, METAL)
			egg("Gem", math.sin(a) * 0.54, 0.72, math.cos(a) * 0.54 + 0.15, 0.2, 0.22, 0.2, L.gem or L.accent, LIT)
		end
	elseif kind == "twin" then
		-- (Long, swept back, glowing at the tips.)
		for _, side in { -1, 1 } do
			local last = V(side * 0.5, -0.1, -0.05)
			for k = 1, 4 do
				local t = k / 4
				local to = V(side * (0.5 + t * 0.55), -0.1 + math.sin(t * 1.7) * 0.95, -0.05 + t * 1.25)
				bone("Horn", last, to, 0.46 - t * 0.24, if k == 4 then L.accent else shade(L.fur, 0.16 + t * 0.3), if k == 4 then LIT else METAL)
				last = to
			end
			egg("Horn", side * 0.98, -0.32, 0.1, 0.24, 0.62, 0.24, shade(L.fur, 0.3), METAL, A(rad(50), 0, side * -0.9))
		end
	elseif kind == "ice" then
		-- (Cut crystal, not horn.)
		for _, side in { -1, 1 } do
			for k, h in { { 0.34, 1.7, -16, 26 }, { 0.72, 1.1, -40, 14 }, { 0.98, 0.7, -66, 4 } } do
				local turn = A(rad(h[4]), 0, side * rad(h[3]))
				local p = CF(side * h[1], -0.16 * k + 0.1, 0.05 * k) * turn * CF(0, h[2] / 2, 0)
				P.block("Ice", p.X, p.Y, p.Z, 0.3, h[2], 0.3, if k == 2 then L.accent else shade(L.accent, 0.35), PetPen.ICE, turn * A(0, rad(45), 0))
			end
		end
	elseif kind == "unicorn" then
		-- (A long one, wound in gold.)
		local turn = A(rad(-24), 0, 0)
		for k = 0, 6 do
			local p = turn * CF(0, 0.06 + k * 0.3, -0.42)
			local size = 0.48 - k * 0.06
			egg("Horn", p.X, p.Y, p.Z, size, 0.5, size, if k == 6 then L.accent elseif k % 2 == 0 then Palette.Gold else shade(Palette.Gold, 0.5), if k == 6 then LIT else METAL, turn * A(0, 0, 0.3))
		end
	elseif kind == "ram" then
		for _, side in { -1, 1 } do
			-- (From the brow, up and back, down behind the ear, and round to the front.)
			for k = 0, 8 do
				local t = k / 8
				local a = rad(75 + t * 330)
				local out = 0.86 - t * 0.46
				local size = 0.8 - t * 0.44
				egg("Horn", side * (0.92 + t * 0.62), -0.55 + math.sin(a) * out, 0.12 - math.cos(a) * out, size, size, size, if k == 8 then L.accent elseif k % 2 == 0 then rgb(222, 200, 152) else rgb(188, 160, 108), if k == 8 then LIT else METAL)
			end
		end
	elseif kind == "feelers" then
		-- (Up and out from the brow, curling over, lit at the ends.)
		for _, side in { -1, 1 } do
			local points = {}
			for k = 0, 5 do
				local t = k / 5
				points[k + 1] = V(side * (0.3 + t * 0.95), -0.25 + math.sin(t * 2) * 1.35, -0.35 - t * 0.35)
			end
			P.chain("Feeler", points, 0.15, 0.11, shade(L.fur, -0.3))
			local last = points[6]
			egg("Bead", last.X, last.Y, last.Z, 0.26, 0.26, 0.26, L.accent, LIT)
		end
	elseif kind == "combs" then
		-- (A moth's: broad and feathery.)
		for _, side in { -1, 1 } do
			local turn = A(rad(-22), 0, side * rad(-50))
			local p = CF(side * 0.3, -0.2, -0.3) * turn * CF(0, 0.86, 0)
			egg("Comb", p.X, p.Y, p.Z, 0.72, 1.7, 0.1, shade(L.accent, 0.1), SOFT, turn)
			egg("Feeler", p.X, p.Y, p.Z, 0.13, 1.84, 0.16, shade(L.fur, -0.3), SOFT, turn)
		end
	elseif kind == "spout" then
		-- (A little fountain of light, falling in drops.)
		for k = 0, 2 do
			egg("Spout", 0, 0.05 + k * 0.32, 0.1, 0.26 + k * 0.05, 0.5, 0.26 + k * 0.05, L.accent:Lerp(Palette.White, k * 0.25), { material = Neon, fade = 0.15, shadow = false })
		end
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			for n = 0, 1 do
				egg("Drop", math.sin(a) * (0.36 + n * 0.42), 1.16 - n * 0.24, 0.1 + math.cos(a) * (0.36 + n * 0.42), 0.26 - n * 0.05, 0.3 - n * 0.02, 0.26 - n * 0.05, L.accent:Lerp(Palette.White, 0.4), { material = Neon, fade = n * 0.25, shadow = false })
			end
		end
	elseif kind == "plume" then
		for k = -1, 1 do
			bone("Quill", V(k * 0.12, -0.1, -0.1), V(k * 0.5, 0.86 - math.abs(k) * 0.12, 0.12), 0.11, L.fur)
			egg("Bead", k * 0.54, 0.98 - math.abs(k) * 0.14, 0.13, 0.36, 0.44, 0.2, L.accent, LIT)
		end
	elseif kind == "flames" then
		-- (A crest of fire, standing up from the brow and lit inside.)
		for k = 0, 3 do
			local tall = 1.7 - math.abs(k - 1) * 0.34
			local turn = A(rad(18 + k * 26), 0, 0)
			local p = CF(0, -0.35, 0.2 + k * 0.24) * turn * CF(0, tall * 0.5, 0)
			egg("Crest", p.X, p.Y, p.Z, 0.5, tall, 0.56, (L.crest or { L.accent })[1], METAL, turn)
			egg("Flame", p.X, p.Y + 0.05, p.Z - 0.12, 0.26, tall * 0.76, 0.42, (L.crest or { L.accent, L.accent })[2], LIT, turn)
		end
	end
end

-- Something on the head.
local function hat(P: PetPen.Pen)
	local L, egg = P.look, P.egg
	if L.top == "sprig" then
		for k = -1, 1 do
			egg("Leaf", 0.5 + k * 0.24, 0.14 + (1 - math.abs(k)) * 0.16, -0.42, 0.24, 0.66, 0.12, if k == 0 then shade(L.accent, 0.16) else L.accent, SOFT, A(0, 0, -k * 0.75 - 0.2))
		end
		egg("Bud", 0.5, -0.1, -0.52, 0.24, 0.24, 0.2, rgb(255, 226, 150), SOFT)
	elseif L.top == "flowers" then
		for k = 0, 6 do
			local a = (k / 7 + 0.07) * math.pi * 2
			local x, z = math.sin(a) * 0.76, math.cos(a) * 0.7 + 0.05
			for n = 0, 2 do
				local b = n * math.pi * 2 / 3
				egg("Petal", x + math.sin(b) * 0.14, -0.2, z + math.cos(b) * 0.14, 0.32, 0.18, 0.32, if k % 2 == 0 then rgb(250, 222, 228) else L.accent, SOFT)
			end
			egg("Heart", x, -0.1, z, 0.18, 0.15, 0.18, Palette.Yellow, LIT)
		end
	elseif L.top == "pumpkin" then
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			egg("Pumpkin", math.sin(a) * 0.24, 0.12, math.cos(a) * 0.24 - 0.02, 0.56, 0.62, 0.56, if k % 2 == 0 then rgb(236, 124, 36) else rgb(214, 102, 26))
		end
		egg("Stem", 0.04, 0.5, 0, 0.15, 0.34, 0.15, rgb(80, 120, 52), nil, A(0, 0, -0.3))
		for _, x in { -0.16, 0.16 } do
			P.stone("Face", x, 0.18, -0.5, 0.13, rgb(255, 226, 120))
		end
		egg("Face", 0, 0.0, -0.49, 0.3, 0.09, 0.12, rgb(255, 226, 120), LIT)
	end
end

-- (For a body with no head of its own to put them on.)
function PetFace.crown(P: PetPen.Pen)
	horns(P)
	hat(P)
end

-- The eyes: big and dark, a ring of colour in them, lighter at the foot where the light comes through.
-- (For the bodies that have no head of their own: Models/PetFinest.) `apart`: from the middle to each.
function PetFace.eyes(P: PetPen.Pen, at: CFrame, size: number, apart: number)
	local L, egg = P.look, P.egg
	P.joint("eyes", at, size)
	local iris = if P.finish then P.lit else L.iris or (if L.fur.R > L.fur.B + 0.06 then rgb(134, 84, 48) else L.fur:Lerp(rgb(70, 92, 150), 0.6))
	local bright = P.finish ~= nil or L.iris ~= nil
	local main = Palette.Rarity[P.pet.rarity].main
	for _, x in { -apart, apart } do
		egg("Eye", x, 0, 0.03, 0.56, 0.78, 0.3, Palette.Ink, { shine = 0.1, shadow = false })
		egg("Iris", x, -0.06, -0.035, 0.44, 0.6, 0.25, if P.finish then iris else iris:Lerp(if bright then main else Palette.Ink, 0.22), { shine = 0.05, shadow = false })
		egg("Pupil", x, 0.03, -0.075, 0.3, 0.44, 0.22, Palette.Ink, { shine = 0.1, shadow = false })
		egg("Iris", x, -0.215, -0.095, 0.27, 0.15, 0.15, iris:Lerp(Palette.White, 0.3), if bright then LIT else SOFT)
		egg("Glint", x + 0.09, 0.18, -0.15, 0.2, 0.24, 0.12, Palette.White, LIT)
		if P.show >= 1 then
			egg("Glint", x - 0.1, -0.08, -0.17, 0.1, 0.11, 0.1, Palette.White, LIT)
		end
		if P.show >= 2 then
			-- (Lashes.)
			local side = if x < 0 then -1 else 1
			egg("Lash", x + side * 0.27, 0.24, -0.02, 0.24, 0.1, 0.1, Palette.Ink, SOFT, A(0, side * -0.4, side * 0.55))
		end
	end
end

-- What makes a face of it, and not just a ball with eyes on: brows, soft fur at the cheeks and a tuft between
-- the ears. (`soft`: what kind of snout has fur round it. Birds, fish and dragons don't.)
local FURRY: { [string]: boolean } = { cat = true, big = true, wolf = true, fox = true, koala = true, lamb = true, deer = true }
-- (Each its own temper: how its brows lean. Up in the middle is a dear; down in the middle means business.)
local BROWS: { [string]: number } = { panther = -0.34, lion = -0.2, tiger = -0.26, stag = -0.12, wolf = -0.28, dragon = -0.36, glacier = -0.2, griffin = -0.3, eclipse = -0.24, nova = -0.12, raven = -0.3, kraken = -0.3, qilin = -0.16, leopard = -0.22, ram = -0.2, raccoon = -0.22, fox = -0.12 }
local function fluff(P: PetPen.Pen, S: Shape, bird: boolean)
	local L, egg = P.look, P.egg
	local fair = PetPen.light(L.fur)
	local top = S.eyes.Y + 0.5
	if L.snout ~= "horse" then
		local lean = BROWS[P.pet.id] or 0.2
		-- (On a dark face they're lighter than it, so they still show.)
		local hair = if fair < 0.3 then shade(L.fur, 0.3) else shade(L.fur, -0.42)
		for _, side in { -1, 1 } do
			egg("Brow", side * S.eyes.X * 0.98, top, S.eyes.Z + (if bird then 0.12 else 0.08), 0.34, 0.11, 0.16, hair, SOFT, A(rad(-20), side * -0.42, side * -lean))
		end
	end
	if L.snout and FURRY[L.snout] and not L.ruff then
		-- (Two soft points a side, sweeping down and back.)
		local tone = if L.muzzle or L.belly then L.fur:Lerp(L.muzzle or L.belly, 0.3) else L.fur
		for _, side in { -1, 1 } do
			for k = 0, 1 do
				egg("Cheek", side * (S.head.X * 0.48 - k * 0.07), -0.32 - k * 0.24, -0.02 - k * 0.08, 0.74 - k * 0.12, 0.3, 0.54, tone, SOFT, A(0, side * 0.3, side * (-0.36 - k * 0.3)))
			end
		end
	end
	if not L.tuft and not L.horns and not L.top and not L.gem and L.marks ~= "stripes" and L.marks ~= "rosettes" and (bird or L.snout and FURRY[L.snout]) then
		for k = -1, 1 do
			egg("Tuft", k * 0.15, S.head.Y / 2 + 0.02 - math.abs(k) * 0.07, -0.16, 0.2, 0.46 - math.abs(k) * 0.12, 0.22, shade(L.fur, 0.08), SOFT, A(rad(-24), 0, -k * 0.6))
		end
	end
end

function PetFace.blush(P: PetPen.Pen, x: number, y: number, z: number)
	local fair = PetPen.light(P.look.fur) > 0.35
	for _, side in { -1, 1 } do
		P.egg("Blush", side * x, y, z, 0.42, 0.24, 0.16, P.look.fur:Lerp(rgb(255, 122, 138), if fair then 0.55 else 0.4), SOFT, A(0, side * -0.86, 0))
	end
end

-- The whole of it. `at`: the middle of the head, and which way it looks.
function PetFace.build(P: PetPen.Pen, at: CFrame, size: number, shape: string?)
	local L, egg = P.look, P.egg
	local S = SHAPES[shape or "ball"]
	P.joint("head", at, size)
	egg("Head", 0, 0, 0, S.head.X, S.head.Y, S.head.Z, L.fur)
	local c = S.cheeks
	if c then
		egg("Cheeks", 0, c[1], c[2], c[3], c[4], c[5], L.fur, SOFT)
	end
	if L.tuft then
		-- (A tuft of hair, falling forward.)
		for k = -1, 1 do
			egg("Tuft", k * 0.17, S.head.Y / 2 - math.abs(k) * 0.05, -0.4, 0.24, 0.58 - math.abs(k) * 0.12, 0.26, shade(L.fur, 0.1), SOFT, A(rad(-38), 0, -k * 0.5))
		end
	end
	if L.gem then
		P.jewel(0, S.head.Y * 0.31, -S.head.Z * 0.43, 0.36, P.deep(L.gem), A(rad(30), 0, 0))
	end
	markings(P, shape == "bird")
	if L.blush ~= false then
		PetFace.blush(P, S.head.X * 0.41, -0.34, -S.head.Z * 0.33)
	end
	snout(P, if shape == "flat" then 0.22 else 0)
	fluff(P, S, shape == "bird")
	PetFace.eyes(P, at * CF(V(0, S.eyes.Y, S.eyes.Z) * size), size, S.eyes.X)
	if L.ears ~= "none" then
		for _, side in { -1, 1 } do
			P.joint(if side < 0 then "earL" else "earR", at * CF(V(side * S.ears.X, S.ears.Y, S.ears.Z) * size), size)
			ears(P, side)
		end
	end
	if L.horns or L.top then
		P.joint("horns", at * CF(S.horns * size), size)
		horns(P)
		hat(P)
	end
end

return PetFace
