--!strict
-- The year: thirteen seasons, end to end, so there's always one on. Each has a cocoon that turns up in
-- some rounds only while it lasts, with a pet that comes from nowhere else, a trail or an aura that's
-- earned, not bought, and one of the other kind that can be. They come round again next year.
--
-- Only what they are; when they are is worked out in Shared/Seasons. (A season lasts until the next
-- one starts. `day` is its big day, when everyone who plays is given one of its cocoons.)

local rgb = Color3.fromRGB

export type Season = {
	id: string,
	name: string,
	line: string,
	from: { number }, -- month, day
	day: { number },
	dayName: string,
	cocoon: string, -- what its cocoon is called: also its name in Config.Rarities
	pet: string, -- Shared/Pets
	style: string, -- Config.Styles
	kind: string, -- "trail" or "aura"
	extra: string, -- the one sold for Robux while it lasts (Shared/Products): the other of the two
	colour: Color3,
	glow: Color3,
	wraps: { Color3 },
	skirt: string, -- what its cocoon stands in: leaves, petals, crystals, spines, waves
	top: string, -- and wears on top (Shared/Models/Cocoon)
	air: string, -- what drifts through the air: snow, petals, leaves, sparks, embers, spirits, bubbles, rain, stars
}

local LIST: { Season } = {
	{
		id = "gala", name = "New Year Gala", line = "Fireworks over the island, and a brand new year.",
		from = { 1, 1 }, day = { 1, 1 }, dayName = "New Year's Day",
		cocoon = "Gala", pet = "peacock", style = "Fireworks", kind = "trail", extra = "Starburst",
		colour = rgb(58, 86, 176), glow = rgb(255, 224, 140), wraps = { rgb(48, 66, 146), rgb(34, 46, 108), rgb(70, 96, 184), rgb(26, 34, 84) },
		skirt = "spines", top = "star", air = "sparks",
	},
	{
		id = "freeze", name = "Deep Freeze", line = "The coldest weeks of the year.",
		from = { 1, 16 }, day = { 1, 24 }, dayName = "Coldest Day",
		cocoon = "Glacier", pet = "leopard", style = "Blizzard", kind = "aura", extra = "Icefall",
		colour = rgb(112, 178, 226), glow = rgb(206, 244, 255), wraps = { rgb(134, 194, 232), rgb(98, 160, 210), rgb(178, 220, 244), rgb(76, 132, 188) },
		skirt = "crystals", top = "crystal", air = "snow",
	},
	{
		id = "hearts", name = "Heartstrings", line = "Bring a friend: it's better together.",
		from = { 2, 5 }, day = { 2, 14 }, dayName = "Valentine's Day",
		cocoon = "Sweetheart", pet = "lovebird", style = "Rosy", kind = "trail", extra = "Heartbeat",
		colour = rgb(206, 72, 104), glow = rgb(255, 196, 200), wraps = { rgb(198, 70, 100), rgb(158, 44, 76), rgb(224, 112, 132), rgb(130, 34, 64) },
		skirt = "petals", top = "heart", air = "petals",
	},
	{
		id = "lucky", name = "Lucky Fields", line = "Four leaves on every clover.",
		from = { 2, 22 }, day = { 3, 17 }, dayName = "St Patrick's Day",
		cocoon = "Clover", pet = "hare", style = "Lucky", kind = "aura", extra = "Evergreen",
		colour = rgb(58, 146, 78), glow = rgb(226, 250, 150), wraps = { rgb(56, 140, 74), rgb(36, 104, 58), rgb(88, 170, 92), rgb(28, 84, 50) },
		skirt = "leaves", top = "clover", air = "leaves",
	},
	{
		id = "bloom", name = "Spring Bloom", line = "Blossom on every branch.",
		from = { 3, 20 }, day = { 4, 5 }, dayName = "First Blossom",
		cocoon = "Blossom", pet = "fawn", style = "Petalfall", kind = "aura", extra = "Sakura",
		colour = rgb(222, 134, 160), glow = rgb(255, 232, 226), wraps = { rgb(228, 152, 172), rgb(202, 112, 142), rgb(244, 192, 202), rgb(176, 86, 120) },
		skirt = "petals", top = "flower", air = "petals",
	},
	{
		id = "storm", name = "Storm Season", line = "Dark skies, bright bolts.",
		from = { 4, 22 }, day = { 5, 4 }, dayName = "The Big Storm",
		cocoon = "Storm", pet = "ram", style = "Thunder", kind = "trail", extra = "Tempest",
		colour = rgb(84, 98, 140), glow = rgb(255, 236, 120), wraps = { rgb(82, 94, 132), rgb(56, 66, 100), rgb(112, 124, 162), rgb(42, 50, 78) },
		skirt = "spines", top = "bolt", air = "rain",
	},
	{
		id = "tide", name = "Coral Coast", line = "Warm water and white sand.",
		from = { 5, 20 }, day = { 6, 8 }, dayName = "World Ocean Day",
		cocoon = "Tidal", pet = "turtle", style = "Tide", kind = "trail", extra = "Lagoon",
		colour = rgb(32, 150, 168), glow = rgb(170, 255, 236), wraps = { rgb(34, 144, 160), rgb(20, 104, 126), rgb(76, 182, 186), rgb(16, 80, 104) },
		skirt = "waves", top = "shell", air = "bubbles",
	},
	{
		id = "summer", name = "High Summer", line = "Long days and late sunsets.",
		from = { 6, 21 }, day = { 7, 4 }, dayName = "Sunniest Day",
		cocoon = "Solar", pet = "toucan", style = "Sunbeams", kind = "aura", extra = "Sunset",
		colour = rgb(240, 150, 48), glow = rgb(255, 240, 160), wraps = { rgb(240, 156, 56), rgb(214, 116, 34), rgb(252, 190, 96), rgb(186, 88, 28) },
		skirt = "leaves", top = "sun", air = "sparks",
	},
	{
		id = "meteor", name = "Meteor Nights", line = "Look up: the sky is falling.",
		from = { 7, 25 }, day = { 8, 12 }, dayName = "Shooting Star Night",
		cocoon = "Meteor", pet = "wolf", style = "Comet", kind = "trail", extra = "Stardust",
		colour = rgb(70, 96, 190), glow = rgb(160, 220, 255), wraps = { rgb(48, 58, 112), rgb(32, 38, 80), rgb(72, 86, 150), rgb(24, 28, 62) },
		skirt = "crystals", top = "comet", air = "stars",
	},
	{
		id = "harvest", name = "Harvest Fair", line = "Baskets full and barns stacked high.",
		from = { 9, 1 }, day = { 9, 22 }, dayName = "Harvest Moon",
		cocoon = "Harvest", pet = "squirrel", style = "Windfall", kind = "aura", extra = "Goldenrod",
		colour = rgb(190, 118, 44), glow = rgb(255, 226, 150), wraps = { rgb(182, 116, 48), rgb(142, 84, 34), rgb(210, 150, 78), rgb(114, 66, 30) },
		skirt = "leaves", top = "acorn", air = "leaves",
	},
	{
		id = "haunted", name = "Haunted Nights", line = "Something is moving in the fog.",
		from = { 10, 1 }, day = { 10, 31 }, dayName = "Halloween",
		cocoon = "Haunted", pet = "bat", style = "Spirits", kind = "aura", extra = "Phantom",
		colour = rgb(226, 118, 36), glow = rgb(255, 176, 80), wraps = { rgb(62, 46, 80), rgb(42, 32, 58), rgb(84, 64, 106), rgb(32, 24, 46) },
		skirt = "spines", top = "pumpkin", air = "spirits",
	},
	{
		id = "autumn", name = "Golden Autumn", line = "Every leaf has turned.",
		from = { 11, 2 }, day = { 11, 26 }, dayName = "Thanks Day",
		cocoon = "Amber", pet = "moose", style = "Maple", kind = "trail", extra = "Bonfire",
		colour = rgb(206, 96, 36), glow = rgb(255, 214, 130), wraps = { rgb(200, 98, 40), rgb(158, 66, 28), rgb(226, 138, 66), rgb(126, 50, 26) },
		skirt = "leaves", top = "leaf", air = "leaves",
	},
	{
		id = "winter", name = "Winter Lights", line = "Lanterns in the snow, and something in every nest.",
		from = { 12, 1 }, day = { 12, 25 }, dayName = "Gift Day",
		cocoon = "Frostlight", pet = "reindeer", style = "Snowfall", kind = "aura", extra = "Aurora",
		colour = rgb(46, 116, 104), glow = rgb(255, 226, 164), wraps = { rgb(44, 110, 100), rgb(28, 80, 76), rgb(76, 142, 128), rgb(22, 62, 62) },
		skirt = "crystals", top = "lantern", air = "snow",
	},
}

return LIST
