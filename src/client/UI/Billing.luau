--!strict
-- What's over the picture while one of the owner's shows begins (Controllers/ShowScene), and as each part of
-- it does: the black edges of a film, what Orin says, the show's name slammed on, and a way out of it all.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Look)

local Billing = {}

local EDGE = 0.1 -- of the height, top and bottom
local SLAM = 0.14
local TYPE = 34 -- letters a second

local gui: ScreenGui? = nil
local stage: GuiBase2d
local wide, high, small = 1280, 720, false
local top: Frame, bottom: Frame, dark: Frame, leave: TextButton
local shut, want = 0, 0
local fade, fadeTo, fadeIn = 0, 0, 0.14
type Card = { frame: Frame, scale: UIScale, beams: Frame, name: TextLabel, tag: Frame, blown: number, age: number, life: number, y: number }
local card: Card? = nil
type Words = { frame: Frame, text: TextLabel, said: string, age: number }
local words: Words? = nil
local random = Random.new(8)
Billing.calm = false
-- The lines of a comic, all rushing at the middle of it.
type Rush = { frame: Frame, lines: { Frame }, left: number, long: number, much: number, turned: number }
local rush: Rush? = nil
Billing.onSkip = function() end -- (set by ShowScene)

-- (`screen`: how much room there is, as Look.fit gives it.)
function Billing.mount(parent: Instance, screen: Vector2)
	if gui then
		gui:Destroy()
	end
	card, words, rush = nil, nil, nil
	shut, want, fade, fadeTo = 0, 0, 0, 0
	local g, s = Look.gui(parent, "Billing", 42, true)
	gui, stage = g, s
	wide, high = screen.X, screen.Y
	small = math.min(wide, high) < 500
	top = Look.box(s, "Top", UDim2.fromScale(1, 0), nil, Color3.new(0, 0, 0))
	bottom = Look.box(s, "Bottom", UDim2.fromScale(1, 0), UDim2.fromScale(0, 1), Color3.new(0, 0, 0))
	bottom.AnchorPoint = Vector2.new(0, 1)
	top.ZIndex, bottom.ZIndex = 4, 4 -- (over the light behind a name)
	dark = Look.box(s, "Dark", UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0), 1)
	dark.ZIndex = 20
	-- (Out of the way in the corner, and big enough for a thumb.)
	local b, t = Look.button(s, "Skip", UDim2.fromOffset(if small then 92 else 118, if small then 44 else 50), Look.NIGHT, "SKIP", if small then 18 else 22, function()
		Billing.onSkip()
	end)
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = UDim2.new(1, if small then -58 else -28, 1, if small then -10 else -14)
	b.Visible = false
	b.ZIndex = 8
	t.TextColor3 = Look.WHITE
	leave = b
end

function Billing.edges(on: boolean)
	want = if on then 1 else 0
	if gui then
		leave.Visible = on
	end
end
-- To black (1) and back (0), over so many seconds.
function Billing.fade(to: number, seconds: number)
	fadeTo, fadeIn = to, math.max(0.01, seconds)
	if seconds <= 0 then
		fade = to
	end
end

-- `seconds` of them; `much`: how far in they come (1: nearly to the middle).
function Billing.lines(seconds: number, colour: Color3, much: number?)
	if not gui or Billing.calm then
		return
	end
	local old = rush
	if old then
		old.frame:Destroy()
	end
	local f = Look.box(stage, "Rush", UDim2.fromScale(1, 1), nil, Look.WHITE, 1)
	f.ZIndex = 2
	local list = {}
	for k = 1, if small then 20 else 30 do
		local holder = Look.box(f, "Way", UDim2.fromOffset(2, 2), UDim2.fromScale(0.5, 0.5), Look.WHITE, 1)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		local line = Look.box(holder, "Line", UDim2.fromOffset(10, 10), nil, if k % 3 == 0 then colour else Look.WHITE)
		line.AnchorPoint = Vector2.new(0, 0.5)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0.05) })
		g.Parent = line
		table.insert(list, holder)
	end
	rush = { frame = f, lines = list, left = seconds, long = seconds, much = much or 0.6, turned = -1 }
