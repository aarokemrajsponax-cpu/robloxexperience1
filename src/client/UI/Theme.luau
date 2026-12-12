--!strict
-- The look of every panel (Build 65, natural): dark lacquer with rounded corners, a fine still edge
-- of gold, and a soft shadow beneath (no glow, no turning light); headings in heavy Gotham capitals
-- in warm ivory-gold, everything else in lighter Gotham SSm; gold keys that press in. Text follows
-- the Text size and Lettering settings live.
--
-- Typography: every size is set on one scale (Theme.Scale), with line spacing by kind; keys set
-- their words at a fixed size (never TextScaled, which squeezes letters), a step smaller only if
-- they'd not fit; and panels are plain Frames faded by Fade, never CanvasGroups (which draw text
-- into a texture and soften it).

local ContentProvider = game:GetService("ContentProvider")
local HapticService = game:GetService("HapticService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Caps = require(ReplicatedStorage.Shared.Caps)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Settings = require(ReplicatedStorage.Shared.Settings)
local Root = require(script.Parent.Root)
local Flourish = require(script.Parent.Flourish)
local State = require(script.Parent.Parent.State)

local Theme = {}

local C = Brand.Colours

---------------------------------------------------------------------------------------------------
-- Moods: the colours a panel and its keys are painted in. Everyday, the house's black and gold (a
-- warm glow of bronze down into deep black, edged in gold, with gold keys). Some places and every
-- holiday have their own: the Grand Prix in racing red and carbon, Halloween in violet and
-- pumpkin, Christmas in pine and crimson, the Harvest in amber, Easter in pastels, St Patrick's in
-- emerald. A panel's own words stay as they are; only the glass and the keys change.
---------------------------------------------------------------------------------------------------
export type Mood = {
	panel: { Color3 }, -- the glass, from its top corner down to its foot
	edge: { Color3 }, -- its outline, round from the light
	line: Color3, -- the line of light along its top
	gold: { Color3 }, -- a bright key, top to foot (its words are dark)
	goldText: Color3,
	goldEdge: Color3,
	plain: Color3, -- a plain key
	plainGlow: Color3, -- the glow at its top, fading down into it
	plainText: Color3,
	accent: Color3, -- the small capitals over a heading
}
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
-- (Build 109, the Maison design language) Every room's glass is the same obsidian smoked glass:
-- a room's jewel shows only as a soft tint in the glass's top corner, in its edge as it turns from
-- the light, in its small capitals and in the glow of its plain keys. The one primary key on a
-- panel is always champagne leaf with dark words (a holiday or the Grand Prix keeps its own key
-- colour). Gold is the mark of quality, never the whole room.
local CHAMPAGNE_KEY = { rgb(248, 234, 198), rgb(222, 194, 140), rgb(184, 146, 78) }
local OBSIDIAN = { rgb(22, 23, 28), rgb(12, 13, 16), rgb(15, 15, 18) }
-- A room's light: its jewel `hue`, the lighter tone of it for small capitals (`light`), and, for a
-- holiday or the races, its own key colours (`keys`, `keyText`, `keyEdge`).
local function room(hue: Color3, light: Color3, keys: { Color3 }?, keyText: Color3?, keyEdge: Color3?): Mood
	return {
		panel = { hue:Lerp(rgb(20, 21, 26), 0.6), OBSIDIAN[1], OBSIDIAN[2], hue:Lerp(OBSIDIAN[3], 0.86) },
		edge = { rgb(250, 238, 206), rgb(216, 188, 132):Lerp(hue, 0.4), rgb(64, 54, 40) },
		line = light:Lerp(rgb(255, 248, 232), 0.35),
		gold = keys or CHAMPAGNE_KEY,
		goldText = keyText or rgb(28, 20, 6),
		goldEdge = keyEdge or rgb(255, 241, 204),
		plain = rgb(20, 22, 27),
		plainGlow = hue:Lerp(rgb(216, 188, 132), 0.35),
		plainText = rgb(244, 234, 212),
		accent = light,
	}
end
Theme.moods = {
	-- The house's own: obsidian with the faintest warmth at the top, champagne everywhere it matters.
	house = room(rgb(92, 72, 40), rgb(216, 188, 132)),
	grandPrix = room(rgb(150, 20, 32), rgb(255, 128, 124), { rgb(255, 140, 116), rgb(232, 58, 58), rgb(166, 22, 32) }, rgb(20, 6, 6), rgb(255, 176, 166)),
	halloween = room(rgb(110, 44, 140), rgb(255, 170, 84), { rgb(255, 218, 146), rgb(255, 152, 52), rgb(214, 92, 20) }, rgb(24, 10, 4), rgb(255, 204, 128)),
	thanksgiving = room(rgb(150, 76, 22), rgb(242, 176, 92), { rgb(255, 226, 156), rgb(242, 168, 72), rgb(192, 108, 36) }, rgb(28, 14, 4), rgb(255, 222, 164)),
	christmas = room(rgb(22, 110, 66), rgb(236, 206, 138), { rgb(255, 156, 156), rgb(228, 62, 72), rgb(166, 22, 38) }, rgb(18, 6, 6), rgb(255, 222, 222)),
	easter = room(rgb(130, 102, 170), rgb(248, 196, 230), { rgb(255, 238, 248), rgb(248, 194, 230), rgb(192, 168, 250) }, rgb(32, 18, 42), rgb(255, 242, 250)),
	stPatrick = room(rgb(28, 130, 66), rgb(140, 232, 156), { rgb(206, 255, 206), rgb(94, 222, 124), rgb(32, 152, 72) }, rgb(6, 22, 10), rgb(214, 255, 214)),
	-- The house's rooms, each in its own jewel (Theme.PanelLooks says which panel is which).
	amethyst = room(rgb(123, 76, 168), rgb(214, 176, 246)),
	sea = room(rgb(46, 143, 156), rgb(140, 222, 232)),
	emerald = room(rgb(47, 143, 107), rgb(146, 222, 182)),
	sapphire = room(rgb(63, 102, 184), rgb(160, 190, 250)),
	ruby = room(rgb(165, 41, 63), rgb(240, 160, 172)),
	rose = room(rgb(196, 122, 141), rgb(246, 190, 204)),
	champagne = room(rgb(150, 120, 64), rgb(242, 226, 184)),
	-- The street: graphite with a hot-pink edge (the Grand Ballroom's games).
	neon = room(rgb(196, 40, 140), rgb(255, 140, 206)),
	midnight = room(rgb(52, 64, 128), rgb(184, 198, 250)),
} :: { [string]: Mood }

-- Each of the house's panels in its own light, and the house's treasures (pieces from the sorting
-- tables, by case) turning slowly beside its title: the Boutique's jewels and watches, the
-- Vault's collectibles, the Grand Ballroom's jewellery... The owner's own panels keep the house's
-- black and gold, plain.
export type PanelLook = { mood: string, decor: { string }? }
Theme.PanelLooks = {
	GalaCard = { mood = "amethyst", decor = { "jewelry", "accessories", "jewelry" } },
	Ballroom = { mood = "neon" },
	Sabotage = { mood = "neon" },
	IslandCard = { mood = "sea", decor = { "accessories", "money", "watches" } },
	RacingCard = { mood = "grandPrix", decor = { "watches", "keys", "watches" } },
	Boutique = { mood = "ruby", decor = { "jewelry", "watches", "accessories" } },
	GemShop = { mood = "sapphire", decor = { "jewelry", "collectibles", "jewelry" } },
	Curios = { mood = "emerald", decor = { "collectibles", "jewelry", "collectibles" } },
	Showcase = { mood = "emerald", decor = { "collectibles", "watches", "jewelry" } },
	Register = { mood = "champagne", decor = { "collectibles", "money", "keys" } },
	BadgeBook = { mood = "champagne", decor = { "watches", "jewelry", "money" } },
	PrestigeCard = { mood = "champagne", decor = { "jewelry", "money", "jewelry" } },
	Fortune = { mood = "champagne", decor = { "money", "jewelry", "money" } },
	Leaderboard = { mood = "champagne", decor = { "money", "watches", "money" } },
	Wardrobe = { mood = "rose", decor = { "accessories", "jewelry", "accessories" } },
	Bar = { mood = "rose" },
	Admire = { mood = "rose" },
	Suite = { mood = "midnight", decor = { "collectibles", "keys", "accessories" } },
	Settings = { mood = "midnight" },
	Menu = { mood = "midnight", decor = { "keys", "watches", "jewelry" } },
	HowToPlay = { mood = "midnight", decor = { "watches", "jewelry", "keys" } },
	Trade = { mood = "sapphire", decor = { "collectibles", "money", "collectibles" } },
	GrandAuction = { mood = "ruby", decor = { "collectibles", "jewelry", "watches" } },
	LuxeBoard = { mood = "ruby", decor = { "jewelry", "money", "watches" } },
	BasementBoard = { mood = "thanksgiving", decor = { "money", "keys", "money" } },
	Quartermaster = { mood = "midnight", decor = { "keys", "watches", "keys" } },
	Circles = { mood = "sapphire" },
	GuestBook = { mood = "champagne" },
	Calendar = { mood = "ruby", decor = { "jewelry", "accessories", "money" } },
	WelcomeBack = { mood = "champagne", decor = { "money", "jewelry", "watches" } },
	StartHere = { mood = "champagne", decor = { "watches", "jewelry", "money" } },
} :: { [string]: PanelLook }

function Theme.mood(name: string?): Mood
	return Theme.moods[name or "house"] or Theme.moods.house
end

-- The holiday whose game is on, if it has its own colours ("house" otherwise).
function Theme.holidayMood(): string
	local id = Workspace:GetAttribute("HolidayGame")
	return if type(id) == "string" and Theme.moods[id] then id else "house"
end

-- Evenly spaced stops through `colours`.
function Theme.sequence(colours: { Color3 }): ColorSequence
	local n = #colours
	if n == 1 then
		return ColorSequence.new(colours[1])
	end
	local points = {}
	for i, c in colours do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (n - 1), c))
	end
	return ColorSequence.new(points)
