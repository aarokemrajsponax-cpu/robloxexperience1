--!strict
-- This player's side of the game: their buttons, what their screen shows, and how everything moves.
-- It asks the server for a grab, a swing, a shove, a boost or a drop, and never decides whether it
-- worked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local Net = require(Shared:WaitForChild("Net")) :: any
local Palette = require(Shared:WaitForChild("Palette")) :: any
local Push = require(Shared:WaitForChild("Push")) :: any
local Fx, UI, Views = script.Parent:WaitForChild("Fx"), script.Parent:WaitForChild("UI"), script.Parent:WaitForChild("Views")
local Controllers = script.Parent:WaitForChild("Controllers")
local Home = require(Controllers:WaitForChild("Home")) :: any
local Poses = require(Controllers:WaitForChild("Poses")) :: any
local ArenaView = require(Views:WaitForChild("ArenaView")) :: any
local CocoonView = require(Views:WaitForChild("CocoonView")) :: any
local Plates = require(Views:WaitForChild("Plates")) :: any
local WrapView = require(Views:WaitForChild("WrapView")) :: any
local Effects = require(Fx:WaitForChild("Effects")) :: any
local Music = require(Fx:WaitForChild("Music")) :: any
local Sounds = require(Fx:WaitForChild("Sounds")) :: any
local Hud = require(UI:WaitForChild("Hud")) :: any
local Look = require(UI:WaitForChild("Look")) :: any

local C = Config.Contest
local player = Players.LocalPlayer
local me = "p" .. player.UserId
local state = ReplicatedStorage:WaitForChild("Round")
local cocoons = Workspace:WaitForChild("Cocoons")
local press = Net.event("Press") :: RemoteEvent

local DROP_HOLD = 0.5 -- hold the grab button this long to put a cocoon down
local shoveAt, hitAt = -math.huge, -math.huge
local grabDown: number? = nil
local results: { any }? = nil
local pay: number? = nil
local tickAt = -1
local wasPhase = ""

Look.sound = function(name: string)
	Sounds.play(name)
end

local function rootOf(model: Instance?): BasePart?
	local r = model and model:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end
local function mine(name: string): any
	local character = player.Character
	return if character then character:GetAttribute(name) else nil
end
local function playing(): boolean
	return mine("Fighter") == me
end
local function modelOf(id: unknown): Model?
	for _, m in Plates.fighters() do
		if m:GetAttribute("Fighter") == id then
			return m
		end
	end
	return nil
end
local function nameOf(model: Model): string
	local owner = Players:GetPlayerFromCharacter(model)
	return if owner then owner.DisplayName else model.Name
end
local function where(id: unknown): Vector3?
	local r = rootOf(modelOf(id))
	return if r then r.CFrame.Position else nil
end
local function held(): BasePart?
	for _, o in cocoons:GetChildren() do
		if o:IsA("BasePart") and o:GetAttribute("Holder") == me then
			return o
		end
	end
	return nil
end
local function near(): BasePart?
	local r = rootOf(player.Character)
	if not r then
		return nil
	end
	local best: BasePart?, bestFar = nil, C.grabReach
	for _, o in cocoons:GetChildren() do
		if o:IsA("BasePart") and o:GetAttribute("State") ~= "held" then
			local gap = o.CFrame.Position - r.CFrame.Position
			local far = Vector3.new(gap.X, 0, gap.Z).Magnitude
			if far <= bestFar and math.abs(gap.Y) < 6 then
				best, bestFar = o, far
			end
		end
	end
	return best
end

---------------------------------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------------------------------
local function weapon(): any
	return Config.Weapons[mine("Weapon") or "Bat"] or Config.Weapons.Bat
