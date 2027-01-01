--!strict
-- What an Ethereal cocoon goes up through: places out of a dream, each a little stranger than the last; and at the
-- top of them something that lives up there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local R = require(script.Parent.Parent.RealmKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT, SOFT = R.LIT, R.SOFT
local WHITE = rgb(255, 255, 255)

local Dream: { [string]: R.Realm } = {}

-- Two ladders as thick as towers, twisting up into the dark on either side.
Dream.Helix = {
	name = "THE DOUBLE HELIX",
	sky = { top = rgb(10, 6, 60), mid = rgb(36, 22, 150), low = rgb(10, 100, 210), stars = 40, bands = { rgb(60, 190, 255), rgb(150, 70, 255) }, disc = { colour = rgb(200, 250, 255), size = 0.46, x = 0.5, y = 0.36, ring = rgb(40, 130, 255) } },
	light = R.light(rgb(90, 90, 180), rgb(190, 220, 255), { bright = 2.2 }),
	skin = { wrap = rgb(44, 120, 240), edge = rgb(70, 30, 170), glow = rgb(150, 240, 255) },
	lines = rgb(120, 220, 255),
	shot = "side",
	build = function(s)
		local STEP, TURN, WIDE = 18, 0.62, 17
		for side = -1, 1, 2 do
			R.turning(s, s.base * CF(side * 41, 0, 22), { spin = V(0, side * 1.3, 0) }, function(on, at)
				local was: { Vector3 }? = nil
				for k = 0, 12 do
					local y, a = -42 + k * STEP, k * TURN * side
					local out = V(math.cos(a) * WIDE, y, math.sin(a) * WIDE)
					local two = { at * out, at * V(-out.X, y, -out.Z) }
					R.bar(on, two[1], two[2], 1.7, rgb(150, 200, 255), LIT)
					if was then
						for n, c in { rgb(0, 96, 255), rgb(110, 0, 255) } do
							local a_, b_ = was[n], two[n]
							local more = (b_ - a_) * 0.16
							R.bar(on, a_ - more, b_ + more, 5.4, c, LIT, true)
						end
					end
					was = two
				end
			end)
		end
	end,
}

-- A wheel of stars as big as a city, turning behind it: eight signs of our own.
local SIGNS = {
	{ { -7, -5 }, { -5, 6 }, { 1, 0 }, { 7, 6 } }, -- a crown
	{ { -8, -6 }, { 0, 1 }, { 7, 7 }, { 7, -2 } }, -- an arrow
	{ { -8, 3 }, { -2, -5 }, { 5, -2 }, { 8, 6 } }, -- a cup
	{ { -6, 7 }, { 1, 3 }, { -3, -3 }, { 6, -7 } }, -- a river
	{ { -8, 0 }, { 0, 7 }, { 8, 0 }, { 0, -7 } }, -- a kite
	{ { -7, -6 }, { -1, 7 }, { 3, -1 }, { 8, 4 } }, -- a mountain
	{ { -8, 5 }, { -3, -2 }, { 3, -2 }, { 8, -7 } }, -- a ladle
	{ { -7, 2 }, { 0, -7 }, { 3, 2 }, { 7, 7 } }, -- a wing
}
Dream.Zodiac = {
	name = "THE WHEEL OF STARS",
	sky = { top = rgb(6, 12, 70), mid = rgb(16, 40, 160), low = rgb(50, 90, 240), stars = 90 },
	light = R.light(rgb(110, 110, 170), rgb(255, 236, 190), { bright = 2.3 }),
	skin = { wrap = rgb(20, 34, 120), edge = rgb(8, 12, 60), glow = rgb(255, 206, 80) },
	lines = rgb(255, 220, 130),
	shot = "side",
	build = function(s)
		local GOLD, NAVY = rgb(255, 160, 20), rgb(3, 8, 64)
		R.turning(s, s.base * CF(0, 44, 140) * A(0.1, 0, 0), { spin = V(0, 0, 0.3), with = 0.78 }, function(on, at)
			for k, d in { { 272, GOLD }, { 264, rgb(8, 20, 110) }, { 218, GOLD }, { 214, NAVY }, { 98, GOLD }, { 93, rgb(10, 26, 130) } } do
				R.disc(on, at * CF(0, 0, 6 - k), d[1] :: number, d[2] :: Color3, LIT)
			end
			for k = 1, 4 do
				Kit.block(on, "Spoke", V(1.8, 214, 1), at * CF(0, 0, 2.2) * A(0, 0, k * math.pi / 4), GOLD, LIT)
			end
			for k, sign in SIGNS do
				local cell = at * A(0, 0, (k + 0.5) * math.pi / 4) * CF(0, 78, 0)
				local was: Vector3? = nil
				for n, p in sign do
					local here = cell * V(p[1] * 2.9, p[2] * 2.1, 0)
					Kit.ball(on, "Star", if n % 2 == 0 then 9 else 6.5, CF(here), rgb(255, 236, 170), LIT)
					if was then
						R.bar(on, was, here, 1.4, rgb(70, 140, 255), LIT)
					end
					was = here
				end
				Kit.block(on, "Gem", V(14, 14, 2), at * A(0, 0, k * math.pi / 4) * CF(0, 120, -1) * A(0, 0, math.pi / 4), if k % 2 == 0 then rgb(255, 190, 60) else rgb(60, 150, 255), LIT)
			end
			-- (And a sun for the middle of it.)
			for k = 1, 4 do
				Kit.egg(on, "Ray", V(11, 90, 3), at * CF(0, 0, -2) * A(0, 0, k * math.pi / 4 + 0.39), GOLD, LIT)
			end
			Kit.egg(on, "Sun", V(50, 50, 14), at * CF(0, 0, -3), rgb(255, 196, 60), LIT)
		end)
	end,
}

-- Half a pointed arch and its pillar, twice: `half` from the middle to either side, the curve starting at `spring`.
local function pointed(on: Instance, cf: CFrame, half: number, foot: number, spring: number, thick: number, deep: number, colour: Color3, look: Kit.Look)
	local c, r = half * 0.7, half * 1.7
	local all = math.acos(c / r)
	for side = -1, 1, 2 do
		Kit.block(on, "Pillar", V(thick, spring - foot, deep), cf * CF(side * half, (spring + foot) / 2, 0), colour, look)
		local was = V(half, spring, 0)
		for k = 1, 3 do
			local a = all * k / 3
			local to = V(-c + math.cos(a) * r, spring + math.sin(a) * r, 0)
			local a_, b_ = cf * V(was.X * side, was.Y, 0), cf * V(to.X * side, to.Y, 0)
			local mid, way = (a_ + b_) / 2, (b_ - a_)
			Kit.block(on, "Arch", V(thick, way.Magnitude + thick * 0.45, deep), CFrame.fromMatrix(mid, way.Unit:Cross(cf.LookVector).Unit, way.Unit), colour, look)
			was = to
		end
	end
end
-- A cathedral with nothing in it but ice and light.
Dream.Icehall = {
	name = "THE ICE CATHEDRAL",
	sky = { top = rgb(8, 30, 110), mid = rgb(14, 70, 180), low = rgb(40, 160, 236), stars = 24 },
	light = R.light(rgb(130, 160, 220), rgb(226, 246, 255), { bright = 2.4 }),
	skin = { wrap = rgb(190, 236, 255), edge = rgb(70, 130, 230), glow = rgb(255, 190, 250), material = Enum.Material.Ice },
	lines = rgb(226, 248, 255),
	shot = "side",
	build = function(s)
		R.turning(s, s.base, { with = 0.6 }, function(on, at)
			for k = 1, 5 do
				local x = (k - 1) / 4
				pointed(on, at * CF(0, 0, 14 + (k - 1) * 27), 47, -40, 44, 9 - x, 8, rgb(206, 242, 255):Lerp(rgb(30, 110, 235), x), { shadow = false, shine = 0.08 })
				if k < 5 then
					-- (Tall windows down both sides.)
					for side = -1, 1, 2 do
						Kit.block(on, "Pane", V(2, 92, 12), at * CF(side * 54, 22, 27.5 + (k - 1) * 27), if k % 2 == 0 then rgb(110, 20, 255) else rgb(0, 110, 255), LIT)
					end
				end
			end
			Kit.block(on, "Floor", V(120, 4, 170), at * CF(0, -42, 86), rgb(150, 214, 255), { shadow = false, shine = 0.3, material = Enum.Material.Ice })
			-- (The rose: petals of light round a white one.)
			local rose = at * CF(0, 34, 136)
			Kit.block(on, "Wall", V(130, 200, 2), rose * CF(0, 10, 4), rgb(18, 52, 150), SOFT)
			R.disc(on, rose * CF(0, 0, 2), 104, rgb(210, 242, 255), SOFT)
			R.disc(on, rose * CF(0, 0, 1), 96, rgb(12, 4, 70), LIT)
			for k = 1, 12 do
				local round = rose * A(0, 0, k * math.pi / 6)
				Kit.egg(on, "Petal", V(14.4, 30, 2), round * CF(0, 27.5, 0), if k % 2 == 0 then rgb(235, 0, 130) else rgb(0, 100, 255), LIT)
				Kit.ball(on, "Bead", 6, round * A(0, 0, math.pi / 12) * CF(0, 41.6, 0), rgb(255, 190, 70), LIT)
			end
			R.disc(on, rose * CF(0, 0, -1), 25, rgb(255, 236, 190), LIT)
			for k = 1, 3 do
				-- (And what comes through it.)
				Kit.block(on, "Ray", V(9, 2, 150), rose * CF((k - 2) * 20, -8, 0) * A(-0.28, (k - 2) * 0.1, 0) * CF(0, 0, -76), rgb(255, 220, 255), { material = Enum.Material.Neon, shadow = false, fade = 0.84 })
			end
		end)
	end,
}

-- A frame with a pane in it, that somebody left hanging in the air.
local function window(on: Instance, cf: CFrame, wide: number, high: number, frame: Color3, pane: Color3, look: Kit.Look)
	Kit.block(on, "Frame", V(wide, high, 1.2), cf, frame, SOFT)
	Kit.block(on, "Pane", V(wide * 0.78, high * 0.84, 1.6), cf, pane, look)
end
-- Blue for ever, and every way out of it there is.
Dream.Windows = {
	name = "A THOUSAND DOORS",
	sky = { top = rgb(8, 20, 130), mid = rgb(20, 70, 240), low = rgb(70, 190, 255), stars = 50 },
	light = R.light(rgb(150, 160, 220), rgb(240, 246, 255), { bright = 2.4 }),
	skin = { wrap = rgb(250, 250, 255), edge = rgb(60, 110, 240), glow = rgb(255, 214, 90) },
	lines = rgb(214, 234, 255),
	shot = "side",
	build = function(s)
		-- (Far off, only the light of them.)
		R.around(s, 19, -66, 66, 120, 200, function(cf, k)
			Kit.block(s.home, "Far", V(9, 15, 0.6), cf * A((k % 5 - 2) * 0.2, (k % 7 - 3) * 0.2, (k % 3 - 1) * 0.3), if k % 4 == 0 then rgb(255, 190, 80) else rgb(130, 200, 255), LIT)
		end)
		R.around(s, 14, -78, 78, 50, 105, function(cf, k)
			window(s.home, cf * A((k % 5 - 2) * 0.24, (k % 7 - 3) * 0.24, (k % 3 - 1) * 0.35), 17, 27, WHITE, if k % 3 == 0 then rgb(255, 200, 110) else rgb(28, 80, 230), if k % 3 == 0 then LIT else SOFT)
		end)
		-- (And four standing open, with somebody else's sky in them.)
		for k, x in {
			{ turn = 32, far = 62, y = 36, low = rgb(255, 140, 40), high = rgb(255, 50, 130), disc = rgb(255, 240, 170) },
			{ turn = -34, far = 58, y = 66, low = rgb(20, 190, 130), high = rgb(10, 20, 70), disc = rgb(240, 250, 255) },
			{ turn = 30, far = 66, y = 104, low = rgb(150, 50, 255), high = rgb(30, 8, 90), disc = rgb(255, 170, 240) },
			{ turn = -28, far = 70, y = 134, low = rgb(255, 220, 90), high = rgb(60, 190, 255), disc = WHITE },
		} do
			R.turning(s, R.at(s, x.turn, x.far, x.y), { sway = V(0.06, 0.16, 0.05), rate = 0.4, rise = 2 }, function(on, at)
				Kit.block(on, "Frame", V(30, 48, 3), at, WHITE, SOFT)
				Kit.block(on, "Sky", V(24, 24, 3.6), at * CF(0, 10.4, 0), x.high, LIT)
				Kit.block(on, "Sky", V(24, 20, 3.6), at * CF(0, -11.5, 0), x.low, LIT)
				R.disc(on, at * CF(4, 3, -1.7), 12, x.disc, LIT, 1)
				Kit.wedge(on, "Hill", V(1, 15, 24), at * CF(0, -14, -1.6) * A(0, math.pi / 2, 0), x.low:Lerp(R.BLACK, 0.72), SOFT)
				-- (The door of it, swung back.)
				local hinge = at * CF(if k % 2 == 0 then 15 else -15, 0, -1.5) * A(0, if k % 2 == 0 then 0.7 else -0.7, 0)
				local way = if k % 2 == 0 then 1 else -1
				Kit.block(on, "Door", V(24, 45, 1.6), hinge * CF(way * 12, 0, 0), rgb(236, 240, 255), SOFT)
				Kit.block(on, "Panel", V(16, 15, 2.2), hinge * CF(way * 12, 10, 0), rgb(150, 186, 255), SOFT)
				Kit.block(on, "Panel", V(16, 15, 2.2), hinge * CF(way * 12, -10, 0), rgb(150, 186, 255), SOFT)
				Kit.ball(on, "Knob", 3, hinge * CF(way * 21, 0, -1.6), rgb(255, 200, 70), LIT)
			end)
		end
	end,
}

-- A house, whichever way up it's ended up: walls, a roof, a door and two windows with the lights still on.
local function house(on: Instance, cf: CFrame, wide: number, wall: Color3, roof: Color3)
	local w, h, d = wide, wide * 0.8, wide * 0.8
	Kit.block(on, "Walls", V(w, h, d), cf, wall, SOFT)
	for side = -1, 1, 2 do
		Kit.wedge(on, "Roof", V(d * 1.16, h * 0.62, w * 0.58), cf * CF(side * w * 0.29, h * 0.81, 0) * A(0, -side * math.pi / 2, 0), roof, SOFT)
		Kit.block(on, "Window", V(w * 0.2, h * 0.3, d + 0.6), cf * CF(side * w * 0.3, h * 0.08, 0), rgb(255, 214, 90), LIT)
	end
	Kit.block(on, "Door", V(w * 0.2, h * 0.56, d + 0.6), cf * CF(0, -h * 0.22, 0), roof:Lerp(R.BLACK, 0.3), SOFT)
	Kit.block(on, "Chimney", V(w * 0.13, h * 0.56, w * 0.13), cf * CF(w * 0.26, h * 0.98, 0), wall:Lerp(R.BLACK, 0.25), SOFT)
end
-- A town that came loose, at sunset, and has forgotten which way is down.
Dream.Houses = {
	name = "TOPSY-TURVY TOWN",
	sky = { top = rgb(110, 50, 190), mid = rgb(255, 92, 168), low = rgb(255, 200, 130), disc = { colour = rgb(255, 246, 200), size = 0.5, x = 0.5, y = 0.62, ring = rgb(255, 190, 120) }, stars = 14 },
	light = R.light(rgb(190, 130, 180), rgb(255, 210, 190), { bright = 2.5 }),
	skin = { wrap = rgb(255, 140, 190), edge = rgb(130, 50, 160), glow = rgb(255, 226, 120) },
	lines = rgb(255, 226, 200),
	shot = "side",
	build = function(s)
		for k, x in {
			{ 42, 56, 14, 32, 2.8 },
			{ -38, 58, 44, 34, 0.45 },
			{ 33, 64, 78, 33, -2.2 },
			{ -36, 52, 106, 30, 2.7 },
			{ 42, 56, 138, 30, 0.5 },
			{ -13, 116, 78, 38, 3.5 },
		} do
			R.turning(s, R.at(s, x[1], x[2], x[3]) * A(0.1, if k % 2 == 0 then 0.35 else -0.35, x[5]), { sway = V(0.12, 0.16, 0.22), rate = 0.22, rise = 2.5 }, function(on, at)
				house(on, at, x[4], ({ rgb(255, 236, 214), rgb(90, 210, 224), rgb(255, 190, 90) })[k % 3 + 1], ({ rgb(150, 40, 130), rgb(226, 50, 90), rgb(84, 50, 190) })[k % 3 + 1])
			end)
		end
		-- (Bits of the street, with the lamps still lit.)
		for k, x in { { -58, 52, 8, 1.0 }, { 62, 48, 56, -2.4 }, { -60, 50, 74, 2.8 }, { 14, 100, 30, -0.5 }, { -66, 46, 128, 0.5 } } do
			R.turning(s, R.at(s, x[1], x[2], x[3]) * A(-0.45, 0, x[4]), { sway = V(0.1, 0.2, 0.1), rate = 0.3, rise = 3 }, function(on, at)
				Kit.block(on, "Street", V(40, 3, 18), at, rgb(86, 66, 120), SOFT)
				Kit.block(on, "Earth", V(30, 8, 13), at * CF(1, -5, 0), rgb(150, 84, 90), SOFT)
				Kit.block(on, "Line", V(36, 0.5, 1.6), at * CF(0, 1.6, 1), rgb(255, 240, 210), SOFT)
				Kit.block(on, "Post", V(1.4, 26, 1.4), at * CF(8, 14, 6), rgb(70, 40, 110), SOFT)
				Kit.block(on, "Arm", V(9, 1.4, 1.4), at * CF(4.6, 27, 6), rgb(70, 40, 110), SOFT)
				Kit.ball(on, "Lamp", 5.6, at * CF(0.6, 24.6, 6), rgb(255, 220, 110), LIT)
			end)
		end
	end,
}

return Dream
