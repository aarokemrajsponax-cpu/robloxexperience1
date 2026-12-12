--!strict
-- (Build 137) Pictures instead of paragraphs: the house's infographic pieces, for any screen that
-- has a lot to say. A glyph in a ringed disc; a stat tile (an icon, a word or two, and a figure); a
-- big figure with its label; a flow of numbered beats joined by a gold line; a graded ladder with a
-- marker on its rail (where you stand among the ranks); and bars that are their share (odds by
-- rarity). Each says at a glance what a paragraph said in a minute. Every piece is sized in the
-- panel's own units, so it lays out the same on a phone, a tablet and a desktop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Caps = require(ReplicatedStorage.Shared.Caps)
local Theme = require(script.Parent.Theme)

local Info = {}

local C = Brand.Colours
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

export type Tile = { icon: string, value: string, label: string, accent: Color3? }
export type Beat = { icon: string, words: string }
export type Rung = { icon: string?, name: string, value: string?, tint: Color3, reached: boolean? }
export type Bar = { label: string, share: number, text: string, colour: Color3 }

local function corner(o: Instance, r: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = r
	c.Parent = o
end

local function stroke(o: Instance, colour: Color3, transparency: number, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = colour
	s.Transparency = transparency
	s.Thickness = thickness or 1
	s.Parent = o
	return s
end

local function blank(parent: Instance, name: string, size: UDim2, order: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = size
	f.LayoutOrder = order or 0
	f.Parent = parent
	return f
end

-- A bright colour, lifted for words on the black glass.
function Info.lift(colour: Color3, amount: number?): Color3
	return colour:Lerp(WHITE, amount or 0.3)
end

-- A glyph (an emoji, a numeral) in a disc of its colour: deep at the foot, a gloss at the top, a
-- ring of the colour round it.
function Info.disc(parent: Instance, glyph: string, size: number, accent: Color3, name: string?): Frame
	local d = Instance.new("Frame")
	d.Name = name or "Disc"
	d.Size = UDim2.fromOffset(size, size)
	d.BackgroundColor3 = WHITE
	d.BorderSizePixel = 0
	corner(d, UDim.new(1, 0))
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, accent:Lerp(BLACK, 0.3)),
		ColorSequenceKeypoint.new(1, accent:Lerp(BLACK, 0.8)),
	})
	g.Parent = d
	stroke(d, Info.lift(accent, 0.15), 0.1, math.max(1, size / 30))
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.AnchorPoint = Vector2.new(0.5, 0)
	gloss.Position = UDim2.new(0.5, 0, 0, size * 0.08)
	gloss.Size = UDim2.new(0.62, 0, 0.3, 0)
	gloss.BackgroundColor3 = WHITE
	gloss.BackgroundTransparency = 0.86
	gloss.BorderSizePixel = 0
	corner(gloss, UDim.new(1, 0))
	gloss.Parent = d
	local t = Instance.new("TextLabel")
	t.Name = "Glyph"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = glyph
	t.FontFace = Brand.Fonts.figures
	t.TextSize = math.floor(size * 0.5)
	t.TextColor3 = C.bone
	t.Parent = d
	d.Parent = parent
	return d
end

