--!strict
-- The owner's panel: events, the people here, powers, a word to everyone, codes, and the seasons.
-- It only asks. The server checks who's asking every time (Services/Owner), so for anyone else these
-- buttons would do nothing, however they got them on their screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Party = require(ReplicatedStorage.Shared.Party)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Short = require(ReplicatedStorage.Shared.Short)
local BossHud = require(script.Parent.BossHud)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)
local Panel = require(script.Parent.Panel)

local OwnerPanel = {}

-- Set by Controllers/Home.
OwnerPanel.ask = function(_about: { [string]: any }) end
OwnerPanel.redraw = function() end

local PAGES = { "Events", "People", "Powers", "Speak", "Codes", "Seasons" }
if Config.Vespera.on then
	table.insert(PAGES, 2, "Vespera")
end
local page = "Events"
local state: any = nil -- what the server last said
local version = 0
local seen = "" -- what the People page was drawn from

-- What's been picked so far.
local all, long, rarity = false, 15, "Rare"
local person: number? = nil
local sure: string? = nil -- a button that wants pressing twice
local word = ""
local gateLong = 60
local code = { name = "", cash = "", days = 7, most = 0, cocoon = false }

local GREY = Color3.fromRGB(96, 88, 158)

local function again()
	version += 1
	OwnerPanel.redraw()
end
local function ask(about: { [string]: any })
	sure = nil
	OwnerPanel.ask(about)
end

---------------------------------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------------------------------
local function words(parent: Instance, name: string, text: string, size: number, x: number, y: number, wide: number, show: boolean?, colour: Color3?): TextLabel
	local t = Look.text(parent, name, size, show, colour or Look.WHITE)
	t.Text = text
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(wide, size + 6)
	return t
end

local function card(parent: Instance, name: string, x: number, y: number, w: number, h: number, edge: Color3?): Frame
	local f = Look.box(parent, name, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), Look.WHITE)
	Look.round(f, 12)
	Look.shade(f, Color3.fromRGB(80, 68, 150), Color3.fromRGB(46, 37, 96))
	Look.edge(f, edge or Color3.fromRGB(122, 108, 200), if edge then 3.5 else 2)
	return f
end

