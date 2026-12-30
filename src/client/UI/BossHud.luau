--!strict
-- The screen for Vespera: the group waiting, her name and health, what she's about to do and what to
-- do about it, who needs help, and how it ended. Like Hud (which it's shown with), it only draws what
-- it's given, so it can be drawn and checked without a battle running.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Art = require(ReplicatedStorage.Shared.Art)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Short = require(ReplicatedStorage.Shared.Short)
local StyleModel = require(ReplicatedStorage.Shared.Models.Style)
local Wings = require(ReplicatedStorage.Shared.Models.Wings)
local Effects = require(script.Parent.Parent.Fx.Effects)
local BossWords = require(script.Parent.BossWords)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)

local BossHud = {}

local rgb = Color3.fromRGB
local VIOLET, LILAC = rgb(150, 92, 236), rgb(206, 186, 255)
local ROSE, GOLD, TEAL = rgb(255, 110, 162), rgb(255, 210, 112), rgb(126, 234, 232)
BossHud.LILAC = LILAC

export type Friend = { name: string, health: number, lives: number, out: boolean, help: number?, ready: boolean? }
export type View = {
	stage: string, -- Gather, Fight, Won, Lost
	left: number, -- seconds until the stage ends
	most: number,
	group: { Friend }, -- everyone in the Domain, this player first
	ready: boolean?, -- this player has pressed Ready
	callIn: number?, -- seconds until the server can be called again
	cost: number?,
	boss: {
		health: number, -- 0 to 1
		phase: number,
		guard: boolean, -- nothing hurts her just now
		open: number?, -- seconds her guard is down for
		state: string,
		level: string?,
		high: boolean?, -- she's up where nobody reaches
	}?,
	blooms: { list: { number }, left: number, of: number }?, -- each 0 to 100
	down: { left: number?, lives: number, help: number? }?, -- this player is
	lift: { name: string, help: number }?, -- a friend they're helping up
	danger: boolean?, -- something is about to land where they're standing
	from: Vector2?, -- ...from over there, as they see it: right and ahead are 1 (nil: from all round)
	quiet: boolean?, -- nothing but the film: she's coming in
	skip: boolean?, -- ...and this player has seen it before
}
export type Result = {
	won: boolean, seconds: number, earned: boolean, first: boolean?, money: number?, dust: number?, cocoon: string?,
	styles: { string }?, record: boolean?, phase: number?, me: number,
	list: { { who: number, name: string, points: number, dealt: number?, blooms: number?, saved: number?, answered: number?, falls: number? } },
	left: number?, -- how much of her health there still was, 0 to 1
	flawless: boolean?, gentler: boolean?, again: boolean?, cost: number?,
}

local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local film: ScreenGui? = nil
local parts: { [string]: any } = {}
local touch, small = false, false
local wide = 600
local healthShown, lastCount, countAge = 1, -1, 1
local healthWas, flash, sinceFlash = 1, 0, 1 -- the flash on her bar when she's hit
local openFor = 0 -- how long her guard was down for when it went
local call: { age: number, life: number }? = nil
local said: { age: number, life: number }? = nil
local title: { age: number, life: number }? = nil
local card: { frame: Frame, scale: UIScale, tiles: { UIScale }, age: number, rung: number, soon: TextLabel, again: TextButton?, againText: TextLabel? }? = nil

BossHud.onButton = function(_name: string) end -- Ready, Call, Friends, Home, Again, Skip

local function pop(t: number): number
	local x = math.clamp(t, 0, 1) - 1
	return math.max(0.02, 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2)
end
local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function pill(parent: Instance, name: string, size: UDim2, at: UDim2): (Frame, TextLabel, TextLabel, UIStroke)
	local f = Look.box(parent, name, size, at, Look.WHITE, 0)
	f.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(f, -1)
	Look.shade(f, Look.NIGHT, Look.NIGHTEST)
	local edge = Look.edge(f, ROSE, if small then 2 else 3)
	local first = Look.text(f, "First", if small then 14 else 17, true)
	first.Size = UDim2.new(1, -20, if small then 1 else 0.42, 0)
	first.Position = UDim2.fromOffset(10, if small then 0 else 4)
	Look.outline(first, 2)
	local second = Look.text(f, "Second", if small then 15 else 24, true, Look.WHITE) -- (what to do about it is what matters)
	second.Size = UDim2.new(1, -20, if small then 1 else 0.58, 0)
	second.Position = UDim2.new(0, 10, if small then 0 else 0.42, if small then 0 else -3)
	Look.outline(second, 2)
	return f, first, second, edge
end