-- A stat tile: an icon at the left, and beside it a word or two (in its colour) over the figure.
function Info.tile(parent: Instance, spec: Tile, order: number?): Frame
	local accent = spec.accent or C.gold
	local t = Instance.new("Frame")
	t.Name = "Tile"
	t.LayoutOrder = order or 0
	t.BackgroundColor3 = accent:Lerp(BLACK, 0.86)
	t.BackgroundTransparency = 0.15
	t.BorderSizePixel = 0
	t:SetAttribute("Value", spec.value)
	corner(t, UDim.new(0, 12))
	stroke(t, accent, 0.6)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = t
	local disc = Info.disc(t, spec.icon, 34, accent, "Icon")
	disc.AnchorPoint = Vector2.new(0, 0.5)
	disc.Position = UDim2.fromScale(0, 0.5)
	local words = blank(t, "Words", UDim2.new(1, -44, 1, 0))
	words.Position = UDim2.fromOffset(44, 0)
	local wl = Theme.list(words, 0)
	wl.HorizontalAlignment = Enum.HorizontalAlignment.Left
	wl.VerticalAlignment = Enum.VerticalAlignment.Center
	Theme.text(words, spec.label, 11, "caps", {
		Name = "Label",
		LayoutOrder = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Info.lift(accent, 0.35),
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local value = Theme.text(words, spec.value, 17, "bodyBold", {
		Name = "Value",
		LayoutOrder = 2,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.bone,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, 0, 0, 22),
		TextWrapped = false,
	})
	Theme.fit(value, 17, 12)
	t.Parent = parent
	return t
end

-- Tiles side by side, `columns` to a row (as many rows as they need), each `height` tall.
function Info.tiles(parent: Instance, specs: { Tile }, order: number?, columns: number?, height: number?): Frame
	local n = columns or math.min(#specs, 3)
	local grid = blank(parent, "Tiles", UDim2.new(1, 0, 0, 0), order)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIGridLayout")
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.CellSize = UDim2.new(1 / n, -math.ceil(8 * (n - 1) / n), 0, height or 56)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = grid
	for i, spec in specs do
		Info.tile(grid, spec, i)
	end
	return grid
end

-- A big figure and what it is, side by side (the one number a screen is about).
function Info.big(parent: Instance, value: string, label: string, accent: Color3, order: number?, width: number?): Frame
	local w = width or 0
	local f = blank(parent, "Big", if w > 0 then UDim2.fromOffset(w, 58) else UDim2.new(1, 0, 0, 58), order)
	f:SetAttribute("Value", value)
	local layout = Theme.list(f, 10, true)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	local figW = math.ceil(Theme.measure(value, Theme.textSize(40, "display"), Brand.Fonts.display).X) + 6
	local fig = Theme.text(f, value, 40, "bodyBold", {
		Name = "Figure",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(0, figW, 1, 0),
		TextWrapped = false,
		TextColor3 = Info.lift(accent, 0.25),
	})
	fig.FontFace = Brand.Fonts.display
	local rule = blank(f, "Rule", UDim2.fromOffset(2, 40), 2)
	rule.BackgroundTransparency = 0.3
	rule.BackgroundColor3 = accent
	Theme.text(f, label, 12, "caps", {
		Name = "Label",
		LayoutOrder = 3,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -(figW + 24), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.bone,
	})
	return f
end

-- Beats: how a thing goes, in numbered steps left to right, each an icon in a disc with a few
-- words under it, joined by a line of gold.
function Info.beats(parent: Instance, beats: { Beat }, accent: Color3, order: number?, discSize: number?): Frame
	local size = discSize or 46
	local row = blank(parent, "Beats", UDim2.new(1, 0, 0, size + 48), order)
	local n = #beats
	if n == 0 then
		return row
	end
	-- (The line behind the discs, from the first's centre to the last's.)
	local line = blank(row, "Line", UDim2.new(1 - 1 / n, 0, 0, 2))
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0, size / 2)
	line.BackgroundTransparency = 0
	line.BackgroundColor3 = WHITE
	local lg = Instance.new("UIGradient")
	lg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Info.lift(accent, 0.2)),
		ColorSequenceKeypoint.new(1, C.gold),
	})
	lg.Transparency = NumberSequence.new(0.35)
	lg.Parent = line
	for i, beat in beats do
		local cell = blank(row, "Beat" .. i, UDim2.new(1 / n, 0, 1, 0))
		cell.Position = UDim2.new((i - 1) / n, 0, 0, 0)
		cell:SetAttribute("Words", beat.words)
		local disc = Info.disc(cell, beat.icon, size, accent, "Icon")
		disc.AnchorPoint = Vector2.new(0.5, 0)
		disc.Position = UDim2.fromScale(0.5, 0)
		local badge = Instance.new("TextLabel")
		badge.Name = "Number"
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.new(1, -4, 0, 5)
		badge.Size = UDim2.fromOffset(20, 20)
		badge.BackgroundColor3 = C.gold
		badge.Text = tostring(i)
		badge.FontFace = Brand.Fonts.figures
		badge.TextSize = 12
		badge.TextColor3 = C.nearBlack
		corner(badge, UDim.new(1, 0))
		badge.Parent = disc
		Theme.text(cell, beat.words, 13, "bodyBold", {
			Name = "Words",
			AutomaticSize = Enum.AutomaticSize.None,
			Position = UDim2.fromOffset(4, size + 6),
			Size = UDim2.new(1, -8, 0, 40),
			TextYAlignment = Enum.TextYAlignment.Top,
			TextColor3 = C.bone,
		})
	end
	return row
end

