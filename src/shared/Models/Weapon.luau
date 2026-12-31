--!strict
-- The weapons, each a joke you can recognise at a glance. Built round their grip: the hand is at
-- `at`, and the weapon points up its Y axis (forward, -Z, is the way it hits).

local Again = require(script.Parent.Again)
local Kit = require(script.Parent.Parent.Kit)
local Mastery = require(script.Parent.Parent.Mastery)
local Palette = require(script.Parent.Parent.Palette)

local Weapon = {}

local BUILD: { [string]: (m: Model, at: CFrame) -> () } = {}

-- The Slugger: a fat wooden bat with a taped grip and studs round its barrel.
function BUILD.Bat(m: Model, at: CFrame)
	Kit.cylinder(m, "Handle", 0.42, 1.7, at * CFrame.new(0, 0.1, 0), Palette.Ink)
	Kit.ball(m, "Knob", 0.66, at * CFrame.new(0, -0.8, 0), Palette.WoodDark)
	local wood = Color3.fromRGB(206, 152, 92)
	local stripes = { wood, wood, wood, Palette.Red, wood }
	for k, c in stripes do
		Kit.cylinder(m, "Barrel", 0.62 + k * 0.13, 0.62, at * CFrame.new(0, 0.95 + k * 0.6, 0), c, { shine = 0.04 })
	end
	Kit.egg(m, "Tip", Vector3.new(1.26, 0.8, 1.26), at * CFrame.new(0, 4.25, 0), wood)
	for k = 1, 6 do
		Kit.cylinder(m, "Stud", 0.32, 0.18, at * CFrame.new(0, 3.35, 0) * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(0, 0, -0.58) * CFrame.Angles(math.rad(90), 0, 0), Palette.Lilac, { shadow = false, shine = 0.15 })
	end
end

-- The Mega Slap: an enormous foam hand.
function BUILD.Slap(m: Model, at: CFrame)
	local skin, dark = Palette.Yellow, Palette.Red
	Kit.cylinder(m, "Handle", 0.5, 1.5, at, Palette.Ink)
	Kit.cylinder(m, "Cuff", 1.5, 0.55, at * CFrame.new(0, 0.95, 0), Palette.Blue)
	Kit.egg(m, "Palm", Vector3.new(3.1, 2.9, 1.25), at * CFrame.new(0, 2.35, 0), skin)
	for _, f in { { -1.02, 1.0, 0.2 }, { -0.36, 1.4, 0.06 }, { 0.34, 1.35, -0.08 }, { 1.0, 0.95, -0.24 } } do
		local root = at * CFrame.new(f[1], 3.05, 0) * CFrame.Angles(0, 0, f[3])
		Kit.cylinder(m, "Finger", 0.76, f[2], root * CFrame.new(0, f[2] / 2, 0), skin)
		Kit.ball(m, "Finger", 0.78, root * CFrame.new(0, f[2], 0), skin)
	end
	Kit.egg(m, "Thumb", Vector3.new(0.92, 1.9, 0.92), at * CFrame.new(1.5, 2.2, 0) * CFrame.Angles(0, 0, math.rad(-52)) * CFrame.new(0, 0.45, 0), skin)
	-- A target on the palm, so everyone knows which side lands.
	Kit.cylinder(m, "Ring", 1.45, 0.12, at * CFrame.new(0, 2.35, -0.55) * CFrame.Angles(math.rad(90), 0, 0), Palette.White, { shadow = false })
	Kit.cylinder(m, "Ring", 1.0, 0.16, at * CFrame.new(0, 2.35, -0.56) * CFrame.Angles(math.rad(90), 0, 0), dark, { shadow = false })
	Kit.cylinder(m, "Ring", 0.5, 0.2, at * CFrame.new(0, 2.35, -0.57) * CFrame.Angles(math.rad(90), 0, 0), Palette.White, { shadow = false })
end

-- The Squeaky Hammer: a concertina between two bright caps.
function BUILD.Squeaker(m: Model, at: CFrame)
	Kit.cylinder(m, "Handle", 0.4, 2.6, at * CFrame.new(0, 0.5, 0), Palette.Ink)
	Kit.ball(m, "Knob", 0.6, at * CFrame.new(0, -0.85, 0), Palette.Red)
	local head = at * CFrame.new(0, 2.35, 0) * CFrame.Angles(math.rad(90), 0, 0)
	for k = -2, 2 do
		Kit.cylinder(m, "Fold", if k % 2 == 0 then 1.35 else 1.1, 0.26, head * CFrame.new(0, k * 0.25, 0), if k % 2 == 0 then Palette.Yellow else Palette.Orange)
	end
	for _, side in { -1, 1 } do
		Kit.cylinder(m, "Cap", 1.62, 0.55, head * CFrame.new(0, side * 0.92, 0), Palette.Red, { shine = 0.06 })
		Kit.cylinder(m, "Face", 1.1, 0.12, head * CFrame.new(0, side * 1.24, 0), Palette.shade(Palette.Red, 0.3), { shadow = false })
	end
end

