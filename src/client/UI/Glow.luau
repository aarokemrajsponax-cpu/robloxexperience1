--!strict
-- The glowing box round a line that says what to do: in a battle under the clock, and at home at the top. A
-- soft light outside its edge that comes and goes, and that flashes, with a little jump, when it says something
-- new. All in the one yellow (UI/Cue's): whatever's in it is for them to do.
-- It's a few empty frames, each with a wider and fainter edge than the last: made once, and left alone while
-- there's nothing to say. For whoever has asked for calm it's a steady light, and nothing jumps.

local Cue = require(script.Parent.Cue)
local Look = require(script.Parent.Look)
local Effects = require(script.Parent.Parent.Fx.Effects)

local Glow = {}

Glow.YELLOW = Cue.YELLOW
Glow.BEAT = 1.3 -- seconds from one glow to the next (and a bit less when it can't wait)
-- How far out each of them reaches, and how strong it is: a bright line close to the edge, and the light round it.
local RINGS = { { 0.24, 0.8 }, { 0.5, 0.3 }, { 0.75, 0.2 }, { 1, 0.13 } }
local FLASH = 0.4 -- seconds
local ARRIVE = 0.26

export type Box = { frames: { Frame }, edges: { UIStroke }, reach: number, says: string, new: boolean, age: number, beat: number }

-- How far out from the edge it reaches: what's beside it has to stop short of that.
function Glow.reach(small: boolean): number
	return if small then 11 else 18
end

-- One for this pill. `edge`: how thick the pill's own edge is (it starts where that ends).
function Glow.box(pill: GuiObject, small: boolean, edge: number): Box
	local b: Box = { frames = {}, edges = {}, reach = Glow.reach(small), says = "", new = false, age = 9, beat = 0 }
	for k, ring in RINGS do
		-- (Outside it, and empty: whatever's in a thing is drawn over it.)
		local f = Look.box(pill, "Glow", UDim2.new(1, edge * 2 - 1, 1, edge * 2 - 1), UDim2.fromScale(0.5, 0.5))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Visible = false
		Look.round(f, -1)
		b.frames[k], b.edges[k] = f, Look.edge(f, Glow.YELLOW, b.reach * ring[1], 1)
	end
	return b
end

-- Every frame. `says`: what's on the pill ("" when it isn't there); `loud`: how bright, from 0 (not at all) to 1.
-- Handed back: how big the pill should be just now, 1 being its size.
function Glow.step(b: Box, dt: number, says: string, loud: number): number
	-- (Numbers counting along in it aren't something new.)
	local about = string.gsub(says, "[%d:.,%$KMBT]+", "")
	if about ~= b.says then
		b.new, b.age = b.says == "", 0
		b.says = about
	end
	local on = says ~= "" and loud > 0
	if b.frames[1].Visible ~= on then
		for _, f in b.frames do
			f.Visible = on
		end
	end
	if says == "" then
		return 1
	end
	b.age += dt
	local calm = Effects.calm
	if on then
		b.beat = (b.beat + dt / (Glow.BEAT - 0.2 * math.clamp(loud, 0, 1))) % 1
		local breath = if calm then 0.6 else 0.5 + 0.5 * math.sin(b.beat * math.pi * 2)
		local flash = if calm then 0 else math.clamp(1 - b.age / FLASH, 0, 1)
		local strong = math.min(1, loud * (0.25 + 0.75 * breath) + flash)
		local colour = Glow.YELLOW:Lerp(Look.WHITE, flash * 0.7)
		for k, s in b.edges do
			s.Color = colour
			s.Transparency = 1 - math.min(1, RINGS[k][2] * strong * (1 + 0.6 * flash))
			s.Thickness = b.reach * RINGS[k][1] * (0.75 + 0.25 * math.max(breath, flash))
		end
	end
	if calm or b.age > FLASH then
		return 1
	elseif b.new then
		-- (In with a pop, and a touch too big before it settles.)
		local x = math.clamp(b.age / ARRIVE, 0, 1) - 1
		return math.max(0.3, 1 + 2.2 * x ^ 3 + 1.2 * x ^ 2)
	end
	return 1 + 0.12 * math.sin(b.age / FLASH * math.pi)
end

-- (For tests, and for whoever draws round it.) How brightly it's lit now.
function Glow.lit(b: Box): number
	return if b.frames[1].Visible then 1 - b.edges[1].Transparency else 0
end

-- A shine to pass over a button, `corner` round: a stripe of light, slantwise, from one side to the other.
function Glow.shine(face: GuiObject, corner: number): UIGradient
	local f = Look.box(face, "Gleam", UDim2.fromScale(1, 1), nil, Look.WHITE)
	Look.round(f, corner)
	local g = Look.shade(f, Look.WHITE, Look.WHITE, 24)
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.38, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(0.62, 1), NumberSequenceKeypoint.new(1, 1) })
	return g
end
-- Every frame: once across, and then nothing for a couple of seconds.
function Glow.sweep(g: UIGradient, now: number)
	local t = if Effects.calm then 1 else math.min(1, now % 2.6 / 0.7)
	g.Offset = Vector2.new(-1 + 2 * t, 0)
end

return Glow