-- A ladder: ranks from the first (at the foot) to the last (at the top), each with its ring, a bar
-- of its colour, its name and what it takes. Ranks reached are lit; a marker on the rail at the
-- left points to where you stand.
function Info.ladder(parent: Instance, rungs: { Rung }, current: number, order: number?, rungHeight: number?): Frame
	local h = rungHeight or 38
	local n = #rungs
	local ladder = blank(parent, "Ladder", UDim2.new(1, 0, 0, n * h + 8), order)
	ladder:SetAttribute("Current", current)
	-- The rail: each rank's colour, top to bottom.
	local rail = blank(ladder, "Rail", UDim2.new(0, 8, 1, -h + 8))
	rail.Position = UDim2.fromOffset(10, h / 2 - 4)
	rail.BackgroundTransparency = 0
	rail.BackgroundColor3 = WHITE
	corner(rail, UDim.new(1, 0))
	local keys = {}
	for k = 0, math.min(n - 1, 18) do
		local i = n - math.floor(k * (n - 1) / math.max(1, math.min(n - 1, 18)))
		table.insert(keys, ColorSequenceKeypoint.new(if n > 1 then k / math.min(n - 1, 18) else 0, rungs[i].tint))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, rungs[1].tint))
	end
	local rg = Instance.new("UIGradient")
	rg.Rotation = 90
	rg.Color = ColorSequence.new(keys)
	rg.Parent = rail
	for i, rung in rungs do
		local y = (n - i) * h
		local lit = rung.reached == true
		local row = blank(ladder, "Rung" .. i, UDim2.new(1, -36, 0, h - 6))
		row.Position = UDim2.fromOffset(36, y + 3)
		row:SetAttribute("Reached", lit)
		local ring = Info.disc(row, rung.icon or tostring(i), h - 8, if lit then rung.tint else rung.tint:Lerp(BLACK, 0.55), "Ring")
		ring.AnchorPoint = Vector2.new(0, 0.5)
		ring.Position = UDim2.fromScale(0, 0.5)
		-- The bar: full and glossy where reached, an empty track where not.
		local bar = blank(row, "Bar", UDim2.new(0.34, 0, 0, math.min(18, h - 18)))
		bar.AnchorPoint = Vector2.new(0, 0.5)
		bar.Position = UDim2.new(0, h + 2, 0.5, 0)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = if lit then rung.tint else rung.tint:Lerp(BLACK, 0.78)
		corner(bar, UDim.new(1, 0))
		stroke(bar, rung.tint:Lerp(WHITE, 0.4), if lit then 0.35 else 0.75, 1.5)
		if lit then
			local shine = blank(bar, "Shine", UDim2.new(1, -10, 0.32, 0))
			shine.Position = UDim2.new(0, 5, 0, 2)
			shine.BackgroundTransparency = 0.6
			shine.BackgroundColor3 = WHITE
			corner(shine, UDim.new(1, 0))
		end
		local words = blank(row, "Words", UDim2.new(0.66, -(h + 14), 1, 0))
		words.AnchorPoint = Vector2.new(1, 0)
		words.Position = UDim2.fromScale(1, 0)
		local wl = Theme.list(words, 0)
		wl.HorizontalAlignment = Enum.HorizontalAlignment.Left
		wl.VerticalAlignment = Enum.VerticalAlignment.Center
		Theme.text(words, rung.name, 15, "bodyBold", {
			Name = "Name",
			LayoutOrder = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = if lit then Info.lift(rung.tint, 0.35) else C.dim,
		})
		if rung.value then
			Theme.text(words, rung.value, 12, "body", {
				Name = "Value",
				LayoutOrder = 2,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = false,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextColor3 = if lit then C.smoke else C.dim,
			})
		end
	end
	-- The marker on the rail: where you stand.
	if current >= 1 and current <= n then
		local marker = Instance.new("Frame")
		marker.Name = "Marker"
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Position = UDim2.fromOffset(14, (n - current) * h + h / 2)
		marker.Size = UDim2.fromOffset(20, 20)
		marker.BackgroundColor3 = C.nearBlack
		marker.BorderSizePixel = 0
		corner(marker, UDim.new(1, 0))
		stroke(marker, C.brightGold, 0, 3)
		local arrow = Instance.new("TextLabel")
		arrow.Name = "Arrow"
		arrow.BackgroundTransparency = 1
		arrow.Position = UDim2.fromOffset(18, -1)
		arrow.Size = UDim2.fromOffset(12, 20)
		arrow.Text = "▶"
		arrow.TextSize = 11
		arrow.FontFace = Brand.Fonts.figures
		arrow.TextColor3 = C.brightGold
		arrow.Parent = marker
		marker.Parent = ladder
	end
	return ladder
end

