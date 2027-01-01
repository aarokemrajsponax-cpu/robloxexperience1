--!strict
-- What an Ethereal cocoon goes up through: places out of a dream, each a little stranger than the last; and at the
-- top of them something that lives up there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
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
			for k, d in { { 272, GOLD }, { 264, rgb(8, 20, 110) }, { 218, GOLD }, { 214, NAVY }, { 98, GOLD }, { 93, rgb(10, 26, 130) } } :: { { any } } do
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

-- What lives up there: as big as the sky, and made of it. Horns like the two ends of a moon, wings with stars in them,
-- water where its heart is. It comes up out of the clouds, shuts its claws on the cocoon, carries it up, has a look at
-- it, has a look at you, and throws it down.
-- (When, in seconds of the two and six tenths: it's out of the cloud; its claws are shut; it turns to you; it draws
-- back; it lets go.)
local LONG, OUT, SHUT, YOU, BACK, GO = 2.6, 0.72, 0.94, 1.5, 1.92, 2.1
local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
local function between(a: number, b: number, x: number): number
	return a + (b - a) * x
end
-- Where its claws hold it, whether or not there's anything in them.
local function grip(T: number): Vector3
	local up = math.clamp((T - SHUT) / (BACK - SHUT), 0, 1)
	local beat = math.sin((T - SHUT) * math.pi * 2 / 0.44) * 5 * ease((T - SHUT) / 0.1) * (1 - ease((T - YOU) / 0.2))
	local back, throw = ease((T - BACK) / (GO - BACK - 0.03)), ease((T - GO + 0.03) / 0.1)
	-- (Held up beside its face, while it looks at you.)
	local show = ease((T - YOU) / 0.2)
	return V(-34 * show * (1 - back), 26 + 8 * ease(T / SHUT) + 150 * ease(up) + beat + show * 15 + back * 18 - throw * 62, back * 14 - show * 12 - throw * 6)
end
local function thrown(T: number): Vector3
	if T < GO then
		return grip(T)
	end
	local d = T - GO
	return grip(GO) - V(0, 210 * d + 330 * d * d, math.min(d * 240, 44))
