--!strict
-- (Build 130) Ascension: the house's long climb. A guest spends Gilt to rise a level; each level
-- multiplies everything they earn from then on, for good: the Gilt from play (outside the boost
-- cap, and the day's soft cap rises with it) and their brainrot squad. Nothing is reset or taken:
-- the Gilt pays, everything else stays. Twenty levels, each two and a half times the last.
--
-- The Brainrot Index: how many different brainrots a guest has found raises their squad's
-- earning, in steps, up to double for the whole set.
--
-- Only Gilt buys either: nothing here is sold for Robux.

local Brainrots = require(script.Parent.Brainrots)

local Ascension = {}

Ascension.MAX = 20
Ascension.BASE = 5000000 -- the first level's price, in Gilt
Ascension.GROWTH = 2.5 -- each level's price over the last
Ascension.STEP = 0.25 -- what each level adds to the multiplier

-- A price kept to three significant figures (5M, 12.5M, 31.3M...).
local function round3(n: number): number
	if n < 1000 then
		return math.floor(n + 0.5)
	end
	local p = 10 ^ (math.floor(math.log10(n)) - 2)
	return math.floor(n / p + 0.5) * p
end

-- The price, in Gilt, of rising to `level` (1 to MAX), or nil past the top.
function Ascension.price(level: number): number?
	if level < 1 or level > Ascension.MAX or level ~= math.floor(level) then
		return nil
	end
	return round3(Ascension.BASE * Ascension.GROWTH ^ (level - 1))
end

-- What everything earned is multiplied by at `level`.
function Ascension.mult(level: number): number
	return 1 + Ascension.STEP * math.clamp(math.floor(level), 0, Ascension.MAX)
end

-- "×1.75" for a multiplier.
function Ascension.multText(m: number): string
	local s = string.format("%.2f", m)
	s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "")
	return "×" .. s
end

local NUMERALS = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX" }
function Ascension.numeral(level: number): string
	return NUMERALS[math.floor(level)] or tostring(level)
end

-- A level's colour: silver, gold, rose, violet, then the last a cold diamond white.
function Ascension.colour(level: number): Color3
	if level >= Ascension.MAX then
		return Color3.fromRGB(200, 245, 255)
	elseif level >= 15 then
		return Color3.fromRGB(190, 140, 255)
	elseif level >= 10 then
		return Color3.fromRGB(255, 140, 170)
	elseif level >= 5 then
		return Color3.fromRGB(255, 205, 90)
	end
	return Color3.fromRGB(210, 214, 224)
end

---------------------------------------------------------------------------------------------------
-- The Brainrot Index
---------------------------------------------------------------------------------------------------
export type Step = { at: number, bonus: number }

-- The steps: so many different brainrots found, the squad earns this much more. The last is the
-- whole set, however many there are.
function Ascension.index(): { Step }
	local all = #Brainrots.all()
	local steps = {
		{ at = 3, bonus = 0.05 },
		{ at = 6, bonus = 0.10 },
		{ at = 10, bonus = 0.15 },
		{ at = 15, bonus = 0.25 },
		{ at = 22, bonus = 0.35 },
		{ at = 30, bonus = 0.50 },
		{ at = 40, bonus = 0.70 },
	}
	local out: { Step } = {}
	for _, s in steps do
		if s.at < all then
			table.insert(out, s)
		end
	end
	table.insert(out, { at = all, bonus = 1.0 })
	return out
end

-- The squad's extra share for `found` different brainrots (0.25 is a quarter more).
function Ascension.indexBonus(found: number): number
	local bonus = 0
	for _, s in Ascension.index() do
		if found >= s.at then
			bonus = s.bonus
		end
	end
	return bonus
end

-- The next step up from `found`, or nil with the whole set.
function Ascension.nextIndex(found: number): Step?
	for _, s in Ascension.index() do
		if found < s.at then
			return s
		end
	end
	return nil
end

return Ascension
