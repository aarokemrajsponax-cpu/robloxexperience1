--!strict
-- The game's colours. A rainbow, but a chosen one: eight candy colours of about the same strength,
-- a warm cream, and a deep indigo that every outline and shadow is drawn in (never black), so
-- anything built from these belongs together.

local rgb = Color3.fromRGB

local Palette = {
	Red = rgb(255, 92, 104),
	Orange = rgb(255, 150, 66),
	Yellow = rgb(255, 211, 78),
	Lime = rgb(150, 224, 96),
	Mint = rgb(74, 214, 170),
	Sky = rgb(82, 190, 255),
	Blue = rgb(104, 124, 255),
	Purple = rgb(168, 112, 255),
	Pink = rgb(255, 118, 186),

	Cream = rgb(255, 246, 230),
	Cloud = rgb(238, 241, 255),
	Lilac = rgb(214, 205, 255),
	Ink = rgb(42, 32, 78),
	Deep = rgb(66, 50, 118),
	White = rgb(255, 255, 255),
	Gold = rgb(255, 198, 60),
}

-- Round the wheel.
Palette.Rainbow = { Palette.Red, Palette.Orange, Palette.Yellow, Palette.Lime, Palette.Mint, Palette.Sky, Palette.Blue, Palette.Purple, Palette.Pink }

-- Each rarity's own look: `main` is what names it everywhere, `wraps` the bands round its cocoon,
-- `glow` its light.
Palette.Rarity = {
	Common = { main = rgb(176, 190, 214), glow = rgb(255, 240, 214), wraps = { rgb(255, 244, 226), rgb(255, 214, 200), rgb(255, 236, 178), rgb(206, 236, 214) } },
	Uncommon = { main = rgb(92, 214, 122), glow = rgb(190, 255, 170), wraps = { rgb(122, 226, 118), rgb(60, 196, 150), rgb(196, 240, 110), rgb(40, 168, 140) } },
	Rare = { main = rgb(70, 168, 255), glow = rgb(170, 232, 255), wraps = { rgb(92, 196, 255), rgb(64, 132, 255), rgb(160, 236, 255), rgb(90, 104, 246) } },
	Epic = { main = rgb(178, 104, 255), glow = rgb(236, 170, 255), wraps = { rgb(146, 84, 255), rgb(226, 92, 236), rgb(98, 60, 206), rgb(255, 132, 214) } },
	Legendary = { main = rgb(255, 178, 40), glow = rgb(255, 232, 140), wraps = { rgb(255, 200, 60), rgb(255, 140, 50), rgb(255, 238, 150), rgb(255, 96, 90) } },
	Mythic = { main = rgb(255, 84, 160), glow = rgb(255, 255, 255), wraps = { rgb(255, 92, 104), rgb(255, 211, 78), rgb(74, 214, 170), rgb(82, 190, 255), rgb(168, 112, 255) } },
} :: { [string]: { main: Color3, glow: Color3, wraps: { Color3 } } }

-- A colour part of the way round the rainbow (t from 0 to 1, and round again).
function Palette.wheel(t: number): Color3
	local n = #Palette.Rainbow
	local at = (t % 1) * n
	local i = math.floor(at)
	return Palette.Rainbow[i % n + 1]:Lerp(Palette.Rainbow[(i + 1) % n + 1], at - i)
end

function Palette.shade(c: Color3, by: number): Color3
	return if by < 0 then c:Lerp(Palette.Ink, -by) else c:Lerp(Palette.White, by)
end

return Palette