-- A strip: stops along a line, left to right (the first to the last), each a disc of its colour
-- with a word under it, lit where reached; the one you stand at is larger, ringed bright, with a
-- marker under its word. Each stop is named "Rung" .. i, so a screen can make them taps.
function Info.strip(parent: Instance, rungs: { Rung }, current: number, order: number?, discSize: number?): Frame
	local size = discSize or 40
	local n = #rungs
	-- (Many stops: their names take turns, one row and the next, so each has two stops' room.)
	local stagger = n > 6
	local f = blank(parent, "Strip", UDim2.new(1, 0, 0, size + (if stagger then 58 else 44)), order)
	f:SetAttribute("Current", current)
	local line = blank(f, "Line", UDim2.new(1 - 1 / math.max(1, n), 0, 0, 2))
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0, size / 2 + 4)
	line.BackgroundTransparency = 0.4
	line.BackgroundColor3 = C.gold
	-- (The line lit gold as far as the guest has come.)
	if current > 1 and n > 1 then
		local lit = blank(line, "Lit", UDim2.fromScale(math.clamp((current - 1) / (n - 1), 0, 1), 1))
		lit.BackgroundTransparency = 0
		lit.BackgroundColor3 = C.brightGold
	end
	for i, rung in rungs do
		local here = i == current
		local cell = blank(f, "Rung" .. i, UDim2.new(1 / n, 0, 1, 0))
		cell.Position = UDim2.new((i - 1) / n, 0, 0, 0)
		cell:SetAttribute("Reached", rung.reached == true)
		local d = if here then size + 8 else size
		local disc = Info.disc(cell, rung.icon or tostring(i), d, if rung.reached then rung.tint else rung.tint:Lerp(BLACK, 0.6), "Ring")
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.new(0.5, 0, 0, size / 2 + 4)
		if here then
			stroke(disc, C.brightGold, 0, 3)
		end
		if not rung.reached then
			(disc:FindFirstChild("Glyph") :: TextLabel).TextColor3 = C.dim
		end
		local low = stagger and i % 2 == 0
		if low then
			local tick = blank(cell, "Tick", UDim2.fromOffset(1, 12))
			tick.AnchorPoint = Vector2.new(0.5, 0)
			tick.Position = UDim2.new(0.5, 0, 0, size + 12)
			tick.BackgroundTransparency = 0.5
			tick.BackgroundColor3 = if rung.reached then rung.tint else C.dim
		end
		Theme.text(cell, rung.name, 11, "bodyBold", {
			Name = "Name",
			AutomaticSize = Enum.AutomaticSize.None,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, size + 12 + (if low then 15 else 0)),
			Size = UDim2.new(if stagger then 2 else 1, -4, 0, 15),
			TextWrapped = false,
			TextColor3 = if here then C.brightGold elseif rung.reached then Info.lift(rung.tint, 0.4) else C.dim,
		})
		if here then
			local mark = Instance.new("TextLabel")
			mark.Name = "Marker"
			mark.BackgroundTransparency = 1
			mark.AnchorPoint = Vector2.new(0.5, 0)
			mark.Position = UDim2.new(0.5, 0, 0, size + (if stagger then 42 else 28))
			mark.Size = UDim2.fromOffset(16, 12)
			mark.Text = "▲"
			mark.TextSize = 11
			mark.FontFace = Brand.Fonts.figures
			mark.TextColor3 = C.brightGold
			mark.Parent = cell
		end
	end
	return f
end

