--!strict
-- The game's icons, built from the same bricks as everything else and shown in 3D, so a button's
-- picture and the world it's in look like one thing. Each is about two studs across, facing -Z.

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Style = require(script.Parent.Style)
local Wings = require(script.Parent.Wings)

local Icon = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local P = Palette
local S = { shine = 0.05 }
local flat = A(math.rad(90), 0, 0)

local MAKE: { [string]: (m: Instance) -> () } = {
	Boost = function(m)
		-- A lightning bolt: two long triangles hanging from each other's corners.
		local slab = A(0, math.rad(90), 0)
		Kit.wedge(m, "Bolt", V(0.5, 1.35, 1.15), CF(0.12, 0.62, 0) * slab, P.Yellow, S)
		Kit.wedge(m, "Bolt", V(0.5, 1.35, 1.15), CF(-0.12, -0.62, 0) * A(0, 0, math.rad(180)) * slab, P.Yellow, S)
		Kit.block(m, "Bolt", V(1.36, 0.2, 0.5), CF(0, 0, 0), P.Yellow, S)
	end,
	Grab = function(m)
		-- A small open hand.
		Kit.egg(m, "Palm", V(1.4, 1.3, 0.7), CF(0, -0.35, 0), P.Cream, S)
		for k = -1, 1 do
			Kit.egg(m, "Finger", V(0.46, 1.1, 0.5), CF(k * 0.46, 0.6, 0) * A(0, 0, -k * 0.16), P.Cream, S)
		end
		Kit.egg(m, "Thumb", V(0.44, 0.95, 0.5), CF(-0.88, -0.1, 0) * A(0, 0, 0.8), P.Cream, S)
		Kit.cylinder(m, "Cuff", 1.0, 0.4, CF(0, -1.05, 0), P.Sky, S)
	end,
	Drop = function(m)
		-- An arrow, straight down on to the ground.
		local slab = A(0, math.rad(90), 0)
		Kit.block(m, "Shaft", V(0.72, 1.1, 0.5), CF(0, 0.72, 0), P.Cream, S)
		for _, s in { -1, 1 } do
			Kit.wedge(m, "Head", V(0.5, 0.95, 0.9), CF(s * 0.45, -0.28, 0) * A(0, if s < 0 then math.pi else 0, 0) * A(0, 0, math.rad(180)) * slab, P.Cream, S)
		end
		Kit.block(m, "Ground", V(2.1, 0.32, 0.6), CF(0, -1.05, 0), P.Sky, S)
	end,
	Shove = function(m)
		for k = 0, 2 do
			for _, s in { -1, 1 } do
				Kit.block(m, "Wave", V(0.32, 1.1 + k * 0.34, 0.4), CF(0.75 - k * 0.7, s * (0.38 + k * 0.11), 0) * A(0, 0, -s * math.rad(34)), if k == 0 then P.Blue else P.Sky, S)
			end
		end
	end,
	Heart = function(m)
		for _, s in { -1, 1 } do
			Kit.egg(m, "Heart", V(1.15, 1.75, 0.8), CF(s * 0.36, 0.05, 0) * A(0, 0, s * math.rad(-38)), P.Red, S)
		end
		Kit.egg(m, "Glint", V(0.3, 0.42, 0.2), CF(-0.5, 0.5, -0.36) * A(0, 0, 0.6), P.White)
	end,
	Coin = function(m)
		Kit.cylinder(m, "Rim", 2.1, 0.34, CF() * flat, P.Orange, S)
		Kit.cylinder(m, "Face", 1.75, 0.44, CF() * flat, P.Yellow, S)
		Kit.block(m, "Stud", V(0.72, 0.72, 0.56), CF(), P.Orange, S)
		Kit.block(m, "Stud", V(0.6, 0.6, 0.62), CF(-0.03, 0.03, 0), P.shade(P.Yellow, 0.45), S)
	end,
	Shield = function(m)
		Kit.ball(m, "Bubble", 2.1, CF(), P.Sky, { fade = 0.35, shine = 0.15 })
		Kit.ball(m, "Heart", 1.0, CF(), P.White, { material = Enum.Material.Neon })
		Kit.egg(m, "Glint", V(0.5, 0.28, 0.2), CF(-0.42, 0.62, -0.62) * A(0, 0, 0.5), P.White)
	end,
	Repel = function(m)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			Kit.egg(m, "Ray", V(0.34, 0.85, 0.34), CF(math.sin(a) * 0.86, math.cos(a) * 0.86, 0) * A(0, 0, -a), P.Sky, S)
		end
		Kit.ball(m, "Middle", 0.85, CF(), P.White, { material = Enum.Material.Neon })
	end,
	Grip = function(m)
		Kit.egg(m, "Fist", V(1.6, 1.4, 1), CF(0, 0.1, 0), P.Orange, S)
		for k = -1.5, 1.5 do
			Kit.egg(m, "Knuckle", V(0.44, 0.75, 0.5), CF(k * 0.38, 0.36, -0.42), P.shade(P.Orange, 0.18), S)
		end
		Kit.egg(m, "Thumb", V(1.0, 0.4, 0.5), CF(-0.15, -0.18, -0.5) * A(0, 0, 0.2), P.shade(P.Orange, 0.28), S)
		Kit.cylinder(m, "Cuff", 1.15, 0.5, CF(0, -0.85, 0), P.Red, S)
	end,
	Dash = function(m)
		for k = 0, 1 do
			for _, s in { -1, 1 } do
				Kit.block(m, "Arrow", V(0.42, 1.25, 0.45), CF(0.3 - k * 0.85, s * 0.4, 0) * A(0, 0, -s * math.rad(42)), if k == 0 then P.Mint else P.Lime, S)
			end
		end
		for k = -1, 1 do
			Kit.block(m, "Line", V(0.6, 0.18, 0.3), CF(1.0, k * 0.42, 0), P.White, S)
		end
	end,
	Hop = function(m)
		-- A spring under a pair of wings.
		for k = 0, 3 do
			Kit.cylinder(m, "Coil", 1.0 - k % 2 * 0.12, 0.17, CF(0, -0.95 + k * 0.28, 0) * A(0.24, 0, if k % 2 == 0 then 0.14 else -0.14), if k % 2 == 0 then P.Cloud else P.SlateLight, S)
		end
		Kit.egg(m, "Shoe", V(1.0, 0.72, 1.2), CF(0, 0.36, 0), P.Mint, S)
		for _, s in { -1, 1 } do
			for k = 0, 2 do
				Kit.egg(m, "Feather", V(0.92 - k * 0.16, 0.34, 0.24), CF(s * (0.78 - k * 0.1), 0.78 - k * 0.27, 0) * A(0, 0, s * (0.62 - k * 0.26)), P.White, S)
			end
		end
	end,
	Hook = function(m)
		-- A gold hook on the end of a rope.
		for k = 0, 2 do
			Kit.egg(m, "Rope", V(0.36, 0.5, 0.36), CF(0.6, 1.22 - k * 0.27, 0) * A(0, 0, 0.5), if k % 2 == 0 then P.Cream else P.shade(P.Cream, -0.16), S)
		end
		Kit.cylinder(m, "Collar", 0.56, 0.24, CF(0.6, 0.46, 0), P.Slate, S)
		Kit.cylinder(m, "Shank", 0.34, 0.72, CF(0.6, 0.06, 0), P.Gold, S)
		for k = 0, 11 do
			local a = math.rad(-4 - k * 15)
			Kit.ball(m, "Hook", 0.36 - k * 0.004, CF(-0.1 + math.cos(a) * 0.7, -0.36 + math.sin(a) * 0.7, 0), P.Gold, S)
		end
		Kit.egg(m, "Point", V(0.3, 0.9, 0.3), CF(-0.8, -0.02, 0), P.Gold, S)
		Kit.egg(m, "Barb", V(0.24, 0.56, 0.26), CF(-0.6, 0.08, 0) * A(0, 0, 0.72), P.Yellow, S)
	end,
	Trap = function(m)
		-- A pot of honey, running over.
		Kit.egg(m, "Pot", V(1.8, 1.6, 1.4), CF(0, -0.35, 0), P.Orange, S)
		Kit.cylinder(m, "Rim", 1.5, 0.34, CF(0, 0.42, 0) * A(0.24, 0, 0), P.shade(P.Orange, -0.16), S)
		Kit.cylinder(m, "Honey", 1.26, 0.4, CF(0, 0.5, 0) * A(0.24, 0, 0), P.Yellow, { shine = 0.15 })
		for k, d in { { -0.42, 0.72 }, { 0.02, 1.05 }, { 0.44, 0.56 } } do
			Kit.egg(m, "Drip", V(0.38, d[2], 0.3), CF(d[1], 0.5 - d[2] * 0.42, -0.72 + math.abs(d[1]) * 0.24), if k == 2 then P.shade(P.Yellow, 0.24) else P.Yellow, { shine = 0.15 })
		end
		Kit.egg(m, "Glint", V(0.2, 0.42, 0.12), CF(-0.6, -0.24, -0.56) * A(0, 0, 0.3), P.White)
	end,
	Swap = function(m)
		-- Two arrows, each chasing the other round.
		for _, s in { -1, 1 } do
			local c = if s < 0 then P.Pink else P.Sky
			for k = 0, 4 do
				local a = math.rad(24 + k * 27) + (if s < 0 then math.pi else 0)
				Kit.block(m, "Arc", V(0.4, 0.52, 0.42), CF(math.cos(a) * 0.86, math.sin(a) * 0.86, 0) * A(0, 0, a), c, S)
			end
			local a = math.rad(156) + (if s < 0 then math.pi else 0)
			local tip = CF(math.cos(a) * 0.86, math.sin(a) * 0.86, 0) * A(0, 0, a)
			for _, x in { -1, 1 } do
				Kit.wedge(m, "Head", V(0.44, 0.62, 0.52), tip * CF(x * 0.26, 0.2, 0) * A(0, x * math.rad(-90), 0), c, S)
			end
		end
	end,
	Comet = function(m)
		-- Coming down from the top right, with its tail behind it.
		local way = CF(0, 0, 0) * A(0, 0, math.rad(-42))
		for k, t in { { 1.5, 1.9, P.Red }, { 1.2, 1.7, P.Orange }, { 0.8, 1.4, P.Yellow } } :: { { any } } do
			Kit.egg(m, "Tail", V(t[1], t[2], 0.7 + k * 0.06), way * CF(0, 0.3 + (3 - k) * 0.16, 0.1 - k * 0.08), t[3], S)
			Kit.egg(m, "Lick", V(t[1] * 0.4, t[2] * 0.76, 0.5 + k * 0.06), way * CF(0.36 - k * 0.3, 0.86 - k * 0.04, 0.1 - k * 0.08), t[3], S)
		end
		Kit.ball(m, "Rock", 1.12, way * CF(0, -0.56, -0.2), Color3.fromRGB(116, 76, 84), S)
		for _, p in { V(-0.2, -0.42, -0.68), V(0.22, -0.72, -0.66), V(0.14, -0.3, -0.66) } do
			Kit.egg(m, "Dent", V(0.26, 0.24, 0.14), way * CF(p), Color3.fromRGB(84, 52, 62))
		end
	end,
	Decoy = function(m)
		for k, x in { 0.4, -0.35 } do
			local fade = if k == 1 then 0.55 else 0
			Kit.egg(m, "Body", V(1.2, 1.5, 0.9), CF(x, -0.1, if k == 1 then 0.6 else 0), P.Purple, { fade = fade, shine = 0.05 })
			for _, s in { -1, 1 } do
				Kit.egg(m, "Eye", V(0.24, 0.36, 0.2), CF(x + s * 0.24, 0.12, if k == 1 then 0.16 else -0.42), P.Ink, { fade = fade })
			end
		end
	end,
	Helper = function(m)
		Kit.egg(m, "Body", V(1.7, 1.6, 1.4), CF(0, -0.15, 0), P.Trim, S)
		Kit.egg(m, "Belly", V(1.74, 0.62, 1.44), CF(0, -0.62, 0), P.Slate, S)
		Kit.egg(m, "Visor", V(1.3, 0.74, 0.6), CF(0, 0.02, -0.46), P.Ink)
		Kit.block(m, "Blade", V(1.9, 0.12, 0.3), CF(0, 0.98, 0) * A(0.3, 0, 0.06), P.Gold, S)
		Kit.block(m, "Mast", V(0.16, 0.4, 0.16), CF(0, 0.78, 0), P.Slate)
		for _, s in { -1, 1 } do
			Kit.egg(m, "Eye", V(0.24, 0.36, 0.16), CF(s * 0.28, 0.04, -0.74), Color3.fromRGB(150, 226, 255), { material = Enum.Material.Neon })
			Kit.egg(m, "Mitt", V(0.62, 0.62, 0.62), CF(s * 0.92, -0.5, -0.4), P.Red, S)
		end
	end,
	Heal = function(m)
		Kit.block(m, "Plus", V(0.72, 1.9, 0.5), CF(), P.Lime, S)
		Kit.block(m, "Plus", V(1.9, 0.72, 0.5), CF(), P.Lime, S)
		Kit.block(m, "Glint", V(0.4, 1.5, 0.56), CF(-0.02, 0, 0), P.shade(P.Lime, 0.4), S)
	end,
	Magnet = function(m)
		for k = 0, 6 do
			local a = math.pi * k / 6
			Kit.block(m, "Bow", V(0.62, 0.56, 0.6), CF(math.cos(a) * 0.72, 0.1 + math.sin(a) * 0.72, 0) * A(0, 0, a), P.Red, S)
		end
		for _, s in { -1, 1 } do
			Kit.block(m, "Leg", V(0.6, 0.6, 0.6), CF(s * 0.72, -0.35, 0), P.Red, S)
			Kit.block(m, "Tip", V(0.62, 0.42, 0.62), CF(s * 0.72, -0.82, 0), P.Cloud, S)
		end
	end,
	Mighty = function(m)
		Kit.block(m, "Hammer", V(1.7, 0.95, 0.95), CF(0, 0.5, 0) * A(0, 0, 0.4), P.Red, S)
		Kit.cylinder(m, "Handle", 0.36, 1.6, CF(0.3, -0.5, 0) * A(0, 0, 0.4), P.Cream, S)
	end,
	Paw = function(m)
		Kit.egg(m, "Pad", V(1.3, 1.05, 0.6), CF(0, -0.4, 0), P.Pink, S)
		for k, t in { { -0.75, 0.2 }, { -0.28, 0.68 }, { 0.28, 0.68 }, { 0.75, 0.2 } } do
			local _ = k
			Kit.egg(m, "Toe", V(0.48, 0.62, 0.5), CF(t[1], t[2], 0), P.Pink, S)
		end
	end,
	Bag = function(m)
		Kit.block(m, "Bag", V(1.7, 1.5, 0.9), CF(0, -0.25, 0), P.Purple, S)
		Kit.block(m, "Flap", V(1.8, 0.4, 1), CF(0, 0.4, 0), P.shade(P.Purple, 0.25), S)
		for k = 0, 4 do
			local a = math.pi * k / 4
			Kit.block(m, "Strap", V(0.2, 0.42, 0.24), CF(math.cos(a) * 0.5, 0.6 + math.sin(a) * 0.45, 0) * A(0, 0, a), P.Cream, S)
		end
		Kit.block(m, "Stud", V(0.45, 0.45, 0.2), CF(0, -0.3, -0.5), P.Yellow, S)
	end,
	Gift = function(m)
		Kit.block(m, "Box", V(1.6, 1.2, 1.6), CF(0, -0.42, 0) * A(0.3, 0.6, 0), P.Red, S)
		Kit.block(m, "Lid", V(1.8, 0.36, 1.8), CF(0, 0.22, 0) * A(0.3, 0.6, 0), P.shade(P.Red, 0.16), S)
		Kit.block(m, "Ribbon", V(0.36, 1.62, 1.84), CF(0, -0.2, 0) * A(0.3, 0.6, 0), P.Yellow, S)
		Kit.block(m, "Ribbon", V(1.84, 1.62, 0.36), CF(0, -0.2, 0) * A(0.3, 0.6, 0), P.Yellow, S)
		for _, x in { -1, 1 } do
			Kit.egg(m, "Bow", V(0.86, 0.46, 0.34), CF(x * 0.4, 0.68, 0.1) * A(0, 0, x * 0.5), P.Yellow, S)
		end
		Kit.ball(m, "Knot", 0.36, CF(0, 0.52, 0), P.shade(P.Yellow, 0.3), S)
	end,
	Crown = function(m)
		Style.crown(m, CF(0, -0.35, 0) * A(-0.16, 0.3, 0), 1.9)
	end,
	Friends = function(m)
		for k, x in { { 0.52, 0.18, 0.3, P.Purple }, { -0.42, -0.06, -0.2, P.Mint } } :: { { any } } do
			local _ = k
			Kit.ball(m, "Head", 0.92, CF(x[1], x[2] + 0.5, x[3]), P.Cream, S)
			Kit.egg(m, "Body", V(1.28, 1.1, 0.9), CF(x[1], x[2] - 0.5, x[3]), x[4], S)
			for _, s in { -0.17, 0.17 } do
				Kit.ball(m, "Eye", 0.14, CF(x[1] + s, x[2] + 0.55, x[3] - 0.44), P.Ink)
			end
		end
	end,
	Star = function(m)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			Kit.egg(m, "Point", V(0.62, 1.3, 0.5), CF(math.sin(a) * 0.5, math.cos(a) * 0.5, 0) * A(0, 0, -a), P.Yellow, S)
		end
		Kit.ball(m, "Middle", 0.95, CF(), P.shade(P.Yellow, 0.3), S)
	end,
	Target = function(m)
		-- Three rings and a dart in the middle.
		for k, r in { { 2.2, P.Red }, { 1.6, P.White }, { 1, P.Red }, { 0.42, P.White } } :: { { any } } do
			Kit.cylinder(m, "Ring", r[1], 0.3 + k * 0.06, CF() * flat, r[2], S)
		end
		Kit.cylinder(m, "Shaft", 0.16, 1.1, CF(0.34, 0.34, -0.5) * A(math.rad(60), 0, 0) * A(0, 0, math.rad(-32)), P.Gold, S)
		Kit.block(m, "Flight", V(0.5, 0.36, 0.1), CF(0.62, 0.66, -0.9) * A(0, 0, math.rad(-32)), P.Sky, S)
	end,
	Hat = function(m)
		Kit.cylinder(m, "Brim", 2.1, 0.24, CF(0, -0.6, 0) * A(0.25, 0, 0), P.Ink, S)
		Kit.cylinder(m, "Top", 1.3, 1.3, CF(0, 0.1, 0) * A(0.25, 0, 0), P.Purple, S)
		Kit.cylinder(m, "Ribbon", 1.36, 0.34, CF(0, -0.32, 0) * A(0.25, 0, 0), P.Pink, S)
	end,
	Cog = function(m)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			Kit.block(m, "Tooth", V(0.44, 0.5, 0.45), CF(math.sin(a) * 0.86, math.cos(a) * 0.86, 0) * A(0, 0, -a), P.Cloud, S)
		end
		Kit.cylinder(m, "Wheel", 1.6, 0.42, CF() * flat, P.Cloud, S)
		Kit.cylinder(m, "Hole", 0.66, 0.5, CF() * flat, P.Deep)
	end,
	Lock = function(m)
		Kit.block(m, "Body", V(1.5, 1.2, 0.7), CF(0, -0.4, 0), P.Yellow, S)
		for k = 0, 5 do
			local a = math.pi * k / 5
			Kit.block(m, "Bow", V(0.26, 0.42, 0.3), CF(math.cos(a) * 0.46, 0.3 + math.sin(a) * 0.5, 0) * A(0, 0, a), P.Cloud, S)
		end
		Kit.ball(m, "Key", 0.36, CF(0, -0.35, -0.36), P.Ink)
	end,
	Home = function(m)
		Kit.block(m, "House", V(1.4, 1.1, 0.9), CF(0, -0.45, 0), P.Cream, S)
		for _, s in { -1, 1 } do
			Kit.block(m, "Roof", V(1.35, 0.32, 1.1), CF(s * 0.48, 0.36, 0) * A(0, 0, s * math.rad(-38)), P.Red, S)
		end
		Kit.block(m, "Door", V(0.42, 0.66, 0.2), CF(0, -0.66, -0.42), P.Sky, S)
	end,
	Lift = function(m)
		for _, s in { -1, 1 } do
			Kit.block(m, "Arrow", V(0.46, 1.3, 0.5), CF(s * 0.38, 0.36, 0) * A(0, 0, s * math.rad(46)), P.Mint, S)
		end
		Kit.block(m, "Shaft", V(0.5, 1.4, 0.5), CF(0, -0.45, 0), P.Mint, S)
	end,
	Skull = function(m)
		-- (Knocked out: a dizzy face, nothing grim.)
		Kit.ball(m, "Face", 1.9, CF(), P.Yellow, S)
		for _, s in { -1, 1 } do
			for _, r in { -1, 1 } do
				Kit.block(m, "Eye", V(0.14, 0.62, 0.2), CF(s * 0.4, 0.2, -0.86) * A(0, 0, r * math.rad(45)), P.Ink)
			end
		end
		Kit.egg(m, "Mouth", V(0.5, 0.36, 0.2), CF(0, -0.42, -0.84), P.Ink)
	end,
	-- For the Robux shop: ice, a glitch, a knight, more time, and a gem for the shop itself.
	Freeze = function(m)
		local ice = Color3.fromRGB(150, 220, 255)
		for k = 0, 2 do
			local turn = A(0, 0, k * math.pi / 3)
			Kit.block(m, "Arm", V(0.26, 2.1, 0.3), CF() * turn, ice, S)
			for _, s in { -1, 1 } do
				for _, x in { -1, 1 } do
					Kit.block(m, "Twig", V(0.18, 0.56, 0.24), CF() * turn * CF(x * 0.2, s * 0.68, 0) * A(0, 0, -x * s * math.rad(48)), P.shade(ice, 0.4), S)
				end
			end
		end
		Kit.ball(m, "Heart", 0.5, CF(), P.White, { material = Enum.Material.Neon })
	end,
	Glitch = function(m)
		-- (A bolt, cut into slices that have slipped sideways.)
		local violet, teal = P.Violet, Color3.fromRGB(110, 236, 226)
		for k, b in { { 0.34, 0.78, 1.0 }, { 0.02, 0.44, 0.86 }, { 0.12, 0.06, 1.42 }, { -0.12, -0.34, 0.8 }, { 0.02, -0.72, 0.52 } } do
			Kit.block(m, "Slice", V(b[3], 0.3, 0.4), CF(b[1], b[2], 0), P.White, S)
			Kit.block(m, "Slip", V(b[3] * 0.5, 0.3, 0.32), CF(b[1] + (if k % 2 == 0 then -0.62 else 0.62) * b[3], b[2], 0.06), if k % 2 == 0 then teal else violet, S)
		end
		Kit.block(m, "Bit", V(0.24, 0.24, 0.3), CF(-0.8, 0.72, 0), violet, S)
		Kit.block(m, "Bit", V(0.24, 0.24, 0.3), CF(0.84, -0.62, 0), teal, S)
	end,
	Guard = function(m)
		Kit.egg(m, "Helm", V(1.7, 1.9, 1.5), CF(0, -0.1, 0), P.SlateLight, S)
		Kit.block(m, "Slit", V(1.24, 0.26, 0.4), CF(0, 0, -0.62), Color3.fromRGB(190, 170, 255), { material = Enum.Material.Neon })
		Kit.block(m, "Brow", V(1.5, 0.24, 0.5), CF(0, 0.3, -0.54), P.Gold, S)
		Kit.block(m, "Nose", V(0.24, 0.9, 0.4), CF(0, -0.18, -0.7), P.Gold, S)
		Kit.egg(m, "Plume", V(0.4, 1, 0.8), CF(0, 1.02, 0.1) * A(0.4, 0, 0), P.Purple, S)
		Kit.egg(m, "Chin", V(1.1, 0.5, 0.8), CF(0, -0.9, -0.24), P.Slate, S)
	end,
	Time = function(m)
		Kit.cylinder(m, "Rim", 2.1, 0.4, CF(0, -0.1, 0) * flat, P.Gold, S)
		Kit.cylinder(m, "Face", 1.7, 0.5, CF(0, -0.1, 0) * flat, P.White, S)
		Kit.block(m, "Hand", V(0.18, 0.66, 0.2), CF(0, 0.16, -0.24), P.Ink)
		Kit.block(m, "Hand", V(0.18, 0.52, 0.2), CF(0.18, -0.24, -0.24) * A(0, 0, math.rad(62)), P.Red)
		Kit.cylinder(m, "Button", 0.4, 0.34, CF(0, 1.1, 0), P.Gold, S)
		Kit.block(m, "Ear", V(0.3, 0.3, 0.3), CF(0.86, 0.7, 0) * A(0, 0, math.rad(-45)), P.Gold, S)
	end,
	Hatch = function(m)
		-- A cocoon with a bolt of lightning down the front of it.
		Kit.egg(m, "Egg", V(1.75, 2.2, 1.5), CF(0, -0.05, 0), P.Violet, S)
		for k, y in { -0.62, 0, 0.6 } do
			Kit.egg(m, "Wrap", V(if k == 2 then 1.86 else 1.6, 0.42, 1.6), CF(0, y, 0) * A(0, 0, 0.16), P.shade(P.Violet, 0.4), S)
		end
		local slab = A(0, math.rad(90), 0)
		local lean = CF(0, 0, -0.95) * A(0, 0, -0.12)
		Kit.wedge(m, "Bolt", V(0.3, 0.8, 0.46), lean * CF(0.05, 0.38, 0) * slab, P.Yellow, S)
		Kit.wedge(m, "Bolt", V(0.3, 0.8, 0.46), lean * CF(-0.05, -0.38, 0) * A(0, 0, math.rad(180)) * slab, P.Yellow, S)
		Kit.block(m, "Bolt", V(0.56, 0.15, 0.3), lean, P.Yellow, S)
	end,
	Gem = function(m)
		-- A cut stone: a flat top, a wide middle, a point.
		local c = P.Purple
		for k = -1, 1 do
			Kit.block(m, "Top", V(0.62, 0.5, 0.5), CF(k * 0.6, 0.5, 0) * A(0, 0, -k * 0.32), P.shade(c, if k == 0 then 0.5 else 0.3 - k * 0.1), S)
		end
		for _, s in { -1, 1 } do
			Kit.wedge(m, "Point", V(0.5, 1.2, 1.02), CF(s * 0.51, -0.36, 0) * A(math.pi, 0, 0) * A(0, s * math.rad(-90), 0), if s < 0 then P.shade(c, 0.16) else P.shade(c, -0.1), S)
		end
		Kit.egg(m, "Glint", V(0.4, 0.16, 0.2), CF(-0.4, 0.58, -0.26) * A(0, 0, 0.3), P.White, S)
	end,
	-- Vespera's: a butterfly, a crescent of moondust, and a moonbloom.
	Butterfly = function(m)
		for _, s in { -1, 1 } do
			Wings.side(m, CF(s * 0.1, -0.05, 0), s, 1.5, Wings.Vespera, 1)
		end
		Kit.egg(m, "Body", V(0.24, 1.3, 0.3), CF(0, 0, -0.06), P.Ink, S)
		for _, s in { -1, 1 } do
			Kit.block(m, "Feeler", V(0.06, 0.5, 0.06), CF(s * 0.16, 0.8, -0.06) * A(0, 0, -s * 0.5), P.Ink, S)
		end
	end,
	Dust = function(m)
		for k = 0, 10 do
			local a = math.rad(48 + k * 26.4)
			local thick = 0.12 + math.sin(k / 10 * math.pi) * 0.62
			local far = 0.95 - thick / 2
			Kit.egg(m, "Moon", V(thick, 0.6, 0.4), CF(math.cos(a) * far, math.sin(a) * far, 0) * A(0, 0, a), Color3.fromRGB(122, 232, 236), S)
		end
		for _, at in { V(0.5, 0.2, 0), V(0.9, -0.12, 0), V(0.42, -0.34, 0) } do
			Kit.block(m, "Spark", V(0.26, 0.26, 0.26), CF(at) * A(0, 0, math.rad(45)), Color3.fromRGB(255, 226, 150), S)
		end
	end,
	Bloom = function(m)
		Kit.block(m, "Stem", V(0.18, 1.1, 0.18), CF(0, -0.65, 0), Color3.fromRGB(44, 128, 128), S)
		for k = -2, 2 do
			Kit.egg(m, "Petal", V(0.5, 1.25, 0.32), CF(k * 0.26, 0.3 - math.abs(k) * 0.08, math.abs(k) * 0.1) * A(0, 0, -k * 0.42), if k % 2 == 0 then Color3.fromRGB(200, 164, 255) else Color3.fromRGB(168, 122, 244), S)
		end
		Kit.ball(m, "Heart", 0.46, CF(0, 0.36, -0.3), Color3.fromRGB(255, 222, 130), S)
	end,
}

MAKE.Zoom = MAKE.Boost

function Icon.build(kind: string, parent: Instance)
	local make = MAKE[kind]
	if make then
		make(parent)
	end
end

Icon.names = MAKE

return Icon
