--!strict
-- Raccoons, everywhere, with bags of money: catch them. Dusk, searchlights going to and fro over the island, bank
-- notes on the wind, a moon that's in on it, and the biggest raccoon of them all looking over the edge of the sea.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local SkyKit = require(script.Parent.Parent.SkyKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HOLD, around = SkyKit.HOLD, SkyKit.around
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local PLAIN: Kit.Look = { shadow = false }
local MASK = rgb(44, 38, 62)

local function build(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(104, 80, 134), rgb(142, 96, 134), rgb(82, 64, 116) }, 9, 188, 54, 0, 0.03)
	-- The moon, with a mask on.
	local at = around(math.pi - 0.62, 330, 142)
	local face = CFrame.lookAt(at, SkyKit.C + V(0, 40, 0)) * A(0, 0, 0.09)
	add(Kit.ball(HOLD, "Moon", 104, face, rgb(255, 226, 160), NEON))
	add(Kit.ball(HOLD, "Glow", 130, face, rgb(255, 190, 120), { material = Enum.Material.Neon, fade = 0.88, shadow = false }))
	add(Kit.cylinder(HOLD, "Mask", 106.5, 30, face * CF(0, 7, 0), MASK, PLAIN))
	for _, x in { -1, 1 } do
		add(Kit.egg(HOLD, "Eye", V(23, 16, 8), face * CF(x * 19, 8, -50) * A(0, x * -0.36, x * -0.14), Palette.White, NEON))
		add(Kit.egg(HOLD, "Pupil", V(8, 11, 6), face * CF(x * 17 - 4, 7, -54), MASK, PLAIN))
		-- (Tied at the side.)
		add(Kit.egg(HOLD, "Knot", V(34, 11, 6), face * CF(66, 7 + x * 8, 6) * A(0, 0, x * 0.42), MASK, PLAIN))
	end
end

local live = SkyKit.alive("Raid", function(folder)
	local lamps: { { part: Part, beam: Beam, base: CFrame, seed: number } } = {}
	for k = 1, 7 do
		local p, beam = SkyKit.ray("Rays", CF(), V(0, 330, 0), 7, 74, if k % 2 == 0 then rgb(255, 244, 200) else rgb(206, 222, 255), { 0.25, 0.5, 0.78, 1 })
		p.Parent = folder
		table.insert(lamps, { part = p, beam = beam, base = CF(around(k / 7 * math.pi * 2 + 0.3, 250, -24)), seed = k * 1.7 })
	end
	local random = Random.new(3)
	local notes: { { part: Part, mark: Part, at: Vector3, fall: number, seed: number } } = {}
	for k = 1, 34 do
		local turn, out = k * 2.399, 34 + (k / 34) ^ 0.6 * 150
		table.insert(notes, {
			part = Kit.block(folder, "Note", V(5.4, 0.14, 2.7), CF(), rgb(134, 206, 128), PLAIN),
			mark = Kit.cylinder(folder, "Mark", 1.7, 0.24, CF(), rgb(226, 248, 206), PLAIN),
			at = V(math.sin(turn) * out, 0, math.cos(turn) * out), fall = random:NextNumber(5, 9), seed = random:NextNumber(0, 130),
		})
	end
	return function(n, move)
		for _, l in lamps do
			-- (To and fro, each in its own time.)
			move(l.part, l.base * A(math.sin(n.now * 0.42 + l.seed) * 0.42, 0, math.sin(n.now * 0.31 + l.seed * 2) * 0.5))
			l.beam.Brightness = n.here * 1.1
		end
		for _, p in notes do
			local down = (n.now * p.fall + p.seed) % 130
			local sway = n.now * 1.3 + p.seed
			local cf = CF(SkyKit.C + p.at + V(math.sin(sway) * 5, 124 - down, math.cos(sway * 0.8) * 5)) * A(math.sin(sway) * 0.7, p.seed, math.cos(sway) * 0.8)
			move(p.part, cf)
			move(p.mark, cf * A(0, 0, math.pi / 2))
		end
	end
end)

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 18.35, bright = 1.7, ambient = rgb(112, 88, 132), outdoor = rgb(132, 100, 144), top = rgb(255, 196, 150), exposure = 0.08, air = 0.28, haze = 1.6, airColour = rgb(196, 118, 126), airFade = rgb(84, 54, 116), tint = rgb(255, 246, 244), contrast = 0.13, bloom = 0.46 },
	air = "embers",
	giant = { pet = "raccoon", coat = "", size = 46, way = "walk", pitch = 1.35, far = 290, high = -58, speed = 0.06 },
	giantName = "THE BIG BANDIT",
	aura = "Royal",
	tune = "rush",
}

return Sky
