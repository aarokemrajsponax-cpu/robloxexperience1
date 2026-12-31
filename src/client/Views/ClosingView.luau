--!strict
-- The ring that closes at the end of a battle (Shared/Closing), drawn: a wall of petals, sand or starlight, whichever
-- arena it is, turning as it comes in; a bright line along the floor under it; and, from well before it moves, dashes
-- on the floor where it'll stop. How big it is comes from the seconds left, so it's where the server has it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Closing = require(ReplicatedStorage.Shared.Closing)
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Surround = require(script.Parent.Parent.UI.Surround)

local C = Config.Closing
local ClosingView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TAU, NEON = math.pi * 2, Enum.Material.Neon
local PLAIN = Enum.Material.SmoothPlastic
local LOW, HIGH = 7, 30 -- studs: the thick part of the wall, and all of it
local GONE = 0.6 -- seconds it takes to sink away

-- The wall's colour in each arena, and what's flying round in it.
type Kind = { wall: Color3, line: Color3, bits: { Color3 }, size: Vector3, lit: boolean }
local KINDS: { [string]: Kind } = {
	Garden = { wall = Color3.fromRGB(238, 92, 158), line = Palette.Pink, bits = { Palette.Blossom, Palette.Pink, Palette.White }, size = V(1.5, 0.16, 1), lit = false },
	Oasis = { wall = Color3.fromRGB(222, 132, 44), line = Palette.Orange, bits = { Palette.SandLight, Color3.fromRGB(236, 178, 96), Palette.Orange }, size = V(0.9, 0.9, 0.9), lit = false },
	Observatory = { wall = Color3.fromRGB(92, 74, 214), line = Color3.fromRGB(150, 190, 255), bits = { Palette.White, Color3.fromRGB(150, 190, 255), Palette.Lilac }, size = V(0.6, 0.6, 0.6), lit = true },
}

type Bit = { part: BasePart, turn: number, high: number, out: number, speed: number }
type Drawn = {
	model: Model, kind: Kind,
	low: { BasePart }, high: { BasePart }, line: { BasePart }, dashes: { BasePart }, bits: { Bit },
	laid: number, floors: { number }, radius: number,
	leaving: number?, last: number,
}
local shown: Drawn? = nil
local turnAt = 0 -- which third of it is seen to this frame

function ClosingView.clear()
	if shown then
		shown.model:Destroy()
		shown = nil
	end
end

