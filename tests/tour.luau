-- Orin's tour of the buttons, on every screen: where the purple border goes, that he and his card
-- keep clear of what he's pointing at and stay on the screen, and that it's never in the way.
-- lune run tests/tour.luau [folder] also writes each part of it for drawing.
local process = require("@lune/process")
local Load = require("./load")
local check, Vector2 = Load.check, Load.roblox.Vector2
local Draw = require("./draw")
Load.clock = 1798171200 + 9 * 3600
local Instance = Load.roblox.Instance
local Look = Load.module("src/client/UI/Look")
local HomeHud = Load.module("src/client/UI/HomeHud")
local Panel = Load.module("src/client/UI/Panel")
local Pointer = Load.module("src/client/UI/Pointer")
local Menus = Load.module("src/client/UI/Menus")
local Tour = Load.module("src/client/Controllers/Tour")
local Book = Load.module("src/shared/OrinBook")
local Products = Load.module("src/shared/Products")
local dir = process.args[1]
for _, item in Products.list do
	item.product = 0
end
if process.args[2] == "sheets" then
	for name, sheet in Load.module("src/shared/Art").sheets do
		sheet.id = ({ Icons = 1, Gear = 2, Season = 4, Style = 5, Pets1 = 7, Pets2 = 8, More = 9 })[name]
	end
end

local function fresh()
	return {
		money = 700, earned = 900, pad = 0, pets = { { uid = 1, id = "pup", level = 1 }, { uid = 2, id = "bear", level = 1 } }, hatching = {}, queue = {}, spaces = 6, buddy = 0,
		levels = { speed = 1, strength = 0, power = 0, grip = 0 }, weapons = { Bat = true }, weapon = "Bat", shine = { Gold = {}, Starlit = {} }, mastery = {}, more = { n = 0, did = 0, done = 0, swap = 0 }, found = {}, seasons = {}, abilities = {}, slots = { "", "", "", "" }, stars = 0,
		goals = { day = 0, did = {}, paid = {}, gift = false }, presents = { day = 0, got = 0 }, walk = { day = 0, steps = 0 }, runaway = { day = 0, got = 0 }, styles = { Mist = true }, trail = "", aura = "", wings = "", crown = "", vespera = { paid = 0, dust = 0, wins = 0, best = 0, day = 0, extra = 0 },
		won = 1, opened = 2, rides = 2, step = 0, extra = 0, rush = 0, auto = false, tries = {}, trying = "", triedAt = 0, orin = { hello = true, done = true }, settings = { music = 0.6, sounds = 1, calm = false, tips = true },
	}
end

