--!strict
-- What the finer cocoons do of their own as they're broken open, on top of what all of them do
-- (Controllers/Reveal): out on the grass, over your own base, on your screen only.
--   Legendary  every crack a note higher, and then it rains gold petals
--   Mythic     the ground splits as the shell does, with fire under it
--   Celestial  the stars come out one by one, and the moon comes up behind the house
--   Secret     the dark swallows the house; the locks fall off it; and two eyes open, over the roof
--   Ethereal   the grass goes under still water; the shell lets go in drops that hang there; something goes by
--              underneath; and then everything falls at once
--   Blessed    night, and the sun a third of the way up with every crack
-- Everything here is worked out from how long it's been going, so a press can skip to any of it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local CocoonView = require(script.Parent.CocoonView)
local Mood = require(script.Parent.Mood)
local PetView = require(script.Parent.PetView)
local Rig = require(script.Parent.Rig)
local Shell = require(script.Parent.Shell)

local Films = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local AWAY = CF(0, -440, 0)

-- Something small in the air: where it starts, how fast it falls (or rises), when.
type Mote = { p: BasePart, at: Vector3, fall: number, sway: number, seed: number, born: number, life: number, size: Vector3 }

export type Set = {
	at: CFrame, -- on the ground under it, facing whoever's looking: the house is behind
	home: Folder,
	cocoon: CocoonView.View,
	shell: Shell.Shell,
	pet: PetView.View,
	size: number, -- how many times its own size the cocoon is just now
	glow: Color3,
	motes: { Mote },
	things: { [string]: any }, -- whatever else this one made
}
export type Film = {
	night: Mood.Light, -- the evening it opens in
	flash: number, -- how bright it is as it opens, 0 to 1
	look: number, -- how long whatever's in there looks at you before it does
	gaze: number?, -- ...and from how high up, if it isn't out of the shell
	tone: Color3?, -- what colour the sky goes once it's out, if not the pet's own light
	own: boolean?, -- it comes apart in a way of its own, with no cracks in it
	come: "up" | "down" | "water" | "dark", -- how the pet gets there
	build: (s: Set) -> (),
	crack: (s: Set, k: number, of: number) -> (),
	-- `t` since it began, `since` the last crack, `cracks` so far. Hands back how far it's moved the cocoon.
	move: (s: Set, t: number, now: number, cracks: number, since: number) -> CFrame,
	stare: ((s: Set, t: number, now: number) -> ())?, -- while it looks at you
	open: (s: Set) -> (), -- the moment it opens
	after: (s: Set, t: number, now: number) -> (), -- `t` since then
}

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
local function part(t: number, from: number, to: number): number
	return ease((t - from) / (to - from))
end

-- The evening every one of them opens in; and a sky with a colour in it, for once it's out.
Films.EVENING = { time = 18.7, bright = 1.2, ambient = rgb(70, 66, 112), outdoor = rgb(80, 76, 130), top = rgb(176, 170, 255), exposure = 0.02, air = 0.3, haze = 1.5, airColour = rgb(92, 84, 158), airFade = rgb(44, 38, 92), tint = rgb(246, 244, 255), contrast = 0.15, bloom = 0.5 } :: Mood.Light
local DAWN = rgb(255, 186, 160) -- (for one whose own colour is hardly a colour)
function Films.sky(night: Mood.Light, light: Color3): Mood.Light
	local _, much = light:ToHSV()
	local colour = DAWN:Lerp(light, math.clamp((much - 0.1) * 5, 0, 1))
	local new = table.clone(night)
	new.bright += 1.1
	new.ambient, new.outdoor = night.ambient:Lerp(colour, 0.34), night.outdoor:Lerp(colour, 0.38)
	new.top = night.top:Lerp(colour, 0.6)
	new.airColour, new.airFade = night.airColour:Lerp(colour, 0.86), night.airFade:Lerp(colour, 0.5)
	new.haze, new.air, new.exposure = 2, 0.34, 0.18
	return new
end
local function night(over: { [string]: any }): Mood.Light
	local new: any = table.clone(Films.EVENING)
	for name, x in over do
		new[name] = x
	end
	return new
end

