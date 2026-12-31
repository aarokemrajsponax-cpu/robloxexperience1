-- The real client scripts against the real server, frame by frame, as one player (Ava) would see it:
-- what tests/client.luau and tests/gate.luau play the game with.
local Load = require("./load")
local process = require("@lune/process")
local check = Load.check
local roblox = Load.roblox
local Vector3, Instance, CFrame = Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local touch = process.args[1] == "touch" or Load.touch == true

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
Load.view = camera.ViewportSize
Workspace.CurrentCamera = camera
local frame
Load.services.RunService.BindToRenderStep = function(_, _, _, fn)
	frame = if Load.timed then Load.timed("draw", fn) else fn -- (Load.timed: tests/smooth.luau, listening in)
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
-- (`Load.late`: the world is still on its way when the client starts. `Play.come()` brings it.)
local coming = {}
local bots = Workspace.ComputerPlayers
for _, name in if Load.late then { "Lobby", "Arena", "Cocoons", "ComputerPlayers", "Helpers", "Domain", "ArenaStand", "Court" } else {} do
	local m = Workspace:FindFirstChild(name)
	if m then
		m.Parent = nil
		table.insert(coming, m)
	end
end
local function come()
	for _, m in coming do
		m.Parent = Workspace
	end
end
Load.server = false
local ok, err = pcall(Load.module, "src/client/Main")
check("the client starts", ok, err)
if not ok then
	Load.done()
	error("the client didn't start")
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
local Draw, Look = require("./draw"), Load.module("src/client/UI/Look")
local shy = {}
local function tick(seconds, each)
	for _ = 1, math.floor(seconds * 20 + 0.5) do
		Load.clock += 0.05
		for _, model in bots:GetChildren() do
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
		if frames % 20 == 0 then
			-- (Twice a second or so: words that don't fit where they are.)
			local bad = Draw.words(gui, Look)
			if bad then
				shy[bad] = true
			end
		end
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
-- (`part`: "down" or "up", for one that's held.)
local function key(name, part)
	if touch then
		local b = find("Fight/" .. ({ E = "Grab", F = "Hit", Q = "Boost", One = "Ability1", Two = "Ability2", R = "Unleash" })[name])
		local input = { UserInputType = roblox.Enum.UserInputType.Touch }
		if part ~= "up" then
			Load.signalOf(b, "InputBegan"):Fire(input)
		end
		if part ~= "down" then
			Load.signalOf(b, "InputEnded"):Fire(input)
		end
	else
		local input = { KeyCode = roblox.Enum.KeyCode[name], UserInputType = roblox.Enum.UserInputType.Keyboard }
		if part ~= "up" then
			Input.InputBegan:Fire(input, false)
		end
		if part ~= "down" then
			Input.InputEnded:Fire(input)
		end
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

-- Every line of words that was cut off or had to go tiny to fit, up to now.
local function cut()
	local all = {}
	for say in shy do
		table.insert(all, say)
	end
	return #all, table.concat(all, "; ")
end

-- Whatever's opening, to the end of it.
local function watch(most)
	local Reveal = Load.module("src/client/Controllers/Reveal")
	for _ = 1, (most or 15) * 20 do
		if not Reveal.running() then
			return true
		end
		tick(0.05)
	end
	return false
end
-- The very first thing anybody does: their cocoon, back off the raccoon who's making off with it.
local function snatch(most)
	for _ = 1, (most or 8) * 20 do
		tick(0.05)
		if find("Home/Use").Visible and find("Home/Use/Face/Title").Text == "SNATCH IT BACK!" then
			use()
			tick(2.6)
			return true
		end
	end
	return false
end

-- The last of the five stars: the raccoon again, played by somebody who does what the screen says. (`each`:
-- called on every frame of it.) True once it's won, and put away.
local function practice(most, each)
	local Practice, Motion = Load.module("src/client/Controllers/Practice"), Load.module("src/server/Motion")
	for _ = 1, (most or 60) * 20 do
		local f = Practice.peek()
		if f and f.stage ~= "film" and f.stage ~= "won" then
			local at = ava.Character.HumanoidRootPart.CFrame.Position
			local to = if f.stage == "loose" then f.drop else f.him
			local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
			local near = if f.stage == "loose" then 3 elseif f.stage == "hold" then 40 else 6
			if gap.Magnitude > 0.1 then
				local new = at + gap.Unit * math.clamp(gap.Magnitude - near, 0, 0.8)
				ava.Character:PivotTo(CFrame.lookAt(new, new + gap))
				Motion.placed(Bases.peek().homes[ava].track, new - Vector3.new(0, 3, 0))
			end
			if f.stage == "chase" and gap.Magnitude < 8 then
				key("F")
			elseif f.stage == "loose" and gap.Magnitude < 4 then
				key("E")
			elseif f.stage == "hold" and f.act == "wind" and f.held > 1.5 then
				key("F")
			end
		end
		tick(0.05)
		if each then
			each(f)
		end
		if save().step ~= 4 and not Practice.on() then
			return true
		end
	end
	return false
end

-- How long the client's frames took: on average, and the worst.
local function times()
	return total / frames, slowest
end

return {
	Load = Load, ava = ava, gui = gui, camera = camera, touch = touch, character = character, broken = broken, safely = safely,
	tick = tick, find = find, phase = phase, untilPhase = untilPhase, key = key, walkTo = walkTo, press = press, use = use, snatch = snatch, watch = watch, practice = practice,
	come = come, base = base, plot = plot, stand = stand, save = save, times = times, cut = cut, frame = function(dt)
		frame(dt)
	end,
}
