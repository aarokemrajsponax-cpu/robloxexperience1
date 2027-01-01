--!strict
-- What the biggest blows do to the screen itself, for a quarter of a second: white cuts right across it, each with a
-- black edge, and ink thrown round the outside. They come in one after another, from every side, and they're thin:
-- the middle can always be seen through them, and there's never a screen full of white.
--
-- Made once, when the screen is, and used over and over. With Settings' "less shaking" on there's none of it.

local Look = require(script.Parent.Parent.UI.Look)
local Effects = require(script.Parent.Effects)
local Ink = require(script.Parent.Ink)

local Slashes = {}

local CUTS, SWIRLS = 11, 5
local IN, STAY, GO = 0.05, 0.05, 0.15 -- seconds: across, there, and thinned away
local LAP = 0.016 -- from one to the next
local AGAIN = 0.5 -- and from one lot of them to another, whoever's asking
local SPLASH = 0.36

type Cut = { frame: Frame, bars: { Frame }, at: number, thick: number, from: number }
type Swirl = { frame: Frame, strokes: { UIStroke }, turns: { UIGradient }, size: number, spin: number, thick: number }

local gui: ScreenGui? = nil
local cuts: { Cut } = {}
local swirls: { Swirl } = {}
local wide, high = 1280, 720
local cutting, inking = math.huge, math.huge -- how long each has been going
local many, splash = 0, 0
local random = Random.new()
Slashes.last = 0 -- (for tests: how many cuts there were, the last time)

-- (Sharp at both ends: three bars, one on another, each shorter and fatter than the last.)
type Bar = { long: number, thick: number, black: boolean }
local BARS: { Bar } = {
	{ long = 1, thick = 0.55, black = true }, { long = 1, thick = 0.24, black = false }, { long = 0.74, thick = 0.55, black = false }, { long = 0.42, thick = 1, black = false },
}
local ARCS = { { 0.05, 0.34 }, { 0.2, 0.7 }, { 0.32, 1 } }

function Slashes.mount(parent: Instance, screen: Vector2)
	if gui then
		gui:Destroy()
	end
	-- (Over the world, and under everything there is to read or press.)
	local g, stage = Look.gui(parent, "Slashes", -2, true)
	g.Enabled = false
	gui = g
	wide, high = screen.X / Look.scale, screen.Y / Look.scale
	table.clear(cuts)
	table.clear(swirls)
	cutting, inking = math.huge, math.huge
	for k = 1, SWIRLS do
		local f = Look.box(stage, "Swirl" .. k, UDim2.fromOffset(100, 100), UDim2.fromScale(0.5, 0.5))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundTransparency = 1
		f.Visible = false
		local s: Swirl = { frame = f, strokes = {}, turns = {}, size = 1, spin = 1, thick = 20 }
		for n, a in ARCS do
			local ring = Look.box(f, "Arc" .. n, UDim2.fromScale(1, 1))
			ring.BackgroundTransparency = 1
			Look.round(ring, -1)
			local stroke = Instance.new("UIStroke")
			stroke.Color = Ink.BLACK
			stroke.Parent = ring
			local fade = Instance.new("UIGradient")
			-- (Only one side of the circle: a third of the way round, and less for the fatter ones.)
			local edge = 1 - 0.5 * (1 - a[1])
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(edge - 0.02, 1), NumberSequenceKeypoint.new(edge + 0.03, 0.06), NumberSequenceKeypoint.new(1, 0.06),
			})
			fade.Parent = stroke
			s.strokes[n], s.turns[n] = stroke, fade
		end
		swirls[k] = s
	end
	for k = 1, CUTS do
		local f = Look.box(stage, "Cut" .. k, UDim2.fromOffset(100, 10))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundTransparency = 1
		f.Visible = false
		local bars = {}
		for n, b in BARS do
			local bar = Look.box(f, "Bar" .. n, UDim2.fromScale(b.long, b.thick), UDim2.fromScale(0.5, 0.5), if b.black then Ink.BLACK else Look.WHITE, 0)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.BackgroundTransparency = 0
			local fade = Instance.new("UIGradient")
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.16, 0), NumberSequenceKeypoint.new(0.84, 0), NumberSequenceKeypoint.new(1, 1),
			})
			fade.Parent = bar
			bars[n] = bar
		end
		cuts[k] = { frame = f, bars = bars, at = 0, thick = 10, from = 0 }
	end
end