-- Small things in the air, `count` of them (a third of that for whoever has asked for calm).
local function motes(s: Set, name: string, count: number, about: { size: Vector3, colours: { Color3 }, look: Kit.Look, wide: number, from: number, to: number, fall: number, sway: number, born: number, over: number, life: number })
	for k = 1, if Effects.calm then math.ceil(count / 3) else count do
		local size = about.size * (0.75 + 0.5 * math.random())
		local round, far = k * 2.4, about.wide * (0.3 + 0.7 * math.random())
		local p = Kit.egg(s.home, name, size, AWAY, about.colours[(k - 1) % #about.colours + 1], about.look)
		table.insert(s.motes, {
			p = p :: BasePart,
			at = V(math.cos(round) * far, about.from + (about.to - about.from) * math.random(), math.sin(round) * far),
			fall = about.fall * (0.8 + 0.4 * math.random()),
			sway = about.sway,
			seed = k * 1.7,
			born = about.born + about.over * k / count,
			life = about.life,
			size = size,
		})
	end
end
local function drift(s: Set, t: number)
	for _, m in s.motes do
		local x = t - m.born
		if x < 0 or x > m.life then
			m.p.CFrame = AWAY
			continue
		end
		local high = m.at.Y - m.fall * x
		if m.fall > 0 then
			high = math.max(high, 0.2) -- (it lies where it lands)
		end
		local loose = if m.fall > 0 and high <= 0.2 then 0 else 1
		local at = V(m.at.X + math.sin(x * 1.5 + m.seed) * m.sway, high, m.at.Z + math.cos(x * 1.2 + m.seed) * m.sway)
		m.p.CFrame = s.at * CF(at) * A(loose * math.sin(x * 1.9 + m.seed) * 0.9 + (1 - loose) * math.pi / 2, m.seed + x * 0.6 * loose, loose * math.cos(x * 1.4 + m.seed) * 0.7)
		m.p.Size = m.size * math.max(0.03, math.min(1, x * 4, (m.life - x) * 2))
	end
end

local NOTES = { 1, 1.122, 1.26, 1.498, 1.682, 2, 2.245, 2.52 } -- a scale with no wrong notes in it
local function note(k: number, volume: number)
	Sounds.play("ding", { pitch = 0.7 * NOTES[(k - 1) % #NOTES + 1], volume = volume })
end
-- A disc in the sky a long way behind the house, and a softer one or two round it.
local function disc(s: Set, name: string, across: { { number } }, inside: Color3, outside: Color3): { BasePart }
	local list = {}
	for k, x in across do
		table.insert(list, Kit.cylinder(s.home, name, x[1], 0.2, AWAY, if k == 1 then inside else outside, { material = Enum.Material.Neon, shadow = false, fade = x[2] }) :: BasePart)
	end
	return list
end
local function hang(s: Set, list: { BasePart }, high: number)
	for k, p in list do
		p.CFrame = s.at * CF(0, high, 170 + k) * A(0, math.pi / 2, 0)
	end
end

local function nothing() end
local function still(): CFrame
	return CFrame.identity
end

-- What most of them do: only what all of them do.
Films.plain = {
	night = Films.EVENING, flash = 0.75, look = 1.05, come = "up",
	build = nothing, crack = nothing, move = still, open = nothing, after = nothing,
} :: Film
Films.list = {} :: { [string]: Film }

-- Gold ------------------------------------------------------------------------------------------------------
Films.list.Legendary = {
	night = night({ ambient = rgb(92, 72, 92), outdoor = rgb(104, 82, 104), top = rgb(255, 214, 150), airColour = rgb(150, 104, 120), airFade = rgb(78, 44, 78) }),
	flash = 0.85, look = 1.1, come = "up",
	build = function(s)
		motes(s, "Petal", 40, { size = V(1.1, 1.7, 0.2), colours = { Palette.Gold, rgb(255, 226, 150), s.glow }, look = { shine = 0.15, shadow = false }, wide = 26, from = 24, to = 44, fall = 7.5, sway = 1.6, born = 0.15, over = 1.6, life = 7 })
	end,
	crack = function(s, k, of)
		note(k * 2 - 1, 0.5)
		note(k * 2 + 1, 0.4)
		Effects.ring((s.at * CF(0, 0.3, 0)).Position, Palette.Gold, 14 + k / of * 22, 0.7)
	end,
	move = still,
	open = function(s)
		Effects.column((s.at * CF(0, 0, 26)).Position, s.glow, 1.6)
		for k = 0, 2 do
			Effects.hoop((s.at * CF(0, 0.5 + k * 9, 0)).Position, if k == 1 then s.glow else Palette.Gold, 46 + k * 8, 0.9 + k * 0.25)
		end
	end,
	after = function(s, t)
		drift(s, t)
	end,
}

-- Fire ------------------------------------------------------------------------------------------------------
local HOT, HOTTER = rgb(255, 92, 34), rgb(255, 190, 90)
Films.list.Mythic = {
	night = night({ bright = 1, ambient = rgb(86, 48, 62), outdoor = rgb(96, 54, 66), top = rgb(255, 150, 110), airColour = rgb(140, 48, 44), airFade = rgb(54, 16, 30), bloom = 0.55 }),
	flash = 0.8, look = 1.15, come = "up",
	build = function(s)
		motes(s, "Ember", 44, { size = V(0.55, 0.55, 0.55), colours = { rgb(255, 140, 54), rgb(255, 84, 44), rgb(255, 206, 110) }, look = LIT, wide = 17, from = 0, to = 2, fall = -8.5, sway = 1.4, born = 0.5, over = 6, life = 3 })
		-- (Where the ground's going to split: out from under it, crooked, a third of them with each crack.)
		local splits = {}
		for k = 1, 12 do
			local a = k * 2.39996
			local from = V(math.cos(a) * 3, 0, math.sin(a) * 3)
			for n = 1, 3 do
				a += (k * 0.618 % 1 - 0.5) * (if n % 2 == 0 then 1.4 else -1.1)
				local to = from + V(math.cos(a), 0, math.sin(a)) * (3.6 + (k * 0.38 % 1) * 3)
				local mid, long = (from + to) / 2, (to - from).Magnitude
				local wide = (1.15 - n * 0.28) * (0.7 + (k * 0.77 % 1) * 0.5)
				for layer, colour in { rgb(20, 8, 12), if n == 1 then HOTTER else HOT } do
					local p = Kit.block(s.home, "Split", V(wide * (if layer == 1 then 1.7 else 0.8), 0.06, long * 1.08), s.at * CFrame.lookAt(mid + V(0, 0.14 + layer * 0.03, 0), to + V(0, 0.14 + layer * 0.03, 0)), colour, { material = if layer == 1 then nil else Enum.Material.Neon, shadow = false, fade = 1 })
					table.insert(splits, { p = p, set = (k - 1) % 3 + 1, late = n * 0.05, layer = layer })
				end
				from = to
			end
		end
		s.things.splits = splits
	end,
	crack = function(s, k)
		Sounds.play("crumble", { pitch = 1 + k * 0.06, volume = 0.5 })
		Effects.dust((s.at * CF(0, 0, 0)).Position, 16)
	end,
	move = function(s, t, now, cracks, since)
		for _, x in s.things.splits do
			local on = x.set < cracks or (x.set == cracks and since > x.late)
			x.p.Transparency = if on then 0 else 1
			if on and x.layer == 2 then
				x.p.Color = HOT:Lerp(HOTTER, 0.5 + 0.5 * math.sin(now * 5 + x.set * 2))
			end
		end
		drift(s, t)
		s.things.t = t
		return CF(math.sin(now * 41) * 0.05 * cracks, 0, 0)
	end,
	open = function(s)
		Sounds.play("landBoom", { volume = 0.8 })
		local foot = (s.at * CF(0, 0.4, 0)).Position
		Effects.hoop(foot, HOT, 100, 1.1)
		Effects.hoop(foot, HOTTER, 66, 0.85)
		Effects.ring(foot, HOT, 44, 0.6)
	end,
	after = function(s, t, now)
		drift(s, (s.things.t or 0) + t)
		for _, x in s.things.splits do
			x.p.Transparency = math.clamp((t - 1.6) / 1.2, 0, 1)
			if x.layer == 2 and t < 1.6 then
				x.p.Color = HOT:Lerp(HOTTER, 0.5 + 0.5 * math.sin(now * 5 + x.set * 2))
			end
		end
	end,
}

-- The stars -------------------------------------------------------------------------------------------------
local function moonAt(s: Set, high: number)
	hang(s, s.things.moon, high)
	for _, x in s.things.seas do
		x.p.CFrame = s.at * CF(x.x, high + x.y, 170.4) * A(0, math.pi / 2, 0)
	end
end
Films.list.Celestial = {
	night = night({ time = 0.4, bright = 1.3, ambient = rgb(66, 74, 134), outdoor = rgb(78, 86, 156), top = rgb(196, 208, 255), exposure = 0.08, airColour = rgb(62, 74, 150), airFade = rgb(24, 28, 78), haze = 0.9 }),
	flash = 0.7, look = 1.15, come = "down", tone = rgb(104, 122, 255),
	build = function(s)
		local stars = {}
		for k = 1, if Effects.calm then 14 else 34 do
			local a, far = (k * 0.618 % 1 - 0.5) * 2.6, 26 + (k * 0.755 % 1) * 30
			local size = if k % 4 == 0 then 1.5 else 0.8
			-- (Four points: two thin lights across each other.)
			local at = s.at * CF(math.sin(a) * far, 15 + (k * 0.381 % 1) * 34, math.cos(a) * far * 0.8 - 8)
			for n = 0, 1 do
				table.insert(stars, { k = k, at = at, turn = n * math.pi / 2, size = size, p = Kit.egg(s.home, "Star", V(size * 0.3, size * 2.4, size * 0.3), AWAY, if k % 3 == 0 then s.glow else Palette.White, LIT) })
			end
		end
		s.things.stars = stars
		s.things.moon = disc(s, "Moon", { { 184, 0 }, { 208, 0.76 }, { 256, 0.88 } }, rgb(236, 240, 255), rgb(130, 154, 255))
		-- (Two or three seas on the face of it.)
		local seas = {}
		for k, x in { { -38, 24, 48 }, { 42, 44, 32 }, { 20, -32, 58 }, { -46, -36, 22 }, { -6, 62, 20 }, { 66, -8, 18 } } do
			table.insert(seas, { x = x[1], y = x[2], p = Kit.cylinder(s.home, "Sea", x[3], 0.2, AWAY, rgb(206, 216, 244), { material = Enum.Material.Neon, shadow = false }) })
		end
		s.things.seas = seas
		s.things.up = 0
	end,
	crack = function(_s, k)
		note(5 + k, 0.45)
		Sounds.play("bloomWake", { volume = 0.5, pitch = 0.9 + k * 0.1 })
	end,
	move = function(s, t, now, cracks, since)
		-- (The moon a third of the way up at a time; and the cocoon lifts, as if it weighed nothing.)
		s.things.up = math.max(0, cracks - 1 + part(since, 0, 0.8)) / 3
		moonAt(s, -50 + s.things.up * 180)
		for _, x in s.things.stars do
			local on = math.clamp((t - 0.4 - x.k * 0.07) * 5, 0, 1)
			local wink = (0.8 + 0.2 * math.sin(now * 3 + x.k)) * on
			x.p.Size = V(x.size * 0.3, x.size * 2.4, x.size * 0.3) * math.max(0.03, wink)
			x.p.CFrame = x.at * A(0, 0, x.turn)
		end
		return CF(0, s.things.up * 3.4, 0) * A(math.sin(now * 1.4) * 0.05, math.sin(now * 0.8) * 0.16, 0)
	end,
	open = function(s)
		Effects.dome((s.at * CF(0, 12, 0)).Position, s.glow, 60, 0.8)
	end,
	after = function(s, t)
		moonAt(s, 130)
		for _, x in s.things.stars do
			-- (One after another, slantwise, and out before they land.)
			local down = math.max(0, t - 0.1 - x.k * 0.05)
			local gone = math.clamp(down / 1, 0, 1)
			x.p.CFrame = if gone < 1 then x.at * CF(-9 * down * down, -26 * down * down, 0) * A(0, 0, x.turn) else AWAY
			x.p.Size = V(x.size * 0.3, x.size * (2.4 + gone * 5), x.size * 0.3) * math.max(0.03, 1 - gone * gone)
		end
	end,
}
-- A lock in the dark ----------------------------------------------------------------------------------------
local BLACK = rgb(3, 2, 7)
-- Falling, and one small bounce: how far down it is after `t`, and how much of the way over.
local function tumble(t: number, far: number): (number, number)
	local down = math.sqrt(far / 60)
	if t < down then
		return 60 * t * t, t / down
	end
	local hop = (t - down) / 0.22
	return far - (if hop < 1 then math.sin(hop * math.pi) * 0.8 else 0), 1
end
Films.list.Secret = {
	night = night({ time = 0.6, bright = 0.5, ambient = rgb(34, 28, 58), outdoor = rgb(38, 32, 66), top = rgb(150, 120, 220), exposure = -0.04, airColour = rgb(26, 18, 48), airFade = rgb(10, 6, 24), bloom = 0.6 }),
	flash = 0, look = 1.9, gaze = 31, come = "dark",
	build = function(s)
		-- (The dark itself: it comes up out of the grass behind the cocoon, and there's no house.)
		s.things.dark = Kit.block(s.home, "Dark", V(460, 170, 1), AWAY, BLACK, { material = Enum.Material.Neon, shadow = false })
		local eyes = {}
		for _, side in { -1, 1 } do
			table.insert(eyes, {
				side = side,
				p = Kit.egg(s.home, "Eyes", V(9, 6, 0.8), AWAY, s.glow, LIT),
				look = Kit.egg(s.home, "Eyes", V(2, 5, 0.8), AWAY, BLACK, LIT),
			})
		end
		s.things.eyes = eyes
		s.things.keys = {}
		for _, d in s.cocoon.built.model:GetDescendants() do
			if d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Name ~= "Core" then
				table.insert(s.things.keys, { p = d, colour = d.Color })
			end
		end
	end,
	crack = function(_s, k)
		Sounds.play("guardOff", { pitch = 0.85 + k * 0.1 })
		if k == 3 then
			Sounds.play("trap", { pitch = 0.8 })
			Sounds.play("guard", { pitch = 0.9, volume = 0.6 })
		end
	end,
	move = function(s, t, _now, cracks, since)
		s.things.dark.CFrame = s.at * CF(0, -90 + 170 * part(t, 0, 0.55), 13)
		-- (Two latches, then the other two and the chain, then the shackle.)
		local rig, size = s.cocoon.rig, s.size
		local function gone(k: number, late: number): number
			return if cracks > k then 9 elseif cracks == k then math.max(0, since - late) else 0
		end
		for k = 1, 4 do
			local x = gone(if k <= 2 then 1 else 2, (k % 2) * 0.1)
			if x > 0 then
				local down, over = tumble(x, 1.85 * size)
				Rig.turn(rig, "Latch" .. k, CF(0, -down, (-0.3 - over * 0.9) * size) * A(over * math.pi / 2, 0, 0))
			end
		end
		local slack = gone(2, 0.16)
		if slack > 0 then
			Rig.turn(rig, "Chain", CF(0, -math.min(4.4, 26 * slack * slack / size) * size, 0) * A(0, math.min(slack, 1) * 0.8, 0))
		end
		local spring = gone(3, 0)
		if spring > 0 then
			Rig.turn(rig, "Shackle", CF(0, part(spring, 0, 0.1) * 0.7 * size, 0) * A(0, part(spring, 0.1, 0.4) * -0.9, 0))
		end
		return CFrame.identity
	end,
	-- The light in it goes out. Nothing. Then, over where the roof was, they open: slowly; one way, the other,
	-- and straight down at you.
	stare = function(s, t, _now)
		local lit = 1 - part(t, 0, 0.3)
		s.cocoon.built.core.Color = BLACK:Lerp(s.glow, lit)
		s.cocoon.built.light.Brightness = 2 * lit
		for _, x in s.things.keys do
			x.p.Color = BLACK:Lerp(x.colour, lit)
		end
		for _, h in s.shell.holes do
			h.lamp.Brightness *= lit
			h.rays.part.CFrame = if lit < 0.05 then AWAY else h.rays.part.CFrame
		end
		for _, l in s.shell.lines do
			l.p.Color = BLACK:Lerp(l.p.Color, lit)
		end
		local wide = part(t, 0.5, 0.85) * (1 - part(t, 1.24, 1.3) + part(t, 1.34, 1.42))
		local aside = part(t, 0.86, 0.94) - part(t, 1.04, 1.12) * 2 + part(t, 1.32, 1.36)
		for _, e in s.things.eyes do
			local at = s.at * CF(e.side * 7.4, 31, 11) * A(0.42, 0, e.side * 0.2)
			local on = wide > 0.03
			e.p.CFrame, e.p.Size = if on then at else AWAY, V(9.6, 6.4 * math.max(0.02, wide), 0.8)
			e.look.CFrame, e.look.Size = if on then at * CF(-aside * 1.9, if t > 1.3 then -0.7 else 0, -0.4) else AWAY, V(2.1, 5.4 * math.max(0.02, wide), 0.8)
		end
	end,
	open = function(s)
		for _, e in s.things.eyes do
			e.p.CFrame, e.look.CFrame = AWAY, AWAY
		end
		Effects.hoop((s.at * CF(0, 0.5, 0)).Position, s.glow, 90, 1.3)
	end,
	after = function(s, t)
		-- (And the dark goes back where it came from.)
		local down = part(t, 0, 0.75)
		s.things.dark.CFrame = if down < 1 then s.at * CF(0, 80 - 170 * down, 13 + 30 * down) else AWAY
	end,
}

-- Still water -----------------------------------------------------------------------------------------------
local DEEP = rgb(14, 66, 92)
local function ripple(s: Set, at: Vector3, across: number, long: number, born: number)
	table.insert(s.things.ripples, { at = at, across = across, long = long, born = born, p = Kit.ring(s.home, "Ripple", 1, 0.06, 0.05, AWAY, { s.glow }, if across > 20 then 34 else 18, { material = Enum.Material.Neon, shadow = false, fade = 0.3 }) })
end
-- (Rings of light going out over the water, each thinner as it goes.)
local function ripples(s: Set, now: number)
	for _, r in s.things.ripples do
		local x = (now - r.born) / r.long
		local on = x >= 0 and x < 1
		if not on and r.away then
			continue
		end
		r.away = x >= 1
		local across = 0.6 + r.across * (1 - (1 - math.clamp(x, 0, 1)) ^ 2)
		local n = #r.p
		for k, bar in r.p do
			local a = (k - 1) / n * math.pi * 2
			if on then
				bar.Size = V(across * math.pi / n * 1.06, 0.05, 0.12 + across * 0.006)
				bar.CFrame = s.at * CF(r.at) * A(0, a, 0) * CF(0, 0, -across / 2)
				bar.Transparency = 0.2 + 0.8 * x
			else
				bar.CFrame = AWAY
			end
		end
	end
end
Films.list.Ethereal = {
	night = night({ time = 5.4, bright = 1.1, ambient = rgb(48, 92, 118), outdoor = rgb(56, 106, 134), top = rgb(170, 240, 246), airColour = rgb(44, 116, 142), airFade = rgb(14, 50, 82), haze = 1.8 }),
	flash = 0.3, look = 1.7, own = true, come = "water",
	build = function(s)
		s.things.water = Kit.cylinder(s.home, "Water", 1, 0.16, s.at, DEEP, { shine = 0.34, shadow = false, fade = 0.12 })
		-- (One drop for every pane of the shell, hung in the air all round it, and round you.)
		local drops = {}
		for k, f in s.shell.pieces do
			local out = V(f.at.X, 0, f.at.Z)
			out = if out.Magnitude > 0.05 then out.Unit else V(0, 0, 1)
			local size = 1.5 + (k * 0.618 % 1) * 1.7
			table.insert(drops, {
				k = k,
				from = f.at,
				to = out * (7.5 + (k * 0.38 % 1) * 8) + V(0, f.at.Y * 3.4 + 1 + (k * 0.27 % 1) * 5, -2),
				size = size,
				ball = Kit.ball(s.home, "Drop", size, AWAY, Palette.Rarity.Ethereal.wraps[1 + k % 2 * 2], { shine = 0.3, shadow = false, fade = 0.3 }),
				glint = Kit.ball(s.home, "Glint", size * 0.24, AWAY, Palette.White, LIT),
			})
		end
		s.things.drops = drops
		s.things.bead = Kit.egg(s.home, "Drop", V(1, 1.5, 1), AWAY, Palette.Rarity.Ethereal.wraps[1], { shine = 0.18, shadow = false, fade = 0.15 })
		s.things.shade = Kit.egg(s.home, "Shade", V(20, 0.1, 34), AWAY, rgb(4, 20, 36), { shadow = false, fade = 0.42 })
		s.things.ripples = {}
		s.things.core = s.cocoon.built.core.Size
		-- (All of it that's glass goes as the panes do: all but its heart and the lights.)
		local glass = {}
		for _, d in s.cocoon.built.model:GetDescendants() do
			if d:IsA("BasePart") and d.Material ~= Enum.Material.Neon and d.Name ~= "Glory" then
				table.insert(glass, { p = d, fade = d.Transparency })
			end
		end
		s.things.glass = glass
	end,
	crack = function(_s, k)
		note(({ 6, 4, 5 })[k], 0.4)
		Sounds.play("heal", { pitch = 0.75, volume = 0.25 })
	end,
	move = function(s, t, now, cracks, since)
		s.things.now = now
		s.things.water.Size = V(0.16, math.max(1, 130 * part(t, 0.1, 1)), math.max(1, 130 * part(t, 0.1, 1)))
		s.things.water.CFrame = s.at * CF(0, 0.56, 0) * A(0, 0, math.pi / 2)
		local x = since / 0.36
		local spot = V((cracks - 2) * 5, 0, -7)
		s.things.bead.CFrame = if cracks > 0 and x < 1 then s.at * CF(spot + V(0, 12 * (1 - x * x), 0)) else AWAY
		if cracks > 0 and x >= 1 and s.things.landed ~= cracks then
			s.things.landed = cracks
			ripple(s, spot + V(0, 0.7, 0), 34, 2.6, now)
			ripple(s, spot + V(0, 0.7, 0), 20, 2.2, now + 0.2)
		end
		local many = #s.things.drops
		for _, d in s.things.drops do
			-- (A third of them let go each time.)
			local set = (d.k * 7 % many) * 3 // many + 1
			local go = if cracks > set then 9 elseif cracks == set then math.max(0, since - (d.k % 5) * 0.05) else 0
			local on = part(go, 0, 0.3)
			local out = 1 - math.exp(-go * 2.6)
			local at = s.at * CF((d.from * s.size + V(0, 2.4 * s.size, 0)):Lerp(d.to + V(0, 7, 0), out) + V(0, math.sin(now * 1.1 + d.k) * 0.25 * out, 0))
			d.at = at
			d.ball.Size = Vector3.one * d.size * math.max(0.05, on)
			d.ball.CFrame = if on > 0.02 then at else AWAY
			d.glint.Size = Vector3.one * d.size * 0.24 * math.max(0.05, on)
			d.glint.CFrame = if on > 0.02 then at * CF(d.size * 0.16, d.size * 0.2, -d.size * 0.4) else AWAY
		end
		for _, g in s.things.glass do
			g.p.Transparency = g.fade + (1 - g.fade) * math.min(1, math.max(0, cracks - 1 + part(since, 0, 0.6)) / 3) ^ 2
		end
		-- (And what's left, in the end, is the light that was in it.)
		s.cocoon.built.core.Size = s.things.core * s.size * (1 + 0.32 * math.max(0, cracks - 1 + part(since, 0, 0.4)))
		ripples(s, now)
		return CF(0, 1 + math.sin(now * 1.1) * 0.3, 0)
	end,
	-- Nothing moves. Then something does, underneath: the size of a house, from behind you and away.
	stare = function(s, t, now)
		s.things.shade.CFrame = s.at * CF(math.sin(t * 2) * 3, 0.68, -58 + 80 * t / 1.7) * A(0, math.sin(t * 2.4) * 0.16, 0)
		for _, d in s.things.drops do
			-- (And all of it falls at once.)
			local fall = math.max(0, t - 1.25 - (d.k * 0.618 % 1) * 0.1)
			local at = d.at - V(0, 60 * fall * fall, 0)
			local up = at.Position.Y > s.at.Position.Y + 0.2
			d.ball.CFrame = if up then at else AWAY
			d.glint.CFrame = if up then at * CF(d.size * 0.16, d.size * 0.2, -d.size * 0.4) else AWAY
			if not up and not d.down then
				d.down = true
				if d.k % 3 == 1 then
					ripple(s, s.at:PointToObjectSpace(V(at.Position.X, s.at.Position.Y + 0.7, at.Position.Z)), 9, 1.2, now)
				end
			end
		end
		ripples(s, now)
	end,
	open = function(s)
		s.things.bead.CFrame, s.things.shade.CFrame = AWAY, AWAY
		for _, d in s.things.drops do
			d.ball:Destroy()
			d.glint:Destroy()
		end
		table.clear(s.things.drops)
		Sounds.play("thaw", { pitch = 0.75 })
		Sounds.play("landBoom", { pitch = 0.7, volume = 0.6 })
		local now = s.things.now or 0
		for k = 0, 2 do
			ripple(s, V(0, 0.72, 0), 60 + k * 26, 1.5 + k * 0.5, now + k * 0.16)
		end
		-- (Up with it comes the water.)
		motes(s, "Splash", 40, { size = V(1, 1.6, 1), colours = { Palette.Rarity.Ethereal.wraps[1], Palette.White, s.glow }, look = { shine = 0.2, shadow = false, fade = 0.1 }, wide = 22, from = 16, to = 44, fall = 26, sway = 0.4, born = 0.05, over = 0.5, life = 1.9 })
	end,
	after = function(s, t, now)
		ripples(s, now)
		drift(s, t)
		local back = part(t, 3.4, 4.6)
		s.things.water.Transparency = 0.12 + 0.88 * back
	end,
}

-- Sunrise ---------------------------------------------------------------------------------------------------
Films.list.Blessed = {
	night = night({ time = 5.2, bright = 1, ambient = rgb(70, 62, 116), outdoor = rgb(80, 72, 132), top = rgb(255, 206, 170), airColour = rgb(116, 78, 138), airFade = rgb(36, 34, 92), haze = 1.8, bloom = 0.55 }),
	flash = 0.6, look = 1.15, come = "down", tone = rgb(255, 176, 104),
	build = function(s)
		s.things.sun = disc(s, "Dawn", { { 150, 0 }, { 186, 0.7 }, { 244, 0.85 } }, rgb(255, 214, 124), rgb(255, 180, 100))
		-- The rays of the ring behind it, in the order they open: from the foot, up both sides at once.
		local rays = {}
		for _, h in s.cocoon.built.halos do
			local k = 0
			for _, p in h.parts do
				if p.Name == "Ray" then
					if p.Material ~= Enum.Material.Neon then
						k += 1
					end
					table.insert(rays, { p = p, size = p.Size, step = math.floor(math.abs(((k / 16 + 0.5) % 1) - 0.5) * 16 + 0.5) })
				end
			end
		end
		s.things.rays = rays
		motes(s, "Feather", 30, { size = V(0.9, 3, 0.18), colours = { Palette.White, rgb(255, 246, 224) }, look = { shadow = false }, wide = 24, from = 26, to = 46, fall = 5.4, sway = 2.6, born = 0.2, over = 2, life = 9 })
	end,
	crack = function(_s, k)
		for n = 0, 2 do
			note((k - 1) * 2 + n + 1, 0.4)
		end
		Sounds.play("bloomLit", { volume = 0.4, pitch = 0.9 + k * 0.12 })
	end,
	move = function(s, _t, now, cracks, since)
		local day = math.max(0, cracks - 1 + part(since, 0, 0.8)) / 3
		s.things.day = day
		hang(s, s.things.sun, -40 + day * 164)
		for _, r in s.things.rays do
			r.p.Size = r.size * V(1, 1, 1.25) * s.size * math.max(0.02, math.clamp(day * 9 - r.step + 0.4, 0, 1))
		end
		local open = day * 1.1 + math.sin(now * 2) * 0.03
		Rig.turn(s.cocoon.rig, "WingL", A(0, open * 0.75, 0) * A(0, 0, -open * 0.35))
		Rig.turn(s.cocoon.rig, "WingR", A(0, -open * 0.75, 0) * A(0, 0, open * 0.35))
		return CF(0, day * 1.6, 0)
	end,
	open = function(s)
		Effects.dome((s.at * CF(0, 14, 0)).Position, s.glow, 70, 0.7)
	end,
	after = function(s, t)
		hang(s, s.things.sun, 124)
		drift(s, t)
	end,
}

-- Sets one up. `at`: on the ground under it, facing whoever's looking.
function Films.make(rarity: string, at: CFrame, home: Instance, cocoon: CocoonView.View, shell: Shell.Shell, pet: PetView.View): Set
	local film = Films.list[rarity] or Films.plain
	local folder = Instance.new("Folder")
	folder.Name = "Film"
	local s: Set = {
		at = at, home = folder, cocoon = cocoon, shell = shell, pet = pet,
		size = 1, glow = Palette.Rarity[rarity].glow, motes = {}, things = {},
	}
	film.build(s)
	folder.Parent = home
	return s
end
function Films.of(rarity: string): Film
	return Films.list[rarity] or Films.plain
end

return Films
