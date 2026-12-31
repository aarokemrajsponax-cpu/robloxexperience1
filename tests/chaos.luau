-- Somebody who does any old thing at any moment. The real client against the real server, played by hands that
-- press whatever's on the screen (found by looking at it, never by name), legs that go where they like, and a child
-- who resets, leaves, turns the phone round, types rubbish and shuts Roblox's own boxes; on a connection that's late,
-- with the island's own surprises going off in the middle of it all. After every step it has to be a game that still
-- works: nothing raised, nothing lost, nobody stuck, and never a screen there's no way out of.
--   lune run tests/chaos.luau [how many] [the first seed] [minutes each]     (seeds go by turns: computer, phone)
--   lune run tests/chaos.luau one <seed> [minutes] [log]                     one of them, by itself: the same every time
-- (The seed, and the last twenty things done, are printed with whatever went wrong.)
local process = require("@lune/process")
local args = process.args

---------------------------------------------------------------------------------------------------
-- All of them, one after another, each from nothing
---------------------------------------------------------------------------------------------------
if args[1] ~= "one" then
	local many, from, minutes = tonumber(args[1]) or 4, tonumber(args[2]) or 1, args[3] or "2.5"
	local tools = process.env.TOOLS
	local lune = if tools and #tools > 0 then tools .. "/lune" else string.match(process.exec("sh", { "-c", "readlink /proc/$PPID/exe" }).stdout, "%S+") or "lune"
	local bad = 0
	for seed = from, from + many - 1 do
		local out = process.exec(lune, { "run", "tests/chaos.luau", "one", tostring(seed), minutes })
		local fine = out.ok and string.find(out.stdout, "\nplayed: ") ~= nil
		bad += if fine then 0 else 1
		print((if fine then "" else "FAIL  seed " .. seed .. "\n") .. out.stdout .. (if fine then "" else out.stderr))
	end
	print(string.format("%d passed, %d failed", many - bad, bad))
	process.exit(if bad > 0 then 1 else 0)
end

local SEED, MINUTES = tonumber(args[2]) or 1, tonumber(args[3]) or 2.5
local loud = table.find(args, "log") ~= nil
math.randomseed(SEED)
local Load = require("./load")
local roblox, Vector3, CFrame, Instance = Load.roblox, Load.Vector3, Load.CFrame, Load.Instance
local Enum, Vector2 = roblox.Enum, roblox.Vector2
local signalOf = Load.signalOf
local random = Load.Random.new(SEED * 7919 + 13)
do
	-- (What the game throws its own dice with: other numbers for every seed, and the same for the same one.)
	local new, n = Load.Random.new, 0
	Load.Random.new = function(seed)
		n += 1
		return new(seed or SEED * 10007 + n * 97)
	end
end
local function chance(p)
	return random:NextNumber() < p
