--!strict
-- Runs rounds, one after another, for as long as anyone has ridden the elevator up:
--   Idle     nobody here
--   Break    a wait for others: the more of the server has ridden up, the shorter (Config.Round.wait); and more
--            than half of those waiting can vote to start now
--   Look     everyone is placed round the edge; they can move and see the cocoons, not grab
--   Fight    90 seconds. The last holder of each cocoon at zero wins it
--   Results  who won what
-- One player is enough: computer players fill a quiet round to seven, and one steps aside the moment
-- another player arrives.
--
-- What every screen needs to know is kept in attributes: on ReplicatedStorage.Round, on each cocoon
-- (Workspace.Cocoons), and on each fighter's character (Fighter, Weapon, Holding, Health, Out,
-- Bubble, Boost, Power, Shield, Grip, Decoy, Slot1, Slot2).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Room = require(ReplicatedStorage.Shared.Room)
local Guard = require(script.Parent.Parent.Guard)
local Match = require(script.Parent.Parent.Match)
local Surprises = require(script.Parent.Parent.Surprises)
local Motion = require(script.Parent.Parent.Motion)
local Bodies = require(script.Parent.Bodies)
local Things = require(script.Parent.Things)
local Skill = require(ReplicatedStorage.Shared.Skill)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Steady = require(ReplicatedStorage.Shared.Steady)
local Storm = require(ReplicatedStorage.Shared.Storm)
local Surprise = require(ReplicatedStorage.Shared.Surprise)
local Try = require(ReplicatedStorage.Shared.Try)

local R = Config.Round
local BEAT = 0.1

local RoundService = {}

-- Everything a round writes on a character, wiped when it's over.
local MARKS = { "Fighter", "Holding", "Weapon", "Mastery", "Trying", "Health", "Out", "Bubble", "Boost", "BoostReady", "Power", "PowerEnds", "Shield", "Grip", "Decoy", "Freeze", "Glitch", "Stuck", "Pet", "Charge", "Wants", "Unleashed", "Slot1", "Slot2", "Slot3", "Slot4", "Slot1Ready", "Slot2Ready", "Slot3Ready", "Slot4Ready", "Comeback" }

type Phase = "Idle" | "Break" | "Look" | "Fight" | "Results"
type Rider = { player: Player, body: Match.Body, track: Motion.Track, home: Vector3, whole: boolean, clear: Vector3?, wedged: number?, trying: string?, rank: number? } -- `whole`: in it from the start. `clear`: where they last stood outside every wall; `wedged`: inside one, since then

local random = Random.new()
local phase: Phase = "Idle"
local endsAt = 0
local number = 0
local beat = 0
local match: Match.Match? = nil
local twist: string? = nil -- this round's (Config.Twists)
local lastTwist: string? = nil
local lateDone = false
local coming: string? = nil -- the surprise this round will have (Config.Surprises), until it's told...
local surprise: Surprises.Surprises? = nil -- ...and while it's on
-- The computer players of this round: how trained, how armed and how good they are, who's still to come
-- if another is wanted, and how many there have been.
type Crew = { levels: Stats.Levels, brought: number, level: number, waiting: { number }, count: number, arms: number }
local crew: Crew? = nil
local lastSurprise: string? = nil
local seenOff = false -- whoever isn't staying has been told to go
local riders: { [string]: Rider } = {} -- the players in this round
local bots: { [string]: Bodies.Bot } = {}
local parts: { [number]: Part } = {}
local satOut: { [Player]: number } = {} -- how many rounds running they've had to watch
local presses: { [Player]: { left: number, at: number } } = {}
-- Who has ridden up: what they paid if they haven't played for it yet, if they've asked to stay on, and
-- if they've voted to start without waiting any longer.
local aboard: { [Player]: { paid: number, again: boolean, vote: boolean } } = {}

-- What the rest of the game does for a round. (Main joins them up.)
RoundService.levels = function(_player: Player): Stats.Levels
	return Stats.level(0)
