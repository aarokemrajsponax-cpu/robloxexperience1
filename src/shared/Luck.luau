--!strict
-- How big a pet comes out of its cocoon, and the luck that decides it: the same sums on the server, which rolls it, and on
-- the screens, which show it. Nothing here rolls anything by itself: it's given the number.
--
-- A cocoon goes through so many luck gates on its way up, each of them x9. All of it multiplied together (and by a
-- booster, if one's used) is what the chance of every size is multiplied by, and then it's rolled, from the biggest
-- down. So the number on the screen is the number that was used. (The numbers themselves: Config.Sizes, Config.Luck.)

local Config = require(script.Parent.Config)

local L, S = Config.Luck, Config.Sizes
local Luck = {}

-- The sizes, smallest first.
Luck.SIZES = {} :: { string }
for name, s in S do
	Luck.SIZES[s.order] = name
end

local function about(rarity: string): { sure: number, more: number }
	return L.gates[rarity] or L.other
end

-- How many gates this kind of cocoon goes through, from a number from 0 to 1.
function Luck.gates(rarity: string, roll: number): number
	local a = about(rarity)
	local n, share = a.sure, 1
	while n < L.most do
		-- (Every one more is as likely as the one before it was.)
		share *= a.more
		if roll >= share then
			break
		end
		n += 1
	end
	return n
end

-- How likely it is to go through exactly this many.
function Luck.through(rarity: string, gates: number): number
	local a = about(rarity)
	if gates < a.sure or gates > L.most then
		return 0
	end
	return a.more ^ (gates - a.sure) * (if gates == L.most then 1 else 1 - a.more)
end

-- All of it, multiplied: what's on the screen, and what's used.
function Luck.times(gates: number, boost: number?): number
	return L.each ^ gates * (boost or 1)
end

-- The size, with all that luck, from a number from 0 to 1. Biggest first, each chance a certainty at most. nil: the usual.
function Luck.size(times: number, roll: number): string?
	local at = roll
	for k = #Luck.SIZES, 1, -1 do
		local chance = math.min(1, S[Luck.SIZES[k]].chance * times)
		if at < chance then
			return Luck.SIZES[k]
		end
		-- (Not that one: what's left of the number is as good as a new one.)
		at = (at - chance) / (1 - chance)
	end
	return nil
end

-- How likely each size is with so much luck, out of 1 (`None`: the usual size). All of them together are 1.
export type Odds = { [string]: number }
function Luck.at(times: number): Odds
	local out: Odds, left = {}, 1
	for k = #Luck.SIZES, 1, -1 do
		local chance = math.min(1, S[Luck.SIZES[k]].chance * times)
		out[Luck.SIZES[k]] = left * chance
		left *= 1 - chance
	end
	out.None = left
	return out
end

-- And how likely each is for this kind of cocoon, before anybody knows how many gates it'll go through: every number of
-- them there could be, by how likely that many is.
local known: { [string]: Odds } = {}
function Luck.odds(rarity: string, boost: number?): Odds
	local key = rarity .. " " .. (boost or 1)
	local had = known[key]
	if had then
		return had
	end
	local out: Odds = { None = 0 }
	for _, name in Luck.SIZES do
		out[name] = 0
	end
	for gates = 1, L.most do
		local share = Luck.through(rarity, gates)
		if share > 0 then
			for name, chance in Luck.at(Luck.times(gates, boost)) do
				out[name] += share * chance
			end
		end
	end
	for name, chance in out do
		-- (Shares that come to a certainty come to exactly that.)
		out[name] = if chance > 1 - 1e-12 then 1 else chance
	end
	known[key] = out
	return out
end

-- The smallest a pet can possibly come out of this kind of cocoon: nil, if it may be no bigger than usual.
function Luck.least(rarity: string, boost: number?): string?
	local sure = Luck.at(Luck.times(about(rarity).sure, boost))
	if sure.None > 0 then
		return nil
	end
	for _, name in Luck.SIZES do
		if sure[name] > 0 then
			return name
		end
	end
	return nil
end

-- Times what a pet out of this kind of cocoon earns, on average, for coming in sizes at all.
function Luck.lift(rarity: string, boost: number?): number
	local all = 0
	for name, chance in Luck.odds(rarity, boost) do
		all += chance * (if name == "None" then 1 else S[name].worth)
	end
	return all
end

-- A chance as it's written everywhere: "77.1%", "2.13%", "0.000069%". Two or three figures of it, and never said to
-- be certain, or impossible, unless it is.
function Luck.percent(chance: number): string
	local p = chance * 100
	if p <= 0 then
		return "0%"
	elseif chance >= 1 then
		return "100%"
	elseif p >= 99.95 then
		return "99.9%"
	end
	local after = if p >= 10 then 1 elseif p >= 1 then 2 else 1 - math.floor(math.log10(p))
	local text = string.format("%." .. after .. "f", p)
	return (string.gsub(string.gsub(text, "0+$", ""), "%.$", "")) .. "%"
end

return Luck
