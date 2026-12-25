--!strict
-- The weapons, each a joke you can recognise at a glance. Built round their grip: the hand is at
-- `at`, and the weapon points up its Y axis (forward, -Z, is the way it hits).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)

local Weapon = {}

local BUILD: { [string]: (m: Model, at: CFrame) -> () } = {}

-- The Slugger: a fat bat in candy stripes, with studs round its barrel.
function BUILD.Bat(m: Model, at: CFrame)
	Kit.cylinder(m, "Handle", 0.42, 1.7, at * CFrame.new(0, 0.1, 0), Palette.Cream)
	Kit.ball(m, "Knob", 0.66, at * CFrame.new(0, -0.8, 0), Palette.Red)
	local stripes = { Palette.Red, Palette.Cream, Palette.Orange, Palette.Cream, Palette.Yellow }
	for k, c in stripes do
		Kit.cylinder(m, "Barrel", 0.62 + k * 0.13, 0.62, at * CFrame.new(0, 0.95 + k * 0.6, 0), c, { shine = 0.04 })
	end
	Kit.egg(m, "Tip", Vector3.new(1.26, 0.8, 1.26), at * CFrame.new(0, 4.25, 0), Palette.Yellow)
	for k = 1, 6 do
		Kit.cylinder(m, "Stud", 0.32, 0.18, at * CFrame.new(0, 3.35, 0) * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(0, 0, -0.58) * CFrame.Angles(math.rad(90), 0, 0), Palette.Orange, { shadow = false })
	end
end

-- The Mega Slap: an enormous foam hand.
function BUILD.Slap(m: Model, at: CFrame)
	local skin, dark = Palette.Pink, Palette.shade(Palette.Pink, -0.14)
	Kit.cylinder(m, "Handle", 0.5, 1.5, at, Palette.Cream)
	Kit.cylinder(m, "Cuff", 1.5, 0.55, at * CFrame.new(0, 0.95, 0), Palette.White)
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
	Kit.cylinder(m, "Handle", 0.4, 2.6, at * CFrame.new(0, 0.5, 0), Palette.Yellow)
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
	Kit.block(m, "Box", Vector3.new(1.1, 0.9, 1.1), at * CFrame.new(0, 0.95, 0), Palette.Sky, { studs = "FKLR" })
	for k = 0, 4 do
		Kit.cylinder(m, "Coil", 0.72, 0.13, at * CFrame.new(0, 1.55 + k * 0.24, 0) * CFrame.Angles(math.rad(9), 0, 0), Palette.Cloud, { shine = 0.2 })
	end
	local fist = at * CFrame.new(0, 3.45, 0)
	Kit.cylinder(m, "Cuff", 1.25, 0.5, fist * CFrame.new(0, -0.75, 0), Palette.White)
	Kit.egg(m, "Fist", Vector3.new(1.75, 1.9, 1.7), fist * CFrame.new(0, 0.2, 0), Palette.Blue, { shine = 0.08 })
	Kit.egg(m, "Knuckles", Vector3.new(1.85, 0.95, 1.5), fist * CFrame.new(0, 0.72, -0.18), Palette.shade(Palette.Blue, 0.12), { shine = 0.08 })
	Kit.egg(m, "Thumb", Vector3.new(0.7, 1.25, 0.7), fist * CFrame.new(0.92, 0.05, -0.2) * CFrame.Angles(0, 0, math.rad(12)), Palette.shade(Palette.Blue, 0.12), { shine = 0.08 })
end

-- The Pancake Pan, breakfast included.
function BUILD.Pan(m: Model, at: CFrame)
	Kit.cylinder(m, "Handle", 0.42, 2, at * CFrame.new(0, 0.25, 0), Palette.Red)
	Kit.cylinder(m, "Neck", 0.3, 0.6, at * CFrame.new(0, 1.45, 0), Palette.Ink)
	local pan = at * CFrame.new(0, 3, 0) * CFrame.Angles(math.rad(90), 0, 0)
	Kit.cylinder(m, "Pan", 2.9, 0.4, pan, Color3.fromRGB(92, 80, 150), { shine = 0.12 })
	Kit.cylinder(m, "Rim", 3.05, 0.2, pan * CFrame.new(0, 0.22, 0), Color3.fromRGB(128, 112, 196), { shine = 0.12 })
	Kit.cylinder(m, "Pancake", 2.2, 0.26, pan * CFrame.new(0, 0.42, 0), Color3.fromRGB(240, 178, 96))
	Kit.cylinder(m, "Top", 1.95, 0.1, pan * CFrame.new(0, 0.54, 0), Color3.fromRGB(255, 212, 132), { shadow = false })
	Kit.block(m, "Butter", Vector3.new(0.6, 0.26, 0.6), pan * CFrame.new(0.15, 0.7, 0.1) * CFrame.Angles(0, 0.5, 0), Palette.Yellow)
	Kit.egg(m, "Syrup", Vector3.new(1.1, 0.16, 0.8), pan * CFrame.new(-0.2, 0.6, -0.2), Color3.fromRGB(190, 92, 40), { shine = 0.15, shadow = false })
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
