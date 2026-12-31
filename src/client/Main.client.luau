--!strict
-- This player's side of the game: their buttons, what their screen shows, and how everything moves.
-- It asks the server for a grab, a swing, a shove, a boost, an ability or a drop, and never decides
-- whether it worked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local First = require(Shared:WaitForChild("First")) :: any
local Net = require(Shared:WaitForChild("Net")) :: any
local Palette = require(Shared:WaitForChild("Palette")) :: any
local Pets = require(Shared:WaitForChild("Pets")) :: any
local Room = require(Shared:WaitForChild("Room")) :: any
local Push = require(Shared:WaitForChild("Push")) :: any
local Short = require(Shared:WaitForChild("Short")) :: any
local Swing = require(Shared:WaitForChild("Swing")) :: any
local Steady = require(Shared:WaitForChild("Steady")) :: any
local Fx, UI, Views = script.Parent:WaitForChild("Fx"), script.Parent:WaitForChild("UI"), script.Parent:WaitForChild("Views")
local Controllers = script.Parent:WaitForChild("Controllers")
local Court = require(Controllers:WaitForChild("Court")) :: any
local Body = require(Controllers:WaitForChild("Body")) :: any
local Home = require(Controllers:WaitForChild("Home")) :: any
local Orin = require(Controllers:WaitForChild("Orin")) :: any
local Poses = require(Controllers:WaitForChild("Poses")) :: any
local Practice = require(Controllers:WaitForChild("Practice")) :: any
local Coach = require(Controllers:WaitForChild("Coach")) :: any
local Surprised = require(Controllers:WaitForChild("Surprised")) :: any
local Caller = require(Controllers:WaitForChild("Caller")) :: any
local ShowAway = require(Controllers:WaitForChild("ShowAway")) :: any
local Tension = require(Controllers:WaitForChild("Tension")) :: any
local Unleashed = require(Controllers:WaitForChild("Unleashed")) :: any
local Winner = require(Controllers:WaitForChild("Winner")) :: any
local Near = require(Views:WaitForChild("Near")) :: any
local AbilityView = require(Views:WaitForChild("AbilityView")) :: any
local ArenaView = require(Views:WaitForChild("ArenaView")) :: any
local ClosingView = require(Views:WaitForChild("ClosingView")) :: any
local GiantView = require(Views:WaitForChild("GiantView")) :: any
local CocoonView = require(Views:WaitForChild("CocoonView")) :: any
local StyleView = require(Views:WaitForChild("StyleView")) :: any
local Plates = require(Views:WaitForChild("Plates")) :: any
local PokeView = require(Views:WaitForChild("PokeView")) :: any
local WrapView = require(Views:WaitForChild("WrapView")) :: any
local Ragdoll = require(Views:WaitForChild("Ragdoll")) :: any
local Effects = require(Fx:WaitForChild("Effects")) :: any
local Music = require(Fx:WaitForChild("Music")) :: any
local Sounds = require(Fx:WaitForChild("Sounds")) :: any
local Around = require(UI:WaitForChild("Around")) :: any
local Blink = require(UI:WaitForChild("Blink")) :: any
local Doors = require(UI:WaitForChild("Doors")) :: any
local Herald = require(UI:WaitForChild("Herald")) :: any
local Hud = require(UI:WaitForChild("Hud")) :: any
local Surround = require(UI:WaitForChild("Surround")) :: any
local Banter = require(Views:WaitForChild("Banter")) :: any
local Look = require(UI:WaitForChild("Look")) :: any
local Spare = require(script.Parent:WaitForChild("Spare")) :: any

local C = Config.Contest
local player = Players.LocalPlayer
local me = "p" .. player.UserId
local state = ReplicatedStorage:WaitForChild("Round")
local press = Net.event("Press") :: RemoteEvent

local DROP_HOLD = 0.5 -- hold the grab button this long to put a cocoon down
local EARLY = 0.3 -- a swing pressed this much too soon is made as soon as it can be
local KEEN = 0.7 -- and a grab goes on being wanted for this long: press on the way there
local shoveAt, hitAt = -math.huge, -math.huge
local wantHit, wantGrab, askedAt = -math.huge, -math.huge, -math.huge -- pressed, and not done yet
local besideFor, inFor = 0, 0 -- how long there's been one within reach, and how long they've been in this fight
local knows = false -- they've picked one up or put one down in it, by their own hand
local grabbing = false -- the grab button is down
local grabFinger: InputObject? = nil -- the finger that's on it
local settling = -math.huge -- just picked one up: a click meant for the swing before isn't a shove
local reaching: number? = nil -- picking one up, until about then
local slippery: { [number]: number } = {} -- cocoons just lost, by id: when this player can have them again
local felt: { [string]: number } = {} -- who this screen has already shown being hit, and when
local shown: { [string]: number } = {} -- buttons whose sound and pose have already gone off
local beatAt = -math.huge
local grabDown: number? = nil
local results: { any }? = nil
local due: { at: number, show: () -> () }? = nil -- the results, once "TIME!" has been read
local TIME_UP, READ = 0.75, 1.3 -- after the last second: a breath; and as long as anybody needs to read who kept the finest
local landing: { [string]: number } = {} -- by fighter: when the blow on its way to them lands
local wasAt: Vector3? = nil
local pay: number? = nil
local best: { any }? = nil
local did: any = nil
local steal: any = nil -- the late steal that decided a cocoon, for the results
local told: any = nil -- and who did best out of the round's surprise
local streak, streakAt = 0, -math.huge -- knock-outs this round, and when the last was
local fov = 70
local tickAt = -1
local rareAt: number? = nil -- when to say there's something special in this round
local wasPhase = ""
local hushed = false -- the lights are down for whoever's holding one at the end
local domain = false -- in hers, the frame before?

-- (Somebody who goes in the middle of a round goes in a puff, not between one frame and the next.)
Plates.gone = function(at: Vector3)
	if wasPhase == "Fight" then
		Effects.dust(at - Vector3.new(0, 2.6, 0), 9)
		Effects.sparkle(at, Palette.White, 14, 12, 0.5)
	end
end

Look.sound = function(name: string)
	Sounds.play(name)
end
Look.sounds = function(): number
	return Sounds.count
end
Sounds.prepare()
Art.prepare()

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
-- Whether hitting and abilities do anything just now: a round in the arena, or Vespera's battle.
local function fighting(): boolean
	if Court.inDomain() then
		return Court.fighting()
	end
	return state:GetAttribute("Phase") == "Fight"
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
-- The cocoons there are. (They come with the rest of the world, which is a lot to send and can be a while
-- after the player. Nothing here waits for it: the loading doors are up long before.)
local place: Instance? = nil
local function cocoons(): { any }
	if not place or not place.Parent then
		place = Workspace:FindFirstChild("Cocoons")
	end
	return if place then place:GetChildren() else {}
end
-- The cocoon drawn over somebody's head.
local function carriedBy(model: Model): Model?
	local id = model:GetAttribute("Holding")
	if id == nil then
		return nil
	end
	for _, o in cocoons() do
		if o:GetAttribute("Id") == id then
			return CocoonView.modelOf(o)
		end
	end
	return nil
end
local function held(): BasePart?
	for _, o in cocoons() do
		if o:IsA("BasePart") and o:GetAttribute("Holder") == me then
			return o
		end
	end
	return nil
end
-- How far a cocoon is, measured as the server does. (Its carrier stands this much higher than that.)
local LOW = Vector3.new(0, 1.7, 0)
local function farFrom(r: BasePart, o: BasePart): number
	return (o.CFrame.Position - LOW - r.CFrame.Position).Magnitude
