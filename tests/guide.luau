-- A brand-new player with Orin, from the doors opening to the end of the first minutes, then his
-- story, his tips and Vespera's gate: the real client against the real server, frame by frame.
-- lune run tests/guide.luau [touch]
local Load = require("./load")
-- (Eight minutes to three in the morning in New York, on Wednesday the 14th of October 2026. The
-- clock here is five thousand seconds behind the server's.)
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 6 * 3600 + 40 * 60 - 5000
local Play = require("./play")
local check, played = Load.check, Load.played
local Vector3, CFrame = Load.Vector3, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Bases = Load.module("src/server/Services/Bases")
local Book = Load.module("src/shared/OrinBook")
local Config = Load.module("src/shared/Config")
local Data = Load.module("src/server/Services/Data")
local Domain = Load.module("src/shared/Domain")
local Motion = Load.module("src/server/Motion")
local Orin = Load.module("src/client/Controllers/Orin")
local OrinView = Load.module("src/client/Views/OrinView")
local Court = Load.module("src/client/Controllers/Court")
local Plot = Load.module("src/shared/Plot")
local Round = Load.module("src/server/Services/RoundService")
local ava, touch = Play.ava, Play.touch
local tick, find, press, use, save, stand = Play.tick, Play.find, Play.press, Play.use, Play.save, Play.stand
local frame = Plot.frame(Play.base)
local Input = Load.services.UserInputService

local function slip()
	local s = find("Talk/Slip")
	return if s and s.Visible and Orin.peek().word then s.Words.Text else ""
end
local function card()
	local c = find("Talk/Card")
	return if c and c.Visible and Orin.chatting() then c.Words.Text else ""
end
-- Everything he says until he stops, or for this long.
local function listen(seconds)
	local all = {}
	for _ = 1, seconds * 4 do
		tick(0.25)
		local s = slip()
		if s ~= "" and all[#all] ~= s then
			table.insert(all, s)
		end
		if #all > 0 and s == "" and #Orin.peek().queue == 0 then
			break
		end
	end
	return table.concat(all, " | ")
end
local function has(text, part)
	return string.find(text, part, 1, true) ~= nil
end
-- (The server's own way of saying a save has changed.)
local function changed()
	local home = Bases.peek().homes[ava]
	home.dirty, home.only, home.seen = true, false, true
end
local function island(at)
	ava.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
local function gap(at)
	local his = OrinView.at()
	return if his then Vector3.new(his.X - at.X, 0, his.Z - at.Z).Magnitude else math.huge
end
-- (Straight past anything he has to say.)
local function past()
	for _ = 1, 80 do
		if not Orin.peek().word and #Orin.peek().queue == 0 then
			return
		end
		Orin.hush()
		tick(1)
	end
end
-- Picks an answer by what it says.
local function answer(text)
	for _, a in find("Talk/Card/Answers"):GetChildren() do
		if a.Face.Does.Text == text then
			press("Talk/Card/Answers/" .. a.Name)
			return true
		end
	end
	return false
end
local function through(most)
	local all = {}
	for _ = 1, most do
		tick(3)
		table.insert(all, card())
		if #find("Talk/Card/Answers"):GetChildren() > 1 then
			break
		end
		press("Talk/Card/Answers/Answer1")
	end
	return table.concat(all, " | ")
end

---------------------------------------------------------------------------------------------------
-- The first minutes
---------------------------------------------------------------------------------------------------
-- How many of the five stars at the top are lit (nil: there's no row of them).
local function stars()
	local row = find("Home/Stars")
	if not row or not row.Visible then
		return nil
	end
	local n = 0
	for k = 1, 5 do
		n += if row["Star" .. k].Lit.Visible then 1 else 0
	end
	return n
end
-- (The most lights that went out one after another on one way.)
local Trail = Load.module("src/client/Views/Trail")
local popped, pop_ = 0, Trail.pop
Trail.pop = function(at, k)
	popped += 1
	pop_(at, k)
end
local function lights()
	local n = 0
	for _, d in (Workspace:FindFirstChild("Guide") or Workspace):GetChildren() do
		n += if d.Name == "Light" and d.Transparency == 0 then 1 else 0
	end
	return n
end
stand(Plot.Arrive)
check("he says nothing while the doors are shut", slip() == "")
tick(5.4)
check("the doors open, and there he is in your hall, close by", OrinView.at() ~= nil and gap(ava.Character.HumanoidRootPart.CFrame.Position) < 14, gap(ava.Character.HumanoidRootPart.CFrame.Position))
check("...and shouts what to do, in a small slip that covers nothing", has(slip(), "snatch it back") and find("Home").Enabled and not find("Talk"):FindFirstChild("Card"))
check("the server remembers he's said it", save().orin.hello == true)
check("a row of five empty stars, with what they're for at the end of it", stars() == 0 and find("Home/Stars/Prize/Egg") ~= nil, stars())
Play.snatch()
check("...no more of that once they have", not has(slip(), "snatch it back"), slip())
tick(1.5)
check("snatched back: that's the first star", stars() == 1, stars())
local said = listen(14)
check("...then who he is and what's next, and goes to stand by the cocoon", has(said, "I'm Orin") and has(said, "Open it") and gap(frame * Plot.Nests[1]) < 12, said)
stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
check("he says it once", select(2, string.gsub(said, "Open it", "")) == 1 and listen(5) == "", said)
check("standing by the cocoon, the button is still the cocoon's", find("Home/Use/Face/Title").Text == "Open Common cocoon")
use()
tick(3)
check("while it opens he keeps quiet", slip() == "" and find("Reveal").Enabled)
press("Reveal/Next")
said = listen(16)
check("then: what pets are for, and where the money is", has(said, "makes money") and has(said, "glowing pad"), said)
check("...from beside the pad", gap(frame * Plot.Pad) < 13)
check("opened: the second star, and little lights all the way to the pad", stars() == 2 and lights() >= 3, tostring(stars()) .. " " .. lights())
do
	-- (Run it, as they would: along the way they mark, through the door.)
	popped = 0
	local all, y = lights(), ava.Character.HumanoidRootPart.CFrame.Position.Y
	for _, d in Workspace.Guide:GetChildren() do
		if d.Name == "Light" and d.Transparency == 0 and popped < all - 1 then
			local to = d.CFrame.Position
			local from = ava.Character.HumanoidRootPart.CFrame.Position
			for k = 1, 6 do
				island(from:Lerp(Vector3.new(to.X, y, to.Z), k / 6))
				tick(0.05)
			end
		end
	end
	check("...that go out as they're run through", popped >= all - 2 and lights() <= 2, popped .. " of " .. all .. ", " .. lights() .. " left")
end
stand(Plot.Pad)
tick(2)
check("on the pad: the third", stars() == 3, stars())
said = listen(18)
check("then: the arena, and that the first ride's free", has(said, "ARENA") and has(said, "free"), said)
island(frame * Vector3.new(0, 0, 40))
tick(4)
check("he leads the way there", gap(Plot.CENTRE) < 45, gap(Plot.CENTRE))
press("Home/Play")
tick(2.2)
check("up in the arena he isn't in the way", ava:GetAttribute("Place") == "arena" and not find("Home").Enabled)
Play.untilPhase("Look", 30)
said = ""
for _ = 1, 60 do
	tick(0.25)
	said ..= " " .. slip()
end
check("...he tells you how a round works, from the side of the screen", has(said, "Grab a cocoon") and has(said, "at zero") and has(said, "Bonk them") and find("Talk/Slip").Position.X.Scale == 0, string.sub(said, 1, 200))
local match = Round.peek().match
check("(a round is on)", match ~= nil)
Load.server = true
if match then
	for id, o in match.contest.objects do
		if o.state ~= "held" then
			match.contest:grab("p501", id, Load.clock)
			break
		end
	end
	if not match.contest.fighters.p501.holding then
		local _, any = next(match.contest.objects)
		any.state, any.holder = "held", "p501"
		match.contest.fighters.p501.holding = any.id
	end
	match:settle()
end
Load.server = false
said = ""
for _ = 1, 40 do
	tick(0.1)
	said ..= " " .. slip()
end
check("...and cheers the first time you hold one", has(said, "You've got it"), string.sub(said, 1, 200))
-- (Home again, with one won.)
save().won += 1
changed()
tick(0.5)
press("Fight/Leave")
tick(0.3)
if ava:GetAttribute("Place") ~= "home" then
	press("Fight/Leave")
end
tick(3)
check("home again", ava:GetAttribute("Place") == "home")
tick(2)
check("been up and played: the fourth", stars() == 4, stars())
save().money = 500
-- (They'd found the treadmill by themselves already: they're shown to a machine that costs less.)
save().levels.speed = 1
changed()
said = listen(30)
check("he's pleased, and says where it went", has(said, "YOU WON ONE") and has(said, "in your base already"), said)
check("...and what the four machines do", has(said, "Treadmill: speed") and has(said, "Grip trainer"), said)
check("...standing by them", gap(frame * Plot.Stations[1].at) < 12, gap(frame * Plot.Stations[1].at))
stand(Plot.Stations[4].at + Vector3.new(4, 0, 0))
tick(0.5)
local rares = 0
local function rare()
	local n = 0
	for _, h in save().hatching do
		n += if h.rarity == Config.Economy.firstPrize then 1 else 0
	end
	for _, q in save().queue do
		n += if q == Config.Economy.firstPrize then 1 else 0
	end
	return n
end
rares = rare()
use()
tick(1)
check("while they work out, the last star waits", stars() == 4, stars())
tick(3.6)
check("stronger: all five, still up to be seen", stars() == 5, stars())
check("...and Orin's present is in their base, once", rare() == rares + 1, rare() - rares)
tick(0.6)
check("...and said, big", find("Herald") ~= nil and find("Herald/Notice/Title") ~= nil and find("Herald/Notice/Title").Text == "ALL FIVE STARS!")
said = listen(30)
check("...then the row's put away", stars() == nil, stars())
check("a workout done, and that's the lot: he says so", save().step == 0 and has(said, "FIVE STARS") and has(said, "new buttons"), said)
check("all of it is saved", save().orin.done and save().orin.train and save().orin.arena and save().orin.pad)

---------------------------------------------------------------------------------------------------
-- Round the buttons
---------------------------------------------------------------------------------------------------
do
	local Book = Load.module("src/shared/OrinBook")
	local function his()
		local c = find("Pointer/Card/Words")
		return c and c.Text
	end
	tick(2)
	check("then he's on the screen itself, at the first button, with a border round it", find("Pointer").Enabled and his() == Book.TOUR[1].press and find("Pointer/Ring").Visible, his())
	check("...and not in the hall as well", OrinView.at() == nil)
	local seen = {}
	for _, stop in Book.TOUR do
		if his() == stop.press then
			press("Home/Menus/" .. stop.menu)
			tick(1.8)
			if his() == stop.inside then
				table.insert(seen, stop.menu)
				press("Pointer/Card/Key")
				tick(1.8)
			end
		end
	end
	check("all six, one press each, and a word about each", #seen == 6, table.concat(seen, ", "))
	check("...then where to find him, and off to play", his() == Book.TOUR_END and has(his(), "close by"), his())
	press("Pointer/Card/Key")
	tick(1.5)
	check("...saved: he won't do that again unasked", save().orin.tour == true and not find("Pointer").Enabled and OrinView.at() ~= nil)
end

---------------------------------------------------------------------------------------------------
-- Talking to him
---------------------------------------------------------------------------------------------------
past()
stand(Plot.Arrive)
tick(3)
local his = OrinView.at()
island(his - Vector3.new(4, his.Y - Plot.FLOOR, 0))
tick(0.5)
check("standing by him: a way to talk", find("Home/Use").Visible and find("Home/Use/Face/Title").Text == "Talk to Orin", find("Home/Use/Face/Title").Text)
use()
tick(2)
check("he turns to you, with five things to ask", card() ~= "" and #find("Talk/Card/Answers"):GetChildren() == 5 and not find("Home/Use").Visible)
answer("How do I play?")
tick(2)
check("how to play: six short topics", #find("Talk/Card/Answers"):GetChildren() == 6)
answer("Cocoons")
said = through(6)
check("...cocoons, a line at a time, and back to the topics", has(said, "last one holding it") and has(said, "sent to your base") and #find("Talk/Card/Answers"):GetChildren() == 6, said)
press("Talk/Card/Back")
tick(1)
answer("Got a tip?")
tick(3)
check("a tip, when asked", card() ~= "" and #find("Talk/Card/Answers"):GetChildren() == 1, card())
press("Talk/Card/Answers/Answer1")
tick(1)
answer("About Vespera")
tick(2)
check("ask about her, and he goes quiet", has(card(), "You want to know about her") and #find("Talk/Card/Answers"):GetChildren() == 2)
answer("Who's Vespera?")
tick(2)
check("...she's his cousin", has(card(), "She's my cousin") and find("Talk/Card/Answers/Answer1").Face.Does.Text == "Your cousin?!")
said = through(6)
check("...and that's all he'll say for now", save().orin.who == true and #find("Talk/Card/Answers"):GetChildren() == 3 and find("Talk/Card/Answers/Answer2").Face.Does.Text == "Win 3 cocoons", said)
press("Talk/Card/Answers/Answer2")
tick(1)
check("...a part that's still shut stays shut", #find("Talk/Card/Answers"):GetChildren() == 3 and not save().orin.happened)
answer("Can we beat her?")
said = through(8)
check("...how to beat her, and when she's next awake, from her real clock", has(said, "stronger than she looks") and has(said, "opens at 3 AM Eastern, in ") and not has(said, "{"), said)
if not touch then
	Input.InputBegan:Fire({ KeyCode = Load.roblox.Enum.KeyCode.ButtonB, UserInputType = Load.roblox.Enum.UserInputType.Gamepad1 }, false)
	tick(0.5)
	check("a gamepad: B goes back", #find("Talk/Card/Answers"):GetChildren() == 5)
	Input.InputBegan:Fire({ KeyCode = Load.roblox.Enum.KeyCode.DPadRight, UserInputType = Load.roblox.Enum.UserInputType.Gamepad1 }, false)
	Input.InputBegan:Fire({ KeyCode = Load.roblox.Enum.KeyCode.ButtonX, UserInputType = Load.roblox.Enum.UserInputType.Gamepad1 }, false)
	tick(1)
	check("...the pad picks an answer, and X says it", #find("Talk/Card/Answers"):GetChildren() == 6)
	Input.InputBegan:Fire({ KeyCode = Load.roblox.Enum.KeyCode.One, UserInputType = Load.roblox.Enum.UserInputType.Keyboard }, false)
	tick(1)
	check("...and so do the number keys", has(card(), "This is your home"))
end
island(frame * Vector3.new(0, 0, 60))
tick(1)
check("walk away, and the talk's over", not Orin.chatting() and not find("Talk/Card").Visible)

---------------------------------------------------------------------------------------------------
-- Things he notices
---------------------------------------------------------------------------------------------------
save().won = 3
changed()
stand(Plot.Arrive)
said = listen(30)
check("three cocoons won: he's ready to say more", has(said, "you asked me about Vespera"), said)
past()
local gate = Plot.around(Domain.GATE.turn, Domain.GATE.far)
island((gate * CFrame.new(0, 0, 40)).Position)
said = listen(24)
check("her gate, the first time: whose it is, and why he stays out here", has(said, "Hollow Monarch") and has(said, "my cousin") and has(said, "Not yet"), said)
check("...he's there with you, off to the side of it", gap((gate * CFrame.new(0, 0, 30)).Position) < 20 and gap((gate * CFrame.new(0, 0, 12)).Position) > 12)
past()
stand(Plot.Arrive)
-- (On to a little before three.)
local s = Storage.Vespera
local function wait_(want, most)
	local all = {}
	for _ = 1, most do
		tick(0.5)
		local t = slip()
		if t ~= "" and all[#all] ~= t then
			table.insert(all, t)
		end
		if want(table.concat(all, " | ")) then
			break
		end
	end
	return table.concat(all, " | ")
end
Load.clock += math.max(0, s:GetAttribute("Opens") - (Load.clock + 5000) - Config.Vespera.soon - 4)
said = wait_(function(t)
	return has(t, "Do you feel that")
end, 60)
check("five minutes before: he feels it coming, with the true time left", string.find(said, "opens in 4:%d%d") ~= nil or string.find(said, "opens in 5 ?m") ~= nil or has(said, "opens in 4m"), said)
past()
Load.clock += math.max(0, s:GetAttribute("Opens") - (Load.clock + 5000) - 3)
said = wait_(function(t)
	return has(t, "power isn't everything")
end, 80)
check("she wakes: he says so in his own way, the first time", s:GetAttribute("Open") == true and has(said, "Her gate's opening") and has(said, "can't run") and has(said, "power isn't everything"), said)
check("...and it's remembered, so it's shorter next time", save().orin.woke == true)
past()
Court.last = { won = false }
said = wait_(function(t)
	return #t > 0
end, 20)
check("beaten by her: he's kind about it", (function()
	for _, l in Book.EVENT.lost do
		if said == l.say then
			return true
		end
	end
	return false
end)(), said)
past()
Court.last = { won = true }
save().vespera.wins = 1
save().vespera.day = s:GetAttribute("Day")
changed()
said = listen(20)
check("she's beaten: he can't believe it, and thanks you", has(said, "You actually did it") and has(said, "Thank you"), said)
past()
-- Rare pets, and tips.
Orin.hatched("Golden Eclipse Wolf", true)
tick(1.5)
check("a rare pet makes him shout", has(slip(), "A Golden Eclipse Wolf"), slip())
past()
Orin.hatched("Moss Pup", false)
tick(1.5)
check("...an ordinary one doesn't", slip() == "")
save().settings.tips = false
changed()
local quiet = true
-- (Minutes at a time: the clock jumps on between looks. What he says stays up longer than a jump.)
for _ = 1, 140 do
	Load.clock += 1.8
	tick(0.2)
	quiet = quiet and slip() == ""
end
check("with his tips turned off he keeps them to himself", quiet)
Load.server = true
Bases.ask(ava, "setting", { tips = true })
changed() -- (their own screen has it already, from the button they pressed)
Load.server = false
tick(0.5)
local n, last = 0, ""
for _ = 1, 300 do
	Load.clock += 1.8
	tick(0.2)
	local t = slip()
	if t ~= "" and t ~= last then
		n += 1
	end
	last = t
end
check("...and on, it's one every few minutes, no more", save().settings.tips == true and n >= 1 and n <= 3, n)

---------------------------------------------------------------------------------------------------
-- A long collection, and never a trade
---------------------------------------------------------------------------------------------------
do
	-- (Sorting every pet they have, once for each kind of cocoon, is far too slow to do on every frame.)
	local Economy = Load.module("src/shared/Economy")
	local s, real, n = save(), Economy.spares, 0
	local was = table.clone(s)
	Economy.spares = function(x)
		n += 1
		return real(x)
	end
	local function give(count)
		local pets = {}
		for k = 1, count do
			pets[k] = { uid = 5000 + k, id = "pup", level = 1, finish = nil }
		end
		s.pets, s.step = pets, 0
		s.spaces, s.rides, s.hatching, s.queue = 4, 5, {}, {} -- (a cocoon that's ready would come first)
		Load.server = true
		Bases.touch(ava)
		Load.server = false
		tick(1)
	end
	local function line()
		return find("Home/Goal/Text").Text
	end
	give(8)
	check("too few to trade: nothing's said of it", string.find(line(), "spare", 1, true) == nil, line())
	give(40)
	check("five to spare: they're told", string.find(line(), "Five spare pets", 1, true) ~= nil, line())
	n = 0
	tick(2)
	check("...which is worked out when their pets change, not on every frame", n <= 2, n)
	give(8)
	check("...and not said once they've gone", string.find(line(), "spare", 1, true) == nil, line())
	Economy.spares = real
	for _, name in { "pets", "spaces", "step", "rides", "hatching", "queue" } do
		s[name] = was[name]
	end
	Load.server = true
	Bases.touch(ava)
	Load.server = false
	tick(1)
end

---------------------------------------------------------------------------------------------------
-- What the server lets a screen say
---------------------------------------------------------------------------------------------------
local before = save().money
Load.server = true
for _, x in { "nonsense", 5, {}, string.rep("a", 5000), "hello" } do
	Load.clock += 1
	Bases.ask(ava, "orin", x)
end
Load.server = false
local count = 0
for name in save().orin do
	count += if Book.NOTES[name] then 0 else 1
end
check("the server only writes down names it knows, and they're worth nothing", count == 0 and save().money - before < 5000)
check("a new save has none of it", next(Data.TEMPLATE.orin) == nil and Data.TEMPLATE.settings.tips == true)
check("he has a voice", (played.orin or 0) > 10, played.orin)
local broken = 0
for _ in Play.broken do
	broken += 1
end
check("nothing broke, on any frame", broken == 0, broken)
local mean, worst = Play.times()
print(string.format("  a frame took %.1f ms on average, %.1f at worst", mean * 1000, worst * 1000))
check("quick enough to draw", mean < 0.012, mean)
do
	local n, which = Play.cut()
	check("no words cut off anywhere on the way, and none that had to go tiny to fit", n == 0, which)
end
Load.done()
