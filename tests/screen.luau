-- What the screen says and shows at each moment, on a computer, a phone and a tablet; and where a
-- character's arms go. lune run tests/screen.luau [folder] also writes each screen for drawing.
local Load = require("./load")
local process = require("@lune/process")
local Draw = require("./draw")
local check = Load.check
local Look = Load.module("src/client/UI/Look")
local Instance, Vector3, CFrame = Load.Instance, Load.Vector3, Load.CFrame
local Vector2 = Load.roblox.Vector2
local Hud = Load.module("src/client/UI/Hud")
Load.module("src/client/UI/Menus") -- (it lends the Hud its pictures of pets)
local Poses = Load.module("src/client/Controllers/Poses")
local Config = Load.module("src/shared/Config")
local dir = process.args[1]
-- (...and with `sheets` after it: as it'll be once every picture sheet is uploaded.)
if process.args[2] == "sheets" then
	for name, sheet in Load.module("src/shared/Art").sheets do
		sheet.id = ({ Icons = 1, Gear = 2, Season = 4, Style = 5, Pets1 = 7, Pets2 = 8, More = 9 })[name]
	end
end

local COCOONS = {
	{ id = 1, rarity = "Rare", state = "held", holder = "Bot Pip", mine = false },
	{ id = 2, rarity = "Common", state = "untouched", mine = false },
	{ id = 3, rarity = "Legendary", state = "loose", mine = false },
	{ id = 4, rarity = "Uncommon", state = "held", holder = "Bot Zuzu", mine = false },
}
local function cocoons(mine)
	local list = {}
	for k, o in COCOONS do
		local c = table.clone(o)
		if k == mine then
			c.state, c.holder, c.mine = "held", "Ava", true
		end
		table.insert(list, c)
	end
	return list
end
local function view(over)
	-- (Best and did only come with results.)
	local v = {
		phase = "Fight",
		left = 64.2,
		playing = true,
		cocoons = cocoons(),
		weapon = "Bat",
		health = 100,
		cooldowns = { Boost = { left = 0, of = 12 }, Shove = { left = 0, of = 6 } },
		boosting = false,
	}
	for k, x in over do
		v[k] = x
	end
	return v
end

for _, device in Draw.devices do
	local name, w, h, touch = device[1], device[2], device[3], device[4]
	local k, room = Look.fit(Vector2.new(w, h), touch)
	Look.scale = k
	local gui = Instance.new("PlayerGui")
	Hud.mount(gui, touch, room)
	local root = Draw.on(gui, "Fight")
	local function at(path)
		local here = root
		for part in string.gmatch(path, "[^/]+") do
			here = here:FindFirstChild(part)
		end
		return here
	end
	local function text(path)
		return at(path).Text
	end
	local shy = nil
	local tallest = nil
	local function show(shot, over)
		-- (Long enough for anything on its way in to have arrived.)
		for _ = 1, 40 do
			Hud.update(view(over), 1 / 30)
		end
		shy = shy or Draw.words(gui, Look)
		-- (The results, however much there is to say, from top to bottom: on the screen.)
		local card = at("Results")
		if over.results then
			local size = card.Size.Y.Offset * card:FindFirstChildOfClass("UIScale").Scale
			local high = room.Y - 58 / Look.scale
			local middle = high / 2 + card.Position.Y.Offset
			local gap = math.min(middle - size / 2, high - middle - size / 2)
			if gap < 4 then
				tallest = tallest or shot .. " " .. gap
			end
		end
		if dir then
			Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
		end
	end
	local function button(b)
		return at(if touch then b else "Keys/" .. b)
	end

	-- Waiting for a round.
	do
		local pressed, was = {}, Hud.onButton
		Hud.onButton = function(what)
			table.insert(pressed, what)
		end
		local function wait_(shot, over)
			over.phase, over.playing, over.cocoons = "Break", false, {}
			show(shot, over)
		end
		wait_("wait-alone", { left = 83, ready = 1, here = 8, votes = 0, need = 1 })
		check(name .. ": waiting alone: how many are ready, how long, and a way to start now", text("Top/Clock/Time") == "1:23" and text("Top/Line") == "1 of 8 players ready. More players, faster start!" and at("Top/Start").Visible and text("Top/Start/Face/Does") == "START NOW" and string.find(text("Top/Start/Face/Line"), "fight bots") ~= nil)
		check(name .. ": ...pressed: once, however many times", Hud.start() and Hud.start() and #pressed == 1 and pressed[1] == "Start", #pressed)
		wait_("wait-go", { left = 3, ready = 1, here = 8, votes = 1, need = 1, voted = true })
		check(name .. ": ...and it goes, with no button left behind", text("Top/Line") == "Here we go!" and not at("Top/Start").Visible and not Hud.start())
		wait_("wait-vote", { left = 41, ready = 3, here = 8, votes = 1, need = 2 })
		check(name .. ": with others: it's a vote, and what it's at", text("Top/Start/Face/Does") == "VOTE TO START" and string.sub(text("Top/Start/Face/Line"), 1, 12) == "1 of 2 votes", text("Top/Start/Face/Line"))
		wait_("wait-voted", { left = 41, ready = 4, here = 8, votes = 2, need = 3, voted = true })
		check(name .. ": ...yours is in", text("Top/Start/Face/Does") == "VOTED!" and text("Top/Start/Face/Line") == "2 of 3 votes")
		wait_("wait-all", { left = 3, ready = 8, here = 8, votes = 0, need = 5 })
		check(name .. ": everybody's here", text("Top/Line") == "Everyone's here! Get ready!" and not at("Top/Start").Visible)
		Hud.onButton = was
	end
	show("look", { phase = "Look", left = 2.4 })
	check(name .. ": looking: the clock, what to do, and what's in the arena", text("Top/Clock/Time") == "0:03" and text("Top/Line") == "Pick a cocoon to go for!" and text("Top/Cocoons/Cocoon1/Who") == "Bot Pip" and text("Top/Cocoons/Cocoon2/Who") == "Common")
	check(name .. ": ...and three, two, one, large", at("Big").Visible and text("Big") == "3")
	Hud.update(view({ left = 89.8 }))
	check(name .. ": go!", text("Big") == "STEAL!")
	local where = { title = "The Observatory", line = "An open middle, and long terraces above it" }
	show("intro", { phase = "Look", left = 3.3, round = 4, rivals = 3, twist = "Charged", place = where, cocoons = cocoons() })
	check(name .. ": a round begins: which one, where, and what's different", at("Intro").Visible and text("Intro/Round") == "Round 4   ·   Sharp rivals: +20% money" and text("Intro/Place") == "The Observatory" and at("Intro/Twist").Visible and text("Intro/Twist/Name") == "Full Charge" and not at("Intro/Line").Visible)
	show("intro-storm", { phase = "Look", left = 3.3, round = 6, storm = true, place = where })
	check(name .. ": ...in a Cocoon Storm, that; and with a twist as well, both", at("Intro/Twist").Visible and text("Intro/Twist/Name") == "Cocoon Storm" and text("Intro/Twist/Line") == "Two great cocoons this round")
	show("intro-both", { phase = "Look", left = 3.3, round = 7, rivals = 3, storm = true, twist = "Charged", place = where })
	check(name .. ": (both)", text("Intro/Round") == "Round 7   ·   Cocoon Storm!" and text("Intro/Twist/Name") == "Full Charge")
	show("intro-try", { phase = "Look", left = 3.3, round = 12, rivals = 3, trying = "Storm", place = where })
	check(name .. ": ...one round with a weapon that's sold: said as it begins, and beside the clock", text("Intro/Round") == "Round 12   ·   FREE TRY: Storm Hammer, this round only" and at("Top/Clock/Twist").Visible)
	show("intro-comeback", { phase = "Look", left = 3.3, round = 9, rivals = 3, comeback = 75, place = where })
	check(name .. ": ...somebody who's lost and lost is told what they've got for it", text("Intro/Round") == "Round 9   ·   COMEBACK! You're 75% stronger")
	show("intro-plain", { phase = "Look", left = 3.3, round = 5, place = where })
	check(name .. ": ...or a plain one, with a word about the place", text("Intro/Round") == "Round 5" and at("Intro/Line").Visible and not at("Intro/Twist").Visible and not at("Top/Clock/Twist").Visible)
	show("intro-count", { phase = "Look", left = 1.6, twist = "Charged", place = where, cocoons = cocoons() })
	do
		local big, intro = at("Big"), at("Intro")
		local low = big.Position.Y.Offset + big.TextSize * at("Big"):FindFirstChildOfClass("UIScale").Scale / 2
		check(name .. ": ...under the count", intro.Visible and big.Visible and intro.Position.Y.Offset >= low - 14, intro.Position.Y.Offset - low)
	end
	Hud.update(view({ phase = "Look", left = 0.4, twist = "Charged", place = where }))
	check(name .. ": ...gone before it's over", not at("Intro").Visible and at("Big").Visible)
	show("fight", { health = 62, weapon = "Slap", cooldowns = { Boost = { left = 7.2, of = 12 } } })
	check(name .. ": empty hands: grab one, with your health on screen", text("Top/Clock/Time") == "1:05" and text("Top/Line") == "Grab a cocoon!" and not at("You/Holding").Visible and text("You/Health/Number") == "62" and not at("Big").Visible)
	check(name .. ": the boost shows how long until it's back", button("Boost").Face.Wait.Text == "8" and math.abs(button("Boost").Face.Cover.Size.Y.Scale - 0.6) < 1e-6)
	check(name .. ": the attack button is your weapon", button("Hit").Does.Text == "Slap" and button("Hit").Face.Picture:GetAttribute("What") == "Slap")
	check(name .. ": no abilities, no buttons for them", not button("Ability1").Visible and not button("Ability2").Visible)
	show("abilities", { health = 88, weapon = "Glove", abilities = { { name = "Repel", left = 13.4, of = 22, on = false }, { name = "Shield", left = 25, of = 28, on = true } } })
	check(name .. ": two abilities: what each is, how long until it's back, lit while it lasts", button("Ability1").Visible and button("Ability1").Does.Text == "Repel" and button("Ability1").Face.Wait.Text == "14" and button("Ability2").Face.Picture:GetAttribute("What") == "Shield" and button("Ability2").UIStroke.Thickness > button("Ability1").UIStroke.Thickness)
	show("four", { health = 74, weapon = "Trout", abilities = { { name = "Hook", left = 0, of = 16, on = false }, { name = "Trap", left = 7.2, of = 24, on = false }, { name = "Swap", left = 0, of = 26, on = false }, { name = "Comet", left = 0, of = 34, on = false } } })
	local clear = true
	-- (On a touch screen each is a circle in the corner by its thumb; with keys they're in a row.)
	local round = { "Ability1", "Ability2", "Ability3", "Ability4", "Boost", "Hit", "Grab" }
	for k, one in round do
		clear = clear and button(one).Visible
		for n = k + 1, if touch then #round else 0 do
			local a, b = button(one), button(round[n])
			local function middle(o)
				return Vector2.new(o.Position.X.Offset + (0.5 - o.AnchorPoint.X) * o.Size.X.Offset, o.Position.Y.Offset + (0.5 - o.AnchorPoint.Y) * o.Size.Y.Offset)
			end
			clear = clear and (middle(a) - middle(b)).Magnitude >= (a.Size.X.Offset + b.Size.X.Offset) / 2 + 2
		end
	end
	check(name .. ": four abilities, four buttons, and none on top of another", clear)
	do
		local pet = { pet = "hamster", charge = 0.55, wants = false, left = 0, of = 7 }
		local four = { { name = "Hook", left = 0, of = 16, on = false }, { name = "Trap", left = 7.2, of = 24, on = false }, { name = "Swap", left = 0, of = 26, on = false }, { name = "Comet", left = 0, of = 34, on = false } }
		show("pet-filling", { abilities = four, unleash = pet })
		check(name .. ": their own pet's on a button, half awake", at("Unleash").Visible and text("Unleash/Does") == "Unleash" and at("Unleash"):GetAttribute("Level") == 55 and not at("Shine").Visible)
		pet.charge = 1
		show("pet-full", { abilities = four, unleash = pet, guide = { text = "Press it! Unleash your pet!", hot = true, button = "Unleash" } })
		check(name .. ": ...full: there's no missing it", at("Shine").Visible and text("Unleash/Does") == "UNLEASH!" and at("Unleash").Size.X.Offset > 85 and at("Unleash/CueRing").Visible, at("Unleash").Size.X.Offset)
		local free, big = true, at("Unleash")
		for _, one in { "Ability1", "Ability2", "Ability3", "Ability4", "Boost", "Hit", "Grab" } do
			local b = button(one)
			if touch then
				local gap = Vector2.new(b.Position.X.Offset - b.Size.X.Offset / 2 - big.Position.X.Offset + big.Size.X.Offset / 2, b.Position.Y.Offset - b.Size.Y.Offset / 2 - big.Position.Y.Offset + big.Size.Y.Offset / 2)
				free = free and gap.Magnitude >= (b.Size.X.Offset + big.Size.X.Offset) / 2 + 2
			end
		end
		free = free and (touch or (big.Position.X.Offset >= (7 * 78 - 10) / 2 + 6 and room.X / 2 + big.Position.X.Offset + big.Size.X.Offset <= room.X))
		check(name .. ": ...and it isn't on top of any other", free)
		pet.wants = true
		show("pet-next", { abilities = four, unleash = pet })
		check(name .. ": two giants out already: it says they're next", text("Unleash/Does") == "You're next!")
		pet.wants, pet.charge, pet.left = false, 0, 3.6
		show("pet-out", { abilities = four, unleash = pet })
		check(name .. ": it's out, and for how long", text("Unleash/Face/Wait") == "4" and not at("Shine").Visible)
		show("pet-none", { unleash = nil })
		check(name .. ": (nowhere but in a battle)", not at("Unleash").Visible)
	end
	local you, fourth = at("You"), button("Ability4")
	check(name .. ": ...nor over the health bar", not touch or room.X / 2 + you.Position.X.Offset + you.Size.X.Offset / 2 <= room.X + fourth.Position.X.Offset - fourth.Size.X.Offset)
	Hud.news("You", "Bot Zuzu", true)
	Hud.news("Bot Pip", "Ava", false)
	local crowd = cocoons()
	for k = 5, 8 do
		table.insert(crowd, { id = k, rarity = if k == 5 then "Celestial" else "Uncommon", state = "held", holder = "Bot Lulu", mine = false })
	end
	for _ = 1, 12 do
		Hud.update(view({ twist = "Nestful", cocoons = crowd }), 1 / 30)
	end
	if dir then
		Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-busy.json")
	end
	local wide = 0
	for k = 1, 8 do
		wide += at("Top/Cocoons/Cocoon" .. k).Size.X.Offset + 9
	end
	check(name .. ": the twist stays beside the clock, and eight cocoons still fit across", at("Top/Clock/Twist").Visible and text("Top/Clock/Twist/Name") == "Full Nest" and wide <= room.X, wide)
	check(name .. ": who knocked out whom, down the side", #at("Feed"):GetChildren() == 2)
	for _ = 1, 170 do
		Hud.update(view({}), 1 / 30)
	end
	check(name .. ": ...for a few seconds", #at("Feed"):GetChildren() == 0)
	show("near", { near = "Common", weapon = "Glove" })
	check(name .. ": close to one: exactly what to press", text("Top/Line") == (if touch then "Tap Grab!" else "Press E to grab it!"))
	local all = cocoons()
	for _, o in all do
		o.state, o.holder = "held", "Bot Mo"
	end
	Hud.update(view({ cocoons = all }))
	check(name .. ": every cocoon taken: go and take one", text("Top/Line") == "Hit a holder to shake it loose!")
	show("holding", { abilities = { { name = "Dash", left = 0, of = 12, on = false }, { name = "Shield", left = 0, of = 28, on = false } }, cocoons = cocoons(3), holding = { rarity = "Legendary", grip = 60, settled = 0 }, cooldowns = { Shove = { left = 3.2, of = 6 }, Boost = { left = 0, of = 12 } } })
	check(name .. ": holding: hold on, with your grip on screen", text("Top/Line") == "Hold it till the clock hits 0!" and at("You/Holding").Visible and math.abs(at("You/Holding/Bar/Fill").Size.X.Scale - 0.6) < 1e-6 and text("Top/Cocoons/Cocoon3/Who") == "You!")
	check(name .. ": the buttons say what they do with full hands", button("Hit").Does.Text == "Shove" and button("Hit").Face.Wait.Text == "4" and string.find(button("Grab").Does.Text, "drop") ~= nil)
	do
		local drop, before = button("Grab"), nil
		check(name .. ": ...and the one that puts it down is there, in a colour and with a picture of its own", drop.Visible and drop.Does.Text == "Hold to drop" and drop.Face.Picture:GetAttribute("What") == "Drop" and drop.Face.Cover.Size.Y.Scale == 0)
		before = drop.BackgroundColor3
		show("dropping", { cocoons = cocoons(3), holding = { rarity = "Legendary", grip = 60, settled = 0 }, dropping = 0.6 })
		check(name .. ": ...filling up while it's held down", math.abs(drop.Face.Cover.Size.Y.Scale - 0.6) < 1e-6)
		-- (New or not, hunted or not, at any moment of it.)
		local always = true
		for _, more in { { first = true, guide = { text = "They want it!", hot = true, button = "Boost" } }, { hunted = 1 }, { left = 3 }, { cooldowns = {} } } do
			more.cocoons, more.holding = cocoons(3), { rarity = "Common", grip = 9, settled = 0 }
			Hud.update(view(more), 1 / 30)
			always = always and drop.Visible and drop.Does.Text == "Hold to drop"
		end
		check(name .. ": ...at every moment they have one", always)
		Hud.update(view({ cocoons = cocoons() }), 1 / 30)
		check(name .. ": ...and with empty hands it's Grab again", drop.Does.Text == "Grab" and drop.BackgroundColor3 ~= before and drop.Face.Picture:GetAttribute("What") == "Grab" and drop.Face.Cover.Size.Y.Scale == 0)
	end
	show("hunted", { left = 38, cocoons = cocoons(3), holding = { rarity = "Legendary", grip = 72, settled = 25 }, say = { text = "Right behind you!", hot = true }, hunted = 1, huntedSide = 0.9 })
	check(name .. ": somebody coming for it: the edge on their side reddens, and it says so", text("Top/Line") == "Right behind you!" and at("FlashRight").BackgroundTransparency < at("FlashLeft").BackgroundTransparency - 0.1)
	show("robbed", { left = 31, cocoons = cocoons(), say = { text = "TheRealDragonSlayer9 has your cocoon! Get it back!", hot = true } })
	check(name .. ": robbed: who has it, in full", string.find(text("Top/Line"), "Get it back!") ~= nil)
	show("final", { left = 6.3, cocoons = cocoons(1), health = 38, holding = { rarity = "Rare", grip = 25, settled = 50 }, power = { name = "Mighty", left = 4 } })
	check(name .. ": holding on tightens your grip, and it says so", text("You/Holding/Grip") == "Grip +50%")
	check(name .. ": the last ten seconds count down, large", at("Big").Visible and text("Big") == "7")
	show("last-hunted", { old = true, left = 4.4, cocoons = cocoons(1), holding = { rarity = "Rare", grip = 80, settled = 50 }, after = 3, hunted = 0.9 })
	check(name .. ": holding one at the end: how many want it, and nothing else", text("Top/Line") == "3 of them after you! HOLD ON!" and not at("Feed").Visible, text("Top/Line"))
	show("last-empty", { old = true, left = 2.2, cocoons = cocoons() })
	check(name .. ": ...without one: what there still is to do", text("Top/Line") == "There's a loose one! GRAB IT!", text("Top/Line"))
	-- (What a giant's about to do, and what to do about it: each of the ten, whole.)
	local whole = true
	for _, sign in Config.Unleash.signs do
		for _, line in { sign.says, sign.does .. "!", "RUN! " .. sign.name .. " IS COMING!", "Watch out for " .. sign.name .. "!" } do
			Hud.giant(sign.name .. "!", line, "lion", nil, Look.GOLD)
			whole = whole and Look.wide(text("Call/Words/Title"), at("Call/Words/Title").TextSize, true) < room.X - 150 and Look.wide(line, at("Call/Words/Line").TextSize, true) < at("Call/Words").Size.X.Offset - 20
		end
	end
	check(name .. ": what a giant's about to do fits, whichever it is", whole)
	if dir then
		for _ = 1, 8 do
			Hud.update(view({ cocoons = cocoons() }), 1 / 30)
		end
		Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-sign.json")
	end
	Hud.giant("SOMEBODYWITHALONGNAME UNLEASHED A STARLIGHT KITSUNE!", "RUN! CRYSTAL RUSH IS COMING!", "lion", nil, Look.GOLD)
	for _ = 1, 8 do
		Hud.update(view({ cocoons = cocoons() }), 1 / 30)
	end
	if dir then
		Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-giant.json")
	end
	check(name .. ": somebody lets a giant out: who, what, and RUN, by itself under the clock", at("Call").Visible and text("Call/Words/Line") == "RUN! CRYSTAL RUSH IS COMING!" and not at("Top/Line").Visible and not at("Top/Cocoons").Visible and Look.wide(text("Call/Words/Title"), at("Call/Words/Title").TextSize, true) < room.X - 150)
	for _ = 1, 70 do
		Hud.update(view({}), 1 / 30)
	end
	show("power", { power = { name = "Zoom", left = 6.4 }, boosting = true, weapon = "Pan" })
	check(name .. ": a power says what it does and how long is left", at("You/Power").Visible and text("You/Power") == "Faster feet  7")
	show("out", { health = 0, out = 1.9 })
	check(name .. ": knocked out: said plainly, with how long until you're back, and no buttons that do nothing", at("Out").Visible and text("Out/Soon") == "Back in 2" and (if touch then not at("Hit").Visible else not at("Keys").Visible))
	local wins = { { rarity = "Epic", name = "Ava", mine = true }, { rarity = "Rare", name = "Bot Zuzu", mine = false }, { rarity = "Uncommon", name = "Bot Taz", mine = false }, { rarity = "Common", mine = false } }
	local wins2 = { { rarity = "Epic", name = "SomebodyWithALongName", mine = false }, wins[2], wins[3], wins[3], wins[4] }
	show("won", { phase = "Results", new = { rarity = "Epic", new = 2, all = 4 }, toward = { line = "Steal 5 cocoons from rivals", icon = "Grab", did = 3, most = 5, pay = "$6.8K" }, left = 5, cocoons = {}, pay = 92, again = "Play again $50", results = wins, did = { hits = 12, outs = 2, held = 34, steals = 1, longest = 26 }, best = { { kind = "held", name = "Ava", mine = true, n = 34 }, { kind = "hits", name = "Bot Zuzu", mine = false, n = 15 }, { kind = "outs", name = "Ava", mine = true, n = 2 } } })
	check(name .. ": who was best at what, and what you did", text("Results/Best1/What") == "Longest hold" and text("Results/Best1/Who") == "You  34 s" and text("Results/Best2/Who") == "Bot Zuzu  15" and text("Results/Did") == "12 hits   ·   1 steal   ·   Longest hold 26 s" and text("Results/Pay") == "+$92", text("Results/Did"))
	check(name .. ": you won, and what everyone else got", at("Results").Visible and text("Results/Title") == "You won a cocoon!" and text("Results/Sub") == "Epic. 2 of 4 pets new to you!" and text("Results/Win1/Who") == "You" and text("Results/Win4/Who") == "Nobody" and not at("Big").Visible)
	show("won-legendary", { phase = "Results", left = 5, cocoons = {}, pay = 72, again = "Play again $50", results = { { rarity = "Legendary", name = "Ava", mine = true }, wins[2], wins[3], wins[4], wins[4] } })
	check(name .. ": a rare one is a bigger moment", text("Results/Title") == "A LEGENDARY COCOON!")
	show("lost-road", { phase = "Results", toward = { line = "Cocoon Road: Legendary cocoon", icon = "Gift", did = 11, most = 12, pay = "" }, pay = 72, rivals = 5, again = "Play again $50", results = { { rarity = "Rare", name = "Bot Pip", mine = false } } })
	-- (Nothing won: what they did all the same, and one true thing about it.)
	local loss = { { rarity = "Rare", name = "Bot Pip", mine = false }, { rarity = "Common", name = "Bot Mo", mine = false } }
	for name_, said in {
		thief = { { hits = 6, outs = 1, held = 9, steals = 2, longest = 6 }, "So close!", "You stole 2! Now hold one until zero." },
		boxer = { { hits = 9, outs = 3, held = 0, steals = 0, longest = 0 }, "Next time!", "You knocked out 3! Grab what they drop." },
		hitter = { { hits = 1, outs = 0, held = 0, steals = 0, longest = 0 }, "Next time!", "Hit whoever's holding one. They drop it!" },
	} do
		show("lost-" .. name_, { phase = "Results", pay = 72, did = said[1], again = "Play again", results = table.clone(loss) })
		check(name .. ": nothing won (" .. name_ .. "): what they did, and what's next", text("Results/Title") == said[2] and text("Results/Sub") == said[3] and string.find(text("Results/Did"), said[1].hits .. " hit", 1, true) == 1, text("Results/Title") .. " " .. text("Results/Sub") .. " " .. text("Results/Did"))
	end
	show("lost", { phase = "Results", toward = { line = "Land 25 hits", icon = "Target", did = 21, most = 25, pay = "$6.8K" }, pay = 72, rivals = 5, again = "Play again $50", results = { { rarity = "Rare", name = "Bot Pip", mine = false }, { rarity = "Common", name = "Bot Mo", mine = false } } })
	check(name .. ": you didn't: said kindly, with the rule that matters", text("Results/Title") == "Next time!" and text("Results/Sub") == "Grab one, and hold on until zero.")
	check(name .. ": tougher rivals paid more, and it says so", text("Results/Pay") == "+$72   (rivals +50%)")
	local close = { phase = "Results", pay = 1240, again = "Play again $50", staying = "SomebodyWithALongName is staying!", did = { hits = 3, outs = 0, held = 21, steals = 1, longest = 14 }, results = { { rarity = "Rare", name = "Bot Pip", mine = false }, { rarity = "Common", name = "Bot Mo", mine = false } } }
	show("close", close)
	check(name .. ": ...and only \"so close\" if you had one", text("Results/Title") == "So close!" and text("Results/Sub") == "You held one for 14 s. Hold it at zero, and it's yours!")
	show("staying", close)
	check(name .. ": who else is staying, before you choose", text("Results/Sub") == "SomebodyWithALongName is staying!")
	-- A cocoon stolen in the last seconds: a band right across, then the results say it again.
	do
		local function call(shot, steal, over)
			Hud.call(steal)
			for _ = 1, 9 do
				Hud.update(view(over), 1 / 30)
			end
			if dir then
				Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
			end
		end
		call("steal", { left = 0.4, who = "Bot Kevin", whom = "SomebodyWithALongName", rarity = "Legendary" }, { left = 0.2, cocoons = cocoons(1) })
		check(name .. ": stolen with 0.4 left: the biggest words on the screen, with both names", at("Call").Visible and text("Call/Words/Title") == "STOLEN AT 0.4!" and text("Call/Words/Line") == "Bot Kevin took it from SomebodyWithALongName!" and not at("Big").Visible and text("Top/Clock/Time") == "0.2", text("Call/Words/Line"))
		local egg = at("Call/Words/Art")
		check(name .. ": ...and the cocoon beside them, all on the screen", room.X / 2 + egg.Position.X.Offset - egg.Size.X.Offset > 0)
		-- (Another at the same moment: the one this player is in, or the finer.)
		Hud.call({ left = 0.4, who = "Bot Kevin", whom = "Bot Pip", rarity = "Legendary" })
		Hud.call({ left = 0.4, who = "Bot Mo", whom = "Bot Fig", rarity = "Common" })
		check(name .. ": two at once: the finer one is told", string.find(text("Call/Words/Line"), "Kevin") ~= nil)
		Hud.call({ left = 0.4, who = "Bot Mo", whom = "You", rarity = "Common" })
		check(name .. ": ...unless the other is yours", text("Call/Words/Line") == "Bot Mo took it from you!")
		for _ = 1, 9 do
			Hud.update(view({ left = 0, phase = "Results", over = true }), 1 / 30)
		end
		check(name .. ": time's up: the call is read to the end first", at("Call").Visible and not at("Big").Visible and Hud.calling() > 0)
		for _ = 1, 60 do
			Hud.update(view({ left = 0, phase = "Results", over = true }), 1 / 30)
		end
		check(name .. ": ...then it's gone", not at("Call").Visible and Hud.calling() == 0)
		-- Nobody robbed at the end: the same band, for whoever kept the finest one.
		local function kept(shot, who, rarity)
			Hud.kept(who, rarity)
			for _ = 1, 15 do
				Hud.update(view({ left = 0, phase = "Results", over = true }), 1 / 30)
			end
			if dir then
				Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
			end
		end
		kept("kept", "You", "Legendary")
		check(name .. ": time's up, and you kept one", text("Call/Words/Title") == "YOU KEPT IT!" and text("Call/Words/Line") == "The Legendary cocoon is yours!" and not at("Big").Visible)
		Hud.kept("Bot Mo", "Common")
		check(name .. ": ...and nothing talks over what's being read", text("Call/Words/Title") == "YOU KEPT IT!")
		for _ = 1, 60 do
			Hud.update(view({ left = 0, phase = "Results", over = true }), 1 / 30)
		end
		kept("kept-other", "SomebodyWithALongName", "Epic")
		egg = at("Call/Words/Art")
		check(name .. ": ...or somebody else did, all of it on the screen", text("Call/Words/Title") == "TIME'S UP!" and text("Call/Words/Line") == "SomebodyWithALongName kept the Epic cocoon!" and room.X / 2 + egg.Position.X.Offset - egg.Size.X.Offset > 0)
		for _ = 1, 60 do
			Hud.update(view({ left = 0, phase = "Results", over = true }), 1 / 30)
		end
		show("won-steal", { phase = "Results", left = 5, cocoons = {}, pay = 107, again = "Play again $50", results = wins, steal = { left = 0.4, who = "You", whom = "Bot Mo", rarity = "Epic" }, did = { hits = 12, outs = 2, held = 34, steals = 1, longest = 26 }, best = { { kind = "held", name = "Ava", mine = true, n = 34 }, { kind = "hits", name = "Bot Zuzu", mine = false, n = 15 }, { kind = "outs", name = "Ava", mine = true, n = 2 } } })
		check(name .. ": the results say it again", text("Results/Title") == "STOLEN AT 0.4!" and text("Results/Sub") == "Straight out of Bot Mo's hands." and not at("Results/Steal"))
		show("lost-steal", { phase = "Results", toward = { line = "Steal 5 cocoons from rivals", icon = "Grab", did = 3, most = 5, pay = "$6.8K" }, left = 5, cocoons = {}, pay = 72, again = "Play again $50", results = wins2, steal = { left = 0.7, who = "SomebodyWithALongName", whom = "You", rarity = "Epic" }, did = { hits = 3, outs = 0, held = 21, steals = 1, longest = 14 }, best = { { kind = "held", name = "Bot Pip", mine = false, n = 34 }, { kind = "hits", name = "Bot Zuzu", mine = false, n = 15 }, { kind = "outs", name = "Bot Mo", mine = false, n = 2 } } })
		check(name .. ": ...to whoever it was taken from, too", text("Results/Title") == "Robbed at 0.7!" and text("Results/Sub") == "Next round, get it back.")
		show("saw-steal", { phase = "Results", left = 5, cocoons = {}, pay = 92, again = "Play again $50", results = wins, steal = { left = 1.2, who = "Bot Kevin", whom = "SomebodyWithALongName", rarity = "Rare" }, did = { hits = 12, outs = 2, held = 34, steals = 1, longest = 26 }, best = { { kind = "held", name = "Ava", mine = true, n = 34 } } })
		check(name .. ": ...and to everyone who only watched", text("Results/Steal/Said") == "Bot Kevin robbed SomebodyWithALongName at 1.2!")
	end
	show("teach", { teach = true })
	check(name .. ": somebody to hit, and never swung: told how", string.find(text("Top/Line"), "swing") ~= nil)
	-- Somebody's first battle: one line at the top, a ring round the button it's about, and not an arrow anywhere.
	do
		local shut = {}
		for n, g in { { text = "Grab a cocoon, any cocoon, and hold on to it.", hot = false }, { text = if touch then "Tap Grab!" else "Press E to grab it!", hot = true, button = "Grab" }, { text = "Yours! Hold on to it till the clock hits 0.", hot = true, clock = true } } do
			show("first-" .. n, { first = true, guide = g, near = if n == 2 then "Common" else nil, holding = if n == 3 then { rarity = "Common", grip = 100, settled = 0 } else nil, cocoons = cocoons(if n == 3 then 1 else nil) })
			local rings, arrows = 0, 0
			for _, d in gui:GetDescendants() do
				if d.Name == "CueRing" and d.Visible then
					rings += 1
				elseif d.Name == "CueArrow" and d.Visible then
					arrows += 1
				end
			end
			if text("Top/Line") ~= g.text or arrows > 0 or rings ~= (if g.button or g.clock then 1 else 0) then
				table.insert(shut, text("Top/Line") .. " " .. rings .. " " .. arrows)
			end
		end
		check(name .. ": in a first battle there's one line to read, at most a ring round a button, and no arrows", #shut == 0, table.concat(shut, " | "))
	end
	-- The one line, as loud as it can be for whoever's new, and never on top of anything.
	do
		local Glow, Effects = Load.module("src/client/UI/Glow"), Load.module("src/client/Fx/Effects")
		local line, long = at("Top/Line"), "ANameOfTwentyLetters has your cocoon! Get it back!"
		local function lit()
			return 1 - line.Glow.UIStroke.Transparency
		end
		-- (How much its light comes and goes in the time of two beats, and how big it gets.)
		local function watch(over)
			local least, most, big, small_ = 1, 0, 0, 9
			for _ = 1, 160 do
				Hud.update(view(over), 1 / 60)
				local scale = line:FindFirstChildOfClass("UIScale").Scale
				if line.Glow.Visible then
					least, most = math.min(least, lit()), math.max(most, lit())
				end
				big, small_ = math.max(big, scale), math.min(small_, scale)
			end
			return most - least, big, small_
		end
		show("tip", { guide = { text = "Grab a cocoon, any cocoon, and hold on to it.", hot = false } })
		check(name .. ": somebody new's tip: dark letters on solid yellow, big, in a glowing box", line.BackgroundColor3 == Glow.YELLOW and line.BackgroundTransparency == 0 and line.TextColor3 == Look.INK and line.TextSize >= (if room.Y < 500 then 22 else 32) and line.Glow.Visible, line.TextSize)
		local swing, big, little = watch({ guide = { text = "They want it! Tap Boost and run!", hot = true } })
		check(name .. ": ...the box comes and goes, and a new tip pops", swing > 0.3 and big > 1.02 and big < 1.15, swing .. " " .. big)
		Effects.calm = true
		swing, big, little = watch({ guide = { text = "Tap Shove to push them off!", hot = true } })
		check(name .. ": ...with the calm setting it's a steady light, and nothing jumps", line.Glow.Visible and swing < 1e-6 and lit() > 0.3 and big == 1 and little == 1, swing .. " " .. big)
		Effects.calm = false
		show("known", { old = true, say = { text = "2 cocoons still free!", hot = false } })
		check(name .. ": ...whoever knows how it's played gets it quieter: light on dark, and no glow", line.BackgroundColor3 == Look.NIGHTEST and line.TextColor3 == Look.WHITE and not line.Glow.Visible)
		show("known-hot", { old = true, say = { text = long, hot = true } })
		check(name .. ": ...unless it won't wait", line.Glow.Visible and line.BackgroundColor3 == Look.NIGHTEST and line.TextColor3 == Glow.YELLOW)
		-- Every phone there is, and everything it can say.
		local bad = nil
		for _, s in if touch and room.Y < 500 then { { 640, 360 }, { 667, 375 }, { 740, 360 }, { 844, 390 }, { 932, 430 } } else { { w, h } } do
			local k_, room_ = Look.fit(Vector2.new(s[1], s[2]), touch)
			Look.scale = k_
			local gui_ = Instance.new("PlayerGui")
			Hud.mount(gui_, touch, room_)
			local g = Draw.on(gui_, "Fight")
			local t, leave, row = g.Top.Line, g.Leave, g.Top.Cocoons
			for _, words in { long, "All of them are after you now, all at once! RUN!!", "Stay close to it. Grab it at STEAL!", "They want it! Press Q and run!", "They teamed up! 3 against you! RUN!", "Press 1 for Slippery Grip!", "Tap Grab!" } do
				for _, over in { { guide = { text = words, hot = true } }, { old = true, say = { text = words, hot = true } }, { old = true, say = { text = words, hot = false } } } do
					for _ = 1, 40 do
						Hud.update(view(over), 1 / 30)
					end
					Look.settle(t)
					local wide, rows = 0, string.split(t.Text, "\n")
					for _, part in rows do
						wide = math.max(wide, Look.wide(part, t.TextSize, true))
					end
					local left = (room_.X - t.Size.X.Offset) / 2 - Glow.reach(room_.Y < 500)
					local top = g.Top.Position.Y.Offset + g.Top.Clock.Size.Y.Offset + g.Top.UIListLayout.Padding.Offset
					local foot = top + t.Size.Y.Offset + g.Top.UIListLayout.Padding.Offset + row.Size.Y.Offset
					local clear = left >= 0 and (left >= leave.Position.X.Offset + leave.Size.X.Offset or top >= leave.Position.Y.Offset + leave.Size.Y.Offset)
					if string.gsub(t.Text, "\n", " ") ~= words or wide > t.Size.X.Offset - 16 or #rows * t.TextSize > t.Size.Y.Offset - 6 or t.TextSize < 15 or not clear or foot > (if room_.Y < 500 then 124 else 170) then
						bad = bad or string.format("%d wide, %q: letters %g, %d of %d wide, from %d, down to %d", s[1], words, t.TextSize, wide, t.Size.X.Offset, left, foot)
					end
				end
			end
			gui_:Destroy()
		end
		Look.scale = k
		gui:FindFirstChild("Fight"):Destroy()
		Hud.mount(gui, touch, room)
		root = Draw.on(gui, "Fight")
		check(name .. ": whatever it says, all of it's there, big enough, and clear of Leave, the count, and their own cocoon's meter", bad == nil, bad)
	end
	-- The round's surprise: beside the clock while it's on, and a word about it at the end.
	show("moth", { left = 44, twist = "Slippery", surprise = { kind = "Moth", left = 0.6 }, cocoons = cocoons(1) })
	check(name .. ": a surprise takes the twist's place beside the clock, and shows how long it has to go", text("Top/Clock/Twist/Name") == Config.Surprises.Moth.name and math.abs(at("Top/Clock/Twist/Left").Size.X.Scale - 0.6) < 0.01)
	show("crown", { left = 30, surprise = { kind = "Crown" }, cocoons = cocoons(1) })
	check(name .. ": ...the crown stays till the end, so it has no time to show", text("Top/Clock/Twist/Name") == Config.Surprises.Crown.name and at("Top/Clock/Twist/Left").Size.X.Scale == 0)
	show("moth-over", { left = 24, twist = "Slippery", cocoons = cocoons(1) })
	check(name .. ": ...and when it's over the twist comes back", text("Top/Clock/Twist/Name") == Config.Twists.Slippery.name and at("Top/Clock/Twist/Left").Size.X.Scale == 0)
	show("won-moth", { phase = "Results", left = 5, cocoons = {}, pay = 107, again = "Play again $50", results = table.clone(wins2), told = { kind = "Moth", who = "You", n = 9 }, did = { hits = 12, outs = 2, held = 34, steals = 1, longest = 26 }, best = { { kind = "held", name = "Ava", mine = true, n = 34 } } })
	check(name .. ": the results say who did best out of it", text("Results/Steal/Said") == "You hit the golden moth most: 9!", text("Results/Steal/Said"))
	show("lost-crown", { phase = "Results", toward = { line = "Steal 5 cocoons from rivals", icon = "Grab", did = 3, most = 5, pay = "$6.8K" }, left = 5, cocoons = {}, pay = 107, again = "Play again $50", results = table.clone(wins2), told = { kind = "Crown", who = "SomebodyWithLongName", n = 15 }, did = { hits = 12, outs = 2, held = 34, steals = 1, longest = 26 }, best = { { kind = "held", name = "Ava", mine = true, n = 34 } } })
	show("saw-long", { phase = "Results", toward = { line = "Steal 5 cocoons from rivals", icon = "Grab", did = 3, most = 5, pay = "$6.8K" }, left = 5, cocoons = {}, pay = 107, again = "Play again $50", results = table.clone(wins2), steal = { left = 1.2, who = "SomebodyWithLongName", whom = "SomebodyWithLongNamm", rarity = "Rare" }, told = { kind = "Moth", who = "You", n = 9 }, did = { hits = 12, outs = 2, held = 34, steals = 1, longest = 26 }, best = { { kind = "held", name = "Ava", mine = true, n = 34 } } })
	check(name .. ": ...but a steal at the end comes first", string.find(text("Results/Steal/Said"), "robbed") ~= nil)
	show("dropped", { cocoons = { { id = 1, rarity = "Rare", state = "loose", mine = false, last = "Bot Zuzu" }, { id = 2, rarity = "Common", state = "loose", mine = false, last = "Ava", lastMine = true } } })
	check(name .. ": dropped: it says who'd win it", text("Top/Cocoons/Cocoon1/Who") == "Last: Bot Zuzu" and text("Top/Cocoons/Cocoon2/Who") == "Last: you")
	show("frozen", { caught = { name = "Freeze", left = 1.6 }, extra = 2, twist = "Rush" })
	check(name .. ": frozen: it says so, and for how long", at("Caught").Visible and text("Caught") == "Frozen 2")
	show("glitched", { caught = { name = "Glitch", left = 3.2 } })
	check(name .. ": glitched, too; and with no Extra Time, no button for it", text("Caught") == "Glitched 4" and not at("Top/Clock/Extra").Visible)
	do
		local pressed = {}
		local was = Hud.onButton
		Hud.onButton = function(what)
			table.insert(pressed, what)
		end
		show("extra", { extra = 2 })
		local first = text("Top/Clock/Extra/Pill/Name")
		Load.signalOf(at("Top/Clock/Extra"), "Activated"):Fire()
		show("extraSure", { extra = 2 })
		check(name .. ": Extra Time: how many, and it asks before one is used", first == "+30 s  x2" and text("Top/Clock/Extra/Pill/Name") == "Use one?" and #pressed == 0, first)
		Load.signalOf(at("Top/Clock/Extra"), "Activated"):Fire()
		check(name .. ": ...then uses it", #pressed == 1 and pressed[1] == "Extra")
		Hud.onButton = was
		show("extended", { left = 115, extended = true })
		check(name .. ": more time, early on: it doesn't say GO again", not at("Big").Visible and text("Top/Clock/Time") == "1:55")
	end
	show("watching", { playing = false, left = 41 })
	check(name .. ": watching: told you're in the next one, with no buttons that do nothing", text("Top/Line") == "You're in the next round" and not at("Results").Visible and not at("You").Visible and (if touch then not at("Grab").Visible else not at("Keys").Visible))
	Hud.hurt(1)
	Hud.update(view({}), 0.01)
	check(name .. ": a hit on you flashes the edges", at("FlashLeft").BackgroundTransparency < 0.7)
	for _ = 1, 40 do
		Hud.update(view({}), 1 / 30)
	end
	check(name .. ": ...and it fades", at("FlashLeft").BackgroundTransparency >= 1)

	-- Nothing too small to read, buttons big enough for a thumb, and nothing on top of anything else.
	local least, thumb = math.huge, true
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") then
			least = math.min(least, d.TextSize)
		end
		if d:IsA("TextButton") then
			thumb = thumb and d.Size.X.Offset >= 48 and d.Size.Y.Offset >= 48
		end
	end
	check(name .. ": no text under 12, buttons at least 48 across", least >= 12 and thumb, least)
	if touch then
		local boxes = {}
		for _, b in { "Hit", "Grab", "Boost", "Ability1", "Ability2" } do
			local f = at(b)
			table.insert(boxes, { w + f.Position.X.Offset - f.Size.X.Offset, h + f.Position.Y.Offset - f.Size.Y.Offset, f.Size.X.Offset, f.Size.Y.Offset, b })
		end
		-- (Roblox's own jump button: 70 across on a phone and 120 on a tablet, in the corner.)
		local jump = if h < 500 then { w - 95, h - 90, 70, 70, "Jump" } else { w - 170, h - 210, 120, 120, "Jump" }
		table.insert(boxes, jump)
		local bar = at("You")
		table.insert(boxes, { w / 2 - bar.Size.X.Offset / 2, h + bar.Position.Y.Offset - 80, bar.Size.X.Offset, 80, "You" })
		local bad = ""
		for i, a in boxes do
			for j, b in boxes do
				if i < j and a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4] then
					bad ..= " " .. a[5] .. "/" .. b[5]
				end
			end
			if a[1] < 0 or a[2] < 0 or a[1] + a[3] > w or a[2] + a[4] > h then
				bad ..= " " .. a[5] .. " off screen"
			end
		end
		check(name .. ": thumb buttons clear of the jump button, the bars and each other", bad == "", bad)
	end
	check(name .. ": no words cut off, and none that had to go tiny to fit", shy == nil, shy)
	check(name .. ": the longest results still stand on the screen", tallest == nil, tallest)
	Hud.unmount()
end
if dir then
	Draw.pictures(dir)
end

---------------------------------------------------------------------------------------------------
-- Arms. Built the way the server builds a computer player, posed the way a client poses it.
---------------------------------------------------------------------------------------------------
do
	local Bodies = Load.module("src/server/Services/Bodies")
	local Weapons = Load.module("src/client/Views/WeaponView")
	local bot = Bodies.bot("bot1", "Bot Pip", Load.dm:GetService("Workspace"))
	for _, j in bot.model:GetDescendants() do
		if j:IsA("Motor6D") then
			j.Transform = CFrame.new()
		elseif j:IsA("BasePart") then
			j.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		end
	end
	local torso = bot.model.Torso
	local function arm(joint)
		local j = torso:FindFirstChild(joint)
		return torso.CFrame * j.C0 * j.Transform * j.C1:Inverse()
	end
	local built = true
	for part, joint in { ["Right Arm"] = "Right Shoulder", ["Left Arm"] = "Left Shoulder", ["Right Leg"] = "Right Hip", ["Left Leg"] = "Left Hip", ["Head"] = "Neck" } do
		built = built and (arm(joint).Position - bot.model:FindFirstChild(part).CFrame.Position).Magnitude < 0.01
	end
	check("a computer player's joints hold every part where it was built", built)
	local mid = torso.CFrame.Position
	local down = Vector3.new(0, -1, 0)
	bot.model:SetAttribute("Holding", 1)
	bot.model:SetAttribute("Weapon", "Bat")
	for _ = 1, 20 do
		Poses.step(bot.model, 0.05)
	end
	local right, left = arm("Right Shoulder") * down, arm("Left Shoulder") * down
	check("holding a cocoon: both hands up over the head, and no weapon", right.Y > mid.Y + 1.8 and left.Y > mid.Y + 1.8 and bot.model:FindFirstChild("Weapon") == nil, right.Y .. " " .. left.Y)
	bot.model:SetAttribute("Holding", nil)
	for _ = 1, 20 do
		Poses.step(bot.model, 0.05)
	end
	do
		-- (Mastered: bands round the handle to begin with, and from Gold on, all of it in its metal.)
		local plain = bot.model.Weapon
		local wood = plain.Tip.Color
		bot.model:SetAttribute("Mastery", 1)
		Weapons.watch(bot.model)
		local bronze = bot.model.Weapon
		local banded = bronze ~= plain and plain.Parent == nil and bronze:FindFirstChild("Band") ~= nil and bronze.Tip.Color == wood and bronze:FindFirstChild("Glitter", true) == nil
		bot.model:SetAttribute("Mastery", 3)
		local h = Weapons.watch(bot.model)
		local gold = bot.model.Weapon
		local hue = gold.Tip.Color:ToHSV()
		local want = Config.Mastery.ranks[3].colour:ToHSV()
		check("a mastered weapon shows it in their hand", banded and h.rank == 3 and gold.Tip.Color ~= wood and math.abs(hue - want) < 0.02 and gold:FindFirstChild("Glitter", true) ~= nil and gold.Band.Anchored == false and Weapons.watch(bot.model) == h)
		bot.model:SetAttribute("Mastery", nil)
		Weapons.watch(bot.model)
		check("...and it's plain again for anybody who hasn't", bot.model.Weapon:FindFirstChild("Band") == nil and bot.model.Weapon.Tip.Color == wood)
	end
	right = arm("Right Shoulder") * down
	check("put down: the weapon's back in hand, held out in front", bot.model:FindFirstChild("Weapon") ~= nil and right.Y < mid.Y + 0.6 and right.Z < mid.Z - 0.4, tostring(right))
	-- Hit: bent the way it sends them, held there a blink, and back. Knocked out: flat on the ground.
	local trunk = torso.Parent.HumanoidRootPart
	local function body()
		local j = trunk:FindFirstChild("RootJoint")
		return trunk.CFrame * j.C0 * j.Transform * j.C1:Inverse()
	end
	local function after(seconds)
		for _ = 1, 10 do
			Load.clock += seconds / 10
			Poses.step(bot.model, seconds / 10)
		end
		return body().UpVector
	end
	Load.clock += 1
	Poses.knock("bot1", Vector3.new(1, 0, 0), 1, 0.1)
	local bent = after(0.06).X
	local stuck = after(0.07).X
	check("a hit bends whoever it met the way it's going, and holds them there for a blink", bent > 0.4 and math.abs(stuck - bent) < 0.05 and math.abs(after(0.7).X) < 0.04, bent .. " " .. stuck)
	bot.model:SetAttribute("Out", true)
	Poses.step(bot.model, 0.05)
	Poses.knock("bot1", Vector3.new(1, 0, 0), 1, 0.1)
	local flying = after(0.1)
	local up = 0
	for _ = 1, 6 do
		after(0.05)
		up = math.max(up, body().Position.Y - mid.Y)
	end
	local lying = after(0.4)
	check("knocked out: way up in the air, then flat on the ground, the way they were hit", flying.X > 0.1 and up > 6 and lying.X > 0.95 and body().Position.Y < mid.Y - 1.5, tostring(lying) .. " " .. body().Position.Y)
	bot.model:SetAttribute("Out", false)
	check("...and up again", after(0.2).Y > 0.99)
	-- ...and for real: a loose copy of them, sent flying, while they themselves are out of sight.
	do
		local Ragdoll = Load.module("src/client/Views/Ragdoll")
		local world = Load.dm:GetService("Workspace")
		local arm_ = bot.model:FindFirstChild("Right Arm")
		bot.model:SetAttribute("Out", true)
		local did = Ragdoll.drop(bot.model, Vector3.new(1, 0, 0), 1)
		local copy = world:FindFirstChild("Ragdolls") and world.Ragdolls:GetChildren()[1]
		local loose, stiff, held = 0, 0, 0
		for _, d in if copy then copy:GetDescendants() else {} do
			loose += if d:IsA("BallSocketConstraint") and d.Attachment0 and d.Attachment1 then 1 else 0
			stiff += if d:IsA("Motor6D") then 1 else 0
			held += if d:IsA("BasePart") and d.Anchored then 1 else 0
		end
		check("knocked out: a copy with every joint loose tips over the way of the blow, and only gently", did and copy ~= nil and loose == 5 and stiff == 0 and held == 0 and copy.Torso.AssemblyLinearVelocity.X > 4 and copy.Torso.AssemblyLinearVelocity.X < 14 and copy.Torso.AssemblyLinearVelocity.Y < 10 and copy.Torso.CanCollide and not copy.HumanoidRootPart.CanCollide, loose .. " " .. stiff .. " " .. held)
		check("...and they're out of sight till it's over", arm_.LocalTransparencyModifier == 1 and Ragdoll.on(bot.model) and not Ragdoll.drop(bot.model, Vector3.new(1, 0, 0), 1))
		Load.clock += 0.5
		Ragdoll.step(Load.clock)
		check("...it lasts", Ragdoll.on(bot.model))
		bot.model.HumanoidRootPart.CFrame += Vector3.new(20, 0, 0)
		Ragdoll.step(Load.clock)
		check("...carried off to the edge: it's gone, and there they are", not Ragdoll.on(bot.model) and arm_.LocalTransparencyModifier == 0 and #world.Ragdolls:GetChildren() == 0)
		bot.model.HumanoidRootPart.CFrame -= Vector3.new(20, 0, 0)
		bot.model:SetAttribute("Out", false)
		after(0.2)
	end
	-- A push: off fast, slower and slower, and just as far as it says.
	do
		local Push = Load.module("src/shared/Push")
		local fine, seen = true, ""
		for _, far in { 2.5, 6, 9, 15 } do
			local gone, long = 0, Push.time(far)
			for k = 1, 1000 do
				gone += Push.speed(far, (k - 0.5) / 1000 * long) * long / 1000
			end
			seen ..= string.format("%g: %.2f in %.2f s from %d. ", far, gone, long, Push.speed(far, 0))
			fine = fine and math.abs(gone - far) < 0.05 and Push.speed(far, long) == 0 and math.abs(Push.gone(far, long / 2) - far * (1 - 0.5 ^ 2.5)) < 0.01
		end
		check("a push goes as far as it says, and slows to a stop", fine and Push.lift(2.5) == 0 and Push.lift(15) == 30, seen)
	end
	bot.model:SetAttribute("Asleep", true)
	after(0.2)
	local lap = arm("Right Hip") * down
	check("asleep: sitting on the ground, legs out in front", body().Position.Y < mid.Y - 1.4 and lap.Z < body().Position.Z - 0.8 and body().UpVector.Y > 0.9, tostring(lap))
	bot.model:SetAttribute("Asleep", nil)
	check("...and awake it's on its feet", after(0.2).Y > 0.99 and body().Position.Y > mid.Y - 0.1)
	-- Every swing, by where the end of the weapon goes.
	local moves = {}
	for name, w in Config.Weapons do
		bot.model:SetAttribute("Weapon", name)
		Poses.step(bot.model, 0.05)
		local held = Weapons.watch(bot.model)
		local how = Poses.SWINGS[name]
		Poses.swing("bot1", "hit")
		local reach, high, side, landed = 0, -9, 0, nil
		for k = 1, 40 do
			Load.clock += how.time / 40
			Poses.step(bot.model, how.time / 40)
			local tip = arm("Right Shoulder") * held.wrist.C0 * CFrame.new(0, 3, 0)
			for _, s in held.stretch do
				if s.share == 1 then
					tip = arm("Right Shoulder") * held.wrist.C0 * s.weld.C0
				end
			end
			local ahead = mid.Z - tip.Position.Z -- (forwards is -Z)
			if ahead > reach then
				reach = ahead
			end
			if k / 40 * how.time <= Config.Weapons[name].lands + 0.03 then
				landed = ahead
			end
			high = math.max(high, tip.Position.Y - mid.Y)
			side = math.max(side, math.abs(tip.Position.X - mid.X))
		end
		moves[name] = { reach = reach, high = high, side = side, landed = landed, w = w }
		check(name .. ": swings well out in front, and its effect lands as it does", reach > 2.5 and landed > reach * 0.4, string.format("reach %.1f, %.1f when it lands", reach, landed))
		check(name .. ": over before it can be swung again", how.time < w.cooldown)
	end
	check("each swing is its own: the bat and the slap sweep wide, the pan and hammer come over the top, the glove shoots out", moves.Slap.side > 3 and moves.Bat.side > 2.5 and moves.Pan.high > 4 and moves.Squeaker.high > 3 and moves.Glove.reach > 9, string.format("slap %.1f bat %.1f wide; pan %.1f hammer %.1f high; glove %.1f out", moves.Slap.side, moves.Bat.side, moves.Pan.high, moves.Squeaker.high, moves.Glove.reach))
end

---------------------------------------------------------------------------------------------------
-- The arenas take turns, and this screen moves their parts about: each comes back as it was built.
---------------------------------------------------------------------------------------------------
do
	local Workspace = Load.dm:GetService("Workspace")
	local Arena = Load.module("src/server/World/Arena")
	local ArenaView = Load.module("src/client/Views/ArenaView")
	local Room = Load.module("src/shared/Room")
	Load.module("src/server/World/Sky").set()
	Arena.build(Workspace)
	local state = Instance.new("Folder")
	local built, looked = {}, 0
	for _, map in Room.ORDER do
		Arena.show(map)
		for _, p in Workspace.Arena:GetDescendants() do
			if p:IsA("BasePart") then
				for _, name in { "Pad", "Portal", "PortalFrame", "Station", "Spin" } do
					if p:GetAttribute(name) then
						built[p] = { at = p.CFrame.Position, size = p.Size, colour = p.Color, turns = name == "Spin" }
						looked += 1
					end
				end
			end
		end
	end
	for k = 1, 40 do
		Arena.show(Room.ORDER[k % #Room.ORDER + 1])
		state:SetAttribute("PortalUsed", k > 40 - #Room.ORDER) -- (the last time round each of them)
		for n = 1, 7 do
			ArenaView.step(k * 13.7 + n * 0.31, state, 0.03, false)
		end
	end
	local worst, grown, tinted = 0, 0, 0
	for p, was in built do
		if not was.turns then
			worst = math.max(worst, (p.CFrame.Position - was.at).Magnitude)
		end
		grown = math.max(grown, math.abs(p.Size.Y / was.size.Y - 1))
		if p:GetAttribute("PortalFrame") then
			tinted += if p.Color == was.colour then 0 else 1
		end
	end
	check("after forty rounds nothing in an arena has crept off, grown or changed colour", looked > 20 and worst < 0.5 and grown < 0.13 and tinted == 0, string.format("%d parts, %.2f off, %.2f bigger, %d tinted", looked, worst, grown, tinted))
end

Load.done()
