--!strict
-- The present somebody gets for each day they play: which one is next, and what it's worth. The server
-- gives them (Services/Presents); the screens read the same sums. Days change when the goals' do.

local Config = require(script.Parent.Config)
local Goals = require(script.Parent.Goals)

local Presents = {}

-- What a save keeps: how many they've had, ever, and the day of the last.
export type Kept = { day: number, got: number }
export type Present = { cocoon: string?, minutes: number?, least: number? }

Presents.CARD = #Config.Presents

-- Whether there's one for them today.
function Presents.due(kept: Kept, now: number): boolean
	return kept.day < Goals.day(now)
end

-- The `n`th present somebody gets, and which place on its card that is.
function Presents.at(n: number): (Present, number)
	local k = (n - 1) % Presents.CARD + 1
	return Config.Presents[k], k
end

-- How many are ticked off on the card they're on. (A full one stays up until the next day starts another.)
function Presents.ticked(kept: Kept, now: number): number
	local n = kept.got % Presents.CARD
	return if n == 0 and kept.got > 0 and not Presents.due(kept, now) then Presents.CARD else n
end

-- What a money one comes to.
function Presents.pay(present: Present, income: number): number
	return math.ceil(math.max(present.least or 0, income * (present.minutes or 0) * 60))
end

return Presents
