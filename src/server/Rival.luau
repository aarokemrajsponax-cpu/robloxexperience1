--!strict
-- Somebody's very first battle has a story in it. They've hardly got their hands on a cocoon when one of the
-- others comes running for it: that's how they find out what Boost and a shove are for. A while later it's the
-- thief who comes, and he doesn't give up till it's gone; and then he's the one to chase, and it's theirs
-- again if they go and get it. So before it's over they've kept one, lost one and taken one back, which is
-- all there is to it, and none of it was read off a screen.
--
-- Nothing's made up: whoever's sent runs, swings and grabs by the same rules as anybody else, and somebody
-- quick enough may never be caught. The only favour is that whoever got it off them is so pleased with
-- himself that he forgets to hold on tight, and the rest leave him to them. (Config.First.rival; with only real people in a round there's
-- nobody to send, and no need to.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BotBrain = require(ReplicatedStorage.Shared.BotBrain)
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)

local R = Config.First.rival

local Rival = {}
Rival.__index = Rival

-- What it needs to know of a round (Server/Match).
export type Round = {
	contest: Contest.Contest,
	brains: { [string]: BotBrain.Brain },
	where: (id: string) -> Vector3?,
	spare: (object: number, till: number) -> (), -- the other computer players leave that one alone until then
}
type Self = {
	who: string,
	stage: "keep" | "rob" | "back" | "done",
	held: number, -- seconds they've had one in their hands, altogether
	since: number, -- when this stage began
	sent: { [string]: number }, -- who's after them, and until when
	thief: string?, -- who got it off them,
	object: number, -- and which it was
	robbed: boolean,
	regained: boolean,
	chased: number, -- how many have been sent after them
}
export type Rival = typeof(setmetatable({} :: Self, Rival))

function Rival.new(who: string): Rival
	return setmetatable({ who = who, stage = "keep", held = 0, since = 0, sent = {}, thief = nil, object = 0, robbed = false, regained = false, chased = 0 } :: Self, Rival)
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
local function send(self: Rival, round: Round, now: number, long: number, thief: boolean): boolean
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
		return false
	end
	round.brains[best].sent = self.who
	round.brains[best].asleep = false
	self.sent[best] = now + long
	self.chased += 1
	round.contest:tell({ kind = "hunt", who = best, target = self.who })
	return true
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
		self.robbed = true
		self.thief, self.object = event.who, object
		self.stage, self.since = "back", now
		call(self, round)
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
	end
end

function Rival.step(self: Rival, round: Round, now: number, dt: number, left: number)
	if self.stage == "done" then
		return
	end
	local me = round.contest.fighters[self.who]
	if not me or left <= R.stop then
		call(self, round)
		self.stage = "done"
		return
	end
	for id, till in self.sent do
		local brain, them = round.brains[id], round.contest.fighters[id]
		if not brain or not them or now >= till or them.holding then
			if brain and brain.sent == self.who then
				brain.sent = nil
			end
			self.sent[id] = nil
		end
	end
	self.held += if me.holding then dt else 0
	if self.stage == "back" then
		if now - self.since > R.chase then
			self.stage, self.since = "done", now
		end
	elseif not me.holding or me.outUntil then
		return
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
