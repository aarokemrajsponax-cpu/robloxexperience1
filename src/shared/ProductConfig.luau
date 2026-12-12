--!strict
-- The product catalog: every developer product and game pass the house sells, in one place, with
-- what it gives, its rules, how it's shown and which server handler grants it. Nothing about a
-- product's economics is written anywhere else: gameplay code asks this module.
--
-- Ids. Developer products are found by their exact Name in Creator Hub (see server
-- Purchases/Catalog), so `Id` can stay 0. Game passes can't be listed from inside a game, so a
-- pass's id must be pasted into `Id` (or Config.Products, which wins and can be set live).
--
-- Prices. Roblox owns the real price (set in Creator Hub; it can differ per player under Roblox's
-- price tests). `ReferencePrice` is the price this catalog was designed around: it's shown only
-- when Roblox hasn't answered, and the risk check compares receipts with it (never to refuse one).
--
-- Validated at server start (ProductConfig.validate): a broken entry is switched off and reported
-- on the owner's screen, never sold.

local BarMenu = require(script.Parent.BarMenu)
local Salutes = require(script.Parent.Salutes)
local Wardrobe = require(script.Parent.Wardrobe)

local ProductConfig = {}

export type ProductType = "DeveloperProduct" | "GamePass"
export type Tier = "Entry" | "Medium" | "Premium" | "Prestige"

export type Entry = {
	Key: string, -- stable: saved in profiles, the ledger and analytics
	Name: string, -- exactly as created in Creator Hub (matched ignoring case and spacing)
	Aliases: { string }?, -- older names it may still have in Creator Hub (found as well)
	ProductType: ProductType,
	Id: number, -- 0: found by Name (developer products) or not on sale yet (game passes)
	Handler: string, -- the server grant handler (Purchases/Grants)
	Fallback: string?, -- a game pass with no id yet is sold as this developer product instead
	Pricing: { ReferencePrice: number, Tier: Tier, Rationale: string },
	Reward: { [string]: any },
	Rules: { [string]: any },
	UX: { DisplayName: string, Category: string, Line: string, Offer: boolean, Order: number, Action: string },
}

---------------------------------------------------------------------------------------------------
-- Settings for the purchase system itself
---------------------------------------------------------------------------------------------------
ProductConfig.Settings = {
	LedgerStore = "MaisonNoir_PurchaseLedger", -- DataStore holding one record per PurchaseId
	LeaseSeconds = 90, -- a server's claim on a receipt it's granting; another may take over after
	LeaseWaitSeconds = 20, -- a receipt claimed elsewhere waits this long for the claim to lapse
	SaveTimeoutSeconds = 30, -- how long a receipt waits for the profile save that holds it
	ProfileWaitSeconds = 15, -- how long a receipt waits for the buyer's profile to open
	ReceiptBinding = "ProcessReceipt", -- or "BindReceiptHandler" (newer API; see MONETIZATION.md)
	ReceiptsKept = 200, -- PurchaseIds kept in each profile (the idempotency marks)
	LedgerOutboxMax = 50, -- ledger records still to be marked Granted, kept in the profile
	DiscoverEverySeconds = 300, -- re-read the experience's developer products this often
	PriceCacheSeconds = 300,
	MaxGiltMultiplier = 10, -- every Gilt boost together (events, Double Gilt, Luck) never exceeds this
	MaxLedgerMultiplier = 6,
	PromptDebounceSeconds = 1, -- the same purchase window asked for again within this: a double click
	ImpressionGapSeconds = 600, -- an offer shown to a guest is counted once in this long
	LuckWriteSeconds = 5, -- God-Mode Luck's time left is written into the profile this often
	AutoUseRetrySeconds = 15, -- credits that start by themselves (a Golden Hour...) are retried this often
	OutboxFlushSeconds = 120, -- ledger records still to be marked Granted are retried this often
	LedgerTries = 3, -- a ledger write is tried this many times (0.75 s, 1.5 s apart) before it waits
	PassConfirmTries = 5, -- a pass bought here is confirmed with Roblox this many times (2, 4, 6... s apart)
}

-- (Build 142) The lean store. A smaller store that earns its place beats seventy products.
-- Launch: the products worth having on sale from day one. The owner is told about a missing
-- one of these only (Catalog.missing), so nothing else needs making in Creator Hub to launch.
-- Every other product still sells if it's made (nothing here is switched off by Launch).
ProductConfig.Launch = {
	"doubleGilt", "butler", "brainrotPenthouse", "ledger", "introduction", "season",
	"tier49", "tier79", "tier99", "tier149", "tier199", "tier249", "tier299", "tier399", "tier499", "tier599",
	"gems1", "gems2", "goldenHour", "megalodonRainmaker", "spectacleFireworks", "salute_goldLeaf",
	"grandPrixGarage", "goldKey", "velocityElite",
} :: { string }

-- Held back: never offered or sold while Config Store.hold.<key> is true (the default), even if
-- the product exists in Creator Hub. Each one pays to take something from another guest, or
-- sells the way out of a moment the game made hard. A receipt for one is still granted (a guest
-- who paid always gets it), and credits already held still work. The owner can turn any one back
-- on, live, with Config Store.hold.<key> = false.
ProductConfig.Held = {
	ballroomBomb = "pays to make another guest's table lose",
	ballroomBlackout = "pays to make another guest's table lose",
	ballroomFreeze = "pays to make another guest's table lose",
	ballroomShield = "only answers paid sabotage, which is held back",
	luxeMidwaySteal = "pays to take a piece out of another guest's bag",
	basementPush = "pays to shove another guest off their run",
	chronosDefiance = "sold on a clock, the moment a run fails",
	reviveVelvet = "sold on a clock, the moment a run fails",
	reviveObsidian = "sold on a clock, the moment a run fails",
	reviveMidnight = "sold on a clock, the moment a run fails",
	playGiftsAll = "sells the end of a wait for gifts that are free",
} :: { [string]: string }

-- The fraud-and-anomaly check (server Purchases/Risk). It never refuses or swallows a paid
-- receipt: Normal and Review change nothing for the guest; Restricted only pauses *new* prompts.
ProductConfig.Risk = {
	ReviewAt = 3, -- risk points for Review (logged, the owner is told)
	RestrictAt = 6, -- risk points for Restricted (no new purchase prompts for a while)
	RestrictHours = 6,
	RegionHopHours = 2, -- a different country within this long of the last session: +1
	RegionWindowHours = 24,
	ManyRegions = 3, -- this many countries within the window: +2
	VelocityWindowMinutes = 10,
	VelocityCount = 12, -- receipts within the window: +2
	DailyCount = 60, -- receipts within a day: +2
	FailureWindowMinutes = 60,
	FailureCount = 5, -- failed or deferred grants within the window: +1
	PriceTolerance = 0.5, -- a receipt this far from both the live and the reference price: +1
	RegionsKept = 6,
	PurchasesKept = 80,
	FailuresKept = 12,
}