-- Bars: each row a label, a bar that is its share (of the largest), and its figure at the end.
function Info.bars(parent: Instance, rows: { Bar }, order: number?, rowHeight: number?): Frame
	local h = rowHeight or 26
	local f = blank(parent, "Bars", UDim2.new(1, 0, 0, #rows * h), order)
	local most = 0
	for _, r in rows do
		most = math.max(most, r.share)
	end
	for i, r in rows do
		local row = blank(f, "Bar" .. i, UDim2.new(1, 0, 0, h - 4))
		row.Position = UDim2.fromOffset(0, (i - 1) * h)
		row:SetAttribute("Share", r.share)
		Theme.text(row, Caps(r.label), 11, "caps", {
			Name = "Label",
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(0.26, 0, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = false,
			TextColor3 = Info.lift(r.colour, 0.3),
		})
		local track = blank(row, "Track", UDim2.new(0.56, 0, 0, math.min(14, h - 10)))
		track.AnchorPoint = Vector2.new(0, 0.5)
		track.Position = UDim2.new(0.27, 0, 0.5, 0)
		track.BackgroundTransparency = 0.2
		track.BackgroundColor3 = r.colour:Lerp(BLACK, 0.85)
		corner(track, UDim.new(1, 0))
		stroke(track, r.colour, 0.7)
		local fill = blank(track, "Fill", UDim2.fromScale(if most > 0 then math.max(0.03, r.share / most) else 0, 1))
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = r.colour
		corner(fill, UDim.new(1, 0))
		local shine = blank(fill, "Shine", UDim2.new(1, -6, 0.34, 0))
		shine.Position = UDim2.new(0, 3, 0, 1)
		shine.BackgroundTransparency = 0.6
		shine.BackgroundColor3 = WHITE
		corner(shine, UDim.new(1, 0))
		Theme.text(row, r.text, 14, "bodyBold", {
			Name = "Figure",
			AutomaticSize = Enum.AutomaticSize.None,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0.16, 0, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextWrapped = false,
			TextColor3 = C.bone,
		})
	end
	return f
end

-- A small chip: an icon and a few words, in a pill of its colour (as wide as its words, or `width`
-- wide with the words set smaller to fit).
function Info.chip(parent: Instance, icon: string, words: string, accent: Color3, order: number?, width: number?, maxWidth: number?): TextLabel
	local text = if icon ~= "" then icon .. "  " .. words else words
	local w = width or math.ceil(Theme.measure(text, Theme.textSize(12, "bodyBold"), Brand.Fonts.bodyBold).X) + 22
	if maxWidth then
		w = math.min(w, maxWidth)
	end
	local chip = Theme.text(parent, text, 12, "bodyBold", {
		Name = "Chip",
		LayoutOrder = order or 0,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromOffset(w, 24),
		TextWrapped = false,
		TextColor3 = Info.lift(accent, 0.45),
		BackgroundTransparency = 0.2,
		BackgroundColor3 = accent:Lerp(BLACK, 0.78),
	})
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = chip
	Theme.fit(chip, 12, 9)
	corner(chip, UDim.new(1, 0))
	stroke(chip, accent, 0.5)
	return chip
end

-- A row of level pips: one segment a level, lit in the accent up to `level`, the next one ringed
-- (what the key buys), the rest dim. Attribute Level on the row; each "Pip"..i has Owned.
function Info.pips(parent: Instance, level: number, top: number, accent: Color3, order: number?, height: number?): Frame
	local h = height or 8
	local row = blank(parent, "Pips", UDim2.new(1, 0, 0, h), order)
	row:SetAttribute("Level", level)
	local n = math.max(1, top)
	local gap = if n > 8 then 2 else 4
	for i = 1, n do
		local owned = i <= level
		local p = blank(row, "Pip" .. i, UDim2.new(1 / n, -math.ceil(gap * (n - 1) / n), 1, 0))
		p.Position = UDim2.new((i - 1) / n, math.floor((i - 1) * gap / n), 0, 0)
		p.BackgroundTransparency = if owned then 0 else 0.3
		p.BackgroundColor3 = if owned then accent else accent:Lerp(BLACK, 0.82)
		p:SetAttribute("Owned", owned)
		corner(p, UDim.new(1, 0))
		if owned then
			local shine = blank(p, "Shine", UDim2.new(1, -4, 0.4, 0))
			shine.Position = UDim2.new(0, 2, 0, 1)
			shine.BackgroundTransparency = 0.6
			shine.BackgroundColor3 = WHITE
			corner(shine, UDim.new(1, 0))
		else
			stroke(p, accent, if i == level + 1 then 0.15 else 0.7)
		end
	end
	return row
end

-- A glossy progress meter: a track, its fill (the share, 0 to 1) and a shine. Attribute Share.
function Info.meter(parent: Instance, share: number, accent: Color3, order: number?, height: number?): Frame
	local h = height or 10
	local track = blank(parent, "Meter", UDim2.new(1, 0, 0, h), order)
	local s = math.clamp(if share == share then share else 0, 0, 1)
	track:SetAttribute("Share", s)
	track.BackgroundTransparency = 0.2
	track.BackgroundColor3 = accent:Lerp(BLACK, 0.85)
	corner(track, UDim.new(1, 0))
	stroke(track, accent, 0.65)
	local fill = blank(track, "Fill", UDim2.fromScale(if s > 0 then math.max(0.03, s) else 0, 1))
	fill.BackgroundTransparency = if s > 0 then 0 else 1
	fill.BackgroundColor3 = accent
	corner(fill, UDim.new(1, 0))
	local shine = blank(fill, "Shine", UDim2.new(1, -6, 0.36, 0))
	shine.Position = UDim2.new(0, 3, 0, 1)
	shine.BackgroundTransparency = 0.6
	shine.BackgroundColor3 = WHITE
	corner(shine, UDim.new(1, 0))
	return track
end

return Info
