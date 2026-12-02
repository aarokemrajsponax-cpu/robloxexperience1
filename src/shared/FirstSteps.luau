--!strict
-- (Build 117) The new guest's tour: the Concierge walks them round the house (client World/Tour,
-- the same walk as Show me the house), talking all the way about how each part of it is played,
-- and at Steal a Luxe and the Maison Basement he stands aside and lets them play it for a little
-- while, then walks on with them. The Executive Suite, the Grand Prix and the Grand Ballroom are
-- talked about, never played on the tour. Only a guest on their very first visit is given it; one
-- who leaves before the end carries on where they left it next visit; once it's done it never
-- comes back. server/FirstSteps keeps where a guest is (in their own record) and pays a little Gilt
-- for each stop the first time.
--
-- Each step is one stop on the walk (`stop`: Layout.Tour's stops; `place`: server/Travel's place
-- for "Take me there"). A "talk" step is finished when the guest has heard it (the screen says
-- "read"); a "play" step when they've done its deed in the attraction (`deed`, noted by the house)
-- or have been in it and come back out ("played": the server checks they went in).

local FirstSteps = {}

FirstSteps.VERSION = 2

export type Step = { id: string, title: string, glyph: string, stop: string, place: string, kind: "talk" | "play", attraction: string?, deed: string? }

FirstSteps.Steps = {
	{ id = "welcome", title = "Welcome", glyph = "🛎️", stop = "lectern", place = "foyer", kind = "talk" },
	{ id = "salon", title = "The Salon", glyph = "🃏", stop = "salon", place = "salon", kind = "talk" },
	{ id = "luxe", title = "Steal a Luxe", glyph = "💎", stop = "luxe", place = "velvet", kind = "play", attraction = "luxe", deed = "luxeBank" },
	{ id = "vault", title = "Your Vault", glyph = "🏦", stop = "vault", place = "vault", kind = "talk" },
	{ id = "boutique", title = "The Boutique", glyph = "🛍️", stop = "boutique", place = "boutique", kind = "talk" },
	{ id = "basement", title = "The Maison Basement", glyph = "🕳️", stop = "basement", place = "obsidian", kind = "play", attraction = "basement", deed = "basementCheckpoint" },
	{ id = "executive", title = "The Executive Suite", glyph = "🕴️", stop = "executive", place = "midnight", kind = "talk" },
	{ id = "library", title = "The Grand Auction", glyph = "🔨", stop = "library", place = "library", kind = "talk" },
	{ id = "ballroom", title = "The Grand Ballroom", glyph = "💃", stop = "ballroom", place = "ballroom", kind = "talk" },
	{ id = "terrace", title = "The Terrace", glyph = "🌃", stop = "terrace", place = "terrace", kind = "talk" },
	{ id = "suite", title = "Your Suite", glyph = "🛋️", stop = "suite", place = "suite", kind = "talk" },
} :: { Step }

FirstSteps.byId = {} :: { [string]: number }
for i, s in FirstSteps.Steps do
	FirstSteps.byId[s.id] = i
end

-- Gilt (base figures, paid at the house's payout scale): a little for each stop, the first time
-- only, and a bow at the end.
FirstSteps.STEP_GILT = 250
FirstSteps.FINISH_GILT = 2000

-- Whether `event` (with `arg`) finishes step `s`: "read" (its id) for a talk step; its deed, or
-- "played" (its id), for a play step.
function FirstSteps.finishes(s: Step, event: string, arg: string?): boolean
	if s.kind == "talk" then
		return event == "read" and arg == s.id
	end
	return (s.deed ~= nil and event == s.deed) or (event == "played" and arg == s.id)
end

return FirstSteps