end
local function pick(list)
	return list[random:NextInteger(1, #list)]
end
-- (`list`: { what, how likely }.)
local function weighted(list)
	local sum = 0
	for _, x in list do
		sum += x[2]
	end
	local at = random:NextNumber() * sum
	for _, x in list do
		at -= x[2]
		if at <= 0 and x[2] > 0 then
			return x[1]
		end
	end
	return list[1][1]
end

---------------------------------------------------------------------------------------------------
-- What's been done, and what's gone wrong
---------------------------------------------------------------------------------------------------
Load.waits = true
local began = 0
local function now()
	return Load.clock - began
end
local function stamp(t)
	return string.format("%d:%04.1f", t // 60, t % 60)
end
local done_, faults, known = {}, {}, {}
local function did(what)
	table.insert(done_, stamp(now()) .. " " .. what)
	if #done_ > 20 then
		table.remove(done_, 1)
	end
	if loud then
		print(string.format("%8s  %s", stamp(now()), what))
	end
end
-- (One kind of thing once: `key` is what makes it the same thing again.)
local function wrong(what, detail, key)
	key = key or what
	if known[key] then
		known[key] += 1
		return
	end
	known[key] = 1
	table.insert(faults, what)
	print(string.format("FAIL  seed %d at %s: %s%s", SEED, stamp(now()), what, if detail ~= nil then "  (" .. (string.gsub(string.sub(tostring(detail), 1, 900), "\n%s*%[C%][^\n]*", "")) .. ")" else ""))
	print("        just before: " .. table.concat(done_, " | "))
end
local gone = 0 -- (Roblox lets what's been destroyed be read and written all the same. Lune doesn't.)
Load.warned = function(text)
	if string.find(text, "has been destroyed", 1, true) then
		gone += 1
		if loud then
			print("(destroyed) " .. string.sub(text, 1, 700))
		end
		return
	elseif string.find(text, "from 'nil' into 'Ref'", 1, true) then
		return -- (Nor may something point at nothing in Lune, as it may in Roblox.)
	end
	wrong("a warning", text, "warn " .. string.sub(string.gsub(text, "%d+", "#"), 1, 160))
end
Load.oops = function(why, server)
	if string.find(tostring(why), "has been destroyed", 1, true) then
		gone += 1
		if loud then
			print("(destroyed) " .. string.sub(tostring(why), 1, 700))
		end
	else
		wrong("an error on " .. (if server then "the server" else "their screen"), why, "oops " .. string.sub(string.gsub(tostring(why), "%d+", "#"), 1, 160))
	end
end
local kicked = nil
roblox.implementMethod("Player", "Kick", function(p, why)
	wrong("sent away: " .. why)
	kicked = p
end)
roblox.implementProperty("BasePart", "Position", function(p)
	return p.CFrame.Position
end, function() end)
roblox.implementMethod("Humanoid", "ChangeState", function() end)

---------------------------------------------------------------------------------------------------
-- When it is, and what they've got
---------------------------------------------------------------------------------------------------
local touch = SEED % 2 == 0
local SIZES = if touch then { Vector2.new(844, 390), Vector2.new(750, 390), Vector2.new(1080, 810), Vector2.new(390, 844) } else { Vector2.new(1280, 720), Vector2.new(1000, 560), Vector2.new(1920, 1080), Vector2.new(760, 900) }
local size = SIZES[1 + SEED % 3]
-- (Hours of a day in October: her gate shut, just opening, open, and on the hour for the Cocoon Storm.)
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + pick({ 5 * 3600, 6 * 3600 + 3500, 14 * 3600 + 700, 17 * 3600 - 100, 2 * 3600 + 3400 }) - 5000
began = Load.clock
local Config = Load.module("src/shared/Config")
local Data = Load.module("src/server/Services/Data")
local E = Config.Economy
local KINDS = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Celestial", "Secret", "Ethereal", "Blessed", "Dusk" }
local PETS = { "lion", "lamb", "swan", "raccoon", "puppy", "kitten" }
local function start(kind)
	if kind == "new" then
		return nil
	end
	local Pets = Load.module("src/shared/Pets")
	local s = Load.copy(Data.TEMPLATE)
	local rich = kind == "rich"
	s.step, s.seen, s.orin.snatched, s.orin.met, s.orin.toured = 0, Load.clock + 5000 - 600, true, true, true
	s.money = if rich then 5e6 else pick({ 0, 40, 900, 30000 })
	s.rides, s.won, s.opened = if rich then 60 else 4, if rich then 40 else 2, if rich then 50 else 3
	for k = 1, if rich then 24 else 3 do
		local id = pick(PETS)
		if Pets.byId[id] then
			table.insert(s.pets, { uid = k, id = id, level = random:NextInteger(1, 4), finish = if chance(0.2) then "Gold" else nil })
		end
	end
	s.nextPet = 30
	for k = 1, if rich then 10 else 3 do
		local r = pick(KINDS)
		table.insert(s.hatching, { nest = k, rarity = r, opens = Load.clock + 5000 + (if chance(0.7) then -5 else 60), of = 60 })
	end
	if rich then
		s.rush, s.extra, s.spaces = 2, 2, 12
		for name in s.levels do
			s.levels[name] = random:NextInteger(5, 60)
		end
	end
	return s
end
local kind = pick({ "new", "new", "some", "some", "rich" })
Load.saves["501"] = start(kind)

---------------------------------------------------------------------------------------------------
-- The connection: late, sometimes very; in order, unless it's a wild one (a tenth of seeds), where things come
-- twice or the wrong way round.
---------------------------------------------------------------------------------------------------
local net = { late = pick({ 0, 0.05, 0.12, 0.3 }), spike = 0, asleep = 0, wild = SEED % 10 == 7, free = {} }
local me -- this player, as the server knows them
local sent, heard = 0, 0
-- (What's sent goes where it's going when it gets there, if whoever it was to or from is still here.)
function Load.travel(fn, ...)
	local up, what, who = not Load.server, table.pack(...), me
	if up then
		sent += 1
	else
		heard += 1
	end
	local way = if up then "up" else "down"
	local at = math.max(Load.clock + net.late * (0.5 + random:NextNumber()) + net.spike, if up then 0 else net.asleep)
	if not net.wild then
		at = math.max(at, net.free[way] or 0)
		net.free[way] = at
	end
	local function send(when)
		table.insert(Load.later, { at = when, args = {}, server = up, fn = function()
			if who and me == who then
				fn(table.unpack(what, 1, what.n))
			end
		end })
	end
	send(at)
	if net.wild and chance(0.06) then
		send(at + random:NextNumber(0, 0.4))
	end
end
function Load.hear(to, inst, ...)
	if to == "all" or to == me then
		signalOf(inst, "OnClientEvent"):Fire(...)
	end
end
-- (Things that fade really do; and what's to be tidied away is, when it's due.)
Load.services.TweenService.Create = function(_, thing, info, goal)
	local t = { on = 0 }
	function t.Play()
		t.on += 1
		local mine = t.on
		table.insert(Load.later, { at = Load.clock + (info.Time or 1) + (info.DelayTime or 0), server = Load.server, args = {}, fn = function()
			if t.on == mine then
				for name, v in goal do
					thing[name] = v
				end
			end
		end })
	end
	function t.Cancel()
		t.on += 1
	end
	return t
end
Load.services.Debris.AddItem = function(_, item, long)
	table.insert(Load.later, { at = Load.clock + (long or 10), server = Load.server, args = {}, fn = function()
		pcall(item.Destroy, item)
	end })
end

---------------------------------------------------------------------------------------------------
-- The server, and whoever else is on it
---------------------------------------------------------------------------------------------------
Load.server = true
Load.module("src/server/Main")
local Workspace, Storage = Load.dm:GetService("Workspace"), Load.dm:GetService("ReplicatedStorage")
local Lighting, SoundService = Load.dm:GetService("Lighting"), Load.dm:GetService("SoundService")
local Bases = Load.module("src/server/Services/Bases")
local Court = Load.module("src/server/Services/Court")
local Domain = Load.module("src/shared/Domain")
local First = Load.module("src/shared/First")
local Party = Load.module("src/server/Services/Party")
local Plot = Load.module("src/shared/Plot")
local Room = Load.module("src/shared/Room")
local Round = Load.module("src/server/Services/RoundService")
local Runaway = Load.module("src/server/Services/Runaway")
local Shows = Load.module("src/server/Services/Shows")
local Steady = Load.module("src/shared/Steady")
local GRAVITY = Workspace.Gravity

local camera = Instance.new("Camera")
camera.Parent = Workspace
Workspace.CurrentCamera = camera
Load.services.Players.GetPlayerFromCharacter = function(_, m)
	for _, p in Load.players do
		if p.Character == m then
			return p
		end
	end
	return nil
end
local SPAWN = Plot.around(0, Plot.PLAZA + 20).Position + Vector3.new(0, 3, 0)
do
	local spot = Workspace:FindFirstChild("Lobby") and Workspace.Lobby:FindFirstChild("WelcomeSpawn", true)
	SPAWN = if spot then spot.CFrame.Position + Vector3.new(0, 3, 0) else SPAWN
end
-- (Six parts or fifteen: people have both.)
local R15 = {
	{ "HumanoidRootPart", 0 }, { "LowerTorso", -0.8 }, { "UpperTorso", 0.2 }, { "Head", 1.6 },
	{ "RightUpperArm", 0.4, 1.5 }, { "RightLowerArm", -0.4, 1.5 }, { "RightHand", -1, 1.5 }, { "LeftUpperArm", 0.4, -1.5 }, { "LeftLowerArm", -0.4, -1.5 }, { "LeftHand", -1, -1.5 },
	{ "RightUpperLeg", -1.4, 0.5 }, { "RightLowerLeg", -2.2, 0.5 }, { "RightFoot", -2.8, 0.5 }, { "LeftUpperLeg", -1.4, -0.5 }, { "LeftLowerLeg", -2.2, -0.5 }, { "LeftFoot", -2.8, -0.5 },
}
local JOINTS = {
	{ "Root", "HumanoidRootPart", "LowerTorso" }, { "Waist", "LowerTorso", "UpperTorso" }, { "Neck", "UpperTorso", "Head" },
	{ "RightShoulder", "UpperTorso", "RightUpperArm" }, { "RightElbow", "RightUpperArm", "RightLowerArm" }, { "RightWrist", "RightLowerArm", "RightHand" },
	{ "LeftShoulder", "UpperTorso", "LeftUpperArm" }, { "LeftElbow", "LeftUpperArm", "LeftLowerArm" }, { "LeftWrist", "LeftLowerArm", "LeftHand" },
	{ "RightHip", "LowerTorso", "RightUpperLeg" }, { "RightKnee", "RightUpperLeg", "RightLowerLeg" }, { "RightAnkle", "RightLowerLeg", "RightFoot" },
	{ "LeftHip", "LowerTorso", "LeftUpperLeg" }, { "LeftKnee", "LeftUpperLeg", "LeftLowerLeg" }, { "LeftAnkle", "LeftLowerLeg", "LeftFoot" },
}
local fifteen = SEED % 3 == 0
local function body(name)
	local m = Instance.new("Model")
	m.Name = name
	local root
	for _, spec in if fifteen then R15 else { { "HumanoidRootPart", 0 }, { "Torso", 0 }, { "Head", 1.6 }, { "Right Arm", 0, 1.5 }, { "Left Arm", 0, -1.5 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(1, 2, 1)
		p.CFrame = CFrame.new(SPAWN) * CFrame.new(spec[3] or 0, spec[2], 0)
		p.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		p.Parent = m
		root = root or p
	end
	for _, x in if fifteen then JOINTS else {} do
		-- (Each belongs to the part that's further out.)
		local j = Instance.new("Motor6D")
		j.Name = x[1]
		j.Part0, j.Part1 = m[x[2]], m[x[3]]
		j.C0 = m[x[2]].CFrame:Inverse() * m[x[3]].CFrame
		j.Transform = CFrame.new()
		j.Parent = m[x[3]]
	end
	for joint, side in if fifteen then {} else { ["Right Shoulder"] = 1, ["Left Shoulder"] = -1 } do
		local j = Instance.new("Motor6D")
		j.Name = joint
		j.Part0, j.Part1 = m.Torso, m[if side == 1 then "Right Arm" else "Left Arm"]
		j.C0 = CFrame.new(side, 0.5, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
		j.Transform = CFrame.new()
		j.Parent = m.Torso
	end
	local h = Instance.new("Humanoid")
	h.RigType = if fifteen then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	h.HipHeight = if fifteen then 2 else 0
	h.Health = 100
	h.MoveDirection = Vector3.new(0, 0, 0)
	h.Jump = false
	h.Parent = m
	m.PrimaryPart = root
	return m
end
-- (A new body, the way Roblox gives one: the old one's gone first.)
-- (Taken apart, and not destroyed: on Roblox what's gone can still be read, and here it can't.)
local function apart(character)
	for _, d in character:GetDescendants() do
		d.Parent = nil
		Load.forget(d)
	end
	character.Parent = nil
	Load.forget(character)
end
local function spawn_(player)
	local old = player.Character
	if old then
		signalOf(player, "CharacterRemoving"):Fire(old)
		apart(old)
	end
	local new = body(player.Name)
	player.Character = new
	new.Parent = Workspace
	signalOf(player, "CharacterAdded"):Fire(new)
	if player == me then
		-- (The view's given back to the player with it.)
		camera.CameraType = Enum.CameraType.Custom
	end
	return new
end
local respawn = {}
local function die(player)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 and not respawn[player.UserId] then
		h.Health = 0
		signalOf(h, "Died"):Fire()
		respawn[player.UserId] = Load.clock + 2
	end
end
local function joins(name, id)
	Load.server = true
	local p = Instance.new("Player")
	p.Name, p.DisplayName, p.UserId = name, name, id
	table.insert(Load.players, p)
	Load.joined:Fire(p)
	spawn_(p)
	return p
end
-- (What a save is worth, for putting two of them side by side.)
local function sum(s)
	local n = #s.hatching + #s.queue
	return { eggs = n, pets = #s.pets, money = math.floor(s.money + 0.5), opened = s.opened, won = s.won }
end
local fares = {} -- (what each was owed for a round they'd paid for and never had)
do
	local closing = Bases.onClosed
	Bases.onClosed = function(player)
		local back = closing(player)
		fares[player] = back
		return back
	end
end
local function leaves(p)
	Load.server = true
	local home = Bases.peek().homes[p]
	local before = if home then sum(home.save) else nil
	if before then
		before.money += home.save.vespera.paid
	end
	respawn[p.UserId] = nil
	table.remove(Load.players, table.find(Load.players, p))
	Load.left:Fire(p)
	local c = p.Character
	if c then
		signalOf(p, "CharacterRemoving"):Fire(c)
		apart(c)
	end
	Load.forget(p)
	local kept = Load.saves[tostring(p.UserId)]
	if before and kept then
		local after = sum(kept)
		before.money = math.min(E.moneyMost, before.money + (fares[p] or 0))
		fares[p] = nil
		if after.eggs < before.eggs or after.pets < before.pets or after.won < before.won or after.money < before.money then
			wrong("something was lost by leaving", string.format("cocoons %d to %d, pets %d to %d, won %d to %d, money %d to %d", before.eggs, after.eggs, before.pets, after.pets, before.won, after.won, before.money, after.money))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- What somebody owns goes up and down only for a reason
---------------------------------------------------------------------------------------------------
local owed = { gave = 0, spent = 0, back = 0 }
do
	local give, spent, refund = Bases.give, Bases.onSpent, Bases.refund
	Bases.give = function(player, rarity, ...)
		local s = Bases.saveOf(player)
		local was = if s then #s.hatching + #s.queue else 0
		give(player, rarity, ...)
		if player == me and s then
			owed.gave += #s.hatching + #s.queue - was
		end
	end
	Bases.onSpent = function(player, price, ...)
		if player == me then
			owed.spent += price
		end
		return spent(player, price, ...)
	end
	local function back(player, amount)
		if player == me and amount > 0 and Bases.saveOf(player) then
			owed.back += amount
		end
		return refund(player, amount)
	end
	Bases.refund, Round.onQuit = back, back
end
-- (Which asks may take a pet away, and how many go by one of them.)
local GO = { sellPet = 1, fuse = 2, trade = 5 }
local books
local function audit()
	local s = me and Bases.saveOf(me)
	if not s then
		books = nil
		return
	end
	if s.money ~= s.money or s.money < 0 or s.money > E.moneyMost then
		wrong("money that can't be", s.money)
	end
	local uids, nests = {}, {}
	for _, pet in s.pets do
		if uids[pet.uid] then
			wrong("one pet twice", pet.uid)
		end
		uids[pet.uid] = true
	end
	for _, h in s.hatching do
		if nests[h.nest] or h.nest < 1 or h.nest > E.nests then
			wrong("two cocoons in one nest", h.nest)
		end
		nests[h.nest] = true
	end
	local n = { eggs = #s.hatching + #s.queue, opened = s.opened, pets = #s.pets, money = s.money, earned = s.earned, spent = owed.spent, back = owed.back, gave = owed.gave, went = owed.went or 0, hers = s.vespera.paid }
	if books and books.save == s then
		local b = books
		local opened = n.opened - b.opened
		if n.eggs ~= b.eggs - opened + (n.gave - b.gave) then
			wrong("a cocoon that came from nowhere, or went there", string.format("%d, then %d; %d opened, %d given", b.eggs, n.eggs, opened, n.gave - b.gave))
		end
		if n.pets < b.pets + opened - (n.went - b.went) then
			wrong("a pet has gone", string.format("%d, then %d; %d opened, %d let go", b.pets, n.pets, opened, n.went - b.went))
		end
		local want = b.money + (n.earned - b.earned) - (n.spent - b.spent) + (n.back - b.back)
		if math.abs(n.money - math.min(E.moneyMost, want)) > 1 then
			wrong("money that doesn't add up", string.format("%.1f, then %.1f; earned %.1f, spent %.1f, back %.1f", b.money, n.money, n.earned - b.earned, n.spent - b.spent, n.back - b.back))
		end
	end
	n.save = s
	books = n
end
do
	local ask = Bases.ask
	Bases.ask = function(player, what, about)
		local s = player == me and Bases.saveOf(player)
		local was = if s then #s.pets else 0
		ask(player, what, about)
		if s and GO[what] and #s.pets < was then
			owed.went = (owed.went or 0) + (was - #s.pets)
			if was - #s.pets > GO[what] then
				wrong("more pets gone than were let go", what .. " " .. was - #s.pets)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Their screen
---------------------------------------------------------------------------------------------------
local frame, gui, Input, Look, Music, Home, Doors = nil, nil, nil, nil, nil, nil, nil
local typing, keys = nil, {}
local prompts = 0
local fitted = 0
local function fit(to)
	size, fitted = to, now()
	Load.view = to
	camera.ViewportSize = to
	if gui then
		for _, g in gui:GetChildren() do
			if g:IsA("ScreenGui") then
				g.AbsoluteSize = Vector2.new(to.X, to.Y - 58)
			end
		end
		local clear = gui:FindFirstChild("Clear")
		if clear then
			Load.server = false
			signalOf(clear, "property AbsoluteSize"):Fire()
		end
	end
end
-- What their own screen has put in the world: gone when they are.
local theirs = {}
function Load.onNew(made)
	if not Load.server then
		theirs[#theirs + 1] = made
		if #theirs > 60000 then
			local keep = {}
			for _, x in theirs do
				local ok, parent = pcall(function()
					return x.Parent
				end)
				if ok and parent then
					keep[#keep + 1] = x
				end
			end
			theirs = keep
		end
	end
end
local joined = 0
local function arrives()
	fit(size)
	Load.server = true
	camera.CameraType, camera.FieldOfView, camera.CFrame = Enum.CameraType.Custom, 70, CFrame.new(0, 20, 60)
	frame, prompts = nil, #Load.prompts
	Load.services.RunService.BindToRenderStep = function(_, _, _, fn)
		frame = fn
	end
	typing, keys = nil, {}
	Input = {
		TouchEnabled = touch, MouseEnabled = not touch, InputBegan = Load.signal(), InputEnded = Load.signal(),
		IsKeyDown = function(_, key)
			return keys[key.Name] == true
		end,
		GetFocusedTextBox = function()
			return typing
		end,
	}
	Load.services.UserInputService = Input
	me = Instance.new("Player")
	Load.me, Load.services.Players.LocalPlayer = me, me
	me.Name, me.DisplayName, me.UserId = "Ava", "Ava", 501
	gui = Instance.new("PlayerGui")
	gui.Parent = me
	table.insert(Load.players, me)
	Load.joined:Fire(me)
	spawn_(me)
	books = nil
	Load.server = false
	local ok, why = pcall(Load.module, "src/client/Main")
	if not ok then
		wrong("the client doesn't start", why)
	end
	Look, Music = Load.module("src/client/UI/Look"), Load.module("src/client/Fx/Music")
	Home, Doors = Load.module("src/client/Controllers/Home"), Load.module("src/client/UI/Doors")
	did("joins")
	joined = now()
end
local function departs()
	did("leaves the game")
	leaves(me)
	me, gui, frame = nil, nil, nil
	Load.cut()
	for _, x in theirs do
		pcall(x.Destroy, x)
	end
	theirs = {}
	Workspace.Gravity = GRAVITY
end

---------------------------------------------------------------------------------------------------
-- What's on the screen, where it is, and what's on top: by its places and sizes, as Roblox lays it out
---------------------------------------------------------------------------------------------------
-- { o, x, y, w, h (what can be seen of it), button, words, of (whose screen) }, from the back to the front.
local function look()
	local out = {}
	local function walk(list, kids, box, scale, clip, of, way)
		local shown, roll = {}, nil
		for k, o in kids do
			if o:IsA("GuiObject") and o.Visible then
				table.insert(shown, { o = o, z = o.ZIndex, k = k })
			elseif o:IsA("UIListLayout") then
				roll = o
			end
		end
		local along = 0
		if roll then
			table.sort(shown, function(a, b)
				return a.o.LayoutOrder < b.o.LayoutOrder or (a.o.LayoutOrder == b.o.LayoutOrder and a.k < b.k)
			end)
			local upright = roll.FillDirection == Enum.FillDirection.Vertical
			local gap, all = roll.Padding.Offset * scale, 0
			for _, s in shown do
				local u = s.o.Size
				s.long = if upright then box.h * u.Y.Scale + u.Y.Offset * scale else box.w * u.X.Scale + u.X.Offset * scale
				all += s.long + gap
			end
			all -= gap
			local side = if upright then roll.VerticalAlignment.Name else roll.HorizontalAlignment.Name
			local room = if upright then box.h else box.w
			along = if side == "Center" then (room - all) / 2 elseif side == "Right" or side == "Bottom" then room - all else 0
			for _, s in shown do
				s.at = along
				along += s.long + gap
			end
		end
		table.sort(shown, function(a, b)
			return a.z < b.z or (a.z == b.z and a.k < b.k)
		end)
		for _, s in shown do
			local o = s.o
			local u, p, a, mine = o.Size, o.Position, o.AnchorPoint, 1
			local own = o:GetChildren()
			for _, c in own do
				if c.ClassName == "UIScale" then
					mine = c.Scale
				end
			end
			local w, h = (box.w * u.X.Scale + u.X.Offset * scale) * mine, (box.h * u.Y.Scale + u.Y.Offset * scale) * mine
			local x, y = box.x + box.w * p.X.Scale + p.X.Offset * scale - a.X * w, box.y + box.h * p.Y.Scale + p.Y.Offset * scale - a.Y * h
			if s.at then
				if roll.FillDirection == Enum.FillDirection.Vertical then
					local side = roll.HorizontalAlignment.Name
					x, y = box.x + (if side == "Center" then (box.w - w) / 2 elseif side == "Right" then box.w - w else 0), box.y + s.at
				else
					local side = roll.VerticalAlignment.Name
					x, y = box.x + s.at, box.y + (if side == "Center" then (box.h - h) / 2 elseif side == "Bottom" then box.h - h else 0)
				end
			end
			local l, t, rr, b = math.max(x, clip.l), math.max(y, clip.t), math.min(x + w, clip.r), math.min(y + h, clip.b)
			local seen = rr - l > 1 and b - t > 1
			local me_ = way .. "/" .. o.Name
			if seen then
				local class = o.ClassName
				table.insert(list, { o = o, path = me_, x = l, y = t, w = rr - l, h = b - t, whole = w * h, button = class == "TextButton" or class == "ImageButton", box = class == "TextBox", active = o.Active, of = of, scale = scale * mine })
			end
			if seen or not o.ClipsDescendants then
				local inner = { x = x, y = y, w = w, h = h }
				if o.ClassName == "ScrollingFrame" then
					local c = o.CanvasPosition
					inner.x, inner.y = x - c.X, y - c.Y
				end
				walk(list, own, inner, scale * mine, if o.ClipsDescendants or o.ClassName == "ScrollingFrame" then { l = l, t = t, r = rr, b = b } else clip, of, me_)
			end
		end
	end
	if not gui then
		return out
	end
	local screens = {}
	for k, g in gui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			table.insert(screens, { g = g, at = g.DisplayOrder * 1000 + k })
		end
	end
	table.sort(screens, function(a, b)
		return a.at < b.at
	end)
	for _, s in screens do
		local g = s.g
		local ok, over = pcall(function()
			return g.IgnoreGuiInset
		end)
		local top = if ok and over then 0 else 58
		local scale, kids = 1, g:GetChildren()
		for _, c in kids do
			if c.ClassName == "UIScale" then
				scale = c.Scale
			end
		end
		walk(out, kids, { x = 0, y = top, w = size.X, h = size.Y - top }, scale, { l = 0, t = 0, r = size.X, b = size.Y }, g.Name, g.Name)
	end
	return out
end
-- What a finger there would press: the topmost thing that takes one.
local function under(seen, x, y)
	for k = #seen, 1, -1 do
		local s = seen[k]
		if x >= s.x and x <= s.x + s.w and y >= s.y and y <= s.y + s.h and (s.button or s.box or s.active) then
			return s
		end
	end
	return nil
end
-- Every button that can really be pressed, and what it says.
local function there(o)
	return (pcall(function()
		return o.Name
	end))
end
local function words(s)
	local list = {}
	if not there(s.o) then
		return ""
	end
	if s.o.ClassName == "TextButton" and #s.o.Text > 0 then
		table.insert(list, s.o.Text)
	end
	for _, d in s.o:GetDescendants() do
		if d.ClassName == "TextLabel" and #d.Text > 0 and d.Visible and #list < 3 then
			table.insert(list, d.Text)
		end
	end
	return (string.gsub(table.concat(list, " / "), "\n", " "))
end
-- (`through`: there's something in front of it that nobody can see past, and a finger goes through all the same.)
local function reach(seen)
	local list = {}
	local front, hides = 0, nil
	for k, s in seen do
		s.k = k
		if s.w * s.h > size.X * size.Y * 0.45 and s.o.BackgroundTransparency < 0.1 and not s.button then
			front, hides = k, s
		end
	end
	for _, s in seen do
		if s.button or s.box then
			for _, at in { { 0.5, 0.5 }, { 0.15, 0.2 }, { 0.85, 0.8 } } do
				local x, y = s.x + s.w * at[1], s.y + s.h * at[2]
				if under(seen, x, y) == s then
					s.px, s.py = x, y
					s.through = if s.k < front and hides.of ~= s.of and x > hides.x and x < hides.x + hides.w and y > hides.y and y < hides.y + hides.h then hides else nil
					table.insert(list, s)
					break
				end
			end
		end
	end
	return list
end

---------------------------------------------------------------------------------------------------
-- Hands
---------------------------------------------------------------------------------------------------
local function client(what, fn, ...)
	Load.server = false
	local ok, why = xpcall(fn, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end, ...)
	if not ok then
		Load.oops(why, false)
	end
	_ = what
end
local function input(kind_, name, x, y)
	return { UserInputType = Enum.UserInputType[kind_], KeyCode = Enum.KeyCode[name or "Unknown"], Position = Vector3.new(x or 0, y or 0, 0), UserInputState = Enum.UserInputState.Begin }
end
local function fires(o, name, ...)
	pcall(function(...)
		signalOf(o, name):Fire(...)
	end, ...)
end
local function push(s, part)
	local o = s.o
	if not there(o) then
		return
	end
	pcall(function()
		o.AbsolutePosition, o.AbsoluteSize = Vector2.new(s.x, s.y), Vector2.new(s.w, s.h)
	end)
	local i = input(if touch then "Touch" else "MouseButton1", nil, s.px, s.py)
	Load.server = false
	if part ~= "up" then
		if not touch then
			fires(o, "InputBegan", input("MouseMovement", nil, s.px, s.py))
		end
		fires(o, "InputBegan", i)
		client("", Input.InputBegan.Fire, Input.InputBegan, i, true)
	end
	if part ~= "down" then
		fires(o, "InputEnded", i)
		client("", Input.InputEnded.Fire, Input.InputEnded, i, true)
		if part ~= "up" then
			fires(o, "MouseButton1Click")
			fires(o, "Activated", i, 1)
		end
	end
end
local KEYS = { "E", "E", "F", "F", "Q", "One", "Two", "Three", "Four", "T", "P", "H", "M", "Backspace", "Space", "LeftShift", "Tab", "Return", "W", "R", "C", "G" }
local PAD = { "ButtonA", "ButtonA", "ButtonB", "ButtonX", "ButtonY", "ButtonL1", "ButtonR1", "ButtonL2", "ButtonR2", "DPadUp", "DPadDown", "DPadLeft", "DPadRight", "ButtonStart" }
local function key(name, part, pad)
	local i = input(if pad then "Gamepad1" else "Keyboard", name)
	-- (Something that's taken the key for itself has it first.)
	for _, b in table.clone(Load.bound) do
		if table.find(b.keys, i.KeyCode) or table.find(b.keys, i.UserInputType) then
			for _, state in if part == "down" then { "Begin" } elseif part == "up" then { "End" } else { "Begin", "End" } do
				client("", b.act, name, Enum.UserInputState[state], i)
			end
			return
		end
	end
	if part ~= "up" then
		keys[name] = true
		client("", Input.InputBegan.Fire, Input.InputBegan, i, typing ~= nil)
	end
	if part ~= "down" then
		keys[name] = nil
		client("", Input.InputEnded.Fire, Input.InputEnded, i, typing ~= nil)
	end
end

---------------------------------------------------------------------------------------------------
-- Legs, and everything that falls
---------------------------------------------------------------------------------------------------
local FRAME = pick({ 1 / 20, 1 / 15, 1 / 10 })
local fall, aim, jumps = 0, nil, 0
local function region(at)
	if (at - Domain.CENTRE).Magnitude < 700 then
		return "domain"
	elseif math.abs(at.X) < 140 and math.abs(at.Z) < 190 then
		return "arena"
	elseif (at - Plot.CENTRE).Magnitude < 420 then
		return "home"
	end
	return "nowhere"
end
-- The floor under a place (nil: there isn't one), and whether it's solid all the way up.
local function floor(at)
	local where = region(at)
	if where == "arena" then
		local s = Room.Stand
		if math.abs(at.X - s.x) <= s.w / 2 and math.abs(at.Z - s.z) <= s.d / 2 then
			return s.y, false
		elseif math.abs(at.X) <= Room.SIZE / 2 and math.abs(at.Z) <= Room.SIZE / 2 then
			return Room.ground(at.X, at.Z)
		end
		return nil, false
	elseif where == "domain" then
		local p = at - Domain.CENTRE
		return if Domain.floor(p, Domain.RADIUS) then Domain.CENTRE.Y else nil, false
	elseif where == "home" then
		local gap = at - Plot.CENTRE
		if Vector3.new(gap.X, 0, gap.Z).Magnitude > Plot.ISLAND then
			return nil, false
		end
		return if Plot.indoors(Vector3.new(at.X, 5, at.Z)) then Plot.FLOOR else 0, false
	end
	return nil, false
end
local STAND = 3
local function legs(dt)
	local c = me and me.Character
	local root, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if not root or not h then
		return
	end
	local at = root.CFrame.Position
	if at.Y ~= at.Y or at.X ~= at.X then
		wrong("they're nowhere at all")
		die(me)
		return
	end
	if at.Y < -500 then
		die(me)
		return
	end
	if root.Anchored or h.Health <= 0 then
		fall = 0
		h.MoveDirection = Vector3.new(0, 0, 0)
		return
	end
	local v = root.AssemblyLinearVelocity
	local push_ = root:FindFirstChildOfClass("LinearVelocity", true)
	if push_ and push_.Enabled then
		v = push_.VectorVelocity
	end
	if v.Y > 1 and v.Y > fall then
		fall = v.Y
	end
	local go = Vector3.new(0, 0, 0)
	local gap = if aim then Vector3.new(aim.X - at.X, 0, aim.Z - at.Z) else go
	-- (Something that's taken the keys for walking has them.)
	local held = false
	for _, b in Load.bound do
		if table.find(b.keys, Enum.PlayerActions and Enum.PlayerActions.CharacterForward) then
			held = true
		end
	end
	if gap.Magnitude > 1.5 and not held then
		go = gap.Unit * h.WalkSpeed
	end
	h.MoveDirection = if go.Magnitude > 0 then go.Unit else go
	local flat = Vector3.new(v.X, 0, v.Z)
	local step = (if flat.Magnitude > go.Magnitude then flat else go) * dt
	local new = at + step
	local under_, shut = floor(new)
	if shut then
		new, under_ = at, (floor(at))
	elseif under_ and under_ > at.Y - STAND + 3.2 then
		-- (Too high to step up onto: the side of it.)
		new = at
		under_ = floor(at)
	elseif under_ == nil and region(at) ~= "domain" and floor(at) ~= nil and at.Y < 60 then
		-- (A wall nobody can see runs round the island, and round the arena.)
		new = at
		under_ = floor(at)
	end
	local ground = if under_ and under_ <= at.Y - STAND + 3.3 then under_ + STAND else nil
	if h.Jump and ground and at.Y - ground < 0.3 then
		fall = 50
	end
	h.Jump = false
	fall -= Workspace.Gravity * dt
	local y = at.Y + fall * dt
	if ground and y <= ground then
		y, fall = ground, 0
	end
	local face = root.CFrame.LookVector
	local turn = if go.Magnitude > 0 then go else Vector3.new(face.X, 0, face.Z)
	local to = Vector3.new(new.X, y, new.Z)
	if turn.Magnitude > 0.01 and ((to - at).Magnitude > 0.001) then
		c:PivotTo(CFrame.lookAt(to, to + turn))
	end
	-- (A push wears off along the ground.)
	root.AssemblyLinearVelocity = Vector3.new(v.X * (1 - math.min(1, dt * (if ground and y <= ground then 8 else 1))), fall, v.Z * (1 - math.min(1, dt * (if ground and y <= ground then 8 else 1))))
	if camera.CameraType == Enum.CameraType.Custom and not Input.looking then
		camera.CFrame = CFrame.lookAt(to + Vector3.new(0, 7, 14), to + Vector3.new(0, 2, 0))
	end
end

---------------------------------------------------------------------------------------------------
-- A frame of it
---------------------------------------------------------------------------------------------------
local hitch = 0
local drowsy = 0 -- (how long their screen's been off for)
local check -- (below: what has to be so after every single frame)
local bots = Workspace:FindFirstChild("ComputerPlayers")
local steady = 0
local function step(dt)
	Load.clock += dt
	for _, model in if bots then bots:GetChildren() else {} do
		local h, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
		local to = h and Load.walks[Load.mark(h)]
		if to and root and not root.Anchored then
			local at = root.CFrame.Position
			local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
			if gap.Magnitude > 0.1 then
				local go = gap.Unit * math.min(gap.Magnitude, h.WalkSpeed * dt)
				local x, z = at.X + go.X, at.Z + go.Z
				local height, shut = Room.ground(x, z)
				if not shut then
					model:PivotTo(CFrame.lookAt(Vector3.new(x, height + 3, z), Vector3.new(x + gap.X, height + 3, z + gap.Z)))
				end
			end
		end
	end
	for id, at in respawn do
		if Load.clock >= at then
			respawn[id] = nil
			for _, p in Load.players do
				if p.UserId == id then
					Load.server = true
					spawn_(p)
				end
			end
		end
	end
	hitch = math.max(0, hitch - dt)
	if hitch <= 0 then
		steady += dt
		Load.server = true
		Load.heartbeat:Fire(math.min(steady, 2.5))
		steady = 0
	end
	Load.catchUp()
	Load.attributes()
	legs(dt)
	if me and frame and Load.clock >= net.asleep then
		client("frame", frame, dt + drowsy)
		drowsy = 0
		Load.server = false
		Load.stepped:Fire(nil, 0, dt)
		Load.rendered:Fire(dt)
	end
	check(dt)
end
local function tick(seconds)
	for _ = 1, math.max(1, math.floor(seconds / FRAME + 0.5)) do
		step(FRAME)
	end
end

---------------------------------------------------------------------------------------------------
-- What has to be so
---------------------------------------------------------------------------------------------------
local function place()
	return me and me:GetAttribute("Place")
end
local function calm() -- (nothing's being shown that takes the screen, by the game's own account)
	return Home.calm() and gui:FindFirstChild("Panel") ~= nil and Load.module("src/client/UI/Panel").current() == nil
end
local held = {}
-- `on` for longer than `most` seconds together is wrong.
local function lasts(what, on, most, dt, detail)
	if not on then
		held[what] = nil
		return
	end
	held[what] = (held[what] or 0) + dt
	if held[what] > most then
		held[what] = -1e9
		wrong(what, if detail then detail() else nil)
	end
end
local marks = {}
function check(dt)
	if #Load.sent > 500 then
		table.clear(Load.sent)
	end
	local c = me and me.Character
	local root, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if not root or not h then
		return
	end
	local at, alive = root.CFrame.Position, h.Health > 0
	local where, there = region(at), place()
	-- (What's on them for a battle and for nothing else.)
	if there and alive then
		for name in c:GetAttributes() do
			if there == "home" and where == "home" and not marks[name] then
				marks[name] = "home"
			elseif there == "arena" and not marks[name] then
				marks[name] = "battle"
			end
		end
	end
	local function spot()
		return string.format("at %.0f, %.0f, %.0f; place %s, phase %s, anchored %s", at.X, at.Y, at.Z, tostring(place()), tostring(Storage.Round:GetAttribute("Phase")), tostring(root.Anchored))
	end
	lasts("under the island", alive and where == "home" and at.Y < -8, 4, dt, spot)
	lasts("inside a wall of the arena", alive and where == "arena" and at.Y < 60 and Room.walled(at - Vector3.new(0, 2.5, 0)), 2, dt, spot)
	lasts("somewhere they aren't supposed to be", alive and there ~= nil and where ~= there, 6, dt, spot)
	local quiet = there == "home" and alive and me and calm()
	local training = c:GetAttribute("Training") ~= nil
	lasts("they can't walk, with nothing going on", quiet and not training and (root.Anchored or h.WalkSpeed < 8), 6, dt, function()
		return spot() .. "; WalkSpeed " .. h.WalkSpeed
	end)
	lasts("the view isn't theirs, with nothing going on", quiet and camera.CameraType ~= Enum.CameraType.Custom, 4, dt, function()
		return camera.CameraType.Name .. "; " .. spot()
	end)
	lasts("the view's still narrowed or widened", quiet and math.abs(camera.FieldOfView - 70) > 12, 6, dt, function()
		return camera.FieldOfView
	end)
	lasts("the game's been busy with something for ever", there == "home" and alive and not Home.calm() and not Load.module("src/client/Controllers/Practice").fighting() and not Load.module("src/client/Controllers/Reveal").running(), 45, dt, spot)
end

-- The screen: never covered with nothing to press; never two great things at once.
-- (`dt`: since it was last looked at. The first look counts for nothing.)
local cover, dimmed = nil, nil
local function screen(seen, dt)
	local all = size.X * size.Y
	local dark, big, can = nil, {}, #reach(seen)
	for _, s in seen do
		local part = s.w * s.h / all
		if part > 0.9 and s.o.BackgroundTransparency < 0.35 then
			dark = s
		end
		if s.button and part < 0.97 and part > 0.3 then
			big[s.of] = s
		end
	end
	cover = if dark and can == 0 then (if cover then cover + dt else 0) else nil
	if cover and cover > 14 then
		cover = -1e9
		wrong("the whole screen's covered, with no way out of it", dark.path)
	end
	local names = {}
	for of, s in big do
		table.insert(names, s.path)
	end
	table.sort(names)
	dimmed = if #names > 1 then (if dimmed then dimmed + dt else 0) else nil
	if dimmed and dimmed > 1.5 then
		dimmed = nil
		wrong("two great things on top of each other", table.concat(names, " and "), "two " .. table.concat(names))
	end
end
-- Two buttons in one place, or one that's half off the edge; and words nobody would write.
local odd = {}
local function tidy(seen, dt)
	local bad, first = {}, 1
	-- (What's behind a window, or a film, is meant to be.)
	for k, s in seen do
		if s.w * s.h > size.X * size.Y * 0.9 and (s.button or s.o.BackgroundTransparency < 0.5) then
			first = k
		end
	end
	for k, s in seen do
		if k >= first and s.button and s.w * s.h < size.X * size.Y * 0.25 and s.w > 12 and s.h > 12 then
			local top = under(seen, s.x + s.w / 2, s.y + s.h / 2)
			-- (The phone's in their hand: it's in front of things.)
			-- (Nor on a phone held upright: Roblox keeps a game on its side unless it's told not to.)
			if size.X > 500 and top and top ~= s and top.button and top.of ~= s.of and top.of ~= "Phone" and top.w * top.h < size.X * size.Y * 0.25 then
				bad["one button on another: " .. s.path .. " under " .. top.path] = true
			end
			if s.w * s.h < s.whole * 0.6 and not s.o:FindFirstAncestorOfClass("ScrollingFrame") then
				bad["a button that's off the screen: " .. s.path] = true
			end
		elseif s.o.ClassName == "TextLabel" then
			local text = s.o.Text
			if string.find(text, "%f[%a]nan%f[%A]") or string.find(text, "%f[%a]inf%f[%A]") or string.find(text, "%f[%a]nil%f[%A]") or string.find(text, "table: 0x") or string.find(text, "%-%d+:") or string.find(text, "%$%-") then
				wrong("words nobody would write", s.path .. " '" .. text .. "'", "odd " .. s.path)
			end
		end
	end
	-- (Words on top of other words, with nothing solid between them; or run off the edge. How wide they are is a guess.)
	local lines = {}
	for k, s in seen do
		if k >= first and s.o.ClassName == "TextLabel" and #s.o.Text > 1 and s.o.TextTransparency < 0.5 then
			local o = s.o
			local text = string.gsub(o.Text, "<[^>]*>", "")
			local high = math.min(s.h, o.TextSize * s.scale)
			local w = math.min(s.w, #text * o.TextSize * s.scale * 0.42)
			local side = o.TextXAlignment.Name
			local x = if side == "Left" then s.x elseif side == "Right" then s.x + s.w - w else s.x + (s.w - w) / 2
			local up = o.TextYAlignment.Name
			local y = if up == "Top" then s.y elseif up == "Bottom" then s.y + s.h - high else s.y + (s.h - high) / 2
			local mine = { k = k, s = s, x = x, y = y + high * 0.2, w = w, h = high * 0.6, text = text }
			for _, l in lines do
				if l.s.of ~= s.of then
					local a, b = math.min(l.x + l.w, x + w) - math.max(l.x, x), math.min(l.y + l.h, mine.y + mine.h) - math.max(l.y, mine.y)
					if a > 14 and b > 4 then
						local solid = false
						for j = l.k + 1, k - 1 do
							local z = seen[j]
							solid = solid or (z.o.BackgroundTransparency < 0.35 and z.x < math.max(l.x, x) + a / 2 and z.x + z.w > math.max(l.x, x) + a / 2 and z.y < math.max(l.y, mine.y) + b / 2 and z.y + z.h > math.max(l.y, mine.y) + b / 2)
						end
						if not solid then
							bad["words on top of words: " .. l.s.path .. " under " .. s.path] = l.text .. " / " .. text
						end
					end
				end
			end
			table.insert(lines, mine)
		end
	end
	for what in odd do
		if not bad[what] then
			odd[what] = nil
		end
	end
	for what, says in bad do
		odd[what] = if odd[what] then odd[what] + dt else 0
		if odd[what] > 2.5 then
			odd[what] = -1e9
			wrong(what, string.format("%d by %d%s", size.X, size.Y, if says == true then "" else "; " .. says))
		end
	end
end
-- What the screen's like, thing by thing, for telling whether anything came of a press.
local function sketch(seen)
	local out = {}
	for _, s in seen do
		local o, n = s.o, 1
		while out[s.path .. n] do
			n += 1
		end
		local c = o.BackgroundColor3
		out[s.path .. n] = string.format("%d %d %d %d %.2f %d%d%d ", s.x, s.y, s.w, s.h, o.BackgroundTransparency, c.R * 99, c.G * 99, c.B * 99) .. (if o.ClassName == "TextLabel" then o.Text else "")
	end
	return out
end
-- The longest there's been nothing on the screen to press, or to walk with, and what was going on.
local idle, longest = 0, {}
local function stuck(what, seen, dt)
	local c = me.Character
	local root, h = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
	local free = #reach(seen) > 0 or (root and h and not root.Anchored and h.WalkSpeed > 4 and camera.CameraType == Enum.CameraType.Custom and Load.clock >= net.asleep)
	idle = if free then 0 else idle + math.min(dt, now() - joined)
	longest[what] = math.max(longest[what] or 0, idle)
	if idle > 20 then
		idle = -1e9
		wrong("nothing to press and nowhere to go for twenty seconds", what)
	end
end
local restless = {} -- what changes by itself
local function changed(a, b)
	local list = {}
	for path, v in b do
		if a[path] ~= v then
			table.insert(list, path)
		end
	end
	for path in a do
		if b[path] == nil then
			table.insert(list, path)
		end
	end
	return list
end

---------------------------------------------------------------------------------------------------
-- What there is to do
---------------------------------------------------------------------------------------------------
local others = {}
local ask = Storage.Remotes.Ask
local last = nil -- the button before this
local function name(s)
	local said_ = words(s)
	if said_ == "" and there(s.o) and s.o.Parent then
		said_ = "by " .. words({ o = s.o.Parent })
	end
	return s.path .. (if #said_ > 0 then " '" .. string.sub(said_, 1, 40) .. "'" else "")
end
local function spots()
	local list = {}
	local base = me:GetAttribute("Base")
	local where = place()
	if where == "home" and base then
		local mine = Plot.frame(base)
		for _, n in Plot.Nests do
			table.insert(list, { mine * n, "a nest" })
			table.insert(list, { mine * n, "a nest" })
		end
		for _, x in Plot.Stations do
			table.insert(list, { mine * x.at, "a machine" })
		end
		table.insert(list, { mine * Plot.Pad, "the money" })
		table.insert(list, { mine * Vector3.new(0, 0, 0), "their doorway" })
		for _, x in Plot.Shops do
			table.insert(list, { Plot.around(x.turn, x.far).Position, x.name })
		end
		local other = Plot.frame(random:NextInteger(1, Plot.COUNT))
		table.insert(list, { other * Plot.Arrive, "somebody's base" })
		table.insert(list, { other * Vector3.new(0, 0, 0), "somebody's doorway" })
		table.insert(list, { Plot.CENTRE, "the elevator" })
		table.insert(list, { Plot.around(Domain.GATE.turn, Domain.GATE.far).Position, "her gate" })
		table.insert(list, { Plot.around(random:NextNumber(0, 360), 260).Position, "the edge" })
		table.insert(list, { Plot.around(random:NextNumber(0, 360), random:NextNumber(0, 200)).Position, "somewhere" })
	elseif where == "arena" then
		for _, d in Workspace.Cocoons:GetChildren() do
			local ok, at = pcall(function()
				return (if d:IsA("Model") then d:GetPivot() else d.CFrame).Position
			end)
			if ok then
				table.insert(list, { at, "a cocoon" })
				table.insert(list, { at, "a cocoon" })
			end
		end
		for _, m in bots:GetChildren() do
			if m.PrimaryPart then
				table.insert(list, { m.PrimaryPart.CFrame.Position, "somebody" })
			end
		end
		table.insert(list, { Vector3.new(random:NextNumber(-100, 100), 0, random:NextNumber(-100, 100)), "somewhere" })
	elseif where == "domain" then
		table.insert(list, { Domain.CENTRE + Vector3.new(random:NextNumber(-70, 70), 0, random:NextNumber(-70, 70)), "her floor" })
		table.insert(list, { Domain.CENTRE + Vector3.new(random:NextNumber(-160, 160), 0, random:NextNumber(-160, 160)), "off the edge" })
		table.insert(list, { Domain.CENTRE + Domain.Terrace.at, "the terrace" })
	end
	return list
end
local RUBBISH = { "", " ", "asdfgh", "FREE ROBUX", "123456789012345678901234567890", "<b>hi</b>", "<font color='#f'>", "%d%s%n", "🥚🥚🥚", "\n\0", "nil", "WELCOME", "' or 1=1", string.rep("w", 300) }
local ACTS
-- (Not walking there: as if they'd been there a while already.)
local function be(to)
	local c = me.Character
	local root, y, shut = c and c:FindFirstChild("HumanoidRootPart"), floor(to[1])
	if root and not root.Anchored and place() == "home" and region(root.CFrame.Position) == "home" and y and not shut then
		aim = nil
		did("is at " .. to[2])
		c:PivotTo(CFrame.new(to[1].X, y + STAND, to[1].Z))
		local home = Bases.peek().homes[me]
		if home then
			Load.module("src/server/Motion").placed(home.track, Vector3.new(to[1].X, y, to[1].Z))
		end
	end
end
local function press(s, times, slowly)
	if not there(s.o) then
		return
	end
	did((if times > 1 then times .. " times: " else "presses ") .. name(s))
	if s.through then
		wrong("a press goes through " .. s.through.path .. " to what's behind it", name(s), "through " .. s.through.path)
	end
	last = s
	if s.box then
		typing = s.o
		if touch then
			-- (The keyboard comes up over the bottom of the screen.)
			fires(s.o, "Focused")
		end
		tick(0.2)
		local text = pick(RUBBISH)
		did("types " .. string.sub(string.format("%q", text), 1, 40))
		pcall(function()
			s.o.Text = text
			Load.server = false
			signalOf(s.o, "property Text"):Fire()
		end)
		tick(0.2)
		typing = nil
		Load.server = false
		fires(s.o, "FocusLost", chance(0.7))
		return
	end
	for k = 1, times do
		push(s)
		if times > 1 or slowly then
			step(FRAME)
		end
	end
end
-- (Whether anything came of it: something moved, something was sent, something was said.)
local function carefully(s)
	local a = sketch(look())
	tick(0.3)
	local b = sketch(look())
	for _, path in changed(a, b) do
		restless[path] = true
	end
	local says = words(s)
	local n, whole = sent, s.w * s.h / (size.X * size.Y)
	if there(s.o) and s.o:FindFirstChildWhichIsA("GuiButton", true) then
		whole = 1 -- (what other buttons are on: it's only there to be pressed instead of what's behind it)
	end
	-- (Words over their own head are words too, and a swing's a swing.)
	local Effects, Poses, spoke = Load.module("src/client/Fx/Effects"), Load.module("src/client/Controllers/Poses"), false
	local word, swing = Effects.word, Poses.swing
	function Effects.word(...)
		spoke = true
		return word(...)
	end
	function Poses.swing(...)
		spoke = true
		return swing(...)
	end
	press(s, 1)
	local prompts_, shots, played = #Load.prompts, #Load.captured, 0
	for k = 1, 3 do
		tick(0.25)
		local list = changed(b, sketch(look()))
		for _, path in list do
			if not restless[path] and string.sub(path, 1, #s.path) ~= s.path then
				played += 1
			end
		end
	end
	-- (GO is a trail of lights on the ground, which isn't on the screen; and what's in hand for a battle has its
	-- own words for everything, when they're needed.)
	Effects.word, Poses.swing = word, swing
	if played == 0 and not spoke and words(s) == says and not string.find(s.path, "Goal/Go") and not string.find(s.path, "/Keys/") and not string.find(s.path, "/Nothing$") and not string.find(says, "VOTED") and sent == n and #Load.prompts == prompts_ and #Load.captured == shots and now() - fitted > 2 and whole < 0.3 and me and there(s.o) then
		wrong("a button that does nothing", name(s), "dead " .. s.path)
	end
end
local function show()

		local ids = {}
		for id in Config.Shows.List do
			table.insert(ids, id)
		end
		table.sort(ids)
		local id = pick(ids)
		did("(a show: " .. id .. ")")
		Shows.begin(id, Workspace:GetServerTimeNow() + pick({ 0.5, 3, -20 }), random:NextInteger(1, 9999))
end
local worlds = {
	show,
	show,
	function()
		did("(a show's stopped)")
		Shows.stop()
	end,
	function()
		did("(one's loose)")
		Runaway.loose()
	end,
	function()
		if Court.isOpen() then
			did("(her gate shuts)")
			Court.shut()
		else
			did("(her gate opens)")
			Court.open(random:NextInteger(1, 10))
		end
	end,
	function()
		did("(a cocoon for everybody)")
		Party.drop(pick(KINDS))
	end,
	function()
		if #others < 3 then
			local id = 600 + random:NextInteger(1, 300)
			if not Load.services.Players.GetPlayerByUserId(nil, id) then
				did("(somebody joins)")
				table.insert(others, joins("Bo" .. id, id))
			end
		end
	end,
	function()
		if #others > 0 then
			did("(somebody leaves)")
			leaves(table.remove(others, random:NextInteger(1, #others)))
		end
	end,
	function()
		local p = others[1]
		if p then
			local what = pick({ "ride", "vespera", "home", "ride" })
			did("(somebody else: " .. what .. ")")
			Load.server = true
			signalOf(ask, "OnServerEvent"):Fire(p, what, if what == "vespera" then "come" else nil)
		end
	end,
}
local rejoin
ACTS = {
	press = { 34, function()
		local seen = look()
		local list = reach(seen)
		local small = {}
		for _, s in list do
			-- (What dims the screen behind a window is as good as a way out: pressed now and then.)
			if s.w * s.h < size.X * size.Y * 0.4 or chance(0.05) then
				table.insert(small, s)
			end
		end
		if #small == 0 then
			tick(0.4)
			return
		end
		local s = pick(small)
		if chance(0.12) then
			press(s, 10)
		elseif chance(0.1) and not s.box then
			did("holds " .. name(s))
			push(s, "down")
			tick(random:NextNumber(0.2, 3))
			push(s, "up")
		elseif chance(0.35) and not s.box then
			carefully(s)
		else
			press(s, 1)
		end
	end },
	play = { 6, function()
		for _, s in reach(look()) do
			local w = words(s)
			if string.find(w, "PLAY") or string.find(w, "START") or string.find(w, "NEXT") or string.find(w, "HATCH") then
				press(s, if chance(0.2) then 10 else 1)
				return
			end
		end
	end },
	again = { 4, function()
		if last and there(last.o) then
			local s = last
			for _, now_ in reach(look()) do
				if now_.o == s.o then
					press(now_, pick({ 1, 2, 10 }))
					return
				end
			end
		end
	end },
	go = { 16, function()
		local list = spots()
		if #list > 0 then
			local to = pick(list)
			aim = to[1]
			did("walks to " .. to[2])
			tick(random:NextNumber(0.5, 5))
		end
	end },
	jumpTo = { 4, function()
		local list = spots()
		if #list > 0 then
			be(pick(list))
		end
	end },
	-- (A round's a long time, and there's all the rest of it.)
	home = { 5, function()
		for _, s in reach(look()) do
			if place() ~= "home" and string.find(s.path, "Leave") then
				press(s, 1)
				tick(0.4)
				press(s, 1)
				return
			end
		end
	end },
	phone = { 3, function()
		for _, s in reach(look()) do
			if place() == "home" and string.find(s.path, "/Phone$") then
				press(s, 1)
				return
			end
		end
	end },
	-- (What it's asking for, for once: or nothing would ever be got to that can be interrupted.)
	right = { 14, function()
		local save, base = Bases.saveOf(me), me:GetAttribute("Base")
		if place() == "arena" then
			local at = {}
			for _, x in spots() do
				if x[2] == "a cocoon" then
					table.insert(at, x)
				end
			end
			if #at > 0 then
				aim = pick(at)[1]
				did("goes for a cocoon")
				tick(random:NextNumber(1, 5))
				if not touch then
					key("E")
				end
			end
			return
		elseif place() ~= "home" or not save or not base then
			return
		end
		for _, s in reach(look()) do
			if string.find(s.path, "/Use$") and s.w > 60 then
				press(s, 1)
				return
			end
		end
		local mine, spots_ = Plot.frame(base), {}
		for _, h in save.hatching do
			if h.opens <= Workspace:GetServerTimeNow() then
				table.insert(spots_, { mine * (Plot.Nests[if h.nest > 5 then h.nest - 5 else h.nest] + Vector3.new(-4, 0, 0)), "a nest that's ready" })
				break
			end
		end
		table.insert(spots_, { mine * Plot.Pad, "the money" })
		if save.step == 0 or save.step >= First.TRAIN then
			table.insert(spots_, { mine * (pick(Plot.Stations).at + Vector3.new(4, 0, 0)), "a machine" })
		end
		if save.step == First.FIGHT then
			table.insert(spots_, { mine * Vector3.new(0, 2, -42), "the hall" })
		end
		if not First.locked(save) and Court.isOpen() then
			table.insert(spots_, { Plot.around(Domain.GATE.turn, Domain.GATE.far - 8).Position, "her gate" })
		end
		-- (Walking there takes a while, so half the time they're there already.)
		local to = pick(spots_)
		if chance(0.5) then
			be(to)
		else
			did("goes to " .. to[2])
			aim = to[1]
			for _ = 1, 40 do
				tick(0.2)
				local root = me and me.Character:FindFirstChild("HumanoidRootPart")
				if not root or not aim or (Vector3.new(aim.X, 0, aim.Z) - Vector3.new(root.CFrame.Position.X, 0, root.CFrame.Position.Z)).Magnitude < 2.5 then
					break
				end
			end
		end
		tick(0.3)
		if touch then
			for _, s in reach(look()) do
				if string.find(s.path, "/Use$") then
					press(s, 1)
				end
			end
		else
			did("key E")
			key("E")
		end
	end },
	stop = { 3, function()
		aim = nil
		did("stands still")
		tick(random:NextNumber(0.5, 6))
	end },
	jump = { 4, function()
		local h = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		if h then
			did("jumps")
			h.Jump = true
			client("", Input.JumpRequest and Input.JumpRequest.Fire or function() end, Input.JumpRequest)
		end
	end },
	key = { 12, function()
		if touch then
			return
		end
		local pad = chance(0.25)
		if pad and not Input.GamepadEnabled then
			Input.GamepadEnabled = true
			did("plugs in a gamepad")
		end
		local k = pick(if pad then PAD else KEYS)
		local many = if chance(0.15) then 10 else 1
		did((if many > 1 then many .. " times: " else "") .. "key " .. k)
		for _ = 1, many do
			key(k, nil, pad)
			if many > 1 then
				step(FRAME)
			end
		end
	end },
	hold = { 4, function()
		if touch then
			return
		end
		local k = pick({ "E", "F", "Q", "One", "LeftShift" })
		did("holds " .. k)
		key(k, "down")
		tick(random:NextNumber(0.3, 3))
		key(k, "up")
	end },
	use = { 9, function()
		for _, s in reach(look()) do
			if string.find(s.path, "/Use$") then
				press(s, 1)
				return
			end
		end
		if not touch then
			did("key E")
			key("E")
		end
	end },
	size = { 3, function()
		local to = pick(SIZES)
		did(string.format("the window's %d by %d", to.X, to.Y))
		fit(to)
	end },
	die = { 2.5, function()
		did("resets")
		die(me)
	end },
	away = { 2, function()
		did("opens Roblox's own menu")
		Load.services.GuiService.MenuIsOpen = true
		tick(random:NextNumber(0.2, 4))
		Load.services.GuiService.MenuIsOpen = false
	end },
	leave = { 1.2, function()
		rejoin()
	end },
	world = { 4, function()
		Load.server = true
		pick(worlds)()
	end },
	-- (The phone's locked, or they're looking at something else: their screen stops, and the game doesn't. Then it
	-- all comes at once.)
	lock = { 1.5, function()
		local long = pick({ 1, 3, 5, 12, 40 })
		did("looks at something else for " .. long .. " s")
		net.asleep = Load.clock + long
		for _, job in Load.later do
			if job.server == false then
				job.at = math.max(job.at, net.asleep)
			end
		end
		tick(long)
		drowsy = math.min(long, 1)
	end },
	hitch = { 1, function()
		did("the server stops for two seconds")
		hitch = 2
	end },
	spike = { 1.5, function()
		net.spike = random:NextNumber(0.5, 2.5)
		did(string.format("everything's %.1f s late", net.spike))
		tick(random:NextNumber(0.5, 3))
		net.spike = 0
	end },
	roll = { 2, function()
		for _, s in look() do
			if s.o.ClassName == "ScrollingFrame" and chance(0.5) then
				did("scrolls " .. s.path)
				s.o.CanvasPosition = Vector2.new(0, random:NextNumber(0, math.max(0, s.o.CanvasSize.Y.Offset - 100)))
				Load.server = false
				signalOf(s.o, "property CanvasPosition"):Fire()
				return
			end
		end
	end },
	wait = { 8, function()
		tick(random:NextNumber(0.3, 4))
	end },
}
function rejoin()
	departs()
	tick(pick({ 0.1, 1, 6, 40 }))
	if kicked then
		return
	end
	arrives()
	idle = 0
	tick(0.3)
end
-- Roblox's box for paying: shut again, mostly; bought from, now and then; or left there.
local function boxes()
	if #Load.prompts > prompts then
		prompts = #Load.prompts
		local p = Load.prompts[prompts]
		if p.player ~= me then
			return
		end
		local buy = chance(0.25)
		tick(random:NextNumber(0.1, 2))
		if not me or chance(0.15) then
			return
		end
		did("Roblox's box: " .. (if buy then "buys" else "shuts it"))
		local market = Load.services.MarketplaceService
		Load.server = true
		if buy then
			local home = Bases.saveOf(me)
			local before = home and { #home.pets, #home.hatching + #home.queue, home.money }
			market.ProcessReceipt({ PlayerId = me.UserId, PurchaseId = "p" .. SEED .. "-" .. prompts, ProductId = p.product, CurrencySpent = 1 })
			_ = before
			books = nil -- (what they've paid for is theirs)
		end
		market.PromptProductPurchaseFinished:Fire(me.UserId, p.product, buy)
	end
end

-- Hands off, now and then: everything that's open is shut by whatever way out it shows, and then it has to be the
-- game as it always is.
local OUT = { "^SURE", "^X$", "^CLOSE$", "NOT NOW", "NO THANKS", "LATER", "^NEXT", "^OK", "GOT IT", "^BACK", "SKIP", "CONTINUE", "^DONE", "LET'S GO", "HOME", "^LEAVE" }
local function way(seen)
	local list = reach(seen)
	for k = #list, 1, -1 do
		local w = string.upper(words(list[k]))
		for _, want in OUT do
			if string.find(w, want) then
				return list[k]
			end
		end
	end
	for k = #list, 1, -1 do
		if string.find(list[k].path, "Close") or string.find(list[k].path, "Shade") then
			return list[k]
		end
	end
	return nil
end
local counts = {}
local light = nil -- the island's own light
local function lit()
	local bad = {}
	for _, e in Lighting:GetChildren() do
		if e:IsA("BlurEffect") and e.Enabled and e.Size > 1 then
			table.insert(bad, e.Name .. " blur " .. e.Size)
		elseif e:IsA("ColorCorrectionEffect") and e.Enabled and (math.abs(e.Brightness) > 0.12 or e.Saturation < -0.4 or e.TintColor.R + e.TintColor.G + e.TintColor.B < 2) then
			table.insert(bad, string.format("%s %.2f %.2f", e.Name, e.Brightness, e.Saturation))
		end
	end
	return table.concat(bad, ", ")
end
local function rest()
	did("lets go of everything")
	aim = nil
	local clean = false
	-- (A minute: the raccoon gives in by himself after forty seconds, and PLAY's back.)
	for _ = 1, 80 do
		tick(0.8)
		if not me then
			return
		end
		if place() == "home" and calm() then
			clean = true
			break
		end
		local s = way(look())
		if s then
			press(s, 1)
		end
	end
	if place() ~= "home" or not calm() then
		-- (Still in a round, or in hers: they walk out of it.)
		if place() == "home" and not clean then
			wrong("there's no getting back to an ordinary screen", table.concat((function()
				local all = {}
				for _, s in reach(look()) do
					table.insert(all, name(s))
				end
				return all
			end)(), "; "))
		end
		return
	end
	tick(4)
	if not me or place() ~= "home" or not calm() then
		return
	end
	local c = me.Character
	local root, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then
		return
	end
	local seen = look()
	local play = false
	for _, s in reach(seen) do
		if string.find(words(s), "PLAY") then
			play = true
		end
	end
	local save = Bases.saveOf(me)
	if not play and save and not First.locked(save) then
		wrong("they're at home, and there's no PLAY", table.concat((function()
			local all = {}
			for _, s in reach(seen) do
				table.insert(all, name(s))
			end
			return all
		end)(), "; "))
	end
	local bad = lit()
	if bad ~= "" and not Shows.on() then
		wrong("the light hasn't come back", bad)
	end
	for _, s in seen do
		if s.w * s.h > size.X * size.Y * 0.9 and s.o.BackgroundTransparency < 0.9 then
			wrong("the screen's still dimmed", s.path .. " " .. s.o.BackgroundTransparency)
		end
	end
	local song = Music.peek()
	if not song then
		wrong("there's no music")
	end
	for name in c:GetAttributes() do
		if marks[name] == "battle" and name ~= "TestMark" then
			wrong("they're home, and still marked with something from the battle", name .. " " .. tostring(c:GetAttribute(name)), "mark " .. name)
		end
	end
	-- (Their legs are theirs, and PLAY plays.)
	local from = me.Character.HumanoidRootPart.CFrame.Position
	local base = Plot.frame(me:GetAttribute("Base"))
	aim = from + (base * Vector3.new(0, 0, -44) - from) * Vector3.new(1, 0, 1)
	if (aim - from).Magnitude < 20 then
		aim = base * Vector3.new(0, 0, -10)
	end
	tick(1.2)
	aim = nil
	if me and place() == "home" and calm() and me.Character:GetAttribute("Training") == nil then
		local far = (me.Character.HumanoidRootPart.CFrame.Position - from).Magnitude
		if far < 6 and me.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
			wrong("they walk, and don't get anywhere", string.format("%.1f studs; anchored %s, WalkSpeed %.0f", far, tostring(me.Character.HumanoidRootPart.Anchored), me.Character:FindFirstChildOfClass("Humanoid").WalkSpeed))
		end
		if chance(0.6) then
			for _, s in reach(look()) do
				if string.find(words(s), "PLAY") and string.find(s.path, "^Home") then
					press(s, 1)
					tick(6 + net.late * 4)
					if place() == "home" and me.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
						wrong("they press PLAY, and are still at home")
					end
					break
				end
			end
		end
	end
	-- (And how much there is of everything.)
	local s, k = Load.listening()
	table.insert(counts, { at = now(), server = s, client = k, gui = #gui:GetDescendants(), world = #Workspace:GetDescendants(), sounds = #SoundService:GetDescendants(), later = #Load.later })
	local loops = {}
	for _, where in { Workspace, SoundService, gui, camera } do
		for _, x in where:GetDescendants() do
			if x.ClassName == "Sound" and x.Looped and x.PlayedTo > 0 then
				table.insert(loops, x.Name .. string.format(" %.2f", x.Volume))
			end
		end
	end
	counts[#counts].loops = #loops
	if loud then
		print("          still playing: " .. table.concat(loops, ", "))
		local x = counts[#counts]
		print(string.format("          listening %d and %d, on the screen %d, in the world %d, sounds %d, to come %d", x.server, x.client, x.gui, x.world, x.sounds, x.later))
	end
end

---------------------------------------------------------------------------------------------------
-- And off they go
---------------------------------------------------------------------------------------------------
print(string.format("seed %d: %s, %d by %d, %s, %.0f frames a second, %.2f s away%s", SEED, if touch then "a phone" else "a computer", size.X, size.Y, kind, 1 / FRAME, net.late, if net.wild then ", and nothing in order" else ""))
Load.server = true
table.insert(others, joins("Bo", 601))
arrives()
local Draw = require("./draw")
-- (Something's just begun, or just ended: the very moment for it to go wrong.)
local UPSET = { { "die", 3 }, { "leave", 2 }, { "size", 3 }, { "away", 1 }, { "lock", 2 }, { "spike", 2 }, { "hitch", 1 }, { "press", 5 }, { "play", 5 }, { "home", 4 }, { "key", 2 }, { "jumpTo", 2 }, { "again", 3 }, { "world", 2 } }
-- (What was going on when each thing was done: what there's been to interrupt, and what's interrupted it.)
local met = {}
local function scene()
	local C = "src/client/Controllers/"
	return if Load.module("src/client/UI/Doors").shutting() then "doors"
		elseif Load.module(C .. "Reveal").running() then "hatch"
		elseif Load.module(C .. "Bandit").filming() then "raccoon"
		elseif Load.module(C .. "Practice").on() then "practice"
		elseif Load.module(C .. "ShowScene").filming() then "show"
		elseif Load.module(C .. "Orin").chatting() then "Orin"
		elseif place() == "domain" then "Vespera"
		elseif place() == "arena" then tostring(Storage.Round:GetAttribute("Phase"))
		elseif me.Character:GetAttribute("Training") then "machine"
		elseif Load.module("src/client/UI/Panel").current() then "menu"
		elseif Load.module("src/client/Phone/Handset").on() then "phone"
		else "home"
end
local function act(what)
	local at = scene()
	met[at] = met[at] or {}
	met[at][what] = (met[at][what] or 0) + 1
	ACTS[what][2]()
end
local function state()
	local round = Storage.Round
	return scene() .. tostring(round:GetAttribute("Phase")) .. tostring(me.Character:GetAttribute("Holding") ~= nil) .. tostring((round:GetAttribute("EndsAt") or 0) - Workspace:GetServerTimeNow() < 3)
end
-- Straight into the middle of something, whatever it takes to get there, and then the worst that can be done to it:
-- left to themselves they'd hardly ever be hatching just as the window's turned round.
local function asks(what, about)
	Load.server = false
	ask:FireServer(what, about)
end
local function untilIt(most, is)
	for _ = 1, most * 2 do
		if not me or is() then
			return me ~= nil
		end
		tick(0.5)
	end
	return false
end
local function use_()
	if touch then
		ACTS.use[2]()
	else
		key("E")
	end
end
local function up()
	asks("ride")
	return untilIt(8, function()
		return place() == "arena"
	end)
end
local INTO = {
	hatch = function(save, mine)
		if #save.hatching == 0 then
			Load.server = true
			Bases.give(me, pick(KINDS))
		end
		for _, h in save.hatching do
			h.opens = math.min(h.opens, Workspace:GetServerTimeNow())
		end
		Bases.touch(me)
		local h = save.hatching[1]
		if h then
			be({ mine * (Plot.Nests[(h.nest - 1) % 5 + 1] + Vector3.new(-4, 0, 0)), "a nest that's ready" })
			tick(0.4 + net.late * 2)
			use_()
		end
	end,
	machine = function(save, mine)
		save.money += 1e5
		be({ mine * (pick(Plot.Stations).at + Vector3.new(4, 0, 0)), "a machine" })
		tick(0.3 + net.late * 2)
		use_()
	end,
	menu = function()
		for _, s in reach(look()) do
			if string.find(s.path, "/Menus/") and chance(0.3) then
				press(s, 1)
				return
			end
		end
	end,
	phone = function()
		ACTS.phone[2]()
	end,
	show = function()
		Load.server = true
		Shows.stop()
		show()
	end,
	practice = function(save, mine)
		if save.step ~= 0 then
			return
		end
		save.step = First.FIGHT
		Load.server = true
		Bases.touch(me)
		be({ mine * Vector3.new(0, 2, -42), "the hall" })
		tick(random:NextNumber(1, 9))
	end,
	doors = function()
		asks("ride")
	end,
	fight = function()
		if up() then
			signalOf(Storage.Remotes.Press, "OnServerEvent"):Fire(me, "start")
			untilIt(40, function()
				return Storage.Round:GetAttribute("Phase") == "Fight"
			end)
			for _ = 1, 6 do
				if me and me.Character:GetAttribute("Holding") == nil then
					ACTS.right[2]()
				end
			end
		end
	end,
	results = function()
		if up() then
			signalOf(Storage.Remotes.Press, "OnServerEvent"):Fire(me, "start")
			untilIt(140, function()
				return Storage.Round:GetAttribute("Phase") == "Results"
			end)
		end
	end,
	vespera = function(save)
		save.money += 1e7
		Load.server = true
		Court.open(10)
		tick(0.5)
		asks("vespera", "enter")
		untilIt(8, function()
			return place() == "domain"
		end)
		if chance(0.6) then
			asks("vespera", "ready")
			tick(random:NextNumber(2, 25))
		end
	end,
}
local SCENES = { { "hatch", 7 }, { "machine", 2 }, { "menu", 3 }, { "phone", 2 }, { "show", 3 }, { "practice", 4 }, { "doors", 4 }, { "fight", 4 }, { "results", 0.7 }, { "vespera", 3 } }
ACTS.stage = { 9, function()
	if place() ~= "home" then
		Load.server = false
		asks(if place() == "domain" then "vespera" else "home", if place() == "domain" then "leave" else nil)
		if not untilIt(6, function()
			return place() == "home"
		end) then
			return
		end
		tick(1.5)
	end
	local save, base = Bases.saveOf(me), me:GetAttribute("Base")
	if not save or not base or First.locked(save) then
		return
	end
	local what = weighted(SCENES)
	did("straight into: " .. what)
	INTO[what](save, Plot.frame(base))
	books = nil
	for _ = 1, random:NextInteger(1, 3) do
		tick(random:NextNumber(0, 3))
		if not me then
			return
		end
		act(weighted(UPSET))
	end
end }
local list = {}
for name_, a in ACTS do
	table.insert(list, { name_, a[1], name = name_ })
end
table.sort(list, function(a, b)
	return a.name < b.name
end)
local was = ""
local nextRest, did_, busy, settled = 40, 0, 0, 0
local from = os.clock()
while now() < MINUTES * 60 and not kicked and #faults < 12 do
	local before = now()
	act(weighted(list))
	did_ += 1
	tick(pick({ 0, 0, 0.05, 0.1, 0.3, 0.8 }))
	if not kicked and state() ~= was then
		was = state()
		if chance(0.45) then
			tick(random:NextNumber(0, 2.5))
			if me then
				act(weighted(UPSET))
			end
			did_ += 1
			tick(0.05)
		end
	end
	boxes()
	audit()
	local seen = look()
	screen(seen, now() - before)
	tidy(seen, now() - before)
	stuck(scene(), seen, now() - before)
	-- (Not till it's been put up again to fit the window it's in, which waits for whatever's being shown.)
	if fitted >= settled and Home and not Home.calm() then
		busy = now()
	elseif now() - math.max(fitted, busy) > 2 then
		settled = now()
	end
	if size.X > size.Y and did_ % 3 == 0 and settled > fitted then
		local cut = Draw.words(gui, Look)
		if cut then
			wrong("words that don't fit", string.format("%s; %d by %d", cut, size.X, size.Y), "words " .. string.match(cut, "^[^']*"))
		end
	end
	if now() > nextRest then
		nextRest = now() + 35
		rest()
	end
end
-- (Nothing may climb for ever: a long go's last few looks at how much there is, beside those from its first ten
-- minutes.)
if MINUTES >= 20 then
	for _, what in { "server", "client", "gui", "world", "sounds", "later" } do
		local early, late = {}, {}
		for _, c in counts do
			if c.at > 180 and c.at < 720 then
				table.insert(early, c[what])
			elseif c.at > (MINUTES - 9) * 60 then
				table.insert(late, c[what])
			end
		end
		table.sort(early)
		table.sort(late)
		if #early > 0 and #late > 0 then
			local a, b = early[(#early + 1) // 2], late[(#late + 1) // 2]
			print(string.format("        %s: %d, and later on %d", what, a, b))
			if b > a * 1.3 + 40 then
				wrong("there's more and more of something: " .. what, string.format("%d, then %d", a, b))
			end
		end
	end
end
if #counts > 1 then
	local a, b = counts[1], counts[#counts]
	print(string.format("        listening %d+%d then %d+%d, on the screen %d then %d, in the world %d then %d, to come %d then %d", a.server, a.client, b.server, b.client, a.gui, b.gui, a.world, b.world, a.later, b.later))
end
if loud then
	local all = {}
	for what, long in longest do
		table.insert(all, string.format("%s %.0f", what, long))
	end
	print("longest with nothing to do: " .. table.concat(all, ", "))
	for at, whats in met do
		local all = {}
		for what, n in whats do
			table.insert(all, what .. " " .. n)
		end
		table.sort(all)
		print("in " .. at .. ": " .. table.concat(all, ", "))
	end
end
local save = Bases.saveOf(me)
print(string.format("\nplayed: %.1f minutes, %d things done, %d rounds, %d hatched, %.0f s of real time%s", now() / 60, did_, save and save.rides or -1, save and save.opened or -1, os.clock() - from, if gone > 0 then "; " .. gone .. " times something destroyed was asked after" else ""))
process.exit(if #faults > 0 then 1 else 0)
