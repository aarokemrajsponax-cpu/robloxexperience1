--!strict
-- Vespera's battle, on the server's side: when her gate is open, who has gone in and what they paid,
-- the battle itself (the rules are in Shared/Vespera), and what beating her is worth. Nothing a
-- screen sends is believed: it can ask to come in, to leave, to swing, and no more.
--
--   Idle     nobody's there
--   Gather   someone has gone in: the group waits on the garden terrace for others
--   Fight    she comes in, and it goes on until she's beaten or nobody can get up
--   Won, Lost  who got what, then everyone goes home, or back to the terrace to face her again
--
-- One battle at a time on a server. What every screen needs is kept in attributes: on
-- ReplicatedStorage.Vespera, on each fighter's character (Health, Out, Lives, Help and the rest), and
-- on the unseen markers in Workspace.Court that say where she and her moths are.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Domain = require(ReplicatedStorage.Shared.Domain)
local Eastern = require(ReplicatedStorage.Shared.Eastern)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Net = require(ReplicatedStorage.Shared.Net)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Steady = require(ReplicatedStorage.Shared.Steady)
local Vespera = require(ReplicatedStorage.Shared.Vespera)
local Mind = require(ReplicatedStorage.Shared.Mind)
local Guard = require(script.Parent.Parent.Guard)
local Motion = require(script.Parent.Parent.Motion)
local Bases = require(script.Parent.Bases)
local Bodies = require(script.Parent.Bodies)
local Lift = require(script.Parent.Lift)
local RoundService = require(script.Parent.RoundService)
local Track = require(script.Parent.Track)

local E = Config.Vespera
local BEAT = 0.1
local GIRTH = 4 -- how thick she is, for a weapon's reach

local Court = {}

type Stage = "Idle" | "Gather" | "Fight" | "Won" | "Lost"
type Guest = {
	player: Player,
	id: string,
	body: any,
	track: Motion.Track,
	arrived: boolean, -- through the gate, and here
	fighting: boolean,
	ready: boolean,
	seen: boolean, -- has watched her come in before
	skipped: boolean, -- and doesn't want to again
	again: boolean, -- has paid to go straight into another
	last: Vector3, -- where they were last seen (from the middle of the floor)
	presses: number,
	pressAt: number,
	pace: number,
}
type Helper = { owner: string?, kind: string?, at: Vector3, look: Vector3, untilTime: number, hitAt: number }
type Decoy = { at: Vector3, look: Vector3, untilTime: number }

local random = Random.new()
local stage: Stage = "Idle"
local endsAt = 0
local held = 0 -- they're let go at this time
local guests: { [string]: Guest } = {}
local fight: Vespera.Vespera? = nil
local contest: Contest.Contest? = nil
local helpers: { [string]: Helper } = {}
local decoys: { [string]: Decoy } = {}
local comets: { { who: string, at: Vector3, lands: number } } = {} -- on their way down
local began, day = 0, 0
local rules = { level = "Normal", double = false } -- for the next battle (the owner can change them)
local using = rules -- and the one that's on
local calledAt = -math.huge
-- The owner's: open or shut whatever the clock says, until then. After that it's the clock again.
local forced: { open: boolean, to: number }? = nil
local wasOpen: boolean? = nil
local toldSoon = 0
local beat, slow = 0, 1

-- Set by Main: the outside of the floor falls away, or is whole again.
Court.onFloor = function(_reach: number) end

local MARKS = { "Fighter", "Weapon", "Mastery", "Health", "Out", "Bubble", "Boost", "BoostReady", "Shield", "Grip", "Decoy", "Slot1", "Slot2", "Slot3", "Slot4", "Slot1Ready", "Slot2Ready", "Slot3Ready", "Slot4Ready", "Lives", "Help", "Rises" }

local state = Instance.new("Folder")
state.Name = "Vespera"
state.Parent = ReplicatedStorage

local markers = Kit.place("Court")
markers.Parent = Workspace

local function clock(): number
	return Workspace:GetServerTimeNow()
end
local function set(where: Instance, name: string, value: any)
	if where:GetAttribute(name) ~= value then
		where:SetAttribute(name, value)
	end
end
local function world(at: Vector3): Vector3
	return Domain.CENTRE + at
end

local function marker(name: string, at: CFrame, kind: string?)
	local p = markers:FindFirstChild(name)
	if not p then
		local new = Instance.new("Part")
		new.Name = name
		new:SetAttribute("Kind", kind)
		new.Size = Vector3.new(1, 1, 1)
		new.Transparency = 1
		new.Anchored = true
		new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = false, false, false, false
		new.CFrame = at
		new.Parent = markers
	elseif p:IsA("BasePart") then
		p.CFrame = at
	end
end

local function many(which: ((g: Guest) -> boolean)?): number
	local n = 0
	for _, g in guests do
		n += if not which or which(g) then 1 else 0
	end
	return n
end

-- To everyone in the Domain, and nobody else.
local function tell(e: { [string]: any })
	for _, g in guests do
		if g.arrived then
			Net.event("Boss"):FireClient(g.player, e)
		end
	end
end

local function enter(new: Stage, now: number, seconds: number)
	stage = new
	endsAt = now + seconds
	set(state, "Stage", new)
	set(state, "EndsAt", clock() + seconds)
	set(state, "Seconds", seconds)
end

---------------------------------------------------------------------------------------------------
-- The gate
---------------------------------------------------------------------------------------------------
function Court.isOpen(): boolean
	local f = forced
	if f then
		return f.open
	end
	return Eastern.window(clock()).open
end

