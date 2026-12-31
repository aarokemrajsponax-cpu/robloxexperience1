--!strict
-- A golden evening in autumn: a great low sun, hills with hay on them, geese going over, and behind one of the hills
-- the turkey that all the others get their courage from.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Find = require(ReplicatedStorage.Shared.Models.Find)
local SkyKit = require(script.Parent.Parent.SkyKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HOLD, around = SkyKit.HOLD, SkyKit.around
local PLAIN: Kit.Look = { shadow = false }
local BIG = 24 -- the turkey: so many times the size of the ones on the ground
local WHERE = math.pi - 0.42

local function build(add: SkyKit.Add)
	local sun = around(math.pi + 0.72, 380, 62)
	for _, x in { { across = 128, fade = 0, colour = rgb(255, 226, 150) }, { across = 164, fade = 0.8, colour = rgb(255, 196, 104) }, { across = 226, fade = 0.9, colour = rgb(255, 170, 84) } } do
		add(Kit.ball(HOLD, "Sun", x.across, CF(sun), x.colour, { material = Enum.Material.Neon, fade = x.fade, shadow = false }))
	end
	local tops = SkyKit.hills(add, { rgb(232, 178, 84), rgb(206, 140, 62), rgb(222, 158, 70), rgb(178, 118, 60) }, 11, 84)
	for k, top in tops do
		local face = CFrame.lookAt(top, V(SkyKit.C.X, top.Y, SkyKit.C.Z))
		if k % 2 == 0 then
			-- (Round bales, on their sides: one, and two more by it.)
			for n = 0, 2 do
				local at = face * CF((n - 1) * 24, -3 - math.abs(n - 1) * 4, -8 * n) * A(0, 0.5 - n * 0.4, 0) * A(math.pi / 2, 0, 0)
				add(Kit.cylinder(HOLD, "Hay", 22, 18, at, rgb(236, 192, 98), PLAIN))
				add(Kit.cylinder(HOLD, "Hay", 14, 18.8, at, rgb(214, 162, 74), PLAIN))
				add(Kit.cylinder(HOLD, "Hay", 6, 19.6, at, rgb(244, 210, 124), PLAIN))
			end
		else
			for n = 0, 2 do
				local at = face * CF((n - 1) * 32, -4 - math.abs(n - 1) * 5, 0)
				add(Kit.cylinder(HOLD, "Trunk", 5, 26, at * CF(0, 8, 0), rgb(126, 82, 58), PLAIN))
				add(Kit.egg(HOLD, "Tree", V(34, 38, 34), at * CF(0, 34, 0), ({ rgb(226, 104, 48), rgb(244, 164, 58), rgb(196, 70, 48) })[(k + n) % 3 + 1], PLAIN))
			end
		end
	end
	-- Long thin clouds, lit from below.
	for k = 1, 9 do
		local turn = k / 9 * math.pi * 2
		add(Kit.egg(HOLD, "Cloud", V(150, 9, 34), CF(around(turn, 330, 150 + k % 3 * 34)) * A(0, turn, 0), if k % 2 == 0 then rgb(255, 224, 170) else rgb(255, 190, 140), { material = Enum.Material.Neon, fade = 0.45, shadow = false }), { wheel = 0.008, cloud = true })
	end
end

local live = SkyKit.alive("Harvest", function(folder)
	local turkey = Find.build("Turkeys", false, 1)
	turkey.model.Parent = folder
	for _, p in turkey.pieces do
		p.part.Size = p.size * BIG
	end
	local stands = CFrame.lookAt(around(WHERE, 330, -30), SkyKit.C + V(0, -30, 0))
	-- Seven geese in a V.
	local geese: { { body: Part, neck: Part, left: Part, right: Part, off: CFrame, seed: number } } = {}
	for k = 0, 6 do
		local side = if k % 2 == 0 then 1 else -1
		local row = math.ceil(k / 2)
		table.insert(geese, {
			body = Kit.egg(folder, "Goose", V(4, 3.6, 9), CF(), rgb(250, 240, 224), PLAIN),
			neck = Kit.egg(folder, "Neck", V(1.8, 1.8, 7), CF(), rgb(96, 72, 66), PLAIN),
			left = Kit.egg(folder, "Wing", V(11, 0.8, 4.6), CF(), rgb(150, 116, 96), PLAIN),
			right = Kit.egg(folder, "Wing", V(11, 0.8, 4.6), CF(), rgb(150, 116, 96), PLAIN),
			off = CF(side * row * 15, -row * 1.5, row * 12), seed = k * 0.7,
		})
	end
	return function(n, move)
		-- It comes up from behind its hill, has a look to one side and the other, and shows off its tail.
		local up = 1 - (1 - n.here) ^ 3
		local beat = n.now % 9
		local flap = if beat < 1.4 then math.sin(beat / 1.4 * math.pi) else 0
		local at = stands * CF(0, (up - 1) * 150 + math.abs(math.sin(n.now * 1.1)) * 3 + flap * 8, 0) * A(0, math.sin(n.now * 0.5) * 0.22, math.sin(n.now * 1.1) * 0.04)
		local joints: { [string]: CFrame } = {}
		for name, base in turkey.joints do
			local turn = CFrame.identity
			if name == "head" then
				turn = CF(0, 0, -math.max(0, math.sin(n.now * 2.2)) * 0.3) * A(0, math.sin(n.now * 0.8) * 0.7, 0)
			elseif name == "tail" then
				turn = A(-0.1, 0, math.sin(n.now * 1.6) * 0.07) * A(flap * 0.2, 0, 0)
			elseif name == "wingL" or name == "wingR" then
				turn = A(0, 0, (if name == "wingL" then -1 else 1) * flap * (0.9 + math.sin(n.now * 14) * 0.4))
			end
			joints[name] = CF(base.Position * BIG) * base.Rotation * turn
		end
		for _, p in turkey.pieces do
			local off = CF(p.off.Position * BIG) * p.off.Rotation
			move(p.part, at * (if p.joint then joints[p.joint] * off else off))
		end
		local a = n.now * 0.11
		local lead = CFrame.lookAt(around(a, 170, 132), around(a + 0.1, 170, 132)) * A(0, 0, 0.12)
		for _, g in geese do
			local beats = math.sin(n.now * 5 + g.seed) * 0.6
			local cf = lead * g.off * CF(0, beats * -1.4, 0)
			move(g.body, cf)
			move(g.neck, cf * CF(0, 1, -7) * A(0.12, 0, 0))
			move(g.left, cf * CF(-1.2, 1, 0) * A(0, 0, -beats) * CF(-5, 0, 0))
			move(g.right, cf * CF(1.2, 1, 0) * A(0, 0, beats) * CF(5, 0, 0))
		end
	end
end)

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 16.95, bright = 2.6, ambient = rgb(142, 114, 100), outdoor = rgb(166, 130, 106), top = rgb(255, 210, 146), exposure = 0.08, air = 0.27, haze = 1.6, airColour = rgb(255, 202, 142), airFade = rgb(236, 146, 96), tint = rgb(255, 249, 236), contrast = 0.1, bloom = 0.34 },
	air = "leaves",
	aura = "Royal",
	tune = "base",
}

return Sky
