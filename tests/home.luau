-- The screens at home, on a computer, a phone and a tablet: money, cocoons, menus, a cocoon opening,
-- the elevator doors. lune run tests/home.luau [folder] also writes each screen for drawing.
local Load = require("./load")
local process = require("@lune/process")
local Draw = require("./draw")
local check = Load.check
-- (The real product numbers are tried in server; here things go on sale one by one.)
for _, item in Load.module("src/shared/Products").list do
	item.product = 0
end
local Look = Load.module("src/client/UI/Look")
local Instance, CFrame = Load.Instance, Load.CFrame
local Vector2 = Load.roblox.Vector2
local HomeHud = Load.module("src/client/UI/HomeHud")
local Menus = Load.module("src/client/UI/Menus")
local Panel = Load.module("src/client/UI/Panel")
local Toasts = Load.module("src/client/UI/Toasts")
local Herald = Load.module("src/client/UI/Herald")
local Doors = Load.module("src/client/UI/Doors")
local Reveal = Load.module("src/client/Controllers/Reveal")
local Economy = Load.module("src/shared/Economy")
local Pets = Load.module("src/shared/Pets")
local Plot = Load.module("src/shared/Plot")
local dir = process.args[1]

local asked = {}
Menus.ask = function(what, about)
	table.insert(asked, { what, about })
end

Load.clock = 1798171200 + 9 * 3600 -- (the 25th of December 2026)
local pets, found = {}, {}
for n, pet in Pets.list do
	if pet.id ~= "peacock" and (n % 2 == 1 or n < 5) then
		table.insert(pets, { uid = n, id = pet.id, level = n % 3 + 1, finish = if n == 3 or n == 13 then "Gold" elseif n == 9 then "Starlit" else nil })
		found[pet.id] = 1
	end
