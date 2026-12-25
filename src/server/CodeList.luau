--!strict
-- Codes players can type in (What's on > Codes). This file stays on the server: no screen is ever
-- sent it. Each works once for each player.
--
--   HATCH = { cocoon = "Rare" }                        a cocoon of any rarity
--   TYLER7 = { money = 777 }                           money
--   PARTY = { money = 500, from = { 2027, 1, 1 }, to = { 2027, 1, 8 } }     only between two dates (UTC)
--
-- Write them in capitals, letters and numbers only. As well as these, every season has a code of its
-- own made for you: the season's id and the year, for one of its cocoons (WINTER26, GALA27, FREEZE27,
-- HEARTS27, LUCKY27, BLOOM27, STORM27, TIDE27, SUMMER27, METEOR27, HARVEST27, HAUNTED27, AUTUMN27,
-- and so on every year), working only while that season's on. And the owner can make more from the
-- owner's panel, without touching this file.

export type Code = { money: number?, cocoon: string?, from: { number }?, to: { number }?, ends: number?, most: number? }

local CODES: { [string]: Code } = {
	HATCH = { cocoon = "Rare" },
	TYLER7 = { money = 777 },
}

return CODES
