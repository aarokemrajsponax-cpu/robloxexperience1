--!strict
-- What the phone's own things look like: nothing like the game's. Black glass, plain letters, thin lines, and
-- no outlines, so that for as long as it's out it's a phone they're holding.

local Look = require(script.Parent.Parent.UI.Look)

local Skin = {}

local rgb = Color3.fromRGB
Skin.BLACK = rgb(11, 11, 13)
Skin.CARD = rgb(29, 29, 33)
Skin.LINE = rgb(46, 46, 52)
Skin.WHITE = rgb(246, 246, 248)
Skin.GREY = rgb(160, 160, 170)
Skin.RED = rgb(255, 56, 76)
Skin.BLUE = rgb(46, 140, 255)
Skin.AMBER = rgb(255, 196, 74)

type Weight = "Light" | "Medium" | "SemiBold" | "Bold" | "ExtraBold"
function Skin.text(parent: Instance, name: string, size: number, weight: Weight?, colour: Color3?): TextLabel
	local t = Look.text(parent, name, size, false, colour or Skin.WHITE)
	t.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", (Enum.FontWeight :: any)[weight or "SemiBold"])
	return t
end

-- (White words over a picture: a breath of dark round them, so they can be read on snow.)
function Skin.over(t: TextLabel, thick: number?): UIStroke
	local s = Look.outline(t, thick or 2, Skin.BLACK)
	s.Transparency = 0.72
	return s
end

-- A line from one point to another, in tenths of whatever it's in.
local function stroke(parent: Instance, size: number, ax: number, ay: number, bx: number, by: number, thick: number, colour: Color3)
	local dx, dy = (bx - ax) * size / 10, (by - ay) * size / 10
	local f = Look.box(parent, "Line", UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + thick, thick), UDim2.fromScale((ax + bx) / 20, (ay + by) / 20), colour)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Rotation = math.deg(math.atan2(dy, dx))
	Look.round(f, -1)
end
-- The few signs it uses, drawn thin.
function Skin.mark(parent: Instance, kind: string, size: number, colour: Color3?, thick_: number?): Frame
	local c = colour or Skin.WHITE
	local thick = thick_ or math.max(2, size * 0.13)
	local f = Look.box(parent, "Mark", UDim2.fromOffset(size, size), UDim2.fromScale(0.5, 0.5))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	if kind == "cross" then
		stroke(f, size, 1.4, 1.4, 8.6, 8.6, thick, c)
		stroke(f, size, 8.6, 1.4, 1.4, 8.6, thick, c)
	elseif kind == "back" then
		stroke(f, size, 6.6, 0.8, 2.6, 5, thick, c)
		stroke(f, size, 2.6, 5, 6.6, 9.2, thick, c)
	elseif kind == "next" then
		stroke(f, size, 3.4, 0.8, 7.4, 5, thick, c)
		stroke(f, size, 7.4, 5, 3.4, 9.2, thick, c)
	elseif kind == "play" then
		-- (Filled: three thick lines that meet, and one through the middle.)
		stroke(f, size, 2.8, 1.8, 2.8, 8.2, size * 0.2, c)
		stroke(f, size, 2.8, 1.8, 8.2, 5, size * 0.2, c)
		stroke(f, size, 2.8, 8.2, 8.2, 5, size * 0.2, c)
		stroke(f, size, 4.2, 5, 6.4, 5, size * 0.36, c)
	end
	return f
end
-- A sign to press: a quiet round of dark glass, in as much room as a thumb needs.
function Skin.key(parent: Instance, name: string, kind: string, press: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromOffset(46, 44)
	b.Parent = parent
	local disc = Look.box(b, "Disc", UDim2.fromOffset(34, 34), UDim2.fromScale(0.5, 0.5), Skin.BLACK, 0.5)
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(disc, -1)
	Skin.mark(disc, kind, 14)
	b.MouseEnter:Connect(function()
		disc.BackgroundTransparency = 0.3
	end)
	b.MouseLeave:Connect(function()
		disc.BackgroundTransparency = 0.5
	end)
	b.Activated:Connect(function()
		Look.sound("click")
		press()
	end)
	return b
end
-- A button with words on it: one flat colour, rounded right off.
function Skin.pill(parent: Instance, name: string, size: UDim2, colour: Color3, text: string, high: number, press: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	b.BackgroundColor3 = colour
	b.Size = size
	b.Parent = parent
	Look.round(b, -1)
	local t = Skin.text(b, "Text", high, "ExtraBold")
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	b.Activated:Connect(function()
		Look.sound("click")
		press()
	end)
	return b
end

-- A colour laid over something, more of it in one place than another. `keys`: { how far along, how see-through }.
function Skin.wash(parent: Instance, name: string, colour: Color3, turn: number, keys: { { number } }, z: number?): Frame
	local f = Look.box(parent, name, UDim2.fromScale(1, 1), nil, colour)
	f.ZIndex = z or 1
	local g = Instance.new("UIGradient")
	local list = {}
	for _, k in keys do
		table.insert(list, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	g.Transparency = NumberSequence.new(list)
	g.Rotation = turn
	g.Parent = f
	return f
end
-- What's out of focus behind something: a round with no edge to it. `y`, `size`: as parts of `high`, its
-- parent's height. `few`: on a phone, where there needn't be as many rings to it.
function Skin.blur(parent: Instance, name: string, high: number, x: UDim, y: number, size: number, colour: Color3, fade: number, few: boolean?)
	local wide = size * high
	local rings = math.clamp(math.floor(wide / (if few then 14 else 9)), 5, if few then 11 else 18)
	for k = 1, rings do
		-- (Each fainter than it looks: they add up to `fade` in the middle.)
		local s = wide * (1.42 - 0.92 * ((k - 1) / (rings - 1)) ^ 0.85)
		local f = Look.box(parent, name, UDim2.fromOffset(s, s), UDim2.new(x.Scale, x.Offset, 0, y * high), colour, fade ^ (1 / rings))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		Look.round(f, -1)
	end
end

-- Somebody's name, and then what they say, running on from it. Returns how high it came out.
function Skin.said(parent: Instance, name: string, who: string, text: string, size: number, x: number, y: number, room: number, colour: Color3?): number
	local function line(what: string, weight: Weight, c: Color3?, at: number): TextLabel
		local t = Skin.text(parent, name .. what, size, weight, c)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Position = UDim2.fromOffset(x + at, y)
		return t
	end
	local n = line("Who", "ExtraBold", nil, 0)
	n.Text = who
	local tall = n.TextSize
	local from = math.ceil(Look.wide(who, tall, false) * 1.05 + size * 0.36)
	n.Size = UDim2.fromOffset(from, tall)
	-- (As much of it as there's room for beside the name; and all the rest under that.)
	local first, rest = "", ""
	for _, word in string.split(text, " ") do
		local longer = if first == "" then word else first .. " " .. word
		if rest == "" and Look.wide(longer, tall, false) < room - from - 4 then
			first = longer
		else
			rest = if rest == "" then word else rest .. " " .. word
		end
	end
	local t = line("", "Medium", colour, from)
	t.Text = first
	t.Size = UDim2.fromOffset(room - from, tall)
	if rest == "" then
		return tall + 2
	end
	local r = line("Rest", "Medium", colour, 0)
	r.TextWrapped = true
	r.Text = rest
	local high = Look.tall(rest, tall, false, room - 4) + 2
	r.Position = UDim2.fromOffset(x, y + tall)
	r.Size = UDim2.fromOffset(room, high)
	return tall + high
end

return Skin
