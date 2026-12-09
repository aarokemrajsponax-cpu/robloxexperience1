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

-- (Build 121) The opening cutscene, five seconds, before the Home Screen. (Build 123) Now a
-- film's opening rather than a card: TYLER'S VAULT PRESENTS on black with drifting gold dust; then
-- the black thins and black bars close in top and bottom, so the house itself (the Home Screen's
-- first slow camera shot, already moving beneath) shows behind BECOME THE RICHEST GUEST as it rises
-- in gold with a sweep of light. At the end the title lifts away, the bars open and the house is
-- simply there: the Home Screen's words come up over the same shot, with no cut to black between.
-- A "Skip" key sits in the corner from the first moment (0.3 s), and any tap, click or key skips
-- it from then too. It never lasts more than seven seconds.
Intro.CUTSCENE_SECONDS = 5
Intro.SKIP_FROM = 0.3
Intro.GROUP = "TYLER'S VAULT"
Intro.TITLE_TOP = "BECOME THE"
Intro.TITLE = "RICHEST GUEST"
Intro.TAGLINE = "Steal it.  Stack it.  Flex it."
-- (How dark the black stays over the house behind the title: dark enough for the gold to read.)
Intro.THIN_COVER = 0.42

-- (Build 123) Set by the cutscene: whether it was skipped (for the Home Screen's quicker entrance).
Intro.skipped = false

function Intro.cutscene(onDone: (() -> ())?)
	playing = true
	Intro.skipped = false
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
	-- (Build 123) The film's black bars, top and bottom: off screen until the house shows through.
	local barH = math.floor(math.clamp(size.Y * 0.11, 36, 120))
	local function letterbox(name: string, top: boolean): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.AnchorPoint = Vector2.new(0, if top then 1 else 0)
		f.Position = if top then UDim2.new(0, 0, 0, 0) else UDim2.new(0, 0, 1, 0)
		f.Size = UDim2.new(1, 0, 0, barH)
		f.ZIndex = 5
		f.Parent = group
		-- A hair of gold along its inner edge.
		local hair = Instance.new("Frame")
		hair.Name = "Hair"
		hair.BorderSizePixel = 0
		hair.BackgroundColor3 = Brand.Colours.gold
		hair.BackgroundTransparency = 0.55
		hair.AnchorPoint = Vector2.new(0, if top then 1 else 0)
		hair.Position = if top then UDim2.fromScale(0, 1) else UDim2.fromScale(0, 0)
		hair.Size = UDim2.new(1, 0, 0, 1)
		hair.ZIndex = 5
		hair.Parent = f
		return f
	end
	local barTop = letterbox("BarTop", true)
	local barFoot = letterbox("BarFoot", false)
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
		l.TextStrokeColor3 = Color3.new(0, 0, 0)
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
	-- (Build 123) Skip, in plain sight from the first moment: bottom right, above the bar.
	local skipKey = Instance.new("TextButton")
	skipKey.Name = "Skip"
	skipKey.AutoButtonColor = false
	skipKey.AnchorPoint = Vector2.new(1, 1)
	skipKey.Position = UDim2.new(1, -18, 1, -14)
	skipKey.Size = UDim2.fromOffset(100, 38)
	skipKey.BackgroundColor3 = Color3.fromRGB(14, 12, 9)
	skipKey.BackgroundTransparency = 1
	skipKey.FontFace = Brand.Fonts.bodyBold
	skipKey.TextSize = 14
	skipKey.TextColor3 = Brand.Colours.bone
	skipKey.TextTransparency = 1
	skipKey.Text = "Skip  ›"
	skipKey.ZIndex = 8
	skipKey.Parent = group
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(1, 0)
	sc.Parent = skipKey
	local ss = Instance.new("UIStroke")
	ss.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ss.Color = Brand.Colours.gold
	ss.Thickness = 1
	ss.Transparency = 1
	ss.Parent = skipKey
	tween(skipKey, 0.4, { TextTransparency = 0, BackgroundTransparency = 0.25 }, Enum.EasingStyle.Sine, Intro.SKIP_FROM)
	tween(ss, 0.4, { Transparency = 0.45 }, Enum.EasingStyle.Sine, Intro.SKIP_FROM)
	skipKey.MouseEnter:Connect(function()
		tween(ss, 0.15, { Transparency = 0 }, Enum.EasingStyle.Quad)
	end)
	skipKey.MouseLeave:Connect(function()
		tween(ss, 0.15, { Transparency = 0.45 }, Enum.EasingStyle.Quad)
	end)
	local function skip()
		if not skipped and os.clock() - started >= Intro.SKIP_FROM then
			skipped = true
			Intro.skipped = true
			pcall(function()
				require(script.Parent.Parent.Sound).play("click", 0.5)
			end)
		end
	end
	skipKey.Activated:Connect(skip)
	local skipConn = UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1 then
			skip()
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
		if not wait(1.9) then
			return
		end
		-- The group lifts away; the black thins to show the house, the bars close in, the title rises.
		tween(brand, 0.45, { TextTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, -big * 0.6) }, Enum.EasingStyle.Quad)
		tween(rule, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		tween(presents, 0.45, { TextTransparency = 1 }, Enum.EasingStyle.Quad)
		tween(cover, 1.4, { BackgroundTransparency = Intro.THIN_COVER }, Enum.EasingStyle.Sine)
		tween(glow, 1.4, { BackgroundTransparency = 0.45 }, Enum.EasingStyle.Sine)
		tween(barTop, 0.9, { Position = UDim2.new(0, 0, 0, barH) }, Enum.EasingStyle.Quint)
		tween(barFoot, 0.9, { Position = UDim2.new(0, 0, 1, -barH) }, Enum.EasingStyle.Quint)
		if not wait(0.35) then
			return
		end
		pcall(function()
			require(script.Parent.Parent.Sound).play("regalFanfare", 0.8)
		end)
		tween(top, 0.6, { TextTransparency = 0, TextStrokeTransparency = 0.75 }, Enum.EasingStyle.Sine)
		tween(title, 0.7, { TextTransparency = 0, TextStrokeTransparency = 0.6 }, Enum.EasingStyle.Sine, 0.1)
		tween(titleScale, 2.2, { Scale = 1 }, Enum.EasingStyle.Quint, 0.1)
		tween(tag, 0.8, { TextTransparency = 0, TextStrokeTransparency = 0.75 }, Enum.EasingStyle.Sine, 0.7)
		if not wait(0.8) then
			return
		end
		sheen.BackgroundTransparency = 0
		tween(sheen, 0.9, { Position = UDim2.new(1.2, 0, 0.5, 0) }, Enum.EasingStyle.Quad)
		wait(Intro.CUTSCENE_SECONDS - 1.9 - 0.35 - 0.8 - 0.6)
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
	-- Out: the title lifts and fades, the bars open, the black goes; the house is already there.
	local out = if skipped then 0.35 else 0.75
	for _, l in { top, title, tag } do
		tween(l, out, { TextTransparency = 1, TextStrokeTransparency = 1, Position = l.Position - UDim2.fromOffset(0, math.floor(big * 0.35)) }, Enum.EasingStyle.Quad)
	end
	tween(barTop, out, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Quad)
	tween(barFoot, out, { Position = UDim2.new(0, 0, 1, 0) }, Enum.EasingStyle.Quad)
	tween(cover, out, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	local fade = Fade.to(group, TweenInfo.new(out, Enum.EasingStyle.Sine), 1)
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
