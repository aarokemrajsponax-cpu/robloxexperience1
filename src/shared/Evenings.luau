--!strict
-- The Evening Calendar: seven evenings at the house, a present for each, one a day. Come any day
-- and open the next; miss a day and nothing is lost (the week waits for you). The seventh is the
-- best of them, and then a new week begins. Every present is shown before it's opened, exactly as
-- it is: nothing is random, and nothing here is sold.
--
-- The day turns at midnight UTC, the same moment for everyone, and the calendar says when.

local Fortune = require(script.Parent.Fortune)
local Rules = require(script.Parent.Income)

local Evenings = {}

export type Present = { gilt: number, xp: number, curio: string? }

Evenings.CURIO = "seventhEvening"

Evenings.Week = {
	{ gilt = 120, xp = 0 },
	{ gilt = 180, xp = 0 },
	{ gilt = 220, xp = 0 },
	{ gilt = 300, xp = 60 },
	{ gilt = 400, xp = 0 },
	{ gilt = 450, xp = 0 },
	{ gilt = 1500, xp = 100, curio = Evenings.CURIO },
} :: { Present }

-- (After the first week the seventh evening's curio is already yours: more Gilt instead.)
Evenings.SeventhAgain = { gilt = 1900, xp = 100 } :: Present

-- The calendar's day (whole days since 1970, UTC).
function Evenings.today(now: number?): number
	return math.floor((now or os.time()) / 86400)
end

-- (Build 138) ...and never less than this many hours of the guest's own Gilt (shared/Income, as the
-- streak's gifts, the wheel and the play gifts already are): a fixed figure was worth a minute or
-- two to a guest earning a million an hour, so the present that brings them back meant nothing.
Evenings.HOURS = { 0.5, 0.5, 0.75, 1, 1, 1.5, 3 } :: { number }

-- The present for evening `step` (1 to 7) of week `weeks` (0: the first week), for a guest who
-- earns `hourly` Gilt an hour (shared/Income; nil or 0 for the figure alone).
-- (Build 120) Its Gilt is the figure above times the calendar's boost (Config Gilt.eventBoost);
-- (Build 138) or so many hours of the guest's own, if more. What the calendar shows is what the
-- server pays: both work it out here.
function Evenings.present(step: number, weeks: number, hourly: number?): Present
	local s = math.clamp(math.floor(step), 1, 7)
	local p = if s >= 7 and weeks > 0 then Evenings.SeventhAgain else Evenings.Week[s]
	local figure = math.floor(p.gilt * Fortune.eventBoost("calendar"))
	local gilt = if hourly and hourly > 0 then Rules.hours(hourly, Evenings.HOURS[s], figure) else figure
	return { gilt = gilt, xp = p.xp, curio = p.curio }
end

-- A present in words: "300 Gilt + 60 XP", "1500 Gilt + 100 XP + a curio".
function Evenings.words(p: Present): string
	local parts = {}
	if p.gilt > 0 then
		table.insert(parts, Fortune.format(p.gilt) .. " Gilt")
	end
	if p.xp > 0 then
		table.insert(parts, tostring(p.xp) .. " XP")
	end
	if p.curio then
		table.insert(parts, "a curio")
	end
	return table.concat(parts, " + ")
end

-- What the whole first week brings, added up (for the calendar's own line).
function Evenings.weekTotal(weeks: number, hourly: number?): Present
	local t: Present = { gilt = 0, xp = 0 }
	for step = 1, 7 do
		local p = Evenings.present(step, weeks, hourly)
		t.gilt += p.gilt
		t.xp += p.xp
	end
	return t
end

return Evenings
