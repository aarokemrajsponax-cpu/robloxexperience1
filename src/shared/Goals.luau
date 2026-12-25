--!strict
-- The day's three goals: which they are for a player, how far along each is, and when they change.
-- The server counts (Services/Daily); the screens read the same sums.

local Config = require(script.Parent.Config)

local Goals = {}

-- What a save keeps: the day it's about, how much of each has been done, which have been paid, and
-- whether the gift for all three has been given.
export type Kept = { day: number, did: { [string]: number }, paid: { [string]: boolean }, gift: boolean }
export type Goal = { kind: string, line: string, icon: string, most: number, did: number, paid: boolean }

local G = Config.Goals
local groups: { { string } } = {}
for name, g in G.list do
	groups[g.group] = groups[g.group] or {}
	table.insert(groups[g.group], name)
end
for _, group in groups do
	table.sort(group)
end

function Goals.day(now: number): number
	return math.floor(now / 86400)
end
-- Seconds until the next three.
function Goals.left(now: number): number
	return 86400 - now % 86400
end

-- One from each group, a different one from yesterday's every time.
function Goals.picks(userId: number, day: number): { string }
	local list = {}
	for k, group in groups do
		list[k] = group[(day + userId + k) % #group + 1]
	end
	return list
end

function Goals.list(kept: Kept?, userId: number, now: number): { Goal }
	local day = Goals.day(now)
	local today = if kept and kept.day == day then kept else nil
	local list: { Goal } = {}
	for _, kind in Goals.picks(userId, day) do
		local g = G.list[kind]
		table.insert(list, {
			kind = kind,
			line = g.line,
			icon = g.icon,
			most = g.most,
			did = if today then math.min(g.most, math.floor(today.did[kind] or 0)) else 0,
			paid = today ~= nil and today.paid[kind] == true,
		})
	end
	return list
end

function Goals.pay(income: number): number
	return math.ceil(math.max(G.least, income * G.pay))
end

return Goals
