--!strict
-- The intro (about six seconds): a gold hairline draws across the centre, "Maison Noir" settles
-- in beneath it in the house serif, the credit fades up beneath, the copyright sits in the corner.
-- Fonts load first (with a time limit, so it can never hang or blink), it fits the smallest
-- phone at its widest frame, any tap or key skips it, and it leaves nothing behind.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Caps = require(ReplicatedStorage.Shared.Caps)
local Fade = require(script.Parent.Fade)
local Root = require(script.Parent.Root)

local Intro = {}

local NAME = "The Maison"

local function tween(obj: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, delay: number?): Tween
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, delay or 0), goal)
	t:Play()
	return t
end

-- A black cover shown straight away so the world never flashes before the intro.
local cover = Instance.new("Frame")
cover.Name = "Cover"
cover.BackgroundColor3 = Brand.Colours.nearBlack
cover.BorderSizePixel = 0
cover.Size = UDim2.fromScale(1, 1)
cover.ZIndex = 1
cover.Parent = Root.intro

-- Whether the intro (or its black cover) is still over the screen.
local playing = true

function Intro.playing(): boolean
	return playing
end

function Intro.play(onShown: (() -> ())?)
	playing = true
	local size = Root.size()
	local group = Instance.new("Frame")
	group.Name = "Intro"
	group.BackgroundTransparency = 1
	group.Size = UDim2.fromScale(1, 1)
	group.ZIndex = 2
	group.Parent = Root.intro

	-- The name as the web edition sets it: "Maison Noir" in the house serif, a gold hairline above
	-- it, the credit in spaced capitals beneath. Sized so the widest frame still fits a phone.
	local textSize = math.floor(math.clamp(size.X * 0.105, 34, 96))

	local word = Instance.new("TextLabel")
	word.Name = "Name"
	word.AnchorPoint = Vector2.new(0.5, 0.5)
	word.Position = UDim2.new(0.5, 0, 0.5, -textSize * 0.1)
	word.Size = UDim2.fromOffset(size.X, textSize * 1.3)
	word.BackgroundTransparency = 1
	word.FontFace = Brand.Fonts.display
	word.TextSize = textSize
	word.TextColor3 = Brand.Colours.bone
	word.TextTransparency = 1
	word.Text = NAME
	word.Parent = group
	local grow = Instance.new("UIScale")
	grow.Scale = 1.06
	grow.Parent = word
	local letters = { word }

	local line = Instance.new("Frame")
	line.Name = "Hairline"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0.5, -textSize * 0.82)
	line.Size = UDim2.fromOffset(0, 1)
	line.BackgroundColor3 = Brand.Colours.gold
	line.BorderSizePixel = 0
	line.Parent = group
	local lineFade = Instance.new("UIGradient")
	lineFade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	lineFade.Parent = line

	local credit = Instance.new("TextLabel")
	credit.Name = "Credit"
	credit.AnchorPoint = Vector2.new(0.5, 0)
	credit.Position = UDim2.new(0.5, 0, 0.5, textSize * 0.62)
	credit.Size = UDim2.fromOffset(size.X * 0.9, 24)
	credit.BackgroundTransparency = 1
	credit.FontFace = Brand.Fonts.body
	credit.TextSize = math.max(12, math.floor(textSize * 0.16))
	credit.TextColor3 = Brand.Colours.smoke
	credit.TextTransparency = 1
	local spaced = {}
	for _, cp in utf8.codes(Caps(Brand.Credit)) do
		local ch = utf8.char(cp)
		table.insert(spaced, if ch == " " then "  " else ch)
	end
	credit.Text = table.concat(spaced, " ")
	credit.Parent = group

	local copyright = Instance.new("TextLabel")
	copyright.Name = "Copyright"
	copyright.AnchorPoint = Vector2.new(1, 1)
	copyright.Position = UDim2.new(1, -20, 1, -16)
	copyright.Size = UDim2.fromOffset(200, 18)
	copyright.BackgroundTransparency = 1
	copyright.FontFace = Brand.Fonts.body
	copyright.TextSize = 13
	copyright.TextXAlignment = Enum.TextXAlignment.Right
	copyright.TextColor3 = Brand.Colours.dim
	copyright.TextTransparency = 1
	copyright.Text = Brand.copyright()
	copyright.Parent = group

	-- Load the intro's fonts first, but never wait more than 2.5 seconds.
	local loaded = false
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ letters[1], credit, copyright })
		end)
		loaded = true
	end)
	local limit = os.clock() + 2.5
	while not loaded and os.clock() < limit do
		task.wait()
	end

	if onShown then
		onShown()
	end

	local skipped = false
	local finished = false
	local skipConn = UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1 then
			skipped = true
		end
	end)

	local function wait(seconds: number): boolean
		local untilTime = os.clock() + seconds
		while os.clock() < untilTime do
			if skipped then
				return false
			end
			task.wait()
		end
		return not skipped
	end

	local function sequence()
		if not wait(0.3) then
			return
		end
		tween(line, 1.1, { Size = UDim2.fromOffset(math.min(size.X * 0.3, 360), 1) }, Enum.EasingStyle.Quint)
		if not wait(0.6) then
			return
		end
		tween(grow, 2.6, { Scale = 1 }, Enum.EasingStyle.Quint)
		tween(word, 1.6, { TextTransparency = 0 }, Enum.EasingStyle.Sine)
		if not wait(1.8) then
			return
		end
		tween(credit, 1.0, { TextTransparency = 0 }, Enum.EasingStyle.Sine)
		if not wait(0.4) then
			return
		end
		tween(copyright, 1.0, { TextTransparency = 0 }, Enum.EasingStyle.Sine)
		if not wait(2.4) then
			return
		end
	end
	-- Whatever happens in the sequence, the intro ends: a failed step finishes it at once.
	task.spawn(function()
		pcall(sequence)
		finished = true
	end)

	-- And never longer than this, so the house can't be left behind a black screen.
	local deadline = os.clock() + 9
	while not finished and not skipped and os.clock() < deadline do
		task.wait()
	end
	skipConn:Disconnect()
	local fade = Fade.to(group, TweenInfo.new(if skipped then 0.35 else 0.7, Enum.EasingStyle.Sine), 1)
	tween(cover, if skipped then 0.5 else 0.9, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	fade.Completed:Wait()
	group:Destroy()
	playing = false
end

-- (Build 121) The opening cutscene, five seconds, before the Home Screen: TYLER'S VAULT PRESENTS
-- over a warm gold glow and drifting gold dust, then BECOME THE RICHEST GUEST rising in gold with a
-- sweep of light across it. It plays over whatever is beneath (the Home Screen comes up under it),
-- a tap skips it after the first second and a half, and it never lasts more than seven seconds.
Intro.CUTSCENE_SECONDS = 5
Intro.GROUP = "TYLER'S VAULT"
Intro.TITLE_TOP = "BECOME THE"
Intro.TITLE = "RICHEST GUEST"
Intro.TAGLINE = "Steal it.  Stack it.  Flex it."

function Intro.cutscene(onDone: (() -> ())?)
	playing = true
	cover.Visible = true
	cover.BackgroundTransparency = 0
	local size = Root.size()
	local group = Instance.new("Frame")
	group.Name = "Cutscene"
	group.BackgroundTransparency = 1
	group.Size = UDim2.fromScale(1, 1)
	group.ZIndex = 2
	group.Parent = Root.intro
	-- A warm glow from the middle of the screen, black at the edges.
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1.4, 1.4)
	glow.BackgroundColor3 = Color3.fromRGB(64, 46, 18)
	glow.BackgroundTransparency = 1
	glow.ZIndex = 1
	glow.Parent = group
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.75), NumberSequenceKeypoint.new(1, 1) })
	gg.Parent = glow
	-- Gold dust drifting up.
	local dust = {}
	for i = 1, 26 do
		local d = Instance.new("Frame")
		d.Name = "Dust"
		d.BorderSizePixel = 0
		local px = math.random(2, 4)
		d.Size = UDim2.fromOffset(px, px)
		d.Position = UDim2.new(math.random(), 0, 1, math.random(0, 200))
		d.BackgroundColor3 = if i % 3 == 0 then Color3.fromRGB(255, 240, 200) else Brand.Colours.gold
		d.BackgroundTransparency = 0.2 + math.random() * 0.5
		d.ZIndex = 2
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = d
		d.Parent = group
		table.insert(dust, d)
	end
	local big = math.floor(math.clamp(size.X * 0.085, 30, 92))
	local function label(name: string, text: string, sizePx: number, colour: Color3, y: number, font: Font?): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.new(0.5, 0, 0.5, y)
		l.Size = UDim2.fromOffset(math.floor(size.X * 0.96), math.floor(sizePx * 1.3))
		l.BackgroundTransparency = 1
		l.FontFace = font or Brand.Fonts.heavy
		l.TextSize = sizePx
		l.TextColor3 = colour
		l.TextTransparency = 1
		l.TextStrokeTransparency = 1
		l.Text = text
		l.ZIndex = 3
		l.Parent = group
		return l
	end
	local spaced = function(text: string): string
		local out = {}
		for _, cp in utf8.codes(text) do
			table.insert(out, utf8.char(cp))
		end
		return table.concat(out, " ")
	end
	-- Beat one: the group.
	local brand = label("Group", spaced(Intro.GROUP), math.floor(big * 0.72), Color3.fromRGB(242, 226, 184), -big * 0.2)
	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.BorderSizePixel = 0
	rule.AnchorPoint = Vector2.new(0.5, 0.5)
	rule.Position = UDim2.new(0.5, 0, 0.5, big * 0.38)
	rule.Size = UDim2.fromOffset(0, 1)
	rule.BackgroundColor3 = Brand.Colours.gold
	rule.ZIndex = 3
	rule.Parent = group
	local presents = label("Presents", spaced("PRESENTS"), math.max(12, math.floor(big * 0.17)), Brand.Colours.smoke, big * 0.62, Brand.Fonts.bodyBold)
	-- Beat two: the title.
	local top = label("TitleTop", Intro.TITLE_TOP, math.floor(big * 0.42), Brand.Colours.bone, -big * 0.78)
	local title = label("Title", Intro.TITLE, big, Color3.new(1, 1, 1), 0)
	local metal = Instance.new("UIGradient")
	metal.Rotation = 90
	metal.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 214)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(232, 190, 104)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 104, 40)),
	})
	metal.Parent = title
	local titleScale = Instance.new("UIScale")
	titleScale.Scale = 0.92
	titleScale.Parent = title
	local tag = label("Tagline", Intro.TAGLINE, math.max(13, math.floor(big * 0.22)), Brand.Colours.gold, big * 0.78, Brand.Fonts.displayItalic)
	local sheen = Instance.new("Frame")
	sheen.Name = "Sheen"
	sheen.BorderSizePixel = 0
	sheen.AnchorPoint = Vector2.new(0.5, 0.5)
	sheen.Position = UDim2.new(-0.2, 0, 0.5, 0)
	sheen.Size = UDim2.fromOffset(math.floor(big * 0.9), math.floor(big * 1.6))
	sheen.Rotation = 18
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BackgroundTransparency = 1
	sheen.ZIndex = 4
	local sg = Instance.new("UIGradient")
	sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
	sg.Parent = sheen
	sheen.Parent = group

	local started = os.clock()
	local skipped = false
	local skipConn = UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if os.clock() - started > 1.5 and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1) then
			skipped = true
		end
	end)
	local function wait(seconds: number): boolean
		local untilTime = os.clock() + seconds
		while os.clock() < untilTime do
			if skipped then
				return false
			end
			task.wait()
		end
		return not skipped
	end
	local function sequence()
		pcall(function()
			require(script.Parent.Parent.Sound).play("shimmerFall", 0.7)
		end)
		tween(glow, 1.2, { BackgroundTransparency = 0.15 }, Enum.EasingStyle.Sine)
		for _, d in dust do
			tween(d, 4.6 + math.random() * 1.2, { Position = UDim2.new(d.Position.X.Scale + (math.random() - 0.5) * 0.08, 0, -0.1, 0) }, Enum.EasingStyle.Linear)
		end
		tween(brand, 0.9, { TextTransparency = 0 }, Enum.EasingStyle.Sine, 0.15)
		tween(rule, 1.0, { Size = UDim2.fromOffset(math.floor(math.min(size.X * 0.28, 300)), 1) }, Enum.EasingStyle.Quint, 0.3)
		tween(presents, 0.8, { TextTransparency = 0 }, Enum.EasingStyle.Sine, 0.6)
		if not wait(2.1) then
			return
		end
		-- The group lifts away; the title rises in.
		tween(brand, 0.45, { TextTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, -big * 0.6) }, Enum.EasingStyle.Quad)
		tween(rule, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		tween(presents, 0.45, { TextTransparency = 1 }, Enum.EasingStyle.Quad)
		if not wait(0.35) then
			return
		end
		pcall(function()
			require(script.Parent.Parent.Sound).play("regalFanfare", 0.8)
		end)
		tween(top, 0.6, { TextTransparency = 0 }, Enum.EasingStyle.Sine)
		tween(title, 0.7, { TextTransparency = 0 }, Enum.EasingStyle.Sine, 0.1)
		tween(titleScale, 2.2, { Scale = 1 }, Enum.EasingStyle.Quint, 0.1)
		tween(tag, 0.8, { TextTransparency = 0 }, Enum.EasingStyle.Sine, 0.7)
		if not wait(0.8) then
			return
		end
		sheen.BackgroundTransparency = 0
		tween(sheen, 0.9, { Position = UDim2.new(1.2, 0, 0.5, 0) }, Enum.EasingStyle.Quad)
		wait(Intro.CUTSCENE_SECONDS - 2.1 - 0.35 - 0.8)
	end
	local finished = false
	task.spawn(function()
		pcall(sequence)
		finished = true
	end)
	local deadline = os.clock() + 7
	while not finished and not skipped and os.clock() < deadline do
		task.wait()
	end
	skipConn:Disconnect()
	local fade = Fade.to(group, TweenInfo.new(0.6, Enum.EasingStyle.Sine), 1)
	tween(cover, 0.7, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	fade.Completed:Wait()
	group:Destroy()
	cover.Visible = false
	playing = false
	if onDone then
		onDone()
	end
end

-- Removes the cover without the intro (Studio, and respawns never replay it).
function Intro.clear()
	cover.BackgroundTransparency = 1
	cover.Visible = false
	playing = false
end

return Intro