end

Theme.colours = {
	glass = Color3.fromRGB(8, 9, 12),
	bone = C.bone,
	smoke = C.smoke,
	dim = C.dim,
	gold = C.gold,
	lightGold = C.lightGold,
	deepGold = C.deepGold,
	accent = C.gold,
	base = C.room,
}

type TextKind = "display" | "italic" | "body" | "light" | "bodyMedium" | "bodyBold" | "caps"

-- The house's type scale. Every piece of text on every panel is set at one of these sizes (a size
-- asked for in between is moved to the nearest), so headings, lines and captions read as one
-- family on every screen instead of a scatter of near-misses:
--   13 captions and small capitals · 14 secondary lines · 16 running text and keys ·
--   18 emphasis · 20 small headings · 24 panel titles · 28, 34, 40 display.
Theme.Scale = { 13, 14, 16, 18, 20, 24, 28, 34, 40 }

function Theme.snap(size: number): number
	local best = Theme.Scale[1]
	for _, step in Theme.Scale do
		if math.abs(step - size) <= math.abs(best - size) then
			best = step
		end
	end
	return if size > Theme.Scale[#Theme.Scale] then size else best
end

-- Line spacing by kind: running text opens up a little, display type sits tight (its heavy capitals
-- stand tall: a touch more room between their lines).
local LINE_HEIGHT: { [string]: number } = { display = 1.12, italic = 1.04, caps = 1.1 }
-- `box`: the words are kept inside their box (a key, a tile): set smaller, past the readable
-- floor if need be (never below `least`), rather than spill over its edges.
type Registered = { label: TextLabel | TextButton, size: number, kind: TextKind, box: boolean?, least: number? }

local registry: { Registered } = {}
-- (Set below: the largest size at which a label's words fit its box.)
local sizeToFit: (label: TextLabel | TextButton, size: number, least: number) -> number
local textScale = 1
local displayFont = Brand.Fonts.display

local clickSound: (() -> ())? = nil
function Theme.onClick(fn: () -> ())
	clickSound = fn
end

local hoverSound: (() -> ())? = nil
function Theme.onHover(fn: () -> ())
	hoverSound = fn
end

-- The house's little sounds for something pressed or pointed at that isn't a key (a card).
function Theme.playClick()
	if clickSound then
		clickSound()
	end
end
function Theme.playHover()
	if hoverSound then
		hoverSound()
	end
end

local function fontFor(kind: TextKind): Font
	if kind == "display" then
		return displayFont
	elseif kind == "italic" then
		return Brand.Fonts.displayItalic
	elseif kind == "light" then
		return Brand.Fonts.light
	elseif kind == "bodyMedium" or kind == "caps" then
		return Brand.Fonts.bodyMedium
	elseif kind == "bodyBold" then
		return Brand.Fonts.bodyBold
	end
	return Brand.Fonts.body
end

-- The smallest a kind of text is ever set (before the guest's text size setting), so no label
-- is too small to read at a glance: small capitals are a touch smaller than running text. When
-- the whole screen is scaled down (a phone, a small Studio window), small text is set larger so
-- it still comes out at least MIN_PX pixels tall, up to FLOOR_MAX.
local FLOOR: { [string]: number } = { caps = 13 }
local FLOOR_TEXT = 14
local MIN_PX: { [string]: number } = { caps = 13 }
local MIN_PX_TEXT = 14
local FLOOR_MAX = 19
local uiScale = Root.scale

local function applyText(r: Registered)
	local label = r.label :: any
	-- The display face is for headings: below heading size it runs too wide, so small "display"
	-- text (a line of dialogue, a caption) is set in the clean sans instead.
	label.FontFace = if r.kind == "display" and r.size < 22 then Brand.Fonts.bodyBold else fontFor(r.kind)
	local floor = math.max(FLOOR[r.kind] or FLOOR_TEXT, math.min(FLOOR_MAX, (MIN_PX[r.kind] or MIN_PX_TEXT) / uiScale))
	local size = math.floor(math.max(Theme.snap(r.size), floor) * textScale + 0.5)
	if r.box then
		size = sizeToFit(label, size, r.least or 10)
	end
	label.TextSize = size
	pcall(function()
		label.LineHeight = LINE_HEIGHT[r.kind] or 1.18
	end)
	-- Keys shrink their words to fit rather than spill over their edges.
	local fit = label:FindFirstChild("Fit")
	if fit and fit:IsA("UITextSizeConstraint") then
		fit.MaxTextSize = size
	end
end

-- How big words set with Theme.text(..., size, kind) really come out (the house's floors and the
-- guest's text size applied: on a phone, small words are set larger), and how much room they take
-- at that size: for laying a panel out before it's drawn.
function Theme.textSize(size: number, kind: TextKind?): number
	local k: TextKind = kind or "body"
	local floor = math.max(FLOOR[k] or FLOOR_TEXT, math.min(FLOOR_MAX, (MIN_PX[k] or MIN_PX_TEXT) / uiScale))
	return math.floor(math.max(Theme.snap(size), floor) * textScale + 0.5)
end
function Theme.measureAs(text: string, size: number, kind: TextKind?, width: number?): Vector2
	local k: TextKind = kind or "body"
	local face = if k == "display" and size < 22 then Brand.Fonts.bodyBold else fontFor(k)
	return Theme.measure(if k == "caps" then Caps(text) else text, Theme.textSize(size, k), face, width)
end

-- (Build 92) A hand-sized label on the HUD (the dock's names, the Fortune's and the level's
-- captions), on a scaled-down screen: set large enough to come out at least PHONE_MIN_PX tall (a
-- phone, where the whole screen is drawn at about 0.6), never more than 1.6 times its own size.
-- At full size, its own size.
local PHONE_MIN_PX = 9.6
function Theme.phonePx(size: number): number
	local s = math.max(0.05, uiScale)
	if s >= 0.95 then
		return size
	end
	return math.max(size, math.min(math.floor(size * 1.6), math.ceil(PHONE_MIN_PX / s)))
end

function Theme.refresh()
	for i = #registry, 1, -1 do
		local r = registry[i]
		if r.label.Parent == nil then
			table.remove(registry, i)
		else
			applyText(r)
		end
	end
end

table.insert(Root.rescaled, function(scale: number)
	uiScale = scale
	Theme.refresh()
end)
State.watch("textSize", function(value)
	textScale = Settings.textScale(value)
	Theme.refresh()
end)
State.watch("lettering", function(value)
	displayFont = Brand.Lettering[value] or Brand.Fonts.display
	Theme.refresh()
end)
State.watch("houseStyle", function(value)
	local style = Brand.HouseStyles[value]
	if style then
		Theme.colours.accent = style.accent
		Theme.colours.base = style.base
	end
end)

-- The house fonts come from the Creator Store: fetch them as the guest arrives so the first
-- panel is already set in them.
function Theme.preloadFonts()
	local labels = {}
	for _, font in Brand.Fonts do
		local l = Instance.new("TextLabel")
		l.FontFace = font :: Font
		l.Text = "Become the Richest Guest 0123456789"
		table.insert(labels, l)
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(labels)
		end)
		for _, l in labels do
			l:Destroy()
		end
	end)
end

function Theme.text(parent: Instance, text: string, size: number, kind: TextKind?, props: { [string]: any }?): TextLabel
	local k: TextKind = kind or "body"
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = if k == "caps" then Caps(text) else text
	label.TextColor3 = if k == "display" then C.bone elseif k == "caps" then C.gold else C.bone
	label.TextWrapped = true
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.new(1, 0, 0, 0)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.RichText = false
	if props then
		for key, value in props do
			(label :: any)[key] = value
		end
	end
	-- (Set on the house's type scale; never smaller than its captions.)
	local r = { label = label, size = size, kind = k }
	applyText(r)
	table.insert(registry, r)
	-- Headings: in capitals (whatever they're changed to later), and in the house's own colour, a
	-- sheen of light gold down through deep gold, like lettering cut in metal.
	if k == "display" and size >= 22 then
		label.Text = Caps(label.Text)
		label:GetPropertyChangedSignal("Text"):Connect(function()
			local up = Caps(label.Text)
			if up ~= label.Text then
				label.Text = up
			end
		end)
		if label.TextColor3 == C.bone then
			Theme.metal(label)
		end
	end
	label.Parent = parent
	return label
end

-- How wide (and tall) `text` is set at `size` in `font` (the house's Gotham faces by default),
-- in the HUD's own units, wrapped at `width` if given: measured by the engine (Gotham, the face
-- Gotham SSm is drawn from, a touch narrower: allowed for), or a fair guess if it can't. For boxes
-- that should be exactly as wide as their words.
local TextService = game:GetService("TextService")
local function enumFor(font: Font): Enum.Font
	local w = font.Weight.Value
	if w >= Enum.FontWeight.Heavy.Value then
		return Enum.Font.GothamBlack
	elseif w >= Enum.FontWeight.SemiBold.Value then
		return Enum.Font.GothamBold
	elseif w >= Enum.FontWeight.Medium.Value then
		return Enum.Font.GothamMedium
	end
	return Enum.Font.Gotham
end
function Theme.measure(text: string, size: number, font: Font?, width: number?): Vector2
	local f = font or Brand.Fonts.body
	local wide = 1.06
	if not string.find(f.Family, "Gotham", 1, true) then
		-- (Another face: wider for Michroma's capitals, about the same for the serifs.)
		wide = if string.find(f.Family, "Michroma", 1, true) then 1.45 else 1
	end
	local limit = width or 100000
	local ok, v = pcall(function()
		return TextService:GetTextSize(text, size, enumFor(f), Vector2.new(limit / wide, 100000))
	end)
	if ok and typeof(v) == "Vector2" and v.X > 0 then
		return Vector2.new(math.ceil(v.X * wide) + 2, math.ceil(v.Y))
	end
	-- (A fair guess: Gotham's letters run about 0.6 of their size wide, a little more when heavy.)
	local per = (if f.Weight.Value >= Enum.FontWeight.Heavy.Value then 0.7 elseif f.Weight.Value >= Enum.FontWeight.SemiBold.Value then 0.64 else 0.58) * wide
	local longest, lines = 0, 0
	for _, line in string.split(text, "\n") do
		local w = (utf8.len(line) or #line) * size * per
		local rows = math.max(1, math.ceil(w / limit))
		lines += rows
		longest = math.max(longest, math.min(w, limit))
	end
	return Vector2.new(math.ceil(longest) + 2, math.ceil(lines * size * 1.2))
end

-- How wide a label's own words are, as it's set now (its face, its size).
function Theme.wordsWidth(label: TextLabel | TextButton): number
	return Theme.measure(label.Text, label.TextSize, label.FontFace).X
end

-- A gold sheen on text or a fill: bright at the top through the house's gold to a deeper gold.
function Theme.metal(target: GuiObject, bright: boolean?): UIGradient
	local g = Instance.new("UIGradient")
	g.Name = "Metal"
	g.Rotation = 90
	-- (Build 65: a gentle warmth from ivory to light gold, not a chrome sheen.)
	-- (Build 68: a bright fill is real gold, light at the top through to a deep gold foot.)
	g.Color = if bright
		then Theme.sequence(Theme.moods.house.gold)
		else ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 238, 220)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(232, 214, 170)),
		})
	g.Parent = target
	return g
end

-- A gold edge that catches the light: bright at two corners, fading between, slowly turning (as
-- if the light moved round the glass; still for a guest whose Movement setting is Still). On a
-- UIStroke or any frame's outline.
function Theme.edge(stroke: UIStroke, strength: number?): UIGradient
	local k = strength or 1
	local g = Instance.new("UIGradient")
	g.Name = "Edge"
	g.Rotation = 35
	-- (Build 65: still, and quiet: a little lighter along the top, as if lit from above, and no
	-- light turning round it.)
	g.Rotation = 62
	g.Color = Theme.sequence(Theme.moods.house.edge)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, math.clamp(0.35 + 0.25 * k, 0, 0.9)),
	})
	g.Parent = stroke
	return g