---------------------------------------------------------------------------------------------------
-- The catalog
---------------------------------------------------------------------------------------------------
local list: { Entry } = {}

local function add(e: Entry)
	table.insert(list, e)
end

-- The five new products (see MONETIZATION.md for each one's segment, value and metrics).
add({
	Key = "velocityElite",
	Name = "VIP Velocity Elite",
	ProductType = "GamePass",
	Id = 0, -- paste the game pass id here (or Config.Products.velocityElite)
	Handler = "velocity",
	Fallback = "velocityEliteProduct",
	Pricing = { ReferencePrice = 299, Tier = "Medium", Rationale = "A permanent convenience (speed round the house, never in the competitive rooms) and a trail: priced as a one-time treat, well under the Gold Key." },
	Reward = { Type = "Velocity", SpeedMultiplier = 1.5 },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "VIP Velocity Elite", Category = "Status", Line = "Move 1.5× faster round the house, for good, with a gold trail. Games keep one pace.", Offer = true, Order = 30, Action = "prompt" },
})
add({
	Key = "velocityEliteProduct",
	Name = "VIP Velocity Elite", -- the same name as the pass: a pass and a product may share one
	Aliases = { "VIP Velocity Elite Pass" }, -- the name it was made with in Creator Hub
	ProductType = "DeveloperProduct",
	Id = 0, -- only used when there's no game pass: the same perk, bought once
	Handler = "velocity",
	Pricing = { ReferencePrice = 299, Tier = "Medium", Rationale = "The same as the pass, for experiences without one; a second purchase becomes Boutique credit." },
	Reward = { Type = "Velocity", SpeedMultiplier = 1.5 },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0, DuplicateCredit = "tier499" },
	UX = { DisplayName = "VIP Velocity Elite", Category = "Status", Line = "Walk and run 1.5× faster round the house, for good, with a gold trail at your heels. In Steal a Luxe, the Basement and the Executive Suite everyone moves at one pace.", Offer = false, Order = 31, Action = "prompt" },
})
add({
	Key = "chronosDefiance",
	Name = "Chronos Defiance",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "revive",
	Pricing = { ReferencePrice = 89, Tier = "Entry", Rationale = "Offered in a ten-second moment: cheap enough to decide at once, repeatable without regret." },
	Reward = { Type = "Revive", Seconds = 15 },
	Rules = {
		WindowSeconds = 10, -- how long the offer stands when the clock runs out
		PromptWaitSeconds = 60, -- the countdown waits this long at most while Roblox's window is open
		ReceiptWaitSeconds = 25, -- after a purchase, how long the table waits for Roblox's receipt
		MaxUsesPerRound = 1,
		MaxUsesPerRun = 3,
		MaxHeld = 5, -- revives kept for later (a receipt that arrived after the moment passed)
		BoardsCountRevivedPoints = false, -- the boards keep the score from before the revive
		Stackable = true,
		CooldownSeconds = 0,
	},
	-- (Not on the Shop's page: it's only ever offered in its moment, at a timed table's clock or
	-- when security catches a guest in the Executive Suite. Never a card that can't be bought.)
	UX = { DisplayName = "Chronos Defiance", Category = "Survival", Line = "When the clock runs out in a timed room: +15 seconds. When security catches you in the Executive Suite: back in the run, your code digits kept.", Offer = false, Order = 60, Action = "prompt" },
})
-- A revive priced by the room: the harder the room, the more its revive costs (and each is spent
-- only in its own room). Until a room's product exists in Creator Hub, Chronos Defiance stands in.
ProductConfig.RoomRevives = { velvet = "reviveVelvet", obsidian = "reviveObsidian", midnight = "reviveMidnight" } :: { [string]: string }
local roomRevives: { { room: string, name: string, price: number, why: string } } = {
	{ room = "velvet", name = "Revive: Velvet Room", price = 29, why = "The gentlest room: the cheapest second chance." },
	{ room = "obsidian", name = "Revive: Obsidian Room", price = 59, why = "A harder room, a dearer second chance." },
	{ room = "midnight", name = "Revive: Midnight Room", price = 99, why = "The hardest room, the dearest second chance: a deep run is worth it." },
}
for _, r in roomRevives do
	local room, name, price, why = r.room, r.name, r.price, r.why
	add({
		Key = ProductConfig.RoomRevives[room],
		Name = name,
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "revive",
		Pricing = { ReferencePrice = price, Tier = if price <= 99 then "Entry" else "Medium", Rationale = why },
		Reward = { Type = "Revive", Seconds = 15, Room = room },
		Rules = {
			WindowSeconds = 10,
			PromptWaitSeconds = 60,
			ReceiptWaitSeconds = 25,
			MaxUsesPerRound = 1,
			MaxUsesPerRun = 3,
			MaxHeld = 5,
			BoardsCountRevivedPoints = false,
			Stackable = true,
			CooldownSeconds = 0,
		},
		UX = { DisplayName = name, Category = "Survival", Line = "When the clock runs out in this room: +15 seconds and your run goes on.", Offer = false, Order = 61, Action = "prompt" },
	})
end
add({
	Key = "emperorsDecree",
	Name = "Emperor's Decree",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "decree",
	Pricing = { ReferencePrice = 249, Tier = "Premium", Rationale = "A moment of fame with your own words: above a Gold Confetti salute, below the Grand Salute." },
	Reward = { Type = "Decree", DisplaySeconds = 8 },
	Rules = {
		MaxLength = 80,
		GlobalGapSeconds = 20, -- between two decrees in one house
		PlayerCooldownSeconds = 120, -- between two of one guest's decrees
		QueueMax = 3, -- decrees waiting their turn in one house
		PendingSeconds = 300, -- a written decree waits this long for its purchase
		MaxHeld = 5,
		Stackable = true,
		CooldownSeconds = 0,
	},
	UX = { DisplayName = "Emperor's Decree", Category = "Social", Line = "Your words in gold on every screen for 8 seconds.", Offer = true, Order = 40, Action = "compose" },
})
add({
	Key = "godModeLuck",
	Name = "Luck Booster", -- as created in Creator Hub
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "luck",
	Pricing = { ReferencePrice = 399, Tier = "Premium", Rationale = "Personal and stronger than a Golden Hour (250, 2× for everyone): 2.5× for you, twice as long." },
	Reward = { Type = "Luck", Multiplier = 2.5, DurationSeconds = 1800, Systems = { "gilt", "ledger" } },
	Rules = { Stack = "extend", MaxSeconds = 6 * 3600, Stackable = true, CooldownSeconds = 0 },
	UX = { DisplayName = "Luck Booster", Category = "Boost", Line = "2.5× Gilt and Ledger pages for 30 minutes of play.", Offer = true, Order = 20, Action = "prompt" },
})
add({
	Key = "megalodonRainmaker",
	Name = "Megalodon Rainmaker",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "rain",
	Pricing = { ReferencePrice = 699, Tier = "Prestige", Rationale = "The top of the ladder: a spectacle for the whole house that pays every guest, bought for status." },
	Reward = { Type = "Rain", ShareGilt = 150, PurchaserBonusGilt = 500, DurationSeconds = 20, MaxRecipients = 60 },
	Rules = { CooldownSeconds = 0, ServerGapSeconds = 120, QueueMax = 2, MaxHeld = 3, Stackable = true },
	UX = { DisplayName = "Megalodon Rainmaker", Category = "Spectacle", Line = "Make it rain: 150 Gilt for everyone, 500 more for you.", Offer = true, Order = 50, Action = "prompt" },
})

-- Time at the Foyer's grand piano: everyone in the Foyer hears you, and the house's music rests
-- while you play. Time is kept in the profile and only runs while you sit at the keys.
for _, session in {
	{ key = "pianoSession1", name = "Piano Session 1 Minute", minutes = 1, price = 99, tier = "Entry" :: Tier },
	{ key = "pianoSession3", name = "Piano Session 3 Minutes", minutes = 3, price = 349, tier = "Medium" :: Tier },
	{ key = "pianoSession5", name = "Piano Session 5 Minutes", minutes = 5, price = 599, tier = "Premium" :: Tier },
	{ key = "pianoSession10", name = "Piano Session 10 Minutes", minutes = 10, price = 899, tier = "Prestige" :: Tier },
} do
	add({
		Key = session.key,
		Name = session.name,
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "piano",
		Pricing = { ReferencePrice = session.price, Tier = session.tier, Rationale = "The house's centrepiece, played for the whole Foyer: AJKR's prices, longer sessions cheaper by the minute." },
		Reward = { Type = "Piano", Seconds = session.minutes * 60 },
		Rules = { Stackable = true, CooldownSeconds = 0 },
		UX = {
			DisplayName = if session.minutes == 1 then "1 minute at the piano" else string.format("%d minutes at the piano", session.minutes),
			Category = "Piano",
			Line = "Play the Foyer's grand piano for everyone in the room. Your time only runs while you sit at the keys.",
			-- Offered at the piano itself, not in the Boutique's list.
			Offer = false,
			Order = 60 + session.minutes,
			Action = "piano",
		},
	})
end

-- The Terrace bar's house specials: a treat you hold and enjoy, at the price on the menu. Saved
-- as a credit first (so a receipt is never lost), and served at once. Cosmetic: no score, no Gilt.
for _, special in {
	{ key = "barGoldSpritz", name = "Gold-Leaf Spritz", item = "goldSpritz", price = 75, tier = "Entry" :: Tier, line = "A glowing sparkling spritz with gold leaf, to hold and sip on the Terrace. No alcohol. Cosmetic only." },
	{ key = "barMacaronTower", name = "Macaron Tower", item = "tower", price = 149, tier = "Entry" :: Tier, line = "Twelve macarons in a gold tower, with sparkles while you hold it. Cosmetic only." },
	{ key = "barGrandPlatter", name = "Grand Platter", item = "platter", price = 299, tier = "Premium" :: Tier, line = "A silver platter of sweets: every guest near you is handed a macaron, free. Cosmetic only." },
} do
	add({
		Key = special.key,
		Name = special.name,
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "barTreat",
		Pricing = { ReferencePrice = special.price, Tier = special.tier, Rationale = "A small, fun, plainly priced treat; the platter is shared with everyone near." },
		Reward = { Type = "Treat", Item = special.item },
		Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 5 },
		UX = { DisplayName = special.name, Category = "Terrace", Line = special.line, Offer = false, Order = 80, Action = "bar" },
	})
