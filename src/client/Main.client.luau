--!strict
-- This player's side of the fight: their buttons, what their screen shows, and how everyone moves.
-- It asks the server for a grab, a hit, a shove or a drop, and never decides whether it worked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local Net = require(Shared:WaitForChild("Net")) :: any
local Push = require(Shared:WaitForChild("Push")) :: any
local Controllers = script.Parent:WaitForChild("Controllers")
local Hud = require(Controllers:WaitForChild("Hud")) :: any
local Labels = require(Controllers:WaitForChild("Labels")) :: any
local Poses = require(Controllers:WaitForChild("Poses")) :: any
local Sounds = require(Controllers:WaitForChild("Sounds")) :: any

local C = Config.Contest
local player = Players.LocalPlayer
local me = "p" .. player.UserId
local state = ReplicatedStorage:WaitForChild("Round")
local objects = Workspace:WaitForChild("Objects")
local press = Net.event("Press") :: RemoteEvent

local DROP_HOLD = 0.5 -- hold the grab button this long to put an object down
local shoveAt, hitAt = -math.huge, -math.huge
local grabDown: number? = nil
local results: { any }? = nil
local tickAt = -1

local function root(): BasePart?
	local character = player.Character
	local r = character and character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end
local function playing(): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute("Fighter") == me
end
local function held(): BasePart?
	for _, o in objects:GetChildren() do
		if o:IsA("BasePart") and o:GetAttribute("Holder") == me then
			return o
		end
	end
	return nil
end
local function near(): BasePart?
	local r = root()
	if not r then
		return nil
	end
	local best: BasePart?, bestFar = nil, C.grabReach
	for _, o in objects:GetChildren() do
		if o:IsA("BasePart") and o:GetAttribute("State") ~= "held" then
			local far = (o.Position - r.Position).Magnitude
			if far <= bestFar then
				best, bestFar = o, far
			end
		end
	end
	return best
end

---------------------------------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------------------------------
local function action()
	if state:GetAttribute("Phase") ~= "Fight" or not playing() then
		return
	end
	local now = os.clock()
	if held() then
		if now - shoveAt >= C.shoveCooldown then
			shoveAt = now
			Poses.swing(me, "shove")
			press:FireServer("action")
		end
	elseif now - hitAt >= C.hitCooldown then
		hitAt = now
		Poses.swing(me, "hit")
		Sounds.play("swing")
		press:FireServer("action")
	end
end
local function grab(down: boolean)
	if not down then
		grabDown = nil
	elseif held() then
		grabDown = os.clock()
	else
		press:FireServer("grab")
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
	if taken then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		grab(true)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2 then
		action()
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	-- (A finger can slide off the button before it lifts.)
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX or input.UserInputType == Enum.UserInputType.Touch then
		grab(false)
	end
end)
Hud.onButton = function(name: string, down: boolean)
	if name == "Grab" then
		grab(down)
	elseif down then
		action()
	end
end

---------------------------------------------------------------------------------------------------
-- What the server says
---------------------------------------------------------------------------------------------------
Net.event("Fight").OnClientEvent:Connect(function(e: any)
	if type(e) ~= "table" then
		return
	end
	local mine = e.who == me
	if e.kind == "miss" or e.kind == "push" or e.kind == "hurt" or e.kind == "safe" then
		if not mine and type(e.who) == "string" then
			Poses.swing(e.who, "hit")
		end
		if e.kind == "hurt" and (mine or e.target == me) then
			Sounds.play("hurt")
			if e.target == me then
				Hud.hurt()
			end
		end
	elseif e.kind == "shove" then
		if not mine and type(e.who) == "string" then
			Poses.swing(e.who, "shove")
		end
	elseif e.kind == "grabbed" and mine then
		grabDown = nil
		Sounds.play("grab")
	elseif e.kind == "settled" and mine then
		Sounds.play("settle")
	elseif e.kind == "loose" and (e.from == me or mine) then
		Sounds.play("loose")
	end
end)
Net.event("Push").OnClientEvent:Connect(function(direction: unknown, distance: unknown)
	local r = root()
	if r and typeof(direction) == "Vector3" and type(distance) == "number" then
		Push.apply(r, direction, distance)
	end
end)
Net.event("Results").OnClientEvent:Connect(function(m: any)
	local list = {}
	for _, w in m.wins do
		table.insert(list, { rarity = w.rarity, name = w.name, mine = w.who == me })
		if w.who == me then
			Sounds.play("win")
		end
	end
	results = list
end)

---------------------------------------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------------------------------------
local function screen(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.zero
end
while screen().Y < 50 do -- (the size of the screen isn't known in the first moments)
	task.wait()
end
Hud.mount(player:WaitForChild("PlayerGui"), UserInputService.TouchEnabled and not UserInputService.MouseEnabled, screen())

local function draw()
	local phase = state:GetAttribute("Phase")
	local ends = state:GetAttribute("EndsAt")
	if type(phase) ~= "string" or type(ends) ~= "number" then
		return
	end
	local left = math.max(0, ends - Workspace:GetServerTimeNow())
	if phase ~= "Results" then
		results = nil
	end
	local mine = held()
	local close = if phase == "Fight" and playing() and not mine then near() else nil
	-- (Held down long enough: put it down.)
	local since = grabDown
	if since and mine and os.clock() - since >= DROP_HOLD then
		grabDown = nil
		press:FireServer("drop")
	end
	local slots = {}
	for _, o in objects:GetChildren() do
		if o:IsA("BasePart") then
			table.insert(slots, {
				id = o:GetAttribute("Id"),
				rarity = o:GetAttribute("Rarity"),
				state = o:GetAttribute("State"),
				holder = o:GetAttribute("HolderName"),
				mine = o:GetAttribute("Holder") == me,
			})
		end
	end
	table.sort(slots, function(a, b)
		return a.id < b.id
	end)
	local final = phase == "Fight" and left <= Config.Round.finalTime
	if final and math.ceil(left) ~= tickAt then
		tickAt = math.ceil(left)
		Sounds.play("tick")
	end
	Labels.update(me, close, final)
	Hud.update({
		phase = phase,
		left = left,
		playing = playing(),
		objects = slots,
		holding = if mine then { rarity = mine:GetAttribute("Rarity"), grip = mine:GetAttribute("Grip") or 100, settled = mine:GetAttribute("Settled") or 0 } else nil,
		near = if close then close:GetAttribute("Rarity") else nil,
		shoveIn = math.max(0, C.shoveCooldown - (os.clock() - shoveAt)),
		results = results,
	})
end

RunService.RenderStepped:Connect(draw)
-- (After every character's own animation, before anything moves.)
RunService.Stepped:Connect(function(_: number, dt: number)
	for _, p in Players:GetPlayers() do
		if p.Character then
			Poses.step(p.Character, dt)
		end
	end
	local bots = Workspace:FindFirstChild("ComputerPlayers")
	if bots then
		for _, model in bots:GetChildren() do
			if model:IsA("Model") then
				Poses.step(model, dt)
			end
		end
	end
	Poses.tidy()
end)
