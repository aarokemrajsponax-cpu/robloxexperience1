--!strict
-- Brings the Monarch's Domain to life on this screen: the palace's own wings, the moonblooms, water,
-- things afloat, petals on the air, and a night that changes with the battle. The outside of the
-- floor falls away when the server says so.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Domain = require(ReplicatedStorage.Shared.Domain)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Wings = require(ReplicatedStorage.Shared.Models.Wings)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Butterflies = require(script.Parent.Butterflies)
local Mood = require(script.Parent.Mood)
local Rig = require(script.Parent.Rig)

local DomainView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local LIT: Kit.Look = { material = NEON, shadow = false }
local SOFT: Kit.Look = { shadow = false }
local GOLD, TEAL, ROSE = rgb(255, 208, 110), rgb(120, 240, 236), rgb(255, 72, 140)

DomainView.calm = false

local folder: Folder? = nil
local palace: Rig.Rig? = nil
local flock: Butterflies.Flock? = nil
local air: { box: BasePart, petals: ParticleEmitter, sparks: ParticleEmitter }? = nil

---------------------------------------------------------------------------------------------------
-- The moonblooms
---------------------------------------------------------------------------------------------------
type Bloom = {
	at: Vector3,
	stem: BasePart,
	petals: { BasePart },
	heart: BasePart,
	light: PointLight,
	rim: { BasePart },
	fill: BasePart,
	beam: BasePart,
	up: number, -- 0 asleep, 1 grown
	open: number, -- 0 shut, 1 lit
	drawn: number, -- what it was last drawn from
}
local blooms: { Bloom } = {}

local function plant(parent: Instance, k: number): Bloom
	local at = Domain.CENTRE + Domain.Blooms[k]
	local petals: { BasePart } = {}
	for n = 0, 7 do
		table.insert(petals, Kit.egg(parent, "BloomPetal", V(1.5, 4.2, 0.4), CF(at), if n % 2 == 0 then rgb(176, 130, 246) else rgb(206, 172, 255), SOFT))
	end
	local rim: { BasePart } = {}
	for _, p in Kit.ring(parent, "BloomRing", Config.Vespera.attacks.Blooms.reach * 2, 0.6, 0.12, CF(at + V(0, 0.2, 0)), { GOLD }, 22, { material = NEON, fade = 1, shadow = false }) do
		table.insert(rim, p)
	end
	local heart = Kit.ball(parent, "BloomHeart", 1.5, CF(at), rgb(110, 96, 170), LIT)
	return {
		at = at,
		stem = Kit.block(parent, "BloomStem", V(0.5, 1, 0.5), CF(at), rgb(44, 112, 118), SOFT),
		petals = petals,
		heart = heart,
		light = Kit.light(heart, TEAL, 0, 26),
		rim = rim,
		fill = Kit.cylinder(parent, "BloomFill", 1, 0.08, CF(at + V(0, 0.17, 0)), GOLD, { material = NEON, fade = 1, shadow = false }),
		beam = Kit.cylinder(parent, "BloomBeam", 2.4, 90, CF(at + V(0, 45, 0)), TEAL, { material = NEON, fade = 1, shadow = false }),
		up = 0,
		open = 0,
		drawn = -1,
	}
end

