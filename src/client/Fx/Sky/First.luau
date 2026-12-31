--!strict
-- The first six skies there were: the storms, the galaxy, the gold rain, and all of them at once. (What falls out
-- of the storms is in Fx/Strikes, their giants in Views/TitanView, and their light in Views/Mood.)

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)

local V, CF = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local BUILD: { [string]: (add: SkyKit.Add) -> () } = {}

function BUILD.Thunder(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(70, 76, 110), rgb(86, 92, 130), rgb(56, 60, 92) }, 21, 184, 70, 0, 0.035)
end
function BUILD.Blizzard(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(206, 228, 246), rgb(180, 210, 236), rgb(226, 240, 252) }, 12, 176, 58, 0, 0.05)
	-- Curtains of light, waving.
	for n, x in { { out = 250, from = 2.0, to = 4.2, colour = rgb(110, 255, 206) }, { out = 290, from = 2.5, to = 4.9, colour = rgb(130, 180, 255) }, { out = 262, from = -0.9, to = 1.1, colour = rgb(130, 240, 255) } } do
		for k = 0, 23 do
			local a = x.from + (x.to - x.from) * k / 23
			local edge = math.sin(k / 23 * math.pi)
			local high = 60 + 60 * edge + math.sin(k * 0.9 + n) * 14
			local p, beam = SkyKit.ray("Aurora", CFrame.lookAt(SkyKit.C + V(math.sin(a) * x.out, 62 + n * 14 + math.sin(k * 0.55 + n) * 12, math.cos(a) * x.out), SkyKit.C + V(0, 62 + n * 14, 0)), V(0, high, 0), x.out * (x.to - x.from) / 23 * 1.3, x.out * (x.to - x.from) / 23 * 1.3, x.colour, { 1, 0.3, 0.55, 0.8, 1 })
			add(p, { wave = k * 0.42 + n * 2, beams = { beam } })
		end
	end
end
function BUILD.Meteors(add: SkyKit.Add)
	SkyKit.moon(add, SkyKit.C + V(-190, 150, -320), 170, rgb(74, 42, 50), rgb(255, 104, 36))
	SkyKit.clouds(add, { rgb(150, 74, 70), rgb(112, 54, 62), rgb(186, 98, 74) }, 14, 178, 50, 0, 0.03)
end
function BUILD.Galaxy(add: SkyKit.Add)
	SkyKit.spiral(add, SkyKit.C + V(170, 215, -330), 250, 180)
	SkyKit.planet(add, SkyKit.C + V(-290, 120, -210), 84, rgb(150, 92, 226), rgb(108, 60, 184), rgb(255, 176, 230), 0.42)
	SkyKit.planet(add, SkyKit.C + V(300, 110, -120), 46, rgb(84, 150, 240), rgb(56, 108, 200), nil, -0.3)
	SkyKit.planet(add, SkyKit.C + V(120, 120, 330), 58, rgb(255, 146, 120), rgb(226, 100, 110), rgb(255, 224, 160), -0.5)
end
function BUILD.Gold(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(255, 236, 190), rgb(255, 220, 158), rgb(255, 246, 220) }, 15, 172, 58, 0, 0.03)
	for k = 1, 10 do
		-- (Light, coming down between them.)
		local a = k / 10 * math.pi * 2
		local top, foot = SkyKit.C + V(math.sin(a) * 60, 190, math.cos(a) * 60), SkyKit.C + V(math.sin(a) * (130 + k % 3 * 30), 0, math.cos(a) * (130 + k % 3 * 30))
		local p, beam = SkyKit.ray("Rays", CF(top), foot - top, 12, 34 + k % 3 * 12, rgb(255, 222, 130), { 0.5, 0.62, 0.8, 1 })
		add(p, { beams = { beam }, wave = k * 1.3 })
	end
end
function BUILD.Chaos(add: SkyKit.Add)
	SkyKit.clouds(add, { rgb(124, 46, 74), rgb(88, 32, 64), rgb(164, 60, 82) }, 18, 158, 62, 0, 0.1)
	SkyKit.moon(add, SkyKit.C + V(-215, 140, -330), 140, rgb(66, 34, 50), rgb(255, 80, 60))
	SkyKit.planet(add, SkyKit.C + V(250, 130, -200), 60, rgb(150, 92, 226), rgb(108, 60, 184), rgb(255, 176, 230), 0.42)
end

local First: { [string]: SkyKit.Sky } = {}
for kind, x in {
	Thunder = { "downpour", "Storm", "tempest" }, Blizzard = { "blizzard", "Ice", "snowfall" }, Meteors = { "cinders", "Fire", "tempest" },
	Galaxy = { "stars", "Cosmic", "cosmos" }, Gold = { "gold", "Royal", "rush" }, Chaos = { "cinders", "Fire", "tempest" },
} :: { [string]: { string } } do
	First[kind] = { build = BUILD[kind], light = Mood.LIGHTS[kind], air = x[1], aura = x[2], tune = x[3] }
end

return First