-- The Spring Glove: a boxing glove at the end of a coil (which shoots out when it punches).
function BUILD.Glove(m: Model, at: CFrame)
	Kit.cylinder(m, "Handle", 0.5, 1.3, at, Palette.Ink)
	Kit.block(m, "Box", Vector3.new(1.1, 0.9, 1.1), at * CFrame.new(0, 0.95, 0), Palette.StoneDark, { studs = "FKLR" })
	for k = 0, 4 do
		Kit.cylinder(m, "Coil", 0.72, 0.13, at * CFrame.new(0, 1.55 + k * 0.24, 0) * CFrame.Angles(math.rad(9), 0, 0), Palette.Cloud, { shine = 0.2 })
	end
	local fist = at * CFrame.new(0, 3.45, 0)
	Kit.cylinder(m, "Cuff", 1.25, 0.5, fist * CFrame.new(0, -0.75, 0), Palette.White)
	Kit.egg(m, "Fist", Vector3.new(1.75, 1.9, 1.7), fist * CFrame.new(0, 0.2, 0), Palette.Red, { shine = 0.08 })
	Kit.egg(m, "Knuckles", Vector3.new(1.85, 0.95, 1.5), fist * CFrame.new(0, 0.72, -0.18), Palette.shade(Palette.Red, 0.12), { shine = 0.08 })
	Kit.egg(m, "Thumb", Vector3.new(0.7, 1.25, 0.7), fist * CFrame.new(0.92, 0.05, -0.2) * CFrame.Angles(0, 0, math.rad(12)), Palette.shade(Palette.Red, 0.12), { shine = 0.08 })
end

-- The Pancake Pan, breakfast included.
function BUILD.Pan(m: Model, at: CFrame)
	Kit.cylinder(m, "Handle", 0.42, 2, at * CFrame.new(0, 0.25, 0), Palette.WoodDark)
	Kit.cylinder(m, "Neck", 0.3, 0.6, at * CFrame.new(0, 1.45, 0), Palette.Ink)
	local pan = at * CFrame.new(0, 3, 0) * CFrame.Angles(math.rad(90), 0, 0)
	Kit.cylinder(m, "Pan", 2.9, 0.4, pan, Color3.fromRGB(58, 64, 78), { shine = 0.12 })
	Kit.cylinder(m, "Rim", 3.05, 0.2, pan * CFrame.new(0, 0.22, 0), Color3.fromRGB(96, 104, 122), { shine = 0.12 })
	Kit.cylinder(m, "Pancake", 2.2, 0.26, pan * CFrame.new(0, 0.42, 0), Color3.fromRGB(240, 178, 96))
	Kit.cylinder(m, "Top", 1.95, 0.1, pan * CFrame.new(0, 0.54, 0), Color3.fromRGB(255, 212, 132), { shadow = false })
	Kit.block(m, "Butter", Vector3.new(0.6, 0.26, 0.6), pan * CFrame.new(0.15, 0.7, 0.1) * CFrame.Angles(0, 0.5, 0), Palette.Yellow)
	Kit.egg(m, "Syrup", Vector3.new(1.1, 0.16, 0.8), pan * CFrame.new(-0.2, 0.6, -0.2), Color3.fromRGB(190, 92, 40), { shine = 0.15, shadow = false })
end

-- The Moonblade: a crescent of moonlight on a slate grip, with gold where they meet.
function BUILD.Moon(m: Model, at: CFrame)
	local steel, glow = Color3.fromRGB(206, 214, 240), Color3.fromRGB(112, 146, 255)
	Kit.cylinder(m, "Handle", 0.4, 1.5, at, Palette.Slate)
	for k = -1, 1 do
		Kit.cylinder(m, "Wrap", 0.46, 0.14, at * CFrame.new(0, k * 0.4, 0), Palette.Ink, { shadow = false })
	end
	Kit.ball(m, "Knob", 0.62, at * CFrame.new(0, -0.9, 0), Palette.Gold, { shine = 0.15 })
	Kit.egg(m, "Guard", Vector3.new(0.5, 0.42, 1.7), at * CFrame.new(0, 0.95, 0), Palette.Gold, { shine = 0.15 })
	Kit.ball(m, "Stone", 0.5, at * CFrame.new(0, 0.95, 0), glow, { material = Enum.Material.Neon, shadow = false })
	-- (The curve bends back at the tip, away from what it hits: the edge is the lit side. The edge and
	-- the back are strips laid along it, so both run smooth from the guard to the point.)
	local n = 11
	local function across(t: number): CFrame
		return at * CFrame.new(0, 1.2 + t * 3.7 - t * t * 0.45, t * t * 1.5 - 0.1) * CFrame.Angles(math.atan2(3 * t, 3.7 - 0.9 * t), 0, 0)
	end
	local function wide(t: number): number
		return 1.2 * math.sqrt(1 - t) * (0.55 + 0.9 * t)
	end
	local function strip(name: string, a: Vector3, b: Vector3, thick: number, deep: number, colour: Color3, look: Kit.Look)
		Kit.block(m, name, Vector3.new(thick, deep, (b - a).Magnitude + 0.06), CFrame.lookAt((a + b) / 2, b, at.LookVector), colour, look)
	end
	for k = 0, n - 1 do
		local t, u = k / n, (k + 1) / n
		local a, b = across(t), across(u)
		local mid = math.max(0.1, (wide(t) + wide(u)) / 2 - 0.06)
		Kit.block(m, "Blade", Vector3.new(0.2 - (k % 2) * 0.01, (b.Position - a.Position).Magnitude + 0.1, mid), across((t + u) / 2), steel, { shine = 0.25 })
		strip("Edge", a * Vector3.new(0, 0, -wide(t) / 2), b * Vector3.new(0, 0, -wide(u) / 2), 0.12, 0.16, glow, { material = Enum.Material.Neon, shadow = false })
		strip("Back", a * Vector3.new(0, 0, wide(t) / 2), b * Vector3.new(0, 0, wide(u) / 2), 0.26, 0.14, Color3.fromRGB(104, 116, 190), { shine = 0.25, shadow = false })
		-- (A line let into the flat of it.)
		if k > 0 and k < n - 2 then
			strip("Line", a * Vector3.new(0, 0, wide(t) * 0.12), b * Vector3.new(0, 0, wide(u) * 0.12), 0.24, 0.1, Color3.fromRGB(146, 160, 226), { shadow = false })
		end
	end
