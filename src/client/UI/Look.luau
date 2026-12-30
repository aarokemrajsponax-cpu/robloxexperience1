--!strict
-- How every screen looks: one set of colours, two fonts, and the few shapes everything is made of.
-- Rounded: windows and cards are dark glass with a line of light along the top, and anything you can press
-- has a darker lip under it, grows a little under the mouse and sinks when it's pressed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Palette = require(ReplicatedStorage.Shared.Palette)

local Look = {}

Look.INK = Palette.Ink
Look.DEEP = Palette.Deep
Look.WHITE = Palette.White
Look.CREAM = Palette.Cream
Look.SOFT = Color3.fromRGB(214, 222, 236)
Look.FADED = Color3.fromRGB(62, 72, 96) -- quiet text on cream
Look.LILAC = Color3.fromRGB(207, 200, 242) -- quiet text on a menu's dark cards
Look.VIOLET = Color3.fromRGB(116, 82, 230) -- the menus' own colour: their header, and the buttons that open them
Look.NIGHT = Color3.fromRGB(50, 45, 98) -- a menu's window, from the top...
Look.NIGHTEST = Color3.fromRGB(23, 21, 52) -- ...to the foot
Look.LIGHT = Color3.fromRGB(198, 194, 250) -- the light along the edge of glass
Look.GOOD = Palette.Lime
Look.BAD = Palette.Red
Look.GOLD = Palette.Gold

function Look.rarity(name: string?): Color3
	local r = Palette.Rarity[name or ""]
	return if r then r.main else Look.WHITE
end

-- The same colour, light enough to read on a dark card.
function Look.bright(c: Color3): Color3
	local light = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	return c:Lerp(Look.WHITE, math.clamp((0.72 - light) / (1.001 - light), 0.15, 0.75))
end

-- "show" for anything said out loud: titles, buttons, numbers. The plain one for reading.
function Look.font(show: boolean?): Font
	return if show then Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular) else Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold)
end