-- `charge`: 0 to 100, or nil when it isn't wanted.
local function grow(b: Bloom, charge: number?, now: number, dt: number)
	local on = charge ~= nil
	local lit = charge == 100
	b.up += ((if on then 1 else 0) - b.up) * math.min(1, dt * 3)
	b.open += ((if lit then 1 elseif on then 0.25 + (charge or 0) / 100 * 0.35 else 0) - b.open) * math.min(1, dt * 6)
	local key = b.up * 100 + b.open * 10
	if not on and math.abs(key - b.drawn) < 0.02 then
		return
	end
	b.drawn = key
	local tall = 1 + b.up * 2.6
	b.stem.Size = V(0.5, tall, 0.5)
	b.stem.CFrame = CF(b.at + V(0, tall / 2, 0))
	local head = CF(b.at + V(0, tall, 0)) * A(0, now * 0.3, 0)
	b.heart.CFrame = head * CF(0, 0.9 + b.open * 0.5, 0)
	b.heart.Color = rgb(110, 96, 170):Lerp(if lit then TEAL else GOLD, if on then (if lit then 1 else 0.7) else 0)
	b.light.Color = b.heart.Color
	b.light.Brightness = b.up * (if lit then 2.4 else 1.1)
	local size = 0.62 + b.up * 0.5
	for n, p in b.petals do
		p.Size = V(1.5, 4.2, 0.4) * size
		p.CFrame = head * A(0, n * math.pi / 4, 0) * A(math.rad(-(8 + b.open * 62 + (n % 2) * 6)), 0, 0) * CF(0, 1.9 * size, 0)
	end
	-- (Gold on the floor: stand in it.)
	local wide = Config.Vespera.attacks.Blooms.reach * 2
	local pulse = 0.5 + math.sin(now * 5) * 0.5
	for n, p in b.rim do
		p.Transparency = if on then (if lit then 0.2 else 0.05 + pulse * 0.3) else 1
		p.Color = if lit then TEAL else GOLD
		p.CFrame = CF(b.at + V(0, 0.2, 0)) * A(0, n / #b.rim * math.pi * 2 + now * 0.4, 0) * CF(0, 0, wide / 2)
	end
	local across = wide * (if lit then 1 else (charge or 0) / 100)
	b.fill.Size = V(0.08, math.max(0.1, across), math.max(0.1, across))
	b.fill.Transparency = if on and across > 0.2 then 0.62 else 1
	b.fill.Color = if lit then TEAL else GOLD
	b.beam.Color = if lit then TEAL else GOLD
	b.beam.Transparency = if on then (if lit then 0.35 else 0.78 + pulse * 0.08) else 1
	b.beam.Size = V(90, if lit then 2.8 else 1.1, if lit then 2.8 else 1.1)
end

---------------------------------------------------------------------------------------------------
-- What the server built: found as it loads
---------------------------------------------------------------------------------------------------
type Mover = { part: BasePart, base: CFrame, kind: string, n: number }
type Slab = { part: BasePart, base: CFrame, n: number, colour: Color3, fade: number }
type Lamp = { part: BasePart, colour: Color3 }
local movers: { Mover }, slabs: { Slab }, lamps: { Lamp } = {}, {}, {}
local moon: { BasePart } = {}
local lookAt, turnOf = 0, 0

local function gather(realm: Instance)
	table.clear(movers)
	table.clear(slabs)
	table.clear(lamps)
	table.clear(moon)
	for _, d in realm:GetDescendants() do
		if d:IsA("BasePart") then
			local base = d:GetAttribute("Base")
			if typeof(base) ~= "CFrame" then
				base = d.CFrame
				d:SetAttribute("Base", base)
				d:SetAttribute("Was", d.Color)
				d:SetAttribute("Fade", d.Transparency)
			end
			local at, was = base :: CFrame, d:GetAttribute("Was") :: Color3
			for _, kind in { "Fall", "Bob" } do
				local n = d:GetAttribute(kind)
				if type(n) == "number" then
					table.insert(movers, { part = d, base = at, kind = kind, n = n })
				end
			end
			local slab = d:GetAttribute("Slab")
			if type(slab) == "number" then
				table.insert(slabs, { part = d, base = at, n = slab, colour = was, fade = (d:GetAttribute("Fade") :: any) or 0 })
			elseif d:GetAttribute("Lamp") then
				table.insert(lamps, { part = d, colour = was })
			end
			if d:GetAttribute("Moon") then
				table.insert(moon, d)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The floor falling
---------------------------------------------------------------------------------------------------
local warnFrom, warnTo = 0, 0 -- by the server's clock
local fellAt: number? = nil

-- The outside of the floor is about to go.
function DomainView.warn(from: number, lands: number)
	warnFrom, warnTo = from, lands
end

local function floor(now: number, serverNow: number, reach: number)
	local down = reach < Domain.RADIUS
	if down and not fellAt then
		fellAt = now
		Effects.shake(0.6)
	elseif not down and fellAt then
		fellAt = nil
		for _, s in slabs do
			s.part.CFrame, s.part.Transparency, s.part.Color = s.base, s.fade, s.colour
		end
	end
	if fellAt then
		for _, s in slabs do
			-- (One after another, right round, each tipping outward as it goes.)
			local t = now - fellAt - (s.n % 12) * 0.09 - (s.n // 12) * 0.05
			if t > 0 and s.part.Transparency < 1 then
				s.part.CFrame = CF(0, -26 * t * t, 0) * s.base * A(math.min(1.6, t * t * 0.7), 0, math.sin(s.n) * t * 0.3)
				s.part.Color = s.colour
				if t > 3.4 then
					s.part.Transparency = 1
				end
			end
		end
	elseif serverNow < warnTo and serverNow >= warnFrom then
		local t = (serverNow - warnFrom) / math.max(0.1, warnTo - warnFrom)
		local beat = 0.5 + 0.5 * math.sin(now * (6 + t * 16))
		for _, s in slabs do
			s.part.Color = s.colour:Lerp(ROSE, beat * (0.45 + t * 0.4))
			s.part.CFrame = s.base * CF(0, math.sin(now * 40 + s.n * 2) * 0.12 * t, 0)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Coming and going
---------------------------------------------------------------------------------------------------
local function make()
	local f = Instance.new("Folder")
	f.Name = "DomainView"
	folder = f
	-- The palace's wings: seen from everywhere on the floor.
	local m = Kit.model(f, "PalaceWings")
	local core = Kit.block(m, "Core", V(1, 1, 1), CF(), TEAL, { fade = 1, shadow = false })
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	for _, side in { -1, 1 } do
		local at = CF(side * 8, 0, 0)
		local up, low = Wings.side(m, at, side, 92, Wings.Vespera, 3)
		local letter = if side < 0 then "L" else "R"
		joints["up" .. letter] = { base = at, parts = up.parts }
		joints["low" .. letter] = { base = at, parts = low.parts }
	end
	local rig = Rig.bind(m, core, joints)
	core.CFrame = CF(Domain.CENTRE + V(0, 66, -166))
	palace = rig
	blooms = {}
	for k = 1, #Domain.Blooms do
		table.insert(blooms, plant(f, k))
	end
	-- Petals and sparks on the air, round whoever's watching.
	local box: BasePart = Kit.block(f, "Air", V(90, 40, 90), CF(Domain.CENTRE + V(0, 16, 0)), TEAL, { fade = 1, shadow = false })
	local function emitter(name: string, from: Color3, to: Color3, size: number, life: number, speed: number): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(from, to)
		e.LightEmission = 0.7
		e.Lifetime = NumberRange.new(life * 0.7, life)
		e.Speed = NumberRange.new(speed * 0.4, speed)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-50, 50)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, size), NumberSequenceKeypoint.new(0.8, size), NumberSequenceKeypoint.new(1, 0) })
		e.Parent = box
		return e
	end
	local petals = emitter("Petals", rgb(214, 130, 240), rgb(150, 92, 240), 0.55, 7, 1.6)
	petals.Acceleration = V(0.4, -0.5, 0.2)
	local sparks = emitter("Sparks", TEAL, GOLD, 0.3, 5, 0.9)
	sparks.Acceleration = V(0, 0.35, 0)
	air = { box = box, petals = petals, sparks = sparks }
	flock = Butterflies.live(12, Domain.CENTRE + V(0, 0, 0), 74, 5, 26, 1.5)
	f.Parent = Workspace
