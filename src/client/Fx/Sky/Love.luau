--!strict
-- A pink evening, hearts going up in it like balloons, and a great one of lights over the sea that beats.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Find = require(ReplicatedStorage.Shared.Models.Find)
local SkyKit = require(script.Parent.Parent.SkyKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HOLD, around = SkyKit.HOLD, SkyKit.around
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local ROSE, RED, CREAM = rgb(255, 128, 162), rgb(228, 52, 92), rgb(255, 226, 222)
local LIGHTS, WIDE = 48, 5.6 -- in the great heart: how many, and how big it is (its shape's 32 across)

local function build(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(255, 190, 204), rgb(250, 164, 188), rgb(255, 214, 214) }, 6, 206, 44, 0, 0.025)
	local sun = around(math.pi - 0.75, 360, 46)
	add(Kit.ball(HOLD, "Sun", 96, CF(sun), rgb(255, 214, 190), NEON))
	add(Kit.ball(HOLD, "Glow", 132, CF(sun), rgb(255, 150, 160), { material = Enum.Material.Neon, fade = 0.84, shadow = false }))
	SkyKit.hills(add, { rgb(222, 122, 156), rgb(200, 102, 146), rgb(238, 146, 168) }, 11, 62)
end

local live = SkyKit.alive("Love", function(folder)
	local mid = CFrame.lookAt(around(math.pi + 0.72, 300, 150), SkyKit.C + V(0, 40, 0))
	local lights: { { part: Part, x: number, y: number } } = {}
	for k = 1, LIGHTS do
		local a = k / LIGHTS * math.pi * 2
		local x = 16 * math.sin(a) ^ 3
		local y = 13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a) + 2
		table.insert(lights, { part = Kit.ball(folder, "Light", 7, CF(), if k % 2 == 0 then CREAM else ROSE, NEON), x = x, y = y })
	end
	local core = Find.heart(folder, CF(), 88, RED, { material = Enum.Material.Neon, fade = 0.25, shadow = false })
	local set: { CFrame } = {}
	for k, p in core do
		set[k] = p.CFrame
	end
	local random = Random.new(14)
	local hearts: { { parts: { BasePart }, offs: { CFrame }, at: Vector3, rise: number, seed: number } } = {}
	for k = 1, 28 do
		local turn, out = k * 2.399, 40 + (k / 28) ^ 0.7 * 210
		local wide = random:NextNumber(5, 9) * (0.8 + out / 170)
		local parts = Find.heart(folder, CF(), wide, ({ ROSE, RED, CREAM })[k % 3 + 1], { shadow = false, shine = 0.04 })
		local offs: { CFrame } = {}
		for n, p in parts do
			offs[n] = p.CFrame
		end
		table.insert(hearts, { parts = parts, offs = offs, at = V(math.sin(turn) * out, 0, math.cos(turn) * out), rise = random:NextNumber(7, 13), seed = random:NextNumber(0, 260) })
	end
	return function(n, move)
		-- (Twice, close together, and a rest.)
		local x = n.now % 1.5
		local beat = 1 + 0.09 * math.exp(-((x - 0.15) / 0.09) ^ 2) + 0.13 * math.exp(-((x - 0.48) / 0.11) ^ 2)
		for _, l in lights do
			move(l.part, mid * CF(l.x * WIDE * beat, l.y * WIDE * beat, 0))
		end
		for k, p in core do
			move(p, mid * CF(0, 10, 0) * CF(0, 0, (beat - 1) * -90) * set[k])
		end
		for _, h in hearts do
			local up = (n.now * h.rise + h.seed) % 260 - 45
			local sway = n.now * 0.8 + h.seed
			local cf = CF(SkyKit.C + h.at + V(math.sin(sway) * 6, up, math.cos(sway * 0.7) * 6)) * A(0, n.now * 0.5 + h.seed, math.sin(sway) * 0.24)
			for k, p in h.parts do
				move(p, cf * h.offs[k])
			end
		end
	end
end)

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 17.3, bright = 2.3, ambient = rgb(156, 116, 140), outdoor = rgb(178, 130, 150), top = rgb(255, 206, 196), exposure = 0.1, air = 0.27, haze = 1.5, airColour = rgb(255, 178, 190), airFade = rgb(246, 156, 176), tint = rgb(255, 247, 248), contrast = 0.09, bloom = 0.38 },
	air = "sparks",
	aura = "Royal",
	tune = "base",
}

return Sky
