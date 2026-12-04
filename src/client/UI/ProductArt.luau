--!strict
-- A picture of each piece the house sells, drawn from what it is (its kind and its style), for the
-- Boutique's shelves, the Wardrobe and gifts: a little felt table in its felt and rims, a lamp
-- glowing in its colour, a trail of sparks in its colour, a nameplate in its frame and fill, the
-- back of a card in its pattern, a flourish's drift, a gesture and an outfit on a hanger, each on
-- a softly lit backdrop with the piece's own colour behind it. All drawn with the interface's own
-- shapes: nothing to upload, nothing to load.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)

local ProductArt = {}

local rgb = Color3.fromRGB
local C = Brand.Colours

local function corner(f: GuiObject, r: number | UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = if typeof(r) == "UDim" then r else UDim.new(0, r :: number)
	c.Parent = f
end

local function box(parent: Instance, name: string, colour: Color3, x: number, y: number, w: number, h: number, round: number?, z: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = colour
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.ZIndex = z or 3
	if round then
		corner(f, UDim.new(round, 0))
	end
	f.Parent = parent
	return f
end

local function shade(target: GuiObject, top: Color3, bottom: Color3, rotation: number?)
	local g = Instance.new("UIGradient")
	g.Rotation = rotation or 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = target
end

local function glyph(parent: Instance, text: string, x: number, y: number, size: number, z: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "Glyph"
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(x, y)
	l.Size = UDim2.fromScale(size, size)
	l.TextScaled = true
	l.Text = text
	l.ZIndex = z or 4
	l.Parent = parent
	return l
end

local function colourOf(style: { [string]: any }?, fallback: Color3): Color3
	if style then
		for _, k in { "colour", "felt", "back", "frame" } do
			local c = style[k]
			if typeof(c) == "Color3" then
				return c
			end
		end
	end
	return fallback
end

local OUTFITS: { [string]: string } = { velvet = "🧥", gown = "👗", tux = "🤵", cape = "🦸" }
local GESTURES: { [string]: string } = { tipHat = "🎩", applause = "👏", bow = "🙇" }
local FLOURISH: { [string]: string } = { leaf = "✨", snuff = "🕯️", spray = "🍾" }

-- The backdrop: a rounded tile lit from above, the piece's colour glowing in its middle.
local function backdrop(parent: Instance, accent: Color3, size: number): Frame
	local tile = Instance.new("Frame")
	tile.Name = "ProductArt"
	tile.BorderSizePixel = 0
	tile.Size = UDim2.fromOffset(size, size)
	tile.BackgroundColor3 = Color3.new(1, 1, 1)
	tile.ClipsDescendants = true
	tile.ZIndex = 2
	corner(tile, math.floor(size * 0.18))
	shade(tile, rgb(44, 42, 50), rgb(12, 12, 16))
	local glow = box(tile, "Glow", accent, 0.5, 0.55, 0.95, 0.95, 1, 2)
	glow.BackgroundTransparency = 0.55
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.6, 0.85),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Parent = glow
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = C.gold
	edge.Transparency = 0.25
	edge.Thickness = 1.5
	edge.Parent = tile
	tile.Parent = parent
	return tile
end

-- Draws the picture for a piece (`kind`, `style`) at `size` pixels square into `parent`.
function ProductArt.draw(parent: Instance, kind: string?, style: { [string]: any }?, size: number?): Frame
	local s: { [string]: any } = style or {}
	local px = size or 64
	local accent = colourOf(s, C.gold)
	local tile = backdrop(parent, accent, px)
	if kind == "table" then
		-- A felt card table seen from a little above: its shadow, two legs, the rim in its wood, the
		-- felt inside with a fine gold line, and a hand of cards fanned on it.
		local rim = if typeof(s.rim) == "Color3" then s.rim else rgb(92, 58, 34)
		local dark = rim:Lerp(Color3.new(0, 0, 0), 0.45)
		local shadow = box(tile, "Shadow", Color3.new(0, 0, 0), 0.5, 0.86, 0.78, 0.12, 1, 2)
		shadow.BackgroundTransparency = 0.55
		for i, x in { 0.27, 0.73 } do
			local leg = box(tile, "Leg" .. i, Color3.new(1, 1, 1), x, 0.72, 0.07, 0.28, 0.3, 3)
			shade(leg, rim, dark, 0)
		end
		local apron = box(tile, "Apron", dark, 0.5, 0.6, 0.86, 0.2, 0.5, 4)
		apron.BackgroundTransparency = 0
		local top = box(tile, "Rim", Color3.new(1, 1, 1), 0.5, 0.5, 0.88, 0.46, 0.5, 5)
		shade(top, rim:Lerp(Color3.new(1, 1, 1), 0.35), rim:Lerp(Color3.new(0, 0, 0), 0.2))
		local felt = box(tile, "Felt", Color3.new(1, 1, 1), 0.5, 0.5, 0.72, 0.32, 0.5, 6)
		shade(felt, accent:Lerp(Color3.new(1, 1, 1), 0.22), accent:Lerp(Color3.new(0, 0, 0), 0.3))
		local line = Instance.new("UIStroke")
		line.Color = C.lightGold
		line.Thickness = 1
		line.Transparency = 0.35
		line.Parent = felt
		for i, turn in { -16, 0, 16 } do
			local card = box(tile, "Card" .. i, rgb(250, 246, 236), 0.44 + i * 0.04, 0.49, 0.1, 0.15, 0.15, 7 + i)
			card.Rotation = turn
			local ce = Instance.new("UIStroke")
			ce.Color = C.gold
			ce.Thickness = 1
			ce.Parent = card
		end
	elseif kind == "lamp" then
		-- A hanging lamp: the cord, a shade in the lamp's colour, the bulb, and its light widening
		-- down to a warm pool on the floor.
		for i = 1, 6 do
			local t = i / 6
			local beam = box(tile, "Beam" .. i, accent:Lerp(Color3.new(1, 1, 1), 0.35), 0.5, 0.5 + t * 0.34, 0.26 + t * 0.5, 0.08, 0.5, 2)
			beam.BackgroundTransparency = 0.55 + t * 0.35
		end
		local pool = box(tile, "Pool", accent:Lerp(Color3.new(1, 1, 1), 0.4), 0.5, 0.88, 0.78, 0.12, 1, 3)
		pool.BackgroundTransparency = 0.45
		local cord = box(tile, "Cord", rgb(200, 170, 110), 0.5, 0.13, 0.025, 0.26, nil, 4)
		cord.BackgroundTransparency = 0.1
		local cap = box(tile, "Cap", C.gold, 0.5, 0.27, 0.12, 0.05, 1, 5)
		cap.BackgroundTransparency = 0
		local crown = box(tile, "Crown", Color3.new(1, 1, 1), 0.5, 0.33, 0.3, 0.1, 0.4, 5)
		shade(crown, accent:Lerp(Color3.new(1, 1, 1), 0.55), accent:Lerp(Color3.new(1, 1, 1), 0.2))
		local shade_ = box(tile, "Shade", Color3.new(1, 1, 1), 0.5, 0.42, 0.56, 0.16, 0.45, 5)
		shade(shade_, accent:Lerp(Color3.new(1, 1, 1), 0.3), accent:Lerp(Color3.new(0, 0, 0), 0.25))
		local trim = box(tile, "Trim", C.lightGold, 0.5, 0.5, 0.56, 0.025, 1, 6)
		trim.BackgroundTransparency = 0.15
		local bulb = box(tile, "Bulb", rgb(255, 250, 230), 0.5, 0.53, 0.12, 0.08, 1, 6)
		bulb.BackgroundTransparency = 0
	elseif kind == "trail" then
		-- (Build 110) A ribbon of light behind a small figure in motion.
		local tail = if typeof(s.colour2) == "Color3" then s.colour2 else accent:Lerp(Color3.new(1, 1, 1), 0.45)
		local ribbon = box(tile, "Ribbon", accent, 0.42, 0.62, 0.64, 0.16, 0.5, 2)
		ribbon.Rotation = -12
		local rg = Instance.new("UIGradient")
		rg.Color = if s.rainbow then ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(70, 255, 170)), ColorSequenceKeypoint.new(0.5, rgb(80, 200, 255)), ColorSequenceKeypoint.new(1, rgb(170, 90, 255)) }) else ColorSequence.new(tail, accent)
		rg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		rg.Parent = ribbon
		box(tile, "Runner", rgb(30, 30, 38), 0.76, 0.5, 0.16, 0.16, 1, 5)
		box(tile, "Body", rgb(22, 22, 28), 0.76, 0.66, 0.2, 0.2, 0.4, 4)
		for i = 1, 7 do
			local t = i / 7
			local x = 0.18 + t * 0.62
			local y = 0.72 - math.sin(t * math.pi * 0.85) * 0.42
			local r = 0.06 + t * 0.1
			local dot = box(tile, "Spark" .. i, accent:Lerp(Color3.new(1, 1, 1), t * 0.4), x, y, r, r, 1, 3 + i)
			dot.BackgroundTransparency = 0.6 - t * 0.6
		end
		glyph(tile, "✨", 0.8, 0.26, 0.3, 12)
	elseif kind == "nameplate" then
		-- A small plate in its frame and fill, a name in its line colour.
		local frameC = if typeof(s.frame) == "Color3" then s.frame else C.gold
		local fillC = if typeof(s.fill) == "Color3" then s.fill else rgb(20, 18, 14)
		local lineC = if typeof(s.line) == "Color3" then s.line else C.lightGold
		local plate = box(tile, "Plate", fillC, 0.5, 0.5, 0.82, 0.38, 0.4)
		local pe = Instance.new("UIStroke")
		pe.Color = frameC
		pe.Thickness = 2
		pe.Parent = plate
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Size = UDim2.fromScale(1, 1)
		name.Text = "YOU"
		name.TextScaled = true
		name.FontFace = Brand.Fonts.heavy
		name.TextColor3 = lineC
		name.ZIndex = 5
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.2, 0)
		pad.PaddingBottom = UDim.new(0.2, 0)
		pad.Parent = name
		name.Parent = plate
	elseif kind == "card" then
		-- The back of a card in its colour and pattern, tilted, another behind it.
		local back = accent
		local behind = box(tile, "Behind", back:Lerp(Color3.new(0, 0, 0), 0.4), 0.42, 0.5, 0.44, 0.64, 0.12)
		behind.Rotation = -12
		local card = box(tile, "Card", back, 0.56, 0.5, 0.44, 0.64, 0.12, 4)
		card.Rotation = 8
		local ce = Instance.new("UIStroke")
		ce.Color = C.lightGold
		ce.Thickness = 1.5
		ce.Parent = card
		local pattern = tostring(s.pattern or "")
		local mark = if pattern == "monogram" then "MN" elseif pattern == "pinstripe" then "║" else "❖"
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Text = mark
		l.TextScaled = true
		l.FontFace = Brand.Fonts.heavy
		l.TextColor3 = C.lightGold
		l.TextTransparency = 0.15
		l.ZIndex = 5
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.25, 0)
		pad.PaddingBottom = UDim.new(0.25, 0)
		pad.PaddingLeft = UDim.new(0.15, 0)
		pad.PaddingRight = UDim.new(0.15, 0)
		pad.Parent = l
		l.Parent = card
	elseif kind == "chime" then
		glyph(tile, "🔔", 0.46, 0.54, 0.56)
		for i = 1, 2 do
			local ring = box(tile, "Wave" .. i, Color3.new(1, 1, 1), 0.7 + i * 0.06, 0.4, 0.12 + i * 0.12, 0.24 + i * 0.16, 1, 3)
			ring.BackgroundTransparency = 1
			local st = Instance.new("UIStroke")
			st.Color = C.lightGold
			st.Thickness = 1.5
			st.Transparency = 0.2 + i * 0.25
			st.Parent = ring
		end
	elseif kind == "flourish" then
		glyph(tile, FLOURISH[tostring(s.kind)] or "✨", 0.5, 0.52, 0.62)
	elseif kind == "gesture" then
		glyph(tile, GESTURES[tostring(s.animation)] or "👋", 0.5, 0.52, 0.62)
	elseif kind == "look" and type(s.accessory) == "string" then
		-- (Build 110) A drawn outfit: a figure in obsidian, wearing it.
		local acc = s.accessory :: string
		local trim = if typeof(s.accent) == "Color3" then s.accent else C.gold
		if acc == "cape" then
			local cape = box(tile, "Cape", accent, 0.5, 0.7, 0.62, 0.56, 0.18, 3)
			shade(cape, accent:Lerp(Color3.new(1, 1, 1), 0.15), accent:Lerp(Color3.new(0, 0, 0), 0.45))
		elseif acc == "wings" then
			for i, x in { 0.27, 0.73 } do
				local wing = box(tile, "Wing" .. i, accent, x, 0.5, 0.34, 0.5, 0.6, 3)
				wing.Rotation = if i == 1 then -24 else 24
				shade(wing, Color3.new(1, 1, 1), accent:Lerp(trim, 0.4))
			end
		end
		local shoulders = box(tile, "Shoulders", rgb(28, 28, 34), 0.5, 0.84, 0.56, 0.34, 0.45, 4)
		shade(shoulders, rgb(44, 44, 52), rgb(16, 16, 20))
		local head = box(tile, "Head", rgb(36, 36, 44), 0.5, 0.48, 0.3, 0.3, 1, 5)
		shade(head, rgb(58, 58, 68), rgb(24, 24, 30))
		if acc == "crown" then
			local band = box(tile, "Crown", accent, 0.5, 0.3, 0.34, 0.12, 0.15, 6)
			shade(band, accent:Lerp(Color3.new(1, 1, 1), 0.3), accent)
			for i, x in { 0.37, 0.5, 0.63 } do
				local spike = box(tile, "Spike" .. i, accent, x, 0.22, 0.07, 0.1, 0.2, 6)
				spike.Rotation = 45
				box(tile, "Jewel" .. i, trim, x, 0.3, 0.05, 0.05, 1, 7)
			end
		elseif acc == "halo" then
			local ring = box(tile, "Halo", accent, 0.5, 0.26, 0.38, 0.1, 1, 6)
			ring.BackgroundTransparency = 1
			local edge = Instance.new("UIStroke")
			edge.Color = accent
			edge.Thickness = math.max(2, px * 0.03)
			edge.Parent = ring
		elseif acc == "tophat" then
			box(tile, "Brim", accent, 0.5, 0.34, 0.42, 0.05, 0.5, 6)
			box(tile, "Crown", accent, 0.5, 0.2, 0.26, 0.24, 0.1, 6)
			box(tile, "Band", trim, 0.5, 0.29, 0.26, 0.04, 0, 7)
		elseif acc == "shades" then
			for i, x in { 0.43, 0.57 } do
				box(tile, "Lens" .. i, accent, x, 0.47, 0.11, 0.07, 0.4, 6)
			end
			box(tile, "Bridge", trim, 0.5, 0.455, 0.05, 0.015, 0, 6)
		elseif acc == "chain" then
			for i = 0, 8 do
				local t = i / 8
				box(tile, "Link" .. i, if i % 2 == 1 then trim else accent, 0.36 + t * 0.28, 0.72 + math.sin(t * math.pi) * 0.1, 0.05, 0.05, 1, 6)
			end
		elseif acc == "stole" then
			local stole = box(tile, "Stole", accent, 0.5, 0.74, 0.62, 0.14, 0.5, 6)
			shade(stole, Color3.new(1, 1, 1), accent)
		elseif acc == "laurel" then
			for i = 0, 6 do
				local t = i / 6
				local leaf = box(tile, "Leaf" .. i, accent, 0.36 + t * 0.28, 0.36 - math.sin(t * math.pi) * 0.04, 0.06, 0.035, 1, 6)
				leaf.Rotation = -30 + t * 60
			end
		elseif acc == "cape" then
			box(tile, "Clasp", trim, 0.5, 0.68, 0.36, 0.04, 0.5, 6)
		-- (Build 121) Street luxury.
		elseif acc == "cap" then
			local dome = box(tile, "Cap", accent, 0.5, 0.37, 0.34, 0.12, 0.5, 6)
			shade(dome, accent:Lerp(Color3.new(1, 1, 1), 0.2), accent)
			box(tile, "Brim", accent, 0.43, 0.43, 0.24, 0.04, 0.5, 6)
			box(tile, "Logo", trim, 0.5, 0.37, 0.07, 0.05, 0.3, 7)
		elseif acc == "earrings" then
			for i, x in { 0.34, 0.66 } do
				box(tile, "Stud" .. i, accent, x, 0.52, 0.045, 0.045, 1, 7)
				if trim ~= accent then
					local hoop = box(tile, "Hoop" .. i, trim, x, 0.58, 0.07, 0.07, 1, 7)
					hoop.BackgroundTransparency = 1
					local e = Instance.new("UIStroke")
					e.Color = trim
					e.Thickness = math.max(1.5, px * 0.015)
					e.Parent = hoop
				end
			end
		elseif acc == "grillz" then
			box(tile, "Grillz", accent, 0.5, 0.56, 0.16, 0.04, 0.3, 7)
			for i = 0, 3 do
				box(tile, "Gem" .. i, trim, 0.455 + i * 0.03, 0.56, 0.02, 0.02, 1, 8)
			end
		elseif acc == "fatchain" then
			for i = 0, 6 do
				local t = i / 6
				box(tile, "Link" .. i, accent, 0.34 + t * 0.32, 0.72 + math.sin(t * math.pi) * 0.12, 0.08, 0.06, 0.4, 6)
			end
			box(tile, "Medallion", trim, 0.5, 0.86, 0.09, 0.09, 1, 7)
		elseif acc == "headphones" then
			box(tile, "Band", accent, 0.5, 0.68, 0.44, 0.04, 0.5, 6)
			for i, x in { 0.3, 0.7 } do
				box(tile, "Cup" .. i, accent, x, 0.72, 0.1, 0.12, 0.5, 7)
				box(tile, "Ring" .. i, trim, x, 0.72, 0.05, 0.07, 0.5, 8)
			end
		elseif acc == "sweatsuit" then
			local suit = box(tile, "Suit", accent, 0.5, 0.84, 0.56, 0.34, 0.45, 5)
			shade(suit, accent:Lerp(Color3.new(1, 1, 1), 0.35), accent:Lerp(Color3.new(0, 0, 0), 0.25))
			for i, x in { 0.25, 0.75 } do
				box(tile, "Stripe" .. i, trim, x, 0.84, 0.02, 0.3, 0, 6)
			end
			for i = 1, 5 do
				box(tile, "Glint" .. i, Color3.new(1, 1, 1), 0.3 + i * 0.08, 0.76 + (i % 2) * 0.1, 0.02, 0.02, 1, 7)
			end
		end
	elseif kind == "aura" then
		-- (Build 110) A figure in the aura's light: curtains of colour behind, sparks round it.
		local c1 = if type(s.aurora) == "table" and typeof(s.aurora[1]) == "Color3" then s.aurora[1] elseif type(s.colours) == "table" and typeof(s.colours[1]) == "Color3" then s.colours[1] else C.gold
		local c2 = if type(s.aurora) == "table" and typeof(s.aurora[2]) == "Color3" then s.aurora[2] elseif type(s.colours) == "table" and typeof(s.colours[2]) == "Color3" then s.colours[2] else c1
		for i = 1, 4 do
			local band = box(tile, "Curtain" .. i, c1, 0.2 + i * 0.12, 0.48, 0.1, 0.78, 0.5, 2)
			band.Rotation = -10 + i * 6
			band.BackgroundTransparency = 0.35
			local g = Instance.new("UIGradient")
			g.Rotation = 90
			g.Color = ColorSequence.new(c1, c2)
			g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.2), NumberSequenceKeypoint.new(1, 1) })
			g.Parent = band
		end
		local glow = box(tile, "Glow", c1, 0.5, 0.62, 0.6, 0.6, 1, 3)
		glow.BackgroundTransparency = 0.7
		box(tile, "Shoulders", rgb(22, 22, 28), 0.5, 0.86, 0.46, 0.3, 0.45, 4)
		box(tile, "Head", rgb(30, 30, 38), 0.5, 0.56, 0.24, 0.24, 1, 5)
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			local spark = box(tile, "Spark" .. i, c2:Lerp(Color3.new(1, 1, 1), 0.4), 0.5 + math.cos(a) * 0.32, 0.6 + math.sin(a) * 0.28, 0.04, 0.04, 1, 6)
			spark.BackgroundTransparency = 0.1
		end
	elseif kind == "look" then
		-- On a hanger.
		local hook = box(tile, "Hook", C.lightGold, 0.5, 0.14, 0.04, 0.12, 1, 4)
		hook.BackgroundTransparency = 0.1
		local bar = box(tile, "Hanger", C.lightGold, 0.5, 0.22, 0.56, 0.04, 1, 4)
		bar.BackgroundTransparency = 0.1
		glyph(tile, OUTFITS[tostring(s.outfit)] or "👔", 0.5, 0.6, 0.6, 5)
	else
		glyph(tile, "🎁", 0.5, 0.52, 0.58)
	end
	return tile
end

return ProductArt