end
local function action()
	if state:GetAttribute("Phase") ~= "Fight" or not playing() or mine("Out") then
		return
	end
	local now = os.clock()
	if held() then
		if now - shoveAt >= C.shoveCooldown then
			shoveAt = now
			Poses.swing(me, "shove")
			press:FireServer("action")
		end
	elseif now - hitAt >= weapon().cooldown then
		hitAt = now
		Poses.swing(me, "hit")
		Sounds.play("swing_" .. tostring(mine("Weapon") or "Bat"))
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
local function boost()
	if playing() and not mine("Out") and not mine("BoostReady") then
		press:FireServer("boost")
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
	if taken or Home.atHome() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonX then
		grab(true)
	elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL2 then
		boost()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.F or key == Enum.KeyCode.ButtonR2 then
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
	if name == "Again" then
		Home.again()
	elseif name == "Home" then
		Home.leave()
	elseif name == "Grab" then
		grab(down)
	elseif down and name == "Boost" then
		boost()
	elseif down then
		action()
	end
end

---------------------------------------------------------------------------------------------------
-- What the server says
---------------------------------------------------------------------------------------------------
local ON: { [string]: (e: any, at: Vector3?, own: boolean) -> () } = {}

function ON.swing(e, at, own)
	if not own then
		Poses.swing(e.who, "hit")
		Sounds.play("swing_" .. tostring(e.weapon), { at = at })
	end
end
function ON.hurt(e, at, own)
	local there = where(e.target)
	if not there then
		return
	end
	local to = e.target == me
	local close = own or to
	-- (The swing takes a moment to land: what it does waits for it.)
	local how = Poses.SWINGS[tostring(e.weapon)]
	task.delay(if how then how.lands else 0, function()
		if e.weapon then
			Effects.hit(e.weapon, there, close)
			Sounds.play("hit_" .. e.weapon, if close then nil else { at = there })
			if close then
				Sounds.play("body")
			end
		end
		if own then
			Effects.shake(if e.weapon == "Pan" or e.weapon == "Slap" then 0.55 else 0.3)
		elseif to then
			Effects.shake(0.6)
			Hud.hurt(0.35 + (tonumber(e.amount) or 0) / 40)
			Sounds.play("hurt")
		end
	end)
end
function ON.safe(e)
	local there = where(e.target)
	if there then
		Effects.ring(there, Palette.Sky, 9, 0.3, CFrame.Angles(math.rad(90), 0, 0))
		Sounds.play("shieldEnd", { at = there })
	end
end
function ON.out(e, _, own)
	-- (Whoever is out has already been moved to the edge: it's shown where the blow was struck.)
	local there = where(e.who)
	if there then
		Effects.word(if e.target == me then "OOF!" else "KO!", there + Vector3.new(0, 4, 0), Palette.Yellow, 46)
		Effects.bits(there, { Palette.Yellow, Palette.White }, 12, 26, 0.6, 0.9)
		Effects.sparkle(there, Palette.Yellow, 14, 18, 0.7)
	end
	Sounds.play("out", if own or e.target == me then nil else { at = there })
	Sounds.play("outSlide", if own or e.target == me then nil else { at = there })
end
function ON.back(e, at, own)
	if at then
		Effects.sparkle(at, Palette.Sky, 16, 14, 0.7)
		Effects.ring(at - Vector3.new(0, 2.6, 0), Palette.Sky, 14, 0.5)
	end
	if own then
		Sounds.play("back")
	end
end
function ON.shove(e, at, own)
	if not own then
		Poses.swing(e.who, "shove")
	end
	if at then
		Effects.ring(at - Vector3.new(0, 1.6, 0), Palette.White, C.shoveReach * 2.2, 0.4)
		Effects.ring(at - Vector3.new(0, 1.2, 0), Palette.Sky, C.shoveReach * 1.6, 0.34)
		Sounds.play("shove", if own then nil else { at = at })
	end
end
function ON.grabbed(e, at, own)
	local rarity = nil
	for _, o in cocoons:GetChildren() do
		if o:GetAttribute("Id") == e.object then
			rarity = o:GetAttribute("Rarity")
		end
	end
	if at then
		Effects.sparkle(at + Vector3.new(0, 4, 0), Look.rarity(rarity), if own then 18 else 8, 14)
		Sounds.play("grab", if own then nil else { at = at })
	end
	if own then
		grabDown = nil
		Effects.word("GOT IT!", (at or Vector3.zero) + Vector3.new(0, 7, 0), Look.rarity(rarity), 34)
	end
end
function ON.settled(_, _, own)
	if own then
		Sounds.play("settle")
	end
end
function ON.loose(e, _, own)
	local there = where(e.from)
	local close = own or e.from == me
	if there then
		Effects.word("LOOSE!", there + Vector3.new(0, 5.5, 0), Palette.White, if close then 34 else 24)
		Effects.bits(there + Vector3.new(0, 4, 0), { Palette.Cream, Palette.White, Palette.Lilac }, 8, 16, 0.35)
	end
	Sounds.play("loose", if close then nil else { at = there })
end
function ON.boost(_, at, own)
	if at then
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Yellow, 12, 0.35)
		Effects.bits(at - Vector3.new(0, 1.5, 0), { Palette.Yellow, Palette.Orange, Palette.White }, 7, 15, 0.4, 0.5)
		Sounds.play("boost", if own then nil else { at = at })
	end
