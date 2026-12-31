--!strict
-- What's on: this season, with the pet you can only win while it lasts, how long is left and what
-- winning earns; and the whole year, so nobody has to guess what's coming or when it's back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Art = require(ReplicatedStorage.Shared.Art)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Short = require(ReplicatedStorage.Shared.Short)
local Storm = require(ReplicatedStorage.Shared.Storm)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Dress = require(script.Parent.Dress)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)
local Panel = require(script.Parent.Panel)

local Calendar = {}

-- Set by Controllers/Home: sends a code to be tried.
Calendar.onCode = function(_code: string) end
-- What came of the last one (drawn on the Codes page).
local answer: { ok: boolean, text: string, money: number?, cocoon: string? }? = nil
local typed = ""
local answered = 0
function Calendar.say(e: any)
	answer = { ok = e.ok == true, text = tostring(e.text), money = e.money, cocoon = e.cocoon }
	answered += 1
	if e.ok then
		typed = ""
	end
end
function Calendar.answers(): number
	return answered
end

local function words(parent: Instance, name: string, text: string, size: number, x: number, y: number, wide: number, show: boolean?, colour: Color3?): TextLabel
	local t = Look.text(parent, name, size, show, colour or Look.WHITE)
	t.Text = text
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(wide, size + 6)
	return t
end

local function card(parent: Instance, name: string, x: number, y: number, w: number, h: number, edge: Color3, thick: number?): Frame
	local f = Look.box(parent, name, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), Look.WHITE)
	Look.round(f, 14)
	Look.edge(f, edge, thick or 2.5)
	return f
end

local function pet(parent: Instance, id: string, finish: string?): GuiObject
	local drawn = if finish then nil else Art.put(parent, "Pet", "pet " .. id)
	if drawn then
		return drawn
	end
	return Pet.frame(Look.model(parent, "Pet", function(world)
		Pet.build(id, CFrame.new(), world, finish)
	end, Vector3.new(-2.6, 2.7, -9.4), Vector3.new(0, 1.85, 0), 27))
end

local function style(parent: Instance, s: Seasons.Season, wide: number, high: number)
	if Art.has("style Glow") then
		Dress.tile(parent, s.style, wide, high)
		return
	end
	local trail = s.kind == "trail"
	Look.model(parent, "Style", function(world)
		Style.build(s.style, world)
	end, if trail then Vector3.new(-5, 8.4, -9) else Vector3.new(0, 0.8, -11), if trail then Vector3.new(0.1, 0.5, 0.9) else Vector3.new(0, 0.3, 0), 28)
end

-- "in 6 days (Jan 1)"
function Calendar.ends(running: Seasons.Now, now: number): string
	if running.to == 0 then
		return "Special event"
	end
	return Seasons.left(running.to - now) .. " left"
end

local function often(chance: number): string
	return if chance >= 1 then "every round" elseif chance >= 0.6 then "2 of 3 rounds" else "1 of 3 rounds"
end