end
-- What they've been lent for this round alone (Shared/Try); nil: nothing. Asked once, as they go in.
-- (`whole`: they're there from the start of it.)
RoundService.lend = function(_player: Player, _whole: boolean): string?
	return nil
end
RoundService.weapon = function(_player: Player): string
	return "Bat"
end
-- What rank they've got to with a weapon (Shared/Mastery).
RoundService.mastery = function(_player: Player, _weapon: string): number
	return 0
end
RoundService.slots = function(_player: Player): { string }
	return {}
end
-- Which arena a round is in, by its number: they take turns. And putting it out (World/Arena).
RoundService.mapFor = function(round: number): string
	return Room.ORDER[(round - 1) % #Room.ORDER + 1]
end
RoundService.setMap = function(name: string)
	Room.use(name)
end
-- What a player did in a round, as it ends (for the day's goals, and awards). `snatched`: cocoons they
-- took straight out of somebody's hands; `lastSteals`: those taken in the last seconds, and won; `fires`:
-- times they were on fire.
export type Report = { hits: number, outs: number, grabs: number, held: number, won: number, best: number, snatched: number, lastSteals: number, fires: number, finer: number, downs: number, weapon: string }
RoundService.onReport = function(_player: Player, _report: Report) end
-- Whether a player is still learning the game: their rounds are plain ones.
RoundService.learning = function(_player: Player): boolean
	return false
end
-- And how easy the computer players go on them: less and less, battle by battle.
RoundService.ease = function(_player: Player): number
	return 0
end
-- Which battle of theirs it is: what the computer players get up to together goes by it (Server/Rival).
RoundService.first = function(_player: Player): number?
	return nil
end
-- How much help somebody gets with a round, for having won nothing lately (Config.Comeback).
RoundService.comeback = function(_player: Player): number
	return 0
end
-- How good somebody is at this, from 0 to 1, and what they did in a round they played all of (`share`:
-- how many of the others were computer players). The computer players are matched to it (Shared/Skill).
RoundService.skill = function(_player: Player): number
	return Config.Skill.start
end
RoundService.onPlayed = function(_player: Player, _did: Skill.Did, _share: number, _rivals: string?) end
-- Whether the elevator's doors are shutting on somebody: they're on their way home, not into a round.
RoundService.going = function(_player: Player): boolean
	return false
end
RoundService.season = function(): string? -- the season's cocoon, if the next round should have one
	return nil
end
RoundService.storm = function(): boolean -- a Cocoon Storm is on
	return Storm.ends(Workspace:GetServerTimeNow()) ~= nil
end
RoundService.special = function(): string? -- one the owner has asked for
	return nil
end
-- Somebody who isn't in the arena has pressed a button (Services/Court).
RoundService.elsewhere = function(_player: Player, _button: unknown, _now: number) end
RoundService.onWin = function(_player: Player, _rarity: string) end
RoundService.onPay = function(_player: Player, _amount: number) end
RoundService.income = function(_player: Player): number -- what their pets earn a second
	return 0
end
RoundService.onDone = function(_player: Player) end -- the round is over, and they aren't staying
RoundService.onStay = function(_player: Player) end -- they're in for the next one, for nothing: this one was half over when they got here
RoundService.onQuit = function(_player: Player, _paid: number) end -- left the game, having paid for a round they never played
RoundService.doors = 0 -- how long the elevator takes to shut its doors on them

local state = Instance.new("Folder")
state.Name = "Round"
state.Parent = ReplicatedStorage

local botFolder = Kit.place("ComputerPlayers")
botFolder.Parent = Workspace

-- (Helpers: an unseen marker each, moved a beat at a time. Each screen draws the robot on it.)
local helperFolder = Kit.place("Helpers")
helperFolder.Parent = Workspace

local function serverTime(): number
	return Workspace:GetServerTimeNow()
end

local function enter(new: Phase, now: number, seconds: number)
	phase = new
	endsAt = now + seconds
	if new ~= "Fight" and new ~= "Results" then
		state:SetAttribute("Extra", nil) -- (who has used an Extra Time this round)
	end
	state:SetAttribute("Phase", new)
	state:SetAttribute("EndsAt", serverTime() + seconds)
	state:SetAttribute("Seconds", seconds)
end

local function nameOf(id: string): string
	local m = match
	local body = m and m.bodies[id]
	return if body then body.name else ""
end

-- An object's attributes, from the rules.
local function show(id: number)
	local m, part = match, parts[id]
	local object = m and m.contest.objects[id]
	if not m or not object or not part then
		return
	end
	part:SetAttribute("State", object.state)
	part:SetAttribute("Holder", object.holder)
	part:SetAttribute("HolderName", if object.holder then nameOf(object.holder) else nil)
	part:SetAttribute("Last", object.last)
	part:SetAttribute("LastName", if object.last then nameOf(object.last) else nil)
	part:SetAttribute("Owed", if object.state ~= "held" and object.owedUntil > os.clock() then object.owed else nil)
	part:SetAttribute("Grip", if object.maxGrip > 0 then math.clamp(math.floor(object.grip / object.maxGrip * 100 + 0.5), 0, 100) else 0)
	-- (How much tighter their grip has grown for holding on, in per cent.)
	local holder = if object.holder then m.contest.fighters[object.holder] else nil
	part:SetAttribute("Settled", if holder then math.floor((object.maxGrip / m.contest:hold(holder.id) - 1) * 100 + 0.5) else 0)
end

-- What everyone can see about a fighter, on their character. (Times are the server's clock.)
local function showFighter(id: string, now: number)
	local m = match
	if not m then
		return
	end
	local fighter = m.contest.fighters[id]
	local model = if fighter then Bodies.modelOf(id, bots) else nil
	if not fighter or not model then
		return
	end
	local shift = serverTime() - now
	local function set(name: string, value: any)
		if model:GetAttribute(name) ~= value then
			model:SetAttribute(name, value)
		end
	end
	local function clock(at: number?): number?
		return if at and at > now then math.floor((at + shift) * 10 + 0.5) / 10 else nil
	end
	set("Health", math.ceil(fighter.health))
	set("Out", fighter.outUntil ~= nil)
	-- (Their pet, how full its meter is, and till when it's out: Config.Unleash.)
	set("Pet", m.pets[id])
	set("Charge", math.floor(fighter.charge))
	set("Wants", if fighter.wants then true else nil)
	set("Unleashed", clock(fighter.effects.Unleashed))
	set("Bubble", clock(fighter.bubbleUntil))
	set("Boost", clock(fighter.boostAt + Config.Boost.time))
	set("BoostReady", clock(m.contest:boostReady(id)))
	local power: string? = nil
	for name in Config.Arena.powers do
		if m.contest:has(id, name, now) then
			power = name
		end
	end
	set("Power", power)
	set("PowerEnds", if power then clock(fighter.effects[power]) else nil)
	local help = fighter.comeback or 0
	set("Comeback", if help > 0 then math.floor(help * Config.Comeback.stronger * 100 + 0.5) else nil)
	local brain = m.brains[id]
	set("Asleep", if brain and brain.asleep then true else nil)
	for _, name in { "Shield", "Grip", "Decoy", "Freeze", "Glitch", "Stuck" } do
		set(name, clock(fighter.effects[name]))
	end
	for k = 1, Config.Slots do
		local name = fighter.slots[k]
		local has = name ~= nil and name ~= ""
		set("Slot" .. k, if has then name else nil)
		set("Slot" .. k .. "Ready", if has then clock(m.contest:readyAt(id, k)) else nil)
	end
end

local function showHelpers()
	local m = match
	-- (And the traps on the floor, which stay where they're put.)
	local all: { [string]: { owner: string?, kind: string?, at: Vector3, look: Vector3 } } = {}
	if m then
		for id, h in m.helpers do
			all[id] = h
		end
		for id, t in m.traps do
			all[id .. "?"] = { owner = id, kind = "Trap", at = t.at, look = Vector3.new(0, 0, -1) }
		end
	end
	for _, p in helperFolder:GetChildren() do
		if not all[p.Name] then
			p:Destroy()
		end
	end
	for id, h in all do
		local p = helperFolder:FindFirstChild(id)
		if not p then
			local new = Instance.new("Part")
			new:SetAttribute("Owner", h.owner or id)
			new:SetAttribute("Kind", h.kind or "Helper")
			new.Name = id
			new.Size = Vector3.new(1, 1, 1)
			new.Transparency = 1
			new.Anchored = true
			new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = false, false, false, false
			new.Parent = helperFolder
			p = new
		end
		if p and p:IsA("BasePart") then
			p.CFrame = CFrame.lookAt(h.at, h.at + h.look)
		end
	end
end

-- The portal and the power stations, for every screen.
local function showArena(now: number)
	local m = match
	if not m then
		return
	end
	state:SetAttribute("PortalUsed", m.portalUsed)
	for k, s in m.stations do
		state:SetAttribute("Station" .. k, s.power)
		state:SetAttribute("Station" .. k .. "Ready", if s.readyAt > now then serverTime() + s.readyAt - now else 0)
	end
end

local function markHolding(id: string, object: number?)
	local model = Bodies.modelOf(id, bots)
	if model then
		model:SetAttribute("Holding", object)
	end
end

local function onEvent(event: Contest.Event)
	local m = match
	if not m then
		return
	end
	if event.kind == "grabbed" and event.who and event.object then
		local model = Bodies.modelOf(event.who, bots)
		if model then
			Things.carry(parts[event.object], model)
		end
		markHolding(event.who, event.object)
	elseif event.kind == "loose" and event.object and event.from then
		Things.lay(parts[event.object], m.things[event.object].at)
		markHolding(event.from, nil)
	elseif (event.kind == "pulled" or event.kind == "blown") and event.object then
		Things.lay(parts[event.object], m.things[event.object].at)
	end
	if event.object and event.kind ~= "pad" and event.kind ~= "portal" and event.kind ~= "station" then
		show(event.object)
	end
	if event.kind == "portal" or event.kind == "station" then
		showArena(os.clock())
	end
	Net.event("Fight"):FireAllClients(event)
	if surprise then
		surprise:heard(event)
	end
end

-- The surprise that's on, for every screen. (`Surprise`, when it begins by the server's clock, the number
-- its way is worked out from, and which cocoon it's about. Nothing: there isn't one.)
local function showSurprise(now: number)
	local s = if surprise and not surprise.done then surprise else nil
	state:SetAttribute("Surprise", if s then s.kind else nil)
	state:SetAttribute("SurpriseAt", if s then serverTime() + s.from - now else nil)
	state:SetAttribute("SurpriseSeed", if s then s.seed else nil)
	state:SetAttribute("SurpriseOn", if s then s.object else nil)
end

-- Up to eight players: whoever has waited longest goes first.
local function choose(): { Player }
	local list: { Player } = {}
	for player in aboard do
		table.insert(list, player)
	end
	table.sort(list, function(a, b)
		local wa, wb = satOut[a] or 0, satOut[b] or 0
		return if wa ~= wb then wa > wb else a.UserId < b.UserId
	end)
	local chosen: { Player } = {}
	for _, player in list do
		local character = player.Character
		if RoundService.going(player) then
			continue
		elseif #chosen < R.most and character and character:FindFirstChild("HumanoidRootPart") then
			table.insert(chosen, player)
			satOut[player] = 0
		else
			satOut[player] = (satOut[player] or 0) + 1
		end
	end
	return chosen
end

local function place(rider: Rider)
	local character = rider.player.Character
	if character then
		character:SetAttribute("Fighter", rider.body.id)
		character:SetAttribute("Holding", nil)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
		Motion.placed(rider.track, rider.home, rider.body.feet())
		Bodies.place(character, rider.home, -rider.home)
	end
end

-- (Computer players: as many abilities as the players they meet, but any of them.)
local function anySlots(count: number): { string }
	local names = {}
	for name, a in Config.Abilities do
		if not a.premium then
			table.insert(names, name)
		end
	end
	table.sort(names)
	local out: { string } = {}
	for _ = 1, count do
		table.insert(out, table.remove(names, random:NextInteger(1, #names)) or "")
	end
	return out
end

-- (Computer players: a different weapon every round, and nothing much finer than the people they meet have:
-- see Config.Bots.arms.)
function RoundService.arms(theirs: { string }): number
	local A = Config.Bots.arms
	local most = A.least
	for _, name in theirs do
		local w = Config.Weapons[name]
		most = math.max(most, if w.premium then A.bought else w.order + A.over)
	end
	return most
end
local function anyWeapon(most: number): string
	local names = {}
	for name, w in Config.Weapons do
		if not w.premium and w.order <= most then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names[random:NextInteger(1, #names)]
end

local function arm(m: Match.Match, id: string)
	local model, fighter = Bodies.modelOf(id, bots), m.contest.fighters[id]
	if model and fighter then
		model:SetAttribute("Weapon", fighter.weapon)
	end
end

-- Puts a player into the round.
local function seat(m: Match.Match, player: Player, home: Vector3, k: number, whole: boolean)
	local track = Motion.new()
	local body = Bodies.ofPlayer(player, function(distance: number)
		Motion.pushed(track, distance)
	end, function(at: Vector3, from: Vector3?)
		Motion.placed(track, at, from)
	end)
	local rider: Rider = { player = player, body = body, track = track, home = home, whole = whole }
	riders[body.id] = rider
	local lent = RoundService.lend(player, whole)
	local weapon, slots = Try.with(lent, RoundService.weapon(player), RoundService.slots(player))
	m:addFighter(body, RoundService.levels(player), k, weapon, slots, RoundService.skill(player))
	m.contest.fighters[body.id].fresh = RoundService.learning(player)
	m.contest.fighters[body.id].ease = RoundService.ease(player)
	m.contest.fighters[body.id].comeback = RoundService.comeback(player)
	-- (The one that walks with them is the one they unleash: Services/Bases has it on the player.)
	local buddy = player:GetAttribute("Buddy")
	local its = if type(buddy) == "string" then string.split(buddy, ":") else {}
	if its[1] and Pets.byId[its[1]] then
		m.pets[body.id] = its[1] .. ":" .. (its[2] or "")
	end
	local battle = RoundService.first(player)
	if battle then
		m:first(body.id, battle, RoundService.skill(player))
	end
	local ticket = aboard[player]
	if ticket then
		ticket.paid = 0
	end
	place(rider)
	arm(m, body.id)
	local model = Bodies.modelOf(body.id, bots)
	if model then
		local rank = RoundService.mastery(player, weapon)
		rider.trying, rider.rank = lent, if rank > 0 then rank else nil
		model:SetAttribute("Trying", rider.trying)
		model:SetAttribute("Mastery", rider.rank)
	end
end

local function shuffled<T>(list: { T }): { T }
	local out = table.clone(list)
	for i = #out, 2, -1 do
		local j = random:NextInteger(1, i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

local function clear()
	for _, bot in bots do
		bot.model:Destroy()
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		-- (Not those fighting Vespera: they've marks of their own.)
		if character and character:GetAttribute("Fighter") and player:GetAttribute("Place") ~= "domain" then
			for _, name in MARKS do
				character:SetAttribute(name, nil)
			end
			local root = Bodies.rootOf(character)
			if root then
				root.Anchored = false
			end
		end
	end
	bots, riders, parts = {}, {}, {}
	Things.clear()
	match, surprise, coming, crew = nil, nil, nil, nil
	showSurprise(0)
	showHelpers()
end

-- Somewhere to watch from.
local function toStand(player: Player)
	local character = player.Character
	if character then
		local s = Room.Stand
		Bodies.place(character, Vector3.new(s.x + random:NextNumber(-8, 8), s.y, s.z), Vector3.new(0, 0, -1))
	end
end

-- How long a round waits with this many of the server's players ready for it.
function RoundService.waitFor(ready: number, all: number): number
	local share, points = ready / math.max(1, all), R.wait
	for k, p in points do
		if share <= p[1] then
			local before = points[k - 1]
			return if before then before[2] + (p[2] - before[2]) * (share - before[1]) / (p[1] - before[1]) else p[2]
		end
	end
	return points[#points][2]
end

-- How many are up here for the next round, and how many could be: not whoever is on their way home,
-- away with Vespera, or still loading. And whether more than half of those here have voted to start now.
-- (Somebody still learning always has: their first rounds don't keep them waiting.) Every screen is told.
local function crowd(): (number, number, boolean)
	local ready, all, votes = 0, 0, 0
	for _, player in Players:GetPlayers() do
		local place = player:GetAttribute("Place")
		local ticket = aboard[player]
		if ticket and not RoundService.going(player) then
			ready += 1
			all += 1
			votes += if ticket.vote or RoundService.learning(player) then 1 else 0
		elseif place ~= nil and place ~= "domain" then
			all += 1
		end
	end
	state:SetAttribute("Ready", ready)
	state:SetAttribute("Here", all)
	state:SetAttribute("Votes", votes)
	state:SetAttribute("Need", ready // 2 + 1)
	return ready, all, votes > ready // 2
end
local function howLong(): number
	local ready, all, now = crowd()
	return if now then RoundService.waitFor(1, 1) else RoundService.waitFor(ready, all)
end

-- How many players and how many computer players are in the round that's on (at home it says so:
-- there's a place to take).
local function tally()
	local players, computers = 0, 0
	for _ in riders do
		players += 1
	end
	for _ in bots do
		computers += 1
	end
	state:SetAttribute("Players", players)
	state:SetAttribute("Bots", computers)
end

-- The wait before a round. The arena it will be in comes out now (nobody is on its floor: whoever is
-- staying on goes to the stand, where the whole of it can be seen).
-- `eager`: everybody who was in the last one asked for another before it was off the screen, so nobody waits.
local function rest(now: number, eager: boolean?)
	local map = RoundService.mapFor(number + 1)
	if map ~= Room.map then
		for player in aboard do
			toStand(player)
		end
		RoundService.setMap(map)
	end
	state:SetAttribute("Map", map)
	state:SetAttribute("Twist", nil)
	state:SetAttribute("Storm", nil)
	enter("Break", now, if eager then R.straight else howLong())
end

-- What's different about the next round, if anything: rolled by the chances in Config, never the
-- same thing twice running, and nothing at all while somebody in it is still learning.
RoundService.roll = function(chosen: { Player }): string?
	for _, player in chosen do
		if RoundService.learning(player) then
			return nil
		end
	end
	local names: { string }, plain, left = {}, 100, 0
	for name, x in Config.Twists do
		plain -= x.chance
		if name ~= lastTwist then
			table.insert(names, name)
			left += x.chance
		end
	end
	table.sort(names, function(a, b)
		return Config.Twists[a].order < Config.Twists[b].order
	end)
	-- (Plain or not first, so last time's twist being out of it doesn't make for more plain rounds than
	-- the guide says.)
	if random:NextNumber() * 100 < plain then
		return nil
	end
	local at = random:NextNumber() * left
	for _, name in names do
		at -= Config.Twists[name].chance
		if at < 0 then
			return name
		end
	end
	return nil
end

-- And what will happen in the middle of it, if anything: not while somebody in it is still learning, not
-- in a round with a late cocoon to go for, and never the same thing twice running. (Their second battle has
-- the golden moth in it, though: it can't hurt anybody, and there's money in it for whoever has empty hands.)
RoundService.surprise = function(chosen: { Player }, with: string?): string?
	local new = false
	for _, player in chosen do
		if RoundService.learning(player) then
			if RoundService.first(player) == 1 then
				return nil
			end
			new = true
		end
	end
	if new then
		return "Moth"
	end
	if (with and Config.Twists[with].at) or random:NextNumber() * 100 >= Config.Surprise.chance then
		return nil
	end
	local names = Surprise.for_(Room.map)
	local last = table.find(names, lastSurprise or "")
	if last then
		table.remove(names, last)
	end
	return names[random:NextInteger(1, #names)]
end

-- Around half time: it's told, and a moment later it begins.
local function surprised(m: Match.Match, now: number)
	local kind = coming
	if kind and endsAt - now <= Config.Surprise.at then
		coming = nil
		for _, fighter in m.contest.fighters do
			if fighter.fresh and kind ~= "Moth" then
				return -- (somebody still learning has joined since)
			end
		end
		surprise = Surprises.new(kind, m, random:NextInteger(1, 99999), now + Config.Surprise.warn, random)
		showSurprise(now)
	end
	-- (Once it's over it's kept, for what it pays.)
	local s = surprise
	if s and not s.done and not s:step(now) then
		showSurprise(now)
	end
end

-- One of the round's cocoons: finer, if this is a round for it. `prize`: the one that's always good.
local function rollThing(prize: boolean): string
	local best = Things.roll(random, nil, prize)
	for _ = 2, if twist then Config.Twists[twist].rolls or 1 else 1 do
		local other = Things.roll(random, nil, prize)
		if Config.Rarities[other].order > Config.Rarities[best].order then
			best = other
		end
	end
	return best
end

-- Half way through, if it's that sort of round: one more cocoon, in the free spot nearest the middle.
local function bloom(m: Match.Match)
	local about = if twist then Config.Twists[twist] else nil
	if not about or not about.at or lateDone or endsAt - os.clock() > about.at then
		return
	end
	lateDone = true
	local at: Vector3?, best = nil, math.huge
	for _, spot in Room.Spots do
		local taken = false
		for id in m.things do
			taken = taken or (m:objectAt(id) - spot).Magnitude < 6
		end
		local far = Vector3.new(spot.X, 0, spot.Z).Magnitude + random:NextNumber()
		if not taken and far < best then
			at, best = spot, far
		end
	end
	if at then
		local id = 1
		while m.things[id] do
			id += 1
		end
		local rarity = Things.roll(random, about.least)
		m:addThing({ id = id, rarity = rarity, at = at })
		parts[id] = Things.create(id, rarity, at)
		show(id)
		onEvent({ kind = "bloom", object = id, at = at, power = rarity })
	end
end

-- Who turns up to fill a round this time, in order: the thief always, and the others by turns.
local function cast(): { number }
	local out: { number }, rest_: { number } = {}, {}
	for k, c in Config.Bots.cast do
		table.insert(if c.way == "thief" then out else rest_, k)
	end
	return table.move(shuffled(rest_), 1, #rest_, #out + 1, out)
end

-- How many fight in a round with this many people in it, over how many cocoons. (Somebody still learning
-- in it: one fewer to fight, and as many to go for.)
function RoundService.sizes(people: number, learning: boolean): (number, number)
	local n = if people >= R.enough then people else R.least
	return if people < R.enough and learning then R.gentle else n, math.floor(n * R.cocoonsPerFighter + 0.5)
end

local function addBot(m: Match.Match, home: Vector3)
	local c = crew
	if not c then
		return
	end
	local who = table.remove(c.waiting, 1) or random:NextInteger(1, #Config.Bots.cast)
	c.count += 1
	local id = "bot" .. c.count
	local character = Config.Bots.cast[who]
	local bot = Bodies.bot(id, character.name, botFolder, nil, character)
	bots[id] = bot
	Bodies.place(bot.model, home, -home)
	m:addFighter(bot.body, c.levels, who, character.weapon or anyWeapon(c.arms), anySlots(c.brought), c.level)
	arm(m, id)
end

local function dropBot(m: Match.Match, id: string, now: number)
	m:removeFighter(id, now)
	bots[id].model:Destroy()
	bots[id] = nil
end

-- Somebody's gone home, or one more cocoon has come: there are always people with empty hands to come
-- for the ones who have something. And with enough real people in it, whichever computer players aren't
-- needed for that go, one by one, as soon as their hands are empty.
local function fill(m: Match.Match, now: number)
	local fighters, people, things = 0, 0, 0
	for id in m.contest.fighters do
		fighters += 1
		people += if riders[id] then 1 else 0
	end
	for _ in m.things do
		things += 1
	end
	if fighters < math.min(R.most, things + (if people >= R.enough then 1 else R.spare)) then
		addBot(m, m:quietest())
		tally()
	elseif people >= R.enough and fighters > things + 1 then
		for id in bots do
			if not m.contest.fighters[id].holding then
				dropBot(m, id, now)
				tally()
				break
			end
		end
	end
end

local function look(now: number): boolean
	clear()
	local chosen = choose()
	if #chosen == 0 then
		return false
	end
	number += 1
	local m = Match.new(random, onEvent)
	match = m
	twist = RoundService.roll(chosen)
	lastTwist, lateDone = twist, false
	coming = RoundService.surprise(chosen, twist)
	lastSurprise = coming or lastSurprise
	local about = if twist then Config.Twists[twist] else nil
	if about then
		m.contest.run, m.contest.grip, m.contest.wait = about.run or 1, about.grip or 1, about.wait or 1
	end
	state:SetAttribute("Twist", twist)
	local arrivals = shuffled(Room.Arrivals)
	for k, player in chosen do
		seat(m, player, arrivals[k], k, true)
	end
	-- Computer players fill the rest, trained the same as the players they meet.
	local learning = false
	for _, player in chosen do
		learning = learning or RoundService.learning(player)
	end
	local fighters, things = RoundService.sizes(#chosen, learning)
	local levels: Stats.Levels = { speed = 0, strength = 0, power = 0, grip = 0 }
	local brought, level = 0, 0
	local arms: { string } = {}
	for _, player in chosen do
		table.insert(arms, RoundService.weapon(player))
		level += RoundService.skill(player) / #chosen
		for _, name in RoundService.slots(player) do
			brought += if name ~= "" then 1 / #chosen else 0
		end
		local theirs = RoundService.levels(player)
		levels.speed += theirs.speed / #chosen
		levels.strength += theirs.strength / #chosen
		levels.power += theirs.power / #chosen
		levels.grip += theirs.grip / #chosen
	end
	-- (And about as good. Against each player they're as good as that player; this is for each other.)
	local rung = if #chosen < fighters then Skill.rung(level) else nil
	state:SetAttribute("Rivals", rung)
	crew = { levels = levels, brought = math.min(Config.Slots, math.floor(brought + Skill.blend(Config.Bots.brings, level) + 0.5)), level = level, waiting = cast(), count = 0, arms = RoundService.arms(arms) }
	for k = #chosen + 1, fighters do
		addBot(m, arrivals[k])
	end
	local spots = shuffled(Room.Spots)
	local rarities: { string } = {}
	local plainest: number
	local storm = RoundService.storm()
	state:SetAttribute("Storm", if storm then true else nil)
	local more = math.max(if about then about.extra or 0 else 0, if storm then Config.Storm.extra else 0)
	for id = 1, math.min(things + more, fighters - 1) do
		rarities[id] = rollThing(id <= (if storm then Config.Storm.prizes else 1))
	end
	-- (In somebody's first battle there's something to dream about: never less than a Legendary.)
	for _, player in chosen do
		if RoundService.first(player) == 1 and Config.Rarities[rarities[1]].order < Config.Rarities.Legendary.order then
			rarities[1] = "Legendary"
		end
	end
	-- (The first of them is the prize. It could be anywhere: right in the middle, the computer players
	-- would be on it before anybody else got near. The season's takes the place of the plainest; so does
	-- one the owner has asked for.)
	for _, extra in { RoundService.season, RoundService.special } do
		plainest = 1
		for id, rarity in rarities do
			if Config.Rarities[rarity].order < Config.Rarities[rarities[plainest]].order then
				plainest = id
			end
		end
		rarities[plainest] = extra() or rarities[plainest]
	end
	for id, rarity in rarities do
		m:addThing({ id = id, rarity = rarity, at = spots[id] })
		parts[id] = Things.create(id, rarity, spots[id])
		show(id)
	end
	state:SetAttribute("Number", number)
	state:SetAttribute("Fighters", fighters)
	tally()
	for player, ticket in aboard do
		ticket.vote = false
		player:SetAttribute("Voted", nil)
	end
	showArena(now)
	for id in m.contest.fighters do
		showFighter(id, now)
	end
	enter("Look", now, R.lookTime)
	return true
end

-- Someone arrived while a round is on: they take a computer player's place (one with empty hands, if there
-- is one) or an empty one, rather than watching until the next round.
local function joinIn(player: Player, now: number): boolean
	local m = match
	if not m or riders[Bodies.idOf(player)] or not (phase == "Look" or (phase == "Fight" and endsAt - now > R.joinIn)) then
		return false
	end
	local n = 0
	for _ in m.contest.fighters do
		n += 1
	end
	local spare: string? = nil
	for id in bots do
		if not m.contest.fighters[id].holding then
			spare = id
			break
		elseif n >= R.most then
			spare = id -- (full, and they all have something: one of them drops it)
		end
	end
	if spare then
		dropBot(m, spare, now)
	elseif n >= R.most then
		return false
	end
	seat(m, player, m:quietest(), 1, phase == "Look")
	tally()
	return true
end

-- What happened, in Studio's Output, for tuning.
local function report(m: Match.Match, players: number)
	local n, same, grabs, computers = 0, 0, 0, 0
	for _ in bots do
		computers += 1
	end
	for id in m.things do
		n += 1
		grabs += m.report.grabs[id] or 0
		if m.report.won[id] and m.report.won[id] == m.report.atTen[id] then
			same += 1
		end
	end
	print(string.format("[Round %d] %d player(s), %d computer player(s). Cocoons changed hands %d times. %d of %d went to whoever had them with ten seconds left.", number, players, computers, grabs, same, n))
	for id, body in m.bodies do
		if not body.bot then
			local won = "nothing"
			for object, who in m.report.won do
				if who == id then
					won = m.things[object].rarity
				end
			end
			print(string.format("  %s: won %s, held one for %d s, was hit %d times, knocked out %d", body.name, won, math.floor(m.report.held[id] + 0.5), m.report.hitsOn[id], m.report.outs[id]))
		end
	end
end

local function finish(now: number)
	local m = match
	if not m then
		return
	end
	local won = m:finish()
	local wins: { { [string]: any } } = {}
	local pay: { [string]: number } = {}
	local P = Config.Economy.pay
	for id in riders do
		pay[id] = P.round + math.min(P.secondsMost, math.floor(m.report.held[id] or 0)) * P.second
	end
	for id, thing in m.things do
		local who = won[id]
		table.insert(wins, { object = id, rarity = thing.rarity, who = who, name = if who then nameOf(who) else nil })
		local rider = if who then riders[who] else nil
		if rider then
			pay[rider.body.id] += P.win
			Steady.run("Win", RoundService.onWin, rider.player, thing.rarity)
		end
	end
	table.sort(wins, function(a, b)
		return Config.Rarities[a.rarity].order > Config.Rarities[b.rarity].order
	end)
	-- What each did, and who was best at each thing. (Being best pays a little.)
	local did: { [string]: { hits: number, outs: number, held: number, steals: number, longest: number } } = {}
	for id in m.contest.fighters do
		local d = m.report.did[id]
		did[id] = { hits = if d then d.hits else 0, outs = if d then d.outs else 0, held = math.floor(m.report.held[id] or 0), steals = if d then d.snatched else 0, longest = math.floor(m.report.longest[id] or 0) }
	end
	local best: { { [string]: any } } = {}
	for _, kind in { "held", "hits", "outs" } do
		local who: string?, most = nil, 0
		for id, d in did do
			local n = (d :: any)[kind] :: number
			if n > most or (n == most and n > 0 and who and id < who) then
				who, most = id, n
			end
		end
		if who then
			table.insert(best, { kind = kind, who = who, name = nameOf(who), n = most })
			if pay[who] then
				pay[who] += P.best
			end
		end
	end
	-- A steal in the last seconds that stuck: a little extra, and the results say so.
	local steals = m:lastSteals()
	for _, s in steals do
		if pay[s.who] then
			pay[s.who] += P.steal
		end
	end
	-- And what the round's surprise was worth to each of them.
	local extra: { [string]: number }, about: Surprises.Told? = {}, nil
	local s = surprise
	if s then
		extra, about = s:finish(won)
		showSurprise(now)
	end
	for _, more in { extra, m.bonus } do
		for id, amount in more do
			if pay[id] then
				pay[id] += amount
			end
		end
	end
	local top = steals[1]
	local lastSteal = if top then { object = top.object, rarity = m.things[top.object].rarity, who = top.who, name = top.name, from = top.from, fromName = top.fromName, left = top.left } else nil
	-- (Good rivals pay better: getting good is never a bad idea.)
	local rung = Config.Skill.rungs[tonumber(state:GetAttribute("Rivals")) or 0]
	local better = 1 + (if rung then rung.pay else 0)
	for id, rider in riders do
		pay[id] = math.floor(Economy.roundPay(pay[id], RoundService.income(rider.player)) * better + 0.5)
	end
	Net.event("Results"):FireAllClients({ number = number, wins = wins, pay = pay, did = did, best = best, lastSteal = lastSteal, surprise = about })
	-- (Somebody new who got here half way through hasn't had a round yet: the next one's on the house.)
	for _, rider in riders do
		local ticket = aboard[rider.player]
		if ticket and not rider.whole and not ticket.again and RoundService.learning(rider.player) then
			ticket.again = true
			rider.player:SetAttribute("Staying", true)
			RoundService.onStay(rider.player)
		end
	end
	local players, computers, others = 0, 0, -1
	for _, body in m.bodies do
		others += 1
		computers += if body.bot then 1 else 0
	end
	for _, rider in riders do
		players += 1
		Steady.run("Pay", RoundService.onPay, rider.player, pay[rider.body.id])
		local id = rider.body.id
		local d, w, b, late = m.report.did[id], 0, 0, 0
		local fine = 0
		for _, x in wins do
			w += if x.who == id then 1 else 0
			fine += if x.who == id and Config.Rarities[x.rarity].order >= Config.Rarities.Rare.order then 1 else 0
		end
		for _, x in best do
			b += if x.who == id then 1 else 0
		end
		for _, x in steals do
			late += if x.who == id then 1 else 0
		end
		Steady.run("Goals", RoundService.onReport, rider.player, {
			hits = if d then d.hits else 0,
			outs = if d then d.outs else 0,
			grabs = if d then d.grabs else 0,
			held = m.report.held[id] or 0,
			won = w,
			best = b,
			snatched = if d then d.snatched else 0,
			lastSteals = late,
			fires = if d then d.fires else 0,
			finer = fine,
			downs = m.report.outs[id] or 0,
			weapon = m.contest.fighters[id].weapon,
		})
		if d and rider.whole then
			Steady.run("Skill", RoundService.onPlayed, rider.player, {
				won = w,
				held = m.report.held[id] or 0,
				swings = d.swings,
				hits = d.hits,
				took = m.report.hitsOn[id] or 0,
				outs = m.report.outs[id] or 0,
				grabs = d.grabs,
				knocks = d.outs,
			}, computers / math.max(1, others), if rung then rung.name else nil)
		end
	end
	-- (Nobody sits the results out wound up in silk, or slow from what they were carrying.)
	for id, body in m.bodies do
		local fighter = m.contest.fighters[id]
		if fighter.outUntil then
			fighter.outUntil, fighter.health = nil, Config.Health.full
			body.still(false)
		end
		body.pace(fighter.stats.run)
		showFighter(id, now)
	end
	showHelpers()
	report(m, players)
	seenOff = false
	enter("Results", now, R.resultsTime)
end

-- Each player where they should be: caught if they moved faster than anyone can, or are somewhere
-- nobody could stand.
local WEDGED = 0.6 -- seconds
local function watch(m: Match.Match, now: number)
	for id, rider in riders do
		local fighter = m.contest.fighters[id]
		local feet = rider.body.feet()
		if fighter and feet then
			local run = math.max(fighter.stats.run, m.contest:pace(id, now))
			-- (Riding a moving platform.)
			if Room.riding(feet) then
				Motion.pushed(rider.track, 2)
			end
			-- (In ice, the server holds them still itself, in mid-air if that's where they were.)
			if m.iced[id] then
				Motion.placed(rider.track, feet)
				continue
			end
			-- (Inside something solid, where no legs could take them: a throw or a bad connection has wedged
			-- them there, or they're walking through walls. Back to where they last stood clear of it.)
			if not Room.walled(feet) then
				rider.clear, rider.wedged = feet, nil
			elseif not fighter.outUntil then
				local since = rider.wedged or now
				rider.wedged = since
				if now - since > WEDGED then
					rider.wedged = nil
					fighter.pending = nil
					rider.body.place(rider.clear or rider.home, rider.body.facing())
					continue
				end
			end
			local fast = not fighter.outUntil and not Motion.sample(rider.track, now, feet, run)
			local lost_ = not fighter.outUntil and not Motion.grounded(rider.track, now, feet, rider.body.flying())
			if fast or lost_ then
				local held, good = fighter.holding, if lost_ then rider.track.floor else rider.track.good
				Guard.note(rider.player, if lost_ then "air" else "speed", now)
				if held then
					m.contest:drop(id, now)
					m:settle()
					if good then
						m.things[held].at = good
						Things.lay(parts[held], good)
					end
				end
				fighter.pending = nil
				if (Motion.again(rider.track, now) or lost_ or phase == "Look") and good then
					rider.body.place(good, rider.body.facing())
				end
			end
		end
	end
end

local BUTTONS: { [string]: boolean } = { grab = true, action = true, drop = true, boost = true, unleash = true, ability1 = true, ability2 = true, ability3 = true, ability4 = true }
function RoundService.press(player: Player, button: unknown, now: number)
	local m = match
	local id = Bodies.idOf(player)
	local rider = riders[id]
	if button == "start" then
		-- (A vote to start without waiting any longer: counted on the next beat.)
		local ticket = aboard[player]
		if phase == "Break" and ticket and not ticket.vote then
			ticket.vote = true
			player:SetAttribute("Voted", true)
		end
		return
	end
	if phase ~= "Fight" or not m or not rider then
		return
	end
	if type(button) ~= "string" or not BUTTONS[button] then
		return
	end
	-- (So many a second at most.)
	local p: { left: number, at: number } = presses[player] or { left = Config.Movement.presses, at = now }
	p.left = math.min(Config.Movement.presses, p.left + (now - p.at) * Config.Movement.presses)
	p.at = now
	presses[player] = p
	if p.left < 1 then
		return
	end
	p.left -= 1
	if button == "grab" and now < rider.track.shutUntil then
		return
	end
	m:press(id, button, now)
end

-- More time for everyone, because somebody has used an Extra Time. Says why not, if it can't be now.
function RoundService.extend(player: Player, now: number): string?
	local X = Config.Extra
	if phase ~= "Fight" or not match or not riders[Bodies.idOf(player)] then
		return "Only in a round"
	elseif state:GetAttribute("Extra") ~= nil then
		return "Once a round: it's been used"
	elseif endsAt - now < X.least then
		return "Too close to the end"
	end
	endsAt += X.seconds
	state:SetAttribute("Extra", player.DisplayName)
	state:SetAttribute("EndsAt", serverTime() + endsAt - now)
	Net.event("Fight"):FireAllClients({ kind = "extra", who = Bodies.idOf(player), amount = X.seconds })
	return nil
end

-- They let go of what they held (they fell, or reset their character).
local function lost(player: Player)
	local m = match
	local id = Bodies.idOf(player)
	if m and riders[id] and phase == "Fight" then
		m.contest:drop(id, os.clock())
		m:settle()
	end
end

-- A player has a new body mid-round (they reset it): what they held stays where it fell, and they
-- come back in at their own arrival point.
local function onCharacter(player: Player, character: Model)
	Bodies.noCrowding(character)
	local was = riders[Bodies.idOf(player)]
	if was then
		Motion.pause(was.track)
	end
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				lost(player)
			end)
		end
	end)
	local id = Bodies.idOf(player)
	if aboard[player] then
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Humanoid", 10)
		task.wait()
		local rider, m = riders[id], match
		-- (Or they've gone home in the meantime: then it isn't the arena's any more.)
		if player.Character ~= character or not character.Parent or not aboard[player] then
			return
		elseif rider and m then
			place(rider)
			arm(m, id)
			m.paces[id] = nil
			character:SetAttribute("Trying", rider.trying)
			character:SetAttribute("Mastery", rider.rank)
		elseif not joinIn(player, os.clock()) then
			toStand(player)
		end
	end
end

-- The elevator has brought someone up. `paid`: what they get back if they leave before playing.
function RoundService.board(player: Player, paid: number, now: number)
	if aboard[player] then
		return
	end
	aboard[player] = { paid = paid, again = false, vote = false }
	player:SetAttribute("Place", "arena")
	if phase == "Idle" then
		rest(now)
	end
	if not joinIn(player, now) then
		toStand(player)
	end
end

-- Staying for another round.
function RoundService.again(player: Player, paid: number)
	local ticket = aboard[player]
	if ticket then
		ticket.again = true
		player:SetAttribute("Staying", true) -- (their friends' screens say so)
		ticket.paid = paid
	end
end

function RoundService.isAboard(player: Player): boolean
	return aboard[player] ~= nil
end
function RoundService.canStay(player: Player): boolean
	local ticket = aboard[player]
	-- (Not somebody who has only watched: they've paid for the next one already.)
	return ticket ~= nil and not ticket.again and phase == "Results" and riders[Bodies.idOf(player)] ~= nil
end

-- In the middle of a fight, with something still to be won.
function RoundService.fighting(player: Player): boolean
	return phase == "Fight" and riders[Bodies.idOf(player)] ~= nil
end

-- Going home, whatever's happening. Returns what they paid for a round they never played.
function RoundService.leave(player: Player): number
	local ticket = aboard[player]
	local id = Bodies.idOf(player)
	if match and riders[id] then
		match:removeFighter(id, os.clock())
		riders[id] = nil
		tally()
	end
	-- (Whatever was still over their head stays in the arena: nothing of it goes home on their shoulders.)
	for _, part in parts do
		local weld = part:FindFirstChild("Carry")
		if weld and weld:IsA("Weld") and weld.Part0 and player.Character and weld.Part0:IsDescendantOf(player.Character) then
			local at = part.CFrame.Position
			Things.lay(part, Vector3.new(at.X, 0, at.Z))
		end
	end
	local character = player.Character
	if character then
		for _, name in MARKS do
			character:SetAttribute(name, nil)
		end
		local root = Bodies.rootOf(character)
		if root then
			root.Anchored = false
		end
	end
	aboard[player] = nil
	player:SetAttribute("Staying", nil)
	player:SetAttribute("Voted", nil)
	return if ticket then ticket.paid else 0
end

local function onPlayer(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local won = Instance.new("IntValue")
	won.Name = "Won"
	won.Parent = stats
	stats.Parent = player
	player.CharacterAdded:Connect(function(character: Model)
		onCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		lost(player)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

local function onLeave(player: Player)
	local m = match
	local id = Bodies.idOf(player)
	if m and riders[id] then
		m:removeFighter(id, os.clock())
	end
	local ticket = aboard[player]
	riders[id] = nil
	aboard[player] = nil
	tally()
	if ticket and ticket.paid > 0 then
		RoundService.onQuit(player, ticket.paid)
	end
	satOut[player] = nil
	presses[player] = nil
	Guard.forget(player)
end

local function showAll(m: Match.Match, now: number)
	showHelpers()
	for id in parts do
		show(id)
	end
	for id in m.contest.fighters do
		showFighter(id, now)
	end
end

-- A beat of the whole thing.
function RoundService.step(now: number, dt: number)
	local m = match
	if phase == "Break" then
		local most, anyone = howLong(), false
		for _ in aboard do
			anyone = true
		end
		if not anyone then
			enter("Idle", now, 0)
		elseif endsAt - now > most then
			-- (More of them are here, or they've voted. It only ever comes down: nobody's wait gets longer
			-- because somebody else went home.)
			enter("Break", now, most)
		elseif now >= endsAt and not look(now) then
			enter("Break", now, 1)
		end
	elseif phase == "Look" then
		if next(riders) == nil then
			clear()
			rest(now)
		elseif m and now < endsAt then
			watch(m, now) -- (or someone could be standing at the best cocoon when it starts)
			m:warm(now)
		elseif m then
			m:open()
			enter("Fight", now, R.fightTime)
		end
	elseif phase == "Fight" and m then
		if next(riders) == nil then
			-- (Everyone has gone: nobody to finish it for.)
			clear()
			rest(now)
			return
		end
		-- (Each on its own: whatever goes wrong in one, the clock still runs out and somebody wins.)
		Steady.run("Watch", watch, m, now)
		Steady.run("Bloom", bloom, m)
		if endsAt - now > R.finalTime then
			Steady.run("Fill", fill, m, now) -- (nobody new in the countdown)
		end
		Steady.run("Surprise", surprised, m, now)
		Steady.run("Match", m.step, m, now, dt, math.max(0, endsAt - now))
		Steady.run("Screens", showAll, m, now)
		if now >= endsAt then
			Steady.run("Finish", finish, now)
			if phase == "Fight" then
				-- (It broke half way: once is enough, or cocoons would be won all over again.)
				seenOff = false
				enter("Results", now, R.resultsTime)
			end
		end
	elseif phase == "Results" then
		-- (The doors shut on whoever is going home before the arena is changed for the next round: they
		-- never see it go, or themselves on the stand.)
		if not seenOff and now >= endsAt - RoundService.doors then
			seenOff = true
			for _, rider in riders do
				local ticket = aboard[rider.player]
				if ticket and not ticket.again then
					RoundService.onDone(rider.player)
				end
			end
		end
		-- (They all want another: there's nobody left to read the results to.)
		local still, more = 0, 0
		for _, rider in riders do
			local ticket = aboard[rider.player]
			if ticket and not RoundService.going(rider.player) then
				still += 1
				more += if ticket.again then 1 else 0
			end
		end
		local eager = still > 0 and more == still
		if eager and endsAt - now > R.skip then
			enter("Results", now, R.skip)
		end
		if now >= endsAt then
			for player, ticket in aboard do
				-- (Whoever pressed for another has as good as voted to start it.)
				ticket.vote = ticket.vote or ticket.again
				ticket.again = false
				player:SetAttribute("Staying", nil)
			end
			clear()
			rest(now, eager)
		end
	end
end

function RoundService.start()
	RoundService.setMap(RoundService.mapFor(1))
	state:SetAttribute("Map", Room.map)
	enter("Idle", os.clock(), 0)
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(onLeave)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Net.event("Press").OnServerEvent:Connect(function(player: Player, button: unknown)
		local now = os.clock()
		if not Guard.allow(player, now) then
			return
		elseif player:GetAttribute("Place") == "domain" then
			RoundService.elsewhere(player, button, now)
		else
			RoundService.press(player, button, now)
		end
	end)
	local failed = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		beat += dt
		if beat >= BEAT then
			local gone = beat
			beat = 0
			failed = if Steady.run("Round", RoundService.step, os.clock(), gone) then 0 else failed + 1
			if failed >= 20 then
				-- (Two seconds of nothing but errors: this round is lost. Clear it away and start another.)
				failed = 0
				number += 1
				Steady.run("Round again", clear)
				Steady.run("Round again", rest, os.clock())
			end
		end
	end)
end

-- (For tests.)
function RoundService.peek(): { [string]: any }
	return { phase = phase, match = match, riders = riders, bots = bots, parts = parts, number = number, endsAt = endsAt }
end

return RoundService
