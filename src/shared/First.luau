--!strict
-- Somebody's first few minutes, the way the server and their own screen both see them.
--
-- Playing comes first. The raccoon has their cocoon; they snatch it back; and there's PLAY, about ten seconds
-- after they got here. Everything else is told once they're home from that first battle with something to
-- open. There are five stars to get: snatch the cocoon back, open one, pick the money up, use a machine, and
-- beat the raccoon when he comes back for more.

local Config = require(script.Parent.Config)

local First = {}

-- What's next, as it's saved (`step`; 0: all of it's done).
First.OPEN, First.PAD, First.TRAIN, First.FIGHT = 1, 2, 3, 4
First.STARS = 5

-- (What of a save it goes by.)
export type Kept = { step: number, rides: number, won: number, orin: { [string]: boolean } }

-- How many of the five stars somebody has.
function First.stars(save: Kept): number
	return if save.step == 0 then First.STARS elseif save.step == First.OPEN then (if save.orin.snatched then 1 else 0) else save.step
end

-- No battles yet: the raccoon still has their cocoon. (Nobody who has ever been up is kept out of them.)
function First.locked(save: Kept): boolean
	return save.step == First.OPEN and save.rides == 0 and not save.orin.snatched
end

-- Everything that isn't about getting to a first battle waits until they've been in one: a screen full of
-- buttons, and news of things they've never heard of, is how somebody new gets lost.
function First.fresh(save: Kept): boolean
	return save.step ~= 0 or save.rides == 0
end

-- Whether they've got a use yet for one of the things there are to press at home (Config.First.shows). Their
-- pets are there from the first one on.
function First.shows(save: Kept, name: string): boolean
	if name == "Pets" then
		return save.step ~= First.OPEN
	end
	-- (Home from the first battle there are the rest of the stars to get, and then all this.)
	local from = Config.First.shows[name]
	if from and save.step ~= 0 and save.rides <= 1 then
		return false
	end
	return save.rides >= (from or 0)
end

-- Their first few rounds: gentler rivals, plain rounds, no waiting.
function First.learning(save: Kept): boolean
	return save.rides <= Config.Economy.learning
end

-- And for a while after those the way to what's next is still drawn for them, without their asking.
function First.led(save: Kept): boolean
	return save.rides <= Config.First.led
end

-- How easy the computer players go on them, from 1 to 0. (All at once would be a cliff: a clumsy beginner
-- wins nearly nine of their first rounds in ten, and would win four in ten of the ones straight after.)
function First.ease(save: Kept): number
	local C = Config.First
	return if First.learning(save) then 1 else C.ease[save.rides - Config.Economy.learning] or 0
end

-- How much the screen helps in a round. 2: every step of the way, as it comes up. 1: only when they're stuck.
-- 0: they know how it goes. (Whoever hasn't won one yet goes on being helped for a while.)
function First.help(save: Kept): number
	local F = Config.First
	return if save.rides <= F.shown then 2 elseif First.learning(save) or (save.won == 0 and save.rides <= F.stuck) then 1 else 0
end

return First
