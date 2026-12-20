--!nocheck
-- Guests arriving, against the real Guests module under Lune on a fake clock. Above all the case
-- that left the owner stuck in Studio: Roblox spawned their character at the Baseplate
-- template's SpawnLocation (in the middle of the Foyer, just behind the front doors, half inside
-- the floor) before the house was built, and nothing ever moved it. Also: nobody is spawned twice,
-- a slow profile still gets a character, a respawn comes once, and the server boots guests first.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/guests.luau

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local process = require("@lune/process")

local Instance, Vector3, Enum, CFrame = roblox.Instance, roblox.Vector3, roblox.Enum, roblox.CFrame

local passed, failed = 0, 0
local function check(name: string, ok: boolean, detail: any?)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL  " .. name .. (if detail ~= nil then "  -> " .. tostring(detail) else ""))
	end
end

---------------------------------------------------------------------------------------------------
-- A fake clock, a scheduler and signals
---------------------------------------------------------------------------------------------------
local now = 1000
local timers = {}
local function schedule(at, fn, ...)
	table.insert(timers, { at = at, fn = fn, args = table.pack(...) })
end
local function run(fn, ...)
	local co = coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		error(debug.traceback(co, tostring(err)))
	end
end
local function signal()
	local s = { handlers = {} }
	function s:Connect(fn)
		local entry = { fn = fn, live = true }
		table.insert(self.handlers, entry)
		return {
			Disconnect = function()
				entry.live = false
			end,
		}
	end
	function s:Fire(...)
		for _, h in table.clone(self.handlers) do
			if h.live then
				run(h.fn, ...)
			end
		end
	end
	return s
end
local function advance(seconds: number)
	local target = now + seconds
	while true do
		table.sort(timers, function(a, b)
			return a.at < b.at
		end)
		local t = timers[1]
		if not t or t.at > target then
			break
		end
		table.remove(timers, 1)
		now = math.max(now, t.at)
		run(t.fn, table.unpack(t.args, 1, t.args.n))
	end
	now = target
end
local taskShim = {
	spawn = function(fn, ...)
		run(fn, ...)
	end,
	delay = function(t, fn, ...)
		schedule(now + (t or 0), fn, ...)
	end,
	defer = function(fn, ...)
		schedule(now, fn, ...)
	end,
	wait = function(t)
		local co = coroutine.running()
		schedule(now + (t or 1 / 30), function()
			local ok, err = coroutine.resume(co)
			if not ok then
				error(debug.traceback(co, tostring(err)))
			end
		end)
		coroutine.yield()
		return t
	end,
}

---------------------------------------------------------------------------------------------------
-- Players and characters
---------------------------------------------------------------------------------------------------
local PlayersService = { PlayerRemoving = signal(), PlayerAdded = signal(), CharacterAutoLoads = true }
local players = {}
PlayersService.GetPlayers = function()
	local out = {}
	for _, p in players do
		if p.Parent == PlayersService then
			table.insert(out, p)
		end
	end
	return out
end
PlayersService.GetPlayerByUserId = function(_, id)
	for _, p in players do
		if p.UserId == id then
			return p
		end
	end
	return nil
end

local function newCharacter(at: Vector3)
	local c = { pivot = CFrame.new(at), DescendantAdded = signal(), Parent = true }
	c.humanoid = { WalkSpeed = 16, JumpPower = 50, Died = signal() }
	c.root = {
		IsA = function(_, class)
			return class == "BasePart" or class == "Part"
		end,
	}
	setmetatable(c.root, {
		__index = function(_, key)
			if key == "Position" then
				return c.pivot.Position
			end
			return nil
		end,
	})
	function c:GetDescendants()
		return {}
	end
	function c:WaitForChild(name)
		return if name == "Humanoid" then self.humanoid else nil
	end
	function c:FindFirstChild(name)
		return if name == "HumanoidRootPart" then self.root elseif name == "Humanoid" then self.humanoid else nil
	end
	function c:FindFirstChildOfClass(class)
		return if class == "Humanoid" then self.humanoid else nil
	end
	function c:PivotTo(cf)
		self.pivot = cf
	end
	function c:GetPivot()
		return self.pivot
	end
	return c
end

