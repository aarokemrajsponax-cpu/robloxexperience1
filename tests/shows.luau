-- The owner's shows from one player's own screen: Orin's scene, the sky, a light to stand in and what comes
-- of it, the coins, a way out, being left alone in the middle of something, and Vespera's gate woken by hand.
-- The real client against the real server, frame by frame. lune run tests/shows.luau [touch]
local Load = require("./load")
local Config = Load.module("src/shared/Config")
Config.Owner.userId = 501
do
	local save = Load.copy(Load.module("src/server/Services/Data").TEMPLATE)
	save.step, save.money, save.won, save.opened, save.rides, save.reached = 0, 9000, 5, 6, 5, 9
	save.pets = { { uid = 1, id = "lion", level = 3 }, { uid = 2, id = "lamb", level = 1 }, { uid = 3, id = "swan", level = 2, finish = "Gold" } }
	save.nextPet, save.seen = 4, 5000
	save.orin.snatched, save.orin.toured, save.orin.met = true, true, true
	Load.saves["501"] = save
end
-- (One in the morning in New York: the gate's shut for two hours yet.)
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 5 * 3600 - 5000
local Play = require("./play")
local check, played = Load.check, Load.played
local Vector3 = Load.Vector3
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Shows, Server = Load.module("src/shared/Shows"), Load.module("src/server/Services/Shows")
local ShowScene, ShowView = Load.module("src/client/Controllers/ShowScene"), Load.module("src/client/Views/ShowView")
local Home, Panel = Load.module("src/client/Controllers/Home"), Load.module("src/client/UI/Panel")
local Court, Plot = Load.module("src/server/Services/Court"), Load.module("src/shared/Plot")
local GateView, Billing = Load.module("src/client/Views/GateView"), Load.module("src/client/UI/Billing")
local Motion, Bases = Load.module("src/server/Motion"), Load.module("src/server/Services/Bases")
local ava, camera, tick, find, press, save = Play.ava, Play.camera, Play.tick, Play.find, Play.press, Play.save
local B = Config.Shows.beat
local function put(at)
	ava.Character:PivotTo(Load.CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
local function words()
	for _, d in find("Billing"):GetDescendants() do
		if d.Name == "Title" and d:IsA("Frame") then
			for _, t in d:GetChildren() do
				if t:IsA("TextLabel") then
					return t.Text
				end
			end
		end
	end
	return ""
end
local function begin(id, seed)
	return Server.begin(id, Workspace:GetServerTimeNow() + 0.5, seed or 4)
end
local function now()
	return Shows.now(Workspace:GetServerTimeNow())
end

tick(8)
for _ = 1, 40 do
	if not Home.calm() then
		tick(0.5)
	end
end
check("at home, with nothing going on", Home.atHome() and Home.calm() and find("Home").Enabled)
put(Plot.CENTRE + Vector3.new(0, 0.4, 62))
tick(0.5)
local stood = camera.CFrame.Position

-- A whole one.
begin("Thunder")
tick(1.4)
check("the owner starts one: the camera's on Orin, and what's on the screen is out of the way", ShowScene.filming() and camera.CameraType.Name == "Scriptable" and not find("Home").Enabled and Workspace:FindFirstChild("ShowScene") ~= nil and (camera.CFrame.Position - stood).Magnitude > 60)
check("...only the one Orin", Load.module("src/client/Views/OrinView").elsewhere)
check("...with a way out of it", find("Billing"):FindFirstChild("Skip", true).Visible)
check("...he says what he's up to", find("Billing"):FindFirstChild("Words", true) ~= nil)
check("...and the sky's as it was till he's done it", ShowView.air() == nil)
tick(B - 1.4 + 0.5 + 0.5)
check("he pulls the lever: the sky turns, there and then", ShowView.air() ~= nil)
tick(1.4)
check("...and what it's called lands on the screen", words() == "THUNDERSTORM" or words() == Config.Shows.List.Thunder.name, words())
tick(3.4)
check("nine seconds, and the camera's their own again, where they were", not ShowScene.filming() and camera.CameraType.Name == "Custom" and find("Home").Enabled and Workspace:FindFirstChild("ShowScene") == nil and (camera.CFrame.Position - stood).Magnitude < 1, tostring((camera.CFrame.Position - stood).Magnitude))
tick(3.4)
local plan, t = now()
local light = nil
for _, l in plan.acts[1].lights do
	if not light and l.at > t - 2 and l.lands > t + 3 then
		light = l
	end
end
check("the line at the top says what to do", string.find(find("Home/Goal/Text").Text, "Stand in a light", 1, true) ~= nil, find("Home/Goal/Text").Text)
check("...the card by PLAY says what's on, and how long's left", find("Home/Season/Face/Name").Text == Config.Shows.Acts.Thunder.name and string.find(find("Home/Season/Face/Line").Text, "left", 1, true) ~= nil, find("Home/Season/Face/Line").Text)
put(light.spot)
tick(0.3)
check("...and in one, to stay put", find("Home/Goal/Text").Text == "Stay in the light!", find("Home/Goal/Text").Text)
local function mutated()
	local n = 0
	for _, p in save().pets do
		n += if p.mutation then 1 else 0
	end
	return n
end
local before = mutated()
while select(2, now()) < light.lands + 0.6 do
	tick(0.1)
end
check("they stood in it: struck, and a pet of theirs is Shocked for good", mutated() == before + 1 and (save().pets[1].mutation or save().pets[2].mutation or save().pets[3].mutation) == "Shocked", mutated())
tick(1)
local said = nil
for _, d in find("Herald"):GetDescendants() do
	if d:IsA("TextLabel") and string.find(d.Text, "Shocked", 1, true) then
		said = d.Text
	end
end
check("...and they're told which", said ~= nil)
Server.stop()
tick(3)
check("the owner stops it: the sky, the card and the line are all as they were", ShowView.air() == nil and now() == nil and find("Home/Goal/Text").Text ~= "Stay in the light!" and not string.find(find("Home/Goal/Text").Text, "light", 1, true))

-- Out of it at once.
begin("Meteors", 9)
tick(1.6)
check("another, and they've somewhere to be", ShowScene.filming())
Load.signalOf(find("Billing"):FindFirstChild("Skip", true), "Activated"):Fire()
tick(0.15)
check("...SKIP: straight back", not ShowScene.filming() and camera.CameraType.Name == "Custom" and Workspace:FindFirstChild("ShowScene") == nil)
tick(5)
check("...and the show's on all the same", ShowView.air() ~= nil and not ShowScene.filming())
Server.stop()
tick(3)

-- In the middle of something.
press("Home/Menus/Pets")
tick(0.6)
check("with a menu open", Panel.current() == "Pets", Panel.current())
begin("Gold", 12)
tick(2)
check("...it's left alone: no scene, and the menu's still there", not ShowScene.filming() and Panel.current() == "Pets" and camera.CameraType.Name == "Custom")
Panel.close()
tick(9)
check("...but the gold rains on them like anybody", ShowView.air() ~= nil and Shows.act(now()).kind == "Gold")
check("...with the line to say so, and music of its own", find("Home/Goal/Text").Text == Config.Shows.Acts.Gold.line and Home.music() == "rush", find("Home/Goal/Text").Text)
local money, falls = save().earned, nil
local p, at = now()
for _, c in p.acts[1].coins do
	if not falls and c.at > at + 0.5 then
		falls = c
	end
end
while select(2, now()) < falls.at do
	tick(0.1)
end
put(falls.spot)
tick(1.5)
check("...and a coin run through is theirs", save().earned >= money + Config.Shows.coinLeast, save().earned - money)
Server.stop()
tick(3)

-- By the owner's own hand.
ava:SetAttribute("Owner", "Tyler")
tick(0.3)
press("Home/Owner")
tick(0.4)
press("Panel/Shade/Window/Body/Page/Admin/Go")
tick(1.9)
check("the owner presses START: their panel's out of the way, and it begins", Panel.current() == nil and ShowScene.filming() and now() ~= nil and now().id == "Admin")
tick(5)
check("...ADMIN ABUSE across the screen", words() == "ADMIN ABUSE", words())
tick(4.5)
check("...and as it starts, it's twice the money", Bases.times == 2, Bases.times)
press("Home/Owner")
tick(0.4)
press("Panel/Shade/Window/Body/Page/Stop")
tick(0.2)
press("Panel/Shade/Window/Body/Page/Stop")
tick(1)
check("...STOP, pressed twice, and it's over, the money with it", now() == nil and Bases.times == 1)
press("Panel/Shade/Window/Head/Close")
tick(2.5)

-- The gate.
press("Home/Owner")
tick(0.4)
press("Panel/Shade/Window/Body/PageVespera")
tick(0.3)
press("Panel/Shade/Window/Body/Page/Gate/Open")
tick(1.5)
check("the owner opens Vespera's gate: Orin sees to it", ShowScene.filming() and Storage.Vespera:GetAttribute("Open") == true)
tick(B - 1.2)
check("...and it waits for him", GateView.open() == 0 and Storage.Vespera:GetAttribute("Open") == true, GateView.open())
tick(4)
check("...she's awake", words() == "SHE'S AWAKE!" and GateView.open() > 0.3, words() .. " " .. GateView.open())
tick(4.5)
check("...and they're back", not ShowScene.filming() and camera.CameraType.Name == "Custom" and find("Home").Enabled)
local n, all = Play.cut()
check("no words cut off anywhere", n == 0, all)
Load.done()
