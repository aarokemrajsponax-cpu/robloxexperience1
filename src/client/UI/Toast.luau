--!strict
-- Quiet notices (a season turning, a table being taken, a catch's Gilt): at the top of the
-- screen; at its foot while the events strip or Admin Abuse's headline stands along the top, so
-- they never cover or crowd it; or in the bottom-right corner while a panel is open, clear of it
-- (and of the keys down the left). Nothing pops.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ease = require(ReplicatedStorage.Shared.Ease)
local Fade = require(script.Parent.Fade)
local Flourish = require(script.Parent.Flourish)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)

local Toast = {}

local current: Frame? = nil
local currentLabels: { TextLabel } = {}

local PAD_X, PAD_Y = 20, 12
local LEAST = 150

-- Sizes a notice to its words: as wide as its longest line plus its margins (and a breath more,
-- so a line measured a hair short never drops its last word onto a line of its own), at least
-- LEAST. Its height follows its words (Theme.fitHeight).
local function fit(group: Frame, labels: { TextLabel })
	local w = 0
	for _, l in labels do
		w = math.max(w, Theme.wordsWidth(l))
	end
	group.Size = UDim2.new(0, math.max(LEAST, math.ceil(w * 1.03) + 6 + PAD_X * 2), group.Size.Y.Scale, group.Size.Y.Offset)
end