end

-- Gems: the house's rare currency, for the Cabinet's curios (each sold at a fixed Gem price, the
-- exact one you choose). Never random. More Gems per Robux in the bigger packs, said plainly.
-- (Build 105) Close to one Gem for each Robux (a little under it): 180 for 199, 750 for 799, 1,950
-- for 1,999. (Build 110) The house keeps a margin: 160 for 199 (0.80 a Robux), 680 for 799
-- (0.85), 1,800 for 1,999 (0.90): still more Gems per Robux in the bigger packs, said plainly.
-- The Robux price itself is set on each product in Creator Hub (and shown from Roblox).
for _, pack in {
	{ key = "gems1", name = "Gem Pouch", gems = 160, price = 199, tier = "Entry" :: Tier },
	{ key = "gems2", name = "Gem Case", gems = 680, price = 799, tier = "Premium" :: Tier },
	{ key = "gems3", name = "Gem Trunk", gems = 1800, price = 1999, tier = "Prestige" :: Tier },
} do
	add({
		Key = pack.key,
		Name = pack.name,
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "gems",
		Pricing = { ReferencePrice = pack.price, Tier = pack.tier, Rationale = "Gems buy the Cabinet's curios at fixed prices; bigger packs give more per Robux." },
		Reward = { Type = "Gems", Amount = pack.gems },
		Rules = { Stackable = true, CooldownSeconds = 0 },
		UX = { DisplayName = string.format("%s · %d Gems", pack.name, pack.gems), Category = "Gems", Line = string.format("%d Gems, at once. Spend them in the Cabinet on the exact curio you choose.", pack.gems), Offer = false, Order = 90, Action = "gems" },
	})
end

-- Suite spectacles: a show played in your own Suite whenever you choose (each purchase is one
-- show, kept until you play it). Cosmetic only; nothing random.
for _, show in {
	{ key = "spectacleFireworks", name = "Suite Fireworks", price = 199, tier = "Medium" :: Tier, line = "A forty-five-second pyromusical over the whole estate, best from your Suite's terrace: chrysanthemums to taiko drums, then a golden finale to Handel." },
	{ key = "spectacleMemes", name = "Meme Takeover", price = 299, tier = "Medium" :: Tier, line = "Ninety seconds of brainrot: your own squad drops in, leads the dance and fights a giant boss meme to a K.O. Then a Meme Frenzy: your squad earns double for 15 minutes." },
	{ key = "spectacleGolden", name = "Golden Transformation", price = 499, tier = "Premium" :: Tier, line = "The Midas touch: a ring of gold turns your whole Suite to gold, gold confetti and coins fall, a choir sings and a crown settles on your head. Then all is as it was." },
} do
	add({
		Key = show.key,
		Name = show.name,
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "spectacle",
		Pricing = { ReferencePrice = show.price, Tier = show.tier, Rationale = "A show in your own Suite: priced plainly, kept until played." },
		Reward = { Type = "Spectacle", Show = show.key },
		Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 10 },
		UX = { DisplayName = show.name, Category = "Suite", Line = show.line, Offer = false, Order = 85, Action = "spectacle" },
	})
