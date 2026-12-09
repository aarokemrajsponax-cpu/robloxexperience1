--!strict
-- The Badge Book: every badge in the house, which you've earned (and when), and how far along
-- each ladder you are (12 / 50 rounds...). A row of groups along the top; the badges below, the
-- earned ones lit in their tier's colour (bronze, silver, gold, platinum), the rest waiting.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BadgeBook = require(ReplicatedStorage.Shared.BadgeBook)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Flourish = require(script.Parent.Flourish)
local Icons = require(script.Parent.Icons)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local BadgeBookPanel = {}

local NAME = "BadgeBook"
local rgb = Color3.fromRGB
-- (Build 124) The house's own type, as on every other panel.
local HEAVY = Brand.Fonts.heavy
local BOLD = Brand.Fonts.bodyBold
local BODY = Brand.Fonts.body
local group = "all"
-- How many of the nearest unearned badges wear "Almost there".
BadgeBookPanel.ALMOST = 3

BadgeBookPanel.TierColour = {
	bronze = rgb(205, 127, 72),
	silver = rgb(200, 206, 216),
	gold = rgb(246, 200, 92),
	platinum = rgb(150, 230, 255),
} :: { [string]: Color3 }

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function format(n: number): string
	local text = tostring(math.floor(n))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end

local function label(parent: Instance, name: string, text: string, font: Font, size: number, colour: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = font
	l.TextSize = size
	l.TextColor3 = colour
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Text = text
	l.Parent = parent
	return l
end

-- How far along badge `b` is: 2 when earned, 0..0.99 along its ladder, 0 for a moment not yet had.
function BadgeBookPanel.progress(b: BadgeBook.Badge, earned: { [string]: any }, stats: { [string]: any }): number
	if earned[b.key] then
		return 2
	end
	if b.stat and b.target then
		local have = stats[b.stat]
		return math.clamp((if type(have) == "number" then have else 0) / b.target, 0, 0.99)
	end
	return 0
end

-- The nearest unearned badges (some progress, not yet earned), nearest first: at most `count`.
function BadgeBookPanel.almost(list: { BadgeBook.Badge }, earned: { [string]: any }, stats: { [string]: any }, count: number): { [string]: boolean }
	local near = {}
	for _, b in list do
		local p = BadgeBookPanel.progress(b, earned, stats)
		if p > 0 and p < 2 then
			table.insert(near, { b = b, p = p })
		end
	end
	table.sort(near, function(x, y)
		if x.p ~= y.p then
			return x.p > y.p
		end
		return x.b.name < y.b.name
	end)
	local out = {}
	for i = 1, math.min(count, #near) do
		out[near[i].b.key] = true
	end
	return out
end

function BadgeBookPanel.open()
	if Root.isOpen(NAME) then
		Root.close(NAME)
		return
	end
	local size = Root.size()
	local w = Root.panelWidth(820)
	local h = math.min(680, size.Y - 40)
	local narrow = w < 520
	local panel, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "The Badge Book", 26, "display", { LayoutOrder = 1 })
	local summary = Theme.text(content, "Opening the book…", 13, "body", { LayoutOrder = 2, TextColor3 = Brand.Colours.smoke })
	summary.Name = "Summary"
	-- (Build 124) How much of the book is filled in, at a glance: a gold meter and the count.
	local meter = Instance.new("Frame")
	meter.Name = "Completion"
	meter.BackgroundTransparency = 1
	meter.Size = UDim2.new(1, 0, 0, 16)
	meter.LayoutOrder = 3
	meter.Parent = content
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = rgb(40, 38, 44)
	track.BorderSizePixel = 0
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.fromScale(0, 0.5)
	track.Size = UDim2.new(1, -64, 0, 6)
	track.Parent = meter
	corner(track, 3)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	corner(fill, 3)
	Theme.metal(fill, true)
	local share = label(meter, "Share", "0%", BOLD, 13, Brand.Colours.lightGold)
	share.AnchorPoint = Vector2.new(1, 0.5)
	share.Position = UDim2.fromScale(1, 0.5)
	share.Size = UDim2.new(0, 56, 1, 0)
	share.TextXAlignment = Enum.TextXAlignment.Right
	share.TextYAlignment = Enum.TextYAlignment.Center

	local scroll = Instance.new("ScrollingFrame")
	local render: () -> ()
	local specs = { { "all", "All" } }
	for _, g in BadgeBook.Groups do
		table.insert(specs, { g.id, g.name })
	end
	-- (Build 124) The house's own tabs: they scroll sideways with arrows, the chosen one in gold.
	local tabs = Theme.tabs(content, specs, group, function(id: string)
		group = id
		scroll.CanvasPosition = Vector2.zero
		render()
	end, 4)
	tabs.frame.Name = "Groups"

	scroll.Name = "Badges"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 5
	-- (Build 125) Sized to the room the other rows leave from the first frame (Theme.fillRest
	-- then keeps it exact as the rows are really laid out), never a short list over empty glass.
	scroll.Size = UDim2.new(1, 0, 1, -(34 + 22 + 16 + 46 + 44 + 5 * 8 + 8))
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Brand.Colours.gold
	scroll.Parent = content
	local grid = Instance.new("UIGridLayout")
	-- (Build 91: room for a three-line badge at its own size, never squeezed small.)
	grid.CellSize = UDim2.fromOffset(if narrow then 150 else 180, 128)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = scroll
	local inset = Instance.new("UIPadding")
	inset.PaddingTop = UDim.new(0, 4)
	inset.PaddingBottom = UDim.new(0, 4)
	inset.Parent = scroll
	local foot = Instance.new("Frame")
	foot.BackgroundTransparency = 1
	foot.Size = UDim2.new(1, 0, 0, 44)
	foot.LayoutOrder = 6
	foot.Parent = content
	Theme.list(foot, 8, true)
	Theme.key(foot, "Close", true, function()
		Root.close(NAME)
	end, 180)
	Theme.fillRest(scroll)

	local view: { [string]: any }? = nil

	render = function()
		for _, c in scroll:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local v = view
		local earned = if v and type(v.earned) == "table" then v.earned else {}
		local stats = if v and type(v.stats) == "table" then v.stats else {}
		-- Earned first, then the nearest to being earned.
		local list = {}
		for _, b in BadgeBook.List do
			if group == "all" or b.group == group then
				table.insert(list, b)
			end
		end
		local near = BadgeBookPanel.almost(list, earned, stats, BadgeBookPanel.ALMOST)
		table.sort(list, function(a, b)
			local pa, pb = BadgeBookPanel.progress(a, earned, stats), BadgeBookPanel.progress(b, earned, stats)
			if pa ~= pb then
				return pa > pb
			end
			return a.name < b.name
		end)
		for i, b in list do
			local got = earned[b.key] ~= nil
			local close = near[b.key] == true
			local colour = BadgeBookPanel.TierColour[b.tier] or Brand.Colours.gold
			local card = Instance.new("Frame")
			card.Name = "Badge_" .. b.key
			card.LayoutOrder = i
			card.BackgroundColor3 = if got then rgb(32, 27, 18) else rgb(20, 20, 24)
			card.BackgroundTransparency = if got then 0.05 else 0.25
			card:SetAttribute("Earned", got)
			card:SetAttribute("Almost", close)
			card.Parent = scroll
			corner(card, 10)
			local edge = Instance.new("UIStroke")
			edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			edge.Color = if close then Brand.Colours.lightGold else colour
			edge.Thickness = if got or close then 2 else 1
			edge.Transparency = if got then 0 elseif close then 0.2 else 0.6
			edge.Parent = card
			if got then
				-- A soft wash of the tier's colour down an earned badge.
				local wash = Instance.new("UIGradient")
				wash.Rotation = 90
				wash.Color = ColorSequence.new(colour:Lerp(Color3.new(1, 1, 1), 0.2), Color3.new(1, 1, 1))
				wash.Transparency = NumberSequence.new(0)
				wash.Parent = card
				card.BackgroundColor3 = rgb(38, 32, 22)
			end
			-- (Build 94) A badge made on Roblox shows its own picture (the server says which);
			-- the rest, their glyph.
			local shownIcons = view and view.icons
			local picture = if type(shownIcons) == "table" then shownIcons[b.key] else nil
			local medal: GuiObject
			if type(picture) == "string" and string.sub(picture, 1, 13) == "rbxassetid://" then
				local icon = Instance.new("ImageLabel")
				icon.Name = "BadgeIcon"
				icon.BackgroundColor3 = rgb(20, 20, 24)
				icon.BackgroundTransparency = if got then 1 else 0.4
				icon.Position = UDim2.fromOffset(8, 8)
				icon.Size = UDim2.fromOffset(44, 44)
				icon.Image = picture
				icon.ImageTransparency = if got then 0 else 0.6
				icon.ScaleType = Enum.ScaleType.Fit
				icon.Parent = card
				corner(icon, 22)
				medal = icon
			else
				local glyph = Instance.new("TextLabel")
				glyph.Name = "Glyph"
				glyph.BackgroundColor3 = if got then colour else rgb(40, 40, 44)
				glyph.BackgroundTransparency = if got then 0.15 else 0.2
				glyph.Position = UDim2.fromOffset(8, 8)
				glyph.Size = UDim2.fromOffset(44, 44)
				glyph.TextScaled = true
				glyph.Text = b.glyph
				glyph.TextTransparency = if got then 0 else 0.55
				glyph.Parent = card
				corner(glyph, 22)
				local ring = Instance.new("UIStroke")
				ring.Color = colour
				ring.Thickness = if got then 2 else 1
				ring.Transparency = if got then 0 else 0.5
				ring.Parent = glyph
				medal = glyph
			end
			if not got then
				-- (Build 124) Not yet earned: a small padlock on its medal.
				local lock = Instance.new("Frame")
				lock.Name = "Locked"
				lock.BackgroundColor3 = rgb(16, 16, 20)
				lock.AnchorPoint = Vector2.new(0.5, 0.5)
				lock.Position = UDim2.new(1, -4, 1, -4)
				lock.Size = UDim2.fromOffset(20, 20)
				lock.ZIndex = 3
				lock.Parent = medal
				corner(lock, 10)
				local ls = Instance.new("UIStroke")
				ls.Color = if close then Brand.Colours.lightGold else rgb(120, 116, 108)
				ls.Parent = lock
				local drawn = Icons.draw(lock, "lock", if close then Brand.Colours.lightGold else rgb(170, 166, 158), 13, 2)
				if drawn then
					for _, d in drawn:GetDescendants() do
						if d:IsA("GuiObject") then
							d.ZIndex = 4
						end
					end
				end
			end
			local name = label(card, "BadgeName", b.name, HEAVY, 14, if got then colour else rgb(214, 210, 200))
			name.Position = UDim2.fromOffset(60, 8)
			name.Size = UDim2.new(1, -66, 0, 34)
			Theme.fit(name, 14, 11)
			local tier = label(card, "Tier", string.upper(b.tier), BOLD, 11, colour)
			tier.Position = UDim2.fromOffset(60, 40)
			tier.Size = UDim2.new(1, -66, 0, 13)
			tier.TextTransparency = if got then 0 else 0.35
			-- What it's for: for one not yet earned, how to earn it.
			local line = label(card, "How", if got then b.line else "How: " .. b.line, BODY, 12, if got then rgb(210, 204, 192) else rgb(176, 172, 164))
			line.Position = UDim2.fromOffset(8, 58)
			line.Size = UDim2.new(1, -16, 0, 44)
			Theme.fit(line, 12, 11)
			local footer = label(card, "Footer", "", BOLD, 11, if got then colour else rgb(160, 156, 148))
			footer.Position = UDim2.new(0, 8, 1, -21)
			footer.Size = UDim2.new(1, -16, 0, 14)
			footer.TextWrapped = false
			if got then
				local at = earned[b.key]
				local when = ""
				if type(at) == "number" and at > 0 then
					local ok, text = pcall(function()
						return DateTime.fromUnixTimestamp(at):FormatLocalTime("D MMM YYYY", "en-us")
					end)
					if ok and type(text) == "string" then
						when = " " .. string.upper(text)
					else
						local t = os.date("*t", at) :: any
						when = string.format(" %d/%d/%d", t.day, t.month, t.year)
					end
				end
				footer.Text = "EARNED" .. when
			elseif b.stat and b.target then
				local raw = stats[b.stat]
				local have = math.min(if type(raw) == "number" then raw else 0, b.target)
				footer.Text = format(have) .. " / " .. format(b.target)
				local bar = Instance.new("Frame")
				bar.Name = "Track"
				bar.BackgroundColor3 = rgb(44, 42, 46)
				bar.BorderSizePixel = 0
				bar.AnchorPoint = Vector2.new(1, 0.5)
				bar.Position = UDim2.new(1, -8, 1, -14)
				bar.Size = UDim2.new(0.45, 0, 0, 5)
				bar.Parent = card
				corner(bar, 3)
				local f = Instance.new("Frame")
				f.Name = "Fill"
				f.BackgroundColor3 = if close then Brand.Colours.lightGold else colour
				f.BorderSizePixel = 0
				f.Size = UDim2.fromScale(math.clamp(have / b.target, 0, 1), 1)
				f.Parent = bar
				corner(f, 3)
			else
				footer.Text = "NOT YET"
			end
			if close then
				-- (Build 124) The nearest few wear a gold chip: what to go for next.
				local chip = label(card, "AlmostThere", "ALMOST THERE", BOLD, 11, rgb(28, 20, 6))
				chip.AutomaticSize = Enum.AutomaticSize.X
				chip.BackgroundTransparency = 0
				chip.BackgroundColor3 = Color3.new(1, 1, 1)
				chip.TextWrapped = false
				chip.TextYAlignment = Enum.TextYAlignment.Center
				chip.AnchorPoint = Vector2.new(1, 0)
				chip.Position = UDim2.new(1, -6, 0, -8)
				chip.Size = UDim2.fromOffset(0, 18)
				chip.ZIndex = 3
				corner(chip, 9)
				Theme.metal(chip, true)
				local cp = Instance.new("UIPadding")
				cp.PaddingLeft = UDim.new(0, 8)
				cp.PaddingRight = UDim.new(0, 8)
				cp.Parent = chip
				-- (The chip sits over the card's top edge: the name moves down out of its way.)
				name.Position = UDim2.fromOffset(60, 12)
				tier.Position = UDim2.fromOffset(60, 44)
				name.Size = UDim2.new(1, -66, 0, 32)
			end
			Flourish.lift(card)
		end
		if v then
			local count = if type(v.count) == "number" then v.count else 0
			local total = if type(v.total) == "number" and v.total > 0 then v.total else BadgeBook.count
			local nearCount = 0
			for _ in BadgeBookPanel.almost(BadgeBook.List, earned, stats, BadgeBookPanel.ALMOST) do
				nearCount += 1
			end
			summary.Text = string.format("%d of %d badges earned.", count, total)
				.. (if nearCount > 0 then string.format(" %d almost there.", nearCount) else "")
				.. " Each tells you how to earn it."
			local ratio = math.clamp(count / total, 0, 1)
			fill.Size = UDim2.fromScale(ratio, 1)
			share.Text = string.format("%d%%", math.floor(ratio * 100 + 0.5))
		end
	end

	render()
	Root.open(NAME, panel)
	task.spawn(function()
		local ok, result = pcall(function()
			return Remotes.func("BadgeAsk"):InvokeServer({ op = "state" })
		end)
		if ok and type(result) == "table" and result.ok and panel.Parent then
			view = result
			render()
		elseif ok and type(result) == "table" and result.why then
			Toast.show("The Badge Book", tostring(result.why), 3)
		end
	end)
end

return BadgeBookPanel
