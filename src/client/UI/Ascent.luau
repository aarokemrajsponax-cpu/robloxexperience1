--!strict
-- What's on the screen while a cocoon's on its way up (Views/Ride) and as it's about to open (Views/Finale):
-- where it's got to, how high that is on a line right across the screen, and how lucky it is by now, a number
-- that gets a good deal bigger at every gate. Controllers/Reveal says what and when; this has the motion.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Short = require(ReplicatedStorage.Shared.Short)
local Look = require(script.Parent.Look)

local Ascent = {}

local SLAM = 0.16
-- What the luck is written in, a gate at a time.
local LUCKS = { Color3.fromRGB(236, 244, 255), Color3.fromRGB(126, 240, 130), Color3.fromRGB(92, 200, 255), Color3.fromRGB(190, 130, 255), Color3.fromRGB(255, 206, 60), Color3.fromRGB(255, 120, 50), Color3.fromRGB(255, 70, 120), Color3.fromRGB(255, 255, 255) }
Ascent.LUCKS = LUCKS

type Slam = { label: TextLabel, scale: UIScale, age: number, on: boolean, big: number }
local small = false
local root: Frame? = nil
local parts: { [string]: any } = {}
local slams: { [string]: Slam } = {}
local going = false

local function slam(g: Instance, name: string, size: number, at: UDim2, thick: number): Slam
	local t = Look.text(g, name, size, true)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = at
	t.Visible = false
	t.ZIndex = 8
	Look.outline(t, thick)
	local s = Instance.new("UIScale")
	s.Parent = t
	return { label = t, scale = s, age = 0, on = false, big = 1.7 }
end

