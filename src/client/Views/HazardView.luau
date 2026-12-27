--!strict
-- What Vespera is about to do, drawn on the floor before it lands. Two colours, always meaning the
-- same: rose is somewhere to get out of, gold is somewhere to get into. A shape fills as its moment
-- comes, and lands when it's full. The shapes are the rules' own (Shared/Vespera), so what's drawn is
-- exactly what counts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Domain = require(ReplicatedStorage.Shared.Domain)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Vespera = require(ReplicatedStorage.Shared.Vespera)
local Effects = require(script.Parent.Parent.Fx.Effects)

local HazardView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local ROSE, HOT, WHITE = rgb(255, 72, 140), rgb(255, 150, 190), rgb(255, 240, 248)
local GOLD, GOLD_ = rgb(255, 204, 96), rgb(255, 236, 184)
local TEAL, VIOLET = rgb(120, 240, 236), rgb(170, 110, 255)
HazardView.ROSE, HazardView.GOLD = ROSE, GOLD
local FLOOR = 0.14 -- (just over the stones laid into the floor)

local AWAY = CF(0, -900, 0)
local folder: Folder? = nil
local function home(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Hazards"
	new.Parent = Workspace
	folder = new
	return new
end

-- Discs, bars and petals, used again and again rather than made and thrown away.
local spare: { [string]: { BasePart } } = { disc = {}, bar = {}, petal = {} }
local function take(kind: string, colour: Color3, fade: number): BasePart
	local p = table.remove(spare[kind])
	if not p or not p.Parent then
		if kind == "disc" then
			p = Kit.cylinder(home(), "Disc", 1, 0.06, AWAY, colour, { material = NEON, shadow = false })
		elseif kind == "bar" then
			p = Kit.block(home(), "Bar", V(1, 1, 1), AWAY, colour, { material = NEON, shadow = false })
		else
			p = Kit.egg(home(), "Petal", V(1, 1, 1), AWAY, colour, { material = NEON, shadow = false })
		end
	end
	local part = p :: BasePart
	part.Color, part.Transparency = colour, fade
	return part
end
local function put(kind: string, p: BasePart)
	p.CFrame, p.Transparency = AWAY, 1
	table.insert(spare[kind], p)
end

local function disc(p: BasePart, at: Vector3, across: number, y: number)
	p.Size = V(0.06, math.max(0.1, across), math.max(0.1, across))
	p.CFrame = CF(at.X, Domain.CENTRE.Y + y, at.Z) * A(0, 0, math.rad(90))
end

export type Hazard = Vespera.Hazard
-- (A light that has been sent back: when that was, and how long it takes to reach her.)
type Sent = { at: number, time: number }
local sent: { [number]: Sent } = {}
type Shown = {
	h: Hazard,
	step: (now: number, t: number) -> (), -- `t`: 0 as it shows, 1 as it lands, more after
	land: () -> (),
	parts: { { any } },
	landed: boolean,
	tail: number, -- how long it's still drawn after it ends
}
local shown: { [number]: Shown } = {}
local count = 0

local function world(at: Vector3): Vector3
	return Domain.CENTRE + at
end

---------------------------------------------------------------------------------------------------
-- How each shape is drawn
---------------------------------------------------------------------------------------------------
type Tools = { use: (kind: string, colour: Color3, fade: number) -> BasePart }
type Draw = (h: Hazard, use: (string, Color3, number) -> BasePart, y: number) -> ((number, number) -> (), () -> (), number)

local DRAW: { [string]: Draw } = {}

function DRAW.circle(h, use, y)
	local at = world(h.at)
	local storm, plain = h.kind == "Storm", h.kind == "Petals" or h.kind == "Storm"
	local rim = if plain then nil else use("disc", HOT, 0.25)
	local base, fill = use("disc", ROSE, 0.62), use("disc", HOT, 0.3)
	-- (Petals drift down onto their mark; a storm's light has a thread down to it.)
	local thing = if storm then use("bar", VIOLET, 0.6) elseif h.kind == "Petals" then use("petal", rgb(232, 110, 214), 0) else nil
	local turn = h.id * 1.7
	return function(now, t)
		if t < 1 then
			if rim then
				disc(rim, at, h.reach * 2 + 1.1, y - 0.02)
			end
			disc(base, at, h.reach * 2, y)
			disc(fill, at, h.reach * 2 * t, y + 0.03)
			base.Transparency = 0.66 - t * 0.2
			if thing and storm then
				thing.Size = V(0.3 + t * 0.4, 60, 0.3 + t * 0.4)
				thing.CFrame = CF(at + V(0, 30, 0))
				thing.Transparency = 0.8 - t * 0.35
			elseif thing then
				local high = 30 * (1 - t ^ 1.6) + 0.6
				thing.Size = V(2.6, 0.5, 4.4)
				thing.CFrame = CF(at + V(math.sin(now * 3 + turn) * high * 0.08, high, math.cos(now * 2.4 + turn) * high * 0.08)) * A(math.sin(now * 4 + turn) * 0.6, now * 2 + turn, math.cos(now * 3 + turn) * 0.5)
			end
		else
			local out = math.clamp((now - h.lands) / 0.3, 0, 1)
			if rim then
				disc(rim, at, h.reach * 2 + 1.1 + out * 3, y - 0.02)
				rim.Transparency = 0.25 + out * 0.75
			end
			disc(base, at, h.reach * 2, y)
			disc(fill, at, h.reach * 2, y + 0.03)
			fill.Color = WHITE
			base.Transparency, fill.Transparency = 0.5 + out * 0.5, 0.1 + out * 0.9
			if thing and storm then
				local w = h.reach * 1.5 * (1 - out)
				thing.Size = V(math.max(0.1, w), 60, math.max(0.1, w))
				thing.Color = TEAL
				thing.CFrame = CF(at + V(0, 30, 0))
				thing.Transparency = 0.25 + out * 0.75
			elseif thing then
				thing.Transparency = 1
			end
		end
	end, function()
		if h.kind == "Petals" then
			Effects.bits(at + V(0, 1, 0), { rgb(232, 110, 214), TEAL }, 4, 18, 0.6, 0.5)
		elseif h.kind == "Slash" then
			for k = 0, 5 do
				local a = k * math.pi / 3 + turn
				local from = at + V(math.sin(a), 0.4, math.cos(a)) * h.reach * 0.5
				Effects.streak(from, at + V(math.sin(a + 0.95) * h.reach, 2.4, math.cos(a + 0.95) * h.reach), if k % 2 == 0 then HOT else TEAL, 1.2, 0.3)
			end
			Effects.ring(at + V(0, 1.4, 0), HOT, h.reach * 2.2, 0.35)
		end
	end, 0.32
end

-- A share: gold, on whoever carries it, with an arrow over the spot. (Come in, everybody.)
function DRAW.share(h, use, y)
	local rim, base, fill = use("disc", GOLD_, 0.2), use("disc", GOLD, 0.66), use("disc", GOLD_, 0.4)
	local moon = use("petal", GOLD_, 0.05)
	local arrows = {}
	for k = 1, 4 do
		arrows[k] = use("bar", GOLD, 0.1)
	end
	return function(now, t)
		local at = world(h.at)
		local out = math.clamp((now - h.lands) / 0.4, 0, 1)
		disc(rim, at, h.reach * 2 + 1.2, y + 0.05)
		disc(base, at, h.reach * 2, y + 0.07)
		disc(fill, at, h.reach * 2 * math.min(1, t), y + 0.1)
		rim.Transparency, base.Transparency, fill.Transparency = 0.2 + out * 0.8, 0.66 + out * 0.34, 0.4 + out * 0.6
		local size = 2 + math.min(1, t) * 5
		moon.Size = V(size, size, size)
		moon.CFrame = CF(at + V(0, if t < 1 then 17 - math.sin(now * 3) * 0.5 else 17 - out * 16, 0))
		moon.Transparency = 0.05 + out * 0.95
		for k, p in arrows do
			-- (Bars sliding in from four sides, over and over.)
			local a = k * math.pi / 2 + math.pi / 4
			local s = (now * 1.1) % 1
			local far = h.reach + 5 - s * 6
			p.Size = V(3.2, 0.2, 0.9)
			p.CFrame = CF(at + V(math.sin(a) * far, y + 0.2, math.cos(a) * far)) * A(0, a, 0)
			p.Transparency = if t < 1 then 0.1 + s * 0.8 else 1
		end
	end, function() end, 0.42
end

-- A fan: a gale in front of her, or a slice of the garden.
function DRAW.cone(h, use, y)
	local at = world(h.at)
	local wide = h.wide
	local sector = h.shape == "sector"
	local rays, bars = if sector then 13 else 9, {}
	local arc = {}
	local spikes = {}
	local face = CFrame.lookAt(V(0, 0, 0), h.look)
	for k = 1, rays do
		bars[k] = use("bar", if k == 1 or k == rays then HOT else ROSE, 0.6)
	end
	for k = 1, rays - 1 do
		arc[k] = use("bar", HOT, 0.2)
	end
	if sector then
		for k = 1, 30 do
			spikes[k] = use("petal", if k % 2 == 0 then rgb(110, 40, 150) else rgb(70, 28, 120), 0)
		end
	end
	local function ray(k: number): CFrame
		return CF(at + V(0, y, 0)) * face * A(0, math.rad(wide - (k - 1) / (rays - 1) * wide * 2), 0)
	end
	-- (Each ray is a long bar: as wide as the fan has got by half way out.)
	local broad = h.reach * math.rad(wide * 2) / (rays - 1)
	return function(now, t)
		local over = now >= h.ends
		local out = if now > h.lands then math.clamp((now - h.lands) / 0.35, 0, 1) else 0
		local gone = if sector then (if over then math.clamp((now - h.ends) / 0.5, 0, 1) else 0) else out
		for k, p in bars do
			local edge = k == 1 or k == rays
			p.Size = V(if edge then 0.8 else broad * 0.62, 0.06, h.reach)
			p.CFrame = ray(k) * CF(0, if edge then 0.05 else (k % 2) * 0.012, -h.reach / 2)
			local dark = if edge then 0.15 elseif t < 1 then 0.8 - t * 0.22 else 0.66
			p.Transparency = dark + (1 - dark) * gone
		end
		-- (A line running out from her: when it reaches the end, it lands.)
		local far = h.reach * math.clamp(if t < 1 then t else 1, 0.02, 1)
		for k, p in arc do
			local mid = CF(at + V(0, y + 0.06, 0)) * face * A(0, math.rad(wide - (k - 0.5) / (rays - 1) * wide * 2), 0)
			p.Size = V(far * math.rad(wide * 2) / (rays - 1) * 1.05, 0.1, 0.9)
			p.CFrame = mid * CF(0, 0, -far)
			p.Transparency = 0.15 + 0.85 * gone
		end
		for k, p in spikes do
			local up = if now < h.lands then 0 else math.min(1, (now - h.lands) * 5 - (k % 5) * 0.1) * (1 - gone)
			local a = math.rad(((k * 0.7549) % 1 * 2 - 1) * wide * 0.94)
			local d = 12 + ((k * 0.5698) % 1) ^ 0.6 * (h.reach - 18)
			local tall = (7 + (k % 4) * 2.2) * math.max(0.02, up)
			p.Material = Enum.Material.SmoothPlastic
			p.Size = V(2, tall, 2)
			p.CFrame = CF(at + V(0, 0, 0)) * face * A(0, a, 0) * CF(0, tall * 0.4, -d) * A(math.sin(k) * 0.4, 0, math.cos(k * 2) * 0.4)
			p.Transparency = if up <= 0.02 then 1 else 0
		end
	end, function()
		if not sector then
			for k = 0, 6 do
				local a = math.rad(wide - k / 6 * wide * 2)
				local way = (face * A(0, a, 0)).LookVector
				Effects.streak(at + way * 5 + V(0, 1.5 + (k % 3), 0), at + way * h.reach + V(0, 2 + (k % 3), 0), if k % 2 == 0 then WHITE else TEAL, 1.4, 0.4)
			end
		else
			Effects.bits(at + h.look * h.reach * 0.5, { rgb(110, 40, 150), ROSE }, 14, 30, 1, 0.8)
		end
	end, 0.52
end
DRAW.sector = DRAW.cone

-- A strip: where she'll dive, or a beam that turns.
function DRAW.line(h, use, y)
	local at = world(h.at)
	local base, fill = use("bar", ROSE, 0.62), use("bar", HOT, 0.35)
	local sides = { use("bar", HOT, 0.2), use("bar", HOT, 0.2) }
	local light = if h.turn then use("bar", TEAL, 1) else nil
	local marks = {}
	for k = 1, if h.turn then 3 else 5 do
		marks[k] = use("bar", WHITE, 0.2)
	end
	return function(now, t)
		local after = math.max(0, now - h.lands)
		local way = if h.turn then Vespera.spin(h.look, h.turn * after) else h.look
		local cf = CFrame.lookAt(at, at + way) * CF(0, y, 0)
		local gone = if now >= h.ends then 1 elseif h.turn then 0 else math.clamp(after / 0.3, 0, 1)
		local grown = math.min(1, t)
		base.Size, base.CFrame = V(h.wide, 0.06, h.reach), cf * CF(0, 0, -h.reach / 2)
		base.Transparency = 0.66 - grown * 0.2 + gone * 0.54
		fill.Size, fill.CFrame = V(h.wide * grown, 0.06, h.reach), cf * CF(0, 0.03, -h.reach / 2)
		fill.Transparency = 0.4 + gone * 0.6
		for k, p in sides do
			p.Size, p.CFrame = V(0.5, 0.08, h.reach), cf * CF((k * 2 - 3) * h.wide / 2, 0.04, -h.reach / 2)
			p.Transparency = 0.2 + gone * 0.8
		end
		for k, p in marks do
			if h.turn then
				-- (Bars running ahead of it, the way it's going to go.)
				local s = (now * 0.9 + k / 3) % 1
				local ahead = Vespera.spin(way, h.turn * (0.25 + s * 0.7))
				p.Size = V(0.7, 0.08, h.reach * 0.86)
				p.CFrame = CFrame.lookAt(at, at + ahead) * CF(0, y + 0.02, -h.reach * 0.5)
				p.Transparency = (if t < 1 then 0.55 + s * 0.45 else 0.75 + s * 0.25) + gone
			else
				local s = (now * 1.2 + k / #marks) % 1
				p.Size = V(h.wide * 0.66, 0.08, 1)
				p.CFrame = cf * CF(0, 0.07, -s * h.reach)
				p.Transparency = 0.25 + 0.75 * math.abs(s * 2 - 1) ^ 3 + gone
			end
		end
		if light then
			-- (A wall of light, low enough to jump.)
			local on = t >= 1 and gone == 0
			light.Size = V(h.wide * 0.5, 2.6, h.reach)
			light.CFrame = cf * CF(0, 1.3, -h.reach / 2)
			light.Transparency = if on then 0.3 + math.sin(now * 30) * 0.08 else 1
			base.Transparency = if on then 0.4 else base.Transparency
		end
	end, function()
		if not h.turn then
			Effects.streak(at + V(0, 3, 0), at + h.look * h.reach + V(0, 3, 0), VIOLET, 5, 0.5)
			Effects.streak(at + V(0, 4, 0), at + h.look * h.reach + V(0, 4, 0), TEAL, 2, 0.4)
		end
	end, 0.32
end

-- A wave running out. (Low: jump it.)
local WAVE = 30
function DRAW.ring(h, use, y)
	local at = world(h.at)
	local first = use("disc", ROSE, 0.7)
	local bars = {}
	for k = 1, WAVE do
		bars[k] = use("bar", if k % 2 == 0 then HOT else VIOLET, 1)
	end
	local speed = h.speed or 30
	return function(now, t)
		if t < 1 then
			-- (Gathering under her first.)
			local s = (t * 3) % 1
			disc(first, at, 16 * (1 - s) + 3, y)
			first.Transparency = 0.45 + s * 0.3
			return
		end
		first.Transparency = 1
		local far = (now - h.lands) * speed
		local long = 2 * math.pi * math.max(1, far) / WAVE * 1.12
		for k, p in bars do
			local a = k / WAVE * math.pi * 2
			local spot = V(math.sin(a) * far, 0, math.cos(a) * far)
			local on = Domain.flat(h.at + spot) <= Domain.RADIUS + 1
			p.Size = V(long, 1.7 + math.sin(now * 14 + k * 2) * 0.25, 1.1)
			p.CFrame = CF(at + spot + V(0, 0.8, 0)) * A(0, a, 0) * A(-0.35, 0, 0)
			p.Transparency = if on then 0.2 else 1
		end
	end, function()
		Effects.ring(at + V(0, 0.6, 0), WHITE, 26, 0.35)
		Effects.bits(at + V(0, 0.6, 0), { HOT, VIOLET }, 8, 22, 0.6, 0.5)
	end, 0
end

-- A light she has taken and thrown: a star on its way to somebody, a ring round their feet, and another
-- closing on it. When the two meet, it lands: that's when to swing. (Gold: it's somewhere to be.)
local FEET, FAR = 4.4, 17
HazardView.source = function(): Vector3 -- (where it comes from. Set by Controllers/Court)
	return world(V(0, 12, 0))
end
function DRAW.light(h, use, y)
	local inner, shine = use("disc", GOLD, 0.8), use("petal", GOLD, 0.6)
	local star = use("petal", WHITE, 0)
	local rays, still, moving, trail = {}, {}, {}, {}
	for k = 1, 4 do
		rays[k] = use("bar", GOLD_, 0.1)
		trail[k] = use("petal", GOLD, 0.3)
	end
	for k = 1, 16 do
		still[k] = use("bar", GOLD, 0.1)
		moving[k] = use("bar", GOLD_, 0.2)
	end
	-- (She takes it first, and then she throws it. One she has caught goes straight back.)
	local thrown = if (h.n or 1) > 1 then 0.2 else 0.42
	local early = Vespera.EARLY
	local function round(list: { BasePart }, at: Vector3, far: number, thick: number, high: number, fade: number, colour: Color3, now: number)
		local long = 2 * math.pi * far / #list * 0.7
		for k, p in list do
			local a = k / #list * math.pi * 2 + now * 0.8
			p.Size = V(long, 0.12, thick)
			p.CFrame = CF(at + V(math.sin(a) * far, high, math.cos(a) * far)) * A(0, a, 0)
			p.Transparency, p.Color = fade, colour
		end
	end
	local function burn(at: Vector3, size: number, now: number, fade: number)
		star.Size, star.CFrame, star.Transparency = V(size, size, size), CF(at), fade
		local wide = size * (1.7 + math.sin(now * 22) * 0.15)
		shine.Size, shine.CFrame, shine.Transparency = V(wide, wide, wide), CF(at), 0.62 + fade * 0.38
		for k, p in rays do
			p.Size = V(size * 0.16, size * (if k % 2 == 0 then 4.4 else 3), size * 0.16)
			p.CFrame = CF(at) * A(now * 2 + k * 0.8, now * 1.3 + k * math.pi / 4, k * math.pi / 4)
			p.Transparency = 0.15 + fade * 0.85
		end
	end
	return function(now, t)
		local chest, from = world(h.at) + V(0, 3, 0), HazardView.source()
		local back = sent[h.id]
		local at, size, fade = chest, 2.2, 0
		if back then
			local x = math.clamp((now - back.at) / back.time, 0, 1)
			at = chest:Lerp(from - V(0, 4.5, 0), x * x) + V(0, math.sin(x * math.pi) * 5, 0)
			size = 3
		elseif t < thrown then
			at, size = from, 0.4 + 2.2 * t / thrown
		else
			local x = math.min(1, (t - thrown) / (1 - thrown))
			at = from:Lerp(chest, x) + V(0, math.sin(x * math.pi) * 6, 0)
			-- (It waits on them for as long as a swing still counts.)
			fade = if t > 1 then math.clamp((now - h.ends) / 0.3, 0, 1) else 0
		end
		burn(at, size, now, fade)
		for k, p in trail do
			-- (What it leaves behind: each a little further back along the way it came.)
			local on = back ~= nil or (t >= thrown and t < 1)
			local s = size * (0.8 - k * 0.15)
			p.Size = V(s, s, s)
			p.CFrame = CF(at + (if back then chest - from else from - chest).Unit * k * 1.5)
			p.Transparency = if on then 0.3 + k * 0.14 else 1
		end
		local soon = h.lands - now
		if back or t > 1 and soon < -0.25 then
			inner.Transparency = 1
			for k = 1, 16 do
				still[k].Transparency, moving[k].Transparency = 1, 1
			end
			return
		end
		local floor = world(h.at)
		local ready = soon <= early
		disc(inner, floor, FEET * 2, y)
		inner.Color, inner.Transparency = if ready then WHITE else GOLD, if ready then 0.35 else 0.82
		round(still, floor, FEET, if ready then 0.9 else 0.5, y + 0.05, 0.05, if ready then WHITE else GOLD, 0)
		round(moving, floor, FEET + (FAR - FEET) * math.max(0, 1 - t), 0.7, y + 0.08, if t < 1 then 0.1 + 0.5 * (1 - t) else 1, GOLD_, now)
	end, function() end, 0.35
end

---------------------------------------------------------------------------------------------------
-- All of them
---------------------------------------------------------------------------------------------------
-- (`edge` belongs to the floor itself: Views/DomainView.)
function HazardView.add(h: Hazard)
	local draw = if h.answers then DRAW.light elseif h.share then DRAW.share else DRAW[h.shape]
	if not draw or shown[h.id] then
		return
	end
	count += 1
	local parts: { { any } } = {}
	local function use(kind: string, colour: Color3, fade: number): BasePart
		local p = take(kind, colour, fade)
		if p.Material ~= NEON then
			p.Material = NEON
		end
		table.insert(parts, { kind, p } :: { any })
		return p
	end
	-- (Never two at the same height, or they'd flicker where they cross.)
	local step, land, tail = draw(h, use, FLOOR + (count % 9) * 0.012)
	shown[h.id] = { h = h, step = step, land = land, parts = parts, landed = false, tail = tail }
end

local function drop(id: number)
	local s = shown[id]
	sent[id] = nil
	if s then
		shown[id] = nil
		for _, p in s.parts do
			put(p[1], p[2])
		end
	end
end

-- She's stopped: whatever hadn't landed never will. (A light on its way back to her still gets there.)
function HazardView.hush()
	for id in shown do
		if not sent[id] then
			drop(id)
		end
	end
end

-- Somebody has sent a light back: it's there in this long.
function HazardView.answered(id: number, now: number, time: number)
	if shown[id] then
		sent[id] = { at = now, time = math.max(0.1, time) }
	end
end
-- Nobody did. Returns where it was.
function HazardView.unanswered(id: number): Vector3?
	local s = shown[id]
	local at = if s then world(s.h.at) else nil
	drop(id)
	return at
end

-- Her guard is down: a gold ring round her, as far as a swing reaches, with bars running in to it. (`at`: nil
-- when it isn't.)
local INVITE, EDGE = 13, 22
local asked: { { any } } = {}
function HazardView.invite(at: Vector3?, now: number)
	if not at then
		for _, p in asked do
			put(p[1], p[2])
		end
		table.clear(asked)
		return
	end
	if #asked == 0 then
		asked[1] = { "disc", take("disc", GOLD, 0.8) }
		for k = 2, 1 + EDGE + 4 do
			asked[k] = { "bar", take("bar", GOLD, 0.1) }
		end
	end
	local floor = V(at.X, Domain.CENTRE.Y, at.Z)
	local pulse = 0.5 + 0.5 * math.sin(now * 9)
	disc(asked[1][2], floor, INVITE * 2, FLOOR)
	asked[1][2].Transparency = 0.76 + pulse * 0.1
	for k = 2, #asked do
		local p = asked[k][2]
		local own = k <= 1 + EDGE
		-- (The edge goes round; the other four run in from outside it.)
		local a = if own then k / EDGE * math.pi * 2 + now * 0.5 else k * math.pi / 2 + math.pi / 4
		local s = (now * 1.5) % 1
		local far = if own then INVITE else INVITE + 7 - s * 6
		p.Size = if own then V(2 * math.pi * INVITE / EDGE * 0.7, 0.14, 0.6 + pulse * 0.3) else V(4.2, 0.2, 1.1)
		p.CFrame = CF(floor + V(math.sin(a) * far, FLOOR + 0.08, math.cos(a) * far)) * A(0, a, 0)
		p.Transparency = if own then 0.08 else 0.1 + s * 0.8
	end
end

-- Set by Controllers/Court: something has just landed.
HazardView.onLand = function(_h: Hazard) end

-- `whereIs`: where somebody is standing, for what follows them.
function HazardView.step(now: number, whereIs: (string) -> Vector3?)
	for id, s in shown do
		local h = s.h
		if h.who and now < (if h.answers then h.ends else h.lands) and not sent[id] then
			local at = whereIs(h.who)
			if at then
				h.at = V(at.X - Domain.CENTRE.X, 0, at.Z - Domain.CENTRE.Z)
			end
		end
		if now >= h.lands and not s.landed then
			s.landed = true
			s.land()
			HazardView.onLand(h)
		end
		local back = sent[id]
		if back and now >= back.at + back.time or not back and now >= h.ends + s.tail and now >= h.lands + s.tail then
			drop(id)
		else
			s.step(now, if h.lands > h.from then math.max(0, (now - h.from) / (h.lands - h.from)) else 1)
		end
	end
end

-- Is this spot about to be hit? Returns the soonest thing that would. (`at`: in the world.)
function HazardView.over(at: Vector3, now: number): Hazard?
	local here = at - Domain.CENTRE
	local best: Hazard? = nil
	for _, s in shown do
		local h = s.h
		if now < h.ends and h.damage > 0 and not h.answers and h.shape ~= "ring" and Vespera.inside(h, here, now) and (not best or h.lands < best.lands) then
			best = h
		end
	end
	return best
end

function HazardView.count(): number
	local n = 0
	for _ in shown do
		n += 1
	end
	return n
end

function HazardView.clear()
	table.clear(shown)
	table.clear(sent)
	table.clear(asked)
	for _, list in spare do
		table.clear(list)
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return HazardView
