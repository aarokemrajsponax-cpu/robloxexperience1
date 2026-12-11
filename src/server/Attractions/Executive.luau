--!strict
-- (Build 115) The Executive Suite: THE HOURLY HEIST, run by the server (shared/Executive is the
-- plan: the places, the clues, the treasury, the toolkit, the reward figures).
--
--   Every hour, five minutes before the top of it, joining opens: a guest who goes in through the
--   Anteroom's lift is in tonight's heist (up to twenty a copy of the Suite; a second copy takes
--   the next twenty), and waits in the private lift lobby. Leaving the lobby gives the place up.
--   At the top of the hour joining closes and everyone in rides the lift down together; then:
--
--     descent    the doors close, the car "descends" (the screen's cinematic), the doors open
--     hall       the Grand Hall: a moment to gather, then the maze gate rises
--     maze       seven rooms, each with a clue to part of the vault's ten-digit code (made for this
--                heist only). Cameras fill a guest's detection meter while their light is on them
--                (out of it, it drains); full, an alarm: the level rises, two more guards come, it
--                calms after a while. Guards chase whoever they see and tag them back to the Grand
--                Hall. A clue found is everyone's (its digits on every screen), its reward its
--                finder's. The code at the vault door's keypads (checked here) opens it for all.
--     treasure   his treasury, each guest's own: every piece once a guest, paid as it's taken
--     toLift     "make for the lift"; then
--     surprise   the Executive, out of the lift (everyone held still, a cinematic), and a pulse
--                that slides everyone back into the Suite
--     showdown   four control points to take, then the master key from his desk to the lift. He
--                scans (wound up for two seconds, then everyone in the beam not behind furniture
--                is tagged back to the Suite's entrance), locks a quarter of the Suite now and then,
--                and calls his bodyguards in four waves of two, ninety seconds apart. How sharp he
--                is follows how the group is doing (Executive.difficulty), never the rewards.
--     won        his line, his run for the door; then
--     extract    the lift: each guest who walks in is paid the completion and the extraction, and
--                shown the results report on the way up (Gilt already paid; skipping it changes
--                nothing). Then home.
--   Out of time in the maze or the showdown, the heist ends there: everyone keeps what they were
--   paid and is shown what it was. (Build 133) A slow group gets help first: at half, seven tenths
--   and seventeen twentieths of the maze's time, if the code isn't complete, a tip from the inside
--   gives the digits of one clue nobody has found (shared/Executive.Tips; nobody is paid for it).
--
-- Every reward is paid as it's earned, once, under its own key in the guest's heist record, at the
-- house's payout scale and in full (Gilt.give through ctx.prize: outside boosts and the day's soft
-- cap, so the report's figures are exactly what was paid). Nothing a screen says decides anything:
-- positions are read from the server, the code is checked here, prompts are checked for distance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AttractionList = require(ReplicatedStorage.Shared.Attractions)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local HolidayGames = require(ReplicatedStorage.Shared.HolidayGames)
local Plan = require(ReplicatedStorage.Shared.Executive)
local ExecutiveBuild = require(script.Parent.ExecutiveBuild)
local Types = require(script.Parent.Types)
local Moments = require(script.Parent.Parent.Purchases.Moments)
local Perks = require(script.Parent.Parent.Purchases.Perks)

local okAnalytics, Analytics = pcall(function()
	return require(script.Parent.Parent.Analytics) :: any
end)
local function note(player: Player?, name: string, props: { [string]: any }?)
	if player and okAnalytics and Analytics and Analytics.custom then
		pcall(Analytics.custom, player, name, 1, props)
	end
end

local Executive = {}
local ID = "executive"
local SEC = Plan.Security
local R = Plan.Rewards
local T = Plan.Timing

---------------------------------------------------------------------------------------------------
-- Hooks (tests set their own)
---------------------------------------------------------------------------------------------------
-- The server's clock: seconds, the same every guest's screen reads (GetServerTimeNow).
Executive.now = function(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" and t > 0 then t else os.time()
end
-- How a guard, a bodyguard or the Executive walks toward `target` (a world position).
Executive.walk = function(actor: any, target: Vector3, speed: number, dt: number)
	local h = actor.humanoid
	if h then
		h.WalkSpeed = speed
		h:MoveTo(target)
		return
	end
	local root = actor.root
	local from = root.CFrame.Position
	local flat = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	local step = math.min(flat.Magnitude, speed * dt)
	local to = from + flat.Unit * step
	root.CFrame = CFrame.lookAt(to, to + flat.Unit)
end
-- The season the Suite is dressed for now (tests set their own).
Executive.seasonNow = function(): string?
	local t = os.date("!*t") :: any
	local house = Workspace:GetAttribute("Season")
	return Plan.seasonOf(HolidayGames.byCalendar(), t.month, if type(house) == "string" then house else nil)
end
-- Places a figure (teleports it): used when one is called in or sent back.
Executive.place = function(actor: any, at: Vector3)
	pcall(function()
		actor.model:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	end)
end

-- Security's armour, on a figure built by the staff rig: a helmet with a dark visor, a plate
-- carrier marked SECURITY front and back, shoulder and knee pads, a belt and a radio. No weapon of
-- any kind: the Suite's security never shoots (they notice, they chase, they escort). Every piece
-- is welded on, weightless and walked through, and never in the way of a sight line.
local ARMOUR = Color3.fromRGB(34, 38, 44)
local ARMOUR_DARK = Color3.fromRGB(20, 22, 26)
function Executive.armour(model: Model)
	for _, name in { "CoatTails", "Tie", "ShirtFront", "LapelKey", "LapelKeyBow" } do
		local old = model:FindFirstChild(name, true)
		if old then
			old:Destroy()
		end
	end
	local function on(partName: string, name: string, size: Vector3, offset: CFrame, colour: Color3, material: Enum.Material?): BasePart?
		local body = model:FindFirstChild(partName)
		if not body or not body:IsA("BasePart") then
			return nil
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = colour
		p.Material = material or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.Anchored = false
		p.CastShadow = true
		p.CFrame = body.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
		return p
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local hs = head.Size
		local helmet = on("Head", "Helmet", Vector3.new(hs.X * 1.18, hs.Y * 0.62, hs.Z * 1.22), CFrame.new(0, hs.Y * 0.32, -hs.Z * 0.02), ARMOUR_DARK)
		if helmet then
			local dome = Instance.new("SpecialMesh")
			dome.MeshType = Enum.MeshType.Sphere
			dome.Parent = helmet
		end
		on("Head", "HelmetBrim", Vector3.new(hs.X * 1.2, hs.Y * 0.08, hs.Z * 0.3), CFrame.new(0, hs.Y * 0.12, -hs.Z * 0.6), ARMOUR_DARK)
		local visor = on("Head", "Visor", Vector3.new(hs.X * 1.02, hs.Y * 0.26, hs.Z * 0.12), CFrame.new(0, hs.Y * 0.04, -hs.Z * 0.52), Color3.fromRGB(8, 10, 14), Enum.Material.Glass)
		if visor then
			visor.Reflectance = 0.35
			visor.Transparency = 0.08
		end
	end
	local torso = model:FindFirstChild("UpperTorso")
	if torso and torso:IsA("BasePart") then
		local ts = torso.Size
		local vest = on("UpperTorso", "Vest", Vector3.new(ts.X * 1.12, ts.Y * 0.92, ts.Z * 1.35), CFrame.new(0, -ts.Y * 0.02, 0), ARMOUR, Enum.Material.Fabric)
		if vest then
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local gui = Instance.new("SurfaceGui")
				gui.Name = "Mark" .. face.Name
				gui.Face = face
				gui.CanvasSize = Vector2.new(240, 120)
				gui.LightInfluence = 0.6
				local word = Instance.new("TextLabel")
				word.BackgroundTransparency = 1
				word.Position = UDim2.fromScale(0.08, 0.3)
				word.Size = UDim2.fromScale(0.84, 0.32)
				word.Font = Enum.Font.GothamBlack
				word.TextScaled = true
				word.TextColor3 = Color3.fromRGB(232, 226, 212)
				word.Text = "SECURITY"
				word.Parent = gui
				gui.Parent = vest
			end
		end
		on("UpperTorso", "Plate", Vector3.new(ts.X * 0.7, ts.Y * 0.5, ts.Z * 0.18), CFrame.new(0, ts.Y * 0.12, -ts.Z * 0.72), ARMOUR_DARK)
		on("UpperTorso", "Radio", Vector3.new(ts.X * 0.14, ts.Y * 0.24, ts.Z * 0.18), CFrame.new(-ts.X * 0.38, ts.Y * 0.32, -ts.Z * 0.74), Color3.fromRGB(12, 12, 14))
	end
	local lower = model:FindFirstChild("LowerTorso")
	if lower and lower:IsA("BasePart") then
		local ls = lower.Size
		on("LowerTorso", "Belt", Vector3.new(ls.X * 1.1, ls.Y * 0.32, ls.Z * 1.3), CFrame.new(0, ls.Y * 0.2, 0), ARMOUR_DARK)
	end
	for _, side in { "Left", "Right" } do
		local arm = model:FindFirstChild(side .. "UpperArm")
		if arm and arm:IsA("BasePart") then
			local a = arm.Size
			on(side .. "UpperArm", side .. "Shoulder", Vector3.new(a.X * 1.35, a.Y * 0.42, a.Z * 1.35), CFrame.new(0, a.Y * 0.28, 0), ARMOUR)
		end
		local shin = model:FindFirstChild(side .. "LowerLeg")
		if shin and shin:IsA("BasePart") then
			local l = shin.Size
			on(side .. "LowerLeg", side .. "Knee", Vector3.new(l.X * 1.25, l.Y * 0.32, l.Z * 0.45), CFrame.new(0, l.Y * 0.32, -l.Z * 0.45), ARMOUR_DARK)
		end
	end
end

-- How a figure is made (set by tests).
Executive.makeFigure = function(parent: Instance, name: string, at: CFrame, kind: string): (Model, BasePart, Humanoid?)
	local ok, staff = pcall(function()
		local Rig = require(script.Parent.Parent.Staff.Rig) :: any
		local spec = Rig.look(if kind == "boss" then "Concierge" else "Guard")
		spec.coat = if kind == "boss" then Color3.fromRGB(20, 22, 40) else Color3.fromRGB(20, 22, 26)
		local built = Rig.build(name, spec, at, parent)
		if kind ~= "boss" then
			pcall(Executive.armour, built.model)
		end
		return built
	end)
	if ok and staff then
		return staff.model, staff.root, staff.humanoid
	end
	local m = Instance.new("Model")
	m.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = if kind == "boss" then Vector3.new(3, 5, 2) else Vector3.new(2, 4, 1)
	root.Anchored = true
	root.CanCollide = false
	root.CFrame = at + Vector3.new(0, 3, 0)
	root.Color = if kind == "boss" then Color3.fromRGB(20, 22, 40) else Color3.fromRGB(14, 14, 16)
	root.Parent = m
	m.PrimaryPart = root
	m.Parent = parent
	return m, root, nil
end

---------------------------------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------------------------------
type Actor = {
	id: string,
	kind: string, -- "guard", "bodyguard", "boss"
	model: Model,
	root: BasePart,
	humanoid: Humanoid?,
	round: { Vector3 }?,
	index: number,
	facing: Vector3,
	chase: number?, -- the userId it's after
	chaseUntil: number,
	distractUntil: number,
	distractAt: Vector3,
	extra: boolean?, -- called by an alarm (goes again when it calms)
}

type Member = {
	userId: number,
	name: string,
	player: Player?,
	joinedAt: number,
	paid: { [string]: boolean },
	ledger: { [string]: number },
	total: number,
	meter: number,
	lastSeen: number,
	seenBy: string?,
	holdUntil: number,
	tags: number,
	showTags: number,
	mirrorLeft: number,
	alarms: number,
	clues: { [number]: boolean },
	stand: { [number]: number },
	treasures: { [string]: boolean },
	pointSecs: { [string]: number },
	points: number,
	keypadUntil: number,
	wrongCodes: number,
	ledgerUntil: number,
	decoyAt: number,
	compassRoom: string?,
	enteredMaze: boolean,
	active: boolean,
	evaded: number,
	scans: number,
	dodged: number,
	lastPos: Vector3?,
	extracted: boolean,
	done: boolean,
	homeAt: number?,
	results: { [string]: any }?,
	pushAt: number,
	skipped: boolean?,
	toolkit: { [string]: number },
	mazeTime: number?,
	near: { [string]: number }, -- since when they've stood within reach of each clue or treasure
}

type Inst = {
	k: number,
	origin: Vector3,
	built: ExecutiveBuild.Built?,
	phase: string, -- "idle", "waiting", "descent", "hall", "maze", "treasure", "toLift", "surprise", "showdown", "won", "extract"
	phaseEnds: number,
	event: number, -- the heist's start time (its id)
	members: { [number]: Member },
	count: number,
	code: string,
	clues: { [number]: { by: string, at: number } },
	valves: { [number]: number }, -- the cellar's valves: who turned each (userId)
	ledgerRight: number,
	alarm: number,
	alarmAt: number,
	guards: { Actor },
	serial: number,
	mazeAt: number,
	tips: number, -- (Build 133) how many tips from the inside this maze has had
	vaultAt: number,
	points: { [string]: { progress: number, taken: boolean, by: { [number]: number } } },
	key: { state: string, carrier: number?, at: Vector3 },
	boss: Actor?,
	bossGoal: Vector3,
	bossMoveAt: number,
	scan: { state: string, fireAt: number, dir: Vector3, from: Vector3 }?,
	nextScan: number,
	lock: { quarter: string, state: string, at: number, ends: number }?,
	nextLock: number,
	waves: number,
	nextWave: number,
	diff: number,
	diffAt: number,
	showAt: number,
	exitAt: number,
	rng: Random,
}

local instances: { [number]: Inst } = {}
local holder: Instance? = nil
local ctxRef: Types.Ctx? = nil
local anchored: { [Player]: boolean? } = {}

local function cfg(): { [string]: any }
	local c = ctxRef
	return if c then c.cfg(ID) else {}
end

local function scaled(base: number): number
	-- (Build 118: the payout scale times the Executive's own multiple, Config.Gilt.gameScale.)
	return Plan.scaled(base)
end

local function newInst(k: number): Inst
	return {
		k = k,
		origin = AttractionList.copyOrigin(ID, k),
		built = nil,
		phase = "idle",
		phaseEnds = 0,
		event = 0,
		members = {},
		count = 0,
		code = "0000000000",
		clues = {},
		valves = {},
		ledgerRight = 1,
		alarm = 0,
		alarmAt = 0,
		guards = {},
		serial = 0,
		mazeAt = 0,
		tips = 0,
		vaultAt = 0,
		points = {},
		key = { state = "locked", carrier = nil, at = Plan.KeyAt },
		boss = nil,
		bossGoal = Plan.BossSpots[1],
		bossMoveAt = 0,
		scan = nil,
		nextScan = 0,
		lock = nil,
		nextLock = 0,
		waves = 0,
		nextWave = 0,
		diff = 1,
		diffAt = 0,
		showAt = 0,
		exitAt = 0,
		rng = Random.new(),
	}
end

---------------------------------------------------------------------------------------------------
-- Little helpers
---------------------------------------------------------------------------------------------------
local function present(m: Member): Player?
	local p = m.player
	local c = ctxRef
	if p and p.Parent ~= nil and c and c.inside(p) == ID then
		return p
	end
	return nil
end

-- Where a guest stands, from their copy's origin.
local function posOf(inst: Inst, m: Member): Vector3?
	local p = present(m)
	local c = ctxRef
	if not p or not c then
		return nil
	end
	local root = c.rootOf(p)
	if not root then
		return nil
	end
	return root.CFrame.Position - inst.origin
end

local function send(player: Player?, message: { [string]: any })
	local c = ctxRef
	if player and c then
		c.send(player, message)
	end
end

local function sendAll(inst: Inst, message: { [string]: any })
	for _, m in inst.members do
		local p = present(m)
		if p then
			send(p, message)
		end
	end
end

local function hold(player: Player, on: boolean)
	local c = ctxRef
	local root = c and c.rootOf(player)
	if root then
		root.Anchored = on
	end
	anchored[player] = if on then true else nil
end

local function teleport(inst: Inst, m: Member, rel: Vector3, face: Vector3?)
	local p = present(m)
	local c = ctxRef
	if not p or not c then
		return
	end
	local at = inst.origin + rel + Vector3.new(0, 3, 0)
	local look = face or Vector3.new(0, 0, 1)
	c.moved(p, 1.5)
	c.teleport(p, CFrame.lookAt(at, at + look))
	m.lastPos = rel
end

-- Pays a reward once (by its key), at the payout scale, in full, never past the heist's cap.
local function pay(inst: Inst, m: Member, key: string, category: string, base: number): number
	if m.paid[key] or base <= 0 then
		return 0
	end
	local p = present(m)
	local c = ctxRef
	if not p or not c then
		return 0
	end
	local amount = math.min(scaled(base), scaled(R.cap) - m.total)
	if amount <= 0 then
		m.paid[key] = true
		return 0
	end
	m.paid[key] = true
	local paid = c.prize(p, amount, "The Executive Suite")
	m.ledger[category] = (m.ledger[category] or 0) + paid
	m.total += paid
	if paid > 0 then
		send(p, { op = "paid", key = key, category = category, gilt = paid, total = m.total })
	end
	return paid
end

local function page(data: any): { [string]: any }
	local c = ctxRef
	local p: { [string]: any } = if c then c.saved(data, ID) else {}
	if type(p.toolkit) ~= "table" then
		p.toolkit = {}
	end
	for _, t in Plan.Toolkit do
		local v = p.toolkit[t.id]
		p.toolkit[t.id] = if type(v) == "number" then math.clamp(math.floor(v), 0, #t.prices) else 0
	end
	-- (The gear bought before Build 115: each a first level of its tool, once.)
	if p.toolkitMigrated ~= true then
		p.toolkitMigrated = true
		if type(p.kit) == "table" then
			for old, new in Plan.OldGear do
				if p.kit[old] == true and p.toolkit[new] < 1 then
					p.toolkit[new] = 1
				end
			end
		end
	end
	p.heists = if type(p.heists) == "number" then p.heists else 0
	p.wins = if type(p.wins) == "number" then p.wins else 0
	p.bestHeist = if type(p.bestHeist) == "number" then p.bestHeist else 0
	return p
end
Executive.page = page

local function toolkitOf(player: Player): { [string]: number }
	local c = ctxRef
	local data = c and c.data(player)
	if not data then
		return {}
	end
	local out = {}
	for k, v in page(data).toolkit do
		out[k] = v
	end
	return out
end

local function eff(m: Member, id: string): number
	return Plan.toolEffect(id, m.toolkit[id] or 0)
end

---------------------------------------------------------------------------------------------------
-- The figures
---------------------------------------------------------------------------------------------------
local function spawnActor(inst: Inst, kind: string, at: Vector3, round: { Vector3 }?, extra: boolean?): Actor?
	local b = inst.built
	if not b then
		return nil
	end
	inst.serial += 1
	local name = (if kind == "boss" then "TheExecutive" elseif kind == "bodyguard" then "Bodyguard" else "Guard") .. inst.serial
	local ok, model, root, humanoid = pcall(Executive.makeFigure, b.actors, name, CFrame.new(inst.origin + at), kind)
	if not ok or not model then
		return nil
	end
	local a: Actor = {
		id = name,
		kind = kind,
		model = model :: Model,
		root = root :: BasePart,
		humanoid = humanoid,
		round = round,
		index = 1,
		facing = Vector3.new(0, 0, 1),
		chase = nil,
		chaseUntil = 0,
		distractUntil = 0,
		distractAt = Vector3.zero,
		extra = extra,
	}
	model:SetAttribute("HeistActor", kind)
	return a
end

local function actorPos(inst: Inst, a: Actor): Vector3
	local p = a.root.CFrame.Position - inst.origin
	return Vector3.new(p.X, 0, p.Z)
end

local function removeActor(a: Actor)
	pcall(function()
		a.model:Destroy()
	end)
end

local function clearActors(inst: Inst)
	for _, g in inst.guards do
		removeActor(g)
	end
	inst.guards = {}
	if inst.boss then
		removeActor(inst.boss)
		inst.boss = nil
	end
end

local function moveActor(inst: Inst, a: Actor, target: Vector3, speed: number, dt: number)
	local from = actorPos(inst, a)
	local d = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
	if d.Magnitude > 1e-3 then
		a.facing = d.Unit
	end
	Executive.walk(a, inst.origin + target, speed, dt)
end

---------------------------------------------------------------------------------------------------
-- Tags, alarms, clues
---------------------------------------------------------------------------------------------------
local function tag(inst: Inst, m: Member, why: string, by: Actor?)
	local p = present(m)
	if not p or m.holdUntil > Executive.now() or m.done then
		return
	end
	if m.mirrorLeft > 0 then
		m.mirrorLeft -= 1
		if by then
			by.chase = nil
			by.distractUntil = Executive.now() + 3
			by.distractAt = actorPos(inst, by)
		end
		send(p, { op = "shrugged", left = m.mirrorLeft })
		return
	end
	m.tags += 1
	local inSuite = inst.phase == "showdown"
	if inSuite then
		m.showTags += 1
		-- (Carrying the master key: it falls where they were.)
		if inst.key.state == "carried" and inst.key.carrier == m.userId then
			local at = posOf(inst, m) or Plan.KeyAt
			inst.key = { state = "dropped", carrier = nil, at = Vector3.new(at.X, 0, at.Z) }
			local b = inst.built
			if b then
				ExecutiveBuild.key(b, inst.origin, inst.key.at, true)
			end
			sendAll(inst, { op = "key", state = "dropped", by = m.name })
		end
	end
	m.meter = 0
	m.holdUntil = Executive.now() + SEC.tagHold
	for _, g in inst.guards do
		if g.chase == m.userId then
			g.chase = nil
		end
	end
	teleport(inst, m, if inSuite then Plan.SuiteEntry else Plan.HallCheckpoint, Vector3.new(0, 0, 1))
	hold(p, true)
	send(p, { op = "tagged", why = why, where = if inSuite then "suite" else "hall", tags = m.tags })
	note(p, "Heist tagged", { why = why, phase = inst.phase })
end

local function raiseAlarm(inst: Inst, m: Member)
	local now = Executive.now()
	m.alarms += 1
	m.meter = SEC.afterAlarm
	inst.alarmAt = now
	if inst.alarm < 3 then
		inst.alarm += 1
		-- Two more guards down the corridor (never past the most).
		for i = 1, 2 do
			if #inst.guards < Plan.MAX_MAZE_GUARDS then
				local round = Plan.GuardRounds.corridor
				local g = spawnActor(inst, "guard", if i == 1 then Vector3.new(0, 0, -276) else Vector3.new(0, 0, -40), round, true)
				if g then
					g.index = if i == 1 then 2 else 1
					table.insert(inst.guards, g)
				end
			end
		end
	end
	sendAll(inst, { op = "alarm", level = inst.alarm, by = m.name, calmsAt = now + SEC.alarmDecay })
	note(present(m), "Heist alarm", { level = inst.alarm })
end

local function codeReady(inst: Inst): boolean
	for n = 1, #Plan.Clues do
		if not inst.clues[n] then
			return false
		end
	end
	return true
end

local function foundSet(inst: Inst): { [number]: boolean }
	local f = {}
	for i in inst.clues do
		f[i] = true
	end
	return f
end

local function clueFound(inst: Inst, n: number, finders: { Member }, by: string?)
	if inst.clues[n] then
		return
	end
	local names = {}
	for _, m in finders do
		table.insert(names, m.name)
	end
	inst.clues[n] = { by = by or table.concat(names, " & "), at = Executive.now() }
	for _, m in finders do
		m.clues[n] = true
		m.active = true
		pay(inst, m, "clue" .. n, "maze", R.clue)
	end
	local b = inst.built
	if b then
		ExecutiveBuild.clueLit(b, n)
	end
	sendAll(inst, { op = "clue", n = n, digits = Plan.digitsOf(inst.code, n), by = inst.clues[n].by, tip = by ~= nil, ready = codeReady(inst), partial = Plan.partial(inst.code, foundSet(inst)) })
end

-- (Build 133) A tip from the inside, when its share of the maze's time has gone (shared/Executive.Tips).
local function tipStep(inst: Inst, now: number)
	local nextAt = Plan.Tips[inst.tips + 1]
	if not nextAt or now < inst.mazeAt + T.maze * nextAt then
		return
	end
	inst.tips += 1
	local n = Plan.tipClue(inst.clues)
	if n then
		clueFound(inst, n, {}, Plan.TIP_BY)
		note(nil, "Heist tip", { clue = n })
	end
end


---------------------------------------------------------------------------------------------------
-- The phases
---------------------------------------------------------------------------------------------------
local function setPhase(inst: Inst, phase: string, seconds: number)
	inst.phase = phase
	inst.phaseEnds = Executive.now() + seconds
	local b = inst.built
	if b then
		ExecutiveBuild.phase(b, phase)
	end
	sendAll(inst, { op = "phase", phase = phase, ends = inst.phaseEnds })
end

local function prepare(inst: Inst, start: number)
	clearActors(inst)
	inst.phase = "waiting"
	inst.phaseEnds = start
	inst.event = start
	inst.members = {}
	inst.count = 0
	inst.rng = Random.new(math.floor(start) + inst.k * 7919 + math.floor(os.clock() * 1000) % 100000)
	inst.code = Plan.makeCode(inst.rng)
	inst.clues = {}
	inst.valves = {}
	inst.ledgerRight = inst.rng:NextInteger(1, 6)
	inst.alarm = 0
	inst.alarmAt = 0
	inst.mazeAt = 0
	inst.tips = 0
	inst.vaultAt = 0
	inst.points = {}
	for _, pt in Plan.Points do
		inst.points[pt.id] = { progress = 0, taken = false, by = {} }
	end
	inst.key = { state = "locked", carrier = nil, at = Plan.KeyAt }
	inst.scan = nil
	inst.lock = nil
	inst.waves = 0
	inst.diff = 1
	local b = inst.built
	if b then
		ExecutiveBuild.reset(b, inst.origin)
		pcall(ExecutiveBuild.season, b, inst.origin, Executive.seasonNow())
	end
end
Executive.prepare = prepare

local function memberFor(inst: Inst, player: Player): Member
	local m: Member = {
		userId = player.UserId,
		name = player.DisplayName,
		player = player,
		joinedAt = Executive.now(),
		paid = {},
		ledger = { maze = 0, treasure = 0, showdown = 0, extract = 0 },
		total = 0,
		meter = 0,
		lastSeen = -math.huge,
		seenBy = nil,
		holdUntil = 0,
		tags = 0,
		showTags = 0,
		mirrorLeft = 0,
		alarms = 0,
		clues = {},
		stand = {},
		treasures = {},
		pointSecs = {},
		points = 0,
		keypadUntil = 0,
		wrongCodes = 0,
		ledgerUntil = 0,
		decoyAt = -math.huge,
		compassRoom = nil,
		enteredMaze = false,
		active = false,
		evaded = 0,
		scans = 0,
		dodged = 0,
		lastPos = nil,
		extracted = false,
		done = false,
		homeAt = nil,
		results = nil,
		pushAt = 0,
		toolkit = toolkitOf(player),
		mazeTime = nil,
		near = {},
	}
	m.mirrorLeft = math.floor(Plan.toolEffect("mirror", m.toolkit.mirror or 0))
	return m
end

local function beginDescent(inst: Inst)
	setPhase(inst, "descent", T.descent)
	local i = 0
	for _, m in inst.members do
		local p = present(m)
		if p then
			i += 1
			teleport(inst, m, Plan.CarSpots[((i - 1) % #Plan.CarSpots) + 1], Vector3.new(0, 0, 1))
			hold(p, true)
			local c = ctxRef
			local data = c and c.data(p)
			local done = if data then page(data).heists else 0
			send(p, { op = "descent", seconds = T.descent, guests = inst.count, skippable = done >= (tonumber(cfg().skipRideAfter) or 1) })
		end
	end
end

local function beginHall(inst: Inst)
	setPhase(inst, "hall", T.hall)
	for _, m in inst.members do
		local p = present(m)
		if p then
			hold(p, false)
		end
	end
end

local function beginMaze(inst: Inst)
	setPhase(inst, "maze", T.maze)
	inst.mazeAt = Executive.now()
	inst.tips = 0
	for room, round in Plan.GuardRounds do
		if room ~= "corridor" then
			local g = spawnActor(inst, "guard", round[1], round)
			if g then
				g.index = 2
				table.insert(inst.guards, g)
			end
		end
	end
	sendAll(inst, { op = "maze", ends = inst.phaseEnds })
end

local function openVault(inst: Inst, by: Member)
	local now = Executive.now()
	inst.vaultAt = now
	local mazeTime = now - inst.mazeAt
	clearActors(inst)
	for _, m in inst.members do
		if present(m) then
			m.mazeTime = mazeTime
			if m.enteredMaze then
				m.active = true
				pay(inst, m, "vault", "maze", R.vault)
				if m.alarms == 0 then
					pay(inst, m, "quiet", "maze", R.quiet)
				end
				pay(inst, m, "mazeFast", "maze", Plan.fastBonus(R.mazeFast, mazeTime, R.mazeFastFrom, R.mazeFastTo))
			end
		end
	end
	setPhase(inst, "treasure", T.treasure)
	sendAll(inst, { op = "vault", by = by.name, treasureEnds = inst.phaseEnds, most = Plan.treasureMost() })
end

local function finish(inst: Inst, m: Member, outcome: string)
	if m.done then
		return
	end
	m.done = true
	local p = present(m)
	local now = Executive.now()
	local clues, treasures = 0, 0
	for _ in m.clues do
		clues += 1
	end
	for _ in m.treasures do
		treasures += 1
	end
	local digits = 0
	for n in m.clues do
		digits += Plan.Clues[n].digits
	end
	local objectives = m.points + (if m.paid.key then 1 else 0) + (if m.extracted then 1 else 0)
	local grade, gradeName = Plan.rating(m.total, Plan.scale())
	m.results = {
		op = "results",
		outcome = outcome,
		ledger = { maze = m.ledger.maze, treasure = m.ledger.treasure, showdown = m.ledger.showdown, extract = m.ledger.extract },
		total = m.total,
		rating = grade,
		ratingName = gradeName,
		stats = {
			eventTime = math.floor(now - inst.event),
			mazeTime = if m.mazeTime then math.floor(m.mazeTime) else nil,
			clues = clues,
			digits = digits,
			treasures = treasures,
			treasuresOf = #Plan.Treasures,
			alarms = m.alarms,
			tagged = m.tags,
			evaded = m.evaded,
			objectives = objectives,
			objectivesOf = #Plan.Points + 2,
			scans = m.scans,
			dodged = m.dodged,
			challenges = (if m.paid.quiet then 1 else 0) + (if m.paid.untagged then 1 else 0) + (if (m.paid.mazeFast and (m.ledger.maze > 0)) then 1 else 0),
		},
	}
	m.homeAt = now + T.results
	if p then
		hold(p, true)
		send(p, m.results :: any)
		local c = ctxRef
		local data = c and c.data(p)
		if data and c then
			local pg = page(data)
			pg.heists += 1
			if outcome == "complete" then
				pg.wins += 1
			end
			if m.total > pg.bestHeist then
				pg.bestHeist = m.total
			end
			c.tally(p, "executiveVisits", 1)
		end
		note(p, "Heist finished", { outcome = outcome, total = m.total })
	end
end
Executive.finish = finish

local function endEvent(inst: Inst, outcome: string)
	for _, m in inst.members do
		if not m.done then
			finish(inst, m, outcome)
		end
	end
	clearActors(inst)
	setPhase(inst, "ending", T.results + 2)
end

local function startShowdown(inst: Inst)
	local now = Executive.now()
	setPhase(inst, "showdown", T.showdown)
	inst.showAt = now
	inst.nextScan = now + Plan.SCAN_GAP
	inst.nextLock = now + 30
	inst.nextWave = now + 10
	inst.waves = 0
	inst.diff = 1
	inst.diffAt = now + 20
	local boss = inst.boss
	if boss then
		boss.round = nil
	end
	sendAll(inst, { op = "showdown", ends = inst.phaseEnds, line = Plan.Lines.showdown })
end

local function surprise(inst: Inst)
	setPhase(inst, "surprise", T.surprise)
	if not inst.boss then
		inst.boss = spawnActor(inst, "boss", Plan.LiftCall + Vector3.new(0, 0, 4))
	end
	for _, m in inst.members do
		local p = present(m)
		if p then
			hold(p, true)
		end
	end
	sendAll(inst, { op = "surprise", line = Plan.Lines.surprise, seconds = T.surprise })
end

local function afterSurprise(inst: Inst)
	-- The pulse: everyone slid back into the Suite, round its middle.
	local n, i = 0, 0
	for _, m in inst.members do
		if present(m) then
			n += 1
		end
	end
	for _, m in inst.members do
		local p = present(m)
		if p then
			i += 1
			local a = (i / math.max(1, n)) * math.pi * 2
			teleport(inst, m, Vector3.new(math.cos(a) * 20, 0, 40 + math.sin(a) * 14), Vector3.new(0, 0, 1))
			hold(p, false)
		end
	end
	startShowdown(inst)
end

local function win(inst: Inst, by: Member?)
	local now = Executive.now()
	local showTime = now - inst.showAt
	if by then
		pay(inst, by, "key", "showdown", R.key)
		by.active = true
	end
	for _, m in inst.members do
		if present(m) and not m.done then
			if m.showTags == 0 and m.active then
				pay(inst, m, "untagged", "showdown", R.untagged)
			end
			if m.active then
				pay(inst, m, "showdownFast", "showdown", Plan.fastBonus(R.showdownFast, showTime, R.showFastFrom, R.showFastTo))
			end
		end
	end
	for _, g in inst.guards do
		removeActor(g)
	end
	inst.guards = {}
	inst.exitAt = now + T.exitRun
	setPhase(inst, "won", T.exitRun)
	local b = inst.built
	if b then
		ExecutiveBuild.door(b, "lift", false)
	end
	sendAll(inst, { op = "won", line = Plan.Lines.beaten, exit = Plan.Lines.exit, by = if by then by.name else nil })
end

local function extract(inst: Inst, m: Member)
	if m.extracted or m.done then
		return
	end
	m.extracted = true
	local p = present(m)
	pay(inst, m, "complete", "extract", if m.active then R.complete else math.floor(R.complete * R.idleComplete))
	pay(inst, m, "extract", "extract", R.extract)
	-- (Took part and got out: never less than the least a heist pays.)
	if m.active and m.total < scaled(R.least) then
		local short = scaled(R.least) - m.total
		if m.paid.least ~= true and short > 0 then
			local p_ = present(m)
			local c = ctxRef
			if p_ and c then
				m.paid.least = true
				local paid = c.prize(p_, short, "The Executive Suite")
				m.ledger.extract += paid
				m.total += paid
				send(p_, { op = "paid", key = "least", category = "extract", gilt = paid, total = m.total })
			end
		end
	end
	if p then
		local c = ctxRef
		if c then
			c.award(p, "executiveBoss")
			c.tally(p, "executiveWins", 1)
			c.tally(p, "executiveExtractions", 1)
			c.progress(p, "executiveWin", 1)
			local grade = Plan.rating(m.total, Plan.scale())
			if grade == "S" then
				c.herald(p, { kind = "executive", title = "The Executive Suite, robbed", line = "took " .. Fortune.format(m.total) .. " Gilt out of the Executive Suite", glyph = "🕴️", worth = m.total })
			end
		end
	end
	finish(inst, m, "complete")
end

---------------------------------------------------------------------------------------------------
-- The heist, step by step
---------------------------------------------------------------------------------------------------

-- (A prompt held on a screen is checked here too: a clue or a piece of treasure is only theirs
-- once they've stood within reach of it for most of its hold. Nothing a screen says is enough.)
local REACH = 12
local function noteNear(m: Member, key: string, p: Vector3, at: Vector3, now: number)
	if Vector3.new(p.X - at.X, 0, p.Z - at.Z).Magnitude <= REACH then
		if not m.near[key] then
			m.near[key] = now
		end
	else
		m.near[key] = nil
	end
end
local function nearFor(m: Member, key: string): number
	local since = m.near[key]
	return if since then Executive.now() - since else 0
end

local function cameraSees(m: Member, p: Vector3, room: string?, t: number): boolean
	for _, cam in Plan.Cameras do
		if cam.room == room then
			local look = Plan.cameraLook(cam, t)
			if Plan.inSight(cam.at, look, SEC.cameraRange, SEC.cameraAngle, p) and Plan.clear(cam.at, p, Plan.Walls) then
				return true
			end
		end
	end
	return false
end

local function mazeStep(inst: Inst, dt: number)
	local now = Executive.now()
	-- The guests: their meters, the laser gates, the raised plinth and the ticker.
	for _, m in inst.members do
		local p = posOf(inst, m)
		local player = present(m)
		if p and player and not m.done then
			local held = m.holdUntil > now
			if not held and anchored[player] then
				hold(player, false)
			end
			local room = Plan.where(p)
			if room and (room == "corridor" or Plan.roomById[room]) then
				m.enteredMaze = true
			end
			if not held and room and (room == "corridor" or Plan.roomById[room]) then
				local seen = cameraSees(m, p, room, now)
				if seen then
					m.lastSeen = now
					m.meter += dt / (SEC.noticeSeconds * eff(m, "veil"))
				else
					m.meter = math.max(0, m.meter - SEC.drain * eff(m, "recovery") * dt)
				end
				-- The laser gates: crossing one while it's on.
				local last = m.lastPos
				if last and math.abs(p.X) <= 12 then
					for _, g in Plan.LaserGates do
						if (last.Z - g.z) * (p.Z - g.z) < 0 and Plan.gateOn(g, now) then
							m.meter += SEC.gateHit
							send(player, { op = "laser" })
						end
					end
				end
				if m.meter >= 1 then
					raiseAlarm(inst, m)
				end
				-- The stand clues.
				for n, c in Plan.Clues do
					if c.kind == "stand" and not inst.clues[n] and room == c.room then
						local flat = Vector3.new(p.X - c.at.X, 0, p.Z - c.at.Z).Magnitude
						local high = c.minY == nil or p.Y >= (c.minY :: number) + 1
						if flat <= (c.radius or 4) and high then
							m.stand[n] = (m.stand[n] or 0) + dt
							if m.stand[n] >= (c.seconds or 2) then
								clueFound(inst, n, { m })
							end
						else
							m.stand[n] = 0
						end
					end
				end
				-- The Clue Compass: a room just entered.
				if room ~= m.compassRoom then
					m.compassRoom = room
					if (m.toolkit.compass or 0) > 0 and Plan.roomById[room] then
						send(player, { op = "compass", room = room, seconds = eff(m, "compass") })
					end
				end
			end
			m.lastPos = p
			for n, c in Plan.Clues do
				if c.kind == "hold" or c.kind == "hack" then
					noteNear(m, "clue" .. n, p, c.at, now)
				end
			end
			-- What their screen shows of it (often while it moves).
			local wantMeter = math.floor(m.meter * 40)
			if wantMeter ~= (m :: any).sentMeter then
				(m :: any).sentMeter = wantMeter
				send(player, { op = "meter", value = math.clamp(m.meter, 0, 1), seen = m.lastSeen >= now - 0.2 })
			end
		end
	end
	-- The alarm calms.
	if inst.alarm > 0 and now - inst.alarmAt >= SEC.alarmDecay then
		inst.alarm -= 1
		inst.alarmAt = now
		local gone = 0
		for i = #inst.guards, 1, -1 do
			local g = inst.guards[i]
			if g.extra and gone < 2 then
				removeActor(g)
				table.remove(inst.guards, i)
				gone += 1
			end
		end
		sendAll(inst, { op = "alarm", level = inst.alarm, calmsAt = if inst.alarm > 0 then now + SEC.alarmDecay else nil })
	end
	-- The guards.
	for _, g in inst.guards do
		local gp = actorPos(inst, g)
		if g.distractUntil > now then
			moveActor(inst, g, g.distractAt, SEC.guardSpeed, dt)
		else
			-- Whom it sees.
			local target: Member? = nil
			local best = math.huge
			for _, m in inst.members do
				local p = posOf(inst, m)
				if p and not m.done and m.holdUntil <= now and Plan.inMaze(p) then
					local d = (Vector3.new(p.X, 0, p.Z) - gp).Magnitude
					if d < best and Plan.inSight(gp, g.facing, SEC.guardRange, SEC.guardAngle, p) and Plan.clear(gp, p, Plan.Walls) then
						best = d
						target = m
					end
				end
			end
			if target then
				if g.chase ~= target.userId then
					send(present(target), { op = "spotted" })
				end
				g.chase = target.userId
				g.chaseUntil = now + SEC.chaseFor
			end
			local chased = if g.chase then inst.members[g.chase] else nil
			local cp = if chased then posOf(inst, chased) else nil
			if chased and cp and now <= g.chaseUntil and chased.holdUntil <= now then
				moveActor(inst, g, cp, SEC.chaseSpeed, dt)
				if (Vector3.new(cp.X, 0, cp.Z) - gp).Magnitude <= SEC.tagRange then
					tag(inst, chased, "guard", g)
				end
			else
				if chased and now > g.chaseUntil then
					chased.evaded += 1
					send(present(chased), { op = "evaded" })
				end
				g.chase = nil
				local round = g.round
				if round and #round > 0 then
					local goal = round[g.index]
					if (Vector3.new(goal.X, 0, goal.Z) - gp).Magnitude < 3 then
						g.index = (g.index % #round) + 1
						goal = round[g.index]
					end
					moveActor(inst, g, goal, SEC.guardSpeed, dt)
				end
			end
		end
	end
end

local function bossLook(inst: Inst): Vector3
	local boss = inst.boss
	return if boss then actorPos(inst, boss) else Plan.BossSpots[1]
end

local function presentCount(inst: Inst): number
	local n = 0
	for _, m in inst.members do
		if present(m) and not m.done then
			n += 1
		end
	end
	return n
end

local function showdownStep(inst: Inst, dt: number)
	local now = Executive.now()
	local boss = inst.boss
	local bp = bossLook(inst)
	for _, m in inst.members do
		local player = present(m)
		if player and m.holdUntil <= now and anchored[player] and not m.done then
			hold(player, false)
		end
	end
	-- The control points.
	local taken = 0
	for _, pt in Plan.Points do
		local st = inst.points[pt.id]
		if st.taken then
			taken += 1
		else
			local locked = inst.lock ~= nil and inst.lock.state == "locked" and inst.lock.quarter == Plan.quarterOf(pt.at)
			local inside: { Member } = {}
			if not locked then
				for _, m in inst.members do
					local p = posOf(inst, m)
					if p and not m.done and m.holdUntil <= now and (Vector3.new(p.X, 0, p.Z) - pt.at).Magnitude <= pt.radius then
						table.insert(inside, m)
					end
				end
			end
			if #inside > 0 then
				local rate = math.min(2.5, 1 + 0.5 * (#inside - 1)) / Plan.CAPTURE_SECONDS
				st.progress = math.min(1, st.progress + rate * dt)
				for _, m in inside do
					st.by[m.userId] = (st.by[m.userId] or 0) + dt
					m.active = true
				end
				if st.progress >= 1 then
					st.taken = true
					taken += 1
					for uid, secs in st.by do
						local m = inst.members[uid]
						if m and secs >= 2 then
							m.points += 1
							pay(inst, m, "point" .. pt.id, "showdown", R.point)
						end
					end
					local b = inst.built
					if b then
						ExecutiveBuild.pointTaken(b, pt.id)
					end
					sendAll(inst, { op = "point", id = pt.id, name = pt.name, taken = taken })
				end
			elseif not locked then
				st.progress = math.max(0, st.progress - 0.04 * dt)
			end
		end
	end
	-- All four: the master key on his desk.
	if taken >= #Plan.Points and inst.key.state == "locked" then
		inst.key = { state = "desk", carrier = nil, at = Plan.KeyAt }
		local b = inst.built
		if b then
			ExecutiveBuild.key(b, inst.origin, Plan.KeyAt, true)
		end
		sendAll(inst, { op = "key", state = "desk" })
	end
	-- The key's carrier at the lift: done.
	if inst.key.state == "carried" and inst.key.carrier then
		local m = inst.members[inst.key.carrier]
		local p = if m then posOf(inst, m) else nil
		if m and p and (Vector3.new(p.X, 0, p.Z) - Plan.LiftCall).Magnitude <= 7 then
			inst.key.state = "delivered"
			win(inst, m)
			return
		elseif not m or not p then
			inst.key = { state = "dropped", carrier = nil, at = inst.key.at }
			local b = inst.built
			if b then
				ExecutiveBuild.key(b, inst.origin, inst.key.at, true)
			end
		elseif p then
			inst.key.at = Vector3.new(p.X, 0, p.Z)
		end
	end
	-- How sharp he is: from how the group is doing.
	if now >= inst.diffAt then
		inst.diffAt = now + 20
		local elapsed = math.max(1, now - inst.showAt)
		local partial = taken
		for _, pt in Plan.Points do
			if not inst.points[pt.id].taken then
				partial += inst.points[pt.id].progress
			end
		end
		local pace = math.clamp(partial / math.max(0.5, elapsed / 75), 0, 1)
		local n = math.max(1, presentCount(inst))
		local tags, scans, dodged = 0, 0, 0
		for _, m in inst.members do
			tags += m.showTags
			scans += m.scans
			dodged += m.dodged
		end
		local clean = 1 - math.clamp(tags / n / 3, 0, 1)
		local dodging = if scans > 0 then dodged / scans else 0.5
		inst.diff = Plan.difficulty(0.5 * pace + 0.3 * clean + 0.2 * dodging)
	end
	-- His scans: wound up for all to see, then everyone in the beam not behind cover is tagged.
	if boss then
		local sc = inst.scan
		if not sc and now >= inst.nextScan then
			-- Toward the middle of the guests.
			local sum, n = Vector3.zero, 0
			for _, m in inst.members do
				local p = posOf(inst, m)
				if p and not m.done then
					sum += Vector3.new(p.X, 0, p.Z)
					n += 1
				end
			end
			local aim = if n > 0 then sum / n - bp else Vector3.new(0, 0, -1)
			if aim.Magnitude < 1e-3 then
				aim = Vector3.new(0, 0, -1)
			end
			inst.scan = { state = "windup", fireAt = now + Plan.SCAN_WINDUP, dir = aim.Unit, from = bp }
			sendAll(inst, { op = "scan", state = "windup", from = bp, dir = aim.Unit, fireAt = now + Plan.SCAN_WINDUP, range = Plan.SCAN_RANGE, angle = Plan.SCAN_ANGLE })
		elseif sc and now >= sc.fireAt then
			for _, m in inst.members do
				local p = posOf(inst, m)
				if p and not m.done and m.holdUntil <= now then
					if Plan.inSight(sc.from, sc.dir, Plan.SCAN_RANGE, Plan.SCAN_ANGLE, p) then
						m.scans += 1
						if Plan.covered(sc.from, p) then
							m.dodged += 1
						else
							tag(inst, m, "scan", nil)
						end
					end
				end
			end
			inst.scan = nil
			inst.nextScan = now + Plan.SCAN_GAP / inst.diff
			sendAll(inst, { op = "scan", state = "fired" })
		end
	end
	-- Lockdowns: a quarter warned, then shut for a while (its point can't be taken meanwhile).
	local lk = inst.lock
	if not lk and now >= inst.nextLock then
		local open = {}
		for _, pt in Plan.Points do
			if not inst.points[pt.id].taken then
				table.insert(open, Plan.quarterOf(pt.at))
			end
		end
		if #open > 0 then
			local q = open[inst.rng:NextInteger(1, #open)]
			inst.lock = { quarter = q, state = "warn", at = now + Plan.LOCKDOWN_WARN, ends = now + Plan.LOCKDOWN_WARN + Plan.LOCKDOWN_SECONDS }
			sendAll(inst, { op = "lockdown", state = "warn", quarter = q, at = now + Plan.LOCKDOWN_WARN })
		end
		inst.nextLock = now + Plan.LOCKDOWN_GAP / inst.diff
	elseif lk then
		if lk.state == "warn" and now >= lk.at then
			lk.state = "locked"
			local b = inst.built
			if b then
				ExecutiveBuild.lockdown(b, lk.quarter, true)
			end
			sendAll(inst, { op = "lockdown", state = "locked", quarter = lk.quarter, ends = lk.ends })
		elseif lk.state == "locked" and now >= lk.ends then
			local b = inst.built
			if b then
				ExecutiveBuild.lockdown(b, lk.quarter, false)
			end
			sendAll(inst, { op = "lockdown", state = "open", quarter = lk.quarter })
			inst.lock = nil
		end
	end
	-- His bodyguards: four waves of two, ninety seconds apart.
	if inst.waves < Plan.WAVES and now >= inst.nextWave then
		inst.waves += 1
		inst.nextWave = now + Plan.WAVE_GAP
		for i = 1, Plan.WAVE_SIZE do
			local door = Plan.GuardDoors[((inst.waves * Plan.WAVE_SIZE + i) % #Plan.GuardDoors) + 1]
			local g = spawnActor(inst, "bodyguard", door)
			if g then
				table.insert(inst.guards, g)
			end
		end
		sendAll(inst, { op = "wave", n = inst.waves, of = Plan.WAVES, line = Plan.Lines.wave })
	end
	local guardSpeed = math.min(18, Plan.BODYGUARD_SPEED * inst.diff)
	for _, g in inst.guards do
		local gp = actorPos(inst, g)
		if g.distractUntil > now then
			moveActor(inst, g, g.distractAt, guardSpeed, dt)
		else
			local target: Member? = nil
			local best = math.huge
			for _, m in inst.members do
				local p = posOf(inst, m)
				if p and not m.done and m.holdUntil <= now and Plan.inBox(p, Plan.Suite) then
					local d = (Vector3.new(p.X, 0, p.Z) - gp).Magnitude
					if d < best and d <= 46 and Plan.clear(gp, p, Plan.Cover) then
						best = d
						target = m
					end
				end
			end
			local tp = if target then posOf(inst, target) else nil
			if target and tp then
				moveActor(inst, g, tp, guardSpeed, dt)
				if best <= SEC.tagRange then
					tag(inst, target, "bodyguard", g)
				end
			else
				local goal = Plan.Points[(g.index % #Plan.Points) + 1].at
				if (goal - gp).Magnitude < 4 then
					g.index += 1
				end
				moveActor(inst, g, goal, guardSpeed * 0.7, dt)
			end
		end
	end
	-- Him: after the key's carrier, else about the Suite.
	if boss then
		local carrier = if inst.key.state == "carried" and inst.key.carrier then inst.members[inst.key.carrier] else nil
		local cp = if carrier then posOf(inst, carrier) else nil
		if carrier and cp then
			moveActor(inst, boss, cp, math.min(17, 13 * inst.diff), dt)
			if (Vector3.new(cp.X, 0, cp.Z) - bp).Magnitude <= SEC.tagRange + 0.5 then
				tag(inst, carrier, "executive", nil)
			end
		else
			if now >= inst.bossMoveAt then
				inst.bossMoveAt = now + 6
				inst.bossGoal = Plan.BossSpots[inst.rng:NextInteger(1, #Plan.BossSpots)]
			end
			if not inst.scan then
				moveActor(inst, boss, inst.bossGoal, 11, dt)
			end
		end
	end
end

local function phaseStep(inst: Inst, dt: number)
	local now = Executive.now()
	local ph = inst.phase
	if ph == "waiting" then
		if now >= inst.event then
			if presentCount(inst) > 0 then
				beginDescent(inst)
			else
				inst.phase = "idle"
			end
		end
	elseif ph == "descent" then
		if now >= inst.phaseEnds then
			beginHall(inst)
		end
	elseif ph == "hall" then
		if now >= inst.phaseEnds then
			beginMaze(inst)
		end
	elseif ph == "maze" then
		mazeStep(inst, dt)
		if inst.phase == "maze" then
			tipStep(inst, now)
		end
		if inst.phase == "maze" and now >= inst.phaseEnds then
			endEvent(inst, "failed")
		end
	elseif ph == "treasure" then
		for _, m in inst.members do
			local player = present(m)
			if player and m.holdUntil <= now and anchored[player] and not m.done then
				hold(player, false)
			end
			local p = posOf(inst, m)
			if p and not m.done then
				for _, t in Plan.Treasures do
					noteNear(m, "t:" .. t.id, p, t.at, now)
				end
			end
		end
		if now >= inst.phaseEnds then
			setPhase(inst, "toLift", T.toLift)
			sendAll(inst, { op = "toLift", ends = inst.phaseEnds })
		end
	elseif ph == "toLift" then
		local n, near = 0, 0
		for _, m in inst.members do
			local p = posOf(inst, m)
			if p and not m.done then
				n += 1
				if (Vector3.new(p.X, 0, p.Z) - Plan.LiftCall).Magnitude <= 26 then
					near += 1
				end
			end
		end
		if now >= inst.phaseEnds or (n > 0 and near * 2 >= n) then
			surprise(inst)
		end
	elseif ph == "surprise" then
		if now >= inst.phaseEnds then
			afterSurprise(inst)
		end
	elseif ph == "showdown" then
		showdownStep(inst, dt)
		if inst.phase == "showdown" and now >= inst.phaseEnds then
			sendAll(inst, { op = "escaped", line = Plan.Lines.escaped })
			endEvent(inst, "escaped")
		end
	elseif ph == "won" then
		local boss = inst.boss
		if boss then
			moveActor(inst, boss, Plan.ExitDoor, 26, dt)
		end
		if now >= inst.phaseEnds then
			if boss then
				removeActor(boss)
				inst.boss = nil
			end
			setPhase(inst, "extract", T.extract)
			sendAll(inst, { op = "extract", ends = inst.phaseEnds })
		end
	elseif ph == "extract" then
		for _, m in inst.members do
			local p = posOf(inst, m)
			if p and not m.done and Plan.inBox(p, Plan.Lift) then
				extract(inst, m)
			end
		end
		if now >= inst.phaseEnds then
			endEvent(inst, "late")
		end
	elseif ph == "ending" then
		if now >= inst.phaseEnds then
			inst.phase = "idle"
		end
	end
	-- Whoever's report is over (or skipped): home.
	for _, m in inst.members do
		if m.done and m.homeAt and now >= m.homeAt then
			m.homeAt = nil
			local p = present(m)
			local c = ctxRef
			if p and c then
				hold(p, false)
				c.sendHome(p, ID)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- What each guest's screen is told
---------------------------------------------------------------------------------------------------
local function snapshot(inst: Inst, m: Member): { [string]: any }
	local now = Executive.now()
	local clues = {}
	for n, c in Plan.Clues do
		local f = inst.clues[n]
		clues[n] = { found = f ~= nil, digits = if f then Plan.digitsOf(inst.code, n) else nil, by = if f then f.by else nil, mine = m.clues[n] == true }
	end
	local points = {}
	for _, pt in Plan.Points do
		local st = inst.points[pt.id]
		points[pt.id] = { progress = if st then st.progress else 0, taken = st ~= nil and st.taken }
	end
	local carrier = if inst.key.carrier then inst.members[inst.key.carrier] else nil
	local taken = {}
	for id in m.treasures do
		table.insert(taken, id)
	end
	return {
		op = "heist",
		phase = inst.phase,
		ends = inst.phaseEnds,
		event = inst.event,
		count = inst.count,
		capacity = tonumber(cfg().capacity) or Plan.CAPACITY,
		clues = clues,
		partial = Plan.partial(inst.code, foundSet(inst)),
		ready = codeReady(inst),
		alarm = inst.alarm,
		meter = m.meter,
		ledger = m.ledger,
		total = m.total,
		taken = taken,
		treasureMost = Plan.treasureMost(),
		points = points,
		key = { state = inst.key.state, carrier = if carrier then carrier.name else nil, mine = inst.key.carrier == m.userId },
		wave = inst.waves,
		waves = Plan.WAVES,
		lock = if inst.lock then { quarter = inst.lock.quarter, state = inst.lock.state } else nil,
		toolkit = m.toolkit,
		mirrorLeft = m.mirrorLeft,
		decoyReady = now - m.decoyAt >= 60,
		now = now,
	}
end

local function pushAll(inst: Inst)
	local now = Executive.now()
	for _, m in inst.members do
		local p = present(m)
		if p and not m.done and now >= m.pushAt then
			m.pushAt = now + 1
			send(p, snapshot(inst, m))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The schedule
---------------------------------------------------------------------------------------------------
local function capacity(): number
	return math.clamp(math.floor(tonumber(cfg().capacity) or Plan.CAPACITY), 1, 50)
end

local function copies(): number
	local c = AttractionList.COPIES[ID]
	return math.clamp(math.floor(tonumber(cfg().copies) or 1), 1, if c then c.most else 1)
end

-- (Build 122) Open the Executive Suite (Robux): a heist now, not at the top of the hour. Joining
-- opens at once; the lift goes down BONUS_LEAD seconds after it was bought.
local bonusStart: number? = nil
local BONUS_LEAD = 120
local function schedule(): Plan.Schedule
	local t = Executive.now()
	local sch = Plan.schedule(t, (tonumber(cfg().offsetMinutes) or 0) * 60)
	local b = bonusStart
	if b and t < b and b < sch.start then
		return { start = b, opensAt = b - BONUS_LEAD, open = true, startsIn = b - t }
	end
	return sch
end
Executive.schedule = schedule
-- Whether a heist can be opened now (and if not, why), and opening it.
function Executive.canOpenNow(): (boolean, string?)
	if cfg().enabled == false then
		return false, "The Executive Suite is closed tonight."
	end
	local sch = schedule()
	if sch.open then
		return false, "A heist is already open: step into the lift lobby to join it."
	end
	local b = bonusStart
	if b and Executive.now() < b then
		return false, "A heist is already opening."
	end
	return true, nil
end
function Executive.openNow(by: string): boolean
	if not (Executive.canOpenNow()) then
		return false
	end
	bonusStart = Executive.now() + BONUS_LEAD
	pcall(function()
		Perks.tellAll({ op = "notice", title = "The Executive Suite is open", line = by .. " opened a heist: join in the lift lobby. The lift goes down in two minutes." })
	end)
	return true
end

local function ensureBuilt(inst: Inst)
	if inst.built or not holder then
		return
	end
	local ok, b = pcall(ExecutiveBuild.build, holder :: Instance, inst.origin, inst.k, function(player: Player)
		local c = ctxRef
		if c then
			c.sendHome(player, ID)
		end
	end)
	if ok then
		inst.built = b
	else
		warn("[Maison] The Executive Suite (copy " .. inst.k .. ") couldn't be built: " .. tostring(b))
	end
end

local function instFor(k: number): Inst
	local inst = instances[k]
	if not inst then
		inst = newInst(k)
		instances[k] = inst
	end
	return inst
end

-- The copy a guest joining now goes into (prepared for the coming heist), or nil and why.
local function openSeat(start: number): (Inst?, string?)
	local cap = capacity()
	for k = 0, copies() - 1 do
		local inst = instFor(k)
		if inst.phase == "waiting" and inst.event == start then
			if inst.count < cap then
				return inst, nil
			end
		elseif inst.phase == "idle" then
			ensureBuilt(inst)
			prepare(inst, start)
			return inst, nil
		end
	end
	return nil, string.format("This heist is full (%d of %d). The next one opens at the top of the next hour.", cap * copies(), cap * copies())
end

local function publishSchedule()
	local sch = schedule()
	local joined, cap = 0, capacity()
	local live = false
	for _, inst in instances do
		if inst.event == sch.start and inst.phase == "waiting" then
			joined += inst.count
		end
		if inst.phase ~= "idle" and inst.phase ~= "waiting" and inst.phase ~= "ending" then
			live = true
		end
	end
	Workspace:SetAttribute("HeistStart", sch.start)
	Workspace:SetAttribute("HeistOpen", sch.open and cfg().enabled ~= false)
	-- (Build 122) Out of one heist's twenty (it said sixty, every copy's places at once): the
	-- copy filling now, and how many are in it.
	local shown = if joined > 0 then ((joined - 1) % cap) + 1 else 0
	Workspace:SetAttribute("HeistJoined", shown)
	Workspace:SetAttribute("HeistCapacity", cap)
	Workspace:SetAttribute("HeistLive", live)
end

---------------------------------------------------------------------------------------------------
-- The attraction's own calls (server/Attractions)
---------------------------------------------------------------------------------------------------
function Executive.build(ctx: Types.Ctx, parent: Instance)
	ctxRef = ctx
	holder = parent
	-- (Build 122) Open the Executive Suite (Robux), from anywhere in the house.
	Moments.can.heist = function(_player: Player): (boolean, string?)
		return Executive.canOpenNow()
	end
	Moments.apply.heist = function(_player: Player, by: string): boolean
		return Executive.openNow(by)
	end
	local inst = instFor(0)
	ensureBuilt(inst)
end

function Executive.enter(ctx: Types.Ctx, player: Player): (CFrame?, string?)
	ctxRef = ctx
	if cfg().enabled == false then
		return nil, "The Executive Suite is closed tonight."
	end
	local data = ctx.data(player)
	if not data then
		return nil, "Your ledger is still being opened."
	end
	local base = AttractionList.origin(ID)
	-- Back into a heist they're part of (a rejoin, or after a respawn): at its checkpoint.
	for _, inst in instances do
		local m = inst.members[player.UserId]
		if m and not m.done and inst.phase ~= "idle" and inst.phase ~= "ending" then
			m.player = player
			local at = if inst.phase == "waiting" then Plan.Arrival
				elseif inst.phase == "descent" or inst.phase == "hall" or inst.phase == "maze" then Plan.HallCheckpoint
				else Plan.SuiteEntry
			return CFrame.lookAt(inst.origin - base + at + Vector3.new(0, 3, 0), inst.origin - base + at + Vector3.new(0, 3, 1)), nil
		end
	end
	local sch = schedule()
	if not sch.open then
		return nil, string.format("The Executive Suite opens at the top of every hour. Joining opens in %s, in this room.", Plan.clock(sch.opensAt - Executive.now()))
	end
	local inst, why = openSeat(sch.start)
	if not inst then
		return nil, why
	end
	local m = memberFor(inst, player)
	inst.members[player.UserId] = m
	inst.count += 1
	local spot = Plan.Arrival + Vector3.new(((inst.count - 1) % 5 - 2) * 5, 0, math.floor((inst.count - 1) / 5) * 4)
	publishSchedule()
	note(player, "Heist joined", { guests = inst.count })
	task.defer(function()
		send(player, { op = "joined", start = inst.event, count = inst.count, capacity = capacity() })
	end)
	return CFrame.lookAt(inst.origin - base + spot + Vector3.new(0, 3, 0), inst.origin - base + spot + Vector3.new(0, 3, 1)), nil
end

function Executive.leave(_ctx: Types.Ctx, player: Player, why: string)
	if anchored[player] then
		hold(player, false)
	end
	for _, inst in instances do
		local m = inst.members[player.UserId]
		if m then
			if inst.phase == "waiting" then
				-- (Leaving the lobby before it starts gives the place up.)
				inst.members[player.UserId] = nil
				inst.count = math.max(0, inst.count - 1)
				publishSchedule()
			else
				m.player = nil
				if inst.key.carrier == player.UserId then
					inst.key = { state = "dropped", carrier = nil, at = inst.key.at }
					local b = inst.built
					if b then
						ExecutiveBuild.key(b, inst.origin, inst.key.at, true)
					end
				end
			end
		end
	end
	local _ = why
end

function Executive.step(ctx: Types.Ctx, dt: number)
	ctxRef = ctx
	if cfg().enabled == false then
		return
	end
	local sch = schedule()
	-- Joining opens: the first copy made ready for the coming heist.
	if sch.open then
		local first = instFor(0)
		if first.phase == "idle" and first.event < sch.start then
			ensureBuilt(first)
			prepare(first, sch.start)
		end
	end
	for _, inst in instances do
		local ok, err = pcall(phaseStep :: any, inst, dt)
		if not ok then
			warn("[Maison] The heist stumbled: " .. tostring(err))
		end
		pushAll(inst)
	end
	publishSchedule()
end

-- A guest's request (AttractionAsk "act", or a prompt in the Suite).
function Executive.ask(ctx: Types.Ctx, player: Player, r: { [string]: unknown }): any
	ctxRef = ctx
	local act = r.act
	local what = r.what
	local now = Executive.now()
	-- (Build 122) Open the Executive Suite now: a credit held, or Roblox's window.
	if act == "openNow" then
		return Moments.ask(player, "heist")
	end
	-- The Stealth Toolkit (at the Quartermaster, or the Grand Hall's kiosk): anywhere.
	if act == "buy" then
		local tool = if type(what) == "string" then Plan.toolById[what :: string] else nil
		if not tool then
			return { ok = false, why = "There's no such thing in the toolkit." }
		end
		local data = ctx.data(player)
		if not data then
			return { ok = false, why = "Your ledger is still being opened." }
		end
		local pg = page(data)
		local level = pg.toolkit[tool.id] or 0
		if level >= #tool.prices then
			return { ok = false, why = "You already have it at its best." }
		end
		local price = tool.prices[level + 1]
		if not ctx.spend(player, price, 0, "executive_" .. tool.id) then
			return { ok = false, why = "Insufficient Gilt", short = "Gilt" }
		end
		pg.toolkit[tool.id] = level + 1
		-- (In a heist now: it counts at once.)
		for _, inst in instances do
			local m = inst.members[player.UserId]
			if m and not m.done then
				m.toolkit[tool.id] = level + 1
				if tool.id == "mirror" then
					m.mirrorLeft = math.max(m.mirrorLeft, math.floor(Plan.toolEffect("mirror", level + 1)))
				end
			end
		end
		note(player, "Toolkit bought", { tool = tool.id, level = level + 1 })
		return { ok = true, tool = tool.id, level = level + 1, price = price }
	elseif act == "shop" then
		local data = ctx.data(player)
		return { ok = data ~= nil, toolkit = if data then page(data).toolkit else {} }
	end
	-- Everything else: only in the heist they're in.
	local inst: Inst? = nil
	local m: Member? = nil
	for _, i in instances do
		local mm = i.members[player.UserId]
		if mm and not mm.done then
			inst, m = i, mm
		end
	end
	if not inst or not m then
		if act == "skip" then
			for _, i in instances do
				local mm = i.members[player.UserId]
				if mm and mm.done then
					mm.homeAt = now
					return { ok = true }
				end
			end
		end
		return { ok = false, why = "You're not in tonight's heist." }
	end
	local p = posOf(inst, m)
	if not p then
		return { ok = false, why = "Not just now." }
	end
	if m.holdUntil > now then
		return { ok = false, why = "One moment." }
	end
	local function near(at: Vector3, reach: number?): boolean
		return (Vector3.new(p.X - at.X, 0, p.Z - at.Z)).Magnitude <= (reach or 12)
	end
	if act == "clue" then
		local n = tonumber(what)
		local c = if n then Plan.Clues[n] else nil
		if not n or not c or (c.kind ~= "hold" and c.kind ~= "hack") then
			return { ok = false, why = "Not here." }
		end
		if inst.phase ~= "maze" then
			return { ok = false, why = "Not now." }
		end
		if inst.clues[n] then
			return { ok = false, why = "Already found by " .. inst.clues[n].by .. ": the digits are on your tracker." }
		end
		if not near(c.at) or Plan.where(p) ~= c.room then
			return { ok = false, why = "Closer." }
		end
		if c.kind == "hack" and now - m.lastSeen < (c.hold or 4) then
			return { ok = false, why = "The connection broke: a camera saw you. Out of the light, try again." }
		end
		if nearFor(m, "clue" .. n) < (c.hold or 0) * 0.75 then
			return { ok = false, why = "Hold it a little longer." }
		end
		clueFound(inst, n, { m })
		return { ok = true }
	elseif act == "valve" then
		local i = tonumber(what)
		local c = Plan.clueByRoom.cellar
		local n = c.n
		if inst.phase ~= "maze" or not i or not c.parts or not (c.parts :: { Vector3 })[i] then
			return { ok = false, why = "Not now." }
		end
		if inst.clues[n] then
			return { ok = false, why = "Already found by " .. inst.clues[n].by .. "." }
		end
		if not near((c.parts :: { Vector3 })[i]) then
			return { ok = false, why = "Closer." }
		end
		inst.valves[i] = m.userId
		local open = 0
		for _ in inst.valves do
			open += 1
		end
		local b = inst.built
		if b then
			ExecutiveBuild.valve(b, i, true)
		end
		sendAll(inst, { op = "valve", i = i, open = open, of = #(c.parts :: { Vector3 }), by = m.name })
		if open >= #(c.parts :: { Vector3 }) then
			local finders: { Member } = {}
			local seen = {}
			for _, uid in inst.valves do
				local mm = inst.members[uid]
				if mm and not seen[uid] then
					seen[uid] = true
					table.insert(finders, mm)
				end
			end
			clueFound(inst, n, finders)
		end
		return { ok = true }
	elseif act == "ledger" then
		local i = tonumber(what)
		local c = Plan.clueByRoom.archive
		if inst.phase ~= "maze" or not i or not c.parts or not (c.parts :: { Vector3 })[i] then
			return { ok = false, why = "Not now." }
		end
		if inst.clues[c.n] then
			return { ok = false, why = "Already found by " .. inst.clues[c.n].by .. "." }
		end
		if now < m.ledgerUntil then
			return { ok = false, why = "One moment." }
		end
		if not near((c.parts :: { Vector3 })[i]) then
			return { ok = false, why = "Closer." }
		end
		if i ~= inst.ledgerRight then
			m.ledgerUntil = now + 1
			return { ok = false, why = "Not this one: its spine is blank." }
		end
		clueFound(inst, c.n, { m })
		return { ok = true }
	elseif act == "keypad" then
		if inst.phase ~= "maze" then
			return { ok = false, why = if inst.vaultAt > 0 then "The vault is open." else "Not now." }
		end
		local close = false
		for _, k in Plan.Keypads do
			if near(k, 14) then
				close = true
			end
		end
		if not close then
			return { ok = false, why = "Closer." }
		end
		return { ok = true, send = { op = "keypad", partial = Plan.partial(inst.code, foundSet(inst)) } }
	elseif act == "code" then
		if inst.phase ~= "maze" then
			return { ok = false, why = "Not now." }
		end
		local close = false
		for _, k in Plan.Keypads do
			if near(k, 16) then
				close = true
			end
		end
		if not close then
			return { ok = false, why = "Closer to the keypad." }
		end
		if now < m.keypadUntil then
			return { ok = false, why = "One moment.", wait = m.keypadUntil - now }
		end
		local code = if type(what) == "string" then string.gsub(what :: string, "%D", "") else ""
		if #code ~= Plan.CODE_LENGTH then
			return { ok = false, why = "Ten digits." }
		end
		if code ~= inst.code then
			m.wrongCodes += 1
			m.keypadUntil = now + Plan.KEYPAD_COOLDOWN
			return { ok = false, why = "Incorrect", wrong = true }
		end
		m.active = true
		openVault(inst, m)
		local b = inst.built
		if b then
			ExecutiveBuild.door(b, "vault", false)
		end
		return { ok = true, opened = true }
	elseif act == "treasure" then
		local t = if type(what) == "string" then Plan.treasureById[what :: string] else nil
		if not t then
			return { ok = false, why = "Not here." }
		end
		if inst.phase ~= "treasure" then
			return { ok = false, why = if inst.phase == "maze" then "The vault's still shut." else "Too late: he's here." }
		end
		if m.treasures[t.id] then
			return { ok = false, why = "You've taken this one." }
		end
		if not near(t.at) then
			return { ok = false, why = "Closer." }
		end
		if nearFor(m, "t:" .. t.id) < t.hold * 0.75 then
			return { ok = false, why = "Hold it a little longer." }
		end
		m.treasures[t.id] = true
		m.active = true
		local gilt = pay(inst, m, "treasure:" .. t.id, "treasure", t.value)
		return { ok = true, send = { op = "treasure", id = t.id, name = t.name, gilt = gilt, total = m.ledger.treasure, most = Plan.treasureMost() } }
	elseif act == "key" then
		if inst.phase ~= "showdown" or (inst.key.state ~= "desk" and inst.key.state ~= "dropped") then
			return { ok = false, why = "Not now." }
		end
		if not near(inst.key.at, 10) then
			return { ok = false, why = "Closer." }
		end
		inst.key = { state = "carried", carrier = m.userId, at = Vector3.new(p.X, 0, p.Z) }
		m.active = true
		local b = inst.built
		if b then
			ExecutiveBuild.key(b, inst.origin, inst.key.at, false)
		end
		sendAll(inst, { op = "key", state = "carried", by = m.name })
		return { ok = true }
	elseif act == "decoy" then
		if (m.toolkit.decoy or 0) <= 0 then
			return { ok = false, why = "You don't have the Decoy Chime: the Quartermaster sells it." }
		end
		if now - m.decoyAt < 60 then
			return { ok = false, why = "Once a minute." }
		end
		if inst.phase ~= "maze" and inst.phase ~= "showdown" then
			return { ok = false, why = "Not now." }
		end
		m.decoyAt = now
		local player_ = present(m)
		local root = player_ and ctx.rootOf(player_)
		local ahead = if root then root.CFrame.LookVector * 12 else Vector3.new(0, 0, 12)
		local at = Vector3.new(p.X + ahead.X, 0, p.Z + ahead.Z)
		local secs = Plan.toolEffect("decoy", m.toolkit.decoy)
		for _, g in inst.guards do
			if (actorPos(inst, g) - at).Magnitude <= 40 then
				g.distractUntil = now + secs
				g.distractAt = at
				g.chase = nil
			end
		end
		sendAll(inst, { op = "decoy", at = at, seconds = secs, by = m.name })
		return { ok = true }
	elseif act == "skip" then
		-- (The ride down, once they've been down before: straight into the Grand Hall.)
		if inst.phase == "descent" and not m.skipped then
			local data = ctx.data(player)
			local done = if data then page(data).heists else 0
			if done < (tonumber(cfg().skipRideAfter) or 1) then
				return { ok = false, why = "The ride can be skipped once you've been down before." }
			end
			m.skipped = true
			local i = 0
			for _, other in inst.members do
				if other.skipped then
					i += 1
				end
			end
			teleport(inst, m, Plan.HallCheckpoint + Vector3.new(((i - 1) % 5 - 2) * 4, 0, -8 - math.floor((i - 1) / 5) * 4), Vector3.new(0, 0, 1))
			hold(player, false)
			return { ok = true, send = { op = "skipped" } }
		end
		return { ok = false }
	end
	return { ok = false, why = "That isn't something the Suite does." }
end

function Executive.state(ctx: Types.Ctx, player: Player): { [string]: any }
	ctxRef = ctx
	for _, inst in instances do
		local m = inst.members[player.UserId]
		if m and not m.done then
			return snapshot(inst, m)
		end
	end
	local sch = schedule()
	return { op = "heist", phase = "none", start = sch.start, open = sch.open }
end

-- Its card in the Maison Directory: open while joining is.
function Executive.directory(ctx: Types.Ctx, player: Player): { [string]: any }
	ctxRef = ctx
	local sch = schedule()
	local out: { [string]: any } = { open = sch.open, start = sch.start, opensAt = sch.opensAt, capacity = capacity() }
	local data = ctx.data(player)
	if data then
		local pg = page(data)
		out.wins = pg.wins
		out.best = pg.bestHeist
		out.heists = pg.heists
	end
	return out
end

-- (Before Build 115: invitations. The Suite is open to everyone now: nothing to give.)
function Executive.invite(_ctx: Types.Ctx, _player: Player, _why: string): boolean
	return false
end

-- (Before Build 115: the gear carried as tools. Nothing is carried now.)
function Executive.carried(_ctx: Types.Ctx, _player: Player): { [string]: boolean }
	return {}
end
Executive.carriedChanged = function(_player: Player) end

-- For tests and tools.
Executive.instances = instances
Executive.instFor = instFor
Executive.member = function(player: Player): any
	for _, inst in instances do
		local m = inst.members[player.UserId]
		if m then
			return m, inst
		end
	end
	return nil, nil
end
Executive.snapshot = snapshot
Executive.tag = tag

return Executive