function Ascent.mount(g: GuiBase2d, wide: number, phone: boolean)
	small = phone
	local f = Look.box(g, "Ascent", UDim2.fromScale(1, 1))
	f.ZIndex = 7
	f.Visible = false
	root = f
	-- (The line across, level with the cocoon, with how high it is at the end of it.)
	local line = Look.box(f, "Level", UDim2.new(1, 0, 0, if small then 2 else 3), UDim2.fromScale(0, 0.5), Look.WHITE, 0.25)
	local fade = Look.shade(line, Look.WHITE, Look.WHITE, 0)
	fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.36, 0.7), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(0.64, 0.7), NumberSequenceKeypoint.new(1, 0.1) })
	parts.line = line
	local high = Look.text(f, "Height", if small then 24 else 42, true)
	high.AnchorPoint = Vector2.new(1, 1)
	high.Position = UDim2.new(1, if small then -16 else -34, 0.5, if small then -2 else -4)
	high.Size = UDim2.new(0.46, 0, 0, if small then 32 else 54)
	high.TextXAlignment = Enum.TextXAlignment.Right
	Look.outline(high, if small then 3 else 5)
	parts.high = high
	-- (A pip for every gate there could be, up the left: how many there'll be, nobody knows.)
	local pips = {}
	for k = 1, 8 do
		local size = if small then 9 else 15
		local p = Look.box(f, "Pip" .. k, UDim2.fromOffset(size, size), UDim2.new(0, if small then 20 else 40, 0.5, (4.5 - k) * size * 1.75), Look.INK, 0.35)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Rotation = 45
		Look.round(p, if small then 2 else 3)
		Look.edge(p, Look.WHITE, if small then 1.5 else 2.5, 0.3)
		pips[k] = p
	end
	parts.pips = pips
	local most = wide - (if small then 40 else 120)
	slams.realm = slam(f, "Realm", if small then 30 else 58, UDim2.new(0.5, 0, 0, if small then 34 else 74), if small then 4 else 6)
	slams.luck = slam(f, "Luck", if small then 40 else 78, UDim2.new(0.5, 0, 1, if small then -54 else -112), if small then 5 else 8)
	slams.word = slam(f, "Word", if small then 50 else 104, UDim2.fromScale(0.5, 0.2), if small then 5 else 9)
	slams.odds = slam(f, "Chance", if small then 38 else 78, UDim2.fromScale(0.5, 0.84), if small then 5 else 8)
	slams.line = slam(f, "Said", if small then 32 else 62, UDim2.fromScale(0.5, 0.5), if small then 3 else 5)
	slams.odds.big, slams.word.big, slams.line.big = 1.45, 2.1, 1.12
	parts.most = most
end

local function say(s: Slam, text: string, colour: Color3, size: number?)
	s.label.Text = text
	s.label.TextColor3 = Look.WHITE
	Look.shade(s.label, colour:Lerp(Look.WHITE, 0.45), colour)
	s.label.Visible = true
	s.on, s.age = true, 0
	-- (Never off the sides, however many figures there are.)
	local wide = Look.wide(text, s.label.TextSize, true)
	s.scale.Scale = 1
	s.label:SetAttribute("Fits", math.min(1, (parts.most or 1000) / math.max(1, wide)) * (size or 1))
end

-- On its way.
function Ascent.begin()
	if root then
		root.Visible = true
	end
	going = true
	for _, s in slams do
		s.on, s.label.Visible = false, false
	end
	if slams.luck then
		slams.luck.label.Position = UDim2.new(0.5, 0, 1, if small then -54 else -112)
	end
	for _, p in parts.pips or {} do
		p.BackgroundColor3, p.BackgroundTransparency = Look.INK, 0.35
	end
	Ascent.level(nil, 0.5)
end
-- Where it's got to.
function Ascent.realm(name: string, colour: Color3)
	if slams.realm then
		say(slams.realm, name, colour)
	end
end
-- Through a gate: this lucky now. `k`: which one it was.
function Ascent.luck(times: number, k: number)
	local colour = LUCKS[math.clamp(k, 1, #LUCKS)]
	if slams.luck then
		say(slams.luck, "LUCK x" .. Short.exact(times), colour, 0.8 + 0.05 * k)
		local p = parts.pips[k]
		if p then
			p.BackgroundColor3, p.BackgroundTransparency = colour, 0
		end
	end
end
-- It's down: how lucky it is goes up to the top, out of the way of what there is to do, and stays there.
function Ascent.landed()
	local s = slams.luck
	if s and s.on then
		s.label.Position = UDim2.new(0.5, 0, 0, if small then 34 else 74)
		s.label:SetAttribute("Fits", math.min(0.7, (s.label:GetAttribute("Fits") :: number) * 0.72))
		s.age = 0
	end
end
-- How high, and where on the screen the line is (0 to 1 down it). nil: no line.
function Ascent.level(text: string?, y: number)
	if not parts.line then
		return
	end
	local on = text ~= nil
	parts.line.Visible, parts.high.Visible = on, on
	for _, p in parts.pips do
		p.Visible = on
	end
	if text then
		parts.high.Text = text
		parts.line.Position = UDim2.fromScale(0, y)
		parts.high.Position = UDim2.new(1, if small then -16 else -34, y, if small then -2 else -4)
	end
end
-- A word over it, the odds under it, or a line by itself in the middle. nil takes it away.
function Ascent.say(what: "word" | "odds" | "line", text: string?, colour: Color3?, size: number?)
	local s = slams[what]
	if s and text then
		say(s, text, colour or Palette.White, size)
	elseif s then
		s.on, s.label.Visible = false, false
	end
end
function Ascent.hide(what: "realm" | "luck" | "word" | "odds" | "line")
	local s = slams[what]
	if s then
		s.on, s.label.Visible = false, false
	end
end
function Ascent.clear()
	going = false
	if root then
		root.Visible = false
	end
end

function Ascent.step(dt: number)
	if not going then
		return
	end
	for name, s in slams do
		if s.on then
			s.age += dt
			local x = math.clamp(s.age / SLAM, 0, 1)
			local size = if x < 1 then s.big + (0.95 - s.big) * x * x else 1 - 0.05 * math.max(0, 1 - (s.age - SLAM) / 0.1)
			local fits = s.label:GetAttribute("Fits")
			s.scale.Scale = math.max(0.05, size * (if type(fits) == "number" then fits else 1))
			s.label.Rotation = if name == "word" or name == "luck" then -2.2 else 0
		end
	end
end

return Ascent
