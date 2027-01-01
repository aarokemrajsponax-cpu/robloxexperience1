--!strict
-- The one attack each kind of giant has for its own (Shared/Signature says where it lands, and when): ten shows, from a
-- Common's belly flop to the sun a Blessed one brings down. Each has a wind-up with its marks on the floor, a breath
-- where everything stands still, the blow, and what it leaves. The rarer it is, the more there is of all of it.
--
-- What's marked comes from the same list the server hits people by, so the marks are true. The pieces are Fx/Blast's.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Signature = require(ReplicatedStorage.Shared.Signature)
local Blast = require(script.Parent.Parent.Fx.Blast)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)

local SignatureView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TAU = math.pi * 2
local WHITE, BLACK = Blast.WHITE, Blast.BLACK
local GOLD = Color3.fromRGB(255, 184, 28)
local smooth = Blast.smooth

-- What the giant is, to whatever is drawn round it.
export type Body = { spot: () -> Vector3, top: number, shine: (colour: Color3, seconds: number) -> () }
export type Cast = {
	show: Blast.Show,
	rank: number,
	s: any, -- its row of Config.Unleash.signs
	plan: Signature.Plan,
	at: Vector3, look: Vector3, face: number, points: { Vector3 },
	body: Body,
	main: Color3, glow: Color3,
	home: Vector3, -- where it was standing,
	stand: Vector3, -- and where it goes, if it's not coming down on them itself: over beyond them, where it can be seen
	over: number, -- seconds till the giant's its own again
}
local casts: { Cast } = {}

-- Marked on the floor ----------------------------------------------------------------------------------------

-- Dashes, one bright and one black, the way anything dangerous is taped off; and what's inside fills up till it lands.
local function dashes(list: { { at: CFrame, long: number } }, at: Vector3, far: number, count: number)
	for k = 1, count do
		local a = k / count * TAU
		local p = Blast.round(at, a, far)
		table.insert(list, { at = CF(p.X, Blast.ground(p.X, p.Z, at.Y) + 0.14, p.Z) * A(0, a, 0), long = TAU * far / count })
	end
