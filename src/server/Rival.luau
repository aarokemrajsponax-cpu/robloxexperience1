--!strict
-- What the first few battles have in them, so that nobody new is ever left with nothing going on.
--
-- Somebody's very first has a story in it. They've hardly got their hands on a cocoon when one of the
-- others comes running for it: that's how they find out what Boost and a shove are for. A while later it's the
-- thief who comes, and he doesn't give up till it's gone; and then he's the one to chase, and it's theirs
-- again if they go and get it. So before it's over they've kept one, lost one and taken one back, which is
-- all there is to it, and none of it was read off a screen.
--
-- In the ones after it (Config.First.gang) he's told his friends: once in each, everybody with nothing in his
-- hands goes for them at the same moment. Whoever still has their cocoon at the end of that has beaten the
-- lot of them, and is told so, and paid for it.
--
-- After those (Config.First.pack) there's no telling: they come together as often, and as many, as they're
-- good, at any moment, and sometimes it's only the one of them, who thought he'd try his luck.
--
-- And in every one but the first, a cocoon held in peace for too long brings somebody for it (Config.First.peace),
-- right up to the end: having one is when it should be hardest to stand still.
--
-- And for whoever hasn't once got their hands on one in all that time there's one who comes running right past them,
-- trips over his own feet and drops his. (Config.First.fumble: nobody should go home having held nothing at all.)
--
-- Nothing's made up: whoever's sent runs, swings and grabs by the same rules as anybody else, and somebody
-- quick enough may never be caught. The only favour is that whoever got it off them is so pleased with
-- himself that he forgets to hold on tight, and the rest leave him to them. (Config.First.rival; with only real people in a round there's
-- nobody to send, and no need to.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BotBrain = require(ReplicatedStorage.Shared.BotBrain)
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Skill = require(ReplicatedStorage.Shared.Skill)

local R, G, P, F, Q = Config.First.rival, Config.First.gang, Config.First.pack, Config.First.fumble, Config.First.peace

local Rival = {}
Rival.__index = Rival

-- What it needs to know of a round (Server/Match).
export type Round = {
	contest: Contest.Contest,
	brains: { [string]: BotBrain.Brain },
	where: (id: string) -> Vector3?,
	spare: (object: number, till: number) -> (), -- the other computer players leave that one alone until then
	pay: (who: string, much: number) -> (),
}
type Self = {
	who: string,
	battle: number, -- which of theirs it is
	stage: "keep" | "rob" | "gang" | "back" | "done",
	held: number, -- seconds they've had one in their hands, altogether
	since: number, -- when this stage began
	sent: { [string]: number }, -- who's after them, and until when
	thief: string?, -- who got it off them,
	object: number, -- and which it was
	robbed: boolean,
	regained: boolean,
	chased: number, -- how many have been sent after them
	-- (Past the first few battles.)
	waves: number, -- how many times they'll still get together,
	most: number, -- how many of them, at most
	at: number, -- and not before there's this much of it left
	random: Random?,
	peace: number, -- how long they've had one in their hands with nobody hitting them for it,
	after: number, -- and how much of that they get
	-- (In the first few.)
	empty: number, -- seconds they've had nothing in their hands, for as long as they never have
	fumbles: number, -- and how often somebody has dropped one for them
	clumsy: string?, -- who's on his way to do that, and since when
	clumsyAt: number,
}
export type Rival = typeof(setmetatable({} :: Self, Rival))

-- `level`: how good the others are, against them.
function Rival.new(who: string, battle: number, level: number?, random: Random?): Rival
	local waves, most, at = 1, G.most[math.min(battle, #G.most)], G.at
	if battle > G.to then
		local r = random or Random.new()
		-- (One and a half times is once, and every other time twice.)
		waves = math.floor(Skill.blend(P.times, level or 0.5) + r:NextNumber())
		most = math.max(2, math.floor(Skill.blend(P.most, level or 0.5) + r:NextNumber()))
		at = r:NextNumber(P.at[2], P.at[1])
	end
	return setmetatable({ who = who, battle = battle, stage = "keep", held = 0, since = 0, sent = {}, thief = nil, object = 0, robbed = false, regained = false, chased = 0, waves = waves, most = most, at = at, peace = 0, after = Skill.blend(Q.after, level or 0.5), empty = 0, fumbles = 0, clumsy = nil, clumsyAt = 0, random = random } :: Self, Rival)
end

-- That was one lot of them. Is there another to come?
local function done(self: Rival, now: number, left: number)
	self.waves -= 1
	self.held = 0
	if self.waves > 0 then
		self.stage, self.since, self.at = "keep", now, left - P.apart
	else
		self.stage, self.since = "done", now
	end
end

local function call(self: Rival, round: Round)
	for id in self.sent do
		local brain = round.brains[id]
		if brain and brain.sent == self.who then
			brain.sent = nil
		end
	end
	table.clear(self.sent)
end

-- Somebody with nothing in their hands goes after them: the thief if it's his turn, or whoever's nearest.
-- Handed back: who. (`quiet`: they aren't told.)
local function send(self: Rival, round: Round, now: number, long: number, thief: boolean, quiet: boolean?): string?
	local here = round.where(self.who)
	local best: string?, score = nil, math.huge
	for id, brain in round.brains do
		local them = round.contest.fighters[id]
		local at = round.where(id)
		if here and at and them and not them.outUntil and not them.holding and brain.sent == nil then
			local far = (at - here).Magnitude + (if (brain.who.way == "thief") == thief then 0 else 200)
			if far < score then
				best, score = id, far
			end
		end
	end
	if not best then
		return nil
	end
	round.brains[best].sent = self.who
	round.brains[best].asleep = false
	self.sent[best] = now + long
	self.chased += 1
	if not quiet then
		round.contest:tell({ kind = "hunt", who = best, target = self.who })
	end
	return best
end

-- Something was picked up. (Told by the match, as it happens.)
function Rival.grabbed(self: Rival, round: Round, now: number, left: number, event: Contest.Event)
	local object = event.object
	if not object or self.stage == "done" then
		return
	end
	if event.who == self.who then
		if self.robbed and object == self.object then
			self.regained = true
			self.stage, self.since = "done", now
			call(self, round)
		end
	elseif event.from == self.who and left > R.stop / 2 then
		-- That was theirs. Whoever has it now hasn't got much of a hold on it, and he's theirs to deal with.
		call(self, round)
		self.robbed = true
		self.thief, self.object = event.who, object
		self.stage, self.since = "back", now
		local it, me = round.contest.objects[object], round.contest.fighters[self.who]
		if it and me then
			it.maxGrip = Config.Weapons[me.weapon].grip * me.stats.hit * (R.blows - 0.5)
			it.grip = it.maxGrip
		end
		round.spare(object, now + R.chase)
		-- (And he's so pleased with himself that he stops to laugh about it.)
		local brain = if event.who then round.brains[event.who] else nil
		if brain then
			brain.gloats, brain.smug = now + R.gloat, now + R.chase
		end
		-- (While they see red.)
		round.contest:give(self.who, "Zoom", now + R.gloat + R.rage)
		round.contest:tell({ kind = "rage", who = self.who })
	end
end

-- Nothing in their hands for all that time: whoever's nearest with one comes their way, trips, and it rolls free.
local function trip(self: Rival, round: Round, now: number, dt: number, left: number)
	local me = round.contest.fighters[self.who]
	if self.battle > G.to or not me then
		return
	end
	-- (Had one, and lost it? Then they know how it goes, and nobody's doing them any more favours.)
	self.empty = if me.holding then -math.huge else self.empty + dt
	local here = round.where(self.who)
	local he = self.clumsy
	if he then
		local brain, them, at = round.brains[he], round.contest.fighters[he], round.where(he)
		local object = if them then them.holding else nil
		if brain and object and at and here and not me.holding and left > F.stop / 2 then
			if (at - here).Magnitude > F.near and now - self.clumsyAt < F.long then
				return
			end
			self.empty = 0
			self.fumbles += 1
			round.contest:drop(he, now)
			round.spare(object, now + F.spare)
			round.contest:tell({ kind = "fumble", who = he, target = self.who, object = object })
		end
		-- (Or somebody else has had it off him on the way: that's one lying about too.)
		if brain then
			brain.visits = nil
		end
		self.clumsy = nil
		return
	end
	if self.empty < F.after or self.fumbles >= F.most or left <= F.stop or me.outUntil then
		return
	end
	local best: string?, near = nil, math.huge
	for id in round.brains do
		local them, at = round.contest.fighters[id], round.where(id)
		if here and at and them and them.holding and (at - here).Magnitude < near then
			best, near = id, (at - here).Magnitude
		end
	end
	if best then
		round.brains[best].visits = self.who
		self.clumsy, self.clumsyAt = best, now
	end
end

-- Whoever was sent has had their time, or got what they came for.
local function tire(self: Rival, round: Round, now: number)
	for id, till in self.sent do
		local brain, them = round.brains[id], round.contest.fighters[id]
		if not brain or not them or now >= till or them.holding then
			if brain and brain.sent == self.who then
				brain.sent = nil
			end
			self.sent[id] = nil
		end
	end
end

-- Left in peace with one for too long: somebody comes.
local function peace(self: Rival, round: Round, now: number, dt: number, left: number)
	local me = round.contest.fighters[self.who]
	local it = if me and me.holding then round.contest.objects[me.holding] else nil
	if self.battle < 2 or not me or not it or now - math.max(me.hurtAt, it.hurtAt) < 1 or next(self.sent) ~= nil or left <= Q.stop then
		self.peace = 0
		return
	end
	self.peace += dt
	if self.peace >= self.after then
		self.peace = 0
		send(self, round, now, Q.long, false)
	end
end

function Rival.step(self: Rival, round: Round, now: number, dt: number, left: number)
	trip(self, round, now, dt, left)
	tire(self, round, now)
	peace(self, round, now, dt, left)
	if self.stage == "done" then
		return
	end
	local me = round.contest.fighters[self.who]
	if not me or left <= (if self.battle > 1 and self.stage ~= "gang" then G.stop elseif self.battle > 1 then 0 else R.stop) then
		call(self, round)
		self.stage = "done"
		return
	end
	self.held = if me.holding then self.held + dt elseif self.battle > 1 then 0 else self.held
	if self.stage == "back" then
		if now - self.since > R.chase then
			self.stage, self.since = "done", now
		end
	elseif self.stage == "gang" then
		if not me.holding then
			-- (They let go of it: so much for that.)
			call(self, round)
			done(self, now, left)
		elseif now - self.since >= G.long then
			call(self, round)
			done(self, now, left)
			round.pay(self.who, G.pay)
			round.contest:tell({ kind = "gangBeat", who = self.who })
		end
	elseif not me.holding or me.outUntil then
		return
	elseif self.battle > 1 then
		if self.waves > 0 and self.held >= G.first and left <= self.at then
			local random = self.random
			if self.battle > G.to and random and random:NextNumber() < P.alone then
				-- One of them, all by himself: it's the thief, if he's about.
				send(self, round, now, G.long, true)
				done(self, now, left)
				return
			end
			-- All of them that can, at once.
			local n, nearest: string? = 0, nil
			for _ = 1, self.most do
				local who = send(self, round, now, G.long, false, true)
				nearest = nearest or who
				n += if who then 1 else 0
			end
			if n > 1 then
				self.stage, self.since = "gang", now
				me.boostAt = -math.huge
				round.contest:tell({ kind = "gang", who = nearest, target = self.who, amount = n })
			elseif n == 1 then
				call(self, round) -- (one's no gang: when there are more of them)
			end
		end
	elseif self.stage == "keep" then
		-- The first one: a fright, and gone again after a few seconds if they do anything about it.
		if self.held >= R.first and self.chased == 0 then
			send(self, round, now, R.fright, false)
		elseif self.chased > 0 and left <= R.at then
			self.stage, self.since = "rob", now
			send(self, round, now, math.huge, true)
		end
	elseif next(self.sent) == nil or (now - self.since > R.patience and self.chased < 3) then
		-- (Still theirs? Then he's brought a friend.)
		send(self, round, now, math.huge, false)
	end
end

return Rival
