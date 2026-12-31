-- Loads the game's own scripts under Lune: a real tree of Instances built from the files, with
-- stand-ins for what only a running Roblox has (signals, physics, the clock).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Instance = roblox.Instance

local Load = { cache = {}, Instance = Instance, Vector3 = roblox.Vector3, roblox = roblox }

-- Signals: any event read off an instance is one of these.
-- (Lune hands out a new handle for the same instance each time, so they're told apart by a mark.)
local signals, marks = {}, 0
local function mark(inst)
	local id = inst:GetAttribute("TestMark")
	if not id then
		marks += 1
		id = marks
		inst:SetAttribute("TestMark", id)
	end
	return id
end
local waiting, busy = {}, false
-- Nothing here takes any time, unless a test sets Load.waits: then task.wait really waits (until Load.catchUp
-- finds it due), and whatever happens meanwhile happens in between, as it can on Roblox.
Load.waits = false
local threads = setmetatable({}, { __mode = "k" })
local function thread(fn)
	local co = coroutine.create(fn)
	threads[co] = true
	return function(...)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			error(err, 0)
		end
	end
end
function Load.signal()
	local s = { list = {} }
	function s.Connect(_, fn)
		-- (`server`: whose it is. When somebody leaves, what their screen was listening to goes with them: Load.cut.)
		local c = { live = true, server = Load.server }
		c.fn = fn
		function c.Disconnect()
			if c.live then
				c.live = false
				local at = table.find(s.list, c)
				if at then
					table.remove(s.list, at)
				end
			end
		end
		table.insert(s.list, c)
		return c
	end
	-- (As a new Roblox place does it: what's set off while something else is being dealt with waits its turn.)
	function s.Fire(_, ...)
		local args = table.pack(...)
		for _, c in table.clone(s.list) do
			table.insert(waiting, { c = c, args = args })
		end
		if busy then
			return
		end
		busy = true
		while #waiting > 0 do
			local w = table.remove(waiting, 1)
			if w.c.live then
				local side = Load.server
				Load.server = w.c.server
				local ok, err = pcall(if Load.waits then thread(w.c.fn) else w.c.fn, table.unpack(w.args, 1, w.args.n))
				Load.server = side
				if not ok and Load.oops then
					Load.oops(err, w.c.server) -- (tests/chaos.luau: as on Roblox, the rest still hear of it)
				elseif not ok then
					busy = false
					table.clear(waiting)
					error(err, 0)
				end
			end
		end
		busy = false
	end
	return s
end
local function signalOf(inst, name)
	local id = mark(inst)
	local mine = signals[id]
	if not mine then
		mine = { inst = inst, all = {} }
		signals[id] = mine
	end
	mine.all[name] = mine.all[name] or Load.signal()
	return mine.all[name]
end
Load.signalOf, Load.mark = signalOf, mark
for class, names in
	{
		Instance = { "DescendantAdded" },
		Humanoid = { "Died" },
		Player = { "CharacterAdded", "CharacterRemoving" },
		Sound = { "Ended", "Loaded" },
		RemoteEvent = { "OnServerEvent", "OnClientEvent" },
		TextBox = { "FocusLost", "Focused" },
		TextButton = { "InputBegan", "InputEnded", "InputChanged", "Activated", "MouseEnter", "MouseLeave" },
	}
do
	for _, name in names do
		roblox.implementProperty(class, name, function(inst)
			return signalOf(inst, name)
		end)
	end
end

-- Methods a running Roblox has.
Load.sent = {}
roblox.implementMethod("Instance", "WaitForChild", function(inst, name, longest)
	return inst:FindFirstChild(name) or if longest then nil else error("no " .. name .. " in " .. inst.Name)
end)
-- What Roblox really does with a table on its way through a RemoteEvent, or into a save: a copy
-- arrives, and anything it can't carry (names and numbers mixed, gaps in a list, functions; and in a
-- save, anything but words, numbers and yes or no) is lost there. Here it's an error.
local function carry(v, saved, where)
	local kind = type(v)
	if kind ~= "table" then
		if kind == "function" or kind == "thread" then
			error(where .. ": a " .. kind .. " can't be sent")
		elseif saved and kind ~= "string" and kind ~= "number" and kind ~= "boolean" and kind ~= "nil" then
			error(where .. ": a " .. typeof(v) .. " can't be saved")
		elseif kind == "number" and (v ~= v or (saved and math.abs(v) == math.huge)) then
			error(where .. ": not a real number")
		end
		return v
	end
	local out, names, most, count = {}, false, 0, 0
	for k, x in v do
		if type(k) == "string" then
			names = true
		elseif type(k) == "number" and k >= 1 and k % 1 == 0 then
			most, count = math.max(most, k), count + 1
		else
			error(where .. ": a " .. typeof(k) .. " can't be a name in what's sent")
		end
		out[k] = carry(x, saved, where .. "." .. tostring(k))
	end
	if names and count > 0 then
		error(where .. ": names and numbers mixed")
	elseif most ~= count then
		error(where .. ": a list with gaps")
	end
	return out
end
Load.carry = carry
local function wire(name, ...)
	local out = table.pack(...)
	for k = 1, out.n do
		out[k] = carry(out[k], false, name)
	end
	return table.unpack(out, 1, out.n)
end
-- What's sent takes this long to get there, each way (0: none; set it for a poor connection).
Load.lag = 0
-- (tests/chaos.luau has a worse one of its own.)
function Load.travel(fn, ...)
	if Load.lag > 0 then
		table.insert(Load.later, { at = Load.clock + Load.lag, fn = fn, args = { ... }, server = Load.server })
	else
		fn(...)
	end
end
-- (What somebody's legs are up to: Load.legs says, if a test wants them jumping.)
roblox.implementMethod("Humanoid", "GetState", function()
	return Load.legs or roblox.Enum.HumanoidStateType.Running
end)
roblox.implementMethod("RemoteEvent", "FireAllClients", function(inst, ...)
	table.insert(Load.sent, { to = "all", name = inst.Name, args = { wire(inst.Name, ...) } })
	if Load.hear then -- (set by tests/play.luau: a client listening)
		Load.travel(Load.hear, "all", inst, wire(inst.Name, ...))
	end
end)
roblox.implementMethod("RemoteEvent", "FireClient", function(inst, player, ...)
	table.insert(Load.sent, { to = player, name = inst.Name, args = { wire(inst.Name, ...) } })
	if Load.hear then
		Load.travel(Load.hear, player, inst, wire(inst.Name, ...))
	end
end)
roblox.implementMethod("RemoteEvent", "FireServer", function(inst, ...)
	Load.travel(function(...)
		Load.signalOf(inst, "OnServerEvent"):Fire(Load.me, ...) -- (Load.me: whose client this is)
	end, wire(inst.Name, ...))
end)
-- A song plays on by itself from wherever it's put.
local tape = {}
roblox.implementProperty("Sound", "PlayedTo", function(s)
	local t = tape[mark(s)]
	return if t then t.at + (if t.still then 0 else Load.clock - t.since) else 0
end, function(s, at)
	local t = tape[mark(s)]
	tape[mark(s)] = { at = at, since = Load.clock, still = t and t.still }
end)
roblox.implementProperty("Sound", "PlaysFor", function()
	return 300
end)
roblox.implementProperty("Sound", "HasLoaded", function(s)
	return tape[mark(s)] ~= nil and not Load.deaf
end)
roblox.implementMethod("Sound", "Stop", function(s)
	tape[mark(s)] = nil
end)
roblox.implementMethod("Sound", "Pause", function(s)
	local t = tape[mark(s)]
	if t and not t.still then
		tape[mark(s)] = { at = t.at + (Load.clock - t.since), since = Load.clock, still = true }
	end
end)
roblox.implementMethod("Sound", "Resume", function(s)
	local t = tape[mark(s)]
	if t and t.still then
		tape[mark(s)] = { at = t.at, since = Load.clock }
	end
end)
-- What was heard, and how many sparks flew.
Load.played, Load.emitted = {}, 0
roblox.implementMethod("Sound", "Play", function(s)
	assert(string.match(s.SoundId, "^rbxassetid://%d+$"), "a sound with no recording: " .. s.Name)
	Load.played[s.Name] = (Load.played[s.Name] or 0) + 1
	if s.Name == "Music" then
		tape[mark(s)] = { at = 0, since = Load.clock }
		if not Load.deaf then -- (set by tests/music.luau: a song that never comes)
			Load.signalOf(s, "Loaded"):Fire()
		end
	end
	if Load.onPlay then
		Load.onPlay(s)
	end
end)
roblox.implementMethod("ParticleEmitter", "Emit", function(_, n)
	Load.emitted += n
end)
-- (Attribute changes are looked for when asked: Load.attributes().)
local watched = {}
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function(inst, name)
	local s = signalOf(inst, "attribute " .. name)
	for _, w in watched do
		if w.signal == s then
			return s -- (somebody is watching it already)
		end
	end
	table.insert(watched, { inst = inst, name = name, was = inst:GetAttribute(name), signal = s })
	return s
end)
-- (What was typed is noticed the same way: Load.signalOf(box, "property Text"):Fire().)
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(inst, name)
	return signalOf(inst, "property " .. name)
end)
function Load.attributes()
	for k = #watched, 1, -1 do
		local w = watched[k]
		local here, now = pcall(w.inst.GetAttribute, w.inst, w.name)
		if not here then
			table.remove(watched, k) -- (it's been destroyed)
		elseif now ~= w.was then
			w.was = now
			w.signal:Fire()
		end
	end
end
-- Where a point in the world is on the screen, and whether it's in front of the camera at all.
roblox.implementMethod("Camera", "WorldToScreenPoint", function(c, at)
	local p, size = c.CFrame:PointToObjectSpace(at), c.ViewportSize
	local tall = math.tan(math.rad(c.FieldOfView / 2)) * math.max(0.01, -p.Z)
	local x, y = (p.X / (tall * size.X / size.Y) + 1) / 2 * size.X, (1 - p.Y / tall) / 2 * size.Y
	return roblox.Vector3.new(x, y, -p.Z), p.Z < 0 and x >= 0 and y >= 0 and x <= size.X and y <= size.Y
end)

roblox.implementMethod("BasePart", "SetNetworkOwner", function() end)
Load.walks = {}
roblox.implementMethod("Humanoid", "MoveTo", function(h, to)
	Load.walks[mark(h)] = to
end)
roblox.implementMethod("Model", "GetPivot", function(m)
	return m.PrimaryPart.CFrame
end)
roblox.implementMethod("Model", "PivotTo", function(m, cf)
	local from = m.PrimaryPart.CFrame
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = cf * (from:Inverse() * d.CFrame)
		end
	end
end)
local Random = {}
Random.__index = Random
function Random.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483646 + 1 }, Random)
end
function Random:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return if a then a + (b - a) * r else r
end
function Random:NextInteger(a, b)
	return math.min(b, a + math.floor(self:NextNumber() * (b - a + 1)))
