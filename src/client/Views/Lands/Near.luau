--!strict
-- The nearer realms: what an ordinary cocoon goes up through.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local R = require(script.Parent.Parent.RealmKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT, SOFT = R.LIT, R.SOFT
local WHITE = rgb(255, 255, 255)

local Near: { [string]: R.Realm } = {}

-- Out of the roof and up through the clouds, with the sun coming in over the top of them.
Near.Clouds = {
	name = "ABOVE THE CLOUDS",
	sky = { top = rgb(24, 96, 226), mid = rgb(86, 184, 255), low = rgb(255, 232, 190), disc = { colour = rgb(255, 250, 220), size = 0.34, x = 0.76, y = 0.3, ring = rgb(255, 226, 140) } },
	light = R.light(rgb(150, 170, 210), rgb(255, 240, 210), { bright = 2.6 }),
	skin = { wrap = rgb(255, 255, 255), edge = rgb(150, 200, 255), glow = rgb(190, 236, 255) },
	lines = rgb(235, 248, 255),
	shot = "side",
	build = function(s)
		R.around(s, 15, -74, 74, 46, 110, function(cf, k)
			R.puff(s.home, cf, 20 + (k * 7) % 22, if k % 3 == 0 then rgb(255, 226, 214) else WHITE)
		end)
		for k = 1, 3 do
			-- (A bridge of light across it.)
			Kit.arch(s.home, "Bow", 150 - k * 9, 4.2, 2, s.base * CF(0, s.high * 0.2, 130), ({ rgb(255, 92, 112), rgb(255, 214, 80), rgb(84, 220, 255) })[k], 15, LIT)
		end
	end,
}

-- Straight up through the top of a jungle: trunks going by, vines, and things that glow.
Near.Canopy = {
	name = "THE GIANT JUNGLE",
	sky = { top = rgb(196, 255, 120), mid = rgb(28, 150, 84), low = rgb(4, 42, 46), disc = { colour = rgb(246, 255, 196), size = 0.42, x = 0.5, y = 0.06, ring = rgb(190, 255, 120) } },
	light = R.light(rgb(96, 150, 104), rgb(230, 255, 170), { bright = 2.4 }),
	skin = { wrap = rgb(58, 160, 66), edge = rgb(22, 74, 40), glow = rgb(220, 255, 110), material = Enum.Material.Grass },
	lines = rgb(214, 255, 120),
	shot = "under",
	build = function(s)
		for k = 1, 7 do
			local cf = R.at(s, k * 360 / 7 + 20, 44 + (k % 3) * 16, s.high / 2)
			local wide = 10 + (k % 3) * 4
			Kit.cylinder(s.home, "Trunk", wide, s.high * 1.6, cf, if k % 2 == 0 then rgb(92, 58, 38) else rgb(70, 44, 36), SOFT)
			for n = 1, 3 do
				local y = (n - 2) * s.high * 0.34 + (k % 4) * 9
				R.puff(s.home, cf * CF(0, y, -wide * 0.8), 20, ({ rgb(46, 150, 62), rgb(92, 190, 70), rgb(20, 104, 66) })[(k + n) % 3 + 1])
			end
			Kit.ball(s.home, "Fruit", 3.4, cf * CF(0, (k % 3 - 1) * 34, -wide * 0.8 - 7), ({ rgb(255, 120, 190), rgb(255, 220, 80), rgb(90, 255, 220) })[k % 3 + 1], LIT)
		end
	end,
}

-- Red cliffs, a sun as big as a town, and a skeleton of something that was bigger than that.
Near.Desert = {
	name = "THE BURNING SANDS",
	sky = { top = rgb(190, 44, 48), mid = rgb(255, 128, 40), low = rgb(255, 222, 130), disc = { colour = rgb(255, 246, 190), size = 0.66, x = 0.5, y = 0.52, ring = rgb(255, 196, 80) } },
	light = R.light(rgb(168, 112, 84), rgb(255, 206, 130), { bright = 2.6 }),
	skin = { wrap = rgb(226, 142, 66), edge = rgb(132, 58, 32), glow = rgb(255, 226, 110), material = Enum.Material.Sandstone },
	lines = rgb(255, 234, 150),
	shot = "side",
	build = function(s)
		for _, side in { -1, 1 } do
			for k = 1, 5 do
				local y, out = (k - 0.6) * s.high / 5, 40 + (k * 13 + side * 5) % 26
				local cf = s.base * CF(side * (out + 26), y, 30 + (k * 17) % 50) * A(0, side * 0.3, 0)
				Kit.block(s.home, "Cliff", V(52, s.high / 5 * 0.72, 44), cf, if k % 2 == 0 then rgb(206, 92, 48) else rgb(172, 62, 42), { shadow = false, material = Enum.Material.Sandstone })
				Kit.block(s.home, "Ledge", V(58, 5, 50), cf * CF(0, s.high / 5 * 0.38, 0), rgb(246, 162, 78), SOFT)
			end
		end
		-- (Ribs, across the sun.)
		for k = 1, 6 do
			for _, side in { -1, 1 } do
				local cf = s.base * CF(side * 9, 30 + k * 15, 118) * A(0, 0, -side * 1.25)
				R.arm(s.home, cf * A(0, side * math.pi / 2, 0), 6.5, 46 - math.abs(k - 3) * 5, -0.42, 5, rgb(74, 26, 30), rgb(42, 14, 24))
			end
		end
		Kit.block(s.home, "Spine", V(8, 104, 8), s.base * CF(0, 82, 119), rgb(58, 20, 28), SOFT)
	end,
}

-- A hall of ice, with the light a long way up in it.
Near.Ice = {
	name = "THE FROZEN HEIGHTS",
	sky = { top = rgb(224, 250, 255), mid = rgb(70, 182, 246), low = rgb(18, 42, 132), disc = { colour = WHITE, size = 0.3, x = 0.5, y = 0.1, ring = rgb(160, 236, 255) }, stars = 18 },
	light = R.light(rgb(130, 168, 220), rgb(220, 246, 255), { bright = 2.5 }),
	skin = { wrap = rgb(178, 236, 255), edge = rgb(56, 132, 224), glow = WHITE, material = Enum.Material.Ice },
	lines = WHITE,
	shot = "under",
	build = function(s)
		R.around(s, 20, -170, 170, 30, 74, function(cf, k)
			-- (Out of the walls, all pointing up and in.)
			local long = 26 + (k * 11) % 26
			R.spike(s.home, cf * CF(0, 0, 18) * A(-0.75, 0, (k % 3 - 1) * 0.2), 9 + k % 4, long, ({ rgb(190, 240, 255), rgb(110, 202, 255), rgb(64, 140, 240) })[k % 3 + 1], { shadow = false, shine = 0.16 }, k % 2 == 0)
		end)
		for k = 1, 3 do
			R.turning(s, s.base * CF(0, s.high * (0.2 + k * 0.25), 0), { spin = V(0, 0.5 * (if k % 2 == 0 then -1 else 1), 0) }, function(on, at)
				Kit.ring(on, "Frost", 52 - k * 5, 1.4, 0.9, at, { WHITE, rgb(130, 220, 255) }, 12, LIT)
			end)
		end
	end,
}

-- Black rock, and rivers of fire coming down it.
Near.Lava = {
	name = "INSIDE THE VOLCANO",
	sky = { top = rgb(40, 4, 12), mid = rgb(190, 26, 14), low = rgb(255, 150, 30), disc = { colour = rgb(255, 220, 110), size = 0.5, x = 0.5, y = 0.95, ring = rgb(255, 120, 20) } },
	light = R.light(rgb(140, 62, 44), rgb(255, 150, 70), { bright = 2.2 }),
	skin = { wrap = rgb(44, 30, 34), edge = rgb(20, 12, 18), glow = rgb(255, 120, 20), material = Enum.Material.Basalt },
	lines = rgb(255, 176, 50),
	shot = "over",
	build = function(s)
		for k = 1, 9 do
			local turn = k * 40
			local cf = R.at(s, turn, 52 + (k % 3) * 9, s.high / 2)
			Kit.block(s.home, "Wall", V(42, s.high * 1.7, 22), cf * CF(0, 0, 8) * A(0, (k % 2 - 0.5) * 0.5, 0), if k % 2 == 0 then rgb(34, 22, 30) else rgb(50, 30, 34), { shadow = false, material = Enum.Material.Basalt })
			if k % 2 == 1 then
				Kit.block(s.home, "Fall", V(7, s.high * 1.7, 2), cf * CF(4, 0, -5), rgb(255, 98, 16), LIT)
				Kit.block(s.home, "Core", V(3, s.high * 1.7, 2), cf * CF(4, 0, -5.6), rgb(255, 226, 120), LIT)
			end
			R.spike(s.home, cf * CF(0, (k % 4 - 2) * 30, -4) * A(-1.05, 0, 0), 13, 30, rgb(28, 18, 26), SOFT, true)
		end
		Kit.cylinder(s.home, "Lake", 150, 2, s.base * CF(0, -34, 0), rgb(255, 110, 20), LIT)
		Kit.cylinder(s.home, "Lake", 70, 2, s.base * CF(0, -33, 0), rgb(255, 224, 110), LIT)
	end,
}

-- Lightning on every side.
Near.Storm = {
	name = "THE EYE OF THE STORM",
	sky = { top = rgb(16, 12, 40), mid = rgb(70, 52, 148), low = rgb(146, 120, 236), disc = { colour = rgb(226, 220, 255), size = 0.26, x = 0.5, y = 0.16, ring = rgb(150, 130, 255) } },
	light = R.light(rgb(96, 90, 156), rgb(206, 200, 255), { bright = 2 }),
	skin = { wrap = rgb(92, 78, 176), edge = rgb(38, 30, 92), glow = rgb(255, 240, 120) },
	lines = rgb(196, 190, 255),
	shot = "under",
	build = function(s)
		-- (Rings of cloud, one over another, each turning its own way.)
		for k = 1, 4 do
			R.turning(s, s.base * CF(0, s.high * (k - 0.4) / 4, 0), { spin = V(0, if k % 2 == 0 then -0.9 else 0.7, 0) }, function(on, at)
				for n = 1, 9 do
					local cf = at * A(0, n / 9 * math.pi * 2, 0) * CF(0, (n % 3 - 1) * 5, 46 + k * 4)
					Kit.egg(on, "Cloud", V(40, 20, 24), cf, ({ rgb(66, 54, 122), rgb(44, 36, 92), rgb(96, 80, 166) })[n % 3 + 1], SOFT)
				end
			end)
		end
		-- (And what comes down through them.)
		s.things.bolts = {}
		for k = 1, 6 do
			local at = R.at(s, k * 60 + 10, 40 + (k % 2) * 14, s.high * (k / 6)).Position
			for n = 1, 5 do
				local to = at - V(s.random:NextNumber(-10, 10), 15, s.random:NextNumber(-5, 5))
				s.things.bolts[(k - 1) * 5 + n] = Kit.block(s.home, "Bolt", V(2.4, 2.4, (to - at).Magnitude + 1.4), CFrame.lookAt((at + to) / 2, to), if k % 2 == 0 then rgb(255, 244, 150) else rgb(200, 220, 255), LIT)
				at = to
			end
		end
	end,
	step = function(s, t, _now)
		-- (They come and go: never all of them together.)
		for k, d in s.things.bolts or {} do
			d.Transparency = if (t * 5 + math.floor((k - 1) / 5) * 0.37) % 1 < 0.5 then 0 else 1
		end
	end,
}

-- Past the Moon, near enough to touch.
Near.Moon = {
	name = "THE MOON",
	sky = { top = rgb(4, 4, 18), mid = rgb(14, 16, 52), low = rgb(40, 52, 120), stars = 60, disc = { colour = rgb(74, 160, 255), size = 0.2, x = 0.2, y = 0.76, ring = rgb(120, 220, 255) } },
	light = R.light(rgb(96, 102, 140), rgb(255, 250, 236), { bright = 2.8 }),
	skin = { wrap = rgb(206, 208, 220), edge = rgb(112, 116, 140), glow = rgb(190, 214, 255), material = Enum.Material.Slate },
	lines = rgb(210, 222, 255),
	shot = "side",
	build = function(s)
		local moon = s.base * CF(66, s.high * 0.52, 120)
		Kit.ball(s.home, "Moon", 150, moon, rgb(222, 222, 228), { shadow = false, material = Enum.Material.Slate })
		Kit.ball(s.home, "Glow", 160, moon * CF(0, 0, 26), rgb(190, 206, 255), { material = Enum.Material.Neon, shadow = false, fade = 0.45 })
		for k, x in { { -0.52, 0.3, 30 }, { -0.1, -0.35, 40 }, { -0.5, -0.42, 20 }, { 0.12, 0.3, 26 }, { -0.28, 0.02, 15 }, { -0.66, -0.06, 17 } } do
			local out = V(x[1], x[2], -math.sqrt(math.max(0.05, 1 - x[1] ^ 2 - x[2] ^ 2))).Unit
			Kit.cylinder(s.home, "Crater", x[3], 2, moon * CFrame.lookAt(out * 74.6, out * 90) * A(math.pi / 2, 0, 0), if k % 2 == 0 then rgb(176, 178, 190) else rgb(190, 191, 202), SOFT)
		end
		R.around(s, 12, -150, 70, 24, 60, function(cf, k)
			Kit.egg(s.home, "Rock", V(5 + k % 4 * 2, 4 + k % 3 * 2, 6), cf * A(k, k * 2, 0), rgb(120, 122, 142), { shadow = false, material = Enum.Material.Slate })
		end)
	end,
}

-- Out past everything, where the stars are close together.
Near.Stars = {
	name = "THE SEA OF STARS",
	sky = { top = rgb(10, 4, 44), mid = rgb(40, 20, 120), low = rgb(190, 60, 190), stars = 90, bands = { rgb(255, 120, 220), rgb(110, 120, 255) } },
	light = R.light(rgb(120, 100, 176), rgb(246, 220, 255), { bright = 2.4 }),
	skin = { wrap = rgb(54, 34, 130), edge = rgb(20, 12, 66), glow = rgb(255, 220, 255) },
	lines = rgb(255, 214, 255),
	shot = "under",
	build = function(s)
		R.around(s, 26, -180, 180, 26, 90, function(cf, k)
			local c = ({ rgb(255, 236, 150), rgb(160, 220, 255), rgb(255, 160, 230), WHITE })[k % 4 + 1]
			-- (Four points, like a star in a drawing.)
			local long = 6 + k % 5 * 2.4
			Kit.egg(s.home, "Star", V(long * 0.16, long * 1.6, long * 0.16), cf, c, LIT)
			Kit.egg(s.home, "Star", V(long * 1.6, long * 0.16, long * 0.16), cf, c, LIT)
			Kit.ball(s.home, "Star", long * 0.3, cf, WHITE, LIT)
		end)
		R.planet(s.home, s.base * CF(-70, s.high * 0.4, 110), 54, rgb(240, 120, 90), rgb(255, 200, 120), rgb(255, 226, 180))
		R.planet(s.home, s.base * CF(78, s.high * 0.85, 120), 40, rgb(70, 190, 210), rgb(150, 255, 240))
	end,
}

return Near
