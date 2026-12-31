--!strict
-- The last of the old year, counted down, and the first of the new one. A great clock stands in a clear night with
-- its hands coming up to twelve; its last twenty seconds are giant golden numbers, with a bead of light on the rim
-- for each; and at midnight it bursts, the new year's own number is lit across the sky, and the biggest fireworks
-- there are go up all round it. When midnight is comes with each frame (SkyKit.Now.zero).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Holidays = require(ReplicatedStorage.Shared.Holidays)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Effects)
local Numerals = require(script.Parent.Parent.Numerals)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HOLD = SkyKit.HOLD
local WHITE = Palette.White
local GOLD, WARM, HOT, NAVY = rgb(255, 200, 88), rgb(255, 160, 36), rgb(255, 246, 214), rgb(24, 28, 70)
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local AWAY = CF(0, -900, 0)

local COUNT = 20 -- the seconds that are counted out loud
local NIGHT = Config.Shows.Acts.NewYear
local AFTER = (NIGHT.long or 60) - (NIGHT.zero or 0) -- how long there is after midnight
local TURN, FAR, HIGH = math.pi + 0.8, 285, 154 -- where the clock is, from the middle
local WIDE = 136 -- how big

-- The fireworks: so many can be up at once, of so many sparks each.
local SHELLS, SPARKS = 8, 20
local RISE, LIFE = 0.8, 2
local SETS = {
	{ rgb(255, 196, 84), rgb(255, 244, 210) }, { rgb(255, 122, 150), rgb(255, 214, 120) }, { rgb(120, 196, 255), rgb(240, 250, 255) },
	{ rgb(255, 232, 170), rgb(255, 178, 64) }, { rgb(186, 150, 255), rgb(255, 236, 200) },
}
-- `at`: when it opens, in seconds after midnight. `shape`: 1 a ball, 2 a ring, 3 a willow (long, and gold).
type Shot = { at: number, spot: Vector3, big: number, shape: number, colours: { Color3 }, shell: number, turn: number }

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function around(turn: number, far: number, high: number): Vector3
	return SkyKit.C + V(math.sin(turn) * far, high, math.cos(turn) * far)
end