end
local function mark(c: Cast, s: Signature.Strike, thick: number?)
	local life = s.lands - s.mark
	local wide = thick or 1
	if s.shape == "disc" or s.shape == "ring" then
		local list: { { at: CFrame, long: number } } = {}
		dashes(list, s.at, s.reach, math.clamp(math.floor(s.reach * 1.9), 12, if Blast.few then 26 else 44) // 2 * 2)
		local rim = #list
		if s.inner > 0 then
			dashes(list, s.at, s.inner, math.clamp(math.floor(s.inner * 2), 10, 24) // 2 * 2)
		end
		local specs = Blast.many(#list, function(k)
			return { shape = "Block", colour = if k > rim then WHITE elseif k % 2 == 0 then c.main else BLACK }
		end)
		table.insert(specs, { shape = "Rod", colour = BLACK, plain = true })
		table.insert(specs, { shape = "Rod", colour = c.main })
		Blast.add(c.show, s.mark, life, specs, function(parts, k, t)
			local lit = math.clamp(t / 0.25, 0, 1)
			local hot = 1 + 0.5 * math.max(0, k - 0.7) / 0.3
			for i, d in list do
				local p = parts[i]
				p.Size = V(d.long * 1.02, 0.14, wide * hot * math.clamp(lit * 2 - i / #list, 0.05, 1))
				p.CFrame = d.at
			end
			local floor, fill = parts[#list + 1], parts[#list + 2]
			floor.Size = V(0.08, s.reach * 2, s.reach * 2)
			floor.CFrame = CF(s.at + V(0, 0.08, 0)) * A(0, 0, math.pi / 2)
			floor.Transparency = 1 - 0.45 * lit
			local w = math.max(0.1, s.reach * 2 * k)
			fill.Size = V(0.1, w, w)
			fill.CFrame = CF(s.at + V(0, 0.11, 0)) * A(0, 0, math.pi / 2)
			fill.Transparency = if s.inner > 0 then 1 else 0.72 - 0.3 * k * k
		end)
	elseif s.shape == "lane" then
		local n = math.max(3, math.floor((s.reach - s.inner) / (if Blast.few then 11 else 7)))
		local step = (s.reach - s.inner) / n
		local specs = Blast.many(n * 3 + 4, function(k)
			return if k > n * 3 then { shape = "Block", colour = WHITE } elseif k > n * 2 then { shape = "Block", colour = BLACK, plain = true } else { shape = "Block", colour = c.main }
		end)
		local spots: { CFrame } = {}
		for k = 1, n do
			local p = Blast.round(s.at, s.way, s.inner + (k - 0.5) * step)
			spots[k] = CF(p.X, Blast.ground(p.X, p.Z, s.at.Y) + 0.12, p.Z) * A(0, s.way, 0)
		end
		Blast.add(c.show, s.mark, life, specs, function(parts, k, t)
			for i = 1, n do
				-- (It runs out along the floor, and then it waits.)
				local lit = math.clamp(t / 0.3 * n - i + 1, 0, 1)
				local cf = spots[i]
				for side = 0, 1 do
					local p = parts[i * 2 - 1 + side]
					p.Size = V(0.5 + 0.4 * k, 0.16, step * lit + 0.02)
					p.CFrame = cf * CF((side * 2 - 1) * s.wide, 0, 0)
				end
				local p = parts[n * 2 + i]
				p.Size = V(s.wide * 2, 0.08, step * lit + 0.02)
				p.CFrame = cf
				p.Transparency = 0.45
			end
			-- (An arrowhead running along it, the way it's going to go.)
			for head = 0, 1 do
				local run = (t * 1.5 + head * 0.5) % 1
				local cf = spots[math.clamp(math.ceil(run * n), 1, n)]
				for side = 0, 1 do
					local p = parts[n * 3 + head * 2 + side + 1]
					p.Size = V(0.55, 0.2, s.wide * 1.25)
					p.CFrame = cf * CF((side * 2 - 1) * s.wide * 0.36, 0.06, 0) * A(0, (side * 2 - 1) * -0.9, 0)
				end
			end
		end)
	elseif s.shape == "sweep" then
		local n = Blast.count(26)
		local specs = Blast.many(n * 2 + 2, function(k)
			return { shape = "Block", colour = if k > n * 2 then WHITE elseif k <= n and k % 2 == 1 then BLACK else c.main }
		end)
		Blast.add(c.show, s.mark, life, specs, function(parts, k, t)
			for i = 1, n do
				local a = s.way + s.over * (i - 0.5) / n
				local lit = math.clamp(t / 0.35 * n - i + 1, 0, 1)
				local p = Blast.round(s.at, a, s.reach)
				parts[i].Size = V(math.abs(s.over) * s.reach / n * 1.02 * lit + 0.02, 0.16, 1.3)
				parts[i].CFrame = CF(p.X, Blast.ground(p.X, p.Z, s.at.Y) + 0.14, p.Z) * A(0, a, 0)
				-- (And rays across it, lit one after another, the way it'll come round.)
				local wave = math.max(0, math.cos((i / n - t * 1.1 % 1) * TAU)) ^ 6
				local mid = Blast.round(s.at, a, (s.reach + s.inner) / 2)
				local ray = parts[n + i]
				ray.Size = V(0.2 + 1.1 * wave, 0.1, (s.reach - s.inner) * lit + 0.02)
				ray.CFrame = CF(mid + V(0, 0.13, 0)) * A(0, a, 0)
				ray.Transparency = 0.5 - 0.3 * wave
			end
			-- (Where it begins, and where it ends.)
			for side = 0, 1 do
				local a = s.way + s.over * side
				local mid = Blast.round(s.at, a, (s.reach + s.inner) / 2)
				parts[n * 2 + 1 + side].Size = V(if side == 0 then 0.9 + 0.5 * k else 0.5, 0.2, s.reach - s.inner)
				parts[n * 2 + 1 + side].CFrame = CF(mid + V(0, 0.16, 0)) * A(0, a, 0)
			end
		end)
	else
		-- The gaps, which are all that matters: a lit path through the wave, and a light standing at every stop along it.
		local n = if Blast.few then 7 else 11
		local across = V(math.cos(s.way), 0, -math.sin(s.way))
		local long = V(math.sin(s.way), 0, math.cos(s.way))
		local stops: { { cf: CFrame, post: boolean } } = {}
		local step = s.reach / n
		for gap = -5, 5 do
			local side = s.off + gap * s.over
			for k = 1, n do
				local p = s.at + across * side + long * (k - 0.5) * step
				if math.abs(p.X) < 86 and math.abs(p.Z) < 86 then
					table.insert(stops, { cf = CF(p.X, Blast.ground(p.X, p.Z, s.at.Y) + 0.13, p.Z) * A(0, s.way, 0), post = true })
				end
			end
		end
		local count = #stops
		local specs = Blast.many(count * 3, function(k)
			return { shape = "Block", colour = if k <= count then c.glow else WHITE }
		end)
		Blast.add(c.show, 0, s.ends, specs, function(parts, _, t)
			for i, stop in stops do
				local lit = smooth(t / 0.3) * (1 - smooth((t - s.ends + 0.3) / 0.3))
				local pulse = math.max(0, math.cos(i * 1.3 - t * 9)) ^ 3
				parts[i].Size = V(s.wide * 2, 0.1, step * 0.94 * lit + 0.02)
				parts[i].CFrame = stop.cf
				parts[i].Transparency = 0.62 - 0.25 * pulse
				for side = 0, 1 do
					local p = parts[count + i * 2 - 1 + side]
					p.Size = V(0.5, (2.4 + 3 * pulse) * lit + 0.02, 0.5)
					p.CFrame = stop.cf * CF((side * 2 - 1) * s.wide, p.Size.Y / 2, 0)
				end
			end
		end)
	end
end

-- The same every time ------------------------------------------------------------------------------------------

local function hitAt(at: Vector3, much: number, pitch: number, second: string?)
	local near = Blast.near(at)
	Sounds.play("landBoom", { at = at, pitch = pitch })
	if second then
		Sounds.play(second, { at = at, pitch = pitch })
	end
	Effects.shake(much * near)
	Effects.punch(math.min(1, much * near))
end
-- The giant's all one colour for a beat, and everything stops: now.
local function breath(c: Cast, at: number, seconds: number, colour: Color3)
	Blast.hold(c.show, at - seconds, seconds)
	Blast.cue(c.show, at - seconds, function()
		c.body.shine(colour, seconds + 0.05)
	end)
end
-- Puffs of it, rolling out along the floor, black at the back.
local function smoke(c: Cast, from: number, life: number, at: Vector3, far: number, size: number, count: number, colour: Color3)
	local n = Blast.count(count)
	local specs = Blast.many(n * 2, function(k)
		return { shape = "Ball", colour = if k > n then BLACK elseif k % 3 == 0 then WHITE else colour, plain = true }
	end)
	Blast.add(c.show, from, life, specs, function(parts, k)
		for i = 1, n do
			local a = i / n * TAU + (i * 0.618 % 1) * 0.5
			local p = Blast.round(at, a, far * (0.35 + 0.65 * Effects.out(k)) * (0.8 + 0.3 * (i * 0.37 % 1)))
			local w = math.max(0.05, size * (0.65 + 0.6 * (i * 0.77 % 1)) * math.min(1, k * 6 + 0.3) * (1 - smooth((k - 0.45) / 0.55)))
			parts[i].Size = V(w, w, w)
			parts[i].CFrame = CF(p.X, Blast.ground(p.X, p.Z, at.Y) + w * 0.3 + k * size * 0.6, p.Z)
			Blast.behind(parts[n + i], parts[i], 0.16 + w * 0.05, w * 0.25)
		end
	end)
end
-- A crystal, or a spike of ice: up with a jump, and there till it breaks.
type Spike = { at: Vector3, angle: number, lean: number, wide: number, tall: number, comes: number, goes: number }
local function spikes(c: Cast, list: { Spike }, colour: Color3, second: Color3)
	local n = #list
	local edge = not Blast.few
	local first, last = math.huge, 0
	for _, s in list do
		first, last = math.min(first, s.comes), math.max(last, s.goes)
	end
	local specs = Blast.many(n * (if edge then 6 else 4), function(k)
		local i = (k - 1) // 2
		return { shape = "Wedge", colour = if k > n * 4 then BLACK elseif i % 2 == 0 then (if (i // 2) % 3 == 0 then second else colour) else (if (i // 2) % 3 == 0 then colour else WHITE) }
	end)
	local feet: { CFrame } = {}
	Blast.add(c.show, first, last - first + 0.3, specs, function(parts, _, t)
		local now = first + t
		for i, s in list do
			local up = if now < s.comes then 0 else Blast.pop((now - s.comes) / 0.16) * (1 - smooth((now - s.goes) / 0.3))
			local j = (i - 1) * 4
			if up <= 0.01 then
				for m = 1, 4 do
					Blast.hide(parts[j + m])
				end
				if edge then
					Blast.hide(parts[n * 4 + i * 2 - 1])
					Blast.hide(parts[n * 4 + i * 2])
				end
				continue
			end
			-- (One that comes up in front of this player's own eyes stays short enough to see over.)
			if Blast.blocks(s.at, 6 + s.wide) then
				up *= 0.16
			end
			local foot = feet[i] or Blast.foot(s.at - V(0, 0.4, 0), s.angle, s.lean)
			feet[i] = foot
			Blast.blade(parts[j + 1], parts[j + 2], foot, s.wide, s.tall * up, s.wide * 0.5)
			-- (And a little one against its foot, leaning the other way.)
			Blast.blade(parts[j + 3], parts[j + 4], foot * CF(s.wide * 0.34, 0, s.wide * 0.4) * A(0.5, 0, 0), s.wide * 0.62, s.tall * 0.5 * up, s.wide * 0.34)
			if edge then
				local more = 0.3 + s.wide * 0.08
				Blast.blade(parts[n * 4 + i * 2 - 1], parts[n * 4 + i * 2], foot * CF(-s.wide * 0.34, -0.2, 0), s.wide + more * 2, s.tall * up + more * 3, 0.2)
			end
		end
	end)
end
local function burstBits(at: Vector3, colours: { Color3 }, count: number, speed: number, size: number)
	Effects.bits(at, colours, if Blast.few then count // 2 else count, speed, size, 1)
end

-- The ten ------------------------------------------------------------------------------------------------------

local SHOWS: { (c: Cast) -> () } = {}

-- Common. Up it goes, with its shadow growing on the floor; and down flat.
SHOWS[1] = function(c)
	local show, at, warn = c.show, c.at, c.s.warn
	Blast.rune(show, 0, warn, at, c.s.reach * 1.5, 4, c.main, WHITE)
	-- (Lines in the air, as it drops.)
	Blast.add(show, warn - 0.3, 0.34, Blast.many(8, function(k)
		return { shape = "Egg", colour = if k % 2 == 0 then BLACK else WHITE }
	end), function(parts, k)
		for i, p in parts do
			local foot = Blast.round(at, i / 8 * TAU, c.s.reach * (0.5 + 0.2 * (i % 2)))
			local high = 30 * (1 - k)
			p.Size = V(0.5, 9 + 6 * (i % 3), 0.5)
			p.CFrame = CF(foot + V(0, high + p.Size.Y / 2, 0))
		end
	end)
	breath(c, warn, 0.09, WHITE)
	Blast.cue(show, warn, function()
		hitAt(at, 1, 0.8)
		Effects.word("WHUMP!", at + V(0, 13, 0), WHITE, 52)
		burstBits(at + V(0, 1, 0), { WHITE, c.main, BLACK }, 14, 34, 1)
	end)
	Blast.star(show, warn, 0.42, at + V(0, 4, 0), 42, 14, c.main)
	Blast.surge(show, warn, 0.75, at, 4, 27, 6.5, WHITE, c.main)
	smoke(c, warn + 0.04, 1, at, 17, 5, 14, c.main)
	Blast.surge(show, warn + 0.36, 0.5, at, 3, 15, 3, WHITE)
	Blast.scar(show, warn, 3, at, c.s.reach * 1.15, WHITE, 8)
end

-- Uncommon. It spins, and the air goes round with it: safe in the eye of it, and nowhere else near.
SHOWS[2] = function(c)
	local show, at, warn, s = c.show, c.at, c.s.warn, c.s
	Blast.rune(show, 0, warn + 1.2, at, s.eye * 2, 5, WHITE, c.glow, 2.4)
	Blast.motes(show, 0.1, warn - 0.1, at + V(0, 4, 0), s.reach * 1.5, -1, 16, c.glow, 0.7)
	-- Ribbons of wind, each one long brush-stroke going up and round: thin at both ends, with black along its back.
	local ribbons, each = if Blast.few then 3 else 5, if Blast.few then 9 else 13
	local n = ribbons * each
	local paint = { c.main, WHITE, c.glow, c.main, c.glow }
	Blast.add(show, warn - 0.45, 2.1, Blast.many(n * 2, function(k)
		return { shape = "Egg", colour = if k > n then BLACK else paint[(k - 1) // each + 1] }
	end), function(parts, _, t)
		-- (Thin to begin with; then all at once it's as wide as it's going to be; and then it pulls up off the floor.)
		local open, gone = Blast.pop((t - 0.4) / 0.22), smooth((t - 1.35) / 0.7)
		for ribbon = 0, ribbons - 1 do
			for k = 1, each do
				local i = ribbon * each + k
				local x = (k - 0.5) / each
				local high = (ribbon / ribbons + x * 0.62 + t * 0.35) % 1
				local r = (2.5 + high * 5) * (1 - math.clamp(open, 0, 1)) + (s.eye + 1.2 + (s.reach * 1.2 - s.eye) * high ^ 1.4) * open
				local a = ribbon / ribbons * TAU + x * 4.6 + t * 11
				local sway = V(math.sin(t * 6 + high * 3), 0, math.cos(t * 6 + high * 3)) * high * 2.6
				local thick = math.sin(x * math.pi) * (1.5 + high * 2.6) * math.min(1, t * 5) * (1 - gone) * math.min(1, (1 - high) * 6)
				local long = 4.6 / each * r * 1.9 * (1 - gone)
				local p = parts[i]
				local cf = CF(at + sway + V(0, 1 + high * 30 + gone * 16, 0)) * A(0, a, 0) * CF(0, 0, r) * A(0, 0, 0.22)
				if thick < 0.06 or Blast.blocks(cf.Position, 7) then
					Blast.hide(p)
					Blast.hide(parts[n + i])
					continue
				end
				p.Size = V(long, thick, 0.7)
				p.CFrame = cf
				Blast.behind(parts[n + i], p, 0.28 + thick * 0.08, 0.9)
			end
		end
	end)
	-- (What it has picked up.)
	local bits = Blast.count(14)
	Blast.add(show, warn - 0.1, 1.5, Blast.many(bits, function(k)
		return { shape = "Block", colour = if k % 3 == 0 then Palette.Sand elseif k % 3 == 1 then BLACK else c.main, plain = true }
	end), function(parts, k, t)
		for i, p in parts do
			local high = ((i * 0.618) % 1 + t * 0.6) % 1
			local w = (0.9 + i % 3 * 0.5) * (1 - k * k)
			p.Size = V(w, w, w)
			p.CFrame = CF(Blast.round(at, i * 2.4 + t * 9, 8 + high * 14) + V(0, 2 + high * 24, 0)) * A(t * 7 + i, t * 9, 0)
		end
	end)
	breath(c, warn, 0.08, c.glow)
	Blast.cue(show, 0.15, function()
		Sounds.play("herGust", { at = at, pitch = 1.1 })
	end)
	Blast.cue(show, warn, function()
		hitAt(at, 0.9, 1, "swish")
		Effects.rumble(0.5 * Blast.near(at), 0.9)
	end)
	Blast.surge(show, warn, 0.8, at, s.eye, s.reach * 1.7, 5, c.glow, c.main)
	Blast.surge(show, warn + 0.35, 0.7, at, s.eye, s.reach * 1.5, 3.4, WHITE, c.main)
	smoke(c, warn, 1.1, at, s.reach * 1.1, 3.6, 12, c.glow)
end

-- Rare. The floor goes white, and ice comes up through it in rings, each taller than the last.
SHOWS[3] = function(c)
	local show, at, warn, s = c.show, c.at, c.s.warn, c.s
	Blast.rune(show, 0, warn, at, s.reach * 1.1, 6, c.main, c.glow)
	Blast.motes(show, 0, warn, at + V(0, 3, 0), s.reach * 1.2, -1, 18, c.glow, 0.6)
	Blast.add(show, 0.1, 4, { { shape = "Rod", colour = Color3.fromRGB(214, 242, 255), plain = true } }, function(parts, k, t)
		local w = s.reach * 2 * smooth(t / (warn + 0.8))
		parts[1].Size = V(0.1, math.max(0.1, w), math.max(0.1, w))
		parts[1].CFrame = CF(at + V(0, 0.09, 0)) * A(0, 0, math.pi / 2)
		parts[1].Transparency = 0.35 + 0.65 * smooth((k - 0.7) / 0.3)
	end)
	breath(c, warn, 0.09, c.glow)
	local ends = warn + (s.rings - 1) * s.every + 1.15
	for ring, strike in c.plan.strikes do
		local n = Blast.count(4 + ring * 5)
		local list: { Spike } = {}
		for k = 1, n do
			local a = (k + ring * 0.5) / n * TAU
			local r = strike.reach - s.reach / s.rings * (0.3 + 0.3 * (k * 0.618 % 1))
			local p = Blast.round(at, a, r)
			table.insert(list, {
				at = V(p.X, Blast.ground(p.X, p.Z, at.Y), p.Z), angle = a, lean = 0.28 + 0.25 * (k * 0.37 % 1),
				wide = 2.2 + ring * 0.75, tall = (4.4 + ring * 3.4) * (0.72 + 0.5 * (k * 0.618 % 1)),
				comes = strike.lands + 0.05 * (k * 0.77 % 1), goes = ends + ring * 0.07,
			})
		end
		spikes(c, list, c.main, c.glow)
		Blast.cue(show, strike.lands, function()
			hitAt(at, 0.45 + ring * 0.2, 1.3 - ring * 0.13, if ring == 1 then "freeze" else "thaw")
			Effects.sparkle(at + V(0, 2, 0), c.glow, 16 + ring * 10, 24 + ring * 12, 0.8)
		end)
		Blast.surge(show, strike.lands, 0.45, at, strike.inner + 1, strike.reach + 5, 2.6 + ring, c.glow, WHITE)
	end
	Blast.star(show, warn, 0.3, at + V(0, 5, 0), 26, 10, c.glow)
	Blast.cue(show, ends, function()
		Sounds.play("crumble", { at = at, pitch = 1.5 })
		burstBits(at + V(0, 6, 0), { c.glow, WHITE, c.main }, 22, 34, 1.1)
	end)
	Blast.scar(show, warn, 3.4, at, s.reach * 0.9, c.glow, 8)
end

-- Epic. Three rows of crystals come marching out of the floor, and the last of each is as tall as the giant.
SHOWS[4] = function(c)
	local show, at, s = c.show, c.at, c.s
	Blast.rune(show, 0, s.warn + 0.4, at, 17, 8, c.main, c.glow, 1.3)
	Blast.motes(show, 0, s.warn, at + V(0, 5, 0), 22, -1, 20, c.glow, 0.7)
	breath(c, c.plan.strikes[2].lands, 0.1, c.glow)
	Blast.star(show, s.warn, 0.34, at + V(0, 5, 0), 34, 12, c.main, c.glow)
	for lane, strike in c.plan.strikes do
		local n = if Blast.few then 6 else 9
		local list: { Spike } = {}
		local last = at
		for k = 1, n do
			local far = k / n
			local p = Blast.round(at, strike.way, strike.inner + (strike.reach - strike.inner) * far)
			p = V(p.X, Blast.ground(p.X, p.Z, at.Y), p.Z)
			local big = k == n
			-- (One to this side, the next to that.)
			local side = if big then 0 else (if k % 2 == 0 then 1 else -1)
			local off = V(math.cos(strike.way), 0, -math.sin(strike.way)) * side * strike.wide * 0.34
			table.insert(list, {
				at = p + off, angle = strike.way + side * 0.9, lean = if big then 0.06 else 0.2 + 0.2 * (k * 0.618 % 1),
				wide = if big then 8.4 else 3.8 + far * 2, tall = if big then 27 else 7.5 + far * 9,
				comes = strike.lands + (strike.ends - strike.lands) * far, goes = strike.ends + 0.9 + far * 0.35,
			})
			last = p
		end
		spikes(c, list, c.main, c.glow)
		-- (What runs ahead of them.)
		Blast.add(show, strike.lands, strike.ends - strike.lands, { { shape = "Egg", colour = WHITE }, { shape = "Egg", colour = c.glow }, { shape = "Egg", colour = BLACK } }, function(parts, k)
			local p = Blast.round(at, strike.way, strike.inner + (strike.reach - strike.inner) * k)
			local cf = CF(p.X, Blast.ground(p.X, p.Z, at.Y) + 1.2, p.Z) * A(0, strike.way, 0)
			parts[1].Size, parts[1].CFrame = V(1.6, 1.6, 6), cf
			parts[2].Size, parts[2].CFrame = V(2.8, 2.4, 11), cf * CF(0, -0.3, -3.4)
			parts[3].Size, parts[3].CFrame = V(4, 1.2, 14), cf * CF(0, -0.8, -4)
		end)
		Blast.cue(show, strike.lands, function()
			hitAt(Blast.round(at, strike.way, 8), 0.7, 1.15 - lane * 0.06, "crumble")
			Effects.rumble(0.5 * Blast.near(at), 0.9)
		end)
		Blast.cue(show, strike.ends, function()
			hitAt(last, 0.8, 0.9, "landLight")
			burstBits(last + V(0, 3, 0), { c.main, c.glow, WHITE }, 10, 30, 1)
		end)
		Blast.star(show, strike.ends, 0.34, last + V(0, 6, 0), 26, 10, c.glow)
		Blast.surge(show, strike.ends, 0.6, last, 2, 13, 4.4, c.main, WHITE)
	end
end

-- Legendary. Wherever they're standing, the floor goes gold, and a second later there's fire as high as the trees. (Each
-- volley is one of these.)
SHOWS[5] = function(c)
	local show, s = c.show, c.s
	breath(c, s.warn, 0.07, c.glow)
	local orange = Color3.fromRGB(255, 104, 20)
	for k, strike in c.plan.strikes do
		local at = V(strike.at.X, Blast.ground(strike.at.X, strike.at.Z, strike.at.Y), strike.at.Z)
		local late = s.warn
		if k <= 3 or not Blast.few then
			Blast.rune(show, 0, late, at, s.reach * 1.8, 5, c.main, c.glow, 1.6)
		end
		Blast.pillar(show, late, 0.85, at, s.reach * 1.5, 58, c.glow, orange)
		-- (Tongues of it, going round and up.)
		local n = Blast.count(9)
		Blast.add(show, late, 1, Blast.many(n * 4, function(i)
			local one = (i - 1) // 2 % n
			return { shape = "Wedge", colour = if i > n * 2 then BLACK elseif one % 3 == 0 then c.glow elseif one % 3 == 1 then orange else c.main }
		end), function(parts, x, t)
			for i = 1, n do
				local up = (i / n + t * 1.5) % 1
				local a = i * 2.4 + t * 8
				local w = (1 - up * 0.7) * (1 - smooth((x - 0.5) / 0.5)) * math.min(1, t * 9)
				local p = Blast.round(at, a, s.reach * (0.95 - up * 0.3)) + V(0, up * 24 - 1, 0)
				local foot = Blast.foot(p, a + 1.2, 0.5)
				Blast.blade(parts[i * 2 - 1], parts[i * 2], foot, 3.4 * w + 0.05, 9 * w + 0.05, 0.5)
				Blast.blade(parts[n * 2 + i * 2 - 1], parts[n * 2 + i * 2], foot * CF(-0.7, -0.4 * w, 0), 4.5 * w + 0.05, 11 * w + 0.05, 0.2)
			end
		end)
		Blast.surge(show, late, 0.5, at, 2, s.reach * 2.2, 4.4, c.main, orange)
		Blast.motes(show, late + 0.25, 1.5, at, s.reach * 1.5, 9, 9, orange, 0.8)
		Blast.scar(show, late, 2.6, at, s.reach * 1.1, orange, 4)
		if k == 1 then
			Blast.lamp(show, late, 0.9, at + V(0, 8, 0), c.main, 44, 5)
		end
		Blast.cue(show, late, function()
			hitAt(at, if k == 1 then 0.9 else 0.3, 1.1 - k * 0.05, if k == 1 then "herRage" else nil)
		end)
	end
end

-- Mythic. Head down, a black sun in its teeth; and then it turns, and everything in front of it burns.
SHOWS[6] = function(c)
	local show, at, body = c.show, c.at, c.body
	local strike = c.plan.strikes[1]
	local hot = c.glow
	local function aim(t: number): number
		return strike.way + strike.over * math.clamp((t - strike.lands) / (strike.ends - strike.lands), 0, 1)
	end
	local function mouth(t: number): Vector3
		return Blast.round(at, aim(t), 4.5) + V(0, body.top * 0.36, 0)
	end
	Blast.rune(show, 0, strike.ends + 0.3, at, 19, 7, c.main, hot, 1.4)
	Blast.motes(show, 0, strike.lands, mouth(0), 26, -1, 26, hot, 0.9)
	-- What it's holding.
	Blast.add(show, 0.15, strike.ends - 0.15, { { shape = "Ball", colour = BLACK }, { shape = "Ball", colour = c.main }, { shape = "Ball", colour = WHITE } }, function(parts, _, t)
		local now = t + 0.15
		local grow = Blast.pop(t / (strike.lands - 0.3)) * (if now < strike.lands then 1 else 0.8) * (1 - smooth((now - strike.ends + 0.15) / 0.15))
		local w = math.max(0.05, 5.4 * grow * (1 + 0.06 * math.sin(t * 50)))
		local p = mouth(now)
		parts[1].Size, parts[1].CFrame = V(w, w, w), CF(p)
		Blast.behind(parts[2], parts[1], w * 0.14, w * 0.12)
		Blast.behind(parts[3], parts[1], w * 0.2, w * 0.34)
	end)
	breath(c, strike.lands, 0.13, hot)
	local life = strike.ends - strike.lands
	local far = strike.reach + 7
	-- The beam: white, orange, red, and black outside all of it.
	Blast.add(show, strike.lands, life + 0.22, {
		{ shape = "Rod", colour = WHITE }, { shape = "Rod", colour = hot }, { shape = "Rod", colour = c.main }, { shape = "Block", colour = BLACK },
		{ shape = "Ball", colour = WHITE }, { shape = "Ball", colour = hot },
	}, function(parts, _, t)
		local now = strike.lands + t
		local a = aim(now)
		local from = mouth(now)
		local foot = Blast.round(at, a, far)
		foot = V(foot.X, Blast.ground(foot.X, foot.Z, at.Y) + 1.4, foot.Z)
		local open = Blast.pop(t / 0.1) * (1 - smooth((t - life) / 0.22))
		local w = math.max(0.05, 6.4 * open * (1 + 0.08 * math.sin(t * 60)))
		local gap = foot - from
		local eye = Blast.eye - (from + gap * 0.4)
		local toward = eye - gap.Unit * eye:Dot(gap.Unit)
		toward = if toward.Magnitude > 0.1 then toward.Unit else V(0, 1, 0)
		for i, share in { 0.42, 0.74, 1 } do
			local push = toward * (1 - share) * w * 0.62
			Blast.beam(parts[i], from + push, foot + push, math.max(0.05, w * share))
			parts[i].Transparency = if i == 3 then 0.15 else 0
		end
		parts[4].Size = V(0.2, w * 1.3, gap.Magnitude)
		parts[4].CFrame = CFrame.lookAt(from + gap / 2 - toward * w * 0.4, foot - toward * w * 0.4, toward:Cross(gap.Unit))
		for i = 5, 6 do
			local b = w * (if i == 5 then 1.5 else 2.2) * (1 + 0.15 * math.sin(t * 70 + i))
			parts[i].Size = V(b, b, b)
			parts[i].CFrame = CF(foot)
			parts[i].Transparency = if i == 5 then 0 else 0.45
		end
	end)
	Blast.lamp(show, strike.lands, life + 0.3, function()
		return Blast.round(at, strike.way + strike.over * 0.5, 16) + V(0, 7, 0)
	end, hot, 54, 5)
	-- And it all goes up behind it: fire, one after another, along the way the beam has gone.
	local rows, around = 3, if Blast.few then 7 else 12
	local n, edge = rows * around, not Blast.few
	Blast.add(show, strike.lands, life + 1.3, Blast.many(n * (if edge then 4 else 2), function(k)
		local one = (k - 1) // 2 % n
		return { shape = "Wedge", colour = if k > n * 2 then BLACK elseif one % 4 == 0 then WHITE elseif one % 2 == 0 then hot else c.main }
	end), function(parts, _, t)
		for i = 1, n do
			local along, row = ((i - 1) % around + 0.5) / around, (i - 1) // around
			local x = (t - along * life - 0.05 - row * 0.03) / 1.05
			local a = strike.way + strike.over * along
			local p = Blast.round(at, a, strike.reach * (0.36 + row * 0.3))
			if x <= 0 or x >= 1 or Blast.blocks(p, 8) then
				for m = 1, 2 do
					Blast.hide(parts[i * 2 - 2 + m])
					if edge then
						Blast.hide(parts[n * 2 + i * 2 - 2 + m])
					end
				end
				continue
			end
			local w = Blast.pop(x * 6) * (1 - x) ^ 0.8
			local tall = (10 + row * 5) * (0.7 + 0.5 * (i * 0.618 % 1)) * (1 + 0.14 * math.sin(t * 30 + i * 2)) * w + 0.05
			local wide = (6 + row * 1.6) * math.min(1, w * 1.3) + 0.05
			-- (Blown over the way the beam went.)
			local foot = Blast.foot(V(p.X, Blast.ground(p.X, p.Z, at.Y) - 0.3, p.Z), a + math.sign(strike.over) * math.pi / 2, 0.3 + 0.16 * math.sin(t * 13 + i))
			Blast.blade(parts[i * 2 - 1], parts[i * 2], foot, wide, tall, 0.8)
			if edge then
				Blast.blade(parts[n * 2 + i * 2 - 1], parts[n * 2 + i * 2], foot * CF(-1, 0, 0), wide + 1.5 * w, tall + 2.2 * w, 0.3)
			end
		end
	end)
	-- (The floor stays black where it went.)
	local burns = Blast.count(18)
	Blast.add(show, strike.lands, life + 3, Blast.many(burns, function()
		return { shape = "Block", colour = BLACK, plain = true }
	end), function(parts, k, t)
		for i, p in parts do
			local along = (i - 0.5) / burns
			local a = strike.way + strike.over * along
			local mid = Blast.round(at, a, (strike.reach + strike.inner) / 2 + 2)
			p.Size = V(strike.reach * 0.5 * math.abs(strike.over) / burns * 1.15, 0.1, strike.reach - strike.inner)
			p.CFrame = CF(mid.X, at.Y + 0.1 + i % 2 * 0.02, mid.Z) * A(0, a, 0)
			p.Transparency = if t < along * life then 1 else 0.4 + 0.6 * smooth((k - 0.5) / 0.5)
		end
	end)
	Blast.motes(show, strike.ends - 0.3, 2, Blast.round(at, strike.way + strike.over / 2, 17), 20, 11, 20, hot, 0.9)
	Blast.cue(show, 0, function()
		Sounds.play("riseLong", { at = at, pitch = 0.8 })
	end)
	Blast.cue(show, strike.lands, function()
		hitAt(at, 1.2, 0.8, "herBeams")
		Sounds.play("herRage", { at = at, pitch = 0.8 })
		Effects.rumble(0.9 * Blast.near(at), life)
		if Blast.near(at) > 0.3 then
			Effects.impact(c.main)
		end
	end)
	Blast.cue(show, strike.ends, function()
		hitAt(Blast.round(at, aim(strike.ends), strike.reach), 0.8, 0.7, "crumble")
	end)
end

-- Celestial. The sky goes dark, and the stars come down out of it; the last one's the size of a house.
SHOWS[7] = function(c)
	local show, at = c.show, c.at
	local blue = Color3.fromRGB(64, 92, 255)
	Blast.rune(show, 0, c.plan.long, at, 20, 9, blue, WHITE, 0.8)
	-- (Up there already, twinkling.)
	local sky = Blast.count(22)
	Blast.add(show, 0, c.plan.long, Blast.many(sky * 2, function(k)
		return { shape = "Egg", colour = if k % 3 == 0 then c.glow else WHITE }
	end), function(parts, k, t)
		for i = 1, sky do
			local p = Blast.round(at, i * 2.39996, 14 + 44 * (i * 0.618 % 1)) + V(0, 30 + 26 * (i * 0.37 % 1), 0)
			local w = 2.6 * smooth(t * 3 - i / sky * 2) * (1 - smooth((k - 0.85) / 0.15)) * (0.6 + 0.4 * math.sin(t * 9 + i * 2))
			local face = Blast.facing(p)
			parts[i * 2 - 1].Size, parts[i * 2 - 1].CFrame = V(w * 0.28 + 0.02, w * 2 + 0.02, 0.1), face
			parts[i * 2].Size, parts[i * 2].CFrame = V(w * 2 + 0.02, w * 0.28 + 0.02, 0.1), face
		end
	end)
	for k, strike in c.plan.strikes do
		local big = strike.big
		local to = V(strike.at.X, Blast.ground(strike.at.X, strike.at.Z, at.Y), strike.at.Z)
		local size = if big then 12 else 4.2
		local fall = if big then 0.62 else 0.42
		local from = to + V(if k % 2 == 0 then 26 else -20, 62, -24)
		local way = (to - from).Unit
		-- The star: white, with a long blue tail, and black behind it.
		Blast.add(show, strike.lands - fall, fall, { { shape = "Ball", colour = WHITE }, { shape = "Egg", colour = blue }, { shape = "Egg", colour = c.glow }, { shape = "Egg", colour = BLACK } }, function(parts, x)
			local p = from:Lerp(to, x * x * 0.35 + x * 0.65)
			local tail = CFrame.lookAt(p, p + way)
			parts[1].Size, parts[1].CFrame = V(size, size, size), CF(p)
			parts[2].Size, parts[2].CFrame = V(size * 1.3, size * 1.3, size * 8), tail * CF(0, 0, size * 3.4)
			parts[3].Size, parts[3].CFrame = V(size * 0.7, size * 0.7, size * 5), tail * CF(0, 0, size * 2) + (Blast.eye - p).Unit * size * 0.5
			Blast.behind(parts[4], parts[2], size * 0.12, size * 0.5)
		end)
		if big then
			breath(c, strike.lands, 0.12, WHITE)
			Blast.star(show, strike.lands, 0.55, to + V(0, 8, 0), 70, 16, blue, c.glow)
			Blast.ball(show, strike.lands, 0.5, to, 44, c.glow)
			Blast.surge(show, strike.lands, 0.95, to, 4, 42, 10, blue, WHITE)
			Blast.pillar(show, strike.lands, 0.7, to, 8, 90, c.glow, blue)
			Blast.motes(show, strike.lands + 0.1, 2.2, to, 26, 15, 30, c.glow, 1)
			Blast.scar(show, strike.lands, 3.4, to, 16, c.glow, 9)
			Blast.lamp(show, strike.lands, 1, to + V(0, 8, 0), c.glow, 58, 6)
			Blast.cue(show, strike.lands - 0.62, function()
				Sounds.play("herDive", { at = to, pitch = 0.8 })
			end)
			Blast.cue(show, strike.lands, function()
				hitAt(to, 1.3, 0.62, "crash")
				Effects.rumble(0.8 * Blast.near(to), 0.8)
				if Blast.near(to) > 0.3 then
					Effects.impact(blue)
				end
				Effects.sparkle(to + V(0, 4, 0), c.glow, 50, 60, 1.1)
			end)
		else
			-- (Four points of light where it lands.)
			Blast.star(show, strike.lands, 0.36, to + V(0, 2.5, 0), 20, if Blast.few then 8 else 8, c.glow, blue)
			Blast.surge(show, strike.lands, 0.4, to, 1, 9, 2.6, blue, WHITE)
			Blast.cue(show, strike.lands, function()
				hitAt(to, 0.45, 1.3 + (k % 4) * 0.07, if k % 3 == 1 then "comet" else nil)
			end)
		end
	end
	Blast.cue(show, 0, function()
		Sounds.play("rise", { at = at, pitch = 0.8 })
	end)
end

-- Secret. A hole in the world. It takes hold of everybody; it shuts; and then it gives it all back at once.
SHOWS[8] = function(c)
	local show, at, s = c.show, c.at, c.s
	local middle = at + V(0, 10, 0)
	local pink = Color3.fromRGB(255, 92, 240)
	Blast.rune(show, 0, s.warn, at, s.reach * 2, 11, c.main, pink, 1.5)
	Blast.motes(show, 0.2, s.warn - 0.3, middle, s.pulls, -1, 40, pink, 0.9)
	local function size(t: number): number
		local pulse = 0
		for k = 0, 5 do
			local since = t - (s.from + k * s.every)
			pulse += if since > 0 and since < 0.5 and s.from + k * s.every < s.warn then math.sin(since / 0.5 * math.pi) * 0.24 else 0
		end
		-- (It opens; it swells at every pull; and at the end it's gone to nothing.)
		return 17 * Blast.pop((t - 0.25) / 0.5) * (1 + pulse) * (1 - smooth((t - s.warn + 0.3) / 0.18))
	end
	Blast.add(show, 0.25, s.warn - 0.25, { { shape = "Ball", colour = BLACK }, { shape = "Ball", colour = WHITE }, { shape = "Ball", colour = pink }, { shape = "Ball", colour = c.main } }, function(parts, _, t)
		local w = math.max(0.05, size(t + 0.25))
		parts[1].Size, parts[1].CFrame = V(w, w, w), CF(middle)
		Blast.behind(parts[2], parts[1], w * 0.035, w * 0.16)
		Blast.behind(parts[3], parts[1], w * 0.1, w * 0.36)
		Blast.behind(parts[4], parts[1], w * 0.22, w * 0.72)
		parts[4].Transparency = 0.45
	end)
	-- What's going round it, in a ring that leans this way and that.
	local n = Blast.count(40)
	Blast.add(show, 0.3, s.warn - 0.3, Blast.many(n, function(k)
		return { shape = "Block", colour = if k % 4 == 0 then WHITE elseif k % 4 == 1 then BLACK elseif k % 2 == 0 then pink else c.main }
	end), function(parts, _, t)
		local w = size(t + 0.3)
		for i, p in parts do
			local band = i % 2
			local r = w * (0.82 + band * 0.3)
			local a = i / n * TAU + t * (if band == 0 then 9 else 6)
			p.Size = V(TAU * r / n * 1.7 + 0.02, 0.16, w * 0.13 + 0.02)
			p.CFrame = CF(middle) * A(0.3 + 0.1 * math.sin(t * 2), 0, 0.22) * A(0, a, 0) * CF(0, 0, r)
		end
	end)
	-- The floor comes up and goes in.
	local stones = Blast.count(22)
	Blast.add(show, 0.5, s.warn - 0.6, Blast.many(stones, function(k)
		return { shape = "Block", colour = if k % 3 == 0 then BLACK elseif k % 3 == 1 then Color3.fromRGB(128, 110, 146) else c.main, plain = k % 3 ~= 2 }
	end), function(parts, _, t)
		for i, p in parts do
			local x = (t * 0.7 + i * 0.618) % 1
			local r = 30 * (1 - x) ^ 1.2
			local q = Blast.round(at, i * 2.4 + x * x * 4, r)
			local w = (1.1 + i % 3 * 0.7) * math.min(1, x * 6) * (1 - x * 0.7) * math.min(1, t * 3)
			p.Size = V(w * 1.3 + 0.02, w * 0.7 + 0.02, w + 0.02)
			p.CFrame = CF(q.X, at.Y + 0.5 + 9.5 * x ^ 2, q.Z) * A(t * 5 + i, t * 3, i)
		end
	end)
	-- Every pull: a ring, coming in.
	for k = 0, 5 do
		local when = s.from + k * s.every
		if when < s.warn - 0.1 then
			local bars = Blast.count(36)
			Blast.add(show, when - 0.12, 0.5, Blast.many(bars, function(i)
				return { shape = "Block", colour = if i % 2 == 0 then pink else BLACK }
			end), function(parts, x)
				local r = s.pulls * (1 - x) ^ 1.5 + 3
				for i, p in parts do
					local a = i / bars * TAU - x * 0.8
					local q = Blast.round(at, a, r)
					p.Size = V(TAU * r / bars, 0.3 + 1.8 * x, 0.6 + 1.4 * x)
					p.CFrame = CF(q.X, Blast.ground(q.X, q.Z, at.Y) + 0.3 + 3 * x * x, q.Z) * A(0, a, 0)
				end
			end)
			Blast.cue(show, when, function()
				Sounds.play("magnet", { at = at, pitch = 0.6 + k * 0.08 })
				Effects.shake(0.35 * Blast.near(at))
			end)
		end
	end
	breath(c, s.warn, 0.15, WHITE)
	Blast.cue(show, 0, function()
		Sounds.play("glitch", { at = at, pitch = 0.6 })
	end)
	Blast.cue(show, s.warn, function()
		hitAt(at, 1.4, 0.55, "herFall")
		Sounds.play("crash", { at = at, pitch = 0.7 })
		Effects.rumble(Blast.near(at), 0.9)
		if Blast.near(at) > 0.3 then
			Effects.impact(c.main)
		end
		burstBits(middle, { BLACK, c.main, pink, WHITE }, 30, 62, 1.6)
		Effects.sparkle(middle, pink, 60, 70, 1.2)
	end)
	Blast.star(show, s.warn, 0.6, middle, 92, 18, c.main, pink)
	Blast.ball(show, s.warn, 0.55, middle, 50, c.main)
	Blast.surge(show, s.warn, 1, at, 3, 50, 11, c.main, pink)
	Blast.surge(show, s.warn + 0.14, 0.9, at, 3, 34, 7, WHITE, pink)
	smoke(c, s.warn + 0.08, 1.3, at, 24, 6, 14, c.main)
	Blast.scar(show, s.warn, 4, at, 21, pink, 10)
	Blast.motes(show, s.warn + 0.2, 2.6, at, 30, 18, 30, pink, 1)
	Blast.lamp(show, s.warn, 1.1, middle, pink, 60, 6)
end

-- Ethereal. The sea comes in at one side of the arena and goes out at the other, with the giant riding on it.
local CREST = 15
SHOWS[9] = function(c)
	local show = c.show
	local strike = c.plan.strikes[1]
	local across = V(math.cos(strike.way), 0, -math.sin(strike.way))
	local long = V(math.sin(strike.way), 0, math.cos(strike.way))
	local deep = Color3.fromRGB(10, 92, 122)
	Blast.rune(show, 0, strike.lands, c.home + V(0, 0.1, 0), 20, 10, c.main, c.glow, 1.2)
	-- (Everything's drawn back to where it's coming from.)
	local n = Blast.count(30)
	Blast.add(show, 0, strike.lands, Blast.many(n, function(k)
		return { shape = "Egg", colour = if k % 3 == 0 then WHITE else c.glow }
	end), function(parts, k, t)
		for i, p in parts do
			local x = (t * 1.1 + i * 0.618) % 1
			local q = c.home + across * ((i / n - 0.5) * 120) - long * (x * 60 - 20)
			local w = math.min(1, x * 5) * (1 - x) * (1 - smooth((k - 0.85) / 0.15))
			p.Size = V(0.4 * w + 0.02, 0.4 * w + 0.02, 9 * w + 0.02)
			p.CFrame = CF(q.X, Blast.ground(q.X, q.Z, c.at.Y) + 1 + 5 * (i * 0.37 % 1), q.Z) * A(0, strike.way, 0)
		end
	end)
	local wide = if Blast.few then 10 else 6.5
	local stacks: { number } = {}
	for k = -12, 12 do
		-- (Whole pieces between one gap and the next, so the edges are where they're marked.)
		local open = strike.over - strike.wide * 2
		local each = math.max(1, math.floor(open / wide + 0.5))
		for i = 1, each do
			local side = strike.off + k * strike.over + strike.wide + (i - 0.5) * open / each
			if math.abs(side) < strike.reach * 0.75 then
				table.insert(stacks, side)
			end
		end
	end
	local open = strike.over - strike.wide * 2
	local piece = open / math.max(1, math.floor(open / wide + 0.5))
	local count = #stacks
	Blast.add(show, strike.lands - 0.35, strike.ends - strike.lands + 0.75, Blast.many(count * 5, function(k)
		local i, what = (k - 1) // 5, (k - 1) % 5
		return if what == 0 then { shape = "Block", colour = if i % 2 == 0 then c.main else deep } elseif what == 1 then { shape = "Egg", colour = c.glow } elseif what == 2 then { shape = "Ball", colour = WHITE } elseif what == 3 then { shape = "Block", colour = BLACK } else { shape = "Egg", colour = WHITE }
	end), function(parts, _, t)
		local now = strike.lands - 0.35 + t
		local run = (now - strike.lands) / (strike.ends - strike.lands)
		local along = strike.reach * math.clamp(run, 0, 1.06)
		local up = smooth(t / 0.35) * (1 - smooth((now - strike.ends) / 0.4))
		for i, side in stacks do
			local p = strike.at + across * side + long * along
			local j = (i - 1) * 5
			if math.abs(p.X) > 92 or math.abs(p.Z) > 92 or up < 0.02 then
				for m = 1, 5 do
					Blast.hide(parts[j + m])
				end
				continue
			end
			local tall = CREST * up * (0.9 + 0.14 * math.sin(i * 2.1 + now * 7))
			local y = Blast.ground(p.X, p.Z, strike.at.Y)
			local cf = CF(p.X, y, p.Z) * A(0, strike.way, 0)
			-- (The front of it leans out over whoever it's coming for.)
			parts[j + 1].Size = V(piece * 1.02, tall, 5)
			parts[j + 1].CFrame = cf * CF(0, tall * 0.46, -2.4) * A(0.3, 0, 0)
			parts[j + 2].Size = V(piece * 1.25, 4.4 * up + 0.02, 8.5)
			parts[j + 2].CFrame = cf * CF(0, tall * 0.95, 1) * A(0.5, 0, 0)
			local foam = (3.4 + 1.3 * math.sin(i * 1.7 + now * 12)) * up + 0.02
			parts[j + 3].Size = V(foam, foam, foam)
			parts[j + 3].CFrame = cf * CF(math.sin(i * 5) * piece * 0.2, tall * 0.98, 4.6)
			parts[j + 4].Size = V(piece * 1.06, tall + 2.6 * up, 1)
			parts[j + 4].CFrame = cf * CF(0, tall * 0.5, -5.6) * A(0.3, 0, 0)
			-- (And white water at its foot.)
			parts[j + 5].Size = V(piece * 1.3, 2.4 * up + 0.02, 5)
			parts[j + 5].CFrame = cf * CF(0, 0.6, 2.6 + math.sin(i * 3 + now * 15))
		end
	end)
	-- What it leaves: wet, and drops hanging in the air.
	for k = 1, if Blast.few then 2 else 4 do
		local p = strike.at + long * strike.reach * (k / 5)
		Blast.motes(show, strike.lands + (strike.ends - strike.lands) * k / 5, 1.5, V(p.X, c.at.Y, p.Z), 34, 13, 18, c.glow, 1.1)
	end
	breath(c, strike.lands, 0.1, c.glow)
	Blast.cue(show, 0, function()
		Sounds.play("riseLong", { pitch = 0.7 })
		Effects.rumble(0.35, strike.lands)
	end)
	Blast.cue(show, strike.lands, function()
		Sounds.play("herGust", { pitch = 0.6 })
		Sounds.play("landBoom", { pitch = 0.6 })
		Effects.rumble(0.8, strike.ends - strike.lands)
	end)
	-- (As it goes past whoever's watching.)
	local passes = Signature.when({ shape = "wave", at = strike.at, mark = 0, lands = strike.lands, ends = strike.ends, reach = strike.reach, inner = 0, wide = 0, way = strike.way, over = 1e6, off = 5e5, big = true }, Blast.eye)
	if passes then
		Blast.cue(show, passes, function()
			Effects.shake(1.3)
			Effects.punch(1)
			Effects.impact(c.main)
			Sounds.play("herFall", { pitch = 0.8 })
		end)
	end
end

-- Blessed. The sky opens, and a sun comes down.
SHOWS[10] = function(c)
	local show, at, s = c.show, c.at, c.s
	local gold, orange = GOLD, Color3.fromRGB(255, 112, 20)
	local warn = s.warn
	Blast.rune(show, 0, warn, at, s.reach * 1.9, 12, gold, c.glow, 1)
	Blast.rune(show, 0.2, warn - 0.2, at + V(0, 46, 0), 44, 12, gold, WHITE, -1)
	Blast.motes(show, 0.2, warn - 0.3, at + V(0, 8, 0), 44, -1, 34, c.glow, 1)
	-- The hole in the sky: a ring of light, and shafts of it coming through.
	local n = Blast.count(8)
	Blast.add(show, 0, warn + 0.5, Blast.many(n, function()
		return { shape = "Rod", colour = gold }
	end), function(parts, k, t)
		for i, p in parts do
			local a = i / n * TAU + t * 0.3
			local lit = smooth(t / 0.5 - i * 0.08) * (1 - smooth((k - 0.8) / 0.2))
			local top, foot = Blast.round(at, a, 9) + V(0, 70, 0), Blast.round(at, a, 24 + 5 * math.sin(i * 3))
			Blast.beam(p, top, foot, math.max(0.05, (1.4 + i % 3 * 0.8) * lit))
			p.Transparency = 0.7
		end
	end)
	local function sun(t: number): (Vector3, number)
		-- (From a long way off, over beyond them, so that it can be seen coming.)
		local x = math.clamp(t / warn, 0, 1)
		local left = 1 - x ^ 2.4
		return at + c.look * 74 * left + V(0, 8 + 42 * left, 0), 24 * Blast.pop(t / 0.6) * (0.9 + 0.1 * x)
	end
	local rays = Blast.count(14)
	Blast.add(show, 0.1, warn - 0.1, Blast.many(rays * 4 + 5, function(k)
		return if k <= rays * 2 then { shape = "Wedge", colour = if math.ceil(k / 2) % 2 == 0 then orange else gold } elseif k <= rays * 4 then { shape = "Wedge", colour = BLACK } elseif k == rays * 4 + 1 then { shape = "Ball", colour = WHITE } elseif k == rays * 4 + 2 then { shape = "Ball", colour = c.glow } elseif k == rays * 4 + 3 then { shape = "Ball", colour = gold } elseif k == rays * 4 + 4 then { shape = "Ball", colour = orange } else { shape = "Ball", colour = BLACK }
	end), function(parts, _, t)
		local p, w = sun(t + 0.1)
		local face = Blast.facing(p)
		for i = 1, rays do
			local long = w * (if i % 2 == 0 then 0.42 else 0.72) * (1 + 0.16 * math.sin(t * 14 + i * 2.2))
			local cf = face * A(0, 0, i / rays * TAU + t * 0.8) * CF(0, w * 0.46, w * 0.3) * A(0, math.pi / 2, 0)
			Blast.blade(parts[i * 2 - 1], parts[i * 2], cf, w * 0.3, long, 0.3)
			Blast.blade(parts[rays * 2 + i * 2 - 1], parts[rays * 2 + i * 2], cf * CF(-0.8, 0, 0), w * 0.4, long * 1.14, 0.2)
		end
		-- (One ball in front of another, each a little smaller and a little nearer: white-hot in the middle.)
		local b = rays * 4
		for i, share in { 0.66, 0.84, 1, 1.1, 1.18 } do
			local d = w * share
			parts[b + i].Size = V(d, d, d)
			parts[b + i].CFrame = face * CF(0, 0, -(1.18 - share) * w * 0.62)
		end
	end)
	Blast.lamp(show, 0.2, warn - 0.2, function()
		return at + V(0, 16, 0)
	end, gold, 60, 3)
	breath(c, warn, 0.16, WHITE)
	Blast.cue(show, 0, function()
		Sounds.play("bloomWake", { at = at, pitch = 0.9 })
		Sounds.play("riseLong", { pitch = 0.75 })
	end)
	Blast.cue(show, warn - 0.5, function()
		Sounds.play("herDive", { at = at, pitch = 0.6 })
	end)
	Blast.cue(show, warn, function()
		hitAt(at, 1.4, 0.5, "herFall")
		Sounds.play("crash", { at = at, pitch = 0.6 })
		Sounds.play("bloomLit", { at = at, pitch = 0.8 })
		Effects.rumble(1.1 * Blast.near(at), 1.3)
		Effects.impact(gold)
		burstBits(at + V(0, 3, 0), { gold, WHITE, orange, BLACK }, 34, 70, 1.7)
		Effects.sparkle(at + V(0, 6, 0), c.glow, 80, 90, 1.4)
	end)
	Blast.star(show, warn, 0.75, at + V(0, 15, 0), 120, 20, gold, orange)
	Blast.ball(show, warn, 0.5, at, 46, gold, 0.3)
	Blast.pillar(show, warn, 1.5, at, 14, 130, gold, orange)
	Blast.surge(show, warn, 1.2, at, 6, 74, 15, gold, WHITE)
	Blast.surge(show, warn + 0.2, 1.1, at, 6, 50, 9, orange, gold)
	smoke(c, warn + 0.1, 1.5, at, 34, 8, 16, c.glow)
	Blast.scar(show, warn, 5, at, 30, gold, 12)
	Blast.lamp(show, warn, 1.6, at + V(0, 14, 0), gold, 60, 8)
	-- The rays: a row of spikes of light down each of them, like the points of a crown.
	local late = warn + s.late
	local crown: { Spike } = {}
	for _, strike in c.plan.strikes do
		if strike.shape == "lane" then
			local each = if Blast.few then 4 else 6
			for k = 1, each do
				local p = Blast.round(at, strike.way, strike.inner + (strike.reach - strike.inner) * (k - 0.5) / each)
				table.insert(crown, {
					at = V(p.X, Blast.ground(p.X, p.Z, at.Y), p.Z), angle = strike.way, lean = 0.34, wide = strike.wide * 2.1, tall = 20 - k * 1.7,
					comes = late + k * 0.022, goes = late + 0.3 + k * 0.03,
				})
			end
		end
	end
	spikes(c, crown, gold, orange)
	Blast.cue(show, late, function()
		Sounds.play("herBeams", { at = at, pitch = 0.9 })
		Effects.shake(0.8 * Blast.near(at))
	end)
	-- And gold comes down over everybody, for a long while after.
	for k = 0, 2 do
		Blast.add(show, warn + 0.25 + k * 0.28, 1.1, Blast.many(Blast.count(30), function(i)
			return { shape = "Block", colour = if i % 3 == 0 then WHITE else gold }
		end), function(parts, x)
			local r = 12 + 34 * Effects.out(x) - k * 3
			for i, p in parts do
				local a = i / #parts * TAU + x
				p.Size = V(TAU * r / #parts * 1.04, 0.9 * (1 - x) + 0.02, 1.5 * (1 - x) + 0.02)
				p.CFrame = CF(at + V(0, 9 + k * 13 + 12 * x, 0)) * A(0, a, 0) * CF(0, 0, r)
			end
		end)
	end
	Blast.motes(show, warn + 0.3, 3.6, at, 46, 24, 46, gold, 1.3)
end

-- Of all of them, how dark the sky goes, and what colour. (Nothing, for the first few.)
local DARK = { 0, 0.12, 0.25, 0.35, 0.3, 0.6, 0.8, 0.9, 0.6, 0.75 }

-- The giant itself ------------------------------------------------------------------------------------------------

-- Where it is and how it's leaning, `t` seconds in, and how lively its legs are. Nil: it's its own again.
type Pose = (c: Cast, t: number, home: Vector3, top: number) -> (Vector3, number, number, number)
local function rise(t: number, from: number, to: number): number
	return smooth((t - from) / (to - from))
end
-- Over to where it's going to stand, in one bound.
local function hop(c: Cast, t: number, home: Vector3): Vector3
	local x = rise(t, 0.05, 0.6)
	return home:Lerp(c.stand, x) + V(0, math.sin(x * math.pi) * 12, 0)
end
-- (Each gives: where it is, which way it faces, how far back it leans, and how fast its legs go.)
local POSES: { Pose } = {
	function(c, t, home, top)
		local w = c.s.warn
		local x = rise(t, 0.12, w)
		local fly = math.sin(math.clamp((t - 0.12) / (w - 0.12), 0, 1) ^ 0.8 * math.pi)
		local after = math.max(0, t - w)
		local bounce = math.abs(math.sin(after * 8.5)) * 4 * math.exp(-after * 4.5)
		local down = if t >= w then math.exp(-after * 3) else 0
		return home:Lerp(c.at, x) + V(0, fly * 30 - down * top * 0.16 + bounce, 0), c.face, fly * 0.55 - down * 0.5, 1
	end,
	function(c, t, home)
		local x, done = rise(t, 0.1, 0.5), rise(t, c.s.warn + 0.9, c.s.warn + 1.4)
		local spin = math.max(0, t - 0.3)
		return home:Lerp(c.at, x) + V(0, 3.4 * x * (1 - done), 0), c.face + (spin * spin * 9 + spin * 3) * (1 - done) + done * TAU * 3, 0, 1
	end,
	function(c, t, home, top)
		local w = c.s.warn
		local up = rise(t, 0.2, w - 0.2) * (1 - rise(t, w - 0.08, w))
		local beat = 0
		for k = 1, 2 do
			local since = (t - w - k * c.s.every + 0.2) / 0.2
			beat += if since > 0 and since < 1 then math.sin(since * math.pi) else 0
		end
		return home:Lerp(c.at, rise(t, 0, 0.45)) + V(0, up * top * 0.18 + beat * 3, 0), c.face, up * 0.62 + beat * 0.12, 0.3
	end,
	function(c, t, home, top)
		local w = c.s.warn
		local up = rise(t, 0.3, w - 0.2) * (1 - rise(t, w - 0.07, w + 0.02))
		local after = if t > w then math.exp(-(t - w) * 2.5) else 0
		return home:Lerp(c.at, rise(t, 0, 0.45)) + V(0, up * top * 0.3, 0), c.face, up * 0.7 - after * 0.3, 0.3
	end,
	function(c, t, home, top)
		local w = c.s.warn
		local up = rise(t, 0.1, w - 0.3) * (1 - rise(t, w - 0.1, w))
		return home + V(0, up * top * 0.14, 0), c.face, up * 0.5 - (if t > w then 0.16 * math.exp(-(t - w) * 5) else 0), 0.3
	end,
	function(c, t, home)
		local s = c.plan.strikes[1]
		local way = s.way + s.over * math.clamp((t - s.lands) / (s.ends - s.lands), 0, 1)
		local low = rise(t, 0.1, 0.7) * (1 - rise(t, s.ends, s.ends + 0.4))
		local shiver = if t < s.lands then rise(t, 0.3, 1) * math.sin(t * 60) * 0.18 else 0
		return home:Lerp(c.at, rise(t, 0, 0.45)) + V(shiver, -low * 0.6, 0), way + math.pi, -low * 0.2, 0.15
	end,
	function(c, t, home)
		local ends = c.plan.long
		local up = rise(t, 0, 0.7) * (1 - rise(t, ends - 0.14, ends))
		return hop(c, t, home) + V(0, up * (6 + math.sin(t * 2.4)), 0), c.face + math.pi + math.sin(t * 1.3) * 0.4, 0.35 * up, 0.5
	end,
	function(c, t, home, top)
		local w = c.s.warn
		local up = rise(t, 0, 0.6) * (1 - rise(t, w - 0.1, w + 0.2))
		return hop(c, t, home) + V(0, up * 3, 0), c.face + math.pi, up * (0.45 + 0.05 * math.sin(t * 24)) - (if t > w then 0.3 * math.exp(-(t - w) * 3) else 0), 0.3
	end,
	function(c, t, home, top)
		local s = c.plan.strikes[1]
		local way = V(math.sin(s.way), 0, math.cos(s.way))
		-- (Up, and wait for it; and then away on the top of it as it comes by, as far as the arena goes.)
		local comes = s.lands + (home - s.at):Dot(way) / s.reach * (s.ends - s.lands)
		local speed = s.reach / (s.ends - s.lands)
		local on = math.max(0, t - comes)
		local at = home + way * on * speed
		local past = math.max(math.abs(at.X), math.abs(at.Z)) - 76
		if past > 0 and on > 0 then
			at -= way * past
		end
		local up = rise(t, comes - 0.45, comes) * (1 - rise(t, s.ends - 0.2, s.ends + 0.25))
		return V(at.X, Blast.ground(at.X, at.Z, home.Y) + up * (CREST - 1 + math.sin(t * 9) * 0.8), at.Z), s.way + math.pi, rise(t, 0, 0.5) * 0.3 - up * 0.22, 0.4
	end,
	function(c, t, home)
		local w = c.s.warn
		local up = rise(t, 0, 1.1) * (1 - rise(t, w + 0.4, w + 0.9))
		return hop(c, t, home) + V(0, up * (5 + 0.8 * math.sin(t * 2.6)), 0), c.face + math.pi + 0.3 * math.sin(t), 0.5 * up, 0.25
	end,
}
-- How long after the last of it lands it stays that way.
local REST = { 0.75, 1.45, 0.3, 0.35, 0.12, 0.45, 0.35, 0.5, 0.3, 0.95 }

function SignatureView.pose(c: Cast, now: number, top: number): (CFrame?, number)
	local t = now - c.show.began
	if t >= c.over then
		return nil, 0
	end
	local at, face, lean, joy = POSES[c.rank](c, t, c.home, top)
	return CF(at) * A(0, face, 0) * A(lean, 0, 0), joy
end

-- It begins. `home`: where the giant's standing.
function SignatureView.begin(rank: number, at: Vector3, look: Vector3, seed: number, points: { Vector3 }?, home: Vector3, body: Body, now: number): Cast
	local kind = Palette.Rarity[Signature.KINDS[rank]]
	-- (A Blessed one's own colour is nearly white, and a mark on the floor can't be.)
	local main = if rank == 10 then GOLD else kind.main
	local plan = Signature.plan(rank, at, look, seed, points)
	local far = at + look * 9 + V(look.Z, 0, -look.X) * (if (home - at):Dot(V(look.Z, 0, -look.X)) < 0 then -17 else 17)
	far = V(math.clamp(far.X, -78, 78), home.Y, math.clamp(far.Z, -78, 78))
	local c: Cast = {
		stand = V(far.X, Blast.ground(far.X, far.Z, home.Y), far.Z),
		show = Blast.show(now), rank = rank, s = Config.Unleash.signs[rank], plan = plan,
		at = at, look = look, face = math.atan2(-look.X, -look.Z), points = points or {},
		body = body, main = main, glow = kind.glow, home = home, over = plan.long + REST[rank],
	}
	Blast.crowded = #casts > 0
	for _, strike in plan.strikes do
		mark(c, strike, if strike.reach > 15 then 1.4 else 1)
	end
	SHOWS[rank](c)
	Blast.crowded = false
	table.insert(casts, c)
	return c
end

-- Whoever's giant it was has gone, or the round has.
function SignatureView.stop(c: Cast)
	Blast.over(c.show)
	local k = table.find(casts, c)
	if k then
		table.remove(casts, k)
	end
end

function SignatureView.step(now: number, dt: number, eye: Vector3?, own: Vector3?)
	Blast.step(now, dt, eye, own)
	local much, colour = 0, WHITE
	for i = #casts, 1, -1 do
		local c = casts[i]
		local t = now - c.show.began
		if t > c.plan.long + 1.2 and t > c.over then
			table.remove(casts, i)
			continue
		end
		-- (The sky goes dark as it gathers, and comes back as it lands.)
		local lit = smooth(t / 0.5) * (1 - smooth((t - c.plan.long) / 1.1)) * DARK[c.rank]
		-- (Somebody else's, over the other side, is theirs to worry about.)
		lit *= if c.s.hitsAll then 1 else math.clamp(1.6 - (Blast.eye - c.at).Magnitude / 80, 0, 1)
		if lit > much then
			much, colour = lit, c.main
		end
	end
	Effects.tint(much, colour)
end

function SignatureView.clear()
	Blast.clear()
	table.clear(casts)
	Effects.tint(0)
end

return SignatureView
