--!strict
-- What a player's device may send, and a note of anything odd. Every remote goes through
-- Guard.allow before anything else looks at it. A person playing sends a handful of messages a
-- second; a program can send thousands, and is shown the door.

local Guard = {}

local MOST, REFILL = 60, 30 -- messages kept in hand, and a second
local TOO_MANY = 900 -- turned away without a pause: nobody's thumbs do that

type Watch = { left: number, at: number, over: number, told: boolean, gone: boolean, notes: { [string]: number }, last: string }
local watched: { [Player]: Watch } = {}

local function of(player: Player, now: number): Watch
	local w = watched[player]
	if not w then
		w = { left = MOST, at = now, over = 0, told = false, gone = false, notes = {}, last = "" }
		watched[player] = w
	end
	return w
end

-- Whether to listen to this message at all.
function Guard.allow(player: Player, now: number): boolean
	local w = of(player, now)
	local gone = math.max(0, now - w.at)
	w.at = now
	w.left = math.min(MOST, w.left + gone * REFILL)
	if w.left >= 1 then
		w.left -= 1
		-- (A phone that froze sends a burst when it wakes: forgotten once things are calm.)
		w.over = math.max(0, w.over - gone * 30 - 0.5)
		w.told = w.told and w.over > 0
		return true
	end
	w.over += 1
	if w.over >= 60 and not w.told then
		w.told = true
		Guard.note(player, "flood", now)
	elseif w.over >= TOO_MANY and not w.gone then
		w.gone = true
		player:Kick("Your game sent too many messages at once. Please join again.")
	end
	return false
end

-- Something that can't happen by playing: counted, and shown to the owner (Services/Owner). Nobody
-- is thrown out for it: a bad connection can look like this too.
function Guard.note(player: Player, what: string, now: number)
	local w = of(player, now)
	w.notes[what] = (w.notes[what] or 0) + 1
	w.last = what
end

function Guard.notes(player: Player): { [string]: number }
	local w = watched[player]
	return if w then table.clone(w.notes) else {}
end

function Guard.forget(player: Player)
	watched[player] = nil
end

-- A name from a client: a short piece of text, or nothing.
function Guard.name(value: unknown, most: number?): string?
	return if type(value) == "string" and #value > 0 and #value <= (most or 40) then value else nil
end

-- A number from a client: a real one (never NaN or endless), or nothing.
function Guard.number(value: unknown, least: number, most: number): number?
	return if type(value) == "number" and value == value and value >= least and value <= most then value else nil
end

return Guard
