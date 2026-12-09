--!strict
-- (Build 123) Gilt you've earned, seen arriving: a little burst of gold coins springs out from
-- where it came from (a Collect key, a card, the middle of the screen), then the coins fly in an
-- arc into your Gilt in the bar at the top left, one after another, each with a soft clink, while
-- "+1,200 Gilt" rises where they started. The bar counts up as they land (it does that itself).
--   * Drawn coins (a gold disc with a bright rim), never an emoji: every screen shows them.
--   * Tasteful: a dozen coins at most, under a second and a half, and a second burst while one is
--     still flying only adds its words (never a screen full of coins).
--   * Nothing but the words and one clink for a guest whose Movement setting is Still.
--   * Only for show: the Gilt itself is the server's, already in the purse when this plays.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Root = require(script.Parent.Root)

local GiltBurst = {}

local GOLD = Color3.fromRGB(255, 204, 90)
local DEEP = Color3.fromRGB(196, 140, 40)
local COIN = 18
-- (Where the bar's Gilt sits when it can't be read: its coin, at the bar's left end.)
local FALLBACK_TO = Vector2.new(12 + 24, 10 + 22)

local flyingUntil = 0
GiltBurst.MAX_COINS = 12

local function commas(n: number): string
	local text = tostring(math.floor(n))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end

-- How many coins for an amount: more for more, within reason.
function GiltBurst.coinsFor(amount: number): number
	if amount <= 0 then
		return 0
	end
	local n = 5 + math.floor(math.log10(math.max(1, amount)) * 1.6)
	return math.clamp(n, 5, GiltBurst.MAX_COINS)
end

-- The middle of a piece of the screen, in the toasts layer's own (scaled) units; nil if unknown.
local function centreOf(g: GuiObject?): Vector2?
	if not g then
		return nil
	end
	local ok, at = pcall(function(): Vector2?
		local p, s = g.AbsolutePosition, g.AbsoluteSize
		if s.X <= 0 or s.Y <= 0 then
			return nil
		end
		return (p + s / 2) / math.max(0.1, Root.scale)
	end)
	return if ok then at else nil
end

-- Where the coins fly to: the Gilt in the bar (or the folded pill), wherever it's showing.
function GiltBurst.target(): Vector2
	local bar = Root.hud:FindFirstChild("GiltBar")
	local slot = bar and bar:FindFirstChild("Gilt")
	if bar and bar:IsA("GuiObject") and bar.Visible and slot and slot:IsA("GuiObject") then
		local icon = slot:FindFirstChild("Icon")
		local at = centreOf(if icon and icon:IsA("GuiObject") then icon else slot)
		if at then
			return at
		end
	end
	local mini = Root.hud:FindFirstChild("GiltMini")
	if mini and mini:IsA("GuiObject") and mini.Visible then
		local at = centreOf(mini)
		if at then
			return at
		end
	end
	return FALLBACK_TO
end

local function coin(parent: Instance): Frame
	local c = Instance.new("Frame")
	c.Name = "Coin"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(COIN, COIN)
	c.BackgroundColor3 = Color3.new(1, 1, 1)
	c.BorderSizePixel = 0
	c.ZIndex = 90
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = c
	local g = Instance.new("UIGradient")
	g.Rotation = 60
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 196)),
		ColorSequenceKeypoint.new(0.5, GOLD),
		ColorSequenceKeypoint.new(1, DEEP),
	})
	g.Parent = c
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Color3.fromRGB(150, 100, 26)
	rim.Thickness = 1.5
	rim.Parent = c
	-- The stamp in the middle: a smaller ring, so it reads as a coin and not a dot.
	local inner = Instance.new("Frame")
	inner.Name = "Stamp"
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.52, 0.52)
	inner.BackgroundTransparency = 1
	inner.ZIndex = 91
	inner.Parent = c
	local ic = Instance.new("UICorner")
	ic.CornerRadius = UDim.new(1, 0)
	ic.Parent = inner
	local is = Instance.new("UIStroke")
	is.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	is.Color = Color3.fromRGB(170, 116, 30)
	is.Thickness = 1
	is.Transparency = 0.2
	is.Parent = inner
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = c
	c.Parent = parent
	return c