end

-- What he's saying: his name, and the words as he gets to them. nil: nothing.
function Billing.say(text: string?)
	local w = words
	if w then
		w.frame:Destroy()
		words = nil
	end
	if not gui or not text then
		return
	end
	local size = if small then 24 else 38
	local across = math.min(wide - 40, Look.wide(text, size * 1.1, true) + size * 1.6)
	local f = Look.box(stage, "Words", UDim2.fromOffset(across, size * 2.5), UDim2.new(0.5, 0, 1 - EDGE, if small then -8 else -18))
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.ZIndex = 5
	local who = Look.box(f, "Who", UDim2.fromOffset(Look.wide("ORIN", size * 0.6, true) + size * 0.9, size * 0.92), UDim2.fromScale(0.5, 0), Palette.Purple)
	who.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(who, -1)
	Look.edge(who, Look.INK, if small then 2 else 3)
	local n = Look.text(who, "Name", size * 0.6, true)
	n.Size = UDim2.fromScale(1, 1)
	n.Text = "ORIN"
	local t = Look.text(f, "Text", size, true)
	t.Size, t.Position = UDim2.new(1, 0, 0, size * 1.3), UDim2.fromOffset(0, size * 1.1)
	t.Text = text
	t.MaxVisibleGraphemes = 0
	Look.outline(t, if small then 3 else 5)
	words = { frame = f, text = t, said = text, age = 0 }
end
function Billing.talking(): boolean
	local w = words
	return w ~= nil and w.age * TYPE < #w.said
end