end
Load.Random = Random

-- (Lune's lookAt faces away from its target; Roblox's faces it.)
Load.CFrame = setmetatable({
	lookAt = function(at, target, up)
		local look = (target - at).Unit
		local right = look:Cross(up or roblox.Vector3.new(0, 1, 0))
		right = if right.Magnitude < 1e-6 then roblox.Vector3.new(1, 0, 0) else right.Unit
		return roblox.CFrame.fromMatrix(at, right, right:Cross(look), -look)
	end,
}, { __index = roblox.CFrame })

-- The place, built from src the way Rojo builds it.
local dm = Instance.new("DataModel")
Load.dm = dm
local files = {}
local function grow(path, parent)
	for _, entry in fs.readDir(path) do
		local full = path .. "/" .. entry
		if fs.isDir(full) then
			local f = Instance.new("Folder")
			f.Name = entry
			f.Parent = parent
			grow(full, f)
		else
			local m = Instance.new("ModuleScript")
			m.Name = string.match(entry, "^[^%.]+")
			m.Parent = parent
			files[full] = m
		end
	end
end
local function top(name, service, at)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = at or dm:GetService(service)
	return f
end
grow("src/shared", top("Shared", "ReplicatedStorage"))
grow("src/server", top("Server", "ServerScriptService"))
grow("src/client", top("Client", "StarterPlayer"))
local pathOf = {}
for path, m in files do
	pathOf[m:GetFullName()] = path