end

local function sound(name: string, volume: number, pitch: number?)
	pcall(function()
		require(script.Parent.Parent.Sound).play(name, volume, pitch)
	end)
end

-- "+1,200 Gilt", rising and fading where the Gilt came from.
local function words(at: Vector2, amount: number)
	local l = Instance.new("TextLabel")
	l.Name = "GiltWords"
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(at.X, at.Y - 18)
	l.Size = UDim2.fromOffset(220, 30)
	l.BackgroundTransparency = 1
	l.FontFace = Brand.Fonts.heavy
	l.TextSize = 22
	l.TextColor3 = Color3.fromRGB(255, 230, 140)
	l.TextStrokeColor3 = Color3.fromRGB(40, 26, 6)
	l.TextStrokeTransparency = 0.35
	l.Text = "+" .. commas(amount) .. " Gilt"
	l.ZIndex = 92
	l.Parent = Root.toasts
	local s = Instance.new("UIScale")
	s.Scale = 0.7
	s.Parent = l
	Ease.play(s, Ease.scaled(TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)), { Scale = 1 })
	TweenService:Create(l, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.5), { Position = l.Position - UDim2.fromOffset(0, 34), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(2, function()
		l:Destroy()
	end)
end

-- Gilt arriving: from `from` (a piece of the screen, or a point in the toasts layer's units; the
-- middle of the screen if neither), `amount` of it. Returns how long the show takes, in seconds.
function GiltBurst.fly(from: (GuiObject | Vector2)?, amount: number): number
	if type(amount) ~= "number" or amount <= 0 then
		return 0
	end
	local start: Vector2
	if typeof(from) == "Vector2" then
		start = from :: Vector2
	else
		local size = Root.size()
		start = centreOf(from :: GuiObject?) or Vector2.new(size.X / 2, size.Y * 0.55)
	end
	words(start, amount)
	local now = os.clock()
	-- (Still, or coins already flying: the words and one clink, nothing more.)
	if Ease.motionScale < 0.3 or now < flyingUntil then
		sound("coinDrop", 0.5)
		return 0
	end
	sound("reward", 0.45)
	local goal = GiltBurst.target()
	local n = GiltBurst.coinsFor(amount)
	local burstT, flyT, gap = 0.26, 0.55, 0.045
	local total = burstT + flyT + gap * (n - 1)
	flyingUntil = now + total
	for i = 1, n do
		local c = coin(Root.toasts)
		c.Position = UDim2.fromOffset(start.X, start.Y)
		local angle = (i / n) * math.pi * 2 + math.random() * 0.5
		local reach = 34 + math.random() * 46
		local out = start + Vector2.new(math.cos(angle) * reach, math.sin(angle) * reach * 0.8 - 14)
		local s = c:FindFirstChildOfClass("UIScale")
		if s then
			TweenService:Create(s, TweenInfo.new(burstT, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		TweenService:Create(c, TweenInfo.new(burstT, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(out.X, out.Y) }):Play()
		task.delay(burstT + gap * (i - 1), function()
			if not c.Parent then
				return
			end
			-- Into the bar: quickening as it goes, smaller as it lands.
			TweenService:Create(c, TweenInfo.new(flyT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(goal.X, goal.Y) }):Play()
			if s then
				TweenService:Create(s, TweenInfo.new(flyT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.55 }):Play()
			end
			task.delay(flyT, function()
				c:Destroy()
				-- (A clink for every other coin, a touch higher each time: a run of coins, not a din.)
				if i % 2 == 1 or i == n then
					sound("coinDrop", 0.32, 0.92 + 0.03 * i)
				end
			end)
		end)
	end
	return total
end

return GiltBurst