local function gate()
	local now = clock()
	local w = Eastern.window(now)
	local f = forced
	if f and now >= f.to then
		forced, f = nil, nil
	end
	local open = Court.isOpen()
	set(state, "Open", open)
	set(state, "Closes", if f and f.open then f.to else w.to)
	set(state, "Opens", if f and not f.open then f.to else w.next)
	set(state, "Forced", f ~= nil)
	set(state, "Day", w.day)
	set(state, "Cost", E.cost)
	set(state, "Most", E.most)
	set(state, "Next", rules.level)
	set(state, "Double", rules.double)
	if wasOpen == false and open then
		Bases.news({ kind = "vespera", what = "open", owner = f ~= nil })
	elseif not open and w.next - now <= E.soon and toldSoon ~= w.next and not f then
		toldSoon = w.next
		Bases.news({ kind = "vespera", what = "soon", at = w.next })
	end
	wasOpen = open
end

-- Whether somebody could come in just now, and if not, why.
local function room(): (boolean, string)
	local v = fight
	if many() >= E.most then
		return false, "full"
	elseif stage == "Idle" or stage == "Gather" then
		return true, ""
	elseif stage == "Fight" and v and v.phase <= E.late and v.state ~= "won" and v.state ~= "lost" then
		return true, ""
	end
	return false, "wait"
end

---------------------------------------------------------------------------------------------------
-- Coming in and going home
---------------------------------------------------------------------------------------------------
-- Her floor and the terrace are level; whoever isn't on one of them isn't standing.
local GROUND: Motion.Ground = {
	footing = function(): number
		return Domain.CENTRE.Y
	end,
	outside = function(at: Vector3): boolean
		local here = at - Domain.CENTRE
		local v = fight
		if here.Y < -5 then
			return true
		elseif v then
			return Domain.flat(here) > v.reach + 1.5
		end
		return not Domain.floor(here, Domain.RADIUS)
	end,
	within = function(at: Vector3): Vector3
		local here, v = at - Domain.CENTRE, fight
		return if v then world(Domain.within(here, v.reach - 3)) else at
	end,
}

local function put(g: Guest, at: Vector3, look: Vector3)
	g.last = at
	g.body.place(world(at), look)
end

-- What a body needs before it can fight here.
local function arm(g: Guest)
	local character = g.player.Character
	local c = contest
	local fighter = c and c.fighters[g.id]
	if character then
		Bases.dress(g.player)
		character:SetAttribute("Fighter", g.id)
		local weapon = if fighter then fighter.weapon else RoundService.weapon(g.player)
		local rank = RoundService.mastery(g.player, weapon)
		character:SetAttribute("Weapon", weapon)
		character:SetAttribute("Mastery", if rank > 0 then rank else nil)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
	end
	g.pace = 0
end

-- Into the battle: she's as strong as however many face her.
local function join(g: Guest, k: number, n: number, now: number)
	local v, c = fight, contest
	if not v or not c then
		return
	end
	g.fighting, g.ready = true, false
	g.player:SetAttribute("Ready", nil)
	local save = Bases.saveOf(g.player)
	if save then
		save.vespera.paid = 0 -- (spent: the battle is on)
		g.seen, g.skipped = save.vespera.seen > 0, false
		g.player:SetAttribute("Seen", if g.seen then true else nil)
		save.vespera.seen += 1
		Bases.touch(g.player)
	end
	c:addFighter(g.id, Stats.of(RoundService.levels(g.player)), RoundService.weapon(g.player), RoundService.slots(g.player))
	v:join(g.id)
	arm(g)
	local at = Domain.arrive(k, n)
	put(g, at, -at)
end

-- Through the gate: to the terrace, or straight into the battle if it has only just begun.
local function arrive(g: Guest, now: number)
	g.arrived = true
	g.player:SetAttribute("Place", "domain")
	if stage == "Idle" then
		enter("Gather", now, E.gather)
	end
	if stage == "Gather" then
		arm(g)
		put(g, Domain.wait_(many(function(o)
			return o.arrived
		end)), Vector3.new(0, 0, -1))
	elseif stage == "Fight" and room() then
		join(g, 1, 1, now)
		local c = contest
		if c then
			-- (Safe while they take it in: they haven't seen what's already on its way.)
			c.fighters[g.id].bubbleUntil = now + 5
		end
		tell({ kind = "joined", name = g.player.DisplayName })
	else
		-- (It got away from them while the doors were shut.)
		Court.leave(g.player)
		Bases.show(g.player, "vespera", { what = "wait" })
	end
end

local function strip(player: Player)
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
	player:SetAttribute("Ready", nil)
	player:SetAttribute("Seen", nil)
end

-- Their entry again, and told so.
local function back(player: Player, amount: number)
	Bases.refund(player, amount)
	Bases.show(player, "vespera", { what = "refund", amount = amount })
end

-- Out of the battle, whatever is happening. Their entry comes back if it never began.
local function drop(g: Guest)
	guests[g.id] = nil
	helpers[g.id], helpers[g.id .. "!"], decoys[g.id] = nil, nil, nil
	if fight then
		fight:leave(g.id)
	end
	if contest then
		contest:removeFighter(g.id, os.clock())
	end
	local save = Bases.saveOf(g.player)
	if save and save.vespera.paid > 0 then
		local paid = save.vespera.paid
		save.vespera.paid = 0
		back(g.player, paid)
		Bases.touch(g.player)
	end
end

function Court.leave(player: Player)
	local g = guests[Bodies.idOf(player)]
	if not g or Lift.moving(player) then
		return
	end
	Lift.take(player, "home", function()
		drop(g)
		strip(player)
		Bases.arrive(player)
	end)
end

