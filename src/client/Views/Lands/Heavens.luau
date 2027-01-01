--!strict
-- What a Blessed cocoon goes up through: off the ground, out of the sky, past everything there is, and in at the
-- gates at the top of it. Then it's thrown back, all the way down, and into the middle of the world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local R = require(script.Parent.Parent.RealmKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT, SOFT = R.LIT, R.SOFT
local WHITE = rgb(255, 255, 255)
local AWAY = CF(0, -2000, 0)

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
local function glow(fade: number): Kit.Look
	return { material = Enum.Material.Neon, shadow = false, fade = fade }
end

local Heavens: { [string]: R.Realm } = {}

-- Off the pad at dawn, on a pillar of white fire, with the tower coming away from it.
Heavens.Launch = {
	name = "LIFT-OFF!",
	sky = { top = rgb(26, 30, 110), mid = rgb(226, 84, 120), low = rgb(255, 196, 96), stars = 20, disc = { colour = rgb(255, 250, 214), size = 0.3, x = 0.7, y = 0.5, ring = rgb(255, 190, 90) } },
	light = R.light(rgb(170, 130, 160), rgb(255, 216, 170), { bright = 2.4 }),
	skin = { wrap = rgb(244, 244, 250), edge = rgb(150, 160, 190), glow = rgb(255, 150, 30), material = Enum.Material.Metal },
	lines = rgb(255, 214, 130),
	shot = "side",
	build = function(s)
		local RED, PALE = rgb(222, 52, 40), rgb(250, 240, 232)
		s.things.tower = R.turning(s, s.base * CF(34, -40, 12), {}, function(on, at)
			local W, H, N = 9, 25, 6
			for _, x in { -W, W } do
				for _, z in { -W, W } do
					Kit.block(on, "Post", V(2.4, H * N, 2.4), at * CF(x, H * N / 2, z), RED, SOFT)
				end
			end
			for k = 1, N do
				local y, way = k * H, if k % 2 == 0 then 1 else -1
				local c = if k % 2 == 0 then PALE else RED
				Kit.block(on, "Deck", V(W * 2 + 5, 2, W * 2 + 5), at * CF(0, y, 0), c, SOFT)
				R.bar(on, at * V(-W * way, y - H, -W), at * V(W * way, y, -W), 1.5, PALE, SOFT)
				R.bar(on, at * V(-W, y - H, -W * way), at * V(-W, y, W * way), 1.5, PALE, SOFT)
				if k > 1 then
					-- (An arm, letting go of it.)
					Kit.block(on, "Arm", V(13, 1.8, 2.6), at * CF(-W - 7, y - 9, -W + 2), c, SOFT)
					Kit.ball(on, "Lamp", 2.8, at * CF(-W - 13.5, y - 9, -W + 2), rgb(255, 220, 90), LIT)
				end
			end
		end)
		Kit.cylinder(s.home, "Sea", 1700, 2, s.base * CF(0, -48, 0), rgb(96, 50, 130), SOFT)
		for k = 1, 5 do
			-- (The sun, lying on the water.)
			Kit.block(s.home, "Shine", V(70 + k % 2 * 46, 2, 5 + k * 3), s.base * CF(-100 - k * 14, -47.4, 130 + k * k * 11), rgb(255, 140, 70), LIT)
		end
		Kit.cylinder(s.home, "Land", 300, 3, s.base * CF(50, -46, 30), rgb(40, 50, 84), SOFT)
		Kit.cylinder(s.home, "Pad", 90, 5, s.base * CF(0, -43, 0), rgb(120, 120, 140), SOFT)
		local smoke, flame = {}, {}
		for k = 1, 18 do
			smoke[k] = Kit.egg(s.home, "Smoke", V(40, 32, 40) * (0.8 + k % 4 * 0.2), AWAY, ({ rgb(255, 170, 120), rgb(255, 236, 222), rgb(255, 206, 176) })[k % 3 + 1], SOFT)
		end
		for k = 19, 30 do
			smoke[k] = Kit.egg(s.home, "Trail", V(24, 21, 24) * (0.8 + k % 3 * 0.24), AWAY, if k % 2 == 0 then rgb(255, 214, 180) else WHITE, SOFT)
		end
		for k, c in { rgb(255, 84, 10), rgb(255, 160, 30), WHITE } do
			flame[k] = Kit.egg(s.home, "Flame", V(15 - k * 3, 50 - k * 9, 15 - k * 3), AWAY, c, glow(if k == 1 then 0.35 else 0))
		end
		s.things.smoke, s.things.flame = smoke, flame
	end,
	step = function(s, t, now)
		local tower = s.things.tower :: BasePart
		local gone = math.clamp((s.at.Y - 10) / 140, 0, 1)
		tower.CFrame = s.base * CF(34 + gone * 10, -40, 12) * A(0, 0, -gone * gone * 0.5)
		for k, p in s.things.smoke :: { BasePart } do
			if k <= 18 then
				local round, out = k * 2.4, (14 + k * 2.6) * (0.5 + gone * 1.3)
				p.CFrame = s.base * CF(math.sin(round) * out, -38 + k % 4 * 11 * (0.4 + gone) + math.sin(now * 2 + k) * 2, math.cos(round) * out)
			else
				-- (Left behind in the air, a puff at a time, and drifting out.)
				local y = (k - 19) * 13 - 34
				local since = s.at.Y - y - 26
				p.CFrame = if since > 0 then s.base * CF(math.sin(k * 2) * math.min(9, 2 + since * 0.1), y, math.cos(k * 2) * math.min(9, 2 + since * 0.1)) else AWAY
			end
		end
		for k, p in s.things.flame :: { BasePart } do
			p.CFrame = if s.falling then AWAY else s.base * CF(s.at - V(0, 26 - k * 5 + math.sin(now * (40 + k * 9)) * 1.5, 0))
		end
	end,
	view = function(_, t, _, c)
		local k = ease(t)
		return c + V(-9, -6 + k * 17, -25), c + V(4, 3 - k * 12, 0)
	end,
}

