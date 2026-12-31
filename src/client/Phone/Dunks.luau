--!strict
-- Pet Dunks: one of your pets is the ball. It never stops going forward: tap to flap, and drop it through every
-- hoop from above. In without touching the rim is a swish, and swishes in a row are worth more and more.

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

local FOV = 18
local GROUND = 2
local TALL = 2.9
local ROUND = 1 -- of the ball a pet makes
local FALL, FLAP = 46, 15
local SPEED = { 7, 8.6 }
local HARD = 30
local RIM = { 2.25, 1.75 } -- from the middle of a hoop to its rim
local THICK = 0.2
local APART = 11.5
local TILT = 0.34 -- the camera looks down a little, so a hoop is something to see into
local NET = 1.9

type Hoop = {
	rim: { BasePart }, net: { { part: BasePart, a: number, k: number } }, board: { BasePart }, glow: BasePart,
	x: number, y: number, wide: number, n: number,
	above: boolean, touched: boolean, done: boolean, swing: number,
}

local Dunks: any = Arcade.app("Pet Dunks", {
	name = "dunks",
	how = "Tap to flap, drop it in!",
	build = function(back: Frame, host: Host.Host, say: Arcade.Say): Arcade.Play
		local high = if host.wide then 18 else 23
		local aspect = host.size.X / host.size.Y
		local across = high * aspect
		-- (An indoor court at night, lit warm: nothing like the wood next door.)
		local wall = Look.box(back, "Hall", UDim2.fromScale(1, 1), nil, Look.WHITE)
		Look.shade(wall, rgb(20, 20, 28), rgb(78, 66, 70))
		-- (The lights over the stands, out of focus.)
		for k = 0, 4 do
			Skin.blur(back, "Lamp", host.size.Y, UDim.new(0.1 + k * 0.2, 0), 0.3 + (k % 2) * 0.035, 0.055, rgb(255, 236, 206), 0.45, host.touch)
		end
		local set = Set.scene(back, "Court", FOV, aspect)
		set.frame.Ambient, set.frame.LightColor = rgb(146, 140, 148), rgb(255, 238, 214)
		local world = set.world
		local far = Set.back(high, FOV)
		local random = Random.new()

		local floor = Kit.block(world, "Floor", V(across * 3, GROUND, 12), CF(), rgb(178, 130, 86), SOFT)
		local line = Kit.block(world, "Line", V(across * 3, 0.06, 0.4), CF(), Palette.White, SOFT)
		-- The stands: rows of heads and ears against the lights, going by slowly, that hop when it's a swish.
		local crowd: { { parts: { BasePart }, offs: { CFrame }, x: number, y: number, z: number, hop: number } } = {}
		local reach = across * 1.6 + 8
		local COATS = { rgb(30, 28, 36), rgb(42, 39, 48), rgb(56, 51, 60) }
		local seats = math.floor(reach / 2.7)
		-- (One of each is made, and the rest are copies of it: there are hundreds.)
		local seat = Kit.egg(world, "Fan", Vector3.one, CF(0, -90, 0), COATS[1], SOFT)
		for row = 0, 2 do
			for k = 0, seats - 1 do
				-- (Bears, cats, bunnies, pups: { how wide an ear is, how long, how far apart, how far it leans })
				local e = ({ { 0.85, 0.85, 0.78, 0.5 }, { 0.6, 1.15, 0.68, 0.3 }, { 0.5, 1.9, 0.42, 0.12 }, { 0.6, 1.4, 0.95, 2.5 } })[random:NextInteger(1, 4)]
				local fan = { parts = {} :: { BasePart }, offs = {} :: { CFrame }, x = (k + row * 0.5) * reach / seats, y = GROUND + 0.5 + row * 1.9, z = -11 - row * 2, hop = random:NextNumber(0, 6) }
				local function add(size: Vector3, off: CFrame)
					local part = seat:Clone()
					part.Size, part.Color = size, COATS[row + 1]
					part.Parent = world
					table.insert(fan.parts, part)
					table.insert(fan.offs, off)
				end
				add(V(2.3, 2.1, 1.4), CF())
				add(V(2.7, 2.4, 1.4), CF(0, -1.7, 0))
				for _, side in { -1, 1 } do
					add(V(e[1], e[2], 0.5), CF(side * e[3], 0.72, 0) * A(0, 0, -side * e[4]) * CF(0, e[2] * 0.36, 0))
				end
				table.insert(crowd, fan)
			end
		end
		local cheer = 0

		local hoops: { Hoop } = {}
		local SIDES = 18
		local iron = Kit.cylinder(world, "Rim", THICK * 2, 1, CF(0, -90, 0), Palette.Orange, SOFT)
		local string_ = Kit.cylinder(world, "Net", 0.09, 1, CF(0, -90, 0), Palette.White, SOFT)
		local function another(of: BasePart): BasePart
			local part = of:Clone()
			part.Parent = world
			return part
		end
		for k = 1, math.ceil((across + 8) / APART) + 2 do
			local h: Hoop = { rim = {}, net = {}, board = {}, glow = Kit.ball(world, "Glow", 0.1, CF(0, -90, 0), Palette.Yellow, SOFT), x = 0, y = 0, wide = 2, n = 0, above = false, touched = false, done = false, swing = 9 }
			for n = 1, SIDES do
				h.rim[n] = another(iron)
			end
			for n = 1, 12 do
				for m = 1, 3 do
					table.insert(h.net, { part = another(string_), a = n / 12 * math.pi * 2, k = m })
				end
			end
			hoops[k] = h
		end

		local who: Set.Puppet? = nil
		local tall = TALL
		local x, y, vy, push, turn = 0, high * 0.6, 0, 0, 0
		local count, row, planted, last = 0, 0, 0, high * 0.45
		local over = false
		local landed = 9

		local function lay(h: Hoop)
			-- (`swing`: how long since something went through it, which is how far its net is thrown out.)
			local s = math.max(0, 1 - h.swing / 0.5)
			local colour = if h.done then rgb(120, 112, 118) elseif row >= 2 then Skin.AMBER else rgb(220, 92, 44)
			for n, part in h.rim do
				local a0, a1 = (n - 1) / SIDES * math.pi * 2, n / SIDES * math.pi * 2
				local p0 = V(h.x + math.cos(a0) * h.wide, h.y, math.sin(a0) * h.wide)
				local p1 = V(h.x + math.cos(a1) * h.wide, h.y, math.sin(a1) * h.wide)
				part.Size = V((p1 - p0).Magnitude + 0.1, THICK * 2, THICK * 2)
				part.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) * A(0, math.pi / 2, 0)
				part.Color = colour
				part.Transparency = if h.done then 0.45 else 0
			end
			for _, t in h.net do
				local function at(k: number, twist: number): Vector3
					local d = k / 3
					local r = h.wide * (1 - d * 0.42 + math.sin(d * math.pi) * s * 0.3)
					local a = t.a + twist
					return V(h.x + math.cos(a) * r, h.y - d * NET * (1 - s * 0.35 * math.cos(h.swing * 22)), math.sin(a) * r)
				end
				local p0, p1 = at(t.k - 1, if t.k % 2 == 0 then 0.26 else 0), at(t.k, if t.k % 2 == 0 then 0 else 0.26)
				t.part.Size = V((p1 - p0).Magnitude, 0.09, 0.09)
				t.part.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) * A(0, math.pi / 2, 0)
				t.part.Transparency = if h.done then 0.6 else 0.05
			end
		end
		local function put(h: Hoop, at: number)
			planted += 1
			local t = math.min(1, (planted - 1) / HARD)
			h.n, h.x = planted, at
			h.above, h.touched, h.done, h.swing = false, false, false, 9
			h.wide = RIM[1] + (RIM[2] - RIM[1]) * t
			local step = 2.4 + 2.2 * t
			last = math.clamp(last + random:NextNumber(-step, step), GROUND + 4, high * 0.62)
			h.y = last
			lay(h)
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
			x, y, vy, push, turn = 0, high * 0.6, 0, 0, 0
			count, row, planted, last, over, landed = 0, 0, 0, high * 0.45, false, 9
			for k, h in hoops do
				put(h, across * 0.55 + 4 + (k - 1) * APART)
			end
		end
		function play.tap()
			if not over then
				vy = FLAP
				if who then
					who.beat = 0
				end
				host.sound("flap")
			end
		end
		-- Off a rim: away from it, with some of the speed gone.
		local function knock(h: Hoop, rx: number)
			local dx, dy = x - rx, y - h.y
			local d = math.sqrt(dx * dx + dy * dy)
			local far_ = ROUND * 0.82 + THICK
			if d < far_ and d > 0.001 then
				local nx, ny = dx / d, dy / d
				x, y = x + nx * (far_ - d), y + ny * (far_ - d)
				local speed = SPEED[1] + push
				local into = speed * nx + vy * ny
				if into < 0 then
					if into < -3 then
						host.sound("ding", { volume = 0.16, pitch = 1.9 })
					end
					vy -= into * 1.45 * ny
					push = math.clamp(push - into * 1.45 * nx, -SPEED[1] - 3, 3)
				end
				if not h.done then
					h.touched = true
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
					local was = y
					vy -= FALL * t
					y += vy * t
					if y > high - 0.8 then
						y, vy = high - 0.8, math.min(vy, 0)
					end
					push -= push * math.min(1, t * 3.4)
					x += (SPEED[1] + (SPEED[2] - SPEED[1]) * math.min(1, count / HARD) + push) * t
					for _, h in hoops do
						if math.abs(h.x - x) < h.wide + 2 then
							knock(h, h.x - h.wide)
							knock(h, h.x + h.wide)
							local inside = math.abs(x - h.x) < h.wide - 0.1
							if not h.done and inside and was >= h.y and y < h.y then
								-- In, and from above.
								h.done, h.swing = true, 0
								row = if h.touched then 0 else row + 1
								local worth = if h.touched then 1 else math.min(1 + row, 6)
								count += 1
								more += worth
								cheer = if h.touched then 0.35 else 1
								host.sound("swish", { pitch = 1 + math.min(row, 6) * 0.05 })
								if not h.touched then
									say(if row >= 5 then "ON FIRE! +" .. worth elseif row >= 2 then "SWISH x" .. row .. "! +" .. worth else "SWISH! +" .. worth, if row >= 3 then Palette.Yellow else Palette.White)
									if row >= 2 then
										host.sound("pop", { pitch = 1 + math.min(row, 8) * 0.08 })
									end
								end
							elseif not h.done and inside and was < h.y and y >= h.y then
								-- (Up through it from under doesn't count, and there's no way back in but over.)
								y, vy = h.y - 0.02, math.min(vy, -2)
								h.swing = 0.2
							end
						end
						if not h.done and x > h.x + h.wide + 1.6 then
							done, over = true, true
							say("MISSED IT", Palette.White)
							host.sound("nope")
						end
						if h.x < x - across * 0.3 - 5 then
							put(h, h.x + #hoops * APART)
						end
					end
					if y < GROUND + ROUND and not done then
						y, vy = GROUND + ROUND, 9
						done, over = true, true
						host.sound("land")
					end
				end
			elseif over then
				-- It comes down and rolls to a stop.
				vy -= FALL * dt
				y += vy * dt
				if y < GROUND + ROUND then
					y = GROUND + ROUND
					vy = if vy < -5 then -vy * 0.45 else 0
				end
				push = math.max(0, push)
				landed = math.min(landed, 9)
			else
				x += 3 * dt
				y = high * 0.6 + math.sin(now * 2.4) * 0.5
				vy = math.cos(now * 2.4) * 4
				if who and who.beat > 0.42 then
					who.beat = 0
				end
				for _, h in hoops do
					h.x += 3 * dt
					lay(h)
				end
			end
			for _, h in hoops do
				if h.swing < 0.7 or going then
					h.swing += dt
					lay(h)
				end
			end
			cheer = math.max(0, cheer - dt * 0.9)
			-- (Looking down at them a little, from along the court.)
			local mid = V(x + across * 0.2, high / 2 + 0.9, 0)
			set.camera.CFrame = CF(mid) * A(-TILT, 0, 0) * CF(0, 0, far)
			floor.CFrame = CF(x, GROUND / 2, -1)
			line.CFrame = CF(x, GROUND + 0.02, 3.6)
			for _, c in crowd do
				local at = (c.x - x * 0.4) % reach
				local hop = math.abs(math.sin(now * 7 + c.hop)) * cheer * 1.3 + math.sin(now * 1.6 + c.hop) * 0.06
				local here = CF(x + at - reach * 0.36, c.y + hop, c.z)
				for n, part in c.parts do
					part.CFrame = here * c.offs[n]
				end
			end
			local p = who
			if p then
				local want = if over then 0 else math.clamp(vy * 0.03, -0.6, 0.4)
				turn += (want - turn) * math.min(1, dt * 12)
				Set.fly(p, CF(x, y, 0) * A(0, 0, turn) * A(0, -math.pi / 2 - 0.72, 0) * CF(0, -tall / 2 - p.view.float, 0), now, dt)
			end
			return more, done
		end
		function play.away()
			Set.away(set)
		end
		-- Somebody watching the next hoop: over it, then let go.
		function play.bot(): boolean
			local to: Hoop? = nil
			for _, h in hoops do
				if not h.done and h.x + h.wide > x and (not to or h.x < to.x) then
					to = h
				end
			end
			if not to then
				return y < high * 0.5 and vy < 0
			end
			-- (Where it would come down through that height, left alone or after one more flap.)
			local off = to.x - x
			local speed = SPEED[1] + (SPEED[2] - SPEED[1]) * math.min(1, count / HARD)
			local function lands(v: number): number?
				local up = v * v + 2 * FALL * (y - to.y)
				return if up > 0 then x + speed * (v + math.sqrt(up)) / FALL - to.x else nil
			end
			local now_, then_ = lands(vy), lands(FLAP)
			if now_ and math.abs(now_) < to.wide * 0.4 then
				return false
			elseif off < 7 and then_ and math.abs(then_) < to.wide * 0.4 then
				return true
			end
			return y < to.y + (if off > 7 then 0.8 else 1.6) and vy < 0
		end
		function play.peek()
			return { x = x, y = y, vy = vy, over = over, hoops = hoops, count = count, row = row, who = who }
		end
		play.reset()
		return play
	end,
})

return Dunks