-- How big everything is drawn: bigger on a big screen, and in a small window laid out the way it is on
-- a phone, so that it all still fits and can be read. Set by Main, before anything is put up; every
-- screen is then laid out in the room Look.fit says there is.
Look.scale = 1
Look.room = Vector2.new(1280, 662) -- (what it last said)
function Look.fit(room: Vector2, touch: boolean): (number, Vector2)
	local x, y = room.X, room.Y
	local k: number
	local short = false
	if touch and math.min(x, y) < 500 then
		k, short = math.clamp(math.min(x / 844, y / 390), 0.92, 1.25), true
	elseif touch then
		k = math.clamp(math.min(x / 1080, y / 810), 0.9, 1.5)
	else
		local m = math.min(x / 1280, y / 720)
		short = m < 0.84
		k = if short then math.max(0.6, math.min(x / 844, y / 390)) elseif m > 1 then 1 + (m - 1) * 0.8 else m
	end
	k = if math.abs(k - 1) < 0.02 then 1 else math.floor(k * 100 + 0.5) / 100
	-- (Under 500 either way is what the screens take for a phone's layout.)
	Look.room = Vector2.new(x / k, if short then math.min(y / k, 480) else y / k)
	return k, Look.room
end

-- How wide words come out: each letter's width in the two fonts, in hundredths of the font's size, from
-- the space to the ~. (Roblox can be asked, but only later; and this way a screen can be checked without it.)
local WIDE = {
	{ 25, 27, 43, 75, 48, 84, 75, 21, 38, 38, 50, 53, 24, 43, 24, 53, 61, 41, 61, 61, 59, 53, 56, 56, 58, 56, 24, 24, 63, 48, 63, 51, 91, 76, 65, 68, 70, 64, 64, 71, 70, 26, 55, 64, 59, 87, 72, 78, 63, 83, 63, 58, 73, 73, 78, 100, 74, 69, 64, 35, 53, 35, 53, 83, 48, 60, 59, 52, 60, 57, 45, 58, 60, 26, 25, 54, 33, 85, 61, 60, 58, 58, 46, 49, 45, 61, 64, 79, 57, 60, 59, 38, 22, 38, 65 },
	{ 27, 25, 45, 60, 60, 94, 73, 24, 36, 36, 45, 60, 25, 43, 25, 31, 60, 60, 60, 60, 60, 60, 60, 60, 60, 60, 25, 25, 60, 60, 60, 46, 95, 74, 69, 68, 76, 60, 56, 74, 77, 28, 35, 66, 56, 87, 75, 78, 65, 78, 69, 63, 62, 74, 71, 111, 67, 62, 60, 35, 31, 35, 60, 50, 38, 55, 60, 47, 60, 54, 36, 60, 58, 26, 26, 54, 32, 88, 58, 58, 60, 60, 39, 49, 38, 58, 53, 85, 55, 53, 47, 39, 29, 39, 60 },
}
-- (TextSize is the height of a whole line, which is taller than the font's own size: measured on a phone.)
local OF = { 0.0085, 0.0076 }
function Look.wide(text: string, size: number, show: boolean?): number
	local list, sum = WIDE[if show then 1 else 2], 0
	for _, code in utf8.codes(text) do
		sum += list[code - 31] or 62
	end
	return sum * size * OF[if show then 1 else 2]
end

-- How many lines words take in so much room, broken between words like Roblox does; and the widest word.
local function lines(text: string, size: number, show: boolean?, room: number): (number, number)
	local count, widest = 0, 0
	for _, line in string.split(text, "\n") do
		count += 1
		local used = 0
		for _, word in string.split(line, " ") do
			local w, gap = Look.wide(word, size, show), if used > 0 then Look.wide(" ", size, show) else 0
			widest = math.max(widest, w)
			if used > 0 and used + gap + w > room then
				count += 1
				used = w
			else
				used += gap + w
			end
		end
	end
	return count, widest
end

-- (For a page that's one thing under another: how high words of TextSize `size` stand, that wide.)
function Look.tall(text: string, size: number, show: boolean?, room: number): number
	return (lines(text, size, show, room)) * size
end

-- The room something has on the screen, worked out from the sizes it and what it's in were given (so that
-- it's right while a window is still popping open). nil: it's not on a screen.
local function room(o: Instance): Vector2?
	if o:IsA("ScreenGui") then
		return Look.room
	elseif not o:IsA("GuiObject") then
		return nil
	elseif o.Name == "Stage" and o.Parent and o.Parent:IsA("ScreenGui") then
		return Look.room
	end
	local size = o.Size
	if size.X.Scale == 0 and size.Y.Scale == 0 then
		return Vector2.new(size.X.Offset, size.Y.Offset)
	end
	local over = if o.Parent then room(o.Parent) else nil
	return if over then Vector2.new(over.X * size.X.Scale + size.X.Offset, over.Y * size.Y.Scale + size.Y.Offset) else nil
end

-- Where something is on the screen, and how big: worked out from the top left of what every screen is
-- laid out in (all but the strip along the top, that's Roblox's). Where a window will be, that is,
-- not where it has got to while it opens. (What a list has set out in a row isn't known.)
function Look.place(o: Instance): (Vector2, Vector2)
	local over = o.Parent
	local g = if o:IsA("ScreenGui") then o elseif o.Name == "Stage" and over and over:IsA("ScreenGui") then over else nil
	if g then
		return Vector2.zero, if g.AbsoluteSize.X > 0 then g.AbsoluteSize / Look.scale else Look.room - Vector2.new(0, 58 / Look.scale)
	elseif not o:IsA("GuiObject") or not over then
		return Vector2.zero, Vector2.zero
	end
	local from, inside = Look.place(over)
	if over:IsA("ScrollingFrame") then
		from -= over.CanvasPosition
	end
	local size = Vector2.new(o.Size.X.Scale * inside.X + o.Size.X.Offset, o.Size.Y.Scale * inside.Y + o.Size.Y.Offset)
	local at = o.Position
	return from + Vector2.new(at.X.Scale * inside.X + at.X.Offset - o.AnchorPoint.X * size.X, at.Y.Scale * inside.Y + at.Y.Offset - o.AnchorPoint.Y * size.Y), size
end

-- No words are ever cut off: any that don't fit where they are come out smaller until they do. It sees to
-- itself, whatever is written, whenever it's written.
type Want = { size: number, last: number }
local wants: { [TextLabel]: Want } = {}
setmetatable(wants :: any, { __mode = "k" })
Look.least = 9 -- (never smaller than this)
-- Returns how much smaller they had to be: 1 is not at all.
function Look.settle(t: TextLabel): number
	if t.TextScaled then
		return 1
	end
	local w: Want = wants[t] or { size = t.TextSize, last = t.TextSize }
	wants[t] = w
	if t.TextSize ~= w.last then
		w.size = t.TextSize -- (somebody has asked for another size since)
	end
	local text = t.Text
	local r = if #text > 0 then room(t) else nil
	local size = w.size
	if r and r.X > 4 then
		local show = string.find(t.FontFace.Family, "Fredoka", 1, true) ~= nil
		if t.TextWrapped then
			while size > Look.least do
				local n, widest = lines(text, size, show, r.X - 1)
				if widest <= r.X and n * size <= math.max(r.Y, size) + 2 then
					break
				end
				size -= 1
			end
		else
			local widest = 0
			for _, line in string.split(text, "\n") do
				widest = math.max(widest, Look.wide(line, size, show))
			end
			if widest > r.X then
				size = math.max(Look.least, math.floor(size * r.X / widest * 2) / 2)
			end
		end
	end
	w.last = size
	if t.TextSize ~= size then
		t.TextSize = size
	end
	return size / w.size
end
local waiting: { TextLabel } = {}
local queued: { [TextLabel]: boolean } = {}
local function flush()
	local list = waiting
	waiting, queued = {}, {}
	for _, t in list do
		if t.Parent then
			Look.settle(t)
		end
	end
end
local function later(t: TextLabel)
	if not queued[t] then
		queued[t] = true
		table.insert(waiting, t)
		if #waiting == 1 then
			task.defer(flush)
		end
	end
end

-- A screen of its own, and what to put on it. `whole`: over the very edges too, behind the top bar.
function Look.gui(parent: Instance, name: string, order: number, whole: boolean?): (ScreenGui, GuiBase2d)
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	-- (Made by a script, a ScreenGui starts out as Global: a card's own words would be drawn under it.)
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = order
	if whole then
		g.IgnoreGuiInset = true
		g.ScreenInsets = Enum.ScreenInsets.None
	end
	g.Parent = parent
	if Look.scale == 1 then
		return g, g
	end
	local stage = Look.box(g, "Stage", UDim2.fromScale(1 / Look.scale, 1 / Look.scale))
	local s = Instance.new("UIScale")
	s.Scale = Look.scale
	s.Parent = stage
	return g, stage
end

function Look.round(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = if radius < 0 then UDim.new(0.5, 0) else UDim.new(0, radius)
	c.Parent = parent
	return c
end

function Look.edge(parent: Instance, colour: Color3?, thick: number?, fade: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = colour or Look.INK
	s.Thickness = thick or 2.5
	s.Transparency = fade or 0
	s.Parent = parent
	return s
end

function Look.shade(parent: Instance, from: Color3, to: Color3, turn: number?): UIGradient
	local g = parent:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient") -- (never two on one thing)
	g.Color = ColorSequence.new(from, to)
	g.Rotation = turn or 90
	g.Parent = parent
	return g
end

-- A colour's two ends, for white words to stand on: `top` and `foot` are how much darker each is. (Cream
-- made darker is the colour of mud. The one warm pale colour there is, Blessed's, is a sunrise instead:
-- peach coming down to rose.)
local PEACH, ROSE = Color3.fromRGB(248, 160, 98), Color3.fromRGB(206, 74, 126)
function Look.ends(colour: Color3, top: number, foot: number): (Color3, Color3)
	if colour.R > 0.8 and colour.G > 0.8 and colour.B < 0.8 then
		return Palette.shade(PEACH, top * 0.55), Palette.shade(ROSE, foot * 0.7)
	end
	return Palette.shade(colour, top), Palette.shade(colour, foot)
end
-- A card in one colour, deep enough for white words: lighter at the top. (With some of the window's own dark
-- in it, so that a dozen side by side still belong together.)
function Look.deep(parent: Instance, colour: Color3): UIGradient
	local top, foot = Look.ends(colour, -0.3, -0.74)
	return Look.shade(parent, top:Lerp(Look.NIGHT, 0.24), foot:Lerp(Look.NIGHTEST, 0.3))
end

-- Dark glass: a little of what's behind it comes through, with a soft edge, and light along the top. `radius`:
-- how round its corners are.
function Look.glass(f: GuiObject, radius: number, edge: Color3?, thick: number?, fade: number?): UIStroke
	Look.round(f, radius)
	Look.shade(f, Look.NIGHT, Look.NIGHTEST)
	f.BackgroundColor3 = Look.WHITE
	f.BackgroundTransparency = fade or 0.07
	Look.rim(f, radius)
	return Look.edge(f, edge or Look.LIGHT, thick or 1.5, if edge then 0.15 else 0.55)
end
function Look.rim(f: GuiObject, radius: number): Frame
	local r = Look.box(f, "Rim", UDim2.new(1, -radius * 2, 0, 1.5), UDim2.fromOffset(radius, 1), Look.WHITE)
	Look.shade(r, Look.WHITE, Look.WHITE, 0).Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) })
	return r
end

function Look.box(parent: Instance, name: string, size: UDim2, at: UDim2?, colour: Color3?, fade: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = at or UDim2.new()
	f.BackgroundColor3 = colour or Look.WHITE
	f.BackgroundTransparency = if colour then fade or 0 else 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function Look.panel(parent: Instance, name: string, fade: number?): Frame
	local f = Look.box(parent, name, UDim2.new(), nil, Look.INK, fade or 0.25)
	return f
end

function Look.text(parent: Instance, name: string, size: number, show: boolean?, colour: Color3?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.FontFace = Look.font(show)
	-- (The number is how big the letters should look. Roblox counts the whole line's height, so it's a bit more.)
	size = math.floor(size * (if show then 1.1 else 1.18) + 0.5)
	t.TextSize = size
	t.TextColor3 = colour or Look.WHITE
	t.Text = ""
	t.Size = UDim2.new(1, 0, 0, size + 6)
	t.Parent = parent
	wants[t] = { size = size, last = size }
	for _, what in { "Text", "TextSize", "TextWrapped", "Size" } do
		t:GetPropertyChangedSignal(what):Connect(function()
			later(t)
		end)
	end
	later(t)
	return t
end

function Look.outline(t: GuiObject, thick: number?, colour: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = colour or Look.INK
	s.Thickness = thick or 2
	s.Parent = t
	return s
end

-- A toy brick you can press: a bright face on a darker lip. `press` runs when it's let go inside.
-- The face sinks onto the lip while it's held. Returns the button and its face (for what's on it).
Look.sound = function(_name: string) end -- (set by Main, so this file needs no sounds)
Look.sounds = function(): number -- (and this: how many there have been)
	return 0
end
local GROW, SPRING, SETTLE = 1.05, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function brim(colour: Color3): Color3 -- round a brick: its own colour, nearly black
	return Palette.shade(colour, -0.68):Lerp(Look.INK, 0.45)
end
-- The mouse is on it: it grows about its own middle, and its edge lights up in its own colour. (One with a
-- size of its own that's always changing is left the size it is, and so is one in a list, where the rest
-- would be pushed along.) Hands back how to undo it.
local function lift(b: TextButton, face: Frame): () -> ()
	local edge, shade = b:FindFirstChildOfClass("UIStroke"), face:FindFirstChildOfClass("UIGradient")
	local dark = if edge then edge.Color else Look.INK
	if edge and shade then
		TweenService:Create(edge, SETTLE, { Color = shade.Color.Keypoints[1].Value:Lerp(Look.WHITE, 0.3) }):Play()
	end
	local parent = b.Parent
	local scale: UIScale? = nil
	local home, away = b.Position, b.Position
	if parent and not b:FindFirstChildOfClass("UIScale") and not parent:FindFirstChildOfClass("UIListLayout") then
		local s = Instance.new("UIScale")
		s.Name = "Hover"
		s.Parent = b
		scale = s
		local x, y = (b.AnchorPoint.X - 0.5) * (GROW - 1), (b.AnchorPoint.Y - 0.5) * (GROW - 1)
		away = home + UDim2.new(b.Size.X.Scale * x, b.Size.X.Offset * x, b.Size.Y.Scale * y, b.Size.Y.Offset * y)
		TweenService:Create(s, SPRING, { Scale = GROW }):Play()
		TweenService:Create(b, SPRING, { Position = away }):Play()
	end
	return function()
		if edge then
			TweenService:Create(edge, SETTLE, { Color = dark }):Play()
		end
		local s = scale
		if s then
			-- (Somebody may have moved it in the meantime: then that's where it lives now.)
			local at = b.Position
			if math.abs(at.X.Offset - home.X.Offset) <= math.abs(away.X.Offset - home.X.Offset) + 1.5 and math.abs(at.Y.Offset - home.Y.Offset) <= math.abs(away.Y.Offset - home.Y.Offset) + 1.5 then
				TweenService:Create(b, SETTLE, { Position = home }):Play()
			end
			TweenService:Create(s, SETTLE, { Scale = 1 }):Play()
			task.delay(0.14, function()
				s:Destroy()
			end)
		end
	end
end

function Look.brick(parent: Instance, name: string, size: UDim2, colour: Color3, press: (() -> ())?): (TextButton, Frame)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = Palette.shade(colour, -0.38)
	b.BorderSizePixel = 0
	b.Parent = parent
	Look.round(b, 14)
	Look.edge(b, brim(colour), 2)
	local face = Look.box(b, "Face", UDim2.new(1, 0, 1, -5), nil, Look.WHITE)
	Look.round(face, 14)
	Look.shade(face, Palette.shade(colour, 0.22), colour)
	-- (Light on the top of it, fading as it comes down.)
	local shine = Look.box(face, "Shine", UDim2.new(1, -6, 0.5, 0), UDim2.fromOffset(3, 2), Look.WHITE, 0.68)
	Look.round(shine, 12)
	Look.shade(shine, Look.WHITE, Look.WHITE).Transparency = NumberSequence.new(0, 1)
	local off: (() -> ())? = nil
	local function down(on: boolean)
		face.Position = UDim2.fromOffset(0, if on then 4 else 0)
	end
	b.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			down(true)
		elseif input.UserInputType == Enum.UserInputType.MouseMovement then
			Look.sound("hover")
			shine.BackgroundTransparency = 0.5
			if not off then
				off = lift(b, face)
			end
		end
	end)
	b.InputEnded:Connect(function(input: InputObject)
		down(false)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			shine.BackgroundTransparency = 0.68
			local undo = off
			off = nil
			if undo then
				undo()
			end
		end
	end)
	if press then
		b.Activated:Connect(function()
			-- (A click only when what it does makes no sound of its own: never two at once.)
			local before = Look.sounds()
			press()
			if Look.sounds() == before then
				Look.sound("press")
			end
		end)
	end
	return b, face
end

-- A brick with words on it.
function Look.button(parent: Instance, name: string, size: UDim2, colour: Color3, text: string, high: number, press: (() -> ())?): (TextButton, TextLabel)
	local b, face = Look.brick(parent, name, size, colour, press)
	local t = Look.text(face, "Does", high, true)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	Look.outline(t, if high > 24 then 3 else 2)
	return b, t
end

-- A heart, `size` across: two rounds and a square on its corner. (A letter for one comes out as whatever the
-- phone it's on thinks a heart looks like.)
function Look.heart(parent: Instance, name: string, size: number, colour: Color3): Frame
	local h = Look.box(parent, name, UDim2.fromOffset(size, size))
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	local a = 1 / 1.71
	for k, at in { Vector2.new(0, 0.03), Vector2.new(-a * 0.354, 0.03 - a * 0.354), Vector2.new(a * 0.354, 0.03 - a * 0.354) } do
		local p = Look.box(h, "Bit" .. k, UDim2.fromScale(a, a), UDim2.fromScale(0.5 + at.X, 0.5 + at.Y), colour)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		if k == 1 then
			p.Rotation = 45
		else
			Look.round(p, -1)
		end
	end
	return h
end
function Look.tint(heart: Frame, colour: Color3)
	for _, p in heart:GetChildren() do
		if p:IsA("Frame") then
			p.BackgroundColor3 = colour
		end
	end
end

-- Roblox's own mark for Robux, in front of a price on a button.
Look.ROBUX = utf8.char(0xE002)
function Look.robux(t: TextLabel)
	local size = t.TextSize
	local mark = Instance.new("TextLabel")
	mark.Name = "Robux"
	mark.BackgroundTransparency = 1
	mark.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
	mark.TextSize = math.floor(size * 0.95)
	mark.TextColor3 = Look.WHITE
	mark.Text = Look.ROBUX
	mark.Size = UDim2.fromOffset(size, size)
	mark.AnchorPoint = Vector2.new(1, 0.5)
	local half = Look.wide(t.Text, size, true) / 2
	t.Position += UDim2.fromOffset(math.floor(size * 0.5), 0)
	mark.Position = UDim2.new(0.5, math.floor(size * 0.5 - half - 2), 0.5, 0)
	mark.Parent = t.Parent
end

-- A dark strip along the foot of a brick for its name: white words on it can be read over anything.
function Look.label(face: Frame, text: string, high: number, size: number): TextLabel
	local strip = Look.box(face, "Strip", UDim2.new(1, 0, 0, high), UDim2.fromScale(0, 1), Look.INK, 0.28)
	strip.AnchorPoint = Vector2.new(0, 1)
	Look.round(strip, 12)
	local t = Look.text(strip, "Does", size, true)
	t.Size = UDim2.fromScale(1, 1)
	t.TextTruncate = Enum.TextTruncate.None
	t.Text = text
	Look.outline(t, 1.5)
	return t
end

-- Things side by side, or one under another.
function Look.line(parent: Instance, gap: number, down: boolean?, across: Enum.HorizontalAlignment?, up: Enum.VerticalAlignment?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.FillDirection = if down then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
	l.HorizontalAlignment = across or Enum.HorizontalAlignment.Center
	l.VerticalAlignment = up or Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, gap)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

-- Changes a brick's colour.
function Look.paint(b: TextButton, colour: Color3)
	b.BackgroundColor3 = Palette.shade(colour, -0.38)
	local face = b:FindFirstChild("Face")
	local g = face and face:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = ColorSequence.new(Palette.shade(colour, 0.22), colour)
	end
	local edge = b:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = brim(colour)
	end
end

-- Light turning slowly behind something won: thin beams in one colour, brightest at the middle. `turn` them
-- by setting its Rotation.
function Look.beams(parent: Instance, name: string, size: number, at: UDim2, colour: Color3, count: number?): Frame
	local f = Look.box(parent, name, UDim2.fromOffset(size, size), at)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	local n = count or 6
	for k = 1, n do
		local b = Look.box(f, "Beam" .. k, UDim2.fromScale(1, 0.1), UDim2.fromScale(0.5, 0.5), colour, 0)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Rotation = (k - 1) * 180 / n
		local fade = Look.shade(b, Look.WHITE, Look.WHITE, 0)
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	return f
end

-- A row of small studs: the mark on every panel.
function Look.studs(parent: Instance, count: number, size: number, colour: Color3, fade: number): Frame
	local row = Look.box(parent, "Studs", UDim2.fromOffset(count * size * 2 - size, size))
	for k = 0, count - 1 do
		local s = Look.box(row, "Stud", UDim2.fromOffset(size, size), UDim2.fromOffset(k * size * 2, 0), colour, fade)
		Look.round(s, 2)
	end
	return row
end

-- A small thing in 3D on a screen: a pet, a cocoon, a weapon, an icon. `build` puts it in the world
-- it's given, standing at the middle; `from` is where it's seen from.
function Look.model(parent: Instance, name: string, build: (world: WorldModel) -> (), from: Vector3, at: Vector3, fov: number?): ViewportFrame
	local v = Instance.new("ViewportFrame")
	v.Name = name
	v.BackgroundTransparency = 1
	v.Size = UDim2.fromScale(1, 1)
	v.Ambient = Color3.fromRGB(172, 176, 186)
	v.LightColor = Color3.fromRGB(255, 250, 240)
	v.LightDirection = Vector3.new(0.5, -1, 0.8)
	local world = Instance.new("WorldModel")
	world.Parent = v
	build(world)
	local camera = Instance.new("Camera")
	camera.FieldOfView = fov or 30
	camera.CFrame = CFrame.lookAt(from, at)
	camera.Parent = v
	v.CurrentCamera = camera
	v.Parent = parent
	return v
end

return Look