-- The whole world, a long way down, and the Moon coming up over it.
local WORLD = 300
Heavens.Orbit = {
	name = "OUT OF THIS WORLD",
	sky = { top = rgb(2, 2, 14), mid = rgb(4, 8, 40), low = rgb(10, 30, 110), stars = 90 },
	light = R.light(rgb(120, 130, 170), rgb(255, 252, 240), { bright = 2.8 }),
	skin = { wrap = rgb(240, 244, 255), edge = rgb(60, 110, 220), glow = rgb(120, 220, 255) },
	lines = rgb(190, 226, 255),
	shot = "side",
	build = function(s)
		s.things.world = R.turning(s, s.base, {}, function(on, at)
			Kit.ball(on, "World", WORLD * 2, at, rgb(20, 92, 226), SOFT)
			local function patch(up: number, round: number, wide: number, long: number, turn: number, colour: Color3, thick: number)
				-- (`up`: degrees from the top of it, as it's seen; `round`: to either side.)
				local face = at * A(0, math.rad(round), 0) * A(math.rad(-up), 0, 0) * CF(0, WORLD - 2.4, 0) * A(0, turn, 0)
				Kit.egg(on, "Patch", V(wide, thick, long), face, colour, SOFT)
			end
			local GREEN, SAND = rgb(50, 176, 74), rgb(226, 196, 110)
			for _, x in {
				{ 20, -40, 90, 50, 0.3 }, { 21, 18, 80, 44, 1.1 }, { 27, -58, 70, 60, 0.2 }, { 30, 34, 84, 62, 0.6 },
				{ 33, -12, 62, 44, 0.9 }, { 37, 46, 50, 70, 0.1 }, { 41, -34, 66, 50, 0 }, { 26, 40, 60, 50, 0.4 },
			} do
				patch(x[1], x[2], x[3], x[4], x[5], GREEN, 9)
			end
			patch(29, 37, 50, 30, 0.6, SAND, 10.4)
			patch(38, -35, 42, 26, 1.2, SAND, 10.4)
			for k = 1, 15 do
				patch(17 + k * 2, (k * 67) % 120 - 60, 56 + k % 4 * 12, 11 + k % 3 * 5, 0.25 + k % 3 * 0.2, WHITE, 11.5)
			end
		end)
		-- (The air: a bright line round the edge of it, and a softer one outside that.)
		s.things.air = {
			R.disc(s.home, AWAY, 300, rgb(150, 226, 255), LIT),
			R.disc(s.home, AWAY, 300, rgb(30, 110, 255), glow(0.45)),
			R.disc(s.home, AWAY, 300, rgb(20, 70, 255), glow(0.8)),
		}
		local moon = s.base * CF(-64, 8, 104)
		R.turning(s, moon, { with = 1.06 }, function(on, at)
			Kit.ball(on, "Moon", 62, at, rgb(226, 226, 234), { shadow = false, material = Enum.Material.Slate })
			for k, x in { { -0.4, 0.34, 14 }, { 0.16, -0.24, 17 }, { -0.5, -0.3, 10 }, { 0.3, 0.42, 9 }, { -0.1, 0.06, 8 } } do
				local out = V(x[1], x[2], -math.sqrt(1 - x[1] ^ 2 - x[2] ^ 2))
				Kit.cylinder(on, "Crater", x[3], 1.4, at * CFrame.lookAt(out * 30.7, out * 60) * A(math.pi / 2, 0, 0), if k % 2 == 0 then rgb(172, 174, 190) else rgb(190, 192, 206), SOFT)
			end
		end)
		-- (Somebody's satellite.)
		R.turning(s, s.base * CF(30, 92, 20) * A(0.3, 0.5, 0.4), { spin = V(0, 0.5, 0) }, function(on, at)
			Kit.block(on, "Body", V(6, 9, 6), at, rgb(255, 190, 60), { shadow = false, material = Enum.Material.Foil })
			for side = -1, 1, 2 do
				Kit.block(on, "Wing", V(18, 8.4, 0.6), at * CF(side * 14, 0, 0), rgb(226, 232, 245), SOFT)
				for n = 0, 1 do
					Kit.block(on, "Cell", V(7.8, 7.2, 1), at * CF(side * (9.8 + n * 8.5), 0, 0), rgb(24, 70, 210), { shadow = false, shine = 0.1 })
				end
			end
			Kit.cylinder(on, "Dish", 7, 1, at * CF(0, 6.5, 0), WHITE, SOFT)
			Kit.ball(on, "Light", 2, at * CF(0, 8, 0), rgb(255, 60, 60), LIT)
		end)
	end,
	step = function(s, _, now)
		-- (It falls away as the cocoon climbs, and the edge of it is always where whoever's looking sees the edge.)
		local eye = s.at + V(-4, 7, -25)
		local middle = V(0, s.at.Y - 322 - s.at.Y * 0.3, 108)
		local world = s.things.world :: BasePart
		world.CFrame = s.base * CF(middle) * A(0.5, 0, 0) * A(0, now * 0.07 % (math.pi * 2) * 0 + math.sin(now * 0.3) * 0.12, 0)
		local way = eye - middle
		local far = way.Magnitude
		local round = WORLD * math.sqrt(math.max(0.01, 1 - (WORLD / far) ^ 2))
		for k, p in s.things.air :: { BasePart } do
			local wide = (round + ({ 2.2, 7, 18 })[k]) * 2
			p.Size = V(0.5, wide, wide)
			p.CFrame = s.base * CFrame.lookAt(middle + way.Unit * (WORLD * WORLD / far - k), eye) * A(math.pi / 2, 0, 0) * A(0, 0, math.pi / 2)
		end
	end,
	view = function(_, _, _, c)
		return c + V(-4, 7, -25), c + V(0, 0.5, 0)
	end,
}

-- Up through the rings of something so big it has its own weather.
Heavens.Rings = {
	name = "THE GOLDEN RINGS",
	sky = { top = rgb(12, 8, 52), mid = rgb(56, 26, 110), low = rgb(214, 96, 84), stars = 70 },
	light = R.light(rgb(180, 150, 130), rgb(255, 232, 190), { bright = 2.6 }),
	skin = { wrap = rgb(255, 214, 140), edge = rgb(170, 96, 50), glow = rgb(255, 244, 200) },
	lines = rgb(255, 232, 180),
	shot = "side",
	build = function(s)
		R.turning(s, s.base * CF(-40, 54, 190) * A(-0.2, 0, 0.3), { with = 0.5, sway = V(0.02, 0, 0.02), rate = 0.1 }, function(on, at)
			R.striped(on, at, 196, rgb(206, 128, 74), {
				{ colour = rgb(246, 206, 142), to = 54 }, { colour = rgb(190, 104, 62), to = 42 }, { colour = rgb(255, 232, 184), to = 33 },
				{ colour = rgb(224, 150, 82), to = 22 }, { colour = rgb(255, 242, 210), to = 15 }, { colour = rgb(176, 88, 56), to = 6 },
			})
			-- (Plates inside plates, the inner ones thicker: bands from above and from below.)
			for k, x in {
				{ 372, rgb(150, 96, 60) }, { 362, rgb(255, 226, 170) }, { 338, rgb(214, 150, 84) }, { 322, rgb(255, 240, 206) },
				{ 296, rgb(44, 20, 34) }, { 288, rgb(244, 196, 120) }, { 262, rgb(255, 232, 184) }, { 240, rgb(190, 120, 70) }, { 222, rgb(44, 20, 34) },
			} do
				Kit.cylinder(on, "Ring", x[1] :: number, 0.6 + k * 0.5, at, x[2] :: Color3, SOFT)
			end
		end)
		-- (And what they're made of, close to.)
		for sheet = 1, 3 do
			local y = sheet * 46 - 20
			local level = s.base * CF(0, y, 0) * A(-0.12, 0, 0.24)
			for k = 1, 2 do
				Kit.block(s.home, "Band", V(380, 0.6, 18 - k * 4), level * CF(0, k * 0.1, 10 + k * 22), ({ rgb(255, 226, 170), rgb(214, 150, 84), rgb(255, 244, 214) })[(k + sheet) % 3 + 1], { shadow = false, fade = 0.12 })
			end
			for k = 1, 14 do
				local side = if k % 2 == 0 then 1 else -1
				local cf = level * CF(side * s.random:NextNumber(17, 62), s.random:NextNumber(-3, 3), s.random:NextNumber(0, 52)) * A(k, k * 2, sheet)
				local w = s.random:NextNumber(3, 9)
				Kit.block(s.home, "Rock", V(w, w * 0.8, w * 1.2), cf, ({ rgb(255, 220, 160), rgb(200, 130, 76), rgb(255, 244, 220) })[k % 3 + 1], SOFT)
			end
		end
	end,
}

-- A star going off, slowly enough to fly through.
Heavens.Supernova = {
	name = "SUPERNOVA!",
	sky = { top = rgb(8, 6, 60), mid = rgb(40, 30, 170), low = rgb(10, 10, 80), stars = 60 },
	light = R.light(rgb(200, 170, 150), rgb(255, 240, 200), { bright = 2.6, bloom = 0.7 }),
	skin = { wrap = rgb(255, 190, 70), edge = rgb(210, 70, 20), glow = WHITE },
	lines = rgb(255, 244, 200),
	shot = "side",
	build = function(s)
		local at = s.base * CF(0, 28, 96)
		R.turning(s, at, { spin = V(0, 0, 0.3), with = 0.74 }, function(on, here)
			-- (Needles of light: each goes right through it and out of the other side.)
			for k = 1, 11 do
				Kit.egg(on, "Needle", V(if k % 3 == 0 then 11 else 5, 230 + (k * 0.618 % 1) * 250, 4), here * A(0, 0, (k + k % 2 * 0.3) / 11 * math.pi), ({ rgb(255, 190, 60), rgb(70, 140, 255), rgb(255, 120, 10) })[k % 3 + 1], LIT)
			end
		end)
		-- (Fire, boiling out of it; and what's left of the star.)
		local lumps, rim, bits = {}, {}, {}
		for k = 1, 22 do
			local inner = k > 13
			local round = if inner then k * 2.4 else k / 13 * math.pi * 2
			lumps[k] = {
				p = Kit.egg(s.home, "Fire", Vector3.one, AWAY, if inner then rgb(255, 176, 20) elseif k % 2 == 0 then rgb(255, 66, 0) else rgb(214, 20, 30), LIT),
				out = V(math.cos(round), math.sin(round), if inner then -0.5 else 0.15) * (if inner then 26 else 50), wide = if inner then 52 else 58 + k % 3 * 9,
			}
		end
		lumps[23] = { p = Kit.egg(s.home, "Star", Vector3.one, AWAY, rgb(255, 250, 232), LIT), out = V(0, 0, -16), wide = 64 }
		-- (The blast of it: a ring, always getting bigger.)
		for k = 1, 28 do
			rim[k] = Kit.block(s.home, "Blast", Vector3.one, AWAY, if k % 2 == 0 then rgb(20, 90, 255) else rgb(90, 180, 255), LIT)
		end
		for k = 1, 20 do
			local round, tip = k * 2.4, math.acos(1 - 2 * ((k - 0.5) / 20))
			bits[k] = { p = Kit.wedge(s.home, "Bit", V(3, 12 + k % 4 * 5, 4 + k % 3 * 2), AWAY, ({ rgb(255, 180, 40), WHITE, rgb(70, 150, 255) })[k % 3 + 1], LIT), out = V(math.sin(tip) * math.cos(round), math.cos(tip), math.sin(tip) * math.sin(round) - 0.5).Unit }
		end
		s.things.lumps, s.things.rim, s.things.bits = lumps, rim, bits
	end,
	step = function(s, t, now)
		local middle = V(0, 28 + s.at.Y * 0.74, 96)
		local big = 0.62 + t * 0.62
		for k, x in s.things.lumps do
			local w = x.wide * big * (1 + 0.05 * math.sin(now * 9 + k * 2))
			x.p.Size = V(w, w, w * 0.8)
			x.p.CFrame = s.base * CF(middle + x.out * big)
		end
		local wide = 74 + t * 78
		local facing = s.base * CF(middle) * A(0.5, 0.35, 0)
		for k, p in s.things.rim :: { BasePart } do
			local thick = 7 - t * 3
			p.Size = V(math.pi * 2 * wide / 28 * 1.08, thick, thick)
			p.CFrame = facing * A(0, 0, k / 28 * math.pi * 2) * CF(0, wide, 0)
		end
		for k, x in s.things.bits do
			-- (Out past whoever's watching, each in its own time; never through the way up.)
			local to = middle + x.out * (56 + ((t * 1.6 + k * 0.618) % 1) * 120)
			if math.abs(to.X) < 16 and to.Z < 34 then
				to = V(if x.out.X < 0 then -16 else 16, to.Y, to.Z)
			end
			local up = x.out
			x.p.CFrame = s.base * CFrame.fromMatrix(to, up:Cross(V(0.1, 0, 1)).Unit, up)
		end
	end,
}

-- What's in the middle of all of it, with light going round it and over the top.
Heavens.Heart = {
	name = "THE BLACK HOLE",
	sky = { top = rgb(4, 3, 24), mid = rgb(16, 12, 70), low = rgb(50, 20, 110), stars = 90, bands = { rgb(60, 40, 200), rgb(120, 30, 160) } },
	light = R.light(rgb(160, 120, 110), rgb(255, 210, 150), { bright = 2.2, bloom = 0.7 }),
	skin = { wrap = rgb(40, 16, 30), edge = rgb(10, 4, 14), glow = rgb(255, 150, 30) },
	lines = rgb(255, 210, 140),
	shot = "side",
	build = function(s)
		local at, LIE = s.base * CF(0, 25, 128), A(-0.13, 0, 0.16)
		-- (Bent over the top of it, and under: always face on.)
		R.turning(s, at, { with = 0.86 }, function(on, here)
			for k, x in { { 168, rgb(120, 6, 0) }, { 160, rgb(255, 50, 0) }, { 146, rgb(255, 120, 0) }, { 130, rgb(255, 200, 90) }, { 112, rgb(3, 1, 6) }, { 103, rgb(255, 226, 170) } } do
				R.disc(on, here * CF(0, 0, 8 - k), x[1] :: number, x[2] :: Color3, LIT)
			end
			Kit.ball(on, "Hole", 99, here * CF(0, 0, -3), rgb(0, 0, 0), SOFT)
			-- (And the blaze itself, lying nearly flat.)
			for k, x in { { 262, rgb(90, 4, 20) }, { 252, rgb(220, 26, 0) }, { 226, rgb(255, 80, 0) }, { 198, rgb(255, 140, 10) }, { 172, rgb(255, 206, 100) }, { 148, rgb(255, 244, 214) }, { 126, rgb(8, 2, 8) } } do
				Kit.cylinder(on, "Blaze", x[1] :: number, 0.4 + k * 0.3, here * LIE, x[2] :: Color3, LIT)
			end
		end)
		-- (What's going round in it: quicker the nearer.)
		for n = 1, 3 do
			R.turning(s, at * LIE, { spin = V(0, 3.4 - n * 0.7, 0), with = 0.86 }, function(on, here)
				for k = 1, 8 do
					local r = 62 + n * 17 + k % 3 * 4
					Kit.block(on, "Streak", V(16 + k % 3 * 12, 3.6, 1.6), here * A(0, k / 8 * math.pi * 2 + n, 0) * CF(0, 0, r), if k % 3 == 0 then WHITE else rgb(255, 220, 130), LIT)
				end
			end)
		end
		-- (And what's going in: a world it's had already.)
		R.turning(s, at * LIE, { spin = V(0, 0.7, 0), with = 0.86 }, function(on, here)
			for k = 1, 18 do
				local w = 3 + k * 0.5
				Kit.block(on, "Bit", V(w, w * 0.8, w), here * A(0, k * 0.16 + 2, 0) * CF(0, 3 + k % 3 * 3, 128 + k * 1.6 + k % 2 * 5) * A(k, k, 0), if k % 2 == 0 then rgb(70, 110, 220) else rgb(120, 70, 190), SOFT)
			end
		end)
	end,
}

-- All of it at once, from above: every star there is, going round.
Heavens.Spiral = {
	name = "THE WHOLE GALAXY",
	sky = { top = rgb(3, 2, 20), mid = rgb(8, 5, 44), low = rgb(16, 8, 70), stars = 90 },
	light = R.light(rgb(150, 140, 190), rgb(240, 230, 255), { bright = 2.2, bloom = 0.7 }),
	skin = { wrap = rgb(120, 90, 255), edge = rgb(40, 20, 120), glow = rgb(255, 240, 200) },
	lines = rgb(226, 214, 255),
	shot = "over",
	build = function(s)
		R.turning(s, s.base * CF(0, -120, 62) * A(-0.36, 0, 0.1), { spin = V(0, -0.5, 0), with = 0.62 }, function(on, at)
			Kit.cylinder(on, "Haze", 352, 1, at * CF(0, -7, 0), rgb(14, 8, 70), LIT)
			Kit.cylinder(on, "Haze", 236, 1, at * CF(0, -6, 0), rgb(40, 8, 110), LIT)
			Kit.cylinder(on, "Haze", 134, 1, at * CF(0, -5, 0), rgb(110, 16, 130), LIT)
			-- (Two great arms and two thin ones, each a long curl of light with a brighter one along the middle of it.)
			for arm = 0, 3 do
				local great = arm % 2 == 0
				local n = if great then 11 else 8
				for k = 1, n do
					local x = k / n
					local a = arm * math.pi / 2 + x * 3.9
					local r = 30 + x * 138
					local c = if x < 0.4 then rgb(255, 150, 60):Lerp(rgb(255, 30, 130), x / 0.4) else rgb(255, 30, 130):Lerp(rgb(10, 70, 255), (x - 0.4) / 0.6)
					local long = (138 / n + r * 3.9 / n) * 0.96
					local cf = at * A(0, a, 0) * CF(0, 0, r) * A(0, -0.34 - 0.5 * (1 - x), 0)
					Kit.egg(on, "Arm", V(long + 12, 3, (if great then 40 else 17) * (1.1 - x * 0.45)), cf, c:Lerp(R.BLACK, if great then 0.3 else 0.1), LIT)
					if great then
						Kit.egg(on, "Arm", V(long + 8, 6, 15 * (1.1 - x * 0.5)), cf * CF(0, 1, 3), c:Lerp(WHITE, 0.25), LIT)
					end
				end
			end
			for k = 1, 24 do
				Kit.ball(on, "Star", 2.6 + k % 4 * 0.9, at * A(0, k * 2.4, 0) * CF(0, 5 + k % 3 * 4, 42 + k * 5.4), ({ rgb(140, 210, 255), rgb(255, 230, 170), WHITE })[k % 3 + 1], LIT)
			end
			Kit.egg(on, "Core", V(84, 26, 84), at, rgb(255, 130, 40), LIT)
			Kit.egg(on, "Core", V(58, 36, 58), at, rgb(255, 210, 120), LIT)
			Kit.egg(on, "Core", V(32, 44, 32), at, WHITE, LIT)
		end)
	end,
	view = function(_, t, _, c)
		local k = ease(t)
		return c + V(2 - k * 2, 20 + k * 12, -15 - k * 1.5), c + V(0, -4, 1)
	end,
}

return Heavens
