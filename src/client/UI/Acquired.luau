--!strict
-- (Build 110) The moment something bought becomes yours: the room dims, a soft halo blooms,
-- fine rays turn slowly behind a dark glass dome, the piece pops into the dome, a ring of light
-- pulses out from it and a few sparks drift away; under it, ACQUIRED, the name rising into place
-- with a band of light across it, and what it does, in the server's words.
--
-- Only ever shown once the server has said the purchase is done (a confirmed Gilt purchase in the
-- Boutique, a Robux receipt granted): never on the press of a key. One at a time; it waits for a
-- level-up or a haul that's showing. Tap anywhere (or Lovely) to close; it leaves by itself after
-- a few seconds. With the Movement setting at Still: no turning rays, sparks or pulse, only the
-- moment itself, fading in and out.
--
--   Acquired.show({ title = "Fromage de la Lune", line = "Mythic brainrot · in your squad",
--                   art = function(holder, size) ... end, tone = Color3 })

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Sound = require(script.Parent.Parent.Sound)
local Root = require(script.Parent.Root)
local Flourish = require(script.Parent.Flourish)

local Acquired = {}

export type Spec = {
	title: string,
	line: string?,
	kicker: string?,
	tone: Color3?,
	glyph: string?,
	art: ((holder: Frame, size: number) -> ())?,
	seconds: number?,
}

local CHAMPAGNE = Color3.fromRGB(242, 226, 184)
local GOLD = Color3.fromRGB(210, 178, 116)
local OBSIDIAN = Color3.fromRGB(12, 13, 16)
local PARCHMENT = Color3.fromRGB(207, 198, 180)

local player = Players.LocalPlayer
local current: Frame? = nil
local waiting = 0

local function screen(): ScreenGui?
	local gui = player:FindFirstChild("PlayerGui")
	if not gui then
		return nil
	end
	local existing = gui:FindFirstChild("MaisonAcquired")
	if existing and existing:IsA("ScreenGui") then
		return existing
	end
	local s = Instance.new("ScreenGui")
	s.Name = "MaisonAcquired"
	s.ResetOnSpawn = false
	s.IgnoreGuiInset = true
	s.DisplayOrder = 61
	s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	s.Parent = gui
	return s
end