-- The whole of it, worked out beforehand: the same for everybody.
local function display(long: number): { Shot }
	local random, list = Random.new(31), {} :: { Shot }
	local free = table.create(SHELLS, -10)
	local function fire(at: number, turn: number, high: number, big: number, shape: number, set: number)
		local best = 1
		for k = 2, SHELLS do
			best = if free[k] < free[best] then k else best
		end
		at = math.max(at, free[best] + RISE)
		free[best] = at + LIFE
		table.insert(list, { at = at, spot = around(turn, 335 + random:NextNumber(-20, 25), high), big = big, shape = shape, colours = SETS[set], shell = best, turn = random:NextNumber(0, math.pi) })
	end
	-- Midnight: a fan of them, out from the middle of the year.
	for k = 0, 7 do
		local side = if k % 2 == 0 then 1 else -1
		fire(0.1 + k * 0.13, TURN + side * (0.14 + k * 0.11), 255 - k * 14, 96, if k < 2 then 3 else 1, if k % 3 == 0 then 1 else k % 5 + 1)
	end
	local t, n = 3.2, 0
	while t < long do
		n += 1
		-- (Faster and faster at the end.)
		local pace = if long - t < 7 then 0.62 else 1
		if n % 5 == 0 then
			-- (Three at once, to one side and the other and over the top.)
			for k = -1, 1 do
				fire(t, TURN + k * 0.62, if k == 0 then 262 else 190, if k == 0 then 112 else 84, if k == 0 then 3 else 2, if k == 0 then 1 else n // 5 % 4 + 2)
			end
			t += 1.5 * pace
		elseif n % 5 == 3 then
			-- (And some behind everybody.)
			fire(t, TURN + math.pi + random:NextNumber(-1.2, 1.2), random:NextNumber(170, 240), 88, 1, n % 5 + 1)
			t += 0.5 * pace
		else
			fire(t, TURN + (if n % 2 == 0 then 1 else -1) * random:NextNumber(0.35, 1.0), random:NextNumber(150, 260), random:NextNumber(70, 100), n % 3 + 1, n * 2 % 5 + 1)
			t += 0.55 * pace
		end
	end
	return list
end

local function build(add: SkyKit.Add)
	local random = Random.new(5)
	for k = 1, 30 do
		local size = random:NextNumber(1.1, 2.6)
		add(Kit.egg(HOLD, "Star", V(size, size, size), CF(around(k * 2.399, random:NextNumber(300, 380), 60 + 250 * (k / 30) ^ 0.8)), if k % 4 == 0 then rgb(255, 226, 170) else rgb(214, 224, 255), NEON), { wheel = 0.004 })
	end
	local moon = around(TURN + 1.9, 330, 210)
	add(Kit.ball(HOLD, "Moon", 44, CF(moon), rgb(252, 244, 218), NEON))
	add(Kit.ball(HOLD, "Glow", 62, CF(moon), rgb(214, 214, 255), { material = Enum.Material.Neon, fade = 0.9, shadow = false }))
	-- A few low clouds, lit from under.
	for k = 1, 6 do
		local at = CF(around(k / 6 * math.pi * 2 + 0.2, 350, 34 + k % 3 * 10)) * A(0, k / 6 * math.pi * 2, 0)
		for n = -1, 1 do
			add(Kit.egg(HOLD, "Cloud", V(74 - math.abs(n) * 22, 19 - math.abs(n) * 5, 34), at * CF(n * 38, n * 2, 0), rgb(58, 60, 116), { shadow = false }), { wheel = 0.006, cloud = true })
		end
	end
	-- Light, fanning out from behind the year.
	local mid = around(TURN, FAR + 14, HIGH)
	local face = CFrame.lookAt(mid, SkyKit.C + V(0, 30, 0))
	for k = 0, 8 do
		local a = math.rad(-80 + k * 20)
		local p, beam = SkyKit.ray("Rays", face, V(math.sin(a) * 260, math.cos(a) * 210, 20), 8, 58, if k % 2 == 0 then rgb(120, 116, 226) else rgb(255, 190, 110), { 0.55, 0.72, 0.88, 1 })
		add(p, { beams = { beam }, wave = k * 1.9 })
	end
end

type Bit = { part: BasePart, off: CFrame, fade: number, way: Vector3 }
type Shell = { sparks: { Part }, glow: Part, emitter: ParticleEmitter, shot: Shot?, stage: number, away: boolean }

local function live(folder: Folder): (n: SkyKit.Now) -> ()
	local moving: { BasePart }, to: { CFrame } = {}, {}
	local function move(p: BasePart, cf: CFrame)
		table.insert(moving, p)
		table.insert(to, cf)
	end
	local mid = around(TURN, FAR, HIGH)
	local face = CFrame.lookAt(mid, SkyKit.C + V(0, 30, 0))

	-- The clock.
	local clock = Kit.model(folder, "Clock")
	local bits: { Bit } = {}
	local function part(p: BasePart): BasePart
		local off = face:PointToObjectSpace(p.CFrame.Position)
		table.insert(bits, { part = p, off = face:ToObjectSpace(p.CFrame), fade = p.Transparency, way = V(off.X, off.Y, 0) / WIDE })
		return p
	end
	part(Kit.cylinder(clock, "Halo", WIDE * 1.36, 1, face * CF(0, 0, 6) * A(math.pi / 2, 0, 0), WARM, { material = Enum.Material.Neon, fade = 0.93, shadow = false }))
	part(Kit.cylinder(clock, "Face", WIDE, 3, face * A(math.pi / 2, 0, 0), NAVY, { shadow = false }))
	for _, r in { { across = WIDE * 1.02, wide = 5.4, count = 34, colour = GOLD }, { across = WIDE * 0.93, wide = 1.1, count = 24, colour = rgb(120, 126, 214) } } do
		for _, p in Kit.ring(clock, "Rim", r.across, r.wide, 4, face * A(math.pi / 2, 0, 0), { r.colour }, r.count, NEON) do
			part(p)
		end
	end
	for k = 0, 11 do
		local big = k % 3 == 0
		part(Kit.block(clock, "Mark", V(if big then 4.4 else 2.2, if big then 12 else 7, 2), face * A(0, 0, k / 12 * math.pi * 2) * CF(0, WIDE * (if big then 0.39 else 0.405), -2.4), if big then HOT else GOLD, NEON))
	end
	local beads: { BasePart } = {}
	for k = 1, COUNT do
		-- (Going round the way a clock does, for whoever's in front of it.)
		beads[k] = part(Kit.ball(clock, "Bead", 5, face * A(0, 0, k / COUNT * math.pi * 2) * CF(0, WIDE * 0.585, -1), rgb(92, 82, 132), NEON))
	end
	local function hand(wide: number, long: number, colour: Color3, out: number): BasePart
		return Kit.block(clock, "Hand", V(wide, long, 1.6), face * CF(0, 0, out), colour, NEON)
	end
	local hour, minute = hand(6, WIDE * 0.27, GOLD, -4), hand(3.6, WIDE * 0.38, HOT, -5)
	local hub = Kit.cylinder(clock, "Hub", 9, 4, face * CF(0, 0, -5) * A(math.pi / 2, 0, 0), HOT, NEON)

	local figures: { Numerals.Figure } = {}
	for k = 1, 4 do
		figures[k] = Numerals.make(folder, WARM, HOT)
	end

	-- The fireworks, all made now, and used again and again.
	local shells: { Shell } = {}
	for k = 1, SHELLS do
		local sparks: { Part } = {}
		for n = 1, SPARKS do
			sparks[n] = Kit.block(folder, "Fire", V(1, 1, 1), AWAY, WHITE, NEON)
		end
		local p = Kit.ball(folder, "Burst", 1, AWAY, WHITE, { material = Enum.Material.Neon, fade = 1, shadow = false })
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.LightEmission, e.LightInfluence = 1, 0
		e.Lifetime = NumberRange.new(1.1, 2.4)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 2.2
		e.Acceleration = V(0, -12, 0)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 9), NumberSequenceKeypoint.new(0.6, 6), NumberSequenceKeypoint.new(1, 0) })
		e.Rate = 0
		e.Parent = p
		shells[k] = { sparks = sparks, glow = p, emitter = e, shot = nil, stage = -1, away = true }
	end
	local ways: { Vector3 } = {}
	for n = 1, SPARKS do
		-- (Evenly, all over a ball.)
		local y = 1 - (n - 0.5) / SPARKS * 2
		local r, a = math.sqrt(1 - y * y), n * 2.39996
		ways[n] = V(math.cos(a) * r, y, math.sin(a) * r)
	end

	local function hide(s: Shell)
		if not s.away then
			s.away, s.stage = true, -1
			for _, p in s.sparks do
				move(p, AWAY)
			end
			move(s.glow, AWAY)
		end
	end
	local function burn(s: Shell, shot: Shot, since: number, calm: boolean)
		local age = since - shot.at
		if s.shot ~= shot then
			s.shot, s.stage = shot, -1
		end
		s.away = false
		if age < 0 then
			-- On its way up, with a tail.
			local x = 1 + age / RISE
			local foot = V(shot.spot.X, SkyKit.C.Y - 10, shot.spot.Z)
			if s.stage ~= 0 then
				s.stage = 0
				for n, p in s.sparks do
					p.Color, p.Transparency = if n == 1 then HOT else GOLD, math.min(0.9, (n - 1) * 0.16)
					p.Size = V(2.6, 13, 2.6) * (1 - math.min(n, 6) * 0.1)
					if n > 6 then
						move(p, AWAY)
					end
				end
			end
			for n = 1, 6 do
				local y = 1 - (1 - math.max(0, x - (n - 1) * 0.045)) ^ 2
				move(s.sparks[n], CF(foot:Lerp(shot.spot, y)))
			end
			return
		end
		local stage = 1 + math.floor(age / LIFE * 9)
		if stage ~= s.stage then
			if s.stage < 1 and age < 0.4 then
				local e = s.emitter
				s.glow.CFrame, s.glow.Color = CF(shot.spot), shot.colours[1]
				e.Color = ColorSequence.new(shot.colours[1], shot.colours[2])
				e.Speed = NumberRange.new(shot.big * 0.9, shot.big * 2.1)
				e:Emit(if calm then 18 else 60)
				Sounds.play("landBoom", { pitch = 1.25 + shot.turn * 0.16, volume = 0.34 })
			end
			s.stage = stage
			local left = 1 - (stage - 1) / 9
			-- (The light of it, on the smoke.)
			s.glow.Size = Vector3.one * shot.big * (0.5 + 1.1 * (1 - left))
			s.glow.Transparency = math.min(1, 0.72 + stage * 0.05)
			for n, p in s.sparks do
				p.Color = if stage == 1 then HOT elseif n % 3 == 0 then shot.colours[2] else shot.colours[1]
				local thick = 1.4 + 2.8 * left
				p.Size = V(thick, thick, shot.big * (if shot.shape == 3 then 0.44 else 0.38) * (0.3 + 0.7 * left))
				p.Transparency = math.clamp((stage - 6) / 4, 0, 0.9)
			end
		end
		local spread = 1 - math.exp(-age * 3)
		local fall = (if shot.shape == 3 then 26 else 11) * age * age
		local lean = A(1.1, shot.turn, 0)
		for n, p in s.sparks do
			local way = if shot.shape == 2 then lean * V(math.cos(n / SPARKS * math.pi * 2), 0, math.sin(n / SPARKS * math.pi * 2)) else ways[n]
			local spot = shot.spot + way * shot.big * spread - V(0, fall, 0)
			local going = way * shot.big * 3 * math.exp(-age * 3) - V(0, (if shot.shape == 3 then 52 else 22) * age, 0)
			move(p, CFrame.lookAt(spot, spot + going + V(0, 0, 0.01)))
		end
	end

	local shots: { Shot }? = nil
	local year = ""
	local tock, said, lit, gone, shown = 1, -1, 0, false, -1
	return function(n)
		tock += n.dt
		if tock < 1 / 30 then
			return
		end
		tock = 0
		local zero = n.zero or 1
		table.clear(moving)
		table.clear(to)
		if n.here ~= shown then
			-- (It comes, and goes, with the rest of the sky.)
			shown = n.here
			for _, b in bits do
				b.part.Transparency = 1 - (1 - b.fade) * n.here
			end
			for _, p in { hour, minute, hub } do
				p.Transparency = 1 - n.here
			end
			for _, f in figures do
				for k, p in f.wide do
					p.Transparency, f.core[k].Transparency = 1 - n.here, 1 - n.here
				end
			end
		end
		if zero > -1.3 then
			-- Up to twelve; and once there, out of the way of the numbers.
			local left = zero - COUNT
			local on = math.clamp(left / 0.8 + 0.6, 0, 1)
			local whole = math.ceil(math.max(0, left))
			local minutes = whole - smooth((whole - left) * 5) * math.min(whole, 1) -- (a jump, each second)
			for _, h in { { part = hour, turn = minutes / 60 * math.pi / 6, out = -4 }, { part = minute, turn = minutes / 60 * math.pi * 2, out = -5 } } do
				move(h.part, if on > 0 then face * A(0, 0, -h.turn) * CF(0, h.part.Size.Y * 0.44, h.out + (1 - on) * 9) else AWAY)
			end
			move(hub, if on > 0 then face * CF(0, 0, -5 + (1 - on) * 9) * A(math.pi / 2, 0, 0) * A(0, 0, math.pi / 2) else AWAY)
		end
		if zero > 0 then
			local number = math.ceil(zero)
			if number ~= said then
				said = number
				Sounds.play("tick", { pitch = if number <= 10 then 1.5 - number * 0.06 else 0.8, volume = if number <= 10 then 1 elseif number <= COUNT then 0.7 else 0.4 })
				if number <= 5 then
					Sounds.play("landBoom", { pitch = 1.3 - number * 0.08, volume = 0.45 })
					Effects.hoop(mid + face.LookVector * 8, GOLD, WIDE * 2.4, 0.9, face.Rotation * A(math.pi / 2, 0, 0))
				end
			end
			if number <= COUNT then
				local since = number - zero
				while lit < COUNT - number + 1 do
					lit += 1
					beads[lit].Color = HOT
				end
				local text = tostring(number)
				local size = WIDE * (if number <= 10 then 0.66 else 0.5) * Effects.pop(math.min(1, since / 0.24)) * (1 - 0.06 * since) * (1 - smooth((since - 0.9) / 0.1) * 0.5)
				for k = 1, 4 do
					local x = (k - (#text + 1) / 2) * size * 0.74
					Numerals.set(figures[k], string.sub(text, k, k), face * CF(-x, 0, -5), size, move)
				end
			end
		else
			local since = -zero
			if not shots then
				shots = display(AFTER - LIFE)
				year = tostring(select(2, Holidays.midnight(Workspace:GetServerTimeNow() + zero)))
			end
			-- The clock bursts...
			if since < 1.3 then
				local x = 1 - (1 - since / 1.3) ^ 2
				for _, b in bits do
					move(b.part, face * CF(b.way * WIDE * 2.2 * x + V(0, -40 * since * since, -30 * x)) * b.off)
					b.part.Transparency = b.fade + (1 - b.fade) * (if b.way.Magnitude < 0.01 then smooth(since * 5) else smooth(since / 1.3))
				end
			elseif not gone then
				gone = true
				clock.Parent = nil
			end
			-- ...and there's the new year, a figure at a time.
			for k = 1, 4 do
				local x = math.clamp((since - 0.12 - k * 0.17) / 0.4, 0, 1)
				local bob = math.sin(n.now * 1.1 + k * 0.8) * 1.6
				Numerals.set(figures[k], string.sub(year, k, k), face * CF(-(k - 2.5) * 74, 6 + bob + (1 - x) * 26, 0), if x > 0 then 90 * Effects.pop(x) else 0, move)
			end
			if said ~= 0 then
				said = 0
				if since < 1.5 then
					Sounds.play("revealBig")
					Sounds.play("fanfare")
					for k = 0, 2 do
						Effects.hoop(mid + face.LookVector * 8, if k == 1 then WHITE else GOLD, WIDE * (3 + k * 1.6), 1.2 + k * 0.4, face.Rotation * A(math.pi / 2, 0, 0))
					end
					Effects.shake(1)
				end
			end
			local busy: { [number]: boolean } = {}
			for _, shot in shots :: { Shot } do
				if since > shot.at - RISE and since < shot.at + LIFE and n.here > 0.5 then
					busy[shot.shell] = true
					burn(shells[shot.shell], shot, since, n.calm)
				end
			end
			for k, s in shells do
				if not busy[k] then
					hide(s)
				end
			end
		end
		if #moving > 0 then
			Workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 0.2, bright = 1.9, ambient = rgb(104, 104, 166), outdoor = rgb(116, 116, 184), top = rgb(255, 222, 176), exposure = 0.13, air = 0.22, haze = 0.8, airColour = rgb(70, 78, 160), airFade = rgb(34, 36, 98), tint = rgb(252, 248, 255), contrast = 0.13, bloom = 0.5 },
	air = "gold",
	aura = "Royal",
	tune = "rush",
}

return Sky
