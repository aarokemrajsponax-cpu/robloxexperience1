--!strict
-- The screen at home and round the island: your money and what your pets earn, your cocoons' time
-- left, the menus, one line saying what's next, what you're standing by, and a big PLAY. It draws
-- only what it's given, like Hud.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Short = require(ReplicatedStorage.Shared.Short)
local Buy = require(script.Parent.Buy)
local Cue = require(script.Parent.Cue)
local Glow = require(script.Parent.Glow)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Handset = require(script.Parent.Parent.Phone.Handset)

local HomeHud = {}

export type Prompt = { title: string, price: number?, note: string?, ready: boolean, rush: string?, own: boolean?, luck: string? } -- (`rush`: what the button that ends the wait costs; `own`: they've one to use; `luck`: what the Luck button by a ready one says)
export type View = {
	money: number,
	income: number,
	fare: number, -- 0: the ride is free
	ready: { n: number, of: number, left: number, on: boolean? }?, -- players up in the arena, waiting for a round to start (`on`: it has, and there's a place in it)
	nests: { { rarity: string, left: number } },
	waiting: number, -- cocoons in line for a nest
	goal: string?,
	canSkip: boolean,
	canGo: boolean?, -- there's somewhere to go for it
	stars: number?, -- the first few minutes: how many of the five things to do they've done (nil: past all that)
	simple: boolean?, -- the first few minutes: what to do is said louder
	has: ((name: string) -> boolean)?, -- whether they've got a use for one of the buttons down the left yet (nil: for all of them)
	locked: boolean?, -- no battles just now: there's no PLAY
	fight: boolean?, -- the raccoon's back: the fight's own screen (UI/Hud) says what to do, and he has the prize
	press: string?, -- the button to press next: a ring round it, and an arrow
	prompt: Prompt?,
	phone: boolean?, -- the While You Wait phone can be had out
	away: boolean?, -- far enough from their own base to want taking back to it
	alert: boolean, -- something new in the pets menu
	goals: { done: number, of: number }?, -- the day's goals
	shop: boolean?, -- there's something to buy for Robux
	owner: boolean?, -- theirs is the game: a way into the owner's panel
	trying: boolean?, -- the owner, on a pretend save (server/Services/Data)
	party: { name: string, line: string, colour: Color3, icon: string?, cocoon: string? }?, -- something's on for everyone: it takes the season's place
	friends: number?, -- how many are here (nil: too soon to say anything)
	boost: number?, -- what they're worth: 1.2 is a fifth more
	season: { name: string, line: string, cocoon: string, colour: Color3 }?, -- what's on
	event: { name: string, line: string }?, -- Vespera's gate is open, and today's reward still to be won
}

local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local parts: { [string]: any } = {}
local menus: { [string]: GuiObject } = {}
local corners: { GuiObject } = {} -- the small ones, top right
local touch, small = false, false
local across_ = 1280 -- how wide it all is
local STARS = 5
local LOUD = 14 -- seconds the line about what's next is at its brightest
local shown = 0 -- the money as drawn, catching up with the real thing (kept when the screen is put up afresh)
local bump, promptAge, promptWas = 0, 1, ""
local pressAge = 1 -- since the key for it was pressed
local readyAge = 0
local openAge = 9 -- since the battles opened
local wasLocked = false
-- The buttons down the left turn up a few at a time. (Kept when the screen is put up afresh.)
local had: { [string]: boolean } = {} -- the ones there have been so far
local came: { [string]: number } = {} -- the ones that turned up while they were here, until they've been pressed: how long ago
local begun = false
HomeHud.onNew = function() end -- some have, just now

-- Set by Controllers/Home: "Play", "Pets", "Goals", "Weapons", "Abilities", "Style", "Guide", "Settings", "Shop", "Calendar", "Friends", "Vespera", "Owner", "Skip", "Go", "Use", "Rush", "Luck", "Base", "Phone", "Codes".
HomeHud.onButton = function(_name: string) end

local function pop(t: number): number
	local x = math.clamp(t, 0, 1) - 1
	return 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2
end

local function push(name: string): () -> ()
	return function()
		came[name] = nil
		HomeHud.onButton(name)
	end
end

-- Where Codes, the phone and the way home go: straight after whichever of the others there are, so that there's
-- never a hole over them. They slide along as the rest turn up. `much`: how far of the way there they go just now.
local places: { [GuiObject]: Vector2? } = {}
local function settle(much: number)
	local lay = parts.lay
	local function put(b: GuiObject, x: number, y: number)
		local to = Vector2.new(x, y)
		local from = Vector2.new(b.Position.X.Offset, b.Position.Y.Offset)
		-- (One that wasn't there a moment ago has nowhere to slide from.)
		local at = if much >= 1 or not places[b] or (to - from).Magnitude < 0.5 then to else from:Lerp(to, much)
		places[b] = if b.Visible then to else nil
		if at ~= from then
			b.Position = UDim2.fromOffset(at.X, at.Y)
		end
	end
	local function there(name: string): boolean
		local b = menus[name] :: GuiObject?
		return b ~= nil and b.Visible
	end
	if small then
		-- (On a phone, the first free place along the top row, and along the one under it.)
		local n = if there("Weapons") then 3 elseif there("Goals") then 2 elseif there("Pets") then 1 else 0
		local low = there("Abilities") or there("Style") or there("Shop")
		put(menus.Codes, 12 + n * lay.across, lay.under)
		for _, b in { menus.Phone, parts.base } do
			put(b, 12 + (if low then 3 else 0) * lay.across, lay.under + lay.down)
		end
		return
	end
	local rows = if there("Style") or there("Shop") then 3 elseif there("Weapons") or there("Abilities") then 2 elseif there("Pets") or there("Goals") then 1 else 0
	-- (With nothing over it, it's right under the money: the others need the room for their pictures.)
	local y = lay.under + rows * lay.down - (if rows > 0 then 6 else 12)
	for _, b in { menus.Codes, menus.Phone, parts.base } do
		put(b, 12, y)
		y += if not b.Visible then 0 elseif b == menus.Codes then 68 else 64
	end
end

function HomeHud.mount(parent: Instance, isTouch: boolean, screen: Vector2)
	touch = isTouch
	small = math.min(screen.X, screen.Y) < 500
	across_ = screen.X
	local own, g = Look.gui(parent, "Home", 6)
	gui, stage = own, g

	-- Money, top left.
	local high = if small then 40 else 56
	local wide = if small then 158 else 220
	local pill = Look.box(g, "Money", UDim2.fromOffset(wide, high), UDim2.fromOffset(10, 4), Look.WHITE)
	Look.round(pill, if small then 14 else 18)
	Look.shade(pill, Look.NIGHT, Look.NIGHTEST)
	Look.edge(pill, Palette.Gold, 2.5)
	local coin = Look.box(pill, "CoinBox", UDim2.fromOffset(high - 4, high - 4), UDim2.fromOffset(4, 2))
	Hud.icon(coin, "Coin")
	parts.money = Look.text(pill, "Amount", if small then 20 else 28, true, Palette.Yellow)
	parts.money.TextXAlignment = Enum.TextXAlignment.Left
	parts.money.Position = UDim2.fromOffset(high + 4, if small then 2 else 3)
	parts.money.Size = UDim2.new(1, -high - 8, 0, if small then 22 else 30)
	parts.income = Look.text(pill, "Income", if small then 13 else 16, true, Palette.Lime)
	parts.income.TextXAlignment = Enum.TextXAlignment.Left
	parts.income.Position = UDim2.fromOffset(high + 4, if small then 21 else 32)
	parts.moneyScale = Instance.new("UIScale")
	parts.moneyScale.Parent = pill

	-- Cocoons opening, beside it.
	local nests = Look.box(g, "Nests", UDim2.fromOffset(if small then 300 else 420, high), UDim2.fromOffset(wide + 20, 4))
	Look.line(nests, 6, false, Enum.HorizontalAlignment.Left)
	parts.nests = nests
	parts.eggs = {}
	-- (There's room for so many: the rest are a number.)
	local more = Look.text(nests, "More", if small then 15 else 20, true)
	more.Size = UDim2.new(0, if small then 34 else 44, 1, 0)
	more.LayoutOrder = 99
	more.Visible = false
	Look.outline(more, 2.5)
	parts.more = more

	-- The menus, two by three under the money (three across on a phone). Each a violet tile with its
	-- picture standing up out of the top and its name across the foot: PLAY is the loud one. The two that
	-- aren't part of the game are small, in the far corner.
	local size = if small then 58 else 78
	local tall = if small then 52 else 66
	local gap, cols = if small then 12 else 14, if small then 3 else 2
	local under, down = high + (if small then 24 else 30), tall + (if small then 19 else 24)
	local column = Look.box(g, "Menus", UDim2.fromScale(1, 1))
	for k, m in { { "Pets", "Paw" }, { "Goals", "Target" }, { "Weapons", "Bat" }, { "Abilities", "Boost" }, { "Style", "Hat" }, { "Shop", "Gem" }, { "Settings", "Cog" }, { "Guide", "Star" } } do
		local corner = k > 6
		local across = if corner then (if small then 44 else 54) else size
		local b, face = Look.brick(column, m[1], UDim2.fromOffset(across, if corner then across else tall), Look.VIOLET, push(m[1]))
		if corner then
			b.AnchorPoint = Vector2.new(1, 0)
			corners[k - 6] = b
		else
			b.Position = UDim2.fromOffset(12 + (k - 1) % cols * (size + gap), under + (k - 1) // cols * down)
		end
		menus[m[1]] = b
		-- (On a phone the two in the corner are only a picture: there's no room to read a word that small.)
		local bare = corner and small
		local box = Look.box(face, "IconBox", UDim2.fromScale(if bare then 0.9 else 0.7, if bare then 0.9 else 0.7), UDim2.new(0.5, 0, 0, if bare then 2 else 0))
		box.AnchorPoint = Vector2.new(0.5, 0)
		if not corner then
			local art = if small then 50 else 66
			box.Size, box.Position = UDim2.fromOffset(art, art), UDim2.new(0.5, 0, 0, if small then -13 else -17)
			-- (A thin light edge inside the dark one.)
			local rim = Look.box(face, "Rim", UDim2.new(1, -4, 1, -4), UDim2.fromOffset(2, 2))
			Look.round(rim, 12)
			Look.edge(rim, Look.WHITE, 1.5, 0.62)
			rim.ZIndex = 0
		end
		if m[1] == "Guide" and bare then
			local q = Look.text(box, "Ask", 26, true, Palette.Yellow)
			q.Text, q.Size = "?", UDim2.fromScale(1, 1)
			Look.outline(q, 2.5)
		else
			Hud.icon(box, m[2])
		end
		if not corner then
			local t = Look.text(face, "Does", if small then 14.5 else 19, true)
			t.AnchorPoint = Vector2.new(0.5, 1)
			t.Size = UDim2.new(1, if small then 12 else 14, 0, if small then 20 else 26)
			t.Position = UDim2.new(0.5, 0, 1, if small then 4 else 5)
			t.Text = m[1]
			t.ZIndex = 3
			Look.outline(t, if small then 2.5 else 3)
		elseif not bare then
			Look.label(face, m[1], 18, 13)
		end
		parts[m[1]] = b
	end
	-- Codes: the one gold button of them all, with a ticket on it, so nobody has to go looking. It's there from
	-- the very first: some come here for nothing else. (Where it goes, with the phone and the way home after it,
	-- is by how many of the others there are: see `settle`.)
	local codes, gold = Look.brick(column, "Codes", UDim2.fromOffset(if small then size else size * 2 + gap, if small then tall else 58), Palette.Gold, push("Codes"))
	menus.Codes = codes
	local clip = Look.box(gold, "Clip", UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), Look.WHITE, 1)
	clip.ClipsDescendants = true
	local sheen = Look.box(clip, "Sheen", UDim2.new(0, if small then 16 else 30, 2, 0), UDim2.fromScale(-0.4, 0.5), Look.WHITE, 0.35)
	sheen.AnchorPoint, sheen.Rotation = Vector2.new(0.5, 0.5), 22
	parts.sheen = sheen
	local art = if small then 46 else 58
	local ticket = Look.box(gold, "Ticket", UDim2.fromOffset(art, art * 0.6), if small then UDim2.fromScale(0.5, 0.2) else UDim2.new(0, 42, 0.5, -1), Color3.fromRGB(255, 250, 232))
	ticket.AnchorPoint, ticket.Rotation, ticket.ZIndex = Vector2.new(0.5, 0.5), -12, 2
	Look.round(ticket, 6)
	Look.edge(ticket, Look.INK, if small then 2 else 2.5)
	-- (Torn off along a line of holes, with a star on the big end.)
	for k = 0, 4 do
		local hole = Look.box(ticket, "Hole", UDim2.fromScale(0.055, 0.1), UDim2.fromScale(0.7, 0.1 + k * 0.2), Palette.shade(Palette.Gold, 0.72))
		hole.AnchorPoint, hole.ZIndex = Vector2.new(0.5, 0.5), 3
		Look.round(hole, -1)
	end
	local stamp = Look.box(ticket, "IconBox", UDim2.fromOffset(art * 0.5, art * 0.5), UDim2.fromScale(0.35, 0.5))
	stamp.AnchorPoint, stamp.ZIndex = Vector2.new(0.5, 0.5), 3
	Hud.icon(stamp, "Star")
	parts.ticket = ticket
	local says = Look.text(gold, "Does", if small then 14.5 else 25, true)
	says.Text, says.ZIndex = "Codes", 3
	if small then
		says.AnchorPoint = Vector2.new(0.5, 1)
		says.Size, says.Position = UDim2.new(1, 0, 0, 20), UDim2.new(0.5, 0, 1, 4)
	else
		says.TextXAlignment = Enum.TextXAlignment.Left
		says.Position, says.Size = UDim2.fromOffset(80, 0), UDim2.new(1, -82, 1, 0)
	end
	Look.outline(says, if small then 2.5 else 3)
	parts.Codes = codes
	-- The While You Wait phone, under it; and past that...
	local phone, lit_ = Look.brick(column, "Phone", UDim2.fromOffset(if small then size else size * 2 + gap, if small then tall else 54), Look.VIOLET, push("Phone"))
	phone.Visible = false
	local tall_ = Look.box(lit_, "GlyphBox", UDim2.fromOffset(if small then 50 else 46, if small then 46 else 46), if small then UDim2.new(0.5, 0, 0, -11) else UDim2.new(0, 4, 0.5, 0))
	tall_.AnchorPoint = if small then Vector2.new(0.5, 0) else Vector2.new(0, 0.5)
	Handset.glyph(tall_, if small then 44 else 46)
	local called = Look.text(lit_, "Does", if small then 14.5 else 20, true)
	called.Text = "Phone"
	if small then
		called.AnchorPoint = Vector2.new(0.5, 1)
		called.Size, called.Position, called.ZIndex = UDim2.new(1, 0, 0, 20), UDim2.new(0.5, 0, 1, 4), 3
	else
		called.TextXAlignment = Enum.TextXAlignment.Left
		called.Position, called.Size = UDim2.fromOffset(53, 0), UDim2.new(1, -56, 1, 0)
	end
	Look.outline(called, 2.5)
	parts.Phone = phone
	menus.Phone = phone
	-- ...straight back to your base. Only there when you're away.
	local back, front_ = Look.brick(column, "Base", UDim2.fromOffset(if small then size + 18 else size * 2 + gap, if small then tall else 54), Palette.Blue, push("Base"))
	parts.lay = { under = under, down = down, across = size + gap }
	table.clear(places)
	back.Visible = false
	if small then
		local box = Look.box(front_, "IconBox", UDim2.fromOffset(50, 50), UDim2.new(0.5, 0, 0, -13))
		box.AnchorPoint = Vector2.new(0.5, 0)
		Hud.icon(box, "Home")
		local t = Look.text(front_, "Does", 14.5, true)
		t.AnchorPoint = Vector2.new(0.5, 1)
		t.Size, t.Position = UDim2.new(1, 0, 0, 20), UDim2.new(0.5, 0, 1, 4)
		t.Text, t.ZIndex = "My base", 3
		Look.outline(t, 2.5)
	else
		local box = Look.box(front_, "IconBox", UDim2.fromOffset(46, 46), UDim2.new(0, 4, 0.5, 0))
		box.AnchorPoint = Vector2.new(0, 0.5)
		Hud.icon(box, "Home")
		local t = Look.text(front_, "Does", 20, true)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position, t.Size = UDim2.fromOffset(53, 0), UDim2.new(1, -56, 1, 0)
		t.Text = "My base"
		Look.outline(t, 2.5)
	end
	parts.base = back
	local dot = Look.box(parts.Pets, "Dot", UDim2.fromOffset(16, 16), UDim2.new(1, -9, 0, -7), Look.BAD)
	Look.round(dot, -1)
	Look.edge(dot, Look.WHITE, 2)
	dot.ZIndex = 4
	parts.dot = dot
	-- (How many of the day's goals are done.)
	local tally = Look.box(parts.Goals, "Tally", UDim2.fromOffset(if small then 30 else 36, if small then 18 else 21), UDim2.new(1, if small then -18 else -24, 0, -7), Look.INK)
	Look.round(tally, -1)
	Look.edge(tally, Look.WHITE, 2)
	tally.ZIndex = 4
	parts.tally = tally
	parts.tallyText = Look.text(tally, "Count", if small then 13 else 14, true)
	parts.tallyText.Size = UDim2.fromScale(1, 1)

	-- PLAY.
	local play = Look.brick(g, "Play", UDim2.fromOffset(if small then 160 else 216, if small then 60 else 92), Palette.Lime, push("Play"))
	play.AnchorPoint = Vector2.new(1, 0.5)
	-- (On a computer Roblox's chat is under them, from 214 below the middle of the screen, whatever its
	-- size: so the last of them ends just above that. The middle here is 29 lower: the top bar.)
	local mid = if small and touch then 82 - (screen.Y - 58) / 2 elseif touch then -90 else 178 / Look.scale - (if small then 130 else 178)
	play.Position = UDim2.new(1, if small then -14 else -22, 0.5, mid)
	local face = play:FindFirstChild("Face") :: Frame
	parts.playWord = Look.text(face, "Does", if small then 32 else 48, true)
	parts.playWord.Text = "PLAY"
	parts.playWord.Position = UDim2.fromOffset(0, if small then -2 else -1)
	parts.playWord.Size = UDim2.new(1, 0, 0, if small then 40 else 60)
	Look.outline(parts.playWord, if small then 3 else 4)
	parts.fare = Look.text(face, "Fare", if small then 14 else 19, true, Palette.Cream)
	parts.fare.AnchorPoint = Vector2.new(0, 1)
	parts.fare.Position = UDim2.new(0, 0, 1, if small then -2 else -6)
	Look.outline(parts.fare, 2)
	parts.playScale = Instance.new("UIScale")
	parts.playScale.Parent = play
	parts.play = play

	-- Beside it, while anybody's up there waiting for a round: how many, and how long there is to join them.
	local rw, rh = if small then 112 else 148, if small then 44 else 58
	local ready = Look.box(g, "Ready", UDim2.fromOffset(rw, rh), UDim2.new(1, play.Position.X.Offset - play.Size.X.Offset - (if small then 8 else 14), 0.5, mid + (if small and touch then 42 else 0))) -- (on a phone, clear of the goal)
	ready.AnchorPoint = Vector2.new(1, 0.5)
	ready.BackgroundTransparency, ready.BackgroundColor3 = 0.12, Look.INK
	ready.Visible = false
	Look.round(ready, if small then 12 else 16)
	parts.readyEdge = Look.edge(ready, Palette.Lime, if small then 2 else 3)
	parts.readyWho = Look.text(ready, "Who", if small then 14 else 18, true)
	parts.readyWhen = Look.text(ready, "When", if small then 13 else 16, true, Palette.Lime)
	for k, t in { parts.readyWho, parts.readyWhen } do
		t.Position = UDim2.fromOffset(0, if k == 1 then (if small then 4 else 6) else (if small then 21 else 29))
		t.Size = UDim2.new(1, 0, 0, if small then 18 else 23)
	end
	parts.readyScale = Instance.new("UIScale")
	parts.readyScale.Parent = ready
	parts.ready = ready
	parts.readyLow = ready.Position.Y.Offset

	-- The season, over PLAY. (On a phone there's no room there: it's beside the corner buttons.)
	local low = play.Position.Y.Offset - play.Size.Y.Offset / 2 - (if small then 8 else 14)
	local sh = if small then 44 else 58
	local season = Look.brick(g, "Season", UDim2.fromOffset(play.Size.X.Offset, sh), Palette.Blue, push("Calendar"))
	season.AnchorPoint = Vector2.new(1, 1)
	season.Position = UDim2.new(1, play.Position.X.Offset, 0.5, low)
	local plate = season:FindFirstChild("Face") :: Frame
	parts.seasonEgg = Look.box(plate, "EggBox", UDim2.fromOffset(sh, sh), UDim2.new(0, 0, 0.5, -2))
	parts.seasonEgg.AnchorPoint = Vector2.new(0, 0.5)
	parts.seasonName = Look.text(plate, "Name", if small then 14 else 20, true)
	parts.seasonLine = Look.text(plate, "Line", if small then 13 else 16, true, Palette.Cream)
	for k, t in { parts.seasonName, parts.seasonLine } do
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position = UDim2.fromOffset(sh - 2, if k == 1 then (if small then 4 else 6) else (if small then 20 else 29))
		t.Size = UDim2.new(1, -sh - 2, 0, if small then 18 else 24)
		Look.outline(t, 2)
	end
	parts.season = season

	-- The owner's own way in, in the corner.
	local crown, front = Look.brick(g, "Owner", UDim2.fromOffset(if small then 44 else 54, if small then 44 else 54), Palette.Purple, push("Owner"))
	crown.AnchorPoint = Vector2.new(1, 0)
	crown.Visible = false
	Hud.icon(Look.box(front, "IconBox", UDim2.fromScale(1, 1)), "Crown")
	parts.owner = crown
	-- (So the owner never wonders where everything went.)
	parts.trying = Look.text(g, "Trying", if small then 13 else 16, true, Look.LILAC)
	parts.trying.Text = "New player test. Your real save is safe!"
	parts.trying.TextXAlignment = Enum.TextXAlignment.Left
	parts.trying.AnchorPoint = Vector2.new(0, 1)
	parts.trying.Position = UDim2.new(0, 4, 1, 0)
	parts.trying.Size = UDim2.fromOffset(if small then 280 else 360, 22)
	parts.trying.Visible = false
	Look.outline(parts.trying, 2)

	-- Friends, under it.
	local fh = if small then 44 else 52
	local friends = Look.brick(g, "Friends", UDim2.fromOffset(play.Size.X.Offset, fh), Look.VIOLET, push("Friends"))
	friends.AnchorPoint = Vector2.new(1, 0)
	friends.Position = UDim2.new(1, play.Position.X.Offset, 0.5, play.Position.Y.Offset + play.Size.Y.Offset / 2 + (if small then 6 else 14))
	local side = friends:FindFirstChild("Face") :: Frame
	local pic = Look.box(side, "IconBox", UDim2.fromOffset(fh - 2, fh - 2), UDim2.new(0, 3, 0.5, -2))
	pic.AnchorPoint = Vector2.new(0, 0.5)
	Hud.icon(pic, "Friends")
	parts.friendsName = Look.text(side, "Name", if small then 13 else 18, true)
	parts.friendsLine = Look.text(side, "Line", if small then 13 else 16, true, Palette.Cream)
	for k, t in { parts.friendsName, parts.friendsLine } do
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position = UDim2.fromOffset(fh + 6, if k == 1 then (if small then 4 else 5) else (if small then 19 else 26))
		t.Size = UDim2.new(1, -fh - 8, 0, if small then 17 else 22)
		Look.outline(t, 2)
	end
	parts.friends = friends

	-- Vespera, under them, on the days she's still to be beaten.
	local event = Look.brick(g, "Vespera", UDim2.fromOffset(play.Size.X.Offset, fh), Color3.fromRGB(92, 62, 164), push("Vespera"))
	event.AnchorPoint = Vector2.new(1, 0)
	event.Position = UDim2.new(1, play.Position.X.Offset, 0.5, friends.Position.Y.Offset + fh + (if small then 6 else 14))
	event.Visible = false
	parts.eventUnder = event.Position
	local wing = event:FindFirstChild("Face") :: Frame
	local fly = Look.box(wing, "IconBox", UDim2.fromOffset(fh - 2, fh - 2), UDim2.new(0, 3, 0.5, -2))
	fly.AnchorPoint = Vector2.new(0, 0.5)
	Hud.icon(fly, "Butterfly")
	parts.eventName = Look.text(wing, "Name", if small then 13 else 18, true)
	parts.eventLine = Look.text(wing, "Line", if small then 13 else 16, true, Color3.fromRGB(255, 214, 130))
	for k, t in { parts.eventName, parts.eventLine } do
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position = UDim2.fromOffset(fh + 6, if k == 1 then (if small then 4 else 5) else (if small then 19 else 26))
		t.Size = UDim2.new(1, -fh - 8, 0, if small then 17 else 22)
		Look.outline(t, 2)
	end
	parts.event = event

	-- What's next, top middle.
	local goal = Look.box(g, "Goal", UDim2.fromOffset(if small then 330 else 460, if small then 36 else 50), UDim2.new(0.5, 0, 0, if small then 50 else 74), Look.INK, 0.12)
	goal.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(goal, -1)
	parts.goalEdge = Look.edge(goal, Glow.YELLOW, if small then 2 else 3)
	parts.goalGlow = Glow.box(goal, small, if small then 2 else 3)
	parts.goal = goal
	parts.goalScale = Instance.new("UIScale")
	parts.goalScale.Parent = goal
	parts.goalText = Look.text(goal, "Text", if small then 16 else 22, true)
	parts.goalText.TextXAlignment = Enum.TextXAlignment.Left
	parts.goalText.Position = UDim2.fromOffset(if small then 14 else 18, 0)
	-- GO: takes you there. (The whole line can be pressed, and a bit round it; but this is what looks like it.)
	local gw, gh = if not small then 84 elseif screen.X < 740 then 50 else 58, if small then 28 else 40
	local go = Look.box(goal, "GoTag", UDim2.fromOffset(gw, gh), UDim2.new(1, -4 - gw / 2, 0.5, 0), Palette.shade(Palette.Lime, -0.38))
	go.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(go, -1)
	Look.edge(go, Look.INK, if small then 2 else 2.5)
	local top = Look.box(go, "Face", UDim2.new(1, 0, 1, if small then -3 else -4), nil, Look.WHITE)
	Look.round(top, -1)
	Look.shade(top, Palette.shade(Palette.Lime, 0.22), Palette.Lime)
	parts.goShine = Glow.shine(top, -1)
	local word = Look.text(top, "Word", if small then 18 else 26, true)
	word.Text, word.Size, word.ZIndex = "GO", UDim2.fromScale(1, 1), 2
	Look.outline(word, if small then 2 else 2.5)
	parts.goScale = Instance.new("UIScale")
	parts.goScale.Parent = go
	parts.goTag = go
	local press = Instance.new("TextButton")
	press.Name = "Go"
	press.BackgroundTransparency = 1
	press.Text = ""
	press.Size = UDim2.new(1, 0, 0, if small then 46 else 58)
	press.AnchorPoint = Vector2.new(0, 0.5)
	press.Position = UDim2.fromScale(0, 0.5)
	press.ZIndex = 5
	press.Parent = goal
	press.Activated:Connect(function()
		Look.sound("press")
		HomeHud.onButton("Go")
	end)
	parts.go = press
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.BackgroundTransparency = 1
	skip.FontFace = Look.font(true)
	skip.TextSize = if small then 13 else 15
	skip.TextColor3 = Look.SOFT
	skip.Text = "Skip"
	skip.Size = UDim2.new(0, if small then 46 else 60, 1, 0)
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -4, 0, 0)
	skip.Parent = goal
	skip.Activated:Connect(push("Skip"))
	parts.skip = skip

	-- A new player's five stars, over it, and the cocoon they're for at the end of the row.
	local star, prize = if small then 25 else 36, if small then 34 else 50
	local row = Look.box(g, "Stars", UDim2.fromOffset(star * STARS + prize + (if small then 18 else 30), if small then 32 else 46), UDim2.new(0.5, 0, 0, if small then 9 else 14), Look.INK, 0.12)
	row.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(row, -1)
	Look.edge(row, Palette.Gold, 2, 0.2)
	parts.stars, parts.star = row, {}
	for k = 1, STARS do
		local box = Look.box(row, "Star" .. k, UDim2.fromOffset(star, star), UDim2.new(0, (if small then 6 else 10) + (k - 0.5) * star, 0.5, 0), Look.WHITE, 1)
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		-- (Where it goes, until there's one there.)
		local hole = Look.box(box, "Hole", UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.29, 0.29), Look.LILAC, 0.55)
		Look.round(hole, -1)
		local lit = Look.box(box, "Lit", UDim2.fromScale(1, 1), nil, Look.WHITE, 1)
		Hud.icon(lit, "Star")
		local scale = Instance.new("UIScale")
		scale.Parent = box
		parts.star[k] = { box = box, hole = hole, lit = lit, scale = scale, age = 9 }
	end
	local gift = Look.box(row, "Prize", UDim2.fromOffset(prize, prize), UDim2.new(1, if small then -6 else -10, 0.5, if small then -2 else -3), Look.WHITE, 1)
	gift.AnchorPoint = Vector2.new(1, 0.5)
	Hud.eggIcon(gift, Config.Economy.firstPrize)
	parts.prize = gift
	parts.prizeScale = Instance.new("UIScale")
	parts.prizeScale.Parent = gift

	-- What you're standing by, bottom middle.
	local use = Look.brick(g, "Use", UDim2.fromOffset(if small then 300 else 380, if small then 50 else 64), Palette.Blue, push("Use"))
	use.AnchorPoint = Vector2.new(0.5, 1)
	use.Position = UDim2.new(0.5, 0, 1, if small then -10 elseif touch then -40 else -34)
	local on = use:FindFirstChild("Face") :: Frame
	local key = Look.box(on, "Key", UDim2.fromOffset(if small then 34 else 42, if small then 34 else 42), UDim2.new(0, 10, 0.5, 0), Look.WHITE)
	key.AnchorPoint = Vector2.new(0, 0.5)
	Look.round(key, 10)
	Look.edge(key, Look.INK, 2.5)
	local letter = Look.text(key, "Letter", if small then 20 else 25, true, Look.INK)
	letter.Size = UDim2.fromScale(1, 1)
	letter.Text = if touch then "!" else "E"
	parts.useText = Look.text(on, "Title", if small then 18 else 24, true)
	parts.useText.TextXAlignment = Enum.TextXAlignment.Left
	parts.useText.Position = UDim2.fromOffset(if small then 54 else 64, 0)
	parts.useText.Size = UDim2.new(1, if small then -128 else -170, 1, 0)
	Look.outline(parts.useText, 2.5)
	parts.usePrice = Look.text(on, "Price", if small then 17 else 22, true, Palette.Yellow)
	parts.usePrice.TextXAlignment = Enum.TextXAlignment.Right
	parts.usePrice.AnchorPoint = Vector2.new(1, 0)
	parts.usePrice.Position = UDim2.new(1, -14, 0, 0)
	parts.usePrice.Size = UDim2.new(0, if small then 68 else 100, 1, 0)
	Look.outline(parts.usePrice, 2.5)
	parts.use = use
	parts.useScale = Instance.new("UIScale")
	parts.useScale.Parent = use

	-- Over it, by a cocoon with a wait left: what ends the wait.
	local rush = Buy.offer(g, "Rush", "Hatch", "Hatch Now", "Opens every cocoon right now!", if small then Vector2.new(306, 50) else Vector2.new(392, 66), small, push("Rush"))
	rush.button.AnchorPoint = Vector2.new(0.5, 1)
	rush.button.Position = use.Position - UDim2.fromOffset(0, use.Size.Y.Offset + (if small then 9 else 14))
	rush.button.Visible = false
	parts.rush, parts.rushOffer = rush.button, rush
	-- ...and by one that's ready: how big the pet might be, and what a booster does for that.
	parts.luck, parts.luckText = Look.button(g, "Luck", UDim2.fromOffset(if small then 190 else 250, if small then 44 else 52), Look.VIOLET, "", if small then 16 else 21, push("Luck"))
	parts.luck.AnchorPoint, parts.luck.Position, parts.luck.Visible = rush.button.AnchorPoint, rush.button.Position, false
end

-- Coins from a place on the screen into the money, top left. `many`: how many to draw.
-- The money starts counting up as the first of them lands (and `land` is called), not before.
local FLIGHT = 0.55
local flying: { { coin: Frame, from: Vector2, side: number, age: number, wait: number } } = {}
local wait_ = 0
local landed: (() -> ())? = nil
local bounce = 0
function HomeHud.coins(from: Vector2, many: number, land: (() -> ())?): boolean
	local g = stage
	if not gui or not g or not gui.Enabled or many < 1 or #flying >= 12 then
		return false
	end
	wait_, landed = FLIGHT + 0.045, land
	from /= Look.scale
	for k = 1, math.min(many, 12 - #flying) do
		local size = if small then 20 else 28
		local f = Look.box(g, "FlyingCoin", UDim2.fromOffset(size, size), UDim2.fromOffset(from.X, from.Y), Palette.Gold)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.ZIndex = 20
		Look.round(f, -1)
		Look.edge(f, Palette.shade(Palette.Gold, -0.4), 2)
		local mark = Look.box(f, "Mark", UDim2.fromScale(0.4, 0.4), UDim2.fromScale(0.3, 0.3), Palette.Yellow)
		mark.ZIndex = 21
		f.Visible = false
		table.insert(flying, { coin = f, from = from, side = ((k * 37) % 11 - 5) * 14, age = 0, wait = k * 0.045 })
	end
	return true
end
local function fly(dt: number)
	for k = #flying, 1, -1 do
		local c = flying[k]
		c.age += dt
		local t = (c.age - c.wait) / FLIGHT
		if t >= 1 then
			c.coin:Destroy()
			table.remove(flying, k)
			bounce = 1
		elseif t >= 0 then
			local to = Vector2.new(if small then 30 else 38, if small then 24 else 32)
			local at = c.from:Lerp(to, t * t * (3 - 2 * t)) + Vector2.new(c.side, -40) * math.sin(t * math.pi)
			c.coin.Visible = true
			c.coin.Position = UDim2.fromOffset(at.X, at.Y)
		end
	end
end

-- A star, out of the world (`from`: on the screen) and into the row; `land`: when it gets there.
type Star = { box: Frame, from: Vector2, k: number, age: number, land: (() -> ())? }
local star: Star? = nil
local SOAR = 0.62
local function lit()
	local s = star
	if s then
		star = nil
		s.box:Destroy()
		local slot = parts.star and parts.star[s.k]
		if slot then
			slot.age = 0
		end
		if s.land then
			s.land()
		end
	end
end
function HomeHud.star(from: Vector2, k: number, land: (() -> ())?)
	lit() -- (the one before it, if it's still on its way)
	local g = stage
	if not gui or not g then
		if land then
			land()
		end
		return
	end
	local size = if small then 84 else 124
	from /= Look.scale
	local f = Look.box(g, "FlyingStar", UDim2.fromOffset(size, size), UDim2.fromOffset(from.X, from.Y), Look.WHITE, 1)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.ZIndex = 22
	Hud.icon(f, "Star")
	star = { box = f, from = from, k = k, age = 0, land = land }
end
local function soar(dt: number, count: number?)
	local s = star
	if s then
		s.age += dt
		local t = math.clamp(s.age / SOAR, 0, 1)
		local slot, row = parts.star[s.k].box :: Frame, parts.stars :: Frame
		local to = Vector2.new(across_ / 2 - row.Size.X.Offset / 2 + slot.Position.X.Offset, row.Position.Y.Offset + row.Size.Y.Offset / 2)
		-- (It swells where it starts, then goes, over the top and faster and faster.)
		local go = math.clamp((t - 0.28) / 0.72, 0, 1)
		local at = s.from:Lerp(to, go * go) + Vector2.new(0, -50) * math.sin(go * math.pi)
		local size = if small then 84 else 124
		local big = if t < 0.28 then pop(t / 0.28) else 1 + (slot.Size.X.Offset / size - 1) * go * go
		s.box.Position = UDim2.fromOffset(at.X, at.Y)
		s.box.Size = UDim2.fromOffset(size * big, size * big)
		s.box.Rotation = go * go * 360
		if t >= 1 then
			lit()
		end
	end
	parts.stars.Visible = count ~= nil
	for k, x in parts.star do
		x.age += dt
		local on = k <= (count or 0) and not (star and (star :: Star).k == k)
		x.lit.Visible, x.hole.Visible = on, not on
		-- (Lands big, and settles.)
		x.scale.Scale = if x.age < 0.4 then 1 + 0.9 * (1 - x.age / 0.4) ^ 2 else 1
	end
	-- (The last star, and the cocoon it's for jumps for joy.)
	local last = parts.star[STARS].age
	parts.prizeScale.Scale = if last < 2.4 then 1 + math.abs(math.sin(last * 6)) * 0.35 else 1 + math.max(0, math.sin(bump * 2.2)) ^ 6 * 0.08
end

-- One of the buttons, by its name, if it's there to be pressed.
function HomeHud.button(name: string): GuiObject?
	local b: GuiObject? = parts[name] or (if name == "Play" and stage then stage:FindFirstChild("Play") :: GuiObject? else nil)
	return if gui and gui.Enabled and b and b.Visible then b else nil
end

function HomeHud.show(on: boolean)
	if gui then
		gui.Enabled = on
	end
end

local function egg(k: number): Frame
	local high = if small then 32 else 44
	local f = Look.box(parts.nests, "Egg" .. k, UDim2.fromOffset(if small then 74 else 100, high), nil, Look.NIGHTEST, 0.1)
	f.LayoutOrder = k
	Look.round(f, -1)
	Look.edge(f, Look.WHITE, 2)
	local t = Look.text(f, "Time", if small then 13 else 17, true)
	t.Size = UDim2.new(1, if small then -30 else -42, 1, 0)
	t.Position = UDim2.fromOffset(if small then 28 else 38, 0)
	parts.eggs[k] = f
	return f
end

-- Which of the buttons down the left there are. One that turns up while they're here jumps in, with NEW on it
-- until it's been pressed.
local function turn(v: View, dt: number)
	local some = 0
	for name, b in menus do
		local there = v.fight ~= true and (v.has == nil or v.has(name))
		if name == "Shop" then
			there = there and v.shop == true
		elseif name == "Phone" then
			-- (On a real phone there's only room for one of the two.)
			there = there and v.phone == true and not (small and v.away == true)
		end
		b.Visible = there
		if there and not had[name] then
			had[name] = true
			if begun then
				some += 1
				came[name] = 0.05 - 0.13 * some -- (one after another)
			end
		end
		if v.simple and (came[name] or 0) > 0.4 then
			came[name] = nil -- (they've something better to look at just now)
		end
		local age = came[name]
		local scale = b:FindFirstChild("Turn") :: UIScale?
		local tag = b:FindFirstChild("New") :: GuiObject?
		if age then
			age += dt
			came[name] = age
			local grow = scale or Instance.new("UIScale")
			local mark: any = tag or Look.box(b, "New", UDim2.fromOffset(if small then 34 else 44, if small then 16 else 20), UDim2.fromOffset(-5, -8), Palette.Yellow)
			if not scale then
				grow.Name = "Turn"
				grow.Parent = b
			end
			grow.Scale = math.max(0.02, pop(age / 0.32))
			if not tag then
				mark.ZIndex = 6
				mark.Rotation = -8
				Look.round(mark, -1)
				Look.edge(mark, Look.INK, 2)
				local word = Look.text(mark, "Word", if small then 12 else 15, true, Look.INK)
				word.Size, word.ZIndex, word.Text = UDim2.fromScale(1, 1), 7, "NEW"
			end
			mark.Visible = v.simple ~= true
		elseif tag then
			tag:Destroy()
			if scale then
				scale.Scale = 1
			end
		end
	end
	if some > 0 then
		HomeHud.onNew()
	end
	settle(dt * 9)
	begun = true
end

-- How many lines that takes, in so much room.
local function linesOf(text: string, size: number, room: number): number
	local n, at, gap = 1, 0, Look.wide(" ", size, true)
	for word in string.gmatch(text, "%S+") do
		local wide = Look.wide(word, size, true)
		if at > 0 and at + gap + wide > room then
			n, at = n + 1, 0
		end
		at += wide + (if at > 0 then gap else 0)
	end
	return n
end
-- What's left of the width of a phone for the line that says what's next: from the last of the buttons there
-- are beside it, to PLAY.
local function between(): (number?, number?)
	if not small then
		return nil, nil
	end
	local from, high = 10, parts.goal.Position.Y.Offset + 60
	for _, b in menus do
		-- (Where it's going, for one that's on its way there.)
		local at = places[b] or Vector2.new(b.Position.X.Offset, b.Position.Y.Offset)
		if b.Visible and b.AnchorPoint.X == 0 and at.Y < high then
			from = math.max(from, at.X + b.Size.X.Offset + 10)
		end
	end
	return from, across_ + (if parts.play.Visible then parts.play.Position.X.Offset - parts.play.Size.X.Offset - 11 else -10)
end

function HomeHud.update(v: View, dt: number)
	if not gui then
		return
	end
	bump += dt
	-- The money runs up to what it is.
	fly(dt)
	wait_ = math.max(0, wait_ - dt)
	if wait_ == 0 and landed then
		landed()
		landed = nil
	end
	local gap = v.money - shown
	if math.abs(gap) < 1 then
		shown = v.money
	elseif gap < 0 or wait_ == 0 then
		shown += gap * math.min(1, dt * 7)
	else
		gap = 0
	end
	bounce = math.max(0, bounce - dt * 7)
	parts.money.Text = Short.money(math.floor(shown + 0.5))
	parts.moneyScale.Scale = 1 + math.clamp(gap / math.max(50, v.money), 0, 1) * 0.08 + bounce * 0.07
	parts.income.Text = "+" .. Short.money(v.income) .. " a second"

	local room_ = if v.stars ~= nil then 1 elseif small then 3 else 4 -- (the stars have the room of any more)
	parts.more.Visible = #v.nests > room_ and v.stars == nil
	parts.more.Text = "+" .. #v.nests - room_
	for k = 1, math.max(math.min(#v.nests, room_), #parts.eggs) do
		local n = v.nests[k]
		local f = parts.eggs[k]
		if n and not f then
			f = egg(k)
		end
		if f then
			f.Visible = n ~= nil and k <= room_
			if n then
				if f:GetAttribute("Rarity") ~= n.rarity then
					f:SetAttribute("Rarity", n.rarity)
					local old = f:FindFirstChild("EggBox")
					if old then
						old:Destroy()
					end
					local high = if small then 34 else 48
					local box = Look.box(f, "EggBox", UDim2.fromOffset(high, high), UDim2.new(0, -5, 0.5, 0))
					box.AnchorPoint = Vector2.new(0, 0.5)
					Hud.eggIcon(box, n.rarity)
					f.UIStroke.Color = Look.rarity(n.rarity)
				end
				f.Time.Text = if n.left <= 0 then "Open!" else Short.time(n.left)
				f.Time.TextColor3 = if n.left <= 0 then Palette.Lime else Look.WHITE
			end
		end
	end

	parts.dot.Visible = v.alert
	local goals = v.goals
	parts.tally.Visible = goals ~= nil
	if goals then
		parts.tallyText.Text = goals.done .. "/" .. goals.of
		parts.tally.BackgroundColor3 = if goals.done >= goals.of then Color3.fromRGB(40, 140, 60) else Look.INK
	end
	parts.fare.Text = if v.fare == 0 then "Free ride" else Short.money(v.fare) .. " a ride"
	local ready = v.ready
	parts.ready.Visible = ready ~= nil
	readyAge = if ready then readyAge + dt else 0
	if ready then
		local s = math.max(0, math.ceil(ready.left))
		parts.readyWho.Text = if ready.on then ready.n .. " fighting" else ready.n .. " of " .. ready.of .. " ready"
		parts.readyWhen.Text = if ready.on then "Jump in now!" else string.format("Starts in %d:%02d", s // 60, s % 60)
		parts.readyScale.Scale = math.max(0.1, pop(readyAge / 0.25))
	end
	-- PLAY: not there at all until they know what it's for; and then it arrives.
	local locked = v.locked == true
	if wasLocked and not locked then
		openAge = 0
	end
	wasLocked = locked
	openAge += dt
	parts.play.Visible = not locked
	local press = v.press
	parts.playScale.Scale = if openAge < 0.5 then math.max(0.05, pop(openAge / 0.5) * (1 + 0.35 * (1 - openAge / 0.5))) else 1 + math.max(0, math.sin(bump * 2.6)) ^ 4 * (if press == "Play" then 0.09 else 0.05)
	Cue.on(parts.play, press == "Play" and openAge > 0.5, bump, small, "left")
	Cue.on(parts.use, press == "Use", bump, small, "top")
	Cue.on(parts.goTag, press == "Go" and v.canGo == true, bump, small, "right", true)
	soar(dt, v.stars)
	parts.prize.Visible = v.fight ~= true
	parts.goal.Visible = v.goal ~= nil
	-- (Somebody new has it in solid yellow, like the arrows it goes with and the tips in their first battle. And
	-- it's bright for a while, whoever it's for, each time it says something else.)
	local new = v.simple == true
	local line = v.goal or ""
	parts.goal.BackgroundColor3, parts.goal.BackgroundTransparency = if new then Glow.YELLOW else Look.INK, if new then 0 else 0.12
	parts.goalText.TextColor3 = if new then Look.INK else Look.WHITE
	parts.goalEdge.Color = if new then Look.INK else Glow.YELLOW
	parts.goalScale.Scale = Glow.step(parts.goalGlow, dt, line, if new then 0.85 else 0.4 + 0.45 * math.clamp((LOUD - parts.goalGlow.age) / 3, 0, 1))
	parts.skip.Visible, parts.skip.TextColor3 = v.canSkip and v.canGo ~= true, if new then Look.INK else Look.SOFT
	parts.go.Visible, parts.goTag.Visible = v.canGo == true, v.canGo == true
	if v.canGo then
		parts.goScale.Scale = if Effects.calm then 1 else 1 + math.max(0, math.sin(bump * 4.4)) ^ 3 * 0.08
		Glow.sweep(parts.goShine, bump)
	end
	local ends = if v.canGo then parts.goTag.Size.X.Offset + (if small then 10 else 15) elseif v.canSkip then (if small then 50 else 64) else (if small then 14 else 18)
	local near, far = between()
	if parts.goalText.Text ~= line or parts.goalEnds ~= ends or parts.goalNew ~= new or parts.goalFrom ~= near or parts.goalTill ~= far then
		-- (As wide as what it says.)
		parts.goalText.Text, parts.goalEnds, parts.goalNew, parts.goalFrom, parts.goalTill = line, ends, new, near, far
		local size = if small then 20 elseif new then 30 else 28
		local before = if small then 14 else 18
		local wide, high = Look.wide(line, size, true) + 8, if small then 36 else 50
		-- (On a phone it has what's between the buttons and PLAY: in the middle of the screen if it fits there,
		-- beside it if it doesn't, in smaller letters if that's enough, and over two lines if nothing else is.)
		local most = if near then (far :: number) - near - ends - before else 660
		local two = false
		if wide > most and near and size * most / wide < 15 then
			two, high = true, 48
			size = 17
			while size > 13 and linesOf(line, size, most - 6) > 2 do
				size -= 1
			end
			wide = most
			while wide > 80 and linesOf(line, size, wide - 16) <= 2 do
				wide -= 10
			end
		elseif wide > most then
			size, wide = math.floor(size * most / wide), most
		end
		parts.goalText.TextWrapped = two
		parts.goalText.TextXAlignment = if v.canGo or v.canSkip then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		parts.goalText.TextSize = size
		parts.goalText.Size = UDim2.new(0, wide, 1, 0)
		local all = wide + ends + before
		parts.goal.Size = UDim2.fromOffset(all, high)
		parts.ready.Position = UDim2.new(1, parts.ready.Position.X.Offset, 0.5, parts.readyLow + (if two then 14 else 0))
		if near then
			local low = near + all / 2
			parts.goal.Position = UDim2.fromOffset(math.clamp(across_ / 2, low, math.max(low, (far :: number) - all / 2)), parts.goal.Position.Y.Offset)
		end
	end
	turn(v, dt)
	-- (A light over it, and a little shake of the ticket, every few seconds. Not while somebody new has something
	-- better to look at: it's there, and that's enough.)
	local beat, still = bump % 4.2, Effects.calm or new or press ~= nil
	parts.sheen.Position = UDim2.fromScale(if still then -0.5 else -0.4 + math.min(1, beat / 0.75) * 1.9, 0.5)
	parts.ticket.Rotation = -12 + (if beat < 0.9 and not still then math.sin(beat * 24) * 11 * (1 - beat / 0.9) else 0)
	parts.base.Visible = v.away == true
	parts.owner.Visible = v.owner == true
	parts.trying.Visible = v.trying == true
	local from = if small then 14 else 22
	local row: { any } = if v.owner then { parts.owner, corners[1], corners[2] } else corners
	for _, b in row do
		b.Position = UDim2.new(1, -from, 0, if small then 0 else 4)
		from += b.Size.X.Offset + 8
	end
	if small and touch then
		parts.season.AnchorPoint = Vector2.new(1, 0)
		parts.season.Position = UDim2.new(1, -from, 0, 0)
	end
	local s, party = v.season, v.party
	parts.season.Visible = s ~= nil or party ~= nil
	if party then
		if parts.season:GetAttribute("Cocoon") ~= party.name then
			parts.season:SetAttribute("Cocoon", party.name)
			parts.seasonEgg:ClearAllChildren()
			if party.cocoon then
				Hud.eggIcon(parts.seasonEgg, party.cocoon)
			else
				Hud.icon(parts.seasonEgg, party.icon or "Star")
			end
			Look.paint(parts.season, party.colour)
			parts.seasonName.Text = party.name
		end
		parts.seasonLine.Text = party.line
	elseif s then
		if parts.season:GetAttribute("Cocoon") ~= s.cocoon then
			parts.season:SetAttribute("Cocoon", s.cocoon)
			parts.seasonEgg:ClearAllChildren()
			Hud.eggIcon(parts.seasonEgg, s.cocoon)
			Look.paint(parts.season, s.colour)
			parts.seasonName.Text = s.name
		end
		parts.seasonLine.Text = s.line
	end

	local n = v.friends
	parts.friends.Visible = n ~= nil
	if n then
		local more = "+" .. math.floor(((v.boost or 1) - 1) * 100 + 0.5) .. "% money"
		parts.friendsName.Text = if n == 0 then "Invite friends" elseif n == 1 then "1 friend here" else n .. " friends here"
		parts.friendsLine.Text = if n == 0 then "Earn 20% more" else more
	end

	local event = v.event
	parts.event.Visible = event ~= nil
	parts.event.Position = if n then parts.eventUnder else parts.friends.Position
	if event then
		parts.eventName.Text, parts.eventLine.Text = event.name, event.line
	end

	local p = v.prompt
	parts.use.Visible = p ~= nil
	parts.rush.Visible = p ~= nil and p.rush ~= nil
	if p and p.rush then
		Buy.price(parts.rushOffer, p.rush, p.own == true)
	end
	parts.luck.Visible = p ~= nil and p.luck ~= nil
	parts.luckText.Text = p and p.luck or ""
	promptAge += dt
	if p then
		if p.title ~= promptWas then
			promptWas, promptAge = p.title, 0
		end
		-- (A cocoon that finishes while they're standing by it: the same words, and now it can be pressed.)
		if parts.use:GetAttribute("Ready") ~= p.ready then
			parts.use:SetAttribute("Ready", p.ready)
			Look.paint(parts.use, if p.ready then Palette.Blue else Color3.fromRGB(70, 78, 98))
		end
		parts.useText.Text = p.title
		parts.usePrice.Text = p.note or (if p.price then Short.money(p.price) else "")
		parts.usePrice.TextColor3 = if p.price and p.price > v.money then Palette.Red else Palette.Yellow
	else
		promptWas = ""
	end
	pressAge += dt
	parts.useScale.Scale = math.max(0.1, pop(promptAge / 0.22)) * (1 - 0.08 * math.max(0, 1 - pressAge / 0.14))
end
-- The button for what's in front of them goes in, as if it had been pressed itself.
function HomeHud.pressed()
	pressAge = 0
end

function HomeHud.unmount()
	table.clear(flying)
	lit()
	if gui then
		gui:Destroy()
		gui, stage = nil, nil
	end
	table.clear(parts)
	table.clear(menus)
	table.clear(corners)
	promptWas = ""
end

return HomeHud