local function current(w: Panel.Window, save: any, now: number)
	local running, chance, day = Seasons.running(now)
	local s = running.season
	local r = save.seasons[running.key] or { won = 0, got = 0 }
	local left = math.floor(w.wide * (if w.small then 0.3 else 0.36))

	-- The pet.
	local hero = card(w.body, "Hero", 0, 0, left, w.high, s.colour, 3)
	Look.shade(hero, Palette.shade(s.colour, -0.3), Palette.shade(s.colour, -0.8))
	pet(Look.box(hero, "Art", UDim2.new(1, 0, 1, if w.small then -50 else -84), UDim2.fromOffset(0, if w.small then 6 else 14)), s.pet)
	local name = Look.text(hero, "Name", if w.small then 18 else 27, true, Look.WHITE)
	name.Text = Pets.title(s.pet)
	name.AnchorPoint = Vector2.new(0, 1)
	name.Position = UDim2.new(0, 0, 1, if w.small then -24 else -40)
	Look.outline(name, 3)
	local only = Look.text(hero, "Only", if w.small then 13 else 17, true, Look.bright(s.glow))
	only.Text = if save.found[s.pet] then "Yours!" elseif w.small then "Only in this season" else "Only in " .. s.name
	only.AnchorPoint = Vector2.new(0, 1)
	only.Position = UDim2.new(0, 0, 1, if w.small then -7 else -14)
	Look.outline(only, 2)

	-- What's on, and for how long.
	local x = left + (if w.small then 13 else 20)
	local wide = w.wide - x
	words(w.body, "Title", s.name, if w.small then 24 else 36, x, if w.small then -4 else -2, wide - (if w.small then 104 else 150), true)
	words(w.body, "Line", s.line, if w.small then 13 else 18, x, if w.small then 24 else 40, wide, false, Look.LILAC)
	local pill = Look.box(w.body, "Left", UDim2.fromOffset(if w.small then 96 else 138, if w.small then 24 else 34), UDim2.new(1, 0, 0, 0), Palette.shade(s.colour, -0.25))
	pill.AnchorPoint = Vector2.new(1, 0)
	Look.round(pill, -1)
	local p = Look.text(pill, "Text", if w.small then 13 else 18, true, Look.WHITE)
	p.Text = Calendar.ends(running, now)
	p.Size = UDim2.fromScale(1, 1)

	-- Where the cocoon is.
	local y = if w.small then 48 else 76
	local high = if w.small then 58 else 100
	local f = card(w.body, "Drop", x, y, wide, high, s.colour)
	Look.deep(f, s.colour)
	Hud.eggIcon(Look.box(f, "Egg", UDim2.fromOffset(high, high - 8), UDim2.fromOffset(4, 4)), s.cocoon)
	words(f, "Name", s.cocoon .. " cocoon", if w.small then 17 else 25, high + 12, if w.small then 7 else 14, wide - high - 20, true)
	local often_ = words(f, "Often", string.format("Turns up in %s%s", often(chance), if chance < 0.6 then ", twice as often at weekends" elseif day then " today: it's " .. s.dayName .. "!" else " right now"), if w.small then 13 else 18, high + 12, if w.small then 30 else 44, wide - high - 20, false, Look.LILAC)
	if not w.small then
		-- (Room for two rows.)
		often_.Size = UDim2.fromOffset(wide - high - 20, 48)
		often_.TextWrapped = true
		often_.TextTruncate = Enum.TextTruncate.None
		often_.TextYAlignment = Enum.TextYAlignment.Top
	end

	-- What winning earns.
	local top = y + high + (if w.small then 8 else 14)
	words(w.body, "Won", string.format("Cocoons won this season: %d", r.won), if w.small then 15 else 21, x, top, wide, true)
	-- (And what else is worth being here for, in the corner.)
	local ends, next_ = Storm.ends(now), Storm.next(now)
	local soon = words(w.body, "Storm", Config.Storm.name .. (if ends then ": on now!" else string.format(": in %d min", math.max(1, math.ceil((next_ - now) / 60)))), if w.small then 13 else 17, x, top + (if w.small then 1 else 2), wide, true, Palette.Sky)
	soon.TextXAlignment = Enum.TextXAlignment.Right
	local goals = Config.Season.goals
	local gy = top + (if w.small then 24 else 34)
	local gh = w.high - gy
	local gap = if w.small then 8 else 12
	local gw = (wide - gap * 2) / 3
	for k, goal in goals do
		local got = r.got >= k
		local g = card(w.body, "Goal" .. k, x + (k - 1) * (gw + gap), gy, gw, gh, if got then Palette.Lime else s.colour, if got then 3.5 else 2.5)
		if k == 3 then
			Look.shade(g, Palette.shade(Palette.Gold, -0.25), Palette.shade(Palette.Gold, -0.72))
		else
			Look.deep(g, s.colour)
		end
		local art = Look.box(g, "Art", UDim2.new(1, -8, 1, if w.small then -44 else -70), UDim2.fromOffset(4, 4))
		if k == 1 then
			Hud.eggIcon(art, s.cocoon)
		elseif k == 2 then
			style(art, s, gw - 8, gh - (if w.small then 44 else 70))
		else
			pet(art, s.pet, "Gold")
		end
		local what = Look.text(g, "What", if w.small then 13 else 18, true, Look.WHITE)
		what.Text = if k == 1 then "Cocoon" elseif k == 2 then s.style .. " " .. s.kind else "Golden pet"
		what.Position = UDim2.new(0, 0, 1, if w.small then -42 else -66)
		what.Size = UDim2.new(1, 0, 0, if w.small then 18 else 24)
		Look.outline(what, 2.5)
		local bar = Look.box(g, "Bar", UDim2.new(1, -16, 0, if w.small then 16 else 24), UDim2.new(0, 8, 1, if w.small then -21 else -34), Look.INK, 0.25)
		Look.round(bar, -1)
		local fill = Look.box(bar, "Fill", UDim2.fromScale(math.clamp(r.won / goal, 0.04, 1), 1), nil, if got then Palette.Lime else Palette.Yellow)
		Look.round(fill, -1)
		local t = Look.text(bar, "Text", if w.small then 13 else 17, true, Look.WHITE)
		t.Text = if got then "Yours!" else string.format("%d / %d wins", math.min(r.won, goal), goal)
		t.Size = UDim2.fromScale(1, 1)
		t.ZIndex = 3
		Look.outline(t, 2)
	end
