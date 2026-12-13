--!strict
-- (Build 146) The brainrot roster: which of the house's brainrots are the internet's own Italian
-- brainrots, under their real names and in their real shapes, and which are the Maison's own
-- originals (every other brainrot, which only this house has).
--
-- A guest who played told us the brainrots had brainrot-like names but weren't real brainrots. So
-- thirteen of them now are: each keeps its id and its rarity (saved bags, squads and trades hold
-- ids, so nobody loses a thing), and takes the real name, its words and its figure
-- (shared/BrainrotFigure.RealSpecs). The gift at the door is three of them.
--
-- Left out on purpose: Tung Tung Tung Sahur. Its claimed owner had it taken out of another Roblox
-- game in 2025 under the EU's Digital Services Act. The others are claimed too, and the claims
-- are still in court (README, Build 146), so the real names are one switch: REAL = false puts
-- every brainrot back to its house name and its house figure at once, with nobody's data touched.

local Roster = {}

-- The switch. false: no real brainrots anywhere (names, words, glyphs and figures all the house's).
Roster.REAL = true

export type Real = {
	name: string,
	line: string,
	glyph: string,
	accent: string,
	colour: Color3,
}

local rgb = Color3.fromRGB

-- id (kept) -> the real brainrot it is now. In rarity order, as the house has them. (Glyphs only
-- from the emoji every screen has had for years: no goose, blueberry, flamingo, ballet shoes or
-- ringed planet, which some screens draw as a blank box.)
Roster.Real = {
	-- Common: the three at the door (WelcomeGift.CHOICES), and one more.
	croissantino = { name = "Lirilì Larilà", line = "An elephant who is mostly cactus, in very big sandals. Stops the clock when he's late.", glyph = "🐘", accent = "🌵", colour = rgb(110, 170, 90) },
	pigeonetto = { name = "Bombombini Gusini", line = "A goose who is also a jet. Honks at the speed of sound.", glyph = "✈️", accent = "💣", colour = rgb(150, 160, 176) },
	bananino = { name = "Chimpanzini Bananini", line = "A chimp in a banana, all business. Do not try to peel him.", glyph = "🐒", accent = "🍌", colour = rgb(246, 214, 70) },
	spaghettone = { name = "Brr Brr Patapim", line = "A tree with a very long nose and very big feet. His hat is full of secrets.", glyph = "🌳", accent = "🐒", colour = rgb(130, 96, 60) },
	-- Uncommon
	espressivo = { name = "Cappuccino Assassino", line = "A cappuccino with two swords. Silent, frothy, never late.", glyph = "☕", accent = "🗡️", colour = rgb(60, 50, 56) },
	giraffa = { name = "Girafa Celeste", line = "A watermelon giraffe in a space helmet. Spits seeds in zero gravity.", glyph = "🦒", accent = "🍉", colour = rgb(90, 170, 90) },
	-- Rare
	coccodrillo = { name = "Bombardiro Crocodilo", line = "Half crocodile, half bomber plane. Flies over the Foyer at teatime.", glyph = "🐊", accent = "✈️", colour = rgb(98, 120, 84) },
	polpoPostino = { name = "Blueberrinni Octopusini", line = "A blueberry with eight arms. Ripe, and very hard to catch.", glyph = "🐙", accent = "🔵", colour = rgb(70, 80, 170) },
	-- Epic
	fenicottero = { name = "Strawberrelli Flamingelli", line = "A flamingo made of strawberry. Stands on one leg, out of politeness.", glyph = "🍓", accent = "💗", colour = rgb(240, 80, 100) },
	gattinoGalattico = { name = "Trippi Troppi", line = "A shrimp with a cat's head. Purrs underwater.", glyph = "🦐", accent = "🐱", colour = rgb(250, 140, 100) },
	-- Legendary
	unicornetto = { name = "Tralalero Tralala", line = "A blue shark on three legs, in the house's finest trainers.", glyph = "🦈", accent = "👟", colour = rgb(84, 130, 196) },
	-- Mythic
	moonCheese = { name = "La Vaca Saturno Saturnita", line = "A cow who is also Saturn. Walks round the Foyer very slowly, like a planet.", glyph = "🐄", accent = "🌌", colour = rgb(226, 184, 120) },
	-- Secret: the Grand Ballroom's own, for winning an evening against three or more guests.
	reginaBallo = { name = "Ballerina Cappuccina", line = "The Grand Ballroom's prima ballerina, with a cappuccino for a head. Her pirouettes never spill a drop.", glyph = "💃", accent = "☕", colour = rgb(245, 150, 185) },
} :: { [string]: Real }

-- The real brainrot `id` is now (nil while REAL is off, or for a Maison original).
function Roster.real(id: string): Real?
	if not Roster.REAL then
		return nil
	end
	return Roster.Real[id]
end

-- How many real brainrots the house has (0 with the switch off).
function Roster.count(): number
	if not Roster.REAL then
		return 0
	end
	local n = 0
	for _ in Roster.Real do
		n += 1
	end
	return n
end

return Roster