end
local FEET, FLOOR = Vector3.new(0, 3, 0), Vector3.new(0, 1.5, 0) -- from the middle of a fighter, and of a cocoon, down to the ground
-- The nearest one that could be picked up from here. (`also`: one that was only just lost.)
local function near(also: boolean?): BasePart?
	local r = rootOf(player.Character)
	if not r then
		return nil
	end
	local now = os.clock()
	local best: BasePart?, bestFar = nil, C.grabReach - 0.3
	for _, o in cocoons() do
		-- (What a giant has just shaken loose is its owner's to pick up first: Config.Unleash.first.)
		local owed = o:GetAttribute("Owed")
		if o:IsA("BasePart") and o:GetAttribute("State") ~= "held" and (owed == nil or owed == me) and (also or (slippery[o:GetAttribute("Id")] or -math.huge) <= now) then
			local far = farFrom(r, o)
			-- (Nothing's taken through a wall: Match says the same.)
			local at = o.CFrame.Position
			if far <= bestFar and (Room.sees(r.CFrame.Position - FEET, at - FLOOR) or Room.walled(at - FLOOR)) then
				best, bestFar = o, far
			end
		end
	end
	return best
end
-- Is there anybody else this close?
local function foe(reach: number): boolean
	local r = rootOf(player.Character)
	for _, model in if r then Plates.fighters() else {} do
		local other = rootOf(model)
		if other and r and model ~= player.Character and (other.CFrame.Position - r.CFrame.Position).Magnitude <= reach then
			return true
		end
	end
	return false
end
-- Who else is staying for another round, in a few words.
local function staying(): string?
	local n, one = 0, nil :: string?
	for _, p in Players:GetPlayers() do
		if p ~= player and p:GetAttribute("Staying") then
			n += 1
			one = p.DisplayName
		end
	end
	return if n == 0 or not one then nil elseif n == 1 then one .. " is staying!" else n .. " others are staying!"
end

-- Caught by somebody's power: "Freeze" (they can do nothing) or "Glitch" (no boost and no abilities).
local function caught(): string?
	for _, name in { "Freeze", "Glitch" } do
		local to = mine(name)
		if type(to) == "number" and to > Workspace:GetServerTimeNow() then
			return name
		end
	end
	return nil
end
-- A button that does nothing just now, and why.
local function refuse(word: string)
	Body.press(false)
	local r = rootOf(player.Character)
	Sounds.play("nope")
	if r then
		Effects.word(word, r.CFrame.Position + Vector3.new(0, 4.5, 0), Palette.White, 24)
	end
end

-- What this screen does about each thing the server says has happened (below).
local ON: { [string]: (e: any, at: Vector3?, own: boolean) -> () } = {}
local CASTS: { [string]: string } = { Dash = "dash", Repel = "repel", Magnet = "magnet", Wind = "heal", Shield = "shield", Decoy = "decoy", Grip = "grip", Helper = "helper", Guard = "guard", Freeze = "freeze", Glitch = "glitch", Hop = "hop", Hook = "hook", Trap = "trap", Swap = "swap", Comet = "comet" }

---------------------------------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------------------------------
local function weapon(): any
	return Config.Weapons[mine("Weapon") or "Bat"] or Config.Weapons.Bat
end
local HEAVY = { Pan = true, Slap = true, Storm = true, Anchor = true }
local function flat(v: Vector3): Vector3?
	local l = Vector3.new(v.X, 0, v.Z)
	return if l.Magnitude > 0.05 then l.Unit else nil
end
-- One blow after another, without being hit: the sound climbs, and it's counted.
local combo, comboAt = 0, -math.huge
-- Sent into something solid: they meet it as hard as they were going. `far`: how far the blow sends them.
local function slam(id: string, there: Vector3, way: Vector3, far: number, close: boolean)
	local feet = there - Vector3.new(0, 2.9, 0)
	for d = 1.5, far + 1.5, 0.5 do
		local x, z = feet.X + way.X * d, feet.Z + way.Z * d
		local y, shut = Room.ground(x, z)
		if shut or y > feet.Y + 2.5 then
			task.delay(0.05 + d / 55, function()
				local at = Vector3.new(x, there.Y, z)
				Effects.burst(at, Palette.White, 10, 6)
				Effects.ring(at - way * 0.4, Palette.White, 9, 0.28, CFrame.lookAt(Vector3.zero, way) * CFrame.Angles(math.rad(90), 0, 0))
				Effects.dust(at - Vector3.new(way.X, 2.7, way.Z), 8)
				Effects.bits(at - way, { Palette.Cloud, Palette.White, Palette.Cream }, if close then 7 else 3, 17, 0.45, 0.9)
				Sounds.play("landBoom", { at = at, volume = if close then 0.75 else 0.4, pitch = 1.15 })
				Poses.knock(id, -way, 0.75)
				if close then
					Effects.shake(0.45)
				end
			end)
			return
		end
	end
end
-- How far a blow sends them. (The server's own sum: Match.press.)
local function sent(kind: string, id: string): number
	local about, model = Config.Weapons[kind], modelOf(id)
	local knock = if about then about.knock else 0
	return if model and model:GetAttribute("Holding") ~= nil then math.min(knock / 2, C.heldKnock) else knock
end
-- Their heels, across the floor.
local function skid(id: string, far: number)
	if far < 5 then
		return
	end
	for k = 1, 3 do
		task.delay(k * 0.075, function()
			local at = where(id)
			if at then
				Effects.dust(at - Vector3.new(0, 2.7, 0), 3 + far * 0.2)
			end
		end)
	end
end
-- A blow of this player's, meeting somebody: everything about it but the number.
local function feel(kind: string, id: string, there: Vector3)
	felt[id] = os.clock()
	local heavy = HEAVY[kind] == true
	local here = where(me)
	local way = if here then flat(there - here) else nil
	combo = if os.clock() - comboAt < 2.4 then combo + 1 else 1
	comboAt = os.clock()
	if combo >= 3 then
		Effects.word(combo .. " HITS!", there + Vector3.new(0, 5.2, 0), Palette.Yellow, 26 + math.min(combo, 12) * 2)
	end
	Effects.hit(kind, there, true)
	Sounds.play("hit_" .. kind, { pitch = 1 + math.min(combo - 1, 8) * 0.035 })
	Sounds.play("body", { pitch = if heavy then 0.85 else 1 })
	Effects.shake(if heavy then 0.55 else 0.3)
	Effects.punch(if heavy then 0.9 else 0.55)
	Poses.stop(me, if heavy then 0.1 else 0.05)
	if way then
		Effects.kick(way, if heavy then 0.42 else 0.22)
		Poses.knock(id, way, if heavy then 1 else 0.7, if heavy then 0.1 else 0.05)
		slam(id, there, way, sent(kind, id), true)
		skid(id, sent(kind, id))
	end
	local model = modelOf(id)
	if model then
		Effects.flash(model, Palette.White)
	end
end
-- Who a swing begun now is sure to meet: the server asks the same of the same places, so this screen
-- can show it as it lands, however slow the connection. (Anyone doubtful waits for the answer.)
local function meets(kind: string): { string }
	local r = rootOf(player.Character)
	local look = if r then flat(r.CFrame.LookVector) else nil
	if not r or not look or Court.inDomain() then
		return {}
	end
	local clock = Workspace:GetServerTimeNow()
	local list: { { id: string, score: number } } = {}
	for _, model in Plates.fighters() do
		local id, other = model:GetAttribute("Fighter"), rootOf(model)
		local bubble, shield = model:GetAttribute("Bubble"), model:GetAttribute("Shield")
		local safe = (type(bubble) == "number" and bubble > clock) or (type(shield) == "number" and shield > clock)
		if other and type(id) == "string" and id ~= me and not safe and model:GetAttribute("Out") ~= true and Swing.meets(kind, r.CFrame.Position, look, other.CFrame.Position, -1) then
			table.insert(list, { id = id, score = (other.CFrame.Position - r.CFrame.Position).Magnitude + (if model:GetAttribute("Holding") ~= nil then 0 else 100) })
		end
	end
	table.sort(list, function(a, b)
		return a.score < b.score
	end)
	local out = {}
	for k = 1, math.min(#list, Config.Weapons[kind].targets) do
		out[k] = list[k].id
	end
	return out
end
local function action()
	if not fighting() or not playing() or mine("Out") then
		return
	end
	local now = os.clock()
	if caught() == "Freeze" then
		return
	end
	if held() then
		if now - shoveAt >= C.shoveCooldown and now >= settling then
			shoveAt = now
			Poses.swing(me, "shove")
			press:FireServer("action")
		end
	elseif reaching then
		-- (Both hands are busy: a swing now would only drop it. If it comes to nothing, then.)
		wantHit = now
	elseif now - hitAt >= weapon().cooldown then
		hitAt, wantHit = now, -math.huge
		local kind = tostring(mine("Weapon") or "Bat")
		Poses.swing(me, "hit")
		Sounds.play("swing_" .. kind)
		press:FireServer("action")
		for _, id in meets(kind) do
			task.delay(weapon().lands, function()
				local there = where(id)
				if there and (felt[id] or -math.huge) < now then
					feel(kind, id, there)
				end
			end)
		end
	elseif weapon().cooldown - (now - hitAt) <= EARLY then
		wantHit = now
	end
end
-- How long until the swing they've just begun lands.
local function toLand(): number
	return math.max(0, weapon().lands - (os.clock() - hitAt))
end
Court.landing, Surprised.landing, Surprised.modelOf = toLand, toLand, modelOf
-- Asks for the cocoon beside them, if there is one. True once it has.
local function reach(now: number): boolean
	if reaching or now - askedAt < 0.3 or not near() then
		return false
	end
	askedAt = now
	Poses.swing(me, "Reach")
	press:FireServer("grab")
	return true
end
local function grab(down: boolean)
	grabbing = down
	if not down then
		grabDown = nil
		return
	end
	local now = os.clock()
	if held() then
		grabDown = now
		return
	elseif not fighting() or not playing() or mine("Out") or Court.inDomain() then
		return
	end
	wantGrab = now
	if reach(now) or reaching then
		knows = true
		return
	end
	-- (Nothing to pick up: say why.)
	local r = rootOf(player.Character)
	if near(true) then
		refuse("STILL SLIPPERY!")
		return
	end
	local free, taken = math.huge, math.huge
	for _, o in cocoons() do
		if r and o:IsA("BasePart") then
			if o:GetAttribute("State") == "held" then
				taken = math.min(taken, (o.CFrame.Position - Vector3.new(0, 7, 0) - r.CFrame.Position).Magnitude)
			else
				free = math.min(free, farFrom(r, o))
			end
		end
	end
	if taken < C.grabReach + 3 and free > taken then
		refuse("HIT THEM TO SHAKE IT LOOSE!")
		wantGrab = -math.huge
	elseif free > C.grabReach + 12 then
		refuse("GET CLOSER!")
	end
end
local function boost()
	if playing() and not mine("Out") and not mine("BoostReady") then
		local by = caught()
		if by then
			refuse(if by == "Freeze" then "FROZEN" else "GLITCHED")
			return
		end
		-- (Felt at once; the legs follow when the server says so.)
		local r = rootOf(player.Character)
		if r and os.clock() - (shown.boost or -math.huge) > 1 then
			shown.boost = os.clock()
			ON.boost(nil, r.CFrame.Position, true)
		end
		press:FireServer("boost")
	end
end

-- Whether there's a rival in front, near enough. (The server looks for itself.)
local function facing(reach: number, cone: number): boolean
	local r = rootOf(player.Character)
	if not r then
		return false
	end
	local look = flat(r.CFrame.LookVector) or Vector3.new(0, 0, -1)
	for _, m in Plates.fighters() do
		local there = if m ~= player.Character and m:GetAttribute("Out") ~= true then rootOf(m) else nil
		if there then
			local gap = there.CFrame.Position - r.CFrame.Position
			local far = Vector3.new(gap.X, 0, gap.Z)
			if far.Magnitude <= reach + 2 and (far.Magnitude < 0.1 or far.Unit:Dot(look) >= cone - 0.06) then
				return true
			end
		end
	end
	return false
end

local function ability(slot: number)
	if not fighting() or not playing() or mine("Out") then
		return
	end
	local name = mine("Slot" .. slot)
	if type(name) ~= "string" or mine("Slot" .. slot .. "Ready") then
		return
	end
	local by = caught()
	if by then
		refuse(if by == "Freeze" then "FROZEN" else "GLITCHED")
		return
	end
	-- (The one that needs something to work on says so, rather than nothing happening.)
	if name == "Magnet" then
		local r = rootOf(player.Character)
		local any = r ~= nil and Court.inDomain() and Court.nectar(r.CFrame.Position, Config.Abilities.Magnet.reach)
		for _, o in cocoons() do
			if r and o:IsA("BasePart") and o:GetAttribute("State") ~= "held" and not Court.inDomain() then
				local gap = o.CFrame.Position - r.CFrame.Position
				any = any or Vector3.new(gap.X, 0, gap.Z).Magnitude <= Config.Abilities.Magnet.reach
			end
		end
		if held() or not any then
			refuse(if held() then "HANDS FULL" else "NOTHING NEAR")
			return
		end
	end
	local cone = Config.Abilities[name].cone
	if (name == "Hook" or name == "Swap") and cone and not Court.inDomain() and not facing(Config.Abilities[name].reach or 0, cone) then
		refuse("FACE A RIVAL!")
		return
	end
	if os.clock() - (shown[name] or -math.huge) > 1 then
		shown[name] = os.clock()
		Poses.swing(me, name)
		Sounds.play(CASTS[name])
	end
	press:FireServer("ability" .. slot)
end

-- Their own pet, as tall as a house. (Never refused without a word: not full yet, or two are out and theirs is next.)
Unleashed.modelOf, Unleashed.nameOf = modelOf, nameOf
Unleashed.own = function(): Model?
	return player.Character
end
local function unleash()
	if not fighting() or not playing() or mine("Out") or Court.inDomain() then
		return
	end
	local v = Unleashed.view(player.Character, Workspace:GetServerTimeNow())
	local why = Unleashed.why(v)
	if why then
		refuse(why)
	elseif v and v.left <= 0 then
		press:FireServer("unleash")
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
	if taken then
		return
	end
	local key = input.KeyCode
	if Home.atHome() then
		-- (A new player's practice fight, in their own base, has the same two buttons as a real one.)
		if Home.fighting() then
			if key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonX then
				Practice.press("Grab")
			elseif input.UserInputType == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.F or key == Enum.KeyCode.ButtonR2 then
				Practice.press("Hit")
			end
		end
		return
	end
	if key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonX then
		-- (The same key all the way round: start one, pick one up, and go again.)
		if results and playing() then
			Home.again()
		elseif not Hud.start() then
			grab(true)
		end
	elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL2 then
		boost()
	elseif key == Enum.KeyCode.R or key == Enum.KeyCode.DPadUp then
		unleash()
	elseif key == Enum.KeyCode.One or key == Enum.KeyCode.ButtonL1 then
		ability(1)
	elseif key == Enum.KeyCode.Two or key == Enum.KeyCode.ButtonR1 then
		ability(2)
	elseif key == Enum.KeyCode.Three or key == Enum.KeyCode.ButtonY then
		ability(3)
	elseif key == Enum.KeyCode.Four or key == Enum.KeyCode.ButtonB then
		ability(4)
	elseif key == Enum.KeyCode.T then
		Hud.extra()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.F or key == Enum.KeyCode.ButtonR2 then
		action()
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	-- (A finger can slide off the button before it lifts. Any other finger lifting is nothing to do with it.)
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX or (grabFinger ~= nil and input == grabFinger) then
		grabFinger = nil
		grab(false)
	end
end)
Hud.onButton = function(name: string, down: boolean, finger: InputObject?)
	if Home.atHome() then
		if down and Home.fighting() then
			Practice.press(name)
		end
	elseif name == "Again" then
		Home.again()
	elseif name == "Home" then
		if Court.inDomain() then
			Court.ask("vespera", "leave")
		else
			Home.leave()
		end
	elseif name == "Extra" then
		Home.extra()
	elseif name == "Start" then
		press:FireServer("start")
	elseif name == "Grab" then
		grabFinger = if down then finger else nil
		grab(down)
	elseif down and name == "Boost" then
		boost()
	elseif down and name == "Unleash" then
		unleash()
	elseif string.sub(name, 1, 7) == "Ability" then
		if down then
			ability(tonumber(string.sub(name, 8)) or 1)
		end
	elseif down then
		action()
	end
end

---------------------------------------------------------------------------------------------------
-- What the server says
---------------------------------------------------------------------------------------------------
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
	local id = tostring(e.target)
	local by = if e.who then where(e.who) else nil
	local way = if by then flat(there - by) else nil
	-- (The swing takes a moment to land: what it does waits for it. This player's own began when they
	-- pressed, not when the server's answer came: it's that much further on.)
	local kind = tostring(e.weapon)
	local about = Config.Weapons[kind]
	local wait = if own then toLand() elseif about then about.lands else 0
	local swung = hitAt
	landing[id] = os.clock() + wait
	task.delay(wait, function()
		local much = tonumber(e.amount) or 0
		local model = modelOf(id)
		if about and own then
			-- (Most have been felt already, as they landed.)
			if (felt[id] or -math.huge) < swung then
				feel(kind, id, there)
			end
			if e.power == "firm" and os.clock() - (shown.firm or -math.huge) > 1.2 then
				-- (They've only just picked it up: nothing loosens it yet.)
				shown.firm = os.clock()
				Effects.word("FIRM GRIP!", there + Vector3.new(0, 6.4, 0), Palette.White, 24)
			end
		elseif about then
			local heavy = HEAVY[kind] == true
			Effects.hit(kind, there, close)
			Sounds.play("hit_" .. kind, if close then nil else { at = there })
			Poses.stop(tostring(e.who), if heavy then 0.1 else 0.05)
			if to then
				Sounds.play("body")
			end
		end
		if way and not (about and own) then
			Poses.knock(id, way, math.clamp(much / 16, 0.45, 1), if HEAVY[kind] then 0.1 elseif about then 0.05 else 0)
			if about and e.court ~= true then
				slam(id, there, way, sent(kind, id), close)
				if close then
					skid(id, sent(kind, id))
				end
			end
		end
		if type(e.object) == "number" and e.power ~= "firm" then
			CocoonView.jolt(e.object)
		end
		if model and close then
			if not (about and own) then
				Effects.flash(model, if to then Palette.Red else Palette.White)
			end
			if much >= 1 then
				Effects.number(much, there + Vector3.new(0, 2.2, 0), if to then Palette.Red else Palette.White, if much >= 15 then 34 else 26)
			end
		end
		if to then
			combo = 0
			-- (Which side it came from: on the screen, on the ground, and in the camera.)
			local camera, r = Workspace.CurrentCamera, rootOf(player.Character)
			Effects.shake(0.45)
			Hud.hurt(0.35 + much / 40, if camera and way then -camera.CFrame.RightVector:Dot(way) else 0)
			Sounds.play("hurt")
			if way then
				Effects.kick(way, 0.4)
			end
			if r and by then
				Effects.from(r, by)
			end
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
local STREAKS = { "KO!", "DOUBLE KO!", "TRIPLE KO!", "UNSTOPPABLE!" }
-- (A computer player that's asleep says so, every so often. By name: Roblox forgets an object that's only a
-- key in a weak table, whether or not it's still there.)
local snored: { [string]: number } = {}
local function snore(model: Model, now: number)
	local r = rootOf(model)
	if r and now - (snored[model.Name] or -math.huge) > 1.3 then
		snored[model.Name] = now
		Effects.word("z", r.CFrame.Position + Vector3.new(0.9, 2.2, 0), Palette.Lilac, 26)
	end
end
-- Three knock-outs without going down, and they're on fire, on everybody's screen: the one to beat. It goes
-- out when somebody does.
local HOT = Config.Contest.fire
local hot: { [string]: number } = {}
local flames: { [string]: Fire } = {}
local function cool(id: string)
	hot[id] = nil
	if flames[id] then
		flames[id]:Destroy()
		flames[id] = nil
	end
end
local COUNT: { [number]: string } = { [10] = "ten", [3] = "three", [2] = "two", [1] = "one" }
local function chill()
	if next(hot) then
		for id in table.clone(hot) do
			cool(id)
		end
	end
end
local function heat(who: string, whom: string, there: Vector3?)
	if (hot[whom] or 0) >= HOT and there and (who == me or whom == me) then
		Effects.word("SHUT DOWN!", there + Vector3.new(0, 7, 0), Palette.Sky, if who == me then 50 else 34)
		Sounds.play("shieldEnd", if who == me then nil else { at = there })
	end
	cool(whom)
	hot[who] = (hot[who] or 0) + 1
	local model, at = modelOf(who), where(who)
	local r = rootOf(model)
	local lit = flames[who]
	if hot[who] >= HOT and r and at and not (lit and lit:IsDescendantOf(r)) then
		local fire = Instance.new("Fire")
		fire.Name = "Hot"
		fire.Color, fire.SecondaryColor = Palette.Orange, Palette.Red
		fire.Size, fire.Heat = 6, 9
		fire.Parent = r
		flames[who] = fire
		Effects.column(at - Vector3.new(0, 3, 0), Palette.Orange, 0.8)
		Effects.ring(at - Vector3.new(0, 2.6, 0), Palette.Orange, 18, 0.45)
		Sounds.play("boost", if who == me then nil else { at = at })
		if who == me then
			Effects.word("ON FIRE!", at + Vector3.new(0, 6.6, 0), Palette.Orange, 60)
			Effects.punch(1)
			Effects.shake(0.5)
		end
	end
end
local function fall(e: any, there: Vector3?, own: boolean, fell: Model?, struck: Model?)
	local close = own or e.target == me
	if e.court ~= true then
		if e.who and e.who ~= e.target then
			heat(tostring(e.who), tostring(e.target), there)
		else
			cool(tostring(e.target))
		end
	end
	if fell and struck and fell ~= struck and not e.court then
		Hud.news(if own then "You" else nameOf(struck), if e.target == me then "You" else nameOf(fell), close)
	end
	if there then
		local word = if e.target == me then "OOF!" elseif e.court then "DOWN!" else "KO!"
		if own then
			-- (One after another is worth shouting about.)
			local now = os.clock()
			streak = if now - streakAt < 12 then streak + 1 else 1
			streakAt = now
			word = STREAKS[math.min(streak, #STREAKS)]
			if streak > 1 then
				Sounds.play("settle", { pitch = 0.9 + 0.12 * math.min(streak, 5) })
			end
			Effects.punch(0.8)
			Effects.hush()
			Effects.ring(there, Palette.Yellow, 22, 0.4)
		end
		Effects.word(word, there + Vector3.new(0, 4, 0), Palette.Yellow, if own and streak > 1 then 58 else 46)
		Effects.bits(there, { Palette.Yellow, Palette.White }, 12, 26, 0.6, 0.9)
		Effects.sparkle(there, Palette.Yellow, 14, 18, 0.7)
		-- (And down they come.)
		task.delay(Poses.FALL, Effects.dust, there - Vector3.new(0, 2.7, 0), 13)
	end
	if e.target == me then
		Surround.burst(Surround.BAD, 0.8, 0.8)
	elseif own and fell then
		Banter.say(fell.Name, rootOf(fell), "out", os.clock())
	end
	Sounds.play("out", if close then nil else { at = there })
	task.delay(0.22, Sounds.play, "outSlide", if close then nil else { at = there })
end
function ON.out(e, _, own)
	-- (`who` struck, `target` fell; nobody struck when it was the arena itself.)
	local there = where(e.target) or where(e.who)
	-- (The blow first, then what came of it.)
	local wait = (landing[tostring(e.target)] or 0) - os.clock()
	-- (Every joint of them, loose. In Vespera's Domain they lie where they fell.)
	if e.court ~= true then
		task.delay(math.max(0, wait), function()
			local fell, by, at = modelOf(e.target), if e.who ~= e.target then where(e.who) else nil, where(e.target)
			local r = rootOf(player.Character)
			if fell and at and fell:GetAttribute("Lives") == nil and (own or e.target == me or (r and (r.CFrame.Position - at).Magnitude < 90)) then
				local way = (if by then flat(at - by) else nil) or Vector3.new(0, 0, 1)
				local striker = if by then modelOf(e.who) else nil
				Ragdoll.drop(fell, way, if striker and HEAVY[tostring(striker:GetAttribute("Weapon"))] then 1 else 0.55)
			end
		end)
	end
	if wait > -0.05 then
		task.delay(math.max(0, wait) + 0.1, fall, e, there, own, modelOf(e.target), modelOf(e.who))
	else
		fall(e, there, own, modelOf(e.target), modelOf(e.who))
	end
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
		-- (Theirs, and it's got you: said, so nobody wonders what sent them flying.)
		local r = if own then nil else rootOf(player.Character)
		local gap = if r then r.CFrame.Position - at else Vector3.zero
		if r and not mine("Out") and gap.Magnitude <= C.shoveReach + 1 then
			local way = flat(gap)
			Effects.word("SHOVE!", at + Vector3.new(0, 4.4, 0), Palette.Sky, 40)
			Effects.shake(0.4)
			if way then
				Effects.kick(way, 0.4)
				Poses.knock(me, way, 0.8)
			end
		end
	end
end
-- Somebody has begun to pick one up; or was, and isn't.
function ON.reaching(e, _, own)
	local seconds = tonumber(e.amount) or 0.6
	CocoonView.reach(tonumber(e.object) or 0, tostring(e.who), own, seconds)
	if own then
		reaching = os.clock() + seconds
		Sounds.play("press", { volume = 0.8 })
	else
		Poses.swing(e.who, "Reach")
	end
end
local FUMBLES: { [string]: string } = { hit = "BUMPED!", far = "TOO FAR!", beaten = "TOO SLOW!" }
function ON.fumbled(e, at, own)
	CocoonView.fumble(tonumber(e.object) or 0, tostring(e.who))
	if own then
		reaching = nil
		if at then
			Effects.word(FUMBLES[tostring(e.power)] or "MISSED!", at + Vector3.new(0, 5, 0), Palette.White, 28)
		end
		if e.power ~= "hit" then
			Sounds.play("nope", { volume = 0.7 })
		end
	end
end
-- A computer player has something to say about it, over its own head.
local function says(id: unknown, when: string): boolean
	local model = modelOf(id)
	return model ~= nil and Banter.say(model.Name, rootOf(model), when, os.clock())
end
function ON.grabbed(e, at, own)
	local rarity = nil
	for _, o in cocoons() do
		if o:GetAttribute("Id") == e.object then
			rarity = o:GetAttribute("Rarity")
		end
	end
	if at then
		Effects.sparkle(at + Vector3.new(0, 4, 0), Look.rarity(rarity), if own then 18 else 8, 14)
		Sounds.play("grab", if own then nil else { at = at })
	end
	local up = (at or Vector3.zero) + Vector3.new(0, 7, 0)
	if own then
		-- (Somebody else's, until now: that's the best thing you can do here.)
		local stolen = e.from ~= nil
		local even = stolen and Tension.even(os.clock(), e.from)
		grabDown, reaching, wantGrab, wantHit = nil, nil, -math.huge, -math.huge
		settling = os.clock() + 0.25
		Effects.word(if even then "REVENGE!" elseif stolen then "STOLEN!" else "GOT IT!", up, if stolen then Palette.Yellow else Look.rarity(rarity), if stolen then 46 else 36)
		Effects.punch(if stolen then 0.8 else 0.5)
		if stolen then
			Surround.burst(Surround.GOOD, if even then 1 else 0.7, if even then 1.1 else 0.7)
		end
		if stolen and at then
			Effects.ring(at - Vector3.new(0, 2.4, 0), Look.rarity(rarity), 16, 0.5)
			Sounds.play("steal")
		end
		if stolen then
			Caller.call("stole")
			says(e.from, "lost")
		end
	elseif e.from == me and at then
		Effects.word("TOOK YOURS!", up, Palette.Red, 34)
		Surround.burst(Surround.BAD, 1, 1)
		Effects.shake(0.9)
		Sounds.play("nope")
		Caller.call("robbed")
		local model = modelOf(e.who)
		if model then
			Tension.robbed(os.clock(), tostring(e.who), nameOf(model), tonumber(e.object) or 0)
			Banter.say(model.Name, rootOf(model), "got", os.clock())
		end
	end
end
-- Somebody's been sent after what this player's holding: a fright, from every side at once. (Or after them, for
-- standing about.)
function ON.hunt(e, at)
	local idle = e.power == "idle"
	if e.target ~= me or (held() == nil and not idle) then
		return
	end
	local model = modelOf(e.who)
	local name = if model then nameOf(model) else "Somebody"
	if idle then
		Tension.idle(os.clock(), name, held() ~= nil)
	else
		Tension.hunt(os.clock(), name)
	end
	says(e.who, if idle and held() == nil then "idle" else "hunt")
	Surround.burst(Surround.BAD, 0.75, 0.9)
	Sounds.play("notice", { pitch = 0.8 })
	Sounds.play("beat", { pitch = 1.1 })
	if at then
		Effects.word("!", at + Vector3.new(0, 6, 0), Palette.Red, 70)
	end
end
-- One of them has tripped, not far from somebody who's had nothing all this time (Server/Rival).
function ON.fumble(e, at)
	says(e.who, "fumble")
	if at then
		Effects.bits(at - Vector3.new(0, 1.6, 0), { Palette.Cream, Palette.White }, 8, 14, 0.5, 0.7)
		Effects.word("WHOOPS!", at + Vector3.new(0, 7, 0), Palette.Yellow, if e.target == me then 46 else 26)
	end
	if e.target == me then
		local model = modelOf(e.who)
		Tension.fumble(os.clock(), if model then nameOf(model) else "Somebody")
		Sounds.play("notice")
	end
end
-- All of them at once (Server/Rival).
function ON.gang(e, at)
	if e.target ~= me then
		return
	end
	local many = tonumber(e.amount) or 2
	Tension.gang(os.clock(), many)
	Surround.burst(Surround.BAD, 1, 1.3)
	Effects.shake(0.8)
	Sounds.play("notice", { pitch = 0.7 })
	Sounds.play("landBoom", { pitch = 0.8, volume = 0.8 })
	local here = where(me)
	if here then
		Effects.word(many .. " ON 1!", here + Vector3.new(0, 7, 0), Palette.Red, 62)
	end
	if at then
		Effects.word("!", at + Vector3.new(0, 6, 0), Palette.Red, 70)
	end
	says(e.who, "gang")
end
function ON.gangBeat(_, at, own)
	if not own then
		return
	end
	Tension.beaten(os.clock())
	Surround.burst(Surround.GOOD, 1, 1.2)
	Effects.punch(0.8)
	Sounds.play("register")
	Sounds.play("settle")
	if at then
		Effects.word("YOU BEAT THEM ALL!", at + Vector3.new(0, 7, 0), Palette.Yellow, 46)
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Yellow, 34, 0.6)
		Effects.bits(at + Vector3.new(0, 3, 0), { Palette.Yellow, Palette.White }, 24, 34, 0.6, 1)
	end
	-- (And whoever's nearest can't believe it.)
	local best: Model?, far = nil, math.huge
	for _, m in Plates.fighters() do
		local r = rootOf(m)
		local gap = if r and at and m:GetAttribute("Fighter") ~= me then (r.CFrame.Position - at).Magnitude else math.huge
		if gap < far and Banter.SAYS[m.Name] then
			best, far = m, gap
		end
	end
	if best then
		says(best:GetAttribute("Fighter"), "beaten")
	end
end
-- They've been robbed, and they're not having it: faster feet, to go and get him with.
function ON.rage(_, _, own)
	if not own then
		return
	end
	-- (Once it's sunk in.)
	task.delay(0.9, function()
		local here = where(me)
		if held() ~= nil or mine("Out") or not here then
			return
		end
		Effects.word("REVENGE MODE!", here + Vector3.new(0, 7, 0), Palette.Yellow, 48)
		Surround.burst(Surround.GOOD, 0.9, 0.9)
		Effects.ring(here - Vector3.new(0, 2.4, 0), Palette.Yellow, 24, 0.5)
		Effects.punch(0.6)
		Sounds.play("boost")
		Sounds.play("settle", { pitch = 1.2 })
	end)
end
-- ...and with next to no time left. Everyone sees this one, wherever they are.
function ON.lastSteal(e, at, own)
	local rarity = tostring(e.power)
	Hud.call({ left = tonumber(e.amount) or 0, who = if own then "You" else tostring(e.name), whom = if e.from == me then "You" else tostring(e.fromName), rarity = rarity })
	-- (Whoever it happened to, or whoever did it: the whole world stops for it.)
	local close = own or e.from == me
	Effects.hush(if close then 0.6 else nil)
	if close then
		Effects.impact(if own then Palette.Yellow else Palette.Red)
		Effects.punch(1)
		Effects.shake(1)
		Music.duck(0.9, 1)
	end
	Sounds.stop("steal")
	Sounds.play("lastSteal")
	if at then
		Effects.column(at - Vector3.new(0, 3, 0), Look.rarity(rarity), 1.3)
		Effects.ring(at - Vector3.new(0, 2.4, 0), Look.rarity(rarity), 26, 0.6)
	end
end
function ON.settled(_, _, own)
	if own then
		Sounds.play("settle")
		Tension.tighter(os.clock())
	end
end
-- The last stretch: everybody's Boost is back.
function ON.rush()
	if not playing() or mine("Out") then
		return
	end
	local at = where(me)
	Tension.rush(os.clock(), held() ~= nil)
	Caller.call("closing")
	Surround.burst(Palette.Orange, 0.7, 0.9)
	Sounds.play("go")
	Effects.punch(0.5)
	if at then
		Effects.ring(at - Vector3.new(0, 2.5, 0), Palette.Yellow, 14, 0.5)
	end
end
function ON.loose(e, _, own)
	local there = where(e.from)
	local lost = e.from == me
	local put = lost and e.who == nil and not mine("Out") -- (they put it down themselves)
	local close = own or lost
	if lost then
		-- (It can't be picked straight up again by whoever has just lost it.)
		slippery[tonumber(e.object) or 0] = os.clock() + C.lockout
		if not put then
			Effects.shake(0.7)
		end
	elseif own then
		Effects.punch(0.8)
	end
	local r = rootOf(player.Character)
	if there and (close or (r and (r.CFrame.Position - there).Magnitude < 60)) then
		Effects.word(if put then "PUT DOWN" elseif lost then "DROPPED!" elseif own then "LOOSE! GRAB IT!" else "LOOSE!", there + Vector3.new(0, 5.5, 0), if lost and not put then Palette.Red elseif own then Palette.Yellow else Palette.White, if close then 38 else 24)
		Effects.bits(there + Vector3.new(0, 4, 0), { Palette.Cream, Palette.White, Palette.Lilac }, 8, 16, 0.35)
	end
	Sounds.play("loose", if close then nil else { at = there })
end
function ON.boost(e, at, own)
	-- (This player's went off as they pressed.)
	if at and not (own and e and os.clock() - (shown.boost or -math.huge) < 1) then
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
		if own then
			Effects.word("WHOOSH!", at + Vector3.new(0, 5, 0), Palette.Sky, 30)
		end
	end
	Sounds.play("portal", if own then nil else { at = at })
end
-- A late cocoon, half way through.
function ON.bloom(e)
	local rarity = tostring(e.power)
	if typeof(e.at) == "Vector3" then
		Effects.column(e.at, Look.rarity(rarity), 1.8)
		Effects.ring(e.at + Vector3.new(0, 0.5, 0), Look.rarity(rarity), 26, 0.8)
		Effects.sparkle(e.at + Vector3.new(0, 3, 0), Look.rarity(rarity), 34, 22, 1.4)
	end
	Herald.show({
		title = (if string.find(rarity, "^[AEIOU]") then "An " else "A ") .. string.upper(rarity) .. " cocoon has bloomed!",
		line = "It's out in the arena. First there gets it!",
		colour = Look.rarity(rarity),
		cocoon = rarity,
		sound = "revealBig",
		life = 3,
	})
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

-- An ability, used by anyone: how it looks and sounds the moment it goes off.
local ICE, TEAL, HONEY = Color3.fromRGB(150, 214, 255), Color3.fromRGB(110, 236, 226), Color3.fromRGB(255, 184, 46)
local CAST: { [string]: (e: any, at: Vector3, own: boolean) -> () } = {
	Dash = function(e, at)
		local reach = Config.Abilities.Dash.reach
		local look = if typeof(e.look) == "Vector3" then e.look else Vector3.new(0, 0, -1)
		for k = -1, 1 do
			local side = Vector3.new(-look.Z, 0, look.X) * k * 1.1 + Vector3.new(0, k * k * -0.8, 0)
			Effects.streak(at + side, at + side + look * reach * 0.8, if k == 0 then Palette.White else Palette.Sky, if k == 0 then 1 else 0.6, 0.4)
		end
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Sky, 9, 0.3)
	end,
	Repel = function(_, at, own)
		local across = Config.Abilities.Repel.reach * 2
		Effects.dome(at, Palette.Orange, across, 0.4)
		Effects.ring(at - Vector3.new(0, 2.2, 0), Palette.Orange, across, 0.45)
		Effects.ring(at - Vector3.new(0, 1.2, 0), Palette.White, across * 0.7, 0.35)
		Effects.bits(at, { Palette.Orange, Palette.Yellow }, 10, 34, 0.5, 0.5)
		if own then
			Effects.shake(0.5)
		end
	end,
	Magnet = function(_, at)
		Effects.ring(at, Palette.Red, 7, 0.35, CFrame.Angles(math.rad(90), 0, 0))
		Effects.sparkle(at, Palette.Sky, 14, 12, 0.6)
	end,
	Wind = function(_, at)
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Lime, 13, 0.5)
		Effects.ring(at + Vector3.new(0, 0.4, 0), Palette.Lime, 9, 0.6)
		Effects.sparkle(at, Palette.Lime, 26, 14, 1)
	end,
	Shield = function(_, at)
		Effects.dome(at, Palette.Sky, 9.4, 0.3)
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Sky, 13, 0.4)
	end,
	Decoy = function(_, at)
		Effects.bits(at, { Palette.Purple, Palette.White }, 10, 16, 0.6, 0.5)
		Effects.sparkle(at, Palette.Purple, 20, 14, 0.8)
	end,
	Grip = function(_, at)
		Effects.ring(at + Vector3.new(0, 2, 0), Palette.Orange, 9, 0.35)
		Effects.sparkle(at + Vector3.new(0, 3, 0), Palette.Yellow, 16, 12, 0.7)
	end,
	Helper = function(_, at)
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Yellow, 11, 0.4)
	end,
	Guard = function(_, at)
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Gold, 13, 0.45)
		Effects.sparkle(at, Palette.Violet, 16, 12, 0.7)
	end,
	Hop = function(_, at)
		Effects.ring(at - Vector3.new(0, 2.6, 0), Palette.White, 12, 0.35)
		Effects.ring(at - Vector3.new(0, 2.6, 0), Palette.Mint, 18, 0.5)
		Effects.streak(at - Vector3.new(0, 2, 0), at + Vector3.new(0, 9, 0), Palette.Mint, 1.4, 0.4)
		Effects.bits(at - Vector3.new(0, 2, 0), { Palette.White, Palette.Mint }, 10, 22, 0.5, 0.5)
	end,
	Hook = function(e, at)
		local look = if typeof(e.look) == "Vector3" then e.look else Vector3.new(0, 0, -1)
		Effects.streak(at, at + look * 10, Palette.Gold, 0.5, 0.2)
	end,
	Trap = function(_, at)
		Effects.ring(at - Vector3.new(0, 2.7, 0), HONEY, 10, 0.4)
		Effects.bits(at - Vector3.new(0, 1.6, 0), { HONEY, Palette.Yellow }, 9, 12, 0.6, 0.5)
	end,
	Swap = function(_, at)
		Effects.ring(at, Palette.Pink, 8, 0.35, CFrame.Angles(math.rad(90), 0, 0))
	end,
	Comet = function(_, at)
		Effects.streak(at + Vector3.new(0, 1, 0), at + Vector3.new(0, 26, 0), Palette.Orange, 0.8, 0.45)
		Effects.sparkle(at + Vector3.new(0, 3, 0), Palette.Yellow, 18, 14, 0.7)
	end,
	-- (How far it reached is drawn on the ground, so everyone can see who was near enough.)
	Freeze = function(_, at, own)
		local across = (Config.Abilities.Freeze.reach or 0) * 2
		Effects.dome(at, ICE, across, 0.45)
		Effects.ring(at - Vector3.new(0, 2.4, 0), ICE, across, 0.5)
		Effects.ring(at - Vector3.new(0, 2, 0), Palette.White, across * 0.7, 0.4)
		Effects.sparkle(at, Palette.White, 34, 40, 0.8)
		if own then
			Effects.shake(0.4)
		end
	end,
	Glitch = function(_, at, own)
		local across = (Config.Abilities.Glitch.reach or 0) * 2
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Violet, across, 0.3)
		Effects.ring(at - Vector3.new(0, 1.4, 0), TEAL, across * 0.8, 0.4)
		Effects.bits(at, { Palette.Violet, TEAL, Palette.White }, 18, 46, 0.45, 0.5)
		if own then
			Effects.shake(0.4)
		end
	end,
}
-- Somebody was near enough to one.
function ON.hacked(e, _, own)
	local there = where(e.target)
	local cold = e.power == "Freeze"
	local colour = if cold then ICE else Palette.Violet
	local close = own or e.target == me
	if there then
		Effects.word(if cold then "FROZEN!" else "GLITCHED!", there + Vector3.new(0, 4.6, 0), Palette.shade(colour, 0.3), if close then 32 else 22)
		Effects.sparkle(there, colour, 14, 12, 0.6)
	end
	if e.target == me then
		Hud.hurt(0.3)
		Effects.shake(0.5)
	end
end
-- Somebody has given the round more time.
function ON.extra(e, _, own)
	Caller.call("extra")
	local by = modelOf(e.who)
	Herald.show({
		title = "+" .. (tonumber(e.amount) or 0) .. " seconds!",
		line = if own then "You gave everyone more time." else (if by then nameOf(by) else "Somebody") .. " used an Extra Time.",
		colour = Palette.Gold,
		sound = "station",
		life = 2.6,
	})
end
function ON.ability(e, at, own)
	local about = Config.Abilities[e.power]
	if not about then
		return
	end
	local here = at or (if typeof(e.at) == "Vector3" then e.at + Vector3.new(0, 3, 0) else nil)
	if not here then
		return
	end
	if not (own and os.clock() - (shown[e.power] or -math.huge) < 1) then
		Poses.swing(e.who, e.power)
		Sounds.play(CASTS[e.power], if own then nil else { at = here })
	end
	CAST[e.power](e, here, own)
	if own then
		Effects.word(string.upper(about.name) .. "!", here + Vector3.new(0, 5.5, 0), Palette.shade(Palette.Purple, 0.45), 30)
	end
	if e.power == "Decoy" and typeof(e.at) == "Vector3" and typeof(e.look) == "Vector3" then
		local model = modelOf(e.who)
		if model then
			AbilityView.copy(model, carriedBy(model), e.at, e.look, os.clock())
		end
	end
end
-- A line out, and somebody on the end of it.
function ON.hooked(e, at, own)
	local there = where(e.target)
	if at and there then
		local close = own or e.target == me
		for k = 0, 1 do
			Effects.streak(at, there, if k == 0 then Palette.Gold else Palette.White, 0.55 - k * 0.3, 0.3)
		end
		Effects.ring(there, Palette.Gold, 6, 0.25, CFrame.Angles(math.rad(90), 0, 0))
		Effects.word("YOINK!", there + Vector3.new(0, 3.4, 0), Palette.Gold, if close then 32 else 22)
		if e.target == me then
			Effects.shake(0.4)
		end
	end
end
-- (Where each was, and where each is.)
function ON.swapped(e, _, own)
	local a, b = e.at, e.to
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	for _, p in { a, b } do
		local up = p + Vector3.new(0, 3, 0)
		Effects.column(p, Palette.Pink, 0.45)
		Effects.ring(p + Vector3.new(0, 0.4, 0), Palette.White, 9, 0.35)
		Effects.sparkle(up, Palette.Pink, 16, 14, 0.6)
	end
	Effects.streak(a + Vector3.new(0, 3, 0), b + Vector3.new(0, 3, 0), Palette.Pink, 0.7, 0.35)
	if own or e.target == me then
		Effects.punch(0.6)
	end
	if e.target == me then
		Effects.word("SWAPPED!", b + Vector3.new(0, 7.5, 0), Palette.Pink, 30)
		Sounds.play("swap")
	end
end
function ON.snared(e, _, own)
	local there = where(e.target)
	if there then
		local close = own or e.target == me
		Effects.word("STUCK!", there + Vector3.new(0, 3.6, 0), HONEY, if close then 34 else 22)
		Effects.bits(there - Vector3.new(0, 2, 0), { HONEY, Palette.Yellow }, 12, 16, 0.6, 0.6)
		Sounds.play("snared", if close then nil else { at = there })
	end
end
function ON.comet(e)
	if typeof(e.at) == "Vector3" then
		AbilityView.comet(e.at, os.clock(), tonumber(e.amount) or 1)
	end
end
function ON.crash(e)
	if typeof(e.at) ~= "Vector3" then
		return
	end
	local at = e.at + Vector3.new(0, 1, 0)
	local across = (Config.Abilities.Comet.wide or 9) * 2
	Effects.dome(at, Palette.Orange, across, 0.4)
	Effects.ring(at, Palette.Yellow, across, 0.45)
	Effects.ring(at + Vector3.new(0, 0.6, 0), Palette.White, across * 0.7, 0.3)
	Effects.column(at, Palette.Orange, 0.5)
	Effects.bits(at, { Palette.Orange, Palette.Yellow, Palette.Red }, 18, 40, 0.8, 0.8)
	Sounds.play("crash", { at = at })
	local r = rootOf(player.Character)
	if r then
		Effects.shake(math.clamp(1 - (r.CFrame.Position - at).Magnitude / 60, 0, 0.8))
	end
end
function ON.pulled(e)
	for _, o in cocoons() do
		if o:IsA("BasePart") and o:GetAttribute("Id") == e.object then
			local to = where(e.who)
			local drawn = CocoonView.modelOf(o)
			local from = drawn and drawn.PrimaryPart and drawn.PrimaryPart.CFrame.Position
			if to and from then
				Effects.streak(from, to, Palette.Sky, 0.9, 0.4)
				Effects.streak(from, to, Palette.White, 0.4, 0.3)
			end
		end
	end
end
function ON.bonk(e, _, own)
	local knight = e.power == "Guard"
	AbilityView.bonk(tostring(e.who), if knight then "Guard" else "Helper")
	local there = where(e.target)
	if there and knight then
		local close = own or e.target == me
		Effects.ring(there, Palette.Violet, 7, 0.25, CFrame.Angles(math.rad(70), 0.4, 0))
		Effects.word("CLASH!", there + Vector3.new(0, 2.8, 0), Palette.Gold, if close then 30 else 20)
		Sounds.play("hit_Moon", if close then { volume = 0.8 } else { at = there, volume = 0.8 })
	elseif there then
		local close = own or e.target == me
		Effects.ring(there, Palette.Yellow, 5, 0.25, CFrame.Angles(math.rad(90), 0, 0))
		Effects.word("BOP!", there + Vector3.new(0, 2.8, 0), Palette.Yellow, if close then 26 else 18)
		Sounds.play("hit_Glove", if close then { volume = 0.7 } else { at = there, volume = 0.7 })
	end
end

for _, from in { Surprised.on, Unleashed.on } do
	for kind, does in from do
		ON[kind] = does
	end
end
Net.event("Fight").OnClientEvent:Connect(function(e: any)
	-- (Nobody at home needs to hear the fight, and Vespera's is another one altogether.)
	if not Home.atHome() and type(e) == "table" and ON[e.kind] and (e.court == true) == Court.inDomain() then
		ON[e.kind](e, where(e.who), e.who == me)
	end
end)
Net.event("Push").OnClientEvent:Connect(function(direction: unknown, distance: unknown, after: unknown)
	local function go()
		local r = rootOf(player.Character)
		if r and typeof(direction) == "Vector3" and type(distance) == "number" then
			Push.apply(r, direction, distance)
		end
	end
	-- (`after`: a blow, on its way.)
	if type(after) == "number" and after > 0 then
		task.delay(math.min(after, 0.5), go)
	else
		go()
	end
end)
Net.event("Fling").OnClientEvent:Connect(function(velocity: unknown, time: unknown)
	local r = rootOf(player.Character)
	if r and typeof(velocity) == "Vector3" and type(time) == "number" then
		Push.fling(r, velocity, time)
	end
end)
Net.event("Results").OnClientEvent:Connect(function(m: any)
	if Home.atHome() or Court.inDomain() then
		return
	end
	local list = {}
	local won, grand = false, false
	for _, w in m.wins do
		table.insert(list, { rarity = w.rarity, name = w.name, mine = w.who == me })
		if w.who == me then
			won, grand = true, grand or Config.Rarities[w.rarity].show >= 2
		end
	end
	local top = {}
	for _, b in if type(m.best) == "table" then m.best else {} do
		table.insert(top, { kind = b.kind, name = b.name, mine = b.who == me, n = b.n })
	end
	-- (Time's up; a light over everyone who's still holding one; a breath; then who won.)
	Sounds.play("timeUp")
	Caller.call(if won then "won" else "over")
	Effects.flare()
	Effects.punch(1)
	for _, w in m.wins do
		local at = if w.who then where(w.who) else nil
		if at then
			Effects.column(at - Vector3.new(0, 3, 0), Look.rarity(w.rarity), 1.7)
			Effects.ring(at - Vector3.new(0, 2.5, 0), Look.rarity(w.rarity), 18, 0.7)
		end
	end
	-- (Everyone looks at one of them: this player, if they've kept one; or whoever kept the finest.)
	local star: any = nil
	for _, w in m.wins do
		local better = star == nil or (w.who == me and star.who ~= me) or (star.who ~= me and Config.Rarities[w.rarity].order > Config.Rarities[star.rarity].order)
		if w.who and better and where(w.who) then
			star = w
		end
	end
	local camera, body = Workspace.CurrentCamera, if star then rootOf(modelOf(star.who)) else nil
	if star then
		local under = Hud.calling() > 0.5
		Hud.kept(if star.who == me then "You" else tostring(star.name), star.rarity)
		if camera and body and playing() and not Effects.calm then
			Winner.begin(body, os.clock(), camera, under)
		end
	end
	if won then
		task.delay(0.3, function()
			local at = where(me)
			if at and not Home.atHome() then
				Sounds.play(if grand then "winBig" else "win")
				Surround.burst(Surround.GOOD, 1, 1.4)
				Effects.bits(at + Vector3.new(0, 4, 0), Palette.Confetti, 26, 34, 0.6, 1.4)
				Effects.sparkle(at + Vector3.new(0, 3, 0), Palette.Yellow, 40, 26, 1.4)
			end
		end)
	end
	-- (A steal at the very end is read first.)
	local s, x = m.lastSteal, m.surprise
	due = {
		at = os.clock() + math.max(TIME_UP, if type(s) == "table" then Hud.calling() else math.min(READ, Hud.calling())),
		show = function()
			results, best = list, top
			pay = if type(m.pay) == "table" then m.pay[me] else nil
			did = if type(m.did) == "table" then m.did[me] else nil
			steal = if type(s) == "table" then { left = s.left, who = if s.who == me then "You" else s.name, whom = if s.from == me then "You" else s.fromName, rarity = s.rarity } else nil
			told = if type(x) == "table" then { kind = x.kind, who = if x.who == me then "You" else x.name, n = x.n } else nil
			if not won and playing() then
				Sounds.play("lose")
			end
		end,
	}
end)

---------------------------------------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------------------------------------
-- The room there is for buttons: inside a phone's notch and corners. (The top bar's 58 is put back:
-- every screen leaves that for itself.)
local clear = Look.gui(player:WaitForChild("PlayerGui"), "Clear", 0)
local function room(): Vector2
	local size = clear.AbsoluteSize
	return Vector2.new(size.X, size.Y + 58)
end
while clear.AbsoluteSize.Y < 50 do -- (not known in the first moments)
	task.wait()
end
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
Around.start(touch)
GiantView.few = touch
local fitted, resized = room(), os.clock()
local function putUp(first: boolean)
	local size
	Look.scale, size = Look.fit(fitted, touch)
	local parent = player:WaitForChild("PlayerGui")
	Blink.mount(parent)
	Surround.mount(parent, size)
	Hud.unmount()
	Hud.mount(parent, touch, size)
	if first then
		Home.start(size, touch)
	else
		Home.fit(size, touch)
	end
end
putUp(true)
clear:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	resized = os.clock()
end)
-- The window has a new size, and has stopped changing: every screen is put up again to fit it. (Or a
-- sheet of pictures didn't come, and they're put up again without it.)
local lost = 0
local function refit(now: number)
	if now - resized > 0.3 and ((room() - fitted).Magnitude > 4 or Art.lost ~= lost) and room().Y > 120 and Home.calm() then
		fitted, lost = room(), Art.lost
		putUp(false)
	end
end

local function left(name: string, serverNow: number): number
	local at = mine(name)
	return if type(at) == "number" then math.max(0, at - serverNow) else 0
end

local outSince: number? = nil

-- Something an ability made has just gone (or, for a helper, come).
local function gone(what: string, at: Vector3)
	if what == "Shield" then
		Effects.bits(at, { Palette.Sky, Palette.White }, 6, 16, 0.4, 0.4)
		Sounds.play("shieldEnd", { at = at })
	elseif what == "Decoy" then
		Effects.bits(at, { Palette.Purple, Palette.White }, 8, 14, 0.5, 0.5)
		Effects.sparkle(at, Palette.Purple, 12, 12, 0.6)
	elseif what == "Helper" or what == "Guard" then
		Effects.sparkle(at, if what == "Guard" then Palette.Violet else Palette.Yellow, 14, 12, 0.6)
	elseif what == "Trap" then
		Effects.bits(at, { HONEY, Palette.Yellow }, 8, 12, 0.5, 0.5)
	elseif what == "Freeze" then
		Effects.bits(at, { ICE, Palette.White }, 14, 24, 0.6, 0.7)
		Effects.sparkle(at, Palette.White, 12, 14, 0.6)
		Sounds.play("thaw", { at = at })
	end
end
-- A round has just begun: is there something special in it? (`finest`: only one of the three finest.
-- `opening`: it's their very first.)
local function rareHere(finest: boolean, opening: boolean)
	local best: string? = nil
	local found: BasePart? = nil
	for _, o in cocoons() do
		local rarity = o:GetAttribute("Rarity")
		local about = if type(rarity) == "string" then Config.Rarities[rarity] else nil
		if about and about.show >= 2 and (opening or not finest or Pets.finest(rarity)) and (not best or about.order > Config.Rarities[best].order) then
			best = rarity
			found = if o:IsA("BasePart") then o else nil
		end
	end
	if best and opening and Config.Rarities[best].order >= Config.Rarities.Legendary.order and not Pets.finest(best) then
		-- (Somebody's very first battle: what there is to win, and nothing else to read.)
		Herald.show({ title = "A " .. string.upper(best) .. "!", line = "Win it and it's YOURS!", colour = Look.rarity(best), cocoon = best, sound = "revealBig", life = 2.2 })
		return
	elseif opening and best and not Pets.finest(best) then
		return
	end
	if best then
		if found and Pets.finest(best) then
			-- (One of the three finest: a light comes down on it, so nobody has to ask where.)
			local at, glow = found.CFrame.Position - Vector3.new(0, 3, 0), Palette.Rarity[best].glow
			Effects.column(at, glow, 3)
			Effects.ring(at, glow, 60, 1.4)
			Effects.ring(at, Look.rarity(best), 34, 1)
		end
		local season = Config.Rarities[best].season ~= nil or Config.Rarities[best].event ~= nil
		Herald.show({
			title = if season then best .. " cocoon!" else Short.one(string.upper(best), true) .. " cocoon!",
			line = if season then "Limited: a pet you can only win in season." else "1 in " .. Short.count(Pets.cocoonIn(best)) .. ". Follow the light!",
			colour = Look.rarity(best),
			cocoon = best,
			sound = "revealBig",
			life = 3.4,
		})
	end
end

-- This player's own health and buttons, wherever they're fighting.
local rushed = 0
local function gear(now: number, dt: number, serverNow: number, camera: Camera?): { [string]: any }
	local boosting = left("Boost", serverNow) > 0
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		-- (The view widens with speed.)
		local want = if boosting then 86 elseif mine("Power") == "Zoom" then 77 else 70
		fov += (want - fov) * math.min(1, dt * (if boosting then 11 else 6))
		camera.FieldOfView = fov - Effects.punched(dt)
	end
	local r = rootOf(player.Character)
	if boosting and r and math.random() < dt * 26 then
		Effects.bits(r.CFrame.Position - Vector3.new(0, 2, 0), { Palette.Yellow, Palette.Orange }, 1, 6, 0.4, 0.35)
	end
	if boosting and r and not Effects.calm and now - rushed > 0.07 then
		-- (Wind going past on either side, while they're really moving.)
		rushed = now
		local v = r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		if v.Magnitude > 12 then
			local along = v.Unit
			local side = Vector3.new(-along.Z, 0, along.X) * (if math.random() < 0.5 then -1 else 1) * (2.4 + math.random() * 2)
			local at = r.CFrame.Position + side + along * 5 + Vector3.new(0, math.random() * 4 - 1.6, 0)
			Effects.streak(at, at - along * 7, Palette.White, 0.12, 0.22)
		end
	end
	local health = mine("Health")
	local kit = {}
	-- (In a Full Charge round they come back sooner, so the covers start from less.)
	local twist = Config.Twists[tostring(state:GetAttribute("Twist"))]
	local share = if twist and twist.wait then twist.wait else 1
	for k = 1, Config.Slots do
		local name = mine("Slot" .. k)
		local about = if type(name) == "string" then Config.Abilities[name] else nil
		kit[k] = {
			name = if about then name else "",
			left = left("Slot" .. k .. "Ready", serverNow),
			of = if about then about.cooldown * share else 1,
			-- (The hacker powers' own names are what they do to others: those aren't lit.)
			on = about ~= nil and about.time ~= nil and about.rest == nil and left(tostring(name), serverNow) > 0,
		}
	end
	local by = caught()
	return {
		caught = if by then { name = by, left = left(by, serverNow) } else nil,
		weapon = tostring(mine("Weapon") or "Bat"),
		health = if type(health) == "number" then health else 100,
		cooldowns = {
			Shove = { left = math.max(0, C.shoveCooldown - (now - shoveAt)), of = C.shoveCooldown },
			Boost = { left = left("BoostReady", serverNow), of = Config.Boost.cooldown * share },
		},
		boosting = boosting,
		abilities = kit,
		cocoons = {},
	}
end

-- A frame in Vespera's Domain.
local function court(now: number, dt: number, serverNow: number, camera: Camera?)
	local how = Court.step(now, dt, serverNow, camera)
	AbilityView.step(now, dt, serverNow, me, Plates.fighters(), false, carriedBy, gone)
	Plates.update(me, nil, false, nameOf, CocoonView.modelOf)
	local view = gear(now, dt, serverNow, camera)
	view.court, view.bare = true, how.bare
	view.phase = if Court.fighting() and not how.down then "Fight" else ""
	view.left, view.playing = 0, playing()
	view.say, view.hunted, view.huntedSide, view.unleash = nil, nil, nil, nil -- (the arena's: this is the same table)
	Hud.update(view, dt)
end

local function byId(a: any, b: any): boolean
	return a.id < b.id
end
-- Who has each cocoon, for the row along the top. (The same tables every frame, not new ones.)
local slots: { any } = {}
local function chips(): { any }
	local n = 0
	for _, o in cocoons() do
		if o:IsA("BasePart") then
			n += 1
			local s = slots[n] or {}
			slots[n] = s
			s.id, s.rarity, s.state = o:GetAttribute("Id"), o:GetAttribute("Rarity"), o:GetAttribute("State")
			s.holder, s.mine = o:GetAttribute("HolderName"), o:GetAttribute("Holder") == me
			s.last, s.lastMine = o:GetAttribute("LastName"), o:GetAttribute("Last") == me
		end
	end
	for k = #slots, n + 1, -1 do
		slots[k] = nil
	end
	table.sort(slots, byId)
	return slots
end

-- What's stirring in the round, for Controllers/Tension. (The same tables every frame, again.)
local rivals: { any }, theirs: { any } = {}, {}
local function stir(now: number, dt: number, serverNow: number, time: number, camera: Camera?, own: boolean, new: boolean)
	local n, m = 0, 0
	for _, model in Plates.fighters() do
		local id, r = model:GetAttribute("Fighter"), rootOf(model)
		if r and id ~= me then
			n += 1
			local s = rivals[n] or {}
			rivals[n] = s
			local iced = model:GetAttribute("Freeze")
			s.id, s.name, s.at = id, nameOf(model), r.CFrame.Position
			s.idle = model:GetAttribute("Out") == true or model:GetAttribute("Asleep") == true or (type(iced) == "number" and iced > serverNow)
		end
	end
	for k = #rivals, n + 1, -1 do
		rivals[k] = nil
	end
	for _, o in cocoons() do
		m += 1
		local s = theirs[m] or {}
		theirs[m] = s
		s.id, s.rarity, s.holder, s.name, s.grip = o:GetAttribute("Id"), tostring(o:GetAttribute("Rarity")), o:GetAttribute("Holder"), o:GetAttribute("HolderName"), o:GetAttribute("Grip") or 100
	end
	for k = #theirs, m + 1, -1 do
		theirs[k] = nil
	end
	local r = if mine("Out") then nil else rootOf(player.Character)
	local frame = if camera then camera.CFrame else CFrame.identity
	Tension.step({
		now = now,
		dt = dt,
		left = time,
		me = me,
		at = if r then r.CFrame.Position else nil,
		look = frame.LookVector,
		right = frame.RightVector,
		holding = own,
		new = new,
		busy = Hud.calling() > 0 or state:GetAttribute("Surprise") ~= nil,
		rivals = rivals,
		cocoons = theirs,
	})
end

-- (Each part on its own: whatever goes wrong in one, the rest of the screen carries on.)
local LONGEST = 0.1 -- seconds: after a longer frame than this (something loading, say), everything carries on from where it was
local function draw(passed: number)
	local dt = math.min(passed, LONGEST)
	local now = os.clock()
	local serverNow = Workspace:GetServerTimeNow()
	local camera = Workspace.CurrentCamera
	local phase = state:GetAttribute("Phase")
	local ends = state:GetAttribute("EndsAt")
	Steady.run("What's still being made", Spare.frame, Doors.covered())
	Steady.run("Fitting the screen", refit, now)
	Steady.run("Home", Home.step, now, dt, phase)
	Steady.run("The edges", Surround.step, dt)
	Steady.run("The phone", Home.phone, now, dt, phase, if type(ends) == "number" then math.max(0, ends - serverNow) else 0, playing())
	if not touch then
		Around.quiet(Home.reading())
	end
	Steady.run("The effects", Effects.step, camera, dt)
	-- (Put down somewhere else all at once: the view blinks, rather than jumping.)
	local r = rootOf(player.Character)
	local at = if r then r.CFrame.Position else nil
	if at and wasAt and (at - wasAt).Magnitude > math.max(14, passed * 160) and not Doors.covered() then
		Blink.go()
	end
	wasAt = at
	Steady.run("The blink", Blink.step, dt)
	local home = Home.atHome()
	Hud.show(not home or Home.fighting())
	Steady.run("The styles", StyleView.step, now, if camera then camera.CFrame.Position else Vector3.zero)
	Steady.run("The little things", Near.step, now, if camera then camera.CFrame.Position else Vector3.zero)
	if home or Court.inDomain() then
		-- (Nothing of the last round comes along.)
		CocoonView.away()
		Tension.reset()
		Plates.thief = nil
		Music.under = false
		ArenaView.away()
		if hushed then
			hushed = false
			Effects.gloom(0)
		end
		Surprised.clear()
		GiantView.clear()
		ClosingView.clear()
		Winner.stop(camera)
		-- (Nor from her Domain to home. On the way in there, only what was the round's.)
		if home or not domain then
			AbilityView.clear()
			Plates.away()
		end
	end
	domain = not home and Court.inDomain()
	if home then
		Steady.run("The falls", Ragdoll.step, now)
		Steady.run("The wraps", WrapView.step, now, {})
		grabbing, grabDown, reaching, wantGrab, wantHit = false, nil, nil, -math.huge, -math.huge
		Effects.finale(0)
		fov = if camera then camera.FieldOfView else 70
		Steady.run("The music", Music.step, Home.music(), dt)
		if Home.fighting() then
			Steady.run("The screen", Hud.update, Practice.view(), dt)
		end
		wasPhase, results, due, rareAt = "", nil, nil, nil
		Banter.clear()
		chill()
		return
	elseif Court.inDomain() then
		wasPhase, results, due, rareAt = "", nil, nil, nil
		Banter.clear()
		chill()
		Steady.run("The falls", Ragdoll.step, now)
		Effects.finale(0)
		Steady.run("Orin", Orin.away, now, dt, nil, false)
		Steady.run("The battle", court, now, dt, serverNow, camera)
		return
	end
	Steady.run("The cocoons", CocoonView.step, now)
	Steady.run("The arena", ArenaView.step, now, state, dt, Effects.calm)
	Steady.run("The falls", Ragdoll.step, now)
	Steady.run("The wraps", WrapView.step, now, Plates.fighters())
	Steady.run("The giants", GiantView.step, now, serverNow, dt * Effects.slow(), Plates.fighters(), player.Character, if camera then camera.CFrame.Position else nil)
	local surprise = nil
	Steady.run("The surprise", function()
		surprise = Surprised.step(now, serverNow, state, Effects.calm)
	end)
	if type(phase) ~= "string" or type(ends) ~= "number" then
		return
	end
	local time = math.max(0, ends - serverNow)
	Steady.run("The ring", ClosingView.step, now, dt, if phase == "Fight" then time else nil, tostring(state:GetAttribute("Map")), at, touch)
	if phase ~= wasPhase then
		if phase == "Look" then
			streak, streakAt = 0, -math.huge
			chill()
			due = nil
			table.clear(landing)
			table.clear(felt)
			table.clear(slippery)
			reaching, wantHit, wantGrab = nil, -math.huge, -math.huge
			-- (The arena's name first; then what's in it.)
			rareAt = if playing() then now + 0.9 else nil
			if playing() then
				Caller.begin()
				Caller.call("look")
			end
		end
		if phase == "Fight" and wasPhase == "Look" then
			Sounds.play("go")
			if playing() then
				Caller.call("go")
			end
		elseif phase ~= "Fight" then
			chill()
		end
		wasPhase = phase
	end
	if rareAt and now >= rareAt then
		rareAt = nil
		-- (Not in anybody's first rounds, but for one of the three finest: Orin's telling them how it
		-- works. The light's there to see.)
		local you = Home.you()
		if you then
			rareHere(First.learning(you.save), you.save.rides == 1)
		end
	end
	if due and now >= due.at then
		local show = due.show
		due = nil
		show()
	end
	-- (They can come a moment before the phase does.)
	if phase ~= "Results" and phase ~= "Fight" then
		results = nil
	end
	Steady.run("The winner", Winner.step, now, camera)
	local own = held()
	local you = Home.you()
	Steady.run("Orin", Orin.away, now, dt, if you then you.save else nil, own ~= nil)
	local close = if phase == "Fight" and playing() and not own and not mine("Out") then near() else nil
	if phase == "Fight" and playing() then
		Steady.run("The tension", stir, now, dt, serverNow, time, camera, own ~= nil, you ~= nil and First.learning(you.save))
	else
		Tension.reset()
	end
	local danger, dangerSide = Tension.danger()
	Plates.thief = Tension.marked(now)
	-- (What was pressed a moment too soon, or on the way there.)
	if reaching and (own or phase ~= "Fight" or mine("Out") or now > reaching + 1) then
		reaching = nil
	end
	inFor = if phase == "Fight" and playing() then inFor + dt else 0
	knows = knows and inFor > 0
	if phase == "Fight" and not own then
		if grabbing or now - wantGrab < KEEN then
			reach(now)
		end
		-- (New, and nothing yet: they needn't know which button it is. Standing by one will do.)
		local S = Config.First.scoop
		besideFor = if close and now - hitAt > S.calm then besideFor + dt else 0
		if besideFor >= S.beside and not knows and you and you.save.rides <= S.to and inFor >= S.after then
			reach(now)
		end
		if now - wantHit < EARLY and not reaching and now - hitAt >= weapon().cooldown then
			action()
		end
	end
	-- (Nearly out of their hands: a heart going, faster the nearer it is.)
	local grip = if own then own:GetAttribute("Grip") else nil
	if type(grip) == "number" and grip <= 45 and phase == "Fight" and now >= beatAt then
		beatAt = now + 0.45 + grip / 45 * 0.5
		Sounds.play("beat", { pitch = 1.25 })
	elseif phase == "Fight" and time <= Config.Round.finalTime and time > 0 and now >= beatAt then
		-- (And everybody's, as the last ten run out: but with a cocoon in your hands it's all there is to hear, twice
		-- over like a real one, and the view jumps with it.)
		local near_ = 1 - time / Config.Round.finalTime
		beatAt = now + 1 - near_ * 0.5
		if own then
			Sounds.play("beat", { pitch = 0.95 + near_ * 0.25, volume = 1 + near_ * 0.6 })
			task.delay(0.17, Sounds.play, "beat", { pitch = 1.15 + near_ * 0.25, volume = 0.8 + near_ * 0.5 })
			Effects.punch(0.3 + 0.35 * near_)
		else
			Sounds.play("beat", { pitch = 1 + near_ * 0.25, volume = 0.4 + near_ * 0.4 })
		end
	elseif danger > 0.3 and phase == "Fight" and now >= beatAt then
		-- (Or somebody's coming for it.)
		beatAt = now + 1.05 - danger * 0.45
		Sounds.play("beat", { pitch = 1 + danger * 0.15, volume = 0.25 + danger * 0.4 })
	end
	-- (Held down long enough: put it down.)
	local since = grabDown
	if since and own and now - since >= DROP_HOLD then
		grabDown, grabbing = nil, false
		press:FireServer("drop")
		knows = true
	end
	local slots = chips()
	local final = phase == "Fight" and time <= Config.Round.finalTime
	if (final or (phase == "Look" and time <= 3 and playing())) and math.ceil(time) ~= tickAt and time > 0 then
		Sounds.play("tick", { pitch = if final and time <= 3 then 1.25 else 1 })
		local call = if playing() then COUNT[math.ceil(time)] else nil
		if call and (final or call ~= "ten") then
			Caller.call(call)
		end
	end
	tickAt = math.ceil(time)
	Caller.step(now)
	Steady.run("The abilities", AbilityView.step, now, dt, serverNow, me, Plates.fighters(), final, carriedBy, gone)
	Steady.run("What they say", Banter.step, now)
	Steady.run("The name plates", Plates.update, me, close, final, nameOf, CocoonView.modelOf)
	-- (Ten seconds that build: the music winds up, the light deepens.)
	local build = if final then 1 - time / Config.Round.finalTime else 0
	Music.under = phase == "Fight" and mine("Out") == true
	Steady.run("The music", Music.step, if phase == "Break" then "wait" else "arena", dt, if final then 0.35 + 0.65 * build elseif phase == "Fight" and time <= Config.Round.rushTime then 0.2 else 0, if phase == "Look" then time else nil)
	if phase == "Break" then
		Music.prepare("arena") -- (the next fight's song is there before it's wanted)
	end
	Effects.finale(build)
	-- (Holding one through the last ten: the song sinks away under the heartbeat, and the light with it.)
	local alone = final and own ~= nil and time > 0
	if alone then
		Music.duck(0.62, 0.25)
	end
	if alone ~= hushed then
		hushed = alone
		Effects.gloom(if alone then 0.3 else 0)
	end
	if final and playing() and time <= 5 and not mine("Out") then
		-- (The last five: in and out with every tick, gold for whoever has one and red for whoever hasn't.)
		local tick = time - math.floor(time)
		Surround.glow("last", if own then Surround.GOOD else Surround.BAD, (0.3 + 0.5 * tick * tick) * (0.6 + 0.4 * build))
	end

	local out = mine("Out") == true
	outSince = if out then outSince or now else nil
	local power = mine("Power")
	local view = gear(now, dt, serverNow, camera)
	view.phase, view.left, view.playing, view.cocoons = phase, time, playing(), slots
	view.holding = if own then { rarity = own:GetAttribute("Rarity"), grip = own:GetAttribute("Grip") or 100, settled = own:GetAttribute("Settled") or 0 } else nil
	view.near = if close then close:GetAttribute("Rarity") else nil
	-- (The blow is seen before the words for it.)
	view.out = if outSince and now - outSince > 0.25 then math.max(0, Config.Health.out - (now - outSince)) else nil
	view.over = due ~= nil
	-- How they're getting on, by the look of it.
	Steady.run("How they move", Body.step, {
		now = now, at = at,
		eye = if camera and camera.CameraType ~= Enum.CameraType.Scriptable then camera.CFrame.LookVector else nil,
		rise = if r then r.AssemblyLinearVelocity.Y else nil,
		busy = own ~= nil or out or phase ~= "Fight" or not playing(),
		battle = {
			phase = tostring(phase), late = phase == "Fight" and time <= Config.Round.finalTime, playing = playing(),
			out = out, robbed = Tension.marked(now) ~= nil, won = if you then you.save.won else 0, swung = hitAt, foe = foe,
		},
	})
	-- Somebody new is told what might help, while they're on their feet.
	view.under = Herald.foot()
	view.unleash = if phase == "Fight" then Unleashed.view(player.Character, serverNow) else nil
	view.dropping = if own and grabDown then (now - (grabDown :: number)) / DROP_HOLD else 0
	view.first = you ~= nil and you.save.rides == 1
	view.old = you ~= nil and you.save.rides > Config.First.told
	view.guide = nil
	Steady.run("The guide", function()
		view.guide = Coach.step({
			now = now, dt = dt, phase = tostring(phase), left = time, touch = touch,
			save = if you then you.save else nil,
			playing = playing() and not out and not Doors.covered() and caught() == nil,
			root = rootOf(player.Character),
			weapon = view.weapon, swing = Hud.does(view.weapon),
			holding = own ~= nil, close = close, cocoons = cocoons(), fighters = Plates.fighters(), me = me,
			nameOf = nameOf, thief = Tension.marked(now),
			hunted = danger,
			shove = now - shoveAt >= C.shoveCooldown, boost = mine("BoostReady") == nil,
			abilities = view.abilities, unleash = view.unleash,
			lost = Body.how.lost,
		})
	end)
	view.teach = view.guide == nil and hitAt == -math.huge and phase == "Fight" and you ~= nil and First.learning(you.save) and foe(12)
	local extra = state:GetAttribute("Extra")
	view.extended = extra ~= nil
	view.extra = if you and phase == "Fight" and playing() and extra == nil and time >= Config.Extra.least then you.save.extra else nil
	view.power = if type(power) == "string" then { name = power, left = left("PowerEnds", serverNow) } else nil
	view.results, view.pay, view.again = results, pay, Home.againText()
	view.best, view.did, view.steal, view.told = best, did, steal, told
	view.toward = if results then Home.toward() else nil
	view.new = if results then Home.fresh(results) else nil
	view.staying = if results then staying() else nil
	view.ready, view.here = tonumber(state:GetAttribute("Ready")), tonumber(state:GetAttribute("Here"))
	view.votes, view.need = tonumber(state:GetAttribute("Votes")), tonumber(state:GetAttribute("Need"))
	view.voted = player:GetAttribute("Voted") == true
	view.surprise = surprise
	view.say, view.hunted, view.huntedSide, view.after = Tension.line(now) or ShowAway.line(), danger, dangerSide, Tension.after()
	view.named = ShowAway.naming()
	view.twist, view.round = state:GetAttribute("Twist"), state:GetAttribute("Number")
	view.storm = state:GetAttribute("Storm") == true
	view.rivals = tonumber(state:GetAttribute("Rivals"))
	view.comeback, view.trying = mine("Comeback"), mine("Trying")
	view.place = Room.MAPS[tostring(state:GetAttribute("Map"))]
	Steady.run("The screen", Hud.update, view, dt)
end

-- A hard knock never trips this player over: getting up again takes a second or two of their round.
-- (Only their own device can say so.)
local function sturdy(character: Model?)
	local humanoid = if character then character:WaitForChild("Humanoid", 10) else nil
	if humanoid and humanoid:IsA("Humanoid") then
		pcall(function()
			humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		end)
	end
end
player.CharacterAdded:Connect(sturdy)
task.spawn(sturdy, player.Character)

-- (After the camera has moved for this frame.)
RunService:BindToRenderStep("Game", Enum.RenderPriority.Camera.Value + 1, draw)
-- (After every character's own animation, before anything moves.)
RunService.Stepped:Connect(function(_: number, passed: number)
	local dt = math.min(passed, LONGEST)
	if Home.atHome() then
		Steady.run("The poses", Home.poses, os.clock())
		if Practice.on() and player.Character then
			Steady.run("The poses", Poses.step, player.Character, dt)
		end
	else
		local serverNow = Workspace:GetServerTimeNow()
		local done = state:GetAttribute("Phase") == "Results" and not Court.inDomain()
		for _, model in Plates.fighters() do
			-- (In ice, whatever they were doing stops where it was.)
			local iced = model:GetAttribute("Freeze")
			Steady.run("The poses", Poses.step, model, if type(iced) == "number" and iced > serverNow then 0 else dt * Effects.slow())
			if done and model:GetAttribute("Holding") ~= nil then
				Poses.cheer(model, os.clock())
			elseif model:GetAttribute("Asleep") == true then
				snore(model, os.clock())
			end
		end
		for _, c in AbilityView.copies do
			Poses.stride(c.model, os.clock())
		end
	end
	Steady.run("The poses", PokeView.poses, os.clock())
	Poses.tidy()
end)
