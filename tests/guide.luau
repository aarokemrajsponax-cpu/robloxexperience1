-- A brand-new player with Orin, from the doors opening to the end of the first minutes, then his
-- story, his tips and Vespera's gate: the real client against the real server, frame by frame.
-- lune run tests/guide.luau [touch]
local Load = require("./load")
-- (Eight minutes to three in the morning in New York, on Wednesday the 14th of October 2026. The
-- clock here is five thousand seconds behind the server's.)
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 6 * 3600 + 40 * 60 - 5000
local heard = Load.speech() -- (what's said out loud, by Orin and by whoever calls the battle)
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
	return if s and s.Visible and Orin.peek().word then Load.plain(s.Words.Text) else ""
end
local function card()
	local c = find("Talk/Card")
	return if c and c.Visible and Orin.chatting() then Load.plain(c.Words.Text) else ""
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
-- What the one yellow line under the stars says to do.
local function goal()
	local g = find("Home/Goal")
	return if g and g.Visible then g.Text.Text else ""
end
local function ringed(path)
	local fight = string.match(path, "^Fight/(.+)")
	local b = if fight then find("Fight"):FindFirstChild(fight, true) else find(path) -- (on a computer they're in a row)
	local ring = b and b:FindFirstChild("CueRing")
	return ring ~= nil and ring.Visible
end
-- (SNAP=<folder>: what's on the screen at that moment, for tools/ui/render.py to draw.)
local process, Draw = require("@lune/process"), require("./draw")
local function snap(name)
	if process.env.SNAP then
		tick(0.35)
		Draw.screen(Play.gui, if touch then { 844, 390 } else { 1280, 720 }, process.env.SNAP .. "/" .. (if touch then "phone-" else "desktop-") .. name .. ".json")
	end
end
-- What the line under the clock says to do, in a fight.
local function told()
	local line = find("Fight/Top/Line")
	return if line and find("Fight").Enabled and line.Visible then line.Text else ""
end
-- The arrows on the ground, the ones that are lit up.
local function arrows()
	local n = 0
	for _, d in (Workspace:FindFirstChild("Guide") or Workspace):GetChildren() do
		n += if d.Name == "Arrow" and d.Transparency < 0.5 and d.CFrame.Position.Y > -50 then 1 else 0
	end
	return n
end
local Practice, Coach = Load.module("src/client/Controllers/Practice"), Load.module("src/client/Controllers/Coach")
local First = Load.module("src/shared/First")
stand(Plot.Arrive)
check("he says nothing while the doors are shut", slip() == "")
tick(5.4)
check("the doors open, and there he is in your hall, close by", OrinView.at() ~= nil and gap(ava.Character.HumanoidRootPart.CFrame.Position) < 14, gap(ava.Character.HumanoidRootPart.CFrame.Position))
check("...and shouts what to do, in a small slip that covers nothing", has(slip(), "Get him") and find("Home").Enabled and not find("Talk"):FindFirstChild("Card"), slip())
check("the server remembers he's said it", save().orin.hello == true)
check("a row of five empty stars, with what they're for at the end of it", stars() == 0 and find("Home/Stars/Prize/Egg") ~= nil, stars())
check("and no PLAY button at all", not find("Home/Play").Visible and First.locked(save()))
Load.server = true
Bases.ask(ava, "ride")
Load.server = false
tick(1)
check("...nor any other way up: the server says no as well", ava:GetAttribute("Place") == "home" and save().rides == 0, ava:GetAttribute("Place"))
local opened = Load.clock
Play.snatch()
check("...no more of that once they have", not has(slip(), "Get him"), slip())
local Reveal = Load.module("src/client/Controllers/Reveal")
local began
for _ = 1, 40 do
	tick(0.05)
	began = began or (Reveal.running() and Load.clock) or nil
end
check("...and it opens in their hands, there and then", began ~= nil and began - opened < 3, began and began - opened)
local done
for _ = 1, 240 do
	tick(0.05)
	if not Reveal.running() then
		done = Load.clock
		break
	end
end
check("...a pet, about ten seconds after they got here, without a single thing to read", done ~= nil and done - opened < 11 and #save().pets == 1 and save().opened == 1, done and done - opened)
check("...and they can move again", Workspace.CurrentCamera.CameraType.Name == "Custom" and find("Home").Enabled)
tick(1.5)
check("snatched back, and opened: that's two stars", stars() == 2, stars())
local said = listen(14)
check("...then what it's for and what's next, in one breath", has(said, "GIANT") and has(said, "Press PLAY"), said)
check("...and out loud", (function()
	local all = table.concat(heard.played, " | ")
	return has(all, "Get him!") and has(all, "Press play!")
end)(), table.concat(heard.played, " | "))
check("straight away there's PLAY, with a mark on it and the way there on the ground", find("Home/Play").Visible and ringed("Home/Play") and arrows() >= 4 and has(goal(), "Press PLAY"), goal() .. " " .. arrows())
island(frame * Vector3.new(0, 0, 40))
tick(4)
check("he leads the way there", gap(Plot.CENTRE) < 45, gap(Plot.CENTRE))

---------------------------------------------------------------------------------------------------
-- The first battle
---------------------------------------------------------------------------------------------------
press("Home/Play")
tick(2.2)
check("up in the arena he isn't in the way", ava:GetAttribute("Place") == "arena" and not find("Home").Enabled and save().rides == 1)
Play.untilPhase("Look", 30)
local match = Round.peek().match
check("(a round is on)", match ~= nil)
do
	-- They do just what they're told, from the moment they're let go.
	local Room, Motion = Load.module("src/shared/Room"), Load.module("src/server/Motion")
	local called = heard
	table.clear(called.played)
	local seen, order, rings, longest, blank, heard = {}, {}, {}, 0, 0, ""
	local won, titles, clocked, backs, frights = false, {}, false, 0, 0
	local bare, heldFor, dropAt, half, dropped, prize = 0, 0, nil, nil, nil, nil
	local Surround = Load.module("src/client/UI/Surround")
	Surround.last = nil
	for n = 1, 20 * 110 do
		tick(0.05)
		local title = find("Fight"):FindFirstChild("Intro", true)
		if title and title.Visible then
			titles[title.Place.Text] = true
		end
		clocked = clocked or ringed("Fight/Clock")
		local phase = Play.phase()
		if phase ~= "Look" and phase ~= "Fight" then
			break
		end
		local s = slip()
		if s ~= "" and not has(heard, s) then
			heard ..= " | " .. s
		end
		local t = told()
		if t ~= "" and not seen[t] then
			seen[t] = true
			table.insert(order, t)
			snap("battle-" .. #order)
		end
		blank = if t == "" and n > 40 and phase == "Look" then blank + 0.05 else 0
		longest = math.max(longest, blank)
		for _, name in { "Hit", "Grab", "Boost" } do
			rings[name] = rings[name] or ringed("Fight/" .. name)
		end
		local step, mine = Coach.peek(), ava.Character:GetAttribute("Holding")
		for _, thing in match.things do
			prize = prize or (Config.Rarities[thing.rarity].order >= Config.Rarities.Legendary.order and thing.rarity) or nil
		end
		local notice = find("Herald/Notice/Title")
		if notice and notice.Parent.Visible then
			titles[notice.Text] = true
		end
		-- (Whenever there's one in their hands there's a button that puts it down.)
		local down = find(if touch then "Fight/Grab" else "Fight/Keys/Grab")
		heldFor = if mine then heldFor + 1 else 0
		if heldFor > 2 and phase == "Fight" and not (down.Visible and down.Does.Text == "Hold to drop") then
			bare += 1
		end
		-- (Once, they hold it down: let go too soon it's nothing, half a second and it's on the ground.)
		if heldFor == 24 and not dropAt and phase == "Fight" then
			dropAt = n
			Play.key("E", "down")
		elseif dropAt and n == dropAt + 7 then
			half = mine ~= nil and down.Face.Cover.Size.Y.Scale > 0.4
			snap("dropping")
		elseif dropAt and n == dropAt + 15 then
			dropped = mine == nil
			Play.key("E", "up")
		end
		if step.target and not mine and phase == "Look" or (phase == "Fight" and not mine and step.id == "go" and step.target) then
			Play.walkTo(step.target.CFrame.Position, 16)
		end
		if dropAt and n < dropAt + 17 then
			continue
		elseif step.id == "grab" and n % 4 == 0 then
			Play.key("E")
		elseif step.id == "back" and step.target then
			backs += 1
			Play.walkTo(step.target.CFrame.Position, 16)
		elseif (step.id == "shove" or step.id == "hit") and n % 6 == 0 then
			Play.key("F")
		elseif step.id == "boost" and n % 10 == 0 then
			Play.key("Q")
		end
		won = won or mine ~= nil
		if Surround.last then
			frights += 1
			Surround.last = nil
		end
	end
	local after = false
	for t in seen do
		after = after or has(t, "wants your cocoon! RUN!")
	end
	print("  told: " .. table.concat(order, " | "))
	check("from the first second they can move, they're told where to run", has(order[1] or "", "Pick a cocoon") or has(order[1] or "", "Stay close"), order[1])
	check("...with no gap in it while they look round", longest < 2.5, longest)
	check("...then which button, and it's marked", seen[if touch then "Tap Grab!" else "Press E to grab it!"] and rings.Grab, table.concat(order, " | "))
	check("...then to hold on till the end", seen["Hold it till the clock hits 0!"] == true or not won, table.concat(order, " | "))
	check("doing what it says gets them a cocoon in their hands", won)
	check("...and then somebody comes for it, and it says so: how to run is learnt here", after or not won, table.concat(order, " | "))
	check("...with a fright round the edges of the screen", frights > 0, frights)
	print("  sent to get it back for " .. backs / 20 .. " seconds; " .. frights .. " bursts")
	check("whenever they've got one, the button to put it down is there", won and bare == 0, bare)
	check("...it fills up while it's held, and then it's down", dropAt ~= nil and half == true and dropped == true, tostring(half) .. " " .. tostring(dropped))
	check("there's a Legendary to win in it, at the least, and it says so", prize ~= nil and titles["A LEGENDARY!"] == true or (prize ~= nil and prize ~= "Legendary"), prize)
	check("nobody talks over it: Orin's quiet up there", heard == "", heard)
	check("...only whoever calls it, and not much: when it starts, and the end counted down", (function()
		local all = table.concat(called.played, " ")
		return has(all, "Snatch!") and has(all, "Ten seconds! Three! Two! One!") and #called.played <= 32
	end)(), table.concat(called.played, " | "))
	check("the title says what it's all about, the first time", titles["GRAB A COCOON!"] == true)
	check("while they hold one, it's the clock that's marked", clocked or not won)
end
-- (Whether or not somebody got it off them in the end, this time they won one.)
if save().won == 0 then
	save().won = 1
	Load.server = true
	Bases.give(ava, "Rare", true)
	Bases.ripen(ava)
	Load.server = false
	changed()
end
said = ""
for _ = 1, 30 * 4 do
	tick(0.25)
	if ava:GetAttribute("Place") == "home" and find("Home").Enabled then
		break
	elseif Play.phase() ~= "Results" and find("Fight/Leave") and find("Fight/Leave").Visible then
		press("Fight/Leave")
		tick(0.3)
	end
end
check("home again", ava:GetAttribute("Place") == "home")
check("...with nothing of the arena's left on the ground", Coach.peek().id == "" and find("Home").Enabled)
said = listen(30)
check("he's pleased, and says it's ready to open", has(said, "You won one") and has(said, "ready already"), said)
check("with the rest of the five stars to get, there's nothing else to press yet", not find("Home/Menus/Goals").Visible and find("Home/Play").Visible)
stand(Plot.Nests[save().hatching[#save().hatching].nest] + Vector3.new(-4, -0.6, 0))
tick(0.5)
check("standing by the cocoon, the button is still the cocoon's, and marked", find("Home/Use/Face/Title").Text == "Open " .. save().hatching[#save().hatching].rarity .. " cocoon" and ringed("Home/Use"))
use()
tick(3)
check("while it opens he keeps quiet", slip() == "" and find("Reveal").Enabled)
press("Reveal/Next")
said = listen(16)
check("then: what pets do while they're out, and where the money is", has(said, "made you money") and has(said, "green pad"), said)
check("...from beside the pad", gap(frame * Plot.Pad) < 13)
check("still two stars, and arrows all the way to the pad", stars() == 2 and lights() >= 3, tostring(stars()) .. " " .. lights())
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
	check("...that go as they're run through", popped >= all - 2 and lights() <= 2, popped .. " of " .. all .. ", " .. lights() .. " left")
end
stand(Plot.Pad)
tick(2)
check("on the pad: the third", stars() == 3, stars())
said = listen(18)
check("then: get strong, on the punching bag", has(said, "workout") and has(goal(), "punching bag"), said .. " / " .. goal())
do
	local bag
	for _, m in Plot.Stations do
		bag = if m.kind == "power" then m else bag
	end
	check("...and he's stood by it", gap(frame * bag.at) < 14, gap(frame * bag.at))
	stand(bag.at + Vector3.new(4, 0, 0))
	tick(0.5)
	check("...the button for it is marked", ringed("Home/Use"), find("Home/Use/Face/Title").Text)
	use()
	tick(1)
	check("while they work out, that star waits", stars() == 3, stars())
	tick(3.6)
	check("stronger: the fourth", stars() == 4 and save().levels.power == 1, stars())
end

-- The last of them: the raccoon's back.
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
do
	local heard, filmed, stages, words, rings, plays = "", false, {}, {}, {}, 0
	local began = Load.clock
	local good = Play.practice(60, function(f)
		local s = slip()
		if s ~= "" and not has(heard, s) then
			heard ..= " | " .. s
		end
		filmed = filmed or Practice.filming()
		plays += if find("Home").Enabled and find("Home/Play").Visible and Practice.on() and stages.chase then 1 else 0
		if f then
			stages[f.stage] = true
			if told() ~= "" then
				words[told()] = true
			end
			for _, name in { "Hit", "Grab" } do
				rings[name] = rings[name] or ringed("Fight/" .. name)
			end
		end
	end)
	check("he's in the middle of a sentence about their prize when the raccoon comes for it", has(heard, "this beauty is all y") and filmed, heard)
	check("...hit him, grab it, hold it: all of a battle, and won", good and stages.chase and stages.loose and stages.hold and stages.won, good)
	local all = {}
	for w in words do
		table.insert(all, w)
	end
	check("...with a line for each bit of it, and the button for it marked", #all >= 4 and rings.Hit and rings.Grab, table.concat(all, " | "))
	check("...in under a minute, and PLAY keeps out of the way till it's over", Load.clock - began < 50 and plays == 0, Load.clock - began)
end
check("all five stars, and the prize is theirs, once", save().step == 0 and rare() == rares + 1, rare() - rares)
do
	local big = {}
	for _ = 1, 60 do
		tick(0.1)
		local t = find("Herald/Notice/Title")
		if t and t.Parent.Visible then
			big[t.Text] = true
		end
	end
	check("...and said, big", big["ALL FIVE STARS!"] == true)
end
said = listen(30)
check("...he's proud of them, and it's ready to open", has(said, "You beat him") and has(goal(), "Open your"), said .. " / " .. goal())
check("...then the row's put away", stars() == nil, stars())
check("all of it is saved", save().orin.done and save().orin.train and save().orin.prize and save().orin.pad)
save().money = 500

---------------------------------------------------------------------------------------------------
-- Round the buttons
---------------------------------------------------------------------------------------------------
do
	-- (Which of them there are, and which have NEW on them.)
	local function buttons()
		local there, new = {}, {}
		for _, name in { "Pets", "Goals", "Weapons", "Abilities", "Style", "Shop", "Codes", "Phone" } do
			local b = find("Home/Menus/" .. name)
			if b and b.Visible then
				table.insert(there, name)
				if b:FindFirstChild("New") then
					table.insert(new, name)
				end
			end
		end
		for _, name in { "Friends", "Vespera", "Season" } do
			if find("Home/" .. name).Visible then
				table.insert(there, name)
			end
		end
		return table.concat(there, " "), table.concat(new, " ")
	end
	local function up(rides)
		save().rides = rides
		changed()
		tick(1.5)
		return buttons()
	end
	past()
	local there, new = buttons()
	check("back from their first battle: a few more things to press, not everything at once", there == "Pets Goals Weapons Abilities Shop Codes", there)
	check("...and it says which are new", new == "Goals Weapons Abilities", new)
	snap("home-1")
	press("Home/Menus/Weapons")
	tick(0.5)
	local _, after = buttons()
	check("...till they've had a look", after == "Goals Abilities", after)
	press("Home/Menus/Weapons")
	tick(0.5)
	there, new = up(2)
	check("a second battle: the next few", string.find(there, "Style Shop Codes Phone", 1, true) ~= nil and string.find(there, "Friends", 1, true) == nil and string.find(new, "Style Phone", 1, true) ~= nil, there .. " / " .. new)
	snap("home-2")
	there, new = up(3)
	check("and a third: that's all of it", string.find(there, "Pets Goals Weapons Abilities Style Shop Codes Phone Friends", 1, true) ~= nil and string.find(there, "Season", 1, true) ~= nil, there .. " / " .. new)
	snap("home-3")
	local Book = Load.module("src/shared/OrinBook")
	local function his()
		local c = find("Pointer/Card/Words")
		return c and c.Text
	end
	tick(6)
	check("no tour of all the buttons unless they ask for one: they've somewhere to be", not find("Pointer").Enabled and not save().orin.tour)
	past()
	Orin.tour()
	tick(3)
	check("asked for: he's on the screen itself, at the first button, with a border round it", find("Pointer").Enabled and his() == Book.TOUR[1].press and find("Pointer/Ring").Visible, his())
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
Load.module("src/client/Controllers/Sense").reset()
local n, last = 0, ""
for k = 1, 300 do
	-- (Somebody pottering about, not somebody who's gone off and left it on.)
	stand(Plot.Arrive + Vector3.new(k % 7, 0, 0))
	Load.clock += 1.8
	tick(0.2)
	local t = slip()
	if t ~= "" and t ~= last then
		n += 1
	end
	last = t
end
check("...and on, it's one every few minutes, no more", save().settings.tips == true and n >= 2 and n <= 4, n)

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
