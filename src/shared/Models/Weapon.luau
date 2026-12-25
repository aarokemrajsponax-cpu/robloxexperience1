--!strict
-- The weapons, each a joke you can recognise at a glance. Built round their grip: the hand is at
-- `at`, and the weapon points up its Y axis (forward, -Z, is the way it hits).

local Kit = require(script.Parent.Parent.Kit)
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

function Weapon.build(kind: string, at: CFrame, parent: Instance?): Model
	local m = Kit.model(nil, "Weapon")
	m:SetAttribute("Kind", kind)
	local grip = Kit.block(m, "Grip", Vector3.new(0.3, 0.3, 0.3), at, Palette.White, { fade = 1, shadow = false })
	m.PrimaryPart = grip;
	(BUILD[kind] or BUILD.Bat)(m, at)
	if parent then
		m.Parent = parent
	end
	return m
end

return Weapon