-- How wide a notice may be: at the top, up to 420; with a panel open, as wide as the room beside
-- the panel allows (and no wider than 250), so it never sits over the panel itself. (On a screen
-- the panel fills, there is no room beside it: 250, over the panel's foot.)
-- (Build 96) On a phone a notice stands between the left column (the Gilt bar, the Fortune and
-- the level under it) and the What-to-do-next card on the right, never over either.
local PHONE_LEFT = 420
local PHONE_RIGHT = 330
local function phoneSpan(): (number, number)
	local w = Root.size().X
	return PHONE_LEFT, math.max(PHONE_LEFT + 260, w - PHONE_RIGHT)
end

local function widest(low: boolean): number
	local room = Root.size().X - 24
	if not low then
		if Root.phone() then
			local a, b = phoneSpan()
			return math.min(420, b - a, room)
		end
		return math.min(420, room)
	end
	local beside = Root.rightOfTop() - 14 - 10
	return math.min(if beside >= 150 then math.min(250, beside) else 250, room)
end

-- Where a notice stands with no panel open: at the top; but while something stands along the
-- top (the events strip, Admin Abuse's headline) it comes in at the foot of the screen instead,
-- so the show up there is never covered or crowded.
local function shown(): (UDim2, Vector2)
	if Root.topClear() > 0 then
		-- (Clear of whatever holds the foot: the satchel, and a game's keys just above it.)
		local up = math.max(110, Root.bottomClear() + 64)
		-- (Build 148) And clear of the keys stacked in the bottom-right corner (the House Tour, the
		-- Friend Boost) wherever the notice would reach across them: on a phone, a new guest's
		-- "First Gilt collected" stood over the House Tour's key.
		local w = Root.size().X
		if w / 2 + widest(false) / 2 > w - Root.cornerRow - 8 then
			up = math.max(up, Root.cornerReach + 10)
		end
		return UDim2.new(0.5, 0, 1, -up), Vector2.new(0.5, 1)
	end
	if Root.phone() then
		local a, b = phoneSpan()
		return UDim2.new(0, (a + b) / 2, 0, 58), Vector2.new(0.5, 0)
	end
	return UDim2.new(0.5, 0, 0, 58), Vector2.new(0.5, 0)
end

-- A refusal from the server, said plainly: "Insufficient Gilt" (or Gems) when it's the purse that's
-- short (the server marks those with `short`), "Not yet" for anything else.
function Toast.refused(r: { [string]: any }?, fallback: string?)
	local reply: { [string]: any } = r or {}
	local short = reply.short
	-- (Build 97) A short purse: "Insufficient Gilt" (or Gems) on top, and a nudge under it.
	if short == "Gilt" or short == "Gems" then
		local V = require(game:GetService("ReplicatedStorage").Shared.Voice).Short
		Toast.show(if short == "Gems" then V.gems else V.gilt, V.line, 3)
		return
	end
	Toast.show("Not yet", tostring(reply.why or fallback or "Not just now."), 3)
end

-- (Build 100) Every line set to the height its words need at the notice's real width, so a long
-- notice grows downward and never cuts its last words off (whatever the engine's auto-size does).
local function heights(group: Frame, labels: { TextLabel }, low: boolean)
	local width = math.min(group.Size.X.Offset, widest(low))
	local inner = math.max(60, width - PAD_X * 2 - 4)
	for _, l in labels do
		local need = Theme.measure(l.Text, l.TextSize, l.FontFace, inner).Y
		l.AutomaticSize = Enum.AutomaticSize.None
		l.TextWrapped = true
		l.Size = UDim2.new(1, 0, 0, math.ceil(need) + 4)
	end
end

-- (Build 102) While a loading screen is up, notices wait (it would cover them, or they it) and
-- come once it has gone, one after another, the same one never twice.
local holding = false
local waiting: { { title: string, line: string?, seconds: number? } } = {}

-- (Build 102) The engine's own word on whether a line's words fit: if a line still can't show all
-- of them at its height (a face measured a hair narrower than it draws), it grows until they do.
local function guard(label: TextLabel)
	task.defer(function()
		for _ = 1, 12 do
			local ok, fits = pcall(function()
				return label.TextFits
			end)
			if not ok or fits ~= false or label.Parent == nil then
				return
			end
			label.Size = UDim2.new(label.Size.X.Scale, label.Size.X.Offset, 0, label.Size.Y.Offset + math.ceil(label.TextSize * 0.6))
			task.wait()
		end
	end)
end

-- (Build 148) Whether a notice is on screen now (the tips wait for it: one thing at a time).
function Toast.showing(): boolean
	return current ~= nil
end

function Toast.hold(on: boolean)
	holding = on
	if on then
		return
	end
	local list = waiting
	waiting = {}
	if #list == 0 then
		return
	end
	task.spawn(function()
		for i, n in list do
			Toast.show(n.title, n.line, n.seconds)
			if i < #list then
				task.wait((n.seconds or 4) + 0.6)
			end
		end
	end)
end

function Toast.show(title: string, line: string?, seconds: number?)
	if holding then
		for _, n in waiting do
			if n.title == title and n.line == line then
				return
			end
		end
		table.insert(waiting, { title = title, line = line, seconds = seconds })
		if #waiting > 3 then
			table.remove(waiting, 1)
		end
		return
	end
	if current then
		-- (Build 103) The notice before gives way softly, never vanishing mid-read.
		local old = current
		current = nil
		old.Name = "ToastLeaving"
		local t = Fade.to(old, Ease.info(0.22, Enum.EasingStyle.Sine), 1)
		t.Completed:Once(function()
			old:Destroy()
		end)
		task.delay(0.4, function()
			if old.Parent then
				old:Destroy()
			end
		end)
	end
	-- At the top; with a panel open, at the foot of the screen instead, clear of its heading.
	local low = Root.isOpen()
	local at, anchor = shown()
	local group, content = Theme.glass(
		Root.toasts,
		"Toast",
		UDim2.fromOffset(420, 0),
		if low then UDim2.new(1, -14, 1, -34 - Root.bottomClear()) else at,
		if low then Vector2.new(1, 1) else anchor
	)
	Theme.fitHeight(group, content)
	-- A notice is a slip, not a panel: snug round its words.
	local pad = content:FindFirstChildOfClass("UIPadding")
	if pad then
		pad.PaddingTop = UDim.new(0, PAD_Y)
		pad.PaddingBottom = UDim.new(0, PAD_Y)
		pad.PaddingLeft = UDim.new(0, PAD_X)
		pad.PaddingRight = UDim.new(0, PAD_X)
	end
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(widest(low), math.huge)
	limit.Parent = group
	Theme.list(content, 2)
	local labels = { Theme.text(content, title, 12, "caps", { LayoutOrder = 1 }) }
	if line then
		table.insert(labels, Theme.text(content, line, 16, "display", { LayoutOrder = 2 }))
	end
	-- Exactly as wide as its longest line (and never wider than the room it has, where it wraps).
	fit(group, labels)
	heights(group, labels, low)
	for _, l in labels do
		guard(l)
	end
	-- (Build 110) A hairline of champagne along its foot that drains away with the time it has.
	local timer = Instance.new("Frame")
	timer.Name = "Timer"
	timer.BorderSizePixel = 0
	timer.BackgroundColor3 = Color3.fromRGB(216, 188, 132)
	timer.BackgroundTransparency = 0.3
	timer.AnchorPoint = Vector2.new(0, 1)
	timer.Position = UDim2.new(0, 16, 1, -4)
	timer.Size = UDim2.new(1, -32, 0, 2)
	timer.ZIndex = 30
	timer.Active = false
	timer.Parent = group
	Ease.play(timer, TweenInfo.new(seconds or 4, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) })
	current = group
	currentLabels = labels
	Fade.set(group, 1)
	Fade.to(group, Ease.scaled(Ease.settle), 0)
	-- (Build 94) It pops in, and the light sweeps across it.
	Flourish.pop(group, 0.72) -- (Build 112: was 0.8)
	local fill = group:FindFirstChild("Fill")
	Flourish.sheen(if fill and fill:IsA("GuiObject") then fill else group, 0.1)
	task.delay(seconds or 4, function()
		if current == group then
			current = nil
			local t = Fade.to(group, Ease.info(0.8, Enum.EasingStyle.Sine), 1)
			t.Completed:Once(function()
				group:Destroy()
			end)
		end
	end)
end

-- A notice already showing moves out of the way when a panel opens (and back when it closes).
Root.PanelsChanged:Connect(function()
	local g = current
	if not g then
		return
	end
	local low = Root.isOpen()
	local at, anchor = shown()
	g.AnchorPoint = if low then Vector2.new(1, 1) else anchor
	g.Position = if low then UDim2.new(1, -14, 1, -34 - Root.bottomClear()) else at
	local limit = g:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		limit.MaxSize = Vector2.new(widest(low), math.huge)
	end
	heights(g, currentLabels, low)
end)

-- The strip comes or goes while a notice is up: the notice moves with it.
Root.TopChanged:Connect(function()
	local g = current
	if g and not Root.isOpen() then
		local at, anchor = shown()
		g.AnchorPoint = anchor
		g.Position = at
	end
end)

return Toast