end

local function year(w: Panel.Window, save: any, now: number)
	local running = Seasons.running(now)
	local real = Seasons.at(now)
	local cols = if w.small then 7 else 5
	local rows = math.ceil(#Seasons.list / cols)
	local gap = if w.small then 6 else 10
	local cw, ch = (w.wide - gap * (cols - 1)) / cols, (w.high - gap * (rows - 1)) / rows
	-- (In the order they come, starting with the one that's on.)
	local first = table.find(Seasons.list, real.season) or 1
	for n = 0, #Seasons.list - 1 do
		local s = Seasons.list[(first - 1 + n) % #Seasons.list + 1]
		local from, to = Seasons.when(s.id, now)
		local on = s.id == running.season.id
		local f = card(w.body, s.id, (n % cols) * (cw + gap), (n // cols) * (ch + gap), cw, ch, if on then Palette.Yellow else s.colour, if on then 4 else 2)
		Look.shade(f, Palette.shade(s.colour, -0.25), Palette.shade(s.colour, -0.72))
		local art = math.min(ch - (if w.small then 46 else 62), cw * 0.52)
		pet(Look.box(f, "Pet", UDim2.fromOffset(art * 1.1, art), UDim2.new(0.5, -art * 0.95, 0, 4)), s.pet)
		Hud.eggIcon(Look.box(f, "Egg", UDim2.fromOffset(art * 0.8, art * 0.8), UDim2.new(0.5, art * 0.1, 0, 2 + art * 0.2)), s.cocoon)
		local t = Look.text(f, "Name", if w.small then 13 else 18, true, Look.WHITE)
		t.Text = s.name
		t.Position = UDim2.new(0, 0, 1, if w.small then -44 else -60)
		t.Size = UDim2.new(1, 0, 0, if w.small then 16 else 24)
		Look.outline(t, 2)
		local d = Look.text(f, "When", if w.small then 13 else 15, true, Look.bright(s.glow))
		d.Text = Seasons.short(from) .. " to " .. Seasons.short(to - 86400)
		d.Position = UDim2.new(0, 0, 1, if w.small then -30 else -38)
		d.Size = UDim2.new(1, 0, 0, if w.small then 14 else 18)
		local b = Look.text(f, "Now", if w.small then 13 else 14, true, if on then Palette.Yellow elseif save.found[s.pet] then Palette.shade(Palette.Lime, 0.55) else Look.SOFT)
		b.Text = if on then "On now!" elseif save.found[s.pet] then "You have its pet" else (if n == 1 then "Next: in " .. Seasons.left(from - now) else "")
		b.Position = UDim2.new(0, 0, 1, if w.small then -17 else -23)
		b.Size = UDim2.new(1, 0, 0, if w.small then 14 else 18)
	end
end

-- Somewhere to type a code. (A window of its own: the gold button on the left opens it.)
function Calendar.codes(w: Panel.Window)
	local high = if w.small then 46 else 64
	local wide = math.min(w.wide, if w.small then 520 else 620)
	local x = (w.wide - wide) / 2
	local y = if w.small then 34 else 74
	local title = Look.text(w.body, "Title", if w.small then 20 else 30, true)
	title.Text = "Got a code?"
	title.Position = UDim2.fromOffset(0, y - (if w.small then 34 else 54))
	local key = if w.small then 120 else 160
	local plate = card(w.body, "Plate", x, y, wide - key - 12, high, Palette.Blue, 3)
	local box = Instance.new("TextBox")
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.Size = UDim2.new(1, -28, 1, 0)
	box.Position = UDim2.fromOffset(14, 0)
	box.FontFace = Look.font(true)
	box.TextSize = if w.small then 20 else 28
	box.TextColor3 = Look.INK
	box.PlaceholderText = "Type it here"
	box.PlaceholderColor3 = Color3.fromRGB(150, 156, 178)
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.Text = typed
	box.Parent = plate
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > 24 then
			box.Text = string.sub(box.Text, 1, 24)
		end
		typed = box.Text
	end)
	local function send()
		if string.find(typed, "%w") then
			Calendar.onCode(typed)
		else
			Calendar.say({ ok = false, text = "Type a code in the box first!" })
		end
	end
	box.FocusLost:Connect(function(enter: boolean)
		if enter then
			send()
		end
	end)
	local go = Look.button(w.body, "Redeem", UDim2.fromOffset(key, high), Palette.Lime, "Use it", if w.small then 18 else 26, send)
	go.Position = UDim2.fromOffset(x + wide - key, y)

	-- What came of it.
	local top = y + high + (if w.small then 13 else 24)
	local a = answer
	if a then
		local f = card(w.body, "Answer", x, top, wide, if w.small then 84 else 150, if a.ok then Palette.Lime else Look.BAD, 3)
		Look.deep(f, if a.ok then Palette.Lime else Look.BAD)
		local art = if w.small then 80 else 140
		if a.cocoon then
			Hud.eggIcon(Look.box(f, "Egg", UDim2.fromOffset(art, art), UDim2.fromOffset(6, 2)), a.cocoon)
		elseif a.money then
			Hud.icon(Look.box(f, "Coin", UDim2.fromOffset(art * 0.8, art * 0.8), UDim2.fromOffset(12, art * 0.1)), "Coin")
		end
		local pays = a.cocoon ~= nil or a.money ~= nil
		local tx = if pays then art + 14 else 20
		words(f, "Text", a.text, if w.small then 19 else 28, tx, if pays then (if w.small then 16 else 38) else (if w.small then 28 else 56), wide - tx - 10, true)
		if pays then
			local got = if a.cocoon and a.money then a.cocoon .. " cocoon and " .. Short.money(a.money) elseif a.cocoon then "A" .. (if string.find(a.cocoon, "^[AEIOU]") then "n " else " ") .. a.cocoon .. " cocoon. It's at home." else Short.money(a.money or 0) .. " for you."
			words(f, "Got", got, if w.small then 14 else 20, tx, if w.small then 44 else 78, wide - tx - 10, false, Look.LILAC)
		end
	end
	local foot = Look.text(w.body, "Foot", if w.small then 13 else 18, false, Look.LILAC)
	foot.Text = "Each code works once. There's a new one every season."
	foot.AnchorPoint = Vector2.new(0, 1)
	foot.Position = UDim2.new(0, 0, 1, -2)
end

function Calendar.draw(w: Panel.Window, tab: string, save: any, now: number)
	if tab == "Year" then
		year(w, save, now)
	else
		current(w, save, now)
	end
end

return Calendar