local function newPlayer(name: string, id: number, character)
	local p = {
		Name = name,
		DisplayName = name,
		UserId = id,
		Parent = PlayersService,
		Character = character,
		CharacterAdded = signal(),
		attrs = {},
		loads = 0,
		inbox = {},
	}
	function p:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function p:GetAttribute(k)
		return self.attrs[k]
	end
	function p:GetJoinData()
		return {}
	end
	-- Like Roblox: it yields a moment, then the character arrives (at the world's centre, as
	-- there's no SpawnLocation in this test) and CharacterAdded fires.
	function p:LoadCharacterAsync()
		self.loads += 1
		taskShim.wait(0.2)
		local c = newCharacter(Vector3.new(0, 100, 0))
		self.Character = c
		self.CharacterAdded:Fire(c)
	end
	table.insert(players, p)
	return p
end

---------------------------------------------------------------------------------------------------
-- The world (the Baseplate template's floor and spawn are there, as in a new Studio place)
---------------------------------------------------------------------------------------------------
local dm = Instance.new("DataModel")
local workspace = dm:GetService("Workspace")
local baseplate = Instance.new("Part")
baseplate.Name = "Baseplate"
baseplate.Parent = workspace
local templateSpawn = Instance.new("SpawnLocation")
templateSpawn.Name = "SpawnLocation"
templateSpawn.Parent = workspace

local registered = {}
local services = {
	Players = PlayersService,
	Workspace = workspace,
	PhysicsService = {
		IsCollisionGroupRegistered = function(_, name)
			return registered[name] == true
		end,
		RegisterCollisionGroup = function(_, name)
			registered[name] = true
		end,
		CollisionGroupSetCollidable = function() end,
	},
	RunService = {
		IsStudio = function()
			return true
		end,
		IsServer = function()
			return true
		end,
	},
}

---------------------------------------------------------------------------------------------------
-- The modules around Guests are stand-ins; Guests itself and the shared rules are real.
---------------------------------------------------------------------------------------------------
local profiles = {}
local loaded = signal()
local greeted = {}
local funcs = {}
local stubs = {
	["ReplicatedStorage.Shared.Remotes"] = function()
		local events = {}
		return {
			event = function(name)
				events[name] = events[name]
					or {
						OnServerEvent = signal(),
						FireClient = function(_, player, message)
							table.insert(player.inbox, message)
						end,
						FireAllClients = function() end,
					}
				return events[name]
			end,
			-- (Each function kept by name, so a test can ask what the server answers.)
			func = function(name)
				funcs[name] = funcs[name] or {}
				return funcs[name]
			end,
		}
	end,
	["ServerScriptService.Server.Analytics"] = function()
		return { custom = function() end, step = function() end, reach = function() end, begin = function() end, client = function() end, isNew = function() return false end, source = function() end, stamp = function() end }
	end,
	["ServerScriptService.Server.LiveConfig"] = function()
		return { overrides = {} }
	end,
	["ServerScriptService.Server.Memory"] = function()
		return {
			greeting = function()
				return nil
			end,
		}
	end,
	["ServerScriptService.Server.Profiles"] = function()
		return {
			Loaded = loaded,
			get = function(player)
				return profiles[player]
			end,
			isMock = function()
				return true
			end,
		}
	end,
	["ServerScriptService.Server.TableService"] = function()
		return {
			isSeated = function()
				return false
			end,
		}
	end,
	["ServerScriptService.Server.Staff.Concierge"] = function()
		return {
			greet = function(player)
				table.insert(greeted, player)
			end,
			isLeading = function()
				return false
			end,
			offerHelp = function() end,
			line = function() end,
		}
	end,
}

local sourcemap = serde.decode("json", fs.readFile("sourcemap.json"))
local proxies, cache = {}, {}
local requireModule
local function pathOf(node, parentPath)
	return if parentPath then parentPath .. "." .. node.name else node.name
end
local function proxyFor(node, parent, path)
	if proxies[node] then
		return proxies[node]
	end
	local p = {}
	proxies[node] = p
	setmetatable(p, {
		__index = function(_, key)
			if key == "Parent" then
				return parent
			elseif key == "Name" then
				return node.name
			end
			for _, child in node.children or {} do
				if child.name == key then
					return proxyFor(child, p, pathOf(child, path))
				end
			end
			error(`{key} is not a valid member of {node.name}`)
		end,
	})
	rawset(p, "__node", node)
	rawset(p, "__path", path)
	return p
end
local root = proxyFor(sourcemap, nil, nil)
local function module(...)
	local p = root
	for _, name in { ... } do
		p = p[name]
	end
	return requireModule(p)
end
local gameShim = setmetatable({
	GetService = function(_, name)
		if services[name] then
			return services[name]
		end
		for _, child in sourcemap.children do
			if child.name == name then
				return proxyFor(child, root, child.name)
			end
		end
		error("no service " .. name)
	end,
}, {})
local fakeOs = setmetatable({
	clock = function()
		return now
	end,
}, { __index = os })
local globals = {
	Instance = Instance,
	Vector3 = Vector3,
	CFrame = CFrame,
	Color3 = roblox.Color3,
	Enum = Enum,
	task = taskShim,
	game = gameShim,
	os = fakeOs,
	warn = function(...)
		print("warn:", ...)
	end,
}
local sources = {}
local function preload(node)
	for _, f in node.filePaths or {} do
		if string.find(f, "%.luau$") then
			sources[f] = fs.readFile(f)
		end
	end
	for _, c in node.children or {} do
		preload(c)
	end
end
preload(sourcemap)
function requireModule(proxy)
	local node = rawget(proxy, "__node")
	if cache[node] ~= nil then
		return cache[node]
	end
	local stub = stubs[rawget(proxy, "__path")]
	if stub then
		cache[node] = stub()
		return cache[node]
	end
	local path
	for _, f in node.filePaths or {} do
		if string.find(f, "%.luau$") then
			path = f
		end
	end
	assert(path, "no source for " .. node.name)
	local env = { script = proxy, require = requireModule }
	for k, v in globals do
		env[k] = v
	end
	local fn = luau.load(sources[path] or fs.readFile(path), { debugName = path, environment = env, injectGlobals = true })
	local result = fn()
	cache[node] = result
	return result
end

local Layout = module("ReplicatedStorage", "Shared", "Layout")
local Guests = module("ServerScriptService", "Server", "Guests")

local function near(a: Vector3, b: Vector3, within: number): boolean
	return (a - b).Magnitude <= within
end
local function profile(firstVisit: boolean)
	return {
		visits = if firstVisit then 0 else 3,
		firstVisit = 0,
		nights = { count = 1, lastDay = -1 },
		settings = {},
		register = {},
		gilt = 0,
		best = {},
		flags = {},
		nightly = { day = -1, score = 0, grade = "" },
	}
end

---------------------------------------------------------------------------------------------------
-- 1. Studio: Roblox spawned the owner at the template's spawn before the house was ready
---------------------------------------------------------------------------------------------------
-- The template SpawnLocation is at the world's centre: inside the Foyer, behind the front doors,
-- with the Foyer's floor at y = 3 cutting through the character's legs.
local early = newCharacter(Vector3.new(0, 3.5, 0))
local owner = newPlayer("AJKR", 1, early)
check("the scene: the early character stands inside the Foyer, behind the front doors", Layout.zoneAt(early:GetPivot().Position) == "foyer" and early:GetPivot().Position.Z > Layout.Door.centre.Z)
run(Guests.start)
check("Roblox no longer spawns anyone by itself", PlayersService.CharacterAutoLoads == false)
check("the Baseplate template's floor and spawn are cleared away", workspace:FindFirstChild("Baseplate") == nil and workspace:FindFirstChild("SpawnLocation") == nil)
local spawnAt = Layout.Foyer.spawn.Position + Vector3.new(0, 1, 0)
check("the early character is moved at once to where guests arrive", near(early:GetPivot().Position, spawnAt, 0.1), early:GetPivot().Position)
check("standing on the Foyer's floor, not in it", early:GetPivot().Position.Y > Layout.FLOOR + 2)
check("with the house's walking speed", early.humanoid.WalkSpeed == module("ReplicatedStorage", "Shared", "Config").data.Movement.walkSpeed)
check("and no second character on top of it", owner.loads == 0)
-- Their profile loads: the welcome goes out, still one character.
profiles[owner] = profile(true)
loaded:Fire(owner, profiles[owner])
advance(5)
check("the welcome reaches the owner's screen", owner.inbox[1] ~= nil and owner.inbox[1].op == "welcome")
check("a guest new to the house (no tour yet, no rounds) is marked to be led to the Concierge", owner.inbox[1] ~= nil and owner.inbox[1].guide == true)
local Build = module("ReplicatedStorage", "Shared", "Build")
check("Build 87: a brand-new guest is marked a newcomer, and the Concierge will show them round by himself", profiles[owner].flags.newcomer == true and owner.inbox[1] ~= nil and owner.inbox[1].autoTour == true and Guests.autoTourDue(profiles[owner]))
do
	-- (Their welcome came; they left before reaching the Foyer: still due next time.)
	local again = profile(false)
	again.flags = { newcomer = true }
	check("...a newcomer who left before the Foyer still has it next time", Guests.autoTourDue(again))
	Guests.markOnboarded(again)
	check("...once it starts it's saved, and never starts by itself again (any server: it's in their record)", again.flags.onboarded == true and not Guests.autoTourDue(again) and not Guests.needsGuide(again))
	local returning = profile(false)
	check("...a guest from before Build 87 is never sent round by himself", not Guests.autoTourDue(returning))
	local toured = profile(false)
	toured.flags = { newcomer = true, toured = true }
	check("...nor a newcomer who has had the tour", not Guests.autoTourDue(toured))
end
check("a first visit has no news to be told (and this build's is marked seen)", owner.inbox[1] ~= nil and owner.inbox[1].news == false and profiles[owner].seenBuild == Build.number)
check("a guest who already has a character isn't given another", owner.loads == 0 and owner.Character == early)
-- Which of the house's games they've been into (the objective card suggests the next to try).
local tried = owner.inbox[1] and owner.inbox[1].tried
check("the welcome says which games a guest has tried: none, to someone new", type(tried) == "table" and tried.luxe == false and tried.basement == false and tried.executive == false and tried.gala == false and tried.island == false)
check("...a game is tried once its first-time note is in the record", Guests.tried({ flags = { guide_basement = true }, attractions = {} }).basement == true)
check("...or, for a guest from before that note, once the record shows play in it", (function()
	local t = Guests.tried({ flags = {}, attractions = { luxe = { hauls = 3 }, gala = { day = 1, gilt = 0, minutes = 0 }, island = { flights = 2 } } })
	return t.luxe == true and t.gala == false and t.island == true and t.executive == false
end)())

---------------------------------------------------------------------------------------------------
-- 2. A guest joining normally: one character, placed, even if the profile is slow
---------------------------------------------------------------------------------------------------
local ben = newPlayer("Ben", 2, nil)
PlayersService.PlayerAdded:Fire(ben)
advance(0.9)
check("no character before the profile or the fallback", ben.Character == nil)
advance(0.5)
check("a slow profile still gets a character after a second", ben.Character ~= nil and ben.loads == 1)
check("placed where guests arrive", ben.Character ~= nil and near(ben.Character:GetPivot().Position, spawnAt, 0.1))
profiles[ben] = profile(false)
loaded:Fire(ben, profiles[ben])
advance(1)
check("the profile arriving later doesn't spawn a second one", ben.loads == 1)
local function lastWelcome(p)
	for i = #p.inbox, 1, -1 do
		if p.inbox[i].op == "welcome" then
			return p.inbox[i]
		end
	end
	return nil
end
check("a returning guest who hasn't seen this build's news is told it (Welcome back)", lastWelcome(ben) ~= nil and lastWelcome(ben).news == true and profiles[ben].seenBuild == Build.number)
loaded:Fire(ben, profiles[ben])
advance(1)
check("...once: the next visit, no news", lastWelcome(ben) ~= nil and lastWelcome(ben).news == false)
do
	-- (Build 87) A guest from before who never had the tour is shown the way one evening, then
	-- comes in like anyone else: no arrow, no Start here, no offer, every visit after.
	local old = newPlayer("Olga", 7, nil)
	PlayersService.PlayerAdded:Fire(old)
	profiles[old] = profile(false)
	loaded:Fire(old, profiles[old])
	advance(1.5)
	local first = lastWelcome(old)
	check("Build 87: a returning guest still new to the house is shown the way once (guide, not sent round)", first ~= nil and first.guide == true and first.autoTour == false and profiles[old].flags.onboarded == true)
	loaded:Fire(old, profiles[old])
	advance(1.5)
	local second = lastWelcome(old)
	check("...and the next visit, nothing again (the repeated welcome-popup fix)", second ~= nil and second ~= first and second.guide == false and second.autoTour == false)
end

-- (Build 95) An invite to Lights Out, or a Soiree's notification ("ballroom"): the old Ballroom
-- room isn't built (Build 94), so its Gallery is empty air. The guest is shown to the Grand
-- Ballroom's doors in the Club hall instead, where Take me there leads.
do
	local Config = module("ReplicatedStorage", "Shared", "Config")
	local Travel = module("ServerScriptService", "Server", "Travel")
	local quickSit = funcs.QuickSit and funcs.QuickSit.OnServerInvoke
	check("Build 95: the server answers QuickSit", type(quickSit) == "function")
	if type(quickSit) == "function" then
		advance(2)
		local said = quickSit(ben, "ballroom")
		local at = ben.Character and ben.Character:GetPivot().Position
		local doors = Travel.places().ballroom
		local gallery = Layout.Ballroom.galleryArrival
		check("Build 95: with the old Ballroom room not built, an invite to Lights Out lands at the Grand Ballroom's doors", Config.data.Ballroom.room == false and said == true and at ~= nil and doors ~= nil and near(at, doors.at.Position + Vector3.new(0, 1, 0), 0.5), at)
		check("...in the Club hall, never in the old Gallery's empty air", at ~= nil and Layout.zoneAt(at) == "club" and (at - gallery).Magnitude > 20, at and Layout.zoneAt(at))
	end
end

-- Both asking at the same moment: still one.
local cy = newPlayer("Cy", 3, nil)
PlayersService.PlayerAdded:Fire(cy)
advance(3.95)
profiles[cy] = profile(true)
loaded:Fire(cy, profiles[cy])
advance(1)
check("the profile and the fallback at the same moment: one character", cy.loads == 1, cy.loads)
check("a first-ever visit arrives in the lit Foyer", cy.Character ~= nil and Layout.zoneAt(cy.Character:GetPivot().Position) == "foyer")

---------------------------------------------------------------------------------------------------
-- 3. A fall or a reset: the character comes back once
---------------------------------------------------------------------------------------------------
local before = ben.loads
local body = ben.Character
body.humanoid.Died:Fire()
advance(2.9)
check("a moment's pause after a fall", ben.loads == before)
advance(0.5)
check("then one new character", ben.loads == before + 1 and ben.Character ~= body)
advance(5)
check("and only one", ben.loads == before + 1)

---------------------------------------------------------------------------------------------------
-- 4. The server boots guests first; Studio never spawns anyone by itself
---------------------------------------------------------------------------------------------------
local main = fs.readFile("src/server/Main.server.luau")
local autoAt = string.find(main, "Players.CharacterAutoLoads = false", 1, true)
local buildAt = string.find(main, "World.run(", 1, true)
local liveAt = string.find(main, "LiveConfig.begin", 1, true)
local guestsAt = string.find(main, 'boot("Guests", Guests.start)', 1, true)
check("the server stops Roblox's own spawning before anything else", autoAt ~= nil and autoAt < (liveAt or 0) and autoAt < (buildAt or 0))
check("guests start right after the house is built", guestsAt ~= nil and buildAt ~= nil and guestsAt > buildAt)
local firstOtherBoot = math.huge
for name in string.gmatch(main, 'boot%("([^"]+)"') do
	if name ~= "Live Configs" and name ~= "The house" and name ~= "Guests" then
		firstOtherBoot = math.min(firstOtherBoot, string.find(main, 'boot("' .. name .. '"', 1, true))
	end
end
check("...and before every other part of the house", guestsAt ~= nil and guestsAt < firstOtherBoot)
check("guests don't wait for the flicker fix (it finishes after they spawn)", string.find(main, "World.run({ polishLater = true })", 1, true) ~= nil)
local hookAt = string.find(main, "LogService.MessageOut:Connect", 1, true)
check("server problems reach the owner's screen from the very start (before the build)", hookAt ~= nil and buildAt ~= nil and hookAt < buildAt)
local project = serde.decode("json", fs.readFile("default.project.json"))
check("Rojo tells Studio not to spawn anyone by itself", project.tree.Players and project.tree.Players["$properties"] and project.tree.Players["$properties"].CharacterAutoLoads == false)

---------------------------------------------------------------------------------------------------
-- 5. (Build 149) The heist funnel: eleven steps, decided on the server, each logged once per
-- guest ever (kept in their saved data), in order, and only for guests new to the house
---------------------------------------------------------------------------------------------------
do
	local logged = {}
	local fakeAnalytics = {
		LogOnboardingFunnelStepEvent = function(_, player, step, name)
			table.insert(logged, { player = player, step = step, name = name })
		end,
		LogEconomyEvent = function() end,
		LogCustomEvent = function() end,
	}
	local fakePlayers = { PlayerRemoving = { Connect = function() end } }
	local env = {
		game = {
			GetService = function(_, name)
				if name == "AnalyticsService" then
					return fakeAnalytics
				elseif name == "Players" then
					return fakePlayers
				end
				return { Shared = {} }
			end,
		},
		script = { Parent = {} },
		require = function()
			return { data = { Analytics = { enabled = true } } }
		end,
		Enum = Enum,
	}
	local function load()
		return luau.load(fs.readFile("src/server/Analytics.luau"), { debugName = "Analytics", environment = env, injectGlobals = true })()
	end
	local A = load()
	local names = A.Onboarding
	local want = { "Player joined", "Play Now pressed", "Spawned in the lobby", "Greeted by the Concierge", "First heist marker reached", "First heist entered", "First treasure lifted", "First heist completed", "First reward claimed", "Second heist started", "Collection or Suite opened" }
	local same = #names == #want
	for i, n in want do
		if names[i] ~= n then
			same = false
		end
	end
	check("Build 149: the heist funnel's eleven steps, by the names the Creator Hub shows (a new record version)", same and A.FUNNEL_VERSION == 3, table.concat(names, " | "))
	local saved = {}
	A.data = function(p)
		return saved[p]
	end
	A.isNew = function()
		return true
	end
	local newcomer, veteran = { Name = "New" }, { Name = "Old" }
	local function steps(p)
		local out = {}
		for _, l in logged do
			if l.player == p then
				table.insert(out, l.step)
			end
		end
		return out
	end
	-- Something happens before the guest's data is in: kept, not lost, not logged yet.
	A.reach(newcomer, 4)
	check("a step before the guest's data is in: kept, nothing logged yet", #steps(newcomer) == 0)
	saved[newcomer] = {}
	saved[veteran] = {}
	A.begin(newcomer, true)
	A.begin(veteran, false)
	check("a first visit enters the funnel: 'Player joined'", table.concat(steps(newcomer), ",") == "1" and logged[1].name == "Player joined")
	check("...a returning guest never does (nothing is made up for them)", #steps(veteran) == 0 and saved[veteran].funnel.skip == true)
	A.client(newcomer, 1)
	check("the intro shown is timed, never a funnel step", #steps(newcomer) == 1 and A.stamp(newcomer, "Intro shown") ~= nil)
	A.client(newcomer, 2)
	A.client(newcomer, 3)
	check("PLAY NOW, then spawned in the lobby (the screen says so), then the greeting kept from before", table.concat(steps(newcomer), ",") == "1,2,3,4")
	A.source(newcomer, "Gilt", 200, 200, "Brainrot jar")
	A.sink(newcomer, "Gilt", 500, 0, "luxe_bag")
	check("Gilt earned or spent is no longer a step (the heist is)", #steps(newcomer) == 4)
	-- Out of order: into the heist before the marker was seen (Take me there is quick).
	A.reach(newcomer, 6)
	check("a step reached early waits for the ones before it", #steps(newcomer) == 4 and saved[newcomer].funnel.reached["6"] == true)
	A.reach(newcomer, 5)
	check("...the marker reached, then the heist entered, in turn", table.concat(steps(newcomer), ",") == "1,2,3,4,5,6")
	A.reach(newcomer, 7)
	A.reach(newcomer, 8)
	A.client(newcomer, 4)
	A.reach(newcomer, 10)
	A.client(newcomer, 5)
	check("...a treasure, the heist completed, the reward claimed (the screen), a second heist, the Collection opened (the screen)", table.concat(steps(newcomer), ",") == "1,2,3,4,5,6,7,8,9,10,11")
	for k = 1, 11 do
		A.reach(newcomer, k)
	end
	A.reach(newcomer, 12)
	A.reach(newcomer, 0.5)
	check("...each once; a step that isn't one is ignored", #steps(newcomer) == 11)
	A.reach(veteran, 7)
	A.client(veteran, 2)
	check("a guest outside the funnel logs nothing", #steps(veteran) == 0)
	-- Another server (a fresh copy of the module, the same saved data): never again.
	local before = #logged
	local B = load()
	B.data = function(p)
		return saved[p]
	end
	B.isNew = A.isNew
	B.begin(newcomer, false)
	for k = 1, 11 do
		B.reach(newcomer, k)
	end
	check("in another server, another day: nothing logged twice (it's in the guest's saved data)", #logged == before)
	-- A guest new to the house who joined mid-way (their data says first visit but old): the server
	-- decides newness, not the screen.
	local late = { Name = "Late" }
	saved[late] = {}
	B.isNew = function()
		return false
	end
	B.begin(late, true)
	check("...and a 'first visit' the house doesn't count as new stays out", saved[late].funnel.skip == true and #logged == before)
	-- A guest from the old gift-first funnel (version 2) is never folded into the new one.
	local old = { Name = "Older" }
	saved[old] = { funnel = { v = 2, logged = 5, reached = { ["1"] = true, ["2"] = true, ["3"] = true, ["4"] = true, ["5"] = true } } }
	B.begin(old, false)
	B.reach(old, 7)
	check("...a guest from the old gift-first funnel stays out of the heist funnel (nothing mixed)", saved[old].funnel.v == 3 and saved[old].funnel.skip == true and #logged == before)
	-- A damaged record is mended, not trusted.
	local odd = { Name = "Odd" }
	saved[odd] = { funnel = { v = 3, logged = "lots", reached = "junk" } }
	B.reach(odd, 1)
	check("...a damaged record mended, never a crash", type(saved[odd].funnel.reached) == "table" and saved[odd].funnel.logged == 1)
	-- Where each step is decided.
	local function has(path, text)
		return string.find(fs.readFile(path), text, 1, true) ~= nil
	end
	check("...joined in Guests, the marker by the Lounge's zone, the greeting through Main, the heist entered in Attractions, the lifts and hauls in Steal a Luxe, the screen's own moments", has("src/server/Guests.luau", "Analytics.begin(player") and has("src/server/Guests.luau", "Analytics.reach(player, 5)") and has("src/server/Guests.luau", "Analytics.client(player, step)") and has("src/server/Main.server.luau", "Analytics.reach(player, 4)") and has("src/server/Attractions/init.luau", "Analytics.reach(player, 6)") and has("src/server/Attractions/Luxe.luau", "funnel(player, 7)") and has("src/server/Attractions/Luxe.luau", "funnel(player, 8)") and has("src/server/Attractions/Luxe.luau", "funnel(player, 10)") and has("src/client/Main.client.luau", "State.funnel, 4") and has("src/client/UI/CuriosPanel.luau", "funnel(5)"))
	check("...and the gift-first funnel's calls are gone", not has("src/server/Curios.luau", "Analytics.reach(") and not has("src/server/Brainrots.luau", "Analytics.reach(") and not has("src/server/Main.server.luau", "Analytics.reach(player, 7)") and not has("src/server/WelcomeGift.luau", "Analytics.step("))
end

---------------------------------------------------------------------------------------------------
-- 6. (Build 145) A new guest's first Gilt, timed: how long from joining and from control, where it
-- came from; and for a first visit that ends before it, how long they stayed and how far they got
---------------------------------------------------------------------------------------------------
do
	local custom = {}
	local clock = 1000
	local removing
	local fakeAnalytics = {
		LogOnboardingFunnelStepEvent = function() end,
		LogEconomyEvent = function() end,
		LogCustomEvent = function(_, player, name, value, fields)
			table.insert(custom, { player = player, name = name, value = value, fields = fields })
		end,
	}
	local fakePlayers = {
		PlayerRemoving = {
			Connect = function(_, fn)
				removing = fn
			end,
		},
	}
	local env = {
		game = {
			GetService = function(_, name)
				if name == "AnalyticsService" then
					return fakeAnalytics
				elseif name == "Players" then
					return fakePlayers
				end
				return { Shared = {} }
			end,
		},
		script = { Parent = {} },
		require = function()
			return { data = { Analytics = { enabled = true } } }
		end,
		Enum = Enum,
		os = {
			clock = function()
				return clock
			end,
			time = os.time,
		},
	}
	local A = luau.load(fs.readFile("src/server/Analytics.luau"), { debugName = "Analytics", environment = env, injectGlobals = true })()
	A.start()
	local saved = {}
	A.data = function(p)
		return saved[p]
	end
	local function events(p, name)
		local out = {}
		for _, e in custom do
			if e.player == p and e.name == name then
				table.insert(out, e)
			end
		end
		return out
	end
	local function field(e)
		for _, v in (e and e.fields or {}) do
			return v
		end
		return nil
	end
	local ana, bo, cy, dee = { Name = "Ana" }, { Name = "Bo" }, { Name = "Cy" }, { Name = "Dee" }
	for _, p in { ana, bo, cy, dee } do
		saved[p] = {}
	end
	-- Ana: joins, the screen hands over control 20 s later, her first Gilt (the jar) 34 s after that.
	A.begin(ana, true)
	check("Build 145: a first visit is waiting for its first Gilt", A.waitingForGilt(ana) == true)
	clock += 20
	A.client(ana, 3)
	clock += 34
	A.source(ana, "Gilt", 60, 60, "Brainrots")
	local first = events(ana, A.FirstGiltSeconds)
	local fromControl = events(ana, A.ControlToGiltSeconds)
	check("...the first Gilt: 'Seconds to first Gilt' from joining, with where it came from", #first == 1 and first[1].value == 54 and field(first[1]) == "Brainrots", first[1] and first[1].value, field(first[1]))
	check("...and 'Seconds from control to first Gilt' (the house's part, the screen's own time left out)", #fromControl == 1 and fromControl[1].value == 34 and field(fromControl[1]) == "Brainrots", fromControl[1] and fromControl[1].value)
	clock += 10
	A.source(ana, "Gilt", 500, 560, "Steal a Luxe")
	removing(ana)
	check("...once: the next Gilt isn't timed, and leaving afterwards logs nothing more", #events(ana, A.FirstGiltSeconds) == 1 and #events(ana, A.ControlToGiltSeconds) == 1 and #events(ana, A.LeftBeforeGilt) == 0 and A.waitingForGilt(ana) == nil)
	-- Bo: joins, gets control, chooses the gift (step 3), leaves 95 s in without any Gilt.
	A.begin(bo, true)
	clock += 15
	A.client(bo, 2)
	A.client(bo, 3)
	clock += 80
	removing(bo)
	local left = events(bo, A.LeftBeforeGilt)
	check("a first visit that ends before its first Gilt: 'Left before first Gilt', how long they stayed, the furthest step", #left == 1 and left[1].value == 95 and field(left[1]) == "3 Spawned in the lobby" and #events(bo, A.FirstGiltSeconds) == 0, left[1] and left[1].value, field(left[1]))
	-- Cy: a returning guest (outside the funnel) is never timed.
	saved[cy].funnel = { v = 3, skip = true }
	A.begin(cy, false)
	A.source(cy, "Gilt", 60, 60, "Brainrots")
	removing(cy)
	check("a returning guest is never timed (no first-Gilt events, nothing on leaving)", #events(cy, A.FirstGiltSeconds) == 0 and #events(cy, A.LeftBeforeGilt) == 0 and A.waitingForGilt(cy) == nil)
	-- Eve: in the funnel from her first visit (no Gilt then), back for a second: not timed again.
	local eve = { Name = "Eve" }
	saved[eve] = { funnel = { v = 3, logged = 3, reached = { ["1"] = true, ["2"] = true, ["3"] = true } } }
	A.begin(eve, false)
	clock += 30
	A.source(eve, "Gilt", 60, 60, "Brainrots")
	A.begin(eve, false)
	removing(eve)
	check("...nor a second visit still in the funnel: only the first visit is timed", #events(eve, A.FirstGiltSeconds) == 0 and #events(eve, A.LeftBeforeGilt) == 0 and saved[eve].funnel.logged == 3)
	-- Dee: never got past the screen (no control); her first Gilt, from the house's safety net.
	A.begin(dee, true)
	clock += 50
	A.source(dee, "Gilt", 60, 60, "Brainrots (first Gilt)")
	check("...a first Gilt with no control yet: timed from joining only, its source named", #events(dee, A.FirstGiltSeconds) == 1 and field(events(dee, A.FirstGiltSeconds)[1]) == "Brainrots (first Gilt)" and #events(dee, A.ControlToGiltSeconds) == 0)
	check("...the three events by the names the Creator Hub shows", A.FirstGiltSeconds == "Seconds to first Gilt" and A.ControlToGiltSeconds == "Seconds from control to first Gilt" and A.LeftBeforeGilt == "Left before first Gilt")
end

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then
	process.exit(1)
end
