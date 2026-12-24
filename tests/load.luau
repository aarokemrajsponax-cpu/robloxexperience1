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
function Load.signal()
	local s = { list = {} }
	function s.Connect(_, fn)
		local c = { live = true }
		c.fn = fn
		function c.Disconnect()
			c.live = false
		end
		table.insert(s.list, c)
		return c
	end
	function s.Fire(_, ...)
		for _, c in table.clone(s.list) do
			if c.live then
				c.fn(...)
			end
		end
	end
	return s
end
local function signalOf(inst, name)
	local id = mark(inst)
	local mine = signals[id]
	if not mine then
		mine = {}
		signals[id] = mine
	end
	mine[name] = mine[name] or Load.signal()
	return mine[name]
end
Load.signalOf, Load.mark = signalOf, mark
for class, names in
	{
		Instance = { "DescendantAdded" },
		Humanoid = { "Died" },
		Player = { "CharacterAdded", "CharacterRemoving" },
		RemoteEvent = { "OnServerEvent", "OnClientEvent" },
		TextButton = { "InputBegan", "InputEnded" },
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
roblox.implementMethod("Instance", "WaitForChild", function(inst, name)
	return inst:FindFirstChild(name) or error("no " .. name .. " in " .. inst.Name)
end)
roblox.implementMethod("RemoteEvent", "FireAllClients", function(inst, ...)
	table.insert(Load.sent, { to = "all", name = inst.Name, args = { ... } })
end)
roblox.implementMethod("RemoteEvent", "FireClient", function(inst, player, ...)
	table.insert(Load.sent, { to = player, name = inst.Name, args = { ... } })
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
Load.heartbeat = Load.signal()
Load.stepped = Load.signal()
Load.rendered = Load.signal()
Load.server = true
Load.players = {}
Load.joined, Load.left = Load.signal(), Load.signal()
Load.services = {
	RunService = {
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
		PlayerAdded = Load.joined,
		PlayerRemoving = Load.left,
	},
	PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end },
	Debris = {
		AddItem = function(_, item)
			item:Destroy()
		end,
	},
}
roblox.implementMethod("Workspace", "GetServerTimeNow", function()
	return Load.clock + 5000
end)

local gameShim = {
	GetService = function(_, name)
		return Load.services[name] or dm:GetService(name)
	end,
}

local function run(m)
	local path = pathOf[m:GetFullName()]
	local env = {
		game = gameShim,
		script = m,
		require = Load.module,
		Random = Random,
		CFrame = Load.CFrame,
		Instance = Instance,
		Enum = roblox.Enum,
		os = setmetatable({
			clock = function()
				return Load.clock
			end,
		}, { __index = os }),
		task = {
			spawn = function(fn, ...)
				coroutine.wrap(fn)(...)
			end,
			wait = function()
				return 0
			end,
			defer = function(fn, ...)
				fn(...)
			end,
		},
		print = function(...)
			table.insert(Load.printed, table.concat({ ... }, " "))
		end,
	}
	for _, name in { "Vector3", "Vector2", "UDim2", "UDim", "Color3", "ColorSequence", "NumberSequence", "Font", "Rect" } do
		env[name] = roblox[name]
	end
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
Load.printed = {}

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
function Load.check(name, ok, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL  " .. name .. (if detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	end
end
function Load.done()
	print(string.format("%d passed, %d failed", passed, failed))
	if failed > 0 then
		require("@lune/process").exit(1)
	end
end

return Load
