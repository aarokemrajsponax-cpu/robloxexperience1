-- Orin's words and his two screens, on a computer, a phone and a tablet: that everything he says fits
-- and is true, that his story comes out a part at a time, and what the card and the slip look like.
-- lune run tests/orin.luau [folder] also writes each screen for drawing.
local Load = require("./load")
local process = require("@lune/process")
local Draw = require("./draw")
local check = Load.check
local Look = Load.module("src/client/UI/Look")
local Instance, Vector2 = Load.Instance, Load.roblox.Vector2
local Book = Load.module("src/shared/OrinBook")
local BossWords = Load.module("src/client/UI/BossWords")
local Config = Load.module("src/shared/Config")
local Talk = Load.module("src/client/UI/Talk")
local HomeHud = Load.module("src/client/UI/HomeHud")
local Hud = Load.module("src/client/UI/Hud")
local dir = process.args[1]

---------------------------------------------------------------------------------------------------
-- The words
---------------------------------------------------------------------------------------------------
local MOODS = { Happy = true, Calm = true, Curious = true, Wink = true, Worried = true }
local ACTS = { Wave = true, Cheer = true, Point = true, Think = true, Sad = true, Urgent = true, Nod = true }
local lines = {}
local function gather(t)
	if type(t) ~= "table" then
		return
	elseif type(t.say) == "string" then
		table.insert(lines, t)
		return
	end
	for _, x in t do
		gather(x)
	end
end
gather(Book)
local long, odd, seen = "", "", {}
for _, l in lines do
	if #l.say > 92 or (l.reply and #l.reply > 26) then
		long ..= l.say .. " / "
	end
	if not MOODS[l.mood or "Happy"] or (l.act and not ACTS[l.act]) then
		odd ..= l.say .. " / "
	end
	for name in string.gmatch(l.say, "{(%a+)}") do
		if not table.find({ "opens", "in", "left", "cost", "pet", "pad" }, name) then
			odd ..= l.say .. " / "
		end
	end
	seen[l.say] = (seen[l.say] or 0) + 1
end
local twice = ""
for text, n in seen do
	twice ..= if n > 1 then text .. " / " else ""