end

-- A soft glow round a frame (two widening haloes of its colour behind everything else in it), for
-- what should catch the eye: a panel, a key on the dock, the result of a round. `target` is a
-- holder (its own fill drawn by its children): a child is always drawn over its parent's own
-- fill and words. Returns the haloes' holder.
function Theme.glow(target: GuiObject, colour: Color3?, radius: number?, strength: number?): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Glow"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 0
	-- (Build 65: a soft shadow beneath, a little lower, rather than a halo of colour: things sit on
	-- the screen, they don't shine. The colour asked for is no longer used.)
	local _ = colour
	local c = Color3.new(0, 0, 0)
	local base = radius or 14
	local k = strength or 1
	for i, spread in { 4, 10 } do
		local h = Instance.new("Frame")
		h.Name = "Halo" .. i
		h.BorderSizePixel = 0
		h.BackgroundColor3 = c
		h.BackgroundTransparency = 1 - (if i == 1 then 0.3 else 0.14) * math.max(0.6, k)
		h.AnchorPoint = Vector2.new(0.5, 0.5)
		h.Position = UDim2.new(0.5, 0, 0.5, 4)
		h.Size = UDim2.new(1, spread * 2, 1, spread * 2)
		h.ZIndex = holder.ZIndex
		local hc = Instance.new("UICorner")
		hc.CornerRadius = UDim.new(0, base + spread)
		hc.Parent = h
		h.Parent = holder
	end
	holder.Parent = target
	return holder
end

function Theme.hairline(parent: Instance, width: UDim?, order: number?): Frame
	local line = Instance.new("Frame")
	line.Name = "Hairline"
	line.BorderSizePixel = 0
	line.BackgroundColor3 = C.gold
	line.BackgroundTransparency = 0
	line.Size = UDim2.new(width or UDim.new(0.4, 0), UDim.new(0, 1))
	line.LayoutOrder = order or 0
	-- (A line of light, brightest in the middle, gone at its ends.)
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.05),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = line
	line.Parent = parent
	return line
end

-- A smoked-glass panel. Returns the panel (a plain Frame, so its text is drawn crisp; fade it
-- with Fade) and the content frame.
-- Paints a glass panel's fill, outline and line of light in `mood`.
local function paintGlass(fill: Frame, mood: Mood)
	local sheen = fill:FindFirstChild("Sheen")
	if sheen and sheen:IsA("UIGradient") then
		sheen.Color = Theme.sequence(mood.panel)
	end
	local stroke = fill:FindFirstChildOfClass("UIStroke")
	local edge = stroke and stroke:FindFirstChild("Edge")
	if edge and edge:IsA("UIGradient") then
		edge.Color = Theme.sequence(mood.edge)
	end
	local group = fill.Parent
	local highlight = group and group:FindFirstChild("Highlight")
	if highlight and highlight:IsA("Frame") then
		highlight.BackgroundColor3 = mood.line
	end
end

