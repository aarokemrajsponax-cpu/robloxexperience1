-- A slow start: the player is in the game well before the world has all been sent to them.
local Load = require("./load")
Load.late = true
local Play = require("./play")
local check, played, tick, find, ava = Load.check, Load.played, Play.tick, Play.find, Play.ava
local Workspace = Load.dm:GetService("Workspace")
local root = ava.Character.HumanoidRootPart

check("no world yet, and the loading doors are up already", Workspace:FindFirstChild("Lobby") == nil and find("Doors").Enabled and find("Doors/Title").Text == "SNATCH A COCOON")
tick(3)
check("they're held still, with no floor to stand on", root.Anchored == true)
tick(9)
check("the doors stay shut, and say what they're waiting for", find("Doors").Enabled and math.abs(find("Doors/Left").Position.X.Scale) < 0.01 and find("Doors/Title").Text == "LOADING THE ISLAND" and (played.ding or 0) == 0, find("Doors/Title").Text)
Play.come()
tick(0.4)
check("the island's here: they can walk", root.Anchored == false)
tick(1.5)
check("...and the doors open on it", not find("Doors").Enabled and played.ding == 1)
tick(3.5) -- (the raccoon's entrance first)
check("the home screen is up, with everything in it", find("Home").Enabled and find("Home/Menus/Goals") ~= nil and #Workspace.HomeModels:GetChildren() >= 1)
Play.snatch()
tick(1)
Play.press("Home/Play")
Play.untilPhase("Fight", 40)
tick(1)
check("and a round goes as it always does, cocoons and all", ava:GetAttribute("Place") == "arena" and find("Fight").Enabled and #Workspace.Cocoons:GetChildren() > 0 and #Workspace.CocoonModels:GetChildren() == #Workspace.Cocoons:GetChildren())

-- Somebody whose screen never says the island's there.
do
	local Bases = Load.module("src/server/Services/Bases")
	local home = Bases.peek().homes[ava]
	Play.press("Fight/Leave")
	tick(0.3)
	Play.press("Fight/Leave") -- ("Sure?")
	tick(4)
	check("back home, and free to walk", ava:GetAttribute("Place") == "home" and not root.Anchored)
	home.landed, home.came = false, Load.clock
	Bases.arrive(ava)
	local held = root.Anchored
	tick(40)
	local still = root.Anchored
	tick(8)
	check("a screen that never says so: held a while, and never for good", ava:GetAttribute("Place") == "home" and held and still and not root.Anchored)
	home.landed = false
	Bases.arrive(ava)
	home.save.money = 5000
	Load.signalOf(Load.dm:GetService("ReplicatedStorage").Remotes.Ask, "OnServerEvent"):Fire(ava, "ride")
	check("...and a ride lets them go at once", home.landed)
end
local n, which = Play.cut()
check("no words cut off anywhere on the way", n == 0, which)
check("nothing went wrong on the way", next(Play.broken) == nil)
Load.done()
