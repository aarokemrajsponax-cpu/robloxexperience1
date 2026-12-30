-- The real client scripts against the real server, frame by frame: one player's screen through
-- whole rounds, and everything that can happen to them. It catches anything that would stop a
-- client dead (Roblox carries on without that script; a player just sees a broken game).
local Play = require("./play")
local Load = Play.Load
local check, played = Load.check, Load.played
local Vector3 = Load.Vector3
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Round = Load.module("src/server/Services/RoundService")
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local ava, camera, touch, character, frame = Play.ava, Play.camera, Play.touch, Play.character, Play.frame
local tick, find, phase, untilPhase, key, walkTo, press, use = Play.tick, Play.find, Play.phase, Play.untilPhase, Play.key, Play.walkTo, Play.press, Play.use
local base, stand, save, safely = Play.base, Play.stand, Play.save, Play.safely

---------------------------------------------------------------------------------------------------
-- The first minutes, at home
---------------------------------------------------------------------------------------------------
check("a new player starts in their own base, behind shut doors", base == 1 and ava:GetAttribute("Place") == "home" and find("Doors").Enabled)
tick(2.5)
check("...the doors open on it", not find("Doors").Enabled and (played.ding or 0) == 1)
-- The raccoon: a film of him first, and nothing else on the screen.
local thief = Workspace:FindFirstChild("Bandit")
local camera = Workspace.CurrentCamera
check("...on a raccoon coming in after their cocoon: a film, with nothing to press", thief ~= nil and camera.CameraType == Load.roblox.Enum.CameraType.Scriptable and find("Caper") ~= nil and not find("Home").Enabled and (played.comet or 0) == 1)
tick(0.35)
check("...he has it, and his name's on the screen", find("Caper/Card").Visible and find("Caper/Card/Name").Text == "BANDIT RACCOON" and (played.landBoom or 0) >= 1)
tick(2.4)
check("...and in under three and a half seconds the camera's theirs again, and the screen", camera.CameraType == Load.roblox.Enum.CameraType.Custom and not find("Caper/Card").Visible and camera.FieldOfView < 72, camera.FieldOfView)
check("the home screen is up and the fight screen isn't", find("Home").Enabled and not find("Fight").Enabled)
check("the first thing there is: a raccoon in front of them, with their cocoon", thief ~= nil and string.find(find("Home/Goal/Text").Text, "Catch him") ~= nil and (function()
	for _, m in Workspace.HomeModels:GetChildren() do
		if m.Name == "Cocoon" and (m.PrimaryPart.CFrame.Position - Play.plot * Plot.Nests[1]).Magnitude < 8 then
			return false
		end
	end
	return true
end)(), find("Home/Goal/Text").Text)
tick(0.6)
check("...and one button, that says what to do", find("Home/Use").Visible and find("Home/Use/Face/Title").Text == "SNATCH IT BACK!")
use()
tick(0.4)
check("...a press, and it's over their head, with the sound of a steal", (played.steal or 0) >= 1 and not find("Home/Use").Visible)
tick(2.2)
check("...then it's back in its nest, he's gone, and the server knows", Workspace:FindFirstChild("Bandit") == nil and save().orin.snatched == true)
save().hatching[1].opens += 6 -- (it would be ready by now)
Load.module("src/server/Services/Bases").touch(ava)
tick(0.6)
check("told what to do next: go and win one of their own", string.find(find("Home/Goal/Text").Text, "Press PLAY") ~= nil and find("Home/Nests/Egg1") ~= nil, find("Home/Goal/Text").Text)
check("...and it's there, in its nest, with the arrow pointing at it", #Workspace.HomeModels:GetChildren() >= 1 and Workspace:FindFirstChild("Guide") ~= nil)
check("no round runs with nobody in it", phase() == "Idle")
stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
tick(0.3)
check("standing by it: how long is left", find("Home/Use").Visible and find("Home/Use/Face/Title").Text == "Common cocoon")
use()
tick(0.2)
check("...it can't be opened early", #save().pets == 0 and (played.nope or 0) >= 1)
tick(9)
camera.CFrame = Load.CFrame.lookAt(ava.Character.HumanoidRootPart.CFrame.Position + Load.Vector3.new(0, 8, 16), ava.Character.HumanoidRootPart.CFrame.Position)
check("then it's ready", find("Home/Use/Face/Title").Text == "Open Common cocoon")
use()
tick(0.5)
check("opening: the camera moves in and everything else clears away", find("Reveal").Enabled and not find("Home").Enabled and camera.CameraType.Name == "Scriptable" and #save().pets == 1)
tick(4.5)
check("...the shapes go by and stop, it bursts, and there's the pet", (played.ding or 0) >= 4 and (played.crack or 0) >= 1 and (played.reveal or 0) >= 1 and find("Reveal/Card").Visible and find("Reveal/New").Visible)
press("Reveal/Next")
tick(1.8)
check("...a press carries on", not find("Reveal").Enabled and find("Home").Enabled and camera.CameraType.Name == "Custom")
check("the pet is on its stand", (function()
	for _, m in Workspace.HomeModels:GetChildren() do
		if m:GetAttribute("Pet") == save().pets[1].id then
			return true
		end
	end
	return false
end)())
save().rides = 1 -- (as if home from the first battle: the rest of the first minutes)
Load.module("src/server/Services/Bases").touch(ava)
tick(0.5)
check("next: collect what it earned", string.find(find("Home/Goal/Text").Text, "pad") ~= nil, find("Home/Goal/Text").Text)
stand(Plot.Pad)
do
	local seen = false
	local at = ava.Character.HumanoidRootPart.CFrame.Position
	camera.CFrame = Load.CFrame.lookAt(at + Load.Vector3.new(0, 8, 16), at)
	for _ = 1, 12 do
		tick(0.05)
		seen = seen or find("Home/FlyingCoin") ~= nil
	end
	tick(1.4)
	check("coins fly from the pad into the money, and are gone when they get there", seen and find("Home/FlyingCoin") == nil)
end
check("the pad pays out, with a sound", save().money >= 60 and (played.coins or 0) >= 1 and find("Home/Money/Amount").Text ~= "$0", save().money)
save().step, save().rides = 0, 0
Load.module("src/server/Services/Bases").touch(ava)
tick(0.5)
check("next: PLAY", string.find(find("Home/Goal/Text").Text, "PLAY") ~= nil and find("Home/Play/Face/Fare").Text == "Free ride")
-- Every menu, and pressing things in them.
local config_ = Load.module("src/shared/Config")
for _, name in { "Pets", "Goals", "Weapons", "Guide", "Settings" } do
	press("Home/Menus/" .. name)
	tick(0.4)
	check("the " .. name .. " menu opens", find("Panel/Shade/Window/Body") ~= nil and #find("Panel/Shade/Window/Body"):GetChildren() > 0)
end
press("Panel/Shade/Window/Body/Music/Step0")
tick(0.3)
check("...music off, at once and on the server", save().settings.music == 0 and Load.dm:GetService("SoundService").Music.Volume == 0)
press("Panel/Shade/Window/Head/Close")
tick(0.2)
check("...and closes", find("Panel/Shade") == nil)
if not touch then
	-- (Roblox's chat is drawn over everything: it can't be left on top of a menu.)
	local chat = Load.Instance.new("ChatWindowConfiguration")
	chat.Name = "ChatWindowConfiguration"
	chat.Parent = Load.dm:GetService("TextChatService")
	press("Home/Menus/Goals")
	tick(0.4)
	local away = chat.Enabled
	press("Panel/Shade/Window/Head/Close")
	tick(0.3)
	check("the chat's out of the way of a menu, and back after", away == false and chat.Enabled == true)
	chat:Destroy()
	for _, name in { "E", "Backspace" } do
		press("Home/Menus/Goals")
		tick(0.4)
		local up = find("Panel/Shade") ~= nil
		key(name)
		tick(0.3)
		check(name .. " shuts a menu too", up and find("Panel/Shade") == nil)
	end
end
-- (Made by a script, a ScreenGui draws by the wrong order unless it's told.)
do
	local wrong = nil
	for _, g in ava:FindFirstChildOfClass("PlayerGui"):GetChildren() do
		if g:IsA("ScreenGui") and g.ZIndexBehavior.Name ~= "Sibling" then
			wrong = g.Name
		end
	end
	check("every screen is drawn in the right order", wrong == nil, wrong)
end
-- The window's made smaller, with a menu open, and big again.
do
	local clear = find("Clear")
	local whole = clear.AbsoluteSize
	press("Home/Menus/Weapons")
	tick(0.4)
	clear.AbsoluteSize = if touch then Load.roblox.Vector2.new(700, 270) else Load.roblox.Vector2.new(900, 460)
	tick(0.8)
	local stage = find("Home/Stage")
	check("the window changes size: every screen is made again to fit, with the menu still open", stage ~= nil and find("Fight/Stage") ~= nil and find("Panel/Stage/Shade/Window/Body") ~= nil and stage.Money.Amount.Text ~= "$0" and find("Home").Enabled and not find("Fight").Enabled)
	clear.AbsoluteSize = whole
	tick(0.8)
	check("...and back", find("Home/Stage") == nil and find("Panel/Shade/Window/Body") ~= nil and find("Home/Money/Amount").Text ~= "$0" and #ava:FindFirstChildOfClass("PlayerGui"):GetChildren() == #(function()
		local names = {}
		for _, g in ava:FindFirstChildOfClass("PlayerGui"):GetChildren() do
			if not table.find(names, g.Name) then
				table.insert(names, g.Name)
			end
		end
		return names
	end)())
	press("Panel/Shade/Window/Head/Close")
	tick(0.3)
end
-- An ability and a trail, bought and used from here on.
save().money = 10000000
for _, x in { { "Abilities", "Shield" }, { "Abilities", "Decoy" }, { "Style", "Skyline" } } do
	press("Home/Menus/" .. x[1])
	tick(0.4)
	-- (Its tile on the shelf, then the button under the big picture of it.)
	press("Panel/Shade/Window/Body/Shelf/" .. x[2])
	tick(0.2)
	press("Panel/Shade/Window/Body/Stage/Get")
	tick(0.4)
	press("Panel/Shade/Window/Head/Close")
	tick(0.4)
end
check("two abilities and a trail, bought from the menus", save().slots[1] == "Shield" and save().slots[2] == "Decoy" and save().trail == "Skyline")
check("...the trail is on, for everyone to see", ava.Character.HumanoidRootPart:FindFirstChild("StyleTrail") ~= nil)
press("Home/Menus/Style")
tick(0.3)
press("Panel/Shade/Window/Head/TabAuras")
tick(0.3)
press("Panel/Shade/Window/Body/Shelf/Orbit")
tick(0.2)
press("Panel/Shade/Window/Body/Stage/Get")
tick(0.5)
check("...and an aura, going round them", save().aura == "Orbit" and ava.Character:FindFirstChild("StyleShard") ~= nil)
press("Panel/Shade/Window/Head/Close")
-- A goal finished, three alike fused, and a star: from the button to the server and back again.
do
	local Goals = Load.module("src/shared/Goals")
	local Daily = Load.module("src/server/Services/Daily")
	local picks = Goals.picks(ava.UserId, Goals.day(Load.clock + 5000))
	for _, kind in picks do
		Daily.count(ava, kind, 1000)
	end
	tick(1)
	check("goals done: counted on the button, with all three's cocoon announced", find("Home/Menus/Goals/Tally/Count").Text == "3/3" and find("Herald/Notice/Title") ~= nil and find("Herald/Notice/Title").Text == "All three goals done!")
	tick(6)
	-- The day's present: said out loud, with tomorrow's; and ticked off on its page.
	save().presents.day, save().presents.got = -1, 1 -- (the clock here is on day 0)
	Load.module("src/server/Services/Presents").give(ava)
	tick(1)
	check("the day's present comes with a message, and what tomorrow's is", find("Herald/Notice/Title") ~= nil and find("Herald/Notice/Title").Text == "Day 2 present!" and find("Herald/Notice/Line").Text == "Rare cocoon. Tomorrow: money.", find("Herald/Notice/Line") and find("Herald/Notice/Line").Text)
	press("Home/Menus/Goals")
	tick(0.3)
	press("Panel/Shade/Window/Head/TabPresents")
	tick(0.3)
	check("...and it's ticked off on the Presents page", find("Panel/Shade/Window/Body/Day2/What").Text == "Yours!" and find("Panel/Shade/Window/Body/Day3/Day").Text == "Tomorrow")
	press("Panel/Shade/Window/Head/Close")
	tick(0.3)
	table.clear(save().queue)
	local pets = table.clone(save().pets)
	for k = 1, 2 do
		table.insert(save().pets, { uid = 800 + k, id = pets[1].id, level = 1 })
	end
	pets[1].finish = nil
	Load.module("src/server/Services/Bases").touch(ava)
	tick(1)
	press("Home/Menus/Pets")
	tick(0.3)
	press("Panel/Shade/Window/Body/Picked/Fuse")
	press("Panel/Shade/Window/Body/Picked/Fuse")
	tick(1)
	check("three pets fused into a golden one, and there it is", #save().pets == #pets and save().pets[1].finish == "Gold" and string.find(find("Panel/Shade/Window/Body/Picked/Name").Text, "^Golden") ~= nil, find("Panel/Shade/Window/Body/Picked/Name").Text)
	press("Panel/Shade/Window/Head/Close")
	local levels, rich = save().levels, save().money
	save().levels, save().money = { speed = 60, strength = 60, power = 60, grip = 60 }, config_.Stars.price
	Load.module("src/server/Services/Bases").touch(ava)
	tick(1)
	press("Home/Menus/Goals")
	tick(0.3)
	press("Panel/Shade/Window/Head/TabStars")
	tick(0.3)
	press("Panel/Shade/Window/Body/Evolve")
	tick(4)
	check("evolved: the menu shuts, and it's said out loud", save().stars == 1 and find("Panel/Shade") == nil and ava:GetAttribute("Stars") == 1)
	save().levels, save().money = levels, rich
	table.clear(save().queue)
	tick(6)
end
stand(Plot.Arrive)
tick(6) -- (until the notices have gone)
save().money = 0
press("Home/Menus/Weapons")
tick(0.3)
press("Panel/Shade/Window/Body/Shelf/Pan")
tick(0.2)
press("Panel/Shade/Window/Body/Stage/Get")
tick(0.4)
check("something too dear says how much more it takes", find("Toasts/Toast/Text") ~= nil and find("Toasts/Toast/Text").Text == "You need $4.5M more" and not save().weapons.Pan)
press("Panel/Shade/Window/Head/Close")

-- The owner's panel: not for a player, then for the owner.
check("a player has no way into the owner's panel", not find("Home/Owner").Visible)
local config = Load.module("src/shared/Config")
local tylers = config.Owner.userId
config.Owner.userId = ava.UserId
ava:SetAttribute("Owner", "Tyler")
tick(1)
check("the owner does, and a crown over their head", find("Home/Owner").Visible and ava.Character.Head:FindFirstChild("CrownTag") ~= nil)
press("Home/Owner")
tick(0.5)
press("Panel/Shade/Window/Body/PagePowers")
tick(0.5)
press("Panel/Shade/Window/Body/Page/fly/Pick2")
tick(0.6)
check("...flying, from the button to the server and back", ava:GetAttribute("Fly") == true and ava.Character.HumanoidRootPart:FindFirstChild("Flight") ~= nil)
press("Panel/Shade/Window/Body/Page/fly/Pick1")
tick(0.6)
check("...and down again", ava:GetAttribute("Fly") == nil and ava.Character.HumanoidRootPart:FindFirstChild("Flight") == nil)
press("Panel/Shade/Window/Body/PageEvents")
tick(0.3)
press("Panel/Shade/Window/Body/Page/Party1/Go")
tick(0.6)
check("...twice the money: said, and shown over PLAY", find("Home/Season/Face/Name").Text == "2x money" and string.find(find("Home/Season/Face/Line").Text, "left") ~= nil, find("Home/Season/Face/Name").Text)
press("Panel/Shade/Window/Body/Page/Party1/Go")
tick(0.6)
press("Panel/Shade/Window/Head/Close")
tick(0.3)
check("...and off", not find("Home/Season").Visible or find("Home/Season/Face/Name").Text ~= "2x money")
config.Owner.userId = tylers
ava:SetAttribute("Owner", nil)
stand(Plot.Arrive)
tick(8)

---------------------------------------------------------------------------------------------------
-- Up in the elevator, and a round
---------------------------------------------------------------------------------------------------
press("Home/Play")
tick(0.6)
check("PLAY: the elevator doors shut", find("Doors").Enabled and (played.doors or 0) == 1 and math.abs(find("Doors/Left").Position.X.Scale) < 0.01)
tick(1.2)
check("...and open in the arena, with the fight screen up", ava:GetAttribute("Place") == "arena" and not find("Doors").Enabled and find("Fight").Enabled and not find("Home").Enabled)
check("a round starts for one player", untilPhase("Look", 20))
tick(0.5)
local hud = find("Fight")
check("the screen is up, and says what to do", hud ~= nil and find("Fight/Top/Line").Text ~= "")
check("every cocoon is drawn", #Workspace.CocoonModels:GetChildren() == 4)
check("everyone has their weapon in hand", (function()
	local n = 0
	for _, m in Workspace.ComputerPlayers:GetChildren() do
		n += if m:FindFirstChild("Weapon") then 1 else 0
	end
	return n == 5 and ava.Character:FindFirstChild("Weapon") ~= nil
end)())
check("computer players have name plates with their health", (function()
	for _, m in Workspace.ComputerPlayers:GetChildren() do
		if not m.HumanoidRootPart:FindFirstChild("Plate") then
			return false
		end
	end
	return true
end)())
check("the fight starts", untilPhase("Fight", 10))
local match = Round.peek().match
local me = match.contest.fighters.p501
local got = false
for _ = 1, 900 do
	local feet = match.bodies.p501.feet()
	local best, far = nil, math.huge
	for id, o in match.contest.objects do
		local d = (match:objectAt(id) - feet).Magnitude
		if o.state ~= "held" and d < far then
			best, far = id, d
		end
	end
	me.health = 100
	tick(0.05, function()
		if best then
			walkTo(match:objectAt(best), 16)
		end
	end)
	if best and far < 7 then
		key("E")
	end
	if me.holding then
		got = true
		break
	end
end
check("walking up and pressing the button picks one up", got)
tick(0.3)
check("...and the screen shows it, with the grip", find("Fight/You/Holding").Visible and (played.grab or 0) > 0 and find("Fight/Top/Line").Text == "Hold it till the clock hits 0!")
check("...the weapon is put away, and the arms go up", ava.Character:FindFirstChild("Weapon") == nil)
-- (Whoever has one can be told from across the arena: a glow round them, and light behind them as they run.)
local function glow()
	for _, m in Workspace.CocoonModels:GetChildren() do
		local aura = m:FindFirstChild("Aura")
		if aura and aura.Adornee == ava.Character then
			return aura, m:FindFirstChild("Wake"), m
		end
	end
	return nil
end
do
	local aura, wake = glow()
	check("a glow round whoever has it, in its colour, behind walls like anything else", aura ~= nil and aura.Enabled and aura.FillTransparency > 0.7 and tostring(aura.DepthMode) == "Enum.HighlightDepthMode.Occluded")
	tick(0.5)
	aura, wake = glow()
	check("...and no light behind them while they stand", wake == nil or not wake.Enabled)
	local back = ava.Character.HumanoidRootPart.CFrame
	local from = back.Position
	local ran = false
	for _ = 1, 10 do
		me.health = 100
		tick(0.05, function()
			walkTo(from * Vector3.new(0.4, 1, 0.4) + Vector3.new(0, 0, 10), 16)
		end)
		aura, wake = glow()
		ran = ran or (wake ~= nil and wake.Enabled)
	end
	check("...but there is when they run", ran)
	ava.Character:PivotTo(back)
	check("...one light to a cocoon, and no more", (function()
		for _, m in Workspace.CocoonModels:GetChildren() do
			local n = 0
			for _, d in m:GetDescendants() do
				n += if d:IsA("PointLight") then 1 else 0
			end
			if n ~= 1 then
				return false
			end
		end
		return true
	end)())
	-- (Mist, dust or motes in the air: a few, and none for whoever's asked for fewer sparks.)
	local Arenas = Load.module("src/client/Views/ArenaView")
	local function drifting(calm)
		Arenas.step(Load.clock, Load.dm:GetService("ReplicatedStorage").Round, 0, calm)
		local n, most = 0, 0
		for _, d in Workspace.Arena:GetDescendants() do
			if d:IsA("ParticleEmitter") and d.Name == "Drift" and d.Enabled then
				n += 1
				most += d.Rate * d.Lifetime.Max
			end
		end
		return n, most
	end
	check("the arena's air: nothing in it when it's to be calm", drifting(true) == 0)
	local clouds, most = drifting(false)
	check("...and a little of it otherwise", clouds == 1 and most < 70, most)
	local Cocoons = Load.module("src/client/Views/CocoonView")
	local function bright(rarity)
		local v = Cocoons.make(rarity, Workspace)
		local most = 0
		for k = 0, 40 do
			Cocoons.pose(v, Load.CFrame.new(), k * 0.1, nil)
			most = math.max(most, v.built.light.Brightness)
		end
		v.built.model:Destroy()
		return most
	end
	check("the rarer it is the brighter it glows, and a Common one gently", bright("Common") < bright("Rare") and bright("Rare") < bright("Legendary") and bright("Common") < 1.3, bright("Common") .. " " .. bright("Rare") .. " " .. bright("Legendary"))
end
key("F")
tick(0.3)
check("the same button shoves while holding", (played.shove or 0) > 0 and me.shoveAt > Load.clock - 1)
key("Q")
tick(0.3)
check("boost: a sound, and the button shows it recharging", (played.boost or 0) > 0 and me.boostAt > Load.clock - 1 and (function()
	local b = if touch then find("Fight/Boost") else find("Fight/Keys/Boost")
	return b.Face.Cover.Size.Y.Scale > 0.8
end)())
key("One")
tick(0.3)
check("an ability: a bubble, a sound, and the button counts down", (played.shield or 0) > 0 and Workspace.AbilityModels:FindFirstChild("Bubble") ~= nil and (function()
	local b = if touch then find("Fight/Ability1") else find("Fight/Keys/Ability1")
	return b.Visible and b.Face.Cover.Size.Y.Scale > 0.9 and b.Does.Text == "Shield"
end)())
key("Two")
tick(0.4)
check("a decoy: a copy runs off (with its own cocoon), and you fade", (function()
	local copy = Workspace.AbilityModels:FindFirstChild("Copy")
	local here = ava.Character.HumanoidRootPart
	return copy ~= nil and (copy.HumanoidRootPart.CFrame.Position - here.CFrame.Position).Magnitude > 2 and here.LocalTransparencyModifier > 0.5 and Workspace.AbilityModels:FindFirstChild("Cocoon") ~= nil
end)())
check("...and no glow to give you away", (function()
	local aura = glow()
	return me.holding == nil or (aura ~= nil and not aura.Enabled)
end)())
tick(4.5)
check("...both gone in a few seconds, and you're back", Workspace.AbilityModels:FindFirstChild("Copy") == nil and Workspace.AbilityModels:FindFirstChild("Bubble") == nil and ava.Character.HumanoidRootPart.LocalTransparencyModifier == 0)
Load.server = true
match.contest:harm("bot1", "p501", 11, 20, Load.clock, "Bat")
match:settle()
Load.server = false
tick(0.5)
check("...the glow's back too, and only on whoever has one", (function()
	local n = 0
	for _, m in Workspace.CocoonModels:GetChildren() do
		local aura = m:FindFirstChild("Aura")
		if aura and aura.Enabled then
			n += 1
			if not (aura.Adornee and aura.Adornee:GetAttribute("Holding")) then
				return false
			end
		end
	end
	local held = 0
	for _, o in Workspace.Cocoons:GetChildren() do
		held += if o:GetAttribute("State") == "held" then 1 else 0
	end
	return n == held
end)())
check("being hit: a sound, and the health bar goes down", (played.hurt or 0) > 0 and find("Fight/You/Health/Fill").Size.X.Scale < 0.95)
-- Everything else that can happen, to them and to others.
Load.server = true
for _, who in { "p501", "bot1" } do
	for _, e in {
		{ kind = "swing", who = who, weapon = "Slap" },
		{ kind = "swing", who = who, weapon = "Moon" },
		{ kind = "hurt", who = who, target = "bot2", weapon = "Storm", amount = 20 },
		{ kind = "hurt", who = "bot2", target = who, weapon = "Glove", amount = 9 },
		{ kind = "hurt", who = who, target = "bot2", weapon = "Pan", amount = 18 },
		{ kind = "hurt", target = who, amount = 5 },
		{ kind = "safe", who = "bot2", target = who, weapon = "Bat" },
		{ kind = "out", who = "bot2", target = who, weapon = "Bat" },
		{ kind = "out", target = who },
		{ kind = "back", who = who },
		{ kind = "pad", who = who, object = 1 },
		{ kind = "portal", who = who, object = 1 },
		{ kind = "station", who = who, object = 1, power = "Mighty" },
		{ kind = "settled", who = who, object = 1 },
		{ kind = "loose", from = who, object = 1 },
		{ kind = "grabbed", who = who, object = 1 },
		{ kind = "reaching", who = who, object = 1 },
		{ kind = "hurt", who = "gone", target = "gone", weapon = "Bat", amount = 1 },
		{ kind = "pulled", who = who, object = 1 },
		{ kind = "bonk", who = who, target = "bot2" },
		{ kind = "bonk", who = who, target = "bot2", power = "Guard" },
		{ kind = "hacked", who = who, target = "bot2", power = "Freeze" },
		{ kind = "hacked", who = "bot2", target = who, power = "Glitch" },
		{ kind = "hacked", who = who, target = "gone", power = "Freeze" },
		{ kind = "extra", who = who, amount = 30 },
		{ kind = "lastSteal", who = who, from = "bot2", name = "Ava", fromName = "Bot Taz", object = 1, amount = 0.4, power = "Epic" },
		{ kind = "lastSteal", who = "gone", from = who, name = "Ben", fromName = "Ava", object = 1, amount = 1.2, power = "Common" },
		{ kind = "mothHit", who = who, at = Vector3.new(0, 4, 0), amount = 3, power = "coin" },
		{ kind = "mothHit", who = who, at = Vector3.new(0, 4, 0), amount = 12 },
		{ kind = "mothOver", who = who, name = "Ava", amount = 12 },
		{ kind = "crowned", who = who, object = 1, name = "Ava", amount = 8 },
		{ kind = "crowned", who = who, object = 1, name = "Ava", amount = 0 },
		{ kind = "whirled", who = who, at = Vector3.new(4, 0, 4) },
		{ kind = "blown", object = 1, at = Vector3.new(4, 0, 4), to = Vector3.new(20, 0, 4) },
		{ kind = "star", at = Vector3.new(4, 0, 4), amount = 1.5 },
		{ kind = "starLand", at = Vector3.new(4, 0, 4) },
		{ kind = "starred", who = who },
		{ kind = "ability", who = who, power = "Laser" },
		{ kind = "ability", who = "gone", power = "Dash" },
		{ kind = "something new", who = who },
	} do
		safely(e.kind, Storage.Remotes.Fight.FireAllClients, Storage.Remotes.Fight, e)
	end
end
-- Every ability, used by them and by someone else, and a helper for each.
for _, who in { "p501", "bot1" } do
	for name in Config.Abilities do
		safely(name, Storage.Remotes.Fight.FireAllClients, Storage.Remotes.Fight, { kind = "ability", who = who, power = name, at = Vector3.new(0, 0, 0), look = Vector3.new(1, 0, 0) })
	end
	match.helpers[who .. "!"] = { owner = who, kind = "Guard", at = Vector3.new(-10, 0, 10), look = Vector3.new(0, 0, 1), hitAt = 0, untilTime = Load.clock + 1.5 }
	match.helpers[who] = { at = Vector3.new(10, 0, 10), look = Vector3.new(0, 0, 1), hitAt = 0, untilTime = Load.clock + 1.5 }
end
Load.server = false
tick(0.4)
check("helper robots are drawn where the server has them", (function()
	local n = 0
	for _, m in Workspace.AbilityModels:GetChildren() do
		n += if m.Name == "HelperBot" or m.Name == "GuardBot" then 1 else 0
	end
	return n >= 4 and n == #Workspace.Helpers:GetChildren() and Workspace.AbilityModels:FindFirstChild("GuardBot") ~= nil
end)())
safely("push", Storage.Remotes.Push.FireClient, Storage.Remotes.Push, ava, Vector3.new(1, 0, 0), 6)
safely("fling", Storage.Remotes.Fling.FireClient, Storage.Remotes.Fling, ava, Vector3.new(1, 90, 0), 1)
tick(1)
check("a sound for every one of them", (function()
	local missing = ""
	for _, name in { "swing_Slap", "hit_Glove", "hit_Pan", "body", "out", "outSlide", "back", "pad", "portal", "station", "settle", "loose", "shieldEnd", "go", "tick", "dash", "repel", "magnet", "heal", "grip", "decoy", "helper", "guard", "freeze", "glitch", "swing_Moon", "hit_Storm", "lastSteal" } do
		missing ..= if played[name] then "" else " " .. name
	end
	return missing == ""
end)())
-- The round's surprises, each as the server would tell of it.
do
	local state = Storage.Round
	local Surprise = Load.module("src/shared/Surprise")
	local function on(kind, ago, object)
		state:SetAttribute("Surprise", kind)
		state:SetAttribute("SurpriseSeed", 5)
		state:SetAttribute("SurpriseOn", object)
		state:SetAttribute("SurpriseAt", if kind then Workspace:GetServerTimeNow() - ago else nil)
		tick(0.2)
	end
	local function shown(name)
		local all = Workspace:FindFirstChild("SurpriseModels")
		return all and all:FindFirstChild(name)
	end
	on("Moth", 5)
	local moth = shown("GoldenMoth")
	local at = Surprise.at("Moth", 5, 5.2)
	check("the golden moth's where the server has her, and the clock says how long for", moth ~= nil and ((moth.Root.CFrame.Position - at) * Vector3.new(1, 0, 1)).Magnitude < 2 and find("Fight/Top/Clock/Twist").Visible and find("Fight/Top/Clock/Twist/Name").Text == "Golden Moth" and math.abs(find("Fight/Top/Clock/Twist/Left").Size.X.Scale - (1 - 5.2 / Config.Surprises.Moth.time)) < 0.03)
	on("Crown", 1, 2)
	local crown = shown("Crown")
	check("...the crown's over its cocoon, and she's gone", shown("GoldenMoth") == nil and crown ~= nil and (function()
		for _, o in Workspace.Cocoons:GetChildren() do
			if o:GetAttribute("Id") == 2 then
				local gap = crown.Root.CFrame.Position - o.CFrame.Position
				return gap.Y > 1 and gap.Y < 8 and math.abs(gap.X) < 2
			end
		end
		return false
	end)())
	on("Petals", 5)
	check("...the whirlwind", shown("Crown") == nil and shown("Whirl") ~= nil and find("Fight/Top/Clock/Twist/Name").Text == Config.Surprises.Petals.name)
	on("Stars", 5)
	Load.server = true
	Storage.Remotes.Fight:FireAllClients({ kind = "star", at = Vector3.new(4, 0, 4), amount = 1.5 })
	Load.server = false
	tick(0.3)
	local up = #Workspace.SurpriseModels:GetChildren()
	tick(1.5)
	check("...a star, with its mark under it, gone when it lands", up >= 2 and shown("Whirl") == nil and #Workspace.SurpriseModels:GetChildren() == 0, up .. " " .. #Workspace.SurpriseModels:GetChildren())
	on(nil)
	check("...and nothing at all when it's over", find("Fight/Top/Clock/Twist/Name").Text ~= Config.Surprises.Stars.name or not find("Fight/Top/Clock/Twist").Visible)
end
-- Out.
Load.server = true
me.health, me.bubbleUntil = 3, -1
match.contest:harm("bot1", "p501", 20, 200, Load.clock, "Pan")
match:settle()
Load.server = false
tick(0.6)
do
	local copies = Workspace:FindFirstChild("Ragdolls")
	local copy = copies and copies:GetChildren()[1]
	check("knocked out: off they go, every joint loose, with the view going along", copy ~= nil and copy:FindFirstChildWhichIsA("BallSocketConstraint", true) ~= nil and camera.CameraSubject ~= nil and camera.CameraSubject:IsDescendantOf(copy), copy)
end
tick(1) -- (up into the air, and down; then carried off to the edge)
check("...and their own body back", #Workspace.Ragdolls:GetChildren() == 0 and camera.CameraSubject == ava.Character.Humanoid)
local wraps = 0
for _, m in Workspace:GetChildren() do
	wraps += if m.Name == "Wrap" then 1 else 0
end
check("knocked out: told so, how long for, and wrapped in silk", find("Fight/Out").Visible and (find("Fight/Out/Soon").Text == "Back in 2" or find("Fight/Out/Soon").Text == "Back in 1") and wraps >= 1, find("Fight/Out/Soon").Text .. " " .. wraps)
tick(3)
check("...and back", not find("Fight/Out").Visible)
-- Three in a row, and they're on fire; and out it goes.
do
	local function out(who, target)
		Load.server = true
		Storage.Remotes.Fight:FireAllClients({ kind = "out", who = who, target = target })
		Load.server = false
		tick(0.15)
	end
	local root = ava.Character.HumanoidRootPart
	out("p501", "bot1")
	out("p501", "bot2")
	local early = root:FindFirstChild("Hot")
	out("p501", "bot3")
	check("three knock-outs without going down: on fire", early == nil and root:FindFirstChild("Hot") ~= nil)
	out("bot1", "p501")
	check("...until somebody puts them out", root:FindFirstChild("Hot") == nil)
end
check("the round ends", untilPhase("Results", 100))
tick(0.3)
check("...time's up: who kept the finest one, before anything else", find("Fight/Call").Visible and (find("Fight/Call/Words/Title").Text == "TIME'S UP!" or find("Fight/Call/Words/Title").Text == "YOU KEPT IT!") and not find("Fight/Results").Visible, find("Fight/Call/Words/Title").Text)
tick(0.5)
local shot = camera.CFrame
check("...with the view round in front of them, level, and out of the walls", camera.CameraType.Name == "Scriptable" and math.abs(shot.RightVector.Y) < 1e-3 and Load.module("src/shared/Room").ground(shot.Position.X, shot.Position.Z) < shot.Position.Y, camera.CameraType.Name .. " " .. tostring(shot.Position) .. " " .. tostring(shot.RightVector) .. " over " .. tostring((Load.module("src/shared/Room").ground(shot.Position.X, shot.Position.Z))))
tick(1.4)
check("...then the camera's given back, behind this player", camera.CameraType.Name == "Custom" and (camera.CFrame.Position - ava.Character.HumanoidRootPart.CFrame.Position).Magnitude < 16)
check("...with who won what, and what it paid", find("Fight/Results").Visible and find("Fight/Results/Win4") ~= nil and string.sub(find("Fight/Results/Pay").Text, 1, 2) == "+$")
save().money = 500
tick(0.2)
check("...and another go, with the price", string.find(find("Fight/Results/Again/Face/Does").Text, "Play again") ~= nil, find("Fight/Results/Again/Face/Does").Text)
press("Fight/Results/Again")
tick(0.3)
check("...pressed: in for the next one", find("Fight/Results/Again/Face/Does").Text == "You're in!" and save().money == 450, find("Fight/Results/Again/Face/Does").Text .. " " .. save().money)
check("the next round comes, with the last one cleared away", untilPhase("Look", 20) and (function()
	tick(0.2)
	return #Workspace.CocoonModels:GetChildren() == 4 and not find("Fight/Results").Visible and Round.peek().number == 2
end)())
-- A new character, halfway through.
untilPhase("Fight", 10)
tick(2)
local old = ava.Character
Load.server = true
Load.signalOf(ava, "CharacterRemoving"):Fire(old)
old:Destroy()
ava.Character = character()
Load.signalOf(ava, "CharacterAdded"):Fire(ava.Character)
Load.server = false
tick(2)
check("resetting mid-round: the new character has its weapon", ava.Character:FindFirstChild("Weapon") ~= nil and ava.Character:GetAttribute("Fighter") == "p501")
tick(20)
-- Home again.
press("Fight/Leave")
tick(0.3)
check("leaving asks twice", find("Fight/Leave/Face/Does").Text == "Sure?" and ava:GetAttribute("Place") == "arena")
press("Fight/Leave")
tick(2)
check("...then takes you home", ava:GetAttribute("Place") == "home" and find("Home").Enabled and not find("Fight").Enabled)
stand(Plot.Stations[1].at + Vector3.new(3, 0, 0))
save().money = 500
tick(0.6)
check("a training machine, and what it costs", find("Home/Use/Face/Title").Text == "Train speed" and find("Home/Use/Face/Price").Text == Load.module("src/shared/Short").money(Load.module("src/shared/Economy").trainPrice(save().levels.speed)), find("Home/Use/Face/Price").Text)
use()
tick(1)
check("a workout: on the machine, moving, and it can't be walked away from", ava.Character:GetAttribute("Training") == "speed" and ava.Character.HumanoidRootPart.Anchored and not find("Home/Use").Visible)
tick(5)
check("...stronger for it", save().levels.speed == 1 and not ava.Character.HumanoidRootPart.Anchored and (played.upgrade or 0) >= 1)
local left = 0
for _, d in Workspace.Effects:GetChildren() do
	left += 1
end
check("effects clean up after themselves", left < 90, left)
check("nothing broke, on any frame", next(Play.broken) == nil)
local average, worst = Play.times()
check("a frame of scripts is quick, even here", average < 0.012, string.format("%.1f ms on average, %.1f at worst", average * 1000, worst * 1000))
-- Roblox's own chat fits under the buttons on the right, on any computer.
do
	local Around = Load.module("src/client/UI/Around")
	check("the chat keeps clear of PLAY", 360 + 214 + Around.high(720, 275) * 275 + 64 <= 724 and Around.high(1440, 275) == 1 and Around.high(500, 275) == 0.3)
end
-- Which side of the screen one of Vespera's blows comes from, looking north (-Z).
do
	local side, V, middle = Load.module("src/client/Controllers/Court").side, Load.roblox.Vector3, Load.module("src/shared/Domain").CENTRE
	local north = V.new(0, -0.4, -1)
	local function from(h, x, z, now)
		h.look, h.lands = h.look or V.new(0, 0, 1), 10
		local s = side(h, middle + V.new(x, 0, z), north, now or 9)
		return if s then string.format("%.0f %.0f", s.X + 0.001, s.Y + 0.001) else "all"
	end
	check("a circle to the right of them comes from the right, one behind from behind", from({ at = V.new(9, 0, 0), shape = "circle" }, 0, 0) == "1 0" and from({ at = V.new(0, 0, 9), shape = "circle" }, 0, 0) == "0 -1")
	check("...right on top of them, from all round", from({ at = V.new(5, 0, 5), shape = "circle" }, 5, 4) == "all")
	check("...and a strip from its middle, even one that turns", from({ at = V.new(0, 0, 0), shape = "line" }, 4, 40) == "-1 0" and from({ at = V.new(0, 0, 0), shape = "line", turn = math.pi / 2 }, 40, 4, 11) == "0 1", from({ at = V.new(0, 0, 0), shape = "line" }, 4, 40) .. " / " .. from({ at = V.new(0, 0, 0), shape = "line", turn = math.pi / 2 }, 40, 4, 11))
end
-- The holograms over the bases.
do
	local Holo = Load.module("src/client/Views/Holo")
	local holograms = Workspace:FindFirstChild("Holograms")
	if holograms then
		holograms:ClearAllChildren()
	end
	local shelf = Storage:FindFirstChild("Homes")
	local other = shelf:FindFirstChild("Home3")
	local was = { other:GetAttribute("Owner"), other:GetAttribute("OwnerName"), other:GetAttribute("Pets") }
	other:SetAttribute("Owner", 77)
	other:SetAttribute("OwnerName", "Milo")
	other:SetAttribute("Pets", "")
	local far = (Plot.frame(1) * Load.CFrame.new(0, 8, -150)).Position
	Holo.step(1, far, 1)
	local function board(k)
		local m = Workspace.Holograms:FindFirstChild("Holo" .. k)
		return m and m.Board.Words
	end
	check("a hologram over every base that's somebody's: yours says so, and shows through walls", board(1) and board(1).Card:FindFirstChild("Name").Text == "YOUR BASE" and board(1).AlwaysOnTop and board(1).Enabled)
	do
		-- (What's waiting for you there: on yours only.)
		local soon = Workspace:GetServerTimeNow()
		local mine = shelf:FindFirstChild("Home1")
		local nests = mine:GetAttribute("Nests")
		mine:SetAttribute("Nests", string.format("1:Rare:%d:120,2:Epic:%d:300,3:Common:%d:60", soon - 5, soon + 900, soon + 50))
		Holo.step(1, far, 1)
		local says, high = board(1).Card.Eggs.Text, board(1).Size.Y.Scale
		check("...and how many cocoons are waiting for you, over yours and nobody else's", says == "1 ready  ·  2 hatching" and board(3).Card:FindFirstChild("Eggs") == nil, says)
		mine:SetAttribute("Nests", "")
		Holo.step(1, far, 1)
		check("...with no line for it when there are none", board(1).Card:FindFirstChild("Eggs") == nil and board(1).Size.Y.Scale < high)
		check("...in few words", Holo.waiting("1:Rare:10:5", 20) == "1 ready to open!" and Holo.waiting("1:Rare:30:5,4:Epic:50:5", 20) == "2 hatching" and Holo.waiting("", 20) == nil)
		mine:SetAttribute("Nests", nests)
		Holo.step(1, far, 1)
	end
	check("...others have their owner's name", board(3) and board(3).Card:FindFirstChild("Name").Text == "Milo" and board(3).Card.Best.Text == "No pets yet" and not board(3).AlwaysOnTop)
	check("...and an empty base has none", board(5) == nil)
	Holo.step(2, (Plot.frame(1) * Load.CFrame.new(Plot.Nests[1])).Position, 1)
	check("...out of the way indoors", not board(1).Enabled and not board(3).Enabled)
	other:SetAttribute("Owner", nil)
	Holo.step(3, far, 1)
	check("...and gone when its owner leaves", board(3) == nil and board(1) ~= nil)
	for i, name in { "Owner", "OwnerName", "Pets" } do
		other:SetAttribute(name, was[i])
	end
end
-- The picture sheets: fetched at the start, and done without when Roblox won't hand one over.
do
	local Art = Load.module("src/shared/Art")
	local Fetch = Load.roblox.Enum.AssetFetchStatus
	local asked = Load.preloads
	local sheets, all = 0, true
	for _, sheet in Art.sheets do
		sheets += 1
		all = all and sheet.id > 0 and asked["rbxassetid://" .. string.format("%d", sheet.id)] ~= nil
	end
	check("the picture sheets are uploaded, and fetched before they're wanted", sheets == 7 and all)
	stand(Plot.Arrive)
	save().step, save().rides = 0, 6
	Load.module("src/server/Services/Bases").touch(ava)
	tick(8)
	local function goals()
		return find("Home/Menus/Goals"):FindFirstChild("Icon", true)
	end
	local icons = "rbxassetid://" .. string.format("%d", Art.sheets.Icons.id)
	check("the buttons show them", goals() and goals().ClassName == "ImageLabel" and goals().Image == icons, goals() and goals().ClassName)
	for id, done in asked do
		if id ~= icons then
			done(id, Fetch.Success)
		end
	end
	tick(0.5)
	check("...and nothing changes when they come", goals().ClassName == "ImageLabel" and Art.lost == 0)
	asked[icons](icons, Fetch.Failure)
	tick(1)
	check("one that never comes: small 3D models in its place, not blank squares", Art.lost == 1 and goals() and goals().ClassName == "ViewportFrame" and Art.has("weapon Bat") and not Art.has("icon Coin"), goals() and goals().ClassName)
	press("Home/Menus/Goals")
	tick(0.4)
	check("...and every menu still opens", find("Panel/Shade/Window/Body/Goal1") ~= nil)
	press("Panel/Shade/Window/Head/Close")
	tick(0.3)
end
do
	local n, which = Play.cut()
	check("no words cut off anywhere on the way, and none that had to go tiny to fit", n == 0, which)
end
Load.done()
