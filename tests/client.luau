-- The real client scripts against the real server, frame by frame: one player's screen through
-- whole rounds, and everything that can happen to them. It catches anything that would stop a
-- client dead (Roblox carries on without that script; a player just sees a broken game).
local Load = require("./load")
local process = require("@lune/process")
local check = Load.check
local roblox = Load.roblox
local Vector3, Instance, CFrame = Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local touch = process.args[1] == "touch"

---------------------------------------------------------------------------------------------------
-- Stand-ins for what only a running client has
---------------------------------------------------------------------------------------------------
local played = Load.played
-- (What the server sends reaches this client.)
local ava
function Load.hear(to, inst, ...)
	if to == "all" or to == ava then
		Load.signalOf(inst, "OnClientEvent"):Fire(...)
	end
end

Load.module("src/server/Main")
local Round = Load.module("src/server/Services/RoundService")
local Room = Load.module("src/shared/Room")
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local Bases = Load.module("src/server/Services/Bases")

local function character()
	local m = Instance.new("Model")
	m.Name = "Ava"
	local root
	for _, spec in { { "HumanoidRootPart", 0 }, { "Torso", 0 }, { "Head", 1.6 }, { "Right Arm", 0, 1.5 }, { "Left Arm", 0, -1.5 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(1, 2, 1)
		p.CFrame = CFrame.new(spec[3] or 0, 8 + spec[2], 1460)
		p.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		p.Parent = m
		root = root or p
	end
	local torso = m.Torso
	for name, side in { ["Right Shoulder"] = 1, ["Left Shoulder"] = -1 } do
		local j = Instance.new("Motor6D")
		j.Name = name
		j.Part0, j.Part1 = torso, m[if side == 1 then "Right Arm" else "Left Arm"]
		j.C0 = CFrame.new(side, 0.5, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
		j.Transform = CFrame.new()
		j.Parent = torso
	end
	local h = Instance.new("Humanoid")
	h.RigType = roblox.Enum.HumanoidRigType.R6
	h.Health = 100
	h.MoveDirection = Vector3.new(0, 0, -1)
	h.Jump = false
	h.Parent = m
	m.PrimaryPart = root
	m.Parent = Workspace
	return m
end
ava = Instance.new("Player")
ava.Name, ava.DisplayName, ava.UserId = "Ava", "Ava", 501
Load.me = ava
ava.Character = character()
local gui = Instance.new("PlayerGui")
gui.Parent = ava
table.insert(Load.players, ava)
Load.joined:Fire(ava)

local camera = Instance.new("Camera")
camera.CFrame, camera.FieldOfView = CFrame.new(0, 20, 60), 70
camera.ViewportSize = if touch then roblox.Vector2.new(844, 390) else roblox.Vector2.new(1280, 720)
camera.Parent = Workspace
Workspace.CurrentCamera = camera
local frame
Load.services.RunService.BindToRenderStep = function(_, _, _, fn)
	frame = fn
end
Load.services.UserInputService = { TouchEnabled = touch, MouseEnabled = not touch, InputBegan = Load.signal(), InputEnded = Load.signal(), IsKeyDown = function() return false end }
local Input = Load.services.UserInputService
Load.services.Players.LocalPlayer = ava
Load.services.Players.GetPlayerFromCharacter = function(_, m)
	for _, p in Load.players do
		if p.Character == m then
			return p
		end
	end
	return nil
end
roblox.implementProperty("BasePart", "Position", function(p)
	return p.CFrame.Position
end, function() end)

Load.catchUp() -- (their save opens)
Load.server = false
local ok, err = pcall(Load.module, "src/client/Main")
check("the client starts", ok, err)
if not ok then
	Load.done()
	return
end

---------------------------------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------------------------------
local broken = {}
local function safely(what, fn, ...)
	local good, why = pcall(fn, ...)
	if not good and not broken[what .. tostring(why)] then
		broken[what .. tostring(why)] = true
		print("  " .. what .. ": " .. string.sub(tostring(why), 1, 400))
	end
end
local slowest, frames, total = 0, 0, 0
local function tick(seconds, each)
	for _ = 1, math.floor(seconds * 20 + 0.5) do
		Load.clock += 0.05
		for _, model in Workspace.ComputerPlayers:GetChildren() do
			local h, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
			local to = Load.walks[Load.mark(h)]
			if to and not root.Anchored then
				local at = root.CFrame.Position
				local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
				if gap.Magnitude > 0.1 then
					local go = gap.Unit * math.min(gap.Magnitude, h.WalkSpeed * 0.05)
					local x, z = at.X + go.X, at.Z + go.Z
					local height, shut = Room.ground(x, z)
					if not shut then
						model:PivotTo(CFrame.lookAt(Vector3.new(x, height + 3, z), Vector3.new(x + gap.X, height + 3, z + gap.Z)))
					end
				end
			end
		end
		if each then
			each()
		end
		Load.server = true
		safely("server", Load.heartbeat.Fire, nil, 0.05)
		Load.server = false
		safely("later", Load.catchUp)
		safely("attributes", Load.attributes)
		local from = os.clock()
		safely("frame", frame, 0.05)
		safely("poses", Load.stepped.Fire, nil, 0, 0.05)
		local took = os.clock() - from
		slowest, frames, total = math.max(slowest, took), frames + 1, total + took
	end
end
local function find(path)
	local at = gui
	for part in string.gmatch(path, "[^/]+") do
		at = at and at:FindFirstChild(part)
	end
	return at
end
local function phase()
	return Storage.Round:GetAttribute("Phase")
end
local function untilPhase(want, most)
	for _ = 1, most * 2 do
		if phase() == want then
			return true
		end
		tick(0.5)
	end
	return false
end
local function key(name)
	if touch then
		local b = find("Fight/" .. ({ E = "Grab", F = "Hit", Q = "Boost", One = "Ability1", Two = "Ability2" })[name])
		local input = { UserInputType = roblox.Enum.UserInputType.Touch }
		Load.signalOf(b, "InputBegan"):Fire(input)
		Load.signalOf(b, "InputEnded"):Fire(input)
	else
		local input = { KeyCode = roblox.Enum.KeyCode[name], UserInputType = roblox.Enum.UserInputType.Keyboard }
		Input.InputBegan:Fire(input, false)
		Input.InputEnded:Fire(input)
	end
end
local function walkTo(to, speed)
	local root = ava.Character.HumanoidRootPart
	local at = root.CFrame.Position
	local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
	if gap.Magnitude > 0.5 and not root.Anchored then
		local go = gap.Unit * math.min(gap.Magnitude, speed * 0.05)
		local new = Vector3.new(at.X + go.X, (Room.ground(at.X + go.X, at.Z + go.Z)) + 3, at.Z + go.Z)
		ava.Character:PivotTo(CFrame.lookAt(new, new + gap))
	end
end

local function press(path)
	local b = find(path)
	assert(b, "no button at " .. path)
	Load.signalOf(b, "Activated"):Fire()
end
local function use()
	if touch then
		press("Home/Use")
	else
		Input.InputBegan:Fire({ KeyCode = roblox.Enum.KeyCode.E, UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
	end
end
local base = ava:GetAttribute("Base")
local plot = Plot.frame(base)
local function stand(spot)
	ava.Character:PivotTo(CFrame.new(plot * (spot + Vector3.new(0, 3, 0))))
	Load.module("src/server/Motion").placed(Bases.peek().homes[ava].track, plot * spot)
end
local function save()
	return Bases.saveOf(ava)
end

---------------------------------------------------------------------------------------------------
-- The first minutes, at home
---------------------------------------------------------------------------------------------------
check("a new player starts in their own base, behind shut doors", base == 1 and ava:GetAttribute("Place") == "home" and find("Doors").Enabled)
tick(2.5)
check("...the doors open on it", not find("Doors").Enabled and (played.ding or 0) == 1)
check("the home screen is up and the fight screen isn't", find("Home").Enabled and not find("Fight").Enabled)
check("told what's happening: a cocoon is about to open", string.find(find("Home/Goal/Text").Text, "opens in 0:") ~= nil and find("Home/Nests/Egg1") ~= nil, find("Home/Goal/Text").Text)
check("...and it's there, in its nest, with the arrow pointing at it", #Workspace.HomeModels:GetChildren() >= 1 and Workspace:FindFirstChild("Guide") ~= nil)
check("no round runs with nobody in it", phase() == "Idle")
stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
tick(0.3)
check("standing by it: how long is left", find("Home/Use").Visible and find("Home/Use/Face/Title").Text == "Common cocoon")
use()
tick(0.2)
check("...it can't be opened early", #save().pets == 0 and (played.nope or 0) >= 1)
tick(9)
check("then it's ready", find("Home/Use/Face/Title").Text == "Open Common cocoon" and find("Home/Goal/Text").Text == "Open your first cocoon!")
use()
tick(0.5)
check("opening: the camera moves in and everything else clears away", find("Reveal").Enabled and not find("Home").Enabled and camera.CameraType.Name == "Scriptable" and #save().pets == 1)
tick(2.5)
check("...it cracks and bursts, and there's the pet", (played.crack or 0) >= 3 and (played.reveal or 0) >= 1 and find("Reveal/Card").Visible and find("Reveal/New").Visible)
press("Reveal/Next")
tick(0.4)
check("...a press carries on", not find("Reveal").Enabled and find("Home").Enabled and camera.CameraType.Name == "Custom")
check("the pet is on its stand", (function()
	for _, m in Workspace.HomeModels:GetChildren() do
		if m:GetAttribute("Pet") == save().pets[1].id then
			return true
		end
	end
	return false
end)())
check("next: collect what it earned", string.find(find("Home/Goal/Text").Text, "pad") ~= nil)
stand(Plot.Pad)
tick(0.6)
check("the pad pays out, with a sound", save().money >= 60 and (played.coins or 0) >= 1 and find("Home/Money/Amount").Text ~= "$0", save().money)
check("next: PLAY", string.find(find("Home/Goal/Text").Text, "PLAY") ~= nil and find("Home/Play/Face/Fare").Text == "Free ride")
-- Every menu, and pressing things in them.
for _, name in { "Pets", "Weapons", "Guide", "Settings" } do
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
-- An ability and a trail, bought and used from here on.
save().money = 100000
for _, x in { { "Abilities", "Shield" }, { "Abilities", "Decoy" }, { "Style", "Skyline" } } do
	press("Home/Menus/" .. x[1])
	tick(0.4)
	press("Panel/Shade/Window/Body/" .. x[2] .. "/Get")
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
press("Panel/Shade/Window/Body/Orbit/Get")
tick(0.5)
check("...and an aura, going round them", save().aura == "Orbit" and ava.Character:FindFirstChild("StyleShard") ~= nil)
press("Panel/Shade/Window/Head/Close")
stand(Plot.Arrive)
tick(6) -- (until the notices have gone)
save().money = 0
press("Home/Menus/Weapons")
tick(0.3)
press("Panel/Shade/Window/Body/Pan/Get")
tick(0.4)
check("something too dear says how much more it takes", find("Toasts/Toast/Text") ~= nil and find("Toasts/Toast/Text").Text == "You need $20K more" and not save().weapons.Pan)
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
check("the screen is up, and says what to do", hud ~= nil and find("Fight/Top/Line").Text == "Pick a cocoon to go for!")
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
check("...and the screen shows it, with the grip", find("Fight/You/Holding").Visible and (played.grab or 0) > 0 and find("Fight/Top/Line").Text == "Hold on until zero!")
check("...the weapon is put away, and the arms go up", ava.Character:FindFirstChild("Weapon") == nil)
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
tick(4.5)
check("...both gone in a few seconds, and you're back", Workspace.AbilityModels:FindFirstChild("Copy") == nil and Workspace.AbilityModels:FindFirstChild("Bubble") == nil and ava.Character.HumanoidRootPart.LocalTransparencyModifier == 0)
Load.server = true
match.contest:harm("bot1", "p501", 11, 20, Load.clock, "Bat")
match:settle()
Load.server = false
tick(0.5)
check("being hit: a sound, and the health bar goes down", (played.hurt or 0) > 0 and find("Fight/You/Health/Fill").Size.X.Scale < 0.95)
-- Everything else that can happen, to them and to others.
Load.server = true
for _, who in { "p501", "bot1" } do
	for _, e in {
		{ kind = "swing", who = who, weapon = "Slap" },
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
	match.helpers[who] = { at = Vector3.new(10, 0, 10), look = Vector3.new(0, 0, 1), hitAt = 0, untilTime = Load.clock + 1.5 }
end
Load.server = false
tick(0.4)
check("helper robots are drawn where the server has them", (function()
	local n = 0
	for _, m in Workspace.AbilityModels:GetChildren() do
		n += if m.Name == "HelperBot" then 1 else 0
	end
	return n >= 2 and n == #Workspace.Helpers:GetChildren()
end)())
safely("push", Storage.Remotes.Push.FireClient, Storage.Remotes.Push, ava, Vector3.new(1, 0, 0), 6)
safely("fling", Storage.Remotes.Fling.FireClient, Storage.Remotes.Fling, ava, Vector3.new(1, 90, 0), 1)
tick(1)
check("a sound for every one of them", (function()
	local missing = ""
	for _, name in { "swing_Slap", "hit_Glove", "hit_Pan", "body", "out", "outSlide", "back", "pad", "portal", "station", "settle", "loose", "shieldEnd", "go", "tick", "dash", "repel", "magnet", "heal", "grip", "decoy", "helper" } do
		missing ..= if played[name] then "" else " " .. name
	end
	return missing == ""
end)())
-- Out.
Load.server = true
me.health, me.bubbleUntil = 3, -1
match.contest:harm("bot1", "p501", 20, 200, Load.clock, "Pan")
match:settle()
Load.server = false
tick(0.4)
local wraps = 0
for _, m in Workspace:GetChildren() do
	wraps += if m.Name == "Wrap" then 1 else 0
end
check("knocked out: told so, how long for, and wrapped in silk", find("Fight/Out").Visible and find("Fight/Out/Soon").Text == "Back in 3" and wraps >= 1, find("Fight/Out/Soon").Text .. " " .. wraps)
tick(3)
check("...and back", not find("Fight/Out").Visible)
check("the round ends", untilPhase("Results", 100))
tick(0.5)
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
check("a training machine, and what it costs", find("Home/Use/Face/Title").Text == "Train speed" and find("Home/Use/Face/Price").Text == "$50")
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
check("nothing broke, on any frame", next(broken) == nil)
check("a frame of scripts is quick, even here", total / frames < 0.012, string.format("%.1f ms on average, %.1f at worst", total / frames * 1000, slowest * 1000))
Load.done()
