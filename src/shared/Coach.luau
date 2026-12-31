--!strict
-- What might help somebody new this very moment of a battle, in a few words, and which button does it. One
-- thing at a time, and always the thing that matters: get to a cocoon, pick it up, hold on to it, get them
-- off it, get it back from whoever took it; and if there's none to be had, take somebody else's. Who's told,
-- and how soon, goes by how many battles they've been in (Shared/First) and by whether they're getting
-- anywhere: nobody is told to do what they're doing, or what they've done before. This only decides;
-- client/Controllers/Coach looks at the arena, and says it.

local Config = require(script.Parent.Config)

local Coach = {}

export type See = {
	phase: string,
	left: number, -- seconds, of the phase
	touch: boolean,
	swing: string, -- what the button says with their weapon in hand
	holding: boolean,
	free: boolean, -- there's one to go for
	reach: boolean, -- ...and it can be picked up from here
	taken: boolean, -- or somebody has one that could be got off them
	near: boolean, -- ...and a swing from here would meet them
	close: number?, -- how far off the nearest rival is
	hunted: number, -- 0 to 1: somebody's coming for what they're holding
	shove: boolean, -- it's ready
	boost: boolean,
	trick: { name: string, slot: number }?, -- a power that would help just now, that they've never used
	ring: boolean?, -- it's closing (Shared/Closing), and they're outside it or soon will be
	pet: boolean?, -- their meter's full, and they haven't pressed it
	thief: string?, -- somebody's just had theirs off them, and still has it: his name
}
-- `to`: what it's about, so that it can be seen whether they're getting any nearer to it.
export type Step = { id: string, text: string, hot: boolean, button: string?, clock: boolean?, to: string? } -- "free" or "taken"

local C, R = Config.Contest, Config.Round

function Coach.next(s: See): Step?
	local touch = s.touch
	if s.phase == "Look" then
		-- (Everybody's on the move already: whoever stands and waits for GO has nothing left to pick up.)
		if not s.free then
			return nil
		elseif s.reach then
			return { id = "ready", text = "Stay close to this one. You can grab it at GO!", hot = false, to = "free" }
		end
		return { id = "go", text = "Pick a cocoon, and get close to it.", hot = false, to = "free" }
	elseif s.phase ~= "Fight" then
		return nil
	end
	if s.ring then
		return { id = "ring", text = "The ring's closing! Run to the middle!", hot = true }
	elseif s.pet then
		return { id = "unleash", text = "Press it! Unleash your pet!", hot = true, button = "Unleash" }
	end
	if s.holding then
		if s.shove and s.close and s.close <= C.shoveReach then
			return { id = "shove", text = if touch then "Tap Shove to push them off!" else "Click to shove them off!", hot = true, button = "Hit" }
		elseif s.trick then
			return { id = "trick", text = (if touch then "Tap " else "Press " .. s.trick.slot .. " for ") .. s.trick.name .. "!", hot = true, button = "Ability" .. s.trick.slot }
		elseif s.boost and s.hunted >= 0.35 then
			return { id = "boost", text = if touch then "They want it! Tap Boost and run!" else "They want it! Press Q and run!", hot = true, button = "Boost" }
		end
		return { id = "hold", text = "Yours! Hold on to it till the clock hits 0.", hot = false, clock = true }
	end
	local late = s.left <= R.finalTime
	if s.thief then
		-- (Whatever else there is to be had: that one was theirs.)
		if s.near then
			return { id = "hit", text = if touch then "Tap " .. s.swing .. " till they drop it!" else "Click till they drop it!", hot = true, button = "Hit", to = "taken" }
		end
		return { id = "back", text = "Get it back from " .. s.thief .. "!", hot = true, to = "taken" }
	elseif s.free then
		if s.reach then
			return { id = "grab", text = if touch then "Tap Grab!" else "Press E to grab it!", hot = true, button = "Grab", to = "free" }
		end
		return { id = "go", text = if late then "There's still one to be had!" else "Grab a cocoon, any cocoon, and hold on to it.", hot = late, to = "free" }
	elseif s.taken then
		if s.near then
			return { id = "hit", text = if touch then "Tap " .. s.swing .. " till they drop it!" else "Click till they drop it!", hot = true, button = "Hit", to = "taken" }
		end
		return { id = "chase", text = if late then "Last chance to take one off somebody!" else "They're all held. Take one off somebody!", hot = late, to = "taken" }
	end
	return nil
end

-- How much somebody's helped, from how long they've been at it (`help`: First.help) and how they look to be
-- getting on. Whoever's lost is told each thing as it comes up, however many battles they've had; somebody who's
-- been here for ages is only told when they're stuck. And whoever has done this many of them before anybody could
-- say so (`knack`) knows how it goes, first battle or not.
Coach.KNACK = 3
function Coach.help(help: number, lost: boolean, knack: number, rides: number): number
	return if lost then (if rides <= Config.First.stuck then 2 else math.max(1, help)) elseif knack >= Coach.KNACK then 0 else help
end

-- How long one of them stays up, and for somebody who's lost,
Coach.STAYS, Coach.LINGERS = 6, 9
-- and how long they've to be getting nowhere before it's said. `help`: First.help. `times`: how often they've done
-- just that by themselves. `said`: how often it's been up in this round without them doing it. nil: it isn't
-- said at all. `lost`: they look it (Controllers/Body), so it's said sooner, and once or twice more.
local OFTEN, AGAIN = 2, 4
function Coach.patience(help: number, id: string, times: number, said: number, lost: boolean?): number?
	if said >= (if id == "trick" then 1 elseif lost then AGAIN else OFTEN) then
		return nil -- (they've seen it; they've other plans)
	elseif id == "back" and help > 0 then
		return 0.3 -- (it's running away with it: no use saying so later)
	elseif id == "ring" then
		return 0.2
	elseif id == "unleash" then
		return if times > 0 and not lost then nil else 0.2
	elseif id == "trick" then
		return 0.2 -- (once for each power: whoever has it, whenever it is)
	elseif lost then
		return if id == "hold" and times > 0 then nil elseif said > 0 then 5 else 0.4
	elseif help >= 2 then
		-- (Their very first battle: as each thing comes up, once. And again if nothing comes of it for a good while.)
		return if said > 0 then 14 elseif times < 1 then 0.4 else 9
	elseif help == 1 then
		return if id == "hold" or id == "ready" then nil elseif times < 1 then 6 else 14
	end
	-- (Anybody at all can stand there wondering.)
	return if id == "go" or id == "chase" then 20 else nil
end

return Coach
