-- The screens at home, on a computer, a phone and a tablet: money, cocoons, menus, a cocoon opening,
-- the elevator doors. lune run tests/home.luau [folder] also writes each screen for drawing.
local Load = require("./load")
local process = require("@lune/process")
local Draw = require("./draw")
Load.services.UserInputService = { TouchEnabled = false, MouseEnabled = true, InputBegan = Load.signal(), InputEnded = Load.signal(), InputChanged = Load.signal(), IsKeyDown = function() return false end }
local check = Load.check
-- (The real product numbers are tried in server; here things go on sale one by one.)
for _, item in Load.module("src/shared/Products").list do
	item.product = 0
end
local First = Load.module("src/shared/First")
local Look = Load.module("src/client/UI/Look")
Load.module("src/client/UI/Dress").me = 7
local Instance, CFrame = Load.Instance, Load.CFrame
local Vector2 = Load.roblox.Vector2
local HomeHud = Load.module("src/client/UI/HomeHud")
local Hud = Load.module("src/client/UI/Hud")
local Menus = Load.module("src/client/UI/Menus")
local Buy = Load.module("src/client/UI/Buy")
local Panel = Load.module("src/client/UI/Panel")
local Toasts = Load.module("src/client/UI/Toasts")
local Herald = Load.module("src/client/UI/Herald")
local Doors = Load.module("src/client/UI/Doors")
local Caper = Load.module("src/client/UI/Caper")
local Billing = Load.module("src/client/UI/Billing")
local Reveal = Load.module("src/client/Controllers/Reveal")
local Economy = Load.module("src/shared/Economy")
local Pets = Load.module("src/shared/Pets")
local Count = Load.module("src/shared/Short").count
-- (The odds there really are, as they're written.)
local function rare(kind)
	return Count(Pets.cocoonIn(kind))
end
local function ever(id, finish)
	return "1 in " .. Count(Pets.oneIn(id, finish))
end
local Plot = Load.module("src/shared/Plot")
local dir = process.args[1]
-- lune run tests/home.luau <folder> sheets: drawn as it'll be once every sheet is uploaded.
if process.args[2] == "sheets" then
	local k = 0
	for _, sheet in Load.module("src/shared/Art").sheets do
		k += 1
		sheet.id = ({ Icons = 1, Gear = 2, Season = 4, Style = 5, Pets1 = 7, Pets2 = 8, More = 9 })[_]
	end
end

local asked = {}
Menus.ask = function(what, about)
	table.insert(asked, { what, about })
end

Load.clock = 1798171200 + 9 * 3600 -- (the 25th of December 2026)
local pets, found = {}, {}
for n, pet in Pets.list do
	if pet.id ~= "peacock" and (n % 2 == 1 or n < 5) then
		table.insert(pets, { uid = n, id = pet.id, level = n % 3 + 1, finish = if n == 3 or n == 13 then "Gold" elseif n == 9 then "Starlit" else nil, size = if n == 4 then "Big" elseif n == 2 then "Colossal" elseif n == 9 then "Titanic" else nil })
		found[pet.id] = 1
	end
end
local save = {
	money = 12450, earned = 40000, pad = 0, pets = pets, hatching = {}, queue = {}, spaces = 7, buddy = 0,
	levels = { speed = 2, strength = 1, power = 0, grip = 3 }, weapons = { Bat = true, Glove = true }, weapon = "Glove",
	tries = {}, trying = "", triedAt = 0, found = found, shine = { Gold = { [pets[2].id] = true }, Starlit = {} }, mastery = { Bat = 460, Glove = 1700 }, more = { n = 0, did = 0, done = 0, swap = 0 }, seasons = { winter2026 = { won = 9, got = 1, day = true, told = true } }, abilities = { Dash = true, Shield = true, Repel = true }, slots = { "Shield", "Dash", "", "" }, stars = 1, goals = { day = 20812, did = { Play = 2, Grab = 4, Open = 2, Hits = 25, Outs = 1, Hold = 41, Win = 1, Best = 1 }, paid = { Open = true, Hits = true }, gift = false }, presents = { day = 20811, got = 3 }, walk = { day = 0, steps = 0 }, styles = { Mist = true, Skyline = true, Motes = true }, trail = "Skyline", aura = "", wings = "", crown = "", vespera = { paid = 0, dust = 0, wins = 0, best = 0, day = 0, extra = 0 }, won = 9, opened = 9, rides = 12, step = 0, extra = 2, rush = 0, luck = {}, biggest = { [pets[1].id] = "Big", [pets[2].id] = "Colossal", [pets[5].id] = "Titanic" }, auto = false, orin = {}, settings = { music = 0.6, sounds = 1, calm = false, tips = true },
}

for _, device in Draw.devices do
	local name, w, h, touch = device[1], device[2], device[3], device[4]
	local k, room = Look.fit(Vector2.new(w, h), touch)
	Look.scale = k
	local gui = Instance.new("PlayerGui")
	local size = room
	HomeHud.mount(gui, touch, size)
	Panel.mount(gui, size)
	Toasts.mount(gui, size)
	Reveal.mount(gui, size)
	Herald.mount(gui, size)
	Doors.mount(gui)
	-- (Each screen as it's drawn: nothing to press smaller than a thumb, no words too small to read.)
	local thin, tiny, cut = nil, nil, nil
	local function sweep(shot)
		if string.sub(shot, 1, 5) == "owner" then
			return -- (packed tighter: nobody but the owner ever sees it)
		end
		local shy = Draw.words(gui, Look)
		cut = cut or shy and shot .. ": " .. shy
		for _, d in gui:GetDescendants() do
			if d:IsA("TextButton") and touch and d.Visible and d.Size.Y.Scale == 0 and (d.Size.Y.Offset < 44 or (d.Size.X.Scale == 0 and d.Size.X.Offset < 44)) then
				thin = thin or shot .. ": " .. d:GetFullName() .. " " .. tostring(d.Size)
			elseif d:IsA("TextLabel") and d.TextSize < 12 and d.TextSize > 3 and #d.Text > 0 then
				tiny = tiny or shot .. ": " .. d:GetFullName() .. " " .. d.TextSize
			end
		end
	end
	local function draw(shot)
		if shot then
			sweep(shot)
		end
		if dir and shot then
			Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
		end
	end
	local home = Draw.on(gui, "Home")
	local function view(over)
		local v = {
			money = 12450, income = 38, fare = 0, waiting = 0, canSkip = false, alert = false,
			friends = 2, boost = 1.3, goals = { done = 1, of = 3 }, owner = true, shop = true, event = { name = "Vespera", line = "Group gathering!" },
			season = { name = "Winter Lights", line = "6 days left", cocoon = "Frostlight", colour = Load.roblox.Color3.fromRGB(46, 116, 104) },
			nests = { { rarity = "Rare", left = 0 }, { rarity = "Common", left = 34 }, { rarity = "Epic", left = 512 } },
		}
		for k, x in over do
			v[k] = x or nil
		end
		for _ = 1, 60 do
			HomeHud.update(v, 1 / 30)
		end
	end
	-- Somebody new. (The raccoon still has their cocoon: there's nothing on the screen that says PLAY yet.)
	local function newbie(over)
		local v = { nests = { { rarity = "Common", left = 7 } }, money = 0, income = 0, fare = 0, stars = 0, simple = true, locked = true, season = false, friends = false, event = false, goals = false, shop = false, owner = false }
		-- (Their first cocoon's open by the second of the five things: there's something to press Pets for.)
		v.has = function(which)
			return First.shows({ step = math.max(over.stars or 2, 2), rides = 0, orin = {} }, which)
		end
		for k_, x in over do
			v[k_] = x
		end
		return v
	end
	local function ringed(button)
		local r = button and button:FindFirstChild("CueRing")
		return r ~= nil and r.Visible
	end
	-- (The same, straight to the screen.)
	local function frame(v)
		local own = { waiting = 0, alert = false, canSkip = false }
		for k_, x in v do
			own[k_] = if table.find({ "season", "friends", "event", "goals", "goal" }, k_) and x == false then nil else x
		end
		HomeHud.update(own, 1 / 30)
	end
	local function untouched(which) -- (the very first second: not one thing done yet)
		return First.shows({ step = First.OPEN, rides = 0, orin = {} }, which)
	end
	view(newbie({ has = untouched, goal = "Catch him! He's got your cocoon!", prompt = { title = "Common cocoon", note = "0:07", ready = false } }))
	check(name .. ": somebody new has one thing to do, and it isn't PLAY: there's no such button", home.Money.Amount.Text == "$0" and not home.Play.Visible and home.Goal.Visible and not home.Goal.Skip.Visible)
	check(name .. ": ...what's waiting at the end of the five stars: the prize", home.Stars.Visible and home.Stars.Prize.Visible)
	check(name .. ": the cocoon beside them says how long", home.Use.Visible and home.Use.Face.Title.Text == "Common cocoon" and home.Use.Face.Price.Text == "0:07")
	-- (Some people come for a code and nothing else.)
	local codes, money_ = home.Menus.Codes, home.Money
	local function under(o)
		return o.Position.Y.Offset + o.Size.Y.Offset
	end
	check(name .. ": Codes is there from the first second, right under the money, and as big as ever", codes.Visible and not home.Menus.Pets.Visible and codes.Position.X.Offset <= 14 and codes.Position.Y.Offset > under(money_) and codes.Position.Y.Offset <= under(money_) + 24 and codes.Size.X.Offset >= 58 and codes.Size.Y.Offset >= 44 and codes:FindFirstChild("New") == nil)
	check(name .. ": ...and keeps quiet: it isn't what they're here to look at", codes:FindFirstChild("Ticket", true).Rotation == -12)
	draw("first")
	view(newbie({ has = untouched, goal = "Press PLAY and win a cocoon!", stars = 1, locked = false, press = "Play" }))
	check(name .. ": they've got it back: there's PLAY, with a ring round it, it's free, and next to nothing else", home.Play.Visible and home.Play.Face.Fare.Text == "Free ride" and ringed(home.Play) and home.Play.CueArrow.Visible and not home.Menus.Weapons.Visible)
	draw("play")
	do
		-- (The rest turn up: it slides along to the end of them, and at every stage nothing's on top of anything.)
		local on, slid = nil, false
		for _, s in { { step = First.OPEN, rides = 0 }, { step = First.PAD, rides = 0 }, { step = 0, rides = 1 }, { step = 0, rides = 2 }, { step = 0, rides = 3 } } do
			s.orin = {}
			for _, away in { false, true } do
				local v = newbie({ goal = "Press PLAY and win a cocoon!", locked = false, away = away, phone = First.shows(s, "Phone"), shop = true, simple = false, has = function(which)
					return First.shows(s, which)
				end })
				local before = codes.Position
				frame(v)
				frame(v)
				local after = codes.Position
				for _ = 1, 90 do
					frame(v)
				end
				slid = slid or (after ~= before and after ~= codes.Position)
				local list = {}
				for _, b in home.Menus:GetChildren() do
					if b.Visible and b.AnchorPoint.X == 0 then
						table.insert(list, b)
					end
				end
				for n, a in list do
					for m = n + 1, #list do
						local b = list[m]
						if a.Position.X.Offset < b.Position.X.Offset + b.Size.X.Offset and b.Position.X.Offset < a.Position.X.Offset + a.Size.X.Offset and a.Position.Y.Offset < under(b) and b.Position.Y.Offset < under(a) then
							on = on or a.Name .. " and " .. b.Name .. " at step " .. s.step .. ", " .. s.rides .. " battles"
						end
					end
				end
				if not codes.Visible then
					on = on or "no Codes at step " .. s.step
				end
			end
		end
		check(name .. ": ...as the rest turn up it slides along after them, and none's on top of another", on == nil and slid, on)
	end
	-- (The line at the top: the same glowing box as the tips in a battle.)
	do
		local Glow, Effects = Load.module("src/client/UI/Glow"), Load.module("src/client/Fx/Effects")
		local g = home.Goal
		local function watch(text, simple)
			local least, most, big, beats = 1, 0, 0, 0
			for _ = 1, 160 do
				frame(newbie({ goal = text, canGo = true, simple = simple, locked = false }))
				local lit = 1 - g.Glow.UIStroke.Transparency
				least, most = math.min(least, lit), math.max(most, lit)
				big = math.max(big, g:FindFirstChildOfClass("UIScale").Scale)
				beats = math.max(beats, g.GoTag:FindFirstChildOfClass("UIScale").Scale)
			end
			return most - least, big, beats
		end
		local swing, big, beats = watch("Open your Rare cocoon!", true)
		check(name .. ": what's next is in a glowing box that comes and goes, and it jumps when it's something new", g.Glow.Visible and g.BackgroundColor3 == Glow.YELLOW and swing > 0.3 and big > 1.02 and beats > 1.05, swing .. " " .. big .. " " .. beats)
		swing = watch("Train speed!", false)
		check(name .. ": ...for whoever's past all that it's light on dark, in the same box", g.Glow.Visible and g.BackgroundColor3 == Look.INK and swing > 0.3, swing)
		Effects.calm = true
		swing, big, beats = watch("Train strength!", true)
		check(name .. ": ...and with the calm setting it's a steady light, and nothing jumps or beats", g.Glow.Visible and swing < 1e-6 and big == 1 and beats == 1, swing .. " " .. big .. " " .. beats)
		Effects.calm = false
	end
	view(newbie({ money = 60, income = 1, goal = "Your pet makes money. Step on the pad!", stars = 2 }))
	check(name .. ": ...and only the menus that are any use yet", home.Menus.Pets.Visible and home.Menus.Guide.Visible and home.Menus.Settings.Visible and not home.Menus:FindFirstChild("Style").Visible and not home.Menus.Goals.Visible and not home.Menus.Weapons.Visible)
	draw("stars-2")
	check(name .. ": the first minutes: five stars over the line, two of them lit", home.Stars.Star2.Lit.Visible and not home.Stars.Star3.Lit.Visible and home.Stars.Star3.Hole.Visible and home.Stars.Size.Y.Offset + home.Stars.Position.Y.Offset <= home.Goal.Position.Y.Offset + 1)
	local rang = false
	HomeHud.star(Load.roblox.Vector2.new(w / 2, h / 2), 3, function()
		rang = true
	end)
	local three = newbie({ nests = { { rarity = "Common", left = 7 }, { rarity = "Rare", left = 70 }, { rarity = "Common", left = 9 } }, waiting = 0, alert = false, money = 60, income = 1, goal = "Get stronger! Use the punching bag!", stars = 3, press = "Use", prompt = { title = "Train power", price = 37, ready = true } })
	for _ = 1, 9 do
		frame(three)
	end
	draw("stars-fly")
	check(name .. ": ...a third on its way isn't lit until it's there", not rang and not home.Stars.Star3.Lit.Visible and home:FindFirstChild("FlyingStar") ~= nil and (home.Nests:FindFirstChild("Egg3") == nil or not home.Nests.Egg3.Visible))
	check(name .. ": the button to press has a ring round it, and an arrow", ringed(home.Use) and home.Use.CueArrow.Visible)
	for _ = 1, 30 do
		frame(three)
	end
	check(name .. ": ...and then it is", rang and home.Stars.Star3.Lit.Visible and home:FindFirstChild("FlyingStar") == nil)
	check(name .. ": ...nowhere to be taken for it yet", not home.Goal.Go.Visible and not home.Goal.GoTag.Visible)
	-- The raccoon's back: the fight's own screen, and of this one only the stars and the money.
	do
		Hud.mount(gui, touch, size)
		local function fight(shot, over, guide)
			local g = { phase = "Fight", left = 999, playing = true, cocoons = {}, weapon = "Bat", health = 100, boosting = false, hunted = 0, huntedSide = 0, practice = true, guide = guide, cooldowns = { Hit = { left = 0, of = 0.5 }, Shove = { left = 0, of = 2.6 } } }
			for k_, x in over do
				g[k_] = x
			end
			for _ = 1, 40 do
				frame(newbie({ money = 60, income = 1, stars = 4, locked = true, fight = true }))
				Hud.update(g, 1 / 30)
			end
			draw(shot)
		end
		local screen = Draw.on(gui, "Fight")
		local hit = if touch then "Tap Swing to hit him!" else "Click to hit him!"
		fight("fight-hit", {}, { text = hit, hot = true, button = "Hit" })
		local button = screen:FindFirstChild("Hit", true)
		check(name .. ": the raccoon's back: what to do is on the screen, and the button that does it is ringed", string.find(Draw.said(screen), hit, 1, true) ~= nil and button.Visible and ringed(button) and not home.Menus.Pets.Visible and not home.Play.Visible)
		fight("fight-grab", { near = "Rare" }, { text = if touch then "Tap Grab!" else "Press E to grab it!", hot = true, button = "Grab" })
		check(name .. ": ...then the other one", not ringed(button) and ringed(screen:FindFirstChild("Grab", true)))
		fight("fight-hold", { left = 3.4, holding = { rarity = "Rare", grip = 71, settled = 0 }, hunted = 0.5, huntedSide = 1 }, { text = "Hold on till zero!", hot = false })
		check(name .. ": ...and then what's left on the clock", string.find(Draw.said(screen), "Hold on till zero!", 1, true) ~= nil)
		Hud.unmount()
	end
	-- And the last one: PLAY.
	HomeHud.star(Load.roblox.Vector2.new(w / 2, h / 2), 5)
	view(newbie({ money = 60, income = 1, stars = 5, locked = false, goal = false }))
	check(name .. ": five stars, all lit", home.Stars.Star5.Lit.Visible)
	view(newbie({ money = 60, income = 1, stars = 5, locked = false, goal = "Press PLAY to win another cocoon!", press = "Play" }))
	check(name .. ": ...and there's PLAY, with a ring round it, and it's free", home.Play.Visible and home.Play.Face.Fare.Text == "Free ride" and ringed(home.Play) and home.Play.CueArrow.Visible)
	draw("open")
	view({ goal = "Slap Hand: $450 / $2.5K", ready = { n = 3, of = 8, left = 44.2 } })
	check(name .. ": three up there waiting: how many, and how long there is to join them", home.Ready.Visible and home.Ready.Who.Text == "3 of 8 ready" and home.Ready.When.Text == "Starts in 0:45")
	draw("ready")
	view({ goal = "Get Hitting power level 1!", canGo = true, ready = { n = 2, of = 8, left = 60, on = true } })
	check(name .. ": something to do: said whole, with a GO beside it, all of it on the line", home.Goal.Go.Visible and home.Goal.GoTag.Visible and Look.wide(home.Goal.Text.Text, home.Goal.Text.TextSize, true) <= home.Goal.Text.Size.X.Offset and home.Goal.Text.Position.X.Offset + home.Goal.Text.Size.X.Offset + home.Goal.GoTag.Size.X.Offset + 4 <= home.Goal.Size.X.Offset and home.Goal.Text.TextSize >= 16)
	draw("go")
	check(name .. ": ...or fighting, with room for more", home.Ready.Who.Text == "2 fighting" and home.Ready.When.Text == "Jump in now!")
	view({ prompt = { title = "Train speed", price = 150, ready = true }, alert = true })
	check(name .. ": nobody up there: nothing said", not home.Ready.Visible)
	check(name .. ": money, income, cocoons and their time", home.Money.Amount.Text == "$12.4K" and home.Money.Income.Text == "+$38 a second" and home.Nests.Egg1.Time.Text == "Open!" and home.Nests.Egg3.Time.Text == "8:32")
	check(name .. ": ...what a machine costs, and no line when there's nothing to say", home.Use.Face.Price.Text == "$150" and not home.Goal.Visible and home.Menus.Pets.Dot.Visible)
	do
		-- (All ten nests full: as many as there's room for, and a number for the rest.)
		local full, shown = {}, 0
		for n = 1, 10 do
			full[n] = { rarity = "Rare", left = n * 40 }
		end
		view({ nests = full })
		draw("ten")
		for n = 1, 10 do
			local f = home.Nests:FindFirstChild("Egg" .. n)
			shown += if f and f.Visible then 1 else 0
		end
		check(name .. ": ten cocoons: a few, and how many more", home.Nests.More.Visible and home.Nests.More.Text == "+" .. 10 - shown and shown >= 3, shown .. " " .. home.Nests.More.Text)
		view({ prompt = { title = "Train speed", price = 150, ready = true }, alert = true })
	end
	check(name .. ": at home there's no button to go home, and nothing to pay for by a machine", not home.Menus.Base.Visible and not home.Rush.Visible)
	view({ away = true, phone = true, prompt = { title = "Epic cocoon", note = "8:32", ready = false, rush = "59" } })
	Buy.step(1.3)
	draw("wait")
	local pressed_ = {}
	HomeHud.onButton = function(what)
		table.insert(pressed_, what)
	end
	Load.signalOf(home.Menus.Base, "Activated"):Fire()
	Load.signalOf(home.Rush, "Activated"):Fire()
	Load.signalOf(home.Goal.Go, "Activated"):Fire()
	check(name .. ": away from it there is, and by a cocoon with a wait, a way to end it at Roblox's price", home.Menus.Base.Visible and home.Rush.Face.Title.Text == "Hatch Now" and home.Rush.Face.Plate.Price.Text == "59" and home.Rush.Face.Plate:FindFirstChild("Robux") ~= nil and pressed_[1] == "Base" and pressed_[2] == "Rush" and pressed_[3] == "Go")
	view({ away = true, phone = true, prompt = { title = "Epic cocoon", note = "8:32", ready = false, rush = "Use it", own = true } })
	draw("waitown")
	check(name .. ": ...and with one of their own to use, no price on it", home.Rush.Visible and home.Rush.Face.Plate.Price.Text == "Use it" and home.Rush.Face.Plate:FindFirstChild("Robux") == nil)
	check(name .. ": ...clear of what they're standing by, and big enough for a thumb", home.Rush.Position.Y.Offset <= home.Use.Position.Y.Offset - home.Use.Size.Y.Offset - 5 and home.Rush.Size.Y.Offset >= 44)
	view({ prompt = { title = "Train speed", price = 150, ready = true }, alert = true, away = true, phone = true })
	Load.signalOf(home.Menus.Codes, "Activated"):Fire()
	check(name .. ": codes have a button of their own, on the left with the rest", home.Menus.Codes.Visible and pressed_[#pressed_] == "Codes" and home.Menus.Codes.Position.X.Offset < 260 and home.Menus.Codes.Size.X.Offset >= 58)
	Toasts.show("Speed is now level 3!", Load.module("src/shared/Palette").Lime)
	for _ = 1, 12 do
		Toasts.step(1 / 30)
	end
	draw("home")
	check(name .. ": buttons big enough for a thumb", not touch or home.Menus.Pets.Size.X.Offset >= 44 and home.Play.Size.Y.Offset >= 60 and home.Use.Size.Y.Offset >= 44)
	for _ = 1, 120 do
		Toasts.step(1 / 30)
	end
	check(name .. ": notices go away again", Draw.on(gui, "Toasts"):FindFirstChild("Toast") == nil)

	-- The big notice.
	local Palette = Load.module("src/shared/Palette")
	view({ party = { name = Load.module("src/shared/Config").Storm.name, line = "9:41 left", colour = Palette.Blue, cocoon = "Legendary" } })
	draw("storm")
	check(name .. ": a Cocoon Storm takes the season's place, with how long is left", home.Season.Face:FindFirstChild("Name").Text == "Cocoon Storm" and home.Season.Face.Line.Text == "9:41 left")
	-- The owner's shows: what Orin says, every name there is slammed on, and the way out.
	do
		gui.Home.Enabled = false
		Billing.mount(gui, size)
		Billing.edges(true)
		local function wait_(seconds)
			for _ = 1, seconds * 60 do
				Billing.step(1 / 60)
			end
		end
		Billing.say("What goes up...")
		wait_(1)
		draw("showSay")
		Billing.say(nil)
		local Shows_, wide = Load.module("src/shared/Config").Shows, nil
		local function off(shot)
			draw(shot)
			local card = gui.Billing:FindFirstChild("Title", true)
			for _, t in { card:FindFirstChild("Name"), card.Tag.Line } do
				local need = Look.wide(t.Text, t.TextSize, true) * card.UIScale.Scale
				if need > size.X - 30 or t.TextSize > 100 or (t.Name == "Line" and need > card.Tag.Size.X.Offset * card.UIScale.Scale - 6) then
					wide = shot .. ": " .. need .. " of " .. size.X .. " at " .. t.TextSize
				end
			end
		end
		for id, about in Shows_.List do
			local first = Shows_.Acts[Load.module("src/shared/Shows").first(id) or "Chaos"]
			Billing.title(about.name, if about.money then about.money .. "x MONEY, " .. about.luck .. "x LUCK, MUTATED PETS" else first.line, about.colour or first.colour)
			wait_(0.9)
			off("show" .. id)
		end
		Billing.edges(false)
		wait_(0.5)
		for id, about in Shows_.Acts do
			Billing.title(string.upper(about.name), about.line, about.colour, true)
			wait_(0.9)
			off("act" .. id)
		end
		check(name .. ": every show's name and line fits across the screen", wide == nil, wide)
		wait_(4)
		check(name .. ": ...and goes again, black edges and all", not Billing.busy() and Draw.on(gui, "Billing").Top.Size.Y.Scale == 0 and not gui.Billing:FindFirstChild("Skip", true).Visible)
		gui.Billing:Destroy()
		gui.Home.Enabled = true
	end
	-- The raccoon's name, over the film of him.
	do
		gui.Home.Enabled = false
		Caper.mount(gui, Vector2.new(w, h))
		Caper.edges(true)
		Caper.name()
		for _ = 1, 20 do
			Caper.step(1 / 60)
		end
		draw("caper")
		local over = gui.Caper
		local card = Draw.on(gui, "Caper").Card
		check(name .. ": the raccoon's name is on the screen whole, between the black edges", card.Visible and card.UIScale.Scale == 1 and card.Position.X.Offset + card.Size.X.Offset <= size.X and card:FindFirstChild("Name").TextSize >= 40, card.Size.X.Offset .. " of " .. size.X)
		Caper.unname()
		Caper.edges(false)
		for _ = 1, 30 do
			Caper.step(1 / 60)
		end
		check(name .. ": ...and all of it goes again", not card.Visible and Draw.on(gui, "Caper").Top.Size.Y.Scale == 0)
		Caper.rush(1)
		for _ = 1, 5 do
			Caper.step(1 / 60)
		end
		draw("rush")
		Caper.clear()
		check(name .. ": ...and nothing's left of it", over.Parent == nil)
		gui.Home.Enabled = true
	end
	view({ trying = true, simple = true, season = false, nests = { { rarity = "Common", left = 0 } } })
	draw("trying")
	view({})
	check(name .. ": ...and gives it back", home.Season.Face:FindFirstChild("Name").Text == "Winter Lights")
	Herald.show({ title = "Golden Eclipse Wolf", line = "SomebodyWithALongName just hatched one! 1 in 13,000", colour = Palette.Rarity.Celestial.main, pet = "eclipse", finish = "Gold" })
	Herald.show({ title = "Frostlight cocoon!", line = "Limited: a pet you can only win in season.", colour = Palette.Rarity.Frostlight.main, cocoon = "Frostlight" })
	Herald.home = true
	Herald.step(1 / 30, true)
	check(name .. ": a notice waits while something else has the screen", Draw.on(gui, "Herald"):FindFirstChild("Notice") == nil and not gui.Herald.Enabled)
	for _ = 1, 14 do
		Herald.step(1 / 30)
	end
	draw("herald")
	local n = Draw.on(gui, "Herald").Notice
	do
		local base, play = home.Menus.Base, home.Play
		local a, as = Look.place(base)
		local b, bs = Look.place(n)
		local p = Look.place(play)
		-- (The pretend screen is always 1280 across: this one's own width instead.)
		local more = size.X - Look.place(n).X * 2 - bs.X + n.Position.X.Offset * 2
		b, p = b + Vector2.new(more / 2, 0), p + Vector2.new(more, 0)
		check(name .. ": a notice covers none of the buttons either side of it", (b.X >= a.X + as.X - 2 or b.Y >= a.Y + as.Y or b.Y + bs.Y <= a.Y) and b.X + bs.X <= p.X + 2, b.X .. " " .. a.X + as.X .. " / " .. b.X + bs.X .. " " .. p.X)
	end
	local usual = n.Size.Y.Offset
	local wide = n.Size.X.Offset - n.Title.Position.X.Offset - 14
	check(name .. ": ...then says who has what, all of it on the card", n.Title.Text == "Golden Eclipse Wolf" and Look.wide(n.Title.Text, n.Title.TextSize, true) <= wide + 1 and Look.wide(n.Line.Text, n.Line.TextSize) <= wide * (n.Line.Size.Y.Offset // n.Line.TextSize) and n.Line.TextSize >= 12, n.Line.TextSize .. " " .. wide)
	for _ = 1, 80 do
		Herald.step(1 / 30)
	end
	draw("herald2")
	check(name .. ": ...one at a time", Draw.on(gui, "Herald").Notice.Title.Text == "Frostlight cocoon!")
	for _ = 1, 140 do
		Herald.step(1 / 30)
	end
	check(name .. ": ...and is gone", Draw.on(gui, "Herald"):FindFirstChild("Notice") == nil)
	-- (What's waiting for them if they come back: Controllers/SeeYou.)
	for k, x in { { title = "+$183K by tomorrow!", line = "Your pets earn while you're away.", colour = Palette.Gold, pet = "eclipse" }, { title = "A present tomorrow!", line = "Come back for a Legendary cocoon.", colour = Palette.Rarity.Legendary.main, cocoon = "Legendary" }, { title = "It hatches while you're away!", line = "Legendary: ready in 5:20:00.", colour = Palette.Rarity.Legendary.main, cocoon = "Legendary" } } do
		Herald.show(x)
		for _ = 1, 14 do
			Herald.step(1 / 30)
		end
		draw("seeyou" .. k)
		local c = Draw.on(gui, "Herald").Notice
		local room = c.Size.X.Offset - c.Title.Position.X.Offset - 14
		check(name .. ": a reminder's all on its card: " .. x.title, Look.wide(c.Title.Text, c.Title.TextSize, true) <= room + 1 and Look.wide(c.Line.Text, c.Line.TextSize) <= room * (c.Line.Size.Y.Offset // c.Line.TextSize) and c.Title.TextSize >= 14, c.Title.TextSize)
		for _ = 1, 240 do
			Herald.step(1 / 30)
		end
	end
	-- (One of the three finest kinds: bigger, and up for longer.)
	Herald.show({ title = "First Light Swan", line = "SomebodyWithALongName just hatched one! 1 in 75,000", colour = Palette.Rarity.Blessed.main, pet = "swan" })
	Herald.show({ title = "A SECRET cocoon!", line = "1 in 730. Follow the light!", colour = Palette.Rarity.Secret.main, cocoon = "Secret" })
	for _ = 1, 14 do
		Herald.step(1 / 30)
	end
	draw("herald-pet")
	local tall = Draw.on(gui, "Herald").Notice.Size.Y.Offset
	for _ = 1, 100 do
		Herald.step(1 / 30)
	end
	draw("herald-secret")
	check(name .. ": a Secret one is told as well, and bigger", Draw.on(gui, "Herald").Notice.Title.Text == "A SECRET cocoon!" and tall > usual, tall .. " " .. usual)
	for _ = 1, 200 do
		Herald.step(1 / 30)
	end

	-- The owner speaks: their own card, all of it on there however long, and heard out.
	for k, x in { { "Tyler", "Hey everyone!" }, { "Tyler", "ADMIN ABUSE starts in five minutes. Get back to your base and put your very best pets out!" }, { "ANameOfTwentyLetters", "MEGA ABUSE IS NOW ON EVERY SERVER! MOLTEN, FROZEN AND COSMIC PETS FOR ABSOLUTELY EVERYONE" } } do
		Herald.show({ title = x[1], line = x[2], colour = Palette.Gold, life = 4.5, first = true, say = { who = 1, name = x[1], text = x[2] } })
		for _ = 1, 20 do
			Herald.step(1 / 30)
		end
		if k == 2 then
			draw("say-early")
		end
		local card = Draw.on(gui, "Herald").Decree
		check(name .. ": what the owner says comes out letter by letter", card.Words.MaxVisibleGraphemes >= 0 and card.Words.MaxVisibleGraphemes < #x[2], card.Words.MaxVisibleGraphemes)
		Herald.show({ title = "Something else", line = "It can wait.", colour = Palette.Blue })
		for _ = 1, 100 do
			Herald.step(1 / 30)
		end
		draw("say" .. k)
		local w, r = card.Words, card.Words.Size
		check(name .. ": ...and it's all there, on the card, before the next notice", w.MaxVisibleGraphemes == -1 and card.Parent ~= nil and Look.tall(w.Text, w.TextSize, true, r.X.Offset) <= r.Y.Offset + 1 and w.Position.Y.Offset + r.Y.Offset <= card.Size.Y.Offset, w.TextSize .. " " .. Look.tall(w.Text, w.TextSize, true, r.X.Offset) .. " " .. r.Y.Offset)
		check(name .. ": ...with their name and what they are clear of the edge", card.Owner.Position.X.Offset + card.Owner.Size.X.Offset <= card.Size.X.Offset - 8 and Look.wide(card.Who.Text, card.Who.TextSize, true) <= card.Who.Size.X.Offset, card.Owner.Position.X.Offset)
		for _ = 1, 260 do
			Herald.step(1 / 30)
		end
	end

	-- Menus.
	Menus.touch = touch
	Menus.set(save)
	local function open(menu, shot)
		Menus.open(menu)
		for _ = 1, 20 do
			Panel.step(1 / 30)
		end
		draw(shot)
	end
	local function body()
		return Draw.on(gui, "Panel").Shade.Window.Body
	end
	local function press(b)
		Load.signalOf(b, "Activated"):Fire()
	end
	open("Pets", "pets")
	local best = Economy.sorted(save.pets)[1]
	check(name .. ": pets, best first, and the best one's card", body():FindFirstChild("Pet1") ~= nil and body().Picked:FindFirstChild("Name").Text == Pets.title(best.id, best.finish))
	Load.signalOf(body().Picked.Walk, "Activated"):Fire()
	check(name .. ": ...and it can walk with you", body().Picked.Walk.Face.Does.Text == "With you" and asked[#asked][1] == "buddy" and asked[#asked][2] == best.uid)
	Menus.tab("Book")
	draw("book")
	local total = 0
	for _, o in Economy.odds("Rare") do
		total += o.chance
	end
	local shelf = body().Shelf
	check(name .. ": the pet book: every kind of cocoon on the island, and how far along each is", shelf:FindFirstChild("Blessed") ~= nil and shelf:FindFirstChild("Frostlight") == nil and shelf.Common.Set.Text == "5 of 5" and shelf.Rare.Set.Text == "3 of 5" and shelf.Secret.Set.Text == "1 of 2" and math.abs(total - 1) < 1e-6)
	check(name .. ": ...all of them together, and what finding a whole kind does", string.find(body().Foot:FindFirstChild("Name").Text, "^%d+ of 37 pets found$") ~= nil and string.find(body().About.Gives.Text, "^Find %a+.*:\n%+5%% money, for good$") ~= nil and math.abs(Economy.setLift(save.found) - 1.05) < 1e-9 and Economy.setLift(nil) == 1)
	press(body().Shelf.Rare)
	draw("book-rare")
	check(name .. ": ...a kind pressed: how rare it is, and the odds of each pet", body().About.Chance.Text == "1 in " .. rare("Rare") .. " cocoons" and body().Pet5.Odds.Text == "9% chance" and body():FindFirstChild("Pet6") == nil)
	do
		-- The common ones, all found: what's next is all of them golden.
		local gold = save.shine.Gold
		save.shine.Gold = { fox = true }
		for _, o in Economy.odds("Common") do
			save.shine.Gold[o.id] = true
		end
		local last = Economy.odds("Common")[4].id
		save.shine.Gold[last] = nil
		save.shine.Starlit = { [last] = true }
		press(body().Shelf.Common)
		draw("book-stamps")
		check(name .. ": ...and which of them they've had golden and starlit, and what the lot is worth", body().About.Gives.Text == "Get all 5 golden (4):\n+5% money, for good" and body().Pet1.Gold.BackgroundTransparency == 0 and body().Pet4.Gold.BackgroundTransparency > 0 and body().Pet4.Starlit.BackgroundTransparency == 0 and string.find(body().Foot.GoldOdds.Text, "^%d+ of 37") ~= nil, body().About.Gives.Text .. " / " .. body().Foot.GoldOdds.Text)
		save.shine.Gold[last] = true
		check(name .. ": ...which it is, once it's done", math.abs(Economy.setLift(save.found, save.shine) - 1.1) < 1e-9)
		save.shine = { Gold = gold, Starlit = {} }
	end
	press(body().Shelf.Epic)
	draw("book-epic")
	local hidden, at = "", 0
	for k, o in Economy.odds("Epic") do
		if not save.found[o.id] then
			hidden, at = o.id, k
		end
	end
	local shape = body()["Pet" .. at]
	check(name .. ": ...what isn't found yet is a dark shape, with its chance and what it earns all the same", shape:FindFirstChild("Name").Text == "???" and string.find(shape.Odds.Text, "^%d+%% chance$") ~= nil and string.find(shape.Income.Text, "^%$") ~= nil)
	press(body().Shelf.Blessed)
	draw("book-blessed")
	check(name .. ": ...and the rarest of all, with its real odds", string.find(body().About.Chance.Text, "^1 in %d%d,000 cocoons$") ~= nil and body().Pet1.Odds.Text == "65% chance", body().About.Chance.Text)
	save.found.lamb, save.found[hidden] = 1, 1
	Menus.set(save)
	open("Pets", "pets-again")
	open("Pets", "pets-again")
	Menus.tab("Book")
	draw("book-new")
	check(name .. ": ...what's come since they last looked is marked, and the book opens at it", body().Pet1:FindFirstChild("Name").Text == "Halo Lamb" and body().Pet1:FindFirstChild("New") ~= nil and body().Pet2:FindFirstChild("New") == nil and body().Shelf.Epic:FindFirstChild("New") ~= nil and body().Shelf.Rare:FindFirstChild("New") == nil)
	-- (How many there have been in the world, when that's known.)
	check(name .. ": ...nothing's said about how many there are till it's known", body().Pet1:FindFirstChild("Next") == nil)
	do
		local counts = Load.Instance.new("Folder")
		counts.Name = "Counts"
		counts:SetAttribute("lamb", 0)
		counts:SetAttribute("swan", 12344)
		counts.Parent = Load.dm:GetService("ReplicatedStorage")
		press(body().Shelf.Epic)
		check(name .. ": ...an Epic one isn't counted", body().Pet1:FindFirstChild("Next") == nil)
		press(body().Shelf.Blessed)
		draw("book-counts")
		check(name .. ": ...and then the finest say what the next one's number will be", body().Pet1.Next.Text.Text == "Next is #1" and body().Pet2.Next.Text.Text == "Next is #12,345", body().Pet2.Next.Text.Text)
		counts:Destroy()
	end
	press(body().Shelf.Epic)
	press(body().Shelf.Blessed)
	check(name .. ": ...until it's been seen", body().Pet1:FindFirstChild("New") == nil and body().Shelf.Epic:FindFirstChild("New") == nil)
	save.found.lamb, save.found[hidden] = nil, nil
	Menus.tab("Special")
	draw("special")
	check(name .. ": ...and a page for the ones that only come with a season, or from Vespera: all of them, and when", body():FindFirstChild("Special16") ~= nil and body():FindFirstChild("Special17") == nil and body().Special1.When.Text == "On now!" and string.find(body().Special16.When.Text, "%%") ~= nil and string.find(body().Special2.When.Text, " -\n", 1, true) ~= nil)
	-- (Pick one of them; what its tile says; what its button does.)
	local function tag(what)
		return body().Shelf[what].Plate.Tag.Text
	end
	local function choose(what)
		Load.signalOf(body().Shelf[what], "Activated"):Fire()
	end
	-- (A price in Robux: the number, beside Roblox's own mark.)
	local function priced(b, price)
		return b.Face.Does.Text == price and b.Face:FindFirstChild("Robux") ~= nil and b.Face.Robux.Text == utf8.char(0xE002)
	end
	local function does()
		return body().Stage.Get.Face.Does.Text
	end
	open("Weapons", "weapons")
	check(name .. ": how good they are with the one in hand, and what's next", body().Stage.Good.Rank.Text == "Gold" and body().Stage.Good.Far.Text == "Diamond  1,700/2,500" and body().Shelf.Glove.Medal.Number.Text == "3" and body().Shelf.Bat.Medal.Number.Text == "2" and body().Shelf.Trout:FindFirstChild("Medal") == nil, body().Stage.Good.Far.Text)
	check(name .. ": weapons: in hand, owned, for sale, and yours is the one that's up", tag("Glove") == "In hand" and tag("Bat") == "Yours" and tag("Pan") == "$4.5M" and tag("Lolly") == "$900K" and body().Stage:FindFirstChild("Name").Text == Load.module("src/shared/Config").Weapons.Glove.name and does() == "In hand", tag("Pan"))
	local quiet_ = #asked
	Load.signalOf(body().Stage.Get, "Activated"):Fire()
	check(name .. ": ...nothing to press for one that's in hand", #asked == quiet_)
	choose("Bat")
	Load.signalOf(body().Stage.Get, "Activated"):Fire()
	check(name .. ": ...another picked: big on the left, with a button to use it", body().Stage:FindFirstChild("Name").Text == Load.module("src/shared/Config").Weapons.Bat.name and does() == "Use it" and asked[#asked][1] == "weapon" and asked[#asked][2] == "Bat" and body().Stage:FindFirstChild("DamageBar") ~= nil)
	open("Abilities", "abilities")
	check(name .. ": abilities: what each costs, and which slot yours are in", tag("Decoy") == "$4M" and tag("Hop") == "$16K" and tag("Comet") == "$350M" and tag("Shield") == "Slot 1" and tag("Repel") == "Yours")
	choose("Repel")
	draw("abilities-owned")
	check(name .. ": ...what it does, how often, and four places to put it", body().Stage:FindFirstChild("Get") == nil and body().Stage:FindFirstChild("Slot4") ~= nil and body().Stage:FindFirstChild("Slot5") == nil and body().Stage.Line.Text ~= "" and string.find(body().Stage.Often.Wait.Text, "^Every %d+s$") ~= nil)
	Load.signalOf(body().Stage.Slot2, "Activated"):Fire()
	choose("Decoy")
	Load.signalOf(body().Stage.Get, "Activated"):Fire()
	check(name .. ": ...a press asks for it", asked[#asked - 1][1] == "ability" and asked[#asked - 1][2].name == "Repel" and asked[#asked - 1][2].slot == 2 and asked[#asked][2].name == "Decoy" and does() == "Buy  $4M")
	open("Style", "trails")
	check(name .. ": trails: worn, owned, for sale", tag("Skyline") == "Wearing" and does() == "Take off" and tag("Mist") == "Yours" and tag("Royal") == "$500K")
	choose("Royal")
	draw("trails-short")
	check(name .. ": ...how much more it takes", does() == "Buy  $500K" and body().Stage.Line.Text == "$487K to go.", body().Stage.Line.Text)
	Menus.tab("Auras")
	draw("auras")
	check(name .. ": auras", tag("Motes") == "Yours" and tag("Crowned") == "$1.5M" and body().Shelf:FindFirstChild("Mist") == nil and tag("Halo") == "9/250 wins")
	-- (For Robux: nowhere to be seen until it's on sale, then at whatever price Roblox says.)
	check(name .. ": nothing's for sale for Robux until it's set up", body().Shelf:FindFirstChild("Emerald") == nil)
	Menus.robux = function(product)
		return if product == 5 then 149 else nil
	end
	Load.module("src/shared/Products").byId.Emerald.product = 5
	Menus.tab("Mine")
	Menus.tab("Auras")
	choose("Emerald")
	draw("robux")
	check(name .. ": ...then it is, at the price Roblox gives", tag("Emerald") == "149" and body().Shelf.Emerald.Plate:FindFirstChild("Robux") ~= nil and priced(body().Stage.Get, "149"), does())
	Load.signalOf(body().Stage.Get, "Activated"):Fire()
	check(name .. ": ...and a press asks the server", asked[#asked][1] == "buy" and asked[#asked][2] == "Emerald")
	Load.module("src/shared/Products").byId.Emerald.product = 0
	Menus.tab("Mine")
	Menus.tab("Auras")
	local before = #asked
	choose("Halo")
	Load.signalOf(body().Stage.Get, "Activated"):Fire()
	check(name .. ": ...and one that's earned can't be bought", #asked == before and does() == "9/250 wins")
	open("Calendar", "calendar")
	local on = body()
	check(name .. ": what's on: the pet, how long is left, what winning earns", on.Hero.Name ~= "" and on.Left.Text.Text == "6 days left" and on.Title.Text == "Winter Lights" and on.Goal1.Bar.Text.Text == "Yours!" and on.Goal2.Bar.Text.Text == "9 / 15 wins" and on.Goal3.Bar.Text.Text == "9 / 40 wins", on.Left.Text.Text .. " " .. on.Goal2.Bar.Text.Text)
	open("Codes", "calendar-codes")
	local Calendar = Load.module("src/client/UI/Calendar")
	local sent = nil
	Calendar.onCode = function(code)
		sent = code
	end
	body().Plate.Box.Text = "hatch"
	Load.signalOf(body().Plate.Box, "property Text"):Fire()
	Load.signalOf(body().Redeem, "Activated"):Fire()
	Calendar.say({ ok = true, text = "It worked!", cocoon = "Rare" })
	Menus.draw()
	draw("codes")
	check(name .. ": a code goes to the server as it was typed, and the answer comes back", sent == "hatch" and body().Answer.Got.Text == "A Rare cocoon. It's at home." and body().Plate.Box.Text == "")
	open("Calendar", "calendar-year")
	Menus.tab("Year")
	draw("year")
	check(name .. ": the whole year, with dates, starting from now", #body():GetChildren() == 13 and body().winter.When.Text == "Dec 1 to Dec 31" and body().winter.Now.Text == "On now!" and body().gala.When.Text == "Jan 1 to Jan 15" and body().gala.Now.Text == "Next: in 6 days", body().gala.Now.Text)
	-- Her gate.
	local state = Load.dm:GetService("ReplicatedStorage"):FindFirstChild("Vespera") or Instance.new("Folder")
	state.Name, state.Parent = "Vespera", Load.dm:GetService("ReplicatedStorage")
	local GateMenu = Load.module("src/client/UI/GateMenu")
	GateMenu.ask = Menus.ask
	local serverNow = Load.clock + 5000
	for k, v in { Open = false, Stage = "Idle", Count = 0, Day = 20300, Opens = serverNow + 11529, Closes = serverNow + 70000 } do
		state:SetAttribute(k, v)
	end
	open("Vespera", "gateshut")
	GateMenu.tick(state, serverNow)
	draw("gateshut")
	check(name .. ": her gate, sealed: until when", body().Status.State.Text == "The gate is sealed" and string.match(body().Status.Left.Text, "^Opens in 3:1%d:%d%d$") ~= nil and string.find(body().Enter.Face.Does.Text, "Sealed until 3 AM", 1, true) ~= nil, body().Status.Left.Text)
	local before_ = #asked
	Load.signalOf(body().Enter, "Activated"):Fire()
	check(name .. ": ...and no way in", #asked == before_)
	state:SetAttribute("Open", true)
	state:SetAttribute("Stage", "Gather")
	state:SetAttribute("Count", 3)
	Menus.draw()
	GateMenu.tick(state, serverNow)
	draw("gateopen")
	check(name .. ": open: what it costs, and what it's worth with every chance", body().Status.State.Text == "A group is gathering!" and string.find(body().Enter.Face.Does.Text, "$500", 1, true) ~= nil and body().Gift1.Chance.Text == "Always" and body().Gift4.Chance.Text == "6%" and string.find(body().Gift3.Chance.Text, "%", 1, true) ~= nil)
	save.vespera.dust, save.styles.VesperaCrown = 74, true
	Menus.tab("Dust")
	draw("treasury")
	check(name .. ": her treasury: what's theirs, what they can have, what they can't yet", body().Item1.Buy.Face.Does.Text == "60 moondust" and body().Item2.Buy.Face.Does.Text == "Yours" and body().Item3.Does.Text ~= "")
	Load.signalOf(body().Item1.Buy, "Activated"):Fire()
	check(name .. ": ...a press asks for it", asked[#asked][1] == "vespera" and asked[#asked][2].buy == 1)
	local many = #asked
	Load.signalOf(body().Item3.Buy, "Activated"):Fire()
	check(name .. ": ...and not for what's too dear", #asked == many)
	save.vespera.dust, save.styles.VesperaCrown = 0, nil
	-- The owner's panel.
	local OwnerPanel = Load.module("src/client/UI/OwnerPanel")
	local wants = {}
	OwnerPanel.ask = function(about)
		table.insert(wants, about)
	end
	OwnerPanel.redraw = function()
		Menus.draw()
	end
	local people = {}
	for k, n in { "Tyler7", "MiloTheGreat", "SunnyAlex", "xX_Dragon_Xx", "Bea", "TheCocoonKing123", "Robin", "Kit" } do
		people[k] = { id = 100 + k, name = n, user = n, money = 12500 * k * k, won = k * 7, place = if k % 3 == 0 then "arena" else "home", frozen = k == 5, odd = if k == 4 then 12 else 0, owner = k == 1, me = k == 1 }
	end
	OwnerPanel.set({
		people = people,
		codes = { { code = "HATCH", cocoon = "Rare", own = false }, { code = "TYLER7", money = 777, own = false }, { code = "WINTER26", cocoon = "Frostlight", own = false }, { code = "PARTYTIME", money = 5000, cocoon = "Epic", left = 86400 * 6.5, own = true } },
		powers = { fly = true, run = 2, jump = 1, size = 1, hidden = false, aura = "Storm" },
		forced = true,
		drops = 0,
		holidays = true,
		banned = { { id = 9, name = "Somebody" } },
	}, false)
	local shelf = Load.dm:GetService("ReplicatedStorage"):FindFirstChild("Party") or Instance.new("Folder")
	shelf.Name = "Party"
	shelf.Parent = Load.dm:GetService("ReplicatedStorage")
	shelf:SetAttribute("money", 2)
	shelf:SetAttribute("moneyTo", Load.clock + 5000 + 725)
	OwnerPanel.me = { who = 11988396018, name = "Tyler7" }
	OwnerPanel.page("Shows")
	open("Owner", "owner")
	press(body().Page.Big.Go)
	check(name .. ": owner: a show, here and now, at one press", wants[#wants].act == "show" and wants[#wants].id == "Admin" and wants[#wants].wait == 0 and wants[#wants].all == false)
	local asks = #wants
	press(body().Page.Invasion)
	draw("owner-pick")
	check(name .. ": ...any other Admin Abuse picked: what's in it, in order", body().Page.Big:FindFirstChild("Name").Text == "ALIEN INVASION" and body().Page.Big.Part2:FindFirstChild("Name").Text == "Alien Invasion" and #wants == asks)
	press(body().Page.Big.Go)
	check(name .. ": ......and started", wants[#wants].id == "Invasion")
	press(body().Page.Tab3)
	draw("owner-skies")
	press(body().Page.Tab4)
	draw("owner-holidays")
	press(body().Page.Auto.Switch)
	check(name .. ": ...a holiday's show starts by itself, and that can be turned off", body().Page.Auto.Says.Text == "On the day, each starts by itself every hour" and wants[#wants].act == "holidays" and wants[#wants].value == false and wants[#wants].all == false)
	table.remove(wants)
	press(body().Page.Tab2)
	draw("owner-mega")
	press(body().Page.Wait3)
	press(body().Page.Where2)
	press(body().Page.Big.Go)
	check(name .. ": ...on every server, it asks twice", wants[#wants].id == "Invasion" and body().Page.Big.Go.Face.Does.Text == "Sure?")
	press(body().Page.Big.Go)
	check(name .. ": ......and gives everybody five minutes to come", wants[#wants].id == "Mega" and wants[#wants].wait == 300 and wants[#wants].all == true)
	press(body().Page.Where1)
	press(body().Page.Wait1)
	shelf:SetAttribute("ShowSeed", 4)
	shelf:SetAttribute("ShowAt", Load.clock + 5000 - 50)
	shelf:SetAttribute("Show", "Mega")
	OwnerPanel.redraw()
	draw("owner-show")
	check(name .. ": ...what's on, and which part of it", string.find(body().Page.Status.What.Text, "MEGA ABUSE: .+ %(%d of 6%)") ~= nil and body().Page.Big.Go.Face.Does.Text == "On now", body().Page.Status.What.Text)
	press(body().Page.Doom)
	press(body().Page.Big.Go)
	check(name .. ": ...nothing else can be started on top of it", wants[#wants].id == "Mega")
	press(body().Page.Stop)
	press(body().Page.Stop)
	check(name .. ": ...and it can be stopped", wants[#wants].act == "showStop")
	shelf:SetAttribute("Show", nil)
	press(body().PageEffects)
	draw("owner-effects")
	press(body().Page.Launch)
	check(name .. ": ...an effect, the moment it's pressed", wants[#wants].act == "poke" and wants[#wants].id == "Launch" and wants[#wants].all == false)
	press(body().PageEvents)
	draw("owner-boosts")
	check(name .. ": owner: what's on says how long, and stops", string.match(body().Page.Party1.Line.Text, "^1%d:%d%d left$") ~= nil and body().Page.Party1.Go.Face.Does.Text == "Stop" and body().Page.Party2.Go.Face.Does.Text == "Start", body().Page.Party1.Line.Text)
	press(body().Page.EggMythic)
	press(body().Page.Drop)
	check(name .. ": ...a Mythic in the next round", wants[#wants].act == "drop" and wants[#wants].rarity == "Mythic" and wants[#wants].all == false)
	press(body().Page.Everyone)
	check(name .. ": ...one for everybody wants pressing twice", wants[#wants].act == "drop" and body().Page.Everyone.Face.Does.Text == "Sure?")
	press(body().Page.Everyone)
	check(name .. ": ......and then it's asked for", wants[#wants].act == "everyone")
	press(body().PagePeople)
	draw("owner-people")
	press(body().Page.Person4)
	press(body().Page.Who.Ban7)
	draw("owner-person")
	press(body().Page.Who.Ban7)
	check(name .. ": ...somebody banned for a week, after a second press", wants[#wants].act == "ban" and wants[#wants].days == 7 and wants[#wants].id == 104)
	for k, v in { Open = true, Stage = "Fight", Count = 5, Forced = true, Next = "Normal", Double = false } do
		state:SetAttribute(k, v)
	end
	press(body().PageVespera)
	press(body().Page.Gate.Long3)
	press(body().Page.Gate.Open)
	check(name .. ": owner: her gate, open for three hours", wants[#wants].what == "open" and wants[#wants].minutes == 180 and wants[#wants].all == false and string.find(body().Page.Status.What.Text, "5 players in battle", 1, true) ~= nil, body().Page.Status.What.Text)
	press(body().Page.Next.Level3)
	check(name .. ": ...the next battle a hard one", wants[#wants].what == "next" and wants[#wants].level == "Hard" and wants[#wants].double == false)
	press(body().Page.Next.Pay2)
	check(name .. ": ...or for twice as much", wants[#wants].what == "next" and wants[#wants].double == true)
	press(body().Page.Word.Stop)
	check(name .. ": ...stopping a battle asks twice", wants[#wants].what == "next" and body().Page.Word.Stop.Face.Does.Text == "Sure?")
	press(body().Page.Word.Stop)
	check(name .. ": ......then does", wants[#wants].what == "stop")
	draw("owner-vespera")
	press(body().PagePowers)
	draw("owner-powers")
	check(name .. ": owner: the start again, and that nothing's lost by it", string.find(body().Page.Foot.Text, "Your real save stays safe", 1, true) ~= nil)
	press(body().Page.fresh.Pick2)
	check(name .. ": ...asked for", wants[#wants].act == "fresh" and wants[#wants].value == true)
	press(body().Page.size.Pick4)
	check(name .. ": ...four times the size", wants[#wants].act == "power" and wants[#wants].what == "size" and wants[#wants].value == 4)
	press(body().PageSpeak)
	draw("owner-speak")
	press(body().Page.Line1)
	check(name .. ": ...a line that's ready, as everyone will see it", body().Page.Word.Box.Text == "Admin Abuse starts soon. Stay here!" and body().Page.Preview.Decree.Words.Text == body().Page.Word.Box.Text)
	draw("owner-speaking")
	press(body().Page.Say)
	check(name .. ": ...and said", wants[#wants].act == "say" and wants[#wants].text == "Admin Abuse starts soon. Stay here!")
	OwnerPanel.done("say")
	press(body().PageCodes)
	draw("owner-codes")
	press(body().PageSeasons)
	draw("owner-seasons")
	press(body().Page.haunted)
	check(name .. ": ...another season tried on", wants[#wants].act == "season" and wants[#wants].id == "haunted")
	shelf:SetAttribute("money", 1)
	OwnerPanel.page("Events")
	Menus.me, Menus.income = 0, 38
	open("Goals", "goals")
	local Goals = Load.module("src/shared/Goals")
	local list = Goals.list(save.goals, 0, Load.clock + 5000)
	check(name .. ": the day's three goals: what, how far along, and what each pays", #list == 3 and body().Goal1.Line.Text == list[1].line and body().Goal1.Count.Text == list[1].did .. "/" .. list[1].most and string.find(body().Goal1.Pay.Text .. body().Goal2.Pay.Text .. body().Goal3.Pay.Text, "+$6.84K", 1, true) ~= nil, body().Goal1.Pay.Text .. body().Goal2.Pay.Text .. body().Goal3.Pay.Text)
	check(name .. ": ...what all three bring, and when they change, with no threat in it", string.find(body().Gift.Line1.Text, "Rare cocoon") ~= nil and string.find(body().Gift.Line2.Text, "Missing a day costs nothing") ~= nil)
	do
		-- All three done: what comes after them.
		local kept, day = save.goals, Goals.day(Load.clock + 5000)
		save.goals = { day = day, did = {}, paid = {}, gift = true }
		for _, g in list do
			save.goals.did[g.kind], save.goals.paid[g.kind] = g.most, true
		end
		save.more = { n = 8, did = 41, done = 9, swap = 0 }
		Menus.draw(true)
		draw("goals-extra")
		check(name .. ": all three done: an extra goal, and what it's towards", body().Goal3.Pay.Text == "Done!" and body().More.Title.Text == "Extra goal 10" and body().More.Line.Text == "Land 70 hits" and body().More.Count.Text == "41/70" and body().Gift.Line1.Text == "Finish this one for an Epic cocoon", body().Gift.Line1.Text)
		press(body().More.Swap)
		check(name .. ": ...and it can be swapped for another", asked[#asked][1] == "swap")
		save.more = { n = 10, did = 0, done = 10, swap = day }
		Menus.draw(true)
		draw("goals-extra-2")
		check(name .. ": ...always another after it, swapped once till one's finished", not body().More.Swap.Visible and body().More.Title.Text == "Extra goal 11" and body().Gift.Line1.Text == "5 more goals for a Rare cocoon", body().Gift.Line1.Text)
		save.goals, save.more = kept, { n = 0, did = 0, done = 0, swap = 0 }
		Menus.draw(true)
	end
	do
		-- The Cocoon Road: not begun, on the way, and walked.
		local Road = Load.module("src/shared/Road")
		local day = Goals.day(Load.clock + 5000)
		Menus.tab("Road")
		save.walk = { day = day - 1, steps = 9 }
		Menus.draw(true)
		check(name .. ": the Cocoon Road: a new day, a new one, with everything on it still to come", body().Count.Text == "0 of 12 steps" and not body().Gone.Visible and body().Stop3.What.Text == "Uncommon" and body().Stop9.What.Text == "Rare" and body().Stop12.What.Text == "Epic" and string.sub(body().Stop1.What.Text, 1, 1) == "$" and body().Stop1.Far.Text == "1 step to go", body().Count.Text)
		draw("road-new")
		save.walk = { day = day, steps = 7 }
		Menus.draw(true)
		draw("road")
		local gold = Load.module("src/shared/Palette").Gold
		check(name .. ": ...what they've had is ticked off, and the line's filled as far as they've got", body().Stop6.Far.Text == "Yours" and body().Stop9.Far.Text == "2 steps to go" and math.abs(body().Gone.Size.X.Offset - body().Step7.Position.X.Offset) < 1 and body().Step7.BackgroundColor3 == gold and body().Step8.BackgroundColor3 ~= gold)
		local out, before = nil, 0
		for k = 1, Road.LONG do
			local x, half = body()["Step" .. k].Position.X.Offset, body()["Step" .. k].Size.X.Offset / 2
			if x - half < before or x + half > body().Stop12.Position.X.Offset + body().Stop12.Size.X.Offset then
				out = k .. " at " .. x
			end
			before = x + half
		end
		check(name .. ": ...a notch for every step, none on top of another", out == nil, out)
		save.walk = { day = day, steps = Road.LONG }
		Menus.draw(true)
		check(name .. ": ...and at the end it says so", body().Count.Text == "All 12 steps done" and body().Stop12.Far.Text == "Yours")
		save.walk = { day = 0, steps = 0 }
	end
	Menus.tab("Presents")
	Menus.draw(true)
	draw("presents")
	local today = Goals.day(Load.clock + 5000)
	check(name .. ": presents: what every day of the week brings, the ones they've had ticked off", body().Day1.What.Text == "Yours!" and body().Day3.What.Text == "Yours!" and body().Day5.What.Text == "Epic cocoon" and body().Day6.What.Text == "$136K" and body().Day7.What.Text == "Legendary cocoon", body().Day6.What.Text)
	check(name .. ": ...today's marked, or tomorrow's once it's been had", (function()
		local due = body().Day4.Day.Text
		save.presents.day = today
		Menus.draw(true)
		return due == "Today" and body().Day4.Day.Text == "Tomorrow" and body().Day5.Day.Text == "Day 5"
	end)())
	check(name .. ": ...with no hurry, and nothing lost by missing one", string.find(body().Foot.Text, "Miss a day and you lose nothing") ~= nil)
	save.presents = { day = 20811, got = 3 }
	check(name .. ": no button for messages where Roblox wouldn't ask", body():FindFirstChild("Remind") == nil)
	do
		local pressed = 0
		Menus.reminds, Menus.onRemind = true, function()
			pressed += 1
		end
		Menus.draw(true)
		draw("presents-remind")
		press(body().Remind)
		check(name .. ": ...where it would, one press asks for it", pressed == 1)
		Menus.reminds = false
	end
	Menus.tab("Stars")
	Menus.draw(true)
	draw("stars")
	check(name .. ": stars: what the next one gives, what it takes, and that it isn't time yet", body().Brings.Text == "Star 2 brings" and body().Evolve.Face.Does.Text == "Training: 6 of 80 levels" and body().BringsNote.Text == "Now: +25%" and body().Asks.Text == "Train to level 20" and body().Kind1.Count.Text == "2/20" and body().Gift.What.Text == "Legendary")
	press(body().Evolve)
	check(name .. ": ...and pressing it then does nothing", asked[#asked][1] ~= "evolve")
	local was, had = save.levels, save.money
	save.levels, save.money = { speed = 20, strength = 20, power = 34, grip = 20 }, 9000000
	Menus.draw(true)
	draw("stars-ready")
	check(name .. ": with the training done it's ready, and says you lose nothing by it", string.find(body().Evolve.Face.Does.Text, "^Evolve") ~= nil and (function()
		return body().AsksNote.Text == "You keep it all"
	end)(), body().Evolve.Face.Does.Text)
	press(body().Evolve)
	check(name .. ": ...a press asks the server", asked[#asked][1] == "evolve")
	save.money = 100
	Menus.draw(true)
	draw("stars-poor")
	check(name .. ": ...trained but short of the money, it says how short", string.find(body().Evolve.Face.Does.Text, "^Evolve: %$100 / ") ~= nil, body().Evolve.Face.Does.Text)
	save.levels, save.money, save.stars = was, had, 2
	Menus.draw(true)
	draw("stars-wear")
	check(name .. ": ...and what there is to wear at the next one is there with the rest", body().Wear.What.Text == "Nova")
	save.stars = 10
	Menus.draw(true)
	draw("stars-all")
	check(name .. ": ...and with all ten there's nothing more to ask", body():FindFirstChild("Evolve") == nil and body().Title.Text == "Every star there is!")
	save.stars = 1
	-- Awards.
	save.awards, save.counts = { Won = true, Three = true, Bonk = true }, { Outs = 40, Snatch = 12, Oasis = 2, Garden = 1, Rows = 2 }
	Menus.tab("Awards")
	Menus.draw(true)
	draw("awards")
	check(name .. ": awards: what each is, how far along, and the ones they've had marked", body().Shelf.Thief.Count.Text == "12/100" and body().Shelf.Sights.Count.Text == "2/3" and body().Shelf.Bonk.Done.Text == "Done!" and string.find(body().Foot.Text, "^3 of 23 done%. Each one pays %$") ~= nil, body().Foot.Text)
	-- Trading up.
	local traded = {}
	for k = 1, 6 do
		table.insert(save.pets, { uid = 950 + k, id = if k % 2 == 0 then "pup" else "bunny", level = 1 })
		table.insert(traded, save.pets[#save.pets])
	end
	open("Pets", "pets-before")
	Menus.tab("Trade")
	draw("trade")
	press(body().KindCommon)
	draw("trade-common")
	local before = #asked
	press(body().Trade)
	check(name .. ": trading up asks twice before five pets go", #asked == before and string.find(body().Trade.Face.Does.Text, "^Sure%?") ~= nil and string.find(body().Better.Kind.Text, "^Uncommon") ~= nil)
	press(body().Trade)
	local told = asked[#asked]
	check(name .. ": ...and says which five", told[1] == "trade" and told[2].kind == "Common" and #told[2].pets == 5)
	press(body().Going1)
	press(body().Trade)
	press(body().Trade)
	check(name .. ": ...a pet that's pressed stays, and another goes instead", not table.find(asked[#asked][2].pets, told[2].pets[1]) or #asked == before + 1)
	draw("trade-keep")
	press(body().Undo)
	press(body().KindMythic)
	draw("trade-none")
	press(body().Trade)
	check(name .. ": ...and without five of a kind it says how many more", string.find(body().Trade.Face.Does.Text, "more Mythic pets? to go") ~= nil, body().Trade.Face.Does.Text)
	for _, p in traded do
		table.remove(save.pets, table.find(save.pets, p))
	end
	Menus.open("Pets") -- (open already: that shuts it)
	-- Three alike.
	local extra = {}
	for k = 1, 2 do
		table.insert(save.pets, { uid = 900 + k, id = save.pets[1].id, level = k, finish = save.pets[1].finish })
		table.insert(extra, save.pets[#save.pets])
	end
	open("Pets", "pets-alike")
	Menus.pick(save.pets[1].uid)
	draw("fuse")
	press(body().Picked.Fuse)
	check(name .. ": three alike: a button to fuse them, that says what comes out before it does it", asked[#asked][1] ~= "fuse" and string.find(body().Picked.Income.Text, "^3 become 1 Golden") ~= nil, body().Picked.Income.Text)
	check(name .. ": ...and what three earn against what the one will", string.find(body().Picked.Rarity.Text, "^3 earn %$[%d%.]+%w*/s, it earns %$[%d%.]+%w*/s$") ~= nil, body().Picked.Rarity.Text)
	draw("fuse-sure")
	press(body().Picked.Fuse)
	check(name .. ": ...pressed again: done", asked[#asked][1] == "fuse" and asked[#asked][2] == save.pets[1].uid)
	Menus.pick(0)
	for _, p in extra do
		table.remove(save.pets, table.find(save.pets, p))
	end
	open("Guide", "guide")
	Menus.tab("Twists")
	Menus.draw(true)
	draw("twists")
	check(name .. ": every round twist, in plain words, with how often it comes", body():FindFirstChild("Twist6") ~= nil and body().Twist1.Title.Text == "Quick Feet" and body().Twist1.Odds.Text == "14%" and string.find(body().Plain.Text, "^30%% of rounds are plain") ~= nil, body():FindFirstChild("Plain") and body().Plain.Text)
	Menus.tab("Surprises")
	Menus.draw(true)
	draw("surprises")
	check(name .. ": ...and every surprise, with the arena it's only in", body():FindFirstChild("Twist5") ~= nil and body():FindFirstChild("Twist6") == nil and body().Twist1.Title.Text == "Golden Moth" and body().Twist1:FindFirstChild("Odds") == nil and body().Twist4.Odds.Text ~= "" and string.find(body().Plain.Text, "51%%") ~= nil, body():FindFirstChild("Plain") and body().Plain.Text)
	-- The Robux shop: not there until something's on sale, for anybody.
	local Products = Load.module("src/shared/Products")
	save.extra = 0
	check(name .. ": no Robux shop with nothing in it", not Menus.selling())
	open("Shop", "shopEmpty")
	check(name .. ": ...and nothing in it to have for free, whoever's looking", (function()
		for _, page in { "Mine", "Boosts", "Looks" } do
			Menus.tab(page)
			for _, d in body():GetDescendants() do
				if d:IsA("TextLabel") and string.find(string.lower(d.Text), "free", 1, true) then
					return false
				end
			end
			if body():FindFirstChild("Moon") or body():FindFirstChild("Time1") or body():FindFirstChild("Hatch") or body():FindFirstChild("Season") then
				return false
			end
		end
		return true
	end)())
	Menus.tab("Mine")
	local price = { 599, 799, 699, 999, 1499, 49, 199, 59, 249, 149, 99, 349, 999, 199, 249, 99, 149 }
	for k, item in Products.list do
		item.product = 900 + k
	end
	local calling = Products.byId.Call.product
	Products.byId.Call.product = 0 -- (till its own test, below)
	Menus.robux = function(product)
		return price[product - 900]
	end
	-- The first page: the Starter Pack, with everything in it to be seen before the price.
	Panel.close()
	open("Shop")
	Menus.draw(true)
	draw("shopDeals")
	local card = body():FindFirstChild("Pack")
	Load.signalOf(card.GetPack, "Activated"):Fire()
	check(name .. ": the Starter Pack comes first, its three things shown, at the price Roblox gives", card ~= nil and priced(card.GetPack, "199") and card:FindFirstChild("Hero") ~= nil and card:FindFirstChild("Part3") ~= nil and card:FindFirstChild("Part4") == nil and asked[#asked][2] == "Pack")
	check(name .. ": ...by the name Roblox asks them to pay for", card.Name == "Pack" and card:FindFirstChild("Name") ~= nil and card:FindFirstChild("Name").Text == Products.byId.Pack.title, card:FindFirstChild("Name") and card:FindFirstChild("Name").Text)
	-- What's in it says so in the menus it'll turn up in, and leads there. It isn't sold by itself.
	Panel.close()
	open("Weapons")
	press(body():FindFirstChild("Loot", true))
	draw("weaponsLoot")
	local before = #asked
	press(body():FindFirstChild("SeePack", true) or body():FindFirstChild("Get", true))
	for _ = 1, 20 do
		Panel.step(1 / 30)
	end
	check(name .. ": ...the Loot Bag's place in Weapons leads to the pack, and asks for nothing", asked[#asked][1] ~= "buy" and asked[#asked][1] ~= "weapon" and #asked <= before + 1 and Panel.current() == "Shop" and body():FindFirstChild("Pack") ~= nil, tostring(asked[#asked][1]))
	Panel.close()
	open("Style")
	press(body():FindFirstChild("Scarf", true))
	draw("styleScarf")
	Menus.tab("Wings")
	press(body():FindFirstChild("Bandit", true))
	draw("styleBandit")
	Panel.close()
	open("Shop")
	save.pack, save.styles.Bandit, save.styles.Scarf, save.weapons.Loot, save.sidekick = true, true, true, true, "Bandit"
	Menus.draw(true)
	check(name .. ": ...and it's gone from the shop once it's theirs", body():FindFirstChild("Pack") == nil and body():FindFirstChild("Moon") ~= nil)
	Panel.close()
	open("Style")
	Menus.tab("Wings")
	press(body():FindFirstChild("Bandit", true))
	draw("styleBanditMine")
	press(body():FindFirstChild("Get", true))
	check(name .. ": ...he can be sent home, like anything else that's worn", asked[#asked][1] == "style" and asked[#asked][2] == "Bandit")
	save.pack, save.styles.Bandit, save.styles.Scarf, save.weapons.Loot, save.sidekick = false, nil, nil, nil, ""
	Panel.close()
	open("Shop")
	Menus.tab("Mine")
	draw("shop")
	-- One round with a hammer or a blade, before paying for either.
	do
		local rides, step = save.rides, save.step
		save.rides, save.step, save.tries, save.trying, save.triedAt = 3, 0, {}, "", 0
		Menus.draw(true)
		draw("shopTry")
		local try = body().Storm:FindFirstChild("TryStorm")
		check(name .. ": ...a free round with it beside the price, once they've had a few", try ~= nil and body().Storm.GetStorm ~= nil and body().Freeze:FindFirstChild("TryFreeze") ~= nil and body().Freeze.GetFreeze ~= nil)
		-- (What the button says once it's pressed: whole, in its own box, and never tiny.)
		local function coming(card)
			local b = card and card:FindFirstChild("Next")
			local t = b and b.Face.Does
			local words = t and string.gsub(t.Text, "\n", " ")
			local room = b and b.Size.X.Offset + t.Size.X.Offset
			for _, line in string.split(if t then t.Text else "", "\n") do
				if not t or Look.wide(line, t.TextSize, true) > room or t.TextSize < 13 then
					return false
				end
			end
			return words == "In Next Round" and b:FindFirstChild("Tick", true) ~= nil and select(2, string.gsub(t.Text, "\n", "")) * t.TextSize + t.TextSize <= b.Size.Y.Offset
		end
		Load.signalOf(try, "Activated"):Fire()
		check(name .. ": ......asked for", asked[#asked][1] == "try" and asked[#asked][2] == "Storm")
		check(name .. ': ......and it says "In Next Round" there and then, before the server has answered', coming(body().Storm) and body().Storm:FindFirstChild("TryStorm") == nil and body().Storm:FindFirstChild("GetStorm") ~= nil)
		Menus.refused("Moon")
		check(name .. ": ......(a no to something else is nothing to do with it)", coming(body().Storm))
		Menus.refused("Storm")
		check(name .. ": ......the server says no: it's as it was", body().Storm:FindFirstChild("Next") == nil and body().Storm:FindFirstChild("TryStorm") ~= nil and body().Freeze:FindFirstChild("TryFreeze") ~= nil)
		Load.signalOf(body().Storm.TryStorm, "Activated"):Fire()
		save.trying = "Storm"
		Menus.set(save)
		Buy.step(5.4)
		draw("shopTrying")
		check(name .. ": ......it's their next round's, and the other has to wait", coming(body().Storm) and body().Moon:FindFirstChild("TryMoon") == nil and body().Freeze:FindFirstChild("TryFreeze") == nil)
		Menus.refused("Storm")
		check(name .. ": ......once it's theirs, a late answer changes nothing", coming(body().Storm))
		Panel.close()
		open("Shop")
		Menus.tab("Mine")
		check(name .. ": ......and it still says so when the shop's opened again", coming(body().Storm))
		Panel.close()
		open("Weapons")
		press(body():FindFirstChild("Storm", true))
		draw("weaponsTrying")
		check(name .. ": ......and in Weapons, beside the price", coming(body().Stage) and priced(body().Stage.Get, "799"))
		-- (The round's come: the open menu puts itself right, with nobody pressing anything.)
		save.trying = ""
		save.tries.Storm = true
		Menus.set(save)
		check(name .. ": ......until the round it was for", body().Stage:FindFirstChild("Next") == nil and body().Stage:FindFirstChild("TryStorm") == nil)
		save.tries.Storm = nil
		press(body():FindFirstChild("Storm", true))
		draw("weaponsTry")
		check(name .. ": ......and in Weapons as well", body():FindFirstChild("TryStorm", true) ~= nil)
		Panel.close()
		open("Abilities")
		press(body():FindFirstChild("Freeze", true))
		draw("abilitiesTry")
		check(name .. ": ......and a power in Abilities", body():FindFirstChild("TryFreeze", true) ~= nil)
		press(body():FindFirstChild("TryFreeze", true))
		draw("abilitiesTrying")
		check(name .. ": ......which says the same once it's pressed", coming(body().Stage))
		Menus.refused("Freeze")
		save.rides, save.step = rides, step
		Panel.close()
		-- (Opened and shut again and again, the lights that move are the same few, and calm stops them.)
		local kept = {}
		for n = 1, 4 do
			open("Shop")
			Menus.tab("Mine")
			Buy.step(n)
			table.insert(kept, Buy.count())
			Panel.close()
		end
		check(name .. ": ......and no lights are left behind by a page that's gone", kept[1] == kept[4] and kept[1] < 40, table.concat(kept, " "))
		open("Shop")
		Menus.tab("Mine")
		local function lights(): (number, string)
			local passing, edges = 0, ""
			for _, d in body():GetDescendants() do
				if d.Name == "Glint" and d.Visible then
					passing += 1
				elseif d:IsA("UIStroke") and string.find(d.Parent.Name, "^Ring%d$") then
					edges ..= string.format("%.3f ", d.Transparency)
				end
			end
			return passing, edges
		end
		local most, moved, still, last = 0, false, true, nil
		for n = 0, 50 do
			Buy.step(n / 10)
			local passing, edges = lights()
			most, moved, last = math.max(most, passing), moved or (last ~= nil and edges ~= last), edges
		end
		Buy.calm, last = true, nil
		for n = 0, 50 do
			Buy.step(n / 10)
			local passing, edges = lights()
			still, last = still and passing == 0 and (last == nil or edges == last), edges
		end
		Buy.calm = false
		check(name .. ": ......the lights move, but not for anybody who's asked for calm", most > 0 and moved and still, most .. " " .. tostring(moved) .. " " .. tostring(still))
	end
	save.extra, save.weapons.Moon, save.abilities.Guard = 3, true, true
	Menus.draw(true)
	draw("shopOwned")
	check(name .. ": on sale: at the price Roblox gives, and what's yours is ready to use", Menus.selling() and priced(body().Storm.GetStorm, "799") and priced(body().Freeze.GetFreeze, "1,499") and body().Moon.Use.Face.Does.Text == "Use it" and body().Guard.Use.Face.Does.Text == "Use it", body().Freeze.GetFreeze.Face.Does.Text)
	check(name .. ": ...each with its own picture", body().Storm.Art.Image == "rbxassetid://" .. Products.byId.Storm.picture and body().Moon.Art.Image ~= body().Storm.Art.Image)
	Load.signalOf(body().Storm.GetStorm, "Activated"):Fire()
	check(name .. ": ...a press asks the server", asked[#asked][1] == "buy" and asked[#asked][2] == "Storm")
	Menus.robux = function()
		return nil
	end
	Menus.draw(true)
	check(name .. ": ...a price Roblox hasn't said yet isn't made up, and isn't nothing", priced(body().Storm.GetStorm, "Buy"), body().Storm.GetStorm.Face.Does.Text)
	Menus.robux = function(product)
		return price[product - 900]
	end
	-- What's used up.
	save.hatching = { { nest = 1, rarity = "Epic", opens = Load.clock + 5000 + 512, of = 512 } }
	Menus.tab("Boosts")
	check(name .. ": Hatch Now isn't shown where Roblox doesn't allow it", body():FindFirstChild("Hatch") == nil and body().Bag:FindFirstChild("Hatch") == nil and body().Bag.Time.Wait.Text == "You have 3")
	Menus.rush = function()
		return true
	end
	Menus.draw(true)
	draw("shopBoosts")
	Load.signalOf(body().Auto.GetAuto, "Activated"):Fire()
	check(name .. ": money that collects itself, at the price Roblox gives", asked[#asked][1] == "buy" and asked[#asked][2] == "Auto" and priced(body().Auto.GetAuto, "249"))
	save.auto = true
	Menus.draw(true)
	draw("shopAuto")
	Load.signalOf(body().Auto.Nothing, "Activated"):Fire()
	check(name .. ": ...theirs: it's on, and can't be bought twice", #asked == 0 or asked[#asked][2] ~= "Auto" or body().Auto:FindFirstChild("GetAuto") == nil)
	Load.signalOf(body().Time5.GetTime5, "Activated"):Fire()
	Load.signalOf(body().Hatch.GetHatch, "Activated"):Fire()
	check(name .. ": boosts: more time, and an end to the wait, at the price Roblox gives", asked[#asked - 1][2] == "Time5" and asked[#asked][1] == "buy" and asked[#asked][2] == "Hatch" and priced(body().Hatch.GetHatch, "59") and string.find(body().Bag.Hatch.Wait.Text, "8:32", 1, true) ~= nil, body().Bag.Hatch.Wait.Text)
	save.rush = 1
	Menus.draw(true)
	draw("shopBag")
	Load.signalOf(body().Bag.Hatch.UseHatch, "Activated"):Fire()
	check(name .. ": ...one already paid for is used, not bought again", asked[#asked][1] == "rush")
	save.rush, save.hatching = 0, {}
	Menus.draw(true)
	local quiet = #asked
	Load.signalOf(body().Hatch.Nothing, "Activated"):Fire()
	check(name .. ": ...and nothing's sold with no cocoon waiting", #asked == quiet)
	save.extra = Load.module("src/shared/Config").Extra.most - 1
	Menus.draw(true)
	check(name .. ": ...nor more than the bag holds", body().Time1:FindFirstChild("GetTime1") ~= nil and body().Time5:FindFirstChild("GetTime5") == nil and body().Time5.Nothing.Face.Does.Text == "Bag's full")
	save.extra = 3
	-- A Cocoon Storm for the whole server, once it's on sale: then the page is full, and what's theirs is said on each.
	do
		Products.byId.Call.product = calling
		save.rush, save.hatching = 1, { { nest = 1, rarity = "Epic", opens = Load.clock + 5000 + 512, of = 512 } }
		Menus.draw(true)
		draw("shopStorm")
		check(name .. ": a Cocoon Storm first, at the price Roblox gives", body():FindFirstChild("Call") ~= nil and priced(body().Call.GetCall, "149") and body():FindFirstChild("Bag") == nil)
		Load.signalOf(body().Hatch.UseHatch, "Activated"):Fire()
		check(name .. ": ...what they've paid for already is used from its own card", asked[#asked][1] == "rush" and string.find(body().Time1.Line.Text, "You have 3", 1, true) ~= nil)
		save.rush, save.hatching = 0, {}
		Products.byId.Call.product = 0
		Menus.draw(true)
	end
	Load.signalOf(body().Hatch.Odds, "Activated"):Fire()
	check(name .. ": ...what's in a cocoon, and how likely, is a press away from it", Panel.current() == "Pets" and body().Shelf:FindFirstChild("Celestial") ~= nil)
	open("Shop")
	Menus.rush = function()
		return false
	end
	Menus.tab("Looks")
	draw("shopLooks")
	local Seasons, now = Load.module("src/shared/Seasons"), Load.clock + 5000
	local season = Seasons.running(now).season
	check(name .. ": looks: the season's own, with its real last day, and two that stay", priced(body().Season.GetSeason, "249") and string.find(body().Season.Line.Text, "Last day: " .. Seasons.short(Seasons.running(now).to - 86400), 1, true) ~= nil and priced(body().Velvet.GetVelvet, "99") and priced(body().Emerald.GetEmerald, "149"), body().Season.Line.Text)
	Load.signalOf(body().Season.GetSeason, "Activated"):Fire()
	check(name .. ": ...by what it is, not by a name the screen chose", asked[#asked][2] == "Season")
	save.styles.Velvet, save.styles[season.extra] = true, true
	Menus.draw(true)
	draw("shopLooksOwned")
	Load.signalOf(body().Velvet.Wear, "Activated"):Fire()
	check(name .. ": ...and one that's theirs is put on, not sold again", asked[#asked][1] == "style" and asked[#asked][2] == "Velvet" and body().Season:FindFirstChild("GetSeason") == nil)
	save.styles.Velvet, save.styles[season.extra] = nil, nil
	-- How big they come, for anybody; and the Luck Boosters, where they're allowed.
	do
		local Luck = Load.module("src/shared/Luck")
		open("Pets")
		Menus.pick(2)
		draw("petSized")
		check(name .. ": a pet that came out big says so, on its card and in the book", body().Picked:FindFirstChild("Big") ~= nil and body().Picked.Big.Text.Text == "Colossal")
		Menus.tab("Book")
		press(body().Shelf.Common)
		draw("book-sizes")
		Menus.tab("Sizes")
		draw("sizes")
		press(body().Blessed)
		draw("sizes-blessed")
		local all = true
		for _, size in Luck.SIZES do
			all = all and body()[size].Odds.Text == Luck.percent(Luck.odds("Blessed")[size])
		end
		check(name .. ": every size a pet can come out, and its real chance, in the Pets menu for anybody", all and not Menus.lucky())
		open("Shop")
		check(name .. ": Luck Boosters aren't in the shop where Roblox doesn't allow them", body().Parent.Head:FindFirstChild("TabLuck") == nil)
		Menus.rush = function()
			return true
		end
		Menus.tab("Luck")
		draw("shopLuck")
		check(name .. ": ...and where it does, each has its price, under every chance there is with it", priced(body().Luck1.GetLuck1, "99") and priced(body().Luck3.GetLuck3, "999") and body().Luck3.Titanic.Text == Luck.percent(Luck.odds(body().Kind:FindFirstChild("Name").Text, 1e7).Titanic))
		Panel.close()
		local was = save.hatching
		save.hatching = { { nest = 2, rarity = "Rare", opens = Load.clock - 5, of = 60 }, { nest = 3, rarity = "Blessed", opens = Load.clock - 5, of = 60 } }
		save.luck = { Luck1 = 2, Luck3 = 1 }
		for _ = 1, 20 do
			Panel.step(1 / 30)
			Toasts.step(1)
		end
		view({ prompt = { title = "Open Rare cocoon", note = "", ready = true, luck = "Luck x10,000,000" } })
		draw("luckButton")
		check(name .. ": a cocoon that's ready has a button for its luck, clear of the one that opens it", home.Luck.Visible and not home.Rush.Visible and home.Luck.Position.Y.Offset <= home.Use.Position.Y.Offset - home.Use.Size.Y.Offset)
		Menus.luck(2)
		for _ = 1, 20 do
			Panel.step(1 / 30)
		end
		draw("luck")
		press(body().Luck3.Use)
		draw("luckSure")
		check(name .. ": ...which says what the booster does to this one, and asks twice", body().Luck3.Use.Face.Does.Text == "Sure?" and body().Plain.Titanic.Text == Luck.percent(Luck.odds("Rare").Titanic) and string.find(body().Foot.Line.Text, "Colossal or bigger", 1, true) ~= nil)
		Panel.close()
		Menus.luck(3)
		for _ = 1, 20 do
			Panel.step(1 / 30)
		end
		press(body().Luck1.Use)
		draw("luckBlessed")
		Panel.close()
		save.hatching, save.luck = was, {}
		Menus.rush = function()
			return false
		end
	end
	open("Weapons", "weaponsAll")
	check(name .. ": the ones for Robux are beside the rest: theirs to use, and the others with a price", tag("Moon") == "Yours" and tag("Bat") == "Yours" and tag("Storm") == "799")
	choose("Storm")
	draw("weaponsRobux")
	Load.signalOf(body().Stage.Get, "Activated"):Fire()
	check(name .. ": ...bought from there too", asked[#asked][1] == "buy" and asked[#asked][2] == "Storm" and priced(body().Stage.Get, "799"))
	open("Abilities", "abilitiesAll")
	choose("Freeze")
	draw("abilitiesRobux")
	check(name .. ": ...and the same for powers", tag("Guard") == "Yours" and tag("Dash") == "Slot 2" and priced(body().Stage.Get, "1,499"))
	for _, item in Products.list do
		item.product = 0
	end
	open("Weapons")
	check(name .. ": ...and what isn't on sale isn't shown", body().Shelf:FindFirstChild("Moon") ~= nil and body().Shelf:FindFirstChild("Storm") == nil)
	save.extra, save.weapons.Moon, save.abilities.Guard = 0, nil, nil
	check(name .. ": what they have to spend is in the header, and keeps up", (function()
		local purse = body().Parent.Head.TabPurse.Amount
		local before = purse.Text
		save.money += 5000
		Menus.set(save)
		local after = body().Parent.Head.TabPurse.Amount.Text
		save.money -= 5000
		Menus.set(save)
		return before == "$12.4K" and after == "$17.4K"
	end)())
	open("Settings", "settings")
	check(name .. ": settings", body():FindFirstChild("Music") ~= nil and body()["Calm effects"].Calm.Face.Does.Text == "Off")
	Panel.close()
	for _ = 1, 10 do
		Panel.step(1 / 30)
	end
	check(name .. ": closed again", Draw.on(gui, "Panel"):FindFirstChild("Shade") == nil and Panel.current() == nil)

	-- A cocoon opening. (It's evening for it: so there has to be a day to go back to.)
	Load.module("src/server/World/Sky").set()
	HomeHud.show(false)
	local camera = Instance.new("Camera")
	camera.CFrame, camera.ViewportSize = CFrame.new(0, 10, 0), Vector2.new(w, h)
	local over = false
	Reveal.onDone = function()
		over = true
	end
	Reveal.start({ nest = 1, rarity = "Epic", id = Economy.odds("Epic")[1].id, uid = 7, new = true, out = true }, Plot.frame(1))
	local t = 0
	local function run(to)
		while t < to do
			t += 1 / 30
			Reveal.step(t, 1 / 30, camera)
		end
	end
	-- Till it's got that far, and then a little longer; or till it's given up on.
	local function till(stage, more, cracks)
		local stop = t + 32
		while t < stop do
			local at, _, k = Reveal.at()
			if at == stage and k >= (cracks or 0) then
				break
			end
			run(t + 1 / 60)
		end
		run(t + (more or 0))
		return t < stop
	end
	local function on(what)
		return Draw.on(gui, "Reveal"):FindFirstChild(what)
	end
	local function words()
		return on("Headline").Words
	end
	local function shown()
		return on("Card")
	end
	till("shell", 0.1)
	check(name .. ": the cocoon first, outside, and what to do about it", on("Tap").Visible and #on("Tap").Text > 5 and not shown().Visible and not on("Headline").Visible and Reveal.running())
	draw("reveal-shell")
	Reveal.skip()
	run(t + 0.1)
	check(name .. ": ...a press is a crack", select(3, Reveal.at()) == 1)
	till("out", 1)
	check(name .. ": ...it comes out, and it's named: its kind, and exactly how rare this one is", words().Kind.Text == "EPIC" and words().Odds.Text == ever(Economy.odds("Epic")[1].id) and not on("Tap").Visible, words().Odds.Text)
	draw("reveal-giant")
	till("yours", 1.4)
	check(name .. ": then the pet's theirs: its name, how rare, what it earns, the odds, what it's for", shown().Visible and shown():FindFirstChild("Name").Text ~= "" and string.find(shown().Income.Text, "a second") ~= nil and string.find(shown().Odds.Text, "%%") ~= nil and string.find(shown().Does.Text, "UNLEASH") ~= nil and on("New").Visible)
	draw("reveal")
	Reveal.skip()
	run(t + 1)
	check(name .. ": a press carries on, and the camera is given back", over and not Reveal.running() and camera.CameraType.Name == "Custom")
	-- ...and hurried from the start.
	over, t = false, 0
	Load.clock += 60 -- (not one after another: those get quicker)
	Reveal.start({ nest = 2, rarity = "Common", id = "pup", uid = 8, new = false, out = true }, Plot.frame(1))
	while Reveal.running() and t < 9 do
		Reveal.skip()
		run(t + 0.2)
	end
	check(name .. ": anyone in a hurry can press through the lot", over and t < 3.6, t)
	-- Its number in the world comes a moment after it hatches, and goes on the card.
	over, t = false, 0
	Load.clock += 60
	Reveal.start({ nest = 2, rarity = "Mythic", id = "dragon", uid = 9, new = true, out = true }, Plot.frame(1))
	run(1)
	Reveal.number(8, 5)
	Reveal.number(9, 1043)
	till("yours", 1.4)
	check(name .. ": a fine one's card says which one in the world it is", on("Number").Visible and on("Number").Text.Text == "#1,043 EVER", on("Number").Text.Text)
	draw("reveal-number")
	Reveal.skip()
	run(t + 1)
	-- A picture of a fine one, to somebody.
	local function send()
		return on("Share")
	end
	check(name .. ": nobody's asked to show off an ordinary pet", not send().Visible)
	over, t = false, 0
	Load.clock += 60
	Reveal.start({ nest = 2, rarity = "Legendary", id = Economy.odds("Legendary")[1].id, uid = 13, new = true, out = true }, Plot.frame(1))
	till("yours", 1.8)
	check(name .. ": a fine one can be shared", send().Visible)
	draw("reveal-share")
	press(send())
	local held, card = not send().Visible and not shown().Go.Visible, shown().Visible
	Reveal.skip()
	run(t + 9)
	check(name .. ": ...the buttons out of the picture and the card in it, and it waits for it", held and card and not over and Reveal.running())
	Load.clock += 0.2
	Load.catchUp()
	check(name .. ": ...then Roblox's own way of sending it", Load.captured[1] == "shot" and Load.captured[2] == "share hatch" and not Reveal.sharing, table.concat(Load.captured, ", "))
	run(t + 0.1)
	check(name .. ": ...and the button's back", send().Visible and shown().Go.Visible)
	Load.capture = false
	press(send())
	Load.clock += 0.2
	Load.catchUp()
	run(t + 0.1)
	check(name .. ": ...but not where it can't be done", not send().Visible and not Reveal.sharing)
	Reveal.skip()
	run(t + 1)
	-- ...and one that comes out golden: said and stamped, with the pet standing there.
	over, t = false, 0
	Load.clock += 60
	Reveal.start({ nest = 2, rarity = "Mythic", id = "phoenix", uid = 9, new = true, out = true, finish = "Gold" }, Plot.frame(1))
	till("eye", 0.6)
	check(name .. ": nothing's said of what it is before it's out", not on("Headline").Visible and not on("Stampfinish").Visible and not on("Stampluck").Visible and not shown().Visible)
	till("out", 1.4)
	check(name .. ": ...then all of it: golden, how lucky that is, and one in how many", on("Stampfinish").Visible and on("Stampfinish").Face.Words.Text == "GOLDEN  x2" and on("Stampluck").Face.Words.Text == "MEGA LUCKY!" and words().Kind.Text == "MYTHIC" and words().Odds.Text == ever("phoenix", "Gold"), words().Odds.Text)
	draw("reveal-stamps")
	till("yours", 1.5)
	check(name .. ": ...then its card", shown():FindFirstChild("Name").Text == "Golden Dawn Phoenix" and string.find(shown().Rarity.Text, ever("phoenix", "Gold"), 1, true) ~= nil and not on("Headline").Visible and not on("Stampfinish").Visible, shown().Rarity.Text)
	draw("reveal-gold")
	run(t + 9)
	check(name .. ": ...and goes by itself", over and not Reveal.running())
	-- The three finest: and however they're hurried or left, there's nothing of them left behind.
	local Workspace = Load.dm:GetService("Workspace")
	local function clean()
		return (Workspace:FindFirstChild("HomeModels") or Workspace):FindFirstChild("Hatching") == nil and on("Veil").BackgroundTransparency == 1
	end
	for _, x in { { "Secret", "kraken" }, { "Ethereal", "manta" }, { "Blessed", "swan" } } do
		over, t = false, 0
		Load.clock += 60
		camera.CFrame, camera.CameraType = CFrame.new(0, 10, 0), Load.roblox.Enum.CameraType.Custom
		Reveal.start({ nest = 1, rarity = x[1], id = x[2], uid = 10, new = true, out = true }, Plot.frame(1))
		till("out", 1.4)
		local named = words().Kind.Text == string.upper(x[1])
		draw("reveal-" .. string.lower(x[1]))
		till("yours", 1.4)
		check(name .. ": " .. x[1] .. ": the pet, and how rare it really is", named and shown().Visible and string.find(shown().Rarity.Text, ever(x[2]), 1, true) ~= nil, shown().Rarity.Text)
		Reveal.skip()
		run(t + 1.2)
		check(name .. ": ...and home again, with nothing left behind", over and not Reveal.running() and (camera.CFrame.Position - Load.Vector3.new(0, 10, 0)).Magnitude < 0.01 and clean())
		over, t = false, 0
		Load.clock += 60
		Reveal.start({ nest = 1, rarity = x[1], id = x[2], uid = 11, new = false, out = true, finish = "Starlit" }, Plot.frame(1))
		while Reveal.running() and t < 12 do
			Reveal.skip()
			run(t + 0.3)
		end
		run(t + 0.4)
		check(name .. ": ...and all of it can be hurried", over and t < 11.5 and clean(), t)
	end
	-- (Its name and its odds at their longest.)
	over, t = false, 0
	Load.clock += 60
	Reveal.start({ nest = 1, rarity = "Blessed", id = "swan", uid = 12, new = true, out = false, finish = "Starlit" }, Plot.frame(1))
	till("yours", 1.6)
	check(name .. ": ...the rarest thing in the game, with every nought of it", string.find(shown().Rarity.Text, ever("swan", "Starlit"), 1, true) ~= nil and #ever("swan", "Starlit") >= 15, shown().Rarity.Text)
	draw("reveal-longest")
	Reveal.stop(camera)
	check(name .. ": ...and leaving in the middle clears it away", not Reveal.running() and clean())
	-- (Somebody's very first: one line, and no card.)
	over, t = false, 0
	Load.clock += 60
	Reveal.first({ nest = 1, rarity = "Common", id = "duck", uid = 14, new = true, out = true }, Plot.frame(1))
	till("yours", 1.2)
	check(name .. ": somebody's first is one line of words", on("Line").Visible and on("Line").Text == Pets.title("duck", nil) .. " is yours!" and not shown().Visible, on("Line").Text)
	draw("reveal-first")
	run(t + 2)

	-- ...and with a stand to go to: it flies there, lands, and is the base's own from then on.
	over, t = false, 0
	Load.clock += 60
	local stand = CFrame.new(Plot.Spots[2]) * CFrame.Angles(0, math.pi, 0)
	Reveal.stand = function()
		return stand
	end
	camera.CFrame, camera.CameraType = CFrame.new(0, 10, 0), Load.roblox.Enum.CameraType.Custom
	Reveal.start({ nest = 2, rarity = "Rare", id = "owl", uid = 21, new = true, out = true }, Plot.frame(1))
	till("yours", 1.2)
	Reveal.skip()
	run(t + 0.6)
	local trotting = nil
	for _, m in (Workspace:FindFirstChild("HomeModels") or Workspace):GetChildren() do
		trotting = m:FindFirstChild("Silk") and m or trotting
	end
	check(name .. ": the camera's given back at once, and the pet's on its way in by itself", trotting ~= nil and not over and not shown().Visible and not Reveal.running() and camera.CameraType.Name == "Custom" and (camera.CFrame.Position - Load.Vector3.new(0, 10, 0)).Magnitude < 0.01)
	run(t + 1)
	check(name .. ": ...it gets up on its stand, and starts to earn", over)
	Reveal.stand = function()
		return nil
	end

	Doors.shut("GOING UP", true)
	for _ = 1, 30 do
		Doors.step(1 / 30)
	end
	draw("doors")
	check(name .. ": the doors shut", gui.Doors.Enabled and math.abs(Draw.on(gui, "Doors").Left.Position.X.Scale) < 0.01)
	Doors.open()
	for _ = 1, 30 do
		Doors.step(1 / 30)
	end
	check(name .. ": ...and open", not gui.Doors.Enabled)
	-- (A save that's slow to open: shut until it does, and it says why.)
	Doors.begin("STEAL A COCOON", "Update: x")
	check(name .. ": the owner sees which copy of the game it is as it loads", Draw.on(gui, "Doors").Small.Text == "Update: x")
	Doors.shut("GOING UP", true)
	check(name .. ": ...and nothing of the kind on any other ride", Draw.on(gui, "Doors").Small.Text == "")
	Doors.begin("STEAL A COCOON")
	for _ = 1, 30 * 40 do
		Doors.wait("OPENING YOUR BASE")
		Doors.step(1 / 30)
	end
	check(name .. ": they wait for a slow save, and say so", gui.Doors.Enabled and math.abs(gui.Doors:FindFirstChild("Left", true).Position.X.Scale) < 0.01 and gui.Doors:FindFirstChild("Title", true).Text == "OPENING YOUR BASE")
	Doors.open()
	for _ = 1, 40 do
		Doors.step(1 / 30)
	end
	check(name .. ": ...and open when it has", not gui.Doors.Enabled)
	check(name .. ": every button's big enough for a thumb, on every screen", thin == nil, thin)
	check(name .. ": every word's big enough to read", tiny == nil, tiny)
	check(name .. ": no words cut off, and none that had to go tiny to fit", cut == nil, cut)
	HomeHud.unmount()
	gui:Destroy()
end

-- Every size of screen: what's made for it always fits, and a computer's bottom right corner is
-- left to Roblox's chat (from 214 below the middle).
do
	local cramped, low = nil, nil
	for _, s in { { 640, 360, true }, { 667, 375, true }, { 844, 390, true }, { 932, 430, true }, { 1024, 768, true }, { 1366, 1024, true }, { 800, 500 }, { 1000, 560 }, { 1100, 640 }, { 1280, 720 }, { 1366, 768 }, { 1600, 900 }, { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 }, { 3840, 2160 } } do
		local w, h, touch = s[1], s[2], s[3] == true
		local k, room = Look.fit(Vector2.new(w, h), touch)
		local small = math.min(room.X, room.Y) < 500
		if k < 0.6 or room.X < (if small then 640 else 900) or room.Y < (if small then 380 else 590) then
			cramped = w .. " x " .. h .. ": " .. tostring(room) .. " at " .. k
		end
		if not touch then
			Look.scale = k
			local gui = Instance.new("PlayerGui")
			HomeHud.mount(gui, touch, room)
			local card = Draw.on(gui, "Home").Vespera
			-- (The screen starts 58 down, under the top bar.)
			local foot = 58 + (h - 58) / 2 + (card.Position.Y.Offset + card.Size.Y.Offset) * k
			if foot > h / 2 + 214 then
				low = w .. " x " .. h .. ": " .. foot - h / 2
			end
			HomeHud.unmount()
			gui:Destroy()
		end
	end
	Look.scale = 1
	-- What's next, on every phone there is, however long it is and however few buttons they've got yet: it's
	-- never on top of any of them, and never cut off.
	local onTop, shy, off = nil, nil, nil
	for _, s in { { 640, 360 }, { 667, 375 }, { 740, 360 }, { 780, 360 }, { 844, 390 }, { 932, 430 } } do
		local k, room = Look.fit(Vector2.new(s[1], s[2]), true)
		Look.scale = k
		local gui = Instance.new("PlayerGui")
		HomeHud.mount(gui, true, room)
		local home = Draw.on(gui, "Home")
		local function rect(o, up)
			local x = (if o.Parent == home then home else o.Parent) and room.X * o.Position.X.Scale + o.Position.X.Offset - o.AnchorPoint.X * o.Size.X.Offset
			local y = (room.Y - 58 / k) * o.Position.Y.Scale + o.Position.Y.Offset - o.AnchorPoint.Y * o.Size.Y.Offset
			return { x, y - (up or 0), x + o.Size.X.Offset, y + o.Size.Y.Offset }
		end
		for rides = -1, 4 do -- (-1: they've only just got here)
			local save = { step = if rides < 0 then First.OPEN elseif rides == 0 then First.TRAIN else 0, rides = math.max(0, rides), orin = {} }
			for _, line in { "Train speed!", "Open your Legendary cocoon!", "Press PLAY to win another cocoon!", "PLAY to earn the Flying Trout! $1.24K / $12.5K", "Tag the runaway cocoon! 3 tags left  1:00" } do
				for _, can in { false, true } do
					local v = {
						money = 12450, income = 38, fare = 0, waiting = 0, alert = false, canSkip = false, canGo = can, goal = line, simple = rides <= 0, locked = false, stars = if rides <= 0 then 2 else nil,
						shop = true, phone = rides >= 3, away = rides >= 4 and can, has = function(name) return First.shows(save, name) end, ready = { n = 3, of = 8, left = 44.2 },
						nests = { { rarity = "Rare", left = 0 } },
					}
					for _ = 1, 40 do
						HomeHud.update(v, 1 / 30)
					end
					local at = s[1] .. " after " .. rides .. " (" .. line .. ")"
					local me = rect(home.Goal)
					if me[1] < 0 or me[3] > room.X then
						off = off or at
					end
					for _, name in { "Pets", "Goals", "Weapons", "Abilities", "Style", "Shop", "Codes", "Phone", "Base", "Play", "Ready", "Friends" } do
						local b = home:FindFirstChild(name) or home.Menus:FindFirstChild(name)
						if b.Visible then
							-- (The pictures stand up out of the top of the ones on the left.)
							local it = rect(b, if b.Parent == home.Menus then 13 else 0)
							if me[1] < it[3] and me[3] > it[1] and me[2] < it[4] and me[4] > it[2] then
								onTop = onTop or string.format("%s is on %s: %d to %d, %d down to %d; and that's %d to %d, %d down to %d", at, name, me[1], me[3], me[2], me[4], it[1], it[3], it[2], it[4])
							end
						end
					end
					shy = shy or Draw.words(gui, Look)
					if dir and can and (rides == 1 or rides == 4) and (s[1] == 640 or s[1] == 844) and #line > 40 then
						Draw.screen(gui, s, dir .. "/next-" .. s[1] .. "-" .. rides .. (if #line > 44 then "b" else "a") .. ".json")
					end
				end
			end
		end
		HomeHud.unmount()
		gui:Destroy()
	end
	Look.scale = 1
	check("on every phone, what's next has a place of its own", onTop == nil, onTop)
	check("...all of it on the screen", off == nil, off)
	check("...and all of its words big enough to read", shy == nil, shy)
	check("whatever the size of the screen, there's room for what goes on it", cramped == nil, cramped)
	check("on a computer, nothing of the home screen is under the chat", low == nil, low)
end
if dir then
	Draw.pictures(dir)
end
Load.done()