function Theme.glass(parent: Instance, name: string, size: UDim2, position: UDim2?, anchor: Vector2?, mood: string?): (Frame, Frame)
	local group = Instance.new("Frame")
	group.Name = name
	group.BackgroundTransparency = 1
	-- (What's on the glass is kept to it by its content frame; the glow is let out round it.)
	group.ClipsDescendants = false
	group.Size = size
	group.Position = position or UDim2.fromScale(0.5, 0.5)
	group.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	-- A centred panel sits below the keys at the top of the screen (Shop, Menu, Settings), never
	-- over them: it's centred in the space beneath, and no taller than that space.
	if position == nil and size.Y.Scale == 0 and size.Y.Offset > 0 then
		local top = 66
		local avail = math.max(160, Root.size().Y - top - 12)
		group.Size = UDim2.new(size.X, UDim.new(0, math.min(size.Y.Offset, avail)))
		group.Position = UDim2.new(0.5, 0, 0, top + avail / 2)
		group:SetAttribute("Centred", true)
	end
	group.Parent = parent

	-- A soft shadow beneath the panel.
	Theme.glow(group, nil, 16, 0.8)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	-- Solid: name tags, prompts and the table's own words never show through a panel.
	fill.BackgroundTransparency = 0
	fill.BorderSizePixel = 0
	fill.Parent = group
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = fill
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.1
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = fill
	Theme.edge(stroke)
	-- The glass in its mood's colours: a warm glow at its top corner, deepest in the middle, a
	-- touch of colour again at the foot. Solid all the way, so what's behind a panel never shows
	-- through its words.
	local sheen = Instance.new("UIGradient")
	sheen.Name = "Sheen"
	sheen.Rotation = 62
	sheen.Parent = fill
	fill:SetAttribute("Glass", true)
	-- A line of light along the top edge.
	local highlight = Instance.new("Frame")
	highlight.Name = "Highlight"
	highlight.BorderSizePixel = 0
	highlight.BackgroundColor3 = C.lightGold
	highlight.BackgroundTransparency = 0.55
	highlight.Size = UDim2.new(0.7, 0, 0, 1)
	highlight.AnchorPoint = Vector2.new(0.5, 0)
	highlight.Position = UDim2.new(0.5, 0, 0, 1)
	highlight.Parent = group
	local hg = Instance.new("UIGradient")
	hg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	hg.Parent = highlight

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.ClipsDescendants = true -- (nothing spills past the glass)
	content.Size = UDim2.fromScale(1, 1)
	content.ZIndex = 3 -- (over the glass and anything turning on it)
	content.Parent = group
	-- Its light: the one asked for, else the panel's own (Theme.PanelLooks), else the house's.
	local look = Theme.PanelLooks[name]
	local chosen = mood or (if look then look.mood else nil) or "house"
	group:SetAttribute("Mood", chosen)
	paintGlass(fill, Theme.mood(chosen))
	if chosen ~= "house" then
		-- Every key, heading and line put on it takes its light as it arrives.
		local m = Theme.mood(chosen)
		group.DescendantAdded:Connect(function(d: Instance)
			task.defer(function()
				if d.Parent then
					Theme.paintOne(d, m)
				end
			end)
		end)
	end
	if look and look.decor and size.X.Offset >= 420 then
		Theme.decor(group, look.decor)
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 22)
	pad.PaddingBottom = UDim.new(0, 22)
	pad.PaddingLeft = UDim.new(0, 24)
	pad.PaddingRight = UDim.new(0, 24)
	pad.Parent = content
	return group, content
end