end

-- The Storm Hammer: a great slate head banded in gold, with the storm shut up inside it.
function BUILD.Storm(m: Model, at: CFrame)
	local bolt = Color3.fromRGB(150, 200, 255)
	Kit.cylinder(m, "Handle", 0.44, 3.1, at * CFrame.new(0, 0.7, 0), Palette.WoodDark)
	for k = 0, 2 do
		Kit.cylinder(m, "Wrap", 0.52, 0.2, at * CFrame.new(0, -0.45 + k * 0.45, 0), Palette.Ink, { shadow = false })
	end
	Kit.cylinder(m, "Cap", 0.66, 0.3, at * CFrame.new(0, -0.95, 0), Palette.Gold, { shine = 0.15 })
	Kit.cylinder(m, "Collar", 0.8, 0.4, at * CFrame.new(0, 2.05, 0), Palette.Gold, { shine = 0.15 })
	local head = at * CFrame.new(0, 3, 0)
	Kit.block(m, "Head", Vector3.new(1.5, 1.5, 2.1), head, Palette.Slate, { shine = 0.06 })
	Kit.block(m, "Core", Vector3.new(1.58, 0.42, 1.5), head, bolt, { material = Enum.Material.Neon, shadow = false })
	Kit.block(m, "Rib", Vector3.new(1.66, 1.62, 0.3), head, Palette.Gold, { shine = 0.15 })
	for _, s in { -1, 1 } do
		Kit.block(m, "Band", Vector3.new(1.72, 1.72, 0.26), head * CFrame.new(0, 0, s * 0.88), Palette.Gold, { shine = 0.15 })
		Kit.block(m, "Face", Vector3.new(1.86, 1.86, 0.5), head * CFrame.new(0, 0, s * 1.24), Palette.SlateLight, { shine = 0.08 })
		Kit.block(m, "Plate", Vector3.new(1.3, 1.3, 0.1), head * CFrame.new(0, 0, s * 1.5), Palette.Deep, { shadow = false })
		-- A bolt cut into each side.
		local side = head * CFrame.new(s * 0.86, 0, 0)
		for k, p in { { 0.3, 0.12, 0.5 }, { 0, 0, -0.9 }, { -0.3, -0.12, 0.5 } } do
			Kit.block(m, "Bolt", Vector3.new(0.12, if k == 2 then 0.5 else 0.46, 0.15), side * CFrame.new(0, p[1], p[2]) * CFrame.Angles(p[3], 0, 0), Palette.White, { material = Enum.Material.Neon, shadow = false })
		end
	end
	Kit.block(m, "Spike", Vector3.new(0.5, 0.5, 0.5), head * CFrame.new(0, 0.86, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)), Palette.Gold, { shine = 0.15 })
end

