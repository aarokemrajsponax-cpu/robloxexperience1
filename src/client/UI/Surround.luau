--!strict
-- What closes in round the outside of the screen when something happens to this player all of a sudden:
-- colour in from every edge, and lines somebody might have drawn in a comic, all pointing at the middle. The
-- middle itself is always left clear, so nobody loses sight of what they're doing.
--
-- One colour, and it always means the same: red, it's going wrong (somebody's coming for you, somebody's got
-- yours); gold, it's going right (you got it back, it's yours). A surprise in the arena has its own.
--   burst  in like a slap, and gone again in under a second
--   glow   there for as long as it's asked for, frame by frame (the last few seconds of a round)
-- With Settings' "less shaking" on there are no lines, and half the colour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Look)

local Surround = {}
Surround.BAD, Surround.GOOD = Palette.Red, Palette.Yellow
Surround.calm = false
Surround.last = nil :: Color3? -- (for tests: the last burst there was)

local LINES = 44
local DEEP = 0.3 -- how far in the colour comes, of the shorter side
local SNAP = 0.06 -- seconds it takes to be all there

type Burst = { colour: Color3, much: number, long: number, age: number }
type Glow = { colour: Color3, much: number, asked: boolean }

local gui: ScreenGui? = nil
local edges: { Frame } = {}
local lines: { Frame } = {}
local random = Random.new(11)
local wide, high = 1280, 720
local burst: Burst? = nil
local glows: { [string]: Glow } = {}
local flick = 0

function Surround.mount(parent: Instance, screen: Vector2)
	if gui then
		gui:Destroy()
	end
	-- (Under everything there is to read or press.)
	local g, stage = Look.gui(parent, "Surround", -1, true)
	gui = g
	wide, high = screen.X / Look.scale, screen.Y / Look.scale
	local deep = math.min(wide, high) * DEEP
	table.clear(edges)
	table.clear(lines)
	for k, side in { { 0, 0, 0 }, { 0, 1, 180 }, { 1, 0, 90 }, { 1, 1, -90 } } do
		-- (Top, bottom; then the two sides.)
		local across = k <= 2
		local f = Look.box(stage, "Edge" .. k, if across then UDim2.new(1, 0, 0, deep) else UDim2.new(0, deep, 1, 0), if across then UDim2.fromScale(0, side[2]) else UDim2.fromScale(if k == 3 then 1 else 0, 0))
		f.AnchorPoint = if across then Vector2.new(0, side[2]) else Vector2.new(if k == 3 then 1 else 0, 0)
		f.Visible = false
		local fade = Instance.new("UIGradient")
		-- (Solid at the very edge, and gone well before the middle.)
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, 0.55), NumberSequenceKeypoint.new(1, 1),
		})
		fade.Rotation = if k == 1 then 90 elseif k == 2 then -90 elseif k == 3 then 180 else 0
		fade.Parent = f
		edges[k] = f
	end
	for k = 1, LINES do
		local f = Look.box(stage, "Line" .. k, UDim2.fromOffset(6, 100), nil, Look.WHITE)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Visible = false
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new(1, 0)
		fade.Parent = f
		lines[k] = f
	end
end

-- All round them, at once. (A small one never cuts a bigger one short.)
function Surround.burst(colour: Color3, much: number?, long: number?)
	local b, m = burst, much or 1
	Surround.last = colour
	if b and b.much * (1 - b.age / b.long) > m then
		return
	end
	burst = { colour = colour, much = m, long = long or 0.75, age = 0 }
end
-- And for as long as somebody goes on asking.
function Surround.glow(name: string, colour: Color3, much: number)
	local g: Glow = glows[name] or ({ colour = colour, much = 0, asked = true } :: Glow)
	glows[name] = g
	g.colour, g.asked = colour, true
	g.much = math.max(0, much)
end
function Surround.clear()
	burst = nil
	table.clear(glows)
end

function Surround.step(dt: number)
	if not gui then
		return
	end
	local colour, much, drawn = Palette.Red, 0, 0
	for name, g in glows do
		if g.much > much then
			colour, much = g.colour, g.much
		end
		if not g.asked then
			g.much -= dt * 3
			if g.much <= 0 then
				glows[name] = nil
			end
		end
		g.asked = false
	end
	local b = burst
	if b then
		b.age += dt
		if b.age >= b.long then
			burst = nil
		else
			local out = math.max(0, (b.age - SNAP) / (b.long - SNAP))
			local now = b.much * math.min(1, b.age / SNAP) * (1 - out * out)
			if now > much then
				colour, much = b.colour, now
			end
			drawn = if Surround.calm then 0 else now
		end
	end
	much = math.clamp(much, 0, 1) * (if Surround.calm then 0.5 else 1)
	for _, f in edges do
		f.Visible = much > 0.01
		f.BackgroundColor3 = colour
		f.BackgroundTransparency = 1 - much * 0.8
	end
	flick -= dt
	if flick > 0 and drawn > 0.04 then
		return
	end
	-- (Somewhere else a couple of dozen times a second: they're lines somebody drew, not things.)
	flick = 0.045
	for k, f in lines do
		f.Visible = drawn > 0.04
		if f.Visible then
			local a = (k + random:NextNumber(-0.42, 0.42)) / LINES * math.pi * 2
			local x, y = math.cos(a), math.sin(a)
			-- (From just outside the edge of the screen, whichever edge that is, and in towards the middle.)
			local edge = math.min(wide / 2 / math.max(1e-3, math.abs(x)), high / 2 / math.max(1e-3, math.abs(y))) + 20
			local long = 20 + (edge - 20) * random:NextNumber(0.16, 0.42) * (0.55 + 0.45 * drawn)
			local out = edge - long / 2
			-- (Mostly fine ones, and now and then a fat one.)
			local thick = 3 + 19 * random:NextNumber(0, 1) ^ 2.4
			f.Size = UDim2.fromOffset(thick, long)
			f.Position = UDim2.new(0.5, x * out, 0.5, y * out)
			f.Rotation = math.deg(a) - 90
			f.BackgroundColor3 = if k % 3 == 0 then Look.WHITE else colour
			f.BackgroundTransparency = 1 - drawn * random:NextNumber(0.6, 0.95)
		end
	end
end

return Surround
