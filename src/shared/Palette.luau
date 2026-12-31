--!strict
-- The game's colours. The world is quiet: grass, stone, sand and timber under a blue sky. Strong
-- colour is kept for what matters (cocoons, launch pads, power, buttons), so it's what you look at.
-- Never a rainbow: one colour to a thing.

local rgb = Color3.fromRGB

local Palette = {
	-- Strong colours, for things that matter.
	Red = rgb(224, 66, 58),
	Orange = rgb(240, 134, 38),
	Yellow = rgb(252, 198, 56),
	Lime = rgb(94, 196, 82), -- (green: go, health, yes)
	Mint = rgb(38, 166, 140), -- (teal)
	Sky = rgb(58, 160, 240),
	Blue = rgb(42, 104, 214),
	Purple = rgb(124, 78, 214),
	Pink = rgb(226, 122, 130), -- (noses and ears only)
	Gold = rgb(246, 184, 44),

	-- Quiet ones.
	White = rgb(255, 255, 255),
	Cream = rgb(240, 238, 230),
	Cloud = rgb(236, 241, 248),
	Lilac = rgb(166, 174, 186), -- (pale stone)
	Ink = rgb(22, 28, 44), -- outlines and shadows: a deep navy, never black
	Deep = rgb(38, 50, 78),

	-- The world.
	Grass = rgb(96, 172, 74),
	GrassLight = rgb(108, 184, 82),
	Leaf = rgb(68, 146, 66),
	Wood = rgb(176, 128, 84),
	WoodDark = rgb(120, 80, 52),
	Stone = rgb(134, 142, 154),
	StoneDark = rgb(92, 100, 114),
	Sand = rgb(214, 196, 158),
	SandLight = rgb(222, 206, 170),
	Earth = rgb(134, 98, 70),
	Water = rgb(46, 150, 236),
	Path = rgb(172, 172, 200), -- lavender-grey paving
	PathLight = rgb(184, 184, 212),
	Blossom = rgb(244, 150, 190), -- (cherry trees only)

	-- Bases and buildings: slate and white, lit violet and blue, with warm lamps.
	Slate = rgb(72, 72, 108),
	SlateLight = rgb(98, 98, 140),
	Trim = rgb(226, 226, 242),
	Lining = rgb(150, 146, 190), -- walls, inside
	Floor = rgb(160, 158, 194),
	FloorLight = rgb(172, 170, 206),
	Violet = rgb(172, 108, 255),
	Glow = rgb(84, 160, 255),
	Warm = rgb(255, 208, 120),
}

-- Computer players, told apart by colour.
Palette.Team = { Palette.Blue, Palette.Red, Palette.Lime, Palette.Orange, Palette.Mint, Palette.Yellow, Palette.Purple }

-- For a win.
Palette.Confetti = { Palette.Gold, Palette.White, Palette.Sky }

-- Each rarity is one colour, in four strengths: `main` is what names it everywhere, `wraps` the
-- bands round its cocoon, `glow` its light.
Palette.Rarity = {
	Common = { main = rgb(168, 176, 200), glow = rgb(236, 240, 255), wraps = { rgb(206, 212, 230), rgb(180, 188, 212), rgb(226, 230, 244), rgb(160, 168, 198) } },
	Uncommon = { main = rgb(76, 190, 84), glow = rgb(190, 255, 150), wraps = { rgb(74, 172, 78), rgb(48, 132, 66), rgb(104, 196, 92), rgb(36, 108, 58) } },
	Rare = { main = rgb(48, 144, 246), glow = rgb(150, 220, 255), wraps = { rgb(52, 136, 232), rgb(32, 92, 190), rgb(92, 172, 248), rgb(26, 70, 156) } },
	Epic = { main = rgb(150, 82, 236), glow = rgb(216, 170, 255), wraps = { rgb(122, 66, 208), rgb(84, 44, 160), rgb(152, 98, 230), rgb(64, 34, 128) } },
	Legendary = { main = rgb(250, 176, 32), glow = rgb(255, 232, 150), wraps = { rgb(244, 178, 44), rgb(212, 134, 24), rgb(255, 206, 92), rgb(184, 108, 20) } },
	Mythic = { main = rgb(228, 44, 52), glow = rgb(255, 120, 50), wraps = { rgb(48, 40, 50), rgb(122, 20, 30), rgb(34, 30, 40), rgb(160, 26, 34) } },
	Celestial = { main = rgb(116, 140, 236), glow = rgb(244, 248, 255), wraps = { rgb(232, 236, 252), rgb(196, 206, 244), rgb(250, 250, 255), rgb(168, 182, 234) } },
	-- Black lacquer with a violet light inside; clear glass with the sea in it; white and gold.
	Secret = { main = rgb(186, 60, 214), glow = rgb(214, 130, 255), wraps = { rgb(26, 22, 40), rgb(40, 34, 60), rgb(18, 16, 28), rgb(54, 44, 82) } },
	Ethereal = { main = rgb(44, 178, 196), glow = rgb(184, 255, 246), wraps = { rgb(88, 200, 214), rgb(34, 122, 158), rgb(196, 246, 246), rgb(54, 160, 188) } },
	Blessed = { main = rgb(250, 226, 164), glow = rgb(255, 246, 214), wraps = { rgb(255, 252, 244), rgb(248, 236, 208), rgb(255, 255, 255), rgb(240, 214, 150) } },
	-- Vespera's own: dusk violet, lit teal.
	Dusk = { main = rgb(116, 74, 196), glow = rgb(132, 236, 236), wraps = { rgb(74, 44, 138), rgb(48, 30, 98), rgb(104, 70, 176), rgb(38, 86, 128) } },
} :: { [string]: { main: Color3, glow: Color3, wraps: { Color3 } } }
for _, s in require(script.Parent.SeasonList) do
	Palette.Rarity[s.cocoon] = { main = s.colour, glow = s.glow, wraps = s.wraps }
end

function Palette.shade(c: Color3, by: number): Color3
	return if by < 0 then c:Lerp(Palette.Ink, -by) else c:Lerp(Palette.White, by)
end

-- What each mutation looks like (Config.Mutations): one colour to each.
Palette.Mutation = {
	Shocked = { main = Color3.fromRGB(255, 214, 40), glow = Color3.fromRGB(255, 240, 120) },
	Frozen = { main = Color3.fromRGB(116, 200, 255), glow = Color3.fromRGB(206, 242, 255) },
	Molten = { main = Color3.fromRGB(255, 106, 26), glow = Color3.fromRGB(255, 190, 70) },
	Cosmic = { main = Color3.fromRGB(196, 84, 255), glow = Color3.fromRGB(255, 176, 244) },
	Blooming = { main = Color3.fromRGB(255, 150, 184), glow = Color3.fromRGB(255, 224, 232) },
	Bubbly = { main = Color3.fromRGB(60, 190, 214), glow = Color3.fromRGB(190, 244, 250) },
	Candied = { main = Color3.fromRGB(255, 104, 160), glow = Color3.fromRGB(255, 236, 244) },
	Haunted = { main = Color3.fromRGB(255, 146, 60), glow = Color3.fromRGB(176, 255, 190) },
	Alien = { main = Color3.fromRGB(110, 230, 130), glow = Color3.fromRGB(206, 255, 206) },
} :: { [string]: { main: Color3, glow: Color3 } }

return Palette
