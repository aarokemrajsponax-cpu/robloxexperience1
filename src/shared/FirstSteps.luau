--!strict
-- (Build 115) The new guest's tour, done rather than watched: eleven steps through the house, each
-- finished by doing the thing (banking a haul, reaching a checkpoint, buying a first brainrot...),
-- never by reading about it. server/FirstSteps keeps where a guest is in it (in their own record,
-- so it carries on next visit), pays a little Gilt for each step the first time, and never starts
-- it by itself for anyone but a guest on their very first visit. The House Tour key replays it.
--
-- Each step: `place` is where it happens (server/Travel's places: the gold trail and the marker
-- go there); `done` is what finishes it: "zone:<name>" (standing in that part of the house),
-- "entered:<attraction>", or an event the house notes ("luxeBank", "basementCheckpoint",
-- "tableRound", "brainrot").

local FirstSteps = {}

FirstSteps.VERSION = 1

export type Step = { id: string, title: string, line: string, action: string, place: string, done: string, glyph: string }

FirstSteps.Steps = {
	{ id = "welcome", title = "Welcome", glyph = "🛎️", line = "Welcome to the Maison. Eleven steps and you'll know every corner of it.", action = "Step into the Foyer", place = "foyer", done = "zone:foyer" },
	{ id = "luxe", title = "Steal a Luxe", glyph = "💎", line = "Steal a Luxe: lift a treasure, then bank it at the getaway car.", action = "Bank a haul at the getaway car", place = "velvet", done = "luxeBank" },
	{ id = "basement", title = "The Maison Basement", glyph = "🕳️", line = "Down the Basement Stair: jump, climb, dodge. Every checkpoint pays.", action = "Reach a checkpoint in the Basement", place = "obsidian", done = "basementCheckpoint" },
	{ id = "executive", title = "The Executive Suite", glyph = "🕴️", line = "Every hour a heist leaves from the Executive's Anteroom. Come and see where.", action = "Visit the Executive's Anteroom", place = "midnight", done = "zone:midnight" },
	{ id = "salon", title = "The Salon", glyph = "🃏", line = "Sit at a Salon table and sort a round: the house's own game.", action = "Play a round at a Salon table", place = "salon", done = "tableRound" },
	{ id = "boutique", title = "The Boutique", glyph = "🛍️", line = "Brainrots walk with you and earn Gilt, even offline. Pick any one: if you're a little short, the house covers the difference, once.", action = "Buy your first brainrot at the Market", place = "boutique", done = "brainrot" },
	{ id = "terrace", title = "The Terrace", glyph = "🌃", line = "Out onto the Terrace: the city at night, and the Jet Lounge.", action = "Step out onto the Terrace", place = "terrace", done = "zone:terrace" },
	{ id = "ballroom", title = "The Grand Ballroom", glyph = "💃", line = "The Grand Ballroom: the Runway, trivia, the dance floor and friends.", action = "Go into the Grand Ballroom", place = "ballroom", done = "entered:gala" },
	{ id = "suite", title = "Your Personal Suite", glyph = "🛋️", line = "Your Personal Suite: yours alone, high above the house. Take the private lift.", action = "Visit your Personal Suite", place = "suite", done = "zone:suite" },
	{ id = "vault", title = "Your Vault", glyph = "🏦", line = "Your Vault, where your collection is shown off.", action = "Open your Vault", place = "vault", done = "zone:vault" },
	{ id = "grandprix", title = "The Grand Prix", glyph = "🏎️", line = "Out of the front doors: the Grand Prix round the block, and the house's cars.", action = "See the Grand Prix on the street", place = "grandPrix", done = "zone:street" },
} :: { Step }

FirstSteps.byId = {} :: { [string]: number }
for i, s in FirstSteps.Steps do
	FirstSteps.byId[s.id] = i
end

-- Gilt (base figures, paid at the house's payout scale): a little for each step, the first time
-- only (a replay pays nothing again), and a bow at the end.
FirstSteps.STEP_GILT = 250
FirstSteps.FINISH_GILT = 2000

-- Whether `event` (with `arg`) finishes step `s`.
function FirstSteps.finishes(s: Step, event: string, arg: string?): boolean
	local kind, want = string.match(s.done, "^(%w+):(%w+)$")
	if kind then
		return event == kind and arg == want
	end
	return event == s.done
end

return FirstSteps