function BossHud.mount(parent: Instance, isTouch: boolean, screen: Vector2)
	touch = isTouch
	small = math.min(screen.X, screen.Y) < 500
	wide = math.min(if small then 340 else 600, screen.X - (if small then 250 else 300))
	local on, g = Look.gui(parent, "Boss", 6)
	on.Enabled = false
	gui, stage = on, g

	-- Something's about to land here: the edges of the screen say so.
	parts.danger = {}
	for k = 1, 4 do
		local side = k <= 2
		local f = Look.box(g, "Danger" .. k, if side then UDim2.new(0.12, 0, 1, 120) elseif k == 3 then UDim2.new(1, 0, 0.12, 60) else UDim2.new(1, 0, 0.18, 0), if k == 1 then UDim2.fromOffset(0, -60) elseif k == 2 then UDim2.new(0.88, 0, 0, -60) elseif k == 3 then UDim2.fromOffset(0, -60) else UDim2.fromScale(0, 0.82), ROSE, 1)
		f.ZIndex = 0
		local fade = Look.shade(f, Look.WHITE, Look.WHITE, if k == 1 then 0 elseif k == 2 then 180 elseif k == 3 then 90 else 270)
		fade.Transparency = NumberSequence.new(0, 1)
		parts.danger[k] = f
	end

	-- Her name and health, top middle.
	local top = Look.box(g, "Her", UDim2.fromOffset(wide, if small then 40 else 66), UDim2.new(0.5, 0, 0, if small then 2 else 6))
	top.AnchorPoint = Vector2.new(0.5, 0)
	parts.her = top
	local name = Look.text(top, "Name", if small then 17 else 27, true, LILAC)
	name.Text = "VESPERA"
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Size = UDim2.new(0.5, 0, 0, if small then 20 else 32)
	name.Position = UDim2.fromOffset(4, 0)
	Look.outline(name, if small then 2 else 3)
	local also = Look.text(top, "Also", if small then 13 else 16, false, Look.SOFT)
	also.Text = "The Hollow Monarch"
	also.TextXAlignment = Enum.TextXAlignment.Left
	also.Size = UDim2.new(0.5, 0, 0, if small then 18 else 26)
	also.Position = UDim2.fromOffset(if small then 88 else 136, if small then 2 else 6)
	Look.outline(also, 1.5)
	local bar = Look.box(top, "Bar", UDim2.new(1, 0, 0, if small then 15 else 24), UDim2.new(0, 0, 1, 0), Look.INK, 0.1)
	bar.AnchorPoint = Vector2.new(0, 1)
	Look.round(bar, -1)
	parts.barEdge = Look.edge(bar, Look.INK, if small then 2 else 3)
	local lost = Look.box(bar, "Lost", UDim2.fromScale(1, 1), nil, Look.WHITE, 0.15)
	Look.round(lost, -1)
	parts.lost = lost
	local fill = Look.box(bar, "Fill", UDim2.fromScale(1, 1), nil, Look.WHITE)
	Look.round(fill, -1)
	parts.fillShade = Look.shade(fill, rgb(190, 120, 255), rgb(104, 52, 200), 90)
	parts.fill = fill
	-- (White for a moment, when somebody gets one in.)
	local hit = Look.box(fill, "Hit", UDim2.fromScale(1, 1), nil, Look.WHITE, 1)
	Look.round(hit, -1)
	parts.hit = hit
	-- (How much longer her guard is down: a gold line running out, under it.)
	local strip = Look.box(top, "Open", UDim2.new(1, 0, 0, if small then 4 else 6), UDim2.new(0, 0, 1, if small then 4 else 7), GOLD)
	Look.round(strip, -1)
	strip.Visible = false
	parts.open = strip
	-- (Where the next phase begins.)
	for _, edge in Config.Vespera.edges do
		local notch = Look.box(bar, "Notch", UDim2.new(0, if small then 2 else 3, 1, 0), UDim2.fromScale(edge, 0), Look.INK)
		notch.AnchorPoint = Vector2.new(0.5, 0)
		notch.ZIndex = 3
	end
	parts.also = also
	parts.pips = {}
	for k = 1, 3 do
		local size = if small then 11 else 16
		local d = Look.box(top, "Phase" .. k, UDim2.fromOffset(size, size), UDim2.new(1, -(3 - k) * (size + (if small then 8 else 11)) - size / 2 - 6, 0, if small then 10 else 19), Look.INK)
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Rotation = 45
		Look.edge(d, LILAC, if small then 1.5 else 2)
		parts.pips[k] = d
	end
	parts.word = Look.text(top, "Word", if small then 13 else 17, true, GOLD)
	parts.word.Size = UDim2.new(1, 0, 0, if small then 15 else 24)
	parts.word.AnchorPoint = Vector2.new(0, 1)
	parts.word.Position = UDim2.fromScale(0, 1)
	parts.word.ZIndex = 4
	Look.outline(parts.word, 2)

	-- The moonblooms: one ring each, filling.
	local blooms = Look.box(g, "Blooms", UDim2.fromOffset(wide, if small then 30 else 46), UDim2.new(0.5, 0, 0, if small then 84 else 156))
	blooms.AnchorPoint = Vector2.new(0.5, 0)
	blooms.Visible = false
	Look.line(blooms, if small then 6 else 10, false, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	parts.blooms = blooms
	parts.bloom = {}
	for k = 1, 4 do
		local f = Look.box(blooms, "Bloom" .. k, UDim2.fromOffset(if small then 66 else 100, if small then 24 else 34), nil, Look.INK, 0.15)
		f.LayoutOrder = k
		Look.round(f, -1)
		local edge = Look.edge(f, GOLD, 2)
		local into = Look.box(f, "Fill", UDim2.fromScale(0, 1), nil, GOLD, 0.35)
		Look.round(into, -1)
		local picture = Look.box(f, "Picture", UDim2.fromOffset(if small then 30 else 42, if small then 30 else 42), UDim2.new(0, -2, 0.5, 0))
		picture.AnchorPoint = Vector2.new(0, 0.5)
		picture.ZIndex = 2
		Hud.icon(picture, "Bloom")
		local much = Look.text(f, "Much", if small then 13 else 16, true)
		much.Size = UDim2.new(1, if small then -30 else -44, 1, 0)
		much.Position = UDim2.fromOffset(if small then 26 else 38, 0)
		much.ZIndex = 3
		Look.outline(much, 1.5)
		parts.bloom[k] = { frame = f, fill = into, edge = edge, much = much }
	end
	parts.bloomLeft = Look.text(blooms, "Left", if small then 17 else 26, true, GOLD)
	parts.bloomLeft.Size = UDim2.fromOffset(if small then 34 else 54, if small then 24 else 34)
	parts.bloomLeft.LayoutOrder = 9
	Look.outline(parts.bloomLeft, 2.5)

	-- What she's about to do; and what she says.
	local cw = if small then 356 else 440
	local f, first, second, edge = pill(g, "Call", UDim2.fromOffset(cw, if small then 28 else 62), UDim2.new(0.5, 0, 0, if small then 52 else 88))
	parts.call, parts.callName, parts.callTodo, parts.callEdge = f, first, second, edge
	if small then
		-- (One row on a phone.)
		first.TextXAlignment, second.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	end
	parts.callScale = Instance.new("UIScale")
	parts.callScale.Parent = f
	f.Visible = false
	local speech = Look.text(g, "Speech", if small then 14 else 22, true, LILAC)
	speech.AnchorPoint = Vector2.new(0.5, 1)
	speech.Position = UDim2.new(0.5, 0, 1, if touch then (if small then -92 else -296) else (if small then -186 else -226))
	speech.Size = UDim2.new(0.86, 0, 0, if small then 20 else 30)
	speech.Text = ""
	parts.speechEdge = Look.outline(speech, if small then 2 else 2.5)
	parts.speech = speech

	-- The rest of the group, down the left.
	local list = Look.box(g, "Group", UDim2.fromOffset(if small then 118 else 176, 300), UDim2.fromOffset(12, if small then 60 else 70))
	Look.line(list, if small then 3 else 6, true, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top)
	parts.group = list
	parts.friends = {}

	-- How many times you can still get up by yourself: over your health.
	local lives = Look.box(g, "Lives", UDim2.fromOffset(200, if small then 18 else 26), UDim2.new(0.5, 0, 1, if touch then (if small then -28 else -52) else (if small then -130 else -136)))
	lives.AnchorPoint = Vector2.new(0.5, 1)
	Look.line(lives, 4, false, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	parts.lives = lives
	parts.life = {}
	for k = 1, Config.Vespera.lives do
		local h = Look.box(lives, "Life" .. k, UDim2.fromOffset(if small then 18 else 26, if small then 18 else 26))
		h.LayoutOrder = k
		Hud.icon(h, "Heart")
		parts.life[k] = h
	end

	-- Helping a friend up, and getting out of the way.
	local help = Look.box(g, "Lift", UDim2.fromOffset(if small then 210 else 300, if small then 34 else 48), UDim2.fromScale(0.5, 0.5), Look.INK, 0.2)
	help.AnchorPoint = Vector2.new(0.5, 0.5)
	help.Visible = false
	Look.round(help, -1)
	Look.edge(help, GOLD, 3)
	parts.liftFill = Look.box(help, "Fill", UDim2.fromScale(0, 1), nil, GOLD, 0.35)
	Look.round(parts.liftFill, -1)
	parts.liftText = Look.text(help, "Text", if small then 14 else 20, true)
	parts.liftText.Size = UDim2.fromScale(1, 1)
	parts.liftText.ZIndex = 2
	Look.outline(parts.liftText, 2)
	parts.lift = help

	-- You're down.
	local down = Look.box(g, "Down", UDim2.new(1, 0, 1, 120), UDim2.fromOffset(0, -60), Look.DEEP, 0.5)
	down.Visible = false
	down.ZIndex = 0
	parts.down = down
	local face = Look.box(down, "Face", UDim2.fromOffset(if small then 80 else 120, if small then 80 else 120), UDim2.fromScale(0.5, 0.42))
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	Hud.icon(face, "Skull")
	local word = Look.text(down, "Word", if small then 26 else 40, true)
	word.AnchorPoint = Vector2.new(0.5, 0)
	word.Position = UDim2.new(0.5, 0, 0.42, if small then 42 else 66)
	word.Text = "You're down!"
	Look.outline(word, if small then 3 else 4)
	parts.downSoon = Look.text(down, "Soon", if small then 17 else 24, true, GOLD)
	parts.downSoon.AnchorPoint = Vector2.new(0.5, 0)
	parts.downSoon.Position = UDim2.new(0.5, 0, 0.42, if small then 74 else 114)
	Look.outline(parts.downSoon, 2.5)
	parts.downMore = Look.text(down, "More", if small then 14 else 19, true, Look.SOFT)
	parts.downMore.AnchorPoint = Vector2.new(0.5, 0)
	parts.downMore.Position = UDim2.new(0.5, 0, 0.42, if small then 96 else 146)
	Look.outline(parts.downMore, 2)
	local rise = Look.box(down, "Rise", UDim2.fromOffset(if small then 190 else 280, if small then 13 else 18), UDim2.new(0.5, 0, 0.42, if small then 122 else 184), Look.INK, 0.1)
	rise.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(rise, -1)
	Look.edge(rise, GOLD, 2)
	parts.rise = rise
	parts.riseFill = Look.box(rise, "Fill", UDim2.fromScale(0, 1), nil, GOLD)
	Look.round(parts.riseFill, -1)

	-- Waiting for the group.
	local gh = if small then 176 else 268
	local gather = Look.box(g, "Gather", UDim2.fromOffset(if small then 430 else 520, gh), UDim2.new(0.5, 0, 0, if small then 6 else 14), Look.WHITE)
	gather.AnchorPoint = Vector2.new(0.5, 0)
	gather.Visible = false
	Look.round(gather, if small then 18 else 24)
	Look.shade(gather, Look.NIGHT, Look.NIGHTEST)
	Look.edge(gather, VIOLET, if small then 3 else 4)
	parts.gather = gather
	local head = Look.text(gather, "Head", if small then 17 else 25, true, LILAC)
	head.Text = "The Monarch's Domain"
	head.Position = UDim2.fromOffset(0, if small then 6 else 12)
	head.Size = UDim2.new(1, 0, 0, if small then 22 else 32)
	Look.outline(head, 2)
	parts.soon = Look.text(gather, "Soon", if small then 15 else 21, true, GOLD)
	parts.soon.Position = UDim2.fromOffset(0, if small then 27 else 44)
	parts.soon.Size = UDim2.new(1, 0, 0, if small then 20 else 28)
	Look.outline(parts.soon, 2)
	-- (A place for each of them, filled as they come.)
	local seats = Look.box(gather, "Seats", UDim2.new(1, if small then -20 else -32, 0, if small then 62 else 90), UDim2.fromOffset(if small then 10 else 16, if small then 50 else 80))
	parts.seats = {}
	local gap = if small then 5 else 8
	for k = 1, Config.Vespera.most do
		local x, y = (k - 1) % 4, (k - 1) // 4
		local s = Look.box(seats, "Seat" .. k, UDim2.new(0.25, -gap * 0.75, 0.5, -gap / 2), UDim2.new(x * 0.25, x * gap * 0.25, y * 0.5, y * gap / 2), rgb(72, 56, 120), 0.35)
		Look.round(s, if small then 8 else 11)
		local e = Look.edge(s, VIOLET, 2, 0.5)
		local who = Look.text(s, "Who", if small then 13 else 15, true)
		who.Size = UDim2.new(1, -10, 1, 0)
		who.Position = UDim2.fromOffset(5, 0)
		Look.outline(who, 1.5)
		parts.seats[k] = { frame = s, who = who, edge = e }
	end
	local bh, by = if small then 48 else 54, if small then 118 else 182
	local bw = if small then 132 else 156
	local function key(name: string, k: number, colour: Color3, text: string): (TextButton, TextLabel)
		local b, t = Look.button(gather, name, UDim2.fromOffset(bw, bh), colour, text, if small then 15 else 20, function()
			BossHud.onButton(name)
		end)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, (k - 2) * (bw + (if small then 8 else 11)), 0, by)
		return b, t
	end
	parts.readyButton, parts.readyText = key("Ready", 2, Palette.Lime, "I'm ready")
	parts.callButton, parts.callText = key("Call", 1, Palette.Purple, "Call everyone")
	key("Friends", 3, Palette.Sky, "Invite")
	parts.note = Look.text(gather, "Note", if small then 13 else 14, false, Look.SOFT)
	parts.note.Position = UDim2.new(0, 0, 1, if small then -13 else -26)
	parts.note.Size = UDim2.new(1, 0, 0, 18)
	parts.note.Visible = not small

	-- Three, two, one.
	local big = Look.text(g, "Big", if small then 72 else 90, true)
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.Position = UDim2.fromScale(0.5, if small then 0.66 else 0.56)
	big.Size = UDim2.fromOffset(400, 140)
	big.TextTruncate = Enum.TextTruncate.None
	big.Visible = false
	Look.outline(big, if small then 4 else 6)
	parts.bigScale = Instance.new("UIScale") -- (as in Hud: a TextSize stops at 100)
	parts.bigScale.Parent = big
	parts.big = big

	-- The film: black above and below, and a title.
	local reel, fg = Look.gui(parent, "BossFilm", 7, true)
	reel.Enabled = false
	film = reel
	parts.above = Look.box(fg, "Above", UDim2.fromScale(1, 0.12), nil, rgb(6, 4, 14))
	parts.below = Look.box(fg, "Below", UDim2.fromScale(1, 0.12), UDim2.fromScale(0, 1), rgb(6, 4, 14))
	parts.below.AnchorPoint = Vector2.new(0, 1)
	-- (For people who've seen her come in.)
	local skip = Look.button(fg, "Skip", UDim2.fromOffset(if small then 120 else 150, 48), Palette.Purple, "Skip", if small then 16 else 20, function()
		BossHud.onButton("Skip")
	end)
	skip.AnchorPoint = Vector2.new(0.5, 1)
	skip.Position = UDim2.new(0.5, 0, 1, if small then -22 else -20)
	skip.ZIndex = 3
	skip.Visible = false
	parts.skip = skip
	local t = Look.box(fg, "Title", UDim2.new(1, 0, 0, if small then 110 else 190), UDim2.fromScale(0, 0.5))
	t.AnchorPoint = Vector2.new(0, 0.5)
	t.Visible = false
	parts.title = t
	parts.titleOver = Look.text(t, "Over", if small then 16 else 24, true, GOLD)
	parts.titleOver.Size = UDim2.new(1, 0, 0, if small then 22 else 34)
	parts.titleOverEdge = Look.outline(parts.titleOver, 2)
	parts.titleBig = Look.text(t, "Main", if small then 44 else 82, true, Look.WHITE)
	parts.titleBig.Position = UDim2.fromOffset(0, if small then 22 else 34)
	parts.titleBig.Size = UDim2.new(1, 0, 0, if small then 52 else 98)
	parts.titleBigEdge = Look.outline(parts.titleBig, if small then 3 else 5)
	parts.titleUnder = Look.text(t, "Under", if small then 17 else 27, true, LILAC)
	parts.titleUnder.Position = UDim2.fromOffset(0, if small then 76 else 134)
	parts.titleUnder.Size = UDim2.new(1, 0, 0, if small then 24 else 38)
	parts.titleUnderEdge = Look.outline(parts.titleUnder, 2.5)
	healthShown, lastCount = 1, -1
end

---------------------------------------------------------------------------------------------------
-- Things that happen
---------------------------------------------------------------------------------------------------
-- What she's about to do, and what to do about it.
function BossHud.call(c: BossWords.Call, life: number)
	if not gui then
		return
	end
	local colour = if c.good then GOLD else ROSE
	parts.callName.Text, parts.callTodo.Text = c.name, c.todo
	parts.callName.TextColor3, parts.callEdge.Color = colour, colour
	if small then
		-- (Both on one row: the pill is as wide as they need.)
		local w = (#c.name + #c.todo) * 7.6 + 62
		parts.call.Size = UDim2.fromOffset(math.min(w, 440), 28)
	end
	call = { age = 0, life = life }
end

-- (It's been done.)
function BossHud.hush()
	local c = call
	if c then
		c.life = math.min(c.life, c.age + 0.12)
	end
end

function BossHud.say(line: string)
	if gui then
		parts.speech.Text = "“" .. line .. "”"
		said = { age = 0, life = 2.2 + #line * 0.045 }
	end
end

function BossHud.title(over: string, big: string, under: string, life: number)
	if gui then
		parts.titleOver.Text, parts.titleBig.Text, parts.titleUnder.Text = over, big, under
		title = { age = 0, life = life }
	end
end

---------------------------------------------------------------------------------------------------
-- How it ended
---------------------------------------------------------------------------------------------------
-- A picture of something she gives.
function BossHud.picture(parent: Instance, what: string)
	if what == "MonarchWings" then
		Look.model(parent, "Picture", function(world)
			for _, side in { -1, 1 } do
				Wings.side(world, CFrame.new(side * 0.12, 0, 0), side, 1.9, Wings.Vespera, 2)
			end
		end, Vector3.new(0, 0.1, -9), Vector3.new(0, 0.1, 0), 30)
	elseif what == "VesperaCrown" then
		Look.model(parent, "Picture", function(world)
			StyleModel.monarch(world, CFrame.Angles(-0.2, 0.35, 0), 2.2)
		end, Vector3.new(0, 0.6, -7), Vector3.new(0, 0.55, 0), 30)
	elseif what == "monarch" then
		if Art.put(parent, "Picture", "pet monarch") then
			return
		end
		Pet.frame(Look.model(parent, "Picture", function(world)
			Pet.build("monarch", CFrame.new(), world)
		end, Vector3.new(-3.2, 3, -11.4), Vector3.new(0, 1.95, 0), 30))
	elseif Config.Rarities[what] then
		Hud.eggIcon(parent, what)
	else
		Hud.icon(parent, what)
	end
end

-- What somebody did, in the columns there's room for.
local DID: { { key: string, name: string } } = {
	{ key = "dealt", name = "Damage" }, { key = "blooms", name = "Blooms" }, { key = "answered", name = "Sent back" }, { key = "saved", name = "Rescues" },
}

function BossHud.result(r: Result?)
	local g = stage
	if card then
		card.frame:Destroy()
		card = nil
	end
	if not r or not g then
		return
	end
	local cw, ch = if small then 640 else 620, if small then 290 else 504
	local colour = if r.won then GOLD else LILAC
	local f = Look.box(g, "Ending", UDim2.fromOffset(cw, ch), UDim2.new(0.5, 0, 0.5, if small then 4 else -8), Look.WHITE)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.ZIndex = 5
	Look.round(f, if small then 20 else 28)
	Look.shade(f, rgb(66, 48, 116), Look.INK)
	Look.edge(f, colour, if small then 4 else 5)
	local scale = Instance.new("UIScale")
	scale.Parent = f
	local head = Look.text(f, "Head", if small then 27 else 46, true, if r.won then GOLD else Look.WHITE)
	head.Text = if r.won then "VICTORY!" else "Night falls"
	head.Position = UDim2.fromOffset(0, if small then 12 else 20)
	head.Size = UDim2.new(1, 0, 0, if small then 34 else 54)
	Look.outline(head, if small then 3 else 4)
	if r.won and r.first then
		-- (The one that's worth the most: it's on the card's own edge.)
		local b = Look.box(f, "Today", UDim2.fromOffset(if small then 200 else 260, if small then 24 else 34), UDim2.fromScale(0.5, 0), GOLD)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.ZIndex = 3
		Look.round(b, -1)
		Look.edge(b, Look.INK, 3)
		local t = Look.text(b, "Text", if small then 14 else 19, true, Look.INK)
		t.Text = "First win today!"
		t.Size = UDim2.fromScale(1, 1)
	end
	local sub = Look.text(f, "Sub", if small then 14 else 20, true, Look.SOFT)
	sub.Position = UDim2.fromOffset(0, if small then 44 else 74)
	sub.Size = UDim2.new(1, 0, 0, if small then 19 else 28)
	sub.Text = if r.won then "Vespera fell in " .. clock(r.seconds) .. "." .. (if r.record then " Best time yet!" else "") .. (if r.flawless then " Not one fall!" else "")
		else ({ "She has barely woken. You'll know her steps next time.", "You made her change the music.", "You saw her true form. So close!" })[r.phase or 1]
	Look.outline(sub, 1.5)

	-- What you got, in tiles that pop up one after another.
	local got: { { what: string, name: string, colour: Color3 } } = {}
	local styles: { string } = r.styles or {}
	for _, name in styles do
		table.insert(got, { what = name, name = Config.Styles[name].name, colour = GOLD })
	end
	if r.cocoon then
		table.insert(got, { what = r.cocoon, name = r.cocoon .. " cocoon", colour = Look.rarity(r.cocoon) })
	end
	local dust, money: number = r.dust or 0, r.money or 0
	if dust > 0 then
		table.insert(got, { what = "Dust", name = "+" .. dust .. " moondust", colour = TEAL })
	end
	if money > 0 then
		table.insert(got, { what = "Coin", name = "+" .. Short.money(money), colour = Palette.Yellow })
	end
	local tiles = {}
	local left = if small then 372 else cw - 32
	local th = if small then 118 else 148
	local x1 = if small then 14 else 16
	local y0 = if small then 70 else 112
	-- (Lost: how near it was, beside what's given back.)
	local near = if not r.won and r.left then math.clamp(r.left, 0, 1) else nil
	local room = if near then (if small then 112 else 150) else left
	local n = math.max(1, #got)
	local tg = if small then 8 else 12
	local tw = math.min(if small then 112 else 150, (room - (n - 1) * tg) / n)
	local x0 = x1 + (room - n * tw - (n - 1) * tg) / 2
	for k, item in got do
		local t = Look.box(f, "Got" .. k, UDim2.fromOffset(tw, th), UDim2.fromOffset(x0 + (k - 1) * (tw + tg) + tw / 2, y0 + th / 2), Look.WHITE)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		Look.round(t, if small then 14 else 18)
		Look.shade(t, item.colour:Lerp(Look.INK, 0.45), item.colour:Lerp(Look.INK, 0.72))
		Look.edge(t, item.colour, 3)
		local p = Look.box(t, "Picture", UDim2.fromOffset(th - (if small then 34 else 44), th - (if small then 34 else 44)), UDim2.new(0.5, 0, 0, 5))
		p.AnchorPoint = Vector2.new(0.5, 0)
		BossHud.picture(p, item.what)
		local size = math.min(if small then 14 else 19, math.floor((tw - 8) / (#item.name * 0.54)))
		local name = Look.text(t, "Name", size, true)
		name.Text = item.name
		name.AnchorPoint = Vector2.new(0, 1)
		name.Position = UDim2.new(0, 0, 1, if small then -5 else -8)
		name.Size = UDim2.new(1, 0, 0, if small then 20 else 26)
		Look.outline(name, 2)
		local s = Instance.new("UIScale")
		s.Scale = 0.02
		s.Parent = t
		table.insert(tiles, s)
	end
	if near then
		local bx = if #got > 0 then x1 + room + (if small then 14 else 24) else x1 + (if small then 6 else 44)
		local bw = left + x1 - bx - (if #got > 0 then 0 elseif small then 6 else 44)
		local words = Look.text(f, "Left", if small then 17 else 26, true, Look.WHITE)
		words.Text = "She had " .. math.max(1, math.ceil(near * 100)) .. "% left"
		words.Position = UDim2.fromOffset(bx, y0 + (if small then 14 else 14))
		words.Size = UDim2.fromOffset(bw, if small then 24 else 34)
		Look.outline(words, 2)
		local bar = Look.box(f, "LeftBar", UDim2.fromOffset(bw, if small then 16 else 24), UDim2.fromOffset(bx, y0 + (if small then 44 else 56)), Look.INK, 0.1)
		Look.round(bar, -1)
		Look.edge(bar, LILAC, 2)
		local fill = Look.box(bar, "Fill", UDim2.fromScale(math.max(0.03, near), 1), nil, Look.WHITE)
		Look.round(fill, -1)
		Look.shade(fill, rgb(196, 124, 255), rgb(104, 52, 200), 90)
		for _, edge in Config.Vespera.edges do
			local notch = Look.box(bar, "Notch", UDim2.new(0, if small then 2 else 3, 1, 0), UDim2.fromScale(edge, 0), rgb(120, 100, 176))
			notch.AnchorPoint = Vector2.new(0.5, 0)
			notch.ZIndex = 3
		end
		if r.gentler then
			local t = Look.text(f, "Gentler", if small then 13 else 17, true, GOLD)
			t.Text = "She'll be a little gentler next time."
			t.Position = UDim2.fromOffset(bx, y0 + (if small then 70 else 92))
			t.Size = UDim2.fromOffset(bw, if small then 20 else 28)
			Look.outline(t, 1.5)
		end
	end
	local why = nil
	if not r.earned then
		why = "Hit her, light blooms or help friends up to earn a reward."
	elseif r.won and not r.first then
		why = "Today's big reward is already yours. The next is after 3 AM ET."
	elseif not r.won then
		why = "Some of your entry back, for how far you got."
	elseif #styles == 0 then
		why = string.format(if small then "A day's first win can bring Wings (%d%%) or her Crown (%d%%)." else "Every day's first win can also bring Monarch Wings (%d%%) or her Crown (%d%%).", Config.Vespera.bonus.MonarchWings, Config.Vespera.bonus.VesperaCrown)
	end
	if why then
		local t = Look.text(f, "Why", if small then 13 else 16, false, Look.SOFT)
		t.Text = why
		t.Position = UDim2.fromOffset(x1, if #got == 0 and not near then y0 + th / 2 - 12 else y0 + th + (if small then 6 else 8))
		t.Size = UDim2.new(0, left, 0, if small then 17 else 22)
	end

	-- Who did what. (A phone has room for one number each; alone, for all of your own, one under another.)
	local lx, ly = if small then 400 else 36, if small then 70 else 298
	local lw = if small then cw - 414 else cw - 72
	local rh = if small then 22 else 26
	-- (Alone, there's nobody to rescue.)
	local columns = if #r.list == 1 then #DID - 1 else #DID
	local size = if small then 13 else 16
	local function row(k: number, name: string, mine: boolean): Frame
		local line = Look.box(f, "Row" .. k, UDim2.fromOffset(lw, rh - 3), UDim2.fromOffset(lx, ly + k * rh), if mine then GOLD else Look.WHITE, if mine then 0.7 else 0.9)
		Look.round(line, 8)
		local who = Look.text(line, "Who", size, true, if mine then Look.WHITE else Look.SOFT)
		who.TextXAlignment = Enum.TextXAlignment.Left
		who.Position = UDim2.fromOffset(10, 0)
		who.Size = if small then UDim2.new(1, -80, 1, 0) else UDim2.new(0, 170, 1, 0)
		who.Text = name
		return line
	end
	local function number(line: Instance, name: string, value: string, k: number, colour_: Color3)
		local much = Look.text(line, name, if line == f then size - 1 else size, true, colour_)
		much.Text = value
		if small then
			much.TextXAlignment = Enum.TextXAlignment.Right
			much.Position = UDim2.new(1, -90, 0, 0)
			much.Size = UDim2.new(0, 80, 1, 0)
		else
			local wide_ = (lw - 184) / columns
			much.Position = UDim2.fromOffset((if line == f then lx else 0) + 180 + (k - 1) * wide_, if line == f then ly + 2 else 0)
			much.Size = if line == f then UDim2.fromOffset(wide_, 20) else UDim2.new(0, wide_, 1, 0)
		end
	end
	local function did(p: any, key_: string): string
		return Short.count(p[key_] or 0)
	end
	if small and #r.list == 1 then
		for k = 1, columns do
			local about = DID[k]
			number(row(k - 1, about.name, false), "Much", did(r.list[1], about.key), 1, Look.WHITE)
		end
	else
		if small then
			local t = Look.text(f, "Over", 13, true, Look.SOFT)
			t.Text = "Who did the most"
			t.Position = UDim2.fromOffset(lx, ly)
			t.Size = UDim2.fromOffset(lw, 20)
		else
			for k = 1, columns do
				number(f, "Over" .. k, DID[k].name, k, Look.SOFT)
			end
		end
		local shown_ = 0
		for k, p in r.list do
			local mine = p.who == r.me
			if shown_ < (if small then 5 else 3) or mine and shown_ < (if small then 6 else 4) then
				shown_ += 1
				local line = row(shown_, k .. "  " .. (if mine then "You" else p.name), mine)
				local ink = if mine then Look.WHITE else Look.SOFT
				if small then
					number(line, "Much", Short.count(p.points), 1, ink)
				else
					for c = 1, columns do
						number(line, DID[c].name, did(p, DID[c].key), c, ink)
					end
				end
			end
		end
	end

	-- Once more, or home.
	local bw, bh, gap = if small then 178 else 214, if small then 48 else 54, if small then 10 else 14
	local again: TextButton?, againText: TextLabel? = nil, nil
	local middle = if small then x1 + left / 2 else cw / 2
	local function key(name: string, side: number, tint: Color3, text: string): (TextButton, TextLabel)
		local b, t = Look.button(f, name, UDim2.fromOffset(bw, bh), tint, text, if small then 15 else 20, function()
			BossHud.onButton(name)
		end)
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.new(0, middle + side * (bw + gap) / 2, 1, if small then -12 else -16)
		return b, t
	end
	if r.again then
		again, againText = key("Again", -1, if r.won then Palette.Purple else Palette.Lime, (if r.won then "Again: " else "Try again: ") .. Short.money(r.cost or Config.Vespera.cost))
	end
	key("Home", if r.again then 1 else 0, if r.won or not r.again then Palette.Lime else Palette.Purple, "Back to the island")
	local soon = Look.text(f, "Soon", if small then 13 else 14, false, Look.SOFT)
	soon.AnchorPoint = Vector2.new(0, 1)
	soon.Position = if small then UDim2.new(0, lx, 1, -27) else UDim2.new(0, middle + (if r.again then bw + gap / 2 else bw / 2) + 8, 1, -34)
	soon.Size = UDim2.fromOffset(if small then lw else 78, 20)
	soon.TextXAlignment = if small then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	card = { frame = f, scale = scale, tiles = tiles, age = 0, rung = 0, soon = soon, again = again, againText = againText }
end

---------------------------------------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------------------------------------
local function friendRow(k: number): any
	local known = parts.friends[k]
	if known then
		return known
	end
	local high = if small then 24 else 34
	local f = Look.box(parts.group, "Friend" .. k, UDim2.new(1, 0, 0, high), nil, Look.INK, 0.35)
	f.LayoutOrder = k
	Look.round(f, if small then 7 else 9)
	local edge = Look.edge(f, Look.INK, 2)
	local who = Look.text(f, "Who", if small then 13 else 15, true)
	who.TextXAlignment = Enum.TextXAlignment.Left
	who.Position = UDim2.fromOffset(7, if small then 1 else 2)
	who.Size = UDim2.new(1, if small then -36 else -46, 0, if small then 14 else 20)
	Look.outline(who, 1.5)
	local more = Look.text(f, "More", if small then 13 else 14, true, GOLD)
	more.TextXAlignment = Enum.TextXAlignment.Right
	more.Position = UDim2.new(1, if small then -46 else -66, 0, if small then 1 else 2)
	more.Size = UDim2.fromOffset(if small then 40 else 60, if small then 14 else 20)
	Look.outline(more, 1.5)
	local back = Look.box(f, "Bar", UDim2.new(1, -12, 0, if small then 5 else 7), UDim2.new(0, 6, 1, if small then -7 else -11), Look.INK, 0.2)
	Look.round(back, -1)
	local fill = Look.box(back, "Fill", UDim2.fromScale(1, 1), nil, Palette.Lime)
	Look.round(fill, -1)
	-- (One dot for each time they can still get up by themselves.)
	local dots = {}
	for n = 1, Config.Vespera.lives do
		local size = if small then 6 else 8
		local d = Look.box(f, "Dot" .. n, UDim2.fromOffset(size, size), UDim2.new(1, -n * (size + 3) - 4, 0, if small then 6 else 9), ROSE)
		Look.round(d, -1)
		dots[n] = d
	end
	parts.friends[k] = { frame = f, who = who, more = more, fill = fill, edge = edge, dots = dots }
	return parts.friends[k]
end

local function fades(v: { age: number, life: number }): number
	return math.clamp(v.age / 0.2, 0, 1) * math.clamp((v.life - v.age) / 0.35, 0, 1)
end

function BossHud.update(v: View, dt: number)
	if not gui then
		return
	end
	local fighting, gathering = v.stage == "Fight", v.stage == "Gather"
	local boss = v.boss
	local quiet = v.quiet == true
	parts.her.Visible = fighting and boss ~= nil and not quiet
	if boss then
		healthShown = if boss.health > healthShown then boss.health else healthShown + (boss.health - healthShown) * math.min(1, dt * 3)
		-- (A flash for a hit, but never more than three a second, however many are hitting her.)
		flash = math.max(0, flash - dt / 0.2)
		sinceFlash += dt
		if boss.health < healthWas - 1e-4 and sinceFlash > 0.36 and not Effects.calm then
			flash, sinceFlash = 1, 0
		end
		healthWas = boss.health
		parts.hit.BackgroundTransparency = 1 - flash * 0.75
		local now_ = BossWords.PHASES[boss.phase]
		parts.also.Text = if now_ then now_.name else "The Hollow Monarch"
		parts.fill.Size = UDim2.fromScale(boss.health, 1)
		parts.lost.Size = UDim2.fromScale(math.max(boss.health, healthShown), 1)
		local open = boss.open
		local pulse = 0.5 + 0.5 * math.sin(os.clock() * 9)
		parts.barEdge.Color = if open or boss.state == "final" then GOLD elseif boss.guard then TEAL else Look.INK
		parts.barEdge.Thickness = (if small then 2 else 3) + (if open then pulse * 2 else 0)
		parts.fillShade.Color = if open then ColorSequence.new(rgb(255, 224, 140), rgb(236, 150, 60)) elseif boss.guard then ColorSequence.new(rgb(130, 150, 190), rgb(70, 84, 130)) else ColorSequence.new(rgb(196, 124, 255), rgb(104, 52, 200))
		local final = boss.state == "final"
		parts.word.Text = if open then "GUARD DOWN! DOUBLE DAMAGE!" elseif final then "SEND HER LIGHT BACK!" elseif boss.guard then "SHE CAN'T BE HURT" elseif boss.high then "TOO HIGH TO HIT" else ""
		parts.word.TextColor3 = if open then Look.WHITE elseif final then GOLD else TEAL
		openFor = if open then math.max(openFor, open) else 0
		parts.open.Visible = open ~= nil
		if open then
			parts.open.Size = UDim2.new(math.clamp(open / math.max(0.1, openFor), 0, 1), 0, 0, if small then 4 else 6)
		end
		for k, d in parts.pips do
			d.BackgroundColor3 = if k < boss.phase then VIOLET elseif k == boss.phase then GOLD else Look.INK
		end
	end

	-- The blooms.
	local b = v.blooms
	parts.blooms.Visible = fighting and b ~= nil and not quiet
	if b then
		for k, w in parts.bloom do
			local charge = b.list[k]
			w.frame.Visible = charge ~= nil
			if charge then
				local lit = charge >= 100
				w.fill.Size = UDim2.fromScale(math.clamp(charge / 100, 0, 1), 1)
				w.fill.BackgroundColor3 = if lit then TEAL else GOLD
				w.edge.Color = if lit then TEAL else GOLD
				w.much.Text = if lit then "Lit!" else math.floor(charge) .. "%"
			end
		end
		parts.bloomLeft.Text = tostring(math.max(0, math.ceil(b.left)))
		parts.bloomLeft.TextColor3 = if b.left < 8 then ROSE else GOLD
	end

	-- What she's about to do, and what she's saying.
	local c = call
	if c then
		c.age += dt
		if c.age >= c.life or not fighting then
			call = nil
		else
			parts.callScale.Scale = pop(c.age / 0.22) * math.clamp((c.life - c.age) / 0.12, 0.02, 1)
		end
	end
	parts.call.Visible = call ~= nil and not quiet and v.down == nil
	local s = said
	if s then
		s.age += dt
		if s.age >= s.life then
			said = nil
		end
		local shown = fades(s)
		parts.speech.TextTransparency, parts.speechEdge.Transparency = 1 - shown, 1 - shown
	end
	parts.speech.Visible = said ~= nil and card == nil

	-- The rest of the group.
	local others = 0
	for k, p in v.group do
		if k > 1 and fighting and not quiet then
			others += 1
			local row = friendRow(others)
			row.frame.Visible = true
			row.who.Text = p.name
			row.who.TextSize = math.clamp(math.floor((if small then 82 else 130) / (math.max(1, #p.name) * 0.57)), 12, if small then 13 else 15)
			row.more.Text = if p.out then (if p.help then (if small then "" else "Up ") .. math.floor(p.help * 100) .. "%" else "HELP!") else ""
			for n, d in row.dots do
				d.Visible = not p.out and n <= p.lives
			end
			row.edge.Color = if p.out then GOLD else Look.INK
			local h = math.clamp(p.health / 100, 0, 1)
			row.fill.Size = UDim2.fromScale(if p.out then p.help or 0 else h, 1)
			row.fill.BackgroundColor3 = if p.out then GOLD elseif h > 0.5 then Palette.Lime elseif h > 0.25 then Palette.Yellow else Palette.Red
		end
	end
	for k = others + 1, #parts.friends do
		parts.friends[k].frame.Visible = false
	end
	local me = v.group[1]
	parts.lives.Visible = fighting and not quiet and me ~= nil and v.down == nil
	if me then
		for k, h in parts.life do
			h.Visible = k <= me.lives
		end
	end

	-- Up, and down.
	local lift = v.lift
	parts.lift.Visible = lift ~= nil and fighting and v.down == nil
	if lift then
		parts.liftFill.Size = UDim2.fromScale(math.clamp(lift.help, 0, 1), 1)
		parts.liftText.Text = "Helping " .. lift.name .. " up"
	end
	local down = v.down
	parts.down.Visible = fighting and down ~= nil
	if down then
		local solo = #v.group < 2
		local left = down.left
		parts.downSoon.Text = if left then "Up in " .. math.max(1, math.ceil(left)) else (if solo then "" else "A friend has to help you up")
		parts.downMore.Text = if down.lives <= 0 then "No getting up by yourself now" elseif solo then (if down.lives == 1 then "Your last one!" else down.lives - 1 .. " left after this") else "A friend standing by you gets you up sooner"
		parts.rise.Visible = down.help ~= nil
		parts.riseFill.Size = UDim2.fromScale(math.clamp(down.help or 0, 0, 1), 1)
	end
	-- (Red down the side it's coming from.)
	local from = v.from
	for k, f in parts.danger do
		local here = from == nil or (if k == 1 then -from.X elseif k == 2 then from.X elseif k == 3 then from.Y else -from.Y) > 0.4
		f.BackgroundTransparency += ((if v.danger and here and fighting then 0.5 + 0.2 * math.sin(os.clock() * 18) else 1) - f.BackgroundTransparency) * math.min(1, dt * 14)
	end

	-- Waiting.
	parts.gather.Visible = gathering
	local count: number? = nil
	if gathering then
		local ready = 0
		for _, p in v.group do
			ready += if p.ready then 1 else 0
		end
		for k, seat in parts.seats do
			local p = v.group[k]
			seat.frame.BackgroundTransparency = if p then 0 else 0.6
			seat.who.Text = if p then p.name else "Open"
			seat.who.TextSize = math.clamp(math.floor((if small then 86 else 104) / (#seat.who.Text * 0.57)), 12, if small then 13 else 15)
			seat.who.TextColor3 = if p then Look.WHITE else rgb(148, 132, 196)
			seat.edge.Color = if p and p.ready then Palette.Lime else VIOLET
			seat.edge.Transparency = if p then 0 else 0.6
		end
		parts.soon.Text = if v.left <= 5 then "Here she comes!" else string.format("%d of %d here. She wakes in %s", #v.group, v.most, clock(v.left))
		parts.readyText.Text = if v.ready then ready .. "/" .. #v.group .. " ready" else "I'm ready"
		Look.paint(parts.readyButton, if v.ready then Palette.Mint else Palette.Lime)
		local wait_ = v.callIn or 0
		parts.callText.Text = if wait_ > 0 then "Called! " .. math.ceil(wait_) else "Call everyone"
		parts.note.Text = "Leave before she wakes and your " .. Short.money(v.cost or 0) .. " comes back."
		if v.left <= 5 and v.left > 0 then
			count = math.ceil(v.left)
		end
	end
	countAge += dt
	parts.big.Visible = count ~= nil
	if count then
		if count ~= lastCount then
			lastCount, countAge = count, 0
			Look.sound("tick")
		end
		parts.big.Text = tostring(count)
		parts.big.TextColor3 = if count <= 3 then GOLD else Look.WHITE
		parts.bigScale.Scale = (if small then 1 else 1.3) * pop(countAge / 0.28)
	else
		lastCount = -1
	end

	-- The film.
	local t = title
	if t then
		t.age += dt
		if t.age >= t.life then
			title = nil
		else
			local shown = math.clamp(t.age / 0.35, 0, 1) * math.clamp((t.life - t.age) / 0.5, 0, 1)
			for _, name in { "titleOver", "titleBig", "titleUnder" } do
				parts[name].TextTransparency = 1 - shown
				parts[name .. "Edge"].Transparency = 1 - shown
			end
			parts.titleBig.TextSize = (if small then 44 else 82) * (1.16 - 0.16 * math.clamp(t.age / 0.5, 0, 1) ^ 0.5)
		end
	end
	parts.title.Visible = title ~= nil
	parts.skip.Visible = quiet and v.skip == true
	local bars = parts.above.Size.Y.Scale + ((if quiet then 0.12 else 0) - parts.above.Size.Y.Scale) * math.min(1, dt * 6)
	parts.above.Size, parts.below.Size = UDim2.fromScale(1, bars), UDim2.fromScale(1, bars)

	-- How it ended.
	local e = card
	if e then
		e.age += dt
		e.scale.Scale = pop(e.age / 0.4)
		for k, scale in e.tiles do
			local at = 0.55 + k * 0.42
			if e.age >= at then
				if e.rung < k then
					e.rung = k
					Look.sound("crack")
				end
				scale.Scale = pop((e.age - at) / 0.3)
			end
		end
		e.soon.Text = (if small then "Home in " else "or in ") .. math.max(0, math.ceil(v.left))
		-- (Paid, and waiting for the others to choose.)
		if v.ready and e.again and e.againText then
			e.againText.Text = "You're in!"
			Look.paint(e.again, Palette.Mint)
		end
	end
end

-- Is how it ended on the screen?
function BossHud.ended(): boolean
	return card ~= nil
end

function BossHud.show(on: boolean)
	if gui then
		gui.Enabled = on
	end
	if film then
		film.Enabled = on
	end
	if not on then
		BossHud.result(nil)
		call, said, title = nil, nil, nil
		healthShown = 1
	end
end

function BossHud.unmount()
	for _, g in { gui, film } do
		if g then
			g:Destroy()
		end
	end
	gui, stage, film, card = nil, nil, nil, nil
	call, said, title = nil, nil, nil
	table.clear(parts)
end

return BossHud