local function round(f: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
end

local function disc(parent: Instance, name: string, size: number, colour: Color3, transparency: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = colour
	f.BackgroundTransparency = transparency
	f.BorderSizePixel = 0
	f.ZIndex = z
	round(f)
	f.Parent = parent
	return f
end

local function label(parent: Instance, name: string, words: string, size: number, font: Font, colour: Color3, y: number, height: number, width: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.new(0.5, 0, 0, y)
	l.Size = UDim2.fromOffset(width, height)
	l.Text = words
	l.TextSize = size
	l.FontFace = font
	l.TextColor3 = colour
	l.TextWrapped = true
	l.TextScaled = false
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.ZIndex = 8
	l.Parent = parent
	-- (Never cut off: a long name steps its size down until it fits its line.)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.MinTextSize = math.max(10, math.floor(size * 0.55))
	limit.Parent = l
	l.TextScaled = true
	return l
end

function Acquired.showing(): boolean
	return current ~= nil and (current :: Frame).Parent ~= nil
end

local function leave(frame: Frame)
	if current == frame then
		current = nil
	end
	local fade = TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, d in frame:GetDescendants() do
		if d:IsA("GuiObject") then
			local goal: { [string]: any } = { BackgroundTransparency = 1 }
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				goal.TextTransparency = 1
			end
			if d:IsA("ImageLabel") then
				goal.ImageTransparency = 1
			end
			TweenService:Create(d, fade, goal):Play()
		elseif d:IsA("UIStroke") then
			TweenService:Create(d, fade, { Transparency = 1 }):Play()
		end
	end
	TweenService:Create(frame, fade, { BackgroundTransparency = 1 }):Play()
	task.delay(0.36, function()
		frame:Destroy()
	end)
end

local function present(spec: Spec)
	local s = screen()
	if not s then
		return
	end
	if current then
		leave(current :: Frame)
	end
	local still = Ease.motionScale < 0.3
	local tone = spec.tone or CHAMPAGNE
	local phone = Root.phone()
	local scale = math.max(0.55, Root.scale or 1)

	local frame = Instance.new("TextButton")
	frame.Name = "Acquired"
	frame.AutoButtonColor = false
	frame.Text = ""
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ZIndex = 1
	frame.Parent = s
	local holder = frame :: any
	current = holder

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromOffset(640, 560)
	stage.ZIndex = 2
	stage.Parent = frame
	local fitScale = Instance.new("UIScale")
	fitScale.Scale = scale * (if phone then 0.82 else 1)
	fitScale.Parent = stage

	-- The light: a halo in three soft rings, fine rays behind the dome.
	local centre = Instance.new("Frame")
	centre.Name = "Centre"
	centre.BackgroundTransparency = 1
	centre.AnchorPoint = Vector2.new(0.5, 0.5)
	centre.Position = UDim2.new(0.5, 0, 0, 170)
	centre.Size = UDim2.fromOffset(10, 10)
	centre.ZIndex = 2
	centre.Parent = stage
	local halos = {
		disc(centre, "Halo3", 520, GOLD, 1, 2),
		disc(centre, "Halo2", 380, GOLD, 1, 2),
		disc(centre, "Halo1", 260, CHAMPAGNE, 1, 2),
	}
	local haloGoal = { 0.95, 0.91, 0.86 }
	for i, h in halos do
		local grow = Instance.new("UIScale")
		grow.Scale = 0.5
		grow.Parent = h
		TweenService:Create(grow, TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(h, TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = haloGoal[i] }):Play()
	end
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromOffset(560, 560)
	rays.ZIndex = 3
	rays.Parent = centre
	for k = 0, 11 do
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(if k % 2 == 0 then 3 else 2, if k % 2 == 0 then 540 else 420)
		ray.Rotation = k * 15
		ray.BackgroundColor3 = CHAMPAGNE
		ray.BackgroundTransparency = 1
		ray.BorderSizePixel = 0
		ray.ZIndex = 3
		ray.Parent = rays
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.45),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(0.7, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = ray
		TweenService:Create(ray, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.1 + k * 0.02), { BackgroundTransparency = 0.25 }):Play()
	end
	if not still then
		TweenService:Create(rays, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	end

	-- The dome, and the piece inside it.
	local ring = disc(centre, "Ring", 230, CHAMPAGNE, 1, 4)
	local ringEdge = Instance.new("UIStroke")
	ringEdge.Color = CHAMPAGNE
	ringEdge.Thickness = 2
	ringEdge.Transparency = 0.35
	ringEdge.Parent = ring
	local dome = disc(centre, "Dome", 184, OBSIDIAN, 0.04, 5)
	local domeEdge = Instance.new("UIStroke")
	domeEdge.Color = tone
	domeEdge.Thickness = 2
	domeEdge.Transparency = 0.15
	domeEdge.Parent = dome
	local inner = Instance.new("UIGradient")
	inner.Rotation = 90
	inner.Color = ColorSequence.new(Color3.fromRGB(46, 38, 24), OBSIDIAN)
	inner.Parent = dome
	-- (Build 112: drawn as one picture, so the whole of it can dance.)
	local art = Instance.new("CanvasGroup")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromOffset(132, 132)
	art.ZIndex = 6
	art.Parent = dome
	local drew = false
	if spec.art then
		drew = pcall(spec.art :: any, art, 132)
		-- (Its picture fills the dome's window by proportion, so a squash as it lands squashes it.)
		for _, d in art:GetChildren() do
			if d:IsA("GuiObject") and d.Size.X.Offset == 132 and d.Size.Y.Offset == 132 then
				d.Size = UDim2.fromScale(1, 1)
			end
		end
	end
	if not drew then
		local g = Instance.new("TextLabel")
		g.Name = "Glyph"
		g.BackgroundTransparency = 1
		g.Size = UDim2.fromScale(1, 1)
		g.Text = spec.glyph or "✦"
		g.TextSize = 72
		g.TextColor3 = tone
		g.FontFace = Brand.Fonts.display
		g.ZIndex = 7
		g.Parent = art
	end
	local pop = Instance.new("UIScale")
	pop.Scale = if still then 1 else 0.3
	pop.Parent = dome
	-- (Build 112: a bigger arrival, and then what was bought does a little dance in its dome.)
	TweenService:Create(pop, TweenInfo.new(0.62, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.6, function()
		if art.Parent then
			Flourish.dance(art, 1.7)
		end
	end)
	local ringScale = Instance.new("UIScale")
	ringScale.Scale = 0.7
	ringScale.Parent = ring
	TweenService:Create(ringScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	if not still then
		-- A pulse of light outward from the dome, twice.
		task.spawn(function()
			for _ = 1, 2 do
				task.wait(0.45)
				if not frame.Parent then
					return
				end
				local p = disc(centre, "Pulse", 200, CHAMPAGNE, 1, 4)
				local edge = Instance.new("UIStroke")
				edge.Color = CHAMPAGNE
				edge.Thickness = 2
				edge.Transparency = 0.2
				edge.Parent = p
				local grow = Instance.new("UIScale")
				grow.Parent = p
				TweenService:Create(grow, TweenInfo.new(0.9, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1.9 }):Play()
				TweenService:Create(edge, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
				task.delay(1, function()
					p:Destroy()
				end)
			end
		end)
		-- Sparks drifting up and away.
		for k = 1, 10 do
			local spark = disc(centre, "Spark", 4 + (k % 3) * 2, Color3.fromRGB(255, 244, 220), 0.1, 6)
			local a = (k / 10) * math.pi * 2
			local r = 120 + (k % 4) * 22
			spark.Position = UDim2.new(0.5, math.cos(a) * r, 0.5, math.sin(a) * r)
			spark.BackgroundTransparency = 1
			TweenService:Create(spark, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.2 + k * 0.05), { BackgroundTransparency = 0.1 }):Play()
			TweenService:Create(spark, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, 0.25 + k * 0.05), { Position = spark.Position + UDim2.fromOffset(math.cos(a) * 30, -60 - (k % 3) * 20) }):Play()
		end
	end

	-- The words.
	local words = Instance.new("Frame")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.Position = UDim2.fromOffset(0, 300)
	words.Size = UDim2.new(1, 0, 0, 250)
	words.ZIndex = 7
	words.ClipsDescendants = false
	words.Parent = stage
	local bed = Instance.new("Frame")
	bed.Name = "Bed"
	bed.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
	bed.BackgroundTransparency = 1
	bed.BorderSizePixel = 0
	bed.Size = UDim2.fromScale(1, 1)
	bed.ZIndex = 7
	bed.Parent = words
	local bedFade = Instance.new("UIGradient")
	bedFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.25),
		NumberSequenceKeypoint.new(0.8, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	bedFade.Parent = bed
	TweenService:Create(bed, TweenInfo.new(0.3), { BackgroundTransparency = 0.3 }):Play()
	local kicker = label(words, "Kicker", string.upper(spec.kicker or "Acquired"), 14, Brand.Fonts.heavy, GOLD, 8, 18, 560)
	local title = label(words, "Title", spec.title, 40, Brand.Fonts.display, Color3.fromRGB(246, 240, 227), 30, 52, 600)
	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.AnchorPoint = Vector2.new(0.5, 0)
	rule.Position = UDim2.new(0.5, 0, 0, 90)
	rule.Size = UDim2.fromOffset(0, 1)
	rule.BackgroundColor3 = GOLD
	rule.BorderSizePixel = 0
	rule.ZIndex = 8
	rule.Parent = words
	local ruleFade = Instance.new("UIGradient")
	ruleFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	ruleFade.Parent = rule
	TweenService:Create(rule, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.25), { Size = UDim2.fromOffset(380, 1) }):Play()
	local line = label(words, "Line", spec.line or "", 16, Brand.Fonts.body, PARCHMENT, 100, 44, 560)
	for i, l in { kicker, title, line } do
		local goal = l.Position
		l.TextTransparency = 1
		l.Position = goal + UDim2.fromOffset(0, if still then 0 else 12)
		TweenService:Create(l, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.15 + i * 0.07), { TextTransparency = 0, Position = goal }):Play()
	end
	Flourish.sheen(title, 0.45)

	local close = Instance.new("TextButton")
	close.Name = "Lovely"
	close.AutoButtonColor = false
	close.AnchorPoint = Vector2.new(0.5, 0)
	close.Position = UDim2.new(0.5, 0, 0, 160)
	close.Size = UDim2.fromOffset(160, 46)
	close.Text = "LOVELY"
	close.TextSize = 15
	close.FontFace = Brand.Fonts.heavy
	close.TextColor3 = Color3.fromRGB(26, 20, 10)
	close.BackgroundColor3 = CHAMPAGNE
	close.ZIndex = 9
	close.Parent = words
	round(close)
	local closeFill = Instance.new("UIGradient")
	closeFill.Rotation = 90
	closeFill.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(248, 234, 198)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(222, 194, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(184, 146, 78)),
	})
	closeFill.Parent = close
	local press = Instance.new("UIScale")
	press.Parent = close
	close.MouseButton1Down:Connect(function()
		TweenService:Create(press, TweenInfo.new(0.11, Enum.EasingStyle.Quad), { Scale = 0.96 }):Play()
	end)
	close.MouseButton1Up:Connect(function()
		TweenService:Create(press, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	close.TextTransparency = 1
	close.BackgroundTransparency = 1
	TweenService:Create(close, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.5), { TextTransparency = 0, BackgroundTransparency = 0 }):Play()

	TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.45 }):Play()
	pcall(Sound.play, "reward", 0.8)

	local gone = false
	local function done()
		if gone then
			return
		end
		gone = true
		leave(holder)
	end
	close.Activated:Connect(done)
	frame.Activated:Connect(done)
	task.delay(spec.seconds or 5, done)
end

-- Shows it (once a level-up, a haul or another moment has had its look: a few seconds at most).
function Acquired.show(spec: Spec)
	waiting += 1
	local mine = waiting
	task.spawn(function()
		local Celebrate = require(script.Parent.Celebrate) :: any
		local Moment = require(script.Parent.Moment) :: any
		local waited = 0
		while waited < 6 and ((Celebrate.showing and Celebrate.showing()) or (Moment.showing and Moment.showing())) do
			task.wait(0.25)
			waited += 0.25
		end
		-- (A newer purchase replaces one still waiting.)
		if mine == waiting then
			present(spec)
		end
	end)
end

return Acquired