end

-- What the house already sold (unchanged prices and rewards, now in the catalog).
add({
	Key = "doubleGilt",
	Name = "Double Gilt",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "doubleGilt",
	Pricing = { ReferencePrice = 998, Tier = "Prestige", Rationale = "The best-value permanent boost; anchors the ladder." },
	Reward = { Type = "DoubleGilt", Multiplier = 2 },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0, DuplicateCredit = "tier599" },
	UX = { DisplayName = "Double Gilt", Category = "Boost", Line = "Every Gilt you earn, doubled. For good.", Offer = true, Order = 10, Action = "prompt" },
})
add({
	Key = "goldenHour",
	Name = "Golden Hour for Everyone",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "goldenHour",
	Pricing = { ReferencePrice = 250, Tier = "Medium", Rationale = "A generous gesture at an entry price; the buyer is announced." },
	Reward = { Type = "GoldenHour", Minutes = 15 },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 5 },
	UX = { DisplayName = "Golden Hour for Everyone", Category = "Social", Line = "Double Gilt for the whole server, 15 minutes, your name on it.", Offer = true, Order = 15, Action = "prompt" },
})
-- (Build 105) At the house's Gilt scale: about 400 Gilt a Robux, more in the bigger ones (the same
-- worth as a Boutique piece bought with Gilt, Config.Gilt.perRobux at the scale).
for i, amount in { 40000, 130000, 380000 } do
	local names = { "Gilt Purse", "Gilt Chest", "Gilt Vault" }
	local prices = { 97, 299, 799 }
	local lines = { "%s Gilt, at once.", "%s Gilt, at once. More Gilt for each Robux.", "%s Gilt, at once. The most Gilt for each Robux." }
	local formatted = tostring(amount):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	add({
		Key = "giltPurse" .. i,
		Name = names[i],
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "gilt",
		Pricing = { ReferencePrice = prices[i], Tier = if i == 1 then "Entry" elseif i == 2 then "Medium" else "Premium", Rationale = "A Gilt bundle; each step up gives more Gilt per Robux." },
		Reward = { Type = "Gilt", Amount = amount },
		Rules = { Stackable = true, CooldownSeconds = 0 },
		UX = { DisplayName = names[i], Category = "Gilt", Line = string.format(lines[i], formatted), Offer = true, Order = 70 + i, Action = "prompt" },
	})
end
add({
	Key = "goldKey",
	Name = "The Gold Key",
	ProductType = "GamePass",
	Id = 0, -- paste the game pass id here (or Config.Products.goldKey)
	Handler = "goldKey",
	Fallback = "goldKeyProduct",
	Pricing = { ReferencePrice = 1999, Tier = "Prestige", Rationale = "The house's membership: rooms, looks and +20% Gilt." },
	Reward = { Type = "GoldKey" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "The Gold Key", Category = "Status", Line = "+20% Gilt for good, plus the Study, a gold nameplate and Gold Key looks.", Offer = true, Order = 25, Action = "prompt" },
})
add({
	Key = "goldKeyProduct",
	Name = "The Gold Key",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "goldKey",
	Pricing = { ReferencePrice = 1999, Tier = "Prestige", Rationale = "The Gold Key for experiences without the pass; a second purchase becomes credit." },
	Reward = { Type = "GoldKey" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0, DuplicateCredit = "tier599" },
	UX = { DisplayName = "The Gold Key", Category = "Status", Line = "+20% Gilt for good, the Study in your Suite, a gold nameplate, and Gold Key looks.", Offer = false, Order = 26, Action = "prompt" },
})
add({
	Key = "goldKeyGift",
	Name = "Gold Key Gift",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "goldKeyGift",
	Pricing = { ReferencePrice = 1999, Tier = "Prestige", Rationale = "The Gold Key's price, given to another guest." },
	Reward = { Type = "GoldKeyGift" },
	Rules = { Stackable = true, CooldownSeconds = 0 },
	UX = { DisplayName = "The Gold Key, as a gift", Category = "Gifts", Line = "Give another guest in the house the Gold Key.", Offer = false, Order = 27, Action = "none" },
})
add({
	Key = "introduction",
	Name = "The Introduction",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "introduction",
	Pricing = { ReferencePrice = 99, Tier = "Entry", Rationale = "A first-week welcome pack; the cheapest way in." },
	Reward = { Type = "Introduction" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0, FirstDays = 7, DuplicateCredit = "tier99" },
	UX = { DisplayName = "The Introduction", Category = "Welcome", Line = "A first-week welcome: a jacket, a chime and a painting for your Suite.", Offer = false, Order = 5, Action = "prompt" },
})
add({
	Key = "ledger",
	Name = "Leather-Bound Ledger",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "ledger",
	Pricing = { ReferencePrice = 299, Tier = "Medium", Rationale = "The Term's reward track; every page already reached pays out at once." },
	Reward = { Type = "LeatherLedger" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0, DuplicateCredit = "tier399" },
	UX = { DisplayName = "Leather-Bound Ledger", Category = "Progress", Line = "The Term's premium row of rewards, every page already reached included.", Offer = false, Order = 80, Action = "prompt" },
})
add({
	Key = "season",
	Name = "Season Collection",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "season",
	Pricing = { ReferencePrice = 399, Tier = "Premium", Rationale = "Only in its season (real, recurring scarcity)." },
	Reward = { Type = "SeasonCollection" },
	Rules = { Stackable = false, CooldownSeconds = 0, DuplicateCredit = "tier399" },
	UX = { DisplayName = "Season Collection", Category = "Style", Line = "The season's pieces, sold only in their season.", Offer = false, Order = 81, Action = "prompt" },
})
-- The Ballroom (BallroomService, Purchases/Sabotage): sabotage during an evening, aimed at a table
-- and announced to the room with who sent it; and opening the Ballroom between its hours.
ProductConfig.Ballroom = { "ballroomBomb", "ballroomBlackout", "ballroomFreeze", "ballroomShield", "ballroomOpen" } :: { string }
local function ballroom(key: string, name: string, price: number, kind: string?, display: string, line: string, order: number)
	add({
		Key = key,
		Name = name,
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "ballroom",
		Pricing = { ReferencePrice = price, Tier = if price <= 99 then "Entry" else "Medium", Rationale = "A moment of drama in a race for a pot: cheap, instant, visible to the whole room." },
		Reward = if kind then { Type = "Sabotage", Kind = kind } else { Type = "BallroomOpen" },
		Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 20 },
		UX = { DisplayName = display, Category = "Ballroom", Line = line, Offer = false, Order = order, Action = "prompt" },
	})