for _, device in Draw.devices do
	local name, w, h, touch = device[1], device[2], device[3], device[4]
	Load.view = Vector2.new(w, h)
	local k, room = Look.fit(Vector2.new(w, h), touch)
	Look.scale = k
	local gui = Instance.new("PlayerGui")
	local kept = {}
	HomeHud.mount(gui, touch, room)
	Panel.mount(gui, room)
	Tour.start(gui, touch, room, function(what)
		table.insert(kept, what)
	end)
	Menus.touch = touch
	local save = fresh()
	Menus.set(save)
	HomeHud.onButton = function(what)
		Menus.open(what)
	end
	local busy, quiet = false, true
	local fresh_ = nil
	local function view()
		HomeHud.update({ money = 700, income = 4, fare = 0, waiting = 0, canSkip = false, alert = false, friends = 0, boost = 1, goals = { done = 0, of = 3 }, owner = false, shop = Menus.selling(), nests = {}, season = { name = "Winter Lights", line = "6 days left", cocoon = "Frostlight", colour = Load.roblox.Color3.fromRGB(46, 116, 104) } }, 1 / 30)
	end
	local function run(seconds)
		for _ = 1, math.ceil(seconds * 30) do
			Load.clock += 1 / 30
			Panel.step(1 / 30)
			view()
			Tour.step({ now = Load.clock, dt = 1 / 30, save = save, me = 7, busy = busy, quiet = quiet, from = Vector2.new(room.X / 2, room.Y / 2), new = fresh_ })
		end
	end
	local function draw(shot)
		if dir then
			Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
		end
	end
	local on = Draw.on(gui, "Pointer")
	local function press(b)
		Load.signalOf(b, "Activated"):Fire()
	end
	-- Everything about how it looks right now: nil, or what's wrong.
	local across, down = w / k, (h - 58) / k
	local function wrong(at, size)
		local card = on:FindFirstChild("Card")
		if not card then
			return "no card"
		end
		local a, b = Look.place(card)
		if a.X < 0 or a.Y < 0 or a.X + b.X > across or a.Y + b.Y > down then
			return string.format("card off the screen %d,%d %dx%d", a.X, a.Y, b.X, b.Y)
		end
		if at then
			if a.X < at.X + size.X and at.X < a.X + b.X and a.Y < at.Y + size.Y and at.Y < a.Y + b.Y then
				return string.format("card over it: %d,%d %dx%d on %d,%d %dx%d", a.X, a.Y, b.X, b.Y, at.X, at.Y, size.X, size.Y)
			end
			local ring, rs = Look.place(on.Ring)
			if not on.Ring.Visible or ring.X > at.X or ring.Y > at.Y or ring.X + rs.X < at.X + size.X or ring.Y + rs.Y < at.Y + size.Y or rs.X > size.X + 20 then
				return "the border's not round it"
			end
		end
		local him, his = Look.place(on.Him)
		if him.X + his.X / 2 < 0 or him.Y + his.Y / 2 < 0 or him.X + his.X / 2 > across or him.Y + his.Y / 2 > down then
			return "he's off the screen"
		end
		for _, o in card:GetDescendants() do
			if o:IsA("TextButton") and touch and (o.Size.X.Offset < 44 or o.Size.Y.Offset < 44) then
				return "too small to press"
			end
		end
		return Draw.words(gui, Look)
	end

	-- (That one isn't under his card.)
	local function wrong2(name_)
		local a, b = Look.place(on.Card)
		local at, size = Look.place(HomeHud.button(name_))
		return if a.X < at.X + size.X and at.X < a.X + b.X and a.Y < at.Y + size.Y and at.Y < a.Y + b.Y then "card over " .. name_ else nil
	end

	run(2)
	check(name .. ": nobody's shown round who hasn't asked", not Tour.on() and not gui.Pointer.Enabled)
	quiet = false
	Tour.begin()
	run(1)
	check(name .. ": he finishes what he's saying first", not Tour.on())
	quiet = true
	run(0.2)
	check(name .. ": then off he flies", Tour.on() and gui.Pointer.Enabled and on:FindFirstChild("Card") == nil)
	draw("tour-fly")
	run(1.5)
	local short, bad, seen = true, nil, 0
	for n, stop in Book.TOUR do
		if stop.menu ~= "Shop" then
			local b = HomeHud.button(stop.menu)
			local at, size = Look.place(b)
			bad = bad or wrong(at, size)
			seen += if Pointer.peek().ask and Pointer.peek().ask.say == stop.press then 1 else 0
			draw("tour-" .. n .. "a")
			-- (Pressed: through him, and through the border.)
			press(b)
			run(1.8)
			local what = if stop.at then Panel.find(stop.at) else nil
			if stop.at and not what then
				bad = bad or "nothing called " .. stop.at .. " in " .. stop.menu
			end
			local at2, size2 = nil, nil
			if what then
				at2, size2 = Look.place(what)
			end
			bad = bad or (function()
				local say = wrong(at2, size2)
				return say and stop.menu .. ": " .. say
			end)()
			seen += if Panel.current() == stop.menu and Pointer.peek().ask.say == stop.inside then 1 else 0
			draw("tour-" .. n .. "b")
			press(on.Card.Key)
			run(1.8)
		end
		short = short and select(2, string.gsub(stop.press, "%S+", "")) <= 8 and select(2, string.gsub(stop.inside, "%S+", "")) <= 9
	end
	check(name .. ": each button in turn, then the thing that matters in what it opens, pointed out and not covered", bad == nil and seen == 10, (bad or "") .. " " .. seen)
	check(name .. ": in a very few words", short)
	check(name .. ": with nothing for sale, nothing's said about the shop", Tour.peek().part == "bye" and Panel.current() == nil, Tour.peek().part)
	local at, size = Look.place(HomeHud.button("Play"))
	check(name .. ": ...and last, PLAY", wrong(at, size) == nil and Pointer.peek().ask.say == Book.TOUR_END, wrong(at, size))
	draw("tour-end")
	press(on.Card.Key)
	run(1.5)
	check(name .. ": then he's gone, and the server knows they've had it", not Tour.on() and not gui.Pointer.Enabled and kept[1] == "tour" and #kept == 1)

	-- With the shop open for business.
	for _, item in Products.list do
		item.product = 1000
	end
	Tour.begin()
	run(1.5)
	for _ = 1, 5 do
		press(HomeHud.button(Tour.peek().stops[Tour.peek().k].menu))
		run(0.8)
		-- (Closing the menu is as good as Next.)
		Panel.close()
		run(1.2)
	end
	local shop = HomeHud.button("Shop")
	check(name .. ": closing a menu goes on to the next; and the shop's there when it is", shop ~= nil and Pointer.peek().ask.say == Book.TOUR[6].press)
	press(shop)
	run(1.6)
	check(name .. ": ...where he says it's only extras, and points at nothing to buy", string.find(Pointer.peek().ask.say, "don't need", 1, true) ~= nil and not on.Ring.Visible and wrong() == nil, wrong())
	draw("tour-6b")
	-- Out of the way of everything else.
	busy = true
	run(0.1)
	check(name .. ": anything more important, and he's out of the way at once", not gui.Pointer.Enabled)
	busy = false
	Panel.close()
	run(2)
	Tour.away()
	run(1.5)
	-- Sent off half way.
	Tour.begin()
	run(1.6)
	check(name .. ": there's always a way to skip it", on.Card:FindFirstChild("Away") ~= nil and on.Card.Away.Face.Does.Text == "Skip")
	Menus.open("Calendar")
	run(0.2)
	check(name .. ": they can do something else first", Tour.on() and not gui.Pointer.Enabled)
	Panel.close()
	run(2)
	press(on.Card.Away)
	run(1.2)
	check(name .. ": skipped is skipped", not Tour.on() and not gui.Pointer.Enabled)
	Tour.begin()
	run(60)
	check(name .. ": ignored, he leaves them to it", not Tour.on())

	-- After that.
	save.orin.tour = true
	run(120)
	check(name .. ": he doesn't come back by himself", not Tour.on())
	-- (Something he has suggested, and they've said "show me": just the one thing.)
	Menus.open("Weapons")
	run(0.5)
	Menus.choose("Squeaker")
	Tour.point("Weapons", "Stage/Get", "This one! What do you think?")
	run(1.6)
	check(name .. ": ...asked to show them something: there it is, picked out", Panel.current() == "Weapons" and Panel.find("Stage/Name").Text == "Squeaky Hammer" and Pointer.peek().ask.say == "This one! What do you think?" and wrong(Look.place(Panel.find("Stage/Get"))) == nil, wrong(Look.place(Panel.find("Stage/Get"))))
	draw("nudge-b")
	press(on.Card.Key)
	run(1)
	Panel.close()
	run(1)
	check(name .. ": ...and he's off again", not Tour.on() and not gui.Pointer.Enabled)
	for _, item in Products.list do
		item.product = 0
	end
	-- The short way round, for somebody new: he comes by himself, there's nothing to press, and it's quick.
	Tour.reset()
	table.clear(kept)
	fresh_ = "buttons"
	busy = true
	run(2)
	check(name .. ": somebody new: not while there's something else on the screen", not Tour.on())
	busy = false
	run(0.3)
	check(name .. ": ...and till he's there, nothing else is said to be next", Tour.naming())
	do
		local seen_, order, bad_, from = {}, {}, nil, Load.clock
		for _ = 1, 40 * 10 do
			run(0.1)
			local a = Pointer.peek().ask
			if not Tour.on() and #order > 0 then
				break
			elseif a and on:FindFirstChild("Card") and not seen_[a.say] then
				seen_[a.say] = true
				run(0.5) -- (it's still opening)
				for _, stop in Book.QUICK do
					if stop.say == a.say then
						table.insert(order, stop.menu)
						bad_ = bad_ or wrong(Look.place(HomeHud.button(stop.menu))) or wrong2("Play")
						draw("quick-" .. stop.menu)
					end
				end
			end
		end
		local there = {}
		for _, stop in Book.QUICK do
			-- (Codes was there before any of them: he leaves that for the second time.)
			if HomeHud.button(stop.menu) and stop.menu ~= "Codes" then
				table.insert(there, stop.menu)
			end
		end
		fresh_ = nil
		check(name .. ": every button there is, by name, with nothing covered", bad_ == nil and #there >= 5 and table.concat(order, " ") == table.concat(there, " "), (bad_ or "") .. " " .. table.concat(order, " "))
		check(name .. ": ...in a couple of seconds each, by himself", (Load.clock - from) / #order < 3.4, (Load.clock - from) / #order)
		check(name .. ": ...and the server knows he's done it", not Tour.on() and kept[1] == "buttons" and #kept == 1, table.concat(kept, " "))
	end
	do
		-- (And the second time: whatever he hasn't had a word to say about yet.)
		table.clear(kept)
		fresh_ = "buttons2"
		local codes = false
		for _ = 1, 20 * 10 do
			run(0.1)
			local a = Pointer.peek().ask
			codes = codes or (Tour.on() and a ~= nil and string.find(a.say, "CODES!") ~= nil)
			if kept[1] then
				break
			end
		end
		fresh_ = nil
		check(name .. ": ...Codes, that's been there all along, he tells them about the second time", codes and kept[1] == "buttons2", tostring(codes) .. " " .. table.concat(kept, " "))
	end
	Tour.reset()
	fresh_ = "buttons"
	run(2)
	press(HomeHud.button("Goals"))
	run(0.6)
	check(name .. ": pressed one? Then that's what they wanted, and he's off", Panel.current() == "Goals" and not Tour.on())
	Panel.close()
	Tour.reset()
	table.clear(kept)
	run(2)
	Tour.left()
	run(0.1)
	check(name .. ": off to a battle in the middle of it: gone, and the rest of them keep", not Tour.on() and #kept == 0)
	fresh_ = nil
	-- (As if they'd just arrived, for the next screen.)
	Tour.reset()
	Pointer.unmount()
	HomeHud.unmount()
	gui:Destroy()
end
Look.scale = 1
if dir then
	Draw.pictures(dir)
end
Load.done()
