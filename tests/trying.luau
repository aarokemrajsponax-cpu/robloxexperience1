-- One round with a weapon that's sold for Robux (Config.Try), through the real server and a real screen: asked for
-- in the shop, in hand for that round and only that, and never theirs.
-- lune run tests/trying.luau [touch]
local Play = require("./play")
local Load = Play.Load
local check, ava, tick, find, press = Load.check, Play.ava, Play.tick, Play.find, Play.press
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local Panel = Load.module("src/client/UI/Panel")
local Bases = Load.module("src/server/Services/Bases")

local function shown(text)
	for _, d in ava.PlayerGui:GetDescendants() do
		if d:IsA("TextLabel") and string.find(d.Text, text, 1, true) then
			return true
		end
	end
	return false
end
local function body()
	return ava.Character
end

Play.stand(Plot.Arrive)
tick(4)
Play.snatch()
Load.server = true
local save = Bases.saveOf(ava)
Load.server = false
save.step, save.opened, save.rides, save.money, save.won = 0, 3, Config.Try.rides, 3000, 1
save.hatching, save.queue = {}, {}
save.presents.day, save.goals.day = 1e6, 1e6
local offered = false
for _ = 1, 60 do
	tick(0.5)
	offered = offered or string.find(find("Home/Goal/Text").Text, "Free try: Storm Hammer for one round!", 1, true) ~= nil
end
check("after a few rounds, the goal line offers a round with one", offered, find("Home/Goal/Text").Text)
local held = save.weapon
press("Home/Goal/Go")
tick(1)
check("...GO: the shop, on the right page", Panel.current() == "Shop")
local try
for _, d in ava.PlayerGui:GetDescendants() do
	try = if d.Name == "TryStorm" then d else try
end
Load.signalOf(try, "Activated"):Fire()
tick(1)
check("...asked for: theirs for the next round", save.trying == "Storm")
Panel.close()
local told = false
for _ = 1, 60 do
	tick(0.1)
	told = told or shown("Storm Hammer: yours to try!")
end
check("...and they're told so, once the shop's shut", told)

-- Up they go.
press("Home/Play")
local seen, tagged, said = nil, nil, false
for _ = 1, 900 do
	tick(0.1)
	if Play.phase() == "Look" or Play.phase() == "Fight" then
		seen = seen or body():GetAttribute("Weapon")
		tagged = tagged or body():GetAttribute("Trying")
		said = said or shown("FREE TRY: Storm Hammer")
	end
	if Play.phase() == "Fight" then
		break
	end
end
tick(1)
check("in the round: in their hand, and it says for how long", seen == "Storm" and tagged == "Storm" and said, tostring(seen))
check("...spent: once is once", save.trying == "" and save.tries.Storm == true and not save.weapons.Storm and save.weapon == held)
Play.untilPhase("Results", 400)
local thanked = false
for _ = 1, 600 do
	tick(0.1)
	thanked = thanked or shown("Hope you liked the Storm Hammer!")
	if thanked then
		break
	end
end
check("home again: one line about where to find it, and that's all", thanked and ava:GetAttribute("Place") == "home" and body():GetAttribute("Weapon") == nil)
tick(8)
press("Home/Play")
Play.untilPhase("Look", 200)
tick(1)
check("the round after: their own again", body():GetAttribute("Weapon") == held and body():GetAttribute("Trying") == nil, tostring(body():GetAttribute("Weapon")))
local n, which = Play.cut()
check("no words cut off anywhere on the way", n == 0, which)
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
