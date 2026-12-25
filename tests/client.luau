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
local played, emitted = {}, 0
roblox.implementMethod("Sound", "Play", function(s)
	assert(string.match(s.SoundId, "^rbxassetid://%d+$"), "a sound with no recording: " .. s.Name)
	played[s.Name] = (played[s.Name] or 0) + 1
end)
roblox.implementMethod("ParticleEmitter", "Emit", function(_, n)
	emitted += n
end)
for class, names in { Sound = { "Ended" }, GuiButton = { "Activated" } } do
	for _, name in names do
		roblox.implementProperty(class, name, function(inst)
			return Load.signalOf(inst, name)
		end)
	end
end
-- (What the server sends reaches this client.)
local ava
function Load.hear(to, inst, ...)
	if to == "all" or to == ava then
		Load.signalOf(inst, "OnClientEvent"):Fire(...)
	end
end
roblox.implementMethod("RemoteEvent", "FireServer", function(inst, ...)
	Load.signalOf(inst, "OnServerEvent"):Fire(ava, ...)
end)

Load.module("src/server/Main")
local Round = Load.module("src/server/Services/RoundService")
local Room = Load.module("src/shared/Room")
local Config = Load.module("src/shared/Config")

local function character()
	local m = Instance.new("Model")
	m.Name = "Ava"
	local root
	for _, spec in { { "HumanoidRootPart", 0 }, { "Torso", 0 }, { "Head", 1.6 }, { "Right Arm", 0, 1.5 }, { "Left Arm", 0, -1.5 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(1, 2, 1)
		p.CFrame = CFrame.new(spec[3] or 0, Room.Stand.y + 3 + spec[2], Room.Stand.z)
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
	h.Parent = m
	m.PrimaryPart = root
	m.Parent = Workspace
	return m
end
ava = Instance.new("Player")
ava.Name, ava.DisplayName, ava.UserId = "Ava", "Ava", 501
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
Load.services.UserInputService = { TouchEnabled = touch, MouseEnabled = not touch, InputBegan = Load.signal(), InputEnded = Load.signal() }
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
		local b = find("Fight/" .. ({ E = "Grab", F = "Hit", Q = "Boost" })[name])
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

---------------------------------------------------------------------------------------------------
-- A round
---------------------------------------------------------------------------------------------------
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
		{ kind = "something new", who = who },
	} do
		safely(e.kind, Storage.Remotes.Fight.FireAllClients, Storage.Remotes.Fight, e)
	end
end
Load.server = false
safely("push", Storage.Remotes.Push.FireClient, Storage.Remotes.Push, ava, Vector3.new(1, 0, 0), 6)
safely("fling", Storage.Remotes.Fling.FireClient, Storage.Remotes.Fling, ava, Vector3.new(1, 90, 0), 1)
tick(1)
check("a sound for every one of them", (function()
	local missing = ""
	for _, name in { "swing_Slap", "hit_Glove", "hit_Pan", "body", "out", "outSlide", "back", "pad", "portal", "station", "settle", "loose", "shieldEnd", "go", "tick" } do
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
check("...with who won what", find("Fight/Results").Visible and find("Fight/Results/Win4") ~= nil)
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
local left = 0
for _, d in Workspace.Effects:GetChildren() do
	left += 1
end
check("effects clean up after themselves", left < 90, left)
check("nothing broke, on any frame", next(broken) == nil)
check("a frame of scripts is quick, even here", total / frames < 0.012, string.format("%.1f ms on average, %.1f at worst", total / frames * 1000, slowest * 1000))
Load.done()
