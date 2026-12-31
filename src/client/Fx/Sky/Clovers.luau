--!strict
-- A fresh green morning, clovers turning in the air like windmills, and far off, where an arc of golden light comes
-- down, a pot with all the gold anybody could want.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local SkyKit = require(script.Parent.Parent.SkyKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HOLD, around = SkyKit.HOLD, SkyKit.around
local PLAIN: Kit.Look = { shadow = false }
local LEAF, PALE, IRON = rgb(74, 182, 92), rgb(156, 228, 138), rgb(58, 56, 82)
local POT = math.pi + 0.7

local function build(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(255, 255, 255), rgb(236, 248, 240), rgb(248, 252, 236) }, 10, 190, 50, 0, 0.025)
	SkyKit.hills(add, { rgb(104, 192, 98), rgb(80, 170, 92), rgb(134, 210, 112), rgb(66, 152, 90) }, 11, 76)
	-- The pot, on a hill of its own.
	local foot = around(POT, 300, 22)
	add(Kit.egg(HOLD, "Hill", V(200, 140, 150), CF(foot - V(0, 58, 0)) * A(0, POT, 0), rgb(120, 204, 104), PLAIN))
	local at = CFrame.lookAt(foot, V(SkyKit.C.X, foot.Y, SkyKit.C.Z))
	add(Kit.egg(HOLD, "Pot", V(72, 58, 72), at * CF(0, 30, 0), IRON, PLAIN))
	add(Kit.cylinder(HOLD, "Rim", 66, 9, at * CF(0, 54, 0), Palette.shade(IRON, 0.16), PLAIN))
	for _, x in { -1, 1 } do
		add(Kit.egg(HOLD, "Foot", V(13, 18, 13), at * CF(x * 20, 4, -12), IRON, PLAIN))
		add(Kit.cylinder(HOLD, "Ear", 18, 6, at * CF(x * 36, 42, 0) * A(math.pi / 2, 0, 0), Palette.shade(IRON, 0.16), PLAIN))
	end
	add(Kit.egg(HOLD, "Gold", V(58, 34, 58), at * CF(0, 56, 0), rgb(255, 196, 54), { shine = 0.1, shadow = false }))
	local random = Random.new(8)
	for k = 1, 16 do
		local a, out = k * 2.399, 6 + k * 1.4
		add(Kit.cylinder(HOLD, "Coin", 13, 2.6, at * CF(math.cos(a) * out, 73 - out * 0.42, math.sin(a) * out) * A(random:NextNumber(-0.7, 0.7), a, random:NextNumber(-0.7, 0.7)), if k % 2 == 0 then Palette.Gold else rgb(255, 232, 130), { shine = 0.12, shadow = false }))
	end
	-- The arc of light it stands at the end of.
	local from, to = foot + V(0, 60, 0), around(POT + 1.9, 330, -20)
	for _, x in { { out = 0, fade = 0.35, colour = rgb(255, 214, 104) }, { out = 13, fade = 0.5, colour = rgb(255, 244, 196) }, { out = 26, fade = 0.62, colour = rgb(170, 236, 150) } } do
		local was: Vector3? = nil
		for k = 0, 22 do
			local t = k / 22
			local spot = from:Lerp(to, t) + V(0, math.sin(t * math.pi) * (170 + x.out), 0) - (to - from).Unit * math.cos(t * math.pi) * x.out
			if was then
				local gap = spot - was
				add(Kit.block(HOLD, "Arc", V(13, 13, gap.Magnitude + 2), CFrame.lookAt(was + gap / 2, spot), x.colour, { material = Enum.Material.Neon, fade = x.fade + math.abs(t - 0.5) * 0.3, shadow = false }))
			end
			was = spot
		end
	end
end

local live = SkyKit.alive("Clovers", function(folder)
	local random = Random.new(4)
	local clovers: { { parts: { BasePart }, offs: { CFrame }, turn: number, out: number, high: number, spin: number, seed: number } } = {}
	for k = 1, 11 do
		local wide = random:NextNumber(5, 9)
		local parts: { BasePart }, offs: { CFrame } = {}, {}
		local function add(p: BasePart)
			table.insert(parts, p)
			table.insert(offs, p.CFrame)
		end
		for n = 0, 3 do
			local leaf = A(0, 0, n * math.pi / 2)
			for _, x in { -1, 1 } do
				add(Kit.egg(folder, "Leaf", V(1.1, 1.8, 0.4) * wide, leaf * CF(x * 0.36 * wide, 1.2 * wide, 0) * A(0, 0, -x * 0.52), if n % 2 == 0 then LEAF else rgb(92, 200, 104), PLAIN))
			end
		end
		add(Kit.ball(folder, "Middle", 0.7 * wide, CF(), PALE, PLAIN))
		table.insert(clovers, { parts = parts, offs = offs, turn = k * 2.399, out = 95 + k * 14, high = random:NextNumber(62, 130), spin = random:NextNumber(0.3, 0.7) * (if k % 2 == 0 then 1 else -1), seed = k })
	end
	return function(n, move)
		for _, c in clovers do
			local at = around(c.turn + n.now * 0.02, c.out, c.high + math.sin(n.now * 0.6 + c.seed) * 8)
			local cf = CFrame.lookAt(at, SkyKit.C + V(0, 20, 0)) * A(math.sin(n.now * 0.7 + c.seed) * 0.3, math.sin(n.now * 0.5 + c.seed) * 0.4, n.now * c.spin)
			for k, p in c.parts do
				move(p, cf * c.offs[k])
			end
		end
	end
end)

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 9.6, bright = 2.8, ambient = rgb(122, 142, 122), outdoor = rgb(142, 164, 138), top = rgb(246, 255, 214), exposure = 0.12, air = 0.2, haze = 0.7, airColour = rgb(150, 214, 238), airFade = rgb(186, 238, 214), tint = rgb(252, 255, 249), contrast = 0.09, bloom = 0.3 },
	air = "sparks",
	aura = "Royal",
	tune = "base",
}

return Sky