end

-- For drawing one still (tests/look.luau).
function DomainView.still(charges: { [number]: number })
	make()
	for k, b in blooms do
		for _ = 1, 60 do
			grow(b, charges[k], 1, 0.1)
		end
	end
end

local lampColour: Color3?, lampMuch, lampAt = nil, 0, 0
local LAMPS: { [string]: { colour: Color3?, much: number } } = {
	Night = { colour = nil, much = 0 },
	Storm = { colour = rgb(110, 226, 255), much = 0.65 },
	Fury = { colour = rgb(255, 104, 190), much = 0.8 },
	Eclipse = { colour = rgb(255, 70, 120), much = 0.9 },
	Dawn = { colour = rgb(255, 214, 140), much = 0.75 },
}
local mood = ""

function DomainView.mood(): string
	return mood
end

-- What the light should be, from what the server says about the battle.
local function moodOf(state: Instance): string
	local stage, phase, how = state:GetAttribute("Stage"), state:GetAttribute("Phase"), state:GetAttribute("State")
	if stage == "Won" then
		return "Dawn"
	elseif how == "last" or how == "final" then
		return "Eclipse"
	elseif phase == 3 then
		return "Fury"
	elseif phase == 2 then
		return "Storm"
	end
	return "Night"
end

function DomainView.step(now: number, dt: number, serverNow: number, me: Vector3?, state: Instance)
	if not folder then
		make()
		Mood.to("Night", 0)
		mood = "Night"
	end
	local realm = Workspace:FindFirstChild("Domain")
	if realm and now >= lookAt then
		lookAt = now + 3
		gather(realm)
	end
	local want = moodOf(state)
	if want ~= mood then
		mood = want
		lampColour, lampMuch, lampAt = LAMPS[want].colour, LAMPS[want].much, 1
	end
	Mood.to(want, dt, if want == "Dawn" then 5 else 3)
	turnOf += 1
	for k, m in movers do
		if m.kind == "Bob" then
			m.part.CFrame = m.base + V(0, math.sin(now * 0.9 + m.n * 1.4) * 0.5, 0)
		elseif (turnOf + k) % 3 == 0 then
			m.part.CFrame = m.base * CF(math.sin(now * 2.2 + m.n * 2) * 0.4, 0, math.sin(now * 3.1 + m.n) * 0.3)
			m.part.Transparency = 0.35 + math.sin(now * 4 + m.n * 3) * 0.08
		end
	end
	-- (A few lamps at a time, so a change runs across the garden.)
	if lampAt > 0 and #lamps > 0 then
		for _ = 1, math.max(1, #lamps // 40) do
			local l = lamps[lampAt]
			if l then
				l.part.Color = if lampColour then l.colour:Lerp(lampColour, lampMuch) else l.colour
				lampAt += 1
			else
				lampAt = 0
				break
			end
		end
	end
	local reach = state:GetAttribute("Reach")
	floor(now, serverNow, if type(reach) == "number" then reach else Domain.RADIUS)
	-- The moon goes out as her last stand runs down.
	local to = state:GetAttribute("BloomsTo")
	local final = state:GetAttribute("State") == "final" -- (all the light there was is in her hands)
	local dark = if final then 1 elseif mood == "Eclipse" and type(to) == "number" then math.clamp(1 - (to - serverNow) / Config.Vespera.attacks.Eclipse.time, 0, 1) else 0
	local face = if mood == "Eclipse" then rgb(255, 120, 150):Lerp(rgb(40, 8, 30), dark) elseif mood == "Fury" then rgb(238, 160, 214) elseif mood == "Dawn" then rgb(255, 236, 206) else rgb(206, 200, 246)
	for _, p in moon do
		p.Color = p.Color:Lerp(face, math.min(1, dt * 1.5))
	end
	for k, b in blooms do
		local charge: any = if final then 100 else state:GetAttribute("Bloom" .. k)
		grow(b, if type(charge) == "number" then charge else nil, now, dt)
	end
	local wings = palace
	if wings then
		local beat = math.sin(now * 0.55) * 0.09 + 0.16
		for _, side in { -1, 1 } do
			local letter = if side < 0 then "L" else "R"
			Rig.turn(wings, "up" .. letter, A(0, side * beat, 0))
			Rig.turn(wings, "low" .. letter, A(0, side * (beat * 0.8 + 0.03), math.sin(now * 0.55 - 0.6) * 0.02 * side))
		end
	end
	local a = air
	if a then
		if me then
			a.box.CFrame = CF(me + V(0, 14, 0))
		end
		local thin = if DomainView.calm then 0.3 else 1
		a.petals.Rate = (if mood == "Fury" or mood == "Eclipse" then 26 else 14) * thin
		a.sparks.Rate = (if mood == "Dawn" then 34 else 14) * thin
	end
	if flock then
		Butterflies.step(flock, now)
	end
end

-- Everything of its own gone, and the island's light back.
function DomainView.leave()
	if not folder then
		return
	end
	folder:Destroy()
	folder, palace, air = nil, nil, nil
	blooms = {}
	if flock then
		Butterflies.gone(flock)
		flock = nil
	end
	-- (What the server built, as it was: this screen may be back tomorrow.)
	for _, s in slabs do
		s.part.CFrame, s.part.Transparency, s.part.Color = s.base, s.fade, s.colour
	end
	for _, l in lamps do
		l.part.Color = l.colour
	end
	for _, p in moon do
		local was = p:GetAttribute("Was")
		if typeof(was) == "Color3" then
			p.Color = was
		end
	end
	table.clear(movers)
	table.clear(slabs)
	table.clear(lamps)
	table.clear(moon)
	fellAt, warnTo, lookAt, lampAt, mood = nil, 0, 0, 0, ""
	Mood.back()
end

return DomainView