-- The Feather Pillow: plump, striped and piped, held by one corner, with a few feathers getting out.
function BUILD.Pillow(m: Model, at: CFrame)
	local cloth, stripe, piping = Color3.fromRGB(250, 248, 242), Color3.fromRGB(126, 178, 236), Color3.fromRGB(74, 122, 206)
	Kit.egg(m, "Corner", Vector3.new(0.62, 1.7, 0.56), at * CFrame.new(0, 0.1, 0), cloth)
	Kit.cylinder(m, "Tie", 0.74, 0.24, at * CFrame.new(0, 0.62, 0), piping, { shadow = false })
	-- (Stood on that corner, as it's held.)
	local mid = at * CFrame.new(0, 2.55, 0) * CFrame.Angles(0, 0, math.rad(45))
	Kit.block(m, "Middle", Vector3.new(2.3, 2.3, 0.9), mid, cloth)
	Kit.egg(m, "Plump", Vector3.new(2.75, 2.75, 1.62), mid, cloth)
	for _, x in { -1, 1 } do
		Kit.cylinder(m, "Side", 0.86, 2.3, mid * CFrame.new(x * 1.15, 0, 0), cloth)
		Kit.cylinder(m, "Side", 0.86, 2.3, mid * CFrame.new(0, x * 1.15, 0) * CFrame.Angles(0, 0, math.rad(90)), cloth)
		Kit.cylinder(m, "Piping", 0.17, 2.4, mid * CFrame.new(x * 1.58, 0, 0), piping, { shadow = false })
		Kit.cylinder(m, "Piping", 0.17, 2.4, mid * CFrame.new(0, x * 1.58, 0) * CFrame.Angles(0, 0, math.rad(90)), piping, { shadow = false })
		for _, y in { -1, 1 } do
			Kit.egg(m, "Point", Vector3.new(0.9, 0.62, 0.6), mid * CFrame.new(x * 1.3, y * 1.3, 0) * CFrame.Angles(0, 0, x * y * math.rad(45)), cloth)
			Kit.ball(m, "Bead", 0.3, mid * CFrame.new(x * 1.62, y * 1.62, 0), piping, { shadow = false })
		end
		-- Stripes down it, a wide one between two thin.
		for _, z in { -1, 1 } do
			Kit.egg(m, "Stripe", Vector3.new(0.4, 2.5, 0.16), mid * CFrame.new(x * 0.74, 0, z * 0.64) * CFrame.Angles(0, x * z * 0.42, 0), stripe, { shadow = false })
			Kit.egg(m, "Line", Vector3.new(0.12, 2.3, 0.12), mid * CFrame.new(x * 0.4, 0, z * 0.78) * CFrame.Angles(0, x * z * 0.2, 0), stripe, { shadow = false })
		end
	end
	for _, z in { -1, 1 } do
		Kit.egg(m, "Dent", Vector3.new(0.6, 0.6, 0.14), mid * CFrame.new(0, 0, z * 0.8), Palette.shade(cloth, -0.1), { shadow = false })
		Kit.ball(m, "Button", 0.34, mid * CFrame.new(0, 0, z * 0.84), piping, { shine = 0.1, shadow = false })
	end
	for _, f in { { 0.35, 4.75, 0.15, 0.5 }, { -0.5, 4.5, -0.1, -0.7 }, { 1.75, 3.5, 0.2, 1.1 } } do
		local quill = at * CFrame.new(f[1], f[2], f[3]) * CFrame.Angles(0.2, f[4], f[4])
		Kit.egg(m, "Feather", Vector3.new(0.26, 0.86, 0.08), quill, Palette.White, { shadow = false })
		Kit.cylinder(m, "Quill", 0.05, 0.9, quill * CFrame.new(0, -0.08, 0), Palette.Cloud, { shadow = false })
	end
end

-- The Flying Trout, by the tail. It isn't happy about it.
function BUILD.Trout(m: Model, at: CFrame)
	local back, side, belly, fin = Color3.fromRGB(28, 116, 128), Color3.fromRGB(72, 178, 176), Color3.fromRGB(255, 226, 204), Color3.fromRGB(255, 138, 92)
	-- (Down the hand: the tail. Its nose is up at the end that lands; its back is behind.)
	Kit.cylinder(m, "Root", 0.52, 1.5, at * CFrame.new(0, 0.2, 0), side, { shine = 0.1 })
	for _, z in { -1, 1 } do
		Kit.egg(m, "Tail", Vector3.new(0.2, 1.7, 0.8), at * CFrame.new(0, -1.0, z * 0.5) * CFrame.Angles(z * -0.6, 0, 0), fin, { shadow = false })
		Kit.egg(m, "Ray", Vector3.new(0.24, 1.1, 0.16), at * CFrame.new(0, -0.95, z * 0.46) * CFrame.Angles(z * -0.6, 0, 0), Palette.shade(fin, -0.16), { shadow = false })
	end
	Kit.egg(m, "Body", Vector3.new(1.05, 3.9, 1.6), at * CFrame.new(0, 2.5, 0), side, { shine = 0.12 })
	Kit.egg(m, "Back", Vector3.new(0.92, 3.7, 1.2), at * CFrame.new(0, 2.5, 0.3), back, { shine = 0.12 })
	Kit.egg(m, "Belly", Vector3.new(0.94, 3.4, 1.16), at * CFrame.new(0, 2.5, -0.28), belly, { shine = 0.06 })
	Kit.egg(m, "Head", Vector3.new(0.98, 1.6, 1.32), at * CFrame.new(0, 3.95, 0), back, { shine = 0.12 })
	Kit.egg(m, "Chin", Vector3.new(0.86, 1.2, 0.9), at * CFrame.new(0, 3.98, -0.26), belly)
	-- A wide open mouth.
	Kit.egg(m, "Lip", Vector3.new(0.8, 0.36, 1.0), at * CFrame.new(0, 4.66, -0.02), fin, { shadow = false })
	Kit.egg(m, "Mouth", Vector3.new(0.56, 0.32, 0.74), at * CFrame.new(0, 4.74, -0.02), Color3.fromRGB(110, 36, 52), { shadow = false })
	Kit.egg(m, "Sail", Vector3.new(0.18, 1.5, 0.9), at * CFrame.new(0, 2.7, 0.92) * CFrame.Angles(-0.34, 0, 0), fin, { shadow = false })
	Kit.egg(m, "Sail", Vector3.new(0.16, 0.7, 0.56), at * CFrame.new(0, 1.35, 0.6) * CFrame.Angles(-0.5, 0, 0), fin, { shadow = false })
	Kit.egg(m, "Sail", Vector3.new(0.16, 0.8, 0.56), at * CFrame.new(0, 1.7, -0.74) * CFrame.Angles(0.6, 0, 0), fin, { shadow = false })
	for _, x in { -1, 1 } do
		Kit.ball(m, "Eye", 0.52, at * CFrame.new(x * 0.38, 4.12, -0.02), Palette.White, { shadow = false })
		Kit.ball(m, "Pupil", 0.3, at * CFrame.new(x * 0.53, 4.16, -0.04), Palette.Ink, { shadow = false })
		Kit.ball(m, "Glint", 0.11, at * CFrame.new(x * 0.65, 4.22, -0.1), Palette.White, { material = Enum.Material.Neon, shadow = false })
		Kit.egg(m, "Gill", Vector3.new(0.12, 0.26, 0.96), at * CFrame.new(x * 0.47, 3.5, -0.04) * CFrame.Angles(0.2, 0, 0), Palette.shade(back, -0.2), { shadow = false })
		Kit.egg(m, "Fin", Vector3.new(0.16, 1.1, 0.56), at * CFrame.new(x * 0.62, 2.72, -0.3) * CFrame.Angles(0.4, 0, x * 0.5), fin, { shadow = false })
		for _, p in { { 2.9, 0.42 }, { 2.35, 0.24 }, { 1.85, 0.36 }, { 3.2, 0.12 }, { 1.5, 0.12 } } do
			Kit.ball(m, "Spot", 0.2, at * CFrame.new(x * (0.47 - math.abs(p[1] - 2.5) * 0.06), p[1], p[2]), Color3.fromRGB(255, 214, 120), { shadow = false })
		end
	end
end

-- The Giant Lollipop: a swirl of sugar on a striped stick, with a bow.
function BUILD.Lolly(m: Model, at: CFrame)
	local pink, cream, berry = Color3.fromRGB(255, 104, 164), Color3.fromRGB(255, 246, 240), Color3.fromRGB(214, 44, 108)
	Kit.cylinder(m, "Stick", 0.38, 3.2, at * CFrame.new(0, 0.55, 0), cream)
	for k = 0, 6 do
		Kit.cylinder(m, "Twist", 0.42, 0.18, at * CFrame.new(0, -0.8 + k * 0.42, 0) * CFrame.Angles(0.42, 0, 0), berry, { shadow = false })
	end
	local mid = at * CFrame.new(0, 3.25, 0)
	local flat = mid * CFrame.Angles(math.rad(90), 0, 0)
	Kit.cylinder(m, "Rim", 3.0, 0.62, flat, berry, { shine = 0.18 })
	Kit.cylinder(m, "Sugar", 2.76, 0.74, flat, pink, { shine = 0.2 })
	-- The swirl: five arms winding out from the middle, on both faces.
	for _, z in { -1, 1 } do
		for arm = 0, 4 do
			for k = 0, 5 do
				local out = 0.24 + k * 0.2
				local a = arm / 5 * math.pi * 2 + k * 0.36 * z
				Kit.egg(m, "Swirl", Vector3.new(0.2 + k * 0.05, 0.5, 0.12), mid * CFrame.new(math.cos(a) * out, math.sin(a) * out, z * 0.37) * CFrame.Angles(0, 0, a - math.rad(90) + z * 0.95), cream, { shine = 0.12, shadow = false })
			end
		end
		Kit.cylinder(m, "Heart", 0.44, 0.14, mid * CFrame.new(0, 0, z * 0.38) * CFrame.Angles(math.rad(90), 0, 0), berry, { shine = 0.18, shadow = false })
		Kit.egg(m, "Glint", Vector3.new(0.2, 0.82, 0.06), mid * CFrame.new(-0.86, 0.72, z * 0.4) * CFrame.Angles(0, 0, math.rad(-46)), Palette.White, { material = Enum.Material.Neon, fade = 0.25, shadow = false })
		Kit.egg(m, "Bow", Vector3.new(0.92, 0.6, 0.4), at * CFrame.new(z * 0.48, 1.55, -0.2) * CFrame.Angles(0, 0, z * 0.32), Palette.Mint)
		Kit.egg(m, "Tail", Vector3.new(0.28, 0.86, 0.14), at * CFrame.new(z * 0.28, 1.05, -0.24) * CFrame.Angles(0, 0, z * 0.36), Palette.shade(Palette.Mint, -0.14), { shadow = false })
	end
	Kit.ball(m, "Knot", 0.42, at * CFrame.new(0, 1.55, -0.24), Palette.shade(Palette.Mint, -0.1))
end

-- The Ship's Anchor, rope and all.
function BUILD.Anchor(m: Model, at: CFrame)
	local iron, dark, rope = Color3.fromRGB(76, 104, 148), Color3.fromRGB(46, 64, 100), Color3.fromRGB(226, 190, 132)
	Kit.cylinder(m, "Shank", 0.5, 4.6, at * CFrame.new(0, 1.35, 0), iron, { shine = 0.14 })
	for k = 0, 4 do
		Kit.cylinder(m, "Rope", 0.72, 0.26, at * CFrame.new(0, -0.5 + k * 0.25, 0) * CFrame.Angles(0.1, 0, 0), if k % 2 == 0 then rope else Palette.shade(rope, -0.14), { shadow = false })
	end
	-- The ring at the top, down by the hand.
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		Kit.cylinder(m, "Ring", 0.2, 0.44, at * CFrame.new(math.cos(a) * 0.5, -1.35 + math.sin(a) * 0.5, 0) * CFrame.Angles(0, 0, a), Palette.Gold, { shine = 0.18, shadow = false })
	end
	-- The stock across it, with a gold ball at each end.
	Kit.cylinder(m, "Stock", 0.42, 2.3, at * CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(90)), dark, { shine = 0.14 })
	Kit.cylinder(m, "Collar", 0.76, 0.5, at * CFrame.new(0, 1.15, 0), Palette.Gold, { shine = 0.18 })
	for _, x in { -1, 1 } do
		Kit.ball(m, "Ball", 0.6, at * CFrame.new(x * 1.2, 1.15, 0), Palette.Gold, { shine = 0.18 })
		-- An arm, curving up from the crown to a broad fluke.
		for k = 0, 5 do
			local a = math.rad(8 + k * 13)
			Kit.cylinder(m, "Arm", 0.62 - k * 0.04, 0.52, at * CFrame.new(x * math.sin(a) * 1.75, 2.0 + math.cos(a) * 1.75, 0) * CFrame.Angles(0, 0, math.rad(90) - x * a), if k % 2 == 0 then iron else Palette.shade(iron, 0.06), { shine = 0.14 })
		end
		local tip = at * CFrame.new(x * 1.72, 2.12, 0) * CFrame.Angles(0, 0, x * math.rad(-14))
		-- (An arrow's head, its point back down towards the hand.)
		local o = tip.Position
		local across, along = tip.RightVector * x, tip.UpVector
		for _, s in { -1, 1 } do
			Kit.triangle(m, "Fluke", o - along * 0.95, o + along * 0.35, o + across * s * 0.72 + along * 0.5, 0.42, if s > 0 then Color3.fromRGB(116, 148, 196) else Color3.fromRGB(94, 124, 172), { shine = 0.14 })
		end
		Kit.ball(m, "Barnacle", 0.26, at * CFrame.new(x * 0.9, 3.42, -0.24), Palette.Cream, { shadow = false })
	end
	Kit.egg(m, "Crown", Vector3.new(1.1, 0.8, 0.78), at * CFrame.new(0, 3.74, 0), iron, { shine = 0.14 })
	-- A star on the crown.
	for k = 0, 1 do
		Kit.block(m, "Star", Vector3.new(0.34, 0.34, 0.9), at * CFrame.new(0, 3.72, 0) * CFrame.Angles(0, 0, k * math.rad(45)), Palette.Gold, { shine = 0.18, shadow = false })
	end
end

-- A five-pointed star with cut faces: light on one side of every point, and shade on the other.
local function star(m: Model, mid: CFrame, across: number, thick: number, light: Color3, shade: Color3, look: Kit.Look)
	local r, inner = across / 2, across * 0.21
	local function out(a: number, far: number): Vector3
		return (mid * CFrame.new(math.sin(a) * far, math.cos(a) * far, 0)).Position
	end
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		local step = math.pi / 5
		Kit.triangle(m, "Star", mid.Position, out(a, r), out(a - step, inner), thick, light, look)
		Kit.triangle(m, "Star", mid.Position, out(a, r), out(a + step, inner), thick, shade, look)
	end
end

-- The Star Wand: a gold star in a ring of light, on a white and violet stem.
function BUILD.Wand(m: Model, at: CFrame)
	local violet, glow = Color3.fromRGB(150, 98, 232), Color3.fromRGB(255, 236, 150)
	Kit.cylinder(m, "Stem", 0.3, 3.7, at * CFrame.new(0, 0.75, 0), Palette.White, { shine = 0.1 })
	for k = 0, 6 do
		Kit.cylinder(m, "Ribbon", 0.35, 0.15, at * CFrame.new(0, -0.7 + k * 0.44, 0) * CFrame.Angles(0.5, 0, 0), violet, { shadow = false })
	end
	Kit.ball(m, "Knob", 0.56, at * CFrame.new(0, -1.15, 0), Palette.Gold, { shine = 0.18 })
	Kit.cylinder(m, "Collar", 0.56, 0.32, at * CFrame.new(0, 2.35, 0), Palette.Gold, { shine = 0.18 })
	Kit.egg(m, "Leaf", Vector3.new(1.05, 0.34, 0.3), at * CFrame.new(-0.42, 2.45, 0) * CFrame.Angles(0, 0, -0.5), violet, { shadow = false })
	Kit.egg(m, "Leaf", Vector3.new(1.05, 0.34, 0.3), at * CFrame.new(0.42, 2.45, 0) * CFrame.Angles(0, 0, 0.5), violet, { shadow = false })
	local mid = at * CFrame.new(0, 3.75, 0)
	star(m, mid, 2.7, 0.5, Color3.fromRGB(255, 224, 98), Color3.fromRGB(240, 172, 40), { shine = 0.12 })
	star(m, mid, 1.5, 0.62, Color3.fromRGB(255, 246, 190), glow, { material = Enum.Material.Neon, shadow = false })
	for k = 0, 17 do
		local a = k / 18 * math.pi * 2
		Kit.block(m, "Halo", Vector3.new(0.58, 0.09, 0.09), mid * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.62, 0), glow, { material = Enum.Material.Neon, fade = 0.25, shadow = false })
	end
	for _, p in { { 1.6, 1.25, 0.42 }, { -1.75, 0.5, 0.3 }, { 1.45, -1.05, 0.26 }, { -1.3, 1.5, 0.24 } } do
		local s = mid * CFrame.new(p[1], p[2], 0)
		Kit.egg(m, "Spark", Vector3.new(p[3] * 0.3, p[3] * 1.5, p[3] * 0.3), s, Palette.White, { material = Enum.Material.Neon, shadow = false })
		Kit.egg(m, "Spark", Vector3.new(p[3] * 1.1, p[3] * 0.3, p[3] * 0.3), s, Palette.White, { material = Enum.Material.Neon, shadow = false })
	end