-- So many cuts across everything. `fat`: 1 as usual.
function Slashes.cut(colour: Color3, count: number, fat: number?)
	if Effects.calm or not gui or cutting < AGAIN or not Effects.may() then
		return
	end
	many = math.clamp(count, 1, CUTS)
	Slashes.last = many
	cutting = 0
	local long = math.sqrt(wide * wide + high * high)
	local start = random:NextNumber(0, math.pi)
	for k, c in cuts do
		c.frame.Visible = false
		if k <= many then
			-- (One way and then nearly the other, and never straight through whoever it's about.)
			local a = start + k * 1.9416 + random:NextNumber(-0.16, 0.16)
			local off = (if k % 2 == 0 then 1 else -1) * high * (0.1 + 0.34 * ((k * 0.618) % 1))
			c.at = (k - 1) * LAP
			c.thick = (if k % 3 == 1 then 30 elseif k % 3 == 2 then 13 else 20) * (fat or 1) * high / 720
			c.from = if k % 2 == 0 then 1 else -1
			c.frame.Rotation = math.deg(a)
			c.frame.Position = UDim2.new(0.5, -math.sin(a) * off, 0.5, math.cos(a) * off)
			c.frame.Size = UDim2.fromOffset(long * random:NextNumber(0.8, 1.15), c.thick)
			for n = 2, #c.bars do
				c.bars[n].BackgroundColor3 = colour
			end
		end
	end
	gui.Enabled = true
end
-- Ink, thrown round the outside of it all.
function Slashes.ink(much: number?)
	if Effects.calm or not gui then
		return
	end
	splash, inking = much or 1, 0
	for k, s in swirls do
		s.size = high * (0.9 + 0.17 * k)
		s.spin = (if k % 2 == 0 then 1 else 0.7) * 200
		s.thick = (if k % 2 == 0 then 64 else 40) * splash * high / 720
		local off = random:NextNumber(-0.06, 0.06)
		s.frame.Position = UDim2.fromScale(0.5 + off, 0.5 + random:NextNumber(-0.05, 0.05))
		s.frame.Rotation = k * 137.5 + random:NextNumber(-20, 20)
		s.frame.Visible = false
	end
	gui.Enabled = true
end

function Slashes.step(dt: number)
	local g = gui
	if not g or not g.Enabled then
		return
	end
	local on = false
	if cutting < math.huge then
		cutting += dt
		for k = 1, many do
			local c = cuts[k]
			local t = cutting - c.at
			local showing = t >= 0 and t < IN + STAY + GO
			if c.frame.Visible ~= showing then
				c.frame.Visible = showing
			end
			on = on or t < IN + STAY + GO
			if showing then
				-- (Across, from one side; and then it's thinner and thinner, and longer.)
				local x, gone = math.clamp(t / IN, 0, 1), math.clamp((t - IN - STAY) / GO, 0, 1)
				local thin = (1 - gone) ^ 1.6
				for n, b in c.bars do
					local about = BARS[n]
					local w = about.long * (0.25 + 0.75 * x) * (1 + 0.12 * gone)
					b.Size = UDim2.new(w, 0, about.thick * thin, if about.black then math.ceil(c.thick * 0.75 * thin) else 0)
					b.Position = UDim2.fromScale(0.5 + c.from * (1 - x) * 0.4, 0.5)
				end
			end
		end
		if cutting >= AGAIN then
			cutting = math.huge
		end
		on = true
	end
	if inking < math.huge then
		inking += dt
		local u = inking / SPLASH
		for _, s in swirls do
			s.frame.Visible = u < 1
			if u < 1 then
				on = true
				local e = 1 - (1 - u) ^ 3
				local size = s.size * (0.92 + 0.55 * e)
				s.frame.Size = UDim2.fromOffset(size, size)
				for n, stroke in s.strokes do
					stroke.Thickness = math.max(0.5, s.thick * ARCS[n][2] * (1 - u) ^ 0.8 * math.min(1, 0.4 + u * 9))
					s.turns[n].Rotation = s.spin * e + n * 6
				end
			end
		end
		if u >= 1 then
			inking = math.huge
		end
	end
	if not on then
		g.Enabled = false
	end
end

function Slashes.clear()
	cutting, inking = math.huge, math.huge
	if gui and gui.Enabled then
		gui.Enabled = false
		for _, c in cuts do
			c.frame.Visible = false
		end
		for _, s in swirls do
			s.frame.Visible = false
		end
	end
end

return Slashes
