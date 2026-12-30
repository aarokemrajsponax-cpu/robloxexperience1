--!strict
-- Silk: a cocoon of your own, spun a little further by everything you do in a battle, whoever wins it.
--
-- (More than half of a new player's battles end with somebody else holding the cocoon. All of it used to have been for
-- nothing then, and that's when people went home. Now a battle always leaves you nearer to something you
-- keep.) Which cocoon it's going to be is known from the start, and it's the same for everybody: there's no
-- luck in it, and it's never for sale. The server does the counting (Services/RoundService and Bases).

local Config = require(script.Parent.Config)

local Silk = {}

export type Kept = { n: number, spun: number } -- how much there is of the one they're on, and how many they've made
export type Did = { hits: number, outs: number, grabs: number, snatched: number }

local C = Config.Silk

-- What this much of a battle is worth: seconds of holding one, and what they did.
function Silk.of(did: Did?, held: number): number
	local n = math.min(math.floor(held), C.most.hold) * C.hold
	if did then
		n += math.min(did.hits, C.most.hits) * C.hit
		n += math.min(did.outs, C.most.outs) * C.out
		n += math.min(did.grabs, C.most.grabs) * C.grab
		n += math.min(did.snatched, C.most.steals) * C.steal
	end
	return math.floor(n)
end

-- How much the next one takes, for somebody who has made this many.
function Silk.need(spun: number): number
	return C.needs[math.min(spun + 1, #C.needs)]
end

-- And what it'll be: a set list first, then the same few round and round.
function Silk.cocoon(spun: number): string
	if spun < #C.cocoons then
		return C.cocoons[spun + 1]
	end
	return C.after[(spun - #C.cocoons) % #C.after + 1]
end

-- Some more of it. Returns the cocoons that finished, if any did.
function Silk.add(kept: Kept, amount: number): { string }
	local made: { string } = {}
	kept.n += math.max(0, amount)
	while kept.n >= Silk.need(kept.spun) do
		kept.n -= Silk.need(kept.spun)
		table.insert(made, Silk.cocoon(kept.spun))
		kept.spun += 1
	end
	return made
end

return Silk
