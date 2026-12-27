--!strict
-- The big words over a cocoon that's opening: what kind it is and how rare that is, slammed in one kind
-- after another; and what's stamped beside them once it's settled (how lucky, golden, starlit).
-- Controllers/Reveal says what and when; this has the motion.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Short = require(ReplicatedStorage.Shared.Short)
local Look = require(script.Parent.Look)

local Headline = {}

local SLAM = 0.17 -- from half as big again down to its size
local COUNT = 0.34 -- the odds running up to a new number
local GONE = 0.18

type Stamp = { frame: Frame, scale: UIScale, words: TextLabel, beams: Frame, age: number, on: boolean }
local small = false
local head: Frame? = nil
local size, name, odds = nil :: any, nil :: any, nil :: any
local stamps: { [string]: Stamp } = {}
local age, going = 0, -1 -- since the last slam; since it began to go (-1: it isn't)
local from, to, counted = 0, 0, 1 -- the odds: from this to this, and how far along
local dull = false
local lead = ""

-- The size a stamp comes in at: too big, and down past its own.
local function slam(t: number, big: number): number
	local x = math.clamp(t / SLAM, 0, 1)
	return if x < 1 then big + (0.94 - big) * x * x else 1 - 0.06 * math.max(0, 1 - (t - SLAM) / 0.12)
end

-- `g`: what it's put on. `wide`: how wide that is.
function Headline.mount(g: GuiBase2d, wide: number, phone: boolean)
	small = phone
	local h = Look.box(g, "Headline", UDim2.fromOffset(if small then 420 else 760, if small then 92 else 170), UDim2.new(0.5, 0, 0, if small then 10 else 26))
	h.AnchorPoint = Vector2.new(0.5, 0)
	h.ZIndex = 8
	h.Visible = false
	head = h
	local inner = Look.box(h, "Words", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.42))
	inner.AnchorPoint = Vector2.new(0.5, 0.42)
	size = Instance.new("UIScale")
	size.Parent = inner
	name = Look.text(inner, "Kind", if small then 48 else 88, true)
	Look.outline(name, if small then 4 else 7)
	odds = Look.text(inner, "Odds", if small then 25 else 42, true)
	odds.Position = UDim2.fromOffset(0, if small then 54 else 98)
	Look.outline(odds, if small then 3 else 5)
	table.clear(stamps)
	-- (Either side of the words, a little below them, each at its own small tilt.)
	local w, high = if small then 158 else 250, if small then 40 else 62
	local out = math.min(if small then 236 else 372, wide / 2 - w / 2 - 14)
	for what, side in { luck = -1, finish = 1 } :: { [string]: number } do
		local f = Look.box(g, "Stamp" .. what, UDim2.fromOffset(w, high), UDim2.new(0.5, side * out, 0, if small then 112 else 176))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Rotation = side * 5
		f.ZIndex = 8
		f.Visible = false
		local s = Instance.new("UIScale")
		s.Parent = f
		local beams = Look.beams(f, "Beams", if small then 210 else 330, UDim2.fromScale(0.5, 0.5), Look.WHITE, 7)
		beams.ZIndex = 1
		local face = Look.box(f, "Face", UDim2.fromScale(1, 1), nil, Look.WHITE)
		face.ZIndex = 2
		Look.round(face, if small then 12 else 18)
		Look.edge(face, Look.INK, if small then 3 else 5)
		local t = Look.text(face, "Words", if small then 21 else 33, true)
		t.Size = UDim2.fromScale(1, 1)
		Look.outline(t, if small then 2.5 else 4)
		stamps[what] = { frame = f, scale = s, words = t, beams = beams, age = 0, on = false }
	end
end

local function count(n: number)
	odds.Text = lead .. Short.count(n)
end

-- This kind now. `one`: one in how many cocoons is (nil for what never turns up by chance).
function Headline.say(rarity: string, one: number?)
	local h = head
	if not h then
		return
	end
	local c, about = Palette.Rarity[rarity], Config.Rarities[rarity]
	h.Visible = true
	age, going, dull = 0, -1, false
	name.Text = string.upper(rarity)
	name.TextColor3 = Look.WHITE
	Look.shade(name, Palette.shade(c.main, 0.55), Palette.shade(c.main, 0.02))
	odds.TextColor3 = Look.bright(c.main)
	name.TextTransparency, odds.TextTransparency = 0, 0
	if one then
		lead = "1 in "
		from, to, counted = one, one, 1
		count(one)
	else
		odds.Text = if about.event then "Only from " .. about.event else "Only in season"
		counted = 1
		to = 0
	end
end
-- The same kind, but rarer than that: the number runs up to it. (From nothing, for a kind that has no
-- number of its own.)
function Headline.odds(one: number?)
	if head and one and to > 0 and one > to then
		from, to, counted = to, one, 0
	end
	age = math.min(age, SLAM * 0.5)
end
-- It's stopped, and the light has gone out of it.
function Headline.stall()
	dull = true
end

function Headline.stamp(what: "luck" | "finish", text: string, colour: Color3)
	local s = stamps[what]
	if s then
		s.on, s.age = true, 0
		s.words.Text = text
		local face = s.frame:FindFirstChild("Face") :: Frame
		Look.shade(face, Palette.shade(colour, 0.12), Palette.shade(colour, -0.32))
		for _, b in s.beams:GetChildren() do
			if b:IsA("Frame") then
				b.BackgroundColor3 = colour
			end
		end
	end
end

-- The words go, and what's stamped stays.
function Headline.fade()
	if going < 0 then
		going = 0
	end
end
function Headline.clear()
	if head then
		head.Visible = false
	end
	going = -1
	for _, s in stamps do
		s.on, s.frame.Visible = false, false
	end
end

-- `shrink`: 1 as it is, 0 gone (everything leaves together).
function Headline.step(dt: number, shrink: number?)
	local h = head
	if not h then
		return
	end
	local k = math.max(0.02, shrink or 1)
	if h.Visible then
		age += dt
		if going >= 0 then
			going += dt
			if going >= GONE then
				h.Visible, going = false, -1
			end
		end
		local out = if going >= 0 then 1 - math.clamp(going / GONE, 0, 1) ^ 2 else 1
		size.Scale = math.max(0.02, slam(age, 1.55) * out * k * (if dull then 0.94 else 1))
		local faint = if dull then 0.45 else 0
		name.TextTransparency, odds.TextTransparency = faint, faint
		if counted < 1 then
			counted = math.min(1, counted + dt / COUNT)
			-- (By as many times over, not by as much: 1 in 2 to 1 in 9,500 is all noughts at the end.)
			count(from * (to / from) ^ (1 - (1 - counted) ^ 2))
		end
	end
	for _, s in stamps do
		if s.on then
			s.age += dt
			s.frame.Visible = true
			s.scale.Scale = math.max(0.02, slam(s.age, 2) * k)
			s.beams.Rotation += dt * 24
		end
	end
end

return Headline
