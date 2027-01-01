--!strict
-- The hidden ones: what a Secret cocoon goes up through (Shared/Climb): places that are shut, or inside something.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local R = require(script.Parent.Parent.RealmKit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT, SOFT = R.LIT, R.SOFT
local WHITE = rgb(255, 255, 255)
local TAU = math.pi * 2
local ease, beside, furthest, group = R.ease, R.beside, R.furthest, R.group

local Hidden: { [string]: R.Realm } = {}

---------------------------------------------------------------------------------------------------
-- Vault: the bolts draw back, the chains go, and it opens
---------------------------------------------------------------------------------------------------

Hidden.Vault = {
	name = "THE FORBIDDEN VAULT",
	sky = { top = rgb(8, 6, 16), mid = rgb(18, 12, 34), low = rgb(8, 6, 18) },
	light = R.light(rgb(206, 196, 232), rgb(230, 214, 255), { bright = 2.6, bloom = 0.45 }),
	skin = { wrap = rgb(150, 144, 184), edge = rgb(50, 40, 84), glow = rgb(190, 90, 255) },
	lines = rgb(200, 130, 255),
	shot = "side",
	build = function(s)
		local STEEL, DARK, PALE, VIOLET = rgb(74, 70, 104), rgb(32, 28, 50), rgb(190, 188, 220), rgb(130, 20, 230)
		local METAL = { shadow = false, shine = 0.12 }
		-- (What's been behind it all this time.)
		s.things.light = group(s, CF(0, 75, 150), function(on, at)
			R.plate(on, at, 176, 2, VIOLET)
			R.plate(on, at * CF(0, 0, -2), 130, 2, rgb(176, 70, 255))
			R.plate(on, at * CF(0, 0, -4), 80, 2, rgb(236, 190, 255))
		end)
		s.things.beams = group(s, CF(0, 75, 142), function(on, at)
			for k = 1, 9 do
				R.veil(on, at * A(0, 0, k / 9 * TAU) * CF(0, 30, -k * 0.2), 24 + k % 3 * 12, 230, { rgb(240, 200, 255), rgb(170, 60, 255), rgb(110, 0, 255) }, { 0.15, 0.6, 1 })
			end
		end)
		s.things.frame = group(s, CF(0, 75, 132), function(on, at)
			R.hoop(on, at, 206, 34, 20, { STEEL, DARK }, 18, METAL)
			for n = 1, 8 do
				Kit.ball(on, "Rivet", 9, at * A(0, 0, n / 8 * TAU) * CF(0, 107, -11), PALE, METAL)
			end
		end)
		s.things.door = group(s, CF(0, 75, 120), function(on, at)
			R.plate(on, at, 172, 12, STEEL, METAL)
			R.plate(on, at * CF(0, 0, -5), 150, 8, VIOLET)
			R.plate(on, at * CF(0, 0, -6), 144, 8, DARK, METAL)
			R.plate(on, at * CF(0, 0, -10), 104, 8, STEEL, METAL)
		end)
		s.things.wheel = group(s, CF(0, 75, 100), function(on, at)
			R.hoop(on, at, 78, 7, 7, { PALE }, 12, METAL)
			for n = 1, 3 do
				Kit.block(on, "Spoke", V(96, 6, 5), at * A(0, 0, n / 3 * math.pi), PALE, METAL)
			end
			R.plate(on, at * CF(0, 0, -3), 22, 6, VIOLET)
		end)
		s.things.bolts, s.things.links = {}, {}
		for k = 1, 10 do
			s.things.bolts[k] = Kit.block(s.home, "Bolt", V(15, 42, 12), s.base * CF(0, 75, 112), PALE, METAL)
		end
		for k = 1, 16 do
			local flat = k % 2 == 0
			s.things.links[k] = Kit.block(s.home, "Link", if flat then V(26, 11, 4) else V(26, 4, 11), s.base * CF(0, 75, 90), rgb(150, 146, 176), METAL)
		end
	end,
	view = function(_, t, now, cocoon)
		return cocoon + V(-8 + t * 12, -3 - t * 2, -24 + math.sin(now * 1.3)), cocoon + V(0, 2, 0)
	end,
	step = function(s, t, now)
		local most = furthest(s, t)
		local y = beside(s, 0.8) - 4
		local turn, drawn, open = ease(most / 0.3), ease((most - 0.1) / 0.22), ease((most - 0.34) / 0.4)
		local snap = math.max(0, most - 0.26)
		s.things.light.at = s.base * CF(0, y, 150)
		s.things.beams.at = s.base * CF(0, y, if open > 0.04 then 128 else 900) * A(0, 0, now * 0.3)
		s.things.frame.at = s.base * CF(0, y, 132)
		-- (On a hinge, at one side of it.)
		local door = s.base * CF(88, y, 124) * A(0, open * 1.9, 0) * CF(-88, 0, 0)
		s.things.door.at = door
		s.things.wheel.at = door * CF(0, 0, -18) * A(0, 0, turn * 4)
		local parts, to = {}, {}
		for k, p in s.things.bolts do
			table.insert(parts, p)
			table.insert(to, door * A(0, 0, (k - 0.5) / 10 * TAU) * CF(0, 82 - drawn * 30, -12))
		end
		for k, p in s.things.links do
			-- (Two chains, corner to corner; and then a lot of links.)
			local side = if k <= 8 then 1 else -1
			local along = (k - 1) % 8 - 3.5
			local fly = V(along * 260 * snap, (40 - math.abs(along) * 10) * snap * 4 - 520 * snap * snap, -60 * snap)
			table.insert(parts, p)
			table.insert(to, s.base * CF(V(0, y, 92) + fly) * A(0, 0, side * 0.62) * CF(along * 23, 0, 0) * A(snap * 11 * along, snap * 9, snap * 7 * side))
		end
		Workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
	end,
}

---------------------------------------------------------------------------------------------------
-- Circuit: a city of chips, seen from the air, with something running along every street of it
---------------------------------------------------------------------------------------------------

Hidden.Circuit = {
	name = "INSIDE THE MACHINE",
	sky = { top = rgb(0, 26, 20), mid = rgb(0, 62, 42), low = rgb(0, 22, 18) },
	light = R.light(rgb(206, 216, 206), rgb(220, 255, 220), { bright = 2.2, bloom = 0.45 }),
	skin = { wrap = rgb(20, 110, 70), edge = rgb(6, 30, 26), glow = rgb(255, 210, 60) },
	lines = rgb(120, 255, 150),
	shot = "side",
	build = function(s)
		local GOLD, GREEN, CHIP = rgb(190, 120, 10), rgb(0, 170, 70), rgb(26, 30, 40)
		local z = 120
		-- The great one in the middle.
		local core = s.base * CF(0, 84, z)
		Kit.block(s.home, "Socket", V(118, 118, 8), core, GOLD, LIT)
		Kit.block(s.home, "Chip", V(106, 106, 20), core, CHIP, SOFT)
		Kit.block(s.home, "Lid", V(76, 76, 34), core, rgb(70, 76, 96), SOFT)
		s.things.heart = Kit.block(s.home, "Heart", V(54, 54, 38), core, GREEN, LIT)
		Kit.block(s.home, "Heart", V(26, 26, 42), core, rgb(200, 255, 210), LIT)
		-- Streets out of it: along, across a corner, and on.
		s.things.runs = {}
		for side = 0, 3 do
			for n = -1, 1 do
				local turn = A(0, 0, side * math.pi / 2)
				local function at(x: number, y: number): Vector3
					return V(0, 84, z) + turn * V(x, y, 0)
				end
				local out = 16 + math.abs(n) * 8 + side * 3
				local bend = 34 + n * 9
				local a, b = at(n * 30, 59), at(n * 30, 59 + out)
				local c = if n == 0 then at(0, 130) else at(n * (30 + bend), 59 + out + bend)
				local d = c + turn * V(0, 150, 0)
				local colour = if (side + n) % 2 == 0 then GOLD else GREEN
				if n == 0 then
					R.rod(s, s.home, a, d, 8, 3, colour)
				else
					R.rod(s, s.home, a, b, 5, 3, colour)
					R.rod(s, s.home, b, c, 5, 3, colour)
					R.rod(s, s.home, c, d, 5, 3, colour)
				end
				table.insert(s.things.runs, { way = { a, b, c, d }, p = Kit.ball(s.home, "Pulse", 11, s.base * CF(a), rgb(236, 255, 220), LIT) })
			end
		end
		-- And the buildings: with a lit floor or two, and something on the roof.
		for k = 1, 8 do
			local side = if k % 2 == 0 then 1 else -1
			local high = 34 + (k * 17) % 34
			local wide, tall = 26 + (k * 7) % 16, 30 + (k * 11) % 18
			local cf = s.base * CF(side * (70 + (k * 23) % 42), k * 29 - 40, z)
			local lit = if k % 3 == 0 then GOLD else GREEN
			Kit.block(s.home, "Legs", V(wide + 12, tall * 0.7, 5), cf * CF(0, 0, -4), GOLD, SOFT)
			Kit.block(s.home, "Tower", V(wide, tall, high), cf * CF(0, 0, -high / 2), rgb(44, 50, 66), SOFT)
			Kit.block(s.home, "Floor", V(wide + 1, tall + 1, 2.4), cf * CF(0, 0, -high * 0.45), lit, LIT)
			Kit.block(s.home, "Floor", V(wide + 1, tall + 1, 2.4), cf * CF(0, 0, -high * 0.8), lit, LIT)
			Kit.block(s.home, "Roof", V(wide * 0.5, tall * 0.5, 7), cf * CF(0, 0, -high - 2), lit, LIT)
		end
	end,
	step = function(s, _, now)
		local parts, to = {}, {}
		for k, r in s.things.runs do
			local x = (now * 1.5 + k * 0.37) % 1 * 3
			local n = math.floor(x)
			table.insert(parts, r.p)
			table.insert(to, s.base * CF(r.way[n + 1]:Lerp(r.way[n + 2], x - n) + V(0, 0, -2)))
		end
		Workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
		local beat = 54 + 6 * math.sin(now * 12)
		s.things.heart.Size = V(beat, beat, 38)
	end,
}

---------------------------------------------------------------------------------------------------
-- Mirrors: and in every one of them, another cocoon
---------------------------------------------------------------------------------------------------

-- It, as it is in a mirror.
local function copy(on: Instance, cf: CFrame, size: number, shade: number)
	local dim = rgb(150, 110, 230)
	Kit.egg(on, "Copy", V(6, 8.4, 6) * size, cf, rgb(104, 60, 200):Lerp(dim, shade), { shadow = false, shine = 0.1 })
	Kit.egg(on, "Belt", V(6.5, 1.7, 6.5) * size, cf * CF(0, -1.2 * size, 0), rgb(236, 230, 255), SOFT)
	R.plate(on, cf * CF(0, 0.9 * size, -2.9 * size), 1.9 * size, 0.6 * size, rgb(190, 90, 255))
end

Hidden.Mirrors = {
	name = "THE ENDLESS MIRRORS",
	sky = { top = rgb(50, 36, 110), mid = rgb(120, 100, 190), low = rgb(40, 26, 90), disc = { colour = WHITE, size = 0.05, x = 0.28, y = 0.36, ring = rgb(200, 170, 255) } },
	light = R.light(rgb(210, 204, 232), WHITE, { bright = 2.4, bloom = 0.45 }),
	skin = { wrap = rgb(232, 228, 252), edge = rgb(80, 46, 170), glow = rgb(190, 120, 255) },
	lines = rgb(226, 210, 255),
	shot = "front",
	build = function(s)
		local VIOLET = rgb(110, 20, 220)
		s.things.deep = {}
		for k = 1, 6 do
			-- (Each one's the one before it, further in.)
			s.things.deep[k] = group(s, CF(0, 75, k * 40), function(on, at)
				for _, side in { -1, 1 } do
					Kit.block(on, "Edge", V(2.4, 64, 3), at * CF(side * 27, 0, 0), VIOLET:Lerp(WHITE, k * 0.05), LIT)
					Kit.block(on, "Edge", V(56, 2.4, 3), at * CF(0, side * 32, 0), VIOLET:Lerp(WHITE, k * 0.05), LIT)
				end
				copy(on, at * CF(0, 0, -4), 2.1, k * 0.12)
			end)
		end
		for k = 1, 4 do
			-- (And the ones along the walls, leaning in.)
			local side = if k % 2 == 0 then 1 else -1
			local cf = s.base * CF(side * (48 + k % 3 * 5), k * 36 - 16, 36 + k % 3 * 10) * A(0, side * 0.7, side * (0.1 + k % 2 * 0.16))
			Kit.block(s.home, "Pane", V(42, 58, 1), cf, rgb(168, 160, 214), { shadow = false, shine = 0.2 })
			for n = -1, 1, 2 do
				Kit.block(s.home, "Edge", V(2, 60, 2), cf * CF(n * 21.5, 0, 0), VIOLET, LIT)
				Kit.block(s.home, "Edge", V(45, 2, 2), cf * CF(0, n * 29.5, 0), VIOLET, LIT)
				Kit.block(s.home, "Gleam", V(if n > 0 then 8 else 3, 50, 0.4), cf * CF(n * 7 + 4, 0, -0.7) * A(0, 0, -0.42), WHITE, { shadow = false, fade = 0.45 })
			end
			copy(s.home, cf * CF(0, 0, -3), 3.2, 0.1)
		end
	end,
	view = function(_, t, _, cocoon)
		return cocoon + V(-3 + t * 3, 0, -26), cocoon + V(2, 1, 0)
	end,
	step = function(s, _, now)
		for k, g in s.things.deep do
			-- (Off to one side, further the further in it is: or the nearest would hide all the rest.)
			local deep = 18 + k * 40
			local away = deep * (0.66 - 0.56 / k ^ 0.8)
			g.at = s.base * CF(away + math.sin(now * 1.4 - k * 0.5) * k, s.at.Y + away * 0.36 + math.cos(now * 1.1 - k * 0.5) * k, deep) * A(0, 0, math.sin(now * 0.9 - k * 0.3) * 0.05 * k)
		end
	end,
}

---------------------------------------------------------------------------------------------------
-- Shell: inside one, as it goes
---------------------------------------------------------------------------------------------------

Hidden.Shell = {
	name = "SOMETHING'S HATCHING",
	sky = { top = WHITE, mid = WHITE, low = rgb(255, 244, 214) },
	light = R.light(rgb(120, 110, 150), rgb(255, 246, 226), { bright = 2, bloom = 0.5 }),
	skin = { wrap = rgb(236, 226, 206), edge = rgb(120, 96, 110), glow = WHITE },
	lines = rgb(255, 250, 232),
	shot = "side",
	build = function(s)
		-- Cracked from the middle out, like a window something's gone through: three rings of pieces, each piece
		-- two or four wedges, and every one of them remembers which piece it's of.
		local SECTORS = 8
		local pieces = {}
		local RINGS = { 0, 46, 124, 330 }
		local function at(ring: number, k: number): Vector3
			local n = (k - 1) % SECTORS + 1
			local far = RINGS[ring + 1] * (0.82 + (n * 0.618034 * (ring + 1) % 1) * 0.36)
			local a = (n + (n * 0.4142 * ring % 1 - 0.5) * 0.7 + ring * 0.3) / SECTORS * TAU
			return V(math.cos(a) * far, math.sin(a) * far * 0.9, 156 - 92 * (far / 330) ^ 1.5)
		end
		local colours = { rgb(58, 44, 92), rgb(44, 32, 76), rgb(70, 52, 104), rgb(36, 26, 66) }
		for ring = 1, 3 do
			for k = 1, SECTORS do
				local corners: { Vector3 } = { at(ring - 1, k), at(ring, k), at(ring, k + 1) }
				if ring > 1 then
					corners[4] = at(ring - 1, k + 1)
				end
				local middle = Vector3.zero
				for _, c in corners do
					middle += c / #corners
				end
				local piece = { middle = middle, ring = ring, turn = V((k * 7) % 5 - 2, (k * 3) % 5 - 2, (k * 11) % 5 - 2), parts = {} }
				for n = 2, #corners - 1 do
					for _, p in Kit.triangle(s.home, "Shell", corners[1], corners[n], corners[n + 1], 7, colours[(k + ring * 3) % 4 + 1], SOFT) do
						table.insert(piece.parts, { p = p, at = p.CFrame })
					end
				end
				table.insert(pieces, piece)
			end
		end
		s.things.pieces = pieces
		s.things.glow = Kit.block(s.home, "Light", V(900, 700, 1), s.base * CF(0, 75, 200), rgb(255, 236, 190), LIT)
	end,
	view = function(_, t, _, cocoon)
		return cocoon + V(-5 + t * 10, 0, -26), cocoon + V(0, 2.5, 0)
	end,
	step = function(s, t, _)
		local most = furthest(s, t)
		local y = beside(s, 0.9) - 10
		local parts, to = {}, {}
		for _, x in s.things.pieces do
			-- (The cracks run outwards; and then the middle of it goes.)
			local run = math.max(0, most - ({ 0, 0.1, 0.24 })[x.ring])
			local gap = 1 + ease(run / 0.5) * 0.09
			local fly = if x.ring == 1 then math.max(0, most - 0.34) else 0
			local out = V(x.middle.X, x.middle.Y, 0)
			local where = V(out.X * gap + out.X * fly * 9, out.Y * gap + out.Y * fly * 7 - fly * fly * 60, x.middle.Z - run * 14 - fly * 170)
			local delta = s.base * CF(where + V(0, y, 0)) * A(x.turn.X * (fly * 2.4 + run * 0.02), x.turn.Y * (fly * 2 + run * 0.02), x.turn.Z * fly) * CF(-x.middle)
			for _, w in x.parts do
				table.insert(parts, w.p)
				table.insert(to, delta * w.at)
			end
		end
		table.insert(parts, s.things.glow)
		table.insert(to, s.base * CF(0, y, 200))
		Workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
	end,
}

---------------------------------------------------------------------------------------------------
-- Universe: and straight through the middle of one of them
---------------------------------------------------------------------------------------------------

-- A galaxy lying flat on `at`: arms that wind out from a bright middle, `far` across the half of it.
local function galaxy(on: Instance, at: CFrame, far: number, arms: number, pieces: number, wind: number, heart: number, colours: { Color3 })
	local function where(arm: number, x: number): Vector3
		local r, a = heart * 1.1 + (far - heart * 1.1) * x ^ 1.25, arm / arms * TAU + x ^ 0.62 * wind
		return V(math.sin(a) * r, 0, math.cos(a) * r)
	end
	for arm = 1, arms do
		for k = 1, pieces do
			-- (Strokes of it, side by side and end over end, so that an arm's never one solid thing.)
			local x = (k - 0.5) / pieces
			local a, b = where(arm, math.max(0, (k - 1.25) / pieces)), where(arm, math.min(1, (k + 0.25) / pieces))
			local cf = CFrame.lookAt((a + b) / 2, b) * CF((k % 3 - 1) * far * 0.045 * (1 - x * 0.4), 0, 0)
			local n = math.min(#colours - 1, math.floor(x * (#colours - 1)) + 1)
			local wide = far * (0.05 - 0.025 * x)
			Kit.egg(on, "Arm", V(wide, wide * 0.5, (b - a).Magnitude * 1.25), at * cf, colours[n]:Lerp(colours[n + 1], x * (#colours - 1) - n + 1), LIT)
		end
	end
	Kit.egg(on, "Heart", V(heart, heart * 0.5, heart), at, rgb(255, 196, 120), LIT)
end

Hidden.Universe = {
	name = "A TRILLION GALAXIES",
	sky = { top = rgb(8, 2, 26), mid = rgb(30, 8, 74), low = rgb(10, 2, 36), stars = 90, bands = { rgb(120, 20, 170), rgb(40, 20, 150) } },
	light = R.light(rgb(130, 110, 180), rgb(240, 220, 255), { bright = 2, bloom = 0.5 }),
	skin = { wrap = rgb(70, 30, 150), edge = rgb(20, 6, 60), glow = rgb(255, 214, 255) },
	lines = rgb(236, 200, 255),
	shot = "side",
	build = function(s)
		local GOLD, PINK, VIOLET, BLUE = rgb(240, 160, 70), rgb(210, 30, 130), rgb(100, 20, 220), rgb(20, 90, 230)
		s.things.great = group(s, CF(0, 84, 0), function(on, at)
			galaxy(on, at, 180, 4, 11, 3.6, 17, { GOLD, PINK, VIOLET, BLUE })
			for k, across in { 300, 190, 96 } do
				Kit.egg(on, "Haze", V(across, 2, across), at * CF(0, -k, 0), ({ rgb(70, 10, 190), rgb(150, 10, 150), rgb(200, 60, 60) })[k], { material = Enum.Material.Neon, shadow = false, fade = 0.78 })
			end
			for k = 1, 9 do
				Kit.ball(on, "Star", 2.4 + k % 3, at * A(0, k * 2.4, 0) * CF(0, (k % 5 - 2) * 3, 40 + k * 14), WHITE, LIT)
			end
		end)
		for k, x in { { 110, 30, 150, 46, 1.1, 0.5 }, { -120, 88, 170, 58, 0.9, -0.7 }, { 96, 168, 160, 52, 1.3, 0.2 }, { -76, 196, 130, 38, 0.5, 0.9 } } do
			R.turning(s, s.base * CF(x[1], x[2], x[3]) * A(-x[5], 0, x[6]), { spin = V(0, 0.5, 0) }, function(on, at)
				galaxy(on, at, x[4], 2, 3, 2.6, x[4] * 0.36, if k % 2 == 0 then { PINK, VIOLET } else { GOLD, BLUE })
			end)
		end
	end,
	path = function(s, t, now)
		return CF(0, s.high * (t + 0.11 * math.sin(t * TAU)), 0) * A(math.sin(now * 5) * 0.1, now * 5, 0)
	end,
	view = function(_, t, _, cocoon)
		-- (Under it, going up at it; and then over it, looking back.)
		local over = ease((t - 0.3) / 0.5)
		return cocoon + V(-6 + 12 * t, -18 + 44 * over, -30 - 4 * over), cocoon + V(0, 10 - 18 * over, 0)
	end,
	step = function(s, t, now)
		s.things.great.at = s.base * CF(0, 84, 0) * A(0.32 - 0.7 * ease(t), 0, 0) * A(0, now * 0.9, 0)
	end,
}

return Hidden