end

Load.clock = 1000
-- (No time goes by in the middle of a frame, unless a test's timing them: tests/smooth.luau.)
Load.passing = function()
	return 0
end
Load.heartbeat = Load.signal()
Load.stepped = Load.signal()
Load.rendered = Load.signal()
Load.server = true
Load.players = {}
Load.later = {} -- what task.delay has put off; Load.catchUp runs what's due
function Load.catchUp()
	-- (In the order they fall due, and those due together in the order they were asked for.)
	local due, rest = {}, {}
	for k, job in Load.later do
		job.k = k
		table.insert(if Load.clock >= job.at then due else rest, job)
	end
	Load.later = rest
	table.sort(due, function(a, b)
		return a.at < b.at or (a.at == b.at and a.k < b.k)
	end)
	for _, job in due do
		if job.server ~= nil then
			Load.server = job.server
		end
		-- (Something put off till later may be about somebody who has gone by then. Roblox lets a part that's
		-- been destroyed be read and written all the same; this stand-in for it doesn't.)
		local ok, why = xpcall(job.fn, function(e)
			return if string.find(tostring(e), "has been destroyed", 1, true) then "gone" else tostring(e) .. "\n" .. debug.traceback()
		end, table.unpack(job.args))
		if not ok and why ~= "gone" then
			if not Load.oops then
				error(why, 0)
			end
			Load.oops(why, job.server)
		end
	end
end
-- Something's gone for good, and whatever was listening to it (Roblox lets go of all that with it).
function Load.forget(inst)
	signals[mark(inst)] = nil
	for k = #watched, 1, -1 do
		if watched[k].inst == inst then
			table.remove(watched, k)
		end
	end
end
-- What's being listened to, all told, on each side; and what's still to come. (What was about something that's
-- been destroyed has gone with it.)
function Load.listening(): (number, number)
	local n = { [true] = 0, [false] = 0 }
	local function add(s)
		for _, c in s.list do
			n[c.server == true] += 1
		end
	end
	for id, mine in signals do
		if not pcall(function()
			return mine.inst.Name
		end) then
			signals[id] = nil
		else
			for _, s in mine.all do
				add(s)
			end
		end
	end
	for _, s in { Load.heartbeat, Load.stepped, Load.rendered, Load.joined, Load.left } do
		add(s)
	end
	return n[true], n[false]
end
-- Somebody's gone, and their screen with them: whatever it was listening to, and still going to do. Their next
-- one starts from nothing.
function Load.cut()
	local function cut(s)
		for k = #s.list, 1, -1 do
			if not s.list[k].server then
				s.list[k].live = false
				table.remove(s.list, k)
			end
		end
	end
	for _, mine in signals do
		for _, s in mine.all do
			cut(s)
		end
	end
	for _, s in { Load.heartbeat, Load.stepped, Load.rendered, Load.joined, Load.left } do
		cut(s)
	end
	for _, service in Load.services do
		for _, s in service do
			if type(s) == "table" and s.list then
				cut(s)
			end
		end
	end
	for k = #Load.later, 1, -1 do
		if Load.later[k].server == false then
			table.remove(Load.later, k)
		end
	end
	for path in Load.cache do
		if string.sub(path, 1, 11) == "src/client/" then
			Load.cache[path] = nil
		end
	end
end
Load.joined, Load.left = Load.signal(), Load.signal()
Load.tweens = {}
Load.services = {
	-- (Roblox's own menu, shut.)
	GuiService = { MenuIsOpen = false },
	RunService = {
		IsStudio = function()
			return false
		end,
		IsServer = function()
			return Load.server
		end,
		Heartbeat = Load.heartbeat,
		Stepped = Load.stepped,
		RenderStepped = Load.rendered,
	},
	Players = {
		GetPlayers = function()
			return table.clone(Load.players)
		end,
		GetPlayerByUserId = function(_, id)
			for _, p in Load.players do
				if p.UserId == id then
					return p
				end
			end
			return nil
		end,
		PlayerAdded = Load.joined,
		PlayerRemoving = Load.left,
	},
	PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end },
	-- (Nothing's moved: only what was asked for is kept, for tests/music.luau.)
	TweenService = {
		Create = function(_, thing, info, goal)
			local t = { thing = thing, info = info, goal = goal, on = false }
			function t.Play()
				t.on = true
				Load.tweens[#Load.tweens + 1] = t
			end
			function t.Cancel()
				t.on = false
			end
			return t
		end,
	},
	Debris = {
		AddItem = function(_, item)
			item:Destroy()
		end,
	},
}
-- Keys that something has taken for itself, by its name.
Load.bound = {}
Load.services.ContextActionService = {
	BindActionAtPriority = function(_, name, act, _touch, _priority, ...)
		Load.bound[name] = { act = act, keys = { ... } }
	end,
	UnbindAction = function(_, name)
		Load.bound[name] = nil
	end,
}
-- What's been asked for ahead of time: pictures by their number, and `done(id, status)` to say how it went.
Load.preloads = {}
Load.services.ContentProvider = {
	PreloadAsync = function(_, list, done)
		for _, i in list do
			if i.ClassName == "ImageLabel" then
				Load.preloads[i.Image] = done
			elseif i.ClassName == "Sound" and done then
				Load.preloads[i.SoundId] = done
			end
		end
	end,
}
-- Roblox's text filter, and word passed between servers.
Load.filter = function(text)
	return text
end
-- (Taking a picture and sending it: `Load.captured` is what was asked for; `Load.capture` false, and it can't be done.)
Load.captured, Load.capture = {}, true
Load.services.CaptureService = {
	CaptureScreenshot = function(_, ready)
		table.insert(Load.captured, "shot")
		if Load.capture then
			ready("rbxtemp://1")
		else
			error("not here")
		end
	end,
	PromptShareCapture = function(_, content, launch)
		table.insert(Load.captured, "share " .. launch)
	end,
}
Load.services.TextService = {
	FilterStringAsync = function(_, text)
		local safe = Load.filter(text)
		return {
			GetNonChatStringForBroadcastAsync = function()
				return safe
			end,
		}
	end,
}
local topics = {}
Load.passed = {}
-- Purchases.
Load.prompts = {}
Load.services.MarketplaceService = {
	PromptProductPurchaseFinished = Load.signal(),
	PromptProductPurchase = function(_, player, product)
		table.insert(Load.prompts, { player = player, product = product })
	end,
	GetProductInfoAsync = function(_, product)
		return { PriceInRobux = if product == 555001 then 79 else 149 }
	end,
}
-- (Who may pay towards a surprise: some countries say nobody.)
Load.restricted = function(_player)
	return false
end
Load.services.PolicyService = {
	GetPolicyInfoForPlayerAsync = function(_, player)
		return { ArePaidRandomItemsRestricted = Load.restricted(player) }
	end,
}
Load.country = function()
	return "GB"
end
Load.services.LocalizationService = {
	GetCountryRegionForPlayerAsync = function(_, player)
		return Load.country(player)
	end,
}
Load.services.MessagingService = {
	PublishAsync = function(_, topic, message)
		table.insert(Load.passed, { topic = topic, message = message })
	end,
	SubscribeAsync = function(_, topic, fn)
		topics[topic] = fn
	end,
}
function Load.passOn(topic, message)
	topics[topic]({ Data = message })
end
roblox.implementMethod("Workspace", "BulkMoveTo", function(_, parts, to)
	for k, p in parts do
		p.CFrame = to[k]
	end
end)
-- (Load.roof: what a ray meets, whichever way it goes. Nothing, unless a test says.)
roblox.implementMethod("Workspace", "Raycast", function()
	return Load.roof
end)
roblox.implementMethod("Workspace", "GetServerTimeNow", function()
	return Load.clock + 5000
end)

local gameShim = {
	GetService = function(_, name)
		return Load.services[name] or dm:GetService(name)
	end,
}

-- A table keyed by instances. (Lune's handles for one instance aren't the same key twice, so the
-- tables that need it are swapped for one of these as a file is loaded.)
local KEYED = { Instance = true, Model = true, BasePart = true, Player = true, Part = true, TextButton = true, GuiObject = true }
local function keyed()
	local keys, values = {}, {}
	local current -- the one a loop is on: a destroyed instance can't be asked for its mark in Lune
	local function idOf(inst)
		local ok, id = pcall(mark, inst)
		return if ok then id else current
	end
	return setmetatable({}, {
		__index = function(_, inst)
			return values[idOf(inst)]
		end,
		__newindex = function(_, inst, v)
			local id = idOf(inst)
			keys[id], values[id] = if v == nil then nil else inst, v
		end,
		__iter = function()
			local list = {}
			for id, inst in keys do
				table.insert(list, { inst, values[id], id })
			end
			local i = 0
			return function()
				i += 1
				if list[i] then
					current = list[i][3]
					return list[i][1], list[i][2]
				end
				return nil
			end
		end,
	})
end
local function source(path)
	-- (What only a running Roblox knows about a song goes by another name here: see `tape`.)
	local text = string.gsub(fs.readFile(path), "%.(%a+)", { TimePosition = ".PlayedTo", TimeLength = ".PlaysFor", IsLoaded = ".HasLoaded" })
	return (string.gsub(text, "(local%s+%w+:%s*{%s*%[(%w+)%]:[^\n]-=%s*){}", function(before, class)
		return before .. (if KEYED[class] then "__keyed()" else "{}")
	end))
end

-- (A screen knows how much room it has, under the top bar.)
Load.view = roblox.Vector2.new(1280, 720)
local scripted = {
	new = function(class, ...)
		if Load.fakes and Load.fakes[class] then
			return Load.fakes[class]()
		end
		local made = Instance.new(class, ...)
		if class == "ScreenGui" then
			made.AbsoluteSize = roblox.Vector2.new(Load.view.X, Load.view.Y - 58)
		elseif class == "Motor6D" then
			made.Transform = roblox.CFrame.new()
		elseif class == "Part" then
			made.AssemblyLinearVelocity = roblox.Vector3.zero
		elseif class == "Humanoid" then
			made.MoveDirection = roblox.Vector3.zero
		end
		if Load.onNew then
			Load.onNew(made)
		end
		return made
	end,
}

Load.reading = 0 -- seconds spent turning scripts into something that runs, which Roblox has done before anybody joins
Load.scripted = scripted -- (tests/smooth.luau counts what's made)

local function run(m)
	local path = pathOf[m:GetFullName()]
	local env = {
		game = gameShim,
		script = m,
		__keyed = keyed,
		require = Load.module,
		Random = Random,
		Content = {
			fromUri = function(uri)
				return { Uri = uri }
			end,
		},
		CFrame = Load.CFrame,
		Instance = scripted,
		Enum = roblox.Enum,
		TweenInfo = {
			new = function(time, style, direction, times, back, wait)
				return { Time = time, EasingStyle = style, EasingDirection = direction, RepeatCount = times, Reverses = back, DelayTime = wait }
			end,
		},
		PhysicalProperties = roblox.PhysicalProperties,
		-- (Written out as the number it was made from.)
		DateTime = {
			fromUnixTimestamp = function(n)
				return {
					ToIsoDate = function()
						return n
					end,
				}
			end,
		},
		RaycastParams = { new = function()
			return {}
		end },
		debug = setmetatable({ profilebegin = function() end, profileend = function() end }, { __index = debug }),
		os = setmetatable({
			clock = function()
				return Load.clock + Load.passing()
			end,
		}, { __index = os }),
		task = {
			spawn = function(fn, ...)
				(if Load.waits then thread(fn) else coroutine.wrap(fn))(...)
			end,
			wait = function(seconds)
				local co = coroutine.running()
				if not Load.waits or not threads[co] then
					return 0
				end
				local from = Load.clock
				table.insert(Load.later, {
					server = Load.server,
					at = from + math.max(seconds or 0, 1 / 60),
					fn = function()
						local ok, err = coroutine.resume(co, Load.clock - from)
						if not ok then
							error(err, 0)
						end
					end,
					args = {},
				})
				return coroutine.yield()
			end,
			defer = function(fn, ...)
				fn(...)
			end,
			delay = function(seconds, fn, ...)
				table.insert(Load.later, { at = Load.clock + (seconds or 0), fn = fn, args = { ... }, server = Load.server })
			end,
			cancel = function() end,
		},
		print = function(...)
			table.insert(Load.printed, table.concat({ ... }, " "))
		end,
		warn = function(...)
			if Load.warned then
				Load.warned(table.concat({ ... }, " "))
			else
				warn(...)
			end
		end,
	}
	for _, name in { "Vector3", "Vector2", "UDim2", "UDim", "Color3", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "Font", "Rect" } do
		env[name] = roblox[name]
	end
	-- (Lune's own keep only the first of two: a card that goes from light to dark was drawn all light.)
	for name, Key in { ColorSequence = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequenceKeypoint } do
		env[name] = {
			new = function(a, b)
				return roblox[name].new(if b == nil then a else { Key.new(0, a), Key.new(1, b) })
			end,
		}
	end
	local from = os.clock()
	local fn = luau.load(source(path), { debugName = path, environment = env })
	Load.reading += os.clock() - from
	return fn()
end
Load.printed = {}

-- Saving: a pretend store that keeps what it's given (Load.saves, by key).
local function copy(v)
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end
Load.saves, Load.copy, Load.profiles = {}, copy, {}
Load.landing = true -- (whether what's saved really gets written down)
Load.cache["src/server/Vendor/ProfileStore.luau"] = {
	DataStoreState = "Access",
	New = function(_, template)
		local store
		store = {
			-- (Never written down: Load.saves hasn't got it.)
			Mock = {
				StartSessionAsync = function(_, key)
					local profile = store:StartSessionAsync(key)
					function profile.EndSession()
						profile.live = false
					end
					return profile
				end,
			},
			StartSessionAsync = function(_, key)
				local profile = { live = true, Data = copy(Load.saves[key] or template), OnSessionEnd = Load.signal() }
				Load.profiles[key] = profile
				function profile.IsActive()
					return profile.live
				end
				function profile.AddUserId() end
				function profile.Save()
					carry(profile.Data, true, "a save")
					if Load.landing then
						profile.LastSavedData = copy(profile.Data)
					end
				end
				function profile.Reconcile()
					for k, v in template do
						if profile.Data[k] == nil then
							profile.Data[k] = copy(v)
						end
					end
				end
				function profile.EndSession()
					carry(profile.Data, true, "a save")
					Load.saves[key], profile.live = copy(profile.Data), false
				end
				return profile
			end,
		}
		return store
	end,
}

-- A module, by its file (without the ending) or its ModuleScript.
function Load.module(target)
	local m = target
	if type(target) == "string" then
		m = files[target .. ".luau"] or files[target .. ".server.luau"] or files[target .. ".client.luau"] or error("no file " .. target)
	end
	local path = pathOf[m:GetFullName()] or error("not one of ours: " .. m:GetFullName())
	if Load.cache[path] == nil then
		local result = run(m)
		Load.cache[path] = if result == nil then true else result
	end
	return Load.cache[path]
end

-- Counting checks.
local passed, failed = 0, 0
-- Words as they're read: without what says which of them are in another colour (RichText).
function Load.plain(text)
	return (string.gsub(string.gsub(text, "<[^>]*>", ""), "&amp;", "&"))
end
function Load.check(name, ok, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL  " .. name .. (if detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	end
end
-- (An error caught by Shared/Steady so the game could carry on is still an error, unless a test made it
-- happen on purpose: Load.expected counts those.)
Load.expected = 0
function Load.done()
	local steady = Load.cache["src/shared/Steady.luau"]
	if steady then
		Load.check("nothing went wrong behind the scenes", steady.trouble == Load.expected, steady.trouble .. " errors, " .. Load.expected .. " expected")
	end
	print(string.format("%d passed, %d failed", passed, failed))
	if failed > 0 then
		require("@lune/process").exit(1)
	end
end

-- A pretend Roblox voice, so what's said can be listened to: `played` is every line that was heard.
function Load.speech()
	local log = { made = {}, played = {}, stopped = 0, answer = nil }
	Load.fakes = Load.fakes or {}
	Load.fakes.AudioDeviceOutput = function()
		return { Destroy = function() end }
	end
	Load.fakes.Wire = function()
		return { Destroy = function() end }
	end
	Load.fakes.AudioTextToSpeech = function()
		local v = { Volume = 0.5, TimePosition = 0 }
		function v:LoadAsync()
			if log.answer == "error" then
				error("too many")
			end
			return log.answer or roblox.Enum.AssetFetchStatus.Success
		end
		function v:Play()
			table.insert(log.played, self.Text)
		end
		function v:Pause()
			log.stopped += 1
		end
		function v:Destroy()
			self.gone = true
		end
		table.insert(log.made, v)
		return v
	end
	return log
end

return Load