local function come(player: Player)
	local id = Bodies.idOf(player)
	if guests[id] or Lift.moving(player) or RoundService.isAboard(player) or player:GetAttribute("Place") ~= "home" or Bases.busy(player) then
		return
	end
	local save = Bases.saveOf(player)
	if not save then
		return
	elseif not Court.isOpen() then
		Bases.show(player, "vespera", { what = "shut" })
		return
	end
	local ok, why = room()
	if not ok then
		Bases.show(player, "vespera", { what = why })
		return
	elseif not Bases.charge(player, E.cost, "Vespera") then
		return -- (told what they're short of)
	end
	save.vespera.paid = E.cost
	local track = Motion.new()
	local g: Guest = {
		player = player,
		id = id,
		body = Bodies.ofPlayer(player, function(distance: number)
			Motion.pushed(track, distance)
		end, function(at: Vector3, from: Vector3?)
			Motion.placed(track, at, from)
		end),
		track = track,
		arrived = false,
		fighting = false,
		ready = false,
		seen = false,
		skipped = false,
		again = false,
		last = Domain.Terrace.at,
		presses = Config.Movement.presses,
		pressAt = os.clock(),
		pace = 0,
	}
	guests[id] = g
	local first = many() == 1
	Lift.take(player, "domain", function()
		if guests[id] == g then
			arrive(g, os.clock())
			if first and stage == "Gather" then
				Bases.news({ kind = "vespera", what = "gathering", who = player.UserId, name = player.DisplayName })
			end
		end
	end, world(if stage == "Fight" then Vector3.new(0, 4, 40) else Domain.Terrace.at))
end

---------------------------------------------------------------------------------------------------
-- What it's worth
---------------------------------------------------------------------------------------------------
-- What somebody gets for beating her: the first time in one of her days everything, and after that a
-- little. It's written into their save and handed over in one go, so it can't be had twice.
local function reward(player: Player, seconds: number): { [string]: any }
	local save = Bases.saveOf(player)
	if not save then
		return {}
	end
	local mine = save.vespera
	local R = E.reward
	local first = mine.day ~= day
	local times = if using.double then 2 else 1
	local got: { [string]: any } = { first = first, styles = {}, dust = 0, money = 0, record = mine.best == 0 or seconds < mine.best }
	mine.wins += 1
	mine.best = if mine.best == 0 then seconds else math.min(mine.best, seconds)
	local money = math.max(R.money.least, Bases.earns(player) * R.money.minutes * 60)
	if first then
		mine.day, mine.extra = day, 0
		got.dust = R.dust * times
		got.cocoon = R.cocoon
		got.money = math.floor(money)
		for name, chance in E.bonus do
			if random:NextNumber() * 100 < chance * times then
				if save.styles[name] then
					-- (Already theirs: worth a tenth of what it costs in her treasury.)
					for _, item in E.treasury do
						got.dust += if item.style == name then math.ceil(item.dust / 10) else 0
					end
				else
					table.insert(got.styles, name)
				end
			end
		end
	else
		mine.extra += 1
		got.dust = if mine.extra <= E.again.most then E.again.dust * times else 0
		got.money = math.floor(money * E.again.share)
	end
	mine.dust += got.dust
	Bases.pay(player, got.money)
	if got.cocoon then
		Bases.give(player, got.cocoon)
	end
	for _, name in got.styles do
		Bases.award(player, name, true)
		Bases.news({ kind = "vespera", what = "style", who = player.UserId, name = player.DisplayName, style = name })
	end
	Bases.touch(player)
	return got
end

Court.reward = reward -- (for tests)

local function finish(won: boolean, now: number)
	local v, c = fight, contest
	if not v or not c then
		return
	end
	c.open = false
	local seconds = math.floor(now - began + 0.5)
	local list = {}
	for id, f in v.fighters do
		local g = guests[id]
		if g then
			table.insert(list, {
				who = g.player.UserId, name = g.player.DisplayName, points = math.floor(f.points + 0.5),
				dealt = math.floor(f.dealt + 0.5), blooms = f.bloomed, saved = f.saved, answered = f.answered, falls = f.falls,
			})
		end
	end
	table.sort(list, function(a, b)
		return if a.points ~= b.points then a.points > b.points else a.who < b.who
	end)
	for id, g in guests do
		local got: { [string]: any } = {}
		if g.fighting then
			Track.vespera(g.player, won, v:reached())
		end
		if g.fighting and v:earned(id) then
			if won then
				got = reward(g.player, seconds)
			else
				got = { money = math.floor(E.cost * E.tried[v:reached()]) }
				Bases.pay(g.player, got.money)
			end
			got.earned = true
			local save = Bases.saveOf(g.player)
			if save then
				-- (Lost before: she's a little gentler next time. Won: she isn't.)
				local mine = save.vespera
				mine.tries = if won then 0 else mine.tries + 1
				Mind.see(save.mind, "dared")
				got.gentler = not won and #list == 1 and (mine.tries - 1) * E.mercy.each < E.mercy.most - 1e-6
				if won and v:flawless(id) then
					mine.flawless += 1
					got.flawless = true
				end
				Bases.touch(g.player)
			end
		end
		got.left = v.health / math.max(1, v.most)
		got.cost = E.cost
		got.kind, got.won, got.seconds, got.list, got.phase = "result", won, seconds, list, v:reached()
		if g.arrived then
			Net.event("Boss"):FireClient(g.player, got)
		end
	end
	if won then
		-- (Whoever was down gets up for it.)
		for id, g in guests do
			local fighter = c.fighters[id]
			if fighter and fighter.outUntil then
				fighter.outUntil, fighter.health = nil, Config.Health.full / 2
				g.body.still(false)
			end
		end
		Bases.news({ kind = "vespera", what = "beaten", n = #list, seconds = seconds })
	end
	enter(if won then "Won" else "Lost", now, E.results)
end

---------------------------------------------------------------------------------------------------
-- The battle
---------------------------------------------------------------------------------------------------
local function clear()
	fight, contest = nil, nil
	table.clear(helpers)
	table.clear(decoys)
	table.clear(comets)
	markers:ClearAllChildren()
	for _, name in { "Phase", "Health", "MostHealth", "Guard", "OpenTo", "State", "BloomsTo", "Bloom1", "Bloom2", "Bloom3", "Bloom4", "Reach", "Level", "Limit" } do
		state:SetAttribute(name, nil)
	end
	Court.onFloor(Domain.RADIUS)
end

local function start(now: number)
	clear()
	using = table.clone(rules)
	rules = { level = "Normal", double = false }
	local c = Contest.new(function(): boolean
		return false
	end)
	c.mend = E.regen
	c.open = true
	contest = c
	began, day = now, Eastern.window(clock()).day
	local list: { Guest } = {}
	for _, g in guests do
		if g.arrived then
			table.insert(list, g)
		end
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	local tries = math.huge -- (what whoever has lost the least to her has lost)
	for _, g in list do
		local save = Bases.saveOf(g.player)
		tries = math.min(tries, if save then save.vespera.tries else 0)
	end
	local v = Vespera.new(random, using.level, tries)
	fight = v
	enter("Fight", now, E.limit)
	set(state, "Level", using.level)
	set(state, "Limit", clock() + E.limit)
	for k, g in list do
		join(g, k, #list, now)
		g.body.still(true)
	end
	held = now + E.film
	v:begin(now)
end

-- Whoever wants to face her again, straight back to the terrace: they've paid, and they're ready.
local function regather(now: number)
	clear()
	enter("Gather", now, E.gather)
	local n = 0
	for _, g in guests do
		if g.again then
			n += 1
			g.again, g.fighting, g.ready = false, false, true
			strip(g.player)
			g.player:SetAttribute("Ready", true)
			g.body.still(false)
			arm(g)
			put(g, Domain.wait_(n), Vector3.new(0, 0, -1))
		end
	end
end

-- Knocked out: down where they are, until a friend or their own strength gets them up.
local function fell(g: Guest)
	local c = contest
	local fighter = c and c.fighters[g.id]
	if c and fighter then
		fighter.health = 0
		fighter.outUntil = math.huge
		table.clear(fighter.effects)
		helpers[g.id], helpers[g.id .. "!"], decoys[g.id] = nil, nil, nil
		g.body.still(true)
	end
end

-- What the rules say has happened to somebody, done.
local HEAR: { [string]: (e: any, now: number) -> () } = {}

function HEAR.hurt(e, now)
	local g, c = guests[e.who], contest
	if not g or not c then
		return
	end
	local grip = if c:has(e.who, "Grip", now) then Config.Abilities.Grip.share or 1 else 1
	local did = c:harm(nil, e.who, e.amount * grip, 0, now, nil)
	if did == "out" then
		fell(g)
	elseif did == "hurt" and e.push then
		g.body.push(e.push.Unit, e.push.Magnitude)
	end
	e.ok = did == "safe" -- (it did nothing to them)
end
function HEAR.up(e, now)
	local g, c = guests[e.who], contest
	local fighter = c and c.fighters[e.who]
	if g and c and fighter then
		-- (Contest does the getting up, with a bubble; then their health is what it should be.)
		fighter.outUntil = now
		c:step(now, 0)
		fighter.health = Config.Health.full * (e.amount or 1)
		g.body.still(false)
	end
end
function HEAR.nectar(e)
	local c = contest
	local fighter = c and c.fighters[e.who]
	if fighter then
		fighter.health = math.min(Config.Health.full, fighter.health + (e.amount or 0))
	end
end
function HEAR.collapse()
	Court.onFloor(Domain.INNER)
	for _, g in guests do
		if g.fighting and Domain.flat(g.last) > Domain.INNER - 3 then
			local in_ = Domain.within(g.last, Domain.INNER - 6)
			put(g, Vector3.new(in_.X, 0, in_.Z), -in_)
		end
	end
end

-- Events, to what they do here and then to every screen in the Domain.
local function pass(now: number)
	local v, c = fight, contest
	if not v or not c then
		return
	end
	local shift = clock() - now
	local over: boolean? = nil
	for _, e in v:take() do
		local act = HEAR[e.kind]
		if act then
			act(e, now)
		end
		local h = e.hazard
		if h then
			-- (Their clocks are the server's, not this script's.)
			h.from += shift
			h.lands += shift
			h.ends += shift
		end
		if e.kind == "over" then
			over = e.ok == true
		end
		if e.kind ~= "struck" then
			tell(e :: any)
		else
			-- (Only whoever swung wants the number.)
			local g = guests[e.who or ""]
			if g then
				Net.event("Boss"):FireClient(g.player, { kind = "struck", who = e.who, amount = math.floor((e.amount or 0) + 0.5), ok = e.ok })
			end
		end
	end
	for _, e in c:take() do
		(e :: any).court = true
		for _, g in guests do
			if g.arrived then
				Net.event("Fight"):FireClient(g.player, e)
			end
		end
	end
	if over ~= nil and stage == "Fight" then
		finish(over, now)
	end
end

local function alive(id: string): boolean
	local c = contest
	local f = c and c.fighters[id]
	return f ~= nil and f.outUntil == nil
end

local function here(g: Guest): Vector3?
	local feet = g.body.feet()
	return if feet then feet - Domain.CENTRE else nil
end

-- What's within a weapon's reach, nearest first: her (0), or a moth's number.
local function reached(g: Guest, at: Vector3): { number }
	local v, c = fight, contest
	local fighter = c and c.fighters[g.id]
	if not v or not fighter then
		return {}
	end
	local w = Config.Weapons[fighter.weapon]
	local look = g.body.facing()
	local found: { { id: number, far: number } } = {}
	local function try(id: number, there: Vector3, thick: number)
		local gap = Vector3.new(there.X - at.X, 0, there.Z - at.Z)
		local far = math.max(0, gap.Magnitude - thick)
		if far <= w.reach and (far < 3 or gap.Unit:Dot(look) >= w.cone - 0.15) then
			table.insert(found, { id = id, far = far })
		end
	end
	if v.up < 5 then
		try(0, v.at, GIRTH)
	end
	for id, m in v.moths do
		try(id, m.at, 1)
	end
	table.sort(found, function(a, b)
		return if a.far ~= b.far then a.far < b.far else a.id < b.id
	end)
	local out = {}
	for k = 1, math.min(w.targets, #found) do
		table.insert(out, found[k].id)
	end
	return out
end

local function land(id: string, target: number, damage: number, now: number)
	local v = fight
	if not v then
		return
	elseif target == 0 then
		if v:strike(id, damage, now) == "guard" then
			tell({ kind = "guarded", who = id })
		end
	else
		v:swat(id, target, damage, now)
	end
end

local USE: { [string]: (g: Guest, at: Vector3, look: Vector3, now: number) -> () } = {}
function USE.Dash(g, _at, look)
	g.body.push(look, Config.Abilities.Dash.reach or 0)
end
function USE.Repel(g, at, _look, now)
	local v, a = fight, Config.Abilities.Repel
	if v then
		for id, m in table.clone(v.moths) do
			local gap = Vector3.new(m.at.X - at.X, 0, m.at.Z - at.Z)
			if gap.Magnitude <= (a.reach or 0) then
				m.at = Domain.within(m.at + (if gap.Magnitude > 0.1 then gap.Unit else m.look) * (a.push or 0), v.reach - 2)
				m.biteAt = now + 1.5
				v:swat(g.id, id, (a.damage or 0) * 2, now)
			end
		end
	end
end
-- (There are no cocoons to pull: nectar comes instead.)
function USE.Magnet(g, at)
	local v = fight
	if v then
		for _, d in v.drops do
			if (Vector3.new(d.at.X - at.X, 0, d.at.Z - at.Z)).Magnitude <= (Config.Abilities.Magnet.reach or 0) then
				d.at = Vector3.new(at.X, 0, at.Z)
			end
		end
	end
end
-- (It does everyone near some good.)
function USE.Wind(g, at)
	local c = contest
	for id, other in guests do
		local there = here(other)
		if c and id ~= g.id and alive(id) and there and (there - at).Magnitude <= 16 then
			local f = c.fighters[id]
			f.health = math.min(Config.Health.full, f.health + (Config.Abilities.Wind.health or 0) / 2)
		end
	end
end
function USE.Decoy(g, at, look, now)
	decoys[g.id] = { at = at, look = look, untilTime = now + (Config.Abilities.Decoy.time or 0) }
end
function USE.Helper(g, at, look, now)
	helpers[g.id] = { at = at - look * 3, look = look, hitAt = now + 0.6, untilTime = now + (Config.Abilities.Helper.time or 0) }
end
function USE.Guard(g, at, look, now)
	helpers[g.id .. "!"] = { owner = g.id, kind = "Guard", at = at - look * 3, look = look, hitAt = now + 0.6, untilTime = now + (Config.Abilities.Guard.time or 0) }
end
function USE.Hop(g, at, look)
	local v = fight
	if v then
		local far = Config.Abilities.Hop.reach or 0
		g.body.fling(world(at), world(Domain.within(at + look * far, v.reach - 2)))
	end
end
-- (Nobody to trade places with: they're simply somewhere else.)
function USE.Swap(g, at, look, now)
	local v, c = fight, contest
	if v and c then
		local to = Domain.within(at + look * 26, v.reach - 2)
		g.body.place(world(to), look)
		c:tell({ kind = "swapped", who = g.id, at = world(at), to = world(to) })
	end
end
-- (The nearest of her moths, or her.)
function USE.Hook(g, at, look, now)
	local v, about = fight, Config.Abilities.Hook
	if not v then
		return
	end
	local best: number?, bestFar = nil, about.reach or 0
	for id, m in v.moths do
		local far = Domain.flat(m.at - at)
		if far <= bestFar then
			best, bestFar = id, far
		end
	end
	if best then
		v.moths[best].at = Domain.within(at + look * 4, v.reach - 2)
		v:swat(g.id, best, about.blow or 0, now)
	elseif v.up < 5 and Domain.flat(v.at - at) <= (about.reach or 0) + GIRTH then
		land(g.id, 0, about.blow or 0, now)
	end
end
function USE.Comet(g, at, look, now)
	local v, c, about = fight, contest, Config.Abilities.Comet
	if v and c then
		local near = v.up < 5 and Domain.flat(v.at - at) <= (about.reach or 0) + GIRTH
		local to = if near then v.at else Domain.within(at + look * 18, v.reach - 2)
		to = Vector3.new(to.X, 0, to.Z)
		table.insert(comets, { who = g.id, at = to, lands = now + (about.wait or 0) })
		c:tell({ kind = "comet", who = g.id, at = world(to), amount = about.wait })
	end
end
-- (There are no rivals here: her moths are stopped in the air, and she feels it herself.)
local function hack(name: string)
	local about = Config.Abilities[name]
	USE[name] = function(g, at, _look, now)
		local v = fight
		if not v then
			return
		end
		for id, m in table.clone(v.moths) do
			if Vector3.new(m.at.X - at.X, 0, m.at.Z - at.Z).Magnitude <= (if name == "Trap" then 16 else about.reach or 0) then
				m.biteAt = now + (about.stick or about.time or 0) + 1
				v:swat(g.id, id, about.blow or 0, now)
			end
		end
		if v.up < 5 and Vector3.new(v.at.X - at.X, 0, v.at.Z - at.Z).Magnitude <= (about.reach or 0) + GIRTH then
			land(g.id, 0, about.blow or 0, now)
		end
	end
end
hack("Freeze")
hack("Glitch")
hack("Trap")

local function press(player: Player, button: unknown, now: number)
	local g = guests[Bodies.idOf(player)]
	local v, c = fight, contest
	if not g or not g.fighting or not v or not c or stage ~= "Fight" or now < held or not alive(g.id) or type(button) ~= "string" then
		return
	end
	-- (So many a second at most.)
	g.presses = math.min(Config.Movement.presses, g.presses + (now - g.pressAt) * Config.Movement.presses)
	g.pressAt = now
	if g.presses < 1 then
		return
	end
	g.presses -= 1
	local at = here(g)
	if not at then
		return
	end
	if button == "action" then
		if c:canHit(g.id, now) and now >= g.track.shutUntil then
			local fighter = c.fighters[g.id]
			c:hit(g.id, {}, now)
			v:answer(g.id, now)
			for _, target in reached(g, at) do
				land(g.id, target, Config.Weapons[fighter.weapon].damage * fighter.stats.hit, now)
			end
		end
	elseif button == "boost" then
		c:boost(g.id, now)
	elseif Contest.BUTTONS[button] then
		local slot = Contest.BUTTONS[button]
		local look = g.body.facing()
		-- (Nothing to pull: it isn't used up.)
		if c.fighters[g.id].slots[slot] == "Magnet" and next(v.drops) == nil then
			return
		end
		local name = c:use(g.id, slot, now, world(at), look)
		local use = if name then USE[name] else nil
		if use then
			use(g, at, look, now)
		end
	end
	pass(now)
end

local function company(now: number, dt: number)
	local v = fight
	if not v then
		return
	end
	for k = #comets, 1, -1 do
		local comet, c = comets[k], contest
		if now >= comet.lands then
			table.remove(comets, k)
			local about = Config.Abilities.Comet
			if c then
				c:tell({ kind = "crash", who = comet.who, at = world(comet.at) })
			end
			for id, m in table.clone(v.moths) do
				if Domain.flat(m.at - comet.at) <= (about.wide or 0) then
					v:swat(comet.who, id, about.blow or 0, now)
				end
			end
			if v.up < 5 and Domain.flat(v.at - comet.at) <= (about.wide or 0) + GIRTH then
				land(comet.who, 0, about.blow or 0, now)
			end
		end
	end
	for key, h in helpers do
		local about, id = Config.Abilities[h.kind or "Helper"], h.owner or key
		local g = guests[id]
		if now >= h.untilTime or not g or not alive(id) then
			helpers[key] = nil
			local p = markers:FindFirstChild("Helper" .. key)
			if p then
				p:Destroy()
			end
			continue
		end
		-- (The nearest moth, or her.)
		local to, target, far = v.at, 0, Domain.flat(v.at - h.at)
		if v.up >= 5 then
			to, target, far = g.last, -1, Domain.flat(g.last - h.at)
		end
		for m, moth in v.moths do
			local d = Domain.flat(moth.at - h.at)
			if d < far or target == -1 then
				to, target, far = moth.at, m, d
			end
		end
		local gap = Vector3.new(to.X - h.at.X, 0, to.Z - h.at.Z)
		if gap.Magnitude > 3.5 then
			h.at = Domain.within(h.at + gap.Unit * math.min(gap.Magnitude - 3, (about.run or 16) * dt), v.reach - 1)
			h.look = gap.Unit
		end
		if target >= 0 and now >= h.hitAt and gap.Magnitude < 6 then
			h.hitAt = now + (about.every or 1)
			land(id, target, about.damage or 0, now)
		end
		marker("Helper" .. key, CFrame.lookAt(world(h.at), world(h.at + h.look)), h.kind)
	end
	for id, d in decoys do
		if now >= d.untilTime or not alive(id) then
			decoys[id] = nil
		else
			d.at = Domain.within(d.at + d.look * 16 * dt, v.reach - 2)
		end
	end
end

-- Everyone where they should be. (As in the arena: Services/RoundService.)
local function watch(now: number)
	local c = contest
	for id, g in guests do
		local feet = if g.arrived then g.body.feet() else nil
		if not feet then
			continue
		end
		local fighter = c and c.fighters[id]
		if fighter and fighter.outUntil then
			continue
		end
		local run = if c and fighter then c:pace(id, now) else Config.Economy.homeRun[2]
		local fast = not Motion.sample(g.track, now, feet, run)
		local lost = not Motion.grounded(g.track, now, feet, false, GROUND)
		if fast or lost then
			local good = if lost then g.track.floor else g.track.good
			Guard.note(g.player, if lost then "air" else "speed", now)
			if good and (lost or Motion.again(g.track, now)) then
				g.body.place(good, g.body.facing())
			end
		end
		g.last = Vector3.new(feet.X - Domain.CENTRE.X, 0, feet.Z - Domain.CENTRE.Z)
		if c and fighter then
			local pace = c:pace(id, now)
			if math.abs(pace - g.pace) > 0.01 then
				g.pace = pace
				g.body.pace(pace)
			end
		elseif g.pace == 0 then
			g.pace = 20
			g.body.pace(20)
		end
	end
end

-- For every screen.
local function publish(now: number)
	local v, c = fight, contest
	if not v or not c then
		return
	end
	local shift = clock() - now
	local function at(t: number?): number?
		return if t and t > now and t < math.huge then math.floor((t + shift) * 10 + 0.5) / 10 else nil
	end
	set(state, "Phase", v.phase)
	set(state, "Health", math.ceil(v.health))
	set(state, "MostHealth", math.ceil(v.most))
	set(state, "Guard", v.guard)
	set(state, "OpenTo", at(v.openTo))
	set(state, "State", v.state)
	set(state, "Reach", v.reach)
	set(state, "BloomsTo", if #v.blooms > 0 then at(v.bloomsTo) else nil)
	local grown: { [number]: number } = {}
	for _, b in v.blooms do
		grown[b.k] = if b.lit then 100 else math.floor(b.charge * 99)
	end
	for k = 1, #Domain.Blooms do
		set(state, "Bloom" .. k, grown[k])
	end
	marker("Vespera", CFrame.lookAt(world(v.at + Vector3.new(0, v.up, 0)), world(v.at + v.look + Vector3.new(0, v.up, 0))))
	for id, m in v.moths do
		marker("Moth" .. id, CFrame.lookAt(world(m.at), world(m.at + m.look)))
	end
	for _, p in markers:GetChildren() do
		local id = string.match(p.Name, "^Moth(%d+)$")
		if id and not v.moths[tonumber(id) :: number] then
			p:Destroy()
		end
	end
	for id, g in guests do
		local fighter, f = c.fighters[id], v.fighters[id]
		local model = g.player.Character
		if model and fighter and f then
			set(model, "Health", math.ceil(fighter.health))
			set(model, "Out", fighter.outUntil ~= nil)
			set(model, "Lives", f.lives)
			set(model, "Help", if fighter.outUntil and f.help > 0 then math.floor(f.help * 100) else nil)
			set(model, "Rises", if fighter.outUntil and f.lives > 0 and f.outAt then at(f.outAt + v:back()) else nil)
			set(model, "Bubble", at(fighter.bubbleUntil))
			set(model, "Boost", at(fighter.boostAt + Config.Boost.time))
			set(model, "BoostReady", at(fighter.boostAt + Config.Boost.cooldown))
			for _, name in { "Shield", "Grip", "Decoy" } do
				set(model, name, at(fighter.effects[name]))
			end
			for k = 1, Config.Slots do
				local name = fighter.slots[k]
				local has = name ~= nil and name ~= ""
				set(model, "Slot" .. k, if has then name else nil)
				set(model, "Slot" .. k .. "Ready", if has then at(c:readyAt(id, k)) else nil)
			end
		end
	end
end

local function people(now: number): Vespera.People
	local out: Vespera.People = {}
	for id, g in guests do
		if g.fighting then
			local at = here(g)
			local decoy = decoys[id]
			out[id] = {
				at = at or g.last,
				seems = if decoy then decoy.at else nil,
				out = not at or not alive(id),
				hidden = false,
			}
		end
	end
	return out
end

function Court.step(now: number, dt: number)
	slow += dt
	if slow >= 1 then
		slow = 0
		gate()
	end
	set(state, "Count", many())
	if stage == "Idle" then
		return
	end
	local here_ = many(function(g)
		return g.arrived
	end)
	if stage == "Gather" then
		local ready = many(function(g)
			return g.arrived and g.ready
		end)
		set(state, "Ready", ready)
		watch(now)
		if here_ == 0 then
			if many() == 0 then
				enter("Idle", now, 0)
			end
		elseif ready == many() and endsAt - now > E.ready then
			enter("Gather", now, E.ready) -- (nobody left to wait for)
		elseif now >= endsAt then
			start(now)
			pass(now)
			publish(now)
		end
		return
	end
	local v, c = fight, contest
	if many() == 0 then
		clear()
		enter("Idle", now, 0)
		return
	end
	if v and c then
		if stage == "Fight" then
			if held > 0 and now >= held then
				held = 0
				for id, g in guests do
					if g.fighting and alive(id) then
						g.body.still(false)
					end
				end
			end
			c:step(now, dt)
			company(now, dt)
		end
		watch(now)
		v:step(now, dt, people(now))
		pass(now)
		publish(now)
	end
	local again = many(function(g)
		return g.again
	end)
	if (stage == "Won" or stage == "Lost") and (now >= endsAt or again == many()) then
		for _, g in table.clone(guests) do
			if not g.again then
				Court.leave(g.player)
			end
		end
		if again > 0 then
			regather(now)
		else
			-- (A moment for the doors; then there's nobody here, and it's Idle.)
			endsAt = now + 5
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The treasury
---------------------------------------------------------------------------------------------------
local function buy(player: Player, k: unknown)
	local item = if type(k) == "number" then E.treasury[k] else nil
	local save = Bases.saveOf(player)
	if not item or not save then
		return
	end
	local mine = save.vespera
	if item.style and save.styles[item.style] then
		return
	elseif item.pet and #save.pets >= Config.Economy.petsMost then
		Bases.show(player, "full", { most = Config.Economy.petsMost })
		return
	elseif mine.dust < item.dust then
		Bases.show(player, "vespera", { what = "dust", short = item.dust - mine.dust })
		return
	end
	mine.dust -= item.dust
	if item.style then
		Bases.award(player, item.style)
	elseif item.pet then
		Bases.addPet(player, item.pet, nil)
		Bases.show(player, "vespera", { what = "pet", id = item.pet })
	end
	Bases.touch(player)
end

local function call(player: Player)
	local g = guests[Bodies.idOf(player)]
	local now = os.clock()
	if g and stage == "Gather" and now - calledAt > 15 then
		calledAt = now
		Bases.news({ kind = "vespera", what = "call", who = player.UserId, name = player.DisplayName })
	end
end

---------------------------------------------------------------------------------------------------
-- The owner's (Services/Owner checks who's asking)
---------------------------------------------------------------------------------------------------
-- Opens the gate now, for this many minutes, whatever the clock says.
function Court.open(minutes: number)
	forced = { open = true, to = clock() + minutes * 60 }
	gate()
end
-- Shuts it until it's next due to open. A battle that's on is left to finish.
function Court.shut()
	forced = { open = false, to = Eastern.window(clock()).next }
	gate()
end
-- Back to the clock, with nothing special about the next battle.
function Court.reset()
	forced = nil
	rules = { level = "Normal", double = false }
	gate()
end
-- Stops a battle that has gone wrong: everyone home, with their entry back.
function Court.stop(): boolean
	if stage == "Idle" then
		return false
	end
	for _, g in table.clone(guests) do
		if stage == "Fight" and g.fighting then
			back(g.player, E.cost)
		end
		Court.leave(g.player)
	end
	if contest then
		contest.open = false
	end
	enter("Lost", os.clock(), 5)
	return true
end
-- What the next battle is like.
function Court.next(level: string, double: boolean)
	rules = { level = level, double = double }
	gate()
end
function Court.announce()
	Bases.news({ kind = "vespera", what = if Court.isOpen() then "open" else "soon", at = Eastern.window(clock()).next })
end

local ASK: { [string]: (player: Player) -> () } = {
	enter = come,
	leave = function(player: Player)
		Court.leave(player)
	end,
	ready = function(player: Player)
		local g = guests[Bodies.idOf(player)]
		if g and g.arrived and stage == "Gather" then
			g.ready = not g.ready
			player:SetAttribute("Ready", if g.ready then true else nil)
		end
	end,
	call = call,
	skip = function(player: Player)
		local g, v, now = guests[Bodies.idOf(player)], fight, os.clock()
		if g and g.fighting and g.seen and v and stage == "Fight" then
			g.skipped = true
			-- (She doesn't hurry past somebody who's still watching.)
			if many(function(o)
				return o.fighting and not o.skipped
			end) == 0 and now < held then
				held = now
				v:hurry(now)
				pass(now)
			end
		end
	end,
	again = function(player: Player)
		local g = guests[Bodies.idOf(player)]
		if not g or not g.arrived or g.again or (stage ~= "Won" and stage ~= "Lost") or Lift.moving(player) then
			return
		elseif not Court.isOpen() then
			Bases.show(player, "vespera", { what = "shut" })
			return
		end
		local save = Bases.saveOf(player)
		if save and Bases.charge(player, E.cost, "Vespera") then
			-- (It comes back if they change their mind before it begins, as it always does.)
			save.vespera.paid = E.cost
			g.again = true
			player:SetAttribute("Ready", true)
			Bases.touch(player)
		end
	end,
}

function Court.ask(player: Player, about: unknown)
	if type(about) == "string" and ASK[about] then
		ASK[about](player)
	elseif type(about) == "table" then
		buy(player, (about :: any).buy)
	end
end

function Court.start()
	enter("Idle", os.clock(), 0)
	gate()
	Bases.more.vespera = Court.ask
	RoundService.elsewhere = press
	-- (The HOME button, wherever they are.)
	local home = Bases.onHome
	Bases.onHome = function(player: Player)
		if guests[Bodies.idOf(player)] then
			Court.leave(player)
		else
			home(player)
		end
	end
	local function watchPlayer(player: Player)
		-- A new body in the middle of it (they reset it): down where the old one was, like anyone
		-- who's been knocked out.
		player.CharacterRemoving:Connect(function()
			local g = guests[Bodies.idOf(player)]
			if g and g.fighting and alive(g.id) and stage == "Fight" then
				fell(g)
			end
		end)
		player.CharacterAdded:Connect(function(character: Model)
			local id = Bodies.idOf(player)
			if not guests[id] or not guests[id].arrived then
				return
			end
			Motion.pause(guests[id].track)
			local last = guests[id].last -- (kept: until it's moved, the new body is back on the island)
			character:WaitForChild("HumanoidRootPart", 10)
			character:WaitForChild("Humanoid", 10)
			task.wait()
			local g = guests[id]
			if g and player.Character == character then
				arm(g)
				put(g, last, Vector3.new(0, 0, -1))
				g.body.still(g.fighting and not alive(id) and stage == "Fight")
			end
		end)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local g = guests[Bodies.idOf(player)]
		if g then
			drop(g)
		end
	end)
	local failed = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		beat += dt
		if beat >= BEAT then
			local gone = beat
			beat = 0
			failed = if Steady.run("Vespera", Court.step, os.clock(), gone) then 0 else failed + 1
			if failed >= 20 then
				-- (Two seconds of nothing but errors: everyone's brought home, rather than left there.)
				failed = 0
				Steady.run("Vespera's guests", Court.stop)
			end
		end
	end)
end

-- (For tests.)
function Court.peek(): { [string]: any }
	return { stage = stage, fight = fight, contest = contest, guests = guests, endsAt = endsAt, helpers = helpers, forced = forced, rules = rules }
end

return Court