local function key(parent: Instance, name: string, x: number, y: number, w: number, h: number, colour: Color3, text: string, press: () -> ()): TextButton
	-- (Smaller words before cut-off ones.)
	local size = math.floor(math.min(h * 0.42, 22, (w - 6) / (#text * 0.57)))
	local b = Look.button(parent, name, UDim2.fromOffset(w, h), colour, text, size, press)
	b.Position = UDim2.fromOffset(x, y)
	return b
end

-- One that has to be pressed twice.
local function careful(parent: Instance, name: string, x: number, y: number, w: number, h: number, colour: Color3, text: string, act: () -> ())
	key(parent, name, x, y, w, h, if sure == name then Look.BAD else colour, if sure == name then "Sure?" else text, function()
		if sure == name then
			act()
		else
			sure = name
		end
		again()
	end)
end

-- A row of keys, one of them chosen.
local function choose(parent: Instance, name: string, x: number, y: number, w: number, h: number, items: { { any } }, now: any, pick: (any) -> ())
	local gap = 6
	local each = (w - gap * (#items - 1)) / #items
	for k, item in items do
		key(parent, name .. k, x + (k - 1) * (each + gap), y, each, h, if item[2] == now then Palette.Gold else GREY, item[1], function()
			pick(item[2])
			again()
		end)
	end
end

-- Every cocoon there is just now, to pick one of.
local function eggs(parent: Instance, x: number, y: number, w: number, h: number)
	local names = {}
	for name, r in Config.Rarities do
		if r.event then
			if Config.Vespera.on then
				table.insert(names, name)
			end
		elseif not r.season or r.season == Seasons.running(Workspace:GetServerTimeNow()).season.id then
			table.insert(names, name)
		end
	end
	table.sort(names, function(a, b)
		return Config.Rarities[a].order < Config.Rarities[b].order
	end)
	local gap = 6
	local each = (w - gap * (#names - 1)) / #names
	for k, name in names do
		local on = rarity == name
		local b, face = Look.brick(parent, "Egg" .. name, UDim2.fromOffset(each, h), if on then Palette.Gold else Palette.shade(Look.rarity(name), 0.5), function()
			rarity = name
			again()
		end)
		b.Position = UDim2.fromOffset(x + (k - 1) * (each + gap), y)
		local size = math.min(each, h - 4)
		local box = Look.box(face, "EggBox", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0.5, 0))
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		Hud.eggIcon(box, name)
	end
end

local function field(parent: Instance, name: string, x: number, y: number, w: number, h: number, hint: string, text: string, most: number, change: (string) -> ()): TextBox
	local plate = card(parent, name, x, y, w, h, Palette.Blue)
	local box = Instance.new("TextBox")
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.Size = UDim2.new(1, -20, 1, 0)
	box.Position = UDim2.fromOffset(10, 0)
	box.FontFace = Look.font(true)
	box.TextSize = math.min(20, h * 0.42)
	box.TextColor3 = Look.INK
	box.PlaceholderText = hint
	box.PlaceholderColor3 = Color3.fromRGB(150, 156, 178)
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.Text = text
	box.Parent = plate
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if (utf8.len(box.Text) or most + 1) > most then
			box.Text = string.sub(box.Text, 1, (utf8.offset(box.Text, most + 1) or most + 1) - 1)
		end
		change(box.Text)
	end)
	return box
end

local HERE: { { any } } = { { "This server", false }, { "Every server", true } }

---------------------------------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------------------------------
local DRAW: { [string]: (f: Frame, w: number, h: number, small: boolean) -> () } = {}

function DRAW.Events(f, w, h, small)
	local gap = if small then 8 else 14
	local row = if small then 32 else 44
	choose(f, "Where", 0, 0, w * 0.44, row, HERE, all, function(v)
		all = v
	end)
	choose(f, "Long", w * 0.44 + gap * 1.5, 0, w * 0.56 - gap * 1.5, row, { { "5 min", 5 }, { "15 min", 15 }, { "30 min", 30 }, { "1 hour", 60 } } :: { { any } }, long, function(v)
		long = v
	end)
	local eh = if small then 52 else 82
	local top = row + gap
	local ch = h - top - gap * 2 - eh - row
	local cw = (w - gap * 3) / 4
	local now = Workspace:GetServerTimeNow()
	for k, x in { { "money", 2, "2x money", "Pets earn double" }, { "money", 3, "3x money", "Pets earn triple" }, { "luck", 2, "2x luck", "More golden pets" }, { "luck", 5, "5x luck", "Lots of golden pets" } } :: { { any } } do
		local times, to = Party.running(x[1], now)
		local on = times == x[2]
		local c = card(f, "Party" .. k, (k - 1) * (cw + gap), top, cw, ch, if on then Palette.Lime else nil)
		local bh = if small then 32 else 44
		local size = if small then 16 else 24
		local t = words(c, "Name", x[3], size, 0, if small then 4 else 14, cw, true, if x[1] == "money" then Palette.Yellow else Look.bright(Palette.Purple))
		t.TextXAlignment = Enum.TextXAlignment.Center
		local l = words(c, "Line", if on then Short.time(to - now) .. " left" else x[4], if small then 12 else 15, 4, (if small then 8 else 22) + size, cw - 8, on, if on then Look.bright(Palette.Lime) else Look.LILAC)
		l.TextXAlignment = Enum.TextXAlignment.Center
		local room = ch - bh - 68
		if room > 40 and not small then
			local box = Look.box(c, "IconBox", UDim2.fromOffset(room, room), UDim2.new(0.5, 0, 0, 58))
			box.AnchorPoint = Vector2.new(0.5, 0)
			Hud.icon(box, if x[1] == "money" then "Coin" else "Star")
		end
		key(c, "Go", 8, ch - bh - 8, cw - 16, bh, if on then Look.BAD else Palette.Lime, if on then "Stop" else "Start", function()
			ask({ act = "party", what = x[1], times = if on then 1 else x[2], minutes = long, all = all })
		end)
	end
	local at = top + ch + gap
	eggs(f, 0, at, w, eh)
	local half = (w - gap) / 2
	key(f, "Drop", 0, at + eh + gap, half, row, Palette.Purple, "In the next round", function()
		ask({ act = "drop", rarity = rarity, all = all })
	end)
	careful(f, "Everyone", half + gap, at + eh + gap, half, row, Palette.Blue, if all then "One each, everywhere" else "One each for all here", function()
		ask({ act = "everyone", rarity = rarity, all = all })
	end)
end

-- Vespera's event: her gate by hand, what the next battle is like, and a word about it. (The clock
-- takes over again by itself.)
function DRAW.Vespera(f, w, h, small)
	local at: any = ReplicatedStorage:FindFirstChild("Vespera")
	if not at then
		return
	end
	local gap = if small then 7 else 14
	local row = if small then 32 else 44
	local now = Workspace:GetServerTimeNow()
	local open, stage, count = at:GetAttribute("Open") == true, at:GetAttribute("Stage"), at:GetAttribute("Count") or 0
	local half = (w - gap) / 2
	-- What's going on.
	local status = card(f, "Status", 0, 0, half, row, if open then Palette.Lime else Palette.Purple)
	local what = if stage == "Fight" then count .. (if count == 1 then " player" else " players") .. " in battle"
		elseif stage == "Gather" or stage == "Ready" then count .. " waiting to start"
		elseif open then "Open, nobody inside"
		else "Sealed"
	local until_ = if open then at:GetAttribute("Closes") else at:GetAttribute("Opens")
	local t = words(status, "What", what .. (if until_ then " - " .. (if open then "shuts in " else "opens in ") .. Short.time(math.max(0, until_ - now)) else ""), if small then 12 else 17, 12, 0, half - 20, true)
	t.Size = UDim2.new(1, -20, 1, 0)
	choose(f, "Where", half + gap, 0, half, row, HERE, all, function(v)
		all = v
	end)
	-- Three cards: the gate, the next battle, and a word about it.
	local top = row + gap
	local ch = h - top
	local cw = (w - gap * 2) / 3
	local bh = if small then 30 else 46
	local pad = if small then 6 else 12
	local head, line = if small then 14 else 21, if small then 12 else 14
	local step = bh + (if small then 5 else 9)
	local function plate(name: string, k: number, title: string, note: string, picture: string, keys: number): Frame
		local c = card(f, name, (k - 1) * (cw + gap), top, cw, ch)
		words(c, "Name", title, head, pad, if small then 3 else 10, cw - pad * 2, true, Palette.Purple)
		local n = words(c, "Note", note, line, pad, (if small then 6 else 16) + head + 4, cw - pad * 2, false, Look.LILAC)
		n.TextWrapped = true
		n.TextYAlignment = Enum.TextYAlignment.Top
		n.Size = UDim2.fromOffset(cw - pad * 2, line * 2 + 8)
		local from = 24 + head + line * 2 + 8
		local room = ch - from - keys * step - 6
		if room > 50 and not small then
			local size = math.min(room, cw - pad * 2, 130)
			local box = Look.box(c, "Picture", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, from + room / 2))
			box.AnchorPoint = Vector2.new(0.5, 0.5)
			BossHud.picture(box, picture)
		end
		return c
	end
	local inner = cw - pad * 2
	local forced = at:GetAttribute("Forced") == true
	local g = plate("Gate", 1, "The gate", if forced then "By hand just now. It goes back to 3 AM by itself." else "Opens by itself every day at 3 AM ET.", "MonarchWings", 3)
	choose(g, "Long", pad, ch - step * 3, inner, bh, { { "30 min", 30 }, { "1 hour", 60 }, { "3 hours", 180 } } :: { { any } }, gateLong, function(v)
		gateLong = v
	end)
	key(g, "Open", pad, ch - step * 2, inner, bh, Palette.Lime, "Open it now", function()
		ask({ act = "vespera", what = "open", minutes = gateLong, all = all })
	end)
	local pair = (inner - 6) / 2
	careful(g, "Shut", pad, ch - step, pair, bh, Look.BAD, "Close", function()
		ask({ act = "vespera", what = "shut", all = all })
	end)
	key(g, "Clock", pad + pair + 6, ch - step, pair, bh, Palette.Blue, "Daily", function()
		ask({ act = "vespera", what = "clock", all = all })
	end)
	local level, double = at:GetAttribute("Next") or "Normal", at:GetAttribute("Double") == true
	local b = plate("Next", 2, "The next battle", if level ~= "Normal" or double then "A special one! Normal again after it." else "How strong she is, and what it pays.", "VesperaCrown", 2)
	local levels: { { any } } = {}
	for name in Config.Vespera.levels do
		table.insert(levels, { name, name })
	end
	table.sort(levels, function(a, c)
		return Config.Vespera.levels[a[1]].order < Config.Vespera.levels[c[1]].order
	end)
	choose(b, "Level", pad, ch - step * 2, inner, bh, levels, level, function(v)
		ask({ act = "vespera", what = "next", level = v, double = double, all = all })
	end)
	choose(b, "Pay", pad, ch - step, inner, bh, { { "1x rewards", false }, { "2x rewards", true } } :: { { any } }, double, function(v)
		ask({ act = "vespera", what = "next", level = level, double = v, all = all })
	end)
	local a = plate("Word", 3, "Tell everyone", if open then "A big notice: Vespera is open." else "A big notice: when she's back.", "Bloom", 2)
	key(a, "Tell", pad, ch - step * 2, inner, bh, Palette.Gold, "Announce it", function()
		ask({ act = "vespera", what = "tell", all = all })
	end)
	careful(a, "Stop", pad, ch - step, inner, bh, Look.BAD, "Stop the battle", function()
		ask({ act = "vespera", what = "stop" })
	end)
end

function DRAW.People(f, w, h, small)
	local people = if state then state.people else {}
	local gap = if small then 8 else 14
	local lw = w * 0.42
	local rh = math.min((h - 7 * 4) / 8, if small then 40 else 54)
	local who: any = nil
	for k, p in people do
		if p.id == person then
			who = p
		end
		if k > 8 then
			break
		end
		local b, face = Look.brick(f, "Person" .. k, UDim2.fromOffset(lw, rh), if p.id == person then Palette.Gold else Palette.Slate, function()
			person = if person == p.id then nil else p.id
			sure = nil
			again()
		end)
		b.Position = UDim2.fromOffset(0, (k - 1) * (rh + 4))
		local size = if small then 13 else 17
		local called = if p.me then "You" else p.name
		local name = words(face, "Name", called, math.min(size, math.floor((lw * 0.52 - 12) / (#called * 0.56))), 10, 0, lw * 0.5, true, Look.WHITE)
		name.Size = UDim2.new(0.52, -10, 1, 0)
		Look.outline(name, 2)
		local note = if p.frozen then "Frozen" elseif p.buying == 2 then "Buying paused" elseif p.buying == 1 then "Changed country" elseif p.odd > 0 then p.odd .. " odd moves" elseif p.place == "home" then "On the island" else "In a round"
		local n = words(face, "Note", note, if small then 12 else 14, 0, 0, 10, true, if p.odd > 0 or (p.buying or 0) > 0 then Color3.fromRGB(255, 196, 92) else Palette.Cream)
		n.TextXAlignment = Enum.TextXAlignment.Right
		n.Position = UDim2.new(0.52, 0, 0, 0)
		n.Size = UDim2.new(0.48, -10, 1, 0)
		Look.outline(n, 2)
	end
	local x, rw = lw + gap, w - lw - gap
	if not who then
		local c = card(f, "Nobody", x, 0, rw, h)
		words(c, "Title", "Press a name", if small then 18 else 24, 16, if small then 10 else 18, rw - 32, true)
		words(c, "Line", "Odd moves: things that can't be done by playing.", if small then 12 else 15, 16, if small then 34 else 52, rw - 32, false, Look.LILAC)
		words(c, "Line2", "A bad connection can cause a few of them too.", if small then 12 else 15, 16, if small then 50 else 74, rw - 32, false, Look.LILAC)
		local y = if small then 76 else 112
		for k, b in if state then state.banned else {} do
			local bh = if small then 32 else 42
			if y + bh > h - 8 then
				break
			end
			words(c, "Ban" .. k, b.name .. " (banned)", if small then 13 else 17, 16, y + bh / 2 - 12, rw - 150, true)
			key(c, "Undo" .. k, rw - 110, y, 98, bh, Palette.Lime, "Let back", function()
				ask({ act = "unban", id = b.id })
			end)
			y += bh + 6
		end
		return
	end
	local c = card(f, "Who", x, 0, rw, h)
	local pad = if small then 8 else 14
	local iw = rw - pad * 2
	local th = if small then 17 else 24
	words(c, "Name", who.name .. (if who.owner then " (owner)" else ""), th, pad, if small then 2 else 8, iw * 0.6, true)
	local info = words(c, "Info", Short.money(who.money) .. ", " .. who.won .. " wins", if small then 12 else 16, pad + iw * 0.6, if small then 5 else 12, iw * 0.4, false, Look.LILAC)
	info.TextXAlignment = Enum.TextXAlignment.Right
	local top = if small then 28 else 48
	local g = if small then 6 else 10
	local eh = if small then 44 else 66
	local bh = (h - top - eh - pad - g * 4) / 4
	local half = (iw - g) / 2
	local third = (iw - g * 2) / 3
	local function row(n: number): number
		return top + (n - 1) * (bh + g)
	end
	key(c, "GoTo", pad, row(1), half, bh, Palette.Blue, "Go to", function()
		ask({ act = "goTo", id = who.id })
	end)
	key(c, "Bring", pad + half + g, row(1), half, bh, Palette.Blue, "Bring here", function()
		ask({ act = "bring", id = who.id })
	end)
	eggs(c, pad, row(2), iw, eh)
	local y = row(2) + eh + g
	key(c, "Give", pad, y, third, bh, Palette.Lime, "Give it", function()
		ask({ act = "give", id = who.id, rarity = rarity })
	end)
	key(c, "Give10K", pad + third + g, y, third, bh, Palette.Lime, "$10K", function()
		ask({ act = "give", id = who.id, money = 1e4 })
	end)
	key(c, "Give1M", pad + (third + g) * 2, y, third, bh, Palette.Lime, "$1M", function()
		ask({ act = "give", id = who.id, money = 1e6 })
	end)
	y += bh + g
	key(c, "Freeze", pad, y, half, bh, Palette.Slate, if who.frozen then "Let go" else "Freeze", function()
		ask({ act = "freeze", id = who.id })
	end)
	careful(c, "Kick", pad + half + g, y, half, bh, Palette.Slate, "Kick", function()
		ask({ act = "kick", id = who.id })
	end)
	y += bh + g
	for k, b in { { "Ban1", "Ban: a day", 1 }, { "Ban7", "Ban: a week", 7 }, { "Ban", "Ban: for good", -1 } } :: { { any } } do
		careful(c, b[1], pad + (k - 1) * (third + g), y, third, bh, Palette.shade(Look.BAD, -0.2), b[2], function()
			ask({ act = "ban", id = who.id, days = b[3] })
		end)
	end
end

function DRAW.Powers(f, w, h, small)
	local p = if state then state.powers else { fly = false, run = 1, jump = 1, size = 1, hidden = false }
	local gap = if small then 6 else 12
	local foot = if small then 18 else 30
	local rh = (h - foot - gap * 5) / 6
	local OFF: { { any } } = { { "Off", false }, { "On", true } }
	local TIMES: { { any } } = { { "1x", 1 }, { "2x", 2 }, { "4x", 4 } }
	for k, x in {
		{ "fly", "Fly", OFF },
		{ "run", "Speed", TIMES },
		{ "jump", "Jump", TIMES },
		{ "size", "Size", { { "Half", 0.5 }, { "1x", 1 }, { "2x", 2 }, { "4x", 4 } } :: { { any } } },
		{ "hidden", "Invisible", OFF },
		{ "fresh", "New player test", OFF },
	} :: { { any } } do
		local c = card(f, x[1], 0, (k - 1) * (rh + gap), w, rh)
		local size = if small then 17 else 24
		words(c, "Name", x[2], size, 16, rh / 2 - size / 2 - 3, w * 0.35, true)
		local cw = math.min(w * 0.6, #x[3] * (if small then 84 else 104))
		local kh = rh - (if small then 8 else 16)
		if x[1] == "fresh" then
			choose(c, "Pick", w - cw - 10, (rh - kh) / 2, cw, kh, x[3], state ~= nil and state.fresh == true, function(v)
				ask({ act = "fresh", value = v })
			end)
			continue
		end
		choose(c, "Pick", w - cw - 10, (rh - kh) / 2, cw, kh, x[3], p[x[1]], function(v)
			ask({ act = "power", what = x[1], value = v })
		end)
	end
	local under = if state and state.fresh
		then "Now stop and press Play again (or rejoin): you'll start as a new player. Your real save stays safe."
		elseif state and state.trying then "You're on a pretend save. Stop and press Play again (or rejoin) to get your real one back."
		else "Powers switch off when you ride up. New player test: see the start again. Your real save stays safe."
	words(f, "Foot", under, if small then 12 else 16, 2, h - foot + 2, w, false, Look.LILAC)
end

function DRAW.Speak(f, w, h, small)
	local row = if small then 40 else 56
	words(f, "Title", "Say something to everyone", if small then 18 else 26, 2, 0, w, true)
	local top = if small then 32 else 48
	field(f, "Word", 0, top, w, row, "Type it here", word, 90, function(t)
		word = t
	end)
	local y = top + row + (if small then 10 else 18)
	choose(f, "Where", 0, y, w * 0.6, row, HERE, all, function(v)
		all = v
	end)
	key(f, "Say", w * 0.6 + 14, y, w * 0.4 - 14, row, Palette.Lime, "Say it", function()
		if string.find(word, "%S") then
			ask({ act = "say", text = word, all = all })
		end
	end)
	words(f, "Foot", "It goes through Roblox's text filter first, then across the top of their screens.", if small then 12 else 16, 2, y + row + (if small then 8 else 14), w, false, Look.LILAC)
end

function DRAW.Codes(f, w, h, small)
	local gap = if small then 10 else 16
	local lw = w * 0.46
	local rh = if small then 36 else 50
	local list = if state then state.codes else {}
	local most = math.floor((h + 4) / (rh + 4))
	for k, c in list do
		if k > most then
			break
		end
		local r = card(f, "Code" .. k, 0, (k - 1) * (rh + 4), lw, rh)
		words(r, "Code", c.code, if small then 13 else 18, 10, if small then 0 else 3, lw * 0.7, true)
		local gives = if c.cocoon and c.money then c.cocoon .. " + " .. Short.money(c.money) elseif c.cocoon then c.cocoon else Short.money(c.money or 0)
		words(r, "Gives", gives .. (if c.left then ", " .. Seasons.left(c.left) else ""), if small then 12 else 14, 10, if small then 17 else 25, lw * 0.7, false, Look.LILAC)
		if c.own then
			careful(r, "End" .. c.code, lw - (if small then 60 else 76), 4, if small then 54 else 70, rh - 8, Look.BAD, "End", function()
				ask({ act = "endCode", name = c.code })
			end)
		end
	end
	local x, rw = lw + gap, w - lw - gap
	local g = if small then 6 else 12
	local eh = if small then 40 else 60
	local kh = math.min(54, (h - eh - g * 5) / 5)
	local y = 0
	field(f, "Name", x, y, rw, kh, "The code, like PARTY", code.name, 20, function(t)
		code.name = t
	end)
	y += kh + g
	field(f, "Cash", x, y, rw * 0.5 - g / 2, kh, "Money, like 500", code.cash, 7, function(t)
		code.cash = t
	end)
	key(f, "WithEgg", x + rw * 0.5 + g / 2, y, rw * 0.5 - g / 2, kh, if code.cocoon then Palette.Gold else GREY, if code.cocoon then "And this cocoon" else "No cocoon", function()
		code.cocoon = not code.cocoon
		again()
	end)
	y += kh + g
	eggs(f, x, y, rw, eh)
	y += eh + g
	choose(f, "Days", x, y, rw, kh, { { "1 day", 1 }, { "7 days", 7 }, { "30 days", 30 }, { "For good", 0 } } :: { { any } }, code.days, function(v)
		code.days = v
	end)
	y += kh + g
	choose(f, "Most", x, y, rw, kh, { { "Everyone", 0 }, { "First 100", 100 }, { "First 1,000", 1000 } } :: { { any } }, code.most, function(v)
		code.most = v
	end)
	y += kh + g
	key(f, "Make", x, y, rw, kh, Palette.Lime, "Make the code", function()
		ask({
			act = "code",
			name = code.name,
			money = tonumber(code.cash),
			cocoon = if code.cocoon then rarity else nil,
			days = if code.days > 0 then code.days else nil,
			most = if code.most > 0 then code.most else nil,
		})
	end)
end

function DRAW.Seasons(f, w, h, small)
	local gap = if small then 6 else 12
	local running = Seasons.running(Workspace:GetServerTimeNow())
	local forced = state and state.forced
	local across = 5
	local foot = if small then 34 else 48
	local rows = 3
	local cw, ch = (w - gap * (across - 1)) / across, (h - foot - gap * rows) / rows
	for k, s in Seasons.list do
		local on = running.season.id == s.id
		local n = k - 1
		local b, face = Look.brick(f, s.id, UDim2.fromOffset(cw, ch), s.colour, function()
			ask({ act = "season", id = s.id })
		end)
		b.Position = UDim2.fromOffset((n % across) * (cw + gap), (n // across) * (ch + gap))
		if on then
			Look.edge(face, Palette.Yellow, 4)
		end
		local size = math.min(cw * 0.7, ch - (if small then 20 else 32))
		local box = Look.box(face, "Egg", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, 0))
		box.AnchorPoint = Vector2.new(0.5, 0)
		Hud.eggIcon(box, s.cocoon)
		local t = Look.text(face, "Name", if small then 12 else 16, true)
		t.Text = s.name
		t.AnchorPoint = Vector2.new(0, 1)
		t.Position = UDim2.new(0, 0, 1, if small then 0 else -3)
		Look.outline(t, 2)
	end
	words(f, "Foot", if forced then running.season.name .. " is on because you put it on. This server only." else "Press one to try it on this server.", if small then 13 else 17, 2, h - foot + (if small then 8 else 14), w * 0.7, false, Look.LILAC)
	if forced then
		key(f, "Back", w * 0.72, h - foot + 2, w * 0.28, foot - 4, Palette.Lime, "Real date", function()
			ask({ act = "season" })
		end)
	end
end

---------------------------------------------------------------------------------------------------
function OwnerPanel.draw(w: Panel.Window)
	local small = w.small
	local nav = if small then 108 else 156
	local gap = if small then 5 else 9
	local nh = math.min((w.high - gap * (#PAGES - 1)) / #PAGES, 66)
	for k, name in PAGES do
		local b = Look.button(w.body, "Page" .. name, UDim2.fromOffset(nav, nh), if page == name then Palette.Gold else Palette.Purple, name, if small then 15 else 21, function()
			page, sure = name, nil
			if name == "People" or name == "Codes" then
				OwnerPanel.ask({ act = "look" })
			end
			again()
		end)
		b.Position = UDim2.fromOffset(0, (k - 1) * (nh + gap))
	end
	local x = nav + (if small then 12 else 20)
	local f = Look.box(w.body, "Page", UDim2.fromOffset(w.wide - x, w.high), UDim2.fromOffset(x, 0))
	DRAW[page](f, w.wide - x, w.high, small)
end

function OwnerPanel.page(name: string)
	page, sure, person = name, nil, nil
	again()
end

-- What it's drawn from: a new one means drawing it again.
function OwnerPanel.of(): string
	local now = Workspace:GetServerTimeNow()
	local _, money = Party.running("money", now)
	local _, luck = Party.running("luck", now)
	-- (Never under somebody's fingers while they type.)
	local live = page == "Events" and (math.ceil(math.max(0, money - now) / 60) .. "/" .. math.ceil(math.max(0, luck - now) / 60)) or ""
	if page == "Vespera" then
		local at: any = ReplicatedStorage:FindFirstChild("Vespera")
		if at then
			live = table.concat({ tostring(at:GetAttribute("Open")), tostring(at:GetAttribute("Stage")), tostring(at:GetAttribute("Count")), tostring(at:GetAttribute("Forced")), tostring(at:GetAttribute("Next")), tostring(at:GetAttribute("Double")), tostring(math.ceil(now / 60)) }, "/")
		end
	end
	return page .. version .. live .. (if page == "People" then seen else "")
end

-- What the server says. `own`: it's the answer to something that was pressed.
function OwnerPanel.set(new: any, own: boolean)
	state = new
	local bits = {}
	for _, p in new.people do
		table.insert(bits, table.concat({ p.id, tostring(p.place), tostring(p.frozen), p.odd, p.won, p.buying or 0 } :: { any }, ":"))
	end
	seen = table.concat(bits, " ")
	if own then
		version += 1
	end
	OwnerPanel.redraw()
end

-- A code that worked is cleared away, ready for the next one.
function OwnerPanel.done(act: string)
	if act == "code" then
		code.name, code.cash = "", ""
	elseif act == "say" then
		word = ""
	end
end

return OwnerPanel
