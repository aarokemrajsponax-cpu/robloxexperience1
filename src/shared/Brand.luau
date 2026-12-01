--!strict
-- Brand constants (Appendix G). Colours, type, voice. Nothing here is tunable at runtime.

local Brand = {}

-- (Build 87) The game is "Become The Richest Guest"; the house it's played in is the Maison.
Brand.Name = "BECOME THE RICHEST GUEST"
Brand.Title = "Become The Richest Guest"
Brand.House = "THE MAISON"
Brand.Tagline = "Build your Fortune. Master the Maison. Become the richest guest."
-- (Build 94) The house's owner as every screen names it: Tyler (Config.Admin.hostName; the
-- owner's account keeps its own name in the audit and the Owner Console).
Brand.Credit = "development of Tyler"
Brand.Owner = "Tyler"

Brand.Colours = {
	nearBlack = Color3.fromHex("060709"),
	room = Color3.fromHex("0E1116"),
	roomDeep = Color3.fromHex("050608"),
	bone = Color3.fromHex("F2ECE2"),
	-- (Secondary lines, raised for contrast on the black glass: never grey on grey.)
	smoke = Color3.fromHex("C2C7CF"),
	dim = Color3.fromHex("9EA5AF"),
	-- (Build 109) Champagne gold: the mark of quality, a little paler and more refined than brass.
	gold = Color3.fromRGB(210, 178, 116),
	lightGold = Color3.fromRGB(242, 226, 184),
	deepGold = Color3.fromRGB(111, 87, 34),
	felt = Color3.fromRGB(16, 17, 20),
	burgundy = Color3.fromRGB(74, 22, 32),
	glass = Color3.fromRGB(24, 28, 34),
	-- The 2070 light: the gold edge as it catches, and the glow behind it.
	brightGold = Color3.fromRGB(255, 236, 190),
	glow = Color3.fromRGB(255, 196, 92),
}

-- The house type (Build 61): Gotham SSm all the way, heavy and round for titles and headings (set in
-- capitals), the same face lighter for everything else: the chunky, friendly letters of the dock's
-- keys, read at a glance on any screen. Both are Roblox's own built-in faces: nothing to fetch,
-- nothing thin, never a stand-in while they load. Michroma (the old wide "space" face) is still a
-- choice in the Lettering setting, as are the serifs; Playfair Display's italic stays for the
-- house's few quoted lines.
local GOTHAM = "rbxasset://fonts/families/GothamSSm.json"
local MICHROMA = "rbxasset://fonts/families/Michroma.json"
local PLAYFAIR = "rbxassetid://12187374765"
local BASKERVILLE = "rbxassetid://12187365769"

Brand.FontAssets = { display = GOTHAM, space = MICHROMA, ui = GOTHAM, book = BASKERVILLE, serif = PLAYFAIR }

Brand.Fonts = {
	display = Font.new(GOTHAM, Enum.FontWeight.Heavy),
	displayItalic = Font.new(PLAYFAIR, Enum.FontWeight.Regular, Enum.FontStyle.Italic),
	-- Scores, clocks and prices: full-height figures, heavy enough to read at a glance.
	figures = Font.new(GOTHAM, Enum.FontWeight.Bold),
	body = Font.new(GOTHAM, Enum.FontWeight.Medium),
	bodyMedium = Font.new(GOTHAM, Enum.FontWeight.Bold),
	bodyBold = Font.new(GOTHAM, Enum.FontWeight.Bold),
	heavy = Font.new(GOTHAM, Enum.FontWeight.Heavy),
	light = Font.new(GOTHAM, Enum.FontWeight.Regular),
	-- For the few things that are engraved (a signet, a coin).
	serif = Font.new(PLAYFAIR, Enum.FontWeight.Bold),
}

Brand.Lettering = {
	Bold = Brand.Fonts.display,
	Space = Font.new(MICHROMA, Enum.FontWeight.Regular),
	Editorial = Font.new(PLAYFAIR, Enum.FontWeight.Regular),
	Book = Font.new(BASKERVILLE, Enum.FontWeight.Regular),
	Ledger = Font.fromEnum(Enum.Font.Merriweather),
	-- (An earlier choice, still read from saves.)
	Modern = Font.new(GOTHAM, Enum.FontWeight.Bold),
} :: { [string]: Font }

-- House style swatches (Appendix F): accent on base.
Brand.HouseStyles = {
	["Luxury Black"] = { accent = Color3.fromHex("C6A052"), base = Color3.fromHex("0E1116"), light = false },
	["Luxury Gold"] = { accent = Color3.fromHex("D8AE5A"), base = Color3.fromHex("17110A"), light = false },
	["Emerald Club"] = { accent = Color3.fromHex("CAA862"), base = Color3.fromHex("0A1912"), light = false },
	["Bordeaux"] = { accent = Color3.fromHex("DEA488"), base = Color3.fromHex("1C0C13"), light = false },
	["Platinum"] = { accent = Color3.fromHex("AAC4DC"), base = Color3.fromHex("0D131D"), light = false },
	["Ivory Suite"] = { accent = Color3.fromHex("96742E"), base = Color3.fromHex("F1EADE"), light = true },
}

Brand.TrailColours = {
	House = Color3.fromRGB(236, 216, 166),
	Ice = Color3.fromHex("DBEEFB"),
	Rose = Color3.fromHex("F6C2C8"),
	Mint = Color3.fromHex("BDF0D6"),
	Violet = Color3.fromHex("D2C4F6"),
}

-- The year is read from the clock, never typed.
function Brand.year(): number
	local now = os.date("!*t")
	return now.year
end

function Brand.copyright(): string
	return `© {Brand.year()} {Brand.Owner}`
end

return Brand