local function build(kind: Kind, few: boolean): Drawn
	local m = Instance.new("Model")
	m.Name = "Closing"
	local d: Drawn = { model = m, kind = kind, low = {}, high = {}, line = {}, dashes = {}, bits = {}, laid = -math.huge, floors = {}, radius = 0, leaving = nil, last = C.wide }
	local count = if few then 28 else 40
	for k = 1, count do
		d.low[k] = Kit.block(m, "Low", V(1, LOW, 0.6), CF(), kind.wall, { material = PLAIN, fade = 1, shadow = false })
		d.high[k] = Kit.block(m, "High", V(1, HIGH, 0.3), CF(), kind.wall, { material = PLAIN, fade = 1, shadow = false })
		d.line[k] = Kit.block(m, "Line", V(1, 0.5, 1.1), CF(), kind.line, { material = NEON, fade = 1, shadow = false })
		d.floors[k] = 0
	end
	for k = 1, 30 do
		local turn = k / 30 * TAU
		local x, z = math.cos(turn) * C.ring, math.sin(turn) * C.ring
		local y, shut = Room.ground(x, z)
		if not shut then
			table.insert(d.dashes, Kit.block(m, "Dash", V(3.6, 0.14, 0.9), CF(x, y + 0.16, z) * A(0, -turn - math.pi / 2, 0), kind.line, { material = NEON, fade = 1, shadow = false }))
		end
	end
	local random = Random.new(5)
	for k = 1, if few then 44 else 110 do
		local part = Kit.block(m, "Bit", kind.size * random:NextNumber(0.9, 1.9), CF(), kind.bits[k % #kind.bits + 1], { material = if kind.lit then NEON else PLAIN, fade = 1, shadow = false })
		table.insert(d.bits, { part = part :: BasePart, turn = random:NextNumber(0, TAU), high = random:NextNumber(0.5, HIGH * 0.8), out = random:NextNumber(-1.6, 2.2), speed = random:NextNumber(16, 30) })
	end
	m.Parent = Workspace
	return d
end

-- `left`: seconds of the battle there are to go (nil when there isn't one); `at`: where this player is.
function ClosingView.step(now: number, dt: number, left: number?, map: string, at: Vector3?, few: boolean)
	local on = left ~= nil and left <= C.warn
	local d = shown
	if not on then
		if d and not d.leaving then
			d.leaving = now
		end
	elseif not d or d.leaving then
		ClosingView.clear()
		d = build(KINDS[map] or KINDS.Garden, few)
		shown = d
	end
	if not d then
		return
	end
	local gone = if d.leaving then math.clamp((now - d.leaving) / GONE, 0, 1) else 0
	if gone >= 1 then
		ClosingView.clear()
		return
	end
	local time = left or 0
	local radius = if on then Closing.radius(time) or C.wide else d.last
	d.last = radius
	-- (It comes up out of the floor in the seconds before it moves, and sinks back at the end.)
	local up = (if on then math.clamp((C.from + 1.5 - time) / 1.5, 0, 1) else 1) * (1 - gone)
	local count = #d.low
	local wide = 2 * radius * math.tan(math.pi / count) - 0.06
	if math.abs(radius - d.radius) > 0.6 or now - d.laid > 0.5 then
		d.radius, d.laid = radius, now
		for k = 1, count do
			local turn = k / count * TAU
			d.floors[k] = (Room.ground(math.cos(turn) * radius, math.sin(turn) * radius))
			d.low[k].Size, d.high[k].Size, d.line[k].Size = V(wide, LOW, 0.6), V(wide, HIGH, 0.3), V(wide, 0.5, 1.1)
		end
	end
	local beat = 0.5 + 0.5 * math.sin(now * 5)
	turnAt += 1
	for k = 1, count do
		local turn = k / count * TAU
		local x, z = math.cos(turn) * radius, math.sin(turn) * radius
		local face = A(0, -turn - math.pi / 2, 0)
		local floor = d.floors[k]
		d.low[k].CFrame = CF(x, floor + LOW / 2 - (1 - up) * (LOW + 1), z) * face
		d.high[k].CFrame = CF(x, HIGH / 2 - (1 - up) * (HIGH + 1), z) * face
		d.line[k].CFrame = CF(x, floor + 0.25, z) * face
		-- (A slow ripple goes round it, so that it's never a plain sheet. A third of it each frame is plenty.)
		if (k + turnAt) % 3 == 0 then
			local ripple = 0.06 * math.sin(turn * 5 - now * 2.4)
			d.low[k].Transparency = 1 - up * (0.4 + ripple)
			d.high[k].Transparency = 1 - up * (0.36 + ripple * 0.7)
			d.line[k].Transparency = 1 - up
		end
	end
	for _, b in d.bits do
		b.turn += dt * b.speed / math.max(20, radius)
		local x, z = math.cos(b.turn) * (radius + b.out), math.sin(b.turn) * (radius + b.out)
		local bob = math.sin(now * 1.7 + b.turn * 9) * 1.4
		b.part.CFrame = CF(x, b.high * up + bob + d.floors[math.floor(b.turn / TAU * count) % count + 1], z) * A(now * 2 + b.high, b.turn, now * 1.3)
		b.part.Transparency = 1 - up
	end
	-- (Where it'll stop: there from the start, and brighter until it's got there.)
	local mark = if on then math.clamp((C.warn - time) / 1.2, 0, 1) * (if time > C.by then 0.75 + 0.25 * beat else 0.35) else 1 - gone
	for _, p in d.dashes do
		p.Transparency = 1 - mark
	end
	if on and at and Closing.outside(at, time) > 0 then
		Surround.glow("outside", Surround.BAD, 0.55 + 0.2 * beat)
	end
end

return ClosingView