end
check("everything he says is short enough to read at a glance (" .. #lines .. " lines)", long == "" and #lines > 100, long)
check("...with a face and a gesture that exist, and gaps that get filled in", odd == "", odd)
check("...and nothing's written twice", twice == "", twice)

-- What he claims about the game, against the game's own numbers.
local function says(text)
	for _, l in lines do
		if string.find(l.say, text, 1, true) then
			return true
		end
	end
	return false
end
local E = Config.Economy
check("what he says about the game is so: pets on show, nests, levels, the fare", says("room for six pets") and E.spaces == 6 and says("Ten can open") and E.nests == 10 and says("level 100") and Config.TopLevel == 100 and says("every tenth level brings a cocoon") and says("All four at level 10") and Config.Stars.every == 10 and says("$" .. E.ride .. ",") and says("it's free if you can't pay") and E.freeRides == 1)
check("...grip, boost, friends, being away, four abilities", says("three seconds") and Config.Contest.regenWait == 3 and says("back in 12 seconds") and Config.Boost.cooldown == 12 and says("20% more") and Config.Friends.first == 0.2 and says("up to 8 hours") and E.awayHours == 8 and says("four") and Config.Slots == 4 and says("last ten seconds") and Config.Round.finalTime == 10)

-- The story.
local save = { won = 0, opened = 0, vespera = { wins = 0 }, orin = {}, levels = { speed = 0, strength = 0, power = 0, grip = 0 }, pets = {}, abilities = {}, spaces = 6, money = 0, rides = 0 }
local list = Book.chapters(save)
check("a new player can only ask who she is", #list == 1 and list[1].open and list[1].chapter.id == "who")
save.orin.who = true
list = Book.chapters(save)
check("...then there's one more part to come, and what it takes", #list == 2 and not list[2].open and list[2].chapter.hint == "Win 3 cocoons")
save.won, save.opened = 50, 50
list = Book.chapters(save)
check("...one at a time, however far they've got", #list == 2 and list[2].open)
save.orin.happened, save.orin.hollow = true, true
list = Book.chapters(save)
check("...and the rest only once they've beaten her", #list == 4 and not list[4].open)
save.vespera.wins = 1
check("...which opens it", Book.chapters(save)[4].open)
save.orin.fallen = true
check("...and there's more after that", #Book.chapters(save) == 5 and not Book.chapters(save)[5].open)
local fall = table.concat(BossWords.SAY.Fall, " ")
check('what she says as she falls is what he remembers ("Until tomorrow")', string.find(fall, "Until tomorrow", 1, true) ~= nil)
local all = true
for name in Book.LESSONS do
	all = all and Book.NOTES[name]
end
for _, c in Book.STORY do
	all = all and Book.NOTES[c.id] and Book.NOTES["call_" .. c.id]
end
check("the server knows the name of everything he only says once", all)

---------------------------------------------------------------------------------------------------
-- The screens
---------------------------------------------------------------------------------------------------
-- (The words in yellow: the line's the same line without them, and never so many that none stands out.)
local odd = nil
for _, l in lines do
	local marked = Talk.mark(l.say)
	local _, opened = string.gsub(marked, "<font ", "")
	local _, shut = string.gsub(marked, "</font>", "")
	if Look.plain(marked) ~= l.say or opened ~= shut or opened > 3 then
		odd = odd or marked
	end
end
-- (Only talk, like "Anything else?", needs none. What teaches somebody something does.)
local teaches, lit, dull = 0, 0, {}
for _, t in Book.TIPS do
	teaches += 1
	if string.find(Talk.mark(t.line.say), "<font ", 1, true) then
		lit += 1
	else
		table.insert(dull, t.line.say)
	end
end
check("the words worth catching are in another colour, three bits of a line at most, and nothing he says is changed by it", odd == nil, odd)
check("...and nearly every tip has some", lit >= teaches * 0.85, lit .. " of " .. teaches .. ": " .. table.concat(dull, " / "))
check("...signs in a line come out as they're written", Look.plain(Talk.mark("Rock & roll <3 for $50!")) == "Rock & roll <3 for $50!", Talk.mark("Rock & roll <3 for $50!"))
local worst = lines[1]
for _, l in lines do
	worst = if #l.say > #worst.say then l else worst
end
for _, device in Draw.devices do
	local name, w, h, touch = device[1], device[2], device[3], device[4]
	local k, room = Look.fit(Vector2.new(w, h), touch)
	Look.scale = k
	local gui = Instance.new("PlayerGui")
	HomeHud.mount(gui, touch, room)
	Talk.unmount()
	Talk.mount(gui, touch, room)
	local shy = nil
	local function draw(shot)
		shy = shy or Draw.words(gui, Look)
		if dir then
			Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
		end
	end
	local function hud(prompt, goal)
		for _ = 1, 30 do
			HomeHud.update({ money = 12450, income = 38, fare = 50, waiting = 0, canSkip = goal ~= nil, alert = false, friends = if goal then nil else 2, boost = 1.3, owner = false, nests = { { rarity = "Common", left = 7 } }, prompt = prompt, goal = goal }, 1 / 30)
		end
	end
	local function run(seconds)
		for _ = 1, seconds * 30 do
			Talk.step(1 / 30)
		end
	end
	local pressed = {}
	Talk.onAnswer = function(k)
		table.insert(pressed, k)
	end
	hud(nil)
	Talk.show(Book.GREET[1].say, "Happy", { { text = "How do I play?" }, { text = "Got a tip?" }, { text = "About Vespera", new = true }, { text = "Bye!" } })
	run(0.2)
	check(name .. ": his words come out letter by letter", not Talk.said() and Draw.on(gui, "Talk").Card.Words.MaxVisibleGraphemes < 10)
	run(3)
	draw("greet")
	local card = Draw.on(gui, "Talk").Card
	check(name .. ": he talks: his name, his picture, his words and your answers", Talk.said() and card.Tag:FindFirstChild("Name").Text == "Orin" and card.Picture:FindFirstChildOfClass("ViewportFrame") ~= nil and #card.Answers:GetChildren() == 4 and card.Answers.Answer3:FindFirstChild("Dot") ~= nil)
	local fits = true
	for _, a in card.Answers:GetChildren() do
		fits = fits and a.Position.X.Offset + a.Size.X.Offset <= card.Size.X.Offset - card.Answers.Position.X.Offset and (not touch or a.Size.Y.Offset >= 44)
	end
	check(name .. ": ...the answers are inside the card, and big enough for a thumb", fits)
	check(name .. ": ...and it leaves most of the screen alone", card.Size.Y.Offset <= h * 0.4 and card.Size.X.Offset <= w * 0.75)
	Load.signalOf(card.Answers.Answer2, "Activated"):Fire()
	check(name .. ": pressing one says which", pressed[1] == 2)
	Talk.move(1)
	Talk.move(1)
	Talk.step(1 / 30)
	check(name .. ": a gamepad can go from one to the next", Talk.picked() == 2 and card.Answers.Answer2.Lift.Scale > 1 and card.Answers.Answer1.Lift.Scale == 1)
	Talk.show(Book.HELP.say, "Happy", (function()
		local out = {}
		for _, t in Book.TOPICS do
			table.insert(out, { text = t.ask })
		end
		return out
	end)(), true)
	run(3)
	draw("help")
	check(name .. ": six things to ask about, and a way back", #card.Answers:GetChildren() == 6 and card:FindFirstChild("Back") ~= nil)
	Talk.show(Book.ABOUT_HER.say, "Worried", { { text = "Who's Vespera?" }, { text = "What happened?" }, { text = 'Why "Hollow"?', new = true }, { text = "Beat her 3 times", shut = true }, { text = "Can we beat her?" } }, true)
	run(3)
	draw("her")
	Talk.show(Book.STORY[2].lines[3].say, "Calm", { { text = "And Vespera?" } })
	run(3)
	draw("story")
	Talk.show(worst.say, "Curious", { { text = "What does that mean?" } })
	run(4)
	draw("longest")
	-- Everything he opens with, over as many answers as there can be: his words keep their size, and all of
	-- it stays on the screen.
	local on = true
	local openers = { Book.GREET_OPEN, Book.GREET_WON, Book.MORE, Book.ABOUT_HER, Book.HELP }
	for _, l in Book.GREET do
		table.insert(openers, l)
	end
	for _, l in openers do
		Talk.show(l.say, l.mood, { { text = "Help me out" }, { text = "Vespera" }, { text = "Orin's story" }, { text = "Show me round" }, { text = "A tip, please" }, { text = "Bye!" } }, true)
		run(0.2)
		draw(if l == Book.GREET_WON then "greetlong" else "greet")
		on = on and card.Size.Y.Offset + 40 <= room.Y
	end
	check(name .. ": whatever he opens with, it all fits on the screen", on, room.Y)
	Talk.hide()
	run(1)
	check(name .. ": and he's gone when you close it", not card.Visible)
	-- In passing.
	hud({ title = "Common cocoon", note = "0:07", ready = false }, "Your first cocoon opens in 0:07")
	Talk.slip(Book.LESSONS.hello[1].say, "Happy")
	run(3)
	draw("slip")
	local slip = Draw.on(gui, "Talk").Slip
	local low = slip.Position.Y.Offset
	check(name .. ": in passing he's small, and clear of what you're standing by", slip.Visible and slip.Size.Y.Offset <= 100 and slip.Words.TextSize >= 16 and low <= Draw.on(gui, "Home").Use.Position.Y.Offset - Draw.on(gui, "Home").Use.Size.Y.Offset)
	Talk.slip(worst.say, "Worried")
	run(4)
	draw("sliplong")
	Talk.tuck(true)
	check(name .. ": ...out of sight while a menu's up, and back after", not slip.Visible and (function()
		Talk.tuck(false)
		return slip.Visible
	end)())
	-- (Asking something: as easy to say no to as yes.)
	Talk.unslip()
	run(1)
	local said = {}
	Talk.onGo = function() table.insert(said, "yes") end
	Talk.onNo = function() table.insert(said, "no") end
	for n, say in { "It's $25K to go in. Would you like to fight her?", "Her gate's open, and it's $25K to go in. Would you fight her now?" } do
		Talk.slip(say, "Worried", "Yes", "No")
		run(5)
		draw(if n == 1 then "ask" else "asklong")
		local yes, no = slip.Go, slip.No
		check(name .. ": a question has a yes and a no, side by side and the same size, clear of his words" .. (if n == 1 then "" else ", however long"), yes.Visible and no.Visible and yes.Size == no.Size and yes.Position.X.Offset + 4 <= no.Position.X.Offset - no.Size.X.Offset and slip.Size.X.Offset + yes.Position.X.Offset - yes.Size.X.Offset >= slip.Words.Position.X.Offset + slip.Size.X.Offset + slip.Words.Size.X.Offset and slip.Words.TextSize >= 16 and (not touch or no.Size.Y.Offset >= 44) and slip.Size.X.Offset <= room.X - 24)
	end
	Load.signalOf(slip.No, "Activated"):Fire()
	Load.signalOf(slip.Go, "Activated"):Fire()
	check(name .. ": ...and each says which", table.concat(said, " ") == "no yes", table.concat(said, " "))
	Talk.unslip()
	run(1)
	Talk.side(true)
	Talk.slip(Book.LESSONS.hello[1].say, "Happy")
	run(4)
	HomeHud.show(false)
	draw("arena")
	check(name .. ": in the arena he's up at the side, not over you", slip.Position.X.Scale == 0 and slip.Position.X.Offset + slip.Size.X.Offset < room.X * 0.42 and slip.Position.Y.Offset + slip.Size.Y.Offset - slip.Picture.Size.Y.Offset >= 54, table.concat({ slip.Position.X.Offset, slip.Size.X.Offset, room.X, slip.Position.Y.Offset, slip.Size.Y.Offset, slip.Picture.Size.Y.Offset }, " "))
	do
		-- (With the battle's own screen up behind him: what's under the clock can still be read, and he can be shut up.)
		Hud.mount(gui, touch, room)
		local four = {}
		for n = 1, 4 do
			four[n] = { id = n, rarity = "Common", state = "untouched", mine = false }
		end
		for _ = 1, 10 do
			Hud.update({ phase = "Fight", left = 60, playing = true, cocoons = four, weapon = "Bat", health = 100, cooldowns = { Boost = { left = 0, of = 12 }, Shove = { left = 0, of = 6 } }, boosting = false, guide = { text = "Grab a cocoon, any cocoon, and hold on to it.", hot = false } }, 1 / 30)
		end
		draw("battle")
		local top = Draw.on(gui, "Fight").Top
		local under, wide = top.Position.Y.Offset, 0
		for _, part in { top.Clock, top.Line, top.Cocoons } do
			under += part.Size.Y.Offset + top:FindFirstChildOfClass("UIListLayout").Padding.Offset
		end
		under -= top:FindFirstChildOfClass("UIListLayout").Padding.Offset
		for n = 1, 4 do
			wide += top.Cocoons["Cocoon" .. n].Size.X.Offset
		end
		local x = slip.Close
		local from = slip.Position.Y.Offset + math.min(0, x.Position.Y.Scale * slip.Size.Y.Offset + x.Position.Y.Offset - x.Size.Y.Offset / 2)
		check(name .. ": ...nor over the row of cocoons", from >= under - 1 and slip.Picture.Size.X.Offset - 6 < room.X / 2 - wide / 2, from .. " " .. under .. ", " .. slip.Picture.Size.X.Offset .. " " .. room.X / 2 - wide / 2)
		Hud.unmount()
	end
	check(name .. ": no words cut off, and none that had to go tiny to fit", shy == nil, shy)
	Talk.side(false)
	HomeHud.unmount()
end

if dir then
	Draw.pictures(dir)
end
Load.done()