end

-- The Royal Scepter: a ruby the size of a fist, in a gold crown, on a shaft of midnight blue.
function BUILD.Scepter(m: Model, at: CFrame)
	local shaft, ruby, gold = Color3.fromRGB(52, 44, 110), Color3.fromRGB(226, 34, 74), { shine = 0.2 }
	Kit.cylinder(m, "Shaft", 0.42, 3.9, at * CFrame.new(0, 0.75, 0), shaft, { shine = 0.08 })
	for _, y in { -0.95, -0.35, 0.95, 1.7 } do
		Kit.cylinder(m, "Band", 0.58, 0.18, at * CFrame.new(0, y, 0), Palette.Gold, gold)
	end
	Kit.egg(m, "Pommel", Vector3.new(0.72, 0.86, 0.72), at * CFrame.new(0, -1.4, 0), Palette.Gold, gold)
	Kit.ball(m, "Pearl", 0.36, at * CFrame.new(0, -1.9, 0), Palette.White, { shine = 0.2, shadow = false })
	-- (Little rubies let into the bands.)
	for k = 0, 3 do
		Kit.ball(m, "Stone", 0.2, at * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 1.7, -0.3), ruby, { shine = 0.2, shadow = false })
	end
	Kit.cylinder(m, "Cup", 0.86, 0.34, at * CFrame.new(0, 2.5, 0), Palette.Gold, gold)
	Kit.cylinder(m, "Cup", 1.3, 0.3, at * CFrame.new(0, 2.76, 0), Palette.shade(Palette.Gold, -0.12), gold)
	local mid = at * CFrame.new(0, 3.6, 0)
	Kit.ball(m, "Glow", 1.16, mid, Color3.fromRGB(255, 96, 120), { material = Enum.Material.Neon, shadow = false })
	Kit.ball(m, "Ruby", 1.52, mid, ruby, { shine = 0.3, fade = 0.22 })
	Kit.egg(m, "Glint", Vector3.new(0.24, 0.42, 0.12), mid * CFrame.new(-0.34, 0.36, -0.6) * CFrame.Angles(0.4, 0.4, 0.5), Palette.White, { material = Enum.Material.Neon, shadow = false })
	-- Six ribs up round it, meeting under a crown.
	for k = 0, 5 do
		local round = mid * CFrame.Angles(0, k / 6 * math.pi * 2, 0)
		for s = 0, 5 do
			local a = math.rad(-62 + s * 27)
			Kit.block(m, "Rib", Vector3.new(0.15, 0.5, 0.17), round * CFrame.new(0, math.sin(a) * 0.92, -math.cos(a) * 0.9) * CFrame.Angles(a, 0, 0), Palette.Gold, gold)
		end
		Kit.wedge(m, "Point", Vector3.new(0.12, 0.52, 0.26), round * CFrame.new(0, 1.28, -0.42), Palette.Gold, gold)
		Kit.ball(m, "Pearl", 0.19, round * CFrame.new(0, 1.6, -0.5), Palette.White, { shine = 0.2, shadow = false })
	end
	Kit.cylinder(m, "Crown", 0.98, 0.24, mid * CFrame.new(0, 1.0, 0), Palette.Gold, gold)
	Kit.ball(m, "Cap", 0.62, mid * CFrame.new(0, 1.2, 0), ruby, { shine = 0.15 })
	Kit.block(m, "Cross", Vector3.new(0.14, 0.62, 0.14), mid * CFrame.new(0, 1.78, 0), Palette.Gold, gold)
	Kit.block(m, "Cross", Vector3.new(0.44, 0.14, 0.14), mid * CFrame.new(0, 1.84, 0), Palette.Gold, gold)
