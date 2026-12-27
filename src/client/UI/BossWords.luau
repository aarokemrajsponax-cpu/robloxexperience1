--!strict
-- What the screen says about Vespera's battle: each attack's name and what to do about it, what she
-- says herself, and the names of her phases.

local BossWords = {}

-- `good`: somewhere to go, rather than something to get away from.
export type Call = { name: string, todo: string, good: boolean? }

BossWords.CALLS = {
	Slash = { name = "Wing Slash", todo = "Step back!" },
	Petals = { name = "Falling Petals", todo = "Keep moving!" },
	Gust = { name = "Gale", todo = "Get behind her!" },
	Ring = { name = "Dusk Wave", todo = "Jump over it!" },
	Brood = { name = "Her Brood", todo = "Hit the moths!" },
	Beams = { name = "Turning Light", todo = "Go round with it, or jump!" },
	Mark = { name = "Shared Sorrow", todo = "Stand together in the gold!", good = true },
	Thorns = { name = "Thorn Garden", todo = "Get out of the pink!" },
	Dive = { name = "Monarch's Dive", todo = "Out of her way!" },
	Storm = { name = "Starfall", todo = "Dodge the circles!" },
	Guard = { name = "Moonlit Guard", todo = "Light the moonblooms: stand in the gold!", good = true },
	Eclipse = { name = "Eclipse", todo = "Light every moonbloom before the moon goes out!", good = true },
	Light = { name = "Stolen Light", todo = "Swing as it lands on you!", good = true },
	Last = { name = "The Last Light", todo = "Send it back to finish her!", good = true },
} :: { [string]: Call }
-- (A light that's after somebody else; and one she has thrown back again.)
BossWords.BESIDE = { name = "Stolen Light", todo = "Get beside them and swing!", good = true } :: Call
BossWords.RETURN = { name = "She sends it back", todo = "Swing again!", good = true } :: Call
-- (Alone, there's nobody to share it with.)
BossWords.ALONE = { name = "Shared Sorrow", todo = "Boost out of it, or shield!" } :: Call

BossWords.SAY = {
	Enter = { "What small lights. Come, dance for me.", "Visitors? In my garden? How brave.", "Orin sent you, didn't he? He always sends others." },
	Phase2 = { "Still standing? Then let us change the music.", "Charming. Now I'll try." },
	Phase3 = { "Enough. See what a crown is really made of.", "No more dancing.", "Go home, and tell my cousin I was right!" },
	Blooms = { "My garden opens for no one but me.", "You can't touch the moon, little lights." },
	Last = { "If I fall, the night falls with me!" },
	Answered = { "You threw it back? Nobody throws it back!", "That light was mine!" },
	Final = { "Then have it. Have all of it!" },
	Stunned = { "How... how dare you!", "My flowers... they turned to you?" },
	Fall = { "Beautiful. You were beautiful. Until tomorrow..." },
	Triumph = { "Sleep, little lights. I'll be here tomorrow." },
} :: { [string]: { string } }

BossWords.PHASES = {
	{ name = "The Awakening", line = "Learn her steps" },
	{ name = "The Monarch's Challenge", line = "Light the blooms, and stand together" },
	{ name = "The Final Showdown", line = "Her true form" },
} :: { { name: string, line: string } }

return BossWords
