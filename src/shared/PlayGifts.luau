--!strict
-- (Build 129) The house's gifts for time spent in it: a ladder of eleven gifts a day, each opened
-- once a guest has played so many minutes that day (UTC), from a minute to two hours. Gilt (so
-- many minutes of the guest's own earning, never less than its own figure), XP, a Squad Overtime
-- and free Lucky Box opens (their odds shown on the box, as always: nothing bought). The server
-- counts the minutes and pays; a screen shows the ladder and what's next.
--
-- One honest shortcut, sold only while gifts are left that day: "Open every gift now" counts the
-- day's minutes as played, so every gift left opens at once. Nothing is ever lost by not buying.

local PlayGifts = {}

export type Kind = "gilt" | "xp" | "overtime" | "box"
export type Gift = {
	at: number, -- minutes played today
	kind: Kind,
	name: string,
	glyph: string,
	minutes: number?, -- gilt: minutes of the guest's own earning
	floor: number?, -- gilt: never less than this (and what a new guest gets)
	xp: number?,
	mult: number?, -- overtime: the squad earns this many times as much...
	seconds: number?, -- ...for this long
	box: string?, -- box: which Lucky Box is opened free
}

PlayGifts.Ladder = {
	{ at = 1, kind = "gilt", name = "A Purse of Gilt", glyph = "💰", minutes = 10, floor = 20000 },
	{ at = 3, kind = "xp", name = "150 XP", glyph = "⭐", xp = 150 },
	{ at = 6, kind = "gilt", name = "A Fuller Purse", glyph = "💰", minutes = 20, floor = 50000 },
	{ at = 10, kind = "overtime", name = "Squad Overtime ×2", glyph = "⏱", mult = 2, seconds = 600 },
	{ at = 15, kind = "gilt", name = "A Gilt Chest", glyph = "💎", minutes = 30, floor = 100000 },
	{ at = 20, kind = "box", name = "A Gilded Box", glyph = "🎁", box = "gilded" },
	{ at = 30, kind = "gilt", name = "A Gilt Vault", glyph = "🏦", minutes = 60, floor = 200000 },
	{ at = 45, kind = "overtime", name = "Squad Overtime ×3", glyph = "⏱", mult = 3, seconds = 900 },
	{ at = 60, kind = "box", name = "A Gilded Box", glyph = "🎁", box = "gilded" },
	{ at = 90, kind = "gilt", name = "The Grand Vault", glyph = "👑", minutes = 120, floor = 500000 },
	{ at = 120, kind = "box", name = "A Velvet Box", glyph = "🎀", box = "velvet" },
} :: { Gift }

PlayGifts.COUNT = #PlayGifts.Ladder
PlayGifts.LAST = PlayGifts.Ladder[#PlayGifts.Ladder].at

-- The day (UTC) a time falls on.
function PlayGifts.day(now: number): number
	return now // 86400
end

-- Whether gift `i` is open to a guest who's played `seconds` today.
function PlayGifts.ready(i: number, seconds: number): boolean
	local g = PlayGifts.Ladder[i]
	return g ~= nil and seconds >= g.at * 60
end

-- The first gift not yet taken (and its index), or nil when all are.
function PlayGifts.next(claimed: { [number]: boolean }): (Gift?, number?)
	for i, g in PlayGifts.Ladder do
		if not claimed[i] then
			return g, i
		end
	end
	return nil, nil
end

-- Seconds until the next gift not yet taken opens (0 if one is open now), or nil when all are taken.
function PlayGifts.wait(claimed: { [number]: boolean }, seconds: number): number?
	local g = PlayGifts.next(claimed)
	if not g then
		return nil
	end
	return math.max(0, g.at * 60 - seconds)
end

-- How many are open and not yet taken.
function PlayGifts.waiting(claimed: { [number]: boolean }, seconds: number): number
	local n = 0
	for i in PlayGifts.Ladder do
		if not claimed[i] and PlayGifts.ready(i, seconds) then
			n += 1
		end
	end
	return n
end

-- "4:05", "1:02:00".
function PlayGifts.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

return PlayGifts