end

-- The Loot Bag, out of the Starter Pack: a sack of Bandit's takings, swung by its neck.
function BUILD.Loot(m: Model, at: CFrame)
	local cloth, dark, red = Color3.fromRGB(204, 158, 104), Color3.fromRGB(158, 112, 66), Color3.fromRGB(232, 58, 70)
	local gold: Kit.Look = { shine = 0.18, shadow = false }
	-- (The gathered end, in the hand.)
	Kit.egg(m, "Frill", Vector3.new(1.0, 0.7, 0.8), at * CFrame.new(0, -0.7, 0), dark, { shadow = false })
	Kit.cylinder(m, "Neck", 0.6, 1.5, at * CFrame.new(0, 0.1, 0), cloth)
	-- (Tied with a bit of his scarf.)
	Kit.cylinder(m, "Tie", 0.86, 0.34, at * CFrame.new(0, 0.86, 0), red, { shadow = false })
	Kit.ball(m, "Knot", 0.46, at * CFrame.new(0, 0.86, -0.42), red, { shadow = false })
	for _, x in { -1, 1 } do
		Kit.egg(m, "Tie", Vector3.new(0.3, 0.86, 0.16), at * CFrame.new(x * 0.3, 0.56, -0.5) * CFrame.Angles(0, 0, x * 0.55), red, { shadow = false })
	end
	Kit.egg(m, "Shoulder", Vector3.new(1.7, 1.6, 1.5), at * CFrame.new(0, 1.7, 0), cloth)
	Kit.egg(m, "Sack", Vector3.new(2.9, 2.9, 2.5), at * CFrame.new(0, 2.95, 0), cloth)
	-- (Lumpy: there's a lot in it.)
	for _, p in { { 0.9, 3.6, 0.2, 1.5 }, { -0.86, 3.5, -0.1, 1.6 }, { 0.1, 3.95, 0.1, 1.5 }, { -0.5, 2.5, 0.6, 1.5 } } do
		Kit.ball(m, "Lump", p[4], at * CFrame.new(p[1], p[2], p[3]), cloth)
	end
	for k = -1, 1 do
		Kit.egg(m, "Fold", Vector3.new(0.12, 1.3, 0.2), at * CFrame.new(k * 0.42, 1.62, -0.7 + math.abs(k) * 0.1) * CFrame.Angles(-0.34, 0, k * -0.22), dark, { shadow = false })
	end
	for _, z in { -1, 1 } do
		-- A coin on the front, and one on the back.
		local face = at * CFrame.new(0, 2.95, z * 1.2) * CFrame.Angles(math.rad(90), 0, 0)
		Kit.cylinder(m, "Mark", 1.36, 0.16, face, Palette.shade(Palette.Gold, -0.14), gold)
		Kit.cylinder(m, "Mark", 1.08, 0.24, face, Palette.Gold, gold)
		Kit.block(m, "Stud", Vector3.new(0.4, 0.4, 0.34), at * CFrame.new(0, 2.95, z * 1.2) * CFrame.Angles(0, 0, math.rad(45)), Palette.shade(Palette.Gold, 0.4), gold)
	end
	-- A patch, and a hole he should have patched.
	Kit.block(m, "Patch", Vector3.new(0.12, 0.8, 0.8), at * CFrame.new(1.36, 2.7, 0) * CFrame.Angles(0.3, 0, -0.1), Color3.fromRGB(92, 128, 176), { shadow = false })
	for k, p in { { -1.34, 3.34, -0.3 }, { -1.46, 3.0, 0.12 }, { -1.3, 3.66, 0.2 } } do
		Kit.cylinder(m, "Coin", 0.62, 0.14, at * CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(k * 0.7, 0.4, 0.5 + k * 0.5), Palette.Gold, gold)
	end
end

-- What mastering it does to a weapon (Shared/Mastery): two bands of the rank's metal round the handle; and from
-- Gold on, the whole of it is that metal, light where it was light and dark where it was dark.
local function master(m: Model, at: CFrame, rank: number)
	local about = Mastery.about(rank)
	if not about then
		return
	end
	local h, s = about.colour:ToHSV()
	if rank >= 3 then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.5 then
				local _, _, light = p.Color:ToHSV()
				p.Color = Color3.fromHSV(h, math.min(1, s * (1.2 - light * 0.4)), 0.35 + light * 0.65)
				p.Reflectance = math.max(p.Reflectance, 0.12)
			end
		end
	end
	for k = 0, 1 do
		Kit.cylinder(m, "Band", 0.6, 0.18, at * CFrame.new(0, 0.4 + k * 0.3, 0), about.colour, { shine = 0.2, shadow = false })
	end
end

-- `rank`: how well whoever's holding it has mastered it, if they have.
local function make(kind: string, at: CFrame, rank: number): Model
	local m = Kit.model(nil, "Weapon")
	m:SetAttribute("Kind", kind)
	local grip = Kit.block(m, "Grip", Vector3.new(0.3, 0.3, 0.3), at, Palette.White, { fade = 1, shadow = false })
	m.PrimaryPart = grip;
	(BUILD[kind] or BUILD.Bat)(m, at)
	master(m, at, rank)
	return m
end
function Weapon.build(kind: string, at: CFrame, parent: Instance?, rank: number?): Model
	local m = if at == CFrame.identity then Again.make("weapon " .. kind .. " " .. (rank or 0), function(): { model: Model }
		return { model = make(kind, at, rank or 0) }
	end).model else make(kind, at, rank or 0)
	if parent then
		m.Parent = parent
	end
	return m
end

return Weapon
