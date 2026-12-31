--!strict
-- The one who calls the battle (Fx/Voice says it). Few words, and only for what would make you look up: a
-- commentator who never stops is only noise. What matters more talks over what matters less; anything else
-- waits for nobody and simply isn't said.

local Voice = require(script.Parent.Parent.Fx.Voice)

local Caller = {}

-- `says`: any of these; `rank`: how much it matters; `gap`: not again within so many seconds; `once`: a battle.
type Call = { says: { string }, rank: number, gap: number?, once: boolean? }
local CALLS: { [string]: Call } = {
	look = { says = { "Pick a cocoon!", "Get ready!" }, rank = 1, once = true },
	go = { says = { "Snatch!" }, rank = 4, once = true },
	stole = { says = { "Snatched!", "Nice steal!" }, rank = 2, gap = 9 },
	robbed = { says = { "Stolen! Get it back!", "They've got your cocoon!" }, rank = 3, gap = 9 },
	full = { says = { "Your giant's ready!" }, rank = 2, once = true },
	unleashed = { says = { "Unleashed!" }, rank = 4, gap = 5 },
	giant = { says = { "Giant! Run!", "Look out! Giant!" }, rank = 3, gap = 12 },
	closing = { says = { "It's closing in!" }, rank = 3, once = true },
	ten = { says = { "Ten seconds!" }, rank = 4, once = true },
	three = { says = { "Three!" }, rank = 5 },
	two = { says = { "Two!" }, rank = 5 },
	one = { says = { "One!" }, rank = 5 },
	extra = { says = { "Extra time!" }, rank = 6, gap = 5 },
	won = { says = { "It's yours!", "You kept it!" }, rank = 6 },
	over = { says = { "Time's up!" }, rank = 6 },
}
Caller.CALLS = CALLS
local QUIET = 1.6 -- after something's been said, before anything that matters less than this...
local MATTERS = 3
local EACH = 0.35 -- one at a time, they're asked for beforehand

local said: { [string]: number } = {}
local once: { [string]: boolean } = {}
local lastAt = -math.huge
local asking: { string }? = nil
local askAt = 0

-- A new battle.
function Caller.begin()
	table.clear(once)
	if not asking then
		local all: { string } = {}
		for _, call in CALLS do
			for _, s in call.says do
				table.insert(all, s)
			end
		end
		asking = all
	end
end

-- Every one of them ready before it's needed. (Said a second late, "Snatch!" is no use to anybody.)
function Caller.step(now: number)
	local a = asking
	if a and #a > 0 and now >= askAt and Voice.on then
		askAt = now + EACH
		Voice.ready("Host", { table.remove(a) :: string })
	end
end

function Caller.call(what: string)
	local call, now = CALLS[what], os.clock()
	if (call.once and once[what]) or now - (said[what] or -math.huge) < (call.gap or 0) then
		return
	elseif call.rank < MATTERS and now - lastAt < QUIET then
		return
	end
	if Voice.say("Host", call.says[math.random(#call.says)], call.rank) then
		once[what], said[what], lastAt = true, now, now
	end
end

function Caller.hush()
	Voice.hush("Host")
end

return Caller
