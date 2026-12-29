--!strict
-- Pet Flaps: one of your pets, on the wing, through a wood that won't get out of the way. Tap to flap. Every
-- ten trees it's another season.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Parent.UI.Look)
local Arcade = require(script.Parent.Arcade)
local Host = require(script.Parent.Host)
local Set = require(script.Parent.Set)
local Skin = require(script.Parent.Skin)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local SOFT: Kit.Look = { shadow = false }

local FOV = 16
local GROUND = 2.3 -- how high the grass is
local TALL = 3 -- a pet, whatever it is
local ROUND = 0.95 -- how much of it can hit something (less than you'd think, as it should be)
local FALL, FLAP = 62, 18
local SPEED = { 8, 10.5 }
local GAP = { 8.8, 6.7 } -- at first, and by...
local HARD = 35 -- ...this many trees
local APART = 13
local HALF, DEEP, TRUNK = 1.75, 4.1, 0.62 -- how a crown of leaves blocks the way, and a trunk

type Season = { leaf: Color3, bloom: Color3, snow: boolean, high: Color3, low: Color3, grass: Color3, hill: Color3 }
local SEASONS: { Season } = {
	{ leaf = rgb(118, 152, 88), bloom = rgb(232, 190, 200), snow = false, high = rgb(146, 184, 214), low = rgb(230, 236, 232), grass = rgb(116, 146, 84), hill = rgb(134, 164, 142) },
	{ leaf = rgb(74, 122, 76), bloom = rgb(176, 72, 60), snow = false, high = rgb(104, 158, 206), low = rgb(218, 232, 236), grass = rgb(98, 134, 76), hill = rgb(112, 148, 128) },
	{ leaf = rgb(190, 122, 60), bloom = rgb(216, 176, 96), snow = false, high = rgb(150, 132, 150), low = rgb(248, 208, 166), grass = rgb(156, 138, 84), hill = rgb(176, 140, 118) },
	{ leaf = rgb(92, 122, 116), bloom = rgb(226, 234, 242), snow = true, high = rgb(134, 152, 184), low = rgb(228, 234, 242), grass = rgb(222, 230, 238), hill = rgb(182, 196, 214) },
}

-- A crown of leaves, from its tip down: { x, y, z, how wide, high and deep, how light }
local CROWN = {
	{ 0, -1.95, 0, 3.7, 3.6, 3.4, 2 }, { -1.1, -2.75, 0.3, 2.3, 2.3, 2.4, 1 }, { 1.12, -2.6, 0.2, 2.4, 2.4, 2.4, 1 },
	{ 0.1, -1.1, 0.6, 2.6, 2.1, 2.3, 3 }, { -0.5, -2.5, 1.15, 2.2, 2.1, 1.7, 2 }, { 0.55, -3.55, 0.5, 2.6, 1.7, 2.2, 1 },
}
local BLOOMS = { { -0.85, -1.5, 1.75 }, { 0.75, -1.2, 1.7 }, { 0.2, -2.35, 2.05 }, { 1.35, -2.5, 1.45 }, { -1.35, -2.75, 1.5 }, { 0.55, -3.5, 1.7 } }

type Bit = { part: BasePart, off: CFrame, tone: number } -- 1 to 3: leaves; 4: a bloom; 5: snow; 0: bark
type Tree = { bits: { Bit }, up: boolean }
type Pair = { low: Tree, high: Tree, x: number, gap: number, wide: number, n: number, past: boolean }

local function plant(world: Instance, up: boolean): Tree
	local bits: { Bit } = {}
	local function add(part: BasePart, tone: number)
		table.insert(bits, { part = part, off = part.CFrame, tone = tone })
	end
	add(Kit.cylinder(world, "Trunk", TRUNK * 2, 24, CF(0, -3 - 12, 0), Palette.Wood, SOFT), 0)
	add(Kit.cylinder(world, "Bark", 0.34, 23.6, CF(0.36, -3 - 12, 0.42), Palette.WoodDark, SOFT), 0)
	for _, c in CROWN do
		add(Kit.egg(world, "Leaves", V(c[4], c[5], c[6]), CF(c[1], c[2], c[3]), Palette.Leaf, SOFT), if up then c[7] else 4 - c[7])
	end
	for _, b in BLOOMS do
		add(Kit.ball(world, "Bloom", 0.26, CF(b[1], b[2], b[3]), Palette.Pink, SOFT), 4)
	end
	if up then
		add(Kit.egg(world, "Snow", V(2.7, 1.1, 2.4), CF(0.05, -0.52, 0.42), Palette.White, SOFT), 5)
	end
	return { bits = bits, up = up }
end
-- Stood with its tip at `x`, `y`: growing up to there, or hanging down to it.
local function stand(t: Tree, x: number, y: number, s: Season)
	local at = CF(x, y, 0) * (if t.up then CF() else A(0, 0, math.pi))
	for _, b in t.bits do
		b.part.CFrame = at * b.off
		if b.tone == 5 then
			b.part.Transparency = if s.snow then 0 else 1
		elseif b.tone == 4 then
			b.part.Color = s.bloom
		elseif b.tone > 0 then
			b.part.Color = Palette.shade(s.leaf, ({ -0.17, 0, 0.16 })[b.tone])
		end
	end
end

-- How far a point is from a tree's leaves and trunk. (`y`: how far below its tip; above it, less than nought.)
local function clear(dx: number, y: number): number
	local r = 1.3
	local x_, y_ = math.abs(dx) - (HALF - r), math.abs(y - DEEP / 2) - (DEEP / 2 - r)
	local crown = math.sqrt(math.max(x_, 0) ^ 2 + math.max(y_, 0) ^ 2) + math.min(math.max(x_, y_), 0) - r
	local trunk = if y > DEEP / 2 then math.abs(dx) - TRUNK else math.huge
	return math.min(crown, trunk)
end

local Flaps: any = Arcade.app("Pet Flaps", {
	name = "flaps",
	how = "Tap to flap!",
	build = function(back: Frame, host: Host.Host, _say: Arcade.Say): Arcade.Play
		local high = if host.wide then 18 else 23
		local aspect = host.size.X / host.size.Y
		local across = high * aspect
		local sky = Look.box(back, "Sky", UDim2.fromScale(1, 1), nil, Look.WHITE)
		local wash = Look.shade(sky, SEASONS[1].high, SEASONS[1].low)
		Skin.blur(back, "Sun", host.size.Y, UDim.new(0.78, 0), 0.2, 0.17, rgb(255, 250, 232), 0.2, host.touch)
		local set = Set.scene(back, "Wood", FOV, aspect)
		set.frame.Ambient, set.frame.LightColor = rgb(150, 154, 166), rgb(255, 244, 224)
		local far = Set.back(high, FOV)
		local world = set.world
		local random = Random.new()

		-- Hills and clouds, which go by slower the farther off they are.
		local drift: { { part: BasePart, x: number, y: number, z: number, slow: number, every: number } } = {}
		local hills: { BasePart } = {}
		local reach = across * 1.5 + 16
		for k = 0, 4 do
			local p: BasePart = Kit.egg(world, "Hill", V(reach * 0.42, 9 + (k * 5) % 4, 6), CF(), Palette.Mint, SOFT)
			table.insert(hills, p)
			table.insert(drift, { part = p, x = k / 5 * reach, y = GROUND - 1.2, z = -30, slow = 0.72, every = reach })
		end
		for k = 0, 4 do
			local x, y = (k + 0.4) / 5 * reach, high * (0.62 + ((k * 7) % 5) * 0.075)
			for n, c in { { 0, 0, 4.4, 1.8 }, { 1.7, 0.5, 3, 1.9 }, { -1.6, 0.3, 2.8, 1.5 } } do
				local p: BasePart = Kit.egg(world, "Cloud", V(c[3], c[4], 1.6), CF(), Palette.White, { shadow = false, fade = 0.35 })
				table.insert(drift, { part = p, x = x + c[1], y = y + c[2], z = -26 - n * 0.2, slow = 0.86, every = reach })
			end
		end
		local grass = Kit.block(world, "Grass", V(across * 3, GROUND, 8), CF(), Palette.Leaf, SOFT)
		local lip = Kit.block(world, "Lip", V(across * 3, 0.34, 8.4), CF(), Palette.Leaf, SOFT)
		local tufts: { BasePart } = {}
		local rows = math.ceil(across / 2.6) + 3
		for k = 1, rows do
			tufts[k] = Kit.egg(world, "Tuft", V(1.1, if k % 3 == 0 then 0.9 else 0.6, 0.8), CF(), Palette.Leaf, SOFT)
		end
		-- (Leaves knocked off by whoever flew into them.)
		local loose: { { part: BasePart, at: Vector3, by: Vector3, age: number } } = {}
		for k = 1, 14 do
			loose[k] = { part = Kit.egg(world, "Leaf", V(0.62, 0.16, 0.4), CF(0, -90, 0), Palette.Leaf, SOFT), at = V(0, -90, 0), by = Vector3.zero, age = 9 }
		end
		local pairs_: { Pair } = {}
		for k = 1, math.ceil((across + 8) / APART) + 2 do
			pairs_[k] = { low = plant(world, true), high = plant(world, false), x = 0, gap = 0, wide = 0, n = 0, past = false }
		end

		local who: Set.Puppet? = nil
		local tall = TALL
		local x, y, vy, spin = 0, high * 0.55, 0, 0
		local count, planted, lastGap = 0, 0, high / 2
		local hit = false
		local season = SEASONS[1]
		local tone: { high: Color3, low: Color3, grass: Color3, hill: Color3 } = { high = season.high, low = season.low, grass = season.grass, hill = season.hill }

		local function hard(): number
			return math.min(1, count / HARD)
		end
		local function paint()
			wash.Color = ColorSequence.new(tone.high, tone.low)
			grass.Color, lip.Color = Palette.shade(tone.grass, -0.16), Palette.shade(tone.grass, 0.03)
			for k, t in tufts do
				t.Color = Palette.shade(tone.grass, if k % 2 == 0 then 0.07 else -0.03)
			end
			for k, h in hills do
				h.Color = tone.hill:Lerp(tone.low, if k % 2 == 0 then 0.34 else 0.12)
			end
		end
		-- The next pair, that much farther on: never farther up or down than can be flown.
		local function next_(p: Pair, at: number)
			planted += 1
			p.n, p.past, p.x = planted, false, at
			local t = math.min(1, (planted - 1) / HARD)
			p.wide = GAP[1] + (GAP[2] - GAP[1]) * t - (if host.wide then 0.9 else 0)
			local least, most = GROUND + 1.6 + p.wide / 2, high - 1.4 - p.wide / 2
			local step = 3.4 + 2.6 * t
			p.gap = math.clamp(lastGap + random:NextNumber(-step, step), least, most)
			lastGap = p.gap
			local s = SEASONS[(planted - 1) // 10 % #SEASONS + 1]
			stand(p.low, at, p.gap - p.wide / 2, s)
			stand(p.high, at, p.gap + p.wide / 2, s)
		end
		local function camera()
			set.camera.CFrame = CF(x + across * 0.2, high / 2, far)
			for _, d in drift do
				local over = (d.x - x * (1 - d.slow)) % d.every
				d.part.CFrame = CF(x + over - d.every * 0.4, d.y, d.z)
			end
			grass.CFrame = CF(x, GROUND / 2 - 0.2, 0)
			lip.CFrame = CF(x, GROUND - 0.2, 0)
			for k, t in tufts do
				local over = (k * 2.6 - x) % (rows * 2.6)
				t.CFrame = CF(x + over - across * 0.4 - 2, GROUND - 0.02, 3.4)
			end
		end

		local play: any = {}
		function play.pet(id: string, finish: string?)
			if who then
				who.view.model:Destroy()
			end
			local m = Set.measure(id)
			local size = TALL / math.max(m.top, m.long * 1.15)
			who = Set.pet(world, id, finish, size, true)
			tall = m.top * size
		end
		function play.reset()
			x, y, vy, spin, hit = 0, high * 0.55, 0, 0, false
			count, planted, lastGap = 0, 0, high * 0.52
			season = SEASONS[1]
			for k, p in pairs_ do
				next_(p, across * 0.8 + 5 + (k - 1) * APART)
			end
			for _, l in loose do
				l.age = 9
				l.part.CFrame = CF(0, -90, 0)
			end
		end
		function play.tap()
			if not hit then
				vy = FLAP
				if who then
					who.beat = 0
				end
				host.sound("flap")
			end
		end
		local function crash(at: Vector3, leaves: boolean)
			hit = true
			vy = if leaves then math.min(vy, 6) else 0
			host.sound("hit_Pillow")
			if leaves then
				for _, l in loose do
					l.age, l.at = 0, at + V(random:NextNumber(-0.6, 0.6), random:NextNumber(-0.6, 0.6), 1.4)
					l.by = V(random:NextNumber(-6, 5), random:NextNumber(1, 9), random:NextNumber(0, 3))
					l.part.Color = Palette.shade(season.leaf, random:NextNumber(-0.2, 0.2))
				end
			end
		end
		function play.step(now: number, dt_: number, going: boolean): (number, boolean)
			local dt = math.min(dt_, 1 / 20)
			local more, done = 0, false
			if going then
				local left = dt
				while left > 0 and not done do
					local t = math.min(left, 1 / 120)
					left -= t
					vy -= FALL * t
					y += vy * t
					if y > high - 0.6 then
						y, vy = high - 0.6, math.min(vy, 0)
					end
					if not hit then
						x += (SPEED[1] + (SPEED[2] - SPEED[1]) * hard()) * t
					end
					for _, p in pairs_ do
						if not hit and math.abs(p.x - x) < 5 then
							if clear(x - p.x, p.gap - p.wide / 2 - y) < ROUND or clear(x - p.x, y - p.gap - p.wide / 2) < ROUND then
								crash(V(x, y, 0), true)
							end
						end
						if not hit and not p.past and x > p.x + 0.4 then
							p.past = true
							count += 1
							more += 1
							host.sound("pop", { pitch = 1 + (count % 10) * 0.05 })
							season = SEASONS[count // 10 % #SEASONS + 1]
							if count % 10 == 0 then
								host.sound("ding", { volume = 0.5 })
							end
						end
						if p.x < x - across * 0.3 - 4 then
							next_(p, p.x + #pairs_ * APART)
						end
					end
					if y < GROUND + ROUND then
						y = GROUND + ROUND
						if not hit then
							crash(V(x, y, 0), false)
						end
						done = true
					end
				end
			elseif not hit then
				-- (Waiting: it hangs about.)
				x += 3 * dt
				y = high * 0.55 + math.sin(now * 2.4) * 0.5
				vy = math.cos(now * 2.4) * 4
				if who and who.beat > 0.42 then
					who.beat = 0
				end
				for _, p in pairs_ do
					p.x += 3 * dt
					stand(p.low, p.x, p.gap - p.wide / 2, SEASONS[(p.n - 1) // 10 % #SEASONS + 1])
					stand(p.high, p.x, p.gap + p.wide / 2, SEASONS[(p.n - 1) // 10 % #SEASONS + 1])
				end
			end
			for _, l in loose do
				if l.age < 1.4 then
					l.age += dt
					l.by += V(-l.by.X * 1.4, -14, 0) * dt
					l.by = V(l.by.X, math.max(l.by.Y, -5), l.by.Z)
					l.at += l.by * dt
					l.part.CFrame = if l.age < 1.4 then CF(l.at) * A(l.age * 5, l.age * 3, l.age * 4) else CF(0, -90, 0)
				end
			end
			local k = math.min(1, dt * 1.2)
			for _, name in { "high", "low", "grass", "hill" } do
				(tone :: any)[name] = (tone :: any)[name]:Lerp((season :: any)[name], k)
			end
			paint()
			camera()
			local p = who
			if p then
				-- (Nose up as it climbs, and down it goes.)
				local want = if hit then -1.5 else math.clamp(vy * 0.032, -0.95, 0.42)
				spin += (want - spin) * math.min(1, dt * (if want > spin then 16 else 7))
				Set.fly(p, CF(x, y, 0) * A(0, 0, spin) * A(0, -math.pi / 2 - 0.72, 0) * CF(0, -tall / 2 - p.view.float, 0), now, dt)
			end
			return more, done
		end
		function play.away()
			Set.away(set)
		end
		-- Somebody watching the next gap: they tap once they've dropped a little below the middle of it.
		function play.bot(): boolean
			local to: Pair? = nil
			for _, p in pairs_ do
				if p.x > x - HALF - 0.6 and (not to or p.x < to.x) then
					to = p
				end
			end
			return to ~= nil and y < to.gap - 1.5 and vy < 2
		end
		function play.peek()
			return { x = x, y = y, vy = vy, hit = hit, pairs = pairs_, count = count, who = who }
		end
		play.reset()
		return play
	end,
})

return Flaps
