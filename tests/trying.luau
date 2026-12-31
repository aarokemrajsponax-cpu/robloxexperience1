-- One round with a weapon or a power that's sold for Robux (Config.Try), through the real server and a real screen:
-- asked for in the shop, in hand (or on a button) for that round and only that, never again, and never theirs.
-- lune run tests/trying.luau [touch] (a hammer; on a touch screen a Freeze; or THING=Guard and so on)
local process = require("@lune/process")
local Play = require("./play")
local Load = Play.Load
local check, ava, tick, find, press = Load.check, Play.ava, Play.tick, Play.find, Play.press
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local Panel = Load.module("src/client/UI/Panel")
local Menus = Load.module("src/client/UI/Menus")
local Bases = Load.module("src/server/Services/Bases")
local Try = Load.module("src/shared/Try")
local THING = process.env.THING or (if process.args[1] == "touch" then "Freeze" else "Storm")
local NAME, power = Try.name(THING), Try.kind(THING) == "ability"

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
-- What they've got it in: their hand, or one of their buttons.
local function holds()
	if not power then
		return body():GetAttribute("Weapon") == THING
	end
	for k = 1, Config.Slots do
		if body():GetAttribute("Slot" .. k) == THING then
			return true
		end
	end
	return false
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
-- (They've had the ones that come before it.)
for _, name in Config.Try.things do
	if name == THING then
		break
	end
	save.tries[name] = true
	save.triedAt, save.rides = Config.Try.rides, Config.Try.rides + Config.Try.rest
end
local offered = false
for _ = 1, 100 do
	tick(0.5)
	offered = offered or string.find(find("Home/Goal/Text").Text, "Free try, if you like: " .. NAME .. ", for one round", 1, true) ~= nil
end
check("after a few rounds, the goal line offers a round with one", offered, find("Home/Goal/Text").Text)
local held = save.weapon
press("Home/Goal/Go")
tick(1)
check("...GO: the shop, on the right page", Panel.current() == "Shop")
local function button(what)
	for _, d in ava.PlayerGui.Panel:GetDescendants() do
		if d:IsA("TextButton") and d.Name == what then
			return d
		end
	end
	return nil
end
-- What's on the button beside the price: nil, if there's none.
local function says()
	local b = button("Try" .. THING) or button("Next")
	return b and string.gsub(b.Face.Does.Text, "\n", " ") or nil
end
-- (The server knows something this screen doesn't yet, and says no.)
save.tries[THING] = true
Load.signalOf(button("Try" .. THING), "Activated"):Fire()
tick(0.5)
check("the server says no: the button's as it was, and they're told why", says() == "Try free" and save.trying == "" and shown("You can't try that one just now"), tostring(says()))
save.tries[THING] = nil
tick(4)
Load.signalOf(button("Try" .. THING), "Activated"):Fire()
local first = says()
tick(1)
check("...asked for: theirs for the next round", save.trying == THING)
tick(8)
check("...and the button says so from the press on, and goes on saying it", first == "In Next Round" and says() == "In Next Round", tostring(says()))
Panel.close()
tick(1)
Menus.open(if power then "Abilities" else "Weapons")
tick(0.5)
Load.signalOf(button(THING), "Activated"):Fire()
tick(0.5)
check("...in the other menu it's in as well, opened later", says() == "In Next Round", tostring(says()))
Panel.close()
local told = false
for _ = 1, 60 do
	tick(0.1)
	told = told or shown(NAME .. ": yours to try!")
end
check("...and they're told so, once the shop's shut", told)

-- Up they go.
press("Home/Play")
local seen, tagged, said = nil, nil, false
for _ = 1, 900 do
	tick(0.1)
	if Play.phase() == "Look" or Play.phase() == "Fight" then
		seen = seen or holds()
		tagged = tagged or body():GetAttribute("Trying")
		said = said or shown("FREE TRY: " .. NAME)
	end
	if Play.phase() == "Fight" then
		break
	end
end
tick(1)
check("in the round: they have it, and it says for how long", seen == true and tagged == THING and said, tostring(tagged))
check("...spent: once is once", save.trying == "" and save.tries[THING] == true and not Try.owns(save, THING) and save.weapon == held and not table.find(save.slots, THING))
-- (In the middle of the round it's for, there's no such button any more: it's in their hand.)
Menus.open(if power then "Abilities" else "Weapons")
tick(0.5)
local there = button(THING)
if there then
	Load.signalOf(there, "Activated"):Fire()
	tick(0.5)
end
check("...and nothing's promised for another", Panel.current() == nil or (there ~= nil and says() == nil), tostring(says()))
Panel.close()
Play.untilPhase("Results", 400)
local thanked = false
for _ = 1, 600 do
	tick(0.1)
	thanked = thanked or shown("Hope you liked the " .. NAME .. "!")
	if thanked then
		break
	end
end
check("home again: one line about where to find it, and that's all", thanked and ava:GetAttribute("Place") == "home" and body():GetAttribute("Weapon") == nil)
tick(8)
press("Home/Play")
Play.untilPhase("Look", 200)
tick(1)
check("the round after: their own again", body():GetAttribute("Weapon") == held and not holds() and body():GetAttribute("Trying") == nil, tostring(body():GetAttribute("Weapon")))
save.rides += 1000
check("...and it's never offered again, however long they play", not Try.can(save, THING))
local n, which = Play.cut()
check("no words cut off anywhere on the way", n == 0, which)
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
