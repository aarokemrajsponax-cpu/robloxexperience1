--!strict
-- The floating stage over the island that Orin starts the owner's shows from (Controllers/ShowScene), and the
-- thing on it he does it with: a big red button, a lever, a rocket, a snow globe, the sun's own light cord, a
-- golden tap. Each knows how it is `t` seconds from the moment it happens (before that, it's about to).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Look = require(script.Parent.Parent.UI.Look)

local StageView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE = Palette.White
local GOLD, PALE = Palette.Gold, rgb(255, 232, 140)
local LILAC, DEEP, INK = rgb(222, 212, 246), rgb(92, 70, 160), rgb(48, 38, 84)
local RED, DARK = rgb(236, 44, 56), rgb(150, 22, 40)
local quiet = { shadow = false }

-- Where it hangs: off the edge of the plaza, looking (its -Z) across the island.
StageView.FRAME = CF(Plot.CENTRE + V(0, 100, 150))

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- Things that move together.
type Group = { { part: BasePart, off: CFrame } }
local function moves(at: CFrame, list: { BasePart }): Group
	local g: Group = {}
	for _, p in list do
		table.insert(g, { part = p, off = at:Inverse() * p.CFrame })
	end
	return g
end
local function put(g: Group, at: CFrame)
	for _, x in g do
		x.part.CFrame = at * x.off
	end
end

local function platform(m: Instance, f: CFrame)
	Kit.cylinder(m, "Top", 21, 0.6, f * CF(0, -0.3, 0), rgb(120, 92, 196), quiet)
	Kit.cylinder(m, "Inner", 15.4, 0.1, f * CF(0, 0.02, 0), rgb(94, 70, 166), quiet)
	Kit.cylinder(m, "Body", 22, 1.5, f * CF(0, -1.35, 0), DEEP, quiet)
	Kit.cylinder(m, "Under", 15, 1.6, f * CF(0, -2.8, 0), INK, quiet)
	Kit.cylinder(m, "Engine", 9, 0.8, f * CF(0, -3.9, 0), rgb(150, 220, 255), { material = NEON, shadow = false })
	Kit.ring(m, "Rim", 21.6, 0.7, 0.6, f * CF(0, -0.2, 0), { GOLD, PALE }, 32, quiet)
	Kit.ring(m, "Line", 15.6, 0.24, 0.08, f * CF(0, 0.06, 0), { GOLD }, 32, quiet)
	for k = 0, 7 do
		local turn = f * A(0, k * math.pi / 4, 0)
		Kit.triangle(m, "Point", (turn * CF(-1.3, 0.09, -4.6)).Position, (turn * CF(1.3, 0.09, -4.6)).Position, (turn * CF(0, 0.09, -7.4)).Position, 0.08, if k % 2 == 0 then GOLD else LILAC, quiet)
		local post = turn * A(0, math.pi / 8, 0) * CF(0, 0, -9.8)
		Kit.cylinder(m, "Post", 0.7, 1.5, post * CF(0, 0.75, 0), GOLD, quiet)
		Kit.ball(m, "Lamp", 1.15, post * CF(0, 1.95, 0), rgb(255, 244, 214), { material = NEON, shadow = false })
	end
end

type Prop = (m: Instance, f: CFrame) -> (t: number, hit: boolean) -> ()
local PROPS: { [string]: Prop } = {}

-- A plate with words on it, on a post.
local function sign(m: Instance, at: CFrame, words: string, wide: number)
	Kit.block(m, "SignPost", V(0.3, 2.2, 0.3), at * CF(0, 1.1, 0.16), INK, quiet)
	local plate = Kit.block(m, "Sign", V(wide, 1.7, 0.24), at * CF(0, 2.7, 0), Palette.Yellow, quiet)
	Kit.block(m, "SignEdge", V(wide + 0.3, 2, 0.18), at * CF(0, 2.7, 0.08), INK, quiet)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0
	g.Parent = plate
	local t = Look.text(g, "Words", 38, true, Look.INK)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = words
end

local function button(size: number, words: string): Prop
	return function(m, f)
		local at = f * CF(0, 0, -2.5 * size ^ 0.7)
		-- (Stripes round the foot, so nobody can say they weren't warned.)
		Kit.cylinder(m, "Foot", 4.9 * size, 0.5, at * CF(0, 0.25, 0), INK, quiet)
		for k = 0, 15 do
			Kit.block(m, "Stripe", V(1.02 * size, 0.7, 0.4), at * A(0, k * math.pi / 8, 0) * CF(0, 0.62, -2.28 * size) * A(0, 0, 0.12), if k % 2 == 0 then Palette.Yellow else INK, quiet)
		end
		Kit.cylinder(m, "Drum", 4.3 * size, 1.1, at * CF(0, 0.8, 0), rgb(196, 190, 220), quiet)
		Kit.cylinder(m, "Collar", 3.9 * size, 0.34, at * CF(0, 1.46, 0), GOLD, quiet)
		Kit.cylinder(m, "Well", 3.4 * size, 0.1, at * CF(0, 1.62, 0), DARK, quiet)
		local top: { BasePart } = {
			Kit.cylinder(m, "Cap", 3.1 * size, 0.8, at * CF(0, 1.95, 0), RED, quiet),
			Kit.egg(m, "Dome", V(3.1 * size, 0.9 * size ^ 0.6, 3.1 * size), at * CF(0, 2.35, 0), RED, quiet),
			Kit.egg(m, "Shine", V(1 * size, 0.12, 0.5 * size), at * CF(-0.6 * size, 2.35 + 0.4 * size ^ 0.6, -0.5 * size) * A(-0.2, 0, 0.24), rgb(255, 170, 170), quiet),
		}
		local g = moves(at, top)
		local glow = Kit.cylinder(m, "Glow", 3.9 * size, 0.2, at * CF(0, 1.66, 0), rgb(255, 120, 110), { material = NEON, fade = 1, shadow = false })
		sign(m, at * CF(3.9 * size ^ 0.8, 0, 0.6) * A(0, 0.36, 0), words, if #words > 12 then 5.4 else 5)
		local lamps: { BasePart } = {}
		for _, x in { -1, 1 } do
			local p = at * CF(x * 3.1 * size, 0, 2.4)
			Kit.cylinder(m, "Pole", 0.4, 2.6 * size, p * CF(0, 1.3 * size, 0), rgb(196, 190, 220), quiet)
			table.insert(lamps, Kit.egg(m, "Siren", V(1.1, 1.3, 1.1), p * CF(0, 2.6 * size + 0.5, 0), RED, quiet))
		end
		return function(t, hit)
			local down = if t < 0 then 0 elseif t < 0.05 then t / 0.05 elseif t < 0.5 then 1 else 1 - smooth((t - 0.5) / 0.4) * 0.55
			put(g, at * CF(0, -0.62 * down, 0))
			for _, p in top do
				p.Color = (if p.Name == "Shine" then rgb(255, 170, 170) else RED):Lerp(rgb(255, 150, 120), if t >= 0 then math.max(0, 1 - t / 2) else 0)
			end
			glow.Transparency = if t >= 0 then 0.1 + 0.5 * math.clamp(t / 3, 0, 1) else 1
			for k, p in lamps do
				local on = t >= 0 and math.floor(t * 5 + k) % 2 == 0
				p.Material = if on then NEON else Enum.Material.SmoothPlastic
				p.Color = if on then rgb(255, 90, 80) else DARK
			end
			if hit then
				local p = (at * CF(0, 1.8, 0)).Position
				Effects.ring(p, WHITE, 26 * size, 0.4)
				Effects.ring(p, RED, 38 * size, 0.6)
				Effects.burst(p + V(0, 1, 0), RED, 18 * size, 12)
				Effects.bits(p, { RED, Palette.Yellow, WHITE }, 18, 30, 0.6, 0.9)
			end
		end
	end
end
PROPS.Button = button(1, "DO NOT PRESS")
PROPS.Mega = button(1.75, "REALLY, DON'T!")

function PROPS.Lever(m, f)
	local at = f * CF(0, 0, -2.7)
	Kit.block(m, "Base", V(4.4, 1.3, 3), at * CF(0, 0.65, 0), rgb(64, 66, 104), quiet)
	Kit.block(m, "Plate", V(4.7, 0.3, 3.3), at * CF(0, 1.35, 0), GOLD, quiet)
	Kit.block(m, "Slot", V(0.8, 0.1, 2.6), at * CF(0, 1.52, 0), INK, quiet)
	for _, x in { -1, 1 } do
		Kit.cylinder(m, "Hinge", 1.5, 0.5, at * CF(x * 0.75, 1.5, 0) * A(0, 0, math.pi / 2), rgb(196, 190, 220), quiet)
	end
	local pin = at * CF(0, 1.5, 0)
	local arm = moves(pin, {
		Kit.cylinder(m, "Arm", 0.62, 4.2, pin * CF(0, 2.1, 0), rgb(210, 206, 230), quiet),
		Kit.cylinder(m, "Band", 0.8, 0.4, pin * CF(0, 3.3, 0), GOLD, quiet),
		Kit.cylinder(m, "Grip", 0.6, 3.2, pin * CF(0, 4.3, 0) * A(0, 0, math.pi / 2), INK, quiet),
		Kit.ball(m, "Knob", 1, pin * CF(-1.7, 4.3, 0), RED, quiet),
		Kit.ball(m, "Knob", 1, pin * CF(1.7, 4.3, 0), RED, quiet),
	})
	-- Two coils, for it to jump between.
	local ends: { Vector3 } = {}
	for _, x in { -1, 1 } do
		local c = at * CF(x * 5, 0, 1.4)
		Kit.cylinder(m, "CoilFoot", 2.4, 0.6, c * CF(0, 0.3, 0), INK, quiet)
		Kit.cylinder(m, "Core", 0.8, 5, c * CF(0, 2.8, 0), rgb(176, 110, 60), quiet)
		for k = 0, 5 do
			Kit.cylinder(m, "Coil", 1.9 - k * 0.12, 0.34, c * CF(0, 1 + k * 0.72, 0), rgb(232, 150, 84), quiet)
		end
		Kit.ball(m, "Bulb", 1.9, c * CF(0, 6, 0), rgb(214, 216, 240), { shine = 0.2, shadow = false })
		table.insert(ends, (c * CF(0, 6, 0)).Position)
	end
	local arcs: { Part } = {}
	for _ = 1, 16 do
		table.insert(arcs, Kit.block(m, "Arc", V(0.22, 0.22, 1), at, rgb(255, 246, 180), { material = NEON, fade = 1, shadow = false }))
	end
	local random = Random.new(4)
	local redo = 0
	return function(t, hit)
		local x = smooth((t + 0.2) / 0.2)
		put(arm, pin * A(-0.62 + 1.5 * x - math.sin(math.clamp(t / 0.3, 0, 1) * math.pi) * 0.12, 0, 0))
		if t >= 0 and t - redo > 0.05 then
			redo = t
			-- (Two crooked lines between the bulbs, somewhere new each time.)
			for n = 0, 1 do
				local a = ends[1]
				for k = 1, 8 do
					local b = ends[1]:Lerp(ends[2], k / 8) + (if k < 8 then V(0, random:NextNumber(-0.6, 1.6), random:NextNumber(-0.9, 0.9)) else Vector3.zero)
					local p = arcs[n * 8 + k]
					p.Size = V(0.22, 0.22, (b - a).Magnitude + 0.1)
					p.CFrame = CFrame.lookAt((a + b) / 2, b)
					p.Transparency = if random:NextNumber() < 0.75 then 0 else 0.6
					a = b
				end
			end
		end
		if hit then
			for _, p in ends do
				Effects.dome(p, Palette.Mutation.Shocked.main, 9, 0.4)
				Effects.sparkle(p, Palette.Mutation.Shocked.glow, 18, 18, 0.7)
			end
			Effects.ring((at * CF(0, 1.6, 0)).Position, Palette.Mutation.Shocked.main, 34, 0.5)
		end
	end
end

function PROPS.Rocket(m, f)
	local at = f * CF(0.6, 0, -4.2)
	Kit.cylinder(m, "Pad", 4.6, 0.5, at * CF(0, 0.25, 0), INK, quiet)
	Kit.ring(m, "PadEdge", 4.5, 0.4, 0.3, at * CF(0, 0.5, 0), { Palette.Yellow, INK }, 20, quiet)
	local up = at * CF(0, 1.3, 0)
	local body: { BasePart } = {
		Kit.cylinder(m, "Body", 1.9, 4.2, up * CF(0, 2.3, 0), WHITE, quiet),
		Kit.cylinder(m, "Stripe", 1.96, 0.5, up * CF(0, 1.1, 0), RED, quiet),
		Kit.cylinder(m, "Stripe", 1.96, 0.3, up * CF(0, 4.1, 0), RED, quiet),
		Kit.egg(m, "Nose", V(1.9, 3.2, 1.9), up * CF(0, 4.4, 0), RED, quiet),
		Kit.cylinder(m, "Port", 1, 0.2, up * CF(0, 3, -0.93) * A(math.pi / 2, 0, 0), GOLD, quiet),
		Kit.cylinder(m, "Glass", 0.72, 0.26, up * CF(0, 3, -0.94) * A(math.pi / 2, 0, 0), rgb(150, 220, 255), { material = NEON, shadow = false }),
		Kit.cylinder(m, "Nozzle", 1.2, 0.7, up * CF(0, -0.1, 0), rgb(120, 116, 140), quiet),
	}
	for k = 0, 2 do
		table.insert(body, Kit.wedge(m, "Fin", V(0.24, 1.8, 1.2), up * A(0, k * math.pi * 2 / 3 + 0.4, 0) * CF(0, 0.7, 1.45) * A(0, math.pi, 0), RED, quiet))
	end
	local fire: { BasePart } = {
		Kit.egg(m, "Fire", V(1.4, 6, 1.4), up * CF(0, -2.6, 0), rgb(255, 232, 140), { material = NEON, fade = 1, shadow = false }),
		Kit.egg(m, "Fire", V(2.3, 9, 2.3), up * CF(0, -3.8, 0), rgb(255, 130, 40), { material = NEON, fade = 1, shadow = false }),
	}
	for _, p in fire do
		table.insert(body, p)
	end
	local ship = moves(up, body)
	-- The fuse: from in front of him, round to the back of it.
	local way = { V(-0.9, 0.12, -1.5), V(-1.7, 0.12, -2.4), V(-1.6, 0.12, -3.6), V(-0.8, 0.3, -4.1), V(0.4, 0.9, -4.2) }
	local bits: { Part } = {}
	for k = 1, #way - 1 do
		for n = 0, 3 do
			local a, b = way[k]:Lerp(way[k + 1], n / 4), way[k]:Lerp(way[k + 1], (n + 1) / 4)
			table.insert(bits, Kit.block(m, "Fuse", V(0.16, 0.16, (b - a).Magnitude + 0.06), CFrame.lookAt((f * CF(a:Lerp(b, 0.5))).Position, (f * CF(b)).Position), rgb(196, 170, 130), quiet))
		end
	end
	local ember = Kit.ball(m, "Ember", 0.5, f, rgb(255, 220, 120), { material = NEON, fade = 1, shadow = false })
	local puff = -1
	return function(t, hit)
		-- (Lit just after his hand gets there, and there just as it goes.)
		local x = math.clamp((t + 0.95) / 0.95, 0, 1)
		local lit = t >= -0.95 and t < 0
		for k, p in bits do
			p.Transparency = if k / #bits <= x and t >= -0.95 then 1 else 0
		end
		local spot = bits[math.clamp(math.floor(x * #bits) + 1, 1, #bits)].CFrame.Position
		ember.CFrame = CF(spot)
		ember.Transparency = if lit then 0 else 1
		if lit and t - puff > 0.09 then
			puff = t
			Effects.sparkle(spot, rgb(255, 214, 110), 4, 7, 0.35)
		end
		local shiver = if lit then math.sin(t * 90) * 0.04 * x else 0
		put(ship, up * CF(shiver, 48 * math.max(0, t) ^ 2, 0) * A(0, math.max(0, t) * 2, 0))
		for k, p in fire do
			p.Transparency = if t >= 0 and t < 2.4 then (if k == 1 then 0.05 else 0.45) + math.sin(t * 60 + k) * 0.05 else 1
		end
		if hit then
			puff = -1
			local p = (at * CF(0, 0.6, 0)).Position
			Effects.dust(p, 20)
			Effects.dust(p, 12)
			Effects.dome(p, rgb(255, 190, 90), 14, 0.4)
			Effects.bits(p, { rgb(255, 200, 90), rgb(255, 120, 40), WHITE }, 20, 30, 0.7, 0.9)
		end
	end
end

function PROPS.Globe(m, f)
	local hold = f * CF(0, 2.75, -2.3)
	local parts: { BasePart } = {
		Kit.cylinder(m, "Stand", 3.1, 0.7, hold * CF(0, -1.75, 0), rgb(120, 72, 60), quiet),
		Kit.cylinder(m, "StandTop", 2.7, 0.3, hold * CF(0, -1.3, 0), GOLD, quiet),
		Kit.ball(m, "Glass", 4, hold, rgb(196, 232, 255), { material = Enum.Material.Glass, fade = 0.78, shine = 0.1, shadow = false }),
		Kit.egg(m, "Shine", V(0.5, 1.3, 0.2), hold * CF(-1.2, 0.8, -1.34) * A(0.4, 0.6, 0.5), WHITE, { material = NEON, fade = 0.3, shadow = false }),
		-- (The island, very small.)
		Kit.cylinder(m, "Isle", 2.7, 0.3, hold * CF(0, -0.95, 0), Palette.Grass, quiet),
		Kit.cylinder(m, "Road", 1.5, 0.06, hold * CF(0, -0.78, 0), Palette.PathLight, quiet),
		Kit.block(m, "Tower", V(0.42, 1.1, 0.42), hold * CF(0, -0.3, 0), WHITE, quiet),
		Kit.block(m, "TowerTop", V(0.56, 0.14, 0.56), hold * CF(0, 0.3, 0), GOLD, quiet),
		Kit.ball(m, "Light", 0.24, hold * CF(0, 0.5, 0), rgb(150, 220, 255), { material = NEON, shadow = false }),
	}
	for k = 0, 5 do
		local a = k * math.pi / 3
		table.insert(parts, Kit.block(m, "Base", V(0.42, 0.26, 0.34), hold * A(0, a, 0) * CF(0, -0.68, -1), Palette.Purple, quiet))
		table.insert(parts, Kit.ball(m, "Tree", 0.24, hold * A(0, a + 0.5, 0) * CF(0, -0.64, -1.02), rgb(255, 170, 206), quiet))
	end
	local g = moves(hold, parts)
	local snow: { { part: Part, a: number, out: number, y: number } } = {}
	local random = Random.new(6)
	for _ = 1, 22 do
		local p = Kit.ball(m, "Snow", random:NextNumber(0.1, 0.2), hold, WHITE, { material = NEON, shadow = false })
		table.insert(snow, { part = p, a = random:NextNumber(0, 6.28), out = random:NextNumber(0.2, 1.5), y = random:NextNumber(-0.7, 1.4) })
	end
	return function(t, hit)
		local shaking = t > -1.35 and t < -0.15
		local up = smooth((t + 0.2) / 0.2) * 5.9
		local at = hold * CF(if shaking then math.sin(t * 24) * 0.42 else 0, up + (if shaking then math.sin(t * 17) * 0.3 else 0), if t > -0.2 then 1.9 * smooth((t + 0.2) / 0.2) else 0) * A(0, 0, if shaking then math.sin(t * 24) * 0.3 else 0)
		put(g, at)
		for k, s in snow do
			-- (Lying at the bottom till it's shaken, then a storm of its own.)
			local much = smooth((t + 1.35) / 0.5)
			local a = s.a + t * (2 + k % 3) * much
			local out = math.min(s.out, math.sqrt(math.max(0.04, 3 - s.y * s.y)) * 0.86)
			local y = -0.74 + (s.y + 0.74 + math.sin(t * 3 + k) * 0.3) * much
			s.part.CFrame = at * CF(math.cos(a) * out, y, math.sin(a) * out)
		end
		if hit then
			local p = (at * CF(0, 0.6, 0)).Position
			Effects.dome(p, rgb(196, 232, 255), 16, 0.5)
			Effects.sparkle(p, WHITE, 40, 30, 1.2)
			Effects.ring(p, Palette.Mutation.Frozen.main, 30, 0.6)
		end
	end
end

function PROPS.Cord(m, f)
	-- The sun, on a flex like any other light.
	local sun = f * CF(1.7, 15, -0.8)
	local ball = Kit.ball(m, "Sun", 6.4, sun, rgb(255, 226, 120), { material = NEON, shadow = false })
	local halo = Kit.ball(m, "Halo", 8.2, sun, rgb(255, 200, 90), { material = NEON, fade = 0.72, shadow = false })
	local rays: { Part } = {}
	for k = 0, 11 do
		table.insert(rays, Kit.block(m, "Ray", V(0.5, if k % 2 == 0 then 2.2 else 1.4, 0.5), sun * A(0, 0, k * math.pi / 6) * CF(0, 5, 0), rgb(255, 214, 90), { material = NEON, shadow = false }))
	end
	Kit.cylinder(m, "Cap", 2.2, 0.8, sun * CF(0, 3.3, 0), GOLD, quiet)
	Kit.cylinder(m, "Flex", 0.3, 40, sun * CF(0, 23, 0), INK, quiet)
	local from = f * CF(1.7, 11.9, -0.8)
	local cord = moves(from, {
		Kit.cylinder(m, "Cord", 0.14, 4.7, from * CF(0, -2.35, 0), WHITE, quiet),
		Kit.ball(m, "Bead", 0.5, from * CF(0, -4.6, 0), GOLD, quiet),
		Kit.egg(m, "Star", V(0.4, 1.5, 0.4), from * CF(0, -5.3, 0), PALE, { material = NEON, shadow = false }),
		Kit.egg(m, "Star", V(1.5, 0.4, 0.4), from * CF(0, -5.3, 0), PALE, { material = NEON, shadow = false }),
	})
	return function(t, hit)
		local down = if t < -0.12 then 0 elseif t < 0 then smooth((t + 0.12) / 0.12) else 1 - smooth(t / 0.3)
		put(cord, from * CF(0, -1.7 * down, 0) * A(0, 0, if t > 0 then math.sin(t * 9) * 0.12 * math.max(0, 1 - t / 2) else 0))
		local off = smooth((t - 0.04) / 0.14)
		ball.Material = if off > 0.5 then Enum.Material.SmoothPlastic else NEON
		ball.Color = rgb(255, 226, 120):Lerp(rgb(70, 58, 104), off)
		halo.Transparency = 0.72 + 0.28 * off
		for k, p in rays do
			p.Transparency = off
			p.CFrame = sun * A(0, 0, k * math.pi / 6 + t * 0.3) * CF(0, 5, 0)
		end
		if hit then
			Effects.sparkle(sun.Position, PALE, 24, 20, 0.8)
		end
	end
end

function PROPS.Tap(m, f)
	local at = f * CF(0, 0, -3.1)
	Kit.cylinder(m, "Foot", 3.6, 0.7, at * CF(0, 0.35, 0), INK, quiet)
	Kit.cylinder(m, "FootTop", 3, 0.3, at * CF(0, 0.85, 0), PALE, quiet)
	Kit.cylinder(m, "Pipe", 1.9, 2.2, at * CF(0, 2, 0), GOLD, quiet)
	Kit.cylinder(m, "Collar", 2.4, 0.5, at * CF(0, 2.6, 0), PALE, quiet)
	Kit.ball(m, "Elbow", 2.4, at * CF(0, 3.2, 0), GOLD, quiet)
	Kit.cylinder(m, "Spout", 1.8, 4.6, at * CF(0, 3.2, -2.3) * A(math.pi / 2, 0, 0), GOLD, quiet)
	Kit.ball(m, "Bend", 1.9, at * CF(0, 3.2, -4.6), GOLD, quiet)
	Kit.cylinder(m, "Mouth", 1.8, 1.4, at * CF(0, 2.5, -4.6), GOLD, quiet)
	Kit.cylinder(m, "Lip", 2.3, 0.4, at * CF(0, 1.8, -4.6), PALE, quiet)
	-- The wheel, facing him.
	local hub = at * CF(0, 3.2, 1.5) * A(math.pi / 2, 0, 0)
	Kit.cylinder(m, "Axle", 0.6, 1.4, at * CF(0, 3.2, 1) * A(math.pi / 2, 0, 0), rgb(196, 190, 220), quiet)
	local wheel: { BasePart } = Kit.ring(m, "Wheel", 2.7, 0.42, 0.42, hub, { RED }, 18, quiet) :: any
	table.insert(wheel, Kit.cylinder(m, "Hub", 1, 0.6, hub, PALE, quiet))
	for k = 0, 2 do
		table.insert(wheel, Kit.block(m, "Spoke", V(2.7, 0.3, 0.3), hub * A(0, k * math.pi / 3, 0), RED, quiet))
	end
	local g = moves(hub, wheel)
	local mouth = (at * CF(0, 1.6, -4.6)).Position
	local pour = Kit.egg(m, "Pour", V(1.3, 26, 1.3), CF(mouth - V(0, 12, 0)), PALE, { material = NEON, fade = 1, shadow = false })
	local last = 0
	return function(t, hit)
		put(g, hub * A(0, -5.2 * smooth((t + 1.4) / 1.4) - math.max(0, 1 - math.abs(t) * 4) * 0.3, 0))
		pour.Transparency = if t >= 0 then 0.35 + 0.1 * math.sin(t * 30) else 1
		if hit then
			last = 0
			Effects.ring(mouth, GOLD, 20, 0.5)
			Effects.sparkle(mouth, PALE, 30, 22, 0.9)
		end
		if t >= 0 and t < 3 and t - last > 0.12 then
			last = t
			Effects.coins(mouth, 5)
		end
	end
end

-- One of them by itself, for a picture (UI/OwnerPanel). (No words on a sign show up in one of those.)
function StageView.prop(parent: Instance, prop: string)
	local m = Kit.model(nil, "Prop")
	PROPS[prop](m, CF())(-3, false)
	for _, d in m:GetChildren() do
		if string.sub(d.Name, 1, 4) == "Sign" or d.Name == "Pole" or d.Name == "Siren" then
			d:Destroy()
		end
	end
	m.Parent = parent
end

export type Stage = { model: Model, step: (t: number, hit: boolean) -> () }
-- `t`: seconds from the moment it happens. `hit`: this is that moment.
function StageView.make(parent: Instance, prop: string): Stage
	local m = Kit.model(nil, "Stage")
	platform(m, StageView.FRAME)
	local step = PROPS[prop](m, StageView.FRAME)
	step(-3, false)
	m.Parent = parent
	return { model = m, step = step }
end

return StageView