end
function ON.pad(_, at, own)
	if at then
		Effects.ring(at - Vector3.new(0, 2.6, 0), Palette.Orange, 18, 0.45)
		Effects.bits(at - Vector3.new(0, 2, 0), { Palette.Orange, Palette.White }, 8, 22, 0.4)
		Sounds.play("pad", if own then nil else { at = at })
	end
end
function ON.portal(_, at, own)
	if at then
		Effects.sparkle(at, Palette.Sky, 26, 20, 1)
		Effects.ring(at, Palette.Sky, 18, 0.5, CFrame.Angles(math.rad(90), 0, 0))
		Effects.word(if own then "WHOOSH!" else "PORTAL USED", at + Vector3.new(0, 5, 0), Palette.Sky, 30)
	end
	Sounds.play("portal", if own then nil else { at = at })
end
function ON.station(e, at, own)
	local colour = ArenaView.POWER[tostring(e.power)] or Palette.Yellow
	if at then
		Effects.ring(at - Vector3.new(0, 2.4, 0), colour, 20, 0.5)
		Effects.sparkle(at, colour, 22, 18, 0.9)
		if own then
			Effects.word(string.upper(tostring(e.power)) .. "!", at + Vector3.new(0, 5, 0), colour, 38)
		end
	end
	Sounds.play("station", if own then nil else { at = at })
end

