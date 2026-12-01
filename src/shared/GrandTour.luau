--!strict
-- (Build 113) The Grand Tour: a card of five stamps a day, one for each of the house's games, so a
-- guest is paid to try something different rather than the same thing again. A stamp comes the
-- first time each day a guest does the thing below in that game; the card pays as it fills (two
-- stamps, three, four, all five), each step once a day. The day turns at midnight UTC
-- (shared/Evenings.today), the same moment for everyone. Nothing here is random or sold; the
-- server gives every stamp, for what it saw happen.

local Fortune = require(script.Parent.Fortune)

local GrandTour = {}

export type Stop = { id: string, name: string, glyph: string, how: string, place: string }

GrandTour.Stops = {
	{ id = "luxe", name = "Steal a Luxe", glyph = "💎", how = "Bank a haul at the getaway car.", place = "luxe" },
	{ id = "basement", name = "The Maison Basement", glyph = "🗝️", how = "Clear four stages in a row.", place = "basement" },
	{ id = "ballroom", name = "The Grand Ballroom", glyph = "🎭", how = "A round of Trivia, the Runway or the Arena.", place = "gala" },
	{ id = "grandprix", name = "The Grand Prix", glyph = "🏎️", how = "Finish a race.", place = "grandprix" },
	{ id = "executive", name = "The Executive Suite", glyph = "💼", how = "Beat the Executive.", place = "executive" },
} :: { Stop }

GrandTour.byId = {} :: { [string]: Stop }
for _, s in GrandTour.Stops do
	GrandTour.byId[s.id] = s
end

-- What each of the house's moments stamps (the kinds the games report).
GrandTour.KIND = {
	luxeBank = "luxe",
	basementPart = "basement",
	basementClear = "basement",
	trivia = "ballroom",
	runway = "ballroom",
	arena = "ballroom",
	race = "grandprix",
	executiveWin = "executive",
} :: { [string]: string }

-- What the card pays at each count of stamps (before the house's scale): each step once a day.
GrandTour.REWARDS = { [2] = 500, [3] = 1500, [4] = 3000, [5] = 8000 } :: { [number]: number }

-- A step's Gilt at the house's scale: what the card shows, and what's paid.
function GrandTour.giltAt(n: number): number
	local raw = GrandTour.REWARDS[n]
	return if raw then Fortune.scaled(raw) else 0
end

-- The stamps in words, as the guest's screen gets them ("luxe;ballroom").
function GrandTour.encode(stamps: { [string]: boolean }): string
	local out = {}
	for _, s in GrandTour.Stops do
		if stamps[s.id] then
			table.insert(out, s.id)
		end
	end
	return table.concat(out, ";")
end

function GrandTour.decode(text: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(text) == "string" then
		for id in string.gmatch(text, "[^;]+") do
			if GrandTour.byId[id] then
				out[id] = true
			end
		end
	end
	return out
end

-- The next step's count after `n` stamps (nil when the card is full).
function GrandTour.nextStep(n: number): number?
	for k = n + 1, #GrandTour.Stops do
		if GrandTour.REWARDS[k] then
			return k
		end
	end
	return nil
end

return GrandTour
