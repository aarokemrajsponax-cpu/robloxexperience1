--!strict
-- How every screen looks: one set of colours, two fonts, and the few shapes everything is made of.
-- Chunky and rounded, with navy outlines and a darker lip under anything you can
-- press, so buttons look like toy bricks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)

local Look = {}

Look.INK = Palette.Ink
Look.DEEP = Palette.Deep
Look.WHITE = Palette.White
Look.CREAM = Palette.Cream
Look.SOFT = Color3.fromRGB(214, 222, 236)
Look.FADED = Color3.fromRGB(62, 72, 96) -- quiet text on cream
Look.TILE = Color3.fromRGB(80, 82, 126) -- a menu's button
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
	return k, Vector2.new(x / k, if short then math.min(y / k, 480) else y / k)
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
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(from, to)
	g.Rotation = turn or 90
	g.Parent = parent
	return g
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
	t.TextSize = size
	t.TextColor3 = colour or Look.WHITE
	t.Text = ""
	t.Size = UDim2.new(1, 0, 0, size + 6)
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = parent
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
	Look.edge(b)
	local face = Look.box(b, "Face", UDim2.new(1, 0, 1, -5), nil, Look.WHITE)
	Look.round(face, 14)
	Look.shade(face, Palette.shade(colour, 0.22), colour)
	local shine = Look.box(face, "Shine", UDim2.new(1, -14, 0, 3), UDim2.fromOffset(7, 4), Look.WHITE, 0.55)
	Look.round(shine, 2)
	local function down(on: boolean)
		face.Position = UDim2.fromOffset(0, if on then 4 else 0)
	end
	b.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			down(true)
		elseif input.UserInputType == Enum.UserInputType.MouseMovement then
			Look.sound("hover")
			shine.BackgroundTransparency = 0.15
		end
	end)
	b.InputEnded:Connect(function(input: InputObject)
		down(false)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			shine.BackgroundTransparency = 0.55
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