Net.event("Fight").OnClientEvent:Connect(function(e: any)
	-- (Nobody at home needs to hear the fight.)
	if not Home.atHome() and type(e) == "table" and ON[e.kind] then
		ON[e.kind](e, where(e.who), e.who == me)
	end
end)
Net.event("Push").OnClientEvent:Connect(function(direction: unknown, distance: unknown)
	local r = rootOf(player.Character)
	if r and typeof(direction) == "Vector3" and type(distance) == "number" then
		Push.apply(r, direction, distance)
	end
end)
Net.event("Fling").OnClientEvent:Connect(function(velocity: unknown, time: unknown)
	local r = rootOf(player.Character)
	if r and typeof(velocity) == "Vector3" and type(time) == "number" then
		Push.fling(r, velocity, time)
	end
end)
Net.event("Results").OnClientEvent:Connect(function(m: any)
	if Home.atHome() then
		return
	end
	local list = {}
	local won = false
	for _, w in m.wins do
		table.insert(list, { rarity = w.rarity, name = w.name, mine = w.who == me })
		won = won or w.who == me
	end
	results = list
	pay = if type(m.pay) == "table" then m.pay[me] else nil
	if won then
		Sounds.play("win")
		Sounds.play("fanfare")
		local at = where(me)
		if at then
			Effects.bits(at + Vector3.new(0, 4, 0), Palette.Confetti, 26, 34, 0.6, 1.4)
			Effects.sparkle(at + Vector3.new(0, 3, 0), Palette.Yellow, 40, 26, 1.4)
		end
	elseif playing() then
		Sounds.play("lose")
	end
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
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
Hud.mount(player:WaitForChild("PlayerGui"), touch, screen())
Home.start(screen(), touch)

local function left(name: string, serverNow: number): number
	local at = mine(name)
	return if type(at) == "number" then math.max(0, at - serverNow) else 0
end

local outSince: number? = nil
local function draw(dt: number)
	local now = os.clock()
	local serverNow = Workspace:GetServerTimeNow()
	local camera = Workspace.CurrentCamera
	local phase = state:GetAttribute("Phase")
	local ends = state:GetAttribute("EndsAt")
	Home.step(now, dt, phase)
	Effects.step(camera, dt)
	local home = Home.atHome()
	Hud.show(not home)
	if home then
		Music.step("base", dt)
		wasPhase, results = "", nil
		return
	end
	CocoonView.step(now)
	ArenaView.step(now, state)
	WrapView.step(now, Plates.fighters())
	if type(phase) ~= "string" or type(ends) ~= "number" then
		return
	end
	local time = math.max(0, ends - serverNow)
	if phase ~= wasPhase then
		if phase == "Fight" and wasPhase == "Look" then
			Sounds.play("go")
		end
		wasPhase = phase
	end
	if phase ~= "Results" then
		results = nil
	end
	local own = held()
	local close = if phase == "Fight" and playing() and not own and not mine("Out") then near() else nil
	-- (Held down long enough: put it down.)
	local since = grabDown
	if since and own and now - since >= DROP_HOLD then
		grabDown = nil
		press:FireServer("drop")
	end
	local slots = {}
	for _, o in cocoons:GetChildren() do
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
	local final = phase == "Fight" and time <= Config.Round.finalTime
	if (final or (phase == "Look" and time <= 3 and playing())) and math.ceil(time) ~= tickAt and time > 0 then
		Sounds.play("tick", { pitch = if final and time <= 3 then 1.25 else 1 })
	end
	tickAt = math.ceil(time)
	Plates.update(me, close, final, nameOf, CocoonView.modelOf)
	Music.step("arena", dt, final)

	local boosting = left("Boost", serverNow) > 0
	if camera then
		-- (The view widens with speed.)
		local want = if boosting then 82 elseif mine("Power") == "Zoom" then 77 else 70
		camera.FieldOfView += (want - camera.FieldOfView) * math.min(1, dt * 7)
	end
	local r = rootOf(player.Character)
	if boosting and r and math.random() < dt * 26 then
		Effects.bits(r.CFrame.Position - Vector3.new(0, 2, 0), { Palette.Yellow, Palette.Orange }, 1, 6, 0.4, 0.35)
	end
	local out = mine("Out") == true
	outSince = if out then outSince or now else nil
	local health = mine("Health")
	health = if type(health) == "number" then health else 100
	local boostLeft = left("BoostReady", serverNow)
	local power = mine("Power")
	Hud.update({
		phase = phase,
		left = time,
		playing = playing(),
		cocoons = slots,
		holding = if own then { rarity = own:GetAttribute("Rarity"), grip = own:GetAttribute("Grip") or 100, settled = own:GetAttribute("Settled") or 0 } else nil,
		near = if close then close:GetAttribute("Rarity") else nil,
		weapon = tostring(mine("Weapon") or "Bat"),
		health = health,
		out = if outSince then math.max(0, Config.Health.out - (now - outSince)) else nil,
		cooldowns = {
			Shove = { left = math.max(0, C.shoveCooldown - (now - shoveAt)), of = C.shoveCooldown },
			Boost = { left = boostLeft, of = Config.Boost.cooldown },
		},
		boosting = boosting,
		power = if type(power) == "string" then { name = power, left = left("PowerEnds", serverNow) } else nil,
		results = results,
		pay = pay,
		again = Home.againText(),
	}, dt)
end

-- (After the camera has moved for this frame.)
RunService:BindToRenderStep("Game", Enum.RenderPriority.Camera.Value + 1, draw)
-- (After every character's own animation, before anything moves.)
RunService.Stepped:Connect(function(_: number, dt: number)
	if Home.atHome() then
		Home.poses(os.clock())
	else
		for _, model in Plates.fighters() do
			Poses.step(model, dt)
		end
	end
	Poses.tidy()
end)