end
local save = {
	money = 12450, earned = 40000, pad = 0, pets = pets, hatching = {}, queue = {}, spaces = 7, buddy = 0,
	levels = { speed = 2, strength = 1, power = 0, grip = 3 }, weapons = { Bat = true, Glove = true }, weapon = "Glove",
	found = found, seasons = { winter2026 = { won = 9, got = 1, day = true, told = true } }, abilities = { Dash = true, Shield = true, Repel = true }, slots = { "Shield", "Dash" }, stars = 1, goals = { day = 20812, did = { Play = 2, Grab = 4, Open = 2, Hits = 25, Outs = 1, Hold = 41, Win = 1, Best = 1 }, paid = { Open = true, Hits = true }, gift = false }, styles = { Mist = true, Skyline = true, Motes = true }, trail = "Skyline", aura = "", wings = "", crown = "", vespera = { paid = 0, dust = 0, wins = 0, best = 0, day = 0, extra = 0 }, won = 9, opened = 9, rides = 12, step = 0, extra = 2, rush = 0, orin = {}, settings = { music = 0.6, sounds = 1, calm = false, tips = true },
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
	local thin, tiny = nil, nil
	local function sweep(shot)
		if string.sub(shot, 1, 5) == "owner" then
			return -- (packed tighter: nobody but the owner ever sees it)
		end
		for _, d in gui:GetDescendants() do
			if d:IsA("TextButton") and touch and d.Visible and d.Size.Y.Scale == 0 and (d.Size.Y.Offset < 44 or (d.Size.X.Scale == 0 and d.Size.X.Offset < 44)) then
				thin = thin or shot .. ": " .. d:GetFullName() .. " " .. tostring(d.Size)
			elseif d:IsA("TextLabel") and d.TextSize < 13 and d.TextSize > 3 and #d.Text > 0 then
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
			money = 12450, income = 38, fare = 50, waiting = 0, canSkip = false, alert = false,
			friends = 2, boost = 1.3, goals = { done = 1, of = 3 }, owner = true, shop = true, event = { name = "Vespera", line = "Group gathering!" },
			season = { name = "Winter Lights", line = "6 days left", cocoon = "Frostlight", colour = Load.roblox.Color3.fromRGB(46, 116, 104) },
			nests = { { rarity = "Rare", left = 0 }, { rarity = "Common", left = 34 }, { rarity = "Epic", left = 512 } },
		}
		for k, x in over do
			v[k] = x
		end
		for _ = 1, 60 do
			HomeHud.update(v, 1 / 30)
		end
	end
	view({ nests = { { rarity = "Common", left = 7 } }, money = 0, income = 0, fare = 0, goal = "Your first cocoon opens in 0:07", canSkip = true, simple = true, prompt = { title = "Common cocoon", note = "0:07", ready = false } })
	check(name .. ": a new player: no money, a free ride, one thing to do", home.Money.Amount.Text == "$0" and home.Play.Face.Fare.Text == "Free ride" and home.Goal.Visible and home.Goal.Skip.Visible)
	check(name .. ": the cocoon beside them says how long", home.Use.Visible and home.Use.Face.Title.Text == "Common cocoon" and home.Use.Face.Price.Text == "0:07")
	check(name .. ": ...and only the menus that are any use yet", home.Menus.Pets.Visible and home.Menus.Guide.Visible and home.Menus.Settings.Visible and not home.Menus:FindFirstChild("Style").Visible and not home.Menus.Goals.Visible and not home.Menus.Weapons.Visible)
	draw("first")
	view({ goal = "Next: Slap Hand  $450 / $2.5K", ready = { n = 3, of = 8, left = 44.2 } })
	check(name .. ": three up there waiting: how many, and how long there is to join them", home.Ready.Visible and home.Ready.Who.Text == "3 of 8 ready" and home.Ready.When.Text == "Starts in 0:45")
	draw("ready")
	view({ ready = { n = 2, of = 8, left = 60, on = true } })
	check(name .. ": ...or fighting, with room for more", home.Ready.Who.Text == "2 fighting" and home.Ready.When.Text == "Jump in now!")
	view({ prompt = { title = "Train speed", price = 150, ready = true }, alert = true })
	check(name .. ": nobody up there: nothing said", not home.Ready.Visible)
	check(name .. ": money, income, cocoons and their time", home.Money.Amount.Text == "$12.4K" and home.Money.Income.Text == "+$38 a second" and home.Nests.Egg1.Time.Text == "Open!" and home.Nests.Egg3.Time.Text == "8:32")
	check(name .. ": ...what a machine costs, and no line when there's nothing to say", home.Use.Face.Price.Text == "$150" and not home.Goal.Visible and home.Menus.Pets.Dot.Visible)
	check(name .. ": at home there's no button to go home, and nothing to pay for by a machine", not home.Menus.Base.Visible and not home.Rush.Visible)
	view({ away = true, prompt = { title = "Epic cocoon", note = "8:32", ready = false, rush = "Hatch now: 59 Robux" } })
	draw("wait")
	local pressed_ = {}
	HomeHud.onButton = function(what)
		table.insert(pressed_, what)
	end
	Load.signalOf(home.Menus.Base, "Activated"):Fire()
	Load.signalOf(home.Rush, "Activated"):Fire()
	check(name .. ": away from it there is, and by a cocoon with a wait, a way to end it at Roblox's price", home.Menus.Base.Visible and home.Rush.Face.Does.Text == "Hatch now: 59 Robux" and pressed_[1] == "Base" and pressed_[2] == "Rush")
	view({ prompt = { title = "Train speed", price = 150, ready = true }, alert = true, away = true })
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
	Herald.show({ title = "Golden Eclipse Wolf", line = "SomebodyWithALongName just hatched one! 1 in 330,000", colour = Palette.Rarity.Celestial.main, pet = "eclipse", finish = "Gold" })
	Herald.show({ title = "Frostlight cocoon!", line = "Limited: a pet you can only win in season.", colour = Palette.Rarity.Frostlight.main, cocoon = "Frostlight" })
	Herald.step(1 / 30, true)
	check(name .. ": a notice waits while something else has the screen", Draw.on(gui, "Herald"):FindFirstChild("Notice") == nil and not gui.Herald.Enabled)
	for _ = 1, 14 do
		Herald.step(1 / 30)
	end
	draw("herald")
	local n = Draw.on(gui, "Herald").Notice
	local wide = n.Size.X.Offset - n.Title.Position.X.Offset - 14
	check(name .. ": ...then says who has what, all of it on the card", n.Title.Text == "Golden Eclipse Wolf" and #n.Title.Text * n.Title.TextSize * 0.56 <= wide + 1 and #n.Line.Text * n.Line.TextSize * 0.54 <= wide * (n.Line.Size.Y.Offset // n.Line.TextSize) and n.Line.TextSize >= 12, n.Line.TextSize .. " " .. wide)
	for _ = 1, 80 do
		Herald.step(1 / 30)
	end
	draw("herald2")
	check(name .. ": ...one at a time", Draw.on(gui, "Herald").Notice.Title.Text == "Frostlight cocoon!")
	for _ = 1, 140 do
		Herald.step(1 / 30)
	end
	check(name .. ": ...and is gone", Draw.on(gui, "Herald"):FindFirstChild("Notice") == nil)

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
	check(name .. ": the pet book: every rarity, with the odds of each pet", body():FindFirstChild("Celestial") ~= nil and body():FindFirstChild("Frostlight") == nil and body().Mythic.Chance.Text:sub(1, 8) == "1 in 667" and string.find(body().Rare.Pet1.Odds.Text, "%%") ~= nil and math.abs(total - 1) < 1e-6)
	Menus.tab("Special")
	draw("special")
	check(name .. ": ...and a page for the ones that only come with a season, or from Vespera: all of them, and when", body():FindFirstChild("Special16") ~= nil and body():FindFirstChild("Special17") == nil and body().Special1.When.Text == "On now!" and string.find(body().Special16.When.Text, "%%") ~= nil and string.find(body().Special2.When.Text, " -\n", 1, true) ~= nil)
	open("Weapons", "weapons")
	check(name .. ": weapons: in hand, owned, for sale", body().Glove.Get.Face.Does.Text == "In hand" and body().Bat.Get.Face.Does.Text == "Use" and string.sub(body().Pan.Get.Face.Does.Text, 1, 1) == "$")
	open("Abilities", "abilities")
	check(name .. ": abilities: what each does, what it costs, and which slot yours are in", body().Decoy.Get.Face.Does.Text == "$32K" and body().Shield.Slot1.Face.Does.Text == "Slot 1" and body().Repel:FindFirstChild("Get") == nil and body().Helper.Line.Text ~= "")
	Load.signalOf(body().Repel.Slot2, "Activated"):Fire()
	Load.signalOf(body().Decoy.Get, "Activated"):Fire()
	check(name .. ": ...a press asks for it", asked[#asked - 1][1] == "ability" and asked[#asked - 1][2].name == "Repel" and asked[#asked - 1][2].slot == 2 and asked[#asked][2].name == "Decoy")
	open("Style", "trails")
	check(name .. ": trails: worn, owned, for sale", body().Skyline.Get.Face.Does.Text == "Take off" and body().Mist.Get.Face.Does.Text == "Wear" and body().Royal.Get.Face.Does.Text == "$90K")
	Menus.tab("Auras")
	draw("auras")
	check(name .. ": auras", body().Motes.Get.Face.Does.Text == "Wear" and body().Crowned.Get.Face.Does.Text == "$180K" and body():FindFirstChild("Mist") == nil and body().Halo.Get.Face.Does.Text == "9/250 wins")
	-- (For Robux: nowhere to be seen until it's on sale, then at whatever price Roblox says.)
	check(name .. ": nothing's for sale for Robux until it's set up", body():FindFirstChild("Emerald") == nil)
	Menus.robux = function(product)
		return if product == 5 then 149 else nil
	end
	Load.module("src/shared/Products").byId.Emerald.product = 5
	Menus.tab("Mine")
	Menus.tab("Auras")
	if not body():FindFirstChild("Emerald") then
		Load.signalOf(body().Next, "Activated"):Fire() -- (it's on the next page)
	end
	draw("robux")
	local sale = body():FindFirstChild("Emerald")
	check(name .. ": ...then it is, at the price Roblox gives", sale ~= nil and sale.Get.Face.Does.Text == "149 Robux")
	Load.signalOf(sale.Get, "Activated"):Fire()
	check(name .. ": ...and a press asks the server", asked[#asked][1] == "buy" and asked[#asked][2] == "Emerald")
	Load.module("src/shared/Products").byId.Emerald.product = 0
	Menus.tab("Mine")
	Menus.tab("Auras")
	local before = #asked
	Load.signalOf(body().Halo.Get, "Activated"):Fire()
	check(name .. ": ...and one that's earned can't be bought", #asked == before)
	open("Calendar", "calendar")
	local on = body()
	check(name .. ": what's on: the pet, how long is left, what winning earns", on.Hero.Name ~= "" and on.Left.Text.Text == "6 days left" and on.Title.Text == "Winter Lights" and on.Goal1.Bar.Text.Text == "Yours!" and on.Goal2.Bar.Text.Text == "9 / 15 wins" and on.Goal3.Bar.Text.Text == "9 / 40 wins", on.Left.Text.Text .. " " .. on.Goal2.Bar.Text.Text)
	Menus.tab("Codes")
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
		powers = { fly = true, run = 2, jump = 1, size = 1, hidden = false },
		forced = true,
		drops = 0,
		banned = { { id = 9, name = "Somebody" } },
	}, false)
	local shelf = Load.dm:GetService("ReplicatedStorage"):FindFirstChild("Party") or Instance.new("Folder")
	shelf.Name = "Party"
	shelf.Parent = Load.dm:GetService("ReplicatedStorage")
	shelf:SetAttribute("money", 2)
	shelf:SetAttribute("moneyTo", Load.clock + 5000 + 725)
	open("Owner", "owner")
	local function press(b)
		Load.signalOf(b, "Activated"):Fire()
	end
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
	press(body().Page.size.Pick4)
	check(name .. ": ...four times the size", wants[#wants].act == "power" and wants[#wants].what == "size" and wants[#wants].value == 4)
	press(body().PageSpeak)
	draw("owner-speak")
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
	Menus.tab("Stars")
	Menus.draw(true)
	draw("stars")
	check(name .. ": stars: what the next one gives, what it takes, and that it isn't time yet", body().Title.Text == "Evolve to Star 2" and body().Evolve.Face.Does.Text == "Training: 6 of 40 levels" and body().Now.Star.Text == "Star 1 of 10" and body().Now.Lift.Text == "Pets earn +25%")
	press(body().Evolve)
	check(name .. ": ...and pressing it then does nothing", asked[#asked][1] ~= "evolve")
	local was, had = save.levels, save.money
	save.levels, save.money = { speed = 10, strength = 10, power = 10, grip = 10 }, 2000000
	Menus.draw(true)
	draw("stars-ready")
	press(body().Evolve)
	check(name .. ": with everything trained it asks twice, and says what it costs you", asked[#asked][1] ~= "evolve" and string.find(body().Evolve.Face.Does.Text, "back to 0") ~= nil)
	press(body().Evolve)
	check(name .. ": ...then asks the server", asked[#asked][1] == "evolve")
	save.levels, save.money = was, had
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
	-- The Robux shop: not there until something's on sale, or it's the owner looking.
	local Products = Load.module("src/shared/Products")
	save.extra = 0
	check(name .. ": no Robux shop with nothing in it", not Menus.selling())
	Menus.owner = true
	open("Shop", "shopOwner")
	check(name .. ": the owner sees it before that, and can try things", Menus.selling() and body().Moon.GetMoon.Face.Does.Text == "Try it free" and body().Freeze:FindFirstChild("GetFreeze") ~= nil and (function()
		Menus.tab("Boosts")
		local ok = body().Time.GetTime5.Face.Does.Text == "5: free" and body():FindFirstChild("Hatch") ~= nil
		Menus.tab("Mine")
		return ok
	end)())
	Menus.owner = false
	local price = { 599, 799, 699, 999, 1499, 49, 199, 59, 249, 99, 149 }
	for k, item in Products.list do
		item.product = 900 + k
	end
	Menus.robux = function(product)
		return price[product - 900]
	end
	save.extra, save.weapons.Moon, save.abilities.Guard = 3, true, true
	Menus.draw(true)
	draw("shop")
	check(name .. ": on sale: at the price Roblox gives, and what's yours is ready to use", Menus.selling() and body().Storm.GetStorm.Face.Does.Text == "799 Robux" and body().Freeze.GetFreeze.Face.Does.Text == "1,499 Robux" and body().Moon.Use.Face.Does.Text == "Use" and body().Guard.Slot2.Face.Does.Text == "Slot 2", body().Freeze.GetFreeze.Face.Does.Text)
	Load.signalOf(body().Storm.GetStorm, "Activated"):Fire()
	check(name .. ": ...a press asks the server", asked[#asked][1] == "buy" and asked[#asked][2] == "Storm")
	check(name .. ": ...with no small print under it", body():FindFirstChild("Note") == nil)
	-- What's used up.
	save.hatching = { { nest = 1, rarity = "Epic", opens = Load.clock + 5000 + 512, of = 512 } }
	Menus.tab("Boosts")
	check(name .. ": Hatch Now isn't shown where Roblox doesn't allow it", body():FindFirstChild("Hatch") == nil and body().Time.Wait.Text == "You have 3")
	Menus.rush = function()
		return true
	end
	Menus.draw(true)
	draw("shopBoosts")
	Load.signalOf(body().Time.GetTime5, "Activated"):Fire()
	Load.signalOf(body().Hatch.GetHatch, "Activated"):Fire()
	check(name .. ": boosts: more time, and an end to the wait, at the price Roblox gives", asked[#asked - 1][2] == "Time5" and asked[#asked][1] == "buy" and asked[#asked][2] == "Hatch" and body().Hatch.GetHatch.Face.Does.Text == "59 Robux" and string.find(body().Hatch.Wait.Text, "8:32", 1, true) ~= nil, body().Hatch.Wait.Text)
	save.rush = 1
	Menus.draw(true)
	Load.signalOf(body().Hatch.UseHatch, "Activated"):Fire()
	check(name .. ": ...one already paid for is used, not bought again", asked[#asked][1] == "rush")
	save.rush, save.hatching = 0, {}
	Menus.draw(true)
	local quiet = #asked
	Load.signalOf(body().Hatch.Nothing, "Activated"):Fire()
	check(name .. ": ...and nothing's sold with no cocoon waiting", #asked == quiet)
	Menus.rush = function()
		return false
	end
	Menus.tab("Looks")
	draw("shopLooks")
	local Seasons, now = Load.module("src/shared/Seasons"), Load.clock + 5000
	local season = Seasons.running(now).season
	check(name .. ": looks: the season's own, with its real last day, and two that stay", body()[season.extra].Get.Face.Does.Text == "249 Robux" and string.find(body()[season.extra].Say.Text, "Only sold until " .. Seasons.short(Seasons.running(now).to - 86400), 1, true) ~= nil and body().Velvet.Get.Face.Does.Text == "99 Robux", body()[season.extra].Say.Text)
	Load.signalOf(body()[season.extra].Get, "Activated"):Fire()
	check(name .. ": ...by what it is, not by a name the screen chose", asked[#asked][2] == "Season")
	open("Weapons", "weaponsPremium")
	Menus.tab("Premium")
	draw("weaponsPremium")
	check(name .. ": premium ones have a page of their own: theirs to use, and the rest with a price", body().Moon.Get.Face.Does.Text == "Use" and body():FindFirstChild("Bat") == nil and body().Storm.Get.Face.Does.Text == "799 Robux")
	Load.signalOf(body().Storm.Get, "Activated"):Fire()
	check(name .. ": ...bought from there too", asked[#asked][1] == "buy" and asked[#asked][2] == "Storm")
	open("Abilities", "abilitiesPremium")
	check(name .. ": ...powers too, and the others are where they were", body():FindFirstChild("Dash") ~= nil and body():FindFirstChild("Guard") == nil)
	Menus.tab("Premium")
	draw("abilitiesPremium")
	check(name .. ": ...and the same for powers", body().Guard:FindFirstChild("Slot1") ~= nil and body().Freeze.GetFreeze.Face.Does.Text == "1,499 Robux")
	for _, item in Products.list do
		item.product = 0
	end
	open("Weapons")
	Menus.tab("Premium")
	check(name .. ": ...and what isn't on sale isn't shown", body():FindFirstChild("Moon") ~= nil and body():FindFirstChild("Storm") == nil)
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

	-- A cocoon opening.
	HomeHud.show(false)
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.new(0, 10, 0)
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
	run(1.4)
	check(name .. ": the cocoon first, with the words held back", not Draw.on(gui, "Reveal").Card.Visible and Reveal.running())
	run(3.6)
	check(name .. ": then the pet: its name, how rare, what it earns, the odds", Draw.on(gui, "Reveal").Card.Visible and Draw.on(gui, "Reveal").Card.Name ~= "" and string.find(Draw.on(gui, "Reveal").Card.Income.Text, "a second") ~= nil and string.find(Draw.on(gui, "Reveal").Card.Odds.Text, "%%") ~= nil and Draw.on(gui, "Reveal").New.Visible)
	draw("reveal")
	Reveal.skip()
	run(4.1)
	check(name .. ": a press carries on, and the camera is given back", over and not Reveal.running() and camera.CameraType.Name == "Custom")
	-- ...and skipped from the start.
	over, t = false, 0
	Reveal.start({ nest = 2, rarity = "Common", id = "pup", uid = 8, new = false, out = true }, Plot.frame(1))
	run(0.2)
	Reveal.skip()
	run(1.2)
	Reveal.skip()
	run(1.3)
	check(name .. ": anyone in a hurry can skip the lot", over)
	-- ...and one that turns to gold.
	over, t = false, 0
	Reveal.start({ nest = 2, rarity = "Mythic", id = "phoenix", uid = 9, new = true, out = true, finish = "Gold" }, Plot.frame(1))
	run(2.4)
	check(name .. ": a rare one takes its time", not Draw.on(gui, "Reveal").Card.Visible)
	run(3.8)
	local plain = Draw.on(gui, "Reveal").Card.Name
	check(name .. ": first the pet...", Draw.on(gui, "Reveal").Card:FindFirstChild("Name").Text == "Dawn Phoenix")
	draw("reveal-plain")
	run(5.2)
	check(name .. ": ...then it turns to gold, and says how rare that is", Draw.on(gui, "Reveal").Card:FindFirstChild("Name").Text == "Golden Dawn Phoenix" and string.find(Draw.on(gui, "Reveal").Card.Rarity.Text, "1 in 38,000", 1, true) ~= nil, Draw.on(gui, "Reveal").Card.Rarity.Text)
	draw("reveal-gold")
	run(14)
	check(name .. ": ...and goes by itself", over and plain ~= nil)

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
	Doors.begin("SNATCH A COCOON")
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
	check("whatever the size of the screen, there's room for what goes on it", cramped == nil, cramped)
	check("on a computer, nothing of the home screen is under the chat", low == nil, low)
end
if dir then
	Draw.pictures(dir)
end
Load.done()
