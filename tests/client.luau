--!nocheck
-- Boots the whole client under Lune against the real built house: the intro, the title, Play,
-- the walk in, a Salon table (deal, lift, file with a gamepad, the round card, the next
-- round, banking), the Nightly card, the Library (a whole Tête-à-Tête on screen, parcels, the
-- result card), the panels (settings, the leaderboard, how to play) and the Concierge's
-- dialogue. Every Roblox call the client makes goes through real Lune instances or a small
-- stand-in, so a crash anywhere on these paths fails the test.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/client.luau

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local process = require("@lune/process")

-- "full" walks everything, with the optional title screen switched on. "live" and "studio" boot
-- the client exactly as a guest meets it in the live game, and as the owner meets it pressing
-- Play in Studio: their own character, Roblox's camera and controls, from the first second.
local MODE = process.args[1] or "full"

local Instance, Vector3, Vector2 = roblox.Instance, roblox.Vector3, roblox.Vector2
-- The device to play as, for snapshots on every screen size: `lune run tests/client.luau full
-- <folder> phone` (a touch screen of its size; the checks are written for the desktop, so expect
-- a few to read as failed there).
-- (A global, not a local: the test runs at Luau's limit of 200 locals in one function.)
DEVICE = (function()
	local devices = {
		desktop = { size = Vector2.new(1280, 720), touch = false },
		laptop = { size = Vector2.new(1366, 768), touch = false },
		["phone-small"] = { size = Vector2.new(667, 375), touch = true },
		phone = { size = Vector2.new(844, 390), touch = true },
		["phone-big"] = { size = Vector2.new(932, 430), touch = true },
		tablet = { size = Vector2.new(1180, 820), touch = true },
	}
	return devices[process.args[3] or "desktop"] or devices.desktop
end)()

-- Lune 0.10's CFrame.lookAt faces away from its target (see tests/smoke.luau).
local function lookAt(at, target, up)
	up = up or Vector3.new(0, 1, 0)
	local look = (target - at).Unit
	local right = look:Cross(up)
	if right.Magnitude < 1e-6 then
		right = look:Cross(Vector3.new(0, 0, 1))
	end
	right = right.Unit
	local up2 = right:Cross(look)
	return roblox.CFrame.fromMatrix(at, right, up2, -look)
end
local CFrame = setmetatable({ lookAt = lookAt }, { __index = roblox.CFrame })

-- (Lune seeds math.random afresh every run; a fixed seed makes every run the same. SEED=n tries
-- another. TRACE=1 names each check as it's made, TRACE=timers every timer too: where a run that
-- stops short got to.)
math.randomseed(tonumber(process.env.SEED) or 1)
local TRACE = process.env.TRACE

local passed, failed = 0, 0
local function check(name: string, ok: boolean, detail: any?)
	if TRACE then
		require("@lune/stdio").ewrite("check: " .. name .. "\n")
	end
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
local now = 100
local timers = {}
local errors = {}
-- Roblox lets code read a destroyed instance (its Parent is nil); Lune raises instead. Those
-- reads are counted, not failed.
local destroyedReads = 0
local function record(trace: string)
	if string.find(trace, "Instance has been destroyed", 1, true) then
		destroyedReads += 1
		return
	end
	table.insert(errors, trace)
	print("ERROR  " .. trace)
end
-- The timers are a heap, soonest first (equal times in the order they were set), so thousands of
-- them (a fireworks show's) cost little.
local timerCount = 0
local function sooner(a, b): boolean
	return a.at < b.at or (a.at == b.at and a.n < b.n)
end
local function schedule(at, fn, ...)
	timerCount += 1
	table.insert(timers, { at = at, n = timerCount, fn = fn, args = table.pack(...) })
	local i = #timers
	while i > 1 do
		local up = i // 2
		if sooner(timers[i], timers[up]) then
			timers[i], timers[up] = timers[up], timers[i]
			i = up
		else
			break
		end
	end
end
local function nextTimer()
	local first = timers[1]
	local last = table.remove(timers)
	if #timers > 0 then
		timers[1] = last
		local i = 1
		while true do
			local l, r = i * 2, i * 2 + 1
			local best = i
			if l <= #timers and sooner(timers[l], timers[best]) then
				best = l
			end
			if r <= #timers and sooner(timers[r], timers[best]) then
				best = r
			end
			if best == i then
				break
			end
			timers[i], timers[best] = timers[best], timers[i]
			i = best
		end
	end
	return first
end

local function run(fn, ...)
	local co = coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		record(debug.traceback(co, tostring(err)))
	end
	return co
end

local function resume(co, ...)
	if coroutine.status(co) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		record(debug.traceback(co, tostring(err)))
	end
end

local function signal()
	local s = { handlers = {}, waiting = {} }
	function s:Connect(fn)
		local entry = { fn = fn, live = true }
		table.insert(self.handlers, entry)
		return {
			Connected = true,
			Disconnect = function()
				entry.live = false
			end,
		}
	end
	function s:Once(fn)
		local c
		c = self:Connect(function(...)
			c.Disconnect()
			fn(...)
		end)
		return c
	end
	function s:Wait()
		table.insert(self.waiting, coroutine.running())
		return coroutine.yield()
	end
	function s:Fire(...)
		for _, h in table.clone(self.handlers) do
			if h.live then
				run(h.fn, ...)
			end
		end
		local waiting = self.waiting
		self.waiting = {}
		for _, co in waiting do
			resume(co, ...)
		end
	end
	return s
end

local heartbeat = signal()
local renderStepped = signal()

local function step(dt: number)
	local target = now + dt
	while true do
		local t = timers[1]
		if not t or t.at > target then
			break
		end
		nextTimer()
		now = math.max(now, t.at)
		if TRACE == "timers" then
			local okInfo, src, line = pcall(function()
				if type(t.fn) == "thread" then
					return debug.info(t.fn, 1, "sl")
				end
				return debug.info(t.fn, "sl")
			end)
			require("@lune/stdio").ewrite(string.format("timer %.2f %s:%s\n", now, tostring(okInfo and src), tostring(okInfo and line)))
		end
		if type(t.fn) == "thread" then
			resume(t.fn, table.unpack(t.args, 1, t.args.n))
		else
			run(t.fn, table.unpack(t.args, 1, t.args.n))
		end
	end
	now = target
	renderStepped:Fire(dt)
	heartbeat:Fire(dt)
end

local function advance(seconds: number)
	local left = seconds
	while left > 1e-9 do
		local dt = math.min(1 / 20, left)
		step(dt)
		left -= dt
	end
end

local taskShim = {
	spawn = function(fn, ...)
		if type(fn) == "thread" then
			resume(fn, ...)
			return fn
		end
		return run(fn, ...)
	end,
	delay = function(t, fn, ...)
		schedule(now + (t or 0), fn, ...)
	end,
	defer = function(fn, ...)
		schedule(now, fn, ...)
	end,
	wait = function(t)
		local co = coroutine.running()
		schedule(now + (t or 1 / 60), co)
		coroutine.yield()
		return t or 1 / 60
	end,
	cancel = function() end,
}

---------------------------------------------------------------------------------------------------
-- What Lune's instances don't do: events, a few methods, per-instance signals
---------------------------------------------------------------------------------------------------
local nextSid = 0
local instanceSignals = {}
local preloads = {} -- each ContentProvider:PreloadAsync the game asks for
local otherPlayers = {} -- other guests in the server (Players:GetPlayers), when a check wants some
local function sid(inst)
	local id = inst:GetAttribute("TestSid")
	if not id then
		nextSid += 1
		id = nextSid
		inst:SetAttribute("TestSid", id)
	end
	return id
end
local function signalOf(inst, name)
	local key = tostring(sid(inst)) .. ":" .. name
	local s = instanceSignals[key]
	if not s then
		s = signal()
		instanceSignals[key] = s
	end
	return s
end

local events = {
	Instance = { "Changed", "Destroying", "ChildAdded", "ChildRemoved", "DescendantAdded", "DescendantRemoving", "AncestryChanged", "AttributeChanged" },
	GuiButton = { "Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up" },
	GuiObject = { "MouseEnter", "MouseLeave", "SelectionGained", "SelectionLost", "InputBegan", "InputEnded", "InputChanged" },
	Humanoid = { "Seated", "Died", "Running", "StateChanged", "MoveToFinished" },
	ProximityPrompt = { "Triggered", "TriggerEnded", "PromptShown", "PromptHidden", "PromptButtonHoldBegan", "PromptButtonHoldEnded" },
	BindableEvent = { "Event" },
	Sound = { "Ended", "Loaded", "Played" },
	Tool = { "Activated", "Deactivated", "Equipped", "Unequipped" },
}
for class, list in events do
	for _, name in list do
		roblox.implementProperty(class, name, function(self)
			return signalOf(self, name)
		end)
	end
end
roblox.implementMethod("BindableEvent", "Fire", function(self, ...)
	signalOf(self, "Event"):Fire(...)
end)
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(self, prop)
	return signalOf(self, "prop:" .. prop)
end)
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function(self, name)
	return signalOf(self, "attr:" .. name)
end)
roblox.implementMethod("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name)
end)
for _, m in { "Stop", "Pause", "Resume" } do
	roblox.implementMethod("Sound", m, function() end)
end
-- Each Sound counts its plays (the piano's checks hear whether a key sounded).
roblox.implementMethod("Sound", "Play", function(self)
	self:SetAttribute("TestPlays", (self:GetAttribute("TestPlays") or 0) + 1)
end)
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
-- The server's clock, running with the fake one. (Its base can be lowered for a check that needs
-- a time kept precisely in an attribute: see the sleepers.)
SERVER_BASE = 1790000000 -- (a global: this chunk is at its limit of locals)
roblox.implementMethod("Workspace", "GetServerTimeNow", function()
	return SERVER_BASE + now
end)
roblox.implementMethod("ParticleEmitter", "Clear", function() end)

local function corners(cf, size)
	local out = {}
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				table.insert(out, cf * Vector3.new(size.X * sx, size.Y * sy, size.Z * sz))
			end
		end
	end
	return out
end
local function boundingBox(model)
	local lo, hi
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			for _, c in corners(d.CFrame, d.Size) do
				lo = if lo then Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z)) else c
				hi = if hi then Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z)) else c
			end
		end
	end
	if not lo then
		return CFrame.new(), Vector3.new()
	end
	return CFrame.new((lo + hi) / 2), hi - lo
end
roblox.implementMethod("Model", "GetBoundingBox", function(self)
	return boundingBox(self)
end)
roblox.implementMethod("Model", "GetPivot", function(self)
	local pp = self.PrimaryPart
	return if pp then pp.CFrame else (boundingBox(self))
end)
roblox.implementMethod("Model", "PivotTo", function(self, target)
	local pivot = if self.PrimaryPart then self.PrimaryPart.CFrame else (boundingBox(self))
	local delta = target * pivot:Inverse()
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
		end
	end
end)
roblox.implementMethod("Model", "GetScale", function(self)
	return self:GetAttribute("TestScale") or 1
end)
roblox.implementMethod("Model", "ScaleTo", function(self, s)
	self:SetAttribute("TestScale", s)
end)
-- A pinhole camera, the same one the test uses to find things on screen.
local function lens(cam)
	local vp = cam.ViewportSize
	local ty = math.tan(math.rad(cam.FieldOfView) / 2)
	return vp, ty * vp.X / vp.Y, ty
end
roblox.implementMethod("Camera", "ScreenPointToRay", function(self, x, y)
	local vp, tx, ty = lens(self)
	local cf = self.CFrame
	local nx, ny = x / vp.X * 2 - 1, 1 - y / vp.Y * 2
	return { Origin = cf.Position, Direction = (cf.LookVector + cf.RightVector * nx * tx + cf.UpVector * ny * ty).Unit }
end)
roblox.implementMethod("WorldRoot", "Raycast", function()
	return nil -- no physics here: the table falls back to the nearest piece under the pointer
end)
roblox.implementMethod("WorldRoot", "BulkMoveTo", function(_, parts, cfs)
	for i, p in parts do
		p.CFrame = cfs[i]
	end
end)
local function toScreen(cam, p)
	local vp, tx, ty = lens(cam)
	local rel = cam.CFrame:PointToObjectSpace(p)
	local nx, ny = (rel.X / -rel.Z) / tx, (rel.Y / -rel.Z) / ty
	return Vector2.new((nx + 1) / 2 * vp.X, (1 - ny) / 2 * vp.Y)
end
-- (As Roblox's: the point on screen, its depth in front of the camera, and whether it's in view.)
roblox.implementMethod("Camera", "WorldToViewportPoint", function(self, p)
	local depth = -self.CFrame:PointToObjectSpace(p).Z
	local at = toScreen(self, p)
	local vp = self.ViewportSize
	return Vector3.new(at.X, at.Y, depth), depth > 0 and at.X >= 0 and at.X <= vp.X and at.Y >= 0 and at.Y <= vp.Y
end)

---------------------------------------------------------------------------------------------------
-- The DataModel, services and the local guest
---------------------------------------------------------------------------------------------------
local game = Instance.new("DataModel")
local workspace = game:GetService("Workspace")
-- (The server tells every screen who the owner is: AJKR's account, in these tests.)
workspace:SetAttribute("MaisonOwnerId", "8722595934")
workspace:SetAttribute("MaisonOwnerName", "AJKR")
local camera = Instance.new("Camera")
camera.Parent = workspace
workspace.CurrentCamera = camera
camera.ViewportSize = DEVICE.size
camera.FieldOfView = 70
camera.CFrame = CFrame.new(0, 10, -60)

-- Enums newer than Lune's database resolve to stand-in tokens.
local fakeEnums = {}
local EnumShim = setmetatable({}, {
	__index = function(_, key)
		local ok, value = pcall(function()
			return roblox.Enum[key]
		end)
		if ok and value ~= nil then
			return value
		end
		if not fakeEnums[key] then
			fakeEnums[key] = setmetatable({}, {
				__index = function(t, item)
					local token = key .. "." .. item
					rawset(t, item, token)
					return token
				end,
			})
		end
		return fakeEnums[key]
	end,
})

-- Every tag here is added through this shim, so each tag keeps a list of what carries it (looked
-- up without walking the whole game every frame; only what is in the game and still tagged counts).
local tagged: { [string]: { any } } = {}
local CollectionService = {
	AddTag = function(_, instance, tag)
		if instance:HasTag(tag) then
			return
		end
		instance:AddTag(tag)
		local list = tagged[tag]
		if not list then
			list = {}
			tagged[tag] = list
		end
		table.insert(list, instance)
	end,
	RemoveTag = function(_, instance, tag)
		instance:RemoveTag(tag)
	end,
	HasTag = function(_, instance, tag)
		return instance:HasTag(tag)
	end,
	GetTagged = function(_, tag)
		local out = {}
		for _, d in tagged[tag] or {} do
			local ok, here = pcall(function()
				return d:IsDescendantOf(game) and d:HasTag(tag)
			end)
			if ok and here then
				table.insert(out, d)
			end
		end
		return out
	end,
	GetInstanceAddedSignal = function()
		return signal()
	end,
	GetInstanceRemovedSignal = function()
		return signal()
	end,
}

local tweens = 0
local function okSetAll(instance)
	local ok = pcall(function()
		return instance.Parent
	end)
	return ok
end
local TweenService = {
	Create = function(_, instance, info, goal)
		local completed = signal()
		local t
		t = {
			PlaybackState = "Begin",
			Completed = completed,
			Play = function()
				tweens += 1
				local seconds = (info and info.Time or 0) + (info and info.DelayTime or 0)
				local repeating = info and info.RepeatCount and info.RepeatCount < 0
				schedule(now + seconds, function()
					if t.PlaybackState == "Cancelled" then
						return
					end
					for k, v in goal do
						-- The goal is written for real, which validates every tweened property. (A
						-- tween on something already destroyed does nothing, as in Roblox.)
						local okSet, why = pcall(function()
							instance[k] = v
						end)
						if not okSet and not string.find(tostring(why), "destroyed") then
							error(why)
						end
					end
					-- Value objects announce their new value (the table's glides listen for it).
					if okSetAll(instance) and instance:IsA("ValueBase") and goal.Value ~= nil then
						signalOf(instance, "Changed"):Fire(goal.Value)
					end
					if not repeating then
						completed:Fire(roblox.Enum.PlaybackState.Completed)
					end
				end)
			end,
			Cancel = function()
				t.PlaybackState = "Cancelled"
			end,
			Pause = function() end,
		}
		return t
	end,
}

-- The guest on this screen.
local playerGui = Instance.new("PlayerGui")
local character = Instance.new("Model")
character.Name = "Ada"
local root = Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Size = Vector3.new(2, 2, 1)
root.CFrame = CFrame.new(0, 5, -40)
root.Position = Vector3.new(0, 5, -40)
root.Parent = character
local head = Instance.new("Part")
head.Name = "Head"
head.Size = Vector3.new(1, 1, 1)
head.CFrame = CFrame.new(0, 6.5, -40)
head.Parent = character
local humanoid = Instance.new("Humanoid")
humanoid.Parent = character
character.PrimaryPart = root
character.Parent = workspace

local controls = { enabled = true, disabledCount = 0 }
function controls:Enable()
	self.enabled = true
end
function controls:Disable()
	self.enabled = false
	self.disabledCount += 1
end
local PLAYER_MODULE = { __stub = "PlayerModule" }
-- Roblox adds its PlayerModule to PlayerScripts in its own time (in Studio, around the first
-- character): it isn't there when the house starts, and arrives a moment later, below
-- (playerScripts.arrived).
local playerScripts = {
	arrived = false,
	untimed = 0, -- waits for it with no time limit (a script doing that can stop for good)
	-- (Waits as Roblox's does: until it's there, or the timeout.)
	WaitForChild = function(self, name, timeout)
		if name ~= "PlayerModule" then
			return nil
		end
		if timeout == nil then
			self.untimed += 1
		end
		local waited = 0
		while not self.arrived do
			if timeout and waited >= timeout then
				return nil
			end
			waited += taskShim.wait(0.1)
		end
		return PLAYER_MODULE
	end,
	FindFirstChild = function(self, name)
		return if name == "PlayerModule" and self.arrived then PLAYER_MODULE else nil
	end,
}
local attrs = {}
local playerAttrSignals = {}
local LocalPlayer = setmetatable({
	Name = "Ada",
	DisplayName = "Ada",
	UserId = 1,
	AccountAge = 400,
	Character = character,
	CharacterAdded = signal(),
	CharacterRemoving = signal(),
	ChildAdded = signal(),
	Idled = signal(),
	PlayerGui = playerGui,
	Backpack = (function()
		-- (the Satchel's items: the hotbar)
		local b = Instance.new("Backpack")
		b.Name = "Backpack"
		return b
	end)(),
	CameraMinZoomDistance = 0.5,
	CameraMaxZoomDistance = 400,
	DevEnableMouseLock = true,
}, {
	__index = {
		WaitForChild = function(_, name)
			if name == "PlayerGui" then
				return playerGui
			elseif name == "PlayerScripts" then
				return playerScripts
			end
			return nil
		end,
		FindFirstChild = function(self, name)
			if name == "PlayerGui" then
				return playerGui
			elseif name == "PlayerScripts" then
				return playerScripts
			elseif name == "Backpack" then
				return rawget(self, "Backpack")
			end
			return nil
		end,
		FindFirstChildOfClass = function(self, class)
			if class == "PlayerGui" then
				return playerGui
			elseif class == "Backpack" then
				return rawget(self, "Backpack")
			end
			return nil
		end,
		GetChildren = function(self)
			return { playerGui, rawget(self, "Backpack") }
		end,
		GetAttribute = function(_, k)
			return attrs[k]
		end,
		SetAttribute = function(_, k, v)
			attrs[k] = v
			if playerAttrSignals[k] then
				playerAttrSignals[k]:Fire()
			end
		end,
		GetAttributeChangedSignal = function(_, k)
			playerAttrSignals[k] = playerAttrSignals[k] or signal()
			return playerAttrSignals[k]
		end,
		IsA = function(_, class)
			return class == "Player" or class == "Instance"
		end,
	},
})

local Players = {
	LocalPlayer = LocalPlayer,
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
	GetPlayers = function()
		local all = { LocalPlayer }
		for _, other in otherPlayers do
			table.insert(all, other)
		end
		return all
	end,
	GetPlayerByUserId = function(_, id)
		return if id == 1 then LocalPlayer else nil
	end,
	GetPlayerFromCharacter = function(_, c)
		return if c == character then LocalPlayer else nil
	end,
}

local keysDown = {}
local UserInputService = {
	TouchEnabled = DEVICE.touch,
	KeyboardEnabled = not DEVICE.touch,
	MouseEnabled = not DEVICE.touch,
	GamepadEnabled = false,
	PreferredInput = if DEVICE.touch then EnumShim.PreferredInput.Touch else EnumShim.PreferredInput.KeyboardAndMouse,
	InputBegan = signal(),
	InputChanged = signal(),
	InputEnded = signal(),
	TouchTapInWorld = signal(),
	LastInputTypeChanged = signal(),
	GetLastInputType = function()
		return roblox.Enum.UserInputType.MouseMovement
	end,
	GetConnectedGamepads = function()
		return {}
	end,
	GetMouseLocation = function()
		return Vector2.new(640, 360)
	end,
	IsKeyDown = function(_, key)
		return keysDown[key.Name] == true
	end,
	IsMouseButtonPressed = function()
		return false
	end,
	MouseBehavior = roblox.Enum.MouseBehavior.Default,
}

local actions = {}
local ContextActionService = {
	BindAction = function(_, name, fn, _touch, ...)
		actions[name] = { fn = fn, keys = { ... } }
	end,
	BindActionAtPriority = function(_, name, fn, _touch, _priority, ...)
		actions[name] = { fn = fn, keys = { ... } }
	end,
	UnbindAction = function(_, name)
		actions[name] = nil
	end,
}

local GuiService = {
	SelectedObject = nil,
	MenuIsOpen = false,
	MenuOpened = signal(),
	MenuClosed = signal(),
	-- Roblox's top bar: input positions start below it.
	GetGuiInset = function()
		return Vector2.new(0, 58), Vector2.zero
	end,
}
local shared = { invites = 0 }
shared.SocialService = {
		PromptGameInvite = function()
			shared.invites += 1
		end,
		CanSendGameInviteAsync = function()
			return true
		end,
	}

local services = {
	Players = Players,
	CollectionService = CollectionService,
	TweenService = TweenService,
	UserInputService = UserInputService,
	ContextActionService = ContextActionService,
	GuiService = GuiService,
	SocialService = shared.SocialService,
	CaptureService = {
		CaptureScreenshot = function(_, cb)
			cb("rbxtemp://capture")
		end,
		PromptShareCapture = function() end,
	},
	HapticService = {
		SetMotor = function() end,
		IsVibrationSupported = function()
			return false
		end,
	},
	ContentProvider = {
		-- What the game asks Roblox to fetch, and how to answer it (see the piano's checks).
		PreloadAsync = function(_, list, callback)
			table.insert(preloads, { list = list, callback = callback })
		end,
	},
	ProximityPromptService = { PromptShown = signal(), PromptHidden = signal(), PromptTriggered = signal(), PromptButtonHoldBegan = signal(), PromptButtonHoldEnded = signal() },
	MarketplaceService = { PromptProductPurchaseFinished = signal() },
	TeleportService = {
		GetLocalPlayerTeleportData = function()
			return nil
		end,
	},
	StarterGui = {
		shown = {}, -- what's shown of Roblox's own screen (the hotbar), as the game last set it
		SetCoreGuiEnabled = function(self, kind, on)
			self.shown[tostring(kind)] = on
		end,
		SetCore = function() end,
	},
	RunService = {
		Heartbeat = heartbeat,
		RenderStepped = renderStepped,
		Stepped = signal(),
		IsServer = function()
			return true -- the builders run first, as the server; the client never asks
		end,
		IsClient = function()
			return true
		end,
		IsStudio = function()
			return MODE ~= "live"
		end,
		IsRunning = function()
			return false -- draw in one go here
		end,
		-- (Build 126) Bound by name, as Roblox does, and unbound by it (it used to stay bound,
		-- which made every finished camera shake look like a listener left behind).
		BindToRenderStep = function(_, name, _priority, fn)
			local bound = renderStepped.bound or {}
			renderStepped.bound = bound
			bound[name] = bound[name] or {}
			table.insert(bound[name], renderStepped:Connect(fn))
		end,
		UnbindFromRenderStep = function(_, name)
			local bound = renderStepped.bound
			for _, c in (bound and bound[name] or {}) do
				c.Disconnect()
			end
			if bound then
				bound[name] = nil
			end
		end,
	},
}

-- A prompt held as Roblox holds one: begun, it fires PromptButtonHoldBegan; it's triggered only
-- when held for its whole HoldDuration (at once when that's 0); let go sooner and it isn't.
-- (Each prompt triggered on this screen, in order: services.ProximityPromptService.triggered.)
services.ProximityPromptService.triggered = {}
services.ProximityPromptService.holds = {}
roblox.implementMethod("ProximityPrompt", "InputHoldBegin", function(self)
	local promptHolds, promptTriggers = services.ProximityPromptService.holds, services.ProximityPromptService.triggered
	local token = {}
	promptHolds[self] = token
	signalOf(self, "PromptButtonHoldBegan"):Fire()
	services.ProximityPromptService.PromptButtonHoldBegan:Fire(self, LocalPlayer)
	local function finish()
		if promptHolds[self] == token then
			promptHolds[self] = nil
			table.insert(promptTriggers, self)
			signalOf(self, "Triggered"):Fire(LocalPlayer)
			services.ProximityPromptService.PromptTriggered:Fire(self)
		end
	end
	if self.HoldDuration <= 0 then
		finish()
	else
		taskShim.delay(self.HoldDuration, finish)
	end
end)
roblox.implementMethod("ProximityPrompt", "InputHoldEnd", function(self)
	services.ProximityPromptService.holds[self] = nil
	signalOf(self, "PromptButtonHoldEnded"):Fire()
	services.ProximityPromptService.PromptButtonHoldEnded:Fire(self, LocalPlayer)
end)

---------------------------------------------------------------------------------------------------
-- The remotes, as the client sees them
---------------------------------------------------------------------------------------------------
local sent = {} -- what the client sent the server, in order
local remoteEvents = {}
local invokeResults = { QuickSit = true, GetBoard = {} }
local RemotesStub = {
	Events = {},
	Functions = {},
	event = function(name)
		if not remoteEvents[name] then
			remoteEvents[name] = {
				OnClientEvent = signal(),
				FireServer = function(_, message, ...)
					table.insert(sent, { remote = name, message = message, extra = table.pack(...) })
				end,
			}
		end
		return remoteEvents[name]
	end,
	func = function(name)
		return {
			InvokeServer = function(_, ...)
				table.insert(sent, { remote = name, message = table.pack(...) })
				-- (A check that wants the server to answer each ask on its own sets a function.)
				local r = invokeResults[name]
				if type(r) == "function" then
					return r(...)
				end
				return r
			end,
		}
	end,
}
local function serverSays(remote, message)
	RemotesStub.event(remote).OnClientEvent:Fire(message)
end
local function sentOps(remote, op)
	local n = 0
	for _, s in sent do
		if s.remote == remote and type(s.message) == "table" and s.message.op == op then
			n += 1
		end
	end
	return n
end

---------------------------------------------------------------------------------------------------
-- Module loading from the Rojo sourcemap
---------------------------------------------------------------------------------------------------
local sourcemap = serde.decode("json", fs.readFile("sourcemap.json"))
local proxies, cache = {}, {}
local sources = {}
local requireModule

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
			elseif key == "FindFirstChild" then
				-- (As on Roblox: a child by name, or nil. Only the sourcemap's children are here.)
				return function(_self, name)
					for _, child in node.children or {} do
						if child.name == name then
							return proxyFor(child, p, path .. "." .. child.name)
						end
					end
					return nil
				end
			end
			for _, child in node.children or {} do
				if child.name == key then
					return proxyFor(child, p, path .. "." .. child.name)
				end
			end
			error(`{key} is not a valid member of {node.name}`)
		end,
	})
	rawset(p, "__node", node)
	rawset(p, "__path", path)
	return p
end
local rootProxy = proxyFor(sourcemap, nil, "game")

local function service(name)
	if services[name] then
		return services[name]
	end
	for _, child in sourcemap.children do
		if child.name == name then
			return proxyFor(child, rootProxy, child.name)
		end
	end
	return game:GetService(name)
end
local gameShim = setmetatable({
	GetService = function(_, name)
		return service(name)
	end,
}, {
	__index = function(_, key)
		return service(key)
	end,
})

local Random = {}
Random.__index = Random
function Random.new(seed)
	local state = (math.floor(seed or 1) * 2654435761 + 12345) % 4294967296
	if state == 0 then
		state = 1
	end
	return setmetatable({ state = state }, Random)
end
function Random:next()
	local s = self.state
	s = bit32.bxor(s, bit32.lshift(s, 13) % 4294967296)
	s = bit32.bxor(s, bit32.rshift(s, 17))
	s = bit32.bxor(s, bit32.lshift(s, 5) % 4294967296)
	self.state = s
	return s / 4294967296
end
function Random:NextNumber(a, b)
	local r = self:next()
	return if a then a + r * (b - a) else r
end
function Random:NextInteger(a, b)
	return a + math.floor(self:next() * (b - a + 1))
end

local fakeOs = setmetatable({
	clock = function()
		return now
	end,
	-- (The server's clock, as GetServerTimeNow has it: never the real one, so a run doesn't
	-- depend on the time of day it starts.)
	time = function(t: any?)
		if t ~= nil then
			return os.time(t)
		end
		return 1790000000 + math.floor(now)
	end,
}, { __index = os })

-- Parts made by the client start with a readable Position too.
local InstanceShim = {
	new = function(class, parent)
		-- Classes newer than Lune's database become plain stand-ins.
		local okNew, made = pcall(Instance.new, class)
		if not okNew then
			if class == "ExperienceInviteOptions" or class == "HapticEffect" then
				return { ClassName = class, Play = function() end, Destroy = function() end }
			end
			error(made)
		end
		local i = made
		if i:IsA("BasePart") then
			i.Position = Vector3.zero
		elseif i:IsA("Sound") then
			i.IsPlaying = false
			i.TimePosition = 0
		end
		if parent then
			i.Parent = parent
		end
		return i
	end,
}

local globals = {
	Instance = InstanceShim,
	Vector3 = Vector3,
	Vector2 = Vector2,
	CFrame = CFrame,
	Color3 = roblox.Color3,
	Enum = EnumShim,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Font = {
		new = roblox.Font.new,
		fromName = roblox.Font.fromName,
		fromEnum = function(e)
			local ok, f = pcall(roblox.Font.fromEnum, e)
			return if ok then f else roblox.Font.new("rbxasset://fonts/families/BuilderSans.json")
		end,
	},
	NumberRange = roblox.NumberRange,
	-- (Lune's NumberSequence.new(a, b) loses b; Roblox's runs from a to b.)
	NumberSequence = {
		new = function(a: any, b: any?, ...: any)
			if type(a) == "number" and type(b) == "number" then
				return roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, a), roblox.NumberSequenceKeypoint.new(1, b) })
			end
			return if b == nil then roblox.NumberSequence.new(a) else roblox.NumberSequence.new(a, b, ...)
		end,
	},
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	PhysicalProperties = roblox.PhysicalProperties,
	Rect = roblox.Rect,
	Ray = roblox.Ray,
	Content = {
		fromUri = function(uri)
			return uri
		end,
	},
	RaycastParams = {
		new = function()
			return {}
		end,
	},
	Random = Random,
	TweenInfo = {
		new = function(time, style, direction, repeatCount, reverses, delayTime)
			return {
				Time = time or 1,
				EasingStyle = style or roblox.Enum.EasingStyle.Quad,
				EasingDirection = direction or roblox.Enum.EasingDirection.Out,
				RepeatCount = repeatCount or 0,
				Reverses = reverses or false,
				DelayTime = delayTime or 0,
			}
		end,
	},
	task = taskShim,
	game = gameShim,
	workspace = workspace,
	os = fakeOs,
	warn = function(...)
		print("warn:", ...)
	end,
}

-- The staff's rigs are Roblox's own R15 bodies, which Lune can't make: here they stand in as blocks
-- of the same proportions, jointed the same way (the holiday games' hosts, Santa and his elves).
local function standInRig(name, spec, floor, parent)
	-- (Stood on `floor`, as Rig.build stands its rigs: the root at hip height plus half its own; at
	-- the guests' scale, as Rig.build scales them.)
	local k = requireModule(rootProxy.ReplicatedStorage.Shared.Config).data.Movement.guestScale * (spec.heightScale or 1)
	local home = floor + Vector3.new(0, 3 * k, 0)
	local m = Instance.new("Model")
	m.Name = name
	local skin = spec.skin or roblox.Color3.fromRGB(232, 196, 170)
	local coat = spec.coat or roblox.Color3.fromRGB(20, 20, 24)
	local trousers = coat:Lerp(roblox.Color3.new(0, 0, 0), 0.35)
	local parts = {}
	local function part(pname, size, y, x, colour)
		local p = Instance.new("Part")
		p.Name = pname
		p.Size = size * k
		p.CFrame = home * CFrame.new((x or 0) * k, y * k, 0)
		p.Position = p.CFrame.Position
		p.Color = colour
		p.Material = roblox.Enum.Material.SmoothPlastic
		p.Parent = m
		parts[pname] = p
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), 0, 0, coat)
	root.Transparency = 1
	root.Anchored = true
	part("LowerTorso", Vector3.new(2, 0.4, 1), -0.8, 0, coat)
	part("UpperTorso", Vector3.new(2, 1.6, 1), 0.2, 0, coat)
	part("Head", Vector3.new(1.2, 1.2, 1.2), 1.6, 0, skin)
	for _, s in { { "Left", -1 }, { "Right", 1 } } do
		part(s[1] .. "UpperArm", Vector3.new(1, 1, 1), 0.5, s[2] * 1.5, coat)
		part(s[1] .. "LowerArm", Vector3.new(1, 0.8, 1), -0.4, s[2] * 1.5, coat)
		part(s[1] .. "Hand", Vector3.new(1, 0.3, 1), -0.95, s[2] * 1.5, spec.gloves or skin)
		part(s[1] .. "UpperLeg", Vector3.new(1, 1, 1), -1.5, s[2] * 0.5, trousers)
		part(s[1] .. "LowerLeg", Vector3.new(1, 0.8, 1), -2.4, s[2] * 0.5, trousers)
		part(s[1] .. "Foot", Vector3.new(1, 0.2, 1), -2.9, s[2] * 0.5, roblox.Color3.fromRGB(14, 12, 12))
	end
	-- Each joint where the two parts meet (as an R15 rig's are).
	local function joint(jname, p0name, p1name, top)
		local p0, p1 = parts[p0name], parts[p1name]
		local at = p1.CFrame * CFrame.new(0, (if top then 1 else -1) * p1.Size.Y / 2, 0)
		local j = Instance.new("Motor6D")
		j.Name = jname
		j.Part0 = p0
		j.Part1 = p1
		j.C0 = p0.CFrame:ToObjectSpace(at)
		j.C1 = p1.CFrame:ToObjectSpace(at)
		j.Parent = p1
	end
	joint("Root", "HumanoidRootPart", "LowerTorso", true)
	joint("Waist", "LowerTorso", "UpperTorso", false)
	joint("Neck", "UpperTorso", "Head", false)
	for _, s in { "Left", "Right" } do
		joint(s .. "Shoulder", "UpperTorso", s .. "UpperArm", true)
		joint(s .. "Elbow", s .. "UpperArm", s .. "LowerArm", true)
		joint(s .. "Wrist", s .. "LowerArm", s .. "Hand", true)
		joint(s .. "Hip", "LowerTorso", s .. "UpperLeg", true)
		joint(s .. "Knee", s .. "UpperLeg", s .. "LowerLeg", true)
		joint(s .. "Ankle", s .. "LowerLeg", s .. "Foot", true)
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = 2 * k
	humanoid.Parent = m
	Instance.new("Animator").Parent = humanoid
	m.PrimaryPart = root
	m.Parent = parent
	return { model = m, root = root, humanoid = humanoid }
end

local stubs = {
	["ReplicatedStorage.Shared.Remotes"] = RemotesStub,
	["ServerScriptService.Server.Staff.Rig"] = { build = standInRig },
	-- (The holiday games read a guest's saved record from here; this screen has none.)
	["ServerScriptService.Server.Profiles"] = {
		get = function()
			return nil
		end,
	},
}

function requireModule(proxy)
	if proxy == PLAYER_MODULE then
		return {
			GetControls = function()
				return controls
			end,
		}
	end
	local node = rawget(proxy, "__node")
	if cache[node] ~= nil then
		return cache[node]
	end
	-- (A module's path starts at game when it was first reached from game, else at its service.)
	local stub = stubs[(string.gsub(rawget(proxy, "__path"), "^game%.", ""))]
	if stub then
		cache[node] = stub
		return stub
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
	cache[node] = if result == nil then true else result
	return result
end

local function module(...)
	local p = rootProxy
	for _, name in { ... } do
		p = p[name]
	end
	return requireModule(p)
end

-- Places named in drawn studs are opened out by the Grand Scale (read once the game is set up).
local function GRAND(): number
	return module("ReplicatedStorage", "Shared", "Layout").SCALE
end

-- Load every source file up front (Lune reads files asynchronously, which would otherwise
-- pause a coroutine in the middle of a frame).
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

---------------------------------------------------------------------------------------------------
-- 1. Build the house, then boot the client
---------------------------------------------------------------------------------------------------
-- (Build 94: the old Ballroom room isn't built in the game; its sorting screens, kept behind the
-- switch, are still tested here, so this run builds it.)
module("ReplicatedStorage", "Shared", "Config").data.Ballroom.room = true
local ok, err = pcall(function()
	module("ServerScriptService", "Server", "World", "Build").run()
end)
check("the house builds", ok, err)
-- Lune keeps Position apart from CFrame and has no default for it: copy it across once.
local function syncPositions(parent)
	for _, d in parent:GetDescendants() do
		if d:IsA("BasePart") then
			d.Position = d.CFrame.Position
		end
	end
end
syncPositions(game)
workspace:SetAttribute("MaisonReady", true)
workspace:SetAttribute("Season", "autumn")
workspace:SetAttribute("SeasonName", "Autumn")

local Config = module("ReplicatedStorage", "Shared", "Config")
-- (Build 104) Base Gilt figures on this screen too (the scale is checked in tests/economy.luau).
Config.data.Gilt.payoutScale = 1
-- (This run plays the sorting evening in the Ballroom, kept behind the switch: Lights Out on the
-- dance floor has a block of its own, after the Ballroom's.)
Config.data.Ballroom.floor.enabled = false
if MODE == "full" then
	-- This run walks the optional title screen too, not the Studio shortcut.
	Config.data.Studio.skipTitle = false
	Config.data.Title.show = true
else
	-- As in real life, the character arrives a moment after the client starts.
	LocalPlayer.Character = nil
end
-- Music ids, so the mixing has something to mix.
Config.data.Assets.Music.foyer = "rbxassetid://100"
Config.data.Assets.Music.salon = "rbxassetid://101"
Config.data.Assets.MusicLayers.salon = "rbxassetid://102"
for i, stem in { "full", "bass", "piano", "clock" } do
	Config.data.Assets.Band[stem] = "rbxassetid://11" .. i
end
local Catalogue = module("ReplicatedStorage", "Shared", "Catalogue")

local function find(parent, pred)
	for _, d in parent:GetDescendants() do
		if pred(d) then
			return d
		end
	end
	return nil
end
-- Text is compared without spacing or case (the house letter-spaces its capitals).
-- (Headings are set in capitals, accents and all: "SOIRÉE" reads as "soirée".)
local LOWER_ACCENTS = {
	["À"] = "à", ["Á"] = "á", ["Â"] = "â", ["Ä"] = "ä", ["Æ"] = "æ", ["Ç"] = "ç", ["È"] = "è", ["É"] = "é",
	["Ê"] = "ê", ["Ë"] = "ë", ["Ì"] = "ì", ["Í"] = "í", ["Î"] = "î", ["Ï"] = "ï", ["Ñ"] = "ñ", ["Ò"] = "ò",
	["Ó"] = "ó", ["Ô"] = "ô", ["Ö"] = "ö", ["Ù"] = "ù", ["Ú"] = "ú", ["Û"] = "û", ["Ü"] = "ü", ["Œ"] = "œ",
}
local function norm(text: string): string
	local low = string.lower(string.gsub(text, "%s+", ""))
	return (string.gsub(low, "[\195\197][\128-\191]", function(ch)
		return LOWER_ACCENTS[ch] or ch
	end))
end
local function textOnScreen(text)
	local wanted = norm(text)
	return find(playerGui, function(d)
		return (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible ~= false and string.find(norm(d.Text), wanted, 1, true) ~= nil
	end)
end
local function press(text)
	local wanted = norm(text)
	local button = find(playerGui, function(d)
		return d:IsA("TextButton") and norm(d.Text) == wanted
	end)
	if not button then
		return false
	end
	signalOf(button, "Activated"):Fire()
	return true
end
-- Snapshots: `lune run tests/client.luau full <folder>` also writes the screen's UI at a few
-- moments as JSON, for tools/ui/render.py to draw (a way to look at the UI without Studio).
-- (Written at the end, on the main thread: writing a file yields, and a section run in its own
-- coroutine would otherwise be left waiting until after the run.)
local SNAPSHOT = { dir = process.args[2], due = {} }
function SNAPSHOT.write()
	for _, due in SNAPSHOT.due do
		fs.writeFile(due.file, due.json)
	end
	table.clear(SNAPSHOT.due)
end
local function snapshot(name: string)
	if not SNAPSHOT.dir then
		return
	end
	local function udim2(u)
		return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset }
	end
	local function colour(c)
		return { c.R, c.G, c.B }
	end
	local function get(inst, prop)
		local ok, v = pcall(function()
			return inst[prop]
		end)
		return if ok then v else nil
	end
	local function dump(inst)
		local n = { class = inst.ClassName, name = inst.Name, kids = {} }
		if inst:IsA("GuiObject") then
			n.pos = udim2(inst.Position)
			n.size = udim2(inst.Size)
			n.anchor = { inst.AnchorPoint.X, inst.AnchorPoint.Y }
			n.rot = inst.Rotation
			n.bg = colour(inst.BackgroundColor3)
			n.bgT = inst.BackgroundTransparency
			n.visible = inst.Visible
			n.z = inst.ZIndex
			n.order = inst.LayoutOrder
			n.clip = inst.ClipsDescendants
			n.auto = inst.AutomaticSize.Name
			if inst:IsA("CanvasGroup") then
				n.groupT = inst.GroupTransparency
			end
			if inst:IsA("ScrollingFrame") then
				local cp = get(inst, "CanvasPosition")
				if cp and (cp.X ~= 0 or cp.Y ~= 0) then
					n.canvas = { cp.X, cp.Y }
				end
			end
			if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
				n.text = inst.Text
				n.textSize = inst.TextSize
				n.textColor = colour(inst.TextColor3)
				n.textT = inst.TextTransparency
				n.xAlign = inst.TextXAlignment.Name
				n.yAlign = inst.TextYAlignment.Name
				n.wrap = inst.TextWrapped
				n.scaled = inst.TextScaled
				local trunc = get(inst, "TextTruncate")
				n.truncate = if trunc then trunc.Name else "None"
				local ff = get(inst, "FontFace")
				n.weight = if ff then ff.Weight.Name else "Regular"
				n.style = if ff then ff.Style.Name else "Normal"
				n.family = if ff then ff.Family else ""
			end
		elseif inst:IsA("ScreenGui") then
			n.order = inst.DisplayOrder
			n.enabled = inst.Enabled
			n.ignoreInset = inst.IgnoreGuiInset
		elseif inst:IsA("UICorner") then
			n.radius = { inst.CornerRadius.Scale, inst.CornerRadius.Offset }
		elseif inst:IsA("UIGradient") then
			local cs = {}
			for _, k in inst.Color.Keypoints do
				table.insert(cs, { k.Time, k.Value.R, k.Value.G, k.Value.B })
			end
			local ts = {}
			for _, k in inst.Transparency.Keypoints do
				table.insert(ts, { k.Time, k.Value })
			end
			n.colors = cs
			n.trans = ts
			n.rot = inst.Rotation
			n.offset = { inst.Offset.X, inst.Offset.Y }
			n.enabled = inst.Enabled
		elseif inst:IsA("UIStroke") then
			n.color = colour(inst.Color)
			n.thickness = inst.Thickness
			n.trans = inst.Transparency
			n.enabled = inst.Enabled
			n.mode = get(inst, "ApplyStrokeMode") and inst.ApplyStrokeMode.Name or nil
		elseif inst:IsA("UIScale") then
			n.scale = inst.Scale
		elseif inst:IsA("UIListLayout") then
			n.dir = inst.FillDirection.Name
			n.padding = { inst.Padding.Scale, inst.Padding.Offset }
			n.hAlign = inst.HorizontalAlignment.Name
			n.vAlign = inst.VerticalAlignment.Name
		elseif inst:IsA("UIPadding") then
			n.pad = { inst.PaddingTop.Offset, inst.PaddingBottom.Offset, inst.PaddingLeft.Offset, inst.PaddingRight.Offset }
			n.padS = { inst.PaddingTop.Scale, inst.PaddingBottom.Scale, inst.PaddingLeft.Scale, inst.PaddingRight.Scale }
		elseif inst:IsA("UITextSizeConstraint") then
			n.maxText = inst.MaxTextSize
			n.minText = inst.MinTextSize
		elseif inst:IsA("UIGridLayout") then
			n.cell = udim2(inst.CellSize)
			n.cellPad = udim2(inst.CellPadding)
			n.hAlign = inst.HorizontalAlignment.Name
		elseif inst:IsA("UISizeConstraint") then
			n.max = { inst.MaxSize.X, inst.MaxSize.Y }
			n.min = { inst.MinSize.X, inst.MinSize.Y }
		end
		for _, c in inst:GetChildren() do
			table.insert(n.kids, dump(c))
		end
		return n
	end
	local out = { viewport = { camera.ViewportSize.X, camera.ViewportSize.Y }, guis = {} }
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			table.insert(out.guis, dump(g))
		end
	end
	table.insert(SNAPSHOT.due, { file = SNAPSHOT.dir .. "/" .. name .. ".json", json = serde.encode("json", out) })
	-- EXPORT_AT=<name> EXPORT=<file>: the world on this screen at that moment, for the 3D viewer
	-- (tools/view): what a show has built round the guest, say.
	if process.env.EXPORT_AT == name and process.env.EXPORT then
		-- (The server sets the light of the evening; here, a night like the house's.)
		local L = game:GetService("Lighting")
		for prop, value in { ClockTime = 20.5, Brightness = 1, Ambient = roblox.Color3.fromRGB(70, 60, 55), OutdoorAmbient = roblox.Color3.fromRGB(90, 85, 100), ExposureCompensation = 0 } do
			if not pcall(function()
				return L[prop]
			end) then
				L[prop] = value
			end
		end
		require("../tools/view/export")(workspace, L, process.env.EXPORT)
	end
	-- STOP_AFTER=<name>: end the run once that snapshot is written (for looking at one screen).
	if process.env.STOP_AFTER == name then
		print("stopped after " .. name)
		process.exit(0)
	end
end

local function pad(key)
	local input = { KeyCode = key, UserInputType = roblox.Enum.UserInputType.Gamepad1, UserInputState = roblox.Enum.UserInputState.Begin, Position = Vector3.zero }
	for name, action in actions do
		for _, k in action.keys do
			if k == key then
				local result = action.fn(name, roblox.Enum.UserInputState.Begin, input)
				if result ~= roblox.Enum.ContextActionResult.Pass then
					return true
				end
			end
		end
	end
	return false
end

local mainNode = rootProxy.StarterPlayer.StarterPlayerScripts.Client.Main
run(function()
	requireModule(mainNode)
end)
advance(1)
check("the client boots without an error", #errors == 0, errors[1])
if MODE == "full" then
	-- (The house's start once waited for Roblox's PlayerModule and stopped there, behind a blank
	-- screen, when it hadn't come: nothing waits on it now.)
	check("the Home Screen comes up before Roblox's PlayerModule has arrived", module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Title").isShowing() == true)
end
check("nothing waits for Roblox's PlayerModule without a time limit", playerScripts.untimed == 0, playerScripts.untimed)
playerScripts.arrived = true
advance(1)
-- (This harness runs at 20 frames a second, which Quality takes for a struggling screen: the
-- shows are tested at full strength, and its stepping down is tested on its own, below.)
module("StarterPlayer", "StarterPlayerScripts", "Client", "Quality").pin(1)

if MODE ~= "full" then
	local where = if MODE == "live" then "the live game" else "Studio"
	check(where .. ": the client says it started (the failsafe stands down)", LocalPlayer:GetAttribute("MaisonClient") == "ready")
	check(where .. ": no drifting camera over the street", camera.CameraType ~= roblox.Enum.CameraType.Scriptable, tostring(camera.CameraType))
	-- The character arrives from the server a moment later.
	advance(1.5)
	LocalPlayer.Character = character
	LocalPlayer.CharacterAdded:Fire(character)
	local scripted = false
	for _ = 1, 30 do
		advance(0.1)
		if camera.CameraType == roblox.Enum.CameraType.Scriptable then
			scripted = true
		end
	end
	check(where .. ": the camera is never taken over", not scripted)
	check(where .. ": Roblox's own follow camera, on your character", camera.CameraType == roblox.Enum.CameraType.Custom and camera.CameraSubject == humanoid, tostring(camera.CameraType))
	check(where .. ": your controls are never taken away", controls.enabled == true and controls.disabledCount == 0, controls.disabledCount)
	check(where .. ": walking speed is set", humanoid.WalkSpeed == Config.data.Movement.walkSpeed, humanoid.WalkSpeed)
	check(where .. ": Shift runs", (function()
		local action = actions.MaisonRun
		if not action then
			return false
		end
		action.fn("MaisonRun", roblox.Enum.UserInputState.Begin, { KeyCode = roblox.Enum.KeyCode.LeftShift })
		local running = humanoid.WalkSpeed == Config.data.Movement.runSpeed
		action.fn("MaisonRun", roblox.Enum.UserInputState.End, { KeyCode = roblox.Enum.KeyCode.LeftShift })
		return running
	end)())
	check(where .. ": the Settings key is there", textOnScreen("Settings") ~= nil)
	if MODE == "studio" then
		check("Studio: the build number shows in the corner", textOnScreen("Build " .. module("ReplicatedStorage", "Shared", "Build").number) ~= nil)
		local cover = playerGui.MaisonIntro:FindFirstChild("Cover")
		check("Studio: no black cover over the screen", cover == nil or cover.Visible == false or cover.BackgroundTransparency >= 1)
	else
		check("the live game: no build number on screen", textOnScreen("Build " .. module("ReplicatedStorage", "Shared", "Build").number) == nil)
		-- The intro plays over the live house; walking skips it, and the cover lifts.
		local cover = playerGui.MaisonIntro:FindFirstChild("Cover")
		UserInputService.InputBegan:Fire({ UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = roblox.Enum.KeyCode.W })
		advance(2)
		check("the live game: pressing W skips the intro and the cover lifts", cover == nil or cover.BackgroundTransparency >= 0.99, cover and cover.BackgroundTransparency)
	end
	-- Sitting down works as ever: the server seats you, the table's camera takes over, Leave gives
	-- your character back.
	local salon
	for _, m in CollectionService:GetTagged("MaisonTable") do
		if m:GetAttribute("Room") == "salon" and salon == nil then
			salon = m
		end
	end
	serverSays("Table", { op = "seated", table = salon:GetAttribute("TableId"), room = "salon", mode = "room" })
	advance(2)
	check(where .. ": sitting at a table frames it", camera.CameraType == roblox.Enum.CameraType.Scriptable and controls.enabled == false)
	serverSays("Table", { op = "left" })
	advance(3)
	check(where .. ": leaving the table gives your character back", camera.CameraType == roblox.Enum.CameraType.Custom and controls.enabled == true)
	check(where .. ": no errors", #errors == 0, errors[1])
	SNAPSHOT.write()
	print(string.format("%s: %d passed, %d failed", MODE, passed, failed))
	process.exit(if failed > 0 then 1 else 0)
end
check("the screen layers exist", playerGui:FindFirstChild("MaisonPanels") ~= nil and playerGui:FindFirstChild("MaisonHud") ~= nil)
check("controls are off before Play", controls.enabled == false)
check("the camera drifts under the title", camera.CameraType == roblox.Enum.CameraType.Scriptable)
do
	-- (Build 123) The opening cutscene: Skip in plain sight from the first moment; the Home
	-- Screen's words wait under it; the black thins to the house moving behind the title, between
	-- two black bars; Skip goes straight to the Home Screen, with no black in between.
	local IntroM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Intro")
	local cut = playerGui.MaisonIntro:FindFirstChild("Cutscene")
	local skip = cut and cut:FindFirstChild("Skip")
	check("Build 123: the opening cutscene shows a Skip key from the first moment (0.3 s)", IntroM.playing() and skip ~= nil and skip:IsA("TextButton") and skip.TextTransparency < 0.1 and IntroM.SKIP_FROM <= 0.3, skip and skip.TextTransparency)
	local layout = find(playerGui, function(d)
		return d.Name == "Layout" and d.Parent ~= nil and d.Parent.Name == "Title"
	end)
	check("...the Home Screen's words wait under it (nothing over the film)", layout ~= nil and layout.Visible == false)
	local cover = playerGui.MaisonIntro:FindFirstChild("Cover")
	for _ = 1, 50 do
		if cover and math.abs(cover.BackgroundTransparency - IntroM.THIN_COVER) < 0.03 then
			break
		end
		advance(0.1)
	end
	check("...then the black thins to show the house behind the title (its camera already moving)", cover ~= nil and math.abs(cover.BackgroundTransparency - IntroM.THIN_COVER) < 0.03 and camera.CameraType == roblox.Enum.CameraType.Scriptable, cover and cover.BackgroundTransparency)
	advance(0.6)
	check("...between two black bars, BECOME THE RICHEST GUEST over it", cut ~= nil and cut:FindFirstChild("BarTop") ~= nil and cut.BarTop.Position.Y.Offset > 0 and cut.BarFoot.Position.Y.Offset < 0 and textOnScreen("RICHEST GUEST") ~= nil)
	snapshot("cutscene")
	if skip then
		signalOf(skip, "Activated"):Fire()
	end
	advance(0.8)
	check("...Skip ends it at once, straight into the Home Screen with no black between", not IntroM.playing() and IntroM.skipped == true and (cut == nil or cut.Parent == nil) and cover ~= nil and cover.Visible == false and layout ~= nil and layout.Visible == true)
	advance(1)
	check("...whose words come up over the same moving shot", textOnScreen("YOUR FIRST FORTUNE STARTS HERE") ~= nil and textOnScreen("BECOME THE") ~= nil and camera.CameraType == roblox.Enum.CameraType.Scriptable)
	snapshot("home-after-cutscene")
end

serverSays("Guest", {
	op = "welcome",
	firstVisit = true,
	guide = true,
	displayName = "Ada",
	settings = {},
	overrides = {},
	nights = 1,
	gilt = 0,
	best = { salon = 0, velvet = 0, obsidian = 0, midnight = 0 },
	registered = 0,
	saved = false,
	unlocked = { midnight = false },
	tried = { luxe = false, basement = false, executive = false, gala = false, island = false },
	nightly = { played = false, score = 0, grade = "" },
})
advance(12)
check("the title shows PLAY NOW", textOnScreen("Play now") ~= nil)
check("on the title, W/A/S/D count as Play (nobody is left watching)", actions.MaisonWalkToPlay ~= nil)
check("no errors through the intro and title", #errors == 0, errors[1])

-- The Home Screen (Build 80): WELCOME TO MAISON NOIR over a walk through the house, the guest's own
-- figures, and the keys.
do
	local TitleM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Title")
	local RootH = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	LocalPlayer:SetAttribute("Gilt", 40350)
	LocalPlayer:SetAttribute("Gems", 120)
	LocalPlayer:SetAttribute("Level", 24)
	for _, a in { "Gilt", "Gems", "Level" } do
		signalOf(LocalPlayer, "attr:" .. a):Fire()
	end
	advance(0.3)
	local VoiceH = module("ReplicatedStorage", "Shared", "Voice").Home
	local function key(text)
		return find(playerGui, function(d)
			return d:IsA("TextButton") and norm(d.Text) == norm(text) and d.Visible ~= false and (d.Parent == nil or not d.Parent:IsA("GuiObject") or (d.Parent :: any).Visible ~= false)
		end)
	end
	local function shown(name)
		local title = find(playerGui, function(d)
			return d.Name == "Title" and d:IsA("Frame") and d:FindFirstChild("Layout") ~= nil
		end)
		local f = title and find(title, function(d)
			return d.Name == name and d:IsA("GuiObject")
		end)
		return f ~= nil and f.Visible ~= false
	end
	-- (Build 149) A brand-new guest: one promise, the title, one line, PLAY NOW, and nothing else.
	check("Build 149: the Home Screen's promise for a new guest: YOUR FIRST FORTUNE STARTS HERE, BECOME THE RICHEST GUEST", TitleM.isShowing() and textOnScreen(VoiceH.promiseNew) ~= nil and textOnScreen("BECOME THE") ~= nil and textOnScreen("Maison Noir") == nil)
	check("...one supporting line: what the game is", textOnScreen(VoiceH.line) ~= nil)
	check("...PLAY NOW, alone: no purse, no Shop / How to play / Leaderboard, no captions, no ticker", key(VoiceH.play) ~= nil and not shown("Purse") and not shown("More") and not shown("NowShowing") and not shown("Ticker"))
	snapshot("home-new")
	-- A returning guest: their Gilt and level (never Gems here), and the other keys.
	local StateH = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	StateH.guest.firstVisit = false
	TitleM.refresh()
	advance(0.3)
	check("...a returning guest: YOUR FORTUNE IS WAITING, their own Gilt and level, live (Gems belong to the shop)", textOnScreen(VoiceH.promise) ~= nil and textOnScreen("40,350") ~= nil and textOnScreen("LV 24") ~= nil and shown("Purse") and textOnScreen("120") == nil)
	check("...PLAY NOW, the Shop, How to play and the Leaderboard", key(VoiceH.play) ~= nil and key("Shop") ~= nil and key("How to play") ~= nil and key("Leaderboard") ~= nil)
	local names = {}
	for _, shot in TitleM.shots() do
		names[shot.name] = true
	end
	local function showing(): string?
		local room = find(playerGui, function(d)
			return d:IsA("TextLabel") and d.Name == "Room" and d.Parent and d.Parent.Name == "NowShowing"
		end)
		return room and room.Text or nil
	end
	-- (Build 95) With the old Ballroom room not built (the game as it is), the walk never films its
	-- empty air: the Grand Ballroom's hall instead, and Steal a Luxe's courtyard, the house's games.
	do
		local cfgB = module("ReplicatedStorage", "Shared", "Config").data.Ballroom
		local AttractionsM = module("ReplicatedStorage", "Shared", "Attractions")
		local LayoutT = module("ReplicatedStorage", "Shared", "Layout")
		local was = cfgB.room
		cfgB.room = false
		local live = TitleM.shots()
		cfgB.room = was
		local byName, intoOld = {}, false
		for _, shot in live do
			byName[shot.name] = shot
			local fromP, toP = shot.from.Position, shot.to.Position
			if LayoutT.zoneAt(fromP) == "ballroom" or LayoutT.zoneAt(toP) == "ballroom" or LayoutT.zoneAt(shot.at) == "ballroom" then
				intoOld = true
			end
		end
		check("Build 95: the Home Screen's walk doesn't film the old Ballroom room, which isn't built", not intoOld and byName["THE BALLROOM"] == nil)
		local luxe, gala = byName["STEAL A LUXE"], byName["THE GRAND BALLROOM"]
		check("...it shows the house's games: Steal a Luxe and the Grand Ballroom, each from inside its own place", luxe ~= nil and gala ~= nil and AttractionsM.areaAt(luxe.from.Position) == "luxe" and AttractionsM.areaAt(luxe.to.Position) == "luxe" and AttractionsM.areaAt(gala.from.Position) == "gala" and AttractionsM.areaAt(gala.to.Position) == "gala")
		check("...the Foyer still first (where Play leads), Steal a Luxe next", live[1].name == "THE FOYER" and live[2].name == "STEAL A LUXE")
	end
	local first = showing()
	check("...and the room the camera is showing, named", first ~= nil and names[first] == true, first)
	check("...the camera itself in the house (its own shot, not the guest's)", camera.CameraType == roblox.Enum.CameraType.Scriptable)
	snapshot("home")
	advance(10)
	local second = showing()
	check("...and walking on through the house, room by room", second ~= nil and second ~= first and names[second] == true, first, second)
	check("the Shop opens over the Home Screen", press("Shop") and (advance(1) or true) and RootH.isOpen("Boutique"))
	RootH.close()
	advance(0.8)
	check("...and closes back to it", TitleM.isShowing() and not RootH.isOpen())
	-- (Back to a brand-new guest for the rest of the run: the first visit's flow is what follows.)
	StateH.guest.firstVisit = true
	TitleM.refresh()
	advance(0.3)
	check("...and a new guest's Home Screen again once the house says so", textOnScreen(VoiceH.promiseNew) ~= nil and not shown("More"))
end

---------------------------------------------------------------------------------------------------
-- 2. Play: the camera hands over and the guest can walk
---------------------------------------------------------------------------------------------------
local pressed = press("Play now")
check("PLAY NOW can be pressed", pressed)
advance(3)
check("controls are on after Play", controls.enabled == true)
check("the walking camera is Roblox's own follow camera", camera.CameraType == roblox.Enum.CameraType.Custom, tostring(camera.CameraType))
check("the camera follows the guest", camera.CameraSubject == humanoid)
check("walking speed is set", humanoid.WalkSpeed == Config.data.Movement.walkSpeed, humanoid.WalkSpeed)
check("Shift runs", (function()
	local action = actions.MaisonRun
	if not action then
		return false
	end
	action.fn("MaisonRun", roblox.Enum.UserInputState.Begin, { KeyCode = roblox.Enum.KeyCode.LeftShift })
	local running = humanoid.WalkSpeed == Config.data.Movement.runSpeed
	action.fn("MaisonRun", roblox.Enum.UserInputState.End, { KeyCode = roblox.Enum.KeyCode.LeftShift })
	return running and humanoid.WalkSpeed == Config.data.Movement.walkSpeed
end)())
check("a first visit: no floating key over the screen (Play, top right, opens the attractions)", textOnScreen("Show me the attractions") == nil and textOnScreen("Straight to the table") == nil)
-- (Build 125) A brand-new guest's first seconds hold the goal card: the gift comes first.
check("Build 125: just after Play, a new guest's goal card waits (WELCOME is first)", textOnScreen("Play Steal a Luxe") == nil and textOnScreen("Take a seat at any table in the Salon") == nil)
check("Build 121: the card stays calm, two lines (no how-to line under it)", textOnScreen("Tap Take me there: it walks you in.") == nil)
check("no errors after Play", #errors == 0, errors[1])

;(function()
	-- (Build 125) How much listens every frame (printed, not checked: a number to watch between builds).
	local hb, rs = 0, 0
	for _, h in heartbeat.handlers do
		hb += if h.live then 1 else 0
	end
	for _, h in renderStepped.handlers do
		rs += if h.live then 1 else 0
	end
	print(string.format("per-frame listeners just after Play: %d on Heartbeat, %d on RenderStepped", hb, rs))
	renderStepped.atPlay = rs + hb
end)()

-- The welcome: WELCOME and the guest's name on their own screen (a first evening: a line about the
-- Concierge), then a gold arrow to the Concierge, who shows new guests round.
do
	local State = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	local Welcome = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Welcome")
	local Guide = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "ConciergeGuide")
	local function spelled(gui)
		local word = gui and gui:FindFirstChild("Word", true)
		if not word then
			return ""
		end
		local letters = {}
		for _, l in word:GetChildren() do
			if l:IsA("TextLabel") then
				table.insert(letters, l)
			elseif l:IsA("Frame") and l.Name == "Gap" then
				table.insert(letters, { LayoutOrder = l.LayoutOrder, Text = " " })
			end
		end
		table.sort(letters, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		local out = ""
		for _, l in letters do
			out ..= l.Text
		end
		return out
	end
	local function sameSize(gui)
		local word = gui and gui:FindFirstChild("Word", true)
		local size
		for _, l in (word and word:GetChildren() or {}) do
			if l:IsA("TextLabel") then
				if l.TextScaled or (size and l.TextSize ~= size) then
					return false
				end
				size = l.TextSize
			end
		end
		return size ~= nil
	end
	local welcomeGui = playerGui:FindFirstChild("MaisonWelcome")
	check("a new guest is welcomed on their own screen: WELCOME and their name", welcomeGui ~= nil and spelled(welcomeGui) == "WELCOME" and textOnScreen("ADA") ~= nil, spelled(welcomeGui))
	check("...every letter lit, the same size, in gold", sameSize(welcomeGui) and (function()
		for _, l in welcomeGui.Welcome.Word:GetChildren() do
			if l:IsA("TextLabel") and (l.TextTransparency > 0.01 or not l:FindFirstChild("Metal")) then
				return false
			end
		end
		return true
	end)())
	check("...and on a first evening, one thing to do first: the first heist (Build 149: the gift comes with the first haul)", textOnScreen("Your first heist is ready") ~= nil and textOnScreen("A gift from the house is waiting") == nil and textOnScreen("Press House Tour for a walk round the house") == nil)
	check("Build 102: its kicker is the game's name, never Maison Noir", textOnScreen("BECOME THE RICHEST GUEST") ~= nil and textOnScreen("MAISON  NOIR") == nil)
	check("...drawn on this guest's screen only (their own PlayerGui; the ring of light in their own camera)", welcomeGui and welcomeGui.Parent == playerGui)
	;(function()
		-- (Build 125) One thing at a time: while the gift waits, no "next" goal card beside it and
		-- no Friend Boost card either.
		local goalCard = find(playerGui, function(d)
			return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud" and d.Visible
		end)
		local boost = find(playerGui, function(d)
			return d.Name == "FriendBooster" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud" and d.Visible
		end)
		check("Build 125: while WELCOME is up, no goal card and no Friend Boost card beside it", goalCard == nil and boost == nil, goalCard and goalCard:GetFullName(), boost and boost:GetFullName())
		local pill = find(playerGui, function(d)
			return d.Name == "HotSpotPill" and d:IsA("GuiObject") and d.Visible
		end)
		check("Build 126: ...and the Hot Spot pill waits too (it showed behind WELCOME)", pill == nil)
	end)()
	advance(1)
	snapshot("welcome")

	-- The Concierge at the lectern, as the server's rig arrives on this screen; the guest across the
	-- Foyer, where new guests spawn.
	local home = Vector3.new(9, 3, 4.2) * GRAND()
	local cg = Instance.new("Model")
	cg.Name = "Concierge"
	cg:SetAttribute("Staff", "Concierge")
	local croot = Instance.new("Part")
	croot.Name = "HumanoidRootPart"
	croot.Size = Vector3.new(2, 2, 1)
	croot.CFrame = CFrame.new(home + Vector3.new(0, 3, 0))
	croot.Parent = cg
	local chead = Instance.new("Part")
	chead.Name = "Head"
	chead.Size = Vector3.new(1, 1, 1)
	chead.CFrame = CFrame.new(home + Vector3.new(0, 4.5, 0))
	chead.Parent = cg
	local speak = Instance.new("ProximityPrompt")
	speak.Name = "SpeakPrompt"
	speak.Parent = chead
	cg.PrimaryPart = croot
	cg.Parent = workspace
	local was, camWas = root.Position, camera.CFrame
	local function moveGuest(p)
		root.CFrame = CFrame.new(p)
		root.Position = p
	end
	local spawnAt = Vector3.new(-20, 6, 12) * GRAND()
	moveGuest(spawnAt)
	advance(2.5)
	-- (Build 102) No forced onboarding: no arrow by itself, no Start here, no tour pushed. The HOUSE
	-- TOUR key is there, and on a first visit the gold hand points at it for exactly 14 seconds.
	check("Build 102: a first visit: no arrow to the Concierge by itself, no Start here", not Guide.active() and textOnScreen("Meet the Concierge") == nil and textOnScreen("Start here") == nil)
	do
		local HandM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GuideHand")
		local DockM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "QuickDock")
		local tourKey = DockM.tourTarget()
		;(function()
		local RootF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
		local FirstStepsF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FirstSteps")
		local HeistGuideF = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "HeistGuide")
		local LuxeHudF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "LuxeHud")
		local HaulF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HaulResults")
		local VoiceF = module("ReplicatedStorage", "Shared", "Voice")
		-- (Build 149) Heist first: before the first haul, the house HUD is calm, one gold marker
		-- leads to Steal a Luxe, and the goal card says the same with Take me there.
		local function held(o: Instance?): boolean
			return o ~= nil and o.Parent ~= nil and o.Parent.Name == "CalmHold" and (o.Parent :: any).Visible == false
		end
		-- (After the WELCOME banner: the goal card waits for it, one thing at a time. Its own line,
		-- not its title: WELCOME's line names the first heist too.)
		for _ = 1, 30 do
			if textOnScreen(VoiceF.FirstSteps.heist) ~= nil then
				break
			end
			advance(0.5)
		end
		local shopKey = find(playerGui, function(d)
			return d.Name == "ShopKey" and d:IsA("TextButton")
		end)
		local dockFrame = find(playerGui, function(d)
			return d.Name == "QuickDock" and d:IsA("Frame")
		end)
		check("Build 149: before the first heist, a new guest's house HUD is calm: House Tour held back", RootF.calm() and held(tourKey), tourKey and tourKey.Parent and tourKey.Parent.Name)
		check("...the dock held back", held(dockFrame), dockFrame and dockFrame.Parent and dockFrame.Parent.Name)
		check("...the Shop key held back", held(shopKey), shopKey and shopKey.Parent and shopKey.Parent.Name)
		local gilt = find(playerGui, function(d)
			return d.Name == "GiltBar" and d:IsA("Frame")
		end)
		local objective = find(playerGui, function(d)
			return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud"
		end)
		check("...what stays: the Gilt bar, the goal card and the top keys", gilt ~= nil and gilt.Parent ~= nil and gilt.Parent.Name == "MaisonHud" and objective ~= nil and objective.Visible and textOnScreen(VoiceF.FirstSteps.heist) ~= nil and textOnScreen(VoiceF.FirstSteps.heistKey) ~= nil)
		local marker = find(camera, function(d)
			return d.Name == "MaisonHeistGuide" and d:IsA("BasePart")
		end) or find(workspace, function(d)
			return d.Name == "MaisonHeistGuide" and d:IsA("BasePart")
		end)
		local sign = marker and marker:FindFirstChild("Sign")
		local plate = sign and sign:FindFirstChild("Plate")
		local signName = plate and plate:FindFirstChild("Name")
		check("...one gold marker: YOUR FIRST HEIST · STEAL A LUXE, seen through walls, over the Luxe Lounge's door", HeistGuideF.active() and marker ~= nil and sign ~= nil and sign.AlwaysOnTop == true and signName ~= nil and signName.Text == "STEAL A LUXE" and (marker.CFrame.Position - HeistGuideF.targetFor(root.Position)).Magnitude < 0.5, marker and marker:GetFullName())
		advance(1)
		snapshot("first-heist")
		local wentIn = sentOps("Travel", "go")
		check("...Take me there on the goal card heads straight for Steal a Luxe", press(VoiceF.FirstSteps.heistKey) and (advance(0.3) or true) and sentOps("Travel", "go") == wentIn + 1)
		-- The first haul banked (the heist's screen hears it), its results claimed.
		LuxeHudF.on({ op = "banked", worth = 900, base = 900, bonus = 0, gilt = 180, pieces = { { id = "pearls", name = "Pearl Necklace", glyph = "📿", rarity = "Common", worth = 260, gilt = 52 } }, brainrots = {}, record = true, first = true, fresh = 1, collected = 1, total = 40, sets = {}, jobs = {}, nextGoal = { kind = "bag", pieces = 4, price = 15000 } })
		local waitedR = 0
		while not HaulF.isOpen() and waitedR < 12 do
			advance(0.5)
			waitedR += 0.5
		end
		check("Build 149: the first haul: YOUR FIRST FORTUNE, its Gilt and pieces, and what's next", HaulF.isOpen() and textOnScreen(VoiceF.HaulResults.first) ~= nil and textOnScreen("Pearl Necklace") ~= nil and textOnScreen("A bigger bag") ~= nil, waitedR)
		check("...the marker's job is done, and the calm holds until CLAIM", not HeistGuideF.active() and RootF.calm())
		advance(1.5)
		snapshot("first-haul-results")
		check("...CLAIM", press(VoiceF.HaulResults.claim))
		advance(1)
		check("...claimed: the house HUD unfolds, everything back where it was", not RootF.calm() and tourKey ~= nil and tourKey.Parent ~= nil and tourKey.Parent.Name ~= "CalmHold" and FirstStepsF.state().rewarded == true)
		-- (The rest of this run plays the order of goals as it was: the record the goal card reads
		-- is put back to no haul. The first steps keep theirs.)
		if State.guest and type(State.guest.luxe) == "table" then
			State.guest.luxe.hauls = 0
		end
		module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Objective").refresh()
		advance(0.5)
		end)()
		check("Build 102: the HOUSE TOUR key is there for everyone", tourKey ~= nil and tourKey.Name == "HouseTourKey" and textOnScreen("HOUSE TOUR") ~= nil)
		local waited = 0
		while not HandM.active() and waited < 40 do
			advance(0.5)
			waited += 0.5
		end
		check("Build 102: ...a new guest's gold hand points at it", HandM.active() and HandM.target() == tourKey, waited)
		snapshot("house-tour-hand")
		advance(13.4)
		check("...still pointing just before 14 seconds", HandM.active() and HandM.target() == tourKey)
		advance(1)
		check("...and gone by itself at 14 seconds", not HandM.active())
		-- (No gift offered here: the first steps let go by the clock, and the card comes.)
		check("what's next, while walking: an attraction to try, Steal a Luxe first", textOnScreen("Play Steal a Luxe") ~= nil and textOnScreen("Take a seat at any table in the Salon") == nil)
		local HowM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HowToPlay")
		local realTour, toured = HowM.tour, 0
		HowM.tour = function()
			toured += 1
		end
		if tourKey then
			signalOf(tourKey, "Activated"):Fire()
		end
		advance(0.3)
		HowM.tour = realTour
		check("Build 102: pressing HOUSE TOUR starts the optional tour", toured == 1)
	end
	-- The gold arrow to the Concierge still works when something asks for it (it never starts by
	-- itself any more).
	Guide.start()
	advance(0.5)
	check("asked for, the gold arrow to the Concierge is up", Guide.active())
	local bb = playerGui:FindFirstChild("MaisonConciergeGuide")
	check("over the Concierge: THE CONCIERGE, follow the gold arrow to him, and a chevron", bb ~= nil and bb.Adornee == chead and bb.AlwaysOnTop == true and textOnScreen("Follow the gold arrow to him") ~= nil and bb:FindFirstChild("Chevron") ~= nil)
	check("the card under the keys says the same: talk to the Concierge", textOnScreen("Talk to the Concierge") ~= nil)
	-- (Build 98) Wandered far from him while the arrow is up: a quiet note to head back.
	moveGuest(home + Vector3.new(160, 3, 0))
	advance(1.5)
	check("Build 98: wandered far from the Concierge: a quiet note to head back to him", textOnScreen("The Concierge is by the front door") ~= nil and Guide.active())
	advance(6)
	moveGuest(spawnAt)
	advance(1)
	-- His key says what to pick, for a guest still new to the house.
	local PromptsM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Prompts")
	speak.ObjectText = "The Concierge"
	check("Build 102: the Concierge's key says what it always says (no tour pushed)", PromptsM.actionFor(speak) == nil)
	local folder = camera:FindFirstChild("MaisonConciergeGuide")
	local arrows = {}
	for _, p in (folder and folder:GetChildren() or {}) do
		if p:IsA("BasePart") then
			table.insert(arrows, p)
		end
	end
	check("on the floor: three gold chevrons, on this screen only (in the guest's camera)", #arrows == 6, #arrows)
	local first = folder and folder:FindFirstChild("GuideChevron1R")
	local firstL = folder and folder:FindFirstChild("GuideChevron1L")
	local toConcierge = (home - spawnAt) * Vector3.new(1, 0, 1)
	-- (The middle of the nearest chevron, between its two arms.)
	local middle = first and firstL and (first.CFrame.Position + firstL.CFrame.Position) / 2
	local toArrow = middle and (middle - spawnAt) * Vector3.new(1, 0, 1)
	check("...pointing the way to the Concierge", toArrow ~= nil and toConcierge.Unit:Dot(toArrow.Unit) > 0.999 and toArrow.Magnitude > 1.5 and toArrow.Magnitude < 4, toArrow and toConcierge.Unit:Dot(toArrow.Unit))
	local feetY = spawnAt.Y - humanoid.HipHeight - root.Size.Y / 2
	check("...lit, at the guest's feet", first ~= nil and first.Transparency < 0.7 and math.abs(first.CFrame.Position.Y - feetY) < 0.2, first and first.CFrame.Position.Y)
	-- The Concierge behind the camera: an arrow at the screen's edge; in view, it steps aside.
	local edge = playerGui:FindFirstChild("MaisonGuideEdge")
	camera.CFrame = CFrame.lookAt(spawnAt + Vector3.new(0, 6, 0), spawnAt + Vector3.new(0, 6, 0) - toConcierge)
	advance(0.1)
	check("the Concierge out of view: an arrow at the screen's edge points the way", edge ~= nil and edge.Arrow.Visible == true and edge.Label.Visible == true)
	camera.CFrame = CFrame.lookAt(spawnAt + Vector3.new(0, 6, 0), home + Vector3.new(0, 4, 0))
	advance(0.1)
	check("...and in view, the edge arrow steps aside", edge ~= nil and edge.Arrow.Visible == false)
	-- Close by: the floor arrows go, and the line says how to talk.
	moveGuest(home + Vector3.new(0, 3, 9))
	advance(0.2)
	local lit = 0
	for _, p in arrows do
		if p.Transparency < 1 then
			lit += 1
		end
	end
	-- (Said for the guest's own hands: Press E with a keyboard, Tap on a touch screen.)
	check("close to the Concierge: what to pick, and the floor arrows go", textOnScreen(if DEVICE.touch then "Tap Show me the house" else "Press E: Show me the house") ~= nil and lit == 0, lit)
	-- Speaking to the Concierge: done, for good.
	services.ProximityPromptService.PromptTriggered:Fire(speak)
	advance(1)
	check("speaking to the Concierge: the arrow is done", not Guide.active() and playerGui:FindFirstChild("MaisonConciergeGuide") == nil and camera:FindFirstChild("MaisonConciergeGuide") == nil and playerGui:FindFirstChild("MaisonGuideEdge") == nil)
	check("...and doesn't come back", Guide.start() == false and not Guide.active())
	advance(4)
	check("the welcome goes by itself after a few seconds, with its ring of light", playerGui:FindFirstChild("MaisonWelcome") == nil and camera:FindFirstChild("MaisonWelcomeRing") == nil and root:FindFirstChild("MaisonWelcomeSparkles") == nil)
	cg:Destroy()
	moveGuest(was)
	camera.CFrame = camWas

	-- A returning guest: WELCOME BACK, and no arrow.
	Welcome.show("Ben", false)
	advance(2)
	local back = playerGui:FindFirstChild("MaisonWelcome")
	check("a returning guest: WELCOME BACK and their name", back ~= nil and spelled(back) == "WELCOME BACK" and textOnScreen("BEN") ~= nil and sameSize(back), spelled(back))
	check("...without the Concierge's line", textOnScreen("The Concierge will show you round") == nil)
	snapshot("welcome-back")
	advance(2.2)
	check("...and it goes sooner", playerGui:FindFirstChild("MaisonWelcome") == nil)
	-- On a phone, it fits; with the Movement setting on Still, the words alone.
	camera.ViewportSize = Vector2.new(390, 844)
	signalOf(camera, "prop:ViewportSize"):Fire()
	local movement = State.settings.movement
	State.settings.movement = "Still"
	Welcome.show("Ada", true)
	advance(2)
	local phone = playerGui:FindFirstChild("MaisonWelcome")
	local holder = phone and phone:FindFirstChild("Welcome")
	local letters, width = 0, 0
	for _, l in (holder and holder.Word:GetChildren() or {}) do
		if l:IsA("TextLabel") then
			letters += 1
			width = l.TextSize
		end
	end
	check("on a phone the word fits across the screen", letters == 7 and width * 7 * 1.2 <= 390 - 40, width)
	local flew = 0
	for _, d in (holder and holder:GetDescendants() or {}) do
		if d.Name == "Spark" or d.Name == "Mote" then
			flew += 1
		end
	end
	check("with Movement on Still: no sparks, no sweep", flew == 0 and holder ~= nil and holder.Sweep.Glint.Visible == false, flew)
	check("...and the line about the Concierge wraps rather than shrinking", holder ~= nil and holder.Line.TextWrapped == true and holder.Line.Size.Y.Offset >= 30)
	snapshot("welcome-phone")
	State.settings.movement = movement
	advance(6)
	camera.ViewportSize = DEVICE.size
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.5)
	check("no errors in the welcome", #errors == 0, errors[1])
end

-- (Build 121) Don't miss: once a visit, when the screen is clear after the welcome, one calm card
-- with the Grand Auction's star lot and the season's limited brainrot, each a key straight there.
do
	local RootD = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	for _ = 1, 120 do
		if RootD.isOpen("Drops") then
			break
		end
		advance(0.5)
	end
	check("Build 121: the Don't miss card comes up by itself once the screen is clear", RootD.isOpen("Drops") and textOnScreen("Don't miss") ~= nil)
	check("...the auction's one-of-one lot, with a Bid key straight there", textOnScreen("GRAND AUCTION  ·  ONE OF ONE") ~= nil and textOnScreen("Bid") ~= nil)
	snapshot("drops-card")
	press("Close")
	advance(1)
	check("...Close puts it away", RootD.isOpen("Drops") == false)
	advance(120)
	check("...and it doesn't come back this visit", RootD.isOpen("Drops") == false)
end

-- The Satchel (Build 80): the hotbar out in play; the Suite's pistol, used anywhere else, says
-- where it works; a brainrot from the squad, used, asks the server to flex it (once in three
-- seconds); and the flex the server sends back pops up over the guest's head.
do
	local backpack = LocalPlayer.Backpack
	local coreGui = services.StarterGui.shown
	advance(0.5)
	check("Build 100: Roblox's hotbar stays away; one gold Satchel key in play instead", coreGui["Enum.CoreGuiType.Backpack"] ~= true and find(playerGui, function(d)
		return d.Name == "SatchelKey" and d.Visible
	end) ~= nil, tostring(coreGui["Enum.CoreGuiType.Backpack"]))
	local function tool(key, kind, id, name)
		local t = Instance.new("Tool")
		t.Name = name
		t:SetAttribute("SatchelKey", key)
		t:SetAttribute("SatchelKind", kind)
		t:SetAttribute("SatchelId", id)
		t.Parent = backpack
		signalOf(backpack, "ChildAdded"):Fire(t)
		return t
	end
	local pistol = tool("gear:sidearm", "gear", "sidearm", "Stun Pistol")
	local rot = tool("flex:croissantino", "flex", "croissantino", "Croissantino")
	advance(0.3)
	signalOf(pistol, "Activated"):Fire()
	advance(0.3)
	check("the old Stun Pistol, used (Build 115): it says it is retired, the heist is won by stealth", textOnScreen("won by stealth, not a pistol") ~= nil)
	check("...and no shot is sent", (function()
		for _, s in sent do
			if s.remote == "AttractionFire" then
				return false
			end
		end
		return true
	end)())
	local before = #sent
	signalOf(rot, "Activated"):Fire()
	signalOf(rot, "Activated"):Fire()
	local asks = {}
	for i = before + 1, #sent do
		if sent[i].remote == "Satchel" then
			table.insert(asks, sent[i].message)
		end
	end
	check("a brainrot, used: the server is asked to flex it, by what's in hand (once in three seconds)", #asks == 1 and asks[1].op == "flex" and asks[1].key == "flex:croissantino", #asks)
	serverSays("Satchel", { op = "flex", userId = 1, id = "croissantino", name = "Gold Croissantino", rarity = "Rare", glyph = "🥐", mut = "gold" })
	advance(0.5)
	local flex = find(playerGui, function(d)
		return d:IsA("BillboardGui") and d.Name == "Flex"
	end)
	check("the flex: over the guest's head, their name for it and its rarity", flex ~= nil and textOnScreen("YOU FLEXED") ~= nil and textOnScreen("Gold Croissantino") ~= nil and textOnScreen("GOLD · RARE") ~= nil)
	advance(3.5)
	check("...and gone a few seconds later", find(playerGui, function(d)
		return d:IsA("BillboardGui") and d.Name == "Flex"
	end) == nil)
	pistol:Destroy()
	rot:Destroy()
	signalOf(backpack, "ChildRemoved"):Fire()
	advance(0.5)
	check("no errors with the Satchel", #errors == 0, errors[1])
end

-- The Black Card on the lectern: not there until it's offered, and never in a guest's first minutes.
local blackCard = CollectionService:GetTagged("BlackCardLectern")[1]
check("the lectern holds the Black Card", blackCard ~= nil)
check("while it isn't offered, the card isn't there", blackCard.LocalTransparencyModifier == 1 and blackCard:FindFirstChildOfClass("ProximityPrompt").Enabled == false)
workspace:SetAttribute("BlackCardOffered", true)
signalOf(workspace, "attr:BlackCardOffered"):Fire()
advance(0.2)
check("offered: the card lies on the lectern", blackCard.LocalTransparencyModifier == 0 and blackCard:FindFirstChildOfClass("ProximityPrompt").Enabled == true)
LocalPlayer:SetAttribute("Quiet", true)
advance(0.2)
check("a guest's first minutes: the card isn't there", blackCard.LocalTransparencyModifier == 1)
LocalPlayer:SetAttribute("Quiet", nil)
advance(0.2)

---------------------------------------------------------------------------------------------------
-- 3. The Concierge speaks, with choices
---------------------------------------------------------------------------------------------------
serverSays("Dialogue", { op = "say", speaker = "THE CONCIERGE", line = "Good evening. The tables are set.", choices = { { id = "room", text = "Take me to a room" }, { id = "bye", text = "Good night" } } })
advance(1)
check("the Concierge's line is on screen", textOnScreen("The tables are set") ~= nil)
snapshot("dialogue")
advance(4)
check("no errors in the dialogue", #errors == 0, errors[1])
-- The Concierge's tour: the Concierge walks you round the whole house, a card at every stop.
do
	local Voice = module("ReplicatedStorage", "Shared", "Voice")
	local Tour = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "Tour")
	-- The house's Concierge at the lectern, as the server's rig arrives on this screen.
	local concierge = Instance.new("Model")
	concierge.Name = "Concierge"
	concierge:SetAttribute("Staff", "Concierge")
	local croot = Instance.new("Part")
	croot.Name = "HumanoidRootPart"
	croot.Size = Vector3.new(2, 2, 1)
	-- (At the lectern, in the grown house.)
	local home = Vector3.new(9, 3, 4.2) * GRAND()
	croot.CFrame = CFrame.new(home + Vector3.new(0, 3, 0))
	croot.Parent = concierge
	local chead = Instance.new("Part")
	chead.Name = "Head"
	chead.Size = Vector3.new(1, 1, 1)
	chead.CFrame = CFrame.new(home + Vector3.new(0, 4.5, 0))
	chead.Parent = concierge
	local speak = Instance.new("ProximityPrompt")
	speak.Name = "SpeakPrompt"
	speak.Parent = chead
	-- (A hip joint, as the server's R15 rig has, to see the walk.)
	local cleg = Instance.new("Part")
	cleg.Name = "LeftUpperLeg"
	cleg.Size = Vector3.new(0.8, 1.6, 0.8)
	cleg.CFrame = CFrame.new(home + Vector3.new(-0.5, 1.6, 0))
	cleg.Parent = concierge
	local chip = Instance.new("Motor6D")
	chip.Name = "LeftHip"
	chip.Part0 = croot
	chip.Part1 = cleg
	chip.C0 = CFrame.new(-0.5, -0.6, 0)
	chip.Parent = cleg
	local chum = Instance.new("Humanoid")
	chum.HipHeight = 2
	chum.Parent = concierge
	concierge.PrimaryPart = croot
	concierge.Parent = workspace
	local was = root.Position
	local function moveGuest(p: Vector3)
		root.CFrame = CFrame.new(p)
		root.Position = p
	end
	moveGuest(Vector3.new(9, 5, 12) * GRAND())
	serverSays("Tour", { op = "start" })
	advance(1)
	local guide = workspace:FindFirstChild("MaisonTourGuide")
	check("the tour: the Concierge sets off with you (your own guide, on your screen)", guide ~= nil and guide:FindFirstChildOfClass("ProximityPrompt", true) == nil)
	check("the house's Concierge is hidden from you meanwhile", chead.LocalTransparencyModifier == 1 and speak.Enabled == false)
	check("the server knows you're on the tour", sentOps("Tour", "start") == 1)
	check("the first card: the idea (Build 97: no '1 of 20' on it)", textOnScreen(Voice.Tour[1].title) ~= nil and textOnScreen("1 of " .. #Voice.Tour) == nil)
	-- (Build 95) The first card leads with the games, the gold key; the whole house is the second.
	check("Build 98: the first card's gold key is The whole house, then End the tour (no game keys before the house is seen)", (function()
		local function keyOf(text)
			return find(playerGui, function(d)
				return d:IsA("TextButton") and norm(d.Text) == norm(text)
			end)
		end
		local w, e = keyOf(Voice.TourKeys.whole), keyOf(Voice.TourKeys.done)
		return w ~= nil and e ~= nil and w:GetAttribute("KeyKind") == "gold" and e:GetAttribute("KeyKind") ~= "gold" and w.LayoutOrder < e.LayoutOrder and keyOf(Voice.TourKeys.steal) == nil and keyOf(Voice.TourKeys.quick) == nil
	end)())
	check("...and says what the game is in one short line: steal, bank, get rich, the richest guest", string.find(Voice.Tour[1].line, "richest guest", 1, true) ~= nil and string.find(Voice.Tour[1].line, "Steal a Luxe", 1, true) ~= nil and #Voice.Tour[1].line <= 120 and textOnScreen("Steal treasure. Bank it. Grow your Fortune.") ~= nil)
	-- (Build 95) Every key on the card fits it: as many to a line as fit, the rest on a line below
	-- (in one line, the last keys ran off the card's edge and End the tour was cut off).
	check("Build 95: the tour card's keys fit the card, line by line, End the tour among them", (function()
		local DialogueM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Dialogue")
		local lines, keys = 0, 0
		for _, d in playerGui:GetDescendants() do
			if d.Name == "KeyLine" and d:FindFirstAncestor("Dialogue") then
				lines += 1
				local used, n = 0, 0
				for _, k in d:GetChildren() do
					if k:IsA("TextButton") then
						used += k.Size.X.Offset
						n += 1
					end
				end
				used += math.max(0, n - 1) * 6
				keys += n
				if used > DialogueM.keysWidth then
					return false
				end
			end
		end
		local done = find(playerGui, function(d)
			return d:IsA("TextButton") and norm(d.Text) == norm(Voice.TourKeys.done) and d.Parent ~= nil and d.Parent.Name == "KeyLine"
		end)
		return lines >= 1 and keys == 2 and done ~= nil -- (Build 98: The whole house, End the tour)
	end)())
	snapshot("tour-first")
	-- The whole house, and stay put: the Concierge waits a little way ahead rather than leaving you behind.
	press(Voice.TourKeys.whole)
	advance(6)
	local _, _, waitState, waitAt = Tour.where()
	check("the Concierge waits when you fall behind", waitState == "walking" and (waitAt - Vector3.new(9, 3, 12) * GRAND()).Magnitude < Config.data.Tour.waitBeyond + 4, waitAt)
	check("on the way: where to, a pin there, and a key to end the tour", textOnScreen("This way, to the Salon") ~= nil and textOnScreen("End the tour") ~= nil and workspace:FindFirstChild("MaisonWaypoint") ~= nil and workspace.MaisonWaypoint.Pin.Label.Text == "The Salon")
	do
		-- (Build 87: never stuck.)
		local GoldTrail = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "GoldTrail")
		local apartNow = (waitAt - Vector3.new(9, 3, 12) * GRAND()).Magnitude
		check("Build 87: hanging back, he comes back for you the way he came (not left waiting on you)", apartNow <= Config.data.Tour.resumeWithin + 2, apartNow)
		check("...a key to skip on to the stop, always", textOnScreen("Skip ahead") ~= nil)
		check("...and a gold trail on the floor from him to the stop", GoldTrail.count() >= 2 and workspace:FindFirstChild("MaisonGoldTrail") ~= nil, GoldTrail.count())
	end
	-- Follow the Concierge to every stop and read every card.
	local visited = {}
	local climbed = false
	local guideTop = 0
	local stride = 0
	local cardsSeen = 1
	local pinned, placed = 0, 0
	local i = 2
	while i <= #Voice.Tour do
		for _ = 1, 600 do
			local _, _, state, at = Tour.where()
			if state == "card" then
				break
			end
			moveGuest(at + Vector3.new(0, 2, 0))
			advance(0.1)
			if at.Y > 8 and at.Y < 18 then
				climbed = true
			end
			local gr = guide and guide:FindFirstChild("HumanoidRootPart")
			if gr then
				guideTop = math.max(guideTop, gr.CFrame.Position.Y)
			end
			local hip = guide and guide:FindFirstChild("LeftHip", true)
			if hip and state == "walking" then
				local _, _, rz = hip.C0:ToEulerAnglesXYZ()
				local rx = select(1, hip.C0:ToEulerAnglesXYZ())
				stride = math.max(stride, math.abs(rx) + math.abs(rz))
			end
		end
		local stopId, cardAt, state = Tour.where()
		visited[stopId] = true
		if state == "card" and cardAt == i and textOnScreen(Voice.Tour[i].title) ~= nil and textOnScreen(i .. " of " .. #Voice.Tour) ~= nil then
			cardsSeen += 1
		end
		local place = Voice.Tour[i].place
		if place then
			local pin = workspace:FindFirstChild("MaisonWaypoint")
			if pin and pin.Pin.Label.Text == Voice.TourPlaces[place] then
				pinned += 1
			end
			placed += 1
		end
		if Voice.Tour[i].hand == "collection" then
			local GuideHandM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GuideHand")
			local QuickDockM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "QuickDock")
			check("Build 87: on the tour's Collection card, the ringed hand points at the Collection key", GuideHandM.active() and GuideHandM.target() ~= nil and GuideHandM.target() == QuickDockM.collectionTarget() and find(playerGui, function(d)
				return d.Name == "Ring" and d.Parent and d.Parent.Name == "Hand"
			end) ~= nil)
			advance(0.1)
			do
				-- (Build 114) The Collection key has Trade beside it in the dock's row: no hand standing
				-- on Trade; the breathing ring, and the card past the end of the row with its notch.
				local layer = find(playerGui, function(d)
					return d.Name == "MaisonGuideHand"
				end)
				local hand = layer and layer:FindFirstChild("Hand")
				local notch = layer and layer:FindFirstChild("Notch")
				local card = layer and layer:FindFirstChild("Card")
				-- (Build 121) A computer's calm dock is one column: there the Collection key has no
				-- neighbour, and the hand points at it as at any other key.
				local sharesRow = DEVICE.touch == true -- (two columns on a touch screen, one on a computer)
				if sharesRow then
					check("Build 114: a key with a neighbour in its row: no hand over the neighbour, the card past the row, its notch toward the key", hand ~= nil and hand.Visible == false and notch ~= nil and notch.Visible == true and card ~= nil and card.Position.X.Offset >= 60, card and tostring(card.Position))
				else
					check("Build 121: a key alone in its row (a computer's one-column dock): the hand points at it, the card beside it", hand ~= nil and hand.Visible == true and card ~= nil and card.Visible ~= false)
				end
				check("...the card in the house's look: a NEW chip, the title, a GOT IT key", card ~= nil and card:FindFirstChild("Chip", true) ~= nil and card:FindFirstChild("GotIt", true) ~= nil and textOnScreen("GOT IT") ~= nil)
			end
			snapshot("guide-hand")
		end
		if Voice.Tour[i].attraction == "luxe" and Voice.Tour[i - 1].attraction ~= "luxe" then
			-- (Build 98) An attraction's card on the way round: Next, Back and End the tour on the card,
			-- and no Try it now (the whole house first; the last card offers every game).
			check("Build 98: an attraction's card on the way round: Next, Back, End the tour, no Try it now", find(playerGui, function(d)
				return d:IsA("TextButton") and norm(d.Text) == norm(Voice.TourKeys.try)
			end) == nil and (function()
				for _, t in { "Next", "Back", Voice.TourKeys.done } do
					local k = find(playerGui, function(d)
						return d:IsA("TextButton") and norm(d.Text) == norm(t) and d.Parent ~= nil and d.Parent.Name == "KeyLine"
					end)
					if not k then
						return false
					end
				end
				return true
			end)())
			snapshot("tour-try")
		end
		if Voice.Tour[i].title == "The Wardrobe" then
			-- Back shows the card before, where you stand (the Boutique's, at the same stop).
			press("Back")
			advance(0.3)
			check("Back shows the card before", textOnScreen(Voice.Tour[i - 1].title) ~= nil)
			press("Next")
			advance(0.3)
		end
		if i < #Voice.Tour then
			press("Next")
			advance(0.2)
		end
		i += 1
	end
	check("every card is shown, in order", cardsSeen == #Voice.Tour, cardsSeen)
	check("the tour walks the whole house: the Salon, Tonight's board, the Vault, the Boutique", visited.salon and visited.tonight and visited.vault and visited.boutique)
	check("and upstairs: the Library, the Ballroom, the Terrace, your Suite", visited.library and visited.ballroom and visited.terrace and visited.suite)
	check("the Concierge climbs the Grand Stair to the Club Floor", climbed and guideTop > 20, guideTop)
	check("walking, not gliding: the Concierge's legs swing with every step", stride > math.rad(10), math.deg(stride))
	check("each card points at its place: a gold pin with its name", placed >= 10 and pinned == placed, pinned .. " of " .. placed)
	advance(1)
	snapshot("tour")
	check("the last card offers the attractions", textOnScreen("Show me the attractions") ~= nil and textOnScreen("I'll explore") ~= nil)
	press("I'll explore")
	advance(1)
	check("Build 87: ending it, he walks back to the lectern (not gone in a blink)", Tour.homeward() and workspace:FindFirstChild("MaisonTourGuide") ~= nil and chead.LocalTransparencyModifier == 1)
	advance(Config.data.Tour.homeWithin + 1)
	check("...then your guide goes and the Concierge is back at the lectern", not Tour.homeward() and workspace:FindFirstChild("MaisonTourGuide") == nil and chead.LocalTransparencyModifier == 0 and speak.Enabled == true)
	check("the pin goes with it", workspace:FindFirstChild("MaisonWaypoint") == nil)
	check("and the server hears it's over", sentOps("Tour", "end") == 1)
	-- Wandering off ends it too, kindly.
	moveGuest(Vector3.new(9, 5, 12) * GRAND())
	serverSays("Tour", { op = "start" })
	advance(1)
	-- (Build 87) Skip ahead: on to the stop at once, the card wherever you are.
	press(Voice.TourKeys.whole)
	advance(0.5)
	press("Skip ahead")
	advance(0.3)
	local skipStop, skipCard, skipState = Tour.where()
	check("Build 87: Skip ahead takes you on to the next stop's card at once", skipState == "card" and skipCard == 2 and skipStop == Voice.Tour[2].stop and textOnScreen(Voice.Tour[2].title) ~= nil, skipState)
	moveGuest(Vector3.new(0, 5, -200))
	advance(45)
	check("a guest who wanders off has left the tour", Tour.active() == false)
	advance(Config.data.Tour.homeWithin + 1)
	check("...and he's walked back to the lectern", workspace:FindFirstChild("MaisonTourGuide") == nil and chead.LocalTransparencyModifier == 0)
	-- (Build 118) The HOUSE TOUR key itself, not a stand-in: pressing it takes the guest to the
	-- Concierge, and the tour begins with his first words. (The owner found the key not working
	-- after the new guest's tour had replaced what it did.)
	do
		moveGuest(Vector3.new(9, 5, 12) * GRAND())
		advance(1)
		local DockE = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "QuickDock")
		local keyE = DockE.tourTarget()
		check("Build 118: the HOUSE TOUR key is up for a guest in the house", keyE ~= nil and keyE.Visible == true and textOnScreen("HOUSE TOUR") ~= nil)
		local startsWas, endsWas = sentOps("Tour", "start"), sentOps("Tour", "end")
		if keyE then
			signalOf(keyE, "Activated"):Fire()
		end
		advance(3)
		check("Build 118: pressing it for real: the tour begins, with the Concierge's first words", Tour.active() and textOnScreen(Voice.Tour[1].title) ~= nil)
		check("...the Concierge sets off with them, and the server knows it began", workspace:FindFirstChild("MaisonTourGuide") ~= nil and sentOps("Tour", "start") == startsWas + 1)
		press(Voice.TourKeys.done)
		advance(Config.data.Tour.homeWithin + 1)
		check("...and it can be ended at once: back to the lectern, and the server told", not Tour.active() and chead.LocalTransparencyModifier == 0 and sentOps("Tour", "end") == endsWas + 1)
	end
	-- (A tour asked for while he's still walking home: he's simply there to start again.)
	moveGuest(Vector3.new(9, 5, 12) * GRAND())
	serverSays("Tour", { op = "start" })
	advance(1)
	press("End the tour")
	advance(0.5)
	serverSays("Tour", { op = "start" })
	advance(1)
	check("...a tour asked for while he's on his way back starts at once, with one guide", Tour.active() and #(function()
		local n = {}
		for _, c in workspace:GetChildren() do
			if c.Name == "MaisonTourGuide" then
				table.insert(n, c)
			end
		end
		return n
	end)() == 1)
	press("End the tour")
	advance(Config.data.Tour.homeWithin + 1)
	-- (Build 98) The whole house first: no key to a game on the way round; the last card offers
	-- the attractions to choose from.
	do
		moveGuest(Vector3.new(9, 5, 12) * GRAND())
		serverSays("Tour", { op = "start" })
		advance(1)
		check("Build 98: the whole house is the first card's gold key", press(Voice.TourKeys.whole))
		local sawTry = false
		for _ = 1, #Voice.Tour + 4 do
			advance(0.4)
			press("Skip ahead")
			advance(0.4)
			if textOnScreen(Voice.TourKeys.try) then
				sawTry = true
			end
			local _, c, st = Tour.where()
			if st == "card" and c == #Voice.Tour then
				break
			end
			press(Voice.TourKeys.next)
		end
		local _, lastCard = Tour.where()
		check("...no Try it now on any card along the way", not sawTry)
		check("...and at the end, Show me the attractions to choose a game", lastCard == #Voice.Tour and textOnScreen(Voice.TourKeys.attractions) ~= nil, lastCard)
		press(Voice.TourKeys.attractions)
		advance(Config.data.Tour.homeWithin + 1)
		local DirM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "DirectoryPanel")
		check("...pressed, the Maison Directory opens: every game to choose from", DirM.isOpen())
		module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").close()
		advance(0.5)
	end
	check("no errors on the tour", #errors == 0, errors[1])
	concierge:Destroy()
	moveGuest(was)
	advance(0.5)
end

---------------------------------------------------------------------------------------------------
-- 4. A Salon table: seated, a deal, lift and file with a gamepad, the round, the bank
---------------------------------------------------------------------------------------------------
local salonTable
for _, m in CollectionService:GetTagged("MaisonTable") do
	if m:GetAttribute("Room") == "salon" and salonTable == nil then
		salonTable = m
	end
end
check("a Salon table exists", salonTable ~= nil)
UserInputService.PreferredInput = EnumShim.PreferredInput.Gamepad
serverSays("Table", { op = "seated", table = salonTable:GetAttribute("TableId"), room = "salon", mode = "room" })
local fovAtSeat = camera.FieldOfView
advance(2)
check("seated: controls are off", controls.enabled == false)
check("seated: the camera frames the table", camera.CameraType == roblox.Enum.CameraType.Scriptable)
check("seated: Leave is on screen", textOnScreen("Leave") ~= nil)
do
	local shopKey = find(playerGui, function(d)
		return d.Name == "ShopKey"
	end)
	check("there's a gold Shop key on screen", shopKey ~= nil)
	check("seated: the Shop key steps aside for the sorting screen", shopKey ~= nil and shopKey.Visible == false)
end
check("seated: the what's-next card steps aside", textOnScreen("Play Steal a Luxe") == nil and textOnScreen("Take a seat at any table in the Salon") == nil)

-- The sorting screen: sit down and the house falls away; only the sorting screen is left.
local sortGui = playerGui:FindFirstChild("MaisonSort")
do
	check("sorting: the sorting screen opens", sortGui ~= nil and sortGui.Enabled == true)
	local size = sortGui and sortGui.Root.Size
	check("sorting: it covers the whole screen, nothing of the room shows", sortGui ~= nil and sortGui.IgnoreGuiInset == true and sortGui.Root.Visible == true and sortGui.Root.BackgroundTransparency == 0 and size.X.Scale == 1 and size.Y.Scale == 1)
	check("sorting: in through a dip to black, not a cut", sortGui.Curtain.BackgroundTransparency == 1)
	-- (On a phone the cases are narrow and the line under each name gives way: there's no room.)
	check("sorting: the six cases, named as in the brief", textOnScreen("WATCHES") ~= nil and textOnScreen("JEWELRY") ~= nil and textOnScreen("COLLECTIBLES") ~= nil and (DEVICE.touch or textOnScreen("Bars, notes, coins") ~= nil))
	check("sorting: each case shows a piece that goes in it", (function()
		for _, bin in sortGui.Root.Cases:GetChildren() do
			local holder = bin:FindFirstChild("MarkHolder")
			local mark = holder and holder:FindFirstChild("Art")
			if not mark or #mark:GetDescendants() < 2 then
				return false
			end
		end
		return #sortGui.Root.Cases:GetChildren() == 6
	end)())
	check("sorting: the room's name in the header", textOnScreen("THE SALON") ~= nil)
	check("sorting: the HUD's keys stay on top of it", playerGui.MaisonHud.DisplayOrder > sortGui.DisplayOrder)
end

-- Finding things on the sorting screen (every position is set in screen pixels).
local Sort = {}
function Sort.centre(f)
	return Vector2.new(f.Position.X.Offset, f.Position.Y.Offset)
end
function Sort.card(uid)
	for _, c in sortGui.Root.Pieces:GetChildren() do
		if c:GetAttribute("Uid") == uid then
			return c
		end
	end
	return nil
end
function Sort.bin(caseId)
	for _, b in sortGui.Root.Cases:GetChildren() do
		if b:GetAttribute("CaseId") == caseId then
			return b
		end
	end
	return nil
end
function Sort.pointer(kind, at)
	-- Screen positions to input positions, which start below the top bar.
	return { UserInputType = kind, Position = Vector3.new(at.X, at.Y - 58, 0), KeyCode = roblox.Enum.KeyCode.Unknown, UserInputState = roblox.Enum.UserInputState.Begin }
end
-- Drags a piece to a case with the mouse and lets go. Returns where the piece was just after the
-- pointer moved, where it was a moment later, whether the case lit up, and where the pointer was.
function Sort.drag(uid, caseId)
	UserInputService.PreferredInput = if DEVICE.touch then EnumShim.PreferredInput.Touch else EnumShim.PreferredInput.KeyboardAndMouse
	local card = Sort.card(uid)
	local from = Sort.centre(card)
	local to = Sort.centre(Sort.bin(caseId))
	signalOf(card, "InputBegan"):Fire(Sort.pointer(roblox.Enum.UserInputType.MouseButton1, from))
	UserInputService.InputChanged:Fire(Sort.pointer(roblox.Enum.UserInputType.MouseMovement, from + Vector2.new(24, 0)), false)
	advance(0.05)
	UserInputService.InputChanged:Fire(Sort.pointer(roblox.Enum.UserInputType.MouseMovement, to), false)
	local justMoved = Sort.centre(card)
	advance(0.4)
	local settled = Sort.centre(card)
	local lit = Sort.bin(caseId):FindFirstChildOfClass("UIStroke").Thickness >= 2
	UserInputService.InputEnded:Fire(Sort.pointer(roblox.Enum.UserInputType.MouseButton1, to), false)
	return justMoved, settled, lit, to
end

local function pieceList(n, cases)
	local out = {}
	local i = 0
	for _, p in Catalogue.Core do
		if table.find(cases, p.case) then
			i += 1
			table.insert(out, { uid = i, id = p.id, name = p.name, case = p.case, value = p.value, rare = i == 2, seasonal = false, mythic = false })
			if i >= n then
				break
			end
		end
	end
	return out
end
local cases = { Catalogue.Cases[1].id, Catalogue.Cases[2].id, Catalogue.Cases[3].id, Catalogue.Cases[4].id }
local deal = pieceList(8, cases)
serverSays("Table", { op = "deal", round = 1, room = "salon", mode = "room", cases = cases, pieces = deal, score = 0 })
advance(2)
local piecesFolder = sortGui.Root.Pieces
check("the deal lands on the tray", #piecesFolder:GetChildren() == 8, #piecesFolder:GetChildren())
check("every piece is drawn, not a placeholder", (function()
	for _, card in piecesFolder:GetChildren() do
		local art = card:FindFirstChild("Art", true)
		if not art or #art:GetDescendants() < 6 then
			return false
		end
	end
	return true
end)())
do
	-- Names show on a small tag when you point at a piece (or hold it, or choose it on a pad).
	local quiet
	for _, p in deal do
		local card = Sort.card(p.uid)
		if not card.Selected.Visible then
			quiet = p
			break
		end
	end
	check("a piece's name stays out of the way until you point at it", textOnScreen(quiet.name) == nil)
	signalOf(Sort.card(quiet.uid), "MouseEnter"):Fire()
	check("point at a piece and its name shows", textOnScreen(quiet.name) ~= nil)
	signalOf(Sort.card(quiet.uid), "MouseLeave"):Fire()
	check("and goes again when you look away", textOnScreen(quiet.name) == nil)
	local chosen
	for _, p in deal do
		if Sort.card(p.uid).Selected.Visible then
			chosen = p
		end
	end
	check("with a gamepad, the chosen piece shows its name", chosen ~= nil and textOnScreen(chosen.name) ~= nil)
end
check("the header counts what's left on the cloth", textOnScreen("8 pieces left") ~= nil)
workspace:SetAttribute("Event_goldenHour", workspace:GetServerTimeNow() + 600)
signalOf(workspace, "attr:Event_goldenHour"):Fire()
advance(1.1)
check("at a table, what's on shows on the room's line, not across the cloth", string.find(sortGui.Root.Header.Room.Text, string.format("Golden Hour %d:", ((workspace:GetAttribute("Event_goldenHour") or 0) - workspace:GetServerTimeNow()) // 60), 1, true) ~= nil and playerGui.MaisonHud:FindFirstChild("HouseEvents", true).Visible == false, sortGui.Root.Header.Room.Text)
workspace:SetAttribute("Event_goldenHour", nil)
signalOf(workspace, "attr:Event_goldenHour"):Fire()
advance(1.1)
check("and goes from it when it's over", string.find(sortGui.Root.Header.Room.Text, "Golden Hour", 1, true) == nil)
check("and shows the score and the combo as figures", sortGui.Root.Header.Stat_SCORE.Visible and sortGui.Root.Header.Stat_COMBO.Visible and sortGui.Root.Header.Stat_ROUND.Value.Text == "I", sortGui.Root.Header.Stat_ROUND.Value.Text)
check("a gilded piece has a glow about it", Sort.card(2):FindFirstChild("Glow") ~= nil and Sort.card(1):FindFirstChild("Glow") == nil)
check("the cases closed this round say so", (function()
	local closed = 0
	for _, bin in sortGui.Root.Cases:GetChildren() do
		if bin.Sub.Text == "Closed this round" then
			closed += 1
		end
	end
	return closed == 2
end)())
do
	local tray = sortGui.Root.Tray
	local x0, y0 = tray.Position.X.Offset, tray.Position.Y.Offset
	local x1, y1 = x0 + tray.Size.X.Offset, y0 + tray.Size.Y.Offset
	local inside, apart = true, true
	local cards = piecesFolder:GetChildren()
	local icon = cards[1].Icon.Size.X.Offset
	for i, a in cards do
		local c = Sort.centre(a)
		if c.X < x0 or c.X > x1 or c.Y < y0 or c.Y > y1 then
			inside = false
		end
		for j = i + 1, #cards do
			if (Sort.centre(cards[j]) - c).Magnitude < icon * 0.8 then
				apart = false
			end
		end
	end
	check("every piece sits on the tray", inside)
	check("no two pieces sit on top of each other", apart)
	check("the pieces are a good size to pick up", icon >= 50, icon)
	-- A phone whose camera viewport is only the safe middle of a wider screen (rounded corners,
	-- a camera cut-out): the table stands in the middle of the whole screen, clear of both edges.
	local SortM = module("StarterPlayer", "StarterPlayerScripts", "Client", "Table", "SortScreen")
	SortM.screen = function()
		return Vector2.new(DEVICE.size.X + 260, DEVICE.size.Y)
	end
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.3)
	local frameL = tray.Position.X.Offset
	local frameR = DEVICE.size.X + 260 - (tray.Position.X.Offset + tray.Size.X.Offset)
	check("on a phone wider than its viewport, the table stands in the middle, clear of both edges", math.abs(frameL - frameR) <= 2 and frameL >= 130, frameL .. " / " .. frameR)
	SortM.screen = function()
		return nil
	end
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.3)
	check("...and on a plain screen, in the middle as before", math.abs(tray.Position.X.Offset - (DEVICE.size.X - tray.Position.X.Offset - tray.Size.X.Offset)) <= 2)
end
check("no errors rendering the deal", #errors == 0, errors[1])
check("the first deal says what to do", textOnScreen("Put every piece in the case where it belongs") ~= nil)
check("and how, for the controls in your hands", textOnScreen("A picks up") ~= nil)
snapshot("sort-deal")
if MODE == "full" then
	-- On a phone held upright: the cases in two rows, the figures clear of the keys.
	camera.ViewportSize = Vector2.new(390, 844)
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.1)
	local inside = true
	local tray = sortGui.Root.Tray
	for _, card in sortGui.Root.Pieces:GetChildren() do
		local c = Sort.centre(card)
		if c.X < tray.Position.X.Offset or c.X > tray.Position.X.Offset + tray.Size.X.Offset or c.Y < tray.Position.Y.Offset or c.Y > tray.Position.Y.Offset + tray.Size.Y.Offset then
			inside = false
		end
	end
	check("on a phone, every piece still sits on the cloth", inside)
	check("and a case closed this round says so on a phone, too", (function()
		local closed = 0
		for _, bin in sortGui.Root.Cases:GetChildren() do
			if bin.Title.Text == "Closed" then
				closed += 1
			end
		end
		return closed == 2
	end)())
	snapshot("sort-phone")
	-- In a laptop's Studio window (short and wide, with Studio's panels around it).
	camera.ViewportSize = Vector2.new(1450, 580)
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.1)
	local laptopIcon = sortGui.Root.Pieces:GetChildren()[1].Icon.Size.X.Offset
	check("in a small Studio window the pieces are still a good size", laptopIcon >= 90, laptopIcon)
	local smallest = math.huge
	for _, d in sortGui:GetDescendants() do
		-- (Letters engraved on a drawn piece, like "999.9" on a gold bar, are part of its picture.)
		local engraved = d:FindFirstAncestor("Art") ~= nil
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and d.Text ~= "" and not d.TextScaled and not engraved then
			smallest = math.min(smallest, d.TextSize)
		end
	end
	check("and no words on it are smaller than 12 pixels", smallest >= 12, smallest)
	snapshot("sort-laptop")
	camera.ViewportSize = DEVICE.size
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.1)
end

-- Lift the first piece and file it with the gamepad (A lifts, the D-pad picks a case, A files).
local liftedBefore = sentOps("Table", "lift")
check("A lifts a piece", pad(roblox.Enum.KeyCode.ButtonA))
advance(0.5)
check("the lift is sent", sentOps("Table", "lift") == liftedBefore + 1)
local function trailCount(name: string): number
	local lit = 0
	for _, dot in sortGui.Root.Trail:GetChildren() do
		if dot.Name == name and dot.Visible and (name == "Sparkle" or dot.BackgroundTransparency < 1) then
			lit += 1
		end
	end
	return lit
end
local heldPiece = (function()
	-- The piece in hand is the one lifted off the cloth (drawn a little larger).
	for _, card in sortGui.Root.Pieces:GetChildren() do
		local scale = card:FindFirstChildOfClass("UIScale")
		if scale and scale.Scale > 1.1 then
			for _, p in deal do
				if p.uid == card:GetAttribute("Uid") then
					return p
				end
			end
		end
	end
	return nil
end)()
check("in the Salon, a thread of light runs from the held piece to its case", trailCount("Light") >= 12, trailCount("Light"))
check("and sparkles twinkling along the way", trailCount("Sparkle") >= 2, trailCount("Sparkle"))
local guideCase = (function()
	for _, f in sortGui.Root.Cases:GetChildren() do
		if f:FindFirstChild("Guide") then
			return f
		end
	end
	return nil
end)()
check("the right case lights up", heldPiece ~= nil and guideCase ~= nil and guideCase:GetAttribute("CaseId") == heldPiece.case, heldPiece and heldPiece.case)
local arrow = sortGui.Root.Trail:FindFirstChild("Arrow")
check("and a gold arrow bobs over it", arrow ~= nil and arrow.Visible and guideCase ~= nil and math.abs(arrow.Position.X.Offset - guideCase.Position.X.Offset) < 2 and arrow.Position.Y.Offset < guideCase.Position.Y.Offset)
snapshot("sort-guide")
do
	-- The guide follows Settings → The guide, and the trail the guest wears.
	local SortScreen = module("StarterPlayer", "StarterPlayerScripts", "Client", "Table", "SortScreen")
	local GuideTrail = module("StarterPlayer", "StarterPlayerScripts", "Client", "Table", "GuideTrail")
	local State = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	local Brand = module("ReplicatedStorage", "Shared", "Brand")
	local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
	local look = SortScreen.guideLook()
	check("the guide: sparkles in the house's gold by default", look.kind == "Sparkles" and look.colour == Brand.TrailColours.House)
	check("the guide in the Salon shows at once", SortScreen.guideDelay() == 0)
	State.set("showTheWay", "After a moment")
	check("\"Show the way: After a moment\" waits a moment", SortScreen.guideDelay() == 1.2)
	State.set("showTheWay", "Never")
	check("\"Show the way: Never\" turns it off", SortScreen.guideDelay() == nil)
	State.set("showTheWay", "Always")
	State.set("trailColour", "Ice")
	check("the trail colour setting is used", SortScreen.guideLook().colour == Brand.TrailColours.Ice)
	serverSays("Shop", { op = "state", owned = { "trail_ruby" }, equipped = { trail = "trail_ruby" }, gilt = 0, goldKey = false, credits = {} })
	advance(0.1)
	check("a trail bought in the Boutique colours the guide", SortScreen.guideLook().colour == (Wardrobe.get("trail_ruby") :: any).style.colour)
	State.set("trail", "Case only")
	check("\"Trail: Case only\" draws no thread", (function()
		local layer = roblox.Instance.new("Frame")
		GuideTrail.attach(layer)
		GuideTrail.setLook(SortScreen.guideLook())
		GuideTrail.draw(0.1, Vector2.new(100, 100), Vector2.new(400, 500), 1, 1)
		local shown = 0
		for _, d in layer:GetChildren() do
			if d.Name == "Light" and d.Visible then
				shown += 1
			end
		end
		local arrowShown = layer.Arrow.Visible
		GuideTrail.attach(sortGui.Root.Trail)
		return shown == 0 and arrowShown
	end)())
	for _, kind in { "Ribbon", "Comet", "Runway" } do
		State.set("trail", kind)
		local layer = roblox.Instance.new("Frame")
		GuideTrail.attach(layer)
		GuideTrail.setLook(SortScreen.guideLook())
		local shown = 0
		for _ = 1, 10 do
			GuideTrail.tick(0.05, nil, nil, 1)
			GuideTrail.draw(0.05, Vector2.new(100, 100), Vector2.new(400, 500), 1, 1)
		end
		for _, d in layer:GetChildren() do
			if d.Name == "Light" and d.Visible then
				shown += 1
			end
		end
		check("\"Trail: " .. kind .. "\" draws its thread", shown >= 5, shown)
	end
	GuideTrail.attach(sortGui.Root.Trail)
	State.set("trail", "Sparkles")
	State.set("trailColour", "House")
	serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 0, goldKey = false, credits = {} })
	advance(0.1)
end
local filedBefore = sentOps("Table", "file")
check("A files it into the chosen case", pad(roblox.Enum.KeyCode.ButtonA))
advance(0.5)
check("the filing is sent", sentOps("Table", "file") == filedBefore + 1)
local lastFile
for _, s in sent do
	if s.remote == "Table" and s.message.op == "file" then
		lastFile = s.message
	end
end
serverSays("Table", { op = "filed", uid = lastFile.uid, case = lastFile.case, correct = false, points = 0, setBonus = 0, penalty = 0, score = 0, streak = 0, multiplier = 1, runLength = 0 })
advance(1)
-- File every piece correctly, via the pad, answering as the server would.
for _, p in deal do
	serverSays("Table", { op = "filed", uid = p.uid, case = p.case, correct = true, points = 10, setBonus = 0, penalty = 0, score = p.uid * 10, streak = p.uid, multiplier = 1, runLength = 1 })
	advance(0.2)
end
check("no errors while filing", #errors == 0, errors[1])
do
	-- Settings → Case style changes the cases at once, and they keep their counts.
	local State = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	local function counts(): (number, string?, boolean)
		local total, style, seam = 0, nil, false
		for _, b in sortGui.Root.Cases:GetChildren() do
			total += tonumber(b.Count.Text) or 0
			style = b:GetAttribute("Style")
			seam = seam or b:FindFirstChild("Seam") ~= nil
		end
		return total, style, seam
	end
	advance(1)
	local before = counts()
	State.set("caseStyle", "Boxes")
	advance(0.2)
	local after, style, seam = counts()
	check("case style: boxes, with lids", style == "Boxes" and seam and #sortGui.Root.Cases:GetChildren() == 6, style)
	check("and the cases keep their counts", after == before and before > 0, after .. " vs " .. before)
	State.set("caseStyle", "Plates")
	advance(0.2)
	local _, plates = counts()
	check("case style: plates", plates == "Plates")
	State.set("caseStyle", "Trays")
	advance(0.2)
end
serverSays("Table", { op = "roundEnd", round = 1, room = "salon", mode = "room", score = 360, grade = "Polished", bestStreak = 8, bonus = { perfect = 0, streak = 40, time = 0 }, last = false })
advance(3)
check("the round panel offers the next round", textOnScreen("Next round") ~= nil)
advance(2.5)
snapshot("round")
check("and banking the run", textOnScreen("Bank the run") ~= nil)
press("Next round")
advance(0.5)
check("Next round is sent", sentOps("Table", "next") == 1)
serverSays("Table", { op = "deal", round = 2, room = "salon", mode = "room", cases = cases, pieces = pieceList(10, cases), score = 360 })
advance(2)
check("round II is dealt", #piecesFolder:GetChildren() == 10, #piecesFolder:GetChildren())

-- What a filing says back, with a mouse: drag a piece to a case and let go.
do
	local Sorting = Config.data.Sorting
	local round2 = pieceList(10, cases)
	local function clearVerdicts()
		advance(Sorting.verdictSeconds + 0.6)
	end

	-- A wrong case: piece 5 offered to a case that isn't its own.
	local wrongPiece = round2[5]
	local wrongCase = if wrongPiece.case == cases[1] then cases[2] else cases[1]
	local home = Sort.centre(Sort.card(5))
	local justMoved, settled, lit, pointerAt = Sort.drag(5, wrongCase)
	check("drag: the piece doesn't jump to the pointer, it travels there", (justMoved - pointerAt).Magnitude > 40, (justMoved - pointerAt).Magnitude)
	check("drag: and is under the pointer a moment later", (settled - pointerAt).Magnitude < 12, (settled - pointerAt).Magnitude)
	check("drag: the case under a held piece lights up", lit)
	advance(0.05)
	check("a wrong case says so: WRONG CASE", textOnScreen("WRONG CASE") ~= nil)
	snapshot("sort-wrong")
	check("and says try again", textOnScreen("Try again") ~= nil)
	check("and names the streak it cost", textOnScreen("Streak of 8 lost") ~= nil)
	local flash = Sort.bin(wrongCase).Flash.BackgroundColor3
	check("the wrong case flashes red", flash.R > flash.G * 1.5, flash)
	serverSays("Table", { op = "filed", uid = 5, case = wrongCase, correct = false, points = 0, setBonus = 0, penalty = 0, score = 360, streak = 0, multiplier = 1, runLength = 0 })
	advance(1)
	check("the piece goes back to its place on the tray", (Sort.centre(Sort.card(5)) - home).Magnitude < 3, (Sort.centre(Sort.card(5)) - home).Magnitude)
	check("the case goes dark again when you let go", Sort.bin(wrongCase):FindFirstChildOfClass("UIStroke").Thickness < 2)
	clearVerdicts()
	check("the message goes again", textOnScreen("WRONG CASE") == nil)

	-- Three right in a row: pieces 6, 7 and 8 into their own cases.
	local score = 360
	for n, uid in { 6, 7, 8 } do
		local p = round2[uid]
		local count = tonumber(Sort.bin(p.case).Count.Text)
		Sort.drag(uid, p.case)
		advance(0.05)
		check(string.format("a right case says so (%d): CORRECT, or GREAT and up on a run", n), (textOnScreen("CORRECT") ~= nil or textOnScreen("GREAT") ~= nil or textOnScreen("EXCELLENT") ~= nil) and textOnScreen("WRONG CASE") == nil)
		check(string.format("with the points it earned (%d)", n), find(playerGui, function(d)
			return d:IsA("TextLabel") and string.sub(d.Text, 1, 1) == "+"
		end) ~= nil)
		advance(0.8)
		check(string.format("the piece goes into its case and off the tray (%d)", n), Sort.card(uid) ~= nil and Sort.card(uid).Visible == false)
		check(string.format("the case counts it (%d)", n), tonumber(Sort.bin(p.case).Count.Text) == count + 1, Sort.bin(p.case).Count.Text)
		score += 20
		serverSays("Table", { op = "filed", uid = uid, case = p.case, correct = true, points = 20, setBonus = 0, penalty = 0, score = score, streak = n, multiplier = 1 + n // 2, runLength = 1 })
		if n == 3 then
			advance(0.3)
			check("three in a row is called out", textOnScreen("Now ×2") ~= nil)
			snapshot("sort-streak")
			check("the first-seating hint has gone after three right", find(playerGui, function(d)
				return d:IsA("TextLabel") and d.Name == "Hint" and d.TextTransparency < 1
			end) == nil)
		end
		clearVerdicts()
	end
	-- Into its case on a curve: a piece filed from the cloth (by key, tap or pad) rises off it,
	-- sails over and comes down into its case trailing light, and the case counts it as it lands.
	do
		local SortScreenModule = module("StarterPlayer", "StarterPlayerScripts", "Client", "Table", "SortScreen")
		local p = round2[10]
		local card = Sort.card(10)
		local from = Sort.centre(card)
		local count = tonumber(Sort.bin(p.case).Count.Text)
		local landed = 0
		local was = SortScreenModule.onLanded
		SortScreenModule.onLanded = function(...)
			landed += 1
			return was(...)
		end
		SortScreenModule.correct(10, p.case, 20, 1)
		local highest, trailSeen, rising = from.Y, false, false
		for i = 1, 8 do
			advance(0.04)
			local at = Sort.centre(card)
			highest = math.min(highest, at.Y)
			trailSeen = trailSeen or find(sortGui.Root.Effects, function(d)
				return d.Name == "FlightGlow" and d.Visible
			end) ~= nil
			if i == 2 then
				rising = at.Y < from.Y
			end
			if i == 4 then
				snapshot("sort-flight")
			end
		end
		check("a filed piece rises off the cloth first (a toss, not a slide)", rising and highest < from.Y - 10, from.Y - highest)
		check("and trails light in its case's colour as it flies", trailSeen)
		advance(0.6)
		check("then lands in its case, which counts it", card.Visible == false and tonumber(Sort.bin(p.case).Count.Text) == count + 1 and landed == 1, Sort.bin(p.case).Count.Text)
		SortScreenModule.onLanded = was
		clearVerdicts()
	end
	check("the header shows the score", textOnScreen(tostring(score)) ~= nil)
	advance(2)
	check("the streak call-out goes again", textOnScreen("Now ×2") == nil)
	check("no errors while sorting by hand", #errors == 0, errors[1])
	UserInputService.PreferredInput = EnumShim.PreferredInput.Gamepad
end

-- The music: the Salon's track, and its fuller layer rising with the run.
local SoundModule = module("StarterPlayer", "StarterPlayerScripts", "Client", "Sound")
local MusicRules = module("ReplicatedStorage", "Shared", "Music")
local function loopNamed(name)
	return find(game, function(d)
		return d:IsA("Sound") and d.Name == name
	end)
end
SoundModule.enterZone("salon")
advance(3)
local salonTrack, salonLayer = loopNamed("Music_salon"), loopNamed("Layer_salon")
check("music: the Salon plays its own track", salonTrack ~= nil and math.abs(salonTrack.Volume - Config.data.Music.level) < 1e-6, salonTrack and salonTrack.Volume)
check("music: the fuller layer sits at round II's intensity", salonLayer ~= nil and math.abs(salonLayer.Volume - Config.data.Music.level * MusicRules.intensity(2)) < 1e-6, salonLayer and salonLayer.Volume)
local piano = loopNamed("Piano")
check("music: the Foyer's music comes from the piano", piano ~= nil and piano.Parent and piano.Parent.Name == "Case" and piano.Parent.Parent.Name == "GrandPiano")
check("music: the piano isn't heard in the Salon", piano ~= nil and piano.Volume == 0, piano and piano.Volume)
SoundModule.enterZone("street")
advance(3)
check("music: the piano leaks, muffled, into the street", piano ~= nil and piano.Volume > 0 and piano:FindFirstChildOfClass("EqualizerSoundEffect").HighGain < 0)
check("music: the Salon falls quiet when you leave", salonTrack.Volume == 0 and salonLayer.Volume == 0)
SoundModule.enterZone("salon")
advance(3)

-- The sound bank: the house's sheet, a different take each time, a little drift.
do
	local Sheet = module("ReplicatedStorage", "Shared", "SoundSheet")
	local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
	local assets = Config.data.Assets
	local function soundNamed(name)
		return find(game, function(d)
			return d:IsA("Sound") and d.Name == name
		end)
	end
	local function within(region, takes)
		for _, take in takes do
			if math.abs(region.Min - take[1]) < 1e-3 and math.abs(region.Max - take[2]) < 1e-3 then
				return true
			end
		end
		return false
	end
	local needed = { "pickup", "place", "drop", "deal", "slide", "hover", "wrong", "streakLost", "combo", "shimmer", "round", "complete", "low", "enter", "leave", "chair", "door", "click", "tick", "reward", "chime", "chime_harp", "chime_musicBox", "chime_celesta", "chime_glass" }
	local missing
	for _, name in needed do
		local takes = Sheet.cues[name]
		if not takes or #takes < 2 then
			missing = name
		end
	end
	check("the sound sheet holds every sound the house plays, in at least two takes", missing == nil, missing)
	local inOrder = true
	local last = 0
	for _, takes in Sheet.cues do
		for _, take in takes do
			if take[2] <= take[1] or take[2] > Sheet.length + 1e-6 then
				inOrder = false
			end
		end
	end
	check("every take lies inside the sheet", inOrder and Sheet.length > 0)

	check("without the sheet, the Boutique's chimes aren't sold", not Wardrobe.deliverable(Wardrobe.get("chime_harp")))
	SoundModule.play("chime", 0.5)
	local chime = soundNamed("chime")
	local fromLibrary = false
	for _, t in assets.LibrarySounds.chime do
		if chime and chime.SoundId == t.id then
			fromLibrary = true
		end
	end
	check("without the sheet, a real recording from Roblox's licensed library plays", fromLibrary and (chime:FindFirstChild("Soften") == nil or chime.Soften.Enabled == false), chime and chime.SoundId)
	local library = assets.LibrarySounds
	assets.LibrarySounds = {}
	SoundModule.play("chime", 0.5)
	check("and without that, a softened built-in stand-in", chime.SoundId == "rbxasset://sounds/electronicpingshort.wav" and chime:FindFirstChild("Soften") ~= nil and chime.Soften.Enabled == true)
	assets.LibrarySounds = library
	local everyCue = true
	for _, name in { "chime", "pickup", "place", "drop", "deal", "slide", "hover", "wrong", "streakLost", "combo", "shimmer", "round", "complete", "low", "enter", "leave", "chair", "click", "tick", "reward" } do
		local takes = library[name]
		if not takes or #takes == 0 then
			everyCue = false
		end
	end
	check("the library covers every sound the table makes", everyCue)
	assets.LibrarySounds = {}
	SoundModule.play("chime", 0.5)

	assets.SoundSheet = "rbxassetid://4242"
	SoundModule.play("pickup", 0.4)
	local s = soundNamed("pickup")
	local first = s and s.PlaybackRegion
	check("with the sheet set, a sound plays one of its takes", s ~= nil and s.SoundId == "rbxassetid://4242" and s.PlaybackRegionsEnabled == true and within(first, Sheet.cues.pickup))
	local repeated = false
	local previous = first.Min
	local speeds, volumes = {}, {}
	for _ = 1, 8 do
		SoundModule.play("pickup", 0.4)
		if s.PlaybackRegion.Min == previous then
			repeated = true
		end
		previous = s.PlaybackRegion.Min
		speeds[s.PlaybackSpeed] = true
		volumes[s.Volume] = true
	end
	check("never the same take twice running", not repeated)
	local function count(t)
		local n = 0
		for _ in t do
			n += 1
		end
		return n
	end
	check("each play drifts a little in pitch and in volume", count(speeds) > 3 and count(volumes) > 3)
	SoundModule.play("chime", 0.5, 1.5)
	check("the chime keeps its exact pitch (it climbs in steps)", math.abs(chime.PlaybackSpeed - 1.5) < 1e-9 and chime:FindFirstChild("Soften").Enabled == false, chime.PlaybackSpeed)
	assets.Sounds.wrong = "rbxassetid://99"
	SoundModule.play("wrong", 0.4)
	local w = soundNamed("wrong")
	check("a sound set by name replaces the sheet's takes", w.SoundId == "rbxassetid://99" and w.PlaybackRegionsEnabled == false)
	assets.Sounds.wrong = ""
	check("with the sheet set, the Boutique's chimes can be sold", Wardrobe.deliverable(Wardrobe.get("chime_harp")) and Wardrobe.deliverable(Wardrobe.get("chime_glass")))

	-- A room with no music of its own plays one of the house's tracks.
	assets.Tracks.street = "rbxassetid://777"
	SoundModule.enterZone("midnight")
	advance(3)
	local velvet = loopNamed("Music_midnight")
	check("music: a room with no track of its own plays the house's street track", velvet ~= nil and velvet.SoundId == "rbxassetid://777" and velvet.Volume > 0, velvet and velvet.SoundId)
	SoundModule.enterZone("salon")
	advance(3)
	check("music: and a room's own track still wins", salonTrack.SoundId == "rbxassetid://101" and salonTrack.Volume > 0 and velvet.Volume == 0)
	assets.Tracks.street = ""
	-- With nothing set, the house's playlist: real recordings from Roblox's licensed library.
	local tableList = assets.Playlists.street
	local function songIndex(id)
		for i, song in tableList do
			if song.id == id then
				return i
			end
		end
		return nil
	end
	SoundModule.enterZone("midnight")
	advance(3)
	velvet = loopNamed("Music_midnight")
	local at = velvet and songIndex(velvet.SoundId)
	check("music: with nothing to upload, a room plays the house's playlist", at ~= nil and velvet.Looped == false and velvet.Volume > 0, velvet and velvet.SoundId)
	-- The room's level, before each song's own gain.
	local roomLevel = velvet.Volume / tableList[at].gain
	signalOf(velvet, "Ended"):Fire()
	advance(Config.data.Music.gap + 0.2)
	local nextAt = songIndex(velvet.SoundId)
	check("music: when a song ends, the next in the list follows at its own level", nextAt == at % #tableList + 1 and math.abs(velvet.Volume - roomLevel * tableList[nextAt].gain) < 1e-6, velvet.SoundId)
	local wellFormed = true
	for _, track in { "lounge", "ballroom", "street", "executiveBoss" } do
		local list = assets.Playlists[track]
		if #list < 5 then
			wellFormed = false
		end
		for _, song in list do
			if not string.match(song.id, "^rbxassetid://%d+$") or song.gain < 0.5 or song.gain > 2 then
				wellFormed = false
			end
		end
	end
	check("music: four playlists of at least five songs, each with its level", wellFormed and assets.Playlists.table == nil)
	check("music (Build 87, 136): calm rooms of their own: the Salon's jazz, the Luxe Lounge's house and the Basement Stair; the street beats only at the Executive Suite's door", SoundModule.trackFor("salon") == "jazz" and SoundModule.trackFor("velvet") == "house" and SoundModule.trackFor("obsidian") == "cellarDoor" and SoundModule.trackFor("midnight") == "street" and (function()
		-- (...and nowhere else in the house.)
		for _, z in { "foyer", "vault", "suite", "terrace", "street", "club", "boutique", "library", "salon", "velvet", "obsidian", "ballroom" } do
			if SoundModule.trackFor(z) == "street" then
				return false
			end
		end
		return true
	end)() and #assets.Playlists.salon >= 3 and #assets.Playlists.luxeLounge >= 3 and #assets.Playlists.cellarDoor >= 3 and assets.Playlists.executiveBoss[1].id == "rbxassetid://9044976005")
	check("...and the Suite's search for the codes: cinematic tension, the buzzing drone gone", assets.Playlists.executive[1].id == "rbxassetid://121885898352841")
	-- (Build 136) The owner's own soundtrack: luxury house, jazz and lounge, and dreamy late-night
	-- chill, each song at its own level so the list sits at one loudness.
	do
		local ownOk, ownWhy, seen = true, nil, {}
		for track, least in { house = 40, jazz = 40, night = 40 } do
			local list = assets.Playlists[track]
			local picks = 0
			if type(list) ~= "table" or #list < least then
				ownOk, ownWhy = false, track
				continue
			end
			for _, song in list do
				if not string.match(song.id, "^rbxassetid://%d+$") or song.gain < 0.3 or song.gain > 2.5 or type(song.name) ~= "string" or song.name == "" or seen[song.id] then
					ownOk, ownWhy = false, song.id
				end
				seen[song.id] = true
				if song.pick then
					picks += 1
				end
			end
			if picks == 0 then
				ownOk, ownWhy = false, track .. ": no favourites"
			end
		end
		check("music (Build 136): the owner's soundtrack: three lists of 40+ named songs, each at its own level, none twice", ownOk, ownWhy)
		local private = false
		for _, id in { "117496769617516", "140331368291861", "132515049116690", "140223010238256", "129828666381399", "110301431002910" } do
			if seen["rbxassetid://" .. id] then
				private = true
			end
		end
		check("...leaving out the five Roblox won't share with other experiences, and the game remix", not private)
		local placed = true
		for zone, track in { club = "house", boutique = "house", velvet = "house", salon = "jazz", library = "jazz", suite = "jazz", terrace = "night", street = "night", vault = "night", attraction_island = "night", foyer = "lounge", ballroom = "ballroom", midnight = "street" } do
			if SoundModule.trackFor(zone) ~= track then
				placed = false
			end
		end
		check("...the party rooms play luxury house, the quiet rooms jazz, the open air and the island the late-night chill (the piano still the Foyer's)", placed)
		-- A guest's first song in a room: one of the owner's favourites. (A list of its own here, so
		-- the room starts fresh whatever earlier checks played in it.)
		local function inList(list, id)
			for i, song in list do
				if song.id == id then
					return i, song
				end
			end
			return nil, nil
		end
		local realHouse = assets.Playlists.house
		assets.Playlists.house = {
			{ id = "rbxassetid://990001", gain = 1, name = "Test One" },
			{ id = "rbxassetid://990002", gain = 1.2, name = "Test Two", pick = true },
			{ id = "rbxassetid://990003", gain = 0.8, name = "Test Three" },
		}
		local started = {}
		local startedConn = SoundModule.NowPlaying:Connect(function(name, key)
			table.insert(started, { name = name, key = key })
		end)
		SoundModule.enterZone("club")
		advance(3)
		local club = loopNamed("Music_club")
		check("...a guest's first song in a room is one of the owner's favourites", club ~= nil and club.SoundId == "rbxassetid://990002" and club.Volume > 0, club and club.SoundId)
		check("...and its name is told, once, for the \"now playing\" line", #started == 1 and started[1].name == "Test Two" and started[1].key == "Music_club", started[1] and started[1].name)
		-- Roblox won't load it (withdrawn, or not shared): passed over at once, never a silent room.
		local function refuse(id)
			local asked = #preloads
			for i = 1, asked do
				local p = preloads[i]
				if p.callback then
					for _, item in p.list do
						if item == club then
							p.callback(id, roblox.Enum.AssetFetchStatus.Failure)
						end
					end
				end
			end
			advance(Config.data.Music.gap + 0.2)
		end
		refuse("rbxassetid://990002")
		check("...a song Roblox won't load is passed over at once: the next one plays at its own level", club ~= nil and club.SoundId == "rbxassetid://990003" and club.Volume > 0, club and club.SoundId)
		check("...and the new song's name is told", #started == 2 and started[2].name == "Test Three", #started)
		refuse("rbxassetid://990003")
		check("...and the next", club ~= nil and club.SoundId == "rbxassetid://990001", club and club.SoundId)
		refuse("rbxassetid://990001")
		check("...and when none will load, the room rests on its last rather than trying them over and over", club ~= nil and club.SoundId == "rbxassetid://990001" and #started == 3, club and club.SoundId)
		startedConn:Disconnect()
		assets.Playlists.house = realHouse
		SoundModule.enterZone("salon")
		advance(3)
		SoundModule.enterZone("club")
		advance(3)
		club = loopNamed("Music_club")
		local _, real = inList(realHouse, club and club.SoundId)
		check("...and with the owner's own list back, the Club starts on one of their favourites", real ~= nil and real.pick == true, club and club.SoundId)
		-- The "now playing" line: ♪ and the title, never more than one a minute, and off in Settings.
		local NowPlayingM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "NowPlaying")
		local State = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
		local Settings = module("ReplicatedStorage", "Shared", "Settings")
		local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
		local ToastM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Toast")
		local toasts = {}
		local toastShow = ToastM.show
		ToastM.show = function(title, line, seconds)
			table.insert(toasts, { title = title, line = line })
			return toastShow(title, line, seconds)
		end
		local gap, titles, seated, music = NowPlayingM.GAP, State.settings.songTitles, State.seated, State.settings.music
		State.settings.songTitles, State.seated, State.settings.music = "On", false, "On"
		while RootM.isOpen() do
			RootM.close()
		end
		local why = `open {RootM.isOpen()}`
		NowPlayingM.GAP = 0
		NowPlayingM.show("Velvet Hour")
		local firstToast = toasts[1]
		NowPlayingM.GAP = 60
		NowPlayingM.show("Second Song")
		local afterGap = #toasts
		NowPlayingM.GAP = 0
		State.settings.songTitles = "Off"
		NowPlayingM.show("Third Song")
		local afterOff = #toasts
		ToastM.show = toastShow
		NowPlayingM.GAP, State.settings.songTitles, State.seated, State.settings.music = gap, titles, seated, music
		check("now playing: a new song's name, briefly: \"♪  Velvet Hour\"", firstToast ~= nil and firstToast.title == "♪  Velvet Hour" and firstToast.line == "Now playing", if firstToast then firstToast.title else why)
		check("...never more than one a minute", afterGap == 1, afterGap)
		check("...and never with Settings: Song titles off", afterOff == 1 and Settings.validate("songTitles", "Off") and Settings.validate("songTitles", "On"), afterOff)
		SoundModule.enterZone("salon")
		advance(3)
	end
	-- (Build 80: the grand piano is the lobby's alone; every other room plays street luxury.)
	local pianoLists = {}
	for _, track in { "ballroom", "street", "executiveBoss" } do
		for _, song in assets.Playlists[track] do
			for _, lounge in assets.Playlists.lounge do
				if song.id == lounge.id then
					table.insert(pianoLists, track)
				end
			end
		end
	end
	check("music: the lobby's piano plays in the lobby only, never in another room's list", #pianoLists == 0, pianoLists[1])
	check("and the house knows it has music without a single upload", SoundModule.hasMusic())
	-- Or found by name, if a playlist is emptied: a track dropped into SoundService, no id copied.
	assets.Playlists.street = {}
	SoundModule.enterZone("salon")
	advance(3)
	local uploaded = Instance.new("Sound")
	uploaded.Name = "maison-street"
	uploaded.SoundId = "rbxassetid://888"
	uploaded.Parent = game:GetService("SoundService")
	advance(6)
	SoundModule.enterZone("midnight")
	advance(3)
	local found = loopNamed("Music_midnight")
	check("music: a track dropped into SoundService by name plays, no id needed", found ~= nil and found.SoundId == "rbxassetid://888" and found.Volume > 0, found and found.SoundId)
	check("and the house knows it has music", SoundModule.hasMusic())
	uploaded:Destroy()
	assets.Playlists.street = tableList
	advance(6)
	SoundModule.enterZone("salon")
	advance(3)
	assets.SoundSheet = ""
	assets.LibrarySounds = library
	check("no errors in the sound bank", #errors == 0, errors[1])
end

-- With a mouse: press on a piece, drag it over its case, let go.
do
	local first = pieceList(10, cases)[1]
	local filesBefore = sentOps("Table", "file")
	local liftsBeforeDrag = sentOps("Table", "lift")
	Sort.drag(1, first.case)
	advance(0.5)
	local dropped
	for _, sent_ in sent do
		if sent_.remote == "Table" and sent_.message.op == "file" then
			dropped = sent_.message
		end
	end
	check("a mouse drag lifts the piece", sentOps("Table", "lift") > liftsBeforeDrag)
	check("letting go over its case files it", sentOps("Table", "file") == filesBefore + 1 and dropped.uid == 1 and dropped.case == first.case, dropped and string.format("uid %s case %s want %s", tostring(dropped.uid), dropped.case, first.case))
end
-- A message that never lands never leaves a table stuck (AJKR's Salon froze after round XIX: the
-- server never heard one filing, so its round never ended while the screen said 0 pieces left).
do
	local function caseCount(caseId)
		return tonumber(Sort.bin(caseId).Count.Text) or 0
	end
	-- The drag above filed piece 1 and nobody answered: the table asks where things stand.
	local syncs = sentOps("Table", "sync")
	advance(3)
	check("a filing with no answer: the table asks the server where things stand", sentOps("Table", "sync") == syncs + 1, sentOps("Table", "sync") - syncs)
	-- A fresh round, every answer under the test's control: piece 1 answered, piece 2 never heard.
	local hand = pieceList(4, cases)
	serverSays("Table", { op = "deal", round = 3, room = "salon", mode = "room", cases = cases, pieces = hand, score = 500 })
	advance(2)
	Sort.drag(1, hand[1].case)
	advance(0.3)
	serverSays("Table", { op = "filed", uid = 1, case = hand[1].case, correct = true, points = 10, setBonus = 0, penalty = 0, score = 510, streak = 1, multiplier = 1, runLength = 1, remaining = 3 })
	advance(0.5)
	local before = caseCount(hand[2].case)
	Sort.drag(2, hand[2].case)
	advance(1)
	check("piece 2 goes into its case (predicted)", caseCount(hand[2].case) == before + 1 and Sort.card(2).Visible == false)
	syncs = sentOps("Table", "sync")
	advance(2.5)
	check("...no answer for it: the table asks", sentOps("Table", "sync") == syncs + 1, sentOps("Table", "sync") - syncs)
	serverSays("Table", { op = "sync", state = "playing", round = 3, room = "salon", mode = "room", cases = cases, pieces = { hand[2], hand[3], hand[4] }, score = 510, streak = 1, runLength = 1, lastCase = hand[1].case, multiplier = 1, remaining = 3 })
	advance(1)
	check("...the server never filed it, so it comes back to the felt, and its case lets it go", Sort.card(2).Visible and caseCount(hand[2].case) == before, string.format("%s %d/%d", tostring(Sort.card(2).Visible), caseCount(hand[2].case), before))
	check("...piece 1, which the server did file, stays in its case", Sort.card(1).Visible == false)
	advance(3)
	check("once it agrees with the server it stops asking", sentOps("Table", "sync") == syncs + 1, sentOps("Table", "sync") - syncs)
	local filesBefore = sentOps("Table", "file")
	Sort.drag(2, hand[2].case)
	advance(0.3)
	check("the piece can be sorted again", sentOps("Table", "file") == filesBefore + 1)
	for i = 2, 4 do
		serverSays("Table", { op = "filed", uid = i, case = hand[i].case, correct = true, points = 10, setBonus = 0, penalty = 0, score = 500 + i * 10, streak = i, multiplier = 1, runLength = 1, remaining = 4 - i })
		advance(0.1)
	end
	local roundEnd = { op = "roundEnd", round = 3, room = "salon", mode = "room", score = 560, grade = "Polished", bestStreak = 4, bonus = { perfect = 0, streak = 20, time = 0 }, last = false }
	serverSays("Table", roundEnd)
	advance(3)
	check("round III's card", textOnScreen("Next round") ~= nil)
	-- Next round pressed, and the server never hears it: the screen asks, and sends it again.
	local nexts = sentOps("Table", "next")
	press("Next round")
	advance(0.5)
	check("Next round is sent", sentOps("Table", "next") == nexts + 1)
	syncs = sentOps("Table", "sync")
	advance(3)
	check("no deal after Next round: the table asks where things stand", sentOps("Table", "sync") == syncs + 1, sentOps("Table", "sync") - syncs)
	serverSays("Table", { op = "sync", state = "roundEnd", round = 3, score = 560, roundEnd = roundEnd })
	advance(0.5)
	check("...the server is still between rounds, so Next round goes again (no second press)", sentOps("Table", "next") == nexts + 2 and textOnScreen("Next round") == nil)
	serverSays("Table", { op = "deal", round = 4, room = "salon", mode = "room", cases = cases, pieces = pieceList(10, cases), score = 560 })
	advance(4)
	check("round IV is dealt, and nothing more is asked", #piecesFolder:GetChildren() == 10 and sentOps("Table", "sync") == syncs + 1 and sortGui.Root.Header.Stat_ROUND.Value.Text == "IV", sortGui.Root.Header.Stat_ROUND.Value.Text)
	-- A deal this screen never laid (the server is a round ahead): it lays the server's table.
	serverSays("Table", { op = "sync", state = "playing", round = 5, room = "salon", mode = "room", cases = cases, pieces = pieceList(12, cases), score = 640, streak = 3, runLength = 1, multiplier = 1, remaining = 12 })
	advance(2)
	check("a round the screen missed is laid from the server's table", #piecesFolder:GetChildren() == 12 and sortGui.Root.Header.Stat_ROUND.Value.Text == "V", sortGui.Root.Header.Stat_ROUND.Value.Text)
	-- Endless: long rounds and big scores fit their plaques.
	local Theme = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Theme")
	local function fits(name)
		local st = sortGui.Root.Header["Stat_" .. name]
		local v = st.Value
		return Theme.measure(v.Text, v.TextSize, v.FontFace).X <= st.Size.X.Offset, string.format("%s %q at %d in %d", name, v.Text, v.TextSize, st.Size.X.Offset)
	end
	-- (A numeral too long for its plaque at the smallest size shows in figures: XXXVIII on a phone
	-- held sideways, where the plaques are small, reads 38; a small phone stacks them, wide enough
	-- for CCCLXXXVIII.)
	for _, r in { { 19, "XIX", "19" }, { 20, "XX", "20" }, { 38, "XXXVIII", "38" }, { 49, "XLIX", "49" }, { 99, "XCIX", "99" }, { 388, "CCCLXXXVIII", "388" } } do
		serverSays("Table", { op = "deal", round = r[1], room = "salon", mode = "room", cases = cases, pieces = pieceList(17, cases), score = 12345678 })
		advance(1)
		local ok, why = fits("ROUND")
		local okScore, whyScore = fits("SCORE")
		local shown = sortGui.Root.Header.Stat_ROUND.Value.Text
		local score = sortGui.Root.Header.Stat_SCORE.Value.Text
		check("round " .. r[2] .. " is dealt and fits its plaque, as does a score in the millions (12,345,678, or 12.3M where it can't fit)", (shown == r[2] or shown == r[3]) and (score == "12,345,678" or score == "12.3M") and ok and okScore, why .. " · " .. whyScore)
	end
	-- Round 388's card, with a score in the millions: it opens, and Next round goes on.
	serverSays("Table", { op = "roundEnd", round = 388, room = "salon", mode = "room", score = 12345678, grade = "Flawless", bestStreak = 17, bonus = { perfect = 500, streak = 300, time = 0 }, last = false })
	advance(3)
	check("round 388's card opens", textOnScreen("Next round") ~= nil and #errors == 0, errors[1])
	nexts = sentOps("Table", "next")
	press("Next round")
	advance(0.5)
	check("...and Next round goes on", sentOps("Table", "next") == nexts + 1)
	serverSays("Table", { op = "deal", round = 389, room = "salon", mode = "room", cases = cases, pieces = pieceList(17, cases), score = 12345678 })
	advance(1)
	local shown389 = sortGui.Root.Header.Stat_ROUND.Value.Text
	check("round 389 is dealt", #piecesFolder:GetChildren() == 17 and (shown389 == "389" or shown389 == "CCCLXXXIX"), shown389)
	check("no errors when a message goes missing", #errors == 0, errors[1])
end
-- Chronos Defiance: the clock ran out (the server only says this in a timed room; the screen
-- shows what it's told). The card counts down the server's own window.
do
	local robux = utf8.char(0xE002)
	local offer = { op = "reviveOffer", left = 10, prompting = false, held = 0, price = 49, onSale = true, add = 15, boardsCount = false, score = 1240, boardScore = 1240, used = 0, usesLeft = 3, room = "The Obsidian Room", level = 3 }
	serverSays("Table", offer)
	advance(1)
	check("the revive card opens with the real countdown, naming its room (priced by the room)", textOnScreen("The Obsidian Room") ~= nil and (textOnScreen("0:09") ~= nil or textOnScreen("0:10") ~= nil))
	check("it says what it gives, what it costs and what the boards keep", textOnScreen("+15 seconds, and your run goes on") ~= nil and textOnScreen("Revive " .. robux .. " 49") ~= nil and textOnScreen("The boards keep your score from before the revive (1,240)") ~= nil)
	check("banking stays one press away", textOnScreen("Bank the run") ~= nil)
	snapshot("revive")
	local asked = sentOps("Table", "revive")
	press("Revive  " .. robux .. " 49")
	check("Revive asks the server (never decides by itself)", sentOps("Table", "revive") == asked + 1)
	local waiting = table.clone(offer)
	waiting.op, waiting.left, waiting.prompting = "reviveUpdate", 60, true
	serverSays("Table", waiting)
	advance(0.5)
	check("while Roblox's window is open the card says the clock waits", textOnScreen("The clock waits") ~= nil)
	serverSays("Table", { op = "revived", clock = { budget = 30, left = 15, running = true }, held = 0, used = 1, boardScore = 1240 })
	advance(0.5)
	check("revived: the card closes and the clock is back", textOnScreen("Bank the run") == nil and textOnScreen("The clock is yours again") ~= nil)
	-- A revive already held is offered as one, and banking says so to the server.
	local held = table.clone(offer)
	held.held = 2
	serverSays("Table", held)
	advance(0.5)
	check("a revive held is offered without a price", textOnScreen("Use a revive (2 held)") ~= nil)
	local banks = sentOps("Table", "noRevive")
	press("Bank the run")
	check("Bank the run tells the server", sentOps("Table", "noRevive") == banks + 1)
	check("no errors on the revive card", #errors == 0, errors[1])
end
UserInputService.PreferredInput = EnumShim.PreferredInput.Gamepad
serverSays("Table", { op = "banked", score = 360, grade = "Polished", rounds = 1, accuracy = 0.9, gilt = 12, best = 360, newBest = true })
advance(2)
check("the banked card offers another run", textOnScreen("Another run") ~= nil)
advance(1.5)
snapshot("banked")
check("the tally lands row by row and counts up to what you earned", textOnScreen("90%") ~= nil and textOnScreen("A new best") ~= nil and find(playerGui, function(d)
	return d:IsA("TextLabel") and d.Text == "+12" and d.TextTransparency == 0
end) ~= nil)
check("no errors through a whole run", #errors == 0, errors[1])

-- The rival's plate appears at the table when the house has picked one.
serverSays("Guest", { op = "rival", rival = { name = "Ben", fact = "40 points ahead of you on tonight's table.", ahead = false } })
advance(0.5)
local rivalPlate = find(workspace, function(d)
	return d.Name == "RivalPlate"
end)
check("the rival's plate is on the table", rivalPlate ~= nil)
serverSays("Guest", { op = "rival", rival = { name = "Ben", fact = "5 points behind you on tonight's table.", ahead = true } })
advance(1.5)
check("no errors turning the plate", #errors == 0, errors[1])
check("the sorting screen stays clear: no rival's line under the cases", textOnScreen("points behind you") == nil and textOnScreen("points ahead of you") == nil and (sortGui.Root:FindFirstChild("Rival", true) == nil or sortGui.Root:FindFirstChild("Rival", true).TextTransparency >= 0.99))

serverSays("Table", { op = "left", summary = { score = 360, grade = "Polished" } })
local fovAtLeave = camera.FieldOfView
advance(2)
check("leaving hands the camera back", camera.CameraType == roblox.Enum.CameraType.Custom)
check("leaving: the field of view eases back out (no snap)", fovAtLeave == Config.data.Sorting.cameraFov and camera.FieldOfView == 70, string.format("%s -> %s", tostring(fovAtLeave), tostring(camera.FieldOfView)))
check("leaving: the sorting screen closes, through black, back to the room", sortGui.Enabled == false and sortGui.Curtain.BackgroundTransparency == 1)
check("leaving gives the controls back", controls.enabled == true)
check("the tray is cleared", #piecesFolder:GetChildren() == 0)
check("standing up: what's next is tonight's table", textOnScreen("Tonight's table is laid") ~= nil)
check("with a key that takes you there", textOnScreen("Take me there") ~= nil)
check("the rival's plate goes with the table", find(workspace, function(d)
	return d.Name == "RivalPlate"
end) == nil)

---------------------------------------------------------------------------------------------------
-- 5. The Nightly card
---------------------------------------------------------------------------------------------------
-- Wearing a table style and a lamp from the Boutique: the sorting screen takes them on.
serverSays("Shop", { op = "state", owned = { "table_oxblood", "lamp_moon" }, equipped = { table = "table_oxblood", lamp = "lamp_moon" }, gilt = 0, goldKey = false, credits = {} })
advance(0.1)
serverSays("Table", { op = "seated", table = salonTable:GetAttribute("TableId"), room = "velvet", mode = "nightly" })
advance(1.5)
serverSays("Table", { op = "deal", round = 1, room = "velvet", mode = "nightly", cases = cases, pieces = pieceList(10, cases), score = 0, clock = { left = 30, running = true, budget = 30 } })
advance(3)
do
	local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
	local cloth = sortGui.Root.Tray:FindFirstChildOfClass("UIGradient").Color.Keypoints[2].Value
	check("a bought felt colours the cloth on the sorting screen", cloth.R > cloth.G * 2 and cloth.R > cloth.B * 1.5, cloth)
	check("a bought lamp colours its lamplight", sortGui.Root.Lamp.BackgroundColor3 == (Wardrobe.get("lamp_moon") :: any).style.colour)
	check("and the felt's rims edge the cases", sortGui.Root.Cases:GetChildren()[1]:FindFirstChildOfClass("UIStroke").Color == (Wardrobe.get("table_oxblood") :: any).style.rim)
end
check("tonight's table says how it plays (its clock), never a room that isn't there", textOnScreen("Tonight's table · A gentle clock") ~= nil and textOnScreen("The Velvet Room") == nil)
serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 0, goldKey = false, credits = {} })
check("a timed deal shows the clock: a draining gold rail and the seconds", sortGui.Root.Clock.Visible == true and sortGui.Root.Clock.Fill.Size.X.Scale > 0 and textOnScreen("0:") ~= nil)
-- Roblox's policy doesn't (yet) let this guest share captures: no Share key at all.
LocalPlayer:SetAttribute("ContentSharingAllowed", nil)
serverSays("Table", { op = "nightlyCard", key = "2026-09-29", room = "velvet", score = 4210, grade = "Immaculate", rounds = { "Flawless", "Immaculate", "", "", "" }, scored = true, gilt = 120, rank = 12, total = 300, percentile = 4, connections = { place = 2, of = 5 } })
advance(2)
check("where Roblox's policy doesn't allow sharing, the Nightly card has no Share key", textOnScreen("Invite") ~= nil and textOnScreen("Share") == nil)
LocalPlayer:SetAttribute("ContentSharingAllowed", true)
serverSays("Table", { op = "nightlyCard", key = "2026-09-29", room = "velvet", score = 4210, grade = "Immaculate", rounds = { "Flawless", "Immaculate", "", "", "" }, scored = true, gilt = 120, rank = 12, total = 300, percentile = 4, connections = { place = 2, of = 5 } })
advance(2)
check("the Nightly card shows the score", textOnScreen("4,210") ~= nil)
snapshot("nightly")
check("with Share and Invite", textOnScreen("Share") ~= nil and textOnScreen("Invite") ~= nil)
check("after tonight's try: Keep playing (the room as it is), never a rehearsal", textOnScreen("Keep playing") ~= nil and textOnScreen("Rehearse") == nil)
press("Invite")
check("Invite opens Roblox's invite prompt", shared.invites == 1)
press("Leave")
advance(0.5)
serverSays("Table", { op = "left" })
advance(2)
check("no errors through the Nightly", #errors == 0, errors[1])
check("after tonight's table, what's next is a game not yet tried: Steal a Luxe, with the way there", textOnScreen("Play Steal a Luxe") ~= nil and textOnScreen("Reach round IV") == nil and textOnScreen("Tonight's table is laid") == nil)
-- (Build 95) Its Take me there goes all the way in: to the game's room first, then (once there)
-- in through its entrance, each step asked of the server, as the tour's Try it now does.
do
	local function goalKey()
		return find(playerGui, function(d)
			return d:IsA("TextButton") and d.Name == "Key_Take me there" and d:FindFirstAncestor("Objective") ~= nil
		end)
	end
	local LayoutG = module("ReplicatedStorage", "Shared", "Layout")
	local wasAt = root.Position
	local goes = sentOps("Travel", "go")
	local key = goalKey()
	if key then
		signalOf(key, "Activated"):Fire()
	end
	advance(0.3)
	local lastGo = nil
	for k = #sent, 1, -1 do
		if sent[k].remote == "Travel" then
			lastGo = sent[k].message
			break
		end
	end
	check("Build 95: Take me there on Play Steal a Luxe asks to go to its room first", key ~= nil and sentOps("Travel", "go") == goes + 1 and lastGo ~= nil and lastGo.place == "velvet", lastGo and lastGo.place)
	-- (The house moves the guest; here, the test does.)
	local inRoom = LayoutG.Velvet.arrival + Vector3.new(0, 3, 0)
	root.CFrame = CFrame.new(inRoom)
	root.Position = inRoom
	invokeResults.AttractionAsk = { ok = true }
	advance(1.2)
	local asked = nil
	for k = #sent, 1, -1 do
		if sent[k].remote == "AttractionAsk" then
			asked = sent[k].message[1]
			break
		end
	end
	check("...and once there, asks to go in", asked ~= nil and asked.op == "go" and asked.id == "luxe", asked and asked.op)
	invokeResults.AttractionAsk = nil
	root.CFrame = CFrame.new(wasAt)
	root.Position = wasAt
	advance(0.5)
end

---------------------------------------------------------------------------------------------------
-- 6. The Library: a whole Tête-à-Tête on screen
---------------------------------------------------------------------------------------------------
local ownHalf, rivalHalf
for _, half in CollectionService:GetTagged("DuelHalf") do
	if half:GetAttribute("Duel") == "library-1" then
		if half:GetAttribute("Side") == "a" then
			ownHalf = half
		else
			rivalHalf = half
		end
	end
end
check("the Library's first table has two halves", ownHalf ~= nil and rivalHalf ~= nil)
serverSays("Table", { op = "seated", table = ownHalf:GetAttribute("TableId"), room = "library", mode = "duel" })
serverSays("Table", { op = "duelWaiting" })
advance(1.5)
check("waiting: Invite a friend is offered", textOnScreen("Invite a friend") ~= nil)
check("waiting: the empty chair says so", find(workspace, function(d)
	return d:IsA("TextLabel") and d.Text == "Waiting for a guest opposite"
end) ~= nil)
press("Invite a friend")
check("inviting keeps the chair", sentOps("Table", "inviting") == 1 and shared.invites == 2)
serverSays("Table", { op = "duelStart", side = "a", rival = "Ben", ranked = true, standIn = false, eligible = true })
advance(1)
check("start: the invite key goes", textOnScreen("Invite a friend") == nil)
local duelCases = { Catalogue.Cases[1].id, Catalogue.Cases[2].id, Catalogue.Cases[3].id, Catalogue.Cases[4].id }
local hand = pieceList(14, duelCases)
serverSays("Table", { op = "deal", mode = "duel", room = "library", side = "a", round = 1, cases = duelCases, pieces = hand, score = 14, wins = { a = 0, b = 0 }, clock = { left = 60, running = true, budget = 60 } })
local rivalHand = {}
for i, p in hand do
	local q = table.clone(p)
	q.uid = 100 + i
	table.insert(rivalHand, q)
end
serverSays("Table", { op = "rivalDeal", side = "b", cases = duelCases, pieces = rivalHand })
advance(2)
check("the hand is on your felt", #piecesFolder:GetChildren() == 14, #piecesFolder:GetChildren())
local duelFolder = workspace.MaisonLocal:FindFirstChild("Duel")
check("the rival's felt is shown", duelFolder ~= nil and #duelFolder:GetChildren() >= 14, duelFolder and #duelFolder:GetChildren())
snapshot("duel-play")
-- A wrong case: the fumble stops the next lift for a moment.
pad(roblox.Enum.KeyCode.ButtonA)
advance(0.2)
pad(roblox.Enum.KeyCode.ButtonA)
advance(0.1)
local fileMsg
for _, s in sent do
	if s.remote == "Table" and s.message.op == "file" then
		fileMsg = s.message
	end
end
local liftsBefore = sentOps("Table", "lift")
serverSays("Table", { op = "filed", uid = fileMsg.uid, case = fileMsg.case, correct = false, points = 0, setBonus = 0, penalty = 0, score = 14, streak = 0, multiplier = 1, runLength = 0, remaining = 14, fumble = 0.8 })
pad(roblox.Enum.KeyCode.ButtonA)
advance(0.2)
check("a fumble stops the hand from lifting", sentOps("Table", "lift") == liftsBefore)
advance(1)
pad(roblox.Enum.KeyCode.ButtonA)
advance(0.2)
check("after the fumble the hand lifts again", sentOps("Table", "lift") == liftsBefore + 1)
pad(roblox.Enum.KeyCode.ButtonB)
-- The rival files; a parcel comes our way and opens on our felt.
serverSays("Table", { op = "rivalFiled", uid = 101, case = hand[1].case, correct = true, remaining = 13 })
serverSays("Table", { op = "parcel", from = "b", to = "a", id = 1, count = 2, fuse = 2 })
advance(1)
check("the parcel is on its way", find(duelFolder, function(d)
	return d.Name == "Parcel"
end) ~= nil)
serverSays("Table", { op = "parcel", from = "b", to = "a", id = 2, count = 1, fuse = 2 })
serverSays("Table", { op = "parcelShrink", side = "a", id = 1, count = 1 })
serverSays("Table", { op = "parcelCancel", side = "a", id = 2 })
advance(1.2)
serverSays("Table", {
	op = "parcelOpen",
	side = "a",
	id = 1,
	remaining = 15,
	pieces = { { uid = 50, id = hand[1].id, name = hand[1].name, case = hand[1].case, value = 10, rare = false, seasonal = false, mythic = false } },
})
advance(1)
check("the parcel's pieces land on your felt", #piecesFolder:GetChildren() == 15, #piecesFolder:GetChildren())
-- A parcel on the rival's felt too.
serverSays("Table", { op = "parcel", from = "a", to = "b", id = 3, count = 1, fuse = 2 })
advance(2)
serverSays("Table", { op = "parcelOpen", side = "b", id = 3, remaining = 14, pieces = { { uid = 150, id = hand[2].id, name = hand[2].name, case = hand[2].case, value = 10, rare = false, seasonal = false, mythic = false } } })
advance(1)
check("no errors through parcels", #errors == 0, errors[1])
-- The rival's connection drops, then returns.
serverSays("Table", { op = "rivalAway", seconds = 20, name = "Ben" })
advance(1)
check("the house says the rival's chair is held", textOnScreen("connection dropped") ~= nil)
serverSays("Table", { op = "rivalBack", name = "Ben" })
advance(4)
serverSays("Table", { op = "handEnd", winner = "a", wins = { a = 1, b = 0 }, hand = 1 })
advance(2)
check("the hand clears", #piecesFolder:GetChildren() == 0, #piecesFolder:GetChildren())
check("the hand card lands", find(workspace, function(d)
	return d:IsA("TextLabel") and d.Text == "Hand to you"
end) ~= nil)
serverSays("Table", { op = "duelEnd", won = true, wins = { a = 3, b = 1 }, reason = "won", ranked = true, standIn = false, rival = "Ben", before = 1500, after = 1523, placementLeft = 4, gilt = 60 })
advance(2)
check("the result card: the table is yours", textOnScreen("The table is yours") ~= nil)
snapshot("duel-result")
check("the result card shows the hands and the rating", textOnScreen("3 – 1") ~= nil and textOnScreen("1523") ~= nil)
check("placement is explained", textOnScreen("4 more before your Mark is shown") ~= nil)
press("Another")
check("Another is sent", sentOps("Table", "again") >= 1)
serverSays("Table", { op = "rematchAsked", by = "Ben" })
advance(1)
-- Shown across to another table by the queue.
serverSays("Table", { op = "left", moving = true })
serverSays("Table", { op = "seated", table = rivalHalf:GetAttribute("TableId"), room = "library", mode = "duel" })
advance(2)
check("moving tables keeps the controls off", controls.enabled == false)
serverSays("Table", { op = "left" })
advance(2)
check("leaving the Library gives the controls back", controls.enabled == true)
check("no errors through a whole Tête-à-Tête", #errors == 0, errors[1])

---------------------------------------------------------------------------------------------------
-- 6b. The Ballroom: a Lights Out evening on screen
---------------------------------------------------------------------------------------------------
local ballroomTable
for _, m in CollectionService:GetTagged("BallroomTable") do
	if m:GetAttribute("Seat") == 3 then
		ballroomTable = m
	end
end
check("the Ballroom's table 3 exists", ballroomTable ~= nil)
UserInputService.PreferredInput = EnumShim.PreferredInput.Gamepad
serverSays("Table", { op = "seated", table = ballroomTable:GetAttribute("TableId"), room = "ballroom", mode = "ballroom", seat = 3 })
serverSays("Table", { op = "gathering", startsIn = 30 })
advance(2)
check("Ballroom: seated at the table", controls.enabled == false and camera.CameraType == roblox.Enum.CameraType.Scriptable)
check("Ballroom: the countdown is announced (last call: no late joins)", textOnScreen("Lights Out begins in 30 seconds") ~= nil)
local names = {}
for i = 1, 20 do
	names[tostring(i)] = { name = if i == 3 then "Ada" else "Stand-in", standIn = i ~= 3 }
end
serverSays("Table", { op = "eveningStart", seat = 3, names = names, capacity = 16, tab = "random", counted = false, real = 1 })
local opening = pieceList(6, cases)
serverSays("Table", { op = "deal", mode = "ballroom", room = "ballroom", round = 1, cases = cases, pieces = opening, score = 6 })
advance(2)
check("Ballroom: six pieces on the felt", #piecesFolder:GetChildren() == 6, #piecesFolder:GetChildren())
check("Ballroom: the four tabs are shown", textOnScreen("Nearly out") ~= nil and textOnScreen("Leader") ~= nil)
check("Ballroom: the status line counts the felt", textOnScreen("felt 6 of 16") ~= nil)
-- Arrivals from the dumbwaiter.
for i = 1, 3 do
	serverSays("Table", { op = "arrive", pieces = { { uid = 200 + i, id = opening[i].id, name = opening[i].name, case = opening[i].case, value = 10, rare = false, seasonal = false, mythic = false } }, remaining = 6 + i })
	advance(0.5)
end
check("Ballroom: arrivals land on the felt", #piecesFolder:GetChildren() == 9, #piecesFolder:GetChildren())
-- The shoulder button moves the tab.
check("Ballroom: R1 moves to the next tab", pad(roblox.Enum.KeyCode.ButtonR1))
local tabMsg
for _, sm in sent do
	if sm.remote == "Table" and sm.message.op == "tab" then
		tabMsg = sm.message
	end
end
check("Ballroom: the new tab is sent", tabMsg ~= nil and tabMsg.tab == "rivals", tabMsg and tabMsg.tab)
check("Ballroom: pressing a tab sends it", press("Leader") and (function()
	local lastTab
	for _, sm in sent do
		if sm.remote == "Table" and sm.message.op == "tab" then
			lastTab = sm.message.tab
		end
	end
	return lastTab == "leader"
end)())
-- File one with the pad.
local ballFiles = sentOps("Table", "file")
pad(roblox.Enum.KeyCode.ButtonA)
advance(0.3)
pad(roblox.Enum.KeyCode.ButtonA)
advance(0.3)
check("Ballroom: filing works as at any table", sentOps("Table", "file") == ballFiles + 1)
-- A parcel on its way to us, then open on the felt; one of ours cancelled.
serverSays("Table", { op = "parcel", from = 7, to = 3, id = 11, count = 2, fuse = 2.5 })
serverSays("Table", { op = "parcel", from = 3, to = 9, id = 12, count = 1, fuse = 2.5 })
advance(1)
local ballFolder = workspace.MaisonLocal:FindFirstChild("Ballroom")
check("Ballroom: parcels fly between tables", ballFolder ~= nil and #ballFolder:GetChildren() == 2, ballFolder and #ballFolder:GetChildren())
serverSays("Table", { op = "parcelShrink", seat = 3, id = 11, count = 1 })
serverSays("Table", { op = "parcelLanded", seat = 9, id = 12, count = 1, felt = 12 })
advance(1.6)
serverSays("Table", { op = "parcelOpen", side = "mine", seat = 3, id = 11, pieces = { { uid = 300, id = opening[2].id, name = opening[2].name, case = opening[2].case, value = 10, rare = false, seasonal = false, mythic = false } }, remaining = 9 })
advance(1)
-- (The filed piece stays in its case, so the folder holds ten.)
check("Ballroom: a parcel's pieces spill onto the felt", #piecesFolder:GetChildren() == 10, #piecesFolder:GetChildren())
-- Over sixteen: the rail counts three seconds.
serverSays("Table", { op = "flicker", on = true, seconds = 3 })
advance(0.5)
check("Ballroom: over sixteen shows the clock", sortGui.Root.Clock.Visible == true)
serverSays("Table", { op = "flicker", on = false })
ballroomTable:SetAttribute("Flicker", true)
advance(0.5)
ballroomTable:SetAttribute("Flicker", false)
ballroomTable:SetAttribute("KeyLeader", true)
advance(0.5)
check("Ballroom: the Key leader glints", find(ballroomTable, function(d)
	return d.Name == "KeyGlint"
end) ~= nil)
serverSays("Table", { op = "lampOut", seat = 9, place = 20, by = 3, byName = "Ada", keys = 1, leader = 3, alive = 19 })
advance(0.5)
check("Ballroom: a Key when your parcel puts a lamp out", textOnScreen("Table 9's lamp went out on your parcel") ~= nil)
SoundModule.enterZone("ballroom")
advance(3)
check("music: the whole band while the room is lit", loopNamed("Band_full") and loopNamed("Band_full").Volume > 0 and (loopNamed("Band_piano") == nil or loopNamed("Band_piano").Volume == 0))
serverSays("Table", { op = "lampOut", seat = 5, place = 10, by = 0, keys = 1, leader = 3, alive = 10 })
advance(3)
check("music: bass and brushes at ten", loopNamed("Band_bass").Volume > 0 and loopNamed("Band_full").Volume == 0)
serverSays("Table", { op = "lampOut", seat = 6, place = 3, by = 0, keys = 1, leader = 3, alive = 2 })
advance(3)
check("music: a piano and a ticking clock for the final two", loopNamed("Band_piano").Volume > 0 and loopNamed("Band_clock").Volume > 0 and loopNamed("Band_bass").Volume == 0)
serverSays("Table", { op = "closingTime" })
serverSays("Table", { op = "cases", cases = { cases[1], cases[2], cases[3], cases[4], Catalogue.Cases[5].id, Catalogue.Cases[6].id } })
advance(1)
check("Ballroom: Closing Time is announced", textOnScreen("Closing Time") ~= nil)
-- Our lamp goes out.
serverSays("Table", { op = "out", place = 4, keys = 1, by = "Ben", reason = "over", of = 20 })
advance(1.5)
check("Ballroom: the out card lands", textOnScreen("You're out") ~= nil and textOnScreen("4th of 20") ~= nil)
snapshot("ballroom-out")
check("Ballroom: the felt clears", #piecesFolder:GetChildren() == 0)
press("Stay for the next evening")
press("Next evening")
advance(0.5)
serverSays("Table", { op = "eveningEnd", winner = 12, winnerName = "Ben", keys = 5, seconds = 300, counted = false, results = {
	{ index = 12, name = "Ben", place = 1, keys = 5 },
	{ index = 4, name = "Cleo", place = 2, keys = 3 },
	{ index = 9, name = "Dev", place = 3, keys = 2 },
	{ index = 1, name = "Ada", place = 4, keys = 1 },
} })
advance(3)
check("Ballroom: the camera finds the last lamp from the Gallery", camera.CFrame.Position.Y > 35 * GRAND(), camera.CFrame.Position.Y)
serverSays("Table", { op = "eveningResult", place = 4, of = 20, keys = 1, points = 53, gilt = 40, counted = false, won = false })
advance(8)
check("Ballroom: the result card", textOnScreen("4th of 20") ~= nil and textOnScreen("not counted for records") ~= nil)
check("...with the evening's top three on a podium, as the server sent them", find(playerGui, function(d)
	return d.Name == "Podium"
end) ~= nil and textOnScreen("Ben") ~= nil and textOnScreen("Cleo") ~= nil and textOnScreen("Dev") ~= nil)
snapshot("ballroom-result")
check("Ballroom: the camera is back at the table", camera.CFrame.Position.Y < 35 * GRAND(), camera.CFrame.Position.Y)
press("Watch from the Gallery")
check("Ballroom: to the Gallery is sent", sentOps("Table", "gallery") == 1)
serverSays("Table", { op = "left" })
advance(2)
check("Ballroom: leaving gives the controls back", controls.enabled == true)
-- The last lamp's card: crowned, the pot counted up, the podium with the guest's own name.
do
	local Panel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "BallroomPanel")
	Panel.standings({ { name = "Ada", place = 1, keys = 6 }, { name = "Ben", place = 2, keys = 4 }, { name = "Cleo", place = 3, keys = 2 } })
	local none = function() end
	Panel.result({ op = "eveningResult", place = 1, of = 20, keys = 6, points = 120, gilt = 1200, pot = 1200, counted = true, won = true }, { gallery = none, stay = none, leave = none })
	advance(2)
	check("Ballroom: the last lamp's card, the pot counted up to what was paid", textOnScreen("The last lamp in the house is yours") ~= nil and textOnScreen("+1,200 Gilt") ~= nil)
	check("...and the guest's own name on the podium's top step", textOnScreen("YOU · 6 KEYS") ~= nil)
	snapshot("ballroom-won")
	Panel.close()
	advance(0.5)
end
check("no errors through a Lights Out evening", #errors == 0, errors[1])
-- Standing in the Ballroom without a chair while it's open: Take a chair and Watch.
workspace:SetAttribute("BallroomState", "open")
root.Position = Vector3.new(61, 21, 90) * GRAND()
root.CFrame = CFrame.new(root.Position)
advance(1)
check("in the Ballroom without a chair, while it's open: Take a chair is offered", textOnScreen("Take a chair") ~= nil)
check("and Watch", press("Watch"))
advance(7)
check("watching drifts the camera", camera.CameraType == roblox.Enum.CameraType.Scriptable)
press("Take a chair")
check("Take a chair is sent", sentOps("Table", "nextEvening") == 1)
-- Closed: the key opens it (the purchase window, through the server).
workspace:SetAttribute("BallroomState", "closed")
advance(1)
check("closed: Open it now is offered", textOnScreen("Open it now") ~= nil)
press("Open it now")
check("Open it now asks the server (never opens it itself)", sentOps("Table", "openNow") == 1)
serverSays("Table", { op = "ballroomClosed", opensIn = 754, canOpen = true, price = 49 })
advance(1)
check("pressing a chair while closed: the offer, its price and when it opens", textOnScreen("The Ballroom is closed") ~= nil or textOnScreen("THE BALLROOM IS CLOSED") ~= nil)
snapshot("ballroom-closed")
press("Not now")
advance(1)
-- An evening in play: the Sabotage key, the panel, and what lands on you.
workspace:SetAttribute("BallroomState", "playing")
advance(1)
check("an evening in play: the Sabotage key, for a guest watching in the room", press("💣  Sabotage"))
check("...which asks the server for the tables", sentOps("Table", "sabotageInfo") == 1)
serverSays("Table", { op = "sabotageInfo", playing = true, left = 6, targets = { { seat = 4, name = "Ben", felt = 14, shield = false }, { seat = 9, name = "Stand-in", felt = 6, standIn = true }, { seat = 12, name = "Cleo", felt = 9, shield = true } }, prices = { bomb = 19, blackout = 29, freeze = 25, shield = 15, open = 49 }, credits = { bomb = 1 } })
advance(1)
check("the panel: the tables still lit, and each sabotage with its price (or held)", textOnScreen("felt 14 / 16") ~= nil and textOnScreen("1 held") ~= nil)
check("...and a Shield to send to the chosen table (never one's own: nobody playing can buy these)", textOnScreen("Send a Shield to this table") ~= nil and textOnScreen("Shield my table") == nil and textOnScreen("Nobody playing can buy these") ~= nil)
snapshot("sabotage")
press("Close")
serverSays("Table", { op = "sabotageInfo", playing = true, canSend = false, left = 6, targets = { { seat = 4, name = "Ben", felt = 14, shield = true } }, prices = { bomb = 19, blackout = 29, freeze = 25, shield = 15 }, credits = {} })
advance(1)
check("fair play: a guest whose lamp is lit is told plainly why they can't send any", textOnScreen("You're playing this evening") ~= nil and textOnScreen("Parcel Bomb") == nil and textOnScreen("one Shield, free") ~= nil)
press("Close")
serverSays("Table", { op = "sabotaged", kind = "blackout", by = "Ben", seconds = 6 })
advance(0.5)
check("a Blackout lands: the screen goes dark, saying who sent it", textOnScreen("from Ben") ~= nil)
snapshot("sabotaged")
advance(7)
-- (Build 142) With no sabotage to send (the lean store holds it back), no Sabotage key at all.
do
	local sabKeyBefore = textOnScreen("💣  Sabotage") ~= nil
	LocalPlayer:SetAttribute("SabotageOpen", false)
	advance(1)
	check("Build 142: none sold and none held, the Ballroom shows no Sabotage key", sabKeyBefore and textOnScreen("💣  Sabotage") == nil)
	LocalPlayer:SetAttribute("SabotageOpen", nil)
	advance(1)
	check("...and with some to send, it's back", textOnScreen("💣  Sabotage") ~= nil)
end
workspace:SetAttribute("BallroomState", "closed")
root.Position = Vector3.new(0, 5, -40)
root.CFrame = CFrame.new(0, 5, -40)
advance(1)
check("leaving the Ballroom drops its keys and the camera", textOnScreen("Open it now") == nil and textOnScreen("Take a chair") == nil and camera.CameraType == roblox.Enum.CameraType.Custom)
check("no errors in the Ballroom", #errors == 0, errors[1])

-- Lights Out on the dance floor (Build 81, UI/FloorShow), driven by what the server would say: the
-- keys in the room, the pill while waiting, each round's banner (the music stopping dead for the
-- Chairs, the room going dark for Lights Out), the duel's Shove key, a shove landing, the cards.
do
	local Floor = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FloorShow")
	local SoundM = module("StarterPlayer", "StarterPlayerScripts", "Client", "Sound")
	local HudM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hud")
	local function t(s)
		return workspace:GetServerTimeNow() + s
	end
	-- (Lights Out on the floor, switched on here: the sorting evening's screen steps aside.)
	Config.data.Ballroom.floor.enabled = true
	advance(0.6)
	root.Position = Vector3.new(61, 21, 90) * GRAND()
	root.CFrame = CFrame.new(root.Position)
	workspace:SetAttribute("BallroomState", "open")
	Floor.roomKeys()
	advance(0.3)
	-- (Build 95) The card of what to do next says Lights Out as it's played now: the dance floor and
	-- its Join key, not the old evening's "sit, sort".
	do
		local ObjectiveM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Objective")
		local StateM = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
		local savedGuest, savedHoliday = StateM.guest, ObjectiveM.holiday
		StateM.guest = { nightly = { played = true } }
		ObjectiveM.holiday = function()
			return nil
		end
		local open = ObjectiveM.current()
		workspace:SetAttribute("BallroomState", "gathering")
		local gathering = ObjectiveM.current()
		workspace:SetAttribute("BallroomState", "open")
		StateM.guest, ObjectiveM.holiday = savedGuest, savedHoliday
		check("Build 95: what to do next while Lights Out is open: the dance floor and Join Lights Out, not sit and sort", open ~= nil and open.key == "ballroom:open" and string.find(open.line, "dance floor", 1, true) ~= nil and string.find(open.how or "", "Join Lights Out", 1, true) ~= nil and string.find(open.line .. (open.how or ""), "sort", 1, true) == nil, open and open.line)
		check("...and while it gathers: Join before it starts, not take a chair", gathering ~= nil and gathering.key == "ballroom:gathering" and string.find(gathering.how or "", "Join Lights Out", 1, true) ~= nil and string.find(gathering.how or "", "chair", 1, true) == nil, gathering and gathering.how)
	end
	check("Lights Out on the floor: in the Ballroom while it's open, Join Lights Out", press("Join Lights Out") and sentOps("LightsOut", "join") == 1)
	Floor.handle({ op = "joined", seat = 1, startsAt = t(58), pot = 210 })
	Floor.handle({ op = "gathering", count = 3, startsAt = t(58), pot = 270 })
	advance(0.3)
	check("...joined: a pill with the countdown and how many are in, and Leave", textOnScreen("YOU'RE IN") ~= nil and textOnScreen("3 GUESTS") ~= nil and (Floor.roomKeys() or true) and textOnScreen("Leave Lights Out") ~= nil)
	snapshot("lightsout-joined")
	Floor.handle({ op = "showStart", of = 6, real = 3, pot = 270, guests = {} })
	Floor.handle({ op = "round", round = 1, kind = "chairs", phase = "music", ends = t(8), alive = 6, of = 6 })
	advance(0.3)
	check("the show starts: the round's banner, its name and what to do", textOnScreen("THE CHAIRS") ~= nil and textOnScreen("When the music stops, stand on a gold seat") ~= nil and textOnScreen("YOU'RE IN") == nil)
	Floor.handle({ op = "round", round = 1, kind = "chairs", phase = "scramble", ends = t(4.9), alive = 6, of = 6 })
	advance(0.3)
	check("...the music stops dead: find a seat", SoundM.musicStopped() == true and textOnScreen("Find a seat") ~= nil)
	Floor.handle({ op = "safe", kind = "chairs" })
	advance(0.2)
	check("...on a seat: SAFE", textOnScreen("SAFE") ~= nil)
	snapshot("lightsout-chairs")
	Floor.handle({ op = "round", round = 2, kind = "lights", phase = "dark", ends = t(4.5), alive = 5, of = 6 })
	advance(0.8)
	check("Lights Out: the music back, the room dark on this screen, stay in the light", SoundM.musicStopped() == false and game:GetService("Lighting"):FindFirstChild("LightsOutDark") ~= nil and textOnScreen("Stay in the light") ~= nil)
	Floor.handle({ op = "round", round = 3, kind = "spinner", phase = "duel", ends = t(15), alive = 2, of = 6, a = "Ada", b = "Bo", aId = 1, bId = 2 })
	advance(0.8)
	check("the Spinner: in the ring, a Shove key and who to push out", textOnScreen("Shove Bo out of the ring") ~= nil and game:GetService("Lighting"):FindFirstChild("LightsOutDark") == nil)
	local before = sentOps("LightsOut", "shove")
	press("Shove")
	press("Shove")
	check("...a shove is asked of the server (not two at once)", sentOps("LightsOut", "shove") == before + 1)
	snapshot("lightsout-duel")
	Floor.handle({ op = "shoved", x = 1, z = 0, power = 60, by = "Bo" })
	check("a shove landing moves this guest", root.AssemblyLinearVelocity.X > 30)
	Floor.handle({ op = "out", place = 2, of = 6, reason = "ring", by = "Bo", keys = 0 })
	advance(2)
	check("out: OUT, then the card, saying who pushed them out, with Keep watching", textOnScreen("You're out") ~= nil and textOnScreen("Pushed out of the ring by Bo") ~= nil and textOnScreen("Keep watching") ~= nil)
	snapshot("lightsout-out")
	check("...and no Leave key on it (out of the show, a guest just walks on), nor the round's banner behind it", find(playerGui, function(d)
		return d.Name == "Key_Leave" and d.Parent ~= nil and d.Parent.Name == "More"
	end) == nil and find(playerGui, function(d)
		return d.Name == "LightsOutBanner"
	end) == nil)
	press("Keep watching")
	Floor.handle({ op = "showEnd", winner = "Bo", standIn = false, pot = 270, results = { { name = "Bo", place = 1 }, { name = "Ada", place = 2 }, { name = "The Countess", place = 3, standIn = true } } })
	Floor.handle({ op = "showResult", place = 2, of = 6, keys = 0, points = 70, gilt = 0, pot = 270, counted = false, won = false })
	advance(4)
	check("the end: who kept the last lamp, then the result with the podium", textOnScreen("Bo kept the last lamp") ~= nil and textOnScreen("2nd of 6") ~= nil and find(playerGui, function(d)
		return d.Name == "Podium"
	end) ~= nil)
	module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "BallroomPanel").close()
	-- (Build 98) Closed: no card at all (it only steered guests away). When it opens, it opens.
	Floor.handle({ op = "hello", state = "closed", left = 600, joined = false, pot = 210, openPrice = 49, openHeld = 0 })
	workspace:SetAttribute("BallroomState", "closed")
	workspace:SetAttribute("BallroomAt", t(600))
	Floor.roomKeys()
	advance(0.3)
	check("Build 98: closed, no card: not \"is closed\", no Open it now, no Remind me", textOnScreen("The Grand Ballroom is closed") == nil and textOnScreen("Open it now") == nil and textOnScreen("Remind me") == nil and find(playerGui, function(d)
		return d.Name == "LightsOutPad"
	end) == nil)
	workspace:SetAttribute("BallroomState", "open")
	Floor.handle({ op = "hello", state = "open", left = 0, joined = false, pot = 210 })
	Floor.roomKeys()
	advance(0.3)
	check("...open again: the card is back, with Join", find(playerGui, function(d)
		return d.Name == "LightsOutPad"
	end) ~= nil)
	HudM.setExtraKeys({})
	Config.data.Ballroom.floor.enabled = false
	workspace:SetAttribute("BallroomState", "closed")
	root.Position = Vector3.new(0, 5, -40)
	root.CFrame = CFrame.new(0, 5, -40)
	Floor.roomKeys() -- (out of the Ballroom: the pad goes, as its loop does every half second)
	advance(1)
	check("no errors with Lights Out on the floor", #errors == 0, errors[1])
end

---------------------------------------------------------------------------------------------------
-- 7. The panels
---------------------------------------------------------------------------------------------------
UserInputService.PreferredInput = if DEVICE.touch then EnumShim.PreferredInput.Touch else EnumShim.PreferredInput.KeyboardAndMouse
check("Settings opens", press("Settings"))
advance(1)
snapshot("settings")
check("no errors in Settings", #errors == 0, errors[1])
local Root = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
Root.close()
advance(1)
invokeResults.GetBoard = {
	["nightly:tonight"] = { entries = { { userId = 1, name = "Ada", score = 4210 }, { userId = 2, name = "Ben", score = 3900 } }, available = true, count = 2 },
	["library:all"] = { entries = { { userId = 2, name = "Ben", score = 1540 } }, available = true },
}
local BoardPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "BoardPanel")
BoardPanel.open()
advance(1)
check("the leaderboard shows tonight's names", textOnScreen("Ben") ~= nil)
check("...with no tabs for the rooms that became the attractions (Velvet, Obsidian, Midnight)", textOnScreen("Velvet") == nil and textOnScreen("Obsidian") == nil and textOnScreen("Midnight") == nil and textOnScreen("Salon") ~= nil)
snapshot("board")
check("the Library tab is there", press("Library"))
advance(0.5)
check("the Library board shows ratings", textOnScreen("1540") ~= nil)
Root.close()
advance(1)
local HowToPlay = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HowToPlay")
do
	local helpKey = find(playerGui, function(d)
		return d.Name == "HowToPlayKey"
	end)
	if module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hud").folded() then
		-- (Build 121: on every screen now, the calm top row) (Build 96) On a phone (Build 104: or a narrow tablet) the top row is Play, Shop and Menu: How to play is a Menu tile.
		module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "MenuPanel").open()
		advance(0.8)
		check("How to play: not on the top row, a tile in the Menu (with Settings)", helpKey ~= nil and helpKey.Visible == false and textOnScreen("How to play") ~= nil and textOnScreen("Settings") ~= nil)
		module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").close()
		advance(0.5)
	else
		check("How to play: a key at the top right, beside Shop and Menu", helpKey ~= nil and helpKey.Visible == true and helpKey.Parent and helpKey.Parent.Name == "TopRight")
	end
	if helpKey then
		signalOf(helpKey, "Activated"):Fire()
	end
	advance(1)
	check("How to play: the game in plain words (the house's games, and the aim: the wealthiest guest)", textOnScreen("How to play") ~= nil and textOnScreen("a grand house full of games") ~= nil and textOnScreen("become the wealthiest guest") ~= nil)
	check("...your first five minutes, step by step", textOnScreen("See every game") ~= nil and textOnScreen("Start with Steal a Luxe") ~= nil and textOnScreen("Or sit at a table") == nil and textOnScreen("Spend it") ~= nil)
	check("...with a key to every game's card (Open it), and one to Steal a Luxe's door", press("Open it") and (function()
		advance(0.8)
		local open = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "DirectoryPanel").isOpen()
		module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").close()
		advance(0.5)
		return open
	end)())
	if helpKey then
		signalOf(helpKey, "Activated"):Fire()
	end
	advance(1)
	check("...five pages, and a Next key to read on", textOnScreen("Basics") ~= nil and textOnScreen("Card tables") ~= nil and textOnScreen("Rooms") ~= nil and textOnScreen("Extras") ~= nil and textOnScreen("Next: Rooms") ~= nil)
	snapshot("howto-basics")
	press("Card tables") -- (Build 111: the card tables are the last page now)
	advance(0.6)
	check("Sorting: the six cases, each with what it holds", textOnScreen("WATCHES") ~= nil and textOnScreen("JEWELRY") ~= nil and textOnScreen("MONEY") ~= nil and textOnScreen("KEYS") ~= nil and textOnScreen("ACCESSORIES") ~= nil and textOnScreen("COLLECTIBLES") ~= nil and textOnScreen("Bars, notes, coins") ~= nil)
	check("...and how it works: moving a piece, a wrong case, the gold thread, rounds, clocks", textOnScreen("Moving a piece") ~= nil and textOnScreen("A wrong case") ~= nil and textOnScreen("thread of gold") ~= nil and textOnScreen("Bank the run") ~= nil and textOnScreen("Clocks") ~= nil)
	snapshot("howto-sorting")
	press("Rooms")
	advance(0.6)
	local places = { "The Salon", "Steal a Luxe", "The Maison Basement", "The Executive Suite", "The Grand Ballroom", "The Grand Auction", "Luxury Island", "The Concierge", "The Boutique", "The Vault", "The Terrace", "Your Suite" }
	local missing = {}
	for _, name in places do
		if not textOnScreen(name) then
			table.insert(missing, name)
		end
	end
	check("The rooms: every place in a line", #missing == 0, table.concat(missing, ", "))
	check("...the Suite, the Vault and the rest, each in a line", textOnScreen("ring the bell inside to furnish them") ~= nil and textOnScreen("Your collection and your badges, kept for good.") ~= nil)
	check("...and the Executive Suite as it is now: the hourly heist, joined before the hour, no invitation", textOnScreen("Join by the hour") ~= nil and textOnScreen("Find 7 clues") ~= nil and textOnScreen("Up to 2,000,000 Gilt") ~= nil and textOnScreen("You need an invitation") == nil and textOnScreen("stun pistol") == nil)
	check("(Build 137) each game a picture: its glyph in a disc of its colour, three beats, what it pays", (function()
		local games = 0
		for _, d in playerGui:GetDescendants() do
			if d.Name == "Row" and d:FindFirstChild("Icon") and d:FindFirstChild("Words") and d.Words:FindFirstChild("Beats") and d.Words:FindFirstChild("Prize") then
				local chips = 0
				for _, c in d.Words.Beats:GetChildren() do
					if c.Name == "Chip" then
						chips += 1
					end
				end
				if chips == 3 then
					games += 1
				end
			end
		end
		return games == 6
	end)())
	check("...and no room that isn't there any more (the old timed rooms, round IV)", textOnScreen("The Velvet Room") == nil and textOnScreen("round IV") == nil)
	local goKeys = 0
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Key" and norm(d.Text) == "go" then
			goKeys += 1
		end
	end
	check("...each with a Go key", goKeys == #places, goKeys)
	snapshot("howto-rooms")
	local goes = sentOps("Travel", "go")
	local salonGo
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Key" and d.Parent and d.Parent:FindFirstChild("Words") and d.Parent.Words:FindFirstChild("Title") and d.Parent.Words.Title.Text == "The Salon" then
			salonGo = d
		end
	end
	if salonGo then
		signalOf(salonGo, "Activated"):Fire()
	end
	advance(0.5)
	local last = sent[#sent]
	check("Go asks the house to take you there (the house moves you)", sentOps("Travel", "go") == goes + 1 and last.remote == "Travel" and last.message.place == "salon")
	check("...and the guide steps aside", textOnScreen("Every place in the house") == nil)
	serverSays("Travel", { op = "arrived", place = "salon", name = "The Salon" })
	advance(0.3)
	check("...you're told when you're there", textOnScreen("You're here") ~= nil)
	serverSays("Travel", { op = "refused", why = "Stand up first." })
	advance(0.3)
	check("...or why not", textOnScreen("Stand up first.") ~= nil)
	HowToPlay.open()
	advance(1)
	check("opened again: back on the page last read", textOnScreen("Every place in the house") ~= nil)
	press("Extras")
	advance(0.6)
	check("Extras: the Grand Prix, the Grand Ballroom, the Library, curios and brainrots, holidays, events", textOnScreen("The Grand Prix") ~= nil and textOnScreen("The Grand Ballroom") ~= nil and textOnScreen("The Library") ~= nil and textOnScreen("Curios and brainrots") ~= nil and textOnScreen("Holiday games") ~= nil and textOnScreen("Events") ~= nil)
	check("...each in a line, with what you get on a gold chip", textOnScreen("A race every 10 minutes") ~= nil and textOnScreen("the chairs, the lights, the spinner") ~= nil and textOnScreen("Gilt for the top three") ~= nil and textOnScreen("The last lamp lit wins the pot") ~= nil)
	snapshot("howto-extras")
	press("Gilt & Shop")
	advance(0.6)
	check("Gilt & the Shop: Gilt, Gems, the Shop (prices always shown first), levels, tonight's table (optional)", textOnScreen("Gems") ~= nil and textOnScreen("price shown first") ~= nil and textOnScreen("Optional") ~= nil)
	press("Basics")
	advance(0.6)
	check("Build 98: the Basics don't send anyone to the Salon's tables (no See how on a table step)", textOnScreen("See how") == nil and textOnScreen("Or sit at a table") == nil)
	Root.close()
	advance(0.5)
	HowToPlay.sorting()
	advance(1)
	check("the sorting, step by step, with the pieces turning", textOnScreen("Pick one up") ~= nil)
	snapshot("howto")
	Root.close()
	advance(1)
end
serverSays("Guest", { op = "inviteLibrary" })
check("the Concierge's invite opens the prompt", shared.invites == 3)
check("no errors in the panels", #errors == 0, errors[1])

---------------------------------------------------------------------------------------------------
-- 7b. The Boutique, the Wardrobe, the Ledger and a gift
---------------------------------------------------------------------------------------------------
local oxblood = { id = "table_oxblood", name = "Oxblood Felt", kind = "table", kindName = "Table styles", line = "Deep red felt.", robux = 249, owned = false, style = { felt = roblox.Color3.fromRGB(74, 18, 26), rim = roblox.Color3.fromRGB(198, 160, 82) } }
local ledgerView = { term = "2026-autumn", points = 2100, page = 2, pages = 50, progress = 0.1, leather = false, nextFree = { "100 Gilt" }, nextLeather = { "x", "y" }, nextPage = 3 }
invokeResults.ShopAsk = {
	-- (A shelf of every kind, each drawn as itself.)
	today = {
		oxblood,
		{ id = "lamp_rose", name = "Rose Glass", kind = "lamp", kindName = "Lamps", line = "A lamp with a blush in it.", robux = 149, owned = false, style = { colour = roblox.Color3.fromRGB(255, 196, 196) } },
		{ id = "trail_ruby", name = "Ruby", kind = "trail", kindName = "Trails", line = "A red thread, bright as a stone.", robux = 99, owned = false, style = { colour = roblox.Color3.fromRGB(224, 64, 84) } },
		{ id = "card_damask", name = "Damask", kind = "card", kindName = "Card backs", line = "A woven pattern in burgundy.", robux = 99, owned = false, style = { back = roblox.Color3.fromRGB(62, 18, 28), pattern = "damask" } },
		{ id = "look_gown", name = "Silk Evening Gown", kind = "look", kindName = "Looks", line = "Midnight silk to the floor.", robux = 299, owned = false, style = { outfit = "gown" } },
		{ id = "plate_filigree", name = "Gold Filigree", kind = "nameplate", kindName = "Nameplates", line = "Fine gold wire on black.", robux = 149, owned = false, style = { frame = roblox.Color3.fromRGB(198, 160, 82), fill = roblox.Color3.fromRGB(26, 20, 12), line = roblox.Color3.fromRGB(250, 230, 170) } },
	}, featured = {}, season = { id = "harvest", name = "Harvest Nights", price = 599, pieces = {} },
	gilt = {}, goldKey = { owned = false, price = 499 }, ledger = { view = ledgerView, price = 399 },
	introduction = nil, guests = { { userId = 2, name = "Ben" } }, standing = "Guest", balance = 0, credits = {},
	ok = true, prompted = true,
}
serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 1200, goldKey = false, credits = {}, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
serverSays("Shop", { op = "open", panel = "boutique" })
advance(1)
check("the Boutique opens from the counter", textOnScreen("The Boutique") ~= nil)
-- (Build 96: it opens on Featured; today's six are a tab away.)
press("Today")
advance(0.3)
snapshot("boutique")
check("today's piece is on the shelf with its live price", textOnScreen("Oxblood Felt") ~= nil and textOnScreen("249") ~= nil)
check("the Gilt balance shows", textOnScreen("1,200 Gilt") ~= nil)
check("Buy asks the server", press("Buy · " .. utf8.char(0xE002) .. " 249") and (function()
	for _, sm in sent do
		if sm.remote == "ShopAsk" and sm.message[1] and sm.message[1].op == "buy" then
			return true
		end
	end
	return false
end)())
check("Gift lists the guests", press("Gift") and textOnScreen("Ben") ~= nil)
press("Not now")
advance(0.5)
check("the Gold Key tab", press("The Gold Key") and textOnScreen("+20% on all Gilt") ~= nil)
check("the Ledger tab", press("The Ledger") and textOnScreen("Page 2 of 50") ~= nil)
local Root2 = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
Root2.close()
advance(1)
invokeResults.ShopAsk = { kinds = { table = { oxblood } }, equipped = { table = "" }, names = {} }
module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "WardrobePanel").open() -- (Build 127: the mirror opens the Dressing Room; the full wardrobe is a key away)
advance(1)
check("the Wardrobe lists what you own", textOnScreen("The Wardrobe") ~= nil and textOnScreen("Oxblood Felt") ~= nil)
snapshot("wardrobe")
Root2.close()
advance(1)
-- A full Wardrobe: far more than fits, so it scrolls (on a phone too), and Close stays in the panel.
do
	local many = {}
	for i = 1, 9 do
		table.insert(many, { id = "table_" .. i, name = "Oxblood Felt " .. i, kind = "table", style = oxblood.style })
	end
	invokeResults.ShopAsk = { kinds = { table = many, lamp = many, trail = many, nameplate = many }, equipped = { table = "" }, names = {} }
	module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "WardrobePanel").open() -- (Build 127: the mirror opens the Dressing Room; the full wardrobe is a key away)
	advance(1)
	local panel = find(playerGui, function(d)
		return d.Name == "Wardrobe" and d:IsA("Frame")
	end)
	local list = panel and panel:FindFirstChild("List", true)
	check("a full Wardrobe scrolls: its list has a set height inside the panel, the rest scrolls", list ~= nil and list:IsA("ScrollingFrame") and list.AutomaticSize == roblox.Enum.AutomaticSize.None and list.Size.Y.Scale == 1 and list.Size.Y.Offset < 0 and list.AutomaticCanvasSize == roblox.Enum.AutomaticSize.Y)
	check("...and Close is always there, under the list", panel ~= nil and textOnScreen("Close") ~= nil)
	local overlapping = 0
	for _, d in (list and list:GetDescendants() or {}) do
		if d:IsA("TextButton") and d:FindFirstChild("Swatch") then
			local padding = d:FindFirstChildOfClass("UIPadding")
			if d.TextXAlignment ~= roblox.Enum.TextXAlignment.Left or not padding or padding.PaddingLeft.Offset < 28 then
				overlapping += 1
			end
		end
	end
	check("...each colour dot in its own space, the name beside it (never over it)", overlapping == 0, overlapping)
	Root2.close()
	advance(1)
	-- (Build 119) The wealth ranks' pieces: had ones to wear, the rest locked with the rank to reach.
	invokeResults.ShopAsk = {
		kinds = { trail = { { id = "trail_rank_climber", name = "Bronze Ribbon", kind = "trail", style = { colour = roblox.Color3.fromRGB(205, 140, 90) } } } },
		equipped = { trail = "" },
		names = {},
		ranks = {
			{ id = "trail_rank_climber", name = "Bronze Ribbon", kind = "trail", rank = 2, rankName = "Climber", owned = true, style = { colour = roblox.Color3.fromRGB(205, 140, 90) } },
			{ id = "look_rank_sovereign", name = "The Sovereign's Crown", kind = "look", rank = 10, rankName = "Sovereign of the Maison", owned = false, style = { accessory = "crown" } },
		},
	}
	module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "WardrobePanel").open() -- (Build 127: the mirror opens the Dressing Room; the full wardrobe is a key away)
	advance(1)
	check("(Build 119) the Wardrobe shows every wealth rank's piece, and how many are had", textOnScreen("WEALTH RANK PIECES  ·  1 OF 2") ~= nil or textOnScreen("Wealth rank pieces  ·  1 of 2") ~= nil)
	check("...a piece still to reach says the rank it takes", textOnScreen("🔒 Sovereign of the Maison") ~= nil)
	snapshot("wardrobe-ranks")
	local sentBefore = #sent
	press("🔒 Sovereign of the Maison")
	advance(0.5)
	local equipAsked = false
	for i = sentBefore + 1, #sent do
		if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "equip" then
			equipAsked = true
		end
	end
	check("...pressing a locked one says how to get it, and asks the server for nothing", not equipAsked and textOnScreen("Reach Sovereign of the Maison to unlock it: grow your Fortune.") ~= nil)
	snapshot("wardrobe-full")
	Root2.close()
	advance(1)
	-- (Build 124) Every outfit, aura and trail still to find, each saying how it's had.
	invokeResults.ShopAsk = {
		kinds = { trail = { { id = "trail_jade", name = "Jade Wake", kind = "trail", style = { colour = roblox.Color3.fromRGB(90, 200, 150) } } } },
		equipped = { trail = "" },
		names = {},
		find = {
			look = { { id = "look_level_15", name = "Gold Studs", kind = "look", how = "Reach level 15", style = { accessory = "earrings" } } },
			trail = {
				{ id = "trail_level_5", name = "First Steps in Gold", kind = "trail", how = "Reach level 5", style = { colour = roblox.Color3.fromRGB(240, 200, 90) } },
				{ id = "trail_ember", name = "Ember Wake", kind = "trail", how = "In the Boutique for 2,000 Gilt", style = { colour = roblox.Color3.fromRGB(240, 120, 60) } },
			},
		},
	}
	module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "WardrobePanel").open() -- (Build 127: the mirror opens the Dressing Room; the full wardrobe is a key away)
	advance(1)
	check("Build 124: the Wardrobe shows what's still to find, kind by kind", textOnScreen("Still to find  ·  1") ~= nil and textOnScreen("Still to find  ·  2") ~= nil)
	check("...each piece with how it's had", textOnScreen("Gold Studs") ~= nil and textOnScreen("Reach level 15") ~= nil and textOnScreen("In the Boutique for 2,000 Gilt") ~= nil)
	check("...a padlock on each, and the pieces owned still there to wear", find(playerGui, function(d)
		return d.Name == "Find_trail_ember" and d:FindFirstChild("Locked") ~= nil
	end) ~= nil and textOnScreen("Jade Wake") ~= nil)
	check("...an outfit section even with no outfit owned yet (the house's own, and the rest to find)", find(playerGui, function(d)
		return d.Name == "Row_look"
	end) ~= nil)
	snapshot("wardrobe-find")
	do
		local sentBefore = #sent
		local pieceKey = find(playerGui, function(d)
			return d.Name == "Find_look_level_15" and d:IsA("TextButton")
		end)
		if pieceKey then
			signalOf(pieceKey, "Activated"):Fire()
		end
		advance(0.5)
		local equipAsked = false
		for i = sentBefore + 1, #sent do
			if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "equip" then
				equipAsked = true
			end
		end
		check("...pressing one says how again, and asks the server for nothing", pieceKey ~= nil and not equipAsked and textOnScreen("Reach level 15.") ~= nil)
	end
	Root2.close()
	advance(1)
end
-- (Build 127) The Dressing Room: only what's yours, in four tabs, and you in 3D beside it.
;(function()
	local DR = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "DressingRoom")
	local rgbT = roblox.Color3.fromRGB
	local closet = {
		kinds = {
			look = {
				{ id = "look_fittedcap", name = "Fitted Cap", kind = "look", rarity = "Rare", slot = "head", worn = true, owned = true, line = "Black fitted, gold logo.", style = { accessory = "cap", colour = rgbT(16, 16, 20) } },
				{ id = "look_cubanchain", name = "Cuban Link Chain", kind = "look", rarity = "Rare", slot = "neck", worn = true, owned = true, line = "A heavy gold chain.", style = { accessory = "chain", colour = rgbT(236, 190, 80) } },
				{ id = "look_velvet", name = "Velvet Smoking Jacket", kind = "look", rarity = "Epic", slot = "body", worn = false, owned = true, line = "Black velvet.", style = { outfit = "velvet", drawn = "jacket", colour = rgbT(18, 16, 20) } },
				{ id = "look_tennischain", name = "Diamond Tennis Chain", kind = "look", rarity = "Epic", slot = "neck", worn = false, owned = true, line = "A line of diamonds.", style = { accessory = "chain", colour = rgbT(226, 240, 255) } },
			},
			trail = { { id = "trail_ruby", name = "Ruby", kind = "trail", rarity = "Uncommon", owned = true, line = "A ruby-red streak.", style = { colour = rgbT(224, 64, 84) } } },
			nameplate = { { id = "plate_filigree", name = "Gold Filigree", kind = "nameplate", rarity = "Rare", owned = true, line = "Fine gold wire.", style = { frame = rgbT(198, 160, 82) } } },
			table = { { id = "table_oxblood", name = "Oxblood Felt", kind = "table", owned = true, style = {} } },
		},
		equipped = { look = "look_cubanchain", trail = "trail_ruby", nameplate = "" },
		outfit = { head = "look_fittedcap", neck = "look_cubanchain" },
		find = { look = { { id = "look_giltcrown", name = "The Gilded Crown", kind = "look", how = "In the Boutique" } } },
		ok = true,
	}
	local gems = { ok = true, gems = 50, owned = { aura_galaxy = true, title_legend = true, gtrail_prism = true, comp_owl = true }, aura = "aura_galaxy", title = "", trail = "", companion = "" }
	local e = DR.entries(closet, gems)
	check("Build 127: the Dressing Room lists only what's yours, by tab", #e.look == 4 and #e.aura == 1 and #e.title == 2 and #e.trail == 2, #e.look, #e.aura, #e.title, #e.trail)
	check("...what's on you first (both pieces of the outfit), then the rarest", e.look[1].worn and e.look[2].worn and not e.look[3].worn and e.look[3].rarity == "Epic")
	check("...the Gem Shop's pieces with a rarity from their price (Galaxy, 400 Gems: Legendary), worn as the server says", e.aura[1].source == "gem" and e.aura[1].rarity == "Legendary" and e.aura[1].worn)
	check("...titles and nameplates together on the Titles tab", e.title[1].slot ~= nil and e.title[2].slot ~= nil and e.title[1].slot ~= e.title[2].slot)
	local tennis
	for _, x in e.look do
		if x.id == "look_tennischain" then
			tennis = x
		end
	end
	local tried = DR.tryOn(e.look, tennis)
	check("...trying a chain on swaps it for the chain you wear, the cap stays", #tried == 2 and tried[1] == "look_fittedcap" and tried[2] == "look_tennischain", table.concat(tried, ","))
	local function live()
		local n = 0
		for _, h in renderStepped.handlers do
			if h.live then
				n += 1
			end
		end
		return n
	end
	local before = live()
	invokeResults.ShopAsk = closet
	invokeResults.GemAsk = gems
	-- (The magic circle of an aura worn in the house isn't copied onto the stand-in.)
	local hubPart = roblox.Instance.new("Part")
	hubPart.Name = "MaisonCircleHub"
	hubPart.Parent = character
	serverSays("Shop", { op = "open", panel = "wardrobe" })
	advance(1)
	hubPart:Destroy()
	check("Build 127: the mirror opens the Dressing Room", textOnScreen("The Dressing Room") ~= nil and textOnScreen("Fitted Cap") ~= nil)
	check("...with the four tabs", textOnScreen("Outfits") ~= nil and textOnScreen("Titles") ~= nil and textOnScreen("Auras") ~= nil and textOnScreen("Trails") ~= nil)
	check("...only what you own (nothing still to find, no table felts)", textOnScreen("The Gilded Crown") == nil and textOnScreen("Oxblood Felt") == nil)
	local vp = find(playerGui, function(d)
		return d:IsA("ViewportFrame") and d.Name == "Avatar"
	end)
	local world = vp and vp:FindFirstChildOfClass("WorldModel")
	local model = world and world:FindFirstChild("Likeness")
	check("...you, in 3D, on a lit pedestal", model ~= nil and world:FindFirstChild("Pedestal") ~= nil and world:FindFirstChild("Ring") ~= nil and vp:FindFirstChildOfClass("Camera") ~= nil)
	check("...a copy of you without the aura you wear in the house (the preview draws its own)", model ~= nil and model:FindFirstChild("MaisonCircleHub") == nil and model:FindFirstChild("Head") ~= nil)
	local function pieces()
		local out = {}
		for _, c in (model and model:GetChildren() or {}) do
			if c.Name == "MaisonOutfit" then
				table.insert(out, c:GetAttribute("Piece"))
			end
		end
		table.sort(out)
		return table.concat(out, ",")
	end
	check("...dressed in what you wear: the cap and the chain at once", pieces() == "look_cubanchain,look_fittedcap", pieces())
	local tags = 0
	for _, d in playerGui:GetDescendants() do
		if d.Name == "Wearing" and d:IsA("TextLabel") then
			tags += 1
		end
	end
	check("...each piece on you marked WEARING", tags == 2, tags)
	check("...turning while it's open (one RenderStepped)", live() == before + 1, before, live())
	local function cardOf(id)
		return find(playerGui, function(d)
			return d.Name == "Card_" .. id and d:IsA("TextButton")
		end)
	end
	signalOf(cardOf("look_tennischain"), "Activated"):Fire()
	advance(0.3)
	check("Build 127: tapping a piece tries it on you before you wear it", pieces() == "look_fittedcap,look_tennischain" and textOnScreen("Diamond Tennis Chain") ~= nil, pieces())
	check("...its rarity said", textOnScreen("EPIC") ~= nil)
	snapshot("dressing-room")
	local mark = #sent
	check("...Wear puts it on", press("Wear"))
	advance(0.5)
	local asked
	for i = mark + 1, #sent do
		local m = sent[i].message[1]
		if sent[i].remote == "ShopAsk" and m and m.op == "equip" then
			asked = m
		end
	end
	check("...asking the Boutique's counter for that piece", asked ~= nil and asked.kind == "look" and asked.id == "look_tennischain")
	signalOf(cardOf("look_fittedcap"), "Activated"):Fire()
	advance(0.3)
	mark = #sent
	check("...a piece you wear can be taken off (that part only)", press("Take off"))
	advance(0.5)
	asked = nil
	for i = mark + 1, #sent do
		local m = sent[i].message[1]
		if sent[i].remote == "ShopAsk" and m and m.op == "equip" then
			asked = m
		end
	end
	check("...by its part of the body", asked ~= nil and asked.id == "" and asked.slot == "head", asked and asked.slot)
	press("Auras")
	advance(0.5)
	local circle = world and world:FindFirstChild("Preview") and world.Preview:FindFirstChild("Circle")
	check("Build 127: a Legendary aura shows a great circle of light under you", circle ~= nil and textOnScreen("Galaxy") ~= nil)
	snapshot("dressing-room-aura")
	press("Trails")
	advance(0.5)
	local ribbons = 0
	for _, d in (world and world.Preview:GetChildren() or {}) do
		if d.Name == "Ribbon" then
			ribbons += 1
		end
	end
	check("...a trail shows as a long ribbon of light from your back", ribbons >= 10, ribbons)
	-- Wearing the Gem Shop's trail takes off the Boutique's.
	signalOf(cardOf("gtrail_prism"), "Activated"):Fire()
	advance(0.3)
	mark = #sent
	press("Wear")
	advance(0.5)
	local gemAsked, shopOff
	for i = mark + 1, #sent do
		local m = sent[i].message[1]
		if sent[i].remote == "GemAsk" and m and m.op == "equip" then
			gemAsked = m
		elseif sent[i].remote == "ShopAsk" and m and m.op == "equip" then
			shopOff = m
		end
	end
	check("...a Gem Shop trail is worn at its own counter, and the Boutique's comes off", gemAsked ~= nil and gemAsked.id == "gtrail_prism" and shopOff ~= nil and shopOff.kind == "trail" and shopOff.id == "")
	press("Titles")
	advance(0.5)
	snapshot("dressing-room-titles")
	check("...the Titles tab shows a title over you", find(playerGui, function(d)
		return d.Name == "TitlePreview" and d.Visible and d.Text ~= ""
	end) ~= nil)
	press("Close")
	advance(1)
	check("Build 127: closed, nothing is left turning", live() == before and not Root2.isOpen("DressingRoom"), before, live())
	invokeResults.GemAsk = nil
end)()
-- (Build 127) After a first haul in Steal a Luxe: "Buy your first upgrade", its key to the Upgrades.
;(function()
	local ObjectiveM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Objective")
	local StateM = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	local saved = { StateM.guest, ObjectiveM.holiday, ObjectiveM.first, ObjectiveM.holding, ObjectiveM.guiding }
	local none = function()
		return nil
	end
	ObjectiveM.holiday, ObjectiveM.first, ObjectiveM.holding, ObjectiveM.guiding = none, none, none, none
	StateM.guest = { nightly = { played = true }, firstVisit = true, tried = { luxe = true, basement = false, gala = false }, luxe = { hauls = 0, upgraded = false } }
	local errorsBefore = #errors
	local before = ObjectiveM.current()
	RemotesStub.event("Attraction").OnClientEvent:Fire({ op = "banked", worth = 7000, gilt = 7000, routeName = "The car", route = "car", pieces = {}, finds = {}, fresh = {}, sets = {}, collected = 1, total = 40 })
	advance(6)
	local after = ObjectiveM.current()
	check("Build 127: a first haul banked, the next goal is the first upgrade (a bigger bag)", (before == nil or before.key ~= "upgrade:luxe") and after ~= nil and after.key == "upgrade:luxe" and after.keyText == "Upgrades" and string.find(after.line, "first upgrade", 1, true) ~= nil, before and before.key, after and after.key)
	local opened = false
	local was = ObjectiveM.openUpgrades
	ObjectiveM.openUpgrades = function()
		opened = true
	end
	if after and after.act then
		after.act()
	end
	ObjectiveM.openUpgrades = was
	check("...its key opens the Upgrades", opened)
	ObjectiveM.upgraded()
	advance(0.2)
	local done = ObjectiveM.current()
	check("...and once one's bought, it's done for good (on to the next game to try)", done ~= nil and done.key ~= "upgrade:luxe" and StateM.guest.luxe.upgraded == true, done and done.key)
	StateM.guest, ObjectiveM.holiday, ObjectiveM.first, ObjectiveM.holding, ObjectiveM.guiding = saved[1], saved[2], saved[3], saved[4], saved[5]
	ObjectiveM.refresh()
	advance(0.2)
	check("...no errors from the first-upgrade goal", #errors == errorsBefore, errors[errorsBefore + 1])
end)()
invokeResults.ShopAsk = ledgerView
serverSays("Shop", { op = "open", panel = "ledger" })
advance(1)
check("the Ledger opens as a book", textOnScreen("Page 2") ~= nil and textOnScreen("100 Gilt") ~= nil)
snapshot("ledger")
Root2.close()
advance(1)
serverSays("Shop", { op = "gift", from = "Ben", item = oxblood })
advance(3.5)
check("a gift arrives wrapped", textOnScreen("From Ben") ~= nil)
press("Open it")
advance(1)
check("opening it shows what it is", textOnScreen("Oxblood Felt") ~= nil)
press("Later")
serverSays("Shop", { op = "pages", pages = { 3 } })
advance(0.5)
check("a page turning is announced", textOnScreen("Page 3 turned") ~= nil)
check("no errors in the Boutique", #errors == 0, errors[1])

-- The Introduction, offered once to a guest in their first week (after their first banked run):
-- its pieces, its price, its real limit, See it and Not now.
do
	local Offer = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "OfferCard")
	Root2.close()
	advance(0.5)
	invokeResults.ShopAsk.introduction = { price = 99, items = { { name = "The Velvet Jacket" }, { name = "A Silver Chime" }, { name = "A Painting for your Suite" } } }
	local opened = false
	Offer.openIntroduction = function()
		opened = true
	end
	run(Offer.introduction)
	advance(3.2)
	check("a first-week guest is shown The Introduction: its pieces, its price and its real limit", textOnScreen("The Introduction") ~= nil and textOnScreen("The Velvet Jacket") ~= nil and textOnScreen("99, and only in your first week") ~= nil)
	snapshot("introduction-offer")
	local see = find(playerGui, function(d)
		return d:IsA("TextButton") and string.sub(d.Name, 1, 10) == "Key_See it"
	end)
	check("...its key says the price too", see ~= nil and string.find(see.Text, "99", 1, true) ~= nil)
	if see then
		signalOf(see, "Activated"):Fire()
	end
	advance(0.6)
	check("...and See it opens the Boutique on its page", opened and textOnScreen("99, and only in your first week") == nil)
	invokeResults.ShopAsk.introduction = nil
end

---------------------------------------------------------------------------------------------------
-- 7c. The five new products: the Offers, a decree written and proclaimed, the banners, the rain,
-- the perk chips
---------------------------------------------------------------------------------------------------
do
	local robux = utf8.char(0xE002)
	local Root3 = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	Root3.close()
	advance(1)
	invokeResults.ShopAsk = {
		today = {}, featured = {}, season = { id = "harvest", name = "Harvest Nights", price = 599, pieces = {} },
		gilt = {}, goldKey = { owned = false, price = 499 }, ledger = { view = ledgerView, price = 399 },
		guests = {}, standing = "Guest", balance = 0, credits = {},
		offers = {
			{ key = "doubleGilt", name = "Double Gilt", line = "Every Gilt you earn, doubled, for good. Your purse fills twice as fast.", price = 399, best = true, action = "prompt", category = "Boost" },
			{ key = "godModeLuck", name = "Luck Booster", line = "2.5× Gilt and 2.5× Ledger pages for 30 minutes of play. Time only runs while you're in the house. Scores are never boosted.", price = 199, action = "prompt", category = "Boost", status = "Active: 23 minutes of play left" },
			{ key = "velocityElite", name = "VIP Velocity Elite", line = "Walk and run 1.5× faster through the house, for good, with a gold trail at your heels. Both can be switched off in Settings.", price = 499, action = "prompt", category = "Status" },
			{ key = "emperorsDecree", name = "Emperor's Decree", line = "Your words, in gold, across every screen in the house for eight seconds.", price = 149, action = "compose", category = "Social" },
			{ key = "megalodonRainmaker", name = "Megalodon Rainmaker", line = "Gold rains on the whole house: every guest gets 150 Gilt, you get 500 more, and everyone sees who made it rain.", price = 699, action = "prompt", category = "Spectacle", disabled = true, why = "Rains are already waiting their turn in this house. Try again in a few minutes." },
			{ key = "giltPurse2", name = "Gilt Chest", line = "25,000 Gilt, straight into your purse.", price = 299, action = "prompt", category = "Gilt" },
		},
		ok = true, prompted = true,
	}
	serverSays("Shop", { op = "open", panel = "boutique" })
	advance(1)
	press("Offers")
	advance(0.3)
	check("the Offers show the new products with Roblox's prices", textOnScreen("Luck Booster") ~= nil and textOnScreen(robux .. " 199") ~= nil and textOnScreen("VIP Velocity Elite") ~= nil)
	do
		-- Every offer row as tall as its words: none runs into the next.
		local rows = {}
		for _, d in playerGui:GetDescendants() do
			if d:IsA("Frame") and string.sub(d.Name, 1, 6) == "Offer_" then
				table.insert(rows, d)
			end
		end
		local grows = #rows > 0
		for _, r in rows do
			grows = grows and r.AutomaticSize == roblox.Enum.AutomaticSize.Y and r:FindFirstChildOfClass("UISizeConstraint") ~= nil
		end
		check("each offer row grows with its words (nothing spills into the next)", grows, #rows)
	end
	-- Buy Gilt: the first page, Gilt for Robux and Double Gilt, nothing else.
	check("Buy Gilt is the Boutique's first page", press("Buy Gilt"))
	advance(0.5)
	check("...the Gilt purses and Double Gilt, with their prices, and nothing else", textOnScreen("Gilt Chest") ~= nil and textOnScreen(robux .. " 299") ~= nil and textOnScreen("Double Gilt") ~= nil and textOnScreen("Luck Booster") == nil)
	snapshot("buy-gilt")
	press("Offers")
	advance(0.5)
	check("Luck's time left shows under it", textOnScreen("Active: 23 minutes of play left") ~= nil)
	snapshot("offers")
	check("an offer that can't be bought now says why", textOnScreen("Rains are already waiting their turn") ~= nil)
	press(robux .. " 199")
	local luckAsked = false
	for _, sm in sent do
		if sm.remote == "ShopAsk" and sm.message[1] and sm.message[1].op == "offer" and sm.message[1].key == "godModeLuck" then
			luckAsked = true
		end
	end
	check("buying an offer sends only its key", luckAsked)
	-- The decree: words first, then the purchase.
	invokeResults.PerkAsk = {
		ok = true,
		presets = { "Good evening, everyone.", "The next round is on me.", "Long live the house!", "To the last lamp lit.", "Sort well, my friends.", "Tonight belongs to all of us." },
		maxLength = 80, seconds = 8, price = 149, onSale = true, held = 0, cooldown = 0, queue = 0, queueMax = 3,
	}
	check("Write it opens the decree", press("Write it"))
	advance(1)
	check("the decree panel: a line to write, the house's own lines", textOnScreen("Emperor's Decree") ~= nil and textOnScreen("Check my words") ~= nil and textOnScreen("Long live the house!") ~= nil)
	check("nothing can be proclaimed before the words are checked", textOnScreen("Proclaim") == nil)
	snapshot("decree")
	local box = find(playerGui, function(d)
		return d:IsA("TextBox") and d.Name == "DecreeText"
	end)
	check("the decree has a text box", box ~= nil)
	if box then
		box.Text = "Long live the house"
	end
	invokeResults.PerkAsk = { ok = true, text = "Long live the house", held = 0, price = 149, cooldown = 0, queue = 0 }
	press("Check my words")
	advance(0.5)
	check("checked: the words as the house will show them, then Proclaim with the price", textOnScreen("“Long live the house”") ~= nil and textOnScreen("Proclaim " .. robux .. " 149") ~= nil)
	snapshot("decree-checked")
	invokeResults.PerkAsk = { ok = true, prompted = true }
	press("Proclaim  " .. robux .. " 149")
	local proclaimed = false
	for _, sm in sent do
		if sm.remote == "PerkAsk" and sm.message[1] and sm.message[1].op == "decreeProclaim" then
			proclaimed = true
		end
	end
	check("Proclaim asks the server", proclaimed)
	advance(1)
	-- What every screen sees.
	serverSays("Purchase", { op = "decree", id = "d1", name = "Ada", user = "ada_k", text = "Long live the house", seconds = 8 })
	advance(1)
	check("a decree appears with who proclaimed it", textOnScreen("Decree of Ada (@ada_k)") ~= nil and textOnScreen("Long live the house") ~= nil)
	snapshot("decree-banner")
	advance(9)
	check("and goes after its seconds", textOnScreen("Decree of Ada (@ada_k)") == nil)
	serverSays("Purchase", { op = "rain", id = "r1", by = "Ray", user = "ray", userId = 9, share = 150, seconds = 20, line = "Ray triggered MEGALODON RAIN!" })
	advance(1)
	check("the rain names who made it rain", textOnScreen("Ray triggered MEGALODON RAIN!") ~= nil)
	check("gold falls around the guest", find(game:GetService("Workspace"), function(d)
		return d.Name == "MegalodonRain"
	end) ~= nil)
	snapshot("rain")
	serverSays("Purchase", { op = "rainShare", id = "r1", gilt = 150, by = "Ray" })
	advance(0.5)
	check("their own share is told", textOnScreen("+150 Gilt from Ray's rain.") ~= nil)
	advance(25)
	-- The perk chips: what's bought and waiting, and Luck's time.
	serverSays("Purchase", { op = "perks", credits = { decree = 1, revive = 2 }, luck = { remaining = 1500, multiplier = 2.5, systems = { "gilt", "ledger" } }, rain = { held = 1, position = 1, nextIn = 30 } })
	advance(1.5)
	check("Luck's time left counts down in a chip", textOnScreen("LUCK BOOSTER 2.5×") ~= nil and (textOnScreen("24:58") ~= nil or textOnScreen("24:59") ~= nil or textOnScreen("24:57") ~= nil))
	check("what's held is listed", textOnScreen("A DECREE TO WRITE (1)") ~= nil and textOnScreen("REVIVES KEPT 2") ~= nil and textOnScreen("YOUR RAIN IS NEXT IN LINE") ~= nil)
	snapshot("perk-chips")
	serverSays("Purchase", { op = "notice", title = "Luck Booster", line = "Your Luck has run its course." })
	advance(0.5)
	check("purchase notices show", textOnScreen("Your Luck has run its course.") ~= nil)
	serverSays("Purchase", { op = "perks", credits = {}, luck = { remaining = 0, multiplier = 2.5, systems = { "gilt", "ledger" } } })
	advance(1.5)
	local chips = find(playerGui, function(d)
		return d.Name == "PerkChips"
	end)
	local left = 0
	for _, c in (if chips then chips:GetChildren() else {}) do
		if c:IsA("TextButton") then
			left += 1
		end
	end
	check("and the chips go when there's nothing to show", chips ~= nil and left == 0, left)
	Root3.close()
	advance(1)
	check("no errors in the new products' screens", #errors == 0, errors[1])
end

-- The Register and the Vault.
local catalogueForTest = module("ReplicatedStorage", "Shared", "Catalogue")
local firstCore = catalogueForTest.coreForCase(catalogueForTest.Cases[1].id)[1]
invokeResults.ShopAsk = {
	register = { [firstCore.id] = { first = 1790000000, count = 7, best = "velvet" } },
	mythics = { { id = "blackDiamond", serial = 412, at = 1790000000, room = "midnight" } },
	standing = "Member", next = { name = "Patron", nights = 14, rounds = 150 }, nights = 5, rounds = 40,
	commissions = { { label = "This evening", text = "File twelve pieces of watches in the Velvet Room", progress = 4, target = 12, done = false, gilt = 150 } },
	odds = { { room = "The Salon", chance = 40000 } }, badges = 3, total = 62,
}
serverSays("Shop", { op = "open", panel = "register" })
advance(1)
check("the Register opens with your standing", textOnScreen("Member") ~= nil and textOnScreen("File twelve pieces") ~= nil)
snapshot("register")
check("a case page shows the found piece in 3D", press(catalogueForTest.Cases[1].name) and textOnScreen(firstCore.name) ~= nil and find(playerGui, function(d)
	return d:IsA("ViewportFrame")
end) ~= nil)
check("...each piece in its own vitrine, the ones not yet found in shadow", find(playerGui, function(d)
	return d.Name == "Entry_" .. firstCore.id and d:FindFirstChild("Spot") ~= nil and d:FindFirstChild("Plinth") ~= nil
end) ~= nil and textOnScreen("Not yet found") ~= nil and textOnScreen("1 OF") ~= nil)
advance(0.5)
snapshot("register-case")
check("the Mythics page prints the odds and the serial", press("Mythics") and textOnScreen("1 in 40,000") ~= nil and textOnScreen("No. 00412") ~= nil)
advance(0.5)
snapshot("register-mythics")
advance(1)
Root2.close()
advance(1)
root.Position = Vector3.new(-8, 5, 50) * GRAND()
root.CFrame = CFrame.new(root.Position)
advance(1.5)
local vaultFolder = workspace.MaisonLocal:FindFirstChild("Vault")
do
	local cabinetsFilled = 0
	if vaultFolder then
		for _, d in vaultFolder:GetChildren() do
			if d.Name ~= "BrainrotGallery" then
				cabinetsFilled += 1
			end
		end
	end
	check("walking into the Vault fills its cabinets with your finds", vaultFolder ~= nil and cabinetsFilled == 2, cabinetsFilled)
	check("...and builds its Brainrot Gallery (Build 105)", vaultFolder ~= nil and vaultFolder:FindFirstChild("BrainrotGallery") ~= nil)
end
root.Position = Vector3.new(0, 5, -40)
root.CFrame = CFrame.new(0, 5, -40)
advance(1.5)
check("and empties them when you leave", workspace.MaisonLocal:FindFirstChild("Vault") == nil)
check("no errors in the Register and the Vault", #errors == 0, errors[1])

-- The Suite: your own furniture, drawn only for you; the Gold Key rooms; nobody else in it.
serverSays("Shop", { op = "state", owned = { "suite_rug_black" }, equipped = {}, gilt = 800, goldKey = false, credits = {}, suite = { rug = "suite_rug_black" }, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
advance(0.5)
local SuiteLayout = module("ReplicatedStorage", "Shared", "Layout").Suite
root.Position = SuiteLayout.arrival + Vector3.new(0, 3, 0)
root.CFrame = CFrame.new(SuiteLayout.arrival + Vector3.new(0, 3, 0))
advance(1)
local suiteFolder = workspace.MaisonLocal:FindFirstChild("Suite")
check("walking into the Suite draws your furniture", suiteFolder ~= nil and suiteFolder:FindFirstChild("rug") ~= nil and suiteFolder:FindFirstChild("sofa") ~= nil)
local SuiteShared = module("ReplicatedStorage", "Shared", "Suite")
local function countPieces(placed, key)
	local n = 0
	for _ in SuiteShared.pieces(placed, key) do
		n += 1
	end
	return n
end
local expected = countPieces({ rug = "suite_rug_black" }, false)
check("the house's own pieces fill the spots you haven't", suiteFolder ~= nil and #suiteFolder:GetChildren() == expected, suiteFolder and #suiteFolder:GetChildren(), expected)
local alcove = CollectionService:GetTagged("SuiteAlcove")[1]
check("without the Gold Key its rooms stay shut", alcove ~= nil and alcove.CanCollide == true)
local sitPrompts = 0
if suiteFolder then
	for _, d in suiteFolder:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "SeatPrompt" then
			sitPrompts += 1
		end
	end
end
check("the Suite's sofas and chairs can be sat on", sitPrompts >= 4, sitPrompts)
do
	-- Another guest in their own Suite at the same moment: they aren't on your screen, nor is
	-- their name, a glow or a light they wear, or their footsteps. The Suite you walk into is yours.
	local ghost = roblox.Instance.new("Model")
	ghost.Name = "Quin"
	local groot = roblox.Instance.new("Part")
	groot.Name = "HumanoidRootPart"
	groot.Position = SuiteLayout.arrival + Vector3.new(4, 3, 0)
	groot.CFrame = CFrame.new(groot.Position)
	groot.Parent = ghost
	local ghead = roblox.Instance.new("Part")
	ghead.Name = "Head"
	ghead.Parent = ghost
	local gplate = roblox.Instance.new("BillboardGui")
	gplate.Name = "Nameplate"
	gplate.Enabled = true
	gplate.Parent = ghead
	local gaura = roblox.Instance.new("ParticleEmitter")
	gaura.Enabled = true
	gaura.Parent = groot
	local glight = roblox.Instance.new("PointLight")
	glight.Enabled = true
	glight.Parent = groot
	local gsteps = roblox.Instance.new("Sound")
	gsteps.Name = "Running"
	gsteps.Volume = 0.5
	gsteps.Parent = groot
	ghost.Parent = workspace
	local quin = { Name = "Quin", DisplayName = "Quin", UserId = 77, Character = ghost, attrs = {} }
	function quin:GetAttribute(k)
		return self.attrs[k]
	end
	table.insert(otherPlayers, quin)
	advance(1)
	check("another guest in the Suite isn't drawn on your screen", groot.LocalTransparencyModifier == 1 and ghead.LocalTransparencyModifier == 1)
	check("...nor their name, a glow or a light they wear, or their footsteps", gplate.Enabled == false and gaura.Enabled == false and glight.Enabled == false and gsteps.Volume == 0)
	local hat = roblox.Instance.new("Part")
	hat.Name = "Handle"
	hat.Parent = ghost
	advance(1)
	check("...nor what they put on while there", hat.LocalTransparencyModifier == 1)
	-- A friend visiting your Suite (the server says so) is there with you: seen.
	quin.attrs.SuiteHost = LocalPlayer.UserId
	advance(1)
	check("a friend visiting your Suite is seen there with you", groot.LocalTransparencyModifier == 0 and gplate.Enabled == true and hat.LocalTransparencyModifier == 0)
	quin.attrs.SuiteHost = nil
	advance(1)
	check("...and unseen again once they're back in their own", groot.LocalTransparencyModifier == 1)
	groot.Position = Vector3.new(0, 5, -40)
	groot.CFrame = CFrame.new(groot.Position)
	advance(1)
	check("once they leave the Suite they're seen again, just as they were", groot.LocalTransparencyModifier == 0 and hat.LocalTransparencyModifier == 0 and gplate.Enabled == true and gaura.Enabled == true and glight.Enabled == true and math.abs(gsteps.Volume - 0.5) < 1e-3)
	-- Stepping into a Suite again: gone from your screen the moment they do (the next frame).
	groot.Position = SuiteLayout.arrival + Vector3.new(4, 3, 0)
	groot.CFrame = CFrame.new(groot.Position)
	advance(0.05)
	check("...and the moment they step into a Suite again, they're gone from yours", groot.LocalTransparencyModifier == 1 and gplate.Enabled == false and gsteps.Volume == 0)
	table.remove(otherPlayers, table.find(otherPlayers, quin))
	ghost:Destroy()
end
serverSays("Shop", { op = "state", owned = { "suite_rug_black", "suite_mirror_gilt" }, equipped = {}, gilt = 800, goldKey = true, credits = {}, suite = { rug = "suite_rug_black", mirror = "suite_mirror_gilt" }, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
advance(0.5)
suiteFolder = workspace.MaisonLocal:FindFirstChild("Suite")
check("with the Gold Key its rooms open", alcove.CanCollide == false and alcove.LocalTransparencyModifier == 1)
check("and the Dressing Room's glass stands", suiteFolder ~= nil and suiteFolder:FindFirstChild("mirror") ~= nil)
check("the rest of the Suite stays as it was", suiteFolder ~= nil and suiteFolder:FindFirstChild("sofa") ~= nil and suiteFolder:FindFirstChild("bed") ~= nil)
-- A friend's Suite (the server checked the friendship): drawn as they've furnished it.
serverSays("Shop", { op = "suiteHost", host = 77, name = "Quin", suite = { rug = "suite_rug_black" }, goldKey = false })
advance(1.5)
local visited = workspace.MaisonLocal:FindFirstChild("Suite")
check("in a friend's Suite it's drawn as they've furnished it (their Gold Key rooms, not yours)", alcove.CanCollide == true and visited ~= nil and visited:FindFirstChild("mirror") == nil and textOnScreen("Quin's Suite") ~= nil)
serverSays("Shop", { op = "open", panel = "suite" })
advance(0.5)
check("their bell is theirs: yours is in your own Suite", textOnScreen("Only Quin furnishes it") ~= nil and textOnScreen("Black Deco Rug") == nil)
serverSays("Shop", { op = "suiteHost" })
advance(1.5)
visited = workspace.MaisonLocal:FindFirstChild("Suite")
check("home again: your own Suite and your Gold Key rooms", alcove.CanCollide == false and visited ~= nil and visited:FindFirstChild("mirror") ~= nil)
-- (Build 121) The dock's More key, and a key on the More card it opens (Gems, Suites, Invite, Codes).
local function viaMore(label: string): boolean
	local moreKey = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Key" and d.Parent ~= nil and d.Parent.Name == "More" and d.Parent.Parent ~= nil and d.Parent.Parent.Name == "QuickDock"
	end)
	if not moreKey then
		return false
	end
	signalOf(moreKey, "Activated"):Fire()
	advance(0.6)
	local k = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == label and d.Parent ~= nil and d.Parent.Name == "Keys"
	end)
	if not k then
		return false
	end
	signalOf(k, "Activated"):Fire()
	return true
end
-- The Suites key (Build 121: on the More card): your Suite, or a friend's.
invokeResults.SuiteAsk = { ok = true, friends = { { userId = 77, name = "Quin" } } }
check("Build 121: the Suites key sits on the More card, a tap from the dock", viaMore("Suites"))
advance(0.5)
check("it offers your own Suite and each friend's", textOnScreen("My Suite") ~= nil and textOnScreen("Quin's Suite") ~= nil)
local quinKey = find(playerGui, function(d)
	return d:IsA("TextButton") and d.Name == "Visit_77"
end)
if quinKey then
	signalOf(quinKey, "Activated"):Fire()
end
advance(0.5)
local visitAsked = nil
for _, m in sent do
	if m.remote == "SuiteAsk" and type(m.message[1]) == "table" and m.message[1].op == "visit" then
		visitAsked = m.message[1].userId
	end
end
check("choosing one asks the server to take you there (it checks you're friends)", visitAsked == 77, visitAsked)
invokeResults.SuiteAsk = nil
invokeResults.ShopAsk = {
	rooms = SuiteShared.RoomNames,
	spots = {
		{
			id = "rug",
			name = "The rug",
			room = "main",
			open = true,
			house = { model = "deco" },
			placed = "suite_rug_black",
			options = {
				{ id = "suite_rug_black", name = "Black Deco Rug", line = "Black wool, a gold fan in the middle.", owned = true, source = "gilt", gilt = 400 },
				{ id = "suite_rug_persian", name = "Night Garden Rug", line = "Deep reds, knotted by hand.", owned = false, source = "gilt", gilt = 800 },
				{ id = "suite_rug_moon", name = "Moonlit Rug", line = "Ink blue, a silver ring.", owned = false, source = "boutique", robux = 149, onSale = true, robuxOnSale = true, giltAlt = 5960 },
				{ id = "suite_trophy_chequered", name = "The Chequered Flag", line = "Black and white, edged in gold: a Grand Prix won.", owned = false, source = "trophy", how = "Win a race in the Grand Prix" },
			},
		},
		{ id = "sofa", name = "The sofa", room = "main", open = true, house = { model = "chesterfield" }, placed = "", options = {} },
		{ id = "desk", name = "The Study: the desk", room = "study", open = false, placed = "", options = {} },
	},
	gilt = 1200,
	goldKey = false,
}
serverSays("Shop", { op = "open", panel = "suite" })
advance(1)
check("the bell opens the Suite's furnishing", textOnScreen("Your Suite") ~= nil and textOnScreen("Black Deco Rug") ~= nil)
check("with a panel open, the prompts in the world step aside", services.ProximityPromptService.Enabled == false)
snapshot("suite")
if MODE == "full" then
	camera.ViewportSize = Vector2.new(1450, 580)
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.1)
	snapshot("suite-laptop")
	camera.ViewportSize = DEVICE.size
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.1)
end
check("the Suite says what it is", textOnScreen("nothing here changes a score") ~= nil or textOnScreen("only you see your Suite") ~= nil)
check("a tab for every room", textOnScreen("The Drawing Room") ~= nil and textOnScreen("The Screening Room") ~= nil and textOnScreen("The Gym") ~= nil)
check("how far along you are", textOnScreen("Your pieces in 1 of 2 places") ~= nil and textOnScreen("1,200 Gilt") ~= nil)
check("a piece for Gilt can be bought right there", textOnScreen("Night Garden Rug") ~= nil and textOnScreen("800 Gilt") ~= nil)
check("a Robux piece, its price plain", textOnScreen("Moonlit Rug") ~= nil and textOnScreen(utf8.char(0xE002) .. " 149") ~= nil)
check("and it can be had for Gilt instead", textOnScreen("5,960 Gilt") ~= nil)
check("a House Trophy: no price, just how it's earned", textOnScreen("The Chequered Flag") ~= nil and textOnScreen("Earned by playing") ~= nil and textOnScreen("Win a race in the Grand Prix") ~= nil)
check("each spot shows a picture of what stands there", (function()
	for _, d in playerGui:GetDescendants() do
		if d:IsA("ViewportFrame") and d.Name == "Picture" and d:FindFirstChildWhichIsA("Model") then
			return true
		end
	end
	return false
end)())
invokeResults.ShopAsk = { ok = true }
check("choosing the house's own piece", press("The house's own"))
advance(0.5)
local lastPlace
for _, sm in sent do
	if sm.remote == "ShopAsk" and sm.message[1] and sm.message[1].op == "place" then
		lastPlace = sm.message[1]
	end
end
check("puts it back", lastPlace ~= nil and lastPlace.spot == "rug" and lastPlace.id == "", lastPlace and lastPlace.id)
check("buying a piece for Gilt", press("800 Gilt"))
advance(0.5)
local bought, placedAfter
for _, sm in sent do
	if sm.remote == "ShopAsk" and sm.message[1] and sm.message[1].op == "buyGilt" then
		bought = sm.message[1]
	elseif sm.remote == "ShopAsk" and sm.message[1] and sm.message[1].op == "place" then
		placedAfter = sm.message[1]
	end
end
check("buys it and puts it straight in its spot", bought ~= nil and bought.item == "suite_rug_persian" and placedAfter ~= nil and placedAfter.id == "suite_rug_persian" and placedAfter.spot == "rug")
check("and says so", textOnScreen("Night Garden Rug is in your Suite.") ~= nil)
invokeResults.ShopAsk = {
	rooms = SuiteShared.RoomNames,
	spots = { { id = "desk", name = "The Study: the desk", room = "study", open = false, placed = "", options = {} } },
	gilt = 1200,
	goldKey = false,
}
check("the Study's tab", press("The Study"))
advance(0.5)
check("a Gold Key room says what it holds and how to get it", textOnScreen("Comes with the Gold Key") ~= nil and textOnScreen("A partners' desk and a globe.") ~= nil and textOnScreen("See the Gold Key") ~= nil)
Root2.close()
advance(0.5)
check("and with it closed, they're back", services.ProximityPromptService.Enabled == true)
root.Position = Vector3.new(0, 5, -40)
root.CFrame = CFrame.new(0, 5, -40)
advance(1)
check("leaving the Suite puts it away", workspace.MaisonLocal:FindFirstChild("Suite") == nil)
check("no errors in the Suite", #errors == 0, errors[1])

-- The Terrace Bar: the menu, its prices plain, an order, a special.
do
	invokeResults.BarAsk = {
		ok = true,
		gilt = 60,
		pour = false,
		items = {
			{ id = "lemonade", name = "Sparkling Lemonade", kind = "drink", line = "Pressed lemons, cane sugar and soda, over ice.", gilt = 25, servings = 6 },
			{ id = "fries", name = "Truffle Fries", kind = "snack", line = "Thin fries, parmesan and truffle salt, in a paper cup.", gilt = 40, servings = 6 },
			{ id = "strawberries", name = "Chocolate Strawberries", kind = "snack", line = "Five strawberries.", gilt = 80, servings = 5 },
			{ id = "goldSpritz", key = "barGoldSpritz", name = "The Gold-Leaf Spritz", kind = "drink", line = "Sparkling white grape and elderflower.", robux = 25, ready = true, waiting = 0, servings = 8, glow = true },
			{ id = "platter", key = "barGrandPlatter", name = "The Grand Platter", kind = "snack", line = "A silver platter of sweets.", robux = 99, ready = false, waiting = 0, servings = 10, glow = true, share = true },
		},
	}
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BarPrompt"
	services.ProximityPromptService.PromptTriggered:Fire(prompt)
	advance(1)
	check("the bar's prompt opens its menu", textOnScreen("The Terrace Bar") ~= nil and textOnScreen("Sparkling Lemonade") ~= nil)
	snapshot("bar")
	check("every price is plain: Gilt for the menu", textOnScreen("25 Gilt") ~= nil and textOnScreen("40 Gilt") ~= nil)
	check("Robux for the specials", textOnScreen(utf8.char(0xE002) .. " 25") ~= nil)
	check("a special not on sale yet says so", textOnScreen("not on sale yet") ~= nil)
	check("and the menu says what it isn't", textOnScreen("no alcohol, nothing random") ~= nil)
	invokeResults.BarAsk = { ok = true, gilt = 35 }
	check("ordering for Gilt", press("25 Gilt"))
	advance(0.5)
	local order
	for _, sm in sent do
		if sm.remote == "BarAsk" and sm.message[1] and sm.message[1].op == "order" then
			order = sm.message[1]
		end
	end
	check("asks for the item by name, never with a price", order ~= nil and order.id == "lemonade" and order.gilt == nil and order.price == nil)
	check("and closes with a word", Root2.isOpen("Bar") == false and textOnScreen("Sparkling Lemonade. Enjoy it.") ~= nil)
	check("no errors at the bar", #errors == 0, errors[1])
end

-- The Menu, your Collection (curios, the Cabinet, Gems), a find, and a trade.
do
	check("the Menu key is on the screen", press("Menu"))
	advance(0.6)
	check("the Menu lists the house's places", textOnScreen("Your Collection") ~= nil and textOnScreen("Trading") ~= nil and textOnScreen("The Register") ~= nil and textOnScreen("How to play") ~= nil)
	snapshot("menu")
	invokeResults.CurioAsk = {
		ok = true,
		op = "curios",
		items = { croissantino = 3, frogKing = 1, truffle = 1 },
		favs = { frogKing = true },
		recent = { "truffle", "croissantino" },
		gems = 90,
		found = 4,
		squad = { ids = { "croissantino" }, walk = "croissantino", mut = { croissantino = "gold" }, held = 240, rate = 120, cap = 960, slots = 3, wing = false, feast = 960, places = 0, placeNext = 400000, placeMax = 6, prices = { brainrotFeast = 39, brainrotPenthouse = 199 } },
		cabinet = {
			items = { { id = "truffle", gems = 60 }, { id = "caviarTin", gems = 150 } },
			packs = { { key = "gems1", name = "Gem Pouch", gems = 120, robux = 99, ready = true }, { key = "gems2", name = "Gem Case", gems = 650, robux = 449, ready = false } },
		},
	}
	local tile
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Tile_collection" then
			tile = d
		end
	end
	check("the Collection tile opens the Collection", tile ~= nil)
	if tile then
		signalOf(tile, "Activated"):Fire()
	end
	advance(1)
	-- It opens on the brainrot squad: the tip jar, the places, and the ones to put in.
	check("the Collection opens on your brainrot squad: the tip jar filling, what it earns", textOnScreen("TIP JAR") ~= nil and textOnScreen("240 Gilt") ~= nil and textOnScreen("Your squad earns 120 Gilt an hour") ~= nil)
	check("...the squad's places: the one walking with you, empty places, three more in the Penthouse at its price", textOnScreen("YOUR SQUAD  ·  1 / 3") ~= nil and textOnScreen("WALKING ✓") ~= nil and textOnScreen("AN EMPTY PLACE") ~= nil and textOnScreen("PENTHOUSE +3  ·  " .. utf8.char(0xE002) .. " 199") ~= nil)
	check("Build 128: ...and a place more for Gilt, at the server's price", textOnScreen("+1 PLACE  ·  400K GILT") ~= nil)
	check("...a Gold one says so, with its stars and Gilt an hour", textOnScreen("GOLD  ·  COMMON") ~= nil and textOnScreen("★★☆☆☆") ~= nil and textOnScreen((function()
		-- (Build 128) Squads earn at the house's scale now: the card shows the real figure.
		local n = 240 * module("ReplicatedStorage", "Shared", "Brainrots").rateScale()
		local t = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
		return "+" .. t .. " Gilt/hr"
	end)()) ~= nil)
	check("...the Feast says what it pays and its price", textOnScreen("FEAST  +960  ·  " .. utf8.char(0xE002) .. " 39") ~= nil)
	check("...and every brainrot you hold that isn't placed, to add", textOnScreen("Le Roi Grenouille") ~= nil and (function()
		for _, d in playerGui:GetDescendants() do
			if d:IsA("TextButton") and d.Name == "Add_frogKing" then
				return true
			end
		end
		return false
	end)())
	snapshot("brainrots")
	do
		local shelf = find(playerGui, function(d)
			return d.Name == "Shelf" and d:IsA("ScrollingFrame")
		end)
		if shelf then
			shelf.CanvasPosition = Vector2.new(0, 190)
			snapshot("brainrots-squad")
			shelf.CanvasPosition = Vector2.new(0, 0)
		end
	end
	local fullState = invokeResults.CurioAsk
	invokeResults.CurioAsk = { ok = true, gilt = 240 }
	check("Collect asks the server (never says an amount)", press("COLLECT"))
	advance(0.5)
	invokeResults.CurioAsk = fullState
	check("...the request names nothing but the action", (function()
		for i = #sent, 1, -1 do
			local m = if type(sent[i].message) == "table" then sent[i].message[1] else nil
			if sent[i].remote == "CurioAsk" and type(m) == "table" and m.op == "collect" then
				return m.gilt == nil and m.amount == nil
			end
		end
		return false
	end)())
	check("...and the Gilt is said", textOnScreen("+240 Gilt from your brainrots") ~= nil)
	check("Build 124: ...and the coins fly from the jar into your purse", (function()
		local toastsL = playerGui:FindFirstChild("MaisonToasts")
		local n = 0
		for _, d in (toastsL and toastsL:GetDescendants() or {}) do
			if d.Name == "Coin" then
				n += 1
			end
		end
		return n >= 5
	end)())
	advance(2)
	press("Yours")
	advance(0.4)
	check("your curios, with how many you hold", textOnScreen("Lirilì Larilà") ~= nil and textOnScreen("×3") ~= nil and textOnScreen("5 curios, 3 of") ~= nil)
	snapshot("collection")
	local frog
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Curio_frogKing" then
			frog = d
		end
	end
	check("a curio opens its card", frog ~= nil)
	if frog then
		signalOf(frog, "Activated"):Fire()
		advance(0.3)
	end
	check("the card says what it is, its rarity and how it's had", textOnScreen("Crowned at a lily pond") ~= nil and textOnScreen("LEGENDARY") ~= nil and textOnScreen("Found at the tables (Legendary)") ~= nil and textOnScreen("can be traded") ~= nil)
	check("the search finds by name", (function()
		local box
		for _, d in playerGui:GetDescendants() do
			if d:IsA("TextBox") and d.Name == "Search" then
				box = d
			end
		end
		if not box then
			return false
		end
		box.Text = "frog"
		signalOf(box, "prop:Text"):Fire()
		advance(0.2)
		local ok = textOnScreen("Le Roi Grenouille") ~= nil and textOnScreen("Lirilì Larilà") == nil
		box.Text = ""
		signalOf(box, "prop:Text"):Fire()
		advance(0.2)
		return ok
	end)())
	check("the whole book shows the ones still to find", press("Every curio"))
	advance(0.4)
	check("dark, as 'Not found yet'", textOnScreen("Not found yet") ~= nil)
	do
		-- (Build 124) How much of each rarity is found, above the book; tapping one shows it alone.
		local chip = find(playerGui, function(d)
			return d.Name == "Found_Common" and d:IsA("TextButton")
		end)
		local CuriosT = module("ReplicatedStorage", "Shared", "Curios")
		local CPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "CuriosPanel")
		local counts = CPanel.rarityCounts()
		local common = nil
		for _, r in counts do
			if r.rarity == "Common" then
				common = r
			end
		end
		check("Build 124: the whole book says how much of each rarity is found", chip ~= nil and common ~= nil and chip:FindFirstChild("Count") ~= nil and chip.Count.Text == string.format("%d / %d", common.have, common.total) and common.have >= 1, chip and chip:FindFirstChild("Count") and chip.Count.Text)
		check("...a chip for each rarity the book holds", #counts >= 4 and #counts <= #CuriosT.Rarities, #counts)
		if chip then
			signalOf(chip, "Activated"):Fire()
		end
		advance(0.3)
		local onlyCommon = true
		local cardsSeen = 0
		for _, d in playerGui:GetDescendants() do
			local id = string.match(d.Name, "^Curio_(.+)$")
			if id and d:IsA("TextButton") and CuriosT.byId[id] then
				cardsSeen += 1
				if CuriosT.byId[id].rarity ~= "Common" then
					onlyCommon = false
				end
			end
		end
		check("...tapping a rarity shows that rarity alone", chip ~= nil and cardsSeen > 0 and onlyCommon, cardsSeen)
		snapshot("collection-book")
		local again = find(playerGui, function(d)
			return d.Name == "Found_Common" and d:IsA("TextButton")
		end)
		if again then
			signalOf(again, "Activated"):Fire()
		end
		advance(0.3)
	end
	check("the Gems tab", press("Gems"))
	advance(0.4)
	check("packs at Roblox's price, and one not on sale says so", textOnScreen(utf8.char(0xE002) .. " 99") ~= nil and textOnScreen("not on sale yet") ~= nil)
	snapshot("gems")
	Root2.close()
	advance(0.5)
	-- (Build 93) The house's welcome gift: three brainrots to choose from, the chosen one named to
	-- the server and nothing else.
	serverSays("Curio", {
		op = "welcomeGift",
		choices = {
			{ id = "croissantino", name = "Croissantino Furioso", line = "A croissant with a temper. Do not call him a pastry.", rarity = "Common", rate = 60 },
			{ id = "pigeonetto", name = "Pigeonetto Parisiano", line = "Has seen every street in Paris. Judges all of them.", rarity = "Common", rate = 60 },
			{ id = "bananino", name = "Bananino Ballerino", line = "Pirouettes until peeled. Has never once slipped.", rarity = "Common", rate = 60 },
		},
	})
	advance(0.6)
	check("the welcome gift: three to choose from, each with what it earns an hour", textOnScreen("A welcome gift from the house") ~= nil and textOnScreen("Pigeonetto Parisiano") ~= nil and textOnScreen("Bananino Ballerino") ~= nil and textOnScreen("+60 Gilt an hour") ~= nil)
	check("...free, and said so plainly", textOnScreen("Free, and yours to keep") ~= nil)
	do
		-- (Build 123) Each in 3D on its own pedestal, its rarity named; under the pointer it springs up.
		local figures, rarities = 0, 0
		for _, id in { "croissantino", "pigeonetto", "bananino" } do
			local cardG = find(playerGui, function(d)
				return d.Name == "Gift_" .. id
			end)
			local vp = cardG and cardG:FindFirstChild("Figure")
			local world = vp and vp:FindFirstChildOfClass("WorldModel")
			if vp and vp:IsA("ViewportFrame") and world and world:FindFirstChildOfClass("Model") and world:FindFirstChild("Ring") and vp:FindFirstChildOfClass("Camera") ~= nil then
				figures += 1
			end
			local r = cardG and cardG:FindFirstChild("Rarity")
			if r and r.Text == "COMMON" then
				rarities += 1
			end
		end
		check("Build 123: the welcome gift's three stand in 3D, each on a pedestal ringed in its rarity's light", figures == 3, figures)
		check("...each with its rarity named", rarities == 3, rarities)
		local cardP = find(playerGui, function(d)
			return d.Name == "Gift_pigeonetto"
		end)
		local vpP = cardP and cardP:FindFirstChild("Figure")
		local camP = vpP and vpP:FindFirstChildOfClass("Camera")
		local camWas = camP and camP.CFrame
		advance(0.5)
		check("...turning slowly while the card is up", camP ~= nil and camWas ~= nil and (camP.CFrame.Position - camWas.Position).Magnitude > 0.1)
		if cardP then
			signalOf(cardP, "MouseEnter"):Fire()
		end
		advance(0.4)
		local sc = vpP and vpP:FindFirstChildOfClass("UIScale")
		check("...and under the pointer it springs up", sc ~= nil and sc.Scale > 1.05, sc and sc.Scale)
		if cardP then
			signalOf(cardP, "MouseLeave"):Fire()
		end
		advance(0.4)
	end
	snapshot("welcome-gift")
	local giftAsks = {}
	invokeResults.WelcomeGiftAsk = function(request)
		table.insert(giftAsks, request)
		return { ok = true, id = request.id }
	end
	local chooseKey
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Key_Choose" then
			local card = d.Parent
			if card and card.Name == "Gift_pigeonetto" then
				chooseKey = d
			end
		end
	end
	check("each brainrot has its own Choose key", chooseKey ~= nil)
	if chooseKey then
		signalOf(chooseKey, "Activated"):Fire()
	end
	advance(0.6)
	check("...which names only the chosen one to the server", #giftAsks == 1 and giftAsks[1].op == "claim" and giftAsks[1].id == "pigeonetto" and giftAsks[1].n == nil)
	check("...and the card goes", textOnScreen("A welcome gift from the house") == nil)
	invokeResults.WelcomeGiftAsk = nil
	do
		-- (Build 123) A new guest's first Gilt, at once: the goal card says Collect (and what Gilt
		-- is); Collect asks the server, coins fly into the Gilt bar, and the gold hand moves on to
		-- the first game.
		local FirstStepsM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FirstSteps")
		local ObjectiveM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Objective")
		local HandM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GuideHand")
		local RootF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
		RootF.close()
		if HandM.active() then
			HandM.clear()
		end
		check("Build 123: choosing the gift is the first of the first steps", FirstStepsM.state().claimed == true and FirstStepsM.state().collected == false)
		advance(1.2)
		check("...next, the goal card: your first Gilt, with what Gilt is", textOnScreen("Your first Gilt") ~= nil and textOnScreen("Your brainrot has filled its tip jar") ~= nil and textOnScreen("Gilt is the house's money: more brainrots, upgrades and outfits.") ~= nil)
		local key, goalKey = ObjectiveM.keyTarget()
		check("...and one gold key on it: Collect", key ~= nil and goalKey == "first:collect" and norm(key.Text) == norm("Collect"), key and key.Text, goalKey)
		snapshot("first-gilt-card")
		local curioWas = invokeResults.CurioAsk
		local asked = {}
		invokeResults.CurioAsk = function(request)
			table.insert(asked, request)
			if request.op == "collect" then
				return { ok = true, gilt = 800 }
			end
			return { ok = false }
		end
		if key then
			signalOf(key, "Activated"):Fire()
		end
		advance(0.25)
		local coins = 0
		for _, d in playerGui.MaisonToasts:GetDescendants() do
			if d.Name == "Coin" and d:IsA("Frame") then
				coins += 1
			end
		end
		check("...Collect asks the server for the jar (naming no amount)", #asked == 1 and asked[1].op == "collect" and asked[1].gilt == nil)
		check("...and gold coins burst out and fly to the Gilt bar, +800 Gilt rising", coins >= 5 and coins <= 12 and textOnScreen("+800 Gilt") ~= nil, coins)
		snapshot("first-gilt-coins")
		advance(2)
		local left = 0
		for _, d in playerGui.MaisonToasts:GetDescendants() do
			if d.Name == "Coin" and d:IsA("Frame") then
				left += 1
			end
		end
		check("...landing, every one (nothing left on the screen)", left == 0, left)
		check("...then: it keeps earning while you're away, up to 12 hours, and what's next", FirstStepsM.state().collected == true and textOnScreen("First Gilt collected") ~= nil and textOnScreen("Your brainrot keeps earning, even while you're away (up to 12 hours)") ~= nil)
		advance(4)
		local nextKey, nextGoal = ObjectiveM.keyTarget()
		check("...the goal card moves on to the first game", textOnScreen("Your first Gilt") == nil and nextGoal ~= nil and string.sub(nextGoal, 1, 6) ~= "first:", nextGoal)
		check("...with the gold hand on its key, once", FirstStepsM.state().pointed == true and HandM.active() and nextKey ~= nil and HandM.target() == nextKey)
		snapshot("first-goal-hand")
		HandM.clear()
		invokeResults.CurioAsk = curioWas
		advance(0.5)
	end
	;(function()
		-- (Build 145) The house's own wait, on this device, between the gift arriving and the Collect
		-- key, for a new guest who answers at once: the card coming up, then (after Choose) the
		-- brainrot's own reveal, which the server sends with the claim and which goes by itself.
		-- Then the safety net: the house paid the jar in (no Collect pressed within 45 seconds).
		local FirstStepsM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FirstSteps")
		local ObjectiveM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Objective")
		local HandM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GuideHand")
		local RootF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
		FirstStepsM.reset(true)
		RootF.close()
		if HandM.active() then
			HandM.clear()
		end
		advance(0.5)
		local function until_(pred, limit)
			local waited = 0
			while not pred() and waited < limit do
				advance(0.1)
				waited += 0.1
			end
			return if pred() then waited else nil
		end
		local function chooseKey()
			return find(playerGui, function(d)
				return d:IsA("TextButton") and d.Name == "Key_Choose" and d.Visible and d.Parent ~= nil and d.Parent.Name == "Gift_bananino"
			end)
		end
		local giftWas = invokeResults.WelcomeGiftAsk
		invokeResults.WelcomeGiftAsk = function(request)
			if request.op == "claim" then
				-- (The server's own order: the reveal is sent before the answer comes back.)
				serverSays("Curio", { op = "found", id = request.id, line = "A welcome gift from the house. It earns Gilt every hour, even while you're away (up to 12 hours).", gilt = 0 })
				return { ok = true, id = request.id, starter = 1600 }
			end
			return { ok = false }
		end
		serverSays("Curio", {
			op = "welcomeGift",
			choices = {
				{ id = "croissantino", name = "Croissantino", line = "", glyph = "🥐", rarity = "Common", rate = 1600, ability = "" },
				{ id = "pigeonetto", name = "Pigeonetto Parisiano", line = "", glyph = "🐦", rarity = "Common", rate = 1600, ability = "" },
				{ id = "bananino", name = "Bananino Ballerino", line = "", glyph = "🍌", rarity = "Common", rate = 1600, ability = "" },
			},
		})
		local toCard = until_(function()
			return chooseKey() ~= nil and textOnScreen("A welcome gift from the house") ~= nil
		end, 10)
		local key = chooseKey()
		if key then
			signalOf(key, "Activated"):Fire()
		end
		local toCollect = until_(function()
			local _, goal = ObjectiveM.keyTarget()
			return goal == "first:collect" and textOnScreen("Your first Gilt") ~= nil
		end, 15)
		print(string.format("house wait (%s, %dx%d): gift card up in %s s, then the Collect key %s s after Choose", process.args[3] or "desktop", DEVICE.size.X, DEVICE.size.Y, if toCard then string.format("%.1f", toCard) else "never", if toCollect then string.format("%.1f", toCollect) else "never"))
		check("Build 145: the gift's card is up and answerable within a second of the server's offer", toCard ~= nil and toCard <= 1, toCard)
		check("...after Choose, the brainrot's own reveal, then the Collect key within 5 seconds, with no tap", toCollect ~= nil and toCollect <= 5, toCollect)
		invokeResults.WelcomeGiftAsk = giftWas
		-- The safety net: the house paid the first jar in.
		serverSays("Curio", { op = "firstGilt", gilt = 1620 })
		advance(0.25)
		local coins = 0
		for _, d in playerGui.MaisonToasts:GetDescendants() do
			if d.Name == "Coin" and d:IsA("Frame") then
				coins += 1
			end
		end
		check("...the first Gilt paid in by the house: the same coins fly into the Gilt bar", coins >= 5 and coins <= 12 and textOnScreen("+1,620 Gilt") ~= nil, coins)
		check("...and it says so: paid in for you, collect it yourself next time", textOnScreen("+1,620 Gilt from your brainrot's tip jar, paid in for you") ~= nil and textOnScreen("collect it yourself next time") ~= nil and FirstStepsM.state().collected == true)
		snapshot("first-gilt-paid-in")
		advance(4)
		local nextKey, nextGoal = ObjectiveM.keyTarget()
		check("...the goal card moves on to the first game, with the gold hand on it", nextGoal ~= nil and string.sub(nextGoal, 1, 6) ~= "first:" and FirstStepsM.state().pointed == true and HandM.active() and HandM.target() == nextKey, nextGoal)
		HandM.clear()
		serverSays("Curio", { op = "firstGilt", gilt = -5 })
		serverSays("Curio", { op = "firstGilt", gilt = "lots" })
		advance(0.5)
		check("...and nonsense from the remote is ignored", #errors == 0, errors[1])
		advance(0.5)
	end)()
;(function()
		-- (Build 146) A brand-new guest's introduction: how the house works in three cards, then
		-- the gift (its last card's key, a skip, or its close key all bring the gift up).
		local FirstStepsM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FirstSteps")
		local TutorialM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Tutorial")
		local HandM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GuideHand")
		local RootF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
		local Plaque = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FortunePlaque")
		local function fresh()
			FirstStepsM.reset(true)
			TutorialM.reset()
			RootF.close()
			if HandM.active() then
				HandM.clear()
			end
			advance(0.5)
		end
		local function until_(pred, limit)
			local waited = 0
			while not pred() and waited < limit do
				advance(0.1)
				waited += 0.1
			end
			return if pred() then waited else nil
		end
		local function tutorialKey(name)
			return find(playerGui, function(d)
				if not (d:IsA("TextButton") and d.Name == name and d.Visible) then
					return false
				end
				local a = d.Parent
				while a and a.Name ~= "Tutorial" do
					a = a.Parent
				end
				return a ~= nil
			end)
		end
		local function press(name)
			local k = tutorialKey(name)
			if k then
				signalOf(k, "Activated"):Fire()
			end
			advance(0.4)
			return k ~= nil
		end
		local choices = {
			{ id = "croissantino", name = "Lirilì Larilà", line = "An elephant who is mostly cactus, in very big sandals.", glyph = "🐘", rarity = "Common", rate = 1600, ability = "" },
			{ id = "pigeonetto", name = "Bombombini Gusini", line = "A goose who is also a jet.", glyph = "✈️", rarity = "Common", rate = 1600, ability = "" },
			{ id = "bananino", name = "Chimpanzini Bananini", line = "A chimp in a banana.", glyph = "🐒", rarity = "Common", rate = 1600, ability = "" },
		}
		fresh()
		serverSays("Curio", { op = "tutorial", choices = choices })
		local toCard = until_(function()
			return textOnScreen("Become the richest guest") ~= nil
		end, 15)
		print(string.format("introduction (%s, %dx%d): first card up in %s s", process.args[3] or "desktop", DEVICE.size.X, DEVICE.size.Y, if toCard then string.format("%.1f", toCard) else "never"))
		check("Build 146: a new guest is first told what the game is: become the richest guest", toCard ~= nil and toCard <= 2 and textOnScreen("HOW THE MAISON WORKS  ·  1 OF 3") ~= nil, toCard)
		check("...with no gift on the screen yet, and the first steps holding the rest back", textOnScreen("A welcome gift from the house") == nil and FirstStepsM.state().offered == true and not FirstStepsM.settled())
		local plaque = Plaque.target()
		check("...the gold hand on their Fortune, the plaque in sight under the card", plaque ~= nil and plaque.Visible and HandM.active() and HandM.target() == plaque, HandM.target() and HandM.target().Name)
		do
			-- The card fits the screen, low down, keys and all.
			local card = find(playerGui, function(d)
				return d.Name == "Tutorial" and d:IsA("Frame")
			end)
			-- (Laid out by hand: anchored at its foot, a little above the screen's bottom edge.)
			local scr = RootF.size()
			local inside = card ~= nil and card.AnchorPoint.Y == 1 and card.Position.Y.Scale == 1 and card.Position.Y.Offset < 0 and card.Size.X.Offset <= scr.X and card.Size.Y.Offset - card.Position.Y.Offset <= scr.Y
			check("...the card on the screen, low down, nothing off its edges", inside and card.Size.Y.Offset - card.Position.Y.Offset < scr.Y * 0.6, card and tostring(card.Size) .. " " .. tostring(card.Position) .. " on " .. tostring(scr))
			check("...with a skip to the gift on every card", tutorialKey("Skip") ~= nil and textOnScreen("Skip to my gift") ~= nil)
		end
		advance(0.6)
		do
			local title = find(playerGui, function(d)
				return d:IsA("TextLabel") and d.Text == "Become the richest guest"
			end)
			check("...the card drawn in full once it has eased in", title ~= nil and title.TextTransparency < 0.05, title and title.TextTransparency)
			local layer = find(playerGui, function(d)
				return d.Name == "MaisonGuideHand"
			end)
			local own = layer and layer:FindFirstChild("Card")
			check("...and the hand with no card of its own: no second Got it to press", layer ~= nil and (own == nil or own.Visible == false))
		end
		snapshot("tutorial-1")
		check("Next: what Gilt is", press("Next") and textOnScreen("Gilt is the house's money") ~= nil and textOnScreen("HOW THE MAISON WORKS  ·  2 OF 3") ~= nil)
		local bar = RootF.hud:FindFirstChild("GiltBar")
		local slot = bar and bar:FindFirstChild("Gilt")
		local want = TutorialM.targets().gilt
		check("...the gold hand on the Gilt bar, which stays in sight under the card", bar ~= nil and bar.Visible and want ~= nil and want == slot and HandM.active() and HandM.target() == want, string.format("bar %s, slot %s, want %s, hand %s", tostring(bar and bar.Visible), tostring(slot), tostring(want and want.Name), tostring(HandM.target() and HandM.target().Name)))
		snapshot("tutorial-2")
		check("Next: what a brainrot does, and why the house gives one", press("Next") and textOnScreen("Brainrots earn Gilt for you") ~= nil and textOnScreen("The house gives every new guest their first one, free") ~= nil and textOnScreen("Choose my brainrot") ~= nil)
		check("...no hand left behind on the bar", not HandM.active())
		snapshot("tutorial-3")
		press("Next")
		local toGift = until_(function()
			return textOnScreen("A welcome gift from the house") ~= nil and textOnScreen("Lirilì Larilà") ~= nil
		end, 3)
		check("Choose my brainrot: the gift's three, the real brainrots at the door", toGift ~= nil and textOnScreen("Bombombini Gusini") ~= nil and textOnScreen("Chimpanzini Bananini") ~= nil and not TutorialM.showing() and TutorialM.state().done == true and TutorialM.state().skipped == false)
		advance(0.6)
		do
			-- (Build 146) The three cards stand level: each line as tall on all three.
			local heights: { [string]: { number } } = {}
			local cards = 0
			for _, id in { "croissantino", "pigeonetto", "bananino" } do
				local card = find(playerGui, function(d)
					return d.Name == "Gift_" .. id
				end)
				if card then
					cards += 1
					for _, c in card:GetChildren() do
						if c:IsA("TextLabel") then
							local key = tostring(c.LayoutOrder) .. (if c.Name == "Rarity" then "r" else "")
							heights[key] = heights[key] or {}
							table.insert(heights[key], if c.AutomaticSize == roblox.Enum.AutomaticSize.None then c.Size.Y.Offset else -1)
						end
					end
				end
			end
			local level = cards == 3
			local why = {}
			for key, hs in heights do
				if key ~= "2r" then
					for _, h in hs do
						if h ~= hs[1] or h <= 0 then
							level = false
							table.insert(why, key .. ": " .. table.concat(hs, "/"))
							break
						end
					end
				end
			end
			check("...the three cards level: each name, line and rate as tall on all three", level, table.concat(why, "; "))
			-- (Build 146) And the panel tall enough for them: a card's fixed parts (its figure, its
			-- levelled lines, its Choose key, its padding), the Not now key below, the glass's own
			-- padding, and at least a line each for the title and the words. It was a set 400 on a
			-- computer: the cards and Not now ran off its foot.
			local panel = find(playerGui, function(d)
				return d.Name == "WelcomeGift" and d:IsA("Frame") and d:FindFirstChild("Content") ~= nil
			end)
			local card = find(playerGui, function(d)
				return d.Name == "Gift_croissantino"
			end)
			local cardH = 24
			if card then
				for _, c in card:GetChildren() do
					if c:IsA("GuiObject") then
						cardH += 6 + (if c.Size.Y.Offset > 0 then c.Size.Y.Offset else 14)
					end
				end
			end
			local need = cardH + 8 + 44 + 44 + 26 + 8 + 16 + 8
			check("...and the panel tall enough for its cards and the Not now key", panel ~= nil and card ~= nil and panel.Size.Y.Offset >= need and textOnScreen("Not now") ~= nil, panel and string.format("%d tall, needs %d", panel.Size.Y.Offset, need))
		end
		snapshot("welcome-gift-real")
		-- A skip goes straight to the gift.
		fresh()
		serverSays("Curio", { op = "tutorial", choices = choices })
		until_(function()
			return TutorialM.showing()
		end, 15)
		press("Skip")
		check("Skip to my gift: the gift at once", textOnScreen("A welcome gift from the house") ~= nil and not TutorialM.showing() and TutorialM.state().skipped == true and not HandM.active())
		-- And so does its close key: never nothing.
		fresh()
		serverSays("Curio", { op = "tutorial", choices = choices })
		until_(function()
			return TutorialM.showing()
		end, 15)
		RootF.close("Tutorial")
		advance(0.4)
		check("...and its close key: the gift, never nothing", textOnScreen("A welcome gift from the house") ~= nil and TutorialM.state().done == true)
		fresh()
		serverSays("Curio", { op = "tutorial", choices = "lots" })
		serverSays("Curio", { op = "tutorial" })
		advance(1)
		check("...and nonsense from the remote is ignored", not TutorialM.showing() and #errors == 0, errors[1])
		-- (Back as the suite found it: the first steps done with, the first Gilt in.)
		fresh()
		FirstStepsM.paidIn(1620)
		advance(5)
		if HandM.active() then
			HandM.clear()
		end
		RootF.close()
		advance(0.5)
	end)()
	-- A find: the reveal.
	serverSays("Curio", { op = "found", id = "goldenGoose", line = "Among the pieces, a curio.", gilt = 400 })
	advance(0.8)
	check("a curio found is revealed, with its rarity and its Gilt", textOnScreen("L'Oie d'Or") ~= nil and textOnScreen("LEGENDARY") ~= nil and textOnScreen("+400 Gilt") ~= nil)
	snapshot("curio-found")
	advance(6)
	check("and goes by itself", textOnScreen("L'Oie d'Or") == nil)
	-- (Build 112) A brainrot comes in the round: the figure itself, on a pedestal, turning.
	do
		serverSays("Curio", { op = "found", id = "pigeonetto", line = "At the tables.", gilt = 0, mut = "christmasstar" })
		advance(1)
		local figure = find(playerGui, function(d)
			return d:IsA("ViewportFrame") and d.Name == "Figure" and d:FindFirstChildWhichIsA("WorldModel") ~= nil
		end)
		check("Build 112: a brainrot is revealed in 3D, standing on its pedestal", figure ~= nil and figure:FindFirstChildWhichIsA("WorldModel"):FindFirstChild("BrainrotFigure") ~= nil and figure:FindFirstChildWhichIsA("WorldModel"):FindFirstChild("Pedestal") ~= nil)
		check("...with its mutation said, and it can be turned by hand", textOnScreen("CHRISTMAS STAR") ~= nil and textOnScreen("Drag it to turn it") ~= nil)
		check("...a Christmas mutation brings snow, and the hottest ones cinema bars and a stamp", find(playerGui, function(d)
			return d.Name == "Snow"
		end) ~= nil and find(playerGui, function(d)
			return d.Name == "Bar"
		end) ~= nil and textOnScreen("CHRISTMAS STAR") ~= nil)
		snapshot("brainrot-reveal")
		;(function()
			-- (Build 148) On a phone the stamp's corner ran under the top cinema bar ("HRISTMAS STAR").
			-- Measured in the reveal's own layer, with the stamp still 1.3 times its size as it lands.
			local RootR = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
			local stamp = find(playerGui, function(d)
				return d.Name == "Stamp" and d:IsA("TextLabel")
			end)
			local stage = stamp and stamp.Parent
			local fit = stage and stage:FindFirstChildWhichIsA("UIScale")
			local clear: number? = nil
			if stamp and stage and stage:IsA("GuiObject") and fit then
				local size = RootR.size()
				local r = math.rad(stamp.Rotation)
				local half = (stamp.Size.Y.Offset * math.cos(r) + stamp.Size.X.Offset * math.sin(r)) / 2
				local top = size.Y / 2 - stage.Size.Y.Offset * fit.Scale / 2 + (stamp.Position.Y.Offset - half * 1.3) * fit.Scale
				clear = top - size.Y * 0.075
			end
			check("Build 148: the CHRISTMAS STAR stamp lands clear of the cinema bar", clear ~= nil and clear >= 2, clear)
		end)()
		advance(8)
		check("...and goes by itself", find(playerGui, function(d)
			return d.Name == "CurioReveal"
		end) == nil)
		;(function()
			-- (Build 148) A tip that was already up gets out of a brainrot's way: on a phone it sat over
			-- the reveal's last lines.
			local HintsR = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hints")
			local words = "A tip, up when a brainrot arrives."
			HintsR.show(words)
			advance(0.4)
			local up = textOnScreen(words) ~= nil
			serverSays("Curio", { op = "found", id = "pigeonetto", line = "At the tables.", gilt = 0 })
			advance(0.8)
			check("Build 148: a tip that was up gives way to a brainrot's reveal", up and textOnScreen(words) == nil, up)
			advance(8)
		end)()
		-- A brainrot that caught a mutation in Admin Abuse.
		serverSays("Curio", { op = "mutated", id = "pigeonetto", mut = "cosmic", why = "Black hole" })
		advance(1)
		check("Build 112: a mutation caught in Admin Abuse is shown, and by what", textOnScreen("IT MUTATED!") ~= nil and textOnScreen("Black hole turned it Cosmic") ~= nil and textOnScreen("COSMIC") ~= nil)
		snapshot("brainrot-mutated")
		advance(8)
		check("...and goes too", textOnScreen("IT MUTATED!") == nil)
	end
	-- A trade.
	serverSays("Curio", { op = "tradeInvite", from = "Nia", userId = 77 })
	advance(0.5)
	check("an invitation to trade, with accept, no thanks and block", textOnScreen("Nia would like to trade") ~= nil and textOnScreen("No thanks") ~= nil and textOnScreen("Block") ~= nil)
	invokeResults.TradeAsk = { ok = true }
	press("Trade")
	advance(0.5)
	serverSays("Curio", { op = "trade", id = 1, with = "Nia", withId = 77, mine = {}, theirs = { frogKing = 1 }, ready = false, theyReady = true, confirmed = false, theyConfirmed = false, version = 2, state = "open", countdown = 0 })
	advance(0.5)
	check("the trade shows both sides, exactly as the house holds them", textOnScreen("A trade with Nia") ~= nil and textOnScreen("Le Roi Grenouille ×1") ~= nil and textOnScreen("Nia offers  ·  locked in") ~= nil)
	snapshot("trade")
	local offered
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Offered_croissantino" then
			offered = d
		end
	end
	check("your own curios to offer", offered ~= nil)
	if offered then
		signalOf(offered, "Activated"):Fire()
		advance(0.4)
	end
	local lastOffer
	for _, sm in sent do
		if sm.remote == "TradeAsk" and sm.message[1] and sm.message[1].op == "offer" then
			lastOffer = sm.message[1]
		end
	end
	check("tapping one offers it (the screen sends ids and counts only)", lastOffer ~= nil and lastOffer.items.croissantino == 1)
	check("lock in", press("Lock in"))
	advance(0.4)
	local readied
	for _, sm in sent do
		if sm.remote == "TradeAsk" and sm.message[1] and sm.message[1].op == "ready" then
			readied = sm.message[1]
		end
	end
	check("locking in names the version seen", readied ~= nil and readied.version == 2)
	serverSays("Curio", { op = "tradeEnd", id = 1, state = "done", why = "The trade is done." })
	advance(0.5)
	check("a finished trade closes the screen and says so", Root2.isOpen("Trade") == false and textOnScreen("The trade is done.") ~= nil)
	check("no errors in the Collection or a trade", #errors == 0, errors[1])
end

-- The Foyer's grand piano: the sessions at the bench, then the keyboard while playing.
do
	invokeResults.PianoAsk = {
		ok = false, needTime = true, seconds = 0, playing = false,
		offers = {
			{ key = "pianoSession1", name = "1 minute at the piano", seconds = 60, price = 99, ready = true },
			{ key = "pianoSession3", name = "3 minutes at the piano", seconds = 180, price = 349, ready = true },
			{ key = "pianoSession5", name = "5 minutes at the piano", seconds = 300, price = 599, ready = true },
			{ key = "pianoSession10", name = "10 minutes at the piano", seconds = 600, price = 899, ready = false },
		},
	}
	serverSays("Purchase", { op = "pianoOffer" })
	advance(1)
	check("the piano: the bench offers its sessions", textOnScreen("The Grand Piano") ~= nil and textOnScreen("everyone in the Foyer") ~= nil)
	local buy = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Buy_pianoSession3"
	end)
	check("each at Roblox's price", buy ~= nil and string.find(buy.Text, "349", 1, true) ~= nil and textOnScreen("10 minutes at the piano · not on sale yet") ~= nil)
	snapshot("piano-offer")
	if buy then
		signalOf(buy, "Activated"):Fire()
	end
	advance(0.5)
	local asked
	for _, m in sent do
		if m.remote == "PianoAsk" and type(m.message[1]) == "table" and m.message[1].op == "buy" then
			asked = m.message[1].key
		end
	end
	check("choosing one asks the server for it by name", asked == "pianoSession3", asked)
	-- Today's free taste still to be had: it comes first, and the sessions wait below it.
	Root.close("Piano")
	advance(0.5)
	invokeResults.PianoAsk.taste = 30
	serverSays("Purchase", { op = "pianoOffer" })
	advance(1)
	local taste = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Taste"
	end)
	check("the piano: today's free taste is offered first", taste ~= nil and string.find(taste.Text, "0:30", 1, true) ~= nil and textOnScreen("free time every day") ~= nil, taste and taste.Text)
	snapshot("piano-taste")
	if taste then
		signalOf(taste, "Activated"):Fire()
	end
	advance(0.5)
	local sat = false
	for _, m in sent do
		if m.remote == "PianoAsk" and type(m.message[1]) == "table" and m.message[1].op == "sit" then
			sat = true
		end
	end
	check("taking it asks the server to sit them down", sat)
	invokeResults.PianoAsk.taste = nil
	Root.close("Piano")
	advance(0.5)
	-- The server seats this guest: the keyboard comes up.
	workspace:SetAttribute("PianoPlayer", LocalPlayer.UserId)
	workspace:SetAttribute("PianoEnds", workspace:GetServerTimeNow() + 180)
	signalOf(workspace, "attr:PianoPlayer"):Fire()
	advance(1)
	local keys = playerGui:FindFirstChild("PianoKeys", true)
	check("seated: the keyboard comes up, three octaves", keys ~= nil and keys.Visible and #keys:FindFirstChild("Keybed", true):GetChildren() == 37)
	check("and the offer goes", textOnScreen("everyone in the Foyer") == nil)
	check("and the prompts in the world step aside", services.ProximityPromptService.Enabled == false)
	snapshot("piano-keys")
	local action = actions.MaisonPiano
	if action then
		action.fn("MaisonPiano", roblox.Enum.UserInputState.Begin, { KeyCode = roblox.Enum.KeyCode.Z })
	end
	local last
	for _, m in sent do
		if m.remote == "PianoNote" then
			last = m.message
		end
	end
	check("Z plays the lowest C, sent to the server for the room", action ~= nil and last == 1, last)
	-- The note itself: a slice of a licensed APM recording (other creators' audio is refused by
	-- Roblox in this experience), retuned from the slice's F3 down to the low C.
	local function played()
		local out = {}
		for _, d in game:GetDescendants() do
			if d:IsA("Sound") and d.Name == "PianoNote" and (d:GetAttribute("TestPlays") or 0) > 0 then
				table.insert(out, d)
			end
		end
		return out
	end
	local note = played()[1]
	check("the note plays a licensed recording every experience may use", note ~= nil and note.SoundId == "rbxassetid://1847254302", note and note.SoundId)
	check("...only its one clean note (a slice of the recording)", note ~= nil and note.PlaybackRegionsEnabled == true and math.abs(note.PlaybackRegion.Min - 0.775) < 1e-3)
	check("...retuned to the key (C3, from the slice's F3)", note ~= nil and math.abs(note.PlaybackSpeed - 2 ^ ((48 - 52.97) / 12)) < 1e-3, note and note.PlaybackSpeed)
	-- Roblox fetches the assets of Instances: a bare id handed to PreloadAsync reports "Failure"
	-- for a sound (which, until Build 48, struck the piano's recordings off and silenced it).
	local fetched, bare = {}, 0
	for _, p in preloads do
		for _, item in p.list do
			-- (A sound fetched earlier and since put away is destroyed: reading it would stop the run.)
			local alive, id = pcall(function()
				return if typeof(item) == "Instance" and item:IsA("Sound") then item.SoundId else nil
			end)
			if alive and id then
				fetched[id] = p
			elseif type(item) == "string" then
				bare += 1
			end
		end
	end
	check("the piano's recordings are fetched as Sounds, not bare ids", fetched["rbxassetid://1847254302"] ~= nil and fetched["rbxassetid://1848319257"] ~= nil and bare == 0, bare)
	-- Even when Roblox says every recording failed, the keys keep trying them: never a silent
	-- keyboard. (Fresh recordings, so none has been heard yet.)
	local Assets = Config.data.Assets
	local real = Assets.PianoSlices
	Assets.PianoSlices = {
		{ id = "rbxassetid://5551", note = 52.97, start = 0.775, length = 2.5, gain = 1.6 },
		{ id = "rbxassetid://5552", note = 72.08, start = 0.952, length = 3.0, gain = 1.3 },
	}
	local asked = #preloads
	module("StarterPlayer", "StarterPlayerScripts", "Client", "Sound").preloadPiano()
	local failed = 0
	for i = asked + 1, #preloads do
		local p = preloads[i]
		for _, item in p.list do
			if typeof(item) == "Instance" and p.callback then
				p.callback(item.SoundId, roblox.Enum.AssetFetchStatus.Failure)
				failed += 1
			end
		end
	end
	local _, ready, gone = module("StarterPlayer", "StarterPlayerScripts", "Client", "Sound").pianoHealth()
	if action then
		action.fn("MaisonPiano", roblox.Enum.UserInputState.Begin, { KeyCode = roblox.Enum.KeyCode.Z })
	end
	local struck = nil
	for _, d in played() do
		if d.SoundId == "rbxassetid://5551" then
			struck = d
		end
	end
	check("a recording Roblox called failed still sounds (the keys never go silent)", failed == 2 and gone == 2 and ready == 0 and struck ~= nil and struck.PlaybackRegionsEnabled == true, string.format("failed %d, health %d ready %d failed", failed, ready, gone))
	Assets.PianoSlices = real
	-- Each key has its voices ready, with the room's reach for the bigger Foyer.
	local voices = 0
	local reach = true
	for _, d in game:GetDescendants() do
		if d:IsA("Sound") and d.Name == "PianoNote" then
			voices += 1
			reach = reach and d.RollOffMaxDistance == Config.data.Piano.heard and d.RollOffMinDistance == Config.data.Piano.near
		end
	end
	check("every key's voices are ready before the first note (3 a key)", voices == Config.data.Piano.keys * 3 and reach, voices)
	workspace:SetAttribute("PianoPlayer", nil)
	signalOf(workspace, "attr:PianoPlayer"):Fire()
	advance(1)
	check("getting up puts the keyboard away", actions.MaisonPiano == nil and services.ProximityPromptService.Enabled == true)
	check("no errors at the piano", #errors == 0, errors[1])
end

-- A Salute: everyone sees it, and who gave it.
serverSays("Salute", { op = "salute", id = "grand", by = "Ben", userId = 1, seconds = 6, effects = { "goldLeaf", "encore", "chandelier", "fireworks" }, line = "Ben gave the house the Grand Salute." })
advance(2)
check("a salute names its giver", textOnScreen("Ben gave the house the Grand Salute") ~= nil)
check("gold confetti showers down", workspace.MaisonLocal:FindFirstChild("GoldLeaf") ~= nil)
check("fireworks over the house: shells going up and bursting over the estate", (function()
	local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
	return f ~= nil and #f:GetChildren() > 0
end)())
-- (Watched over a few seconds, not one moment: which shells are in the air at any one instant
-- depends on when the show began on the test's clock.)
do
	local highest = 0
	for _ = 1, 30 do
		local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
		for _, p in (f and f:GetChildren() or {}) do
			if p.Name == "Shell" or p.Name == "Rocket" or p.Name == "Shape" then
				highest = math.max(highest, p.Position.Y)
			end
		end
		advance(0.1)
	end
	check("the shells fly high over the roofs", highest > 60, highest)
end
check("the spotlight finds the giver", workspace.MaisonLocal:FindFirstChild("Spotlight") ~= nil)
check("...its beam seen in the air", (function()
	local lamp = workspace.MaisonLocal:FindFirstChild("Spotlight")
	return lamp ~= nil and lamp:FindFirstChildOfClass("Beam") ~= nil
end)())
check("gold confetti: slips of gold foil flutter down, turning as they fall", (function()
	local leaves = 0
	for _, f in workspace.MaisonLocal:GetChildren() do
		if f.Name == "Flakes" then
			for _, leaf in f:GetChildren() do
				if leaf:IsA("BasePart") and leaf.Material == roblox.Enum.Material.Metal then
					leaves += 1
				end
			end
		end
	end
	return leaves >= 80
end)())
advance(14)
check("and it all clears away", workspace.MaisonLocal:FindFirstChild("GoldLeaf") == nil and workspace.MaisonLocal:FindFirstChild("Spotlight") == nil and workspace.MaisonLocal:FindFirstChild("Flakes") == nil)
-- (Fireworks are kept for big moments and always last long enough to watch: at least 35 seconds.)
advance(30)
check("...the fireworks too (a show of at least 35 seconds), once the last willows have fallen", (function()
	local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
	return f == nil or #f:GetChildren() == 0
end)(), (function()
	local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
	return f and #f:GetChildren()
end)())
-- The Midnight Finale: a countdown on every screen, then the show.
serverSays("Salute", { op = "salute", id = "finale", by = "Ben", userId = 1, seconds = 16, scale = 1.6, effects = { "countdown", "goldLeaf", "chandelier", "fireworks" }, line = "Ben lit the Midnight Finale." })
advance(1.5)
check("the Midnight Finale counts down on screen", textOnScreen("9") ~= nil or textOnScreen("8") ~= nil)
check("...and no shell goes up before midnight", (function()
	local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
	return f == nil or #f:GetChildren() == 0
end)())
advance(10.5)
check("at midnight the sky goes up", (function()
	local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
	return f ~= nil and #f:GetChildren() > 0
end)())
advance(25)
invokeResults.ShopAsk = {
	always = {}, today = {}, featured = {}, gilt = {}, guests = {}, credits = {}, balance = 0, standing = "Guest",
	season = { id = "autumn", name = "Autumn", pieces = {} },
	goldKey = { owned = false }, ledger = { view = { term = "2026-autumn", page = 1, pages = 50, leather = false } },
	salutes = {
		{ id = "goldLeaf", name = "A Shower of Gold Confetti", line = "Gold confetti flutters down.", price = 75, ready = true },
		{ id = "fireworks", name = "Fireworks over the House", line = "A full fireworks show over the whole estate.", price = 299, ready = false, preview = true },
		{ id = "finale", name = "The Midnight Finale", line = "A countdown, then the biggest show.", price = 999, ready = false, preview = false },
	},
	saluteWaiting = 0,
}
serverSays("Shop", { op = "open", panel = "salutes" })
advance(1)
check("the piano's card opens the Salutes", textOnScreen("A Shower of Gold Confetti") ~= nil and textOnScreen("changes no score") ~= nil)
check("no salute says \"Soon\": each shows its price, or a Studio preview", textOnScreen("Soon") == nil and textOnScreen("Preview") ~= nil and textOnScreen("299 when on sale") ~= nil and textOnScreen("999") ~= nil)
snapshot("salutes")
Root2.close()
advance(0.5)
check("no errors in a salute", #errors == 0, errors[1])

-- Fireworks: a key to go out and watch them (and the giver is taken out at once).
do
	serverSays("Salute", { op = "salute", id = "fireworks", by = "Ada", userId = LocalPlayer.UserId, seconds = 10, scale = 1, effects = { "fireworks" }, line = "Ada lit fireworks over the house." })
	advance(1)
	local function watchTile()
		local dockFrame = find(playerGui, function(d)
			return d.Name == "QuickDock" and d:IsA("Frame")
		end)
		return dockFrame and dockFrame:FindFirstChild("Watch")
	end
	local function watchLabel(): string?
		local t = watchTile()
		local l = t and t:FindFirstChild("Label", true)
		return l and l.Text
	end
	local tileNow = watchTile()
	local daily = tileNow and tileNow.Parent:FindFirstChild("Daily")
	check("fireworks: a key to watch them from outside, in the dock under the everyday keys", tileNow ~= nil and daily ~= nil and tileNow.LayoutOrder > daily.LayoutOrder)
	check("...never a key in the middle of the screen", find(playerGui, function(d)
		return d.Name == "FireworksWatch"
	end) == nil)
	check("...and the guest who lit them is taken out to watch at once", watchLabel() == "Back", watchLabel())
	snapshot("fireworks-watch")
	local watchKey = tileNow and tileNow:FindFirstChild("Key")
	if watchKey then
		signalOf(watchKey, "Activated"):Fire()
	end
	advance(0.5)
	check("...and brought back with the same key", watchLabel() == "Watch", watchLabel())
	advance(15)
	check("a show runs at least 35 seconds, however short the moment asked for: the key is still there at 16", watchTile() ~= nil)
	advance(30)
	check("when the show is over, the key goes", watchTile() == nil)
end

-- A long show plays all three acts, each to its own score: Hanabi, Liberty (with Niagara Falls
-- pouring down the front of the house) and Majesty (searchlights, the house's monogram in gold,
-- comets with tails), then a cheer.
do
	local SoundService = game:GetService("SoundService")
	local seen = { falls = false, searchlight = false, comet = false, monogram = false, fountain = false }
	local scores: { [string]: boolean } = {}
	serverSays("Salute", { op = "salute", id = "fireworks", by = "Ada", userId = 2, seconds = 70, scale = 1.3, effects = { "fireworks" }, line = "Ada lit fireworks over the house." })
	for _ = 1, 72 do
		advance(1)
		local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
		for _, d in (f and f:GetChildren() or {}) do
			if d.Name == "Falls" then
				seen.falls = true
			elseif d.Name == "Searchlight" then
				seen.searchlight = true
			elseif d.Name == "Comet" then
				seen.comet = true
			elseif d.Name == "Fountain" then
				seen.fountain = true
			elseif d.Name == "Shape" and d:GetAttribute("Shape") == "monogram" then
				seen.monogram = true
			end
		end
		for _, d in SoundService:GetChildren() do
			if d:IsA("Sound") and d.Name == "Score" then
				scores[d.SoundId] = true
			end
		end
	end
	local C = module("ReplicatedStorage", "Shared", "Config").data.Fireworks.score
	check("fireworks: the opening's fountains of gold on the parapet", seen.fountain)
	check("...comets with real tails (palms, willows, kamuro)", seen.comet)
	check("...Niagara Falls pours down the front of the house", seen.falls)
	check("...searchlights sweep the sky in the finale", seen.searchlight)
	check("...the house's monogram written in gold stars", seen.monogram)
	check("...each act to its own score: taiko, Sousa, Handel", scores[C.hanabi] == true and scores[C.liberty] == true and scores[C.majesty] == true)
	advance(12)
	check("...and when it's over the sky and the score clear away", (function()
		local f = workspace.MaisonLocal:FindFirstChild("Fireworks")
		local left = 0
		for _, d in (f and f:GetChildren() or {}) do
			if d.Name ~= "Smoke" then
				left += 1
			end
		end
		return left == 0
	end)() and SoundService:FindFirstChild("Score") == nil)
	check("no errors in the fireworks", #errors == 0, errors[1])
end

-- The Golden Transformation: the Midas touch turns the Suite to gold, crowns the guest, and puts
-- everything back as it was.
;(function()
	local maison = workspace:FindFirstChild("Maison")
	if not maison then
		maison = Instance.new("Folder")
		maison.Name = "Maison"
		maison.Parent = workspace
	end
	local made = maison:FindFirstChild("Suite") == nil
	local suite = maison:FindFirstChild("Suite") or Instance.new("Model")
	suite.Name = "Suite"
	suite.Parent = maison
	local wallColour = roblox.Color3.fromRGB(34, 26, 22)
	local wall = Instance.new("Part")
	wall.Name = "Wall"
	wall.Size = Vector3.new(1, 10, 10)
	wall.Color = wallColour
	wall.Material = roblox.Enum.Material.Wood
	wall.CFrame = root.CFrame * CFrame.new(5, 0, 0)
	wall.Position = root.Position + Vector3.new(5, 0, 0)
	wall.Parent = suite
	-- (The fire the transformation finds: the Suite's own fireplace if the world has one.)
	local madeFire = suite:FindFirstChild("Fireplace") == nil
	local fireplace = suite:FindFirstChild("Fireplace") or Instance.new("Model")
	fireplace.Name = "Fireplace"
	fireplace.Parent = suite
	local core = fireplace:FindFirstChild("FireCore") or Instance.new("Part")
	core.Name = "FireCore"
	core.Transparency = 1
	core.Parent = fireplace
	local flames = core:FindFirstChildOfClass("ParticleEmitter") or Instance.new("ParticleEmitter")
	flames.Name = "Flames"
	flames.Rate = 70
	flames.Parent = core
	-- (A body for this show only: a torso for the cape to hang from, and limbs for the statue.)
	local limbs = {}
	for _, l in {
		{ "UpperTorso", Vector3.new(2, 1.6, 1), Vector3.new(0, 0.6, 0) },
		{ "LowerTorso", Vector3.new(2, 0.4, 1), Vector3.new(0, -0.4, 0) },
		{ "LeftUpperArm", Vector3.new(1, 1.2, 1), Vector3.new(-1.5, 0.8, 0) },
		{ "RightUpperArm", Vector3.new(1, 1.2, 1), Vector3.new(1.5, 0.8, 0) },
		{ "LeftLowerArm", Vector3.new(1, 1.1, 1), Vector3.new(-1.5, -0.35, 0) },
		{ "RightLowerArm", Vector3.new(1, 1.1, 1), Vector3.new(1.5, -0.35, 0) },
		{ "LeftUpperLeg", Vector3.new(1, 1.2, 1), Vector3.new(-0.5, -1.2, 0) },
		{ "RightUpperLeg", Vector3.new(1, 1.2, 1), Vector3.new(0.5, -1.2, 0) },
		{ "LeftLowerLeg", Vector3.new(1, 1.4, 1), Vector3.new(-0.5, -2.5, 0) },
		{ "RightLowerLeg", Vector3.new(1, 1.4, 1), Vector3.new(0.5, -2.5, 0) },
	} do
		local p = Instance.new("Part")
		p.Name = l[1]
		p.Size = l[2]
		p.Color = roblox.Color3.fromRGB(64, 64, 72)
		p.CFrame = root.CFrame * CFrame.new(l[3])
		p.Parent = character
		table.insert(limbs, p)
	end
	local function card()
		return find(playerGui, function(d)
			return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud"
		end)
	end
	local cardBefore = card() ~= nil
	local function inTouch(name)
		local touch = workspace.MaisonLocal:FindFirstChild("MidasTouch")
		return touch ~= nil and touch:FindFirstChild(name, true) ~= nil
	end
	serverSays("Purchase", { op = "spectacle", key = "spectacleGolden", seconds = 40 })
	advance(1)
	local screen = playerGui:FindFirstChild("MidasTouch")
	check("the Midas touch opens like a film: black bars close in, its title in gold", screen ~= nil and screen:FindFirstChild("BarTop") ~= nil and textOnScreen("THE MIDAS TOUCH") ~= nil)
	check("...motes of gold gather into a small sun before the guest", inTouch("Sun") and inTouch("Mote"))
	check("...and the card of what to do next steps aside for its words", cardBefore and card() == nil, cardBefore)
	advance(2)
	check("the Midas touch: the Suite turns to gold where the ring of gold has passed", wall.Material == roblox.Enum.Material.Metal and wall.Color ~= wallColour)
	check("...a wall of golden light runs out across the floor", inTouch("LightEdge") and inTouch("LightVeil"))
	check("...the fire burns gold", flames.Rate > 70)
	advance(8)
	local touch = workspace.MaisonLocal:FindFirstChild("MidasTouch")
	check("...gold coins rain down round the guest", touch ~= nil and touch:FindFirstChild("Coin") ~= nil)
	check("...leaves of gold fall through the rooms", workspace.MaisonLocal:FindFirstChild("Flakes") ~= nil)
	check("...a heavenly choir", (function()
		local choir = module("ReplicatedStorage", "Shared", "Config").data.Midas.choir
		for _, d in game:GetService("SoundService"):GetChildren() do
			if d:IsA("Sound") and d.Name == "Score" and d.SoundId == choir then
				return true
			end
		end
		return false
	end)())
	check("...shafts of light with gold dust in them, the air glittering, fountains of gold in the corners", inTouch("ShaftTop") and inTouch("GoldDust") and inTouch("GoldFountain"))
	check("...and the guest's own likeness rises, cast in gold, on a plinth", (function()
		local statue = touch and touch:FindFirstChild("MidasStatue")
		local likeness = statue and statue:FindFirstChild("Likeness")
		if not likeness or not statue:FindFirstChild("Plinth") then
			return false
		end
		local head = likeness:FindFirstChild("Head")
		return head ~= nil and head.Material == roblox.Enum.Material.Metal and likeness:FindFirstChildOfClass("Humanoid") == nil
	end)())
	advance(11)
	check("...a jewelled crown settles on the guest's head", touch ~= nil and touch:FindFirstChild("MidasCrown") ~= nil)
	check("...in a pillar of light, cold sparks firing in a ring round them", inTouch("Pillar") and inTouch("SparkMachine"))
	advance(1.5)
	check("...a royal cape on their shoulders, and ALL HAIL with their name", inTouch("Cape") and textOnScreen("ALL HAIL") ~= nil and textOnScreen("ADA") ~= nil)
	snapshot("midas")
	advance(22)
	check("...and everything is put back as it was", wall.Color == wallColour and wall.Material == roblox.Enum.Material.Wood)
	check("...the fire too", flames.Rate == 70)
	check("...and the gold is gone", workspace.MaisonLocal:FindFirstChild("MidasTouch") == nil)
	check("...the bars, the words and the golden light too", playerGui:FindFirstChild("MidasTouch") == nil and game:GetService("Lighting"):FindFirstChild("MidasGlow") == nil)
	check("...and the card of what to do next is back", not cardBefore or card() ~= nil)
	check("no errors in the Midas touch", #errors == 0, errors[1])
	for _, p in limbs do
		p:Destroy()
	end
	wall:Destroy()
	if madeFire then
		fireplace:Destroy()
	end
	if made then
		suite:Destroy()
	end
end)()

-- The Meme Takeover: six acts in the Suite, then everything put back.
do
	-- (The card of what to do next, at the top right, steps aside while the show's words are up.)
	local function objectiveCard()
		return find(playerGui, function(d)
			return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud"
		end)
	end
	local cardBefore = objectiveCard() ~= nil
	local memeMusic = Config.data.Spectacles.memeMusic
	local function scorePlaying(): boolean
		for _, d in game:GetService("SoundService"):GetChildren() do
			if d:IsA("Sound") and d.Name == "Score" and d.SoundId == memeMusic then
				return true
			end
		end
		return false
	end
	serverSays("Purchase", { op = "spectacle", key = "spectacleMemes", seconds = 20 })
	advance(1)
	check("the Meme Takeover starts with its warning", textOnScreen("MEME TAKEOVER") ~= nil)
	local showGui = playerGui:FindFirstChild("MemeTakeover")
	check("...black bars close in at the top and foot of the screen, like a film", showGui ~= nil and showGui:FindFirstChild("BarTop") ~= nil and showGui:FindFirstChild("BarBottom") ~= nil)
	advance(3)
	local takeover = workspace.MaisonLocal:FindFirstChild("MemeTakeover")
	check("...the portal spews memes into the room", takeover ~= nil and #takeover:GetChildren() > 10, takeover and #takeover:GetChildren())
	check("...to the show's own score (Swing With Me), as it always was", scorePlaying())
	local MemeSquad = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "MemeSquad")
	check("...your own brainrot squad drops in and stars in it, your best one its champion", takeover ~= nil and takeover:FindFirstChild("SquadChampion") ~= nil and takeover.SquadChampion:GetAttribute("Curio") == "croissantino" and textOnScreen("YOUR SQUAD HAS ARRIVED") ~= nil)
	local litTiles, beamsOn = 0, 0
	if takeover then
		for _, d in takeover:GetDescendants() do
			if d.Name == "FloorLight" and d:IsA("BasePart") and d.Transparency < 0.95 then
				litTiles += 1
			elseif d:IsA("Beam") and d.Parent and d.Parent.Name == "BeamTop" and d.Enabled then
				beamsOn += 1
			end
		end
	end
	check("...a dance floor of light lit on the beat, and beams sweeping the room from the ceiling", litTiles > 0 and beamsOn >= 4, string.format("%d tiles, %d beams", litTiles, beamsOn))
	check("...the lights blooming", game:GetService("Lighting"):FindFirstChild("MemeBloom") ~= nil)
	check("...and the card of what to do next steps aside for it (its big words never land on the card)", cardBefore and objectiveCard() == nil, cardBefore)
	local caption = find(playerGui, function(d)
		return d.Name == "Caption" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MemeTakeover"
	end)
	check("...its words stand under the bar at the top and clear of the keys down the left", caption ~= nil and caption.Position.Y.Scale > 0.25 and caption.Position.X.Scale - caption.Size.X.Scale / 2 >= 0.24, if caption then tostring(caption.Position) .. " " .. tostring(caption.Size) .. " in " .. caption.Parent:GetFullName() else "no caption")
	snapshot("meme-takeover")
	advance(8)
	check("...then the boss arrives", textOnScreen("THE BIG CHEESE") ~= nil or textOnScreen("MAXIMUM BRAINROT") ~= nil or textOnScreen("RAINING MEMES") ~= nil)
	check("...with its bar across the top, the meme words popping on the beat and the AURA climbing", find(playerGui, function(d)
		return d.Name == "BossBar" and d.Visible == true
	end) ~= nil and (MemeSquad.last() or {}).words > 0 and textOnScreen("AURA") ~= nil)
	snapshot("meme-squad")
	advance(7.6)
	local fight = MemeSquad.last() or {}
	check("...in the chaos your champion fights the boss, hit after hit, to a K.O.", (fight.hits or 0) >= 2 and fight.hp == 0 and textOnScreen("WINS!") ~= nil, string.format("%s hits, hp %s", tostring(fight.hits), tostring(fight.hp)))
	snapshot("meme-ko")
	advance(6.4)
	check("...and when it's over, the room is put back", workspace.MaisonLocal:FindFirstChild("MemeTakeover") == nil and find(playerGui, function(d)
		return d.Name == "MemeTakeover"
	end) == nil)
	advance(0.5)
	check("...and the card of what to do next is back", objectiveCard() ~= nil)
	check("...and the lights are the room's own again (no bloom left behind)", game:GetService("Lighting"):FindFirstChild("MemeBloom") == nil)
	check("no errors in the spectacles", #errors == 0, errors[1])
end
do
	-- Every edition of the Meme Takeover plays through: its own words, its own boss, its own
	-- finale, and the room put back after.
	local MemeTakeover = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "MemeTakeover")
	local MemeTakeovers = module("ReplicatedStorage", "Shared", "MemeTakeovers")
	local Curios = module("ReplicatedStorage", "Shared", "Curios")
	local problems = {}
	local errorsBefore = #errors
	for _, V in MemeTakeovers.List do
		serverSays("Purchase", { op = "spectacle", key = "spectacleMemes", seconds = 14, variant = V.id })
		advance(1)
		local folder = workspace.MaisonLocal:FindFirstChild("MemeTakeover")
		if not (folder and folder:GetAttribute("Edition") == V.id and MemeTakeover.lastEdition() == V.id) then
			table.insert(problems, V.id .. ": didn't start as itself")
		end
		local ownScore = false
		for _, d in game:GetService("SoundService"):GetChildren() do
			if d:IsA("Sound") and d.Name == "Score" and d.SoundId == Config.data.Spectacles.memeMusic then
				ownScore = true
			end
		end
		if not ownScore then
			table.insert(problems, V.id .. ": not the show's own score")
		end
		advance(8.5)
		if textOnScreen(V.captions[5]) == nil then
			table.insert(problems, V.id .. ": no boss words")
		end
		local bossGlyph = Curios.byId[V.boss] and Curios.byId[V.boss].glyph
		local bossFound = folder and find(folder, function(d)
			return d:IsA("TextLabel") and d.Text == bossGlyph
		end)
		if not bossFound then
			table.insert(problems, V.id .. ": no boss")
		end
		if V.id == "cosmic" or V.id == "solidGold" or V.id == "glitch" then
			snapshot("meme-" .. V.id)
		end
		advance(8)
		if workspace.MaisonLocal:FindFirstChild("MemeTakeover") ~= nil or find(playerGui, function(d)
			return d.Name == "MemeTakeover"
		end) ~= nil then
			table.insert(problems, V.id .. ": not put back")
		end
		if not MemeTakeover.finaleDone() then
			table.insert(problems, V.id .. ": the finale didn't finish")
		end
	end
	check("every edition of the Meme Takeover plays through as itself, boss, finale and all, and the room is put back", #problems == 0, table.concat(problems, "; "))
	check("...without a fault in any of them", #errors == errorsBefore, errors[errorsBefore + 1])
	serverSays("Purchase", { op = "spectacle", key = "spectacleMemes", seconds = 6, variant = "notAnEdition" })
	advance(1)
	check("an edition this screen doesn't know plays the classic", MemeTakeover.lastEdition() == "classic")
	advance(9)
end

-- The Friend Booster, in the bottom-right corner: the server says which friends are here, and the
-- boost (more with every friend); the card shows it, and invites more.
do
	local FriendBooster = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FriendBooster")
	local SettingsPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "SettingsPanel")
	local RootUI = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local booster = find(playerGui, function(d)
		return d.Name == "FriendBooster" and d:IsA("Frame") and d.Parent and d.Parent.Name == "MaisonHud"
	end)
	check("the Friend Booster sits in the bottom-right corner", booster ~= nil and booster.AnchorPoint == Vector2.new(1, 1) and booster.Position.X.Scale == 1 and booster.Position.Y.Scale == 1)
	FriendBooster.unfold()
	advance(0.4)
	check("with no friend here: an invitation (+25% for you both) and a key to invite friends", textOnScreen("Play with a friend") ~= nil and textOnScreen("+25% GILT") ~= nil and textOnScreen("For you both") ~= nil and textOnScreen("INVITE FRIENDS") ~= nil)
	snapshot("friend-booster-none")
	local invitesBefore = shared.invites
	press("INVITE FRIENDS")
	advance(0.2)
	check("...which opens Roblox's own invite", shared.invites == invitesBefore + 1)
	serverSays("Guest", { op = "friends", friends = { { userId = 2, name = "Ben" } }, gilt = 1.25, xp = 1.1 })
	advance(0.8)
	local function face(id)
		return find(booster, function(d)
			return d:IsA("ImageLabel") and string.find(d.Image, "id=" .. tostring(id) .. "&", 1, true) ~= nil
		end)
	end
	check("a friend arrives: the card opens, lit: +25% Gilt, +10% XP, and their face", FriendBooster.isOpen() and textOnScreen("+25%") ~= nil and textOnScreen("+10% XP") ~= nil and textOnScreen("Ben arrived") ~= nil and face(2) ~= nil)
	snapshot("friend-booster")
	local ownerId = Config.data.Admin.ownerUserId
	serverSays("Guest", { op = "friends", friends = { { userId = 2, name = "Ben" }, { userId = ownerId, name = "AJKR", owner = true } }, gilt = 1.35, xp = 1.1 })
	advance(0.8)
	check("a second friend: +35%, the owner shown by AJKR's crest (never their avatar)", textOnScreen("+35%") ~= nil and textOnScreen("AJKR arrived") ~= nil and find(booster, function(d)
		return d.Name == "Crest"
	end) ~= nil and face(ownerId) == nil)
	advance(11)
	check("after a few seconds it folds to a slim pill", FriendBooster.isOpen() == false and textOnScreen("+35% GILT") ~= nil)
	snapshot("friend-booster-pill")
	local pill = find(booster, function(d)
		return d.Name == "Pill" and d:IsA("TextButton")
	end)
	if pill then
		signalOf(pill, "Activated"):Fire()
	end
	advance(0.5)
	check("...a tap opens it again, with what one more friend would bring", FriendBooster.isOpen() and textOnScreen("2 friends here") ~= nil and textOnScreen("One more friend here: +45%") ~= nil)
	FriendBooster.setSeated(true)
	advance(0.3)
	check("it steps aside while sorting at a table", booster.Visible == false)
	FriendBooster.setSeated(false)
	advance(0.3)
	check("...and comes back after", booster.Visible == true)
	SettingsPanel.open()
	advance(0.5)
	check("...and under any panel", booster.Visible == false)
	RootUI.close()
	advance(0.5)
	check("...and back when it's closed", booster.Visible == true)
	-- On a phone it stands above Roblox's jump button, in screen pixels whatever the HUD's scale
	-- (a small screen's button reaches 90 px up): never on it.
	local preferred = UserInputService.PreferredInput
	UserInputService.PreferredInput = EnumShim.PreferredInput.Touch
	camera.ViewportSize = Vector2.new(844, 390)
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.5)
	local liftPx = -booster.Position.Y.Offset * RootUI.scale
	check("on a phone it stands clear above the jump button, not on it", liftPx >= 90 + 10, liftPx)
	camera.ViewportSize = Vector2.new(2000, 921)
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.5)
	liftPx = -booster.Position.Y.Offset * RootUI.scale
	check("...and on a bigger phone, above its bigger button (210 px up)", liftPx >= 210 + 10, liftPx)
	-- With a mouse (whatever this run's own device is): back in its corner.
	UserInputService.PreferredInput = EnumShim.PreferredInput.KeyboardAndMouse
	camera.ViewportSize = DEVICE.size
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.5)
	check("...and back in its corner with a mouse", booster.Position.Y.Offset == -18)
	UserInputService.PreferredInput = preferred
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.5)
	serverSays("Guest", { op = "friends", friends = {}, gilt = 1, xp = 1 })
	advance(0.3)
	check("when they've gone, it's the invitation again", FriendBooster.count() == 0 and textOnScreen("+35% GILT") == nil)
	FriendBooster.fold()
	advance(0.2)
end

-- The House Party: every lamp in the house turns disco, then back exactly as it was.
do
	local lamp = nil
	for _, d in workspace.Maison:GetDescendants() do
		if d:IsA("PointLight") then
			lamp = d
			break
		end
	end
	local was = lamp and lamp.Color
	workspace:SetAttribute("Event_discoHouse", workspace:GetServerTimeNow() + 60)
	signalOf(workspace, "attr:Event_discoHouse"):Fire()
	advance(1.5)
	check("the House Party: the lamps turn disco", lamp ~= nil and lamp:GetAttribute("DiscoWas") ~= nil and lamp.Color ~= was)
	workspace:SetAttribute("Event_discoHouse", nil)
	advance(1.5)
	check("...and every lamp is back as it was", lamp ~= nil and lamp:GetAttribute("DiscoWas") == nil and lamp.Color == was)
end

-- Disco Night and the House Party together: whichever ends last puts the lamps back.
do
	local ballroomLamp = nil
	local ballroom = workspace.Maison:FindFirstChild("Ballroom")
	for _, d in (ballroom and ballroom:GetDescendants() or {}) do
		if d:IsA("PointLight") then
			ballroomLamp = d
			break
		end
	end
	local own = ballroomLamp and ballroomLamp.Color
	workspace:SetAttribute("Event_disco", workspace:GetServerTimeNow() + 60)
	signalOf(workspace, "attr:Event_disco"):Fire()
	advance(0.5)
	workspace:SetAttribute("Event_discoHouse", workspace:GetServerTimeNow() + 60)
	signalOf(workspace, "attr:Event_discoHouse"):Fire()
	advance(1.5)
	workspace:SetAttribute("Event_disco", nil)
	signalOf(workspace, "attr:Event_disco"):Fire()
	advance(1)
	check("Disco Night ends while the House Party goes on: the lamps keep partying", ballroomLamp ~= nil and ballroomLamp:GetAttribute("DiscoWas") ~= nil)
	workspace:SetAttribute("Event_discoHouse", nil)
	advance(1.5)
	check("...and when the party ends too, each lamp is its own colour again", ballroomLamp ~= nil and ballroomLamp.Color == own and ballroomLamp:GetAttribute("DiscoWas") == nil)
end

-- Many events at once (Admin Abuse Night): one headline and one turning line, not a wall.
do
	local soon = workspace:GetServerTimeNow() + 900
	for _, id in { "goldenHour", "luckyHour", "giants", "quickstep", "goldRain", "featherlight" } do
		workspace:SetAttribute("Event_" .. id, soon)
		signalOf(workspace, "attr:Event_" .. id):Fire()
	end
	workspace:SetAttribute("AbuseUntil", soon)
	signalOf(workspace, "attr:AbuseUntil"):Fire()
	advance(1.2)
	local strip = find(playerGui, function(d)
		return d.Name == "HouseEvents" and d:IsA("Frame")
	end)
	local lines = 0
	for _, c in (strip and strip:GetChildren() or {}) do
		if c:IsA("TextLabel") then
			lines += 1
		end
	end
	check("Admin Abuse Night: one headline on every screen, and one line turning through the events", textOnScreen("ADMIN ABUSE NIGHT") ~= nil and textOnScreen("6 EVENTS ON") ~= nil and lines <= 3, lines)
	snapshot("abuse-banner")
	-- (With tonight's night known, the headline names it.)
	workspace:SetAttribute("AbuseNight", "midasHeist")
	advance(1.2)
	check("...naming tonight's night: ADMIN ABUSE · THE MIDAS HEIST", textOnScreen("ADMIN ABUSE  ·  THE MIDAS HEIST") ~= nil)
	advance(3.2) -- (the second line turns to the next event)
	local clocked = strip and find(strip, function(d)
		return d:IsA("TextLabel") and string.find(d.Text, "%d+:%d%d") ~= nil
	end)
	check("...and never a clock while Admin Abuse is on (how long it lasts is AJKR's business)", clocked == nil, clocked and clocked.Text)
	-- A notice that comes in now lands below the strip, never over it.
	module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Toast").show("You caught Homard de Luxe", "+72 Gilt", 4)
	advance(0.4)
	local note = find(playerGui, function(d)
		return d.Name == "Toast" and d:IsA("Frame")
	end)
	check("a notice during Admin Abuse comes in at the foot of the screen, never over the strip", note ~= nil and note.Position.Y.Scale == 1 and note.AnchorPoint.Y == 1, note and tostring(note.Position))
	advance(0.8)
	snapshot("toast-under-strip")
	advance(4.2)
	workspace:SetAttribute("AbuseNight", nil)
	for _, id in { "goldenHour", "luckyHour", "giants", "quickstep", "goldRain", "featherlight" } do
		workspace:SetAttribute("Event_" .. id, nil)
		signalOf(workspace, "attr:Event_" .. id):Fire()
	end
	workspace:SetAttribute("AbuseUntil", nil)
	signalOf(workspace, "attr:AbuseUntil"):Fire()
	advance(1.2)
	-- (In the strip: the build's own label in the corner may name Admin Abuse nights too.)
	local still = strip and find(strip, function(d)
		return d:IsA("TextLabel") and string.find(norm(d.Text), norm("ADMIN ABUSE"), 1, true) ~= nil
	end)
	check("...and it goes when the night ends", still == nil, still and (still:GetFullName() .. ": " .. still.Text))
end

-- Effects for everyone (the server says which; this screen plays it round its guest).
serverSays("Salute", { op = "abuseFX", id = "intro", seconds = 6 })
advance(0.5)
check("the intro: ADMIN ABUSE slams onto the screen", textOnScreen("ADMIN ABUSE") ~= nil)
snapshot("abuse-intro")
serverSays("Salute", { op = "abuseFX", id = "memeRain", seconds = 5 })
advance(1.5)
local fxFolder = workspace.MaisonLocal:FindFirstChild("AbuseFX")
local memes = 0
for _, c in (fxFolder and fxFolder:GetChildren() or {}) do
	if c.Name == "Meme" then
		memes += 1
	end
end
check("a brainrot storm: memes pour from the sky round you", memes >= 6 and textOnScreen("BRAINROT STORM") ~= nil, memes)
serverSays("Salute", { op = "abuseFX", id = "shockwave", seconds = 4, origin = Vector3.new(0, 5, 0) })
advance(0.3)
check("a shockwave: a ring of gold blasts out", workspace.MaisonLocal.AbuseFX:FindFirstChild("Shockwave") ~= nil)
serverSays("Salute", { op = "abuseFX", id = "confetti", seconds = 4 })
advance(0.5)
local cannons = 0
for _, c in workspace.MaisonLocal:GetChildren() do
	if c.Name == "Flakes" then
		cannons += 1
	end
end
check("confetti cannons on every side", cannons >= 4, cannons)
serverSays("Salute", { op = "abuseFX", id = "launch", seconds = 4 })
advance(0.3)
local launchRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
check("a rocket launch: you shoot up on a trail of smoke", launchRoot ~= nil and launchRoot:FindFirstChild("LaunchTrail") ~= nil and textOnScreen("LIFT OFF") ~= nil)
serverSays("Salute", { op = "abuseFX", id = "storm", seconds = 6 })
serverSays("Salute", { op = "abuseFX", id = "dance", seconds = 6 })
serverSays("Salute", { op = "abuseFX", id = "spin", seconds = 3 })
advance(2)
-- (One banner at a time, the newest: words never pile up on each other.)
check("a storm, a dance party and a spin, all at once, without a fault", textOnScreen("SPIN!") ~= nil and textOnScreen("DANCE PARTY") == nil and #errors == 0, errors[1])
serverSays("Salute", { op = "abuseFX", id = "stop" })
advance(6)
check("Stop everything: whatever was playing goes", workspace.MaisonLocal:FindFirstChild("AbuseFX") == nil and (launchRoot == nil or launchRoot:FindFirstChild("LaunchTrail") == nil))

-- The owner's flight: only the server switches it on (for the owner); the screen flies.
LocalPlayer:SetAttribute("AdminFly", true)
advance(0.5)
local flyRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
check("the owner flies when the server says so", flyRoot ~= nil and flyRoot:FindFirstChild("AdminFlyVelocity") ~= nil)
LocalPlayer:SetAttribute("AdminFly", nil)
advance(0.5)
check("...and lands when it stops", flyRoot ~= nil and flyRoot:FindFirstChild("AdminFlyVelocity") == nil)
check("no errors with friends, the party or the flight", #errors == 0, errors[1])

-- The bell's Spectacles page: each show with its whole line (every row as tall as its words), its
-- price in Robux or a Play key for one held, and plainly: only you see it.
do
	local Products = module("ReplicatedStorage", "Shared", "ProductConfig")
	local shows = {}
	for i, key in { "spectacleFireworks", "spectacleMemes", "spectacleGolden" } do
		local e = Products.byKey[key]
		table.insert(shows, { key = key, name = e.UX.DisplayName, line = e.UX.Line, robux = e.Pricing.ReferencePrice, ready = true, held = if i == 3 then 1 else 0 })
	end
	invokeResults.SpectacleAsk = { ok = true, shows = shows }
	module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "SuiteSpectacle").open()
	advance(1)
	local page = find(playerGui, function(d)
		return d.Name == "Shows" and d:IsA("ScrollingFrame")
	end)
	local rows = 0
	local grows = true
	if page then
		for _, row in page:GetChildren() do
			if row:IsA("Frame") then
				rows += 1
				grows = grows and row.AutomaticSize == roblox.Enum.AutomaticSize.Y and row:FindFirstChild("Words") ~= nil
			end
		end
	end
	check("the Spectacles page lists the three shows, each row as tall as its words", rows == 3 and grows, rows)
	check("...says plainly that only you see a show", textOnScreen("Only you see it") ~= nil)
	check("...with each price, and a Play key for one you hold", textOnScreen("Play (1 held)") ~= nil and textOnScreen("199") ~= nil)
	snapshot("spectacles")
	module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").close("Spectacles")
	advance(0.5)
	invokeResults.SpectacleAsk = nil
end

-- Eating at the Terrace: a click takes a bite; the treat gets smaller as it's eaten.
do
	local treat = Instance.new("Model")
	treat.Name = "Treat"
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Parent = treat
	treat.PrimaryPart = handle
	for i = 1, 4 do
		local b = Instance.new("Part")
		b.Name = "Bite" .. i
		b.Position = Vector3.new(0, 5 + i * 0.1, -40)
		b.Parent = treat
	end
	treat:SetAttribute("Owner", LocalPlayer.UserId)
	treat:SetAttribute("Kind", "snack")
	treat:SetAttribute("Servings", 4)
	treat:SetAttribute("Total", 4)
	treat:SetAttribute("Sips", 0)
	treat.Parent = character
	signalOf(workspace, "DescendantAdded"):Fire(treat)
	advance(0.5)
	local eat = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Eat"
	end)
	check("holding a treat: a key to eat it", eat ~= nil and string.find(eat.Text, "Take a bite · 4 left", 1, true) ~= nil, eat and eat.Text)
	snapshot("eat")
	if eat then
		signalOf(eat, "Activated"):Fire()
	end
	advance(0.3)
	local asked = 0
	for _, m in sent do
		if m.remote == "BarAsk" and type(m.message) == "table" and type(m.message[1]) == "table" and m.message[1].op == "bite" then
			asked += 1
		end
	end
	check("a click asks the server for a bite", asked == 1, asked)
	if eat then
		signalOf(eat, "Activated"):Fire()
	end
	advance(0.1)
	local again = 0
	for _, m in sent do
		if m.remote == "BarAsk" and type(m.message) == "table" and type(m.message[1]) == "table" and m.message[1].op == "bite" then
			again += 1
		end
	end
	check("...not faster than a person can chew", again == 1, again)
	-- The server says two bites are gone.
	treat:SetAttribute("Servings", 2)
	signalOf(treat, "attr:Servings"):Fire()
	treat:SetAttribute("Sips", 2)
	signalOf(treat, "attr:Sips"):Fire()
	advance(1)
	local hidden = 0
	for _, d in treat:GetChildren() do
		if string.sub(d.Name, 1, 4) == "Bite" and d.Transparency == 1 then
			hidden += 1
		end
	end
	check("the treat gets smaller as it's eaten (half gone, half left)", hidden == 2, hidden)
	check("...and the key counts down", eat ~= nil and string.find(eat.Text, "2 left", 1, true) ~= nil, eat and eat.Text)
	treat.Parent = nil
	signalOf(treat, "AncestryChanged"):Fire()
	advance(0.3)
	check("no errors eating", #errors == 0, errors[1])
end

-- The quick dock (Build 121: five keys, calm): Collection, Trade, Wardrobe, Daily and More.
do
	local dockKeys = {}
	for _, name in { "Collection", "Trade", "Wardrobe", "Daily", "More" } do
		dockKeys[name] = find(playerGui, function(d)
			return d:IsA("TextButton") and d.Name == "Key" and d.Parent ~= nil and d.Parent.Name == name and d.Parent.Parent ~= nil and d.Parent.Parent.Name == "QuickDock"
		end)
	end
	check("Build 121: the dock is five keys: Collection, Trade, Wardrobe, Daily and More", dockKeys.Collection ~= nil and dockKeys.Trade ~= nil and dockKeys.Wardrobe ~= nil and dockKeys.Daily ~= nil and dockKeys.More ~= nil)
	check("...and no more than five", (function()
		local d = dockKeys.Collection and dockKeys.Collection.Parent.Parent
		local n = 0
		for _, k in (if d then d:GetChildren() else {}) do
			if k:IsA("Frame") and k:FindFirstChild("Key") and k.Name ~= "Watch" then
				n += 1
			end
		end
		return n == 5
	end)())
	-- (Each key in its own colour, softened, its name under its icon, on a tile with a soft shadow:
	-- natural, nothing glowing.)
	local lit = dockKeys.Trade and dockKeys.Trade.Parent:FindFirstChild("Shadow")
	local named = dockKeys.Trade and dockKeys.Trade:FindFirstChild("Label", true)
	check("...each key in its own colour on a tile with a soft shadow, its name under its icon, and nothing glowing", lit ~= nil and dockKeys.Trade.Parent:FindFirstChild("Glow") == nil and dockKeys.Trade:FindFirstChild("Sweep") == nil and named ~= nil and named.Text == "Trade")
	snapshot("dock")
	local invitesBefore = shared.invites
	viaMore("Invite")
	advance(0.5)
	check("Invite (on the More card) opens Roblox's own invite prompt", shared.invites == invitesBefore + 1)
	if dockKeys.Trade then
		signalOf(dockKeys.Trade, "Activated"):Fire()
	end
	advance(1)
	check("Trade lists who to trade with, and your past trades", textOnScreen("Your trades") ~= nil and textOnScreen("nothing changes hands until you both confirm") ~= nil or textOnScreen("Nobody else is in the house") ~= nil)
	snapshot("dock-trade")
	Root2.close()
	advance(0.5)
	local QuickDockM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "QuickDock")
	local StateM = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	local SortScreenM = module("StarterPlayer", "StarterPlayerScripts", "Client", "Table", "SortScreen")
	local dockFrame = dockKeys.Collection and dockKeys.Collection.Parent.Parent
	local booster = find(playerGui, function(d)
		return d.Name == "FriendBooster" and d:IsA("Frame") and d.Parent and d.Parent.Name == "MaisonHud"
	end)
	-- The sorting screen up, though the table's word never reached the dock (a phone that sat down
	-- before the keys were ready): it still steps aside, and so does the Friend Booster.
	QuickDockM.setSeated(false)
	SortScreenM.open("THE SALON", "")
	advance(0.5)
	check("the dock steps aside whenever the sorting screen is up, even without the table's word", dockFrame ~= nil and dockFrame.Visible == false)
	check("...and so does the Friend Booster", booster ~= nil and booster.Visible == false)
	SortScreenM.close()
	advance(1.5)
	check("...and both come back when it closes", dockFrame ~= nil and dockFrame.Visible == true and booster ~= nil and booster.Visible == true)
	-- Folding it away: the ‹ key beside it, and the KEYS › tab to bring it back.
	local foldKey = find(playerGui, function(d)
		return d.Name == "DockFold" and d:IsA("TextButton")
	end)
	local unfoldTab = find(playerGui, function(d)
		return d.Name == "DockUnfold" and d:IsA("TextButton")
	end)
	check("the dock has a ‹ key to fold it away", foldKey ~= nil and foldKey.Visible == true and unfoldTab ~= nil and unfoldTab.Visible == false)
	if foldKey then
		signalOf(foldKey, "Activated"):Fire()
	end
	advance(0.5)
	check("folded: the keys go, a small KEYS › tab stays, and it's remembered", dockFrame ~= nil and dockFrame.Visible == false and unfoldTab ~= nil and unfoldTab.Visible == true and StateM.get("sideKeys") == "Hidden")
	do
		-- (Build 87) The Collection stays, in gold, under the tab.
		local ck = find(playerGui, function(d)
			return d.Name == "DockCollection" and d:IsA("TextButton")
		end)
		check("Build 87: folded, the Collection keeps its own gold key under the tab, and it opens the Collection", ck ~= nil and ck.Visible == true and ck.Position.Y.Offset > unfoldTab.Position.Y.Offset and (function()
			signalOf(ck, "Activated"):Fire()
			advance(0.6)
			local open = textOnScreen("Your Collection") ~= nil
			module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").close()
			advance(0.4)
			return open
		end)())
	end
	-- The event keys never fold away: Watch the fireworks, and the holiday's key.
	QuickDockM.setWatch(true, false)
	QuickDockM.setHoliday("🦃", "Turkeys", nil)
	advance(0.5)
	local events = find(playerGui, function(d)
		return d.Name == "DockEvents" and d:IsA("Frame")
	end)
	check("folded: the event keys (Watch, the holiday's) still show, under the tab", events ~= nil and events.Visible == true and events:FindFirstChild("Watch") ~= nil and events:FindFirstChild("Turkeys") ~= nil)
	check("the event keys carry a LIVE tag, so the eye finds them", events.Watch:FindFirstChild("Live") ~= nil and events.Turkeys:FindFirstChild("Live") ~= nil)
	-- (A word beside a key shows once a visit: these keys have been on before, so a fresh one.)
	QuickDockM.hintBeside("dockTest", events.Watch, "Tap to watch the fireworks")
	advance(0.2)
	check("...and the first time a key comes on, a word beside it says what it does", textOnScreen("Tap to watch the fireworks") ~= nil)
	advance(8)
	QuickDockM.hintBeside("dockTest", events.Watch, "Tap to watch the fireworks")
	advance(0.2)
	check("...once a visit, gone after a few seconds", textOnScreen("Tap to watch the fireworks") == nil)
	snapshot("dock-folded")
	SortScreenM.open("THE SALON", "")
	advance(0.5)
	check("...and step aside at the table like the rest", events ~= nil and events.Visible == false and unfoldTab ~= nil and unfoldTab.Visible == false)
	SortScreenM.close()
	advance(1.5)
	if unfoldTab then
		signalOf(unfoldTab, "Activated"):Fire()
	end
	advance(0.5)
	check("KEYS › brings them all back, the event keys at the foot of the dock again", dockFrame ~= nil and dockFrame.Visible == true and unfoldTab ~= nil and unfoldTab.Visible == false and dockFrame:FindFirstChild("Watch") ~= nil and dockFrame:FindFirstChild("Turkeys") ~= nil and StateM.get("sideKeys") == "Shown")
	QuickDockM.setWatch(false)
	QuickDockM.setHoliday(nil, nil)
	advance(0.3)
	-- (Build 107) The Codes key: the last key, opening the Codes card. What a code pays is the
	-- server's answer, never the screen's.
	do
		check("Build 121: the Codes key is on the More card", viaMore("Codes"))
		advance(0.6)
		check("...and opens the Codes card", textOnScreen("Redeem a code") ~= nil and textOnScreen("Each one works once") ~= nil)
		snapshot("codes")
		local box = find(playerGui, function(d)
			return d.Name == "CodeText" and d:IsA("TextBox")
		end)
		-- (The card's own Redeem key, found beside the box.)
		local function redeem()
			local key = box and box.Parent and find(box.Parent, function(d)
				return d:IsA("TextButton") and norm(d.Text) == norm("Redeem")
			end)
			if key then
				signalOf(key, "Activated"):Fire()
			end
		end
		invokeResults.CodeAsk = { ok = false, why = "That code isn't open yet." }
		if box then
			box.Text = "richmas"
		end
		redeem()
		advance(0.5)
		local asked = sent[#sent]
		check("a code is sent as typed, and a refusal is shown on the card", asked ~= nil and asked.remote == "CodeAsk" and asked.message[1].code == "richmas" and textOnScreen("That code isn't open yet.") ~= nil and textOnScreen("Redeem a code") ~= nil)
		invokeResults.CodeAsk = { ok = true, code = "RICHMAS", gilt = 50000, title = "Merry Richmas" }
		redeem()
		advance(0.8)
		check("redeemed: the card closes and the house celebrates the server's amount", textOnScreen("Redeem a code") == nil and textOnScreen("Merry Richmas") ~= nil and textOnScreen("50,000") ~= nil)
		invokeResults.CodeAsk = nil
		advance(5)
	end
	check("no errors at the dock", #errors == 0, errors[1])
end

-- The Owner Console: only the owner has the key; it opens by itself (with a welcome) when they
-- arrive; every tile asks the server (which checks it's the owner).
local function pressNamed(name: string): boolean
	local button = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == name and d.Visible ~= false
	end)
	if not button then
		return false
	end
	signalOf(button, "Activated"):Fire()
	return true
end
local function lastAsk(op: string): any
	for i = #sent, 1, -1 do
		local sm = sent[i]
		if sm.remote == "AdminAsk" and sm.message[1] and sm.message[1].op == op then
			return sm.message[1]
		end
	end
	return nil
end
do
	local hit = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "OwnerKey"
	end)
	check("guests don't see the owner's key", hit == nil, hit and hit:GetFullName())
end
invokeResults.AdminAsk = {
	ok = true, minutes = { 5, 15, 30 }, giftGilt = { 100, 500, 1000 }, now = 0,
	events = {
		{ id = "goldenHour", name = "Golden Hour", line = "Gilt counts double.", glyph = "💰" },
		{ id = "doubleXP", name = "Double XP", line = "Every level comes twice as fast.", glyph = "⭐" },
		{ id = "halloween", name = "The All Hallows' Hunt", line = "Pumpkins are hidden all over the house.", glyph = "🎃", holiday = true },
		{ id = "newYear", name = "The New Year Countdown", line = "Ten seconds, then fireworks.", glyph = "🎆", holiday = true },
	},
	salutes = { { id = "goldLeaf", name = "A Shower of Gold Confetti" } },
	seasons = { { id = "yule", name = "Yuletide" } },
	guests = { { userId = 2, name = "Ben", crowned = false } },
	announcements = { "The owner is in the house tonight." },
	headlines = { "ADMIN ABUSE IN 5 MINUTES! DON'T LEAVE!", "GIVEAWAY TIME! STAY IN THE SERVER!" },
	headlineStyles = { "gold", "red", "rainbow", "ice", "green" },
	countdowns = { { id = "abuse", name = "Admin Abuse Night", label = "ADMIN ABUSE IN" }, { id = "giveaway", name = "A giveaway", label = "GIVEAWAY IN" } },
	countdownSeconds = { 10, 30, 60 },
	giveawayGilt = { 250, 1000, 5000 },
	abuseMinutes = { 15, 30, 60 },
	powers = { fly = false, ghost = false, speed = 1, jump = 1, size = 1, invisible = false, frozen = false, abuseOn = true, clock = "midnight", clocks = { "midnight", "dawn", "noon", "sunset" }, effects = { { id = "launch", name = "Rocket launch", glyph = "🚀" }, { id = "dance", name = "Dance party" }, { id = "storm", name = "Lightning storm" }, { id = "memeRain", name = "Brainrot storm" }, { id = "confetti", name = "Confetti cannons" }, { id = "shockwave", name = "Shockwave" }, { id = "spin", name = "Spin" }, { id = "meteor", name = "Meteor shower", glyph = "☄️" }, { id = "blackHole", name = "Black hole", glyph = "🕳️" }, { id = "titan", name = "Titan meme", glyph = "🗿" } }, speeds = { 1, 2, 3, 5 }, jumps = { 1, 2, 4 }, sizes = { 0.5, 1, 2, 4 }, places = { "street", "foyer", "salon", "boutique", "vault", "library", "ballroom", "terrace", "suite" } },
}
LocalPlayer:SetAttribute("MaisonAdmin", true)
advance(2.5)
check("the owner is welcomed when they arrive, as AJKR", textOnScreen("WELCOME BACK, AJKR") ~= nil)
advance(3)
check("then the Owner Console opens by itself", textOnScreen("OWNER CONSOLE") ~= nil)
snapshot("owner-console")
check("its categories: abuse, effects, holidays, events, players, world, message, powers, more", (function()
	for _, id in { "abuse", "effects", "holidays", "events", "players", "world", "message", "powers", "more" } do
		if not find(playerGui, function(d)
			return d:IsA("TextButton") and d.Name == "Cat_" .. id
		end) then
			return false
		end
	end
	return true
end)())
check("Admin Abuse and Mega Abuse, every length, and Stop everything, on the first page", textOnScreen("Admin Abuse · 30 min") ~= nil and textOnScreen("MEGA ABUSE · 60 min") ~= nil and textOnScreen("Stop everything") ~= nil)
check("Admin Abuse goes to every server by default", pressNamed("Tile_abuse30") and (function()
	advance(0.5)
	local m = lastAsk("abuse")
	return m ~= nil and m.minutes == 30 and m.everywhere == true
end)())
check("a countdown to it", pressNamed("Tile_countabuse10") and (function()
	advance(0.5)
	local m = lastAsk("countdown")
	return m ~= nil and m.id == "abuse" and m.seconds == 10
end)())
check("the effects page has every effect as a tile", pressNamed("Cat_effects") and (function()
	advance(0.3)
	return textOnScreen("Meteor shower") ~= nil and textOnScreen("Black hole") ~= nil and textOnScreen("Titan meme") ~= nil
end)())
snapshot("owner-console-effects")
check("THIS SERVER keeps it to this server", press("THIS SERVER") and pressNamed("Tile_fx_meteor") and (function()
	advance(0.5)
	local m = lastAsk("fx")
	return m ~= nil and m.id == "meteor" and m.everywhere == false
end)())
press("🌍 ALL SERVERS")
check("the holidays page: the hunts and the New Year", pressNamed("Cat_holidays") and (function()
	advance(0.3)
	return textOnScreen("All Hallows") ~= nil and textOnScreen("New Year Countdown") ~= nil and textOnScreen("Double XP") == nil
end)())
check("a holiday starts for the minutes chosen", press("30 MIN") and pressNamed("Tile_event_halloween") and (function()
	advance(0.5)
	local m = lastAsk("event")
	return m ~= nil and m.id == "halloween" and m.minutes == 30 and m.everywhere == true
end)())
check("players: giveaways, gifts and the Owner's Token", pressNamed("Cat_players") and (function()
	advance(0.3)
	return textOnScreen("Giveaway · 1000") ~= nil and textOnScreen("Owner's Token") ~= nil and textOnScreen("Bring everyone") ~= nil
end)())
check("a giveaway asks the server for that amount", pressNamed("Tile_giveaway1000") and (function()
	advance(0.5)
	local m = lastAsk("giveaway")
	return m ~= nil and m.amount == 1000
end)())
check("message: headlines, ready-made or your own", pressNamed("Cat_message") and (function()
	advance(0.3)
	return textOnScreen("READY-MADE HEADLINES") ~= nil and textOnScreen("GIVEAWAY TIME") ~= nil
end)())
check("a ready-made headline in the style chosen", press("RAINBOW") and pressNamed("Tile_headline2") and (function()
	advance(0.5)
	local m = lastAsk("headline")
	return m ~= nil and m.preset == 2 and m.style == "rainbow"
end)())
snapshot("owner-console-message")
check("powers: fly, ghost, vanish, speed, size, go anywhere", pressNamed("Cat_powers") and (function()
	advance(0.3)
	return textOnScreen("Fly") ~= nil and textOnScreen("Ghost") ~= nil and textOnScreen("COLOSSAL") ~= nil and textOnScreen("Ballroom") ~= nil
end)())
check("Fly asks the server (which checks it's the owner)", pressNamed("Tile_fly") and (function()
	advance(0.5)
	local m = lastAsk("power")
	return m ~= nil and m.power == "fly"
end)())
-- LIVE OPS: Trend Watch, the house's own numbers, and the owner's ideas.
do
	local consoleState = invokeResults.AdminAsk
	invokeResults.AdminAsk = function(request)
		if type(request) == "table" and (request.op == "trends" or request.op == "trendNote" or request.op == "trendStatus" or request.op == "trendRemove") then
			return {
				ok = true,
				owner = true,
				partial = request.op == "trendRemove",
				trends = {
					{ key = "visits", name = "Visits to the house", today = 1204, yesterday = 980, change = 23 },
					{ key = "attraction:gala", name = "The Grand Ballroom: visits", today = 310, yesterday = 0 },
					{ key = "did:race", name = "Grand Prix races finished", today = 96, yesterday = 120, change = -20 },
				},
				notes = {
					{ id = 2, text = "A winter runway week: snow-white looks, voted by the guests.", status = "idea", by = "AJKR", at = 1793000000 },
					{ id = 1, text = "A daily photo challenge on the terrace.", status = "approved", by = "AJKR", at = 1792000000 },
				},
			}
		end
		return consoleState
	end
	local function inNote(id: number, text: string): boolean
		local sec = find(playerGui, function(d)
			return d.Name == "TrendNote" .. id
		end)
		local b = sec and find(sec, function(d)
			return d:IsA("TextButton") and d.Text == text
		end)
		if not b then
			return false
		end
		signalOf(b, "Activated"):Fire()
		return true
	end
	check("LIVE OPS: Trend Watch, the house's own numbers beside yesterday", pressNamed("Cat_live") and (function()
		advance(0.8)
		return textOnScreen("TREND WATCH") ~= nil and textOnScreen("1,204") ~= nil and textOnScreen("+23%") ~= nil and textOnScreen("-20%") ~= nil and textOnScreen("new today") ~= nil
	end)())
	check("...and says no outside trend source is connected", textOnScreen("no outside trend source is connected") ~= nil)
	check("the owner's ideas: each an idea until approved", textOnScreen("TREND IDEAS") ~= nil and textOnScreen("A winter runway week") ~= nil and textOnScreen("APPROVED · AJKR") ~= nil and textOnScreen("Inspiration only") ~= nil)
	snapshot("owner-console-trends")
	local box = find(playerGui, function(d)
		return d:IsA("TextBox") and d.Name == "TrendIdea"
	end)
	if box then
		box.Text = "A masked-ball week in the Grand Ballroom."
	end
	check("an idea is kept, in the owner's words", box ~= nil and press("💡 KEEP IDEA") and (function()
		advance(0.5)
		local m = lastAsk("trendNote")
		return m ~= nil and m.text == "A masked-ball week in the Grand Ballroom."
	end)())
	check("approved or declined by the owner, one idea at a time", inNote(2, "✅ APPROVE") and (function()
		advance(0.5)
		local m = lastAsk("trendStatus")
		return m ~= nil and m.id == 2 and m.status == "approved"
	end)())
	check("...or removed", inNote(1, "🗑 REMOVE") and (function()
		advance(0.5)
		local m = lastAsk("trendRemove")
		return m ~= nil and m.id == 1
	end)())
	check("when part of the record couldn't be read, the console says so", textOnScreen("Part of the record couldn't be read just now") ~= nil)
	invokeResults.AdminAsk = consoleState
end
check("the classic House controls are a tap away", pressNamed("Cat_more") and pressNamed("Tile_classic_events") and (function()
	advance(1)
	return textOnScreen("House controls") ~= nil and textOnScreen("Golden Hour") ~= nil
end)())
check("the owner has their own key (gold, with a crown)", find(playerGui, function(d)
	return d:IsA("TextButton") and d.Name == "OwnerKey"
end) ~= nil)
check("Stop everything sits at the top of the Events page", textOnScreen("Stop everything") ~= nil and textOnScreen("Admin Abuse Night is on") ~= nil)
snapshot("admin")
check("Start begins an event (in every server, unless the owner chooses this house)", press("Start") and (function()
	advance(0.5)
	for i = #sent, 1, -1 do
		local sm = sent[i]
		if sm.remote == "AdminAsk" and sm.message[1] and sm.message[1].op == "event" then
			local id = sm.message[1].id
			return (id == "goldenHour" or id == "doubleXP" or id == "halloween" or id == "newYear") and sm.message[1].minutes == 15 and sm.message[1].everywhere == true
		end
	end
	return false
end)())
check("the Guests page has crowns and gifts", press("Guests") and (function()
	advance(0.3)
	return textOnScreen("Crown") ~= nil and textOnScreen("Ben") ~= nil
end)())
check("the owner's Powers page: fly, speed, jump, size, invisible, go anywhere, everyone", press("Powers") and (function()
	advance(0.3)
	return textOnScreen("Fly") ~= nil and textOnScreen("Super jump") ~= nil and textOnScreen("Colossal") ~= nil and textOnScreen("Vanish") ~= nil and textOnScreen("Ballroom") ~= nil and textOnScreen("Bring all") ~= nil and textOnScreen("Freeze") ~= nil
end)())
check("...and effects for everyone, the time of day and Ghost", textOnScreen("Rocket launch") ~= nil and textOnScreen("Brainrot storm") ~= nil and textOnScreen("Sunset") ~= nil and textOnScreen("Ghost") ~= nil)
check("the page you're on is the tab that's lit", (function()
	local tab = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Tab_powers"
	end)
	local other = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Tab_events"
	end)
	return tab ~= nil and other ~= nil and tab.BackgroundColor3 ~= other.BackgroundColor3
end)())
snapshot("admin-powers")
check("the classic Powers page's Fly asks the server too", press("Fly") and (function()
	advance(0.5)
	local m = lastAsk("power")
	return m ~= nil and m.power == "fly"
end)())
Root2.close()
advance(0.5)
workspace:SetAttribute("Event_goldenHour", workspace:GetServerTimeNow() + 600)
signalOf(workspace, "attr:Event_goldenHour"):Fire()
advance(1.2)
-- (Lune keeps an attribute's number to a float's precision, about two minutes at today's server
-- time, so the clock expected is worked out from the end as it was stored.)
local goldenLeft = (workspace:GetAttribute("Event_goldenHour") or 0) - workspace:GetServerTimeNow()
local goldenClock = string.format("%d:%d", goldenLeft // 60, (goldenLeft % 60) // 10)
check("every guest sees what's on, and for how long", textOnScreen("GOLDEN HOUR") ~= nil and goldenLeft > 300 and textOnScreen(goldenClock) ~= nil, goldenClock)
workspace:SetAttribute("Event_goldenHour", nil)
signalOf(workspace, "attr:Event_goldenHour"):Fire()
advance(1.2)
check("and it goes when it's over", textOnScreen("GOLDEN HOUR") == nil)
serverSays("Salute", { op = "announce", text = "Everyone to the Ballroom.", by = "AJ" })
advance(0.5)
check("the owner's announcement lands", textOnScreen("Everyone to the Ballroom") ~= nil)
serverSays("Salute", { op = "summon", jobId = "abc", by = "AJ", text = "Golden Hour here!" })
advance(0.5)
check("a summons offers to go there", press("Go there"))
advance(0.3)
check("and asks the server to go", (function()
	for i = #sent, 1, -1 do
		local sm = sent[i]
		if sm.remote == "Salute" and type(sm.message) == "table" and sm.message.op == "join" then
			return sm.message.jobId == "abc"
		end
	end
	return false
end)())
check("no errors in House controls", #errors == 0, errors[1])

-- Guests noticing each other.
-- (Heard by the notice itself: a house-wide notice, such as the Hot Spot turning over on the real
-- clock, may take the slot a moment later, as it would on a screen.)
do
	local admiredSaid = nil
	local ToastM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Toast")
	local show = ToastM.show
	ToastM.show = function(title, line, seconds)
		if type(line) == "string" and string.find(line, "admires you", 1, true) then
			admiredSaid = line
		end
		return show(title, line, seconds)
	end
	serverSays("Shop", { op = "admired", from = "Ben" })
	advance(0.5)
	ToastM.show = show
	check("being admired is noticed", admiredSaid == "Ben admires you." or textOnScreen("Ben admires you") ~= nil)
end
local AdmireCard = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "AdmireCard")
AdmireCard.show({ ok = true, name = "Ben", userId = 2, counted = true, pieces = { { kind = "table", kindName = "Table styles", id = "table_oxblood", name = "Oxblood Felt", where = "always" } } })
advance(0.5)
check("admiring shows what they wear and where it's from", textOnScreen("Oxblood Felt") ~= nil and textOnScreen("Always here") ~= nil)
invokeResults.ShopAsk = {
	always = { { id = "table_oxblood", name = "Oxblood Felt", kind = "table", kindName = "Table styles", line = "Deep red felt.", robux = 249, owned = false, style = {} } },
	today = {}, featured = {}, gilt = {}, guests = { { userId = 2, name = "Ben" } }, credits = {}, balance = 0, standing = "Guest",
	season = { id = "autumn", name = "Autumn", pieces = {} },
	goldKey = { owned = false }, ledger = { view = { term = "2026-autumn", page = 1, pages = 50, leather = false } },
	salutes = {}, saluteWaiting = 0,
}
check("a gift for them opens the Boutique for them", press("A gift for Ben"))
advance(1)
check("every piece becomes a gift to them", textOnScreen("Choosing a gift for Ben") ~= nil and find(playerGui, function(d)
	return d:IsA("TextButton") and string.find(norm(d.Text), "gift", 1, true) == 1
end) ~= nil)
Root2.close()
advance(0.5)
-- A regular's usual table.
salonTable:SetAttribute("Regular", "Ada")
signalOf(salonTable, "attr:Regular"):Fire()
advance(0.3)
local platesGui = salonTable:FindFirstChild("RegularPlate")
check("a regular's usual table carries their name", platesGui ~= nil and string.find(platesGui:FindFirstChildWhichIsA("TextLabel").Text, "Ada's usual table", 1, true) ~= nil)
-- The Livre d'Or.
invokeResults.ShopAsk = { lines = { "What an evening.", "The Salon, always." }, entries = { { name = "Ben", text = "Until midnight.", at = 0 } }, signedToday = false, now = 7200 }
serverSays("Shop", { op = "open", panel = "guestBook" })
advance(1)
check("the Livre d'Or shows who signed", textOnScreen("Until midnight") ~= nil and textOnScreen("2 hours ago") ~= nil)
check("and offers lines to sign with", press("The Salon, always."))
advance(0.5)
Root2.close()
advance(0.5)
check("no errors among guests", #errors == 0, errors[1])

-- The Terrace is open to everyone, every season.
local terraceDoor = CollectionService:GetTagged("TerraceDoor")[1]
serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 0, goldKey = false, credits = {}, suite = {}, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
advance(0.5)
check("the Terrace doors stand open for every guest", terraceDoor ~= nil and terraceDoor.CanCollide == false, terraceDoor and tostring(terraceDoor:GetAttribute("Open")) .. " " .. terraceDoor:GetFullName())
local barPrompt = nil
for _, d in workspace:GetDescendants() do
	if d:IsA("ProximityPrompt") and d.Name == "BarPrompt" then
		barPrompt = d
	end
end
check("and the bar has its prompt", barPrompt ~= nil)

-- Photo mode, from Settings.
check("Settings opens", press("Settings"))
advance(0.5)
check("photo mode is a key in Settings", press("Photo"))
advance(0.5)
check("photo mode: a free camera", camera.CameraType == roblox.Enum.CameraType.Scriptable and controls.enabled == false)
check("photo mode: depth of field", game:GetService("Lighting"):FindFirstChild("MaisonPhotoFocus") ~= nil)
check("photo mode: its bar, and no interface", textOnScreen("Capture") ~= nil and playerGui:FindFirstChild("MaisonHud").Enabled == false)
;(function()
	-- (Build 126) A room's title never fades in over a photo (the shot keeps the toasts' layer).
	local RoomTitleP = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "RoomTitle")
	RoomTitleP.reset()
	check("Build 126: in photo mode, no room title comes up", RoomTitleP.isBusy() == true and RoomTitleP.show("library") == false and not RoomTitleP.showing())
	RoomTitleP.reset()
end)()
local photoStart = camera.CFrame.Position
keysDown.W = true
advance(0.6)
keysDown.W = nil
check("photo mode: W moves the camera, and the avatar stays put", (camera.CFrame.Position - photoStart).Magnitude > 3)
keysDown.W = true
advance(8)
keysDown.W = nil
check("photo mode: the camera stays within reach of you", (camera.CFrame.Position - root.Position).Magnitude <= 28.5, (camera.CFrame.Position - root.Position).Magnitude)
press("Grade ›")
advance(0.2)
check("photo mode: film grades", textOnScreen("NOIR") ~= nil)
advance(1)
check("photo mode: Done hands the camera back", press("Done") and (function()
	advance(1)
	return camera.CameraType == roblox.Enum.CameraType.Custom and controls.enabled == true and game:GetService("Lighting"):FindFirstChild("MaisonPhotoFocus") == nil
end)())
check("and the interface", playerGui:FindFirstChild("MaisonHud").Enabled == true)
check("Build 126: ...and out of photo mode, room titles may come again", module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "RoomTitle").isBusy() == false)
check("no errors in photo mode", #errors == 0, errors[1])

-- Build 51: the owner's headlines, countdowns and giveaways on every screen; the Gilt bar; levels;
-- badges; the Gem Shop; the Badge Book.
do
	local SoundModule = module("StarterPlayer", "StarterPlayerScripts", "Client", "Sound")
	local realPlay = SoundModule.play
	local heard: { string } = {}
	SoundModule.play = function(name, ...)
		table.insert(heard, name)
		return realPlay(name, ...)
	end
	serverSays("Salute", { op = "headline", text = "WHO'S READY FOR CHAOS?!", by = "AJKR", style = "rainbow", seconds = 6 })
	advance(0.6)
	check("a headline crosses the top of every screen, with who sent it (AJKR)", textOnScreen("WHO'S READY FOR CHAOS?!") ~= nil and textOnScreen("AJKR") ~= nil)
	check("...arriving with a quick two-note ping, like a phone's (no fanfare, no horn)", table.concat(heard, ",") == "notify,notify", table.concat(heard, ","))
	SoundModule.play = realPlay
	snapshot("headline")
end
advance(7)
check("and goes after a few seconds", textOnScreen("WHO'S READY FOR CHAOS?!") == nil)
serverSays("Salute", { op = "countdown", id = "abuse", label = "ADMIN ABUSE IN", seconds = 10, endsAt = workspace:GetServerTimeNow() + 10 })
advance(0.5)
check("a countdown in big numbers", textOnScreen("ADMIN ABUSE IN") ~= nil and textOnScreen("10") ~= nil)
snapshot("countdown")
advance(10)
check("then GO!", textOnScreen("GO!") ~= nil)
advance(2)
serverSays("Salute", { op = "countdown", id = "abuse", label = "MEGA ABUSE IN", seconds = 30, endsAt = workspace:GetServerTimeNow() + 30 })
advance(0.5)
serverSays("Salute", { op = "countdown", id = "", stop = true })
advance(0.3)
check("Stop everything takes a countdown away", textOnScreen("MEGA ABUSE IN") == nil)
serverSays("Salute", { op = "giveaway", names = { "Ben", "Ada", "Cy" }, winner = "Ben", winnerId = 2, amount = 1000, by = "AJKR" })
advance(0.3)
check("a giveaway is drawn on every screen, free", textOnScreen("GIVEAWAY") ~= nil and textOnScreen("free for everyone") ~= nil)
advance(4)
check("and lands on the winner", textOnScreen("Ben wins 1000 Gilt!") ~= nil)
snapshot("giveaway")
advance(4)
serverSays("Salute", { op = "giveaway", names = { "You" }, winner = LocalPlayer.DisplayName, winnerId = LocalPlayer.UserId, amount = 250, by = "AJKR" })
advance(4.5)
check("the winner's own screen says YOU WON!", textOnScreen("YOU WON!") ~= nil)
advance(4)
-- The Gilt bar.
LocalPlayer:SetAttribute("Gilt", 12500)
LocalPlayer:SetAttribute("Gems", 340)
LocalPlayer:SetAttribute("Level", 12)
LocalPlayer:SetAttribute("LevelXP", 300)
LocalPlayer:SetAttribute("LevelNeed", 940)
advance(2)
check("the Gilt bar shows Gilt and Gems, live", textOnScreen("12,500") ~= nil and textOnScreen("340") ~= nil)
do
	-- (Build 123) The level: one short chip under the bar ("LV 12"), never the long block in the bar.
	local chip = find(playerGui, function(d)
		return d.Name == "LevelPill" and d:IsA("TextButton")
	end)
	local barNow = find(playerGui, function(d)
		return d.Name == "GiltBar" and d:IsA("Frame")
	end)
	local number = chip and chip:FindFirstChild("Row") and chip.Row:FindFirstChild("Number")
	local caption = chip and chip:FindFirstChild("Row") and chip.Row:FindFirstChild("Caption")
	check("Build 123: the level is one short chip, LV 12, in its tier's colour", chip ~= nil and number ~= nil and caption ~= nil and number.Text == "12" and caption.Text == "LV" and chip:GetAttribute("Title") == "Socialite", number and number.Text, chip and chip:GetAttribute("Title"))
	check("...about 70 wide, 80 at most on a phone (it was a 160-wide block in the bar, and a disc and a title besides)", chip ~= nil and chip.Size.X.Offset <= 80 and chip.AutomaticSize == roblox.Enum.AutomaticSize.None, chip and tostring(chip.Size))
	check("...and the Gilt bar carries no level of its own any more", barNow ~= nil and barNow:FindFirstChild("Level") == nil and textOnScreen("300 / 940 XP") == nil)
	check("...with how far to the next level as a hair along its foot", chip ~= nil and chip:FindFirstChild("Track") ~= nil and math.abs(chip.Track.Fill.Size.X.Scale - 300 / 940) < 1e-6)
	local widthAt12 = chip and chip.Size.X.Offset
	LocalPlayer:SetAttribute("Level", 100)
	advance(0.5)
	local ThemeL = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Theme")
	local inside = number and caption and ThemeL.measure(number.Text, number.TextSize, number.FontFace).X + 4 + ThemeL.measure(caption.Text, caption.TextSize, caption.FontFace).X
	check("...and still the same width at level 100, the words inside it", chip ~= nil and number ~= nil and number.Text == "100" and chip.Size.X.Offset == widthAt12 and inside ~= nil and inside + 12 <= chip.Size.X.Offset, inside, chip and chip.Size.X.Offset)
	LocalPlayer:SetAttribute("Level", 12)
	advance(0.5)
end
snapshot("gilt-bar")
do
	-- Folding it away: the ‹ beside it shrinks it to a pill of Gilt alone, and the pill brings it back.
	local StateG = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	local fold = find(playerGui, function(d)
		return d.Name == "GiltFold" and d:IsA("TextButton")
	end)
	local pill = find(playerGui, function(d)
		return d.Name == "GiltMini" and d:IsA("TextButton")
	end)
	local wholeBar = find(playerGui, function(d)
		return d.Name == "GiltBar" and d:IsA("Frame")
	end)
	check("the Gilt bar has a ‹ key to fold it away", fold ~= nil and fold.Visible and pill ~= nil and not pill.Visible)
	if fold then
		signalOf(fold, "Activated"):Fire()
	end
	advance(0.5)
	check("folded: only a small pill of Gilt is left, and it's remembered", wholeBar ~= nil and not wholeBar.Visible and pill ~= nil and pill.Visible and string.find(pill.Text, "12,500", 1, true) ~= nil and StateG.get("giltBar") == "Hidden")
	snapshot("gilt-bar-folded")
	if pill then
		signalOf(pill, "Activated"):Fire()
	end
	advance(0.5)
	check("...and the pill brings the whole bar back", wholeBar ~= nil and wholeBar.Visible and not pill.Visible and StateG.get("giltBar") == "Shown")
	-- The Gilt figure (with its small +) opens the Boutique on Buy Gilt.
	local giltFigure = wholeBar and wholeBar:FindFirstChild("Gilt")
	check("the Gilt figure carries a + for more Gilt", giltFigure ~= nil and giltFigure:FindFirstChild("More") ~= nil and giltFigure.More.Text == "+")
	invokeResults.ShopAsk = {
		today = {}, featured = {}, season = { id = "harvest", name = "Harvest Nights", price = 599, pieces = {} },
		gilt = {}, goldKey = { owned = false, price = 499 }, ledger = { view = ledgerView, price = 399 },
		guests = {}, standing = "Guest", balance = 0, credits = {},
		offers = { { key = "giltPurse1", name = "Gilt Purse", line = "5,000 Gilt, straight into your purse.", price = 99, action = "prompt", category = "Gilt" } },
	}
	if giltFigure then
		signalOf(giltFigure, "Activated"):Fire()
	end
	advance(1)
	local RootGB = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	check("...and opens the Boutique on its Buy Gilt page", RootGB.isOpen("Boutique") and textOnScreen("Gilt for Robux: it goes straight into your purse") ~= nil and textOnScreen("Gilt Purse") ~= nil)
	RootGB.close()
	advance(1)
end
local giltBar = find(playerGui, function(d)
	return d.Name == "GiltBar"
end)
check("the Gilt bar steps aside under a panel", (function()
	press("Settings")
	advance(0.5)
	local hidden = giltBar ~= nil and giltBar.Visible == false
	Root2.close()
	advance(0.5)
	return hidden and giltBar.Visible == true
end)())
-- Levels and badges, celebrated.
serverSays("Shop", { op = "levelUp", level = 20, title = "Adept", gilt = 1150 })
advance(0.6)
check("LEVEL UP! with the new level, its name and its reward", textOnScreen("LEVEL UP!") ~= nil and textOnScreen("ADEPT") ~= nil and textOnScreen("+1,150 Gilt") ~= nil)
snapshot("level-up")
advance(1)
-- (Build 103) Settled: the halo, the rays, the words risen into place.
snapshot("level-up-settled")
advance(3)
check("Build 103: the level up stands a good while (it used to snap shut at 3.4 s)", textOnScreen("LEVEL UP!") ~= nil)
serverSays("Shop", { op = "badge", key = "metOwner", name = "Met the Owner", line = "Be in the house with the owner.", glyph = "👑", tier = "gold", count = 12, total = 155 })
serverSays("Shop", { op = "badge", key = "firstRound", name = "First Round", line = "Clear your first round at the tables.", glyph = "🃏", tier = "bronze", count = 13, total = 155, nextName = "Warming Up", nextHave = 1, nextTarget = 10 })
advance(0.8)
check("a badge earned slides in", textOnScreen("Met the Owner") ~= nil and textOnScreen("BADGE EARNED") ~= nil)
check("...with how many the guest has now, of how many", textOnScreen("12 / 155") ~= nil)
check("...where the card of what to do next was (it steps aside for it)", find(playerGui, function(d)
	return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud"
end) == nil)
snapshot("badge")
advance(4.5)
check("and the next waits its turn", textOnScreen("First Round") ~= nil)
check("...pointing at the next badge on its ladder, and how far along", textOnScreen("NEXT:  WARMING UP") ~= nil and textOnScreen("1 / 10") ~= nil)
snapshot("badge-next")
advance(5)
-- The Gem Shop: every price on its card; two taps to buy; the screen never sends a price.
invokeResults.GemAsk = { ok = true, gems = 500, owned = {}, aura = "", title = "", giltUntil = 0, xpUntil = 0, now = 0, cabinet = { items = { { id = "saffronJar", gems = 60 } } } }
local GemShopPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GemShopPanel")
GemShopPanel.open("aura")
advance(1)
check("the Gem Shop opens with your Gems and its auras, each with its price", textOnScreen("The Gem Shop") ~= nil and textOnScreen("500 Gems") ~= nil and textOnScreen("Gold Dust") ~= nil and textOnScreen("💎 120") ~= nil)
snapshot("gem-shop")
local buysBefore = 0
for _, sm in sent do
	if sm.remote == "GemAsk" and sm.message[1] and sm.message[1].op == "buy" then
		buysBefore += 1
	end
end
check("the first tap only asks you to confirm", press("💎 120") and (function()
	advance(0.3)
	local buys = 0
	for _, sm in sent do
		if sm.remote == "GemAsk" and sm.message[1] and sm.message[1].op == "buy" then
			buys += 1
		end
	end
	return buys == buysBefore and textOnScreen("CONFIRM · 💎 120") ~= nil
end)())
check("the second buys it, sending only what it is", press("CONFIRM · 💎 120") and (function()
	advance(0.5)
	for i = #sent, 1, -1 do
		local sm = sent[i]
		if sm.remote == "GemAsk" and sm.message[1] and sm.message[1].op == "buy" then
			local m = sm.message[1]
			local keys = 0
			for _ in m do
				keys += 1
			end
			return m.id == "aura_golddust" and keys == 2
		end
	end
	return false
end)())
check("titles, surges, Gilt and curios are shelves of their own", press("TITLES") and (function()
	advance(0.3)
	return textOnScreen("Certified Legend") ~= nil
end)() and press("SURGES") and (function()
	advance(0.3)
	return textOnScreen("Gilt Surge") ~= nil and textOnScreen("XP Surge") ~= nil
end)() and press("CURIOS") and (function()
	advance(0.3)
	return textOnScreen("A Jar of Saffron") ~= nil
end)())
Root2.close()
advance(0.5)
do
	-- Gem-only things: its Companions (the shelf it opens on, the first time), then the table
	-- felts and guide trails.
	GemShopPanel.open("companion")
	advance(1)
	check("the Gem Shop opens on its Gem-only companions, each with its price", textOnScreen("Fox Kit") ~= nil and textOnScreen("The Crown Jewel") ~= nil and textOnScreen("💎 250") ~= nil and textOnScreen("Only Gems buy these") ~= nil)
	snapshot("gem-companions")
	-- (Build 96: table felts aren't sold any more: their shelf is gone.)
	check("Build 96: no Table Felts shelf in the Gem Shop", not press("TABLE FELTS") and textOnScreen("Aurora Silk") == nil)
	check("trails (Build 111: worn behind you, no longer guides), each drawn as its streak", press("TRAILS") and (function()
		advance(0.3)
		return textOnScreen("Prism") ~= nil and find(playerGui, function(d)
			return d.Name == "Bead"
		end) ~= nil
	end)())
	Root2.close()
	advance(0.5)
	-- A companion floats at the shoulder of whoever wears one, on every screen.
	local Companions = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "Companions")
	LocalPlayer:SetAttribute("Companion", "comp_dragon")
	advance(0.5)
	local pet = Companions.of(LocalPlayer)
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	check("wear a companion and it floats at your shoulder", pet ~= nil and pet.Parent ~= nil and myRoot ~= nil and (pet.CFrame.Position - myRoot.CFrame.Position).Magnitude < 5, pet and myRoot and (pet.CFrame.Position - myRoot.CFrame.Position).Magnitude)
	check("...the little dragon, breathing embers", pet ~= nil and pet:FindFirstChild("Face", true) ~= nil and pet:FindFirstChildOfClass("Attachment") ~= nil)
	LocalPlayer:SetAttribute("Companion", nil)
	advance(0.3)
	check("...and it goes when you take it off", Companions.of(LocalPlayer) == nil)
	-- The brainrot out of your squad walks beside you, big, with its name and what it earns.
	local Walkers = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "BrainrotWalkers")
	LocalPlayer:SetAttribute("BrainrotMut", "gold")
	LocalPlayer:SetAttribute("BrainrotStars", 2)
	LocalPlayer:SetAttribute("BrainrotRate", 2250)
	LocalPlayer:SetAttribute("Brainrot", "frogKing")
	advance(1)
	local walker = Walkers.of(LocalPlayer)
	check("...in the round (Build 82): a figure of parts with its face, its crown and its cape, nothing in anyone's way", (function()
		local fig = Walkers.figure(LocalPlayer)
		if not fig or not fig.PrimaryPart or fig.Parent == nil then
			return false
		end
		local eyes, crown, cape, solid = 0, false, false, false
		for _, d in fig:GetDescendants() do
			if d:IsA("BasePart") then
				eyes += if d.Name == "Eye" then 1 else 0
				crown = crown or d.Name == "CrownBand"
				cape = cape or d.Name == "Cape"
				solid = solid or d.CanCollide or d.CanQuery or d.CanTouch
			end
		end
		return eyes == 2 and crown and cape and not solid and fig:GetAttribute("Brainrot") == "frogKing"
	end)())
	check("your brainrot walks beside you", walker ~= nil and walker.Parent ~= nil and myRoot ~= nil and (walker.CFrame.Position - myRoot.CFrame.Position).Magnitude < 12, walker and myRoot and (walker.CFrame.Position - myRoot.CFrame.Position).Magnitude)
	check("...as tall as its rarity, with its name, stars, mutation and Gilt an hour over its head", walker ~= nil and (function()
		local body = walker:FindFirstChild("Body")
		local line = walker:FindFirstChild("Line", true)
		return body ~= nil and body.Size.X.Scale >= 6.5 and line ~= nil and string.find(line.Text, "GOLD", 1, true) ~= nil and string.find(line.Text, "2.2K Gilt/hr", 1, true) ~= nil
	end)())
	-- Its character: the Frog King (a crown on its shoulder) bows, with a sparkle, now and then.
	local tricks = {}
	for _ = 1, 30 do
		advance(0.5)
		local kind, bubble = Walkers.mood(LocalPlayer)
		if kind then
			tricks[kind .. ":" .. tostring(bubble)] = true
		end
	end
	check("while you stand still, it does its own trick, with a bubble", tricks["bow:✨"] == true, next(tricks))
	check("a Legendary wears a gold halo", walker ~= nil and walker:FindFirstChild("Halo", true) ~= nil)
	LocalPlayer:SetAttribute("Gilt", (tonumber(LocalPlayer:GetAttribute("Gilt")) or 0) + 250)
	signalOf(LocalPlayer, "attr:Gilt"):Fire()
	advance(0.2)
	check("it jumps for joy when you earn Gilt", (function()
		local kind, bubble = Walkers.mood(LocalPlayer)
		return kind == "joy" and bubble == "💰"
	end)())
	advance(2)
	LocalPlayer:SetAttribute("Brainrot", "moonCheese")
	signalOf(LocalPlayer, "attr:Brainrot"):Fire()
	advance(1)
	check("a Mythic wears a crown", Walkers.of(LocalPlayer) ~= nil and Walkers.of(LocalPlayer):FindFirstChild("Crown", true) ~= nil)
	check("...and the new one is built in the round too (the old figure gone)", Walkers.figure(LocalPlayer) ~= nil and Walkers.figure(LocalPlayer):GetAttribute("Brainrot") == "moonCheese")
	snapshot("brainrot-walker")
	-- (Build 105) The rest of the squad walks behind you: every place you have (five more with the
	-- Brainrot Penthouse), each in the round, in formation, and none of them in anyone's way.
	LocalPlayer:SetAttribute("BrainrotSquad", "frogKing:gold:2;croissantino::1;baguettone:diamond:3")
	signalOf(LocalPlayer, "attr:BrainrotSquad"):Fire()
	advance(1)
	local behind = Walkers.followersOf(LocalPlayer)
	check("Build 105: the rest of your squad walks behind you (each one in it)", #behind >= 2 and #behind <= 3, #behind)
	check("...each close behind you, in its own place (never on top of each other)", (function()
		if not myRoot or #behind < 2 then
			return false
		end
		for i, a in behind do
			if (a.CFrame.Position - myRoot.CFrame.Position).Magnitude > 22 then
				return false
			end
			for j = i + 1, #behind do
				if (a.CFrame.Position - behind[j].CFrame.Position).Magnitude < 1.5 then
					return false
				end
			end
		end
		return true
	end)())
	check("...and behind you, not in front", (function()
		if not myRoot then
			return false
		end
		for _, a in behind do
			local rel = myRoot.CFrame:PointToObjectSpace(a.CFrame.Position)
			if rel.Z < 0.5 then
				return false
			end
		end
		return true
	end)())
	local spot1, spot5 = Walkers.spot(1, 4), Walkers.spot(5, 4)
	check("...the six places of a full squad (with the Penthouse) are all different", (function()
		local seen = {}
		for k = 0, 5 do
			local v = Walkers.spot(k, 4)
			local key = string.format("%.1f,%.1f", v.X, v.Z)
			if seen[key] then
				return false
			end
			seen[key] = true
		end
		return spot5.Z > spot1.Z
	end)())
	-- (Build 105) Back from an attraction while their character wasn't on this screen yet: the
	-- squad was put away, and the change that should bring it back came before the character did.
	-- Within a second or so the house sees it missing, and draws it again.
	LocalPlayer:SetAttribute("Attraction", "luxe")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	advance(0.3)
	check("Build 105: put away inside an attraction (the squad too)", Walkers.of(LocalPlayer) == nil and #Walkers.followersOf(LocalPlayer) == 0)
	LocalPlayer:SetAttribute("Attraction", nil)
	advance(1.5)
	check("...back out, even with the change missed, the brainrot and its squad are drawn again", Walkers.of(LocalPlayer) ~= nil and #Walkers.followersOf(LocalPlayer) >= 2, #Walkers.followersOf(LocalPlayer))
	LocalPlayer:SetAttribute("BrainrotSquad", nil)
	signalOf(LocalPlayer, "attr:BrainrotSquad"):Fire()
	advance(0.5)
	check("...and they go when the squad's places are empty", #Walkers.followersOf(LocalPlayer) == 0)
	-- (Build 94) Inside Steal a Luxe it steps aside, unless called back in; a key says which.
	LocalPlayer:SetAttribute("Attraction", "luxe")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	advance(0.3)
	check("in Steal a Luxe the brainrot steps aside, so everyone sees the way", Walkers.of(LocalPlayer) == nil)
	check("...and a key calls it back in", textOnScreen("Call my brainrot in") ~= nil)
	LocalPlayer:SetAttribute("CompanionsIn", "luxe")
	signalOf(LocalPlayer, "attr:CompanionsIn"):Fire()
	advance(0.3)
	check("called back in: beside you again, and the key sends it away", Walkers.of(LocalPlayer) ~= nil and textOnScreen("Send my brainrot away") ~= nil)
	LocalPlayer:SetAttribute("CompanionsIn", nil)
	LocalPlayer:SetAttribute("Attraction", nil)
	signalOf(LocalPlayer, "attr:CompanionsIn"):Fire()
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	advance(0.3)
	check("out of the attraction: beside you again by itself, and the key gone", Walkers.of(LocalPlayer) ~= nil and textOnScreen("Call my brainrot in") == nil and textOnScreen("Send my brainrot away") == nil)
	LocalPlayer:SetAttribute("Brainrot", nil)
	advance(0.3)
	check("...and goes back to the squad when it stops walking", Walkers.of(LocalPlayer) == nil and Walkers.figure(LocalPlayer) == nil)
end
-- The Badge Book.
invokeResults.BadgeAsk = { ok = true, earned = { firstRound = 1790000000, metOwner = 1790000100 }, stats = { rounds = 7, level = 12 }, count = 2, total = 151, icons = { metOwner = "rbxassetid://777123" } }
local BadgeBookPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "BadgeBookPanel")
BadgeBookPanel.open()
advance(1)
check("the Badge Book: what's earned, and how far along the rest are", textOnScreen("The Badge Book") ~= nil and textOnScreen("2 of 151 badges earned") ~= nil and textOnScreen("Met the Owner") ~= nil and textOnScreen("7 / 10") ~= nil)
check("Build 94: a badge made on Roblox shows its own picture", find(playerGui, function(d)
	return d.Name == "BadgeIcon" and d.Parent ~= nil and d.Parent.Name == "Badge_metOwner" and d.Image == "rbxassetid://777123"
end) ~= nil)
snapshot("badge-book")
;(function()
	-- (Build 124) The book filled in at a glance; the nearest few marked; the rest locked, each
	-- saying how; in the house's own tabs and type.
	local panelB = find(playerGui, function(d)
		return d.Name == "BadgeBook" and d:IsA("Frame")
	end)
	local meter = panelB and panelB:FindFirstChild("Completion", true)
	local share = meter and meter:FindFirstChild("Share")
	check("Build 124: a gold meter says how much of the book is filled in", share ~= nil and share.Text == "1%" and math.abs(meter.Track.Fill.Size.X.Scale - 2 / 151) < 1e-6, share and share.Text)
	local almost, locks, hows, offBrand = 0, 0, 0, 0
	local BrandB = module("ReplicatedStorage", "Shared", "Brand")
	local houseFaces = {}
	for _, f in BrandB.Fonts do
		houseFaces[f.Family] = true
	end
	local shelfB = panelB and panelB:FindFirstChild("Badges", true)
	for _, d in (shelfB and shelfB:GetDescendants() or {}) do
		if d.Name == "AlmostThere" then
			almost += 1
		elseif d.Name == "Locked" then
			locks += 1
		elseif d.Name == "How" and d:IsA("TextLabel") and string.sub(d.Text, 1, 5) == "How: " then
			hows += 1
		end
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Name ~= "Glyph" and not houseFaces[d.FontFace.Family] then
			offBrand += 1
		end
	end
	check("...the three nearest to being earned wear Almost there", almost == 3, almost)
	check("...every badge not yet earned wears a padlock and says how to earn it", locks > 0 and locks == hows, locks, hows)
	local earnedCard = panelB and panelB:FindFirstChild("Badge_metOwner", true)
	check("...an earned one wears no padlock, and says its tier", earnedCard ~= nil and earnedCard:FindFirstChild("Locked", true) == nil and earnedCard:FindFirstChild("Tier") ~= nil and earnedCard.Tier.Text ~= "")
	check("...its badges set in the house's own type throughout", offBrand == 0, offBrand)
	check("...and the house's own tabs, each group named once (the Ballroom's party games their own)", panelB ~= nil and panelB:FindFirstChild("Groups", true) ~= nil and textOnScreen("Ballroom party games") ~= nil)
	local summaryB = panelB and panelB:FindFirstChild("Summary", true)
	check("...the summary counts the ones almost there", summaryB ~= nil and string.find(summaryB.Text, "3 almost there", 1, true) ~= nil, summaryB and summaryB.Text)
	check("Build 125: ...its list fills the panel down to Close (never a short list over empty glass)", shelfB ~= nil and (shelfB.Size.Y.Scale == 1 or shelfB.Size.Y.Offset >= 240), shelfB and tostring(shelfB.Size))
end)()
check("its groups", press("HOLIDAYS") and (function()
	advance(0.3)
	return textOnScreen("All Hallows' Hunter") ~= nil
end)())
Root2.close()
advance(0.5)
;(function()
	-- (Build 125) Stepping into a room: its name and what's there, once a visit, never when busy.
	local RoomTitle = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "RoomTitle")
	local busyWas = RoomTitle.isBusy
	RoomTitle.reset()
	RoomTitle.isBusy = function()
		return false
	end
	Root2.close()
	advance(0.5)
	check("Build 125: stepping into the Grand Ballroom, its title and what's there", RoomTitle.show("ballroom") == true and textOnScreen("THE GRAND BALLROOM") ~= nil and textOnScreen("Trivia, the Runway, the Daily Arena and the dance floor.") ~= nil)
	advance(0.8)
	snapshot("room-title")
	check("...once a visit: walking back in shows nothing", RoomTitle.show("ballroom") == false)
	advance(5)
	check("...and it fades away by itself", not RoomTitle.showing() and textOnScreen("THE GRAND BALLROOM") == nil)
	check("...nothing for the street, or a place with no name", RoomTitle.show("street") == false and RoomTitle.show("none") == false)
	RoomTitle.isBusy = function()
		return true
	end
	check("...nor while something else has the guest's attention (a game, a table, the tour)", RoomTitle.show("library") == false and textOnScreen("THE LIBRARY") == nil)
	RoomTitle.isBusy = function()
		return false
	end
	local busyPanel = Instance.new("Frame")
	Root2.open("TestBusy", busyPanel)
	check("...nor over an open panel", RoomTitle.show("terrace") == false)
	Root2.close("TestBusy")
	advance(0.5)
	check("...and a room not shown while busy still gets its title next time", RoomTitle.show("library") == true)
	advance(5)
	RoomTitle.isBusy = busyWas
end)()
-- Build 70: Welcome back. A returning guest's one card: tonight's present (Open), what their
-- brainrots earned while they were away (Collect, there and then), and what's new in the house.
;(function()
	local WelcomeBack = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "WelcomeBack")
	local Voice = module("ReplicatedStorage", "Shared", "Voice")
	local opened = 0
	WelcomeBack.openCalendar = function()
		opened += 1
	end
	local asked = nil
	local curioWas = invokeResults.CurioAsk
	invokeResults.CurioAsk = function(req)
		asked = req
		return { ok = true, gilt = 1240 }
	end
	check("Welcome back: nothing waiting and nothing new, no card", WelcomeBack.open("Ada", 12, false, false, 0) == false and not WelcomeBack.isOpen())
	check("Welcome back: one card", WelcomeBack.open("Ada", 12, true, true, 1240) == true and WelcomeBack.isOpen())
	advance(0.6)
	local tall = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").viewport().Y >= 600
	check("...good to see you, and the guest's night at the house (a short screen keeps to the essentials)", textOnScreen("Good to see you, Ada") ~= nil and (textOnScreen("Your 12th night at the house.") ~= nil) == tall)
	check("...tonight's present, with its key", textOnScreen(Voice.WelcomeBack.present.title) ~= nil and textOnScreen(Voice.WelcomeBack.present.key) ~= nil)
	check("...what the brainrots earned while away, with Collect", textOnScreen("Your brainrots earned 1,240 Gilt") ~= nil and textOnScreen("Collect") ~= nil)
	check("...and what's new in the house", textOnScreen(Voice.WelcomeBack.news) ~= nil and textOnScreen(Voice.WhatsNew.lines[1]) ~= nil)
	snapshot("welcome-back")
	press("Collect")
	advance(0.3)
	check("Collect: the house pays the jar there and then", asked ~= nil and asked.op == "collect" and textOnScreen("Collected") ~= nil)
	press(Voice.WelcomeBack.present.key)
	advance(0.4)
	check("Open: the card steps aside for the Evening Calendar", opened == 1 and not WelcomeBack.isOpen())
	check("old news never shows as new", WelcomeBack.open("Ada", 3, true, false, 0) == (Voice.WhatsNew.build == module("ReplicatedStorage", "Shared", "Build").number))
	WelcomeBack.open("Ada", 3, false, true, 0)
	press(Voice.WelcomeBack.go)
	advance(0.4)
	check("Let's go puts it away", not WelcomeBack.isOpen())
	-- (Build 124) The reveal after time away: the 12-hour window as a meter, how much of it counted,
	-- and the Gilt flying into the purse on Collect.
	WelcomeBack.noteAway(2400, 2400, 8 * 3600, 300)
	check("Build 124: back after eight hours away, the reveal", WelcomeBack.reveal() == true)
	advance(2)
	local meterW = find(playerGui, function(d)
		return d.Name == "AwayMeter"
	end)
	local fillW = meterW and meterW:FindFirstChild("Track") and meterW.Track:FindFirstChild("Fill")
	check("...the away window as a meter: 8 of its 12 hours used", fillW ~= nil and math.abs(fillW.Size.X.Scale - 8 / 12) < 0.02 and textOnScreen("8 of 12 hours counted") ~= nil and textOnScreen("0h") ~= nil and textOnScreen("12h") ~= nil, fillW and fillW.Size.X.Scale)
	snapshot("away-reveal")
	check("...Collect", press("Collect 2,400 Gilt"))
	advance(0.4)
	local coinsW = 0
	local toastsW = playerGui:FindFirstChild("MaisonToasts")
	for _, d in (toastsW and toastsW:GetDescendants() or {}) do
		if d.Name == "Coin" then
			coinsW += 1
		end
	end
	check("...the Gilt flies into the purse, coin by coin, and the reveal steps aside", coinsW >= 5 and not WelcomeBack.revealing(), coinsW)
	advance(2)
	invokeResults.CurioAsk = curioWas
	-- A new guest's welcome bonus has no capsule on the screen (Start Here says it).
	LocalPlayer:SetAttribute("WelcomeBonusLeft", 1795)
	signalOf(LocalPlayer, "attr:WelcomeBonusLeft"):Fire()
	advance(1.2)
	check("the newcomer's welcome bonus puts no capsule on the screen", textOnScreen("WELCOME BONUS") == nil)
	LocalPlayer:SetAttribute("WelcomeBonusLeft", nil)
	signalOf(LocalPlayer, "attr:WelcomeBonusLeft"):Fire()
end)()
-- The Evening Calendar: seven evenings, those opened ticked off, tonight's waiting; opening it
-- (the server says what it was); and on arrival it's offered by itself only when nothing else is up.
;(function()
	local CalendarPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "CalendarPanel")
	local state = { ok = true, op = "calendar", step = 2, weeks = 0, total = 2, ready = true, nextIn = 5 * 3600 }
	invokeResults.CalendarAsk = function(req)
		if type(req) == "table" and req.op == "open" then
			state = { ok = true, op = "calendar", step = 3, weeks = 0, total = 3, ready = false, nextIn = 5 * 3600 + 60, opened = 3, gilt = 22000, xp = 0 }
		end
		return state
	end
	local function evening(i)
		return find(playerGui, function(d)
			return d.Name == "Evening" .. i and d:GetAttribute("State") ~= nil
		end)
	end
	CalendarPanel.open()
	advance(1)
	local states = {}
	for i = 1, 7 do
		local e = evening(i)
		states[i] = e and e:GetAttribute("State") or "none"
	end
	check("the Evening Calendar: seven evenings, two opened, tonight's waiting", textOnScreen("The Evening Calendar") ~= nil and textOnScreen("Tonight's present is waiting") ~= nil and table.concat(states, " ") == "opened opened today later later later later", table.concat(states, " "))
	check("...every present shown as it is (the third: 22K Gilt, a hundred times over since Build 120)", textOnScreen("22K") ~= nil and textOnScreen("Miss a day and nothing is lost") ~= nil)
	snapshot("calendar")
	check("opening tonight's", press("Open tonight's present"))
	advance(1)
	check("...the third evening ticked off, and when the next one comes", textOnScreen("Tonight's present is open") ~= nil and textOnScreen("ready in 5h 01m") ~= nil and evening(3) ~= nil and evening(3):GetAttribute("State") == "opened")
	check("...and what it was, said plainly", textOnScreen("Evening 3: 22,000 Gilt.") ~= nil)
	snapshot("calendar-opened")
	Root2.close()
	advance(0.5)
	-- On arrival: offered by itself when tonight's is waiting and nothing else is up...
	state = { ok = true, op = "calendar", step = 3, weeks = 0, total = 3, ready = true, nextIn = 3600 }
	CalendarPanel.offer()
	advance(0.5)
	check("on arrival, tonight's present is offered by itself", textOnScreen("Tonight's present is waiting") ~= nil)
	Root2.close()
	advance(0.5)
	-- ...but not over anything else, and not when it's been opened.
	state = { ok = true, op = "calendar", step = 4, weeks = 0, total = 4, ready = false, nextIn = 3600 }
	CalendarPanel.offer()
	advance(0.5)
	check("...and not when tonight's is already open", find(playerGui, function(d)
		return d.Name == "Calendar" and d:IsA("Frame")
	end) == nil)
	-- (Build 94) Busy as they arrive (a panel up): it waits, and comes once the screen is clear.
	advance(1)
	state = { ok = true, op = "calendar", step = 4, weeks = 0, total = 4, ready = true, nextIn = 3600 }
	local busyPanel = Instance.new("Frame")
	Root2.open("TestBusy", busyPanel)
	CalendarPanel.offer()
	advance(2)
	check("busy on arrival: tonight's present waits, never over another panel", textOnScreen("Tonight's present is waiting") == nil)
	Root2.close("TestBusy")
	advance(1.2)
	check("...and comes once the screen is clear", textOnScreen("Tonight's present is waiting") ~= nil)
	Root2.close()
	advance(0.5)
	-- (Build 138) A guest who earns two million an hour: each present is hours of that.
	state = { ok = true, op = "calendar", step = 2, weeks = 0, total = 2, ready = true, nextIn = 3600, hourly = 2000000 }
	CalendarPanel.open()
	advance(1)
	check("Build 138: for a guest earning 2M an hour, tonight's present is 1.5M (three quarters of an hour) and the seventh 6,000,000 (three hours)", textOnScreen("1.5M") ~= nil and textOnScreen("The seventh evening: 6,000,000 Gilt") ~= nil)
	Root2.close()
	advance(0.5)
	invokeResults.CalendarAsk = nil
end)()
-- Holidays and auras on this screen.
workspace:SetAttribute("Event_valentine", workspace:GetServerTimeNow() + 600)
signalOf(workspace, "attr:Event_valentine"):Fire()
advance(1.5)
check("Valentine's Day turns the light rosy", game:GetService("Lighting"):FindFirstChild("HolidayTint") ~= nil)
workspace:SetAttribute("Event_valentine", nil)
signalOf(workspace, "attr:Event_valentine"):Fire()
advance(1.5)
check("and back when it's over", game:GetService("Lighting"):FindFirstChild("HolidayTint") == nil)
-- Every holiday dresses the house on this screen: its title in its own colours with what to do,
-- its pieces on the street front, in the Foyer and in the sky, its light, its music and its hunt
-- glowing; and when it's over, all of it goes.
;(function()
	local HolidayFX = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "HolidayFX")
	local AbuseMusic = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "AbuseMusic")
	local HouseEvents = module("ReplicatedStorage", "Shared", "HouseEvents")
	local lighting = game:GetService("Lighting")
	local pieces = {
		halloween = { "Pumpkin", "Eye", "Moon", "Bat", "Candle", "Wrap" },
		thanksgiving = { "Leaves", "HayBale", "Corn", "Lantern", "Moon", "Wrap" },
		christmas = { "Boughs", "Bauble", "TreeStar", "Present", "Cane", "SnowCover", "Aurora", "Sleigh", "Wrap" },
		newYear = { "Balloon", "GlitterBall", "Mirror", "Searchlight", "Wrap" },
		valentine = { "HeartPost", "Lantern", "Floater", "Wrap" },
		stPatrick = { "Leaf", "Pennant", "Floater", "Wrap" },
		easter = { "Egg", "Leaves", "Tulip", "Butterfly", "Pennant", "Wrap" },
	}
	local problems = {}
	local errorsBefore = #errors
	for _, id in HouseEvents.Holidays do
		local e = HouseEvents.byId[id]
		-- (One of its hunt's pickups, as the server hides them.)
		local pickup = nil
		if id ~= "newYear" then
			pickup = Instance.new("Part")
			pickup.Name = "HuntPickup"
			pickup.CFrame = root.CFrame * CFrame.new(8, 0, 0)
			pickup:SetAttribute("Hunt", id)
			Instance.new("BillboardGui").Parent = pickup
			pickup.Parent = workspace
			CollectionService:AddTag(pickup, "HuntPickup")
		end
		workspace:SetAttribute("Event_" .. id, workspace:GetServerTimeNow() + 600)
		signalOf(workspace, "attr:Event_" .. id):Fire()
		advance(1.6)
		local folder = HolidayFX.setOf(id)
		if not folder or folder.Parent == nil then
			table.insert(problems, id .. ": the house isn't dressed")
		end
		for _, name in pieces[id] do
			if not (folder and folder:FindFirstChild(name, true)) then
				table.insert(problems, id .. ": no " .. name)
			end
		end
		if id ~= "newYear" then
			-- (Its own title card, in the holiday's colours: not just its name in the strip.)
			local card = find(playerGui, function(d)
				return d.Name == "Caption" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "HolidayFX"
			end)
			local words = card and card:FindFirstChild("Words")
			if not (words and words.Text == string.upper(e.name) and card:FindFirstChild("Line") and card.Line.Text == e.line) then
				table.insert(problems, id .. ": no title card")
			end
		end
		if lighting:FindFirstChild("HolidayTint") == nil then
			table.insert(problems, id .. ": no tint")
		end
		if AbuseMusic.choose() ~= "holiday:" .. id then
			table.insert(problems, id .. ": not its own music (" .. tostring(AbuseMusic.choose()) .. ")")
		end
		if pickup and not (pickup:FindFirstChild("HolidaySparkle") and pickup:FindFirstChild("HolidayGlow", true)) then
			table.insert(problems, id .. ": its pickups don't glow")
		end
		-- (Each pickup drawn as the real thing: a pumpkin, a turkey, a present, a love letter, a
		-- four-leaf clover, a painted egg; its emoji put away.)
		local real = ({ halloween = "Pumpkin", thanksgiving = "Turkey", christmas = "Gift", valentine = "LoveLetter", stPatrick = "Clover", easter = "Egg" })[id]
		if pickup and real then
			local prop = workspace.MaisonLocal:FindFirstChild(real)
			if not (prop and prop:IsA("Model")) then
				table.insert(problems, id .. ": its pickup isn't a " .. real)
			elseif pickup:FindFirstChildOfClass("BillboardGui").Enabled ~= false then
				table.insert(problems, id .. ": its emoji still shows")
			end
		end
		-- (The strip counts what's left to find once the title card has gone: one hidden here, and
		-- no golden prize out.)
		advance(6)
		local Voice = module("ReplicatedStorage", "Shared", "Voice")
		local words = Voice.Hunts[id]
		if pickup and words and not textOnScreen(string.format(Voice.Hunts.left, 1, words.one) .. "  ·  " .. string.format(Voice.Hunts.found, words.prize)) then
			table.insert(problems, id .. ": the strip doesn't count what's left")
		end
		if id == "stPatrick" and not (workspace.MaisonLocal:FindFirstChild("Rainbow") and workspace.MaisonLocal.Rainbow:FindFirstChild("Band", true)) then
			table.insert(problems, id .. ": no rainbow")
		end
		advance(2)
		snapshot("holiday-" .. id)
		workspace:SetAttribute("Event_" .. id, nil)
		signalOf(workspace, "attr:Event_" .. id):Fire()
		advance(1.5)
		if HolidayFX.running(id) or workspace.MaisonLocal:FindFirstChild("HolidaySet_" .. id) or lighting:FindFirstChild("HolidayTint") then
			table.insert(problems, id .. ": still there after")
		end
		if id == "stPatrick" and workspace.MaisonLocal:FindFirstChild("Rainbow") then
			table.insert(problems, id .. ": the rainbow stays")
		end
		if pickup then
			pickup:Destroy()
		end
	end
	check("every holiday dresses the house (the street, the Foyer, the sky), with its title, light, music and hunt, and puts it all away after", #problems == 0, problems[1])
	check("...without a fault", #errors == errorsBefore, errors[errorsBefore + 1])
	advance(1.5)
	check("...and the music is the house's own again", AbuseMusic.choose() == "")
end)()
-- As grand as each screen can take: on a screen that's struggling (this harness's 20 frames a
-- second) every show draws less, and the holidays leave their extras out; full again once it's
-- smooth.
;(function()
	local Quality = module("StarterPlayer", "StarterPlayerScripts", "Client", "Quality")
	local HolidayFX = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "HolidayFX")
	local full = Quality.level()
	Quality.pin(nil)
	advance(7)
	local struggling = Quality.level()
	check("Quality: frames dropping (20 a second here), every show draws less", Quality.measured() <= 0.5 and struggling < full * 0.6, string.format("%.2f of %.2f", struggling, full))
	workspace:SetAttribute("Event_christmas", workspace:GetServerTimeNow() + 600)
	signalOf(workspace, "attr:Event_christmas"):Fire()
	advance(1.6)
	local set = HolidayFX.setOf("christmas")
	local bulbs = 0
	for _, d in (set and set:GetDescendants() or {}) do
		if d.Name == "Bulb" then
			bulbs += 1
		end
	end
	check("...a lighter Christmas: the trees and the lights, not the garlands wound up the columns", set ~= nil and set:FindFirstChild("Boughs", true) ~= nil and set:FindFirstChild("Wrap", true) == nil and bulbs > 0, bulbs)
	workspace:SetAttribute("Event_christmas", nil)
	signalOf(workspace, "attr:Event_christmas"):Fire()
	advance(1.5)
	Quality.pin(1)
	check("...and full again on a smooth screen", Quality.level() >= full * 0.99)
end)()
LocalPlayer:SetAttribute("Aura", "aura_golddust")
advance(1)
check("an aura glows round whoever wears it", root:FindFirstChild("MaisonAura") ~= nil)
LocalPlayer:SetAttribute("Aura", nil)
advance(1)
check("and goes when it's taken off", root:FindFirstChild("MaisonAura") == nil)
check("no errors in Build 51's screens", #errors == 0, errors[1])

---------------------------------------------------------------------------------------------------
-- Build 53: effects switched on stay on (and come to the sorting tables), golden pieces, music
---------------------------------------------------------------------------------------------------
do
	local SoundService = game:GetService("SoundService")
	local function fxOn(id, on)
		workspace:SetAttribute("Fx_" .. id, if on then os.time() else nil)
		signalOf(workspace, "attr:Fx_" .. id):Fire()
	end
	local function busy(layer)
		return layer ~= nil and #layer:GetDescendants() > 4
	end
	local function scoreId()
		local s = SoundService:FindFirstChild("ScoreList")
		return if s then s.SoundId else nil
	end
	local function inList(id, list)
		for _, song in Config.data.Assets.AbuseMusic[list] do
			if song.id == id then
				return true
			end
		end
		return false
	end
	local walk = playerGui:FindFirstChild("MaisonScreenFX")
	check("the walking screen has a layer of its own for the effects", walk ~= nil)
	fxOn("meteor", true)
	advance(1.5)
	check("an effect switched on plays at once", textOnScreen("METEOR SHOWER") ~= nil)
	check("...and shows on the screen as well (indoors too)", busy(walk))
	check("...the card of what to do next steps aside for its big words", find(playerGui, function(d)
		return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud"
	end) == nil)
	snapshot("walk-meteor")
	advance(45)
	check("and it's still going long after: it stays on until it's switched off", busy(walk))
	check("its own music plays (a meteor shower: something epic)", inList(scoreId(), "epic"), scoreId())
	fxOn("meteor", false)
	advance(3)
	check("switched off: it stops, and the screen clears", not busy(walk))
	check("and the house's own music comes back", scoreId() == nil)
	-- Effects that move guests come in waves, with a rest between.
	fxOn("launch", true)
	advance(1)
	check("a rocket launch switched on: lift off", textOnScreen("LIFT OFF") ~= nil)
	fxOn("launch", false)
	advance(1)
	-- Admin Abuse's music, then Mega Abuse's.
	workspace:SetAttribute("AbuseUntil", workspace:GetServerTimeNow() + 900)
	workspace:SetAttribute("AbuseSince", os.time())
	signalOf(workspace, "attr:AbuseUntil"):Fire()
	advance(1)
	check("Admin Abuse: dance music over the house", inList(scoreId(), "abuse"), scoreId())
	workspace:SetAttribute("AbuseMega", true)
	signalOf(workspace, "attr:AbuseMega"):Fire()
	advance(3)
	check("Mega Abuse: harder music", inList(scoreId(), "mega"), scoreId())
	-- At a table in the middle of it.
	serverSays("Table", { op = "seated", table = salonTable:GetAttribute("TableId"), room = "salon", mode = "room" })
	advance(2)
	local list = pieceList(8, cases)
	list[3].golden = true
	list[6].golden = true
	serverSays("Table", { op = "deal", round = 1, room = "salon", mode = "room", cases = cases, pieces = list, score = 0, twist = "mega" })
	advance(2.5)
	check("at the table, a ribbon says what's on and what it brings", textOnScreen("MEGA ABUSE · ×3 GILT · GOLDEN PIECES") ~= nil)
	check("golden pieces wear their gold (only those)", Sort.card(3):FindFirstChild("Golden") ~= nil and Sort.card(6):FindFirstChild("Golden") ~= nil and Sort.card(1):FindFirstChild("Golden") == nil)
	check("Mega Abuse's glow shows round the table", busy(sortGui.Root.AbuseBack) or busy(sortGui.Root.AbuseFront))
	check("the walking screen's effects step aside at the table (the table has its own)", not busy(walk))
	snapshot("table-mega")
	serverSays("Table", { op = "filed", uid = 3, case = list[3].case, correct = true, points = 30, setBonus = 0, penalty = 0, score = 30, streak = 1, multiplier = 1, runLength = 1, remaining = 7, golden = 120 })
	advance(0.3)
	check("a golden piece in its right case: GOLDEN! and what it paid", textOnScreen("GOLDEN!") ~= nil and textOnScreen("+120 GILT") ~= nil)
	snapshot("table-golden")
	advance(2)
	-- Every effect has its own look on the table.
	workspace:SetAttribute("AbuseUntil", nil)
	workspace:SetAttribute("AbuseMega", nil)
	workspace:SetAttribute("AbuseSince", nil)
	signalOf(workspace, "attr:AbuseUntil"):Fire()
	advance(3)
	local looks = {}
	for _, id in { "meteor", "blackHole", "aurora", "galaxy", "ufo", "blizzard", "earthquake", "rainbow", "bubbles", "goldWave", "fireIce", "blackout", "tornado", "fireworks", "titan", "zeroG", "dance", "storm", "memeRain", "confetti", "shockwave", "spin", "launch" } do
		fxOn(id, true)
		advance(2.5)
		if not (busy(sortGui.Root.AbuseBack) or busy(sortGui.Root.AbuseFront)) then
			table.insert(looks, id)
		end
		snapshot("table-fx-" .. id)
		fxOn(id, false)
		advance(1)
	end
	check("every effect has its own look over the sorting table", #looks == 0, table.concat(looks, ", "))
	fxOn("galaxy", true)
	advance(1)
	check("an effect on, at the table: the ribbon says so", textOnScreen("GALAXY SKY · GOLDEN PIECES") ~= nil)
	fxOn("galaxy", false)
	advance(1)
	check("nothing on: no ribbon", textOnScreen("GOLDEN PIECES") == nil)
	serverSays("Table", { op = "left" })
	advance(3)
	check("no errors in Build 53's screens", #errors == 0, errors[1])
end

---------------------------------------------------------------------------------------------------
-- Build 54: Admin Abuse as a show: the opening, the drop, the owner's hologram, the realms, the
-- owner's gifts and the finale
---------------------------------------------------------------------------------------------------
;(function() -- (its own function: the file has used up its room for top-level names)
	local Lighting = game:GetService("Lighting")
	local HouseEvents = module("ReplicatedStorage", "Shared", "HouseEvents")
	local show = function()
		return playerGui:FindFirstChild("MaisonAbuseShow")
	end
	local function part(name)
		local s = show()
		return s and s:FindFirstChild(name)
	end
	local AbuseNights = module("ReplicatedStorage", "Shared", "AbuseNights")
	-- (A seed that gives this night this opening, and this title if asked.)
	local function seedFor(night, opening, title)
		for seed = 1, 20000 do
			local p = AbuseNights.plan(seed, false, 0, night)
			if p.opening == opening and (title == nil or p.title == title) then
				return seed
			end
		end
		error("no seed for " .. night .. " " .. opening)
	end
	local classicSeed = seedFor("classic", "transmission", "slam")
	local function abuse(on, mega, seed, night)
		if on then
			workspace:SetAttribute("AbuseSeed", seed or classicSeed)
			workspace:SetAttribute("AbuseNight", night or "classic")
			workspace:SetAttribute("AbuseUntil", workspace:GetServerTimeNow() + 900)
			workspace:SetAttribute("AbuseSince", os.time())
			workspace:SetAttribute("AbuseMega", if mega then true else nil)
		else
			workspace:SetAttribute("AbuseUntil", nil)
			workspace:SetAttribute("AbuseSince", nil)
			workspace:SetAttribute("AbuseMega", nil)
			workspace:SetAttribute("AbuseRealm", nil)
			workspace:SetAttribute("AbuseSeed", nil)
			workspace:SetAttribute("AbuseNight", nil)
		end
		signalOf(workspace, "attr:AbuseUntil"):Fire()
	end
	local function realm(id)
		workspace:SetAttribute("AbuseRealm", id)
		workspace:SetAttribute("AbuseRealmAt", os.time())
		signalOf(workspace, "attr:AbuseRealm"):Fire()
	end
	LocalPlayer:SetAttribute("Gilt", 1000)
	advance(1)
	-- The opening.
	serverSays("Salute", { op = "abuseShow", stage = "intro", mega = false, by = "Tyler", seed = classicSeed, night = "classic" })
	abuse(true, false)
	realm("gilded")
	advance(1.2)
	check("the opening: the screen goes cinematic, bars top and bottom", part("Opening") ~= nil and part("Opening"):FindFirstChild("BarTop") ~= nil)
	check("...a transmission from Tyler: their name, and what they're doing", textOnScreen("TYLER") ~= nil and textOnScreen("IS ABUSING THEIR POWERS") ~= nil and textOnScreen("INCOMING TRANSMISSION") ~= nil and textOnScreen("XXXXXXX") == nil)
	check("...Tyler's crest (the night's host) in the ring, never a picture of their avatar", find(part("Opening"), function(d)
		return d.Name == "Crest"
	end) ~= nil and find(playerGui, function(d)
		return d:IsA("ViewportFrame")
	end) == nil)
	check("...and nothing slammed onto the screen yet (that's the drop)", part("Opening"):FindFirstChild("Title") == nil)
	snapshot("abuse-opening")
	advance(Config.data.Admin.show.dropAt - 1.2 + 0.6)
	local title = part("Opening") and part("Opening"):FindFirstChild("Title")
	check("the drop: ADMIN ABUSE resolves onto the screen", title ~= nil and title.Text == "ADMIN ABUSE")
	check("...and tonight's night by name over it", textOnScreen("TONIGHT:  THE CLASSIC") ~= nil)
	check("...the transmission gone", textOnScreen("INCOMING TRANSMISSION") == nil)
	advance(0.8)
	check("...and what it brings, typed out under it", textOnScreen("GIFTS FROM TYLER") ~= nil)
	snapshot("abuse-drop")
	advance(Config.data.Admin.show.seconds)
	check("after the opening the screen is the house's again", part("Opening") == nil)
	check("and Tyler says what tonight is", textOnScreen("Tonight: THE CLASSIC!") ~= nil)
	check("the gilded night's colours are over the house", Lighting:FindFirstChild("AbuseRealm") ~= nil)
	advance(6)
	-- A surprise cast by the owner: the hologram.
	serverSays("Salute", { op = "abuseFX", id = "meteor", by = "Tyler", seconds = 18, v = 2, line = "Heads up! ☄️" })
	advance(1.2)
	local cardLine = find(playerGui, function(d)
		return d:IsA("TextLabel") and d.Name == "Line" and d.Parent ~= nil and d.Parent.Name == "Cameo"
	end)
	check("a surprise: Tyler's card says it, in tonight's looks, with their line", cardLine ~= nil and string.find(cardLine.Text, "ICE COMETS!", 1, true) ~= nil and string.find(cardLine.Text, "Heads up!", 1, true) ~= nil and textOnScreen("THE OWNER") ~= nil, cardLine and cardLine.Text)
	check("...and the effect wears those looks (ice comets, not plain meteors)", textOnScreen("ICE COMETS!") ~= nil)
	snapshot("owner-cameo")
	advance(5)
	-- The owner's gift.
	invokeResults.AbuseGiftAsk = { ok = true, gilt = 120, crown = true, count = 3 }
	serverSays("Salute", { op = "abuseGift", id = 7, gilt = 40, crown = true, number = 3, seconds = 25 })
	advance(1)
	check("a gift from Tyler: a card to open, saying what's in it", part("Gift") ~= nil and textOnScreen("A GIFT FROM TYLER") ~= nil and textOnScreen("+40 GILT") ~= nil and textOnScreen("THE ADMIN'S CROWN") ~= nil)
	snapshot("abuse-gift")
	local before = #sent
	check("the gift opens with a press", press("OPEN IT!"))
	advance(0.3)
	local asked = sent[#sent]
	check("...which asks the server (the gift's id, nothing else)", #sent > before and asked.remote == "AbuseGiftAsk" and asked.message[1].op == "open" and asked.message[1].id == 7)
	check("...and shows what it paid", textOnScreen("+120 GILT") ~= nil and textOnScreen("THE CROWN") ~= nil)
	snapshot("abuse-gift-open")
	advance(3)
	check("then the card goes", part("Gift") == nil)
	invokeResults.AbuseGiftAsk = { ok = false, why = "That gift has gone." }
	serverSays("Salute", { op = "abuseGift", id = 8, gilt = 40, crown = false, number = 4, seconds = 25 })
	advance(1)
	press("OPEN IT!")
	advance(0.3)
	check("a gift that's gone says so (nothing paid on this screen)", textOnScreen("That gift has gone.") ~= nil)
	advance(3)
	serverSays("Salute", { op = "abuseGift", id = 9, gilt = 40, crown = false, number = 5, seconds = 6 })
	advance(8)
	check("a gift left unopened goes when its time is up", part("Gift") == nil)
	-- Mega Abuse: the realms.
	abuse(false)
	advance(12)
	serverSays("Salute", { op = "abuseShow", stage = "intro", mega = true, by = "Tyler", seed = classicSeed, night = "classic" })
	abuse(true, true)
	realm("cosmos")
	advance(1.2)
	check("Mega Abuse's opening: the owner has broken the multiverse", textOnScreen("HAS BROKEN THE MULTIVERSE") ~= nil)
	advance(Config.data.Admin.show.dropAt)
	title = part("Opening") and part("Opening"):FindFirstChild("Title")
	check("...MEGA ABUSE at the drop", title ~= nil and title.Text == "MEGA ABUSE")
	advance(Config.data.Admin.show.seconds - Config.data.Admin.show.dropAt + 1.2)
	check("after the opening, the first realm is named", textOnScreen("THE COSMOS") ~= nil)
	check("...and the house is in its colours", Lighting:FindFirstChild("AbuseRealm") ~= nil)
	advance(5)
	realm("candy")
	advance(0.9)
	check("a new realm: the shift, and its name", textOnScreen("SUGAR RUSH") ~= nil and textOnScreen("ENTERING") ~= nil)
	advance(1)
	snapshot("realm-shift")
	advance(5)
	for _, id in { "midas", "neon", "abyss", "frost", "inferno", "heaven", "matrix", "sakura", "synthwave", "jungle", "thunder", "desert" } do
		realm(id)
		advance(1)
		check("the realm " .. id .. " is drawn", Lighting:FindFirstChild("AbuseRealm") ~= nil and textOnScreen(HouseEvents.realmById[id].name) ~= nil)
		advance(4)
	end
	-- The finale, with this guest's haul.
	LocalPlayer:SetAttribute("Gilt", 3450)
	abuse(false)
	advance(1.5)
	check("the finale: it's over, thank you, and the guest's haul", (textOnScreen("ADMIN ABUSE IS OVER") ~= nil or textOnScreen("THAT'S A WRAP") ~= nil) and textOnScreen("YOUR HAUL") ~= nil)
	advance(3)
	check("...the Gilt they won, the gifts they opened, the realms they saw", textOnScreen("GILT") ~= nil and textOnScreen("REALMS VISITED") ~= nil)
	snapshot("abuse-finale")
	check("the owner waves goodbye", textOnScreen("Thank you for coming") ~= nil or textOnScreen("See you at the next Admin Abuse") ~= nil)
	check("the realm's colours are gone", Lighting:FindFirstChild("AbuseRealm") == nil)
	advance(12)
	-- Arriving while it's on (no opening heard): a welcome.
	abuse(true, false)
	advance(2.5)
	check("arriving during Admin Abuse: a welcome, saying what's on", textOnScreen("YOU ARRIVED DURING ADMIN ABUSE") ~= nil and textOnScreen("ADMIN ABUSE IS LIVE") ~= nil)
	snapshot("abuse-arrived")
	abuse(false)
	advance(12)
	-- With the owner's avatar (a stand-in rig here): the hologram's portrait, the giant over the
	-- house, and the owner's army.
	local OwnerCameo = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "OwnerCameo")
	local AbuseFX = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "AbuseFX")
	local rig = Instance.new("Model")
	rig.Name = "MaisonOwnerAvatar"
	local hum = Instance.new("Humanoid")
	hum.Parent = rig
	for _, name in { "HumanoidRootPart", "Head", "UpperTorso" } do
		local bit = Instance.new("Part")
		bit.Name = name
		bit.Size = roblox.Vector3.new(2, 2, 1)
		bit.Parent = rig
	end
	rig.PrimaryPart = rig.HumanoidRootPart
	local realTemplate = OwnerCameo.template
	OwnerCameo.template = function()
		return rig
	end
	OwnerCameo.say("☄️ METEOR SHOWER!", "point", 4)
	advance(1)
	check("the card's crest says TYLER, the night's host (Config.Admin.hostName)", find(playerGui, function(d)
		local n = d.Name == "Crest" and d:FindFirstChild("Name"); return n ~= nil and n ~= false and (n :: any).Text == "TYLER"
	end) ~= nil)
	check("the card shows Tyler's crest (the night's host), never a picture of their avatar (even with the avatar there)", find(playerGui, function(d)
		return d:IsA("ViewportFrame")
	end) == nil and find(playerGui, function(d)
		return d.Name == "Crest"
	end) ~= nil)
	advance(5)
	abuse(true, true, classicSeed, "classic")
	advance(2.5)
	check("on a night not made for it, no giant (the host's avatar is kept for a few nights)", workspace.MaisonLocal:FindFirstChild("OwnerColossus") == nil)
	abuse(false)
	advance(12)
	abuse(true, true, 77, "kingOfTheHouse")
	advance(2.5)
	local giant = workspace.MaisonLocal:FindFirstChild("OwnerColossus")
	check("on KING OF THE HOUSE, Tyler, the night's host, stands giant over the house, with ADMIN ABUSE in the sky over them", giant ~= nil and giant:FindFirstChild("Marquee", true) ~= nil)
	check("...and their name over it is Tyler", textOnScreen("👑 Tyler 👑") ~= nil or find(workspace.MaisonLocal, function(d)
		return d:IsA("TextLabel") and d.Text == "👑 Tyler 👑"
	end) ~= nil)
	AbuseFX.play("ownerArmy", 6)
	advance(2.5)
	local copies = 0
	for _, d in workspace.MaisonLocal:GetDescendants() do
		if d.Name == "OwnerCopy" then
			copies += 1
		end
	end
	check("the owner's army: a ring of the owner round the guest", copies == 12, copies)
	advance(6)
	copies = 0
	for _, d in workspace.MaisonLocal:GetDescendants() do
		if d.Name == "OwnerCopy" then
			copies += 1
		end
	end
	check("...gone when it's over", copies == 0, copies)
	abuse(false)
	advance(8)
	check("the giant goes when Admin Abuse ends", workspace.MaisonLocal:FindFirstChild("OwnerColossus") == nil)
	OwnerCameo.template = realTemplate
	-- The sorting table: a long streak sets the cloth on fire; twenty lights the whole screen.
	local SortScreen = module("StarterPlayer", "StarterPlayerScripts", "Client", "Table", "SortScreen")
	serverSays("Table", { op = "seated", table = salonTable:GetAttribute("TableId"), room = "salon", mode = "room" })
	advance(2)
	serverSays("Table", { op = "deal", round = 1, room = "salon", mode = "room", cases = cases, pieces = pieceList(8, cases), score = 0 })
	advance(2.5)
	SortScreen.streak(12, 6)
	SortScreen.setFever(true, 12)
	advance(0.6)
	check("twelve in a row: the cloth is on fire, and says so", SortScreen.isOnFire() and textOnScreen("ON FIRE · 12 IN A ROW") ~= nil and textOnScreen("You're on fire") ~= nil)
	snapshot("sort-fever")
	SortScreen.setFever(true, 13)
	advance(0.2)
	check("...counting on as it grows", textOnScreen("ON FIRE · 13 IN A ROW") ~= nil)
	advance(2)
	SortScreen.streak(20, 8)
	advance(0.3)
	check("twenty: the whole screen lights up", find(playerGui, function(d)
		return d.Name == "StreakFlash"
	end) ~= nil and textOnScreen("Twenty. Remarkable.") ~= nil)
	snapshot("sort-twenty")
	SortScreen.setFever(false)
	advance(1)
	check("a slip puts the fire out", not SortScreen.isOnFire() and textOnScreen("ON FIRE") == nil)
	serverSays("Table", { op = "left" })
	advance(3)
	check("no errors in Build 54's show", #errors == 0, errors[1])
end)()

---------------------------------------------------------------------------------------------------
-- Build 55: Admin Abuse's nights on this screen: every opening, every title, every finale, every
-- realm, every look of every effect; the owner as AJKR (and nobody else); the chat
---------------------------------------------------------------------------------------------------
;(function()
	local AbuseNights = module("ReplicatedStorage", "Shared", "AbuseNights")
	local AbuseFX = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "AbuseFX")
	local ChatNames = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "ChatNames")
	local show = function()
		return playerGui:FindFirstChild("MaisonAbuseShow")
	end
	local function abuse(on, mega, seed, night)
		if on then
			workspace:SetAttribute("AbuseSeed", seed)
			workspace:SetAttribute("AbuseNight", night)
			workspace:SetAttribute("AbuseUntil", workspace:GetServerTimeNow() + 900)
			workspace:SetAttribute("AbuseSince", os.time())
			workspace:SetAttribute("AbuseMega", if mega then true else nil)
		else
			for _, name in { "AbuseUntil", "AbuseSince", "AbuseMega", "AbuseRealm", "AbuseSeed", "AbuseNight" } do
				workspace:SetAttribute(name, nil)
			end
		end
		signalOf(workspace, "attr:AbuseUntil"):Fire()
	end
	-- (A night and seed for each opening, and for each title.)
	local function find2(want)
		for _, n in AbuseNights.List do
			for seed = 1, 4000 do
				local p = AbuseNights.plan(seed, false, 0, n.id)
				if want(p) then
					return seed, n.id, p
				end
			end
		end
		return nil
	end
	local errorsBefore = #errors
	advance(15)
	local shown = {}
	for _, opening in AbuseNights.Openings do
		local seed, night, p = find2(function(p)
			return p.opening == opening
		end)
		if seed then
			serverSays("Salute", { op = "abuseShow", stage = "intro", mega = false, by = "Tyler", seed = seed, night = night })
			abuse(true, false, seed, night)
			advance(1.5)
			local root = show() and show():FindFirstChild("Opening")
			local styled = root ~= nil and root:GetAttribute("Style") == opening
			local spent = 0
			if opening == "vault" or opening == "terminal" or opening == "hijack" or opening == "breaking" or opening == "countdown" or opening == "curtain" or opening == "warp" or opening == "portal" or opening == "transmission" or opening == "blackout" then
				spent = 1.2
				advance(spent)
				snapshot("opening-" .. opening)
			end
			advance(Config.data.Admin.show.dropAt + 0.4 - 1.5 - spent)
			local title = root and root:FindFirstChild("Title")
			local named = textOnScreen("TONIGHT:") ~= nil and textOnScreen(p.night.name) ~= nil
			if styled and title and named then
				table.insert(shown, opening)
			else
				print("  (opening " .. opening .. ": styled " .. tostring(styled) .. ", title " .. tostring(title ~= nil) .. ", named " .. tostring(named) .. ")")
			end
			if opening == "skyCrack" or opening == "pulse" then
				advance(0.3)
				snapshot("opening-" .. opening .. "-drop")
			end
			advance(Config.data.Admin.show.seconds)
			abuse(false)
			advance(12)
		end
	end
	check("every one of the twelve openings plays, its title lands, tonight's night named over it", #shown == #AbuseNights.Openings, #shown)
	local titled = {}
	for _, style in AbuseNights.TitleStyles do
		local seed, night = find2(function(p)
			return p.title == style
		end)
		if seed then
			serverSays("Salute", { op = "abuseShow", stage = "intro", mega = true, by = "Tyler", seed = seed, night = night })
			abuse(true, true, seed, night)
			advance(Config.data.Admin.show.dropAt + 1)
			local root = show() and show():FindFirstChild("Opening")
			if root and root:GetAttribute("TitleStyle") == style and root:FindFirstChild("Title") then
				titled[style] = true
			end
			if style == "stamp" or style == "split" or style == "flicker" then
				snapshot("title-" .. style)
			end
			advance(Config.data.Admin.show.seconds)
			abuse(false)
			advance(12)
		end
	end
	local titles = 0
	for _ in titled do
		titles += 1
	end
	check("every one of the six titles lands its own way", titles == #AbuseNights.TitleStyles, titles)
	-- Every finale.
	local ended = {}
	for _, finale in AbuseNights.Finales do
		local night
		for _, n in AbuseNights.List do
			if n.finale == finale then
				night = n.id
				break
			end
		end
		abuse(true, false, 11, night)
		advance(3)
		serverSays("Salute", { op = "abuseFX", id = "confetti", by = "Tyler", seconds = 4, v = 2, line = "Confetti budget: unlimited. 🎉" })
		advance(5)
		-- (Each night earns its own Gilt.)
		LocalPlayer:SetAttribute("Gilt", (tonumber(LocalPlayer:GetAttribute("Gilt")) or 0) + 4000)
		if finale == "credits" then
			-- (Seen by a guest.)
			LocalPlayer:SetAttribute("MaisonAdmin", false)
		end
		abuse(false)
		advance(1.5)
		local waited = 1.5
		if finale == "credits" then
			advance(2)
			waited += 2
			check("the credits roll: starring the guest, and Tyler as the owner", textOnScreen("STARRING") ~= nil and textOnScreen("as  THE GUEST") ~= nil and textOnScreen("TYLER  as  THE OWNER") ~= nil)
			check("...with the Gilt the guest earned tonight", textOnScreen("GILT EARNED TONIGHT") ~= nil)
			local window = find(playerGui, function(d)
				return d.Name == "Window" and d.Parent ~= nil and d.Parent.Name == "FinaleShow"
			end)
			check("...rolling in a window clear of the keys along the top and AJKR's farewell at the foot", window ~= nil and window.ClipsDescendants == true and window.Size.Y.Scale == 1 and window.Size.Y.Offset <= -150 and window.Position.Y.Offset > 0)
			snapshot("finale-credits")
			LocalPlayer:SetAttribute("MaisonAdmin", true)
		elseif finale == "curtainCall" then
			advance(0.6)
			waited += 0.6
			snapshot("finale-curtain")
		elseif finale == "goldShower" then
			snapshot("finale-gold")
		end
		-- (Each finale shows the haul in its own time.)
		while waited < 14 and not ended[finale] do
			advance(0.5)
			waited += 0.5
			if textOnScreen("YOUR HAUL") ~= nil and textOnScreen("EFFECT WITNESSED") ~= nil then
				ended[finale] = true
			end
		end
		advance(12)
	end
	local endings = 0
	for _ in ended do
		endings += 1
	end
	check("every one of the six finales ends on the guest's haul (with the effects they saw)", endings == #AbuseNights.Finales, endings)
	-- On an owner's own screen the credits never name the host twice; and Gilt that didn't change isn't
	-- read out as "+0".
	do
		local creditsNight
		for _, n in AbuseNights.List do
			if n.finale == "credits" then
				creditsNight = n.id
				break
			end
		end
		abuse(true, false, 11, creditsNight)
		advance(8)
		abuse(false)
		advance(3.5)
		check("on the owner's screen: Tyler as the owner, and every guest as themselves", textOnScreen("TYLER  as  THE OWNER") ~= nil and textOnScreen("EVERY GUEST  as  THEMSELVES") ~= nil and textOnScreen("as  THE GUEST") == nil)
		check("...and no '+0' Gilt line when none was earned", textOnScreen("GILT EARNED TONIGHT") == nil and textOnScreen("+0") == nil)
		advance(26)
	end
	-- Every look of every effect: it plays, its own words on the screen.
	local plain = {}
	for id, list in AbuseNights.Variants do
		for v, looks in list do
			AbuseFX.play(id, 3, nil, nil, v)
			advance(0.3)
			if id ~= "shockwave" and id ~= "titan" and textOnScreen(looks.banner) == nil then
				table.insert(plain, id .. " " .. v)
			end
			if (id == "meteor" and v == 2) or (id == "blackHole" and v == 4) or (id == "goldWave" and v == 2) or (id == "blizzard" and v == 2) then
				snapshot("fx-" .. id .. "-" .. v)
			end
			advance(4)
			AbuseFX.play("stop")
			advance(1)
		end
	end
	check("every look of every effect plays, saying its own name", #plain == 0, plain[1])
	-- Every effect OFF ends the effect's fireworks for good (no rocket climbing on after it, nothing
	-- landing in a shell that's gone); a guest's own Salute fireworks go on regardless.
	do
		local Fireworks = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "Fireworks")
		local function shells()
			local f = (workspace:FindFirstChild("MaisonLocal") or workspace):FindFirstChild("Fireworks")
			return if f then #f:GetChildren() else 0
		end
		AbuseFX.play("fireworks", 40)
		advance(9)
		local during = shells()
		AbuseFX.play("stop")
		advance(0.2)
		local cleared = shells()
		advance(8)
		local left = {}
		local f = (workspace:FindFirstChild("MaisonLocal") or workspace):FindFirstChild("Fireworks")
		for _, c in (f and f:GetChildren() or {}) do
			table.insert(left, c.Name .. ":" .. c.ClassName)
		end
		check("Every effect OFF clears the effect's fireworks at once, and none follow", during > 0 and cleared == 0 and shells() == 0 and Fireworks.live() == 0, string.format("%d %d %d %d %s", during, cleared, shells(), Fireworks.live(), table.concat(left, ",")))
		Fireworks.show(30, { scale = 1, music = false })
		AbuseFX.play("fireworks", 30)
		advance(6)
		AbuseFX.play("stop")
		advance(6)
		check("...while a guest's Salute fireworks carry on", shells() > 0)
		advance(40)
	end
	-- An effect switched on keeps the looks the server gave it.
	workspace:SetAttribute("FxV_aurora", 3)
	workspace:SetAttribute("Fx_aurora", os.time())
	signalOf(workspace, "attr:Fx_aurora"):Fire()
	advance(1)
	check("an effect switched on wears the looks the server chose (the same in every server)", textOnScreen("GOLDEN AURORA") ~= nil)
	workspace:SetAttribute("Fx_aurora", nil)
	workspace:SetAttribute("FxV_aurora", nil)
	signalOf(workspace, "attr:Fx_aurora"):Fire()
	advance(3)
	-- The ribbon over the sorting table names tonight's night.
	abuse(true, false, 5, "midasHeist")
	advance(2)
	check("the ribbon at the table names tonight's night", (module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "ScreenFX").ribbonText(true) or ""):find("THE MIDAS HEIST", 1, true) ~= nil)
	abuse(false)
	advance(12)
	-- The chat: AJKR in gold for the owner; a look-alike shown by their @username.
	local realFor = ChatNames.playerFor
	local fakeOwner = { UserId = Config.data.Admin.ownerUserId, DisplayName = "XxxXxxX_77797", Name = "XxxXxxX_77797", GetAttribute = function()
		return nil
	end }
	local copycat = { UserId = 4242, DisplayName = "AJKR", Name = "copycat_99", GetAttribute = function()
		return nil
	end }
	ChatNames.playerFor = function(id)
		return if id == fakeOwner.UserId then fakeOwner elseif id == 4242 then copycat else nil
	end
	local ownerPrefix = ChatNames.prefix(fakeOwner.UserId, "XxxXxxX_77797:")
	local copyPrefix = ChatNames.prefix(4242, "AJKR:")
	check("in the chat the owner is AJKR, crowned in gold (never their username)", ownerPrefix ~= nil and string.find(ownerPrefix, "AJKR", 1, true) ~= nil and string.find(ownerPrefix, "XxxXxxX", 1, true) == nil, ownerPrefix)
	check("...and a guest calling themselves AJKR is shown by their @username", copyPrefix == "@copycat_99:", copyPrefix)
	ChatNames.playerFor = realFor
	check("no errors in Build 55's nights", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- The owner's notices: Roblox's services having a moment is a calm house note, once; a real fault
-- is the panel's.
do
	local hud = playerGui:FindFirstChild("MaisonHud")
	local function notes()
		local n = 0
		for _, d in hud:GetChildren() do
			if d.Name == "HouseNote" then
				n += 1
			end
		end
		return n
	end
	local panelBefore = hud:FindFirstChild("Errors")
	serverSays("Errors", "Server: MemoryStoreService: InternalError: Unknown Error. API: SortedMap.GetRange, Data Structure: MaisonNoir_Board_library_week_2962")
	serverSays("Errors", "MemoryStoreService: InternalError: Unknown Error. API: SortedMap.GetSize, Data Structure: MaisonNoir_Soiree_2026-10-10")
	advance(0.5)
	local panel = hud:FindFirstChild("Errors")
	check("the live boards not answering is one calm house note, not a red error", notes() == 1 and textOnScreen("live leaderboards") ~= nil and (panel == nil or panel == panelBefore and (panel.Visible == false or textOnScreen("MemoryStoreService") == nil)), notes())
	snapshot("notes")
	advance(16)
	check("...which leaves by itself", notes() == 0)
	serverSays("Errors", "Server: MemoryStoreService: InternalError: Unknown Error. API: SortedMap.GetRange, Data Structure: nightly_2026-10-10")
	advance(0.5)
	check("...and isn't shown again", notes() == 0)
	serverSays("Errors", "Server: ServerScriptService.Server.Example:12: attempt to index nil with 'Name'")
	advance(0.5)
	panel = hud:FindFirstChild("Errors")
	check("a real fault shows in the owner's panel", panel ~= nil and panel.Visible and textOnScreen("attempt to index nil") ~= nil)
	if panel then
		local close = panel:FindFirstChild("Close", true)
		if close then
			signalOf(close, "Activated"):Fire()
		end
	end
	advance(0.5)
	check("...until it's hidden", panel == nil or panel.Visible == false)
end

---------------------------------------------------------------------------------------------------
-- 7z. The holiday games on this screen: Trick or Treat on Hallows Lane, the Turkey Round-Up in the
-- Harvest Field, Santa's sleigh to the North Pole and the gifts it brings home, the Great Egg Hunt,
-- the Luck of the Irish. Each place is built by the server's own modules (as the server builds
-- it); what the server would say and do is said and done here, and the screen is checked.
---------------------------------------------------------------------------------------------------
;(function()
	local errorsBefore = #errors
	local function client(...)
		return module("StarterPlayer", "StarterPlayerScripts", "Client", ...)
	end
	local HolidayGames = module("ReplicatedStorage", "Shared", "HolidayGames")
	local Layout = module("ReplicatedStorage", "Shared", "Layout")
	local HolidayPlay = client("World", "HolidayPlay")
	local HolidayLane = client("World", "HolidayLane")
	local HolidayField = client("World", "HolidayField")
	local HolidayPole = client("World", "HolidayPole")
	local HolidayEggs = client("World", "HolidayEggs")
	local HolidayKit = client("World", "HolidayKit")
	local SleighRide = client("World", "SleighRide")
	local HolidayPop = client("UI", "HolidayPop")
	local GiftOpening = client("UI", "GiftOpening")
	local function server(name)
		return module("ServerScriptService", "Server", "Holidays", name)
	end
	local Lane, Field, Pole, Eggs = server("Lane"), server("Field"), server("Pole"), server("Eggs")
	local cfg = Config.data.HolidayGames

	-- What the server works through, as the server's own games see it.
	local folder = Instance.new("Folder")
	folder.Name = "HolidayGames"
	folder.Parent = workspace
	signalOf(workspace, "ChildAdded"):Fire(folder)
	local ctx = {
		cfg = function()
			return cfg
		end,
		rng = Random.new(1225),
		folder = function()
			return folder
		end,
		rootOf = function(p)
			local c = p.Character
			return c and c:FindFirstChild("HumanoidRootPart")
		end,
		trusted = function()
			return true
		end,
		moved = function() end,
		saved = function(d)
			return d
		end,
		reward = function(_, gilt)
			return gilt
		end,
		send = function() end,
		broadcast = function() end,
		teleport = function()
			return true
		end,
		sendHome = function() end,
		inArea = function()
			return false
		end,
		isSeated = function()
			return false
		end,
		award = function() end,
		tally = function() end,
		curio = function()
			return false
		end,
		salute = function() end,
		price = function()
			return nil
		end,
		year = function()
			return 2026
		end,
	}
	local function arrived(inst)
		signalOf(folder, "ChildAdded"):Fire(inst)
	end
	local function left(inst)
		signalOf(folder, "ChildRemoved"):Fire(inst)
	end
	local function setWs(key, value)
		-- (Lune keeps a whole-number attribute as a 32-bit float, so a server time such as
		-- 1790003033 reads back as 1790003072; a quarter second keeps it exact, as Roblox does.)
		if type(value) == "number" and value == math.floor(value) and math.abs(value) > 16777216 then
			value += 0.25
		end
		workspace:SetAttribute(key, value)
		signalOf(workspace, "attr:" .. key):Fire()
	end
	local function openGame(id)
		setWs(HolidayGames.ATTRIBUTE, id)
	end
	-- The guest, moved as the server moves them (and the camera with them).
	local function moveTo(cf)
		local at = cf * CFrame.new(0, 3, 0)
		root.CFrame = at
		root.Position = at.Position
		camera.CFrame = at * CFrame.new(0, 7, 16)
	end
	local homeSpot = Layout.Street.spawn
	-- The dock's holiday key, and pressing it.
	local function dockTile(label)
		local dockFrame = find(playerGui, function(d)
			return d.Name == "QuickDock" and d:IsA("Frame")
		end)
		return dockFrame and dockFrame:FindFirstChild(label)
	end
	local function pressTile(label)
		local t = dockTile(label)
		local k = t and t:FindFirstChild("Key")
		if not k then
			return false
		end
		signalOf(k, "Activated"):Fire()
		return true
	end
	local function holidayKeys()
		local n = 0
		for _, label in { "Treats", "Turkeys", "Sleigh", "Gifts", "Eggs", "Home" } do
			if dockTile(label) then
				n += 1
			end
		end
		return n
	end
	-- The objective card's words.
	local function card()
		local c = find(playerGui, function(d)
			return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud"
		end)
		if not c then
			return ""
		end
		local words = {}
		for _, d in c:GetDescendants() do
			if d:IsA("TextLabel") then
				table.insert(words, d.Text)
			end
		end
		return table.concat(words, " | ")
	end
	local localFolder = workspace:FindFirstChild("MaisonLocal") or workspace
	local function mine(name)
		return localFolder:FindFirstChild(name)
	end
	local function count(container, name)
		local n = 0
		for _, d in (container and container:GetDescendants() or {}) do
			if d.Name == name then
				n += 1
			end
		end
		return n
	end
	-- (For the 3D viewer: Lune doesn't move what's jointed to a part when the part moves, so the
	-- rigs, the turkeys and what's welded on are put where their joints hold them.)
	local function pose(container)
		if not process.env.EXPORT_AT then
			return
		end
		local held = {}
		for _, w in container:GetDescendants() do
			if w:IsA("WeldConstraint") and w.Part0 and w.Part1 then
				table.insert(held, { w.Part0, w.Part1, w.Part0.CFrame:ToObjectSpace(w.Part1.CFrame) })
			end
		end
		local joints = {}
		for _, j in container:GetDescendants() do
			if j:IsA("JointInstance") and j.Part0 and j.Part1 then
				table.insert(joints, j)
			end
		end
		for _ = 1, 6 do
			for _, j in joints do
				j.Part1.CFrame = j.Part0.CFrame * j.C0 * j.C1:Inverse()
			end
		end
		for _ = 1, 3 do
			for _, h in held do
				h[2].CFrame = h[1].CFrame * h[3]
			end
		end
	end
	-- The server's answers to the guest's asks.
	local asks = {}
	local answers = {}
	invokeResults.HolidayAsk = function(req)
		table.insert(asks, req)
		local f = answers[req.op]
		if f then
			return f(req)
		end
		return { ok = true }
	end
	local function lastAsk(op)
		for i = #asks, 1, -1 do
			if asks[i].op == op then
				return asks[i]
			end
		end
		return nil
	end
	answers.state = function()
		return { ok = true, gifts = 0 }
	end
	answers.home = function()
		moveTo(homeSpot)
		return { ok = true }
	end
	moveTo(homeSpot)
	advance(1)

	-------------------------------------------------------------------------------------------
	-- All Hallows': Trick or Treat on Hallows Lane
	-------------------------------------------------------------------------------------------
	Lane.open(ctx)
	advance(0.2)
	local lane = folder:FindFirstChild("HallowsLane")
	local houses, hosts = {}, 0
	for _, h in (lane and lane:GetChildren() or {}) do
		local i = h:GetAttribute("Door")
		if type(i) == "number" then
			houses[i] = h
			for _, d in h:GetChildren() do
				if d:IsA("Model") and d:GetAttribute("Host") then
					hosts += 1
				end
			end
		end
	end
	check("Hallows Lane: nine grand houses down a lamplit street, a host in costume behind every door", lane ~= nil and #houses == 9 and hosts == 9, hosts)
	arrived(lane)
	openGame("halloween")
	-- (The holiday's title comes first; the card steps aside for it.)
	advance(0.6)
	check("the house is dressed for it, its title naming the game (no hunt round the house today)", textOnScreen("TRICK OR TREAT") ~= nil and textOnScreen("Knock at every door on Hallows Lane") ~= nil)
	advance(6)
	check("Trick or Treat: its key stands at the foot of the dock", dockTile("Treats") ~= nil and holidayKeys() == 1)
	check("...and the card says what's on", string.find(norm(card()), norm("Trick or Treat"), 1, true) ~= nil, card())
	-- The Gem Shop puts the holiday's own things first, marked in season.
	local GemShopPanel = client("UI", "GemShopPanel")
	GemShopPanel.open()
	advance(0.6)
	local seasonShelf = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Shelf_season"
	end)
	if seasonShelf and not textOnScreen("Jack the Lantern") then
		signalOf(seasonShelf, "Activated"):Fire()
		advance(0.3)
	end
	check("the Gem Shop shows the holiday's own things on a shelf of their own, marked in season", seasonShelf ~= nil and textOnScreen("IN SEASON") ~= nil and textOnScreen("Jack the Lantern") ~= nil and textOnScreen("Moonlit Bats") ~= nil and textOnScreen("Trick-or-Treater") ~= nil)
	snapshot("gemshop-season")
	client("UI", "Root").close()
	advance(0.6)
	answers.go = function()
		moveTo(Lane.arrival(ctx, LocalPlayer))
		return { ok = true }
	end
	check("the key takes the guest to the Lane", pressTile("Treats"))
	advance(0.15)
	local fader = playerGui:FindFirstChild("HolidayTravel")
	check("...through a fade to black and back", fader ~= nil and fader:FindFirstChildWhichIsA("Frame") ~= nil)
	advance(1.6)
	check("...and asks the house to go", lastAsk("go") ~= nil)
	check("there: the key reads Home", HolidayPlay.area() == "lane" and dockTile("Home") ~= nil and dockTile("Treats") == nil, HolidayPlay.area())
	check("...the card counts the doors knocked at", string.find(card(), "Doors knocked at: 0 of 9", 1, true) ~= nil, card())
	local dressing = mine("HolidayLane")
	check("...and the Lane is dressed on this screen: mist on the cobbles, candles in the air, bats, a pumpkin over every door", dressing ~= nil and count(dressing, "Mist") >= 4 and count(dressing, "Candle") >= 6 and count(dressing, "Bat") >= 2 and count(dressing, "DoorMarker") == 9)
	pose(folder)
	snapshot("holiday-lane")
	-- A knock at the first door.
	local house = houses[1]
	local leaf = house and house:FindFirstChild("DoorL")
	local leafPart = leaf and leaf:FindFirstChildWhichIsA("BasePart", true)
	local leafWas = leafPart and leafPart.CFrame
	local host
	for _, d in (house and house:GetChildren() or {}) do
		if d:IsA("Model") and d:GetAttribute("Host") then
			host = d
		end
	end
	local hostRoot = host and host:FindFirstChild("HumanoidRootPart")
	local hostWas = hostRoot and hostRoot.CFrame
	serverSays("Holiday", { op = "door", i = 1, by = LocalPlayer.UserId, treat = "truffle" })
	advance(0.9)
	check("a knock: the door swings open on its lit hall", leafPart ~= nil and leafWas ~= nil and (leafPart.CFrame.Position - leafWas.Position).Magnitude > 1)
	check("...its host steps out onto the threshold", hostRoot ~= nil and hostWas ~= nil and (hostRoot.CFrame.Position - hostWas.Position).Magnitude > 1.5)
	pose(folder)
	snapshot("lane-door")
	advance(0.4)
	check("...and throws the treat to whoever knocked", HolidayKit.inFlight() > 0, HolidayKit.inFlight())
	serverSays("Holiday", { op = "treat", i = 1, host = "Lady Belladonna", line = "A gold-leaf truffle for you, darling.", treat = "truffle", treatName = "a gold-leaf truffle", gilt = 50, visited = { 1 }, total = 9 })
	advance(0.3)
	local says = host and host:FindFirstChild("Head") and host.Head:FindFirstChild("HostSays")
	local saysText = says and says:FindFirstChildWhichIsA("TextLabel")
	check("the host says their line", saysText ~= nil and saysText.Text == "A gold-leaf truffle for you, darling.")
	advance(1.9)
	check("what it paid pops up: the treat, who gave it, +50 Gilt", HolidayPop.count() >= 1 and textOnScreen("Lady Belladonna") ~= nil and textOnScreen("+50 GILT") ~= nil)
	check("...the treat landed", HolidayKit.inFlight() == 0)
	snapshot("lane-treat")
	advance(3)
	check("the door closes behind its host", leafPart ~= nil and leafWas ~= nil and (leafPart.CFrame.Position - leafWas.Position).Magnitude < 0.05 and hostRoot ~= nil and (hostRoot.CFrame.Position - hostWas.Position).Magnitude < 0.05)
	local markers = {}
	for _, d in (mine("HolidayLane") or folder):GetDescendants() do
		if d.Name == "Glyph" and d:IsA("TextLabel") then
			table.insert(markers, d.Text)
		end
	end
	local ticks = 0
	for _, t in markers do
		if t == "✓" then
			ticks += 1
		end
	end
	check("a gold tick over the door knocked at; a pumpkin over the rest", #markers == 9 and ticks == 1, table.concat(markers, " "))
	check("...and the card counts it", string.find(card(), "Doors knocked at: 1 of 9", 1, true) ~= nil, card())
	-- A knock at a door already visited this round: the door opens, no treat.
	serverSays("Holiday", { op = "door", i = 1, by = LocalPlayer.UserId, empty = true })
	advance(1.4)
	check("back at the same door: the host waves, no treat thrown", HolidayKit.inFlight() == 0)
	advance(4)
	-- The ninth door: a full bag.
	local all = {}
	for i = 1, 9 do
		table.insert(all, i)
	end
	serverSays("Holiday", { op = "treat", i = 9, host = "The Midnight Hostess", line = "The finest treat on the Lane.", treat = "truffle", treatName = "a midnight truffle", gilt = 150, visited = all, total = 9, full = true, bonusGilt = 420 })
	advance(2.8)
	check("every door: a full bag, and its bonus", textOnScreen("A full bag!") ~= nil and textOnScreen("+420 GILT") ~= nil)
	snapshot("lane-fullbag")
	advance(5)
	check("the reward cards go by themselves", HolidayPop.count() == 0, HolidayPop.count())
	-- Home, with the same key.
	check("Home takes the guest back to the Maison", pressTile("Home"))
	advance(2)
	check("...and asks the house", lastAsk("home") ~= nil)
	check("back at the Maison: the Treats key again, and the Lane's dressing put away", HolidayPlay.area() == nil and dockTile("Treats") ~= nil and dockTile("Home") == nil and count(mine("HolidayLane"), "Mist") == 0, HolidayPlay.area())
	Lane.close(ctx)
	left(lane)
	openGame(nil)
	advance(0.8)
	check("All Hallows' over: the key leaves the dock", holidayKeys() == 0)

	-------------------------------------------------------------------------------------------
	-- Thanksgiving: the Turkey Round-Up
	-------------------------------------------------------------------------------------------
	Field.open(ctx)
	local field = folder:FindFirstChild("HarvestField")
	arrived(field)
	openGame("thanksgiving")
	advance(6.6)
	check("the Turkey Round-Up: its key in the dock", dockTile("Turkeys") ~= nil and holidayKeys() == 1)
	answers.go = function()
		moveTo(Field.arrival(ctx, LocalPlayer))
		return { ok = true }
	end
	pressTile("Turkeys")
	advance(2)
	check("in the Harvest Field: every turkey drawn, bronze and fanned", HolidayPlay.area() == "field" and HolidayField.count() == cfg.field.turkeys, HolidayField.count())
	check("...festoon lights from the barn, leaves falling", count(mine("HolidayField"), "Bulb") >= 10 and count(mine("HolidayField"), "Leaf") >= 4)
	check("...and the card says what to do", string.find(card(), "Run into a turkey", 1, true) ~= nil, card())
	-- The count at the foot of the screen, and the offer once the free catches are used.
	serverSays("Holiday", { op = "turkeyMeter", free = 3, of = 5, held = 0, unlimited = false, caught = 2, more = 10, prices = { turkeyMore = 25, turkeyHunter = 99 } })
	advance(0.5)
	check("the turkey meter: free catches left of five, and how many caught", textOnScreen("3 / 5") ~= nil and textOnScreen("FREE CATCHES") ~= nil)
	snapshot("turkey-meter")
	serverSays("Holiday", { op = "turkeyOut", free = 0, of = 5, held = 0, unlimited = false, caught = 5, more = 10, prices = { turkeyMore = 25, turkeyHunter = 99 } })
	advance(0.5)
	check("free catches used: the offer, each choice with its price, and the free way said plainly", textOnScreen("Unlimited all holiday") ~= nil and textOnScreen("+10 turkeys") ~= nil and textOnScreen("quarter of an hour") ~= nil)
	snapshot("turkey-offer")
	press("Unlimited all holiday  ·  " .. utf8.char(0xE002) .. " 99")
	advance(0.2)
	check("pressing a choice asks the server for that product (never a price)", (function()
		for _, r in sent do
			local m = r.message
			if r.remote == "HolidayAsk" and type(m) == "table" and type(m[1]) == "table" and m[1].op == "buy" and m[1].n == 2 then
				return true
			end
		end
		return false
	end)())
	press("Not now")
	-- (Back to a fresh visit's count for what follows.)
	serverSays("Holiday", { op = "turkeyMeter", free = 5, of = 5, held = 0, unlimited = false, caught = 0, more = 10, prices = { turkeyMore = 25, turkeyHunter = 99 } })
	advance(0.5)
	-- The turkeys run (the server moves them); each drawn bird follows its own.
	local birds = mine("HolidayTurkeys")
	for _ = 1, 30 do
		Field.step(ctx, 0.1)
		advance(0.1)
	end
	local list = Field.turkeys()
	local worst = 0
	for _, t in list do
		local nearest = math.huge
		for _, m in (birds and birds:GetChildren() or {}) do
			if m.PrimaryPart then
				nearest = math.min(nearest, (m.PrimaryPart.CFrame.Position - (t.part.CFrame.Position - Vector3.new(0, 1.5, 0))).Magnitude)
			end
		end
		worst = math.max(worst, nearest)
	end
	check("the turkeys run and every one drawn keeps with its own", #list > 0 and worst < 2, worst)
	pose(birds)
	pose(folder)
	if process.env.EXPORT_AT == "holiday-field" then
		for k = 1, math.min(4, #list) do
			print("TURKEY", list[k].part.CFrame.Position)
		end
	end
	snapshot("holiday-field")
	local t1 = list[1]
	serverSays("Holiday", { op = "caught", id = t1.id, by = LocalPlayer.UserId, golden = false, at = t1.part.CFrame.Position })
	serverSays("Holiday", { op = "turkey", golden = false, gilt = 40 })
	advance(0.3)
	check("a catch: feathers and a GOBBLE!", textOnScreen("GOBBLE!") ~= nil or find(workspace, function(d)
		return d:IsA("TextLabel") and d.Text == "GOBBLE!"
	end) ~= nil)
	check("...and what it paid", textOnScreen("Caught one!") ~= nil and textOnScreen("+40 GILT") ~= nil)
	check("...the card counts the catch", string.find(card(), "Turkeys caught: 1", 1, true) ~= nil, card())
	serverSays("Holiday", { op = "goldenTurkey" })
	advance(0.3)
	check("a golden turkey out of the barn is called out", textOnScreen("A golden turkey has walked out of the barn!") ~= nil)
	serverSays("Holiday", { op = "turkey", golden = true, gilt = 560 })
	advance(0.5)
	check("the golden one: a bigger card", textOnScreen("The golden turkey!") ~= nil and textOnScreen("+560 GILT") ~= nil)
	snapshot("field-golden")
	advance(6)
	pressTile("Home")
	advance(2)
	check("home from the field: the turkeys rest (nothing drawn moves while no one's there)", HolidayPlay.area() == nil and count(mine("HolidayField"), "Bulb") == 0)
	Field.close(ctx)
	left(field)
	openGame(nil)
	advance(0.8)
	check("...and with Thanksgiving over, every turkey drawn here is gone", HolidayField.count() == 0 and holidayKeys() == 0)

	-------------------------------------------------------------------------------------------
	-- Christmas: Santa's sleigh to the North Pole
	-------------------------------------------------------------------------------------------
	Pole.open(ctx)
	advance(0.2)
	local pole = folder:FindFirstChild("NorthPole")
	local sleigh = folder:FindFirstChild("SantasSleigh")
	arrived(pole)
	arrived(sleigh)
	signalOf(workspace, "attr:SleighState"):Fire()
	openGame("christmas")
	advance(6.8)
	check("Christmas: Santa's sleigh at the kerb, its key in the dock", sleigh ~= nil and dockTile("Sleigh") ~= nil and holidayKeys() == 1)
	check("...Santa at the reins", sleigh ~= nil and sleigh:FindFirstChild("Santa") ~= nil)
	local signGui = sleigh and sleigh.PrimaryPart and sleigh.PrimaryPart:FindFirstChild("SleighSign")
	check("...its sign: To the North Pole! Board now", signGui ~= nil and signGui.Line.Text == "To the North Pole! Board now")
	check("...and the card says where it is", string.find(card(), "waiting at the kerb", 1, true) ~= nil, card())
	check("the gifts in the snow at the Pole are drawn on this screen", HolidayPole.count() == cfg.pole.gifts, HolidayPole.count())
	pose(folder)
	snapshot("holiday-sleigh")
	-- The sleigh's way over the house is clear of it, both ways: no part of the house, the street or
	-- its Christmas dressing within the sleigh's reach of any point along the flight (away from the
	-- kerb it starts and ends at).
	do
		local boxes = {}
		local skip = { folder, mine("HolidaySleigh") }
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 and math.max(d.Size.X, d.Size.Y, d.Size.Z) >= 1.5 and d.Name ~= "Terrain" then
				local inSkip = false
				for _, s in skip do
					if s and d:IsDescendantOf(s) then
						inSkip = true
					end
				end
				if not inSkip and d.Parent ~= character then
					local cf, s = d.CFrame, d.Size / 2
					local ext = Vector3.new(
						math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z,
						math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z,
						math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z
					)
					-- (The road, the kerbs and the snow on them are what it runs on, not in its way.)
					if cf.Position.Y + ext.Y > 2 then
						table.insert(boxes, { at = cf.Position, ext = ext, name = d:GetFullName() })
					end
				end
			end
		end
		local hit = nil
		local reach = 5
		local kerb = HolidayGames.HOME_SLEIGH.Position
		local ways = {
			{ "out", HolidayGames.flightPoints(true) },
			{ "home", HolidayGames.flightPoints(false) },
			{ "flyover from the kerb", SleighRide.flyoverPoints(true) },
			{ "flyover from the north", SleighRide.flyoverPoints(false) },
		}
		for _, way in ways do
			local path = HolidayGames.path(way[2])
			for i = 0, 900 do
				local p = HolidayGames.travel(path, i / 900)
				if (p - kerb).Magnitude > 46 and Vector3.new(p.X, 0, p.Z).Magnitude < 900 then
					for _, b in boxes do
						local d = p - b.at
						if math.abs(d.X) < b.ext.X + reach and math.abs(d.Y) < b.ext.Y + reach and math.abs(d.Z) < b.ext.Z + reach then
							hit = string.format("%s at %.0f, %.0f, %.0f (%s)", b.name, p.X, p.Y, p.Z, way[1])
							break
						end
					end
				end
				if hit then
					break
				end
			end
		end
		check("the sleigh's flight clears the house, the street and its dressing, both ways (and Santa's Flyover's, both ways)", hit == nil, hit)
	end
	-- Santa's Flyover (a salute): the sleigh lifts off from the kerb, circles the house with the
	-- giver's name in gold beside it, and lands where it was.
	serverSays("Salute", { op = "salute", id = "sleigh", by = "Ada", userId = 2, seconds = 30, effects = { "sleigh", "goldLeaf" }, line = "Ada called Santa's sleigh over the house." })
	advance(1)
	local flyCopy = SleighRide.flyoverCopy()
	local banner = flyCopy and flyCopy.PrimaryPart and flyCopy.PrimaryPart:FindFirstChild("Banner")
	local parkedBody = sleigh and sleigh:FindFirstChild("Floor", true)
	-- (The banner's label is a child called "Name": found as a child, not the banner's own Name.)
	local giver = banner and banner:FindFirstChild("Name")
	check("Santa's Flyover: the sleigh takes off from the kerb, the giver's name in gold beside it", flyCopy ~= nil and giver ~= nil and string.find(tostring(giver.Text), "Ada", 1, true) ~= nil and parkedBody ~= nil and parkedBody.LocalTransparencyModifier == 1, giver and giver.Text)
	advance(13)
	local flyAt = flyCopy and flyCopy.PrimaryPart and flyCopy.PrimaryPart.CFrame.Position
	check("...high round the house", flyAt ~= nil and flyAt.Y > 60, flyAt)
	pose(flyCopy)
	snapshot("sleigh-flyover")
	advance(18)
	check("...and lands where it was, and the parked sleigh is back", SleighRide.flyoverCopy() == nil and parkedBody ~= nil and parkedBody.LocalTransparencyModifier == 0)
	answers.board = function()
		return { ok = true }
	end
	pressTile("Sleigh")
	advance(0.3)
	check("the Sleigh key asks to board", lastAsk("board") ~= nil)
	-- Off it goes (the server takes off with the guest aboard).
	local body = sleigh and sleigh:FindFirstChild("Floor", true)
	local flight = cfg.pole.flight
	LocalPlayer:SetAttribute("SleighRide", "toPole")
	setWs("SleighT0", workspace:GetServerTimeNow())
	setWs("SleighFlight", flight)
	setWs("SleighState", "toPole")
	moveTo(HolidayGames.poleSleigh() * CFrame.new(0, 320, 0))
	advance(0.5)
	local copy = SleighRide.copy()
	check("take-off: the sleigh flies on every screen (a copy of it, reindeer and all)", SleighRide.flying() and copy ~= nil and copy:FindFirstChild("Reindeer") ~= nil)
	check("...the parked one hidden meanwhile", body ~= nil and body.LocalTransparencyModifier == 1)
	local rideGui = playerGui:FindFirstChild("SleighRide")
	check("aboard: a film, between black bars, the camera riding with the sleigh", SleighRide.riding() and rideGui ~= nil and rideGui:FindFirstChild("BarTop") ~= nil and camera.CameraType == roblox.Enum.CameraType.Scriptable)
	check("...the card steps aside for it", card() == "")
	local copyRoot = copy and copy.PrimaryPart
	local startAt = copyRoot and copyRoot.CFrame.Position
	advance(flight * 0.25)
	local quarter = copyRoot and copyRoot.CFrame.Position
	check("...off along the street and up over the house", startAt ~= nil and quarter ~= nil and quarter.Y > startAt.Y + 20, quarter)
	advance(flight * 0.27)
	local high = copyRoot and copyRoot.CFrame.Position
	check("...high over the clouds", high ~= nil and high.Y > 200, high)
	check("...the place's name as it nears", textOnScreen("THE NORTH POLE") ~= nil)
	pose(copy)
	if process.env.EXPORT_AT == "sleigh-flight" and copyRoot then
		print("SLEIGH", copyRoot.CFrame.Position, copyRoot.CFrame.LookVector)
	end
	snapshot("sleigh-flight")
	advance(flight * 0.46)
	local landing = copyRoot and copyRoot.CFrame.Position
	check("...and down on the North Pole's pad", landing ~= nil and (landing - HolidayGames.poleSleigh().Position).Magnitude < 12, landing and (landing - HolidayGames.poleSleigh().Position).Magnitude)
	-- Landed (as the server lands it).
	if sleigh then
		sleigh:PivotTo(HolidayGames.poleSleigh())
	end
	moveTo(HolidayGames.poleSleigh() * CFrame.new(8, 0, -2))
	LocalPlayer:SetAttribute("SleighRide", nil)
	setWs("SleighLeaves", workspace:GetServerTimeNow() + cfg.pole.stay)
	setWs("SleighState", "pole")
	serverSays("Holiday", { op = "arrived", place = "pole" })
	advance(1.5)
	check("landed: the film ends and the camera is the guest's again", not SleighRide.flying() and body ~= nil and body.LocalTransparencyModifier == 0 and camera.CameraType == roblox.Enum.CameraType.Custom)
	check("at the North Pole: no key (the sleigh is the way home)", HolidayPlay.area() == "pole" and holidayKeys() == 0)
	check("...snow falling, the great tree lit with its star, lights along the workshop", count(mine("HolidayPole"), "TreeBulb") >= 30 and count(mine("HolidayPole"), "TreeStar") == 1 and count(mine("HolidayPole"), "EaveBulb") >= 10)
	local pillNow = find(playerGui, function(d)
		return d.Name == "SleighClock"
	end)
	check("...the time before the sleigh leaves, at the top of the screen", pillNow ~= nil and textOnScreen("THE SLEIGH LEAVES FOR HOME IN") ~= nil and string.match(pillNow.Digits.Text, "^1:2%d$") ~= nil, pillNow and pillNow.Digits.Text)
	check("...and the card says what to do", string.find(card(), "In your arms: 0", 1, true) ~= nil, card())
	-- A gift picked up (the server takes it from the snow and says who).
	local gifts = Pole.gifts()
	local g1 = gifts[1]
	local giftsFolder = pole and pole:FindFirstChild("Gifts")
	local id1 = g1 and g1:GetAttribute("Id")
	if g1 then
		g1.Parent = nil
		signalOf(giftsFolder, "ChildRemoved"):Fire(g1)
	end
	serverSays("Holiday", { op = "picked", id = id1, by = LocalPlayer.UserId })
	LocalPlayer:SetAttribute("GiftsCarried", 3)
	signalOf(LocalPlayer, "attr:GiftsCarried"):Fire()
	advance(0.1)
	check("a gift picked up flies into the guest's arms", HolidayKit.inFlight() > 0)
	advance(0.6)
	local stack = mine("HolidayStacks")
	check("...the gifts carried are stacked in front of them", stack ~= nil and count(stack, "GiftStack") == 1 and #(stack:FindFirstChild("GiftStack"):GetChildren()) == 3)
	check("...a ring of gold light where to load them", mine("HolidayGifts") ~= nil and mine("HolidayGifts"):FindFirstChild("LoadRing") ~= nil)
	check("...and the card counts them", string.find(card(), "In your arms: 3", 1, true) ~= nil, card())
	check("the gift meter at the foot of the screen: in your arms of five, on the sleigh of fifteen", textOnScreen("IN YOUR ARMS") ~= nil and textOnScreen("3 / 5") ~= nil and textOnScreen("/ 15") ~= nil)
	snapshot("pole-meter")
	pose(folder)
	pose(stack)
	snapshot("holiday-pole")
	serverSays("Holiday", { op = "loaded", by = LocalPlayer.UserId, n = 3 })
	LocalPlayer:SetAttribute("GiftsCarried", nil)
	signalOf(LocalPlayer, "attr:GiftsCarried"):Fire()
	serverSays("Holiday", { op = "gifts", carrying = 0, loaded = 3, gifts = 3 })
	advance(0.5)
	check("loaded: the gifts fly into Santa's sack", HolidayKit.inFlight() > 0)
	check("...and the card says so", textOnScreen("Loaded on the sleigh") ~= nil and textOnScreen("3 gifts, safe in Santa's sack.") ~= nil)
	advance(1)
	check("...the ring goes with nothing in their arms", mine("HolidayGifts"):FindFirstChild("LoadRing") == nil)
	snapshot("pole-loaded")
	-- Fifteen seconds left: the clock turns red.
	setWs("SleighLeaves", workspace:GetServerTimeNow() + 12)
	advance(0.5)
	local clockPill = find(playerGui, function(d)
		return d.Name == "SleighClock"
	end)
	check("the last seconds: the clock turns red", clockPill ~= nil and clockPill.Digits.TextColor3.R > 0.9 and clockPill.Digits.TextColor3.G < 0.6)
	snapshot("pole-clock")
	-- Home (the server takes everyone at the Pole home with the sleigh).
	LocalPlayer:SetAttribute("SleighRide", "toHome")
	setWs("SleighLeaves", nil)
	setWs("SleighT0", workspace:GetServerTimeNow())
	setWs("SleighState", "toHome")
	moveTo(HolidayGames.HOME_SLEIGH * CFrame.new(0, 320, 0))
	advance(flight * 0.6)
	check("homeward: the title says where", textOnScreen("HOME FOR CHRISTMAS") ~= nil)
	advance(flight * 0.45)
	if sleigh then
		sleigh:PivotTo(HolidayGames.HOME_SLEIGH)
	end
	moveTo(CFrame.new(-11, 0.1, -48))
	LocalPlayer:SetAttribute("SleighRide", nil)
	setWs("SleighState", "home")
	serverSays("Holiday", { op = "arrived", place = "home", gifts = 3 })
	advance(0.5)
	check("home: the Gifts key, with how many are waiting", dockTile("Gifts") ~= nil and dockTile("Gifts"):FindFirstChild("Count") ~= nil and dockTile("Gifts").Count.Text == "3")
	-- The gifts open at home: a screen of their own, the odds written at the foot.
	local opened = {
		{ { kind = "trove", gilt = 620 } },
		{ { kind = "gilt", gilt = 60 }, { kind = "moreGilt", gilt = 240 } },
	}
	local giftsLeft = 3
	answers.open = function(req)
		local r = table.remove(opened, 1)
		if not r then
			return { ok = false, why = "No gifts to open." }
		end
		giftsLeft -= #r
		return { ok = true, results = r, gifts = giftsLeft, n = req.n }
	end
	advance(2.2)
	check("...and the gift screen opens by itself", GiftOpening.isOpen() and textOnScreen("Gifts from the North Pole") ~= nil and textOnScreen("3 gifts to open") ~= nil)
	check("...with what a gift holds, and its odds, written at the foot (and that it's free)", textOnScreen("20–45 Gilt 70%") ~= nil and textOnScreen("500–750 Gilt 2%") ~= nil and textOnScreen("never sold") ~= nil)
	snapshot("gifts")
	check("OPEN", press("Open"))
	advance(2.6)
	check("...it shakes, the lid flies off and what was in it rises out: a trove of Gilt", textOnScreen("+620 GILT") ~= nil and textOnScreen("A trove of Gilt!") ~= nil and lastAsk("open") ~= nil and lastAsk("open").n == 1)
	snapshot("gift-reveal")
	check("...and the dock's count goes down", dockTile("Gifts") ~= nil and dockTile("Gifts").Count.Text == "2")
	advance(1)
	check("OPEN ALL", press("Open all"))
	advance(3)
	check("...the rest, each in turn, and the totals", textOnScreen("+300 GILT") ~= nil and textOnScreen("Every gift opened") ~= nil)
	check("...with the sleigh still coming: Ride again", textOnScreen("Ride again") ~= nil)
	snapshot("gifts-all")
	camera.ViewportSize = Vector2.new(390, 844)
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.5)
	snapshot("gifts-phone")
	camera.ViewportSize = DEVICE.size
	signalOf(camera, "prop:ViewportSize"):Fire()
	advance(0.5)
	press("Close")
	advance(0.8)
	check("closed: every gift opened, the Sleigh key is back", not GiftOpening.isOpen() and dockTile("Sleigh") ~= nil and dockTile("Gifts") == nil)
	Pole.close(ctx)
	left(pole)
	left(sleigh)
	openGame(nil)
	advance(0.8)
	check("Christmas over: no gifts drawn, no key", HolidayPole.count() == 0 and holidayKeys() == 0)

	-------------------------------------------------------------------------------------------
	-- Easter: the Great Egg Hunt (in the house)
	-------------------------------------------------------------------------------------------
	Eggs.open(ctx)
	local eggs = folder:FindFirstChild("Eggs")
	arrived(eggs)
	openGame("easter")
	advance(6.8)
	check("the Great Egg Hunt: painted eggs hidden round the house, drawn on this screen", HolidayEggs.left() == cfg.eggs.count and count(mine("HolidayEggs"), "Root") >= cfg.eggs.count, HolidayEggs.left())
	check("...its key shows how many are left", dockTile("Eggs") ~= nil and dockTile("Eggs").Count.Text == tostring(cfg.eggs.count))
	check("...and the card says where to look", string.find(card(), "painted eggs hidden round the house", 1, true) ~= nil, card())
	pose(eggs)
	if process.env.EXPORT_AT == "holiday-eggs" then
		for k, e in Eggs.list() do
			if k <= 6 then
				print("EGG", e.CFrame.Position, e:GetAttribute("Golden"))
			end
		end
	end
	snapshot("holiday-eggs")
	local e1 = Eggs.list()[1]
	local at = e1 and e1.CFrame.Position
	if e1 then
		e1.Parent = nil
		signalOf(eggs, "ChildRemoved"):Fire(e1)
	end
	serverSays("Holiday", { op = "egg", id = 1, by = LocalPlayer.UserId, golden = false, at = at })
	serverSays("Holiday", { op = "eggFound", golden = false, gilt = 40, left = cfg.eggs.count - 1 })
	advance(0.6)
	check("an egg found: confetti, and what it paid", textOnScreen("A painted egg") ~= nil and textOnScreen("+40 GILT") ~= nil)
	check("...one fewer on the key", dockTile("Eggs").Count.Text == tostring(cfg.eggs.count - 1))
	advance(5)
	Eggs.close(ctx)
	left(eggs)
	openGame(nil)
	advance(0.8)
	check("Easter over: the eggs are gone from this screen", HolidayEggs.left() == 0 and holidayKeys() == 0)

	-------------------------------------------------------------------------------------------
	-- St Patrick's: the luck of the Irish (no key: it's at every table)
	-------------------------------------------------------------------------------------------
	openGame("stPatrick")
	advance(6.8)
	check("St Patrick's: no key, and the card says the luck is at every table", holidayKeys() == 0 and string.find(norm(card()), norm("Luck of the Irish"), 1, true) ~= nil, card())
	openGame(nil)
	advance(0.8)
	folder:Destroy()
	invokeResults.HolidayAsk = nil
	moveTo(homeSpot)
	advance(1)
	check("no errors in the holiday games", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7b. Things side by side, long lines, and pictures every screen can draw
---------------------------------------------------------------------------------------------------
;(function()
	local errorsBefore = #errors
	-- Two things close together (the piano and the salute beside it): their cards stand in one
	-- tidy column beside the guest, the same width, never on top of each other.
	local Prompts = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Prompts")
	local made = {}
	for i, spec in { { "Play the piano", "The grand piano", "E" }, { "Salute the house", "An encore, gold confetti, fireworks", "F" } } do
		local part = Instance.new("Part")
		part.Name = "PromptThing" .. i
		part.Parent = workspace
		local p = Instance.new("ProximityPrompt")
		p.Style = roblox.Enum.ProximityPromptStyle.Custom
		p.ActionText = spec[1]
		p.ObjectText = spec[2]
		p.KeyboardKeyCode = roblox.Enum.KeyCode[spec[3]]
		p.Parent = part
		table.insert(made, p)
		services.ProximityPromptService.PromptShown:Fire(p, roblox.Enum.ProximityPromptInputType.Keyboard)
	end
	advance(0.6)
	local cards = Prompts.cards()
	local column = cards[1] and cards[1].Parent
	local sameWidth = #cards == 2 and cards[1].Size.X.Offset == cards[2].Size.X.Offset
	check("two things side by side: one column of cards, the same width, in a list (never piled up)", #cards == 2 and sameWidth and column ~= nil and column:FindFirstChildOfClass("UIListLayout") ~= nil and cards[1].Parent == cards[2].Parent, #cards)
	check("...in the screen's own layer, not floating over the things (or anyone's name)", column ~= nil and column:FindFirstAncestorOfClass("BillboardGui") == nil and column:FindFirstAncestorWhichIsA("ScreenGui") ~= nil)
	local fits = true
	for _, card in cards do
		local action = card:FindFirstChild("Action") :: any
		local object = card:FindFirstChild("Object") :: any
		local Theme = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Theme")
		local room = card.Size.X.Offset - action.Position.X.Offset - 12
		if Theme.measure(action.Text, action.TextSize, action.FontFace).X > room or Theme.measure(object.Text, object.TextSize, object.FontFace).X > room then
			fits = false
		end
	end
	check("...each card wide enough for its words", fits)
	snapshot("prompts")
	for _, p in made do
		services.ProximityPromptService.PromptHidden:Fire(p)
		p.Parent.Parent = nil
	end
	advance(0.3)
	check("walking away: the cards go", #Prompts.cards() == 0)

	-- (Build 136) A prompt at the edge of its reach blinks out and straight back (the guest edging
	-- along the boutique's shelves): its card stays where it is, the same card, with no entrance
	-- played again. (Every blink used to rebuild it at the foot of the column and spring it in, so
	-- the card under the pointer kept sliding away from it.)
	local blink = {}
	for i, spec in { { "Browse", "The Boutique's rail" }, { "Wardrobe", "Your pieces" } } do
		local part = Instance.new("Part")
		part.Name = "BlinkThing" .. i
		part.Parent = workspace
		local p = Instance.new("ProximityPrompt")
		p.Style = roblox.Enum.ProximityPromptStyle.Custom
		p.ActionText = spec[1]
		p.ObjectText = spec[2]
		p.Parent = part
		table.insert(blink, p)
		services.ProximityPromptService.PromptShown:Fire(p, roblox.Enum.ProximityPromptInputType.Keyboard)
	end
	advance(0.6)
	local function cardOf(p)
		for _, card in Prompts.cards() do
			local object = card:FindFirstChild("Object") :: any
			if object and object.Text == p.ObjectText then
				return card
			end
		end
		return nil
	end
	local firstCard, firstOrder = cardOf(blink[1]), cardOf(blink[1]) and (cardOf(blink[1]) :: any).LayoutOrder
	services.ProximityPromptService.PromptHidden:Fire(blink[1])
	advance(0.1)
	services.ProximityPromptService.PromptShown:Fire(blink[1], roblox.Enum.ProximityPromptInputType.Keyboard)
	advance(0.4)
	local again = cardOf(blink[1])
	check("Build 136: a prompt that blinks out and back keeps its very card, in its place (it used to be rebuilt and slide)", firstCard ~= nil and again == firstCard and (again :: any).LayoutOrder == firstOrder and #Prompts.cards() == 2)
	-- Gone for longer than a beat: the card goes; back again, it takes its old place at the top.
	services.ProximityPromptService.PromptHidden:Fire(blink[1])
	advance(0.4)
	check("...gone for longer than a beat, its card goes", cardOf(blink[1]) == nil and #Prompts.cards() == 1)
	services.ProximityPromptService.PromptShown:Fire(blink[1], roblox.Enum.ProximityPromptInputType.Keyboard)
	advance(0.4)
	local back, other = cardOf(blink[1]), cardOf(blink[2])
	check("...and back, it takes its old place above the one that came after it", back ~= nil and other ~= nil and (back :: any).LayoutOrder < (other :: any).LayoutOrder)
	for _, p in blink do
		services.ProximityPromptService.PromptHidden:Fire(p)
		p.Parent.Parent = nil
	end
	advance(0.3)
	check("...and walking away, every card goes", #Prompts.cards() == 0)

	-- A tap on a card works for a prompt that's held (a lift, a terminal, a safe) as for one that
	-- isn't: the card holds it the whole way (until Build 77 it let go after one frame, so a held
	-- prompt could never be finished from a phone), says HOLD on a keyboard, and fills while held.
	local promptTriggers = services.ProximityPromptService.triggered
	local held = {}
	for i, spec in { { "Go in", "Steal a Luxe", 0 }, { "Crack the safe", "The Executive's safe", 1.2 } } do
		local part = Instance.new("Part")
		part.Name = "HeldThing" .. i
		part.Parent = workspace
		local p = Instance.new("ProximityPrompt")
		p.Style = roblox.Enum.ProximityPromptStyle.Custom
		p.ActionText = spec[1]
		p.ObjectText = spec[2]
		p.HoldDuration = spec[3]
		p.KeyboardKeyCode = roblox.Enum.KeyCode.E
		p.Parent = part
		table.insert(held, p)
		services.ProximityPromptService.PromptShown:Fire(p, roblox.Enum.ProximityPromptInputType.Keyboard)
	end
	advance(0.6)
	local function cardFor(p)
		for _, card in Prompts.cards() do
			local object = card:FindFirstChild("Object") :: any
			if object and object.Text == p.ObjectText then
				return card
			end
		end
		return nil
	end
	local instant, slow = cardFor(held[1]), cardFor(held[2])
	local slowKey = slow and slow:FindFirstChild("Key") :: any
	local instantKey = instant and instant:FindFirstChild("Key") :: any
	-- (On a touch screen both say TAP: one tap holds a held one the whole way.)
	local wantSlow, wantInstant = if DEVICE.touch then "TAP" else "HOLD E", if DEVICE.touch then "TAP" else "E"
	check("a held prompt's card says so on its key (HOLD E); an instant one just E", slowKey ~= nil and slowKey.Text == wantSlow and instantKey ~= nil and instantKey.Text == wantInstant, slowKey and slowKey.Text)
	local before = #promptTriggers
	if instant then
		signalOf(instant, "Activated"):Fire()
	end
	advance(0.2)
	check("a tap on a way in: in at once", #promptTriggers == before + 1 and promptTriggers[#promptTriggers] == held[1])
	before = #promptTriggers
	if slow then
		signalOf(slow, "Activated"):Fire()
	end
	advance(0.6)
	local fill = slow and slow:FindFirstChild("HoldFill") :: any
	check("a tap on a held prompt: the card keeps holding it (not done half way)", #promptTriggers == before and fill ~= nil)
	advance(0.65)
	-- (The harness's tweens land at their end, so the gold reads full the moment the hold is.)
	check("...and it's done when the hold is, the card full of gold (a tap is enough, on any screen)", #promptTriggers == before + 1 and promptTriggers[#promptTriggers] == held[2] and fill ~= nil and fill.Size.X.Scale == 1, fill and fill.Size.X.Scale)
	advance(0.5)
	check("...then the gold drains away", fill ~= nil and fill.Size.X.Scale == 0)
	for _, p in held do
		services.ProximityPromptService.PromptHidden:Fire(p)
		p.Parent.Parent = nil
	end
	advance(0.3)

	-- The strip's lines: each capsule as wide as its words; a long line wraps to a second line in
	-- a taller capsule, never running off its edge.
	local HouseEvents = module("ReplicatedStorage", "Shared", "HouseEvents")
	local longest = {}
	for _, e in HouseEvents.List do
		if not e.holiday then
			table.insert(longest, e)
		end
	end
	table.sort(longest, function(a, b)
		return #a.line > #b.line
	end)
	local soon = workspace:GetServerTimeNow() + 900
	local ids = { longest[1].id, "goldenHour" }
	for _, id in ids do
		workspace:SetAttribute("Event_" .. id, soon)
		signalOf(workspace, "attr:Event_" .. id):Fire()
	end
	advance(1.2)
	local strip = find(playerGui, function(d)
		return d.Name == "HouseEvents" and d:IsA("Frame")
	end)
	local Theme = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Theme")
	local problems = {}
	local widths = {}
	for _, id in ids do
		local holder = strip and strip:FindFirstChild(id)
		local words = holder and holder:FindFirstChild("Words") :: any
		if not words then
			table.insert(problems, id .. ": no capsule")
			continue
		end
		local room = holder.Size.X.Offset + words.Size.X.Offset
		local wide = Theme.measure(words.Text, words.TextSize, words.FontFace).X
		if not words.TextWrapped and wide > room then
			table.insert(problems, string.format("%s: %d wide in %d", id, wide, room))
		end
		if words.TextWrapped and holder.Size.Y.Offset <= 30 then
			table.insert(problems, id .. ": wrapped in a one-line capsule")
		end
		if holder.Size.X.Offset > 500 then
			table.insert(problems, id .. ": wider than the strip")
		end
		widths[id] = holder.Size.X.Offset
	end
	check("the strip: every line whole inside its capsule (a long one on two lines)", #problems == 0, table.concat(problems, "; "))
	check("...and each capsule as wide as its words (a short line, a short capsule)", (widths.goldenHour or 999) < (widths[longest[1].id] or 0), widths.goldenHour)
	snapshot("strip-long-line")
	for _, id in ids do
		workspace:SetAttribute("Event_" .. id, nil)
		signalOf(workspace, "attr:Event_" .. id):Fire()
	end
	advance(1.2)

	-- Pictures from the emoji font only from the ones every screen has had for years (the newer
	-- ones, like the coin, come out as an empty box on some screens).
	local newer = {}
	local function scan(dir: string)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				scan(path)
			elseif string.sub(name, -5) == ".luau" then
				local text = fs.readFile(path)
				for _, cp in utf8.codes(text) do
					if (cp >= 0x1FA70 and cp <= 0x1FAFF) or (cp >= 0x1F7E0 and cp <= 0x1F7F0) or (cp >= 0x1F9A3 and cp <= 0x1F9AE) or (cp >= 0x1F9BA and cp <= 0x1F9BF) or (cp >= 0x1F9C3 and cp <= 0x1F9CF) or cp == 0x1F971 or cp == 0x1F972 or cp == 0x1F978 or cp == 0x1F979 or cp == 0x1F97B or cp == 0x1F93F or cp == 0x1F90C or cp == 0x1F90D or cp == 0x1F90E or cp == 0x1F90F or (cp >= 0x1F6D5 and cp <= 0x1F6DF) or (cp >= 0x1F6FA and cp <= 0x1F6FC) then
						table.insert(newer, path .. ": " .. utf8.char(cp))
						break
					end
				end
			end
		end
	end
	scan("src")
	check("no picture from the emoji font that some screens can't draw", #newer == 0, table.concat(newer, "; "))
	check("no errors with things side by side or long lines", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7y. The Grand Prix on this screen: at the wheel of one of the house's cars (built by the
-- server's own module), the dash and its keys, the race line, the lights, the chauffeurs, the
-- count and the result card.
---------------------------------------------------------------------------------------------------
;(function()
	local errorsBefore = #errors
	local CarDrive = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "CarDrive")
	local GrandPrix = module("ReplicatedStorage", "Shared", "GrandPrix")
	local Motorcar = module("ServerScriptService", "Server", "World", "Motorcar")
	local maison = workspace:FindFirstChild("Maison")
	local circuit = maison and maison:FindFirstChild("GrandPrix")
	local lights = circuit and circuit:FindFirstChild("Gantry") and circuit.Gantry:FindFirstChild("Lights")
	check("the Grand Prix circuit is built with the house", circuit ~= nil)
	check("...with five starting lights on the gantry", lights ~= nil and #lights:GetChildren() == 5)

	local folder = Instance.new("Folder")
	folder.Name = "GrandPrixCars"
	folder.Parent = maison or workspace
	local def = GrandPrix.CARS[2]
	local car = Motorcar.build(folder, def, GrandPrix.bay(2))
	syncPositions(car)
	local chassis = car:FindFirstChild("Chassis")
	local seat = car:FindFirstChild("DriverSeat")
	local drive = chassis:FindFirstChild("Drive")
	local steer = chassis:FindFirstChild("Steer")
	local dash = find(playerGui, function(d)
		return d.Name == "CarDash"
	end)
	local keys = find(playerGui, function(d)
		return d.Name == "CarKeys"
	end)
	check("on foot: no dash, no car keys", dash ~= nil and dash.Visible == false and keys ~= nil and keys.Visible == false)

	-- In at the wheel, parked in its bay.
	local fovBefore = camera.FieldOfView
	humanoid.SeatPart = seat
	advance(0.5)
	check("at the wheel: the dash comes up", dash.Visible == true and keys.Visible == true)
	check("...with the car's name and the speed", textOnScreen(string.upper(def.name)) ~= nil and textOnScreen("MPH") ~= nil)
	check("...and three keys: Race, Reset, Get out", textOnScreen("Race") ~= nil and textOnScreen("Reset") ~= nil and textOnScreen("Get out") ~= nil)
	check("parked: it stays put until the house hands it over", drive.VectorVelocity.Magnitude == 0)

	-- Handed over: the throttle pulls it away the way it faces.
	chassis.Anchored = false
	seat.ThrottleFloat = 1
	advance(2.5)
	local v = drive.VectorVelocity
	check("throttle: it pulls away, forward", v.Magnitude > 30 and v.Unit:Dot(chassis.CFrame.LookVector) > 0.95, v)
	check("...and the dash shows the speed", (tonumber(dash.Speed.Text) or 0) > 30, dash.Speed.Text)
	check("...the view opens a little with the speed", camera.FieldOfView > fovBefore + 2, camera.FieldOfView)
	local before = steer.CFrame.LookVector
	seat.SteerFloat = 1
	advance(0.8)
	local after = steer.CFrame.LookVector
	check("steering right turns it right", before:Cross(after).Y < -0.05, before:Cross(after))
	seat.SteerFloat = 0

	-- Off the throttle it rolls to a stop; the keys work too where the seat isn't fed.
	seat.ThrottleFloat = 0
	advance(12)
	check("off the throttle: it rolls to a stop", drive.VectorVelocity.Magnitude < 1, drive.VectorVelocity.Magnitude)
	keysDown.W = true
	advance(2)
	check("W drives it too", drive.VectorVelocity.Magnitude > 30, drive.VectorVelocity.Magnitude)

	-- Build 69: the car dressed as a race car (on this screen), the circuit dressed for the night.
	local CircuitDress = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "CircuitDress")
	local function count(root, name)
		local n = 0
		for _, d in root:GetDescendants() do
			if d.Name == name then
				n += 1
			end
		end
		return n
	end
	local number = nil
	for _, d in car:GetDescendants() do
		if d:IsA("TextLabel") and d.Text == "02" then
			number = d
		end
	end
	check("the car is dressed: haunches, stripes, its number, tailpipes, five-spoke rims", count(car, "Haunch") == 4 and count(car, "Stripe") == 4 and number ~= nil and count(car, "Tailpipe") == 2 and count(car, "Spoke") == 12, count(car, "Haunch"))
	check("...with its engine to hear, and smoke for its rear tyres", chassis:FindFirstChild("Engine") ~= nil and count(chassis, "TyreSmoke") == 2)
	check("...and every piece of it weightless and out of the way", (function()
		for _, d in car:GetDescendants() do
			if (d.Name == "Haunch" or d.Name == "Spoke" or d.Name == "Flame") and (d.CanCollide or not d.Massless) then
				return false
			end
		end
		return true
	end)())
	local dress = (workspace:FindFirstChild("MaisonLocal") or workspace):FindFirstChild("GrandPrixDress")
	check("the circuit is dressed: lights along the straights, four boost pads, barriers, boards", dress ~= nil and count(dress, "TrackLight") >= 100 and count(dress, "BoostPad") == 4 and count(dress, "Barrier") == 32 and count(dress, "Board") == 8)
	check("...a podium, flags at the line, and the Timing Tower", dress ~= nil and count(dress, "Podium") == 3 and count(dress, "Flag") == 2 and count(dress, "TimingTower") == 1)

	-- A boost pad: the surge past the car's usual top speed, felt and shown.
	local pad = GrandPrix.boostPads()[1]
	local onPad = CFrame.lookAt(pad.at + Vector3.new(0, GrandPrix.RIDE, 0), pad.at + Vector3.new(0, GrandPrix.RIDE, 0) + pad.dir)
	chassis.CFrame = onPad
	chassis.Position = onPad.Position
	check("the shared rules find the pad under the car", GrandPrix.boostAt(onPad.Position) == 1)
	local fovBeforeBoost = camera.FieldOfView
	CarDrive.step(1 / 60)
	check("over a pad: the surge", CarDrive.boosting())
	check("...BOOST on the dash, the view thrown wider", find(dash, function(d)
		return d.Name == "Boost" and d.Visible == true
	end) ~= nil and camera.FieldOfView > fovBeforeBoost + 4, camera.FieldOfView - fovBeforeBoost)
	local away = onPad * CFrame.new(0, 0, -60)
	chassis.CFrame = away
	chassis.Position = away.Position
	for _ = 1, 60 do
		CarDrive.step(1 / 60)
	end
	check("...past the car's usual top speed", drive.VectorVelocity.Magnitude > GrandPrix.CAR.top, drive.VectorVelocity.Magnitude)
	check("...the speed lines rush", find(playerGui, function(d)
		return d.Name == "SpeedLines" and d.Visible == true
	end) ~= nil)
	advance(3)
	check("...then it settles back to its own top speed", not CarDrive.boosting() and drive.VectorVelocity.Magnitude <= GrandPrix.CAR.top + 0.5, drive.VectorVelocity.Magnitude)
	check("the shared rules: a surge never outruns the server's check", GrandPrix.BOOST.top < GrandPrix.limit())
	snapshot("car-dash")

	-- Into a wall: the car really stopped, so the speed comes down with it (no pushing on).
	local fast = drive.VectorVelocity.Magnitude
	chassis.AssemblyLinearVelocity = Vector3.zero
	CarDrive.step(1 / 60)
	check("into a wall: the speed drops with the car", drive.VectorVelocity.Magnitude < fast - 20, drive.VectorVelocity.Magnitude)
	keysDown.W = nil

	-- Race: the key asks the house.
	local asked = sentOps("Race", "race")
	press("Race")
	check("Race asks the house for a race", sentOps("Race", "race") == asked + 1)

	-- The gathering.
	serverSays("Race", { op = "race", state = "gathering", id = 1, laps = 3, entrants = { LocalPlayer.DisplayName }, gatherLeft = 12, goIn = 0, startAt = 0, grid = {}, ai = {} })
	advance(0.3)
	local line = find(playerGui, function(d)
		return d.Name == "RaceLine"
	end)
	check("gathering: the race line says when it starts", line ~= nil and line.Visible == true and textOnScreen("starts in 12") ~= nil)
	check("...and the key offers to leave", textOnScreen("Leave race") ~= nil)

	-- The grid, the five lights, the count.
	local startAt = workspace:GetServerTimeNow() + 4
	local L = GrandPrix.length()
	serverSays("Race", {
		op = "race",
		state = "countdown",
		id = 1,
		laps = 3,
		entrants = { LocalPlayer.DisplayName },
		gatherLeft = 0,
		goIn = 4,
		startAt = startAt,
		grid = { { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, carId = def.id, slot = 1 } },
		ai = { { name = "Monsieur Laurent", carId = def.id, slot = 2, pace = 0.93, behind = 10 } },
	})
	advance(0.2)
	check("countdown: on the grid, watch the lights", textOnScreen("watch the lights") ~= nil)
	local chauffeurs = workspace:FindFirstChild("MaisonChauffeurs")
	local ghost = chauffeurs and chauffeurs:FindFirstChild("Chauffeur")
	check("a chauffeur's car takes its place on the grid", ghost ~= nil and ghost:FindFirstChildWhichIsA("ProximityPrompt", true) == nil)
	advance(2.6)
	local lit = 0
	for _, l in lights:GetChildren() do
		if l.Material == roblox.Enum.Material.Neon then
			lit += 1
		end
	end
	check("the lights come on one by one", lit >= 2 and lit < 5, lit)
	local countLabel = find(playerGui, function(d)
		return d.Name == "RaceCount"
	end)
	check("...with the count in the middle", countLabel ~= nil and countLabel.Visible == true and (countLabel.Text == "2" or countLabel.Text == "1"), countLabel and countLabel.Text)
	snapshot("race-count")

	-- Lights out: GO, the laps, the place.
	serverSays("Race", { op = "race", state = "racing", id = 1, laps = 3, entrants = { LocalPlayer.DisplayName }, gatherLeft = 0, goIn = 0, startAt = startAt, grid = { { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, carId = def.id, slot = 1 } }, ai = { { name = "Monsieur Laurent", carId = def.id, slot = 2, pace = 0.93, behind = 10 } } })
	advance(0.3)
	check("lights out: GO", countLabel.Visible == true and countLabel.Text == "GO")
	lit = 0
	for _, l in lights:GetChildren() do
		if l.Material == roblox.Enum.Material.Neon then
			lit += 1
		end
	end
	check("...and every light off", lit == 0, lit)
	serverSays("Race", { op = "standings", id = 1, list = { { name = "Monsieur Laurent", ai = true, place = 1, lap = 1 }, { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, place = 2, lap = 1 } } })
	advance(1.5)
	check("racing: the lap and the place along the top", textOnScreen("LAP 1/3") ~= nil and textOnScreen("2nd of 2") ~= nil)
	local RaceMusic = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "AbuseMusic")
	check("racing: driving music for the driver", RaceMusic.choose() == "race", RaceMusic.choose())
	local tower = CircuitDress.towerText()
	check("the Timing Tower shows the race live", tower[1] == "LIVE" and string.find(tower[2] or "", "Monsieur Laurent", 1, true) ~= nil and string.find(tower[2] or "", "LAP 1/3", 1, true) ~= nil, tower[1], tower[2])
	serverSays("Race", { op = "standings", id = 1, list = { { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, place = 1, lap = 1 }, { name = "Monsieur Laurent", ai = true, place = 2, lap = 1 } } })
	advance(0.3)
	check("a place won is called out", textOnScreen("INTO THE LEAD") ~= nil)
	check("the count has gone", countLabel.Visible == false)
	local p0 = ghost:FindFirstChild("Chassis").CFrame.Position
	advance(2)
	local p1 = ghost:FindFirstChild("Chassis").CFrame.Position
	check("the chauffeur drives round", (p1 - p0).Magnitude > 20, (p1 - p0).Magnitude)
	local s, off = GrandPrix.progress(p1)
	check("...on the road", math.abs(off) < GrandPrix.TRACK.width / 2, off)
	snapshot("race-line")
	serverSays("Race", { op = "lap", lap = 3, laps = 3 })
	advance(0.2)
	check("last lap: said so", textOnScreen("Last lap") ~= nil)
	serverSays("Race", { op = "home", time = 38.4 })
	advance(0.4)
	check("home: the time along the top", textOnScreen("HOME") ~= nil and textOnScreen("0:38.4") ~= nil)

	-- The result.
	serverSays("Race", { op = "yourResult", place = 1, field = 2, time = 38.4, gilt = 240 })
	serverSays("Race", { op = "race", state = "results", id = 1, laps = 3, entrants = { LocalPlayer.DisplayName }, gatherLeft = 0, goIn = 0, startAt = startAt, grid = { { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, carId = def.id, slot = 1 } }, ai = {} })
	serverSays("Race", { op = "results", id = 1, list = { { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, place = 1, time = 38.4 }, { name = "Monsieur Laurent", ai = true, place = 2, time = 39.3 } } })
	advance(0.6)
	check("the result: You won", textOnScreen("You won") ~= nil)
	check("...the prize, in Gilt", textOnScreen("+240 Gilt") ~= nil)
	check("...every driver in order, with times", textOnScreen("1st") ~= nil and textOnScreen("Monsieur Laurent") ~= nil and textOnScreen("0:39.3") ~= nil)
	check("...Race again and Close", textOnScreen("Race again") ~= nil and textOnScreen("Close") ~= nil)
	check("...and Invite a friend to race next time", textOnScreen("Invite a friend") ~= nil)
	tower = CircuitDress.towerText()
	check("the Timing Tower shows the result", tower[1] == "RESULT" and string.find(tower[2] or "", "0:38.4", 1, true) ~= nil, tower[1], tower[2])
	local podiumNames = {}
	for _, d in dress:GetDescendants() do
		if d:IsA("BillboardGui") and d.Name == "Name" and d.Enabled then
			table.insert(podiumNames, d:FindFirstChildOfClass("TextLabel").Text)
		end
	end
	check("...and the podium the first three home", #podiumNames == 2 and table.find(podiumNames, LocalPlayer.DisplayName) ~= nil, #podiumNames)
	snapshot("race-results")
	press("Close")
	advance(0.5)
	check("Close puts the card away", textOnScreen("You won") == nil)
	serverSays("Race", { op = "race", state = "idle", id = 1, laps = 3, entrants = {}, gatherLeft = 0, goIn = 0, startAt = 0, grid = {}, ai = {} })
	advance(0.4)
	check("idle: the chauffeurs go home", chauffeurs == nil or #chauffeurs:GetChildren() == 0)
	check("...and the driving music stops", RaceMusic.choose() ~= "race", RaceMusic.choose())

	-- A refusal is said plainly.
	serverSays("Race", { op = "refused", why = "Someone is already driving that car." })
	advance(0.2)
	check("a refusal is said plainly", textOnScreen("Someone is already driving that car.") ~= nil)
	check("open, at the wheel: the line says so", line.Visible == true and textOnScreen("open  ·  press Race") ~= nil)

	-- Between races: when it opens, and opening it now for everyone (Robux, the price shown).
	serverSays("Race", { op = "race", state = "idle", id = 1, laps = 3, entrants = {}, gatherLeft = 0, goIn = 0, startAt = 0, grid = {}, ai = {}, door = "closed", doorLeft = 540 })
	advance(0.4)
	check("closed: the line says when it opens", textOnScreen("opens in 9:00") ~= nil)
	check("...and so does the Race key", textOnScreen("Opens 9:00") ~= nil)
	local raceKeyButton = find(playerGui, function(d)
		return d.Name == "RaceKey"
	end)
	local racesAsked = sentOps("Race", "race")
	signalOf(raceKeyButton, "Activated"):Fire()
	check("pressing it still asks the house (who says it's closed)", sentOps("Race", "race") == racesAsked + 1)
	serverSays("Race", { op = "closed", why = "The Grand Prix opens in 9:00.", opensIn = 539.6, price = 39, held = 0 })
	advance(0.6)
	check("closed: a card says when it opens", textOnScreen("The Grand Prix is closed") ~= nil and textOnScreen("It opens again in 9:00") ~= nil)
	local openKey = find(playerGui, function(d)
		return d:IsA("TextButton") and string.find(norm(d.Text), "openthegrandprixnow", 1, true) ~= nil
	end)
	check("...and offers opening it now for everyone, its price on the key", openKey ~= nil and string.find(openKey.Text, "39", 1, true) ~= nil, openKey and openKey.Text)
	check("...or not now", textOnScreen("Not now") ~= nil)
	snapshot("race-closed")
	local opensAsked = sentOps("Race", "openNow")
	if openKey then
		signalOf(openKey, "Activated"):Fire()
	end
	advance(0.4)
	check("Open it now asks the house (the purchase window is Roblox's)", sentOps("Race", "openNow") == opensAsked + 1)
	check("...and the card steps aside", textOnScreen("The Grand Prix is closed") == nil)
	serverSays("Race", { op = "opened", closesIn = 300, gather = 50 })
	advance(0.4)
	check("opened by itself: a quiet word", textOnScreen("Get in any car on the street and press Race.") ~= nil)
	check("...and the line and key are back to Race", textOnScreen("open  ·  press Race") ~= nil and textOnScreen("Opens 9") == nil)

	-- Out of the car: the dash goes, the view comes back.
	-- (Lune can't set a reference back to nil: a seat in no car stands in for none.)
	local nowhere = Instance.new("Seat")
	nowhere.Name = "Nowhere"
	humanoid.SeatPart = nowhere
	advance(0.5)
	check("out of the car: the dash goes", dash.Visible == false and keys.Visible == false)
	check("...and the view is as it was", math.abs(camera.FieldOfView - fovBefore) < 0.01, camera.FieldOfView)
	check("...and the race line, now nothing is on", line.Visible == false)
	folder:Destroy()
	advance(4)
	check("no errors at the wheel", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7z. Admin Abuse's party: the Foyer dances to the beat (its floor, its stair, its lamps), a crew
-- of brainrots dances round the guest, the Gold Tile and the Piñata are marked for everyone, and
-- at a table the sorting screen dances; everything put back when it ends
---------------------------------------------------------------------------------------------------
;(function()
	local errorsBefore = #errors
	local Color3 = roblox.Color3
	local Enum = roblox.Enum
	-- (The house as built: its Foyer, its tiles, its stair, its lamps.)
	local maison = workspace:FindFirstChild("Maison")
	local foyer = maison and maison:FindFirstChild("Foyer")
	local tiles = {}
	local was = {}
	local stair, lamp, ceiling = nil, nil, nil
	if foyer then
		for _, d in foyer:GetChildren() do
			if d.Name == "Tile" then
				table.insert(tiles, d)
				was[d] = { d.Material, d.Color }
			elseif d.Name == "Ceiling" and not ceiling then
				ceiling = d
			end
		end
		stair = foyer:FindFirstChild("GrandStair")
		for _, d in foyer:GetDescendants() do
			if d:IsA("PointLight") and not lamp then
				lamp = d
			end
		end
	end
	check("the house's Foyer is here to dance in", foyer ~= nil and #tiles > 20 and stair ~= nil and lamp ~= nil and ceiling ~= nil, #tiles)
	local lampWas = lamp.Color
	local ceilingWas = ceiling.CFrame
	local function lit()
		local n = 0
		for _, t in tiles do
			if t.Material == Enum.Material.Neon then
				n += 1
			end
		end
		return n
	end
	local function stage()
		return workspace:FindFirstChild("AbuseParty", true)
	end
	-- Admin Abuse begins.
	workspace:SetAttribute("AbuseUntil", workspace:GetServerTimeNow() + 900)
	workspace:SetAttribute("AbuseSince", os.time())
	signalOf(workspace, "attr:AbuseUntil"):Fire()
	advance(2)
	check("Admin Abuse: the Foyer's marble lights up as a dance floor", lit() > 0 and lit() < #tiles, lit())
	local firstLit = {}
	for i, t in tiles do
		firstLit[i] = t.Material == Enum.Material.Neon
	end
	-- (Looked at beat by beat: a pattern can come round to the same tiles a few beats on.)
	local changed = false
	for _ = 1, 3 do
		advance(0.5)
		for i, t in tiles do
			if (t.Material == Enum.Material.Neon) ~= firstLit[i] then
				changed = true
			end
		end
	end
	check("...and it changes with the beat", changed)
	local nosingLit = false
	for _, n in stair:GetChildren() do
		if n.Name == "Nosing" and n.Material == Enum.Material.Neon then
			nosingLit = true
		end
	end
	check("the stair's nosings light up in a run", nosingLit)
	check("the lamps turn party colours", lamp.Color ~= lampWas)
	local dancers = 0
	for _, d in stage():GetChildren() do
		if d.Name == "Dancer" and d:FindFirstChildOfClass("BillboardGui") then
			dancers += 1
		end
	end
	check("brainrots dance: a crew round you and a conga line round the Foyer", dancers >= 4, dancers)
	check("a mirror ball under the chandelier", stage():FindFirstChild("MirrorBall") ~= nil)
	-- The Gold Tile.
	local gold = tiles[math.floor(#tiles / 2)]
	local goldAt = gold.CFrame.Position
	workspace:SetAttribute("PartyTile", goldAt)
	workspace:SetAttribute("PartyTileUntil", workspace:GetServerTimeNow() + 8)
	signalOf(workspace, "attr:PartyTile"):Fire()
	serverSays("Salute", { op = "partyTile", stage = "start", at = goldAt, seconds = 8 })
	advance(1.2)
	check("a Gold Tile: its tile turns gold", gold.Material == Enum.Material.Neon and gold.Color.R > 0.9 and gold.Color.G > 0.75)
	local mark = stage():FindFirstChild("GoldTileMarker")
	check("...with a marker over it seen through walls, counting down", mark ~= nil and mark:FindFirstChildOfClass("BillboardGui").AlwaysOnTop == true and textOnScreen("GOLD TILE") ~= nil)
	check("...and the strip at the top says where", textOnScreen("GOLD TILE  ·  in the Foyer") ~= nil)
	snapshot("party-gold-tile")
	serverSays("Salute", { op = "partyPaid", what = "tile", gilt = 120 })
	advance(0.4)
	check("standing on it: what it paid", textOnScreen("+120 Gilt. You were on it in time.") ~= nil)
	workspace:SetAttribute("PartyTile", nil)
	workspace:SetAttribute("PartyTileUntil", nil)
	signalOf(workspace, "attr:PartyTile"):Fire()
	advance(1.2)
	check("time's up: the marker goes", stage():FindFirstChild("GoldTileMarker") == nil)
	-- The Piñata.
	local pinata = Instance.new("Model")
	pinata.Name = "PartyPinata"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CFrame = CFrame.new(10, 12, 10)
	body.Parent = pinata
	pinata:SetAttribute("Hits", 0)
	pinata:SetAttribute("Needed", 40)
	pinata.Parent = workspace
	advance(1.2)
	check("the Piñata: its bar over it, seen from anywhere", body:FindFirstChild("PinataBar") ~= nil and body.PinataBar.AlwaysOnTop == true and body.PinataBar.Title.Text == "THE PIÑATA")
	pinata:SetAttribute("Hits", 10)
	advance(1.2)
	local fill = body.PinataBar.Track.Fill
	check("...filling as it's hit", math.abs(fill.Size.X.Scale - 0.25) < 0.01, fill.Size.X.Scale)
	check("...and the strip says how close it is", textOnScreen("PIÑATA  ·  in the Foyer  ·  25%") ~= nil)
	snapshot("party-pinata")
	pinata:Destroy()
	serverSays("Salute", { op = "pinata", stage = "burst", at = Vector3.new(10, 12, 10), by = "Ada", count = 3 })
	serverSays("Salute", { op = "partyPaid", what = "pinata", gilt = 200, final = true })
	advance(0.5)
	check("it bursts: the one who broke it is told", textOnScreen("+200 Gilt. You broke it open.") ~= nil)
	-- At a table, the sorting screen dances.
	serverSays("Table", { op = "seated", table = salonTable:GetAttribute("TableId"), room = "salon", mode = "room" })
	advance(2)
	local list = pieceList(6, cases)
	serverSays("Table", { op = "deal", round = 1, room = "salon", mode = "room", cases = cases, pieces = list, score = 0 })
	advance(2.5)
	local party = find(sortGui, function(d)
		return d.Name == "Party"
	end)
	local bulbs = 0
	if party then
		for _, b in party:GetChildren() do
			if b.Name == "Bulb" then
				bulbs += 1
			end
		end
	end
	check("at a table: bulbs chase round the desk like a marquee", party ~= nil and bulbs >= 12, bulbs)
	local danced = false
	for i = 1, 6 do
		local card = Sort.card(i)
		local art = card and card:FindFirstChild("Icon")
		if art and math.abs(art.Rotation) > 0.5 then
			danced = true
		end
	end
	advance(0.15)
	for i = 1, 6 do
		local card = Sort.card(i)
		local art = card and card:FindFirstChild("Icon")
		if art and math.abs(art.Rotation) > 0.5 then
			danced = true
		end
	end
	check("...and the pieces dance where they lie", danced)
	snapshot("table-party")
	serverSays("Table", { op = "left" })
	advance(2)
	-- Tips at the foot of the screen: what's on comes first.
	local Hints = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hints")
	advance(8)
	Hints.reset(0)
	advance(6)
	check("a tip at the foot of the screen says what's on (Admin Abuse's games)", textOnScreen("Admin Abuse: everything pays double. Find the Gold Tile and the Piñata in the Foyer.") ~= nil)
	snapshot("tip")
	advance(9)
	check("...and goes after a few seconds", textOnScreen("Admin Abuse: everything pays double") == nil)
	advance(30)
	check("...and not another straight after it", find(playerGui, function(d)
		return d.Name == "Tip"
	end) == nil)
	-- It ends: the house as it was.
	workspace:SetAttribute("AbuseUntil", nil)
	workspace:SetAttribute("AbuseSince", nil)
	signalOf(workspace, "attr:AbuseUntil"):Fire()
	advance(2)
	local back = true
	for _, t in tiles do
		if t.Material ~= was[t][1] or t.Color ~= was[t][2] then
			back = false
		end
	end
	check("when it ends, every tile is marble again", back)
	check("...the lamps their own colour, the ceiling in its place", lamp.Color == lampWas and (ceiling.CFrame.Position - ceilingWas.Position).Magnitude < 0.01)
	check("...and the dancers and the mirror ball gone", stage() == nil)
	check("no errors at the party", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7b. The Fortune: the plaque under the Gilt bar, the Fortune screen, the herald
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local FortuneRules = module("ReplicatedStorage", "Shared", "Fortune")
	local FortunePanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FortunePanel")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local plaque = find(playerGui, function(d)
		return d.Name == "FortunePlaque"
	end)
	local giltBar = find(playerGui, function(d)
		return d.Name == "GiltBar" and d:IsA("Frame")
	end)
	check("the Fortune plaque stands under the Gilt bar", plaque ~= nil and giltBar ~= nil and plaque.Position.Y.Offset >= giltBar.Position.Y.Offset + giltBar.Size.Y.Offset, plaque and plaque.Position.Y.Offset)
	LocalPlayer:SetAttribute("Fortune", 128400)
	LocalPlayer:SetAttribute("FortuneRank", 6)
	signalOf(LocalPlayer, "attr:Fortune"):Fire()
	signalOf(LocalPlayer, "attr:FortuneRank"):Fire()
	advance(3)
	check("it shows the server's figure, counted up to exactly (Build 122: in short, 128K)", plaque ~= nil and plaque.Row.Figure.Text == "128K", plaque and plaque.Row.Figure.Text)
	check("...and the wealth rank it stands at", plaque ~= nil and plaque.Row.Rank.Text == "TYCOON", plaque and plaque.Row.Rank.Text)
	check("...with how far through the rank along its foot", plaque ~= nil and math.abs(plaque.Track.Fill.Size.X.Scale - FortuneRules.progress(128400)) < 1e-6)
	check("it shows and hides with the Gilt bar", plaque ~= nil and giltBar ~= nil and plaque.Visible == giltBar.Visible)
	snapshot("fortune-plaque")
	-- (Build 122) A great Fortune: still short and compact (6.53M SOVEREIGN), never the width of the screen.
	LocalPlayer:SetAttribute("Fortune", 6527014)
	LocalPlayer:SetAttribute("FortuneRank", 10)
	signalOf(LocalPlayer, "attr:Fortune"):Fire()
	signalOf(LocalPlayer, "attr:FortuneRank"):Fire()
	advance(3)
	check("Build 122: a great Fortune stays short: 6.53M and SOVEREIGN", plaque ~= nil and plaque.Row.Figure.Text == "6.53M" and plaque.Row.Rank.Text == "SOVEREIGN", plaque and (plaque.Row.Figure.Text .. " " .. plaque.Row.Rank.Text))
	check("...the plaque as wide as its words and no wider", plaque ~= nil and plaque.Size.X.Offset > 60 and plaque.Size.X.Offset <= 240, plaque and plaque.Size.X.Offset)
	snapshot("fortune-plaque-great")
	LocalPlayer:SetAttribute("Fortune", 128400)
	LocalPlayer:SetAttribute("FortuneRank", 6)
	signalOf(LocalPlayer, "attr:Fortune"):Fire()
	signalOf(LocalPlayer, "attr:FortuneRank"):Fire()
	advance(3)
	-- The Fortune screen.
	invokeResults.EmpireAsk = {
		ok = true,
		total = 128400,
		earned = 120400,
		rank = 6,
		shown = true,
		hauls = 12,
		week = 30200,
		parts = { gilt = 8400, gems = 2000, collection = 31000, suite = 12000, estate = 75000 },
		boards = {
			available = true,
			here = { { userId = LocalPlayer.UserId, name = "Ada", score = 120400 }, { userId = 77, name = "Wren", score = 64000 } },
			week = { { userId = 77, name = "Wren", score = 41000 }, { userId = LocalPlayer.UserId, name = "Ada", score = 30200 } },
			all = { { userId = 91, name = "Bartholomew the Magnificent", score = 2450000 }, { userId = LocalPlayer.UserId, name = "Ada", score = 120400 } },
		},
	}
	check("the plaque opens the Fortune screen", pressNamed("FortunePlaque") and FortunePanel.isOpen())
	advance(0.6)
	check("...which asks the server for it (nothing else)", sent[#sent].remote == "EmpireAsk" and sent[#sent].message[1].op == "fortune")
	check("...the Fortune and its rank, and how far to the next", textOnScreen("128,400") ~= nil and textOnScreen("TYCOON") ~= nil and textOnScreen("121,600 more to become Baron") ~= nil)
	check("...the house's aim", textOnScreen(FortuneRules.TAGLINE) ~= nil)
	check("...what it's made of, part by part", textOnScreen("Banked in the games: hauls, chests, auctions") ~= nil and textOnScreen("75,000") ~= nil and textOnScreen("31,000") ~= nil and textOnScreen("8,400") ~= nil)
	check("...the wealthiest in this house, richest first", textOnScreen("1.  Ada") ~= nil and textOnScreen("2.  Wren") ~= nil and textOnScreen("120K") ~= nil)
	check("...and that the boards rank all of it, bought Gilt and Gems too", textOnScreen("Gilt and Gems bought with Robux count too") ~= nil)
	snapshot("fortune")
	press("All time")
	advance(0.3)
	check("All time: the long board, with long names kept on their line", textOnScreen("1.  Bartholomew the Magnificent") ~= nil and textOnScreen("2.45M") ~= nil)
	snapshot("fortune-all")
	press("Close")
	advance(0.5)
	check("Close puts it away", not FortunePanel.isOpen())
	-- The herald: a feat told to the house.
	serverSays("Empire", { op = "feat", kind = "haul", title = "A great haul", line = "carried the Crown Jewel out of Steal a Luxe", glyph = "💎", worth = 15000, name = "Wren", userId = 77, seconds = 5 })
	advance(1)
	check("a feat is told across the top: who, and what they did", textOnScreen("Wren carried the Crown Jewel out of Steal a Luxe") ~= nil and textOnScreen("A GREAT HAUL  ·  15,000") ~= nil)
	snapshot("feat")
	advance(7)
	check("...and goes after a few seconds", textOnScreen("Wren carried the Crown Jewel") == nil)
	serverSays("Empire", { op = "feat", kind = "basement", title = "The Basement beaten", line = "reached the Treasury at the foot of the Maison Basement", name = "Ada", userId = LocalPlayer.UserId, seconds = 4 })
	advance(1)
	check("your own feat says You", textOnScreen("You reached the Treasury at the foot of the Maison Basement") ~= nil)
	advance(6)
	serverSays("Empire", { op = "rank", rank = 7, name = "Baron", line = "The house asks your opinion now.", gift = "Baron's Velvet Stole" })
	advance(0.8)
	-- (Build 119) A new wealth rank is a moment: its medallion, its name in its colour, its piece.
	check("a new wealth rank is told to you, as a moment of its own", textOnScreen("A NEW WEALTH RANK") ~= nil and textOnScreen("BARON") ~= nil)
	check("...with the piece it unlocks for good", textOnScreen("Unlocked for good:  Baron's Velvet Stole") ~= nil)
	snapshot("fortune-rank")
	advance(6)
	check("...and it goes after a few seconds", textOnScreen("A NEW WEALTH RANK") == nil)
	serverSays("Empire", { op = "dethroned", name = "Wren" })
	advance(0.6)
	check("(Build 119) told when the crown of the richest guest here moves to someone else", textOnScreen("👑 The crown has moved") ~= nil and textOnScreen("Wren is the richest guest here now. Grow your Fortune to take it back.") ~= nil)
	advance(8)
	check("no errors with the Fortune", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7c. Steal a Luxe: its screen only inside, the bag, the guards, banking, the board, Stride
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local LuxePanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "LuxePanel")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local function card()
		return find(playerGui, function(d)
			return d.Name == "LuxeCard"
		end)
	end
	-- (Its screen, not its name: what to do next may well suggest playing it.)
	check("no Steal a Luxe screen in the house", card() == nil and not module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "LuxeHud").mounted())
	-- (Build 95) The card of what to do next, under the keys: in the house, not inside a game.
	local function nextCard()
		return find(playerGui, function(d)
			return d.Name == "Objective" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "MaisonHud"
		end)
	end
	local nextBefore = nextCard() ~= nil
	LocalPlayer:SetAttribute("Attraction", "luxe")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "entered", id = "luxe", hold = 6.5 })
	advance(0.5)
	-- (Build 82) Held a few seconds on arrival while the place is made ready, said plainly.
	check("arriving: held still while the place is made ready, said on a card of its own", textOnScreen("NOW ENTERING") ~= nil and textOnScreen("Security sleeps until you lift something.") ~= nil and textOnScreen("Textures and sounds") ~= nil)
	snapshot("luxe-load-in")
	advance(13)
	check("...its screen says when the place is ready (it asks the server to let go)", (function()
		for i = #sent, 1, -1 do
			if sent[i].remote == "AttractionAsk" and sent[i].message[1].op == "ready" and sent[i].message[1].id == "luxe" then
				return true
			end
		end
		return false
	end)())
	serverSays("Attraction", { op = "unheld" })
	advance(0.8)
	check("...and once let go, the card goes", textOnScreen("NOW ENTERING") == nil and find(playerGui, function(d)
		return d.Name == "MaisonLoadIn"
	end) == nil)
	check("inside, its screen is up", card() ~= nil and textOnScreen("STEAL A LUXE") ~= nil)
	do
		-- (Build 119) The Featured Piece on the card: worth double, where, and for how long.
		local PlanL = module("ReplicatedStorage", "Shared", "Luxe")
		local line = card() and card():FindFirstChild("FeaturedText", true)
		local fp = PlanL.featuredAt(os.time())
		check("(Build 119) the card says which piece is featured, worth double, and for how long", line ~= nil and string.find(line.Text, "FEATURED ×2", 1, true) ~= nil and string.find(line.Text, "%d+:%d%d$") ~= nil, line and line.Text)
		local _ = fp
	end
	check("...with how it's played, said once on the way in", textOnScreen("Steal a Luxe") ~= nil)
	check("Build 95: inside, the card of what to do next steps aside (it sat over the game's own screen on a phone)", nextBefore and nextCard() == nil, nextBefore)
	serverSays("Attraction", { op = "luxe", bag = { { id = "ring", name = "Diamond Ring", glyph = "💍", rarity = "Rare", worth = 1700, gilt = 374 }, { id = "pearls", name = "Pearl Necklace", glyph = "📿", rarity = "Common", worth = 260, gilt = 57 } }, capacity = 4, worth = 1960, gilt = 431, bonus = 0.1, wing = "The Long Gallery", watched = 0.4, chased = false, speed = 0.93, grace = false })
	advance(0.3)
	local c = card()
	check("the wing they're in", textOnScreen("THE LONG GALLERY") ~= nil)
	check("the bag: a slot for each piece it holds, two of four filled", c ~= nil and c.Bag:FindFirstChild("Slot4") ~= nil and c.Bag:FindFirstChild("Slot5") == nil and c.Bag.Slot1:FindFirstChild("Glyph") ~= nil and c.Bag.Slot3:FindFirstChild("Glyph") == nil)
	check("Build 102: the bag's exact Gilt reward, the biggest thing on the card (no Estate worth, no percentages)", textOnScreen("+431 GILT") ~= nil and textOnScreen("1,960") == nil and textOnScreen("+10% when banked") == nil and textOnScreen("2/4") ~= nil)
	check("the card stands in the bottom-left corner: under the dock down the left when there's room, beside it otherwise, never over it", c ~= nil and c.AnchorPoint == Vector2.new(0, 1) and c.Position.Y.Scale == 1 and c.Position.X.Scale == 0 and (c.Position.X.Offset >= RootM.left + 12 - 1e-6 or (c.Position.X.Offset == 16 and RootM.size().Y + c.Position.Y.Offset - c.Size.Y.Offset >= RootM.leftBottom + 10 - 1e-6)), c and c.Position)
	check("a guard noticing them, shown before he gives chase", textOnScreen("A GUARD IS NOTICING YOU") ~= nil and c ~= nil and math.abs(c.Track.Fill.Size.X.Scale - 0.4) < 1e-6)
	check("their pace with the bag", textOnScreen("PACE 93%") ~= nil)
	snapshot("luxe-hud")
	-- Build 78: the run's side jobs, the wing's alarm (and the alarm's music in a lockdown).
	local SoundM = module("StarterPlayer", "StarterPlayerScripts", "Client", "Sound")
	local goals = {
		{ id = "dropRoom", line = "Lift something in the Drop Room", gilt = 400, done = true },
		{ id = "van", line = "Get away in the garage van", gilt = 600, done = false },
		{ id = "stash", line = "Find the Secret Stash", gilt = 1500, done = false },
	}
	serverSays("Attraction", { op = "luxe", bag = { { id = "grails", name = "Grail Sneakers", glyph = "👟", rarity = "Rare", worth = 1600 } }, capacity = 4, worth = 1600, bonus = 0, wing = "The Drop Room", wingId = 4, watched = 0, chased = false, speed = 0.96, grace = false, alarm = 1, goals = goals, mass = 1, hands = 1 })
	advance(0.3)
	-- (Build 102: on a touch screen the card stays under the Gilt and the Fortune and clear of the
	-- thumbstick, so the side jobs fold to the next one still to do.)
	-- (Build 149: the trip's objective now heads the card, so a shorter screen folds the side jobs
	-- sooner; folded or not is the card's own choice, by its room.)
	local jobsFolded = card() ~= nil and find(card(), function(d)
		return d.Name == "Job2"
	end) == nil
	if DEVICE.touch or jobsFolded then
		check("the run's side jobs (folded when the card is short): how many are done, and the next one with what it pays", textOnScreen("SIDE JOBS") ~= nil and textOnScreen("1 of 3") ~= nil and textOnScreen("Get away in the garage van") ~= nil and textOnScreen("+600") ~= nil)
	else
		check("the run's side jobs, which are done, and what each pays", textOnScreen("SIDE JOBS") ~= nil and textOnScreen("1 of 3") ~= nil and textOnScreen("Lift something in the Drop Room") ~= nil and textOnScreen("Find the Secret Stash") ~= nil and textOnScreen("+1,500") ~= nil)
	end
	check("the wing on Alert, said plainly", textOnScreen("Alert: the guards are looking for you") ~= nil and SoundM.mood() == nil)
	serverSays("Attraction", { op = "luxe", bag = {}, capacity = 4, worth = 0, bonus = 0, wing = "The Drop Room", wingId = 4, watched = 0, chased = false, speed = 1, grace = false, alarm = 2, goals = goals, mass = 0, hands = 1 })
	advance(0.3)
	check("a lockdown: said plainly, and the alarm's music plays", textOnScreen("Lockdown: more guards are coming. Get out.") ~= nil and SoundM.mood() == "alarm")
	snapshot("luxe-hud-lockdown")
	serverSays("Attraction", { op = "objective", id = "van", line = "Get away in the garage van", gilt = 600 })
	advance(0.3)
	check("a side job done is told, with what it paid", textOnScreen("Get away in the garage van  ·  +600 Gilt") ~= nil)
	serverSays("Attraction", { op = "luxe", bag = {}, capacity = 4, worth = 0, bonus = 0, wing = "The Drop Room", wingId = 4, watched = 0, chased = false, speed = 1, grace = false, alarm = 0, goals = goals, mass = 0, hands = 1 })
	advance(0.3)
	check("calm again: the banner goes, the residence's own music comes back", textOnScreen("Lockdown:") == nil and textOnScreen("Alert:") == nil and SoundM.mood() == nil)
	-- (Build 82) Security asleep until a piece is lifted; lifting one wakes it.
	serverSays("Attraction", { op = "luxe", bag = {}, capacity = 4, worth = 0, bonus = 0, wing = "The Strongroom", watched = 0, chased = false, speed = 1, grace = false, awake = false })
	advance(0.3)
	check("security asleep: said on the card (look around freely)", textOnScreen("Security asleep, look around") ~= nil)
	serverSays("Attraction", { op = "woke", wing = 3, first = true, chased = true, start = 2 })
	advance(0.3)
	check("a piece lifted: security is awake, a guard is coming, said once", textOnScreen("A guard is coming after you. Get to a way out.") ~= nil and textOnScreen("Run, a guard is after you") ~= nil and textOnScreen("Security asleep") == nil)
	advance(4)
	serverSays("Attraction", { op = "luxe", bag = {}, capacity = 4, worth = 0, bonus = 0, wing = "The Strongroom", watched = 1, chased = true, speed = 1, grace = false, awake = true })
	advance(0.3)
	check("chased: run", textOnScreen("Run, a guard is after you") ~= nil)
	-- (Build 89) The lift as it happens: a card with the piece, its hold, and the security round it.
	do
		local piece = Instance.new("Model")
		piece.Name = "Piece"
		piece:SetAttribute("Piece", "codex")
		piece:SetAttribute("Rarity", "Legendary")
		piece:SetAttribute("Worth", 9800)
		local proot = Instance.new("Part")
		proot.Name = "Root"
		proot.Parent = piece
		local take = Instance.new("ProximityPrompt")
		take.Name = "Take"
		take.HoldDuration = 1
		take.Parent = proot
		piece.Parent = workspace
		local function liftCard()
			return find(playerGui, function(d)
				return d.Name == "LuxeLift"
			end)
		end
		check("no lift card until a piece is held", liftCard() ~= nil and liftCard().Visible == false)
		take:InputHoldBegin()
		advance(0.5)
		local lc = liftCard()
		check("holding a piece's Take: the card, with the piece, its grade and worth", lc ~= nil and lc.Visible and textOnScreen("The Codex of the House") ~= nil and textOnScreen("Legendary  ·  worth 9,800") ~= nil and textOnScreen("LIFTING") ~= nil)
		check("...its bar filling for exactly the hold the prompt asks", lc ~= nil and math.abs(lc.Track.Fill.Size.X.Scale - 0.5) < 0.12, lc and lc.Track.Fill.Size.X.Scale)
		check("...the security round them said (awake: a piece was lifted this trip)", textOnScreen("SECURITY AWAKE") ~= nil)
		check("...the screen's edges darkened for the moment", find(playerGui, function(d)
			return d.Name == "LiftEdges" and d.Visible == true
		end) ~= nil)
		check("Build 112: YOU'RE STEALING, and the piece's name, shouted at the foot of the screen", textOnScreen("YOU'RE STEALING") ~= nil and textOnScreen("THE CODEX OF THE HOUSE") ~= nil)
		do
			local StealCallM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "StealCall")
			local plain, gold, limited = StealCallM.style(1, 220), StealCallM.style(5, 9800), StealCallM.style(7, 25000)
			check("...the rarer and dearer the piece, the bigger, wilder and shakier the letters", plain.size < gold.size and gold.size < limited.size and plain.shake < gold.shake and gold.shake < limited.shake and limited.rainbow and limited.ghosts and not plain.ghosts)
		end
		snapshot("luxe-lift")
		take:InputHoldEnd()
		advance(0.2)
		check("let go early: said, and it's gone", textOnScreen("LET GO") ~= nil)
		advance(0.4)
		check("Build 112: ...the shout falls away too", textOnScreen("YOU'RE STEALING") == nil)
		advance(1)
		check("...a moment later, nothing on the screen", liftCard().Visible == false and find(playerGui, function(d)
			return d.Name == "LiftEdges" and d.Visible == true
		end) == nil)
		take:InputHoldBegin()
		advance(1.3)
		serverSays("Attraction", { op = "took", piece = "codex", name = "The Codex of the House", glyph = "📖", rarity = "Legendary", worth = 9800, at = Vector3.new(0, 0, 0), mass = 4 })
		advance(0.3)
		check("held all the way and the server lifts it: the card says so, with its worth", textOnScreen("LIFTED") ~= nil and textOnScreen("Legendary  ·  +9,800 to carry out") ~= nil)
		check("Build 112: ...the shout turns to STOLEN!", textOnScreen("STOLEN!") ~= nil and textOnScreen("THE CODEX OF THE HOUSE") ~= nil)
		snapshot("luxe-lifted")
		advance(2)
		check("...and then goes", liftCard().Visible == false)
		piece:Destroy()
	end
	-- (Build 119) The Featured Piece lifted: the moment says it's the featured one, worth double.
	advance(1.5)
	serverSays("Attraction", { op = "took", piece = "painting", name = "Old Master Painting", glyph = "🖼️", rarity = "Epic", worth = 6400, gilt = 1920, at = Vector3.new(0, 0, 0), mass = 9, featured = true })
	advance(0.4)
	check("(Build 119) the Featured Piece lifted is said to be the featured one", textOnScreen("⭐ FEATURED ×2: Old Master Painting") ~= nil)
	advance(3.5)
	-- (Build 89) One of the night staff wakes: said plainly, what they do.
	serverSays("Attraction", { op = "sleeper", id = 4, name = "the chauffeur", call = "guard", sent = true, wing = 5 })
	advance(0.3)
	check("a sleeper woken by a thief: who, and what they've done", textOnScreen("The chauffeur is awake") ~= nil and textOnScreen("They've sent a guard straight after you. Get to a way out.") ~= nil)
	advance(4.5)
	serverSays("Attraction", { op = "sleeper", id = 1, name = "the footman", grumble = true, wing = 1 })
	advance(0.3)
	check("...woken by an empty-handed guest: only a grumble, said so", textOnScreen("The footman is awake") ~= nil and textOnScreen("They grumble and look round. You haven't taken anything, so they don't call anyone.") ~= nil)
	advance(4)
	serverSays("Attraction", { op = "caught", lost = 1960, n = 2 })
	advance(0.3)
	check("caught: CAUGHT, what was lost, plainly (Build 102: no worth sums), and a tip", textOnScreen("CAUGHT") ~= nil and textOnScreen("The guards took back 2 pieces.") ~= nil and textOnScreen("1,960") == nil and textOnScreen("Tip:") ~= nil)
	press("Try again")
	advance(6)
	serverSays("Attraction", { op = "banked", worth = 4820, base = 4382, bonus = 0.1, gilt = 964, giltPieces = 920, giltBonus = 44, pieces = {}, brainrots = { "ladroLussuoso" }, record = true })
	advance(0.8)
	check("Build 96: a new best haul is celebrated in the middle of the screen", textOnScreen("NEW BEST HAUL!") ~= nil)
	advance(4)
	advance(1.5) -- (the Gilt counts up on the card)
	check("Build 149: banked: A RECORD HAUL, the exact Gilt, the getaway bonus said, the brainrot (after the celebration, not under it); no Estate sums", textOnScreen("A RECORD HAUL") ~= nil and textOnScreen("+964") ~= nil and textOnScreen("Includes a +44 Gilt getaway bonus") ~= nil and textOnScreen("A brainrot for your collection") ~= nil and textOnScreen("to your Estate") == nil and textOnScreen("NEW BEST HAUL!") == nil)
	advance(6)
	-- The board.
	invokeResults.AttractionAsk = {
		ok = true,
		upgrades = {
			bag = { level = 2, top = 6, now = "carries 4 pieces", nextLine = "carries 5 pieces", price = 4000 },
			quiet = { level = 1, top = 4, now = "ordinary shoes", nextLine = "guards see you 15% less far", price = 2500 },
			banker = { level = 4, top = 4, now = "+30% on everything banked" },
			hands = { level = 1, top = 4, now = "ordinary hands", nextLine = "lift 15% quicker", price = 3000 },
			stride = { level = 3, points = 120, next = 180, from = 100, faster = 7, top = 11 },
			golden = false,
			goldenGems = 150,
			hauls = 12,
			banked = 48200,
			best = 9100,
			collection = {
				rank = 3,
				rankName = "Gentleman Thief",
				nextAt = 100000,
				nextName = "Gallery Ghost",
				banked = 48200,
				wings = {
					{ wing = 1, name = "The Garden Hall", have = 6, of = 6, gilt = 2000, paid = true },
					{ wing = 2, name = "The Long Gallery", have = 3, of = 7, gilt = 5000, paid = false },
				},
			},
		},
	}
	check("Upgrades opens the board", press("Upgrades") and (advance(0.6) or true) and LuxePanel.isOpen())
	check("...which asks the server for it", sent[#sent].remote == "AttractionAsk" and sent[#sent].message[1].op == "state" and sent[#sent].message[1].id == "luxe")
	check("...every upgrade with what it does now, next, and its price", textOnScreen("A bigger bag") ~= nil and textOnScreen("Level 2 of 6") ~= nil and textOnScreen("Next: carries 5 pieces") ~= nil and textOnScreen("4,000 Gilt") ~= nil and textOnScreen("2,500 Gilt") ~= nil)
	check("...at the top, no price", textOnScreen("At its best") ~= nil and textOnScreen("Level 4 of 4") ~= nil)
	check("...and Quick hands: lifts that take less holding", textOnScreen("Quick hands") ~= nil and textOnScreen("Next: lift 15% quicker") ~= nil and textOnScreen("3,000 Gilt") ~= nil)
	-- (Build 137) Each upgrade a card: its glyph, and its level as pips, lit up to its level.
	local bagCard = find(playerGui, function(d)
		return d.Name == "Upgrade" and d:GetAttribute("Level") == 2
	end)
	local bagPips = bagCard and bagCard:FindFirstChild("Pips", true)
	check("Build 137: ...each upgrade a card with a glyph and its level as pips (the bag: 2 of 6 lit)", bagCard ~= nil and bagCard:FindFirstChild("Icon", true) ~= nil and bagPips ~= nil and #bagPips:GetChildren() == 6 and bagPips.Pip2:GetAttribute("Owned") == true and bagPips.Pip3:GetAttribute("Owned") == false)
	local speedCard = find(playerGui, function(d)
		return d.Name == "Speed" and d:FindFirstChild("Meter") ~= nil
	end)
	check("...Stride, and where to train it", textOnScreen("Speed  ·  level 3 of 11") ~= nil and textOnScreen("+7% faster in the residence") ~= nil and textOnScreen("120 of 180 points to the next level") ~= nil and textOnScreen("Train on the Lounge treadmills: a point a second") ~= nil)
	check("Build 137: ...Speed's points as a meter (120 of 100 to 180: a quarter)", speedCard ~= nil and math.abs((speedCard.Meter:GetAttribute("Share") or 0) - 0.25) < 0.01)
	check("...the golden treadmill, for its price in Gems", textOnScreen("150 Gems") ~= nil)
	local records = find(playerGui, function(d)
		return d.Name == "Records"
	end)
	local recordValues = {}
	for _, t in (if records then records:GetChildren() else {}) do
		if t:GetAttribute("Value") then
			table.insert(recordValues, t:GetAttribute("Value"))
		end
	end
	check("...and the records, as three tiles", #recordValues == 3 and table.concat(recordValues, "|") == "12|48,200|9,100" and textOnScreen("Gilt banked") ~= nil and textOnScreen("Best haul") ~= nil, table.concat(recordValues, "|"))
	check("...the Collection: the rank and what the next one takes", textOnScreen("Gentleman Thief") ~= nil and textOnScreen("48,200 of 100,000 for Gallery Ghost") ~= nil)
	local wingLong = find(playerGui, function(d)
		return d.Name == "Set2" and d:FindFirstChild("Meter") ~= nil
	end)
	check("...every wing's set: what's banked of it and its reward, or complete", textOnScreen("The Garden Hall") ~= nil and textOnScreen("6 / 6") ~= nil and textOnScreen("Set complete") ~= nil and textOnScreen("The Long Gallery") ~= nil and textOnScreen("3 / 7") ~= nil and textOnScreen("Set: +5,000 Gilt") ~= nil)
	check("Build 137: ...each wing's share as a bar (3 of 7)", wingLong ~= nil and math.abs((wingLong.Meter:GetAttribute("Share") or 0) - 3 / 7) < 0.01)
	snapshot("luxe-board")
	invokeResults.AttractionAsk = { ok = false, why = "That's 4,000 Gilt." }
	press("4,000 Gilt")
	advance(0.6)
	check("buying asks the server for the upgrade by name (never a price)", sent[#sent].remote == "AttractionAsk" and sent[#sent].message[1].act == "upgrade" and sent[#sent].message[1].what == "bag" and sent[#sent].message[1].price == nil)
	check("...and says why not when it can't", textOnScreen("That's 4,000 Gilt.") ~= nil)
	press("Close")
	advance(0.5)
	check("Close puts the board away", not LuxePanel.isOpen())
	invokeResults.AttractionAsk = { ok = true }
	press("Leave")
	advance(0.5)
	check("Leave asks to go home", sent[#sent].remote == "AttractionAsk" and sent[#sent].message[1].op == "home")
	LocalPlayer:SetAttribute("Attraction", nil)
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "left", id = "luxe", why = "home" })
	advance(0.5)
	-- (Build 113: the Hot Spot pill at the top may name Steal a Luxe while it's hot: not its screen.)
	local strayLuxe = find(playerGui, function(d)
		return (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible ~= false and string.find(string.upper(d.Text), "STEAL A LUXE", 1, true) ~= nil and d:FindFirstAncestor("HotSpotPill") == nil and d:FindFirstAncestor("Objective") == nil
	end)
	-- (Build 149: the goal card may name Steal a Luxe now: straight after a haul it's the first
	-- upgrade, "in Steal a Luxe's Upgrades". Not its screen.)
	check("out of the residence, its screen is gone at once", card() == nil and strayLuxe == nil and textOnScreen("Leave") == nil, strayLuxe and strayLuxe:GetFullName(), strayLuxe and strayLuxe.Text)
	check("Build 95: ...and back in the house, the card of what to do next is back", not nextBefore or nextCard() ~= nil)
	-- The Lounge: Stride on the treadmills, and the lectern's board.
	serverSays("Attraction", { op = "stride", level = 2, points = 61, next = 100, from = 40, golden = false })
	advance(0.3)
	check("on a treadmill, Speed counts up at the foot of the screen (Build 87: a big card, SPEED and the level, a bar, the points)", textOnScreen("SPEED  ·  LEVEL 2") ~= nil and textOnScreen("61 / 100") ~= nil)
	snapshot("luxe-stride")
	advance(3.5)
	check("...and goes when they step off", (function()
		local sc = find(playerGui, function(d)
			return d.Name == "SpeedCard"
		end)
		return sc ~= nil and sc.Visible == false
	end)())
	serverSays("Attraction", { op = "strideUp", level = 3, faster = 7 })
	advance(0.3)
	check("a new Speed level is told", textOnScreen("Speed level 3") ~= nil and textOnScreen("7% faster in Steal a Luxe") ~= nil)
	advance(4)
	invokeResults.AttractionAsk = { ok = false, why = "nope" }
	serverSays("Attraction", { op = "panel", id = "luxe" })
	advance(0.6)
	check("the lectern opens the board (and says so when it can't be read)", LuxePanel.isOpen() and textOnScreen("The board couldn't be read just now. Try again in a moment.") ~= nil)
	RootM.close()
	advance(0.5)
	check("no errors with Steal a Luxe", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7c2. (Build 89) Steal a Luxe's night staff, posed from what the server says
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local errorsBefore = #errors
	local Sleepers = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "LuxeSleepers")
	local rig = Instance.new("Model")
	rig.Name = "Sleeper_test"
	local function part(name, size, at)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(at)
		p.Parent = rig
		return p
	end
	local base = Vector3.new(500, 0, 500)
	local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1), base + Vector3.new(0, 3, 0))
	local lower = part("LowerTorso", Vector3.new(2, 0.4, 1), base + Vector3.new(0, 2.8, 0))
	local upper = part("UpperTorso", Vector3.new(2, 1.6, 1), base + Vector3.new(0, 3.8, 0))
	local head = part("Head", Vector3.new(1.2, 1.2, 1.2), base + Vector3.new(0, 5.2, 0))
	local thigh = part("LeftUpperLeg", Vector3.new(1, 1.4, 1), base + Vector3.new(-0.5, 1.9, 0))
	local shin = part("LeftLowerLeg", Vector3.new(1, 1.2, 1), base + Vector3.new(-0.5, 0.6, 0))
	local hum = Instance.new("Humanoid")
	hum.HipHeight = 2
	hum.Parent = rig
	local function motor(name, p0, p1, c0)
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = c0
		m.Parent = p1
		return m
	end
	local rootJ = motor("Root", hrp, lower, CFrame.new(0, -0.2, 0))
	motor("Waist", lower, upper, CFrame.new(0, 0.2, 0))
	local neck = motor("Neck", upper, head, CFrame.new(0, 0.8, 0))
	local hip = motor("LeftHip", lower, thigh, CFrame.new(-0.5, -0.2, 0))
	motor("LeftKnee", thigh, shin, CFrame.new(0, -0.7, 0))
	local function serverNow()
		local ok, t = pcall(function()
			return workspace:GetServerTimeNow()
		end)
		return if ok and type(t) == "number" then t else os.clock()
	end
	local function set(pose, state, ago, extra)
		rig:SetAttribute("Pose", pose)
		rig:SetAttribute("Sleep", state)
		rig:SetAttribute("SleepAt", serverNow() - ago)
		rig:SetAttribute("SleepFor", if state == "waking" then 1.6 elseif state == "dozing" then 2.4 else nil)
		rig:SetAttribute("Stir", extra and extra.stir or 0)
		rig:SetAttribute("Calling", extra and extra.calling or nil)
		rig:SetAttribute("Who", "the footman")
		Sleepers.step(nil)
	end
	local function xOf(m)
		local x = m.Transform:ToEulerAnglesXYZ()
		return math.deg(x)
	end
	rig.Parent = workspace
	CollectionService:AddTag(rig, "LuxeSleeper")
	local drops = Sleepers.measure(rig, { Root = rootJ, LeftHip = hip })
	check("how far down onto a chair, measured from the rig itself", drops ~= nil and drops.chair > 0.3 and drops.lie > 0 and drops.stool < drops.chair, drops and drops.chair)
	-- (The harness keeps attributes less precisely than Roblox: at this server clock, about 1.79
	-- billion, a "SleepAt" can come back a minute out. For these poses the clock runs small.)
	SERVER_BASE = 1000
	set("chair", "asleep", 0)
	check("asleep in an armchair: sat down (thighs out), let down onto the seat, chin on the chest", math.abs(xOf(hip) - 90) < 2 and rootJ.Transform.Position.Y < -0.3 and xOf(neck) < -20, xOf(hip), rootJ.Transform.Position.Y)
	local mark = head:FindFirstChild("SleepMark")
	check("...z z z over their head", mark ~= nil and mark.Mark.Text == "z z z")
	set("chair", "stirring", 1, { stir = 0.8 })
	local _, y1 = neck.Transform:ToEulerAnglesXYZ()
	set("chair", "stirring", 2, { stir = 0.8 })
	local _, y2 = neck.Transform:ToEulerAnglesXYZ()
	check("stirring: restless, the head turning (the z z z amber)", math.abs(y1 - y2) > math.rad(3) and mark.Mark.TextColor3.G < 0.85)
	check("...and the HUD can say who stirs near the guest", Sleepers.restless(base + Vector3.new(3, 3, 0), 20) == "the footman" and Sleepers.restless(base + Vector3.new(60, 3, 0), 20) == nil)
	set("chair", "waking", 0.4)
	check("waking: still sitting a moment, sitting up, the arms going up to stretch", math.abs(xOf(hip) - 90) < 2 and xOf(neck) > -20, string.format("hip %.1f neck %.1f", xOf(hip), xOf(neck)))
	set("chair", "waking", 1.5)
	check("...then nearly on their feet", xOf(hip) < 20 and xOf(hip) >= 0 and rootJ.Transform.Position.Y > -0.2, xOf(hip))
	set("chair", "awake", 3, { calling = "bell" })
	check("awake: standing, looking round", math.abs(xOf(hip)) < 1 and math.abs(rootJ.Transform.Position.Y) < 1e-3)
	check("...calling for the guards: a bell over their head", mark.Mark.Text == "🔔")
	set("chair", "dozing", 1.2)
	check("dozing: on the way back down", xOf(hip) > 20 and xOf(hip) < 80, xOf(hip))
	set("bed", "asleep", 0)
	check("in bed: on their back (tipped back a quarter turn), let down onto the mattress", math.abs(xOf(rootJ) - 90) < 2 and math.abs(xOf(hip)) < 1)
	set("bed", "awake", 2)
	check("...woken: sat up in bed, legs out along it", math.abs(xOf(rootJ)) < 1 and math.abs(xOf(hip) - 90) < 2)
	rig:Destroy()
	SERVER_BASE = 1790000000
	Sleepers.step(nil)
	check("no errors with the night staff", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7c3. (Build 90) The guiding hand round the screen: the Fortune, the Play key, the level, a Boost
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local errorsBefore = #errors
	local HandHints = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HandHints")
	local GuideHandM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GuideHand")
	local Plaque = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FortunePlaque")
	local HudM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hud")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local MenuM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "MenuPanel")
	local Voice = module("ReplicatedStorage", "Shared", "Voice")
	local Directory = module("ReplicatedStorage", "Shared", "Directory")
	RootM.close()
	GuideHandM.clear()
	advance(0.5)
	local ids = {}
	for _, h in HandHints.list() do
		ids[h.id] = true
	end
	check("Build 90: the hand's hints: the Fortune, the Play key, the level, a Boost, each a note the server keeps", ids.hint_fortune and ids.hint_play and ids.hint_level and ids.hint_boost and Directory.isGuide("hint_fortune") and Directory.isGuide("hint_boost"))
	local busyWas = HandHints.isBusy
	HandHints.isBusy = function()
		return false
	end
	local gapWas = HandHints.GAP
	HandHints.GAP = 1
	invokeResults.AttractionAsk = { ok = true, first = true }
	local sentBefore = #sent
	HandHints.offer({ "hint_fortune" })
	advance(1)
	check("...for a guest new to it: the hand at the Fortune, with what it is", GuideHandM.active() and GuideHandM.target() == Plaque.target() and textOnScreen(string.upper(Voice.GuideHand.fortune.title)) ~= nil and textOnScreen(Voice.GuideHand.fortune.line) ~= nil)
	snapshot("hand-fortune")
	press("Got it")
	advance(0.5)
	local notedIt = false
	for i = sentBefore + 1, #sent do
		local m = sent[i]
		if m.remote == "AttractionAsk" and type(m.message[1]) == "table" and m.message[1].what == "hint_fortune" and m.message[1].peek == nil then
			notedIt = true
		end
	end
	check("...Got it: gone, and noted in the guest's record (the server's note, once)", not GuideHandM.active() and notedIt)
	advance(2)
	invokeResults.AttractionAsk = { ok = true, first = false }
	HandHints.offer({ "hint_play" })
	advance(1)
	check("one already seen through (the server says so): never shown again", not GuideHandM.active())
	advance(1)
	HandHints.replay()
	advance(1)
	check("Show me round, from the Menu: the hand again, nothing noted", GuideHandM.active() and GuideHandM.target() == Plaque.target())
	press("Got it")
	advance(2)
	check("...then the next: the Play key", GuideHandM.active() and GuideHandM.target() == HudM.playTarget())
	press("Got it")
	advance(2)
	GuideHandM.clear()
	local tile = false
	for _, t in MenuM.tiles do
		if t.id == "showRound" and t.title == Voice.GuideHand.menuTitle then
			tile = true
		end
	end
	check("...the Menu has it, for any guest", tile)
	HandHints.stop()
	advance(4)
	check("...and a stop ends the sequence: nothing more points", not GuideHandM.active() and not HandHints.running())
	HandHints.isBusy, HandHints.GAP = busyWas, gapWas
	invokeResults.AttractionAsk = nil
	check("no errors with the hand's hints", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7c4. (Build 91) The Hourly Drop in the Foyer: its sign, the case coming down, its lid lifting
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local errorsBefore = #errors
	local View = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "HourlyDropView")
	local Plan = module("ReplicatedStorage", "Shared", "HourlyDrop")
	-- The sign's words, by the clock (an hour's case: down for its first fifteen minutes).
	local base = 497300 * 3600
	local w = View.words(base + 20, true, nil, nil, "courierSeal", "midnightRibbon", false, {})
	check("the sign while the case is down: how long it stays, by the clock, and the hour's piece", w.time == "14:40" and string.find(w.timeWord, "GOES IN", 1, true) ~= nil and string.find(w.piece, "This hour: The Courier's Seal", 1, true) ~= nil and w.state == "Open it for Gilt and the piece", w.time)
	w = View.words(base + 1000, false, nil, nil, "courierSeal", "midnightRibbon", false, {})
	check("...and after it: how long to the next, and what's in it", w.time == "43:20" and string.find(w.timeWord, "NEXT CASE", 1, true) ~= nil and string.find(w.piece, "Next: The Midnight Ribbon", 1, true) ~= nil, w.time)
	w = View.words(base + 20, true, nil, nil, "courierSeal", "midnightRibbon", true, { courierSeal = true })
	check("...opened: it says so, and when the next comes", string.find(w.state, "Opened", 1, true) ~= nil and string.find(w.state, "top of the hour", 1, true) ~= nil)
	w = View.words(base + 20, true, nil, nil, "courierSeal", "midnightRibbon", false, { courierSeal = true })
	check("...the piece already held: Gilt only, said plainly", string.find(w.state, "already yours", 1, true) ~= nil)
	-- The plinth and the case, as the server builds them.
	local m = Instance.new("Model")
	m.Name = "HourlyDrop"
	local top = Instance.new("Part")
	top.Name = "Top"
	top.Anchored = true
	top.CFrame = CFrame.new(-24, 9.5, 62)
	top.Parent = m
	local at = Instance.new("Attachment")
	at.Name = "SignAt"
	at.Parent = top
	local function makeCase()
		local c = Instance.new("Model")
		c.Name = "Case"
		local body = Instance.new("Part")
		body.Name = "Body"
		body.Anchored = true
		body.Size = Vector3.new(3.4, 1.4, 2.3)
		body.CFrame = CFrame.new(-24, 10.5, 62)
		body.Parent = c
		local lid = Instance.new("Part")
		lid.Name = "Lid"
		lid.Anchored = true
		lid.Size = Vector3.new(3.46, 0.34, 2.36)
		lid.CFrame = body.CFrame * CFrame.new(0, 0.87, 0)
		lid:SetAttribute("Hinge", body.CFrame * CFrame.new(0, 0.7, 1.18))
		lid.Parent = c
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Transparency = 1
		glow.Anchored = true
		glow.CFrame = body.CFrame
		glow.Parent = c
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "OpenPrompt"
		prompt.Parent = body
		c.PrimaryPart = body
		return c
	end
	workspace:SetAttribute("DropOpen", true)
	workspace:SetAttribute("DropPiece", "courierSeal")
	workspace:SetAttribute("DropNextPiece", "midnightRibbon")
	m.Parent = workspace
	signalOf(workspace, "ChildAdded"):Fire(m)
	advance(1)
	local case = makeCase()
	case.Parent = m
	signalOf(m, "ChildAdded"):Fire(case)
	advance(0.4)
	local body = case.PrimaryPart
	check("on the hour the case comes down from high over the plinth, in a shaft of light", View.mine().case == true and body.CFrame.Position.Y > 10.5 + 8 and workspace:FindFirstChild("DropShaft") ~= nil, body.CFrame.Position.Y)
	advance(3)
	check("...and settles on it, turning slowly, breathing (never far from where the server put it)", math.abs(body.CFrame.Position.Y - 10.5) < 0.6 and (body.CFrame.Position - Vector3.new(-24, 10.5, 62)).Magnitude < 0.7, body.CFrame.Position)
	advance(1.5)
	check("...the shaft of light gone once it's down", workspace:FindFirstChild("DropShaft") == nil)
	check("the sign over the plinth: THE HOURLY DROP, the hour's piece", View.mine().sign == true and textOnScreen("THE HOURLY DROP") ~= nil and textOnScreen("This hour: The Courier's Seal") ~= nil)
	local lid = case:FindFirstChild("Lid")
	local closedUp = lid.CFrame.UpVector:Dot(body.CFrame.UpVector)
	serverSays("Salute", { op = "hourlyDrop", stage = "opened", paid = 250, piece = "courierSeal", new = true, count = 1, have = { courierSeal = true } })
	advance(1.4)
	check("opened (the server said): its lid lifts on this screen, light pours out", View.mine().lidOpen == true and closedUp > 0.99 and lid.CFrame.UpVector:Dot(body.CFrame.UpVector) < 0.2 and case.Glow.Transparency < 0.5, lid.CFrame.UpVector:Dot(body.CFrame.UpVector))
	check("...its prompt gone for this guest", body.OpenPrompt.Enabled == false)
	check("...and what it gave, in a quiet line", textOnScreen("+250 Gilt, and The Courier's Seal for your collection.") ~= nil)
	check("...the sign says it's opened", textOnScreen("Opened") ~= nil)
	-- The case goes at a quarter past.
	workspace:SetAttribute("DropOpen", false)
	case.Parent = nil
	signalOf(m, "ChildRemoved"):Fire(case)
	advance(1)
	check("when the case goes, the sign counts to the next", View.mine().case == false and textOnScreen("THE NEXT CASE COMES DOWN IN") ~= nil and textOnScreen("Next: The Midnight Ribbon") ~= nil)
	-- The next hour's case: a new one, not opened yet.
	serverSays("Salute", { op = "hourlyDrop", stage = "down", hour = Plan.hourOf(workspace:GetServerTimeNow()) + 1, piece = "midnightRibbon", closes = 0 })
	advance(0.5)
	check("a quiet line when the next case comes down: what's in it, for how long", textOnScreen("The courier's case is down in the Foyer: The Midnight Ribbon inside, for 15 minutes.") ~= nil)
	m:Destroy()
	advance(4)
	check("no errors with the Hourly Drop", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7c5. (Build 93) Showtime's call: a card at the top as a Ballroom party game is called, its real
-- time left, and a key straight there
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local errorsBefore = #errors
	local Banner = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "ShowtimeBanner")
	local SPlan = module("ReplicatedStorage", "Shared", "Showtime")
	local t = workspace:GetServerTimeNow()
	local slot = SPlan.slotOf(t)
	if t >= SPlan.closesAt(slot) then
		slot += 1
	end
	while SPlan.gameOf(slot).kind ~= "trivia" do
		slot += 1
	end
	local taken = 0
	local takeWas = Banner.take
	Banner.take = function()
		taken += 1
	end
	workspace:SetAttribute("ShowtimeSlot", slot)
	workspace:SetAttribute("ShowtimeGame", "trivia")
	workspace:SetAttribute("ShowtimeOpen", true)
	signalOf(workspace, "attr:ShowtimeOpen"):Fire()
	advance(1.2)
	check("Showtime: a card names the game it's called, where, and what a round pays", textOnScreen("Luxury Trivia") ~= nil and textOnScreen("the Salon of Wits") ~= nil and textOnScreen("+" .. tostring(Config.data.Showtime.gilt) .. " Gilt, once") ~= nil)
	check("...how long it has left, by the server's clock", textOnScreen("SHOWTIME  ·  CLOSES IN") ~= nil)
	snapshot("showtime")
	-- (Its own key: the card of what to do next has a Take me there of its own.)
	local takeKey
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Key_Take me there" then
			local p = d.Parent
			while p and p.Name ~= "ShowtimeBanner" do
				p = p.Parent
			end
			if p then
				takeKey = d
			end
		end
	end
	check("...and a key that takes the guest there", takeKey ~= nil)
	if takeKey then
		signalOf(takeKey, "Activated"):Fire()
	end
	advance(0.3)
	check("...which sends them on its way, and the card goes", taken == 1 and textOnScreen("SHOWTIME  ·  CLOSES IN") == nil)
	signalOf(workspace, "attr:ShowtimeOpen"):Fire()
	advance(0.5)
	check("once each Showtime: it doesn't come back for the same one", textOnScreen("SHOWTIME  ·  CLOSES IN") == nil)
	workspace:SetAttribute("ShowtimeOpen", false)
	signalOf(workspace, "attr:ShowtimeOpen"):Fire()
	Banner.take = takeWas
	advance(0.5)
	check("no errors with Showtime's call", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7d. The Maison Basement: its screen only inside, the clock, checkpoints and falls, the skip (its
-- cost said before anything is spent), the Treasury, the best times, the machinery moving
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local BasementHud = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "BasementHud")
	local BasementPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "BasementPanel")
	local Motion = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "BasementMotion")
	local Plan = module("ReplicatedStorage", "Shared", "Basement")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local clockAt = 5000
	BasementHud.now = function()
		return clockAt
	end
	check("no Basement screen in the house", not BasementHud.mounted())
	LocalPlayer:SetAttribute("Attraction", "basement")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "entered", id = "basement" })
	serverSays("Attraction", { op = "basement", checkpoint = 4, stage = 5, stageName = "The Pipes", zone = "The Boiler Room", started = 4917.5, assisted = false, falls = 2, best = 205.5, done = false, skips = 0, skipGems = 85, skipNeed = 2, skipOnSale = true })
	advance(0.4)
	check("inside, its screen is up: the stage and its part", textOnScreen("THE MAISON BASEMENT") ~= nil and textOnScreen("Stage 5 of 32  ·  The Pipes") ~= nil and textOnScreen("THE BOILER ROOM") ~= nil)
	check("...no running clock on the screen (hard to read mid-jump: the time is told at the Treasury)", textOnScreen("1:22.50") == nil)
	check("...the best time and the falls", textOnScreen("BEST 3:25.50") ~= nil and textOnScreen("FALLS 2") ~= nil)
	snapshot("basement-hud")
	serverSays("Attraction", { op = "checkpoint", n = 5, gilt = 40, purse = 0, zone = "The Boiler Room", skipped = false })
	advance(0.3)
	check("a checkpoint: its number and its Gilt", textOnScreen("Checkpoint 5") ~= nil and textOnScreen("+40 Gilt") ~= nil)
	advance(3)
	serverSays("Attraction", { op = "checkpoint", n = 8, gilt = 55, purse = 1500, zone = "The Boiler Room", skipped = false })
	advance(0.3)
	check("Build 102: a part's end: its exact Gilt, no Estate sums", textOnScreen("The Boiler Room, done") ~= nil and textOnScreen("+55 Gilt  ·  checkpoint 8") ~= nil and textOnScreen("to your Estate") == nil)
	check("Build 103: ...as a moment in the middle of the screen, not a corner notice", find(playerGui, function(d)
		return d.Name == "Moment" and d.Parent ~= nil and d.Parent.Name == "MaisonMoments"
	end) ~= nil and textOnScreen("THE BASEMENT  ·  CHECKPOINT 8") ~= nil)
	advance(1)
	snapshot("basement-moment")
	advance(4)
	serverSays("Attraction", { op = "fell", why = "steam", checkpoint = 8 })
	advance(0.3)
	check("a fall: back to the checkpoint, and why", textOnScreen("Back to checkpoint 8") ~= nil and textOnScreen("The steam caught you.") ~= nil)
	advance(3)
	check("Skip a stage says what it does and costs before anything is spent", press("Skip a stage") and (advance(0.5) or true) and textOnScreen("On to the next checkpoint. A skipped run isn't timed for the boards, but the stage you skip still pays a little Gilt. The Treasury itself can't be skipped to.") ~= nil and textOnScreen("85 Gems") ~= nil and textOnScreen("Buy a skip") ~= nil)
	check("...this stage's own Gems price, which rises with every stage; one skip is one stage", textOnScreen("The deeper the stage, the more Gems it costs.") ~= nil and textOnScreen("Each skip bought is one stage, at any depth.") ~= nil and textOnScreen("85 Gems") ~= nil)
	snapshot("basement-skip")
	local sentBefore = #sent
	press("Cancel")
	advance(0.4)
	check("Cancel spends nothing", #sent == sentBefore and textOnScreen("85 Gems") == nil)
	invokeResults.AttractionAsk = { ok = false, why = "That's 85 Gems." }
	press("Skip a stage")
	advance(0.4)
	press("85 Gems")
	advance(0.5)
	check("for Gems: asks the server to skip, by Gems (never a price)", sent[#sent].remote == "AttractionAsk" and sent[#sent].message[1].act == "skip" and sent[#sent].message[1].what == "gems" and sent[#sent].message[1].price == nil)
	check("...and says why not when it can't", textOnScreen("That's 85 Gems.") ~= nil)
	advance(3)
	serverSays("Attraction", { op = "treasury", seconds = 198.25, timed = true, record = true, weekRecord = true, best = 198.25, chest = 400, brainrot = "topoTesoriere", first = true, falls = 3 })
	advance(0.3)
	check("the Treasury: the time, a new best, the chest's Gilt and the brainrot", textOnScreen("The Treasury  ·  3:18.25") ~= nil and textOnScreen("A new best time.  ·  +400 Gilt from the chest  ·  Topo Tesoriere for your collection") ~= nil)
	snapshot("basement-treasury")
	advance(6)
	-- The machinery, by the server's clock: a piston and a sinking tile of the course.
	local moverIndex, tileIndex
	for i, e in Plan.Elements do
		if e.kind == "mover" and not moverIndex then
			moverIndex = i
		elseif e.kind == "vanish" and not tileIndex then
			tileIndex = i
		end
	end
	local piston = Instance.new("Part")
	piston:SetAttribute("Element", moverIndex)
	piston.Parent = workspace
	CollectionService:AddTag(piston, "BasementMover")
	local tile = Instance.new("Part")
	tile:SetAttribute("Element", tileIndex)
	tile.Parent = workspace
	CollectionService:AddTag(tile, "BasementVanish")
	local te = Plan.Elements[tileIndex]
	local goneAt = 1234.5
	while Plan.solid(te, goneAt) do
		goneAt += 0.05
	end
	Motion.apply(goneAt)
	check("a sinking tile, when it's gone, can't be stood on (and can't be seen)", tile.CanCollide == false and tile.Transparency == 1)
	Motion.apply(1234.5)
	local moved = #CollectionService:GetTagged("BasementMover") > 0
	for _, part in CollectionService:GetTagged("BasementMover") do
		local e = Plan.Elements[part:GetAttribute("Element")]
		local at = Plan.moverAt(e, 1234.5)
		if (part.CFrame.Position - (module("ReplicatedStorage", "Shared", "Attractions").origin("basement") + at)).Magnitude > 1e-3 then
			moved = false
		end
	end
	check("the pistons stand where the server's clock says", moved)
	-- Build 78: the run's course decides the machinery's pace, which pieces are here, and the light.
	local crushIndex
	for i, e in Plan.Elements do
		if e.kind == "crusher" and not crushIndex then
			crushIndex = i
		end
	end
	local crusher = Instance.new("Part")
	crusher:SetAttribute("Element", crushIndex)
	crusher.Parent = workspace
	CollectionService:AddTag(crusher, "BasementCrusher")
	local ce = Plan.Elements[crushIndex]
	local was = crusher.CFrame
	Motion.apply(1234.5, 1)
	check("on another course, the Gauntlet's crusher stays still", crusher.CFrame == was)
	local downT = 1234.5
	while not Plan.burning(ce, Plan.paced(4, downT)) do
		downT += 0.05
	end
	Motion.apply(downT, 4)
	local o = module("ReplicatedStorage", "Shared", "Attractions").origin("basement")
	check("on the Gauntlet, the crusher comes down when the server's clock says", math.abs(crusher.CFrame.Position.Y - (o.Y + ce.at.Y - ce.size.Y / 2 + 1.2)) < 1e-3)
	local holder = Instance.new("Model")
	holder:SetAttribute("Variant", 4)
	holder.Parent = workspace
	CollectionService:AddTag(holder, "BasementVariant")
	local ledge = Instance.new("Part")
	ledge.Transparency = 0
	ledge.CanCollide = true
	ledge.Parent = holder
	local guide = Instance.new("Part")
	guide.Transparency = 1
	guide.Parent = workspace
	CollectionService:AddTag(guide, "BasementGuide")
	Motion.dress(1)
	check("another course's own pieces aren't here on this screen (not seen, not stood on)", ledge.Transparency == 1 and ledge.CanCollide == false and guide.Transparency == 1)
	Motion.dress(4)
	check("...and its own course's are", ledge.Transparency == 0 and ledge.CanCollide == true)
	Motion.dress(3)
	check("in Blackout every edge glows", guide.Transparency < 0.5)
	Motion.dress(1)
	serverSays("Attraction", { op = "basement", checkpoint = 4, stage = 5, stageName = "The Pipes", zone = "The Boiler Room", started = 4917.5, assisted = false, falls = 2, best = 205.5, done = false, skips = 0, skipGems = 85, skipNeed = 2, skipOnSale = true, course = "The Gauntlet", courseId = "gauntlet", variant = 4, upNow = "The Gauntlet", turnsAt = 5192, nextCourse = "The House Course", secrets = 3, secretsOf = 8, secretIds = { "trussKey" } })
	advance(0.3)
	check("the course the run is on, and when the course turns next (and to what)", textOnScreen("● THE GAUNTLET  ·  NEXT: THE HOUSE COURSE IN 3:12") ~= nil)
	check("...the secrets found so far", textOnScreen("SECRETS 3 / 8") ~= nil)
	check("...and the ones found aren't shown again on this screen", Motion.found.trussKey == true)
	snapshot("basement-course")
	serverSays("Attraction", { op = "basement", checkpoint = 4, stage = 5, stageName = "The Pipes", zone = "The Boiler Room", started = 4917.5, assisted = false, falls = 2, best = 205.5, done = false, skips = 0, skipGems = 85, skipNeed = 2, skipOnSale = true, course = "The Gauntlet", courseId = "gauntlet", variant = 4, upNow = "The House Course", turnsAt = 5492, nextCourse = "Double Time", secrets = 3, secretsOf = 8, secretIds = {} })
	advance(0.3)
	check("once the course has turned, a run under way says it keeps its own", textOnScreen("● THE GAUNTLET  ·  YOUR RUN KEEPS IT  ·  UP NOW: THE HOUSE COURSE") ~= nil)
	serverSays("Attraction", { op = "course", soon = "Blackout", line = "The lights are down and every edge glows.", seconds = 30 })
	advance(0.3)
	check("a turn coming is told", textOnScreen("The course turns in 30 seconds") ~= nil and textOnScreen("Next: Blackout.") ~= nil)
	advance(4.5)
	serverSays("Attraction", { op = "secret", id = "goldLeaf", name = "A Gold Leaf", gilt = 300, found = 4, of = 8 })
	advance(0.3)
	check("a secret found: what it is, its Gilt, how many of eight", textOnScreen("A secret: A Gold Leaf") ~= nil and textOnScreen("+300 Gilt  ·  4 of 8 found") ~= nil and Motion.found.goldLeaf == true)
	advance(4.5)
	serverSays("Attraction", { op = "fell", why = "crusher", checkpoint = 1 })
	advance(0.3)
	check("a crusher's catch, said plainly", textOnScreen("A crusher caught you.") ~= nil)
	advance(3)
	LocalPlayer:SetAttribute("Attraction", nil)
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	advance(0.5)
	check("out of the Basement, its screen is gone at once", textOnScreen("THE MAISON BASEMENT") == nil and textOnScreen("Skip a stage") == nil)
	-- The best times.
	invokeResults.AttractionAsk = { ok = true, which = "all", entries = { { userId = 888, name = "Wren", score = 150 }, { userId = LocalPlayer.UserId, name = "Ada", score = 198.25 } }, available = true, best = 198.25, weekBest = 198.25 }
	serverSays("Attraction", { op = "panel", id = "basement" })
	advance(0.6)
	check("the lectern opens the best times, fastest first, with your own best", BasementPanel.isOpen() and textOnScreen("1.  Wren") ~= nil and textOnScreen("2:30.00") ~= nil and textOnScreen("Your best: 3:18.25") ~= nil)
	snapshot("basement-board")
	invokeResults.AttractionAsk = { ok = true, which = "friends", entries = {}, available = true }
	press("Friends")
	advance(0.6)
	check("...and among friends", sent[#sent].message[1].what == "friends" and textOnScreen("None of your friends has a time yet.") ~= nil)
	RootM.close()
	advance(0.5)
	check("no errors with the Maison Basement", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7e. (Build 115) The Executive Suite's hourly heist on this screen: the call when joining opens
-- (once, never repeated, the pill with its clock), the Quartermaster's board (tonight's heist and
-- the Stealth Toolkit, the server's prices and levels), and inside: the lift, the clue tracker and
-- the code's slots, the camera meter, an alarm, a tag, the keypad (checked by the server), his
-- treasury, the surprise, the showdown's objectives, and the report (which outlives the screen).
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local ExecutiveHud = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "ExecutiveHud")
	local ExecutivePanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "ExecutivePanel")
	local HeistBoard = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HeistBoard")
	local HeistResults = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HeistResults")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local Plan = module("ReplicatedStorage", "Shared", "Executive")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local T0 = workspace:GetServerTimeNow()
	-- The call: once, when joining opens.
	workspace:SetAttribute("HeistStart", T0 + 300)
	workspace:SetAttribute("HeistJoined", 7)
	workspace:SetAttribute("HeistCapacity", 20)
	workspace:SetAttribute("HeistOpen", true)
	signalOf(workspace, "attr:HeistOpen"):Fire()
	advance(1.2)
	-- (Its title counts down from the heist's real start: "opens in N minutes", N by the clock.)
	check("joining opens: the call at the top of the screen", HeistBoard.card() ~= nil and find(HeistBoard.card(), function(d)
		return d:IsA("TextLabel") and d.Name == "Title" and string.match(d.Text, "^The Executive Suite opens in [4-6] minutes$") ~= nil
	end) ~= nil and textOnScreen("Take me there") ~= nil and textOnScreen("Later") ~= nil)
	check("...and the pill with its clock and how many are in", HeistBoard.pill() ~= nil and textOnScreen("7 / 20 IN") ~= nil)
	snapshot("heist-call")
	local taken = false
	local takeWas = HeistBoard.take
	HeistBoard.take = function()
		taken = true
	end
	local bannerKey = HeistBoard.card() and find(HeistBoard.card(), function(d)
		return d:IsA("TextButton") and d.Name == "Key_Take me there"
	end)
	if bannerKey then
		signalOf(bannerKey, "Activated"):Fire()
	end
	advance(0.3)
	check("Take me there: on the way, the card put away", taken and HeistBoard.card() == nil)
	HeistBoard.take = takeWas
	signalOf(workspace, "attr:HeistOpen"):Fire()
	advance(0.5)
	check("...and never called twice for the same heist", HeistBoard.card() == nil)
	-- The Quartermaster's board.
	LocalPlayer:SetAttribute("Gilt", 1537580)
	invokeResults.AttractionAsk = { ok = true, toolkit = { veil = 1, decoy = 0, recovery = 3, compass = 0, warning = 0, mirror = 0 } }
	serverSays("Attraction", { op = "panel", id = "executive" })
	advance(0.8)
	check("the Quartermaster's board: tonight's heist and the Stealth Toolkit", ExecutivePanel.isOpen() and textOnScreen("Tonight's heist") ~= nil and textOnScreen("The Stealth Toolkit") ~= nil and textOnScreen("Join the heist") ~= nil)
	check("...each tool: what it does at each level, its level, its exact next price (or owned · max)", textOnScreen("Upgrade · 900,000") ~= nil and textOnScreen("Buy · 450,000") ~= nil and textOnScreen("Owned · max") ~= nil and textOnScreen("more time unseen") ~= nil)
	-- (Build 137) Its three levels as pills: lit where owned.
	local veil = find(playerGui, function(d)
		return d.Name == "Tool_veil"
	end)
	local pills = veil and veil:FindFirstChild("Level")
	check("...its levels as three pills, each its figure, lit where owned (Shadow Veil: level 1 of 3)", pills ~= nil and pills:GetAttribute("Level") == 1 and pills.Pip1.Text == "+25%" and pills.Pip1:GetAttribute("Owned") == true and pills.Pip2.Text == "+50%" and pills.Pip2:GetAttribute("Owned") == false and pills.Pip3.Text == "+75%")
	check("...and plainly optional", textOnScreen("Nothing here is needed to finish one") ~= nil)
	snapshot("executive-toolkit")
	invokeResults.AttractionAsk = { ok = true, tool = "veil", level = 2, price = 900000 }
	press("Upgrade · 900,000")
	advance(0.5)
	local asked = sent[#sent] and sent[#sent].message[1]
	check("buying asks the server (which tool, never a price)", asked ~= nil and asked.act == "buy" and asked.what == "veil" and asked.n == nil and asked.price == nil)
	check("...and shows what it confirmed", textOnScreen("Shadow Veil · level 2") ~= nil and ExecutivePanel.levels().veil == 2)
	RootM.close()
	advance(0.5)
	workspace:SetAttribute("HeistOpen", false)
	signalOf(workspace, "attr:HeistOpen"):Fire()
	-- Inside: the lift.
	check("no heist screen in the house", not ExecutiveHud.mounted())
	invokeResults.AttractionAsk = { op = "heist", phase = "waiting", event = T0 + 60, count = 14, capacity = 20, ends = T0 + 60 }
	LocalPlayer:SetAttribute("Attraction", "executive")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	advance(0.6)
	check("joined: the heist's screen, waiting in the lift lobby", ExecutiveHud.mounted() and textOnScreen("Waiting in the lift lobby") ~= nil and textOnScreen("14 / 20 aboard") ~= nil)
	check("...no pill for a guest already in it", HeistBoard.pill() == nil)
	serverSays("Attraction", { op = "phase", phase = "descent", ends = T0 + 12 })
	serverSays("Attraction", { op = "descent", seconds = 12, guests = 14, skippable = true })
	advance(0.6)
	check("the descent: the floors ticking down to the vault level, and Skip for one who's been down", textOnScreen("Private lift · descending") ~= nil and textOnScreen("The vault level") ~= nil and textOnScreen("14 guests aboard") ~= nil and textOnScreen("Skip ride") ~= nil)
	snapshot("heist-lift")
	-- The maze.
	serverSays("Attraction", { op = "phase", phase = "maze", ends = T0 + 14 * 60 })
	serverSays("Attraction", { op = "heist", phase = "maze", ends = T0 + 14 * 60, count = 14, capacity = 20, clues = { { found = true, digits = "47" }, { found = true, digits = "2" }, { found = false }, { found = false }, { found = true, digits = "91" }, { found = false }, { found = false } }, partial = "472__91___", ready = false, alarm = 0, total = 0, ledger = { treasure = 0 }, treasureMost = Plan.treasureMost(), toolkit = { decoy = 1 } })
	serverSays("Attraction", { op = "meter", value = 0.7, seen = true })
	advance(0.6)
	check("the maze: the seven clues, the code's ten slots as far as anyone's found them", textOnScreen("CLUES 3 / 7  ·  DIGITS 5 / 10") ~= nil and textOnScreen("Find the seven clues (3 / 7)") ~= nil)
	check("...the camera meter while its light is on you", textOnScreen("CAMERA · SEEN") ~= nil and textOnScreen("Get out of the red light") ~= nil)
	check("...and the Decoy key, the toolkit's", textOnScreen("Decoy") ~= nil)
	snapshot("heist-maze")
	serverSays("Attraction", { op = "alarm", level = 2, by = "Ada", calmsAt = T0 + 48 })
	advance(0.4)
	check("an alarm: its level and when it calms", textOnScreen("Alarm · level 2") ~= nil and textOnScreen("Two more patrols are in the maze.") ~= nil)
	snapshot("heist-alarm")
	advance(6.5)
	serverSays("Attraction", { op = "tagged", why = "guard", where = "hall", tags = 1 })
	advance(0.4)
	check("a tag: escorted out of the room, nothing worse", textOnScreen("Escorted out of the room") ~= nil and textOnScreen("Back at the Grand Hall checkpoint. Your clues are kept.") ~= nil)
	advance(3)
	serverSays("Attraction", { op = "clue", n = 3, digits = "88", by = "Bo", ready = false, partial = "47288 91___" })
	advance(0.4)
	check("a clue found by anyone: its digits on every tracker, who found it", textOnScreen("Clue 3 of 7 · The Sculpture Court") ~= nil and textOnScreen("88 · found by Bo") ~= nil)
	-- The keypad.
	serverSays("Attraction", { op = "keypad", partial = "4728891___" })
	advance(0.5)
	check("the keypad: ten slots and the digits recovered", ExecutiveHud.keypadOpen() and textOnScreen("The vault door · high security") ~= nil and textOnScreen("Recovered: 4 7 2 8 8 9 1 _ _ _") ~= nil)
	press("Fill recovered")
	press("3")
	press("0")
	press("5")
	advance(0.2)
	snapshot("heist-keypad")
	invokeResults.AttractionAsk = { ok = false, why = "Incorrect", wrong = true }
	press("Enter code")
	advance(0.8)
	local codeAsk = sent[#sent] and sent[#sent].message[1]
	check("Enter code sends the ten digits to the server, which decides", codeAsk ~= nil and codeAsk.act == "code" and codeAsk.what == "4728891305")
	check("...wrong: Incorrect, and a moment's wait", textOnScreen("Incorrect · try again in 2 s") ~= nil)
	invokeResults.AttractionAsk = { ok = true, opened = true }
	ExecutiveHud.submitCode("4728891306")
	advance(1)
	check("...right: access granted, and the keypad goes", textOnScreen("Access granted") ~= nil or not ExecutiveHud.keypadOpen())
	-- His treasury.
	serverSays("Attraction", { op = "vault", by = "Ada", treasureEnds = T0 + 120, most = Plan.treasureMost() })
	serverSays("Attraction", { op = "treasure", id = "bullion", name = "The bullion trolley", gilt = 6000, total = 21500, most = Plan.treasureMost() })
	advance(0.5)
	check("his treasury: what you've taken of it, the time left", textOnScreen("HIS TREASURY") ~= nil and textOnScreen("21,500 / " .. module("ReplicatedStorage", "Shared", "Fortune").format(Plan.treasureMost())) ~= nil)
	check("...each piece as it's paid", textOnScreen("The bullion trolley") ~= nil and textOnScreen("+6,000 Gilt") ~= nil)
	snapshot("heist-treasury")
	-- The surprise and the showdown.
	serverSays("Attraction", { op = "surprise", line = Plan.Lines.surprise, seconds = 8 })
	advance(0.5)
	check("the surprise: his name card and his line", textOnScreen("The Executive") ~= nil and textOnScreen(Plan.Lines.surprise) ~= nil)
	snapshot("heist-surprise")
	advance(8.5)
	serverSays("Attraction", { op = "showdown", ends = T0 + 480, line = Plan.Lines.showdown })
	serverSays("Attraction", { op = "heist", phase = "showdown", ends = T0 + 480, points = { A = { progress = 1, taken = true }, B = { progress = 1, taken = true }, C = { progress = 0.62, taken = false }, D = { progress = 0, taken = false } }, key = { state = "locked" }, wave = 2, waves = 4 })
	serverSays("Attraction", { op = "wave", n = 2, of = 4 })
	advance(0.5)
	check("the showdown: every objective, one under another, the point being taken with its progress", textOnScreen("Secure control point C — the Bar") ~= nil and textOnScreen("62%") ~= nil and textOnScreen("Seize the master key from his desk") ~= nil and textOnScreen("Carry it to the lift") ~= nil)
	check("...a wave of his bodyguards said", textOnScreen("Bodyguards · wave 2 of 4") ~= nil)
	snapshot("heist-showdown")
	serverSays("Attraction", { op = "scan", state = "windup", from = Vector3.new(0, 0, 40), dir = Vector3.new(0, 0, 1), fireAt = workspace:GetServerTimeNow() + 2, range = 52, angle = 32 })
	advance(0.3)
	check("his scan, warned before it fires: get behind furniture", textOnScreen("Scan sweep") ~= nil and textOnScreen("Get behind furniture before the red beam passes.") ~= nil)
	-- The report: it outlives the heist's screen.
	serverSays("Attraction", { op = "results", outcome = "complete", total = 61240, ledger = { maze = 11800, treasure = 31250, showdown = 14190, extract = 4000 }, rating = "S", ratingName = "Mastermind", stats = { eventTime = 1122, mazeTime = 545, clues = 4, digits = 7, treasures = 9, treasuresOf = 14, alarms = 1, tagged = 2, evaded = 11, objectives = 3, objectivesOf = 6, scans = 9, dodged = 8, challenges = 2 } })
	advance(2.6)
	-- (A phone held sideways shows the Figma's shorter report: its six figures, shorter names.)
	local shortScreen = DEVICE.size.Y < 500
	check("the report: operation complete, the total counted up to the server's figure", HeistResults.isOpen() and textOnScreen(if shortScreen then "Operation complete · S · Mastermind" else "Executive Suite — operation complete") ~= nil and textOnScreen("61,240") ~= nil)
	check("...what each part paid, and the run's figures (no kills)", textOnScreen(if shortScreen then "Treasury" else "His treasury") ~= nil and textOnScreen("31,250") ~= nil and textOnScreen(if shortScreen then "Tagged" else "Guards evaded") ~= nil and textOnScreen("Kills") == nil and textOnScreen("Mastermind") ~= nil)
	snapshot("heist-results")
	LocalPlayer:SetAttribute("Attraction", nil)
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	advance(0.5)
	check("sent home: the heist's screen goes, the report stays until Continue", not ExecutiveHud.mounted() and HeistResults.isOpen())
	press("Continue")
	advance(0.5)
	check("...Continue puts it away", not HeistResults.isOpen())
	check("no errors with the Executive Suite", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7f. The Concierge's way to a place: gold arrows on the floor, a pill with how far, Stop, arriving
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local Wayfinder = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "Wayfinder")
	local errorsBefore = #errors
	advance(0.5)
	local here = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local from = if here then here.CFrame.Position else Vector3.new(0, 3, 0)
	local target = from + Vector3.new(60, 0, 0)
	serverSays("Travel", { op = "way", place = "vault", name = "The Vault", at = target })
	advance(0.6)
	local folder = workspace:FindFirstChild("Wayfinder")
	local arrows = 0
	if folder then
		for _, d in folder:GetChildren() do
			if d.Name == "WayArrow" then
				arrows += 1
			end
		end
	end
	check("shown the way: gold arrows along the floor to the place (a straight line with no path)", here ~= nil and Wayfinder.showing() and arrows >= 8, arrows)
	check("...a beam of light over the place", folder ~= nil and folder:FindFirstChild("WayBeam") ~= nil)
	check("...and where they're going, how far, and a key to stop", textOnScreen("To The Vault  ·  60 studs") ~= nil and textOnScreen("Stop") ~= nil)
	snapshot("wayfinder")
	if here then
		here.CFrame = CFrame.new(target + Vector3.new(4, 0, 0))
	end
	advance(0.6)
	check("arriving ends it, and says so", not Wayfinder.showing() and workspace:FindFirstChild("Wayfinder") == nil and textOnScreen("You've arrived") ~= nil)
	advance(3.5)
	serverSays("Travel", { op = "way", place = "vault", name = "The Vault", at = target })
	advance(0.4)
	press("Stop")
	advance(0.4)
	check("Stop ends it at once", not Wayfinder.showing() and textOnScreen("To The Vault") == nil)
	check("no errors with the way about the house", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7g. The Grand Auction: the week's lots, the highest bid, the least next bid, bidding, the notices
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local AuctionPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "AuctionPanel")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	invokeResults.AuctionAsk = {
		ok = true,
		now = 0,
		lots = {
			{ id = "w2920-pavone", name = "Il Pavone d'Oro", line = "A golden peacock that has never once lowered its tail.", glyph = "🦚", curio = "pavoneDoro", currency = "Gilt", start = 5000, left = 4 * 86400 + 7 * 3600 + 120, high = 10500, by = "Wren", mine = false, minNext = 11100, history = { { name = "Wren", amount = 10500 }, { name = "Ada", amount = 10000 } }, seasonal = false, settled = false },
			{ id = "w2920-lupo", name = "Il Lupo di Borsa", line = "A wolf in a waistcoat who reads the markets aloud.", glyph = "🐺", curio = "lupoBorsa", currency = "Gems", start = 60, left = 4 * 86400, high = 0, mine = false, minNext = 60, history = {}, seasonal = false, settled = false },
		},
	}
	serverSays("Attraction", { op = "panel", id = "auction" })
	advance(0.6)
	check("the rostrum opens the Grand Auction: the week's lots", AuctionPanel.isOpen() and textOnScreen("The Grand Auction") ~= nil and textOnScreen("Il Pavone d'Oro") ~= nil and textOnScreen("This week's lots  ·  2") ~= nil)
	check("(Build 82) each lot on its own card: the piece's medallion on a velvet stage, its lot number and grade", find(playerGui, function(d)
		return d.Name == "Stage" and d:FindFirstChild("Medallion") ~= nil
	end) ~= nil and textOnScreen("LOT 1") ~= nil and textOnScreen("LOT 2") ~= nil and textOnScreen("Legendary") ~= nil)
	check("...the bid that stands, large, and who holds it; the time left", textOnScreen("Current bid") ~= nil and textOnScreen("10,500 Gilt") ~= nil and textOnScreen("Held by Wren") ~= nil and textOnScreen("Closes in 4d 7h") ~= nil)
	check("...the least next bid on its key", textOnScreen("Bid 11,100 Gilt") ~= nil)
	check("...the last bids", textOnScreen("Lately: Wren 10,500  ·  Ada 10,000") ~= nil)
	check("...a lot with no bids opens at its price, in Gems where it's Gems", textOnScreen("Opening bid") ~= nil and textOnScreen("60 Gems") ~= nil and textOnScreen("No bids yet: be the first") ~= nil)
	check("...that a bid is given back in full if outbid", textOnScreen("given back in full if someone outbids you", true) ~= nil or textOnScreen("One of a kind, this week only. Your bid is taken from your purse when it stands, and given back in full if someone outbids you.") ~= nil)
	snapshot("auction")
	invokeResults.AuctionAsk = { ok = false, why = "Someone bid first: the least bid now is 11,700 Gilt." }
	press("Bid 11,100 Gilt")
	advance(0.6)
	local bidSent = nil
	for i = #sent, 1, -1 do
		if sent[i].remote == "AuctionAsk" and sent[i].message[1].op == "bid" then
			bidSent = sent[i].message[1]
			break
		end
	end
	check("Bid asks for the lot and the amount (the server decides if it stands)", bidSent ~= nil and bidSent.lot == "w2920-pavone" and bidSent.amount == 11100)
	check("...and says plainly when it didn't", textOnScreen("Someone bid first: the least bid now is 11,700 Gilt.") ~= nil)
	RootM.close()
	advance(4)
	serverSays("Empire", { op = "outbid", lot = "w2920-pavone", name = "Il Pavone d'Oro", back = 11100, currency = "Gilt" })
	advance(0.3)
	check("outbid: said, with the bid back", textOnScreen("Outbid: Il Pavone d'Oro") ~= nil and textOnScreen("Your 11,100 Gilt is back in your purse.") ~= nil)
	advance(6)
	serverSays("Empire", { op = "auctionWon", lot = "w2920-pavone", name = "Il Pavone d'Oro", glyph = "🦚", amount = 14000, currency = "Gilt" })
	advance(0.3)
	check("a lot won: said, and where it went", textOnScreen("Sold to you: Il Pavone d'Oro") ~= nil and textOnScreen("For 14,000 Gilt. It's in your collection.") ~= nil)
	advance(6)
	check("no errors with the Grand Auction", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7h. Maison Prestige: the card from the Fortune screen (every laurel, what it needs and brings),
-- a new laurel's reveal, the Flourish, and the ring of light at the feet of the highest
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local PrestigePanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "PrestigePanel")
	local FortunePanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FortunePanel")
	local Laurels = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "Laurels")
	local PrestigeRules = module("ReplicatedStorage", "Shared", "Prestige")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local levels = {}
	for _, l in PrestigeRules.Levels do
		table.insert(levels, { level = l.level, name = l.name, numeral = l.numeral, points = l.points, milestone = l.milestone and l.milestone.line, milestoneMet = l.level <= 4, rewards = l.rewards, held = l.level <= 3, since = if l.level <= 3 then 1793000000 else nil })
	end
	invokeResults.EmpireAsk = function(request)
		if request.op == "prestige" then
			return { ok = true, level = 3, points = 72, top = 10, levels = levels, next = { level = 4, name = "Gold Laurel", short = 18, milestone = "Reach the Treasury at the foot of the Maison Basement", milestoneMet = true }, flourish = false }
		end
		return { ok = true, total = 128400, earned = 120400, rank = 6, shown = true, parts = {}, boards = { available = true, here = {}, week = {}, all = {} } }
	end
	FortunePanel.open()
	advance(0.6)
	check("the Fortune screen has a key to Maison Prestige", textOnScreen("Maison Prestige") ~= nil)
	press("Maison Prestige")
	advance(0.6)
	check("the Prestige card: the laurel held, and the points as one big figure, with those to the next", PrestigePanel.isOpen() and textOnScreen("Silver Laurel") ~= nil and find(playerGui, function(d)
		return d.Name == "Big" and d:GetAttribute("Value") == "72"
	end) ~= nil and textOnScreen("laurel points  ·  18 more for the Gold Laurel") ~= nil)
	check("...the next laurel's great deed, ticked when done", textOnScreen("✓ Its great deed is done: Reach the Treasury at the foot of the Maison Basement.") ~= nil)
	-- (Build 137) The ten laurels along a line: lit where held, a marker where the guest stands.
	local ladder = find(playerGui, function(d)
		return d.Name == "Strip" and d:IsA("Frame") and d:GetAttribute("Current") ~= nil
	end)
	local function rungOf(i)
		return ladder and ladder:FindFirstChild("Rung" .. i)
	end
	check("...every laurel along a line: the three held lit, a marker at the third", ladder ~= nil and ladder:GetAttribute("Current") == 3 and rungOf(3) and rungOf(3):FindFirstChild("Marker") ~= nil and rungOf(3):GetAttribute("Reached") == true and rungOf(4) and rungOf(4):GetAttribute("Reached") == false and rungOf(10) ~= nil and rungOf(10).Name ~= nil and textOnScreen("Legend") ~= nil)
	check("...the next laurel looked at first: what it brings", textOnScreen("The title Gold Laurel  ·  A gold border  ·  The Laurel Flourish: a shower of gold leaves, at a key") ~= nil)
	local function pickRung(i)
		local r = rungOf(i)
		local pick = r and r:FindFirstChild("Pick")
		if pick then
			signalOf(pick, "Activated"):Fire()
		end
		advance(0.2)
	end
	pickRung(10)
	check("...tap a laurel: what it needs", textOnScreen("460 laurel points  ·  Become Sovereign of the Maison") ~= nil)
	pickRung(1)
	check("...the laurels held, with the day they came", textOnScreen("Held since 26 Oct 2026") ~= nil)
	check("...no Flourish key before its laurel", (function()
		local key = find(playerGui, function(d)
			return d:IsA("TextButton") and d.Text == "The Laurel Flourish"
		end)
		return key == nil or key.Visible == false
	end)())
	snapshot("prestige")
	RootM.close()
	advance(0.5)
	serverSays("Empire", { op = "prestige", level = 4, name = "Gold Laurel", numeral = "IV", rewards = PrestigeRules.Levels[4].rewards })
	advance(0.8)
	check("a new laurel: MAISON PRESTIGE, its numeral and its name", textOnScreen("MAISON PRESTIGE") ~= nil and textOnScreen("GOLD LAUREL") ~= nil and textOnScreen("IV") ~= nil)
	check("...and what it brings", textOnScreen("Laurel IV  ·  The Laurel Flourish: a shower of gold leaves, at a key") ~= nil)
	snapshot("prestige-up")
	advance(5.5)
	serverSays("Empire", { op = "flourish", userId = LocalPlayer.UserId, level = 4 })
	advance(1)
	LocalPlayer:SetAttribute("Prestige", 5)
	signalOf(LocalPlayer, "attr:Prestige"):Fire()
	advance(0.3)
	check("from the Platinum Laurel: a ring of light at their feet", Laurels.ringOf(LocalPlayer) ~= nil)
	LocalPlayer:SetAttribute("Prestige", nil)
	signalOf(LocalPlayer, "attr:Prestige"):Fire()
	advance(0.3)
	check("...and none without it", Laurels.ringOf(LocalPlayer) == nil)
	invokeResults.EmpireAsk = nil
	check("no errors with Maison Prestige", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7i. Luxury Island: the Jet Lounge's card (the Island Key, liveries, the island's light, the
-- Exchange), the flight in, the island's own light, the day's pearls, its screen, and home
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local IslandPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "IslandPanel")
	local IslandHud = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "IslandHud")
	local IslandView = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "IslandView")
	local IslandPlan = module("ReplicatedStorage", "Shared", "Island")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local Lighting = game:GetService("Lighting")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local liveries = {}
	for _, l in IslandPlan.Liveries do
		table.insert(liveries, { id = l.id, name = l.name, line = l.line, owned = l.id == "noir" or l.id == "ivory", gilt = l.gilt, gems = l.gems, product = l.product, onSale = if l.product then false else nil })
	end
	local themes = {}
	for _, t in IslandPlan.Themes do
		table.insert(themes, { id = t.id, name = t.name, line = t.line, owned = t.id == "golden", gilt = t.gilt, gems = t.gems })
	end
	local function islandState(key)
		return {
			ok = true, key = key, keyRank = 6, keyRankName = "Tycoon", rank = 5, keyGilt = 187500, keyGems = 250,
			pearlSpots = IslandPlan.pearlsFor(20775), pearlTaken = { false, true, false, false, false }, pearlBalance = 12, pearlsAll = 31,
			toasted = false, postcards = { jet = true }, postcardCount = 1, postcardTotal = 6,
			liveries = liveries, livery = "noir", themes = themes, theme = "golden", flights = 4,
			exchange = { { id = "suite_shelllamp", name = "The Seashell Lamp", line = "Mother-of-pearl, a soft white glow. From the island.", pearls = 15, owned = false }, { id = "suite_coralthrone", name = "The Coral Throne", line = "Coral velvet on a gilt frame: the island's own seat.", pearls = 60, owned = false } },
		}
	end
	invokeResults.AttractionAsk = islandState(false)
	serverSays("Attraction", { op = "panel", id = "island" })
	advance(0.6)
	check("the Jet Lounge's card: the Island Key, its rank and its prices, before anyone pays", IslandPanel.isOpen() and textOnScreen("The Island Key") ~= nil and textOnScreen("○  A wealth rank of Tycoon (a Fortune of 100,000): you're a Magnate now") ~= nil and textOnScreen("○  The key itself: 187,500 Gilt, or 250 Gems") ~= nil)
	check("...both ways to pay", textOnScreen("187,500 Gilt") ~= nil and textOnScreen("250 Gems") ~= nil)
	snapshot("island-key")
	press("Liveries")
	advance(0.4)
	check("Liveries: each with its price, the house's own worn, the Robux ones not on sale until they are", textOnScreen("Black & Gold") ~= nil and textOnScreen("Worn") ~= nil and textOnScreen("90,000 Gilt") ~= nil and textOnScreen("120 Gems") ~= nil and textOnScreen("Not on sale") ~= nil)
	snapshot("island-liveries")
	press("90,000 Gilt")
	advance(0.4)
	check("buying a livery asks the server by name (never a price)", sent[#sent].message[1].act == "livery" and sent[#sent].message[1].what == "riviera" and sent[#sent].message[1].gilt == nil)
	press("Island light")
	advance(0.4)
	check("Island light: the four lights, the chosen one marked", textOnScreen("Golden Hour") ~= nil and textOnScreen("Chosen") ~= nil and textOnScreen("Moonlit") ~= nil and textOnScreen("150,000 Gilt") ~= nil)
	press("The Exchange")
	advance(0.4)
	check("the Exchange: the pearls held, each piece's price in pearls", textOnScreen("You have 12 pearls. Each day's five lie on the lagoon's floor: swim down beside one to bring it up.") ~= nil and textOnScreen("15 pearls") ~= nil and textOnScreen("60 pearls") ~= nil)
	snapshot("island-exchange")
	RootM.close()
	advance(0.5)
	-- The flight in.
	invokeResults.AttractionAsk = islandState(true)
	LocalPlayer:SetAttribute("IslandTheme", "golden")
	LocalPlayer:SetAttribute("JetLivery", "riviera")
	LocalPlayer:SetAttribute("Attraction", "island")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "entered", id = "island" })
	advance(1)
	local flight = playerGui:FindFirstChild("MaisonFlight")
	check("the jet: a few seconds in its cabin, to the island", flight ~= nil and textOnScreen("To Luxury Island") ~= nil and workspace:FindFirstChild("IslandCabin") ~= nil and camera.CameraType == roblox.Enum.CameraType.Scriptable)
	check("...seats, orchids, champagne on ice and the flight's map, over a sea of cloud", workspace:FindFirstChild("IslandCabin") ~= nil and workspace.IslandCabin:FindFirstChild("Bottle") ~= nil and workspace.IslandCabin:FindFirstChild("MapScreen") ~= nil and workspace.IslandCabin:FindFirstChild("Clouds") ~= nil and #workspace.IslandCabin.Clouds:GetChildren() > 100)
	advance(1)
	check("...and the cabin speaks as the flight goes on", textOnScreen("Champagne is served") ~= nil)
	snapshot("island-flight")
	advance(9.5)
	check("...then the island, and the camera back with them", playerGui:FindFirstChild("MaisonFlight") == nil and workspace:FindFirstChild("IslandCabin") == nil and camera.CameraType == roblox.Enum.CameraType.Custom)
	check("the island's own light on this screen (Golden Hour)", Lighting:FindFirstChild("IslandAtmosphere") ~= nil and math.abs(Lighting.ClockTime - 17.55) < 0.01)
	local pearlsShown = 0
	local folder = workspace:FindFirstChild("MaisonIsland")
	for _, m in (if folder then folder:GetChildren() else {}) do
		if m.Name == "IslandPearl" then
			pearlsShown += 1
		end
	end
	check("the day's pearls still to find, on the lagoon's floor (one already brought up)", pearlsShown == 4, pearlsShown)
	check("its screen: the day at a glance", IslandHud.mounted() and textOnScreen("LUXURY ISLAND") ~= nil and textOnScreen("🐚 1 / 5") ~= nil and textOnScreen("🌅 Ready") ~= nil and textOnScreen("📸 1 / 6") ~= nil)
	check("...Fly home, and Liveries & light", textOnScreen("Fly home") ~= nil and textOnScreen("Liveries & light") ~= nil)
	snapshot("island-hud")
	serverSays("Attraction", { op = "toasted", gilt = 350, friends = 1 })
	advance(0.3)
	check("the sunset toasted: said on its screen", textOnScreen("🌅 Toasted") ~= nil)
	-- Choosing the moonlit night relights this screen at once.
	LocalPlayer:SetAttribute("IslandTheme", "moonlit")
	signalOf(LocalPlayer, "attr:IslandTheme"):Fire()
	advance(0.3)
	check("a new light chosen: the island relit (Moonlit)", math.abs(Lighting.ClockTime - 0.6) < 0.01)
	-- Home.
	LocalPlayer:SetAttribute("Attraction", nil)
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "left", id = "island", why = "home" })
	advance(0.5)
	check("home: the flight back, and the house's own light exactly as it was", textOnScreen("Home to the Maison") ~= nil and Lighting:FindFirstChild("IslandAtmosphere") == nil and not IslandHud.mounted())
	advance(6.5)
	check("...the pearls gone from this screen", workspace:FindFirstChild("MaisonIsland") == nil or #workspace.MaisonIsland:GetChildren() == 0)
	invokeResults.AttractionAsk = nil
	LocalPlayer:SetAttribute("IslandTheme", nil)
	LocalPlayer:SetAttribute("JetLivery", nil)
	check("no errors with Luxury Island", #errors == errorsBefore, errors[errorsBefore + 1])
	local _ = IslandView
end)()

---------------------------------------------------------------------------------------------------
-- 7j. The Grand Ballroom: its screen (the record playing, the day's Gilt, the three activities,
-- the keys), the hall's own light and the jukebox's record, the dance floor lighting to the beat,
-- this guest's Badge Book in the gallery's frames, a trivia question at the podium, the Runway's
-- vote, the Arena's round, the Dance & music card and the Exchange, and home again
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local GalaHud = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GalaHud")
	local GalaPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GalaPanel")
	local GalaView = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "GalaView")
	local GalaPlan = module("ReplicatedStorage", "Shared", "Gala")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local Lighting = game:GetService("Lighting")
	local SoundService = game:GetService("SoundService")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	-- A few of the hall's pieces, as the server builds them: tiles, a moving light, two frames.
	local hall = Instance.new("Model")
	hall.Name = "GrandBallroomTest"
	hall.Parent = workspace
	for k = 1, 12 do
		local t = Instance.new("Part")
		t.Name = "Tile"
		t.Material = roblox.Enum.Material.Glass
		t:SetAttribute("I", k % 4 - 2)
		t:SetAttribute("J", k // 4 - 1)
		t:SetAttribute("Ring", k % 7)
		t.Parent = hall
		CollectionService:AddTag(t, "GalaTile")
	end
	local sweep = Instance.new("Part")
	sweep.Name = "Sweep"
	sweep.Parent = hall
	CollectionService:AddTag(sweep, "GalaSweep")
	for k = 1, 2 do
		local f = Instance.new("Part")
		f.Name = "GalleryFrame"
		f.Size = roblox.Vector3.new(6.4, 6.4, 0.2)
		f:SetAttribute("Index", k)
		f.Parent = hall
		CollectionService:AddTag(f, "GalaFrame")
	end
	local records = {}
	for i, r in Config.data.Assets.AbuseMusic.abuse do
		table.insert(records, { n = i, name = GalaPlan.TRACK_NAMES[i] or ("Record " .. i), id = r.id, gain = r.gain, bpm = r.bpm, beat = r.beat, votes = if i == 4 then 2 else 0 })
	end
	local juke = { track = 3, name = "Stadium Rave", startedAt = workspace:GetServerTimeNow() - 20, changeIn = 80, records = records, mine = nil }
	local hallState = {
		ok = true, juke = juke,
		trivia = { phase = "idle", seats = 0, left = 0, seated = false },
		runway = { phase = "signup", theme = "Midnight Gala", line = "Dark, dramatic, dressed for the last waltz.", models = 2, left = 30, mine = false },
		arena = { phase = "idle", challenge = "spotlight", players = 0, left = 0, mine = false, serverStart = 0 },
		today = { gilt = 312, cap = 2500, minutes = 3, minutesCap = 10, sets = { frame = true, rose = false, moon = false } },
	}
	invokeResults.AttractionAsk = hallState
	invokeResults.BadgeAsk = { ok = true, earned = { firstDance = 1790000000, runwayWin = 1790500000 }, count = 2, total = 180 }
	LocalPlayer:SetAttribute("Attraction", "gala")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "entered", id = "gala" })
	advance(1)
	check("the Grand Ballroom's screen: the hall at a glance", GalaHud.mounted() and textOnScreen("THE GRAND BALLROOM") ~= nil and textOnScreen("Stadium Rave") ~= nil and (textOnScreen("NEXT 1:19") ~= nil or textOnScreen("NEXT 1:20") ~= nil))
	check("...today's Gilt from the hall, of the day's most", textOnScreen("💰 312 / 2,500 today") ~= nil)
	-- (Build 136) The card redrawn: where in the hall you are, a bar filling towards the day's most,
	-- the dance floor's minutes and the photo sets, and each activity a key that leads you to it.
	local galaCard = find(playerGui, function(d)
		return d.Name == "GalaCard"
	end)
	local todayFill = galaCard and galaCard:FindFirstChild("Fill", true)
	check("Build 136: ...where in the hall you are, and today's Gilt as a bar filling to the day's most", find(galaCard, function(d)
		return d.Name == "Zone" and string.sub(d.Text, 1, #"YOU'RE IN  ·  ") == "YOU'RE IN  ·  " and #d.Text > #"YOU'RE IN  ·  "
	end) ~= nil and todayFill ~= nil and math.abs(todayFill.Size.X.Scale - 312 / 2500) < 0.01, todayFill and todayFill.Size.X.Scale)
	check("...the dance floor's minutes and the photo sets, beside it", textOnScreen("💃 3/10 MIN   📸 1/3") ~= nil)
	local runwayRow = galaCard and galaCard:FindFirstChild("Runway", true)
	check("...the Runway signing up: its pill in gold, pulsing (a place in it now)", runwayRow ~= nil and runwayRow:IsA("TextButton") and (runwayRow :: any).State:FindFirstChildOfClass("UIStroke"):GetAttribute("Pulsing") == true)
	if runwayRow then
		signalOf(runwayRow, "Activated"):Fire()
	end
	advance(0.3)
	local pin = workspace:FindFirstChild("MaisonWaypoint")
	local origin = Config.data.Attractions.gala.origin
	check("...and a tap on its row leads you there: a gold pin over the models' book", pin ~= nil and (pin.CFrame.Position - (Vector3.new(origin[1], origin[2], origin[3]) + GalaPlan.RUNWAY.book + Vector3.new(0, 3, 0))).Magnitude < 0.1, pin and pin.CFrame.Position)
	check("...the three activities, each with what it's doing", textOnScreen("🎓 Open") ~= nil and textOnScreen("👗 Signing up") ~= nil and textOnScreen("MIDNIGHT GALA") ~= nil and textOnScreen("🔦 Open") ~= nil and textOnScreen("SPOTLIGHT CHASE") ~= nil)
	check("...and its keys: Leave (Build 98: was Ballroom), Dance & music", textOnScreen("Leave") ~= nil and textOnScreen("Dance & music") ~= nil)
	check("the hall's own light on this screen", Lighting:FindFirstChild("GalaBloom") ~= nil and math.abs(Lighting.ClockTime - 21) < 0.01)
	local record = nil
	for _, d in SoundService:GetDescendants() do
		if d.Name == "Record" then
			record = d
		end
	end
	check("the jukebox's record plays, round and round", record ~= nil and record.SoundId == records[3].id and record.Looped == true, record and record.SoundId)
	advance(0.5)
	local lit = 0
	for _, t in CollectionService:GetTagged("GalaTile") do
		if t.Material == roblox.Enum.Material.Neon then
			lit += 1
		end
	end
	check("the dance floor lights to the beat", lit > 0 and lit < 12, lit)
	local portrait = hall:FindFirstChildWhichIsA("Part")
	local hung = false
	for _, f in CollectionService:GetTagged("GalaFrame") do
		local gui = f:FindFirstChild("GalaPortrait")
		if gui and textOnScreen ~= nil then
			for _, d in gui:GetDescendants() do
				if d:IsA("TextLabel") and (d.Text == "Runway Star" or d.Text == "On the Floor") then
					hung = true
				end
			end
		end
	end
	check("this guest's own Badge Book hangs in the gallery's frames", hung)
	snapshot("gala-hud")
	-- Luxury Trivia at the podium.
	serverSays("Attraction", { op = "gala", kind = "trivia", phase = "lobby", seats = 2, left = 12, mine = true })
	advance(0.4)
	check("at a podium: the round about to start, and a key to leave it", textOnScreen("2 at the podiums. Answer on your screen: quick and right scores most.") ~= nil and textOnScreen("Leave the podium") ~= nil)
	serverSays("Attraction", { op = "gala", kind = "trivia", phase = "question", n = 3, of = 7, q = "Which city is famous for its gondolas?", choices = { "Florence", "Venice", "Milan", "Naples" }, left = 12, seated = true })
	advance(0.4)
	check("the question, and its four answers (each with its letter in a disc)", textOnScreen("Which city is famous for its gondolas?") ~= nil and textOnScreen("Venice") ~= nil and textOnScreen("Naples") ~= nil and find(playerGui, function(d) return d.Name == "AnswerB" and d:FindFirstChild("Letter") ~= nil and d.Letter.Text == "B" end) ~= nil)
	snapshot("gala-question")
	pressNamed("AnswerB")
	advance(0.4)
	check("an answer is asked of the server by its number, never as right", sent[#sent].message[1].act == "answer" and sent[#sent].message[1].n == 2 and sent[#sent].message[1].correct == nil)
	serverSays("Attraction", { op = "gala", kind = "trivia", phase = "reveal", right = 2, answer = "Venice", n = 3, of = 7, mine = 2, correct = true, score = 287, paid = 12 })
	advance(0.4)
	check("the answer told: the right one marked RIGHT", find(playerGui, function(d) return d.Name == "AnswerB" and d:FindFirstChild("Verdict") ~= nil and d.Verdict.Text == "RIGHT" end) ~= nil)
	serverSays("Attraction", { op = "gala", kind = "trivia", phase = "results", standings = { { name = "Ada", userId = 1, score = 1012, right = 7, won = true, place = 1 }, { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, score = 287, right = 3, won = false, place = 2 } }, winners = { "Ada" }, mine = { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, score = 287, right = 3, won = false, place = 2 } })
	advance(0.4)
	check("the results: your place, your points, the winner", textOnScreen("2nd place  ·  287 points, 3 right  ·  Ada wins") ~= nil)
	advance(GalaPlan.TRIVIA_RESULTS + 0.5)
	-- The Runway's vote.
	serverSays("Attraction", { op = "gala", kind = "runway", phase = "vote", theme = "Midnight Gala", models = { { userId = 77, name = "Ada" }, { userId = LocalPlayer.UserId, name = LocalPlayer.DisplayName } }, left = 20 })
	advance(0.4)
	check("the Runway's vote: each model's face and name, never a vote for your own look", textOnScreen("Whose look wore the theme best? One vote, never for your own.") ~= nil and textOnScreen("Ada") ~= nil and textOnScreen("YOUR LOOK") ~= nil)
	snapshot("gala-vote")
	pressNamed("Model1")
	advance(0.4)
	check("a vote is asked for by the model's id", sent[#sent].message[1].act == "vote" and sent[#sent].message[1].what == "runway" and sent[#sent].message[1].n == 77)
	serverSays("Attraction", { op = "gala", kind = "runway", phase = "results", theme = "Midnight Gala", winner = "Ada", winnerId = 77, rows = {} })
	advance(0.4)
	check("the show's winner", textOnScreen("Ada takes the show.") ~= nil)
	advance(GalaPlan.RUNWAY_RESULTS + 0.5)
	-- The Daily Arena.
	serverSays("Attraction", { op = "gala", kind = "arena", phase = "countdown", challenge = "spotlight", players = 3, left = 8, mine = true })
	advance(0.4)
	check("in the Arena's next round: the challenge, how it's scored, a key to leave", textOnScreen("Keep inside the light: two points every second you're in it.  3 in the next round.") ~= nil and textOnScreen("Leave the round") ~= nil)
	serverSays("Attraction", { op = "gala", kind = "arena", phase = "play", challenge = "spotlight", serverStart = workspace:GetServerTimeNow(), left = 45, players = 3, mine = true })
	advance(0.4)
	check("the Arena's spotlight drifts across its ring on this screen", workspace:FindFirstChild("GalaArenaSpot") ~= nil)
	serverSays("Attraction", { op = "gala", kind = "arena", phase = "results", challenge = "spotlight", rows = { { name = LocalPlayer.DisplayName, userId = LocalPlayer.UserId, points = 54, won = true, paid = 215 } }, winners = { LocalPlayer.DisplayName }, mine = true })
	advance(0.4)
	check("the Arena won: the points and the Gilt", textOnScreen("The winner  ·  54 points  ·  +215 Gilt") ~= nil and workspace:FindFirstChild("GalaArenaSpot") == nil)
	advance(GalaPlan.ARENA_RESULTS + 0.5)
	-- Dance & music, and the Exchange.
	serverSays("Attraction", { op = "panel", id = "gala", which = "dance" })
	advance(0.5)
	check("Dance & music: the moves and the jukebox's records, with their votes", GalaPanel.isOpen() and textOnScreen("Groove") ~= nil and textOnScreen("Shuffle") ~= nil and textOnScreen("Stadium Rave") ~= nil and textOnScreen("♪ Playing now  ·  0 votes for next") ~= nil and textOnScreen("2 votes for next") ~= nil)
	snapshot("gala-dance")
	invokeResults.AttractionAsk = { ok = true, track = 3, name = "Stadium Rave", changeIn = 70, records = records, mine = 4 }
	press("Vote")
	advance(0.5)
	check("a vote for the next record is asked by its number", sent[#sent].message[1].act == "vote" and sent[#sent].message[1].what == "juke" and type(sent[#sent].message[1].n) == "number")
	invokeResults.AttractionAsk = hallState
	press("The Exchange")
	advance(0.4)
	check("the Exchange: every other guest in the house, and how a trade keeps you safe", textOnScreen("Trade Gilt, Gems, brainrots and curios with any guest in the house. Both of you see every offer; nothing changes hands until you both confirm the very same trade.") ~= nil)
	snapshot("gala-exchange")
	RootM.close()
	advance(0.5)
	-- Home.
	LocalPlayer:SetAttribute("Attraction", nil)
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "left", id = "gala", why = "home" })
	advance(2)
	local still = false
	for _, d in SoundService:GetDescendants() do
		if d.Name == "Record" then
			still = true
		end
	end
	check("home: the hall's screen gone, the house's own light back, the record faded out", not GalaHud.mounted() and Lighting:FindFirstChild("GalaBloom") == nil and not still)
	hall:Destroy()
	invokeResults.AttractionAsk = nil
	invokeResults.BadgeAsk = nil
	check("no errors with the Grand Ballroom", #errors == errorsBefore, errors[errorsBefore + 1])
	local _ = GalaView
	local _ = portrait
end)()

---------------------------------------------------------------------------------------------------
-- 7j2. The Flex Studio (Build 81): its card (what's yours, the set, the caption, a preview), a reel
-- asked for, the reel shot on this screen (framed upright, the set round you, the gold card,
-- Posted), the camera given back, and the Flex Wall's likes
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local FlexPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FlexPanel")
	local FlexReel = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "FlexReel")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local list = {
		ok = true,
		items = {
			{ key = "fortune", kind = "fortune", name = "a Tycoon's Fortune of 1,200,000", glyph = "💰" },
			{ key = "brainrot:croissantino", kind = "brainrot", name = "Croissantino Furioso", glyph = "🥐", rarity = "Common" },
		},
		sets = { { id = "jet", name = "The Private Jet", glyph = "✈️" }, { id = "garage", name = "The Supercar Garage", glyph = "🏎️" } },
		captions = { { id = "woke", text = "I woke up with {item}." }, { id = "post", text = "{item}. That's the post." } },
		reels = { { id = 4, by = "Bo", userId = 77, item = { name = "the Gold Key", glyph = "🔑" }, set = "yacht", text = "the Gold Key. That's the post.", likes = 2, liked = false, mine = false } },
		wait = 0,
	}
	invokeResults.AttractionAsk = list
	serverSays("Attraction", { op = "panel", id = "gala", which = "flex" })
	advance(0.6)
	check("the Flex Studio's card: what's yours to flex, the sets, the captions with your thing in them", FlexPanel.isOpen() and textOnScreen("Make a reel") ~= nil and textOnScreen("a Tycoon's Fortune of 1,200,000") ~= nil and textOnScreen("The Private Jet") ~= nil and textOnScreen("I woke up with a Tycoon's Fortune") ~= nil)
	check("...a preview of how it reads on the wall, and what it pays, said plainly", textOnScreen("On the Flex Wall") ~= nil and textOnScreen("first reel today: +10 Gilt") ~= nil)
	local function tap(name)
		local b = find(playerGui, function(d)
			return d:IsA("TextButton") and d.Name == name
		end)
		if b then
			signalOf(b, "Activated"):Fire()
		end
		return b ~= nil
	end
	check("...choosing your brainrot, and a set", tap("Tile_brainrot:croissantino") and tap("Tile_garage"))
	advance(0.3)
	check("...the preview follows", textOnScreen("I woke up with Croissantino Furioso.") ~= nil)
	snapshot("flex-studio")
	invokeResults.AttractionAsk = { ok = true, reel = { id = 5, by = "Ada", userId = LocalPlayer.UserId, item = { name = "Croissantino Furioso", glyph = "🥐", rarity = "Common", kind = "brainrot" }, set = "garage", text = "I woke up with Croissantino Furioso.", likes = 0, mine = true }, gilt = 10 }
	press("Shoot the reel")
	advance(0.5)
	local asked = sent[#sent].message[1]
	check("Shoot the reel asks the server for exactly what was chosen", asked.act == "flex" and asked.what == "record" and asked.item == "brainrot:croissantino" and asked.set == "garage" and asked.line == "woke")
	check("...the card closes, and the reel is shot on this screen: REC, the caption, the camera its own", not FlexPanel.isOpen() and FlexReel.playing() and textOnScreen("REC") ~= nil and textOnScreen("I woke up with Croissantino Furioso.") ~= nil and workspace.CurrentCamera.CameraType == roblox.Enum.CameraType.Scriptable)
	local set = workspace:FindFirstChild("FlexReelSet")
	check("...the set built round you (the garage, its car), and the thing you're flexing on a gold card", set ~= nil and set:FindFirstChild("CarBody") ~= nil and set:FindFirstChild("FlexCard") ~= nil)
	check("...on its own layer over the whole screen, the house's keys put away meanwhile", playerGui:FindFirstChild("MaisonReel") ~= nil and RootM.hud.Enabled == false)
	advance(3)
	snapshot("flex-reel")
	advance(6)
	check("at the end: the set gone, the camera given back, the keys back", not FlexReel.playing() and workspace:FindFirstChild("FlexReelSet") == nil and workspace.CurrentCamera.CameraType ~= roblox.Enum.CameraType.Scriptable and playerGui:FindFirstChild("MaisonReel") == nil and RootM.hud.Enabled == true)
	do
		-- (Build 94) ...and put back behind the guest, above them and level: never left below them
		-- looking up from the last shot (Roblox's camera carries on from wherever it's left).
		local cf = workspace.CurrentCamera.CFrame
		local character = LocalPlayer.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		check("...the camera back behind the guest, above them, looking level", rootPart ~= nil and cf.Position.Y > rootPart.Position.Y + 1 and cf.LookVector.Y < 0.1, cf.Position.Y, rootPart and rootPart.Position.Y, cf.LookVector.Y)
	end
	-- The Flex Wall: someone else's reel, liked once.
	invokeResults.AttractionAsk = list
	serverSays("Attraction", { op = "panel", id = "gala", which = "feed" })
	advance(0.6)
	check("the Flex Wall card: each reel with its likes, and Like on someone else's", FlexPanel.isOpen() and textOnScreen("@Bo") ~= nil and textOnScreen("the Gold Key. That's the post.") ~= nil and textOnScreen("♥ 2") ~= nil)
	invokeResults.AttractionAsk = { ok = true, id = 4, likes = 3 }
	press("♥  Like")
	advance(0.5)
	check("...a like asks the server, and the count follows what it says", sent[#sent].message[1].what == "like" and sent[#sent].message[1].n == 4 and textOnScreen("♥ LIKED") ~= nil and textOnScreen("♥ 3") ~= nil)
	serverSays("Attraction", { op = "gala", kind = "flex", what = "likes", id = 4, likes = 7 })
	advance(0.3)
	check("...and the hall's count, as the server tells it", textOnScreen("♥ 7") ~= nil)
	snapshot("flex-wall")
	RootM.close()
	invokeResults.AttractionAsk = nil
	advance(0.5)
	check("no errors in the Flex Studio", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7k. The Vault's display and your Suite: the four domes, the collection's completion (so close,
-- complete), the history, who may look round, the Suite's themes (each priced, or what it comes
-- with) and who may visit; and each of the house's cards in its own light, not all black and gold
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local ShowcasePanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "ShowcasePanel")
	local GalaPanelM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GalaPanel")
	local Cs = module("StarterPlayer", "StarterPlayerScripts", "Client", "CurioState")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local heldBefore = Cs.items
	Cs.items = { croissantino = 3, chatCouture = 1, baguettone = 1 }
	local themes = {}
	for _, t in module("ReplicatedStorage", "Shared", "Showcase").Themes do
		table.insert(themes, { id = t.id, open = t.id == "noir", owned = t.id == "noir", price = module("ReplicatedStorage", "Shared", "Showcase").themePrice(t) })
	end
	invokeResults.ShowcaseAsk = {
		ok = true, featured = { "chatCouture" }, arrange = "rarity", vault = "everyone", suite = "friends", theme = "noir", themes = themes,
		completion = { held = 3, total = 80, families = { { id = "relic", held = 0, total = 31 }, { id = "meme", held = 3, total = 42 }, { id = "delicacy", held = 6, total = 7 } }, rarities = { { id = "Common", held = 2, total = 12 }, { id = "Rare", held = 1, total = 10 } } },
		history = { { id = "baguettone", n = 1, at = 1790000000, source = "tables" }, { id = "chatCouture", n = 1, at = 1789990000, source = "trade" } },
		first = { croissantino = 1789000000, chatCouture = 1789990000, baguettone = 1790000000 },
		friends = {}, invited = {},
	}
	serverSays("Shop", { op = "open", panel = "showcase" })
	advance(0.8)
	local panels = playerGui:FindFirstChild("MaisonPanels")
	local card = panels and panels:FindFirstChild("Showcase", true)
	check("the Vault's display: its four domes, the one chosen and three empty", ShowcasePanel.isOpen() and textOnScreen("The Vault's Display") ~= nil and textOnScreen("Le Chat Couture") ~= nil and textOnScreen("Tap a curio") ~= nil)
	check("...in the Vault's own light (emerald), not the house's black and gold", card ~= nil and card:GetAttribute("Mood") == "emerald", card and card:GetAttribute("Mood"))
	snapshot("showcase-featured")
	press("Collection")
	advance(0.5)
	check("the collection: each family's completion, and one nearly done says so", textOnScreen("So close: 1 to go") ~= nil and textOnScreen("3 of 42") ~= nil and textOnScreen("By rarity") ~= nil)
	check("...every curio held, with its rarity, its words and when it was first had", textOnScreen("Lirilì Larilà  ·  COMMON  ·  ×3") ~= nil)
	snapshot("showcase-collection")
	press("History")
	advance(0.4)
	check("the history: the latest first, with how each came", textOnScreen("Baguettone Gigante") ~= nil and textOnScreen("A trade") ~= nil)
	press("Your Suite")
	advance(0.4)
	check("the Suite's looks, each with its price or what it comes with", textOnScreen("Ivory Salon") ~= nil and textOnScreen("140,500 Gilt") ~= nil and textOnScreen("With the Island Key") ~= nil and textOnScreen("With Maison Prestige 4") ~= nil)
	check("...and who may visit", textOnScreen("Who may visit your Suite") ~= nil and textOnScreen("Invited friends") ~= nil)
	snapshot("showcase-suite")
	press("140,500 Gilt") -- (Build 117: 7.5 times the Build 110 price)
	advance(0.5)
	check("buying a look asks the server by its name, never a price", sent[#sent].message[1].op == "buyTheme" and sent[#sent].message[1].what == "ivory" and sent[#sent].message[1].gilt == nil)
	RootM.close()
	advance(0.5)
	-- Each card in its own light.
	GalaPanelM.open("dance")
	advance(0.5)
	local gala = panels and panels:FindFirstChild("GalaCard", true)
	check("the Grand Ballroom's card in amethyst", gala ~= nil and gala:GetAttribute("Mood") == "amethyst", gala and gala:GetAttribute("Mood"))
	RootM.close()
	advance(0.5)
	Cs.items = heldBefore
	invokeResults.ShowcaseAsk = nil
	check("no errors with the Vault's display", #errors == errorsBefore, errors[errorsBefore + 1])
end)()


-- The selection box: Roblox draws it round whatever is selected, so it's for a controller only.
do
	local ThemeS = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Theme")
	local key = roblox.Instance.new("TextButton")
	ThemeS.select(key)
	check("no selection box on a touch screen or with a mouse: a panel's key isn't selected", GuiService.SelectedObject == nil)
	local was = UserInputService.GetLastInputType
	UserInputService.GetLastInputType = function()
		return roblox.Enum.UserInputType.Gamepad1
	end
	ThemeS.select(key)
	check("...but with a controller it is, so a controller can still find its way", GuiService.SelectedObject == key)
	UserInputService.GetLastInputType = was
	GuiService.SelectedObject = nil
end

---------------------------------------------------------------------------------------------------
-- 7l. Coming back each day, and buying plainly: the daily streak (its toast, the next gift, its
-- chip), the Boutique's closer look and its Gilt purchases confirmed with the price, every offer's
-- term, and the holidays inside the attractions
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local AttractionDress = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "AttractionDress")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	-- The daily streak.
	serverSays("Empire", { op = "streak", count = 3, best = 3, boost = 10, next = 15, gift = 200, broke = false, giftAt = 7, giftGilt = 600 })
	advance(0.8)
	check("the day's streak: how many days, the gift, what it adds and tomorrow's", textOnScreen("3 days in a row") ~= nil and textOnScreen("200 Gilt from the house") ~= nil and textOnScreen("Come back tomorrow for 15%") ~= nil)
	check("...and the next gift, plainly", textOnScreen("4 more days for 600 Gilt") ~= nil)
	snapshot("streak")
	advance(7)
	serverSays("Empire", { op = "streak", count = 9, best = 9, boost = 30, next = 30, gift = 0, broke = false, giftAt = 14, giftGilt = 1200 })
	advance(0.8)
	check("at the most there is, it never promises more", textOnScreen("the most there is") ~= nil and textOnScreen("Come back tomorrow for 30%") == nil)
	advance(7)
	LocalPlayer:SetAttribute("Streak", 9)
	LocalPlayer:SetAttribute("StreakBoost", 30)
	signalOf(LocalPlayer, "attr:Streak"):Fire()
	signalOf(LocalPlayer, "attr:StreakBoost"):Fire()
	advance(0.5)
	check("the streak has no chip on the screen (it crowded it; the streak still counts)", textOnScreen("9 DAYS IN A ROW") == nil and textOnScreen("+30% GILT") == nil)
	LocalPlayer:SetAttribute("Streak", nil)
	LocalPlayer:SetAttribute("StreakBoost", nil)
	signalOf(LocalPlayer, "attr:Streak"):Fire()
	advance(0.5)
	check("...and no chip without a streak", textOnScreen("DAYS IN A ROW") == nil)

	-- The Boutique: a closer look, and Gilt confirmed before it's spent.
	local velvet = { id = "look_velvet", name = "Velvet Smoking Jacket", kind = "look", kindName = "Looks", line = "Midnight velvet with satin lapels.", robux = 199, giltAlt = 2000, owned = false, style = { outfit = "tux" } }
	invokeResults.ShopAsk = {
		today = { velvet }, featured = {}, season = { id = "harvest", name = "Harvest Nights", price = 599, pieces = {} },
		gilt = {}, goldKey = { owned = false, price = 499 }, ledger = { view = ledgerView, price = 399 },
		guests = {}, standing = "Guest", balance = 0, credits = {},
		offers = {
			{ key = "doubleGilt", name = "Double Gilt", line = "Every Gilt you earn, doubled, for good.", price = 399, action = "prompt", category = "Boost" },
			{ key = "godModeLuck", name = "Luck Booster", line = "2.5× Gilt for 30 minutes of play.", price = 199, action = "prompt", category = "Boost" },
		},
		ok = true, prompted = true,
	}
	serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 1200, goldKey = false, credits = {} })
	serverSays("Shop", { op = "open", panel = "boutique" })
	advance(1)
	press("Today")
	advance(0.5)
	local preview = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Preview" and d.Visible ~= false
	end)
	if preview then
		signalOf(preview, "Activated"):Fire()
	end
	advance(0.5)
	check("a tap on the piece: a closer look, saying it's yours for good", preview ~= nil and textOnScreen("A closer look") ~= nil and textOnScreen("Velvet Smoking Jacket") ~= nil and textOnScreen("Permanent: yours for good") ~= nil)
	-- (Build 136) The owner's report: going to buy, the piece "starts moving away" and won't take
	-- the click. The closer look sprang up from 78% size, 24 px low, with the piece spinning on its
	-- stand for a second and a half: the key and the piece slid out from under the pointer.
	check("Build 136: the piece holds still as its closer look opens (it used to spin away from the pointer)", find(playerGui, function(d)
		return d:GetAttribute("Spinning") == true
	end) == nil)
	local closerCard = find(playerGui, function(d)
		return d.Name == "BoutiqueCloser"
	end)
	check("...the card arrives calmly (a few pixels, no big spring), so its keys stay under the pointer", closerCard ~= nil and closerCard:GetAttribute("Calm") == true)
	check("...and a closer look at a piece on sale ends in its Buy key (it had none)", textOnScreen("Buy · ") ~= nil and find(playerGui, function(d)
		return d.Name == "BuyRobux" and d:IsA("TextButton") and d.Visible ~= false
	end) ~= nil)
	local turnKey = find(playerGui, function(d)
		return d.Name == "Turn" and d:IsA("TextButton")
	end)
	if turnKey then
		signalOf(turnKey, "Activated"):Fire()
	end
	advance(0.1)
	check("...it still turns round on its stand, at a tap of its own", turnKey ~= nil and find(playerGui, function(d)
		return d:GetAttribute("Spinning") == true
	end) ~= nil)
	advance(1.2)
	check("...then faces you again, its full size", find(playerGui, function(d)
		return d:GetAttribute("Spinning") == true
	end) == nil)
	snapshot("boutique-closer")
	local robuxAsked = #sent
	check("...and its Buy key asks for the piece (the Robux purchase)", pressNamed("BuyRobux") and (function()
		advance(0.5)
		for i = robuxAsked + 1, #sent do
			if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "buy" and sent[i].message[1].item == "look_velvet" then
				return true
			end
		end
		return false
	end)())
	advance(0.5)
	if RootM.isOpen("BoutiqueCloser") then
		press("Close")
	end
	advance(0.5)
	local asked = #sent
	check("Gilt asks first: the price, what you hold, and not enough is said plainly", press("2,000 Gilt") and (function()
		advance(0.5)
		return textOnScreen("Confirm your purchase") ~= nil and textOnScreen("you hold 1,200") ~= nil and textOnScreen("Not enough Gilt") ~= nil
	end)())
	press("Not enough Gilt")
	advance(0.3)
	local spent = false
	for i = asked + 1, #sent do
		if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "buyGilt" then
			spent = true
		end
	end
	check("...and nothing is asked of the server", spent == false)
	press("Not now")
	advance(0.3)
	serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 5000, goldKey = false, credits = {} })
	advance(0.5)
	check("with enough: the price, what's left after, and Buy for the price", press("2,000 Gilt") and (function()
		advance(0.5)
		return textOnScreen("you hold 5,000, 3,000 after") ~= nil and press("Buy for 2,000 Gilt")
	end)() and (function()
		advance(0.5)
		local m = nil
		for i = #sent, 1, -1 do
			if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "buyGilt" then
				m = sent[i].message[1]
				break
			end
		end
		return m ~= nil and m.item == "look_velvet" and m.price == nil
	end)())
	RootM.close()
	advance(0.5)
	serverSays("Shop", { op = "open", panel = "boutique" })
	advance(1)
	press("Offers")
	advance(0.5)
	check("every offer says what it is: permanent, or timed and how", textOnScreen("Permanent: yours for good") ~= nil and textOnScreen("Timed: 30 minutes of play") ~= nil)
	snapshot("boutique-terms")
	RootM.close()
	advance(0.5)

	-- The holidays inside the attractions.
	local HouseEventsM = module("ReplicatedStorage", "Shared", "HouseEvents")
	local AttractionListM = module("ReplicatedStorage", "Shared", "Attractions")
	workspace:SetAttribute(HouseEventsM.attribute("halloween"), workspace:GetServerTimeNow() + 600)
	LocalPlayer:SetAttribute(AttractionListM.ATTRIBUTE, "gala")
	AttractionDress.follow()
	advance(1.6)
	check("in an attraction on a holiday, it's dressed (round the way in, on this screen)", AttractionDress.dressed() == "gala:halloween" and workspace:FindFirstChild("AttractionDress") ~= nil)
	LocalPlayer:SetAttribute(AttractionListM.ATTRIBUTE, nil)
	AttractionDress.follow()
	advance(0.3)
	check("...and undressed on leaving", AttractionDress.dressed() == nil and workspace:FindFirstChild("AttractionDress") == nil)
	workspace:SetAttribute(HouseEventsM.attribute("halloween"), nil)
	-- (No physics here, so nothing stands on a floor: each holiday's pieces are built directly.)
	local built, failed = {}, {}
	for _, h in HouseEventsM.Holidays do
		local f = roblox.Instance.new("Folder")
		for i = 1, 3 do
			local ok, why = pcall(AttractionDress.piece, f, h, roblox.Vector3.new(0, 0, 0), roblox.Vector3.new(0, 0, 1), i)
			if not ok then
				table.insert(failed, h .. ": " .. tostring(why))
			end
		end
		local parts = 0
		for _, d in f:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		if parts > 0 then
			table.insert(built, h)
		end
		f:Destroy()
	end
	check("every holiday's pieces are built (pumpkins, hay, firs, bells, hearts, clovers, eggs)", #failed == 0 and #built == #HouseEventsM.Holidays, if #failed > 0 then failed[1] else table.concat(built, ", "))
	invokeResults.ShopAsk = nil
	check("no errors with the streak, the Boutique's terms and the holidays inside", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7m. The Maison Directory: the Play key, every game on a card (open or locked, what opens it, how
-- far you've come), each card's states, its closer look (how it plays, what it pays, how to open
-- it, the ways there) and the first-visit cards (an attraction's, the Vault's, the auction's)
---------------------------------------------------------------------------------------------------
coroutine.wrap(function()
	local DirectoryPanel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "DirectoryPanel")
	local FirstVisit = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FirstVisit")
	local AuctionPanelM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "AuctionPanel")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local AttractionListM = module("ReplicatedStorage", "Shared", "Attractions")
	local errorsBefore = #errors
	RootM.close()
	advance(0.5)
	local answer = {
		ok = true,
		cards = {
			luxe = { open = true, hauls = 12, best = 9400, banked = 84000, stride = 3 },
			basement = { open = true, stages = 32, deepest = 9, clears = 0 },
			executive = { open = false, invites = 0, sidearm = false, inviteHaul = 8000, invitePrice = 25000, most = 5 },
			gala = { open = true, galaGilt = 2500, giltToday = 600 },
			island = { open = false, keyRank = "Tycoon", keyRankAt = 100000, keyGilt = 25000, keyGems = 250, rankReady = false },
		},
	}
	local guides = {}
	invokeResults.AttractionAsk = function(r)
		if type(r) == "table" and r.op == "directory" then
			return answer
		elseif type(r) == "table" and r.op == "guide" then
			local first = guides[r.what] == nil
			guides[r.what] = true
			return { ok = true, first = first }
		end
		return { ok = false, why = "That isn't something the house does." }
	end
	local function cardsOnScreen()
		local out = {}
		for _, d in playerGui:GetDescendants() do
			if d:IsA("TextButton") and string.sub(d.Name, 1, 5) == "Card_" then
				out[string.sub(d.Name, 6)] = d
			end
		end
		return out
	end
	local playKey = find(playerGui, function(d)
		return d.Name == "PlayKey"
	end)
	check("the Play key: at the top right, first in the row", playKey ~= nil and playKey.Visible == true and playKey.Parent ~= nil and playKey.Parent.Name == "TopRight" and playKey.LayoutOrder < -20)
	local HudM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hud")
	HudM.setSeated(true)
	check("...which steps aside at a table, like Shop", playKey ~= nil and playKey.Visible == false)
	HudM.setSeated(false)
	if playKey then
		signalOf(playKey, "Activated"):Fire()
	end
	advance(0.8)
	local cards = cardsOnScreen()
	local n = 0
	for _ in cards do
		n += 1
	end
	check("Play opens the Maison Directory: every game in the house, six cards", DirectoryPanel.isOpen() and textOnScreen("Every game in the house") ~= nil and n == 6, n)
	check("...each with its name", textOnScreen("Steal a Luxe") ~= nil and textOnScreen("The Maison Basement") ~= nil and textOnScreen("The Executive Suite") ~= nil and textOnScreen("The Grand Ballroom") ~= nil and textOnScreen("The Grand Auction") ~= nil and textOnScreen("Luxury Island") ~= nil)
	check("...and its picture: a treasure of its own on every card", (function()
		for _, b in cards do
			if not find(b, function(d)
				return d.Name == "Treasure" and d:GetAttribute("Piece") ~= nil
			end) then
				return false
			end
		end
		return true
	end)())
	local asked = nil
	for i = #sent, 1, -1 do
		if sent[i].remote == "AttractionAsk" and sent[i].message[1] and sent[i].message[1].op == "directory" then
			asked = sent[i].message[1]
			break
		end
	end
	check("it asks the server which are open (nothing else: no claim, no price)", asked ~= nil and asked.id == nil and asked.what == nil)
	check("how far you've come: hauls and the best, the deepest stage, today's Gilt in the hall", textOnScreen("12 hauls  ·  best 9,400") ~= nil and textOnScreen("Deepest: stage 9 of 32") ~= nil and textOnScreen("Today: 600 of 2,500 Gilt") ~= nil)
	local ex, isl, lux = cards.executive, cards.island, cards.luxe
	local function has(b, name)
		return b ~= nil and find(b, function(d)
			return d.Name == name
		end) ~= nil
	end
	local function chipText(b)
		local c = b and find(b, function(d)
			return d.Name == "Chip"
		end)
		return if c then norm(c.Text) else ""
	end
	check("closed to you: under a lock, saying so", has(ex, "Lock") and has(isl, "Lock") and not has(lux, "Lock") and chipText(ex) == norm("LOCKED") and chipText(isl) == norm("LOCKED") and chipText(lux) == norm("OPEN"), chipText(ex) .. " / " .. chipText(isl))
	check("...with what opens it in place of its line (Build 115: the heist, every hour)", textOnScreen("Every hour, on the hour") ~= nil and textOnScreen("Needs the Island Key") ~= nil)
	check("every card says it opens a closer look", (function()
		for _, b in cards do
			if not find(b, function(d)
				return d.Name == "More" and string.find(norm(d.Text), norm("Closer look"), 1, true) ~= nil
			end) then
				return false
			end
		end
		return true
	end)())
	snapshot("directory")
	-- Its states: pointed at, pressed, let go.
	signalOf(lux, "MouseEnter"):Fire()
	advance(0.2)
	check("pointed at, a card lifts and brightens", lux:GetAttribute("Look") == "over")
	signalOf(lux, "MouseButton1Down"):Fire()
	advance(0.1)
	check("...pressed, it gives a little", lux:GetAttribute("Look") == "down")
	signalOf(lux, "MouseButton1Up"):Fire()
	signalOf(lux, "MouseLeave"):Fire()
	advance(0.2)
	check("...and rests again", lux:GetAttribute("Look") == "rest")
	-- The closer look of one that's closed: how to open it first.
	signalOf(ex, "Activated"):Fire()
	advance(0.8)
	-- (Build 137) A picture first: three beats, three facts; the full rules folded away.
	local function rulesShown()
		local rules = find(playerGui, function(d)
			return d.Name == "Rules" and d:IsA("Frame") and d.Parent and d.Parent.Name == "Body"
		end)
		return rules ~= nil and rules.Visible
	end
	check("a tap: its closer look, over the cards, as a picture: three beats and three facts", RootM.isOpen("DirectoryCard") and textOnScreen("Join by the hour") ~= nil and textOnScreen("Find 7 clues") ~= nil and textOnScreen("Crack the vault") ~= nil and textOnScreen("Every hour") ~= nil and textOnScreen("Up to 20") ~= nil and textOnScreen("2,000,000") ~= nil)
	check("...the full rules folded away under a key", not rulesShown() and textOnScreen("Full rules") ~= nil)
	press("Full rules")
	advance(0.3)
	check("...and there at a tap: how it plays and what it pays", rulesShown() and textOnScreen("How it plays") ~= nil and textOnScreen("What it pays") ~= nil)
	check("...how to get in: when it opens, in plain words (open to everyone, every hour)", textOnScreen("How to get in") ~= nil and textOnScreen("The Suite opens to everyone at the top of every hour.") ~= nil)
	check("...no invitation, no stun pistol any more", textOnScreen("invitation") == nil and textOnScreen("stun pistol") == nil)
	check("...the three steps of how it plays (the maze's seven clues, the vault's code)", textOnScreen("find the seven clues") ~= nil and textOnScreen("Type the code at the vault door") ~= nil)
	press("Hide the rules")
	advance(0.3)
	check("...and folded again", not rulesShown() and textOnScreen("Full rules") ~= nil)
	check("...and the ways there: Take me there, Walk me there, Back", textOnScreen("Take me there") ~= nil and textOnScreen("Walk me there") ~= nil and textOnScreen("Back") ~= nil)
	snapshot("directory-locked")
	local walks = sentOps("Travel", "way")
	press("Walk me there")
	advance(0.3)
	local last = sent[#sent]
	check("Walk me there asks for the Concierge's arrows to its room (nobody is moved)", sentOps("Travel", "way") == walks + 1 and last.remote == "Travel" and last.message.place == "midnight" and not DirectoryPanel.isOpen())
	serverSays("Travel", { op = "way", place = "midnight", name = "The Executive's Anteroom", at = Vector3.new(40, 4, 0) })
	advance(0.5)
	-- (Build 109) Every panel has the house's close key at its top right; the Directory had none.
	DirectoryPanel.open()
	advance(0.8)
	local closeKey = find(playerGui, function(d)
		return d.Name == "CloseKey" and d:IsA("TextButton")
	end)
	check("Build 109: the Directory has a close key, top right, and it closes it", closeKey ~= nil and closeKey.Text == "×" and (function()
		signalOf(closeKey, "Activated"):Fire()
		advance(0.6)
		return not DirectoryPanel.isOpen()
	end)())
	-- Back to the cards: the one looked at keeps its gold edge.
	DirectoryPanel.open()
	advance(0.8)
	cards = cardsOnScreen()
	check("opened again: the card last looked at is marked", cards.executive ~= nil and cards.executive:GetAttribute("Look") == "selected")
	signalOf(cards.luxe, "Activated"):Fire()
	advance(0.8)
	check("an open one: what it pays, and you so far", textOnScreen("⅕ of each haul") ~= nil and find(playerGui, function(d)
		return d.Name == "SoFar" and d:IsA("TextLabel") and d.Text ~= ""
	end) ~= nil and textOnScreen("How to open it") == nil)
	local goes = sentOps("Travel", "go")
	press("Take me there")
	advance(0.3)
	last = sent[#sent]
	check("Take me there asks the house to take you to its room", sentOps("Travel", "go") == goes + 1 and last.message.place == "velvet")
	-- Standing at its door: Go in.
	answer.here = "luxe"
	DirectoryPanel.open()
	advance(0.8)
	cards = cardsOnScreen()
	check("standing in its room: the card says you're here", chipText(cards.luxe) == norm("YOU'RE HERE"))
	signalOf(cards.luxe, "Activated"):Fire()
	advance(0.8)
	local before = #sent
	check("...and its closer look offers Go in", press("Go in"))
	advance(0.3)
	local went = nil
	for i = before + 1, #sent do
		if sent[i].remote == "AttractionAsk" and sent[i].message[1] and sent[i].message[1].op == "go" then
			went = sent[i].message[1]
		end
	end
	check("...which asks the server to go in (the server checks the door)", went ~= nil and went.id == "luxe")
	answer.here = nil
	-- At a table, or inside an attraction: the ways there are dimmed and say why.
	LocalPlayer:SetAttribute(AttractionListM.ATTRIBUTE, "basement")
	DirectoryPanel.open()
	advance(0.8)
	cards = cardsOnScreen()
	check("inside one: its card says so", chipText(cards.basement) == norm("YOU'RE IN IT"))
	signalOf(cards.gala, "Activated"):Fire()
	advance(0.8)
	local goKey = find(playerGui, function(d)
		return d.Name == "Key_Go" and d:IsA("TextButton")
	end)
	check("...and elsewhere's ways there are dimmed, saying why", goKey ~= nil and goKey:GetAttribute("Disabled") == true and textOnScreen("You're in The Maison Basement: leave it by its way out first.") ~= nil)
	goes = sentOps("Travel", "go")
	press("Take me there")
	advance(0.3)
	check("...and do nothing", sentOps("Travel", "go") == goes and RootM.isOpen("DirectoryCard"))
	press("Back")
	advance(0.5)
	check("Back: the cards again", RootM.isOpen("Directory") and not RootM.isOpen("DirectoryCard"))
	RootM.close()
	advance(0.5)
	LocalPlayer:SetAttribute(AttractionListM.ATTRIBUTE, nil)
	check("Close puts the Directory away", not DirectoryPanel.isOpen())
	-- The Menu's first tile opens it too.
	module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "MenuPanel").open()
	advance(0.6)
	check("the Menu's first tile: Every game", (function()
		local t = find(playerGui, function(d)
			return d.Name == "Tile_directory"
		end)
		return t ~= nil and t.LayoutOrder == 1
	end)())
	RootM.close()
	advance(0.5)

	-- The first time inside an attraction: how it works, once.
	serverSays("Attraction", { op = "entered", id = "basement", first = true })
	advance(0.8)
	check("the first time in: a card of how it works (checkpoints, purses, skips)", FirstVisit.showing() and textOnScreen("First time here") ~= nil and textOnScreen("Stand on each checkpoint's pad") ~= nil and textOnScreen("A skip costs Gems, more on deeper stages") ~= nil)
	snapshot("first-visit")
	check("...out of the way: at the top, clear of the thumbstick, the jump button and the what-to-do-next card", (function()
		local g = playerGui:FindFirstChild("FirstVisit", true)
		return g ~= nil and g.AnchorPoint.Y == 0 and g.Position.Y.Scale == 0 and g.Position.Y.Offset < 200 and g.Position.X.Offset + g.Size.X.Offset / 2 <= module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").size().X - 12 - 300
	end)())
	press("Got it")
	advance(0.3)
	check("...Got it puts it away", not FirstVisit.showing())
	serverSays("Attraction", { op = "left", id = "basement", why = "home" })
	advance(0.5)
	serverSays("Attraction", { op = "entered", id = "basement", first = false })
	advance(0.5)
	check("...and after that, only its line", not FirstVisit.showing() and textOnScreen("First time here") == nil)
	serverSays("Attraction", { op = "left", id = "basement", why = "home" })
	advance(7)
	serverSays("Attraction", { op = "entered", id = "luxe", first = true })
	advance(0.5)
	serverSays("Attraction", { op = "left", id = "luxe", why = "home" })
	advance(0.3)
	check("...and it goes when you leave", not FirstVisit.showing())
	-- The Vault, the first time: asked of the server, once.
	FirstVisit.room("vault")
	advance(0.5)
	check("the Vault the first time: how the collection is kept", textOnScreen("Set four under the domes") ~= nil and textOnScreen("everyone, your friends, or only you") ~= nil)
	press("Got it")
	advance(0.3)
	FirstVisit.room("vault")
	advance(0.5)
	check("...and never again", not FirstVisit.showing())
	-- The Grand Auction, the first time: how bidding works, inside its own screen.
	invokeResults.AuctionAsk = { ok = true, now = 0, lots = {} }
	serverSays("Attraction", { op = "panel", id = "auction" })
	advance(0.8)
	check("the Grand Auction the first time: how bidding works, in its own screen", AuctionPanelM.isOpen() and textOnScreen("how bidding works") ~= nil and textOnScreen("Outbid, it comes straight back") ~= nil)
	snapshot("auction-first")
	RootM.close()
	advance(0.5)
	serverSays("Attraction", { op = "panel", id = "auction" })
	advance(0.8)
	check("...and not the next time", AuctionPanelM.isOpen() and textOnScreen("how bidding works") == nil)
	RootM.close()
	advance(0.5)
	do
		-- (Build 98) Luxury Island closed for now: its card says Coming soon, and its keys there are dimmed.
		answer.cards.island.comingSoon = true
		DirectoryPanel.open()
		advance(0.8)
		local soonCard = cardsOnScreen().island
		local soonChip = soonCard and find(soonCard, function(d)
			return d.Name == "Chip"
		end)
		check("Build 98: Luxury Island's card: Coming soon (chip and line), not its key's steps", soonChip ~= nil and norm(soonChip.Text) == norm("COMING SOON") and textOnScreen("Coming soon") ~= nil and textOnScreen("Needs the Island Key") == nil)
		RootM.close()
		advance(0.5)
		answer.cards.island.comingSoon = nil
	end
	invokeResults.AuctionAsk = nil
	invokeResults.AttractionAsk = nil
	check("no errors with the Directory and the first-visit cards", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7b. The Luxe Lucky Boxes (odds before the key, the guarantee, a policy gate) and AFK mode
---------------------------------------------------------------------------------------------------
;(function()
	local errorsBefore = #errors
	local LB = module("ReplicatedStorage", "Shared", "LuckyBoxes")
	local Panel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "LuckyBoxPanel")
	local Afk = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "AfkMode")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local curioWas = invokeResults.CurioAsk
	local asked = {}
	local allowed = false
	invokeResults.CurioAsk = function(req)
		table.insert(asked, req)
		if req.op == "luckyState" then
			if not allowed then
				return { ok = true, allowed = false, why = "Lucky Boxes aren't available on your account: Roblox's settings for it don't allow paid random items. The Cabinet sells the exact curio you choose.", boxes = {}, log = {} }
			end
			local boxes = {}
			for _, id in LB.Order do
				local b = LB.Boxes[id]
				local odds = {}
				for _, o in LB.odds(id) do
					table.insert(odds, { id = o.id, rarity = o.rarity, chance = o.chance, held = if o.rarity == "Rare" then 2 else 0 })
				end
				table.insert(boxes, { id = id, gems = b.gems, gilt = b.gilt, odds = odds, mut = { gold = b.mut.gold, diamond = b.mut.diamond, rainbow = b.mut.rainbow, plain = LB.plain(id) }, pity = { at = b.pity.at, rarity = b.pity.rarity, left = b.pity.at - 3 }, opened = 3 })
			end
			return { ok = true, allowed = true, boxes = boxes, log = {}, gems = 1000, gilt = 0, lately = { { name = "Bo", id = LB.pool("Legendary")[1], rarity = "Legendary", mut = "gold", box = "velvet" } } }
		elseif req.op == "luckyOpen" then
			return { ok = true, gems = 435, gilt = 0, result = { box = "noir", id = LB.pool("Mythic")[1], rarity = "Mythic", mut = "gold", new = true, count = 1, stars = 1, pityLeft = 4, pay = "gems", price = 565 } }
		end
		if type(curioWas) == "function" then
			return curioWas(req)
		end
		return curioWas
	end
	-- The showroom's prompt: only when Roblox's policy allows paid random items.
	local prompt = nil
	for _, root in CollectionService:GetTagged("LuckyShowroom") do
		for _, d in root:GetDescendants() do
			if d:IsA("ProximityPrompt") and d.Name == "LuckyBoxPrompt" then
				prompt = d
			end
		end
	end
	if not prompt then
		-- (The Grand Ballroom is built when the house opens it; here the showroom is built alone.)
		local room = module("ServerScriptService", "Server", "World", "LuckyShowroom").build(workspace, roblox.CFrame.new(0, 0, 600), 1.5)
		advance(0.2)
		for _, d in room:GetDescendants() do
			if d:IsA("ProximityPrompt") and d.Name == "LuckyBoxPrompt" then
				prompt = d
			end
		end
	end
	check("the Lucky Box showroom is built, its prompt hidden until Roblox's policy says", prompt ~= nil and prompt.Enabled == false)
	LocalPlayer:SetAttribute("PaidRandomAllowed", true)
	advance(0.2)
	check("...and shown once it does", prompt ~= nil and prompt.Enabled == true)
	allowed = true
	services.ProximityPromptService.PromptTriggered:Fire(prompt)
	advance(0.8)
	check("its prompt opens the boxes", Panel.isOpen() and textOnScreen("Pick a box") ~= nil)
	check("...the three boxes, each with its price in Gems", textOnScreen("Gilded") ~= nil and textOnScreen("Velvet") ~= nil and textOnScreen("Noir") ~= nil and textOnScreen("100 Gems") ~= nil and textOnScreen("565 Gems") ~= nil)
	check("...a key for Gems and one for Gilt, saying when there's too little", textOnScreen("Open  ·  100 Gems") ~= nil and textOnScreen("Insufficient Gilt") ~= nil and textOnScreen("You hold 1,000 Gems and 0 Gilt") ~= nil)
	check("...every brainrot's chance, before the key", textOnScreen("10%") ~= nil and textOnScreen("7.5%") ~= nil and textOnScreen("0.5%") ~= nil and textOnScreen("You hold 2") ~= nil)
	check("...the mutation odds", textOnScreen("Gold 8%") ~= nil and textOnScreen("Rainbow 0.5%") ~= nil)
	check("...and the guarantee counter: one big figure, the opens to a sure one", textOnScreen("opens to a sure Legendary or better") ~= nil and find(playerGui, function(d)
		return d.Name == "Big" and d:GetAttribute("Value") == "17"
	end) ~= nil)
	check("...and what lately came out here, as it came", textOnScreen("Lately in this house") ~= nil and textOnScreen("Bo: Gold") ~= nil)
	snapshot("lucky-boxes")
	pressNamed("Box_noir")
	advance(0.4)
	check("choosing the Noir shows its own odds", textOnScreen("23%") ~= nil and textOnScreen("15.5%") ~= nil and textOnScreen("guaranteed within 1 opens") == nil)
	press("Insufficient Gilt")
	advance(0.3)
	check("too little Gilt: Insufficient Gilt, Gotta get more lol, opens nothing", textOnScreen("Gotta get more lol") ~= nil and asked[#asked].op ~= "luckyOpen")
	pressNamed("Box_noir")
	advance(0.4)
	-- The reel: the result where it stops, everything else drawn by the box's odds.
	local seq = 0
	local strip = Panel.reel("gilded", "frogKing", function()
		seq = (seq * 7 + 3) % 97
		return seq / 97
	end)
	local inBox = {}
	for _, o in LB.odds("gilded") do
		inBox[o.id] = true
	end
	check("the reel: the result where it stops, every other brainrot from the box itself", strip[Panel.REEL.at] == "frogKing" and #strip == Panel.REEL.tiles and (function()
		for _, cid in strip do
			if not inBox[cid] then
				return false
			end
		end
		return true
	end)())
	local before = #asked
	check("its Gems key names the price", press("Open  ·  565 Gems"))
	check("...and opens that box for Gems", asked[before + 1] ~= nil and asked[before + 1].op == "luckyOpen" and asked[before + 1].id == "noir" and asked[before + 1].key == "gems")
	advance(0.6)
	check("an open runs on the reel", find(playerGui, function(d)
		return d.Name == "Reel"
	end) ~= nil and textOnScreen("Tap to skip") ~= nil)
	snapshot("lucky-reel")
	advance(5.2)
	check("...stops on what came, its rarity named", textOnScreen("MYTHIC") ~= nil)
	check("Build 103: ...at rest, the marker stands inside the result's own tile (never a neighbour's)", (function()
		local reel = find(playerGui, function(d)
			return d.Name == "Reel"
		end)
		local strip = reel and reel:FindFirstChild("Strip")
		local res = strip and strip:FindFirstChild("Result")
		if not res then
			return false
		end
		local centre = strip.Position.X.Offset + res.Position.X.Offset
		return math.abs(centre - reel.Size.X.Offset / 2) < Panel.REEL.tile / 2
	end)())
	advance(2)
	check("...then the find itself", textOnScreen("From The Noir Box") ~= nil)
	advance(8)
	RootM.close()
	advance(0.5)
	-- A restricted guest: told why, no key.
	allowed = false
	Panel.open()
	advance(0.6)
	check("a restricted guest sees why, and where else brainrots come from, with no key to buy", Panel.isOpen() and textOnScreen("don't allow paid random items") ~= nil and find(playerGui, function(d)
		return d.Name == "Box_gilded" or d.Name == "Odds"
	end) == nil)
	RootM.close()
	advance(0.5)
	LocalPlayer:SetAttribute("PaidRandomAllowed", false)
	advance(0.2)
	check("the policy turning it off hides the prompt", prompt ~= nil and prompt.Enabled == false)
	invokeResults.CurioAsk = curioWas

	-- AFK mode: two minutes idle shows the card; moving or a key ends it; the menu's note.
	LocalPlayer.Idled:Fire(130)
	advance(0.4)
	check("AFK mode after two idle minutes: the card", Afk.active() and textOnScreen("AFK mode") ~= nil and textOnScreen("Move, or press any key") ~= nil)
	check("...says out of the game they earn a fifth, for up to 12 hours", textOnScreen("20% of the rate, for up to 12 hours") ~= nil)
	snapshot("afk-mode")
	UserInputService.InputBegan:Fire({ UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = roblox.Enum.KeyCode.W }, false)
	advance(0.5)
	check("...and a key brings them back", not Afk.active())
	GuiService.MenuOpened:Fire()
	advance(0.6)
	check("Roblox's menu: a big card at the top, before you go (Build 114)", textOnScreen("BEFORE YOU GO") ~= nil and textOnScreen("Gilt an hour") ~= nil or textOnScreen("Brainrots earn offline") ~= nil)
	do
		local note = find(playerGui, function(d)
			return d.Name == "AfkNote"
		end)
		check("...big: most of the width, the rate large, and where you stand today (Hot Spot, Fortune; Build 118: no Grand Tour)", note ~= nil and note.Size.X.Offset >= 400 and note.Size.Y.Offset >= 240 and textOnScreen("GRAND TOUR") == nil and textOnScreen("HOT SPOT NOW") ~= nil and textOnScreen("YOUR FORTUNE") ~= nil, note and tostring(note.Size))
		check("...and says plainly that nothing is lost by leaving", textOnScreen("Nothing is lost when you leave") ~= nil)
	end
	snapshot("afk-note")
	GuiService.MenuClosed:Fire()
	advance(7)
	check("...gone a few seconds after the menu closes", textOnScreen("BEFORE YOU GO") == nil)
	GuiService.MenuOpened:Fire()
	advance(0.6)
	check("...and not shown again straight away (a reminder, not a nag)", textOnScreen("BEFORE YOU GO") == nil)
	GuiService.MenuClosed:Fire()
	advance(0.5)
	check("no errors with the Lucky Boxes or AFK mode", #errors == errorsBefore, errors[errorsBefore + 1])
end)()


---------------------------------------------------------------------------------------------------
-- 7z. (Build 96) The Boutique's new front page, boosters, the Brainrot Market, auras and titles,
-- the Shop key's New mark, booster chips, a first haul's celebration, money moves, the
-- showpiece nameplate's sheen, and the phone's lighter top row
---------------------------------------------------------------------------------------------------
;(function()
	local errorsBefore = #errors
	local RootB = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	RootB.close()
	advance(1)
	local rgb = roblox.Color3.fromRGB
	local R = utf8.char(0xE002)
	local molten = { id = "plate_molten", name = "Molten Gold", kind = "nameplate", kindName = "Nameplate frames", line = "A thick frame of molten gold with light running round it.", robux = 199, giltAlt = 7960, owned = false, style = { frame = rgb(255, 196, 60), fill = rgb(28, 18, 4), line = rgb(255, 236, 170), sweep = { rgb(255, 170, 30), rgb(255, 246, 200) }, shine = true } }
	-- (Build 110) The wardrobe: a drawn outfit and an aura, with their rarities.
	local crown = { id = "look_giltcrown", name = "The Gilded Crown", kind = "look", kindName = "Outfits", rarity = "Legendary", line = "Gold, set with rubies. Heavy is the head.", robux = 399, owned = false, style = { accessory = "crown", colour = rgb(240, 196, 90), accent = rgb(200, 30, 50) } }
	local fizz = { id = "aura_champagnefizz", name = "Champagne Fizz", kind = "aura", kindName = "Auras", rarity = "Rare", line = "Bubbles of pale gold rising round you.", robux = 149, owned = false, style = { particle = "sparkles", colours = { rgb(255, 232, 170), rgb(255, 250, 230) }, rate = 18 } }
	local rain = { id = "emote_makeitrain", name = "Make It Rain", kind = "gesture", kindName = "Emotes", line = "Roblox's cheer, with a storm of cash raining round you that everyone near sees.", robux = 149, giltAlt = 5960, owned = false, style = { base = "cheer", fx = "cash", colour = rgb(110, 220, 120), seconds = 4 } }
	invokeResults.ShopAsk = {
		today = { rain, crown, fizz }, featured = {}, always = { molten },
		season = { id = "harvest", name = "Harvest Nights", price = 599, pieces = {} },
		gilt = {}, goldKey = { owned = false, price = 499 }, ledger = { view = { term = "2026-autumn", page = 2, pages = 50, progress = 0.1, leather = false }, price = 399 },
		guests = {}, standing = "Guest", balance = 50000, credits = {}, offers = {},
		turnsIn = 3 * 3600 + 600,
		boosters = {
			list = {
				{ id = "rush", name = "Gilt Rush", kind = "gilt", mult = 2, seconds = 900, gilt = 5000, estimate = 4200, glyph = "💰", line = "Double Gilt from everything you play, for 15 minutes.", colour = rgb(255, 206, 80) },
				{ id = "grand", name = "Grand Rush", kind = "gilt", mult = 3, seconds = 900, gilt = 15000, glyph = "💎", line = "Three times the Gilt from everything you play, for 15 minutes.", colour = rgb(150, 220, 255) },
				{ id = "midas", name = "Midas Hour", kind = "gilt", mult = 3, seconds = 3600, gilt = 65000, glyph = "👑", line = "Three times the Gilt from everything you play, for a whole hour.", colour = rgb(255, 170, 40) },
				{ id = "overtime", name = "Squad Overtime", kind = "squad", mult = 3, seconds = 3600, gilt = 5000, estimate = 2400, squadRate = 1200, glyph = "🗿", line = "Your brainrot squad fills its tip jar three times as fast, for an hour.", colour = rgb(140, 255, 140), running = 1800 },
			},
			session = { gilt = 4200, minutes = 25 },
		},
		market = {
			{ id = "bananino", name = "Bananino Ballerino", line = "Pirouettes until peeled.", glyph = "🍌", rarity = "Common", gilt = 3000, rate = 40, bought = false },
			{ id = "pizzaVolante", name = "Pizza Volante", line = "A pizza with wings.", glyph = "🍕", rarity = "Rare", gilt = 12000, rate = 200, bought = true },
			{ id = "fenicottero", name = "Fenicottero Finanziere", line = "A flamingo who only invests in pink.", glyph = "🦢", rarity = "Epic", gilt = 25000, rate = 450, bought = false },
			{ id = "frogKing", name = "Le Roi Grenouille", line = "Crowned at a lily pond in 1789.", glyph = "🐸", rarity = "Legendary", gilt = 60000, rate = 1000, bought = false },
		},
		gemPicks = { gems = 300, items = {
			{ id = "aura_golddust", name = "Gold Dust", kind = "aura", gems = 120, glyph = "✨", line = "A drift of gold dust, always.", owned = false, worn = false },
			{ id = "title_legend", name = "Certified Legend", kind = "title", gems = 400, glyph = "🏆", line = "The house has checked. It's official.", owned = false, worn = false, colour = rgb(255, 200, 60) },
			{ id = "comp_fox", name = "Fox Kit", kind = "companion", gems = 250, glyph = "🦊", line = "A little fox at your shoulder.", owned = true, worn = true },
		} },
		ok = true,
	}
	serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 50000, goldKey = false, credits = {}, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
	local sentBefore = #sent
	serverSays("Shop", { op = "open", panel = "boutique" })
	advance(1)
	check("Build 96: the Boutique opens on its Featured page", textOnScreen("Featured") ~= nil and textOnScreen("Gilt Rush") ~= nil)
	check("...saying when the shelves really turn (midnight UTC, the server's clock)", textOnScreen("the next in 3 h 10 min") ~= nil)
	check("...the wardrobe first (an outfit and an aura, rarity said), then boosters and today's brainrots, each with its price", textOnScreen("Outfits · worn where everyone sees them") ~= nil and textOnScreen("The Gilded Crown") ~= nil and textOnScreen("Legendary") ~= nil and textOnScreen("Champagne Fizz") ~= nil and textOnScreen("Le Roi Grenouille") ~= nil and textOnScreen("60,000 Gilt") ~= nil)
	check("...a companion already worn isn't pushed again", textOnScreen("Fox Kit") == nil)
	local seen = false
	for i = sentBefore + 1, #sent do
		if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "seen" then
			seen = true
		end
	end
	check("...and opening it tells the server today's shelves are seen", seen)
	-- (Build 118) The bug the owner kept hitting: "it moves away and I can't buy it". Every Gilt
	-- change sends the purse again, the open Boutique asks for its shelves again, and the reply
	-- carries the balance and a booster's time left: those tick. Drawn again for them, every key was
	-- a new one and a click that began on the old one ended on nothing. Now the very same keys stay.
	do
		local function shelfCard(name: string)
			return find(playerGui, function(d)
				return d.Name == name and d:IsA("Frame")
			end)
		end
		local function shelvesAsked(): number
			local n = 0
			for i = 1, #sent do
				if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "shelves" then
					n += 1
				end
			end
			return n
		end
		local reply = invokeResults.ShopAsk
		local card = shelfCard("Card_look_giltcrown")
		local askedWas = shelvesAsked()
		reply.balance = 51234
		reply.boosters.list[1].running = 770
		reply.turnsIn = 3 * 3600 + 540
		serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 51234, goldKey = false, credits = {}, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
		advance(3)
		check("Build 118: a tick of Gilt asks for the shelves again (to keep them right)...", shelvesAsked() > askedWas)
		check("...and nothing is drawn again for it: the very same keys, where the guest left them", card ~= nil and card.Parent ~= nil and shelfCard("Card_look_giltcrown") == card)
		check("...the balance at the foot follows at once", textOnScreen("51,234 Gilt") ~= nil)
		-- A real change (a piece bought elsewhere) while a button is held waits for the release.
		local held = true
		UserInputService.IsMouseButtonPressed = function()
			return held
		end
		local todayWas = reply.today
		reply.today = { rain, fizz }
		serverSays("Shop", { op = "state", owned = { look_giltcrown = true }, equipped = {}, gilt = 51234, goldKey = false, credits = {}, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
		advance(3)
		check("a change to the shelves while a button is held down: not drawn until it's let go", card.Parent ~= nil)
		held = false
		advance(1)
		check("...then drawn, and the piece that went from the shelf is gone", card.Parent == nil and shelfCard("Card_look_giltcrown") == nil)
		UserInputService.IsMouseButtonPressed = nil
		reply.today = todayWas
		reply.balance = 50000
		reply.boosters.list[1].running = nil
		reply.turnsIn = 3 * 3600 + 600
		serverSays("Shop", { op = "state", owned = {}, equipped = {}, gilt = 50000, goldKey = false, credits = {}, ledger = { page = 2, pages = 50, progress = 0.1, leather = false, term = "2026-autumn" } })
		advance(3)
	end
	snapshot("boutique-featured")
	-- A booster: confirmed first (price, what you hold, what's left), then only its id is sent.
	check("a booster says what it would add at the guest's own pace (the server's sum, as 'about')", textOnScreen("At your pace this visit: about +4,200 Gilt.") ~= nil)
	check("Build 97: one they can't afford says Insufficient Gilt on top and Gotta get more lol under it", textOnScreen("INSUFFICIENT GILT") ~= nil and textOnScreen("Gotta get more lol") ~= nil and textOnScreen("more Gilt to go") == nil)
	check("a booster's key asks first, with the price and what you'll hold after", press("5,000 Gilt") and textOnScreen("Confirm your purchase") ~= nil and textOnScreen("45,000 after") ~= nil)
	snapshot("boutique-confirm")
	local asked = nil
	press("Buy for 5,000 Gilt")
	for i = #sent, 1, -1 do
		if sent[i].remote == "ShopAsk" and sent[i].message[1] and sent[i].message[1].op == "booster" then
			asked = sent[i].message[1]
			break
		end
	end
	check("...and the purchase sends the booster's id only (no price, no time)", asked ~= nil and asked.id == "rush" and asked.gilt == nil and asked.seconds == nil and asked.mult == nil)
	advance(0.5)
	check("the Boosters tab: every booster, one running with its time left, and this visit's Gilt", press("Boosters") and textOnScreen("Squad Overtime") ~= nil and textOnScreen("Running: 30 min left") ~= nil and textOnScreen("This visit you've earned 4,200 Gilt in 25 min.") ~= nil)
	check("...a money move still on the shelf says how it's played", press("Today") and textOnScreen("Wear it, then press G (on a phone, the Emote key).") ~= nil)
	snapshot("boutique-boosters")
	check("the Brainrots tab: today's four, the one had today marked, what each earns", press("Brainrots") and textOnScreen("Pizza Volante") ~= nil and textOnScreen("Yours today") ~= nil and textOnScreen("Earns 1,000 Gilt an hour in your squad") ~= nil)
	check("...never a random pick, said plainly", textOnScreen("never a random pick") ~= nil)
	snapshot("boutique-market")
	invokeResults.GemAsk = { ok = true }
	check("Build 110: the Outfits tab: outfits drawn on your avatar, rarest first", press("Outfits") and textOnScreen("Outfits drawn on your own avatar") ~= nil and textOnScreen("The Gilded Crown") ~= nil)
	check("the Auras tab: the wardrobe's auras, and the Gem Shop's with the Gems held", press("Auras") and textOnScreen("Champagne Fizz") ~= nil and textOnScreen("you hold 300") ~= nil and textOnScreen("Gold Dust") ~= nil)
	snapshot("boutique-style")
	local gemAsked = nil
	press("120 Gems")
	for i = #sent, 1, -1 do
		if sent[i].remote == "GemAsk" and sent[i].message[1] and sent[i].message[1].op == "buy" then
			gemAsked = sent[i].message[1]
			break
		end
	end
	check("...buying an aura goes to the Gem Shop's own counter, by its id", gemAsked ~= nil and gemAsked.id == "aura_golddust")
	check("the Trails tab says what a trail is", press("Trails") and textOnScreen("A streak of light behind you as you move") ~= nil)
	RootB.close()
	advance(1)
	-- The Shop key's New mark.
	local shopKey = find(playerGui, function(d)
		return d.Name == "ShopKey"
	end)
	local pip = shopKey and shopKey:FindFirstChild("NewPip")
	LocalPlayer:SetAttribute("BoutiqueNew", true)
	advance(0.1)
	check("the Shop key wears NEW when the shelves have turned since the guest last looked", pip ~= nil and pip.Visible == true)
	LocalPlayer:SetAttribute("BoutiqueNew", nil)
	advance(0.1)
	check("...and not once they have", pip ~= nil and pip.Visible == false)
	-- A booster's chip, with its real time left.
	LocalPlayer:SetAttribute("BoosterGiltUntil", workspace:GetServerTimeNow() + 600)
	LocalPlayer:SetAttribute("BoosterGiltUntilId", "rush")
	advance(1.2)
	local chip = find(playerGui, function(d)
		return d.Name == "Booster_gilt"
	end)
	check("a Gilt booster running shows its chip and the time it has left", chip ~= nil and chip.Visible and string.find(chip.Text, "×2 GILT", 1, true) ~= nil)
	snapshot("booster-chip")
	LocalPlayer:SetAttribute("BoosterGiltUntil", nil)
	LocalPlayer:SetAttribute("BoosterGiltUntilId", nil)
	advance(1.2)
	check("...gone when it's done", chip ~= nil and not chip.Visible)
	-- A first haul: the big moment; a usual one: just the toast.
	local CelebrateB = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Celebrate")
	local boutiqueOpened = 0
	local was = CelebrateB.openBoutique
	CelebrateB.openBoutique = function()
		boutiqueOpened += 1
	end
	check("which haul is a moment: first, massive, a new best, big; a usual one isn't", CelebrateB.haulKind({ first = true, record = true }) == "first" and CelebrateB.haulKind({ size = "massive", record = true }) == "massive" and CelebrateB.haulKind({ record = true }) == "record" and CelebrateB.haulKind({ size = "big" }) == "big" and CelebrateB.haulKind({}) == nil)
	-- (Said to Steal a Luxe's own screen, as inside it.)
	local LuxeHudB = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "LuxeHud")
	LuxeHudB.on({ op = "banked", worth = 780, base = 780, bonus = 0, gilt = 156, pieces = {}, brainrots = {}, record = true, first = true })
	advance(1.5) -- (the worth counts up for about a second)
	check("a new guest's first haul: YOUR FIRST HAUL! in the middle of the screen, its exact Gilt counted up (Build 102)", textOnScreen("YOUR FIRST HAUL!") ~= nil and textOnScreen("+156 GILT") ~= nil)
	check("Build 149: ...and no key to the Boutique on it: the haul's results come next", boutiqueOpened == 0 and textOnScreen("Spend it in the Boutique ›") == nil)
	snapshot("haul-first")
	advance(4)
	local HaulB = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HaulResults")
	check("...then YOUR FIRST FORTUNE, the celebration gone", HaulB.isOpen() and textOnScreen("YOUR FIRST FORTUNE") ~= nil and textOnScreen("YOUR FIRST HAUL!") == nil)
	press("Claim")
	advance(0.5)
	CelebrateB.openBoutique = was
	advance(8)
	LuxeHudB.on({ op = "banked", worth = 900, base = 900, bonus = 0, gilt = 180, pieces = {}, brainrots = {}, record = false })
	advance(2) -- (the Gilt counts up on the card)
	check("a usual haul: its results card only, no celebration", textOnScreen("CLAIM YOUR FORTUNE") ~= nil and textOnScreen("+180") ~= nil and find(playerGui, function(d)
		return d.Name == "Haul"
	end) == nil)
	advance(6)
	LuxeHudB.on({ op = "banked", worth = 9000, base = 9000, bonus = 0, gilt = 1800, pieces = {}, brainrots = {}, record = false, size = "massive" })
	advance(0.8)
	check("a massive haul: MASSIVE HAUL!", textOnScreen("MASSIVE HAUL!") ~= nil)
	snapshot("haul-massive")
	advance(5)
	-- A money move, drawn round whoever played it.
	local function moneyMoves()
		local n = 0
		for _, d in workspace:GetDescendants() do
			if d.Name == "MoneyMove" then
				n += 1
			end
		end
		return n
	end
	local before = moneyMoves()
	serverSays("Emote", { op = "emote", userId = LocalPlayer.UserId, id = "emote_makeitrain" })
	advance(1.5)
	check("a money move: cash rains round the guest who played it", moneyMoves() > before)
	advance(8)
	check("...and it's all gone after", moneyMoves() == before)
	serverSays("Emote", { op = "emote", userId = LocalPlayer.UserId, id = "gesture_bow" })
	advance(0.5)
	check("an emote with no effect draws nothing", moneyMoves() == before)
	-- The showpiece nameplate's sheen.
	local Shine = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "PlateShine")
	local gui = roblox.Instance.new("BillboardGui")
	gui:SetAttribute("Shine", true)
	local band = roblox.Instance.new("Frame")
	band.Name = "SheenBand"
	band.Parent = gui
	local sheen = roblox.Instance.new("UIGradient")
	sheen.Name = "Sheen"
	sheen.Parent = band
	Shine.animate(gui, 0.1)
	local a = sheen.Offset.X
	Shine.animate(gui, 1.7)
	check("a showpiece frame's sheen sweeps across it", sheen.Offset.X > a)
	-- The phone's top row.
	local how = find(playerGui, function(d)
		return d.Name == "HowToPlayKey"
	end)
	local settingsKey = find(playerGui, function(d)
		return d.Name == "SettingsKey"
	end)
	local HudC = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hud")
	if HudC.folded() then
		check("Build 121: the top row is Play, Shop and Menu on every screen: How to play and Settings are in the Menu", how ~= nil and not how.Visible and settingsKey ~= nil and not settingsKey.Visible)
	else
		check("on a computer How to play and Settings stay on the top row", how ~= nil and how.Visible and settingsKey ~= nil and settingsKey.Visible)
	end
	-- The "New here?" note: under How to play, or on a phone (where it's a Menu tile) under Menu.
	local HudB = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hud")
	local VoiceB = module("ReplicatedStorage", "Shared", "Voice")
	HudB.hideCoach()
	advance(0.5)
	HudB.coachHelp(VoiceB.Guide.coach, 3)
	advance(0.5)
	if HudC.folded() then
		check("the New here? note points at the Menu and says so", textOnScreen(VoiceB.Guide.coachPhone) ~= nil)
	else
		check("on a computer the New here? note points at How to play", textOnScreen(VoiceB.Guide.coach) ~= nil)
	end
	HudB.hideCoach()
	advance(0.5)
	check("no errors on the Boutique's new pages", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 7c. (Build 102) The elevator to the private floors, and only the wings that matter drawn
---------------------------------------------------------------------------------------------------
;(function()
	local errorsBefore = #errors
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	serverSays("Guest", { op = "elevatorMenu", floors = { here = "house", seconds = { suite = 5.5, vault = 5.5, friend = 6.5, house = 5.5 }, friends = { { userId = 77, name = "Bo", open = true }, { userId = 78, name = "Cy", open = false } } } })
	advance(0.6)
	check("Build 102: the elevator's panel: your Suite and Vault with their exact times", textOnScreen("Your Suite  ·  5.5 s") ~= nil and textOnScreen("Your Vault  ·  5.5 s") ~= nil)
	check("...a friend's Suite only when it's open to you (6.5 s), and how many are closed", textOnScreen("Bo's Suite  ·  6.5 s") ~= nil and textOnScreen("Cy's Suite  ·  6.5 s") == nil and textOnScreen("One friend here has their Suite closed to visitors.") ~= nil)
	check("...and no 'Back to the house' while in the house", textOnScreen("Back to the house  ·  5.5 s") == nil)
	snapshot("elevator-panel")
	RootM.close("Elevator")
	advance(0.6)
	serverSays("Guest", { op = "elevator", to = "suite", seconds = 5.5, name = "Your Suite", floor = "PH" })
	advance(0.8)
	local car = find(playerGui, function(d)
		return d.Name == "MaisonElevator"
	end)
	check("Build 102: the ride: the car over the whole screen, the doors shut, where it's going", car ~= nil and textOnScreen("YOUR SUITE") ~= nil and controls.enabled == false)
	snapshot("elevator-ride")
	advance(2.2)
	check("...the floors counted on the way up, between the house and the penthouse", (function()
		local floorLabel = car and find(car, function(d)
			return d.Name == "Floor"
		end)
		return floorLabel ~= nil and floorLabel.Text ~= "L" and floorLabel.Text ~= "PH"
	end)())
	serverSays("Guest", { op = "elevatorArrived", to = "suite" })
	advance(1.2)
	check("...arrived: the doors part, the car goes, and you can move again", find(playerGui, function(d)
		return d.Name == "MaisonElevator"
	end) == nil and controls.enabled == true)
	-- (A ride the server never finishes still opens, a little after its time.)
	serverSays("Guest", { op = "elevator", to = "vault", seconds = 5.5, name = "Your Vault", floor = "V" })
	advance(9.5)
	check("...and never stuck: no word from the server, the doors open anyway", find(playerGui, function(d)
		return d.Name == "MaisonElevator"
	end) == nil and controls.enabled == true)
	-- Only this guest's own wing (and the one they stand in) is drawn here.
	local WingViewM = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "WingView")
	local wings = Instance.new("Folder")
	wings.Name = "PrivateWings"
	wings.Parent = workspace
	for k = 0, 2 do
		local m = Instance.new("Model")
		m.Name = "Wing" .. k
		m:SetAttribute("Wing", k)
		m.Parent = wings
	end
	LocalPlayer:SetAttribute("Wing", 1)
	WingViewM.refresh()
	check("Build 102: only this guest's own wing is drawn on their screen", wings:FindFirstChild("Wing1") ~= nil and wings:FindFirstChild("Wing0") == nil and wings:FindFirstChild("Wing2") == nil)
	LocalPlayer:SetAttribute("WingVisit", 2)
	WingViewM.refresh()
	check("...and a friend's while riding up to it or visiting", wings:FindFirstChild("Wing2") ~= nil and wings:FindFirstChild("Wing0") == nil)
	LocalPlayer:SetAttribute("WingVisit", nil)
	LocalPlayer:SetAttribute("Wing", nil)
	WingViewM.refresh()
	wings:Destroy()
	-- (Build 102) The quiet guide: one step at a time, each once, remembered; and once after an event.
	local GuidanceM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Guidance")
	local GuideHandB = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GuideHand")
	local StateB = module("StarterPlayer", "StarterPlayerScripts", "Client", "State")
	local savedTargets, savedBusy = GuidanceM.targets, GuidanceM.busy
	local key = Instance.new("TextButton")
	key.Name = "GuideTestKey"
	key.Size = roblox.UDim2.fromOffset(100, 40)
	key.Parent = RootM.hud
	GuidanceM.targets = { play = function() return key end, suites = function() return key end, shop = function() return key end, collection = function() return key end }
	GuidanceM.busy = function()
		return false
	end
	GuideHandB.clear()
	RootM.close()
	LocalPlayer:SetAttribute("Level", 2)
	StateB.set("guideStep", 0)
	GuidanceM.reset()
	local t0 = 100000
	GuidanceM.check(t0)
	local early = GuidanceM.check(t0 + 10)
	local first = GuidanceM.check(t0 + 80)
	advance(0.3)
	check("Build 102: the guide waits a while into play, then points at one next step", early == nil and first == "play" and GuideHandB.active() and textOnScreen("Your first Gilt") ~= nil)
	GuideHandB.done()
	advance(0.3)
	check("...Got it: remembered, and the hand goes", StateB.get("guideStep") == 1 and not GuideHandB.active())
	check("...and the next not for a good while", GuidanceM.check(t0 + 120) == nil)
	check("...then the next one, never the same twice", GuidanceM.check(t0 + 400) == "suites")
	GuideHandB.clear()
	LocalPlayer:SetAttribute("Level", 30)
	StateB.set("guideStep", 2)
	check("...and none for a guest long past all this", GuidanceM.check(t0 + 2000) == nil)
	LocalPlayer:SetAttribute("Level", 2)
	StateB.set("guideEvent", 0)
	GuidanceM.afterEvent()
	advance(0.5)
	check("Build 102: after an Admin Abuse night, a newcomer is shown the rest of the house, once", textOnScreen("The house is open every night") ~= nil and StateB.get("guideEvent") == 1)
	GuideHandB.clear()
	GuidanceM.afterEvent()
	advance(0.5)
	check("...and never again", textOnScreen("The house is open every night") == nil)
	StateB.set("guideStep", #GuidanceM.STEPS)
	LocalPlayer:SetAttribute("Level", nil)
	GuidanceM.targets, GuidanceM.busy = savedTargets, savedBusy
	key:Destroy()
	check("no errors from the elevator", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 110) The moment it's yours: shown on the server's word (a granted receipt), closed by a tap.
;(function()
	local errorsBefore = #errors
	serverSays("Shop", { op = "acquired", item = { id = "test-piece", name = "Velvet Throne", kind = "nameplate", kindName = "Nameplates", style = {} } })
	advance(0.6)
	check("Build 110: a granted purchase shows its moment: ACQUIRED and the piece's name", textOnScreen("Acquired") ~= nil and textOnScreen("Velvet Throne") ~= nil)
	advance(0.2)
	check("Build 112: ...and what was bought does a little dance in its dome", find(playerGui, function(d)
		return d.Name == "Art" and d:GetAttribute("Dancing") == true
	end) ~= nil)
	advance(1.8)
	snapshot("acquired")
	check("...with a Lovely key that closes it", press("LOVELY"))
	advance(0.6)
	check("...and it's gone", textOnScreen("Velvet Throne") == nil)
	check("no errors from the Acquired moment", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 116) The season's currency on this screen: its slot in the Gilt bar only while its season
-- is on (its own glyph, never the word "Fests"), a tap opening its stall, a purchase, the toast when
-- some is earned, and nothing at all out of season.
;(function()
	local errorsBefore = #errors
	local FestsM = module("ReplicatedStorage", "Shared", "Fests")
	local bar = find(playerGui, function(d)
		return d.Name == "GiltBar"
	end)
	local slot = bar and bar:FindFirstChild("Fests")
	check("Build 116: out of season, no season's currency in the Gilt bar", slot ~= nil and slot.Visible == false, slot and slot.Visible)
	local wasWidth = bar and bar.Size.X.Offset
	workspace:SetAttribute("FestSeason", "christmas")
	LocalPlayer:SetAttribute("Fests", 125)
	advance(1.5)
	local value = slot and slot:FindFirstChild("Value")
	local icon = slot and slot:FindFirstChild("Icon")
	check("Christmas: the bar shows its Candy Canes, with their own glyph", slot ~= nil and slot.Visible == true and value ~= nil and value.Text == "125" and icon ~= nil and icon.Text == FestsM.byId.christmas.glyph, value and value.Text)
	check("...named for the season, never \"Fests\"", slot ~= nil and slot:GetAttribute("Currency") == "Candy Canes")
	check("...and the bar grows to hold it, still clear of the keys", bar ~= nil and (bar.Size.X.Offset >= (wasWidth or 0)))
	snapshot("fests-bar")
	local stall = {
		ok = true, open = true, season = "christmas", ends = os.time() + 20 * 86400, balance = 125, today = 40, most = FestsM.DAILY,
		brainrot = { id = "festBastoncino", name = "Bastoncino Natalino", price = FestsM.BRAINROT_PRICE, owned = false },
		pieces = {
			{ id = "x1", name = "Peppermint Tux", kind = "look", rarity = "Limited", price = 300, owned = false, limited = true },
			{ id = "x2", name = "Velvet Frame", kind = "nameplate", rarity = "Uncommon", price = 100, owned = false, limited = false },
			{ id = "x3", name = "Snowfall Trail", kind = "trail", rarity = "Rare", price = 160, owned = true, limited = false },
		},
	}
	invokeResults.ShopAsk = stall
	signalOf(slot, "Activated"):Fire()
	advance(1.2)
	local panel = find(playerGui, function(d)
		return d.Name == "FestStall"
	end)
	check("a tap on it opens the season's stall: The Candy Cane Stall", panel ~= nil and textOnScreen("The Candy Cane Stall") ~= nil)
	check("...with the balance in Candy Canes", textOnScreen("You have " .. FestsM.byId.christmas.glyph .. " 125 Candy Canes") ~= nil)
	check("...the season's brainrot first, at its price", find(playerGui, function(d)
		return d.Name == "Piece_festBastoncino"
	end) ~= nil)
	local owned = find(playerGui, function(d)
		return d.Name == "Piece_x3"
	end)
	local ownedKey = owned and owned:FindFirstChild("Buy")
	check("...what's already theirs says so", ownedKey ~= nil and string.find(string.lower(ownedKey.Text), "yours", 1, true) ~= nil, ownedKey and ownedKey.Text)
	local shown = nil
	for _, d in playerGui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(d.Text, "Fests", 1, true) then
			shown = d.Text
		end
	end
	check("...and nowhere on screen says \"Fests\"", shown == nil, shown)
	snapshot("fests-stall")
	invokeResults.ShopAsk = function(request)
		if type(request) == "table" and request.op == "buyFests" then
			return { ok = true, kind = "nameplate", id = "x2", spent = 100, balance = 25 }
		end
		return stall
	end
	local cheap = find(playerGui, function(d)
		return d.Name == "Piece_x2"
	end)
	local key = cheap and cheap:FindFirstChild("Buy")
	if key then
		signalOf(key, "Activated"):Fire()
	end
	advance(0.6)
	local asked = false
	for _, sm in sent do
		if sm.remote == "ShopAsk" and sm.message[1] and sm.message[1].op == "buyFests" and sm.message[1].id == "x2" then
			asked = true
		end
	end
	check("buying asks the house (its price, never the screen's)", asked)
	advance(3)
	local pressed = press("LOVELY")
	advance(0.6)
	press("Close")
	advance(0.6)
	if find(playerGui, function(d)
		return d.Name == "FestStall"
	end) then
		press("Close")
		advance(0.6)
	end
	serverSays("Fests", { op = "earned", n = 25, balance = 150, season = "christmas", today = 65, most = FestsM.DAILY })
	advance(0.5)
	check("earning some: told in Candy Canes (+25 Candy Canes)", textOnScreen("+25 Candy Canes") ~= nil)
	workspace:SetAttribute("FestSeason", "")
	LocalPlayer:SetAttribute("Fests", 0)
	advance(1.5)
	check("the season over: its slot is gone from the bar", slot ~= nil and slot.Visible == false)
	local _ = pressed
	check("no errors from the season's currency", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 114) The small things: the Gilt bar never cut off, a long tip read to its end.
;(function()
	local errorsBefore = #errors
	local GiltBarM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "GiltBar")
	local HintsM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hints")
	local giltWas = LocalPlayer:GetAttribute("Gilt")
	local bar = find(playerGui, function(d)
		return d.Name == "GiltBar"
	end)
	local slot = bar and bar:FindFirstChild("Gilt")
	local value = slot and slot:FindFirstChild("Value")
	local plus = slot and slot:FindFirstChild("More")
	LocalPlayer:SetAttribute("Gilt", 1537580)
	advance(3)
	local HudM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Hud")
	local RootM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	check("Build 114: a seven-figure Gilt shows whole (in full, or 1.54M where the keys leave too little room)", value ~= nil and (value.Text == "1,537,580" or value.Text == "1.54M") and value.Text == GiltBarM.giltText(1537580), value and value.Text)
	check("...in a slot as wide as the figure, the + beside it and never over it", slot ~= nil and value ~= nil and plus ~= nil and slot.Size.X.Offset == GiltBarM.slotWidth(value.Text, true) and value.Size.X.Offset <= -(28 + plus.Size.X.Offset) and plus.Size.X.Offset >= 24, slot and tostring(slot.Size), value and tostring(value.Size))
	do
		local fold = find(playerGui, function(d)
			return d.Name == "GiltFold"
		end)
		local reach = bar and fold and (12 + bar.Size.X.Offset + 8 + fold.Size.X.Offset + 10) * RootM.scale
		check("...and the bar with its ‹ key stays clear of the keys at the top right", reach ~= nil and reach + HudM.width() <= RootM.viewport().X, reach, HudM.width(), RootM.viewport().X)
	end
	snapshot("gilt-long")
	LocalPlayer:SetAttribute("Gilt", 12400000)
	advance(3)
	check("...from ten million, short: 12.4M (the full figure in the Fortune panel)", value ~= nil and value.Text == "12.4M", value and value.Text)
	LocalPlayer:SetAttribute("Gilt", giltWas)
	advance(3)
	local long = "The Grand Prix is open: get in any car on the street and drive it to the start line by the fountain."
	HintsM.show(long)
	advance(0.4)
	local tip = find(playerGui, function(d)
		return d.Name == "Tip" and d:IsA("TextButton")
	end)
	local line = tip and tip:FindFirstChild("Line")
	check("a long tip: the whole line, on as many lines as it needs (never cut off)", tip ~= nil and line ~= nil and line.Text == long and tip.Size.Y.Offset >= 56 and line.TextWrapped == true, tip and tostring(tip.Size))
	snapshot("tip-long")
	if tip then
		signalOf(tip, "Activated"):Fire()
	end
	advance(0.5)
	check("no errors from the Gilt bar or the tip", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 113, the Hot Spot's alone in Build 118) Tonight in the house: the Hot Spot pill at the top and its card.
;(function()
	local errorsBefore = #errors
	local CardM = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "HotSpotCard")
	CardM.refresh()
	advance(0.3)
	local pill = find(playerGui, function(d)
		return d.Name == "HotSpotPill"
	end)
	check("Build 113: a pill at the top names the Hot Spot, with its bonus and the time left", pill ~= nil and pill.Visible ~= false and textOnScreen("HOT SPOT") ~= nil)
	check("Build 118: ...and no Grand Tour stamps on it, anywhere", textOnScreen("TOUR 0/5") == nil and textOnScreen("STAMPED") == nil and textOnScreen("The Grand Tour") == nil)
	if pill then
		signalOf(pill, "Activated"):Fire()
	end
	advance(0.6)
	check("a tap opens the card: the Hot Spot now and next, and a key straight there", textOnScreen("Tonight in the house") ~= nil and textOnScreen("Next:") ~= nil and textOnScreen("Go to the Hot Spot") ~= nil and textOnScreen("The Grand Tour") == nil)
	snapshot("hot-spot")
	local went = nil
	CardM.go = function(place: string)
		went = place
	end
	press("Go to the Hot Spot")
	advance(0.4)
	check("its key goes to the Hot Spot's game, and the card is put away", went == module("ReplicatedStorage", "Shared", "HotSpot").at().id and not module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root").isOpen("HotSpot"))
	-- The house shows the Hot Spot too: a ribbon over that game's doorway tag, and only that one.
	local HotSpotM = module("ReplicatedStorage", "Shared", "HotSpot")
	local AmbientM = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "Ambient")
	AmbientM.hotRibbons()
	local hotId = HotSpotM.at().id
	local shown, wrong, tags = 0, 0, 0
	-- (Door tags hang on the plates in the world, not in PlayerGui.)
	for _, d in game:GetService("Workspace"):GetDescendants() do
		if d.Name == "DoorTag" and d:GetAttribute("AttractionId") ~= nil then
			tags += 1
			local r = d:FindFirstChild("HotRibbon", true)
			if r and r.Visible then
				if d:GetAttribute("AttractionId") == hotId then
					shown += 1
				else
					wrong += 1
				end
			end
		end
	end
	check("the Hot Spot's doorway wears a HOT SPOT ribbon in the house, and no other doorway does", tags > 0 and shown >= 1 and wrong == 0, string.format("%d tags, %d shown, %d wrong (hot: %s)", tags, shown, wrong, hotId))
	-- Each game's own air: the picture eases into the game's grade, and back on leaving.
	local Lighting = game:GetService("Lighting")
	LocalPlayer:SetAttribute("Attraction", "basement")
	advance(2)
	local mood = Lighting:FindFirstChild("AreaMood")
	check("in the Basement the picture takes its warm grade (eased in)", mood ~= nil and mood.TintColor.B < 0.9 and mood.Contrast > 0.1, mood and tostring(mood.TintColor))
	LocalPlayer:SetAttribute("Attraction", "luxe")
	advance(2)
	check("...Steal a Luxe its cool one", mood ~= nil and mood.TintColor.B > mood.TintColor.R)
	LocalPlayer:SetAttribute("Attraction", nil)
	advance(2)
	check("...and back in the house, the house's own picture", mood ~= nil and mood.TintColor.R > 0.99 and mood.TintColor.B > 0.99 and math.abs(mood.Contrast) < 0.01)
	check("no errors from the Hot Spot or the Grand Tour", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 110) What the server says a guest wears is drawn on them: a trail, an outfit, an aurora.
;(function()
	local errorsBefore = #errors
	LocalPlayer:SetAttribute("WornTrail", "trail_ruby")
	LocalPlayer:SetAttribute("WornOutfit", "look_giltcrown")
	LocalPlayer:SetAttribute("WornAura", "aura_borealis")
	advance(0.5)
	local root = character:FindFirstChild("HumanoidRootPart")
	local trail = root and root:FindFirstChild("MaisonTrail")
	check("Build 110: a worn trail streams behind the guest (a Trail on them, in its colours)", trail ~= nil and trail:IsA("Trail") and trail.Attachment0 ~= nil and trail.Attachment1 ~= nil)
	local outfit = character:FindFirstChild("MaisonOutfit")
	local pieces = 0
	local loose = 0
	if outfit then
		for _, d in outfit:GetDescendants() do
			if d:IsA("BasePart") then
				pieces += 1
				if d.CanCollide or not d.Massless or not d:FindFirstChildWhichIsA("Weld") then
					loose += 1
				end
			end
		end
	end
	check("...a worn outfit is drawn on them (the crown), welded, weightless and never in the way", pieces >= 6 and loose == 0, pieces)
	local aurora = 0
	if root then
		for _, d in root:GetDescendants() do
			if d:IsA("Beam") and d.Name == "Aurora" then
				aurora += 1
			end
		end
	end
	check("...and an aurora: curtains of light round them", aurora >= 3, aurora)
	-- (Build 127) As grand as it is rare: Aurora Borealis is Mythic.
	local hubs, swirls, pillar, flames, glyphs, loose2 = 0, 0, 0, 0, 0, 0
	for _, d in character:GetDescendants() do
		if d.Name == "MaisonCircleHub" then
			hubs += 1
		elseif d:IsA("Beam") and d.Name == "Swirl" then
			swirls += 1
		elseif d:IsA("Beam") and d.Name == "Pillar" then
			pillar += 1
		elseif d:IsA("ParticleEmitter") and d.Name == "Flames" then
			flames += 1
		elseif d.Name == "Glyph" and d:IsA("BasePart") then
			glyphs += 1
			if d.CanCollide or d.CanQuery or not d.Massless or not d:FindFirstChildWhichIsA("Weld") then
				loose2 += 1
			end
		end
	end
	check("Build 127: a Mythic aura draws a magic circle under them (two turning, with runes), a pillar of light, six ribbons and flames", hubs == 2 and pillar == 1 and swirls == 6 and flames == 1 and glyphs >= 40, hubs, pillar, swirls, flames, glyphs)
	check("...its pieces welded, weightless, never in the way", loose2 == 0, loose2)
	local body = character:FindFirstChild("MaisonAuraBody")
	check("...and it comes off the whole body (a box the size of them)", body ~= nil and body:FindFirstChildWhichIsA("ParticleEmitter") ~= nil and body.Transparency == 1 and not body.CanCollide)
	local rubyLife = trail and trail.Lifetime or 0
	check("...an Uncommon trail sheds sparkles, but has no core", root:FindFirstChild("TrailSparks", true) ~= nil and root:FindFirstChild("MaisonTrailCore") == nil and rubyLife > 1.5, rubyLife)
	LocalPlayer:SetAttribute("GemTrail", "gtrail_prism")
	LocalPlayer:SetAttribute("WornAura", nil)
	LocalPlayer:SetAttribute("Aura", "aura_golddust")
	advance(0.5)
	local wings = 0
	for _, d in root:GetChildren() do
		if d:IsA("Trail") and d.Name == "MaisonTrailWing" then
			wings += 1
		end
	end
	local prism = root:FindFirstChild("MaisonTrail")
	check("...a Mythic trail (Prism) is longer, with a white core and a ribbon from each shoulder", prism ~= nil and prism.Lifetime > rubyLife and root:FindFirstChild("MaisonTrailCore") ~= nil and wings == 2, wings)
	check("...and a common-or-garden aura (Gold Dust) has no circle and no flames", character:FindFirstChild("MaisonCircleHub") == nil and character:FindFirstChild("Flames", true) == nil and character:FindFirstChild("MaisonAuraBody") ~= nil)
	LocalPlayer:SetAttribute("GemTrail", nil)
	LocalPlayer:SetAttribute("Aura", nil)
	LocalPlayer:SetAttribute("WornTrail", nil)
	LocalPlayer:SetAttribute("WornOutfit", nil)
	LocalPlayer:SetAttribute("WornAura", nil)
	advance(0.3)
	check("...and taken off, they're gone", (root == nil or root:FindFirstChild("MaisonTrail") == nil) and character:FindFirstChild("MaisonOutfit") == nil and character:FindFirstChild("MaisonAuraBody") == nil and character:FindFirstChild("MaisonCircleHub") == nil)
	check("no errors from the wardrobe on screen", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 111) The Christmas Calendar: a grid of gifts, the next one glowing, unwrapped on the
-- server's word and shown as its moment.
;(function()
	local errorsBefore = #errors
	local RootA = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local CalendarA = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "CalendarPanel")
	RootA.close()
	advance(1)
	invokeResults.CalendarAsk = { ok = true, op = "calendar", advent = true, opened = 4, days = 25, step = 0, weeks = 0, total = 4, ready = true, nextIn = 3600 }
	CalendarA.open()
	advance(0.8)
	check("Build 111: the calendar at Christmas is the Christmas Calendar, the fifth gift waiting", textOnScreen("The Christmas Calendar") ~= nil and textOnScreen("Gift 5 is waiting for you") ~= nil and textOnScreen("4 of 25 unwrapped") ~= nil)
	snapshot("advent")
	local cells = find(playerGui, function(d)
		return d.Name == "Gift_25"
	end)
	check("...all twenty-five gifts are there", cells ~= nil)
	local trail = { id = "trail_candycane", name = "Candy Cane Trail", kind = "trail", kindName = "Trails", rarity = "Limited", style = { colour = roblox.Color3.fromRGB(230, 40, 50), colour2 = roblox.Color3.fromRGB(255, 255, 255) } }
	invokeResults.CalendarAsk = { ok = true, op = "calendar", advent = true, gift = 5, gilt = 3000, xp = 0, piece = trail, opened = 5, days = 25, step = 0, weeks = 0, total = 5, ready = false, nextIn = 3600 }
	check("...and the Unwrap key opens it", press("Unwrap gift 5"))
	advance(1.4)
	check("...its moment says what it was, from the server (the Candy Cane Trail, 3,000 Gilt)", textOnScreen("The Candy Cane Trail") ~= nil and textOnScreen("3,000 Gilt") ~= nil)
	snapshot("advent-unwrapped")
	advance(6)
	check("...and the calendar now says today's is unwrapped", textOnScreen("Today's gift is unwrapped") ~= nil)
	RootA.close()
	advance(1)
	check("no errors from the Christmas Calendar", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 129) The house's gifts for time played: the chip bottom left, the panel of eleven, an
-- open one claimed, the favourite card (once, on the server's word) and keeping a broken streak.
;(function()
	local errorsBefore = #errors
	local RootG = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local PG = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "PlayGiftsPanel")
	RootG.close()
	advance(1)
	local function asked(remote, op)
		local n = 0
		for _, m in sent do
			if m.remote == remote and type(m.message) == "table" and type(m.message[1]) == "table" and m.message[1].op == op then
				n += 1
			end
		end
		return n
	end
	local savedHidden = PG.hidden
	PG.hidden = function()
		return false
	end
	PG.start()
	LocalPlayer:SetAttribute("PlayGiftSeconds", 30)
	LocalPlayer:SetAttribute("PlayGiftTaken", "")
	advance(1.2)
	local chip = PG.chip()
	check("Build 129: a gift chip bottom left counts down to the first gift", chip ~= nil and chip.Visible == true and textOnScreen("GIFT IN 0:") ~= nil and chip.AnchorPoint.Y == 1 and chip.Position.X.Offset == 12, chip and chip.Visible)
	LocalPlayer:SetAttribute("PlayGiftSeconds", 75)
	advance(1.2)
	check("...a gift open: it turns gold and says so", (textOnScreen("OPEN YOUR GIFT") or textOnScreen("OPEN GIFT")) ~= nil)
	snapshot("gift-chip")
	local gifts = {}
	local Ladder = module("ReplicatedStorage", "Shared", "PlayGifts")
	for i, g in Ladder.Ladder do
		gifts[i] = { at = g.at, kind = g.kind, name = g.name, glyph = g.glyph, gilt = if g.kind == "gilt" then (g.floor or 0) * 3 else nil, taken = false }
	end
	invokeResults.PlayGiftAsk = { ok = true, seconds = 75, gifts = gifts, allPrice = 99 }
	signalOf(chip, "Activated"):Fire()
	advance(0.8)
	local first = find(playerGui, function(d)
		return d.Name == "Gift1"
	end)
	local last = find(playerGui, function(d)
		return d.Name == "Gift11"
	end)
	check("a press opens the eleven gifts: the first open, the rest later, each with what it gives", RootG.isOpen("PlayGifts") and first ~= nil and first:GetAttribute("State") == "ready" and last ~= nil and last:GetAttribute("State") == "later" and textOnScreen("A gift is waiting") ~= nil and textOnScreen("60K GILT") ~= nil and textOnScreen("2 HR") ~= nil)
	check("...and the shortcut, its price from Roblox, said plainly", textOnScreen("Open every gift now") ~= nil and textOnScreen("lost by playing") ~= nil and textOnScreen("OVERTIME ×2") ~= nil)
	snapshot("play-gifts")
	gifts[1].taken = true
	local answers = {
		claim = { ok = true, kind = "gilt", gilt = 60000, favourite = true },
		state = { ok = true, seconds = 75, gifts = gifts, allPrice = 99 },
	}
	invokeResults.PlayGiftAsk = function(req)
		return answers[req.op]
	end
	local open = first and first:FindFirstChild("Open")
	if open then
		signalOf(open, "Activated"):Fire()
	end
	advance(0.8)
	local again = find(playerGui, function(d)
		return d.Name == "Gift1"
	end)
	check("opened: the claim is the server's, and the tile shows it opened", asked("PlayGiftAsk", "claim") >= 1 and again ~= nil and again:GetAttribute("State") == "taken" and textOnScreen("+60,000 Gilt") ~= nil)
	advance(2)
	check("...then, once, a card asks to favourite the house", RootG.isOpen("Favourite") and textOnScreen("Enjoying the Maison?") ~= nil and textOnScreen("Favourite") ~= nil)
	snapshot("favourite")
	press("Not now")
	advance(0.6)
	check("...and goes when asked", not RootG.isOpen("Favourite"))
	RootG.close()
	advance(0.6)
	-- Every gift opened: the chip steps aside till midnight.
	LocalPlayer:SetAttribute("PlayGiftSeconds", 7300)
	LocalPlayer:SetAttribute("PlayGiftTaken", "1,2,3,4,5,6,7,8,9,10,11")
	advance(1.2)
	check("every gift opened: the chip steps aside", chip ~= nil and chip.Visible == false)
	PG.hidden = savedHidden
	LocalPlayer:SetAttribute("PlayGiftSeconds", nil)
	LocalPlayer:SetAttribute("PlayGiftTaken", nil)

	-- A broken streak: the card to keep it, for Gems.
	local Keep = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "StreakKeep")
	Keep.show(12, 34)
	advance(0.8)
	check("a broken streak: a card offers to keep it today, its price in Gems", RootG.isOpen("StreakKeep") and textOnScreen("Keep your 12 days in a row?") ~= nil and textOnScreen("34") ~= nil and textOnScreen("Let it go") ~= nil)
	snapshot("streak-keep")
	invokeResults.EmpireAsk = { ok = true, count = 13, price = 34, boost = 12 }
	local keep = find(playerGui, function(d)
		return d.Name == "Keep" and d:IsA("TextButton")
	end)
	if keep then
		signalOf(keep, "Activated"):Fire()
	end
	advance(1)
	check("...kept on the server's word", asked("EmpireAsk", "streakRestore") >= 1 and not RootG.isOpen("StreakKeep"))
	invokeResults.EmpireAsk = nil
	RootG.close()
	advance(1)
	check("no errors from the play gifts or the streak card", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 130) Ascension: its card (where you stand, the next level and its price, the Index), the
-- key to rise on the server's word, and its moment.
;(function()
	local errorsBefore = #errors
	local RootA = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local Panel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "AscensionPanel")
	RootA.close()
	advance(1)
	local before = { ok = true, level = 3, max = 20, mult = 1.75, nextMult = 2, price = 78100000, gilt = 90000000, found = 12, all = 54, indexBonus = 0.15, nextIndex = { at = 15, bonus = 0.25 } }
	local after = table.clone(before)
	after.level, after.mult, after.nextMult, after.price = 4, 2, 2.25, 195000000
	local answers = { ascension = before, ascend = { ok = true, level = 4, mult = 2, price = 78100000, nextPrice = 195000000 } }
	invokeResults.EmpireAsk = function(req)
		return answers[req.op]
	end
	local savedGilt = LocalPlayer:GetAttribute("Gilt")
	LocalPlayer:SetAttribute("Gilt", 90000000)
	Panel.open()
	advance(0.8)
	check("Build 130: the Ascension card: your level, what you earn, the next level and its price", RootA.isOpen("Ascension") and textOnScreen("Ascension III") ~= nil and textOnScreen("×1.75, for good") ~= nil and textOnScreen("Next: Ascension IV") ~= nil and textOnScreen("ASCEND  ·  78.1M GILT") ~= nil)
	check("...said plainly: nothing is reset, only Gilt buys it", textOnScreen("Nothing is reset") ~= nil and textOnScreen("Only Gilt buys it") ~= nil)
	local reached = 0
	for i = 1, 8 do
		local chip = find(playerGui, function(d)
			return d.Name == "Step" .. i
		end)
		if chip and chip:GetAttribute("Reached") == true then
			reached += 1
		end
	end
	check("...and the Brainrot Index: 12 of 54 found, three steps reached, the next named", textOnScreen("12 of 54 different brainrots found") ~= nil and reached == 3 and textOnScreen("Find 15 for +25%.") ~= nil, reached)
	snapshot("ascension")
	local rose = nil
	local savedCelebrate = Panel.celebrate
	Panel.celebrate = function(level)
		rose = level
	end
	answers.ascension = after
	local key = find(playerGui, function(d)
		return d.Name == "Ascend" and d:IsA("TextButton")
	end)
	if key then
		signalOf(key, "Activated"):Fire()
	end
	advance(1)
	check("the key: the server raises you, the moment plays, the card shows the next", rose == 4 and textOnScreen("Ascension IV") ~= nil and textOnScreen("Next: Ascension V") ~= nil)
	check("...short of the next: the key says how much more", textOnScreen("GILT MORE TO ASCEND") ~= nil)
	Panel.celebrate = savedCelebrate
	RootA.close()
	advance(0.6)
	-- Its moment, drawn.
	Panel.celebrate(4)
	advance(0.8)
	check("its moment: the medallion in the level's colour", textOnScreen("Everything you earn") ~= nil)
	snapshot("ascension-moment")
	advance(6)
	invokeResults.EmpireAsk = nil
	LocalPlayer:SetAttribute("Gilt", savedGilt)
	check("no errors from Ascension", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 131) The Gilded Wheel (its prizes round a wheel with their chances, the spin the server's,
-- the wheel stopping where it stopped), its chip, and the full tip jar's card (Collect, and the Butler once).
;(function()
	local errorsBefore = #errors
	local RootW = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local Wheel = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "WheelPanel")
	local Rules = module("ReplicatedStorage", "Shared", "Wheel")
	RootW.close()
	advance(1)
	local prizes = {}
	for i, p in Rules.Prizes do
		prizes[i] = { id = p.id, kind = p.kind, name = p.name, chance = Rules.chance(i), gilt = if p.kind == "gilt" then (p.floor or 0) * 2 else nil, jackpot = p.jackpot }
	end
	local answers = {
		wheel = { ok = true, spins = 1, free = true, prizes = prizes, pack = 5, packPrice = 99 },
		wheelSpin = { ok = true, i = 5, id = "hour", kind = "gilt", gilt = 200000, free = true, spins = 0 },
	}
	invokeResults.EmpireAsk = function(req)
		return answers[req.op]
	end
	-- The chip: beside the gifts', while a spin waits.
	local savedHidden = Wheel.hidden
	Wheel.hidden = function()
		return false
	end
	Wheel.start()
	LocalPlayer:SetAttribute("WheelSpins", 1)
	advance(1.2)
	local chip = Wheel.chip()
	check("Build 131: a FREE SPIN chip while a spin waits", chip ~= nil and chip.Visible == true and textOnScreen("FREE SPIN") ~= nil)
	signalOf(chip, "Activated"):Fire()
	advance(0.8)
	local tiles = 0
	for i = 1, 8 do
		if find(playerGui, function(d)
			return d.Name == "Prize" .. i
		end) then
			tiles += 1
		end
	end
	check("...a press opens the wheel: eight prizes, each with its chance, Gilt as their own figure", RootW.isOpen("Wheel") and tiles == 8 and textOnScreen("26%") ~= nil and textOnScreen("2%") ~= nil and textOnScreen("JACKPOT") ~= nil and textOnScreen("2M GILT") ~= nil and textOnScreen("A spin is waiting") ~= nil)
	check("...the rules in a line, and the pack at Roblox's price", textOnScreen("Each prize's chance is on it") ~= nil and textOnScreen("5 spins") ~= nil)
	snapshot("wheel")
	local hops = 0
	local savedHop = Wheel.hop
	Wheel.hop = function()
		hops += 1
	end
	answers.wheel = { ok = true, spins = 0, free = false, prizes = prizes, pack = 5, packPrice = 99 }
	check("SPIN", press("SPIN"))
	advance(1.5)
	-- (Build 134) A real wheel now: the disc turns two whole turns and more, a tick a wedge, and
	-- rests with the server's prize (the fifth: its middle at 202.5°) under the pointer at the top.
	local disc = find(playerGui, function(d)
		return d.Name == "Disc" and d:IsA("Frame") and d.Parent ~= nil and d.Parent.Name == "Stage"
	end) :: Frame?
	local rest = if disc then (disc.Rotation + 202.5) % 360 else -1
	check("the wheel turns two turns and more and stops on the server's prize, paid", hops >= 16 and hops <= 24 and textOnScreen("+200,000 Gilt") ~= nil and Wheel.spinning() == false, hops)
	check("...the server's prize rests under the pointer (and stays there when the card redraws)", rest >= 0 and (rest < 0.5 or rest > 359.5), rest)
	check("...and the card now says none are left", textOnScreen("No spins left today") ~= nil and textOnScreen("TOMORROW") ~= nil)
	Wheel.hop = savedHop
	LocalPlayer:SetAttribute("WheelSpins", 0)
	advance(1.2)
	check("no spins: the chip steps aside", chip.Visible == false)
	RootW.close()
	advance(0.6)
	Wheel.hidden = savedHidden
	invokeResults.EmpireAsk = nil

	-- The full jar: Collect, and the Butler once a session.
	local Jar = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "JarFullCard")
	Jar.show(960000, 199)
	advance(0.8)
	check("a full jar: what's waiting, that the squad has stopped, Collect and the Butler (said plainly)", RootW.isOpen("JarFull") and textOnScreen("960K Gilt waiting") ~= nil and textOnScreen("Collect") ~= nil and textOnScreen("The Butler") ~= nil and textOnScreen("it earns nothing more") ~= nil)
	snapshot("jar-full")
	press("Not now")
	advance(0.6)
	Jar.show(960000, 199)
	advance(0.8)
	check("...the Butler offered once a session only", RootW.isOpen("JarFull") and find(playerGui, function(d)
		return d.Name == "Butler" and d:IsA("TextButton")
	end) == nil)
	RootW.close()
	advance(0.6)
	check("no errors from the wheel or the jar's card", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

-- (Build 139/140) TODAY in the house: its chip (the hunt's count, gold until looked at), its card
-- in three tabs (the day's hunt, the House Rule, the spotlight and the Fund; the week's card and
-- its never-sold prize; friends compared, or an invite), and what the server says.
;(function()
	local errorsBefore = #errors
	local RootT = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "Root")
	local Today = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "TodayPanel")
	local Living = module("ReplicatedStorage", "Shared", "LivingHouse")
	local Weekly = module("ReplicatedStorage", "Shared", "WeeklyContent")
	local W = module("ReplicatedStorage", "Shared", "Wardrobe")
	RootT.close()
	advance(1)
	local function asked(remote, op)
		local n = 0
		for _, m in sent do
			if m.remote == remote and type(m.message) == "table" and type(m.message[1]) == "table" and m.message[1].op == op then
				n += 1
			end
		end
		return n
	end
	local wk = Weekly.byId.velvet
	local item = W.get(wk.prize)
	local stamps = {}
	for i, st in Living.Stamps do
		stamps[i] = { kind = st.kind, name = st.name, line = st.line, daily = st.daily, today = i <= 2, n = if i <= 2 then 1 else 0 }
	end
	local state = {
		ok = true,
		enabled = true,
		hourly = 120000,
		week = { id = wk.id, name = wk.name, line = wk.line, glyph = wk.glyph, endsIn = 2 * 86400 + 4 * 3600 },
		hunt = { one = wk.hunt.one, many = wk.hunt.many, glyph = wk.hunt.glyph, total = 6, found = { 1, 3 }, done = false, shared = 0, where = "2 in the Library, 1 in the Foyer, 1 in the Salon", piece = 9600, reward = 120000, endsIn = 5 * 3600 },
		rule = { id = "giants", name = Weekly.Rules.giants.name, line = Weekly.Rules.giants.line, glyph = Weekly.Rules.giants.glyph, on = false, startsIn = 12 * 60, endsIn = 20 * 60 },
		card = { count = 4, need = 6, stamps = stamps, won = false, gilt = 360000, prize = { id = item.id, name = item.name, kind = item.kind, kindName = W.KindNames[item.kind], rarity = item.rarity, line = item.line, style = item.style, owned = false } },
		spotlight = { id = wk.spotlight, name = "The week's star", rarity = "Rare", boost = 1.25, held = 1 },
		fund = { points = 30, target = 48, mine = 9, done = false, endsIn = 1800 },
		regulars = (function()
			-- (Build 143) The Regulars tab: five regular weeks (Fixture), three days this week.
			local RG = module("ReplicatedStorage", "Shared", "Regulars")
			local rungs = {}
			for i, r in RG.Rungs do
				local it = if r.piece then W.get(r.piece) else nil
				rungs[i] = { weeks = r.weeks, name = r.name, line = r.line, gilt = r.hours * 120000, reached = r.weeks <= 5, piece = if it then { id = it.id, name = it.name, kind = it.kind, kindName = W.KindNames[it.kind], rarity = it.rarity, style = it.style, owned = r.weeks <= 5 } else nil }
			end
			return { enabled = true, weeks = 5, title = "Fixture", thisWeek = 3, need = 4, regularNow = false, played = { true, true, false, true, false, false, false }, todayIndex = 4, rest = 1, restMost = 2, next = { weeks = 8, name = "Pillar of the House", toGo = 3 }, rungs = rungs, endsIn = 3 * 86400 + 5 * 3600 }
		end)(),
	}
	local answers = {
		state = state,
		compare = { ok = true, mine = { kinds = 10, stars = 14, total = 54 }, friends = { { userId = 2, name = "Bea", kinds = 12, stars = 20, hunt = 3, theyHave = { { id = "lobsterLuxe", name = "Lobster Luxe" } }, theyHaveCount = 3, youHave = { { id = "pianoPanda", name = "Piano Panda" } }, youHaveCount = 1 } } },
	}
	-- (Build 144) Gifts for friends who play here, and the Circle's week.
	answers.gifts = {
		ok = true, enabled = true, left = 4, sendDaily = 5, opened = 1, receiveDaily = 10, gift = 960, given = 3, got = 2,
		friends = { { userId = 2, name = "Bea", online = true, here = true, sent = false }, { userId = 3, name = "Cal", online = false, here = false, sent = true } },
		circle = { name = "The Velvet Keys", emblem = "🔑", points = 90, target = 120, active = 2, members = 4, met = false, paid = false, mine = 24, share = 10, gilt = 96000, endsIn = 2 * 86400 + 4 * 3600 },
	}
	answers.gift = function(req)
		if req.userId == 2 then
			answers.gifts.left = 3
			answers.gifts.friends[1].sent = true
			return { ok = true, name = "Bea", left = 3 }
		end
		return { ok = false, why = "Gifts go to your friends on Roblox." }
	end
	invokeResults.LivingAsk = function(req)
		local a = answers[req.op]
		if type(a) == "function" then
			return a(req)
		end
		return a
	end
	local savedHidden = Today.hidden
	Today.hidden = function()
		return false
	end
	LocalPlayer:SetAttribute("LivingFound", "1,3")
	LocalPlayer:SetAttribute("LivingStamps", 4)
	LocalPlayer:SetAttribute("LivingPrize", false)
	LocalPlayer:SetAttribute("LivingHuntDone", false)
	Today.start()
	advance(1.2)
	local chip = Today.chip()
	check("Build 139: a TODAY chip with the hunt's count, gold till looked at", chip ~= nil and chip.Visible == true and textOnScreen("HUNT 2/6") ~= nil and chip:GetAttribute("Fresh") == true)
	snapshot("today-chip")
	signalOf(chip, "Activated"):Fire()
	advance(0.8)
	check("...a press opens TODAY: the week, when it really ends", RootT.isOpen("Today") and textOnScreen(wk.name) ~= nil and textOnScreen("ends in 2d 4h") ~= nil and asked("LivingAsk", "state") >= 1)
	local dot1 = find(playerGui, function(d)
		return d.Name == "Dot1"
	end)
	local dot2 = find(playerGui, function(d)
		return d.Name == "Dot2"
	end)
	check("...the day's hunt: what to find, a dot a piece (found ones lit), where the rest are", textOnScreen("Find 6 " .. wk.hunt.many) ~= nil and dot1 ~= nil and dot1:GetAttribute("Found") == true and dot2 ~= nil and dot2:GetAttribute("Found") == false and textOnScreen("2 in the Library") ~= nil)
	check("...what a piece pays and all six pay, the server's figures", textOnScreen("Each +9,600 Gilt") ~= nil and textOnScreen("All 6 +120K") ~= nil)
	check("...today's House Rule and when it's next", textOnScreen(Weekly.Rules.giants.name) ~= nil and textOnScreen("next in 12m") ~= nil)
	check("...the spotlight (+25% all week) and the House Fund (30 of 48, yours 9)", textOnScreen("Earns +25%") ~= nil and textOnScreen("30 / 48") ~= nil and textOnScreen("Yours: 9") ~= nil)
	snapshot("today")
	advance(1.2)
	check("...looked at: the chip stops calling", chip:GetAttribute("Fresh") == false)
	check("the week's card tab", press("Week's card"))
	advance(0.8)
	check("...the stamps (4 of 6), how each is earned, which are done today", textOnScreen("4 of 6 stamps") ~= nil and textOnScreen("done today") ~= nil and textOnScreen("once a week") ~= nil)
	check("...the prize: named, never sold, and its Gilt", textOnScreen(item.name) ~= nil and textOnScreen("never sold") ~= nil and textOnScreen("+360K Gilt with it") ~= nil)
	snapshot("today-card")
	check("the friends tab", press("Friends"))
	advance(0.8)
	check("...a friend's collection beside yours: what she has that you don't, and the other way", textOnScreen("They have 3 you don't: Lobster Luxe and 2 more") ~= nil and textOnScreen("You have 1 they don't: Piano Panda") ~= nil and asked("LivingAsk", "compare") >= 1)
	do
		-- (Build 144) Gifts for friends, and the Circle's week.
		check("Build 144: gifts for friends: how many are left today, what one's worth to them, what's been opened", textOnScreen("4 of 5 gifts left today") ~= nil and textOnScreen("Each +960 Gilt for them") ~= nil and textOnScreen("Opened today: 1/10") ~= nil and asked("LivingAsk", "gifts") >= 1)
		check("...each friend who plays here, where they are, and whether they've had one today", textOnScreen("Bea · here") ~= nil and textOnScreen("Cal") ~= nil and textOnScreen("Sent ✓") ~= nil)
		check("...the Circle's week: its name, the points against the goal, the guest's own share, what it pays", textOnScreen("🔑 The Velvet Keys") ~= nil and textOnScreen("90 of 120 points") ~= nil and textOnScreen("Your share: 24 points ✓") ~= nil and textOnScreen("+96K Gilt for you") ~= nil and textOnScreen("This week ends in 2d 4h") ~= nil)
		snapshot("today-friends")
		local sendKey = find(playerGui, function(d)
			return d:IsA("TextButton") and d.Name == "Send" and d.Parent ~= nil and d.Parent.Name == "Gift1"
		end)
		check("...Send (on Bea's row): the server is asked, the gift said, the tab shows it sent", sendKey ~= nil and (function()
			signalOf(sendKey, "Activated"):Fire()
			advance(0.8)
			return asked("LivingAsk", "gift") == 1 and textOnScreen("It waits for Bea in any server. 3 left today.") ~= nil and textOnScreen("3 of 5 gifts left today") ~= nil
		end)())
	end
	answers.compare = { ok = true, mine = { kinds = 10, stars = 14, total = 54 }, friends = {} }
	answers.gifts = { ok = true, enabled = true, left = 5, sendDaily = 5, opened = 0, receiveDaily = 10, gift = 960, given = 0, got = 0, friends = {} }
	local invited = 0
	local savedInvite = Today.invite
	Today.invite = function()
		invited += 1
	end
	Today.open("friends")
	advance(0.8)
	check("...no friends here: why hunting together helps, and an invite", textOnScreen("No friends in this server") ~= nil and press("Invite a friend to hunt") and invited == 1)
	check("...no friends who play here yet: a gift can wait for them, and an invite; no Circle: where to find one", textOnScreen("None of your friends play here yet") ~= nil and press("Invite a friend") and invited == 2 and textOnScreen("Not in a Circle yet") ~= nil and textOnScreen("Livre d'Or") ~= nil)
	snapshot("today-invite")
	do
		-- (Build 144) The server still looking (in the background): said; told it's done, the tab shows them.
		answers.gifts = { ok = true, enabled = true, left = 5, sendDaily = 5, opened = 0, receiveDaily = 10, gift = 960, friends = {}, looking = true }
		Today.open("friends")
		advance(0.8)
		check("Build 144: the server still looking for friends who play here: said, no invite yet", textOnScreen("Looking for your friends who play here") ~= nil and textOnScreen("None of your friends play here yet") == nil)
		answers.gifts = { ok = true, enabled = true, left = 5, sendDaily = 5, opened = 0, receiveDaily = 10, gift = 960, friends = { { userId = 4, name = "Dot", online = true, here = false, sent = false } } }
		Today.heard({ op = "giftsReady" })
		advance(0.8)
		check("...told the looking is done: the tab shows them", textOnScreen("Dot · online") ~= nil and textOnScreen("Looking for your friends") == nil)
	end
	Today.invite = savedInvite
	do
		-- (Build 143) The Regulars tab.
		check("the Regulars tab", press("Regulars"))
		advance(0.8)
		local d1 = find(playerGui, function(d)
			return d.Name == "Day1"
		end)
		local d3 = find(playerGui, function(d)
			return d.Name == "Day3"
		end)
		check("...this week: 3 of 4 days, the days lit Monday to Sunday, what makes it a regular week", textOnScreen("3 of 4 days") ~= nil and d1 ~= nil and d1:GetAttribute("Played") == true and d3 ~= nil and d3:GetAttribute("Played") == false and textOnScreen("Come 1 more day this week to make it a regular week") ~= nil)
		check("...when the week really ends", textOnScreen("This week ends in 3d 5h") ~= nil)
		check("...the ladder: her title and weeks, counted for good, and how far to the next", textOnScreen("Fixture · 5 regular weeks") ~= nil and textOnScreen("never takes one back") ~= nil and textOnScreen("3 more regular weeks to Pillar of the House") ~= nil)
		check("...every rung, reached ones ticked, with its Gilt and piece", textOnScreen("✓  4 weeks · Fixture · +360K Gilt · The Brass Key (rare aura)") ~= nil and textOnScreen("○  8 weeks · Pillar of the House") ~= nil and textOnScreen("52 weeks · Heart of the House") ~= nil)
		check("...and the rest days banked, and what they do", textOnScreen("1 of 2 banked") ~= nil and textOnScreen("your daily streak holds") ~= nil)
		snapshot("today-regulars")
	end
	RootT.close()
	advance(0.6)
	-- What the server says.
	local flew, prized = 0, nil
	local savedGilt, savedPrize = Today.gilt, Today.prize
	Today.gilt = function(n)
		flew += n
	end
	Today.prize = function(p)
		prized = p
	end
	Today.heard({ op = "found", i = 2, gilt = 9600, found = 3, total = 6, one = wk.hunt.one, where = "1 in the Foyer" })
	advance(0.5)
	check("a find: Gilt into the bar, a toast with how many and where the rest are", flew == 9600 and textOnScreen("Found a " .. wk.hunt.one) ~= nil and textOnScreen("3 of 6") ~= nil)
	Today.heard({ op = "found", i = 4, gilt = 9600, found = 4, total = 6, one = wk.hunt.one, by = "Bea", where = "1 in the Foyer" })
	advance(0.5)
	check("...a friend's find shared: said who", textOnScreen("Bea found one for you") ~= nil)
	Today.heard({ op = "prize", week = wk.name, piece = { id = item.id, name = item.name, kind = item.kind, kindName = "Auras", style = item.style }, gilt = 360000 })
	advance(0.5)
	check("the card filled: the prize revealed, its Gilt flown", prized ~= nil and prized.id == item.id and flew == 9600 * 2 + 360000)
	do
		-- (Build 143) A regular week, and a rung with its piece.
		Today.heard({ op = "regularWeek", weeks = 6, rest = 2, banked = true, title = "Fixture" })
		advance(0.5)
		check("a regular week: said, with the ladder's count and the rest day banked", textOnScreen("A regular week ✓") ~= nil and textOnScreen("6 regular weeks on your ladder · a rest day banked (2)") ~= nil)
		local key = W.get("trail_regular_lamplighter")
		prized = nil
		Today.heard({ op = "rung", name = "Pillar of the House", line = "Eight regular weeks: the lamps light your way.", weeks = 8, gilt = 480000, piece = { id = key.id, name = key.name, kind = key.kind, kindName = "Trails", style = key.style } })
		advance(0.5)
		check("...a rung: its piece revealed, its Gilt flown, its name said", prized ~= nil and prized.id == key.id and flew == 9600 * 2 + 360000 + 480000 and textOnScreen("The House Regulars: Pillar of the House") ~= nil)
	end
	do
		-- (Build 144) A friend's gift opened here (from any server), a gift of ours opened, the Circle's week filled.
		Today.heard({ op = "giftIn", from = 2, name = "Bea", gilt = 960, waiting = 2, canReturn = true })
		advance(0.5)
		check("a friend's gift: who from, its Gilt flown, how to send one back, what waits for tomorrow", flew == 9600 * 2 + 360000 + 480000 + 960 and textOnScreen("A gift from Bea") ~= nil and textOnScreen("send one back: TODAY → Friends") ~= nil and textOnScreen("2 more wait for tomorrow") ~= nil)
		Today.heard({ op = "giftOpened", name = "Cal" })
		advance(0.5)
		check("...a gift we sent, opened: said who", textOnScreen("Cal opened your gift.") ~= nil)
		Today.heard({ op = "circleGoal", name = "The Velvet Keys", gilt = 96000, points = 130, target = 120 })
		advance(0.5)
		check("...the Circle's week filled: said, its Gilt flown", flew == 9600 * 2 + 360000 + 480000 + 960 + 96000 and textOnScreen("The Velvet Keys: the week is filled!") ~= nil)
	end
	Today.gilt, Today.prize = savedGilt, savedPrize
	-- Hunt done: the chip moves on to the card.
	LocalPlayer:SetAttribute("LivingFound", "1,2,3,4,5,6")
	LocalPlayer:SetAttribute("LivingHuntDone", true)
	advance(1.2)
	check("the hunt done: the chip shows the card's count", textOnScreen("CARD 4/6") ~= nil)
	LocalPlayer:SetAttribute("LivingPrize", true)
	advance(1.2)
	check("...and the card won: TODAY ✓", textOnScreen("TODAY ✓") ~= nil)
	-- The pieces in the world: the ones this guest found are hidden on this screen only.
	local Hunt = module("StarterPlayer", "StarterPlayerScripts", "Client", "World", "LivingHunt")
	local hf = Instance.new("Folder")
	hf.Name = "LivingHunt"
	local parts = {}
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Name = "HuntPiece"
		p.Anchored = true
		p.Position = Vector3.new(i * 20, 3, 0)
		p:SetAttribute("Id", i)
		p:SetAttribute("Day", 1)
		local l = Instance.new("PointLight")
		l.Parent = p
		p.Parent = hf
		parts[i] = p
	end
	LocalPlayer:SetAttribute("LivingFound", "1,3")
	hf.Parent = workspace
	advance(0.5)
	local n, left = Hunt.counts()
	check("the day's pieces in the world: the ones found hidden on this screen, the rest shown", n == 3 and left == 1 and parts[1].LocalTransparencyModifier == 1 and parts[2].LocalTransparencyModifier == 0 and parts[3].LocalTransparencyModifier == 1 and parts[1].PointLight.Enabled == false and parts[2].PointLight.Enabled == true, n, left)
	LocalPlayer:SetAttribute("LivingFound", "1,2,3")
	advance(0.5)
	check("...a find hides it at once", parts[2].LocalTransparencyModifier == 1 and select(2, Hunt.counts()) == 0)
	hf:Destroy()
	advance(0.3)
	Today.hidden = savedHidden
	invokeResults.LivingAsk = nil
	for _, a in { "LivingFound", "LivingStamps", "LivingPrize", "LivingHuntDone" } do
		LocalPlayer:SetAttribute(a, nil)
	end
	advance(1.2)
	check("no errors from TODAY", #errors == errorsBefore, errors[errorsBefore + 1])
end)()

---------------------------------------------------------------------------------------------------
-- 8. A respawn hands straight back to the follow camera
---------------------------------------------------------------------------------------------------
camera.CameraType = roblox.Enum.CameraType.Scriptable
LocalPlayer.CharacterAdded:Fire(character)
advance(1)
check("a respawn gives the follow camera back", camera.CameraType == roblox.Enum.CameraType.Custom)
check("and the controls", controls.enabled == true)

;(function()
	-- (Build 147) The thumbnail studio (UI/ShotKit): staged shots for the game's page, in Studio
	-- only, on F7; everything put back as it was when it closes.
	local Kit = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "ShotKit")
	local Lighting = game:GetService("Lighting")
	local K = roblox.Enum.KeyCode
	local function key(code, processed)
		UserInputService.InputBegan:Fire({ UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = K[code] }, processed == true)
	end
	Root.close()
	advance(1)
	local before = {}
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			before[g] = g.Enabled
		end
	end
	local clock, bright = Lighting.ClockTime, Lighting.Brightness
	local camera = workspace.CurrentCamera
	local camType, camCf = camera.CameraType, camera.CFrame
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local rootCf, rootAnchored = hrp and hrp.CFrame, hrp and hrp.Anchored
	local shoulder = char and char:FindFirstChild("RightShoulder", true)
	local shoulderC0 = shoulder and shoulder.C0
	local function stage()
		return workspace:FindFirstChild("MaisonShotKit")
	end
	local function near(a, b)
		return (a - b).Magnitude < 0.05
	end
	check("Build 147: the thumbnail studio, in Studio, shut until F7", Kit.allowed() and not Kit.active() and stage() == nil)
	key("F7", true)
	check("...a key the game already took doesn't open it", not Kit.active())
	key("F7")
	advance(0.2)
	local S = Kit.SHOTS
	local shot = S[1]
	local others = true
	for g in before do
		if g.Enabled then
			others = false
		end
	end
	local kitGui = playerGui:FindFirstChild("MaisonShotKit")
	check("F7: the game's interface gone, the studio's guides up", Kit.active() and others and kitGui ~= nil and kitGui.Enabled)
	check("...shot 1: " .. shot.name .. ", its real brainrots on the floor", stage() ~= nil and #stage():GetChildren() == #shot.cast and #shot.cast >= 3, stage() and #stage():GetChildren())
	check("...its camera, held", camera.CameraType == roblox.Enum.CameraType.Scriptable and near(camera.CFrame.Position, shot.from) and math.abs(camera.FieldOfView - shot.fov) < 0.01, camera.CFrame.Position)
	check("...its light, with the bloom, the grade and the focus", math.abs(Lighting.ClockTime - shot.light.clock) < 0.01 and Lighting:FindFirstChild("MaisonShotBloom") ~= nil and Lighting:FindFirstChild("MaisonShotGrade") ~= nil and Lighting:FindFirstChild("MaisonShotFocus") ~= nil)
	-- (Read from its CFrame: the harness has no physics to move Position with it.)
	check("...the avatar on its mark, held still", hrp ~= nil and hrp.Anchored and math.abs(hrp.CFrame.Position.X - shot.avatar.at.X) < 0.1 and math.abs(hrp.CFrame.Position.Z - shot.avatar.at.Z) < 0.1, hrp and hrp.CFrame.Position)
	check("...and posed (its joints turned, no animation asset)", shoulder == nil or shoulder.C0 ~= shoulderC0)
	check("...and the words: which shot, what it sells, the keys", textOnScreen("SHOT 1 OF " .. #S) ~= nil and textOnScreen(shot.sells) ~= nil and textOnScreen("F7  close") ~= nil)
	do
		-- Every brainrot in every shot is one the house has, and real (shared/Roster).
		local CuriosM = module("ReplicatedStorage", "Shared", "Curios")
		local bad = {}
		for i, sh in S do
			for _, c in sh.cast do
				local cu = CuriosM.byId[c.id]
				if not cu or not cu.real then
					table.insert(bad, i .. ":" .. c.id)
				end
			end
			if sh.avatar and not Kit.POSES[sh.avatar.pose] then
				table.insert(bad, i .. ": pose " .. sh.avatar.pose)
			end
		end
		check("...every shot's cast real brainrots, every pose one the studio knows", #bad == 0, table.concat(bad, ", "))
	end
	snapshot("shot-kit")
	key("RightBracket")
	advance(0.1)
	check("]: the next shot, its own cast and camera", Kit.index() == 2 and #stage():GetChildren() == #S[2].cast and near(camera.CFrame.Position, S[2].from) and textOnScreen("SHOT 2 OF " .. #S) ~= nil)
	key("LeftBracket")
	key("LeftBracket")
	advance(0.1)
	check("[: back, round to the last", Kit.index() == #S and near(camera.CFrame.Position, S[#S].from))
	key("H")
	local guides = kitGui:FindFirstChild("Guides")
	check("H: the guides hidden for the capture", guides ~= nil and guides.Visible == false)
	key("H")
	check("...and back", guides.Visible == true)
	check("P: the camera as a line to paste into the list", string.find(Kit.describe(), "from = Vector3.new(", 1, true) ~= nil)
	local late = Instance.new("ScreenGui")
	late.Name = "LateCard"
	late.Parent = playerGui
	if late.Enabled then
		signalOf(playerGui, "ChildAdded"):Fire(late)
	end
	check("...a card that turns up meanwhile is kept out of the picture too", late.Enabled == false)
	key("F7")
	advance(0.2)
	local restored = true
	for g, was in before do
		if g.Parent and g.Enabled ~= was then
			restored = false
		end
	end
	check("F7 again: closed, the interface as it was", not Kit.active() and restored and playerGui:FindFirstChild("MaisonShotKit") == nil and late.Enabled)
	check("...the brainrots gone, the light and the camera put back", stage() == nil and Lighting:FindFirstChild("MaisonShotBloom") == nil and Lighting:FindFirstChild("MaisonShotFocus") == nil and math.abs(Lighting.ClockTime - clock) < 0.01 and math.abs(Lighting.Brightness - bright) < 0.01 and camera.CameraType == camType and near(camera.CFrame.Position, camCf.Position))
	check("...and the avatar where it was, free to walk, its joints as they were", hrp == nil or (near(hrp.CFrame.Position, rootCf.Position) and hrp.Anchored == rootAnchored and (shoulder == nil or shoulder.C0 == shoulderC0)))
	late:Destroy()
end)()
;(function()
	-- (Build 150) The Luxe Row: your vault's screen, its banner, its prompts, and Play taking you there.
	local RowHudF = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "RowHud")
	local VR = module("ReplicatedStorage", "Shared", "Voice").Row
	check("Build 150: Play took the guest straight to their vault (it asked the house for the Luxe Row)", (function()
		for i = 1, #sent do
			local msg = sent[i].message
			local m = if type(msg) == "table" then msg[1] else nil
			if sent[i].remote == "AttractionAsk" and type(m) == "table" and m.op == "go" and m.id == "row" then
				return true
			end
		end
		return false
	end)())
	-- A piece of the guest's own, and one of a rival's, on the Row's plinths.
	local attractionsF = workspace:FindFirstChild("Attractions") or Instance.new("Folder")
	attractionsF.Name = "Attractions"
	attractionsF.Parent = workspace
	local rowF = Instance.new("Model")
	rowF.Name = "LuxeRow"
	rowF.Parent = attractionsF
	local piecesF = Instance.new("Folder")
	piecesF.Name = "Pieces"
	piecesF.Parent = rowF
	local function piece(owner)
		local m = Instance.new("Model")
		m.Name = "RowPiece"
		m:SetAttribute("Owner", owner)
		local root = Instance.new("Part")
		root.Parent = m
		for _, name in { "Steal", "Sell" } do
			local p = Instance.new("ProximityPrompt")
			p.Name = name
			p.Parent = root
		end
		m.Parent = piecesF
		return m
	end
	local mine = piece(LocalPlayer.UserId)
	local theirs = piece(0)
	LocalPlayer:SetAttribute("RowVault", 3)
	LocalPlayer:SetAttribute("RowTill", 12345)
	LocalPlayer:SetAttribute("RowRate", 39)
	LocalPlayer:SetAttribute("RowPlinths", 8)
	LocalPlayer:SetAttribute("RowFilled", 2)
	LocalPlayer:SetAttribute("RowLock", "locked")
	LocalPlayer:SetAttribute("RowLockEnds", workspace:GetServerTimeNow() + 42)
	LocalPlayer:SetAttribute("RowFirsts", "")
	LocalPlayer:SetAttribute("Attraction", "row")
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "entered", id = "row" })
	serverSays("Attraction", { op = "row", kind = "welcome", vault = 3, away = 5000 })
	advance(0.6)
	check("in the Luxe Row: your vault's screen, YOUR VAULT, its number, what it earns a second", RowHudF.mounted() and textOnScreen(VR.title) ~= nil and textOnScreen("VAULT 3") ~= nil and textOnScreen("+39 Gilt a second") ~= nil)
	check("...the till, and how to collect it", textOnScreen("12,345 Gilt in the till") ~= nil and textOnScreen(VR.tillHint) ~= nil)
	check("...locked, counting down", textOnScreen("LOCKED 0:4") ~= nil)
	check("...its plinths, and two more priced on a key", textOnScreen("2 / 8 plinths") ~= nil and find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Key_RowPlinths" and string.find(d.Text, "+2 PLINTHS", 1, true) ~= nil
	end) ~= nil)
	check("...how it works: the four first steps", textOnScreen(VR.stepsTitle) ~= nil and textOnScreen(VR.steps.b) ~= nil and textOnScreen(VR.steps.c) ~= nil and textOnScreen(VR.steps.s) ~= nil and textOnScreen(VR.steps.l) ~= nil)
	check("...and what it earned while you were away", textOnScreen("5,000 Gilt") ~= nil)
	check("...Back to the Maison at the foot", textOnScreen(VR.leave) ~= nil)
	snapshot("row-vault")
	local function promptOf(m, name)
		for _, d in m:GetDescendants() do
			if d.Name == name then
				return d
			end
		end
		return nil
	end
	check("...Steal hidden on your own piece, Sell shown", promptOf(mine, "Steal").Enabled == false and promptOf(mine, "Sell").Enabled == true)
	check("...Steal shown on a rival's, Sell hidden", promptOf(theirs, "Steal").Enabled == true and promptOf(theirs, "Sell").Enabled == false)
	-- Open, two steps done.
	LocalPlayer:SetAttribute("RowLock", "open")
	LocalPlayer:SetAttribute("RowLockEnds", nil)
	LocalPlayer:SetAttribute("RowFirsts", "bc")
	advance(0.6)
	check("open: says so, and how to lock it", textOnScreen(VR.open) ~= nil and textOnScreen(VR.openHint) ~= nil)
	check("steps done are ticked", textOnScreen("✓  " .. VR.steps.b) ~= nil and textOnScreen("○  " .. VR.steps.s) ~= nil)
	-- Carrying a stolen piece.
	LocalPlayer:SetAttribute("RowCarry", "Diamond Ring")
	advance(0.6)
	check("carrying: a banner says what, and where to take it", textOnScreen("CARRYING DIAMOND RING") ~= nil and textOnScreen(VR.carryHint) ~= nil)
	snapshot("row-carrying")
	LocalPlayer:SetAttribute("RowCarry", nil)
	advance(0.6)
	check("home with it: the banner goes", RowHudF.banner() ~= nil and RowHudF.banner().Visible == false)
	-- Someone stealing yours.
	serverSays("Attraction", { op = "row", kind = "robbing", piece = "Pearl Necklace", thief = "Ben" })
	advance(0.3)
	check("someone stealing yours: told at once, with who and what", textOnScreen("THIEF IN YOUR VAULT") ~= nil and textOnScreen("Ben is stealing your Pearl Necklace") ~= nil)
	advance(7)
	check("...and the alert goes after a few seconds", RowHudF.banner().Visible == false)
	-- Two more plinths: the key asks the house (never a price).
	local plinthKey = find(playerGui, function(d)
		return d:IsA("TextButton") and d.Name == "Key_RowPlinths"
	end)
	local n = #sent
	signalOf(plinthKey, "Activated"):Fire()
	advance(0.3)
	check("+2 plinths asks the house for them by name", #sent > n and sent[#sent].remote == "AttractionAsk" and type(sent[#sent].message) == "table" and sent[#sent].message[1].act == "plinths" and sent[#sent].message[1].price == nil)
	-- All four done: how it works steps aside.
	LocalPlayer:SetAttribute("RowFirsts", "bcsl")
	advance(0.6)
	check("all four first steps done: how it works steps aside", RowHudF.card() ~= nil and RowHudF.card():FindFirstChild("HowItWorks", true) ~= nil and RowHudF.card():FindFirstChild("HowItWorks", true).Visible == false)
	-- A first buy, for a new guest: the welcome gift comes (as after a first haul).
	local FS = module("StarterPlayer", "StarterPlayerScripts", "Client", "UI", "FirstSteps")
	local won = 0
	local was = RowHudF.firstWin
	RowHudF.firstWin = function()
		won += 1
	end
	serverSays("Attraction", { op = "row", kind = "bought", piece = "Gold Bar", rate = 67 })
	advance(0.3)
	check("a first piece bought: said, with what it earns, and counted as the first win", won == 1 and textOnScreen("Gold Bar") ~= nil and textOnScreen("+67 Gilt a second") ~= nil)
	serverSays("Attraction", { op = "row", kind = "bought", piece = "Pearl Necklace", rate = 19 })
	advance(0.3)
	check("...once only", won == 1)
	RowHudF.firstWin = was
	check("...and the first-steps director knows a Row win", type(FS.rowWon) == "function")
	-- Leaving: the screen goes.
	LocalPlayer:SetAttribute("Attraction", nil)
	signalOf(LocalPlayer, "attr:Attraction"):Fire()
	serverSays("Attraction", { op = "left", id = "row", why = "home" })
	advance(0.5)
	check("left the Row: the vault's screen goes", not RowHudF.mounted() and textOnScreen("12,345 Gilt in the till") == nil)
	rowF:Destroy()
end)()
advance(10)
check("no errors at all", #errors == 0, #errors)
;(function()
	-- (Build 125) How much listens every frame (printed, not checked: a number to watch between builds).
	local hb, rs = 0, 0
	for _, h in heartbeat.handlers do
		hb += if h.live then 1 else 0
	end
	for _, h in renderStepped.handlers do
		rs += if h.live then 1 else 0
	end
	print(string.format("per-frame listeners at the end: %d on Heartbeat, %d on RenderStepped", hb, rs))
	-- (Build 126) Every game, panel and show this suite opened has let go of its per-frame work:
	-- only the house's own always-on few remain (a long session doesn't get heavier as it goes).
	check("Build 126: at the end of the whole session, no per-frame work left behind", rs + hb <= (renderStepped.atPlay or 0) + 10, renderStepped.atPlay, rs + hb)
end)()
SNAPSHOT.write()
print(string.format("%d passed, %d failed (%d tweens played, %d reads of destroyed instances)", passed, failed, tweens, destroyedReads))
if failed > 0 then
	process.exit(1)
end