end
local S_, W_, F1, F2, F3, B_ = V(0, 0, 0), V(78, 56, 0), V(236, 92, 0), V(200, -14, 0), V(104, -62, 0), V(0, -32, 0)
Dream.Claws = {
	name = "THE NIGHT DRAGON",
	sky = { top = rgb(8, 20, 110), mid = rgb(40, 120, 240), low = rgb(170, 236, 255), disc = { colour = rgb(196, 230, 255), size = 0.78, x = 0.5, y = 0.34, ring = rgb(90, 180, 255) }, stars = 40 },
	light = R.light(rgb(130, 130, 200), rgb(200, 226, 255), { bright = 2.2 }),
	skin = { wrap = rgb(255, 176, 50), edge = rgb(236, 70, 90), glow = rgb(255, 240, 170) }, -- (the one warm thing there)
	lines = rgb(220, 246, 255),
	shot = "front",
	build = function(s)
		-- (Every piece of it, with the joint it goes with and where it is from that.)
		local all: { { p: BasePart, joint: string, off: CFrame } } = {}
		local NIGHT, DUSK, WATER, HORN = rgb(34, 30, 112), rgb(64, 44, 168), rgb(0, 130, 255), rgb(214, 240, 255)
		local function of(joint: string, make: (on: Instance) -> ())
			local m = Kit.model(s.home, joint)
			make(m)
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(all, { p = d, joint = joint, off = d.CFrame })
				end
			end
		end
		of("head", function(on)
			Kit.egg(on, "Skull", V(20, 17, 30), CF(0, 0, 3), NIGHT, SOFT)
			Kit.wedge(on, "Muzzle", V(12.5, 11, 38), CF(0, -0.6, -17), DUSK, SOFT)
			Kit.wedge(on, "Nose", V(8, 7, 30), CF(0, 2.4, -12), NIGHT, SOFT)
			Kit.egg(on, "Throat", V(10, 3.4, 30), CF(0, -6, -16), WATER, LIT)
			for side = -1, 1, 2 do
				R.bar(on, V(side * 3, 3.2, -19), V(side * 13, 11, 3), 5, NIGHT, SOFT, true)
				Kit.egg(on, "Eye", V(6.5, 3.2, 10), CF(side * 7.6, 2.8, -9) * A(0, side * 0.35, side * 0.42), WHITE, LIT)
				R.bar(on, V(side * 8, -2, 4), V(side * 27, 4, 26), 7, DUSK, SOFT, true)
				R.bar(on, V(side * 6, 6, 4), V(side * 22, 20, 12), 7.4, NIGHT, SOFT, true)
				R.bar(on, V(side * 20, 17, 11), V(side * 27, 38, 10), 5.6, DUSK, SOFT, true)
				R.bar(on, V(side * 27, 35, 10.5), V(side * 16, 54, 2), 3.6, HORN, LIT, true)
				R.bar(on, V(side * 4.6, -5, -32), V(side * 4.2, -13, -33), 2.6, WHITE, SOFT, true)
			end
		end)
		of("jaw", function(on)
			Kit.egg(on, "Jaw", V(12, 6, 38), CF(0, -3, -13), NIGHT, SOFT)
			Kit.egg(on, "Tongue", V(8, 3, 30), CF(0, -0.9, -13), WATER, LIT)
		end)
		of("body", function(on)
			Kit.egg(on, "Chest", V(36, 46, 34), CF(), NIGHT, SOFT)
			for k = 1, 3 do
				-- (Plates down the front of it, with the water showing through.)
				Kit.egg(on, "Plate", V(25 - math.abs(k - 2) * 5, 8, 8), CF(0, 24 - k * 12, -14.5 + math.abs(k - 2) * 2.6), WATER, LIT)
			end
		end)
		for k = 1, 5 do
			of("neck" .. k, function(on)
				Kit.egg(on, "Neck", V(21 - k * 1.8, 21 - k * 1.8, 29), CF(), if k % 2 == 0 then DUSK else NIGHT, SOFT)
			end)
		end
		for k = 1, 4 do
			of("tail" .. k, function(on)
				Kit.egg(on, "Tail", V(20 - k * 4, 20 - k * 4, 34), CF(), if k % 2 == 0 then DUSK else NIGHT, SOFT)
			end)
		end
		for side = -1, 1, 2 do
			local function at(v: Vector3, from: Vector3?): Vector3
				local d = v - (from or Vector3.zero)
				return V(d.X * side, d.Y, d.Z)
			end
			of("inner" .. side, function(on)
				Kit.triangle(on, "Wing", at(S_), at(W_), at(F3 * 0.94), 1, rgb(30, 16, 120), LIT)
				Kit.triangle(on, "Wing", at(S_), at(B_), at(F3 * 0.94), 1, rgb(18, 10, 84), LIT)
				R.bar(on, at(S_ - V(6, 5, 0)), at(W_ + V(2, 2, 0)), 8, NIGHT, SOFT, true)
				R.bar(on, at(W_), at(F3), 3, WATER, LIT, true)
				Kit.ball(on, "Star", 2.6, CF(at(V(40, 4, -1.4))), WHITE, LIT)
				Kit.ball(on, "Star", 1.8, CF(at(V(28, -18, -1.4))), WHITE, LIT)
			end)
			of("outer" .. side, function(on)
				Kit.triangle(on, "Wing", at(W_, W_), at(F1 - V(6, 0, 0), W_), at(F2 * 0.95, W_), 1, rgb(74, 24, 190), LIT)
				Kit.triangle(on, "Wing", at(W_, W_), at(F2 * 0.95, W_), at(F3 * 0.94, W_), 1, rgb(48, 20, 156), LIT)
				R.bar(on, at(W_, W_), at(F1, W_), 5, NIGHT, SOFT, true)
				R.bar(on, at(W_, W_), at(F2, W_), 3, WATER, LIT, true)
				Kit.ball(on, "Star", 3, CF(at(V(92, 12, -1.4), W_)), WHITE, LIT)
				Kit.ball(on, "Star", 2, CF(at(V(76, -16, -1.4), W_)), WHITE, LIT)
			end)
			of("foot" .. side, function(on)
				Kit.egg(on, "Palm", V(10, 20, 14), CF(), NIGHT, SOFT)
			end)
			for k = 1, 2 do
				-- (A talon: three pieces, each thinner, and only the point of it bright.)
				of("talon" .. k .. side, function(on)
					R.bar(on, V(0, 0, 3), V(0, 0, -11), 6.4, NIGHT, SOFT, true)
				end)
				of("bend" .. k .. side, function(on)
					R.bar(on, V(0, 0, 2), V(0, 0, -10), 4.8, DUSK, SOFT, true)
				end)
				of("claw" .. k .. side, function(on)
					R.bar(on, V(0, 0, 1.6), V(0, 0, -8), 2.7, HORN, LIT, true)
				end)
			end
			of("thigh" .. side, function(on)
				Kit.egg(on, "Thigh", V(15, 15, 34), CF(), NIGHT, SOFT)
			end)
			of("shin" .. side, function(on)
				Kit.egg(on, "Shin", V(9, 9, 33), CF(), DUSK, SOFT)
			end)
		end
		s.things.all = all
		-- (The clouds it's under, and what it carries it up through.)
		for k, x in { { -70, -16, 60, 150 }, { 66, -20, 66, 160 }, { 0, -28, 90, 210 }, { -96, 74, 100, 90 }, { 100, 104, 110, 96 }, { -84, 150, 96, 84 } } do
			Kit.egg(s.home, "Cloud", V(x[4], x[4] * 0.3, x[4] * 0.5), s.base * CF(x[1], x[2], x[3]), if k % 2 == 0 then rgb(226, 244, 255) else rgb(170, 210, 255), SOFT)
		end
	end,
	path = function(_, t, now)
		local T = t * LONG
		local spin = if T < SHUT then T * 3 elseif T < GO then SHUT * 3 else SHUT * 3 + (T - GO) * 16
		return CF(thrown(T)) * A(if T > GO then (T - GO) * 8 else 0, spin, 0) * CF(0, math.sin(now * 2) * 0.1, 0)
	end,
	step = function(s, t, now)
		local T = t * LONG
		local hold = grip(T)
		local out = math.clamp((T - 0.16) / (OUT - 0.16), 0, 1)
		out = 1 - (1 - out) ^ 3
		local spread = ease((T - 0.42) / 0.34)
		local flap = (T - OUT - 0.08) * math.pi * 2 / 0.44
		local beats = ease((T - OUT - 0.08) / 0.08) * (1 - ease((T - YOU) / 0.16))
		local back, throw = ease((T - BACK) / (GO - BACK - 0.03)), ease((T - GO + 0.05) / 0.16)
		-- (Its wings: up and folded; then out; then beating, the far half always a little behind; then up, and DOWN.)
		local raise = between(1.2, 0.12, spread) + beats * (0.46 * math.cos(flap) - 0.06) + back * 0.5 - throw * 1.05
		local fold = between(2.4, 0.04, spread) + beats * 0.45 * math.sin(flap) + throw * 0.3
		local nominal = V(0, 34 + 150 * ease(math.clamp((T - SHUT) / (BACK - SHUT), 0, 1)), 0)
		local chest = V(0, between(-120, nominal.Y + 37, out) - beats * 6 * math.sin(flap) + back * 8 - throw * 8, 36 - throw * 8)
		local body = CF(chest) * A(-0.12 + back * 0.3 - throw * 0.5, 0, 0)
		local J: { [string]: CFrame } = { body = body }

		-- (Its head: over it; then round the side of it, for a good look; then at you.)
		local look, you = ease((T - SHUT - 0.02) / 0.26), ease((T - YOU) / 0.2)
		local over = chest + V(0, -6, -48)
		local by = hold + V(40, 25, -8)
		local face = nominal + V(0, 29, -34)
		local where = over:Lerp(by, look):Lerp(face, you) + V(0, back * 10 + throw * 8, back * 8 + throw * 30)
		local eyes = V(0, nominal.Y + 10, -96)
		local at = eyes:Lerp(hold + V(0, 2, 0), look):Lerp(eyes, you):Lerp(hold - V(0, 60, 10), throw)
		local head = CFrame.lookAt(where, at)
		J.head = head
		local roar = ease((T - YOU - 0.14) / 0.14) * (1 - ease((T - GO) / 0.3)) + ease((T - 0.5) / 0.14) * (1 - ease((T - 0.86) / 0.1))
		J.jaw = head * CF(0, -5, 2) * A(-0.06 - roar * 0.62, 0, 0)
		-- (A neck that bends to wherever its head is.)
		local a, d = body * V(0, 16, -2), head * V(0, -1, 12)
		local b, c = a + V(0, 24, 6), d + head.LookVector * -24 + V(0, 10, 6)
		local function along(x: number): Vector3
			local y = 1 - x
			return a * y ^ 3 + b * 3 * y * y * x + c * 3 * y * x * x + d * x ^ 3
		end
		for k = 1, 5 do
			local x = (k - 0.5) / 5
			J["neck" .. k] = CFrame.lookAt(along(x), along(x + 0.1))
		end
		local was = body * V(0, -18, 8)
		for k = 1, 4 do
			local to = was + V(math.sin(now * 2.4 - k * 0.8) * (4 + k * 4), -24 + k * 2, 10 + k * 3)
			J["tail" .. k] = CFrame.lookAt((was + to) / 2, to)
			was = to
		end

		local shut = ease((T - SHUT + 0.14) / 0.14) * (1 - ease((T - GO + 0.01) / 0.07))
		local reach = ease((T - 0.6) / (SHUT - 0.66))
		for side = -1, 1, 2 do
			local shoulder = body * CF(side * 13, 14, 2) * A(0, -side * (0.1 + 0.16 * beats * math.sin(flap) - throw * 0.3), side * raise)
			J["inner" .. side] = shoulder
			local hinge = V((F3.X - W_.X) * side, F3.Y - W_.Y, 0).Unit
			J["outer" .. side] = shoulder * CF(W_.X * side, W_.Y, 0) * CFrame.fromAxisAngle(hinge, side * fold)
			-- (Its claws: tucked up; out; shut round it, one hand's between the other's.)
			local wide = 13 + (1 - shut) * 9
			local tucked, there = body * V(side * 20, -24, -14), hold + V(side * wide, 1.2 - side * 1.5, 3)
			local palm = CF(tucked:Lerp(there, reach)) * A(0.15 - (1 - reach) * 0.8, 0, side * 0.12)
			J["foot" .. side] = palm
			for k = 1, 2 do
				-- (One over the top of it and one under, and room between to see what they've got.)
				local up = 3 - k * 2
				local first = palm * CF(-side, up * 7.4, -4) * A(up * between(0.35, 0.16, shut), side * between(-0.8, 0.1, shut), 0)
				local second = first * CF(0, 0, -9.6) * A(-up * 0.12 * shut, side * between(0.3, 0.8, shut), 0)
				J["talon" .. k .. side], J["bend" .. k .. side] = first, second
				J["claw" .. k .. side] = second * CF(0, 0, -8.6) * A(-up * 0.2 * shut, side * between(0.3, 0.75, shut), 0)
			end
			local hip, ankle = body * V(side * 13, -19, 2), palm * V(side * 2, 6, 4)
			local way = ankle - hip
			local far = math.min(way.Magnitude, 55)
			local bend = math.sqrt(math.max(0, 28 * 28 - far * far / 4))
			local knee = (hip + ankle) / 2 + V(side * 0.8, 0.5, 0.33).Unit * bend
			J["thigh" .. side] = CFrame.lookAt((hip + knee) / 2, knee)
			J["shin" .. side] = CFrame.lookAt((knee + ankle) / 2, ankle)
		end
		local parts, to = {}, {}
		for k, x in s.things.all do
			parts[k], to[k] = x.p, s.base * J[x.joint] * x.off
		end
		Workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
	end,
	view = function(_, t, _, c)
		local T = t * LONG
		local calm = V(0, 34 + 150 * ease(math.clamp((T - SHUT) / (BACK - SHUT), 0, 1)), 0)
		local away, carried, you, gone = ease((T - 0.1) / 0.46), ease((T - SHUT) / 0.4), ease((T - YOU + 0.05) / 0.3), ease((T - GO + 0.02) / 0.26)
		local eye = V(-5, 0, -25):Lerp(V(0, 2, -92), away):Lerp(V(-14, 4, -70), carried):Lerp(V(-6, 8, -92), you)
		local look = V(0, 2, 0):Lerp(V(0, 26, 0), away):Lerp(V(9, 21, 0), carried):Lerp(V(-6, 36, 0), you)
		local from = c:Lerp(calm, if T < GO then ease((T - 0.2) / 0.3) else 1)
		-- (And then from underneath, well out in front: it's coming at you, with that over the two of you.)
		return (from + eye):Lerp(c + V(7, -20, -34), gone), (from + look):Lerp(c + V(0, 21, 6), gone)
	end,
}

return Dream