-- The house's treasures beside a panel's title: three pieces from the sorting tables (from the
-- cases in `cases`, a different three each time), turning slowly and rising and falling a little
-- in their own small window of light at the panel's top right corner, over the glass and under
-- its words. Still for a guest whose Movement setting is Still. Gone with the panel.
function Theme.decor(group: Frame, cases: { string })
	if group:FindFirstChild("Decor") or #cases == 0 then
		return
	end
	local okC, Catalogue = pcall(require, ReplicatedStorage.Shared.Catalogue)
	local okP, PieceModels = pcall(require, ReplicatedStorage.Shared.PieceModels)
	if not okC or not okP then
		return
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Decor"
	vp.BackgroundTransparency = 1
	vp.AnchorPoint = Vector2.new(1, 0)
	vp.Position = UDim2.new(1, -58, 0, 8)
	vp.Size = UDim2.fromOffset(176, 70)
	vp.ZIndex = 2
	vp.Ambient = Color3.fromRGB(150, 140, 130)
	vp.LightColor = Color3.fromRGB(255, 238, 214)
	vp.LightDirection = Vector3.new(-0.5, -1, -0.7)
	vp.Parent = group
	local camera = Instance.new("Camera")
	camera.FieldOfView = 28
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.8, 9), Vector3.new(0, 0.1, 0))
	camera.Parent = vp
	vp.CurrentCamera = camera
	type Turning = { model: Model, x: number, phase: number }
	local pieces: { Turning } = {}
	local used: { [string]: boolean } = {}
	for i = 1, 3 do
		local caseId = cases[(i - 1) % #cases + 1]
		local okList, list = pcall(Catalogue.coreForCase, caseId)
		if okList and type(list) == "table" and #list > 0 then
			local piece = list[math.random(1, #list)]
			for _ = 1, 4 do
				if not used[piece.id] then
					break
				end
				piece = list[math.random(1, #list)]
			end
			used[piece.id] = true
			local okM, model = pcall(PieceModels.build, piece.id, nil)
			if okM and model then
				pcall(function()
					-- (Each the same size in its window, whatever its own.)
					local extents = model:GetExtentsSize()
					local biggest = math.max(extents.X, extents.Y, extents.Z)
					if biggest > 0 then
						model:ScaleTo(model:GetScale() * 1.7 / biggest)
					end
				end)
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
					end
				end
				local x = (i - 2) * 2.3
				pcall(function()
					model:PivotTo(CFrame.new(x, 0, 0))
				end)
				model.Parent = vp
				table.insert(pieces, { model = model, x = x, phase = i * 2.1 })
			end
		end
	end
	if #pieces == 0 then
		vp:Destroy()
		return
	end
	local still = State.get("movement") == "Still"
	local conn: RBXScriptConnection? = nil
	conn = RunService.Heartbeat:Connect(function()
		if not vp.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end
		local t = if still then 0 else os.clock()
		for _, p in pieces do
			pcall(function()
				p.model:PivotTo(CFrame.new(p.x, math.sin(t * 1.1 + p.phase) * 0.12, 0) * CFrame.Angles(0.22, t * 0.5 + p.phase, 0))
			end)
		end
	end)
	vp.Destroying:Connect(function()
		if conn then
			conn:Disconnect()
		end
	end)
end

-- How many screen pixels make one of a panel's own units just now (the screen's scale, and the
-- panel's own opening scale while it opens), read off the panel's width.
local function pxPerUnit(group: GuiObject): number
	local units = group.Size.X.Offset
	local limit = group:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		units = math.clamp(units, limit.MinSize.X, limit.MaxSize.X)
	end
	local ok, px = pcall(function()
		return group.AbsoluteSize.X
	end)
	if ok and group.Size.X.Scale == 0 and units > 0 and type(px) == "number" and px > 0 then
		return px / units
	end
	return math.max(0.05, Root.scale)
end

-- A glass panel exactly as tall as what's on it, grown or shrunk as that changes (so nothing is
-- ever cut off at the bottom, and there's never a stretch of empty glass under the words). The
-- panel's height is set from its content's: the engine's automatic sizing isn't asked to size
-- the glass itself, because the glass's fill and glow are sized to it and would hold it at the
-- tallest it had ever been. (Where the engine can't report sizes, it sizes the glass itself.)
--
-- Never taller than the screen: a panel whose words would run off it keeps to the room there is
-- (under the keys at the top, for a centred one) and what's on it scrolls, a fine gold bar at its
-- side, so every key on it can always be reached.
function Theme.fitHeight(group: Frame, content: Frame)
	group.Size = UDim2.new(group.Size.X, UDim.new(0, 0))
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Size = UDim2.new(1, 0, 0, 0)
	local readable = pcall(function()
		return content.AbsoluteSize
	end)
	if not readable then
		group.AutomaticSize = Enum.AutomaticSize.Y
		return
	end
	local scroller: ScrollingFrame? = nil
	local function room(): number
		local top = if group:GetAttribute("Centred") then 66 + 12 else 24
		return math.max(160, math.floor(Root.size().Y - top))
	end
	local function sync()
		if not group.Parent then
			return
		end
		local high = math.ceil(content.AbsoluteSize.Y / pxPerUnit(group) - 0.01)
		if high <= 0 then
			return
		end
		local most = room()
		if high > most and not scroller then
			local s = Instance.new("ScrollingFrame")
			s.Name = "Scroll"
			s.BackgroundTransparency = 1
			s.BorderSizePixel = 0
			s.Size = UDim2.fromScale(1, 1)
			s.CanvasSize = UDim2.new()
			s.AutomaticCanvasSize = Enum.AutomaticSize.Y
			s.ScrollingDirection = Enum.ScrollingDirection.Y
			s.ScrollBarThickness = 4
			s.ScrollBarImageColor3 = C.gold
			s.ScrollBarImageTransparency = 0.3
			s.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
			s.Parent = group
			content.Parent = s
			scroller = s
		end
		local want = math.min(high, most)
		if group.Size.Y.Offset ~= want then
			group.Size = UDim2.new(group.Size.X, UDim.new(0, want))
		end
	end
	content:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
	group:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
	sync()
end

function Theme.list(parent: Instance, padding: number?, horizontal: boolean?): UIListLayout
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, padding or 10)
	list.Parent = parent
	return list
end

function Theme.haptic()
	if State.get("vibration") ~= "On" then
		return
	end
	pcall(function()
		local effect = Instance.new("HapticEffect")
		effect.Type = Enum.HapticEffectType.UIClick
		effect.Parent = workspace
		effect:Play()
		task.delay(0.3, function()
			effect:Destroy()
		end)
	end)
	pcall(function()
		HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Small, 0.25)
		task.delay(0.05, function()
			HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Small, 0)
		end)
	end)
end

-- A layout-computed size or position (zero until Roblox has laid the frame out).
local function measured(inst: Instance, prop: string): Vector2
	local ok, v = pcall(function()
		return (inst :: any)[prop]
	end)
	return if ok and typeof(v) == "Vector2" then v else Vector2.zero
end

-- The room inside a label for its words, in the panel's own units: its size (as laid out, where
-- it's sized by scale) less its padding. Zero where it isn't known yet.
local function roomIn(label: GuiObject): (number, number)
	local w, h = label.Size.X.Offset, label.Size.Y.Offset
	if label.Size.X.Scale > 0 or label.Size.Y.Scale > 0 or label.AutomaticSize ~= Enum.AutomaticSize.None then
		local laid = measured(label, "AbsoluteSize") / math.max(0.1, uiScale)
		if laid.X > 0 then
			w = if label.Size.X.Scale > 0 then laid.X else w
			h = if label.Size.Y.Scale > 0 then laid.Y else h
		end
	end
	local pad = label:FindFirstChildOfClass("UIPadding")
	if pad then
		w -= pad.PaddingLeft.Offset + pad.PaddingRight.Offset
		h -= pad.PaddingTop.Offset + pad.PaddingBottom.Offset
	end
	return w, h
end

-- The largest size, from `size` down to `least`, at which a label's words fit its box (on as many
-- lines as it's tall enough for, where it wraps).
sizeToFit = function(label: TextLabel | TextButton, size: number, least: number): number
	local w, h = roomIn(label)
	if w <= 0 or h <= 0 or label.Text == "" then
		return size
	end
	local grows = label.AutomaticSize == Enum.AutomaticSize.Y or label.AutomaticSize == Enum.AutomaticSize.XY
	-- (Build 137) Wrapped words also fit one by one: a word wider than the box ("Croissantino" in a
	-- narrow tile) is set smaller rather than broken in two.
	local longest = ""
	if label.TextWrapped then
		for word in string.gmatch(label.Text, "%S+") do
			if #word > #longest then
				longest = word
			end
		end
	end
	while size > least do
		local set = Theme.measure(label.Text, size, label.FontFace, if label.TextWrapped then w else nil)
		local wordFits = longest == "" or Theme.measure(longest, size, label.FontFace).X <= w + 1
		if set.X <= w + 1 and (grows or set.Y <= h + 2) and wordFits then
			break
		end
		size -= 1
	end
	return size
end
Theme.sizeToFit = sizeToFit

-- A panel's scrolling middle takes exactly the height its other rows leave (its title, tabs and
-- the keys at its foot), as they're really laid out on this screen, so its words never run under
-- those keys: where the rows grow (a phone's larger text), the middle gives way and scrolls.
function Theme.fillRest(middle: GuiObject)
	local function ratio(): number
		local node: Instance? = middle.Parent
		while node and node:IsA("GuiObject") do
			local g = node :: GuiObject
			if g.Size.X.Scale == 0 and g.Size.X.Offset > 0 then
				local px = measured(g, "AbsoluteSize").X
				if px > 0 then
					return px / g.Size.X.Offset
				end
			end
			node = node.Parent
		end
		return math.max(0.05, uiScale)
	end
	local busy = false
	local function sync()
		local parent = middle.Parent
		if busy or not (parent and parent:IsA("GuiObject")) then
			return
		end
		local box = measured(parent, "AbsoluteSize")
		if box.Y <= 0 then
			return
		end
		local k = ratio()
		local list = parent:FindFirstChildOfClass("UIListLayout")
		local pad = parent:FindFirstChildOfClass("UIPadding")
		local room = box.Y - (if pad then (pad.PaddingTop.Offset + pad.PaddingBottom.Offset) * k else 0)
		local count = 0
		for _, c in parent:GetChildren() do
			if c ~= middle and c:IsA("GuiObject") and c.Visible then
				room -= measured(c, "AbsoluteSize").Y
				count += 1
			end
		end
		room -= (if list then list.Padding.Offset * k else 0) * count
		local want = math.max(60, math.floor(room / k))
		if middle.Size.Y.Scale ~= 0 or math.abs(middle.Size.Y.Offset - want) >= 1 then
			busy = true
			middle.Size = UDim2.new(middle.Size.X, UDim.new(0, want))
			busy = false
		end
	end
	local function watch(c: Instance)
		if c ~= middle and c:IsA("GuiObject") then
			pcall(function()
				c:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
			end)
			c:GetPropertyChangedSignal("Visible"):Connect(sync)
		end
	end
	local parent = middle.Parent
	if parent then
		pcall(function()
			(parent :: any):GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
		end)
		for _, c in parent:GetChildren() do
			watch(c)
		end
		parent.ChildAdded:Connect(function(c)
			watch(c)
			task.defer(sync)
		end)
	end
	task.defer(sync)
	sync()
end

-- Words kept inside their box from now on: as large as `most` (as Theme.text set them, if it
-- did), smaller where they'd spill over (never below `least`), and an ellipsis if even that
-- doesn't do. Kept as the words or the box change.
function Theme.fit(label: TextLabel | TextButton, most: number?, least: number?)
	for _, r in registry do
		if r.label == label then
			r.box = true
			r.least = least
			if most then
				r.size = most
			end
			applyText(r)
			return
		end
	end
	local l = label :: any
	local top = most or l.TextSize
	local function refit()
		l.TextSize = sizeToFit(label, top, least or 8)
	end
	l.TextTruncate = Enum.TextTruncate.AtEnd
	refit()
	l:GetPropertyChangedSignal("Text"):Connect(refit)
	l:GetPropertyChangedSignal("Size"):Connect(refit)
	pcall(function()
		l:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	end)
end

-- The gold outline a gamepad's selection draws around a key (instead of Roblox's default).
local function selectionRing(): Frame
	local ring = Instance.new("Frame")
	ring.Name = "Selection"
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.new(1, 8, 1, 8)
	ring.Position = UDim2.fromOffset(-4, -4)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.lightGold
	stroke.Thickness = 2
	stroke.Parent = ring
	return ring
end
Theme.selectionRing = selectionRing

-- Selection (the ring a controller moves from key to key) is for controllers only. On a touch
-- screen or with a mouse Roblox still draws its glowing box round whatever is selected, so there
-- nothing ever is: a panel selects its first key only when the guest last used a controller, and
-- the moment they touch the screen or use the mouse, any selection is let go.
local function lastInput(): Enum.UserInputType?
	local ok, t = pcall(function()
		return game:GetService("UserInputService"):GetLastInputType()
	end)
	return if ok then t else nil
end

function Theme.onController(): boolean
	local t = lastInput()
	return t ~= nil and string.sub(t.Name, 1, 7) == "Gamepad"
end

local function pointing(t: Enum.UserInputType?): boolean
	return t == Enum.UserInputType.Touch
		or t == Enum.UserInputType.MouseButton1
		or t == Enum.UserInputType.MouseButton2
		or t == Enum.UserInputType.MouseButton3
		or t == Enum.UserInputType.MouseMovement
		or t == Enum.UserInputType.MouseWheel
end

-- Selects `object` for a controller (and nothing otherwise).
function Theme.select(object: GuiObject?)
	pcall(function()
		game:GetService("GuiService").SelectedObject = if object and Theme.onController() then object else nil
	end)
end

-- Once, at the start: no selection box on touch or mouse, whatever selected it; and a controller's
-- selection drawn as the house's own gold ring rather than Roblox's blue box.
function Theme.keepSelectionToControllers(playerGui: Instance?)
	local GuiService = game:GetService("GuiService")
	local function letGo()
		pcall(function()
			if GuiService.SelectedObject ~= nil and pointing(lastInput()) then
				GuiService.SelectedObject = nil
			end
		end)
	end
	pcall(function()
		game:GetService("UserInputService").LastInputTypeChanged:Connect(letGo)
	end)
	pcall(function()
		GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(letGo)
	end)
	if playerGui then
		pcall(function()
			(playerGui :: any).SelectionImageObject = selectionRing()
		end)
	end
	letGo()
end

-- A brass key. Under the pointer (or a gamepad's selection) it lifts a touch and its edge
-- brightens; pressed, it sinks; let go, it springs back with a soft click and a brief glint to
-- say it was taken; a tiny vibration on phones.
-- How each key is lit (its colour at rest and under the pointer, and how solid), by key.
type KeyLook = { base: Color3, hover: Color3, fill: number }
local keyLooks: { [Instance]: KeyLook } = setmetatable({}, { __mode = "k" }) :: any

-- Paints a key in `mood`. Gold keys: a gradient of the mood's bright colour, top to foot, with dark
-- words (a gradient tints a key's words too, and dark stays dark). Plain keys: the mood's dark
-- colour with its glow at the top, fading down behind the words.
local function paintKey(button: TextButton, primary: boolean, mood: Mood)
	local stroke = button:FindFirstChildOfClass("UIStroke")
	local look: KeyLook
	if primary then
		local g = button:FindFirstChild("Metal") :: UIGradient?
		if not g then
			local made = Instance.new("UIGradient")
			made.Name = "Metal"
			made.Rotation = 90
			made.Parent = button
			g = made
		end
		(g :: UIGradient).Color = Theme.sequence(mood.gold)
		button.TextColor3 = mood.goldText
		if stroke then
			stroke.Color = mood.goldEdge
		end
		look = { base = Color3.fromRGB(238, 238, 238), hover = Color3.new(1, 1, 1), fill = 0 }
	else
		local glow = button:FindFirstChild("KeyGlow") :: Frame?
		if not glow then
			local f = Instance.new("Frame")
			f.Name = "KeyGlow"
			f.BorderSizePixel = 0
			-- (Out past the key's own padding, whatever it's set to, so the glow is always the key's
			-- whole shape.)
			local function fit()
				local pad = button:FindFirstChildOfClass("UIPadding")
				local l = if pad then pad.PaddingLeft.Offset else 0
				local r = if pad then pad.PaddingRight.Offset else 0
				local t = if pad then pad.PaddingTop.Offset else 0
				local b = if pad then pad.PaddingBottom.Offset else 0
				f.Position = UDim2.fromOffset(-l, -t)
				f.Size = UDim2.new(1, l + r, 1, t + b)
			end
			fit()
			local pad = button:FindFirstChildOfClass("UIPadding")
			if pad then
				for _, prop in { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" } do
					pad:GetPropertyChangedSignal(prop):Connect(fit)
				end
			end
			f.ZIndex = button.ZIndex
			local fc = Instance.new("UICorner")
			fc.CornerRadius = UDim.new(0, 12)
			fc.Parent = f
			local fg = Instance.new("UIGradient")
			fg.Rotation = 90
			-- (The key's own shape, its glow fading out by two thirds of the way down: no edge.)
			fg.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.5),
				NumberSequenceKeypoint.new(0.68, 1),
				NumberSequenceKeypoint.new(1, 1),
			})
			fg.Parent = f
			f.Parent = button
			glow = f
		end
		(glow :: Frame).BackgroundColor3 = mood.plainGlow
		button.TextColor3 = mood.plainText
		local edge = stroke and stroke:FindFirstChild("Edge")
		if edge and edge:IsA("UIGradient") then
			edge.Color = Theme.sequence(mood.edge)
		end
		look = { base = mood.plain, hover = mood.plain:Lerp(mood.plainGlow, 0.24), fill = 0.03 }
	end
	keyLooks[button] = look
	button:SetAttribute("KeyKind", if primary then "gold" else "plain")
	button.BackgroundColor3 = look.base
	button.BackgroundTransparency = look.fill
end

-- Sets a key's inner margins (room for a swatch or an icon beside its words), keeping its glow the
-- key's whole shape.
function Theme.keyPadding(button: TextButton, left: number, right: number)
	local pad = button:FindFirstChildOfClass("UIPadding")
	if pad then
		pad.PaddingLeft = UDim.new(0, left)
		pad.PaddingRight = UDim.new(0, right)
	end
	local glow = button:FindFirstChild("KeyGlow")
	if glow and glow:IsA("Frame") then
		local t = if pad then pad.PaddingTop.Offset else 0
		local b = if pad then pad.PaddingBottom.Offset else 0
		glow.Position = UDim2.fromOffset(-left, -t)
		glow.Size = UDim2.new(1, left + right, 1, t + b)
	end
end

-- Paints one thing on a panel in `mood`: the glass, a key, a small heading, a hairline.
function Theme.paintOne(d: Instance, mood: Mood)
	local house = Theme.moods.house
	if d:IsA("Frame") and d:GetAttribute("Glass") == true then
		paintGlass(d, mood)
	elseif d:IsA("TextButton") and d:GetAttribute("KeyKind") ~= nil then
		paintKey(d, d:GetAttribute("KeyKind") == "gold", mood)
	elseif d:IsA("TextLabel") and (d.TextColor3 == house.accent or d:GetAttribute("Accent") == true) then
		d:SetAttribute("Accent", true)
		d.TextColor3 = mood.accent
	elseif d:IsA("Frame") and d.Name == "Hairline" then
		d.BackgroundColor3 = mood.accent
	end
end

-- Repaints a panel (or any holder) and every key and small heading on it in mood `name`.
function Theme.paint(root: Instance, name: string)
	local mood = Theme.mood(name)
	Theme.paintOne(root, mood)
	for _, d in root:GetDescendants() do
		Theme.paintOne(d, mood)
	end
	root:SetAttribute("Mood", name)
end

-- The mood of the panel a thing is on (its nearest holder that has one), or the house's.
function Theme.moodOf(d: Instance): Mood
	local node: Instance? = d
	while node do
		local m = node:GetAttribute("Mood")
		if type(m) == "string" then
			return Theme.mood(m)
		end
		node = node.Parent
	end
	return Theme.moods.house
end

function Theme.key(parent: Instance, text: string, primary: boolean?, onPress: () -> (), width: number?, mood: string?): TextButton
	local button = Instance.new("TextButton")
	button.Name = "Key_" .. text
	button.AutoButtonColor = false
	-- Gold keys are gold leaf (a sheen from light to deep gold, brightening under the pointer); the
	-- others are black glass with a warm glow at the top and the gold edge that catches the light.
	button.BorderSizePixel = 0
	button.Size = UDim2.new(0, width or 200, 0, 44)
	button.Text = Caps(text)
	button.Selectable = true
	button.SelectionImageObject = selectionRing()
	-- Never TextScaled (it squeezes letters to odd sizes, a different size on every key): the
	-- words are set at the scale's 16, a step smaller (14, then 13) only when they'd not fit the
	-- key's width, and on two lines past that.
	button.TextScaled = false
	button.TextWrapped = true
	local inner = Instance.new("UIPadding")
	inner.PaddingLeft = UDim.new(0, 10)
	inner.PaddingRight = UDim.new(0, 10)
	inner.PaddingTop = UDim.new(0, 6)
	inner.PaddingBottom = UDim.new(0, 6)
	inner.Parent = button
	-- (Its words kept inside it on every screen: a phone's larger text floor never pushes them
	-- over the key's edges.)
	local r = { label = button, size = 16, kind = "caps" :: TextKind, box = true, least = 10 }
	local function fitWords()
		applyText(r)
	end
	fitWords()
	task.defer(function() -- (again once the caller has set the key's final size)
		if button.Parent then
			fitWords()
		end
	end)
	table.insert(registry, r)
	button:GetPropertyChangedSignal("Size"):Connect(fitWords)
	pcall(function()
		button:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitWords)
	end)
	button:GetPropertyChangedSignal("Text"):Connect(fitWords)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = if primary then C.brightGold else Color3.new(1, 1, 1)
	stroke.Thickness = if primary then 1 else 1.5
	stroke.Transparency = if primary then 0.2 else 0.35
	stroke.Parent = button
	if not primary then
		Theme.edge(stroke, 0.8)
	end
	paintKey(button, primary == true, Theme.mood(mood))
	local scale = Instance.new("UIScale")
	scale.Parent = button
	-- The glint: a band of light across the key when it is taken.
	local glint = Instance.new("Frame")
	glint.Name = "Glint"
	glint.BackgroundColor3 = C.lightGold
	glint.BackgroundTransparency = 1
	glint.BorderSizePixel = 0
	glint.Size = UDim2.fromScale(1, 1)
	glint.ZIndex = button.ZIndex + 1
	glint.Parent = button
	local glintCorner = Instance.new("UICorner")
	glintCorner.CornerRadius = UDim.new(0, 12)
	glintCorner.Parent = glint
	-- (Build 109) The sweep: a thin band of light that travels across the key once when the pointer
	-- comes onto it (brighter on champagne leaf, a whisper on lacquer). Never for Still movement.
	local sweep = Instance.new("Frame")
	sweep.Name = "Sweep"
	sweep.BackgroundColor3 = Color3.new(1, 1, 1)
	sweep.BackgroundTransparency = if primary then 0.35 else 0.75
	sweep.BorderSizePixel = 0
	sweep.Size = UDim2.fromScale(1, 1)
	sweep.ZIndex = button.ZIndex + 1
	sweep.Parent = button
	local sweepCorner = Instance.new("UICorner")
	sweepCorner.CornerRadius = UDim.new(0, 12)
	sweepCorner.Parent = sweep
	local band = Instance.new("UIGradient")
	band.Rotation = 18
	band.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	band.Offset = Vector2.new(-1, 0)
	band.Parent = sweep
	local function sweepOnce()
		if State.get("movement") == "Still" then
			return
		end
		band.Offset = Vector2.new(-1, 0)
		Ease.play(band, Ease.info(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Offset = Vector2.new(1, 0) })
	end

	local over = false
	local function lit(on: boolean)
		over = on
		Ease.play(stroke, Ease.quick, { Transparency = if on then 0 else (if primary then 0.2 else 0.35) })
		Ease.play(scale, Ease.info(0.16, Enum.EasingStyle.Quad), { Scale = if on then 1.025 else 1 })
		local look = keyLooks[button]
		if look then
			Ease.play(button, Ease.quick, {
				BackgroundColor3 = if on then look.hover else look.base,
				BackgroundTransparency = if on then math.max(0, look.fill - 0.1) else look.fill,
			})
		end
	end
	button.MouseEnter:Connect(function()
		if not over and hoverSound then
			hoverSound()
		end
		if not over then
			sweepOnce()
		end
		lit(true)
	end)
	button.MouseLeave:Connect(function()
		lit(false)
	end)
	button.SelectionGained:Connect(function()
		if hoverSound then
			hoverSound()
		end
		sweepOnce()
		lit(true)
	end)
	button.SelectionLost:Connect(function()
		lit(false)
	end)
	button.MouseButton1Down:Connect(function()
		Ease.play(scale, Ease.info(0.11, Enum.EasingStyle.Quad), { Scale = 0.96 })
	end)
	button.MouseButton1Up:Connect(function()
		Ease.play(scale, Ease.info(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = if over then 1.025 else 1 })
	end)
	button.Activated:Connect(function()
		-- (A key waiting on the server, or turned off, takes no second press.)
		if button:GetAttribute("KeyState") == "loading" or button:GetAttribute("KeyState") == "disabled" then
			return
		end
		if clickSound then
			clickSound()
		end
		Theme.haptic()
		glint.BackgroundTransparency = 0.55
		Ease.play(glint, Ease.info(0.35, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
		onPress()
	end)
	button.Parent = parent
	return button
end

-- (Build 109) A key's state while what it asked for is being done. "loading": its words become
-- three dots that breathe, and it takes no second press (it keeps its size). "success": a moment
-- of green with `text` (the server's word that it's done, never before), then back. "error": a
-- moment of garnet with `text` and a small shake, then back. "disabled": dimmed, no press.
-- "idle": as it was.
local KEY_SUCCESS = { rgb(184, 240, 206), rgb(108, 200, 150), rgb(60, 150, 104) }
local KEY_ERROR = { rgb(110, 40, 50), rgb(70, 22, 30), rgb(46, 14, 20) }
function Theme.keyState(button: TextButton, state: string, text: string?)
	if not button or not button.Parent then
		return
	end
	if button:GetAttribute("IdleText") == nil then
		button:SetAttribute("IdleText", button.Text)
	end
	local idleText = button:GetAttribute("IdleText") :: string
	local token = (tonumber(button:GetAttribute("StateToken")) or 0) + 1
	button:SetAttribute("StateToken", token)
	button:SetAttribute("KeyState", state)
	local gold = button:GetAttribute("KeyKind") == "gold"
	local metal = button:FindFirstChild("Metal") :: UIGradient?
	local mood = Theme.moodOf(button)
	local function restore()
		if button:GetAttribute("StateToken") ~= token then
			return
		end
		button:SetAttribute("KeyState", "idle")
		button.Text = idleText
		button.TextTransparency = 0
		button.Rotation = 0
		paintKey(button, gold, mood)
	end
	if state == "loading" then
		button.Text = "•  •  •"
		task.spawn(function()
			local up = true
			while button.Parent and button:GetAttribute("StateToken") == token do
				Ease.play(button, Ease.info(0.45, Enum.EasingStyle.Sine), { TextTransparency = if up then 0.55 else 0 })
				up = not up
				task.wait(0.45)
			end
		end)
	elseif state == "success" or state == "error" then
		local ok = state == "success"
		button.Text = Caps(text or (if ok then "Done" else "Not now"))
		button.TextTransparency = 0
		if gold and metal then
			metal.Color = Theme.sequence(if ok then KEY_SUCCESS else KEY_ERROR)
			button.TextColor3 = if ok then rgb(6, 32, 16) else rgb(255, 210, 214)
		else
			button.BackgroundColor3 = if ok then rgb(24, 70, 46) else rgb(70, 22, 30)
			button.TextColor3 = if ok then rgb(206, 246, 222) else rgb(255, 210, 214)
		end
		if not ok and State.get("movement") ~= "Still" then
			task.spawn(function()
				for _, r in { 2.5, -2.5, 1.5, -1.5, 0 } do
					Ease.play(button, Ease.info(0.05, Enum.EasingStyle.Sine), { Rotation = r })
					task.wait(0.05)
				end
			end)
		end
		task.delay(if ok then 1.1 else 1.6, restore)
	elseif state == "disabled" then
		button.Text = if text then Caps(text) else idleText
		button.TextTransparency = 0.45
		button.BackgroundTransparency = 0.4
	else
		restore()
	end
end

-- A row of section tabs that never cuts a heading short: each tab is as wide as its words (the
-- words are never shrunk), the row scrolls sideways when there are more than fit (drag it, use the
-- wheel, or the arrows that appear at whichever end has more), and the chosen tab glides to the
-- middle. `specs` is { { id, label } } in order.
export type Tabs = {
	frame: Frame,
	keys: { [string]: TextButton },
	select: (id: string) -> (),
	show: (id: string, on: boolean) -> (),
}


function Theme.tabs(parent: Instance, specs: { { string } }, current: string, onSelect: (id: string) -> (), order: number?): Tabs
	local holder = Instance.new("Frame")
	holder.Name = "Tabs"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, 46)
	holder.LayoutOrder = order or 0
	holder.ClipsDescendants = true
	holder.Parent = parent

	local strip = Instance.new("ScrollingFrame")
	strip.Name = "Strip"
	strip.BackgroundTransparency = 1
	strip.BorderSizePixel = 0
	strip.Size = UDim2.fromScale(1, 1)
	strip.CanvasSize = UDim2.new()
	strip.AutomaticCanvasSize = Enum.AutomaticSize.X
	strip.ScrollingDirection = Enum.ScrollingDirection.X
	strip.ScrollBarThickness = 0
	strip.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	strip.Parent = holder
	-- (Build 109) The tabs sit in a track (laid out in a row) so the indicator beside it, under
	-- the chosen tab, can glide freely from one to the next.
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundTransparency = 1
	track.AutomaticSize = Enum.AutomaticSize.X
	track.Size = UDim2.new(0, 0, 0, 40)
	track.Parent = strip
	local row = Theme.list(track, 8, true)
	row.HorizontalAlignment = Enum.HorizontalAlignment.Left
	row.VerticalAlignment = Enum.VerticalAlignment.Top
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft = UDim.new(0, 4)
	inset.PaddingRight = UDim.new(0, 4)
	inset.Parent = track
	local indicator = Instance.new("Frame")
	indicator.Name = "Indicator"
	indicator.BorderSizePixel = 0
	indicator.BackgroundColor3 = C.lightGold
	indicator.Size = UDim2.fromOffset(0, 2)
	indicator.Position = UDim2.fromOffset(0, 42)
	indicator.Parent = strip
	local ig = Instance.new("UIGradient")
	ig.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 0.7),
	})
	ig.Parent = indicator

	local keys: { [string]: TextButton } = {}
	local chosen = current

	local function paint()
		-- (In the panel's own light: gold leaf and black glass in the house's, sea glass on the
		-- island's, amethyst in the Grand Ballroom's...)
		local mood = Theme.moodOf(holder)
		local house = mood == Theme.moods.house
		for id, k in keys do
			local on = id == chosen
			-- The chosen tab is gold leaf; the rest black glass, their words in pale gold.
			k.BackgroundColor3 = if on then Color3.new(1, 1, 1) elseif house then Color3.fromRGB(18, 19, 24) else mood.plain
			k.BackgroundTransparency = if on then 0 else 0.1
			k.TextColor3 = if on then (if house then Color3.fromRGB(28, 20, 6) else mood.goldText) elseif house then C.lightGold else mood.plainText
			local sheen = k:FindFirstChild("Metal")
			if on and not sheen then
				local g = Theme.metal(k, true)
				if not house then
					g.Color = Theme.sequence(mood.gold)
				end
			elseif not on and sheen then
				sheen:Destroy()
			end
			local stroke = k:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = if on then 0.1 else 0.6
			end
		end
	end

	-- Glides the indicator under tab `id` (its width, its place in the row).
	local function glide(id: string, instant: boolean?)
		local k = keys[id]
		if not k then
			return
		end
		local ok = pcall(function()
			local per = measured(holder, "AbsoluteSize").Y / 46
			if per <= 0 then
				return
			end
			local x = (measured(k, "AbsolutePosition").X - measured(track, "AbsolutePosition").X) / per
			local w = measured(k, "AbsoluteSize").X / per
			local goal = { Position = UDim2.fromOffset(x + 14, 42), Size = UDim2.fromOffset(math.max(0, w - 28), 2) }
			if instant or State.get("movement") == "Still" then
				indicator.Position = goal.Position
				indicator.Size = goal.Size
			else
				Ease.play(indicator, Ease.info(0.24, Enum.EasingStyle.Quint), goal)
			end
		end)
		local _ = ok
	end

	-- Glides the row so tab `id` sits in the middle (as near as the ends allow).
	local function centre(id: string, instant: boolean?)
		local k = keys[id]
		local view = measured(strip, "AbsoluteWindowSize").X
		local canvas = measured(strip, "AbsoluteCanvasSize").X
		if not k or view <= 0 or canvas <= view + 1 then
			return
		end
		local x = measured(k, "AbsolutePosition").X - measured(strip, "AbsolutePosition").X + strip.CanvasPosition.X + measured(k, "AbsoluteSize").X / 2
		local goal = Vector2.new(math.clamp(x - view / 2, 0, canvas - view), 0)
		if instant then
			strip.CanvasPosition = goal
		else
			Ease.play(strip, Ease.info(0.35, Enum.EasingStyle.Quint), { CanvasPosition = goal })
		end
	end

	for i, spec in specs do
		local id, label = spec[1], spec[2]
		local k = Instance.new("TextButton")
		k.Name = "Tab_" .. id
		k.AutoButtonColor = false
		k.Text = Caps(label)
		k.TextWrapped = false
		k.TextScaled = false
		k.AutomaticSize = Enum.AutomaticSize.X
		k.Size = UDim2.new(0, 0, 0, 38)
		k.BorderSizePixel = 0
		k.LayoutOrder = i
		k.Selectable = true
		k.SelectionImageObject = selectionRing()
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 16)
		padding.PaddingRight = UDim.new(0, 16)
		padding.Parent = k
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 19)
		corner.Parent = k
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = C.gold
		stroke.Parent = k
		local r = { label = k, size = 14, kind = "caps" :: TextKind }
		applyText(r)
		table.insert(registry, r)
		k.MouseEnter:Connect(function()
			if hoverSound then
				hoverSound()
			end
			if id ~= chosen then
				Ease.play(stroke, Ease.quick, { Transparency = 0.1 })
				Ease.play(k, Ease.quick, { TextColor3 = C.bone })
			end
		end)
		k.MouseLeave:Connect(function()
			Ease.play(stroke, Ease.quick, { Transparency = if id == chosen then 0.15 else 0.55 })
			if id ~= chosen then
				paint()
			end
		end)
		k.SelectionGained:Connect(function()
			centre(id)
		end)
		k.Activated:Connect(function()
			if clickSound then
				clickSound()
			end
			Theme.haptic()
			chosen = id
			paint()
			centre(id)
			glide(id)
			onSelect(id)
			-- (Build 110) The new shelf's cards cascade in too.
			task.defer(function()
				local g: Instance? = track
				while g and g.Parent and g.Parent ~= Root.panels do
					g = g.Parent
				end
				if g and g.Parent == Root.panels then
					Flourish.cascade(g)
				end
			end)
		end)
		k.Parent = track
		keys[id] = k
	end
	paint()

	-- The arrows at either end: shown only where there's more to see, over a fade into the glass.
	local function arrow(side: number): Frame
		local fade = Instance.new("Frame")
		fade.Name = if side < 0 then "FadeLeft" else "FadeRight"
		fade.BackgroundColor3 = Theme.colours.glass
		fade.BorderSizePixel = 0
		fade.AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0)
		fade.Position = UDim2.fromScale(if side < 0 then 0 else 1, 0)
		fade.Size = UDim2.new(0, 56, 1, 0)
		fade.ZIndex = 5
		fade.Visible = false
		fade.Parent = holder
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, if side < 0 then 0 else 1),
			NumberSequenceKeypoint.new(0.55, if side < 0 then 0.05 else 0.95),
			NumberSequenceKeypoint.new(1, if side < 0 then 1 else 0),
		})
		g.Parent = fade
		local b = Instance.new("TextButton")
		b.Name = if side < 0 then "Left" else "Right"
		b.AutoButtonColor = false
		b.AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0.5)
		b.Position = UDim2.fromScale(if side < 0 then 0 else 1, 0.5)
		b.Size = UDim2.fromOffset(30, 30)
		b.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
		b.BackgroundTransparency = 0.1
		b.Text = if side < 0 then "‹" else "›"
		b.FontFace = Brand.Fonts.bodyBold
		b.TextSize = 22
		b.TextColor3 = C.lightGold
		b.ZIndex = 6
		b.Parent = fade
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(1, 0)
		bc.Parent = b
		local bs = Instance.new("UIStroke")
		bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		bs.Color = C.gold
		bs.Transparency = 0.35
		bs.Parent = b
		b.Activated:Connect(function()
			if clickSound then
				clickSound()
			end
			local view = measured(strip, "AbsoluteWindowSize").X
			local canvas = measured(strip, "AbsoluteCanvasSize").X
			local goal = math.clamp(strip.CanvasPosition.X + side * view * 0.7, 0, math.max(0, canvas - view))
			Ease.play(strip, Ease.info(0.35, Enum.EasingStyle.Quint), { CanvasPosition = Vector2.new(goal, 0) })
		end)
		return fade
	end
	local fl, fr = arrow(-1), arrow(1)
	local function arrows()
		-- (A signal can still arrive just after the panel closed: nothing left to show then.)
		if holder.Parent == nil then
			return
		end
		local view = measured(strip, "AbsoluteWindowSize").X
		local canvas = measured(strip, "AbsoluteCanvasSize").X
		local at = strip.CanvasPosition.X
		local more = canvas > view + 1 and view > 0
		fl.Visible = more and at > 2
		fr.Visible = more and at < canvas - view - 2
	end
	strip:GetPropertyChangedSignal("CanvasPosition"):Connect(arrows)
	strip:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
		arrows()
		centre(chosen, true)
		glide(chosen, true)
	end)
	strip:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(arrows)
	task.defer(function()
		arrows()
		centre(chosen, true)
		glide(chosen, true)
	end)

	local tabs: Tabs = {
		frame = holder,
		keys = keys,
		select = function(id: string)
			chosen = id
			paint()
			centre(id)
			glide(id)
		end,
		show = function(id: string, on: boolean)
			local k = keys[id]
			if k then
				k.Visible = on
			end
			task.defer(arrows)
			task.defer(glide, chosen, true)
		end,
	}
	return tabs
end

return Theme