-- A name, slammed on: the show's own in the middle of the film, or (`part`) one part's, higher up and smaller.
-- `quick`: over a battle, for so many seconds. Smaller again, close under the clock, where the row of cocoons is (that
-- steps aside for it: Hud), with everybody in it still to be seen.
function Billing.title(name: string, line: string, colour: Color3, part: boolean?, quick: number?)
	if not gui then
		return
	end
	local old = card
	if old then
		old.frame:Destroy()
	end
	local size = if quick then (if small then 26 else 54) elseif part then (if small then 40 else 74) else (if small then 66 else 132)
	local TALL = 1.1 -- (letters come out a little bigger than asked for: Look.text)
	size = math.min(size, (wide - 60) / math.max(1, Look.wide(name, 100 * TALL, true)) * 100)
	local under = math.max(if small then 15 else 22, size * (if part then 0.34 else 0.26))
	under = math.min(under, (wide - 90) / math.max(1, Look.wide(line, 100 * TALL, true)) * 100)
	-- (Roblox draws no letters bigger than 100: past that it's all made at 90, and blown up.)
	local blown = math.max(1, size / 90)
	size, under = size / blown, under / blown
	local f = Look.box(stage, "Title", UDim2.fromOffset(wide / blown, size * 2), UDim2.fromScale(0.5, if quick then (if small then 0.42 else 0.31) elseif part then (if small then 0.34 else 0.3) else 0.4))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = f
	local beams = Look.beams(f, "Beams", size * (if part then 4.4 else 5.4), UDim2.fromScale(0.5, 0.36), colour, 7)
	local t = Look.text(f, "Name", size, true)
	t.Size, t.Position = UDim2.new(1, 0, 0, size * 1.1), UDim2.fromOffset(0, size * 0.1)
	t.Text = name
	t.Rotation = -2.5
	Look.shade(t, Look.WHITE, colour:Lerp(Look.WHITE, 0.25))
	Look.outline(t, math.max(3, size * 0.075))
	local tag = Look.box(f, "Tag", UDim2.fromOffset(Look.wide(line, under * TALL, true) + under * 1.5, under * 1.6), UDim2.new(0.5, 0, 0, size * 1.24), colour)
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.Rotation = -2.5
	Look.round(tag, if small then 8 else 10)
	Look.edge(tag, Look.INK, if small then 3 else 4)
	Look.deep(tag, colour)
	local l = Look.text(tag, "Line", under, true)
	l.Size = UDim2.fromScale(1, 1)
	l.Text = line
	Look.outline(l, if small then 2 else 3)
	card = { frame = f, scale = scale, beams = beams, name = t, tag = tag, blown = blown, age = 0, life = quick or (if part then 3 else 3.2), y = f.Position.Y.Scale }
end

function Billing.busy(): boolean
	return card ~= nil or want > 0
end
-- (All of it off at once.)
function Billing.clear()
	local c, w = card, words
	if c then
		c.frame:Destroy()
	end
	if w then
		w.frame:Destroy()
	end
	card, words = nil, nil
	local r = rush
	if r then
		r.frame:Destroy()
		rush = nil
	end
	Billing.edges(false)
end

function Billing.step(dt: number)
	if not gui then
		return
	end
	shut += math.clamp(want - shut, -dt / 0.3, dt / 0.2)
	local x = shut * shut * (3 - 2 * shut)
	top.Size, bottom.Size = UDim2.fromScale(1, EDGE * x), UDim2.fromScale(1, EDGE * x)
	fade += math.clamp(fadeTo - fade, -dt / fadeIn, dt / fadeIn)
	dark.BackgroundTransparency = 1 - fade
	dark.Visible = fade > 0.01
	local r = rush
	if r then
		r.left -= dt
		if r.left <= 0 then
			r.frame:Destroy()
			rush = nil
		else
			-- (A new lot of them every so often: that's what makes them rush.)
			local n = math.floor((r.long - r.left) * 18)
			if n ~= r.turned then
				r.turned = n
				local half = math.sqrt(wide * wide + high * high) / 2
				local off = math.min(1, r.left / 0.25)
				for k, holder in r.lines do
					local a = (k + random:NextNumber(-0.45, 0.45)) / #r.lines * 360
					local from = half * (1 - r.much * off * random:NextNumber(0.5, 1))
					holder.Rotation = a
					local line = holder:GetChildren()[1] :: Frame
					line.Position = UDim2.new(0, from, 0.5, 0)
					line.Size = UDim2.fromOffset(half * 1.05 - from, random:NextNumber(3, if small then 8 else 15) * off)
				end
			end
		end
	end
	local w = words
	if w then
		w.age += dt
		w.text.MaxVisibleGraphemes = if w.age * TYPE >= #w.said then -1 else math.floor(w.age * TYPE)
	end
	local c = card
	if c then
		c.age += dt
		local t = c.age / SLAM
		-- (From far too big to its size in a blink, a touch past it, and a shake as it lands.)
		local s = if t < 1 then 2.8 - 1.86 * t * t else 1 - 0.06 * math.max(0, 1 - (c.age - SLAM) / 0.12)
		local off = math.clamp((c.life - c.age) / 0.22, 0, 1)
		c.scale.Scale = c.blown * math.max(0.02, s * (0.4 + 0.6 * off) + (if off < 1 then 0 else math.min(0.05, c.age * 0.012)))
		local jolt = if t < 1 then 0 else math.max(0, 1 - (c.age - SLAM) / 0.22) * (if small then 5 else 10)
		c.frame.Position = UDim2.new(0.5, random:NextNumber(-jolt, jolt), c.y, random:NextNumber(-jolt, jolt) - (1 - off) * 40)
		c.beams.Rotation = c.age * 14
		-- (The line after it, sliding up from behind.)
		local k = math.clamp((c.age - 0.24) / 0.18, 0, 1)
		c.tag.Visible = k > 0
		c.tag.Position = UDim2.new(0.5, 0, 0, c.name.Size.Y.Offset * (0.7 + 0.43 * (1 - (1 - k) ^ 3)))
		if c.age >= c.life then
			c.frame:Destroy()
			card = nil
		end
	end
end

return Billing