end
ballroom("ballroomBomb", "Ballroom: Parcel Bomb", 19, "bomb", "Parcel Bomb", "Six lookalike pieces land on a table's felt in two seconds. Sent by guests watching, never by a player.", 85)
ballroom("ballroomBlackout", "Ballroom: Blackout", 29, "blackout", "Blackout", "A table's felt goes dark for six seconds. Sent by guests watching, never by a player.", 86)
ballroom("ballroomFreeze", "Ballroom: Butterfingers", 25, "freeze", "Butterfingers", "A table can't file a piece for four seconds. Sent by guests watching, never by a player.", 87)
ballroom("ballroomShield", "Ballroom: Shield", 15, "shield", "Shield", "Sent to a table still lit: it stops the next sabotage sent at that table. Sent by guests watching.", 88)
ballroom("ballroomOpen", "Open the Ballroom Now", 49, nil, "Open the Ballroom Now", "Opens the Ballroom for everyone in the house, right now.", 89)

-- The Grand Prix (GrandPrixService, Purchases/Racing): opening it between its hours, for everyone;
-- and the Private Garage, two more cars for its holders that drive exactly like the rest.
ProductConfig.GrandPrix = { "grandPrixOpen", "grandPrixGarage" } :: { string }
add({
	Key = "grandPrixOpen",
	Name = "Open the Grand Prix Now",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "grandPrix",
	Pricing = { ReferencePrice = 39, Tier = "Entry", Rationale = "Opens the races for the whole house: cheap, instant, shared." },
	Reward = { Type = "GrandPrixOpen" },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 20 },
	UX = { DisplayName = "Open the Grand Prix Now", Category = "Grand Prix", Line = "Opens the Grand Prix for everyone in the house, right now.", Offer = false, Order = 92, Action = "prompt" },
})
add({
	Key = "grandPrixGarage",
	Name = "The Private Garage",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "grandPrix",
	Pricing = { ReferencePrice = 199, Tier = "Medium", Rationale = "Two cars that are only yours to drive, for good. A look, never an edge: they drive like every other car." },
	Reward = { Type = "PrivateGarage" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0, DuplicateCredit = "tier199" },
	UX = { DisplayName = "The Private Garage", Category = "Grand Prix", Line = "Two cars only you can drive, for good. Same speed as the rest.", Offer = true, Order = 55, Action = "prompt" },
})

-- The Maison Basement (server/Attractions/Basement, Purchases/BasementSkip): one stage on, for a
-- guest stuck on it. A skipped run is never timed for the boards and a skipped stage pays nothing.
ProductConfig.Basement = { "basementSkip" } :: { string }
add({
	Key = "basementSkip",
	Name = "Basement: Skip a Stage",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "basementSkip",
	Pricing = { ReferencePrice = 19, Tier = "Entry", Rationale = "A way past a stage someone is stuck on, never a way up the boards. One skip a purchase; deeper stages take more skips, so the hard ones near the Treasury are never cheap." },
	Reward = { Type = "BasementSkip", Stages = 1 },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 10 },
	UX = { DisplayName = "Skip a Stage", Category = "The Maison Basement", Line = "One skip for the Maison Basement. One skip is one stage, at any depth, and the stage skipped still pays its Gilt. A skipped run isn't timed for the boards.", Offer = false, Order = 93, Action = "prompt" },
})

