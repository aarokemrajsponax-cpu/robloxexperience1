--!strict
-- A cocoon: silk wound in chunky bands round a glowing core, with a warm seam down the front where
-- it will one day open. Every rarity is wound in its own colours and wears something of its own, so
-- it can be told across the arena by its outline as well as its colour:
--   Common     a cotton tuft and two leaves        Uncommon  a cradle of leaves and a blossom
--   Rare       a skirt of ice crystals             Epic      crescent horns, and stars circling it
--   Legendary  golden spikes and two halos         Mythic    folded wings of light, rainbow shards
--
-- Built standing at `at` (its middle), about four and a half studs tall. `moving` is what a screen
-- turns, bobs or recolours each frame (client/Views/CocoonView).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)

local Cocoon = {}

export type Built = {
	model: Model,
	core: Part,
	seam: Part,
	bands: { Part },
	colours: { Color3 },
	orbit: { { part: BasePart, radius: number, high: number, turn: number, speed: number, tilt: number } },
	halos: { { parts: { Part }, offsets: { CFrame }, speed: number, tilt: number } },
	light: PointLight,
}

local Neon = Enum.Material.Neon
local Glass = Enum.Material.Glass

function Cocoon.build(rarity: string, at: CFrame, parent: Instance?): Built
	local look = Palette.Rarity[rarity] or Palette.Rarity.Common
	local m = Kit.model(nil, "Cocoon")
	local w = look.wraps
	local finest = rarity == "Mythic" or rarity == "Legendary"

	-- The core: what shines out between the bands.
	local core = Kit.egg(m, "Core", Vector3.new(2.62, 4.2, 2.62), at, look.glow:Lerp(look.main, 0.35), { material = Neon, shadow = false })
	m.PrimaryPart = core

	-- Silk, wound one way and then the other, fattest just below the middle and drawn in to a point
	-- at each end. The bands overlap, and the core shows where they cross.
	local bands: { Part } = {}
	local rows = { { -1.72, 0.92 }, { -1.18, 1.36 }, { -0.55, 1.62 }, { 0.1, 1.64 }, { 0.72, 1.44 }, { 1.26, 1.12 }, { 1.72, 0.78 } }
	for k, row in rows do
		local y, r = row[1], row[2]
		local slant = math.rad(if k % 2 == 0 then 15 else -11)
		local band = Kit.egg(m, "Band", Vector3.new(r * 2, 1.34, r * 2), at * CFrame.new(0, y, 0) * CFrame.Angles(0, k * 0.55, slant), w[(k - 1) % #w + 1], {
			material = if rarity == "Rare" then Glass else Enum.Material.SmoothPlastic,
			fade = if rarity == "Rare" then 0.1 else 0,
			shine = if finest then 0.1 else 0.03,
		})
		table.insert(bands, band)
	end
	-- One fine bright thread, wound over the top of it all.
	for k, t in { { -0.86, 1.56, -13 }, { 0.42, 1.6, 12 }, { 1.0, 1.34, -12 } } do
		local _ = k
		Kit.cylinder(m, "Thread", t[2] * 2, 0.09, at * CFrame.new(0, t[1], 0) * CFrame.Angles(0, t[1], math.rad(t[3])), Palette.shade(look.glow, 0.3), { material = Neon, shadow = false })
	end

	-- Its two ends, drawn in, and a curl to hang it by.
	Kit.egg(m, "Tip", Vector3.new(0.9, 1.7, 0.9), at * CFrame.new(0, 2.2, 0), w[2], { shine = 0.03 })
	Kit.egg(m, "Tip", Vector3.new(0.95, 1.5, 0.95), at * CFrame.new(0, -2.15, 0), w[1], { shine = 0.03 })

	-- The seam: a lick of light down the front.
	local seam = Kit.egg(m, "Seam", Vector3.new(0.3, 2.0, 0.5), at * CFrame.new(0, 0, -1.5) * CFrame.Angles(math.rad(3), 0, math.rad(6)), look.glow, { material = Neon, shadow = false })

	local built: Built = {
		model = m,
		core = core,
		seam = seam,
		bands = bands,
		colours = w,
		orbit = {},
		halos = {},
		light = Kit.light(core, look.glow, if finest then 2.4 else 1.3, if finest then 18 else 11),
	}

	local function leaf(cf: CFrame, long: number, colour: Color3)
		Kit.egg(m, "Leaf", Vector3.new(long * 0.48, long, 0.2), cf * CFrame.new(0, long / 2, 0), colour)
		Kit.egg(m, "Vein", Vector3.new(0.1, long * 0.8, 0.24), cf * CFrame.new(0, long / 2, 0), Palette.shade(colour, 0.35), { shadow = false })
	end
	local function halo(across: number, y: number, colours: { Color3 }, speed: number, tilt: number, bars: number)
		local cf = at * CFrame.new(0, y, 0) * CFrame.Angles(tilt, 0, tilt * 0.5)
		local list = Kit.ring(m, "Halo", across, 0.2, 0.26, cf, colours, bars, { material = Neon, shadow = false })
		local offsets = {}
		for _, p in list do
			table.insert(offsets, cf:Inverse() * p.CFrame)
		end
		table.insert(built.halos, { parts = list, offsets = offsets, speed = speed, tilt = tilt })
	end
	local function circle(part: BasePart, radius: number, high: number, turn: number, speed: number, tilt: number)
		part.CFrame = at * CFrame.Angles(tilt, turn, 0) * CFrame.new(0, high, -radius)
		table.insert(built.orbit, { part = part, radius = radius, high = high, turn = turn, speed = speed, tilt = tilt })
	end

	if rarity == "Common" then
		for _, p in { { 0, 2.75, 0, 0.85 }, { 0.42, 2.55, 0.1, 0.6 }, { -0.4, 2.55, -0.1, 0.62 } } do
			Kit.ball(m, "Tuft", p[4], at * CFrame.new(p[1], p[2], p[3]), Palette.Cream)
		end
		leaf(at * CFrame.new(0.2, 2.25, 0) * CFrame.Angles(0, 0.4, math.rad(-72)), 1.2, Palette.Lime)
		leaf(at * CFrame.new(-0.2, 2.25, 0) * CFrame.Angles(0, -0.4, math.rad(72)), 1.2, Palette.Mint)
	elseif rarity == "Uncommon" then
		for k = 1, 5 do
			leaf(at * CFrame.new(0, -2.35, 0) * CFrame.Angles(0, k / 5 * math.pi * 2, 0) * CFrame.new(0, 0, -0.5) * CFrame.Angles(math.rad(-34), 0, 0), 2.5, if k % 2 == 0 then Palette.Lime else Color3.fromRGB(70, 200, 120))
		end
		local top = at * CFrame.new(0, 2.75, 0)
		for k = 1, 5 do
			Kit.egg(m, "Petal", Vector3.new(0.6, 0.24, 0.95), top * CFrame.Angles(0, k / 5 * math.pi * 2, 0) * CFrame.new(0, 0, -0.52) * CFrame.Angles(math.rad(24), 0, 0), Palette.Pink)
		end
		Kit.ball(m, "Heart", 0.55, top * CFrame.new(0, 0.12, 0), Palette.Yellow)
	elseif rarity == "Rare" then
		for k = 1, 7 do
			local long = if k % 2 == 0 then 2.3 else 1.6
			local cf = at * CFrame.new(0, -2.2, 0) * CFrame.Angles(0, k / 7 * math.pi * 2, 0) * CFrame.new(0, 0, -0.85) * CFrame.Angles(math.rad(-38), k, 0)
			Kit.block(m, "Crystal", Vector3.new(0.5, long, 0.5), cf * CFrame.new(0, long / 2, 0) * CFrame.Angles(0, math.rad(45), 0), if k % 2 == 0 then Color3.fromRGB(176, 240, 255) else Color3.fromRGB(110, 190, 255), { material = Glass, fade = 0.15, shine = 0.2 })
			Kit.block(m, "Tip", Vector3.new(0.35, 0.35, 0.35), cf * CFrame.new(0, long, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0), Palette.White, { material = Neon, shadow = false })
		end
		for k, c in { { 0, 1.7, 0 }, { 0.42, 1.1, -24 }, { -0.42, 1.2, 24 } } do
			Kit.block(m, "Crystal", Vector3.new(0.44, c[2], 0.44), at * CFrame.new(c[1], 2.6 + c[2] * 0.2, 0) * CFrame.Angles(0, 0, math.rad(c[3])) * CFrame.Angles(0, math.rad(45), 0), if k == 1 then Color3.fromRGB(190, 244, 255) else Color3.fromRGB(110, 190, 255), { shine = 0.2 })
		end
	elseif rarity == "Epic" then
		for _, side in { -1, 1 } do
			for k = 0, 4 do
				local a = k / 4
				local cf = at * CFrame.new(side * (0.55 + math.sin(a * 2.2) * 0.95), 2.15 + a * 1.6, 0) * CFrame.Angles(0, 0, side * (-0.9 + a * 1.7))
				Kit.egg(m, "Horn", Vector3.new(0.62 - a * 0.36, 0.78, 0.62 - a * 0.36), cf, if k == 4 then Palette.Yellow else Palette.shade(w[1], -0.1 + a * 0.35), { shine = 0.08 })
			end
		end
		for k = 1, 4 do
			local s = Kit.block(m, "Star", Vector3.new(0.42, 0.42, 0.42), at, if k % 2 == 0 then Palette.Yellow else Palette.Pink, { material = Neon, shadow = false })
			circle(s, 2.55, (k % 2 - 0.5) * 1.1, k / 4 * math.pi * 2, 1.1, math.rad(14))
		end
	elseif rarity == "Legendary" then
		for k = 1, 6 do
			local cf = at * CFrame.new(0, 1.95, 0) * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(0, 0, -0.62) * CFrame.Angles(math.rad(-20), 0, 0)
			Kit.egg(m, "Spike", Vector3.new(0.42, 1.7, 0.42), cf * CFrame.new(0, 0.6, 0), Palette.Gold, { shine = 0.2 })
			Kit.ball(m, "Gem", 0.34, cf * CFrame.new(0, 1.5, 0), Palette.Rainbow[k], { material = Neon, shadow = false })
		end
		halo(4.6, 0.35, { Palette.Gold, Palette.Gold, Palette.Yellow }, 0.7, math.rad(16), 18)
		halo(3.9, -1.2, { Palette.Orange, Palette.Gold }, -0.9, math.rad(-12), 14)
	elseif rarity == "Mythic" then
		for _, side in { -1, 1 } do
			local hinge = at * CFrame.new(side * 0.7, 0.4, 1.15) * CFrame.Angles(0, side * math.rad(38), side * math.rad(-14))
			local upper = { { wide = 1.9, high = 3.1, colour = w[1] }, { wide = 1.45, high = 2.4, colour = w[2] }, { wide = 0.95, high = 1.6, colour = w[4] } }
			for k, u in upper do
				Kit.egg(m, "Wing", Vector3.new(u.wide, u.high, 0.16 + k * 0.05), hinge * CFrame.new(side * 1.25, 1.35, 0) * CFrame.Angles(0, 0, side * math.rad(-28)), u.colour, { material = Neon, fade = 0.25, shadow = false })
			end
			Kit.egg(m, "Wing", Vector3.new(1.4, 1.9, 0.16), hinge * CFrame.new(side * 1.05, -0.75, 0) * CFrame.Angles(0, 0, side * math.rad(28)), w[5], { material = Neon, fade = 0.25, shadow = false })
			Kit.egg(m, "Wing", Vector3.new(0.85, 1.15, 0.22), hinge * CFrame.new(side * 1.05, -0.75, 0) * CFrame.Angles(0, 0, side * math.rad(28)), w[3], { material = Neon, fade = 0.2, shadow = false })
		end
		for k = 1, 6 do
			local s = Kit.block(m, "Shard", Vector3.new(0.32, 0.9, 0.32), at, Palette.Rainbow[k], { material = Neon, shadow = false })
			circle(s, 2.7, math.sin(k * 2) * 0.9, k / 6 * math.pi * 2, 1.4, math.rad(10))
		end
		halo(4.9, -1.7, Palette.Rainbow, 0.9, math.rad(8), 18)
	end
	if parent then
		m.Parent = parent
	end
	return built
end

return Cocoon
