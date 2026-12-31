--!strict
-- Somebody's first few minutes, the way the server and their own screen both see them.
--
-- The whole game comes first, in about ten seconds: the raccoon has their cocoon, they snatch it back, it opens
-- there and then in their hands, and out comes a giant that's theirs. Then there's PLAY. Everything else is told
-- once they're home from that first battle. There are five stars to get: snatch the cocoon back, open it, pick
-- the money up, use a machine, and beat the raccoon when he comes back for more.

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

-- They have a pet, and PLAY's what comes next.
function First.set(save: Kept): boolean
	return save.rides == 0 and save.step == First.PAD
end

-- Never been up to a battle, and got on with the rest of it all the same: it isn't for everybody.
function First.sitsOut(save: Kept): boolean
	return save.rides == 0 and save.step ~= First.OPEN and save.step ~= First.PAD
end
-- Whether the line at the top is still telling them what's next. Once all five stars are theirs it isn't, battle
-- or no battle: whoever would sooner stay down here is no less in need of an idea (Shared/Ideas).
function First.guided(save: Kept): boolean
	return save.step ~= 0 or (save.rides == 0 and not First.sitsOut(save))
end

-- Whether they've got a use yet for one of the things there are to press at home (Config.First.shows). Their
-- pets are there from the first one on.
function First.shows(save: Kept, name: string): boolean
	if name == "Pets" then
		return save.step ~= First.OPEN
	elseif name == "Shop" then
		-- (Whoever wants to buy something needn't wait for anything but the first battle, which is a minute away.)
		return save.rides >= 1
	elseif name == "Phone" and (First.sitsOut(save) or save.orin.phone) then
		-- (Games, and a pet to play with: something for them to do down here. And once they've had it out it stays.)
		return true
	end
	-- (Home from the first battle there are the rest of the stars to get, and then all this.)
	local from = Config.First.shows[name]
	if from and save.step ~= 0 and save.rides <= 1 then
		return false
	end
	return save.rides >= (from or 0)
end

-- Which of the buttons down the left Orin should be telling them about just now: the ones that turn up once
-- all five stars are theirs, and then those that come with the second battle. nil: none, or he has.
function First.buttons(save: Kept): string?
	local F = Config.Economy
	if save.step ~= 0 or save.rides < 1 or save.rides > F.learning + 3 or save.orin.tour then
		return nil
	elseif save.rides < F.learning then
		return if save.orin.buttons then nil else "buttons"
	end
	return if save.orin.buttons2 then nil else "buttons2"
end

-- Their first two rounds, which are what the guide is: plain ones, and no waiting.
function First.learning(save: Kept): boolean
	return save.rides <= Config.Economy.learning
end

-- And while the guide's on, the way to what's next is drawn for them without their asking. (Up to their second
-- battle. Home from that one nobody's leading them anywhere.)
function First.led(save: Kept): boolean
	return save.rides <= Config.First.led
end

-- How easy the computer players go on them, from 1 to 0: a bit less every battle. (Never so easy that nobody
-- comes near them: being left alone is the dullest thing that can happen to somebody.)
function First.ease(save: Kept): number
	return Config.First.ease[math.max(1, save.rides)] or 0
end

-- How much the screen helps in a round. 2: every step of the way, as it comes up. 1: only when they're stuck.
-- 0: they know how it goes. (Whoever hasn't won one yet goes on being helped for a while.)
function First.help(save: Kept): number
	local F = Config.First
	return if save.rides <= F.shown then 2 elseif First.learning(save) or (save.won == 0 and save.rides <= F.stuck) then 1 else 0
end

return First