-- The holiday games (server/Holidays): more of the same fun, at a fixed price, never a chance.
-- Turkeys: five free catches each visit to the Harvest Field, then more. The sleigh: one ride to
-- the North Pole free each Christmas, then more.
ProductConfig.Holiday = { "turkeyMore", "turkeyHunter", "sleighRide", "sleighSeason" } :: { string }
add({
	Key = "turkeyMore",
	Name = "Turkey Round-Up: 10 More",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "holiday",
	Pricing = { ReferencePrice = 25, Tier = "Entry", Rationale = "An impulse top-up the moment the free catches run out, while the chase is hot." },
	Reward = { Type = "HolidayCatches", Amount = 10 },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 200 },
	UX = { DisplayName = "10 More Turkeys", Category = "Holiday", Line = "Catch ten more turkeys in the Harvest Field. Each pays its Gilt as usual.", Offer = false, Order = 95, Action = "prompt" },
})
add({
	Key = "turkeyHunter",
	Name = "Turkey Hunter Pass",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "holiday",
	Pricing = { ReferencePrice = 99, Tier = "Entry", Rationale = "Unlimited catching for the rest of the holiday: the obvious buy for anyone back more than twice." },
	Reward = { Type = "HolidayPass", Game = "thanksgiving" },
	Rules = { Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Turkey Hunter Pass", Category = "Holiday", Line = "Catch as many turkeys as you like until Thanksgiving's games close, on every visit.", Offer = false, Order = 96, Action = "prompt" },
})
add({
	Key = "sleighRide",
	Name = "Another Sleigh Ride",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "holiday",
	Pricing = { ReferencePrice = 29, Tier = "Entry", Rationale = "One more trip to the North Pole: up to 15 gifts to bring home." },
	Reward = { Type = "HolidayRide", Amount = 1 },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 50 },
	UX = { DisplayName = "Another Sleigh Ride", Category = "Holiday", Line = "One more ride on Santa's sleigh to the North Pole, with room for 15 gifts.", Offer = false, Order = 97, Action = "prompt" },
})
add({
	Key = "sleighSeason",
	Name = "Santa's Season Pass",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "holiday",
	Pricing = { ReferencePrice = 149, Tier = "Medium", Rationale = "Every ride free for the rest of Christmas: the best value for anyone who loves the gift run." },
	Reward = { Type = "HolidayPass", Game = "christmas" },
	Rules = { Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Santa's Season Pass", Category = "Holiday", Line = "Ride Santa's sleigh to the North Pole as often as you like until Christmas's games close.", Offer = false, Order = 98, Action = "prompt" },
})
-- Luxury Island (shared/Island): two jet liveries that are only a look, for good. Every other
-- livery and every island light is had for Gilt or Gems at the Jet Gallery's desk.
ProductConfig.Island = { "jetAurora", "jetSovereign" } :: { string }
add({
	Key = "jetAurora",
	Name = "Jet Livery: Midnight Aurora",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "jetLivery",
	Pricing = { ReferencePrice = 149, Tier = "Medium", Rationale = "A look for your jet, for good: navy, with violet light along its flanks. Nothing faster, nothing more." },
	Reward = { Type = "JetLivery", Livery = "aurora" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Midnight Aurora livery", Category = "Luxury Island", Line = "Your jet in navy, with violet light along its flanks: yours for good, worn whenever you like.", Offer = false, Order = 94, Action = "prompt" },
})
add({
	Key = "jetSovereign",
	Name = "Jet Livery: Sovereign Gold",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "jetLivery",
	Pricing = { ReferencePrice = 349, Tier = "Premium", Rationale = "The island's finest look for a jet, for good: gold leaf over black. A look only." },
	Reward = { Type = "JetLivery", Livery = "sovereign" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Sovereign Gold livery", Category = "Luxury Island", Line = "Your jet in gold leaf over black: yours for good, worn whenever you like.", Offer = false, Order = 95, Action = "prompt" },
})
-- (Build 104) Luxury Island's rides (shared/IslandCraft): the jet ski and the helicopter, each
-- for good, for Robux or for Gilt (the Gilt price is shown beside it; the Day Yacht is free).
-- A ride only: nothing a ride does pays.
-- (Build 105) Mischief: prepaid plays, one press each (server/Purchases/Mischief). Each is spent on
-- the server only when it lands; a guest just hit is safe for a while; never random, never a score.
ProductConfig.Mischief = { "luxeMidwaySteal", "basementPush" } :: { string }
add({
	Key = "luxeMidwaySteal",
	Name = "Midway Steal",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "mischief",
	Pricing = { ReferencePrice = 19, Tier = "Entry", Rationale = "A small, fun play: one press, kept until used, spent only when it lands." },
	Reward = { Type = "Mischief", Kind = "midway" },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 10 },
	UX = { DisplayName = "Midway Steal", Category = "Fun", Line = "In Steal a Luxe: snatch the finest piece out of a nearby guest's bag while they carry it, and bank it yourself. One press, kept until you use it; nothing is taken if it can't land.", Offer = false, Order = 96, Action = "prompt" },
})
add({
	Key = "basementPush",
	Name = "Basement Push",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "mischief",
	Pricing = { ReferencePrice = 19, Tier = "Entry", Rationale = "A small, fun play: one press, kept until used, spent only when it lands." },
	Reward = { Type = "Mischief", Kind = "push" },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 10 },
	UX = { DisplayName = "Basement Push", Category = "Fun", Line = "In the Maison Basement: a shove that sends a nearby guest stumbling. One press, kept until you use it; nothing is taken if nobody's in reach.", Offer = false, Order = 97, Action = "prompt" },
})
-- (Build 122) Moments for a whole room (server/Purchases/Moments): spent at once when they can
-- happen, kept when they can't. Neither changes what anything pays.
ProductConfig.Moments = { "luxeFreezeGuards", "executiveOpenNow" } :: { string }
add({
	Key = "luxeFreezeGuards",
	Name = "Freeze the Guards",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "moment",
	Pricing = { ReferencePrice = 129, Tier = "Medium", Rationale = "Two minutes with every guard in Steal a Luxe frozen, for everyone in it. Cameras and lasers still watch; nothing pays more." },
	Reward = { Type = "Moment", Kind = "freeze" },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 5 },
	UX = { DisplayName = "Freeze the Guards", Category = "Fun", Line = "Every guard in Steal a Luxe frozen for two minutes, for everyone inside.", Offer = false, Order = 98, Action = "prompt" },
})
add({
	Key = "executiveOpenNow",
	Name = "Open the Executive Suite",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "moment",
	Pricing = { ReferencePrice = 299, Tier = "Premium", Rationale = "A heist now instead of at the top of the hour, for everyone who joins in the next two minutes. The heist pays as any other." },
	Reward = { Type = "Moment", Kind = "heist" },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 3 },
	UX = { DisplayName = "Open the Executive Suite", Category = "Fun", Line = "A heist now: joining opens at once and the lift goes down in two minutes.", Offer = false, Order = 99, Action = "prompt" },
})
ProductConfig.IslandRides = { "islandJetSki", "islandHelicopter" } :: { string }
add({
	Key = "islandJetSki",
	Name = "Island Jet Ski",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "islandRide",
	Pricing = { ReferencePrice = 99, Tier = "Entry", Rationale = "A jet ski of your own on Luxury Island, for good. Also had for Gilt; nothing faster at anything else." },
	Reward = { Type = "IslandRide", Ride = "jetski" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Island Jet Ski", Category = "Luxury Island", Line = "Your own jet ski on the island's waters, for good. Also yours for Gilt at the Jet Ski Hire.", Offer = false, Order = 96, Action = "prompt" },
})
add({
	Key = "islandHelicopter",
	Name = "Island Helicopter",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "islandRide",
	Pricing = { ReferencePrice = 399, Tier = "Premium", Rationale = "Your own helicopter over Luxury Island, for good. Also had for a great deal of Gilt; a ride only." },
	Reward = { Type = "IslandRide", Ride = "heli" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Island Helicopter", Category = "Luxury Island", Line = "Your own helicopter from the Grand Villa's pad, for good. Also yours for Gilt.", Offer = false, Order = 97, Action = "prompt" },
})
-- The brainrot squad (shared/Brainrots): three more places for good, or eight hours of what the
-- squad earns, at once. Both at a fixed price, with the amount shown before buying.
ProductConfig.Brainrot = { "brainrotPenthouse", "brainrotFeast" } :: { string }
add({
	Key = "brainrotPenthouse",
	Name = "Brainrot Penthouse",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "brainrot",
	Pricing = { ReferencePrice = 199, Tier = "Medium", Rationale = "Twice the squad, for good: every brainrot placed earns every hour from then on." },
	Reward = { Type = "BrainrotSlots", Amount = 3 },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Brainrot Penthouse", Category = "Brainrots", Line = "Three more places in your squad, for good: six brainrots earning Gilt every hour.", Offer = false, Order = 92, Action = "prompt" },
})
add({
	Key = "brainrotFeast",
	Name = "Brainrot Feast",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "brainrot",
	Pricing = { ReferencePrice = 39, Tier = "Entry", Rationale = "Eight hours of the squad's earnings at once; the amount is shown before buying." },
	Reward = { Type = "BrainrotFeast", Hours = 8 },
	Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 20 },
	UX = { DisplayName = "Brainrot Feast", Category = "Brainrots", Line = "Eight hours of everything your squad earns, paid at once.", Offer = false, Order = 93, Action = "prompt" },
})
-- (Build 129) The house's gifts for time played (shared/PlayGifts): every gift left today opened
-- at once. Each is still opened by hand, and nothing is lost by playing for them instead.
add({
	Key = "playGiftsAll",
	Name = "Open Every Gift Now",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "playGifts",
	Pricing = { ReferencePrice = 99, Tier = "Entry", Rationale = "Today's play gifts at once: priced as a small treat, worth far more on a day with two hours of gifts left." },
	Reward = { Type = "PlayGifts" },
	Rules = { Stackable = false, CooldownSeconds = 0 },
	UX = { DisplayName = "Open Every Gift Now", Category = "Play gifts", Line = "Every play gift left today opens now, the Velvet Box at two hours included. Tomorrow they start again.", Offer = false, Order = 94, Action = "prompt" },
})
-- (Build 131) The Gilded Wheel (shared/Wheel): five spins, kept until spun. A paid random reward,
-- so sold only where Roblox allows paid random items (server/Wheel); the odds are on the wheel.
add({
	Key = "wheelSpins5",
	-- (Build 132) Roblox's text filter hid "Five Wheel Spins" in Creator Hub (it showed as #s), so
	-- the product is made as "Gilded Wheel Pack"; the first name and two plain ones still match.
	-- If a name is hidden again, paste the product's id into Config.Products.wheelSpins5.
	Name = "Gilded Wheel Pack",
	Aliases = { "Five Wheel Spins", "Wheel Pack", "Five Wheel Turns" },
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "wheelSpins",
	Pricing = { ReferencePrice = 99, Tier = "Entry", Rationale = "Five spins of the Gilded Wheel, its odds shown on it; every guest also has a free spin a day." },
	Reward = { Type = "WheelSpins", Spins = 5 },
	Rules = { Stackable = true, CooldownSeconds = 0 },
	UX = { DisplayName = "Five Wheel Spins", Category = "Wheel", Line = "Five spins of the Gilded Wheel, kept until you spin them. Each prize's chance is on the wheel.", Offer = false, Order = 95, Action = "prompt" },
})
-- (Build 131) The Butler: the squad's tip jar emptied into the guest's Gilt as it fills, while they
-- play. A convenience: it earns nothing the jar wouldn't, it only never stops at full.
add({
	Key = "butler",
	Name = "The Butler",
	ProductType = "DeveloperProduct",
	Id = 0,
	Handler = "butler",
	Pricing = { ReferencePrice = 199, Tier = "Medium", Rationale = "A convenience for good: the tip jar never fills up and stops while you play." },
	Reward = { Type = "Butler" },
	Rules = { OneTime = true, Stackable = false, CooldownSeconds = 0, DuplicateCredit = "tier199" },
	UX = { DisplayName = "The Butler", Category = "Brainrots", Line = "Your squad's tip jar empties into your Gilt every minute while you play, so it never sits full.", Offer = true, Order = 60, Action = "prompt" },
})
for _, s in Salutes.List do
	add({
		Key = "salute_" .. s.id,
		Name = "Salute: " .. s.product,
		Aliases = if s.aliases then (function()
			local out = {}
			for _, a in s.aliases :: { string } do
				table.insert(out, "Salute: " .. a)
			end
			return out
		end)() else nil,
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "salute",
		Pricing = { ReferencePrice = s.robux, Tier = if s.robux <= 99 then "Entry" elseif s.robux <= 199 then "Medium" else "Prestige", Rationale = "A spectacle for the whole house; no Gilt, no score." },
		Reward = { Type = "Salute", Salute = s.id },
		Rules = { Stackable = true, CooldownSeconds = 0, MaxHeld = 5 },
		UX = { DisplayName = s.name, Category = "Spectacle", Line = s.line, Offer = false, Order = 90, Action = "prompt" },
	})
end
for _, tier in Wardrobe.Tiers do
	add({
		Key = "tier" .. tostring(tier),
		Name = "Boutique " .. tostring(tier),
		ProductType = "DeveloperProduct",
		Id = 0,
		Handler = "boutiqueTier",
		Pricing = { ReferencePrice = tier, Tier = if tier <= 99 then "Entry" elseif tier <= 249 then "Medium" else "Premium", Rationale = "One product per price tier sells every Boutique piece at that price." },
		Reward = { Type = "BoutiqueTier", Tier = tier },
		Rules = { Stackable = true, CooldownSeconds = 0 },
		UX = { DisplayName = "Boutique " .. tostring(tier), Category = "Style", Line = "A Boutique piece at this price.", Offer = false, Order = 100 + tier, Action = "none" },
	})
end

ProductConfig.List = list
ProductConfig.byKey = {} :: { [string]: Entry }
for _, e in list do
	ProductConfig.byKey[e.Key] = e
end

-- A key's entry, or nil.
function ProductConfig.get(key: string): Entry?
	return ProductConfig.byKey[key]
end

-- What a phone keyboard types in place of the plain marks: curly quotes, long dashes, a hard space.
local TYPED = {
	["\u{2018}"] = "'",
	["\u{2019}"] = "'",
	["\u{02BC}"] = "'",
	["\u{2032}"] = "'",
	["`"] = "'",
	["\u{201C}"] = '"',
	["\u{201D}"] = '"',
	["\u{2013}"] = "-",
	["\u{2014}"] = "-",
	["\u{00A0}"] = " ",
}

-- Names compare ignoring case, repeated spaces and the marks a phone types ("Emperor's  decree" =
-- "Emperor's Decree", and "Santa’s Season Pass " = "Santa's Season Pass").
function ProductConfig.normalName(name: string): string
	local plain = string.gsub(name, utf8.charpattern, TYPED)
	return string.lower((string.gsub(plain, "%s+", " ")):match("^%s*(.-)%s*$") or plain)
end

---------------------------------------------------------------------------------------------------
-- Validation (run by the server at start)
---------------------------------------------------------------------------------------------------
local function positive(n: any): boolean
	return type(n) == "number" and n == n and n > 0 and n < math.huge
end

local function nonNegative(n: any): boolean
	return type(n) == "number" and n == n and n >= 0 and n < math.huge
end

-- Checks each entry's shape and numbers. Returns the problems found, by key ("" for the whole
-- catalog). `handlers` (the server's grant handlers) is checked when given.
function ProductConfig.validate(handlers: { [string]: boolean }?): { [string]: string }
	local problems: { [string]: string } = {}
	local names: { [string]: string } = {}
	local keys: { [string]: boolean } = {}
	for _, e in list do
		local function bad(why: string)
			if not problems[e.Key] then
				problems[e.Key] = why
			end
		end
		if type(e.Key) ~= "string" or e.Key == "" then
			problems[""] = "an entry has no Key"
			continue
		end
		if keys[e.Key] then
			bad("the Key is used twice")
		end
		keys[e.Key] = true
		if type(e.Name) ~= "string" or #e.Name < 2 or #e.Name > 50 then
			bad("Name must be 2 to 50 characters (Roblox's limit for product names)")
		end
		local n = ProductConfig.normalName(e.Name or "")
		-- Two entries may share a Name only across types (the Gold Key pass and product).
		local other = names[e.ProductType .. ":" .. n]
		if other then
			bad("the Name is the same as " .. other .. "'s")
		end
		names[e.ProductType .. ":" .. n] = e.Key
		if e.ProductType ~= "DeveloperProduct" and e.ProductType ~= "GamePass" then
			bad("ProductType must be DeveloperProduct or GamePass")
		end
		if not nonNegative(e.Id) or e.Id ~= math.floor(e.Id) then
			bad("Id must be 0 or a whole number")
		end
		if not positive(e.Pricing and e.Pricing.ReferencePrice) or e.Pricing.ReferencePrice ~= math.floor(e.Pricing.ReferencePrice) then
			bad("ReferencePrice must be a whole number of Robux above 0")
		end
		if handlers and not handlers[e.Handler] then
			bad("no server handler called '" .. tostring(e.Handler) .. "'")
		end
		if e.Fallback ~= nil then
			local f = ProductConfig.byKey[e.Fallback]
			if not f or f.ProductType ~= "DeveloperProduct" or f.Handler ~= e.Handler then
				bad("Fallback must be a developer product with the same handler")
			end
		end
		local dup = (e.Rules :: { [string]: any }).DuplicateCredit
		if dup ~= nil and (type(dup) ~= "string" or ProductConfig.byKey[dup] == nil or ProductConfig.byKey[dup].Handler ~= "boutiqueTier") then
			bad("DuplicateCredit must name a Boutique tier")
		end
		local r: { [string]: any } = e.Reward or {}
		local rules: { [string]: any } = e.Rules or {}
		if r.Type == "Revive" then
			if not positive(r.Seconds) or not positive(rules.WindowSeconds) or not positive(rules.MaxUsesPerRound) or not positive(rules.MaxUsesPerRun) then
				bad("a revive needs Seconds, WindowSeconds, MaxUsesPerRound and MaxUsesPerRun above 0")
			end
		elseif r.Type == "Decree" then
			if not positive(rules.MaxLength) or rules.MaxLength > 200 or not positive(r.DisplaySeconds) or not nonNegative(rules.GlobalGapSeconds) or not nonNegative(rules.PlayerCooldownSeconds) or not positive(rules.QueueMax) then
				bad("a decree needs MaxLength (1-200), DisplaySeconds, QueueMax and cooldowns")
			end
		elseif r.Type == "Luck" then
			if not positive(r.Multiplier) or r.Multiplier <= 1 or r.Multiplier > 5 or not positive(r.DurationSeconds) or not positive(rules.MaxSeconds) or rules.MaxSeconds < r.DurationSeconds then
				bad("luck needs a Multiplier above 1 (at most 5), DurationSeconds, and MaxSeconds no shorter than one purchase")
			end
			for _, system in (r.Systems or {}) :: { any } do
				if system ~= "gilt" and system ~= "ledger" then
					bad("luck may only boost 'gilt' and 'ledger' (never scores)")
				end
			end
		elseif r.Type == "Rain" then
			if not nonNegative(r.ShareGilt) or not nonNegative(r.PurchaserBonusGilt) or not positive(r.DurationSeconds) or not positive(r.MaxRecipients) then
				bad("a rain needs ShareGilt, PurchaserBonusGilt, DurationSeconds and MaxRecipients")
			end
		elseif r.Type == "Piano" then
			if not positive(r.Seconds) or r.Seconds ~= math.floor(r.Seconds) then
				bad("a piano session needs whole Seconds above 0")
			end
		elseif r.Type == "Spectacle" then
			if r.Show ~= e.Key then
				bad("a spectacle's Show must be its own key")
			end
		elseif r.Type == "Gems" then
			if not positive(r.Amount) or r.Amount ~= math.floor(r.Amount) then
				bad("a Gem pack needs a whole Amount above 0")
			end
		elseif r.Type == "Treat" then
			if type(r.Item) ~= "string" or BarMenu.byId[r.Item] == nil or BarMenu.byId[r.Item].product ~= e.Key then
				bad("a treat needs the menu Item it serves")
			end
		elseif r.Type == "Velocity" then
			if not positive(r.SpeedMultiplier) or r.SpeedMultiplier < 1 or r.SpeedMultiplier > 2 then
				bad("SpeedMultiplier must be between 1 and 2")
			end
		elseif r.Type == "Gilt" then
			if not positive(r.Amount) then
				bad("a Gilt bundle needs an Amount above 0")
			end
		elseif r.Type == "BoutiqueTier" then
			if not positive(r.Tier) then
				bad("a Boutique tier needs its Tier")
			end
		end
		if e.UX == nil or type(e.UX.DisplayName) ~= "string" or type(e.UX.Line) ~= "string" then
			bad("UX needs a DisplayName and a Line")
		end
	end
	return problems
end

-- What a product is, plainly, for every shelf and every confirmation: whether it's yours for
-- good or for a time (and how long), or used once, and what's in it. (`permanent` true for what
-- stays.) Never a countdown that isn't real, never a "was" price.
function ProductConfig.term(key: string): (string, boolean)
	local e = ProductConfig.byKey[key]
	if not e then
		return "", false
	end
	local reward = (e :: any).Reward or {}
	local rules = (e :: any).Rules or {}
	local t = reward.Type
	local function mins(seconds: number): string
		local m = math.floor(seconds / 60 + 0.5)
		if m >= 60 and m % 60 == 0 then
			return string.format("%d hour%s", m // 60, if m == 60 then "" else "s")
		end
		return string.format("%d minute%s", m, if m == 1 then "" else "s")
	end
	if rules.OneTime == true or t == "GoldKey" or t == "DoubleGilt" or t == "Velocity" then
		return "Permanent: yours for good", true
	elseif t == "Luck" then
		return string.format("Timed: %s of play (its clock only runs while you're here; buying more adds time)", mins(tonumber(reward.DurationSeconds) or 1800)), false
	elseif t == "GoldenHour" then
		return string.format("Timed: %s, for everyone in the house", mins((tonumber(reward.Minutes) or 15) * 60)), false
	elseif t == "Rain" then
		return string.format("One use: %d seconds of Gilt for everyone here (%d each), %d more for you", tonumber(reward.DurationSeconds) or 20, tonumber(reward.ShareGilt) or 0, tonumber(reward.PurchaserBonusGilt) or 0), false
	elseif t == "Decree" then
		return string.format("One use: your words on every screen for %d seconds", tonumber(reward.DisplaySeconds) or 8), false
	elseif t == "Revive" then
		return string.format("One use: %d more seconds on the clock", tonumber(reward.Seconds) or 15), false
	elseif t == "Piano" then
		return string.format("Time at the Foyer's piano: %s (it only runs while you play)", mins(tonumber(reward.Seconds) or 180)), false
	elseif t == "Gilt" then
		return string.format("At once: %s Gilt", ProductConfig.commas(tonumber(reward.Amount) or 0)), false
	elseif t == "Gems" then
		return string.format("At once: %s Gems", ProductConfig.commas(tonumber(reward.Amount) or 0)), false
	elseif t == "Treat" then
		return "One use: a treat from the Terrace bar", false
	elseif t == "Spectacle" then
		return "One use: a spectacle for your Suite, played when you choose", false
	elseif t == "PlayGifts" then
		return "At once: every play gift left today opens (only today's)", false
	elseif t == "WheelSpins" then
		return string.format("Kept until spun: %d spins of the Gilded Wheel", tonumber(reward.Spins) or 5), false
	end
	return "", false
end

function ProductConfig.commas(n: number): string
	local text = tostring(math.floor(n))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end

return ProductConfig
