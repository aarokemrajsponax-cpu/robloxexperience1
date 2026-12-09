--!strict
-- (Build 128) A guest's own earning, an hour: what their brainrot squad earns, plus what their play
-- has earned lately. Rewards that would shrink as a guest grows richer (a Robux Gilt purse, a
-- commission, a play gift) pay "so many hours of your own earning" instead, when that's more than
-- their own figure, so they keep their worth at every stage of the climb. The server measures and
-- pays (server/Income); a screen shows the same figure, sent by the server, before anything is paid.

local Config = require(script.Parent.Config)

local Income = {}

local function cfg(): { [string]: any }
	local c = (Config.data :: any).Income
	return if type(c) == "table" then c else {}
end

-- Rounds a payout to a tidy figure: to the nearest 100 under 100,000, then to the nearest 1,000.
function Income.tidy(n: number): number
	n = math.max(0, n)
	local step = if n >= 100000 then 1000 else 100
	return math.floor(n / step + 0.5) * step
end

-- What `hours` of `hourly` earning pays, never less than `floor`.
function Income.hours(hourly: number, hours: number, floor: number?): number
	local f = floor or 0
	return math.max(f, Income.tidy(math.max(0, hourly) * math.max(0, hours)))
end

-- How many hours of earning a Robux Gilt purse pays (0 for anything else).
function Income.purseHours(key: string): number
	local t = cfg().purseHours
	return if type(t) == "table" then tonumber(t[key]) or 0 else 0
end

-- A spell of play's measure: the last measure moved toward this spell's own (Gilt earned in the
-- spell, an hour), by Config Income.weight. A spell that earned nothing leaves the measure as it is:
-- it measures what play earns, not time away from it.
function Income.blend(last: number, earned: number, seconds: number): number
	if earned <= 0 or seconds <= 0 then
		return last
	end
	local w = math.clamp(tonumber(cfg().weight) or 0.25, 0.01, 1)
	local spell = earned * 3600 / seconds
	if last <= 0 then
		return spell
	end
	return last + (spell - last) * w
end

function Income.spellSeconds(): number
	return math.max(30, tonumber(cfg().spellSeconds) or 300)
end

return Income
