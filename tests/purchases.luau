--!nocheck
-- The purchase system (server/Purchases) against the real code under Lune, on a fake clock, with
-- Roblox's marketplace, DataStores, profiles, the text filter, chat permissions and country
-- lookups faked (tests/harness.luau). What MONETIZATION.md §14 promises, checked:
--
--   A. the catalog: validated at start, products found by name, ambiguous ids refused
--   B. receipts: malformed and unknown receipts left unresolved, replays, an absent buyer, two
--      servers and a lapsed lease, a save that doesn't land, a handler that fails (rolled back),
--      the ledger's outbox, two deliveries at once, a gift saved in both profiles
--   C. the risk check: Normal, Review, Restricted (prompts only, never receipts)
--   D. the remotes: floods, malformed requests, prices and amounts a screen can't set
--   E. VIP Velocity Elite: the pass, the product, a duplicate, Settings, a refund, the speed
--   F. Chronos Defiance at a real timed table: the window, the prompt, the receipt, the limits,
--      the boards, a receipt that arrives late
--   G. Emperor's Decree: cleaning, the filter, chat permissions, the queue, cooldowns, the log
--   H. God-Mode Luck: the multiplier, stacking, time only in the house, expiry, the cap
--   I. Megalodon Rainmaker: shares, joiners, rejoins, the line, a buyer who leaves
--   J. the analytics schema
--   K. the Foyer's grand piano: buying time, sitting down, notes for the room, the clock only at
--      the keys, getting up, running out, the cap, leaving
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/purchases.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local MarketplaceService, profiles, prompts, broadcasts = H.MarketplaceService, H.profiles, H.prompts, H.broadcasts
local module, guest, receipt, lastOp = H.module, H.guest, H.receipt, H.lastOp
local Config, Remotes, Gilt, LedgerService, Enum = H.Config, H.Remotes, H.Gilt, H.LedgerService, H.Enum
local fakeOs = H.fakeOs

local ProductConfig = module("ReplicatedStorage", "Shared", "ProductConfig")
-- (Build 105) What the smallest Gilt purse and Gem pouch give (their amounts were raised).
local PURSE1 = ProductConfig.byKey.giltPurse1.Reward.Amount
local POUCH = ProductConfig.byKey.gems1.Reward.Amount
local Speed = module("ReplicatedStorage", "Shared", "Speed")
local function purchases(name)
	return module("ServerScriptService", "Server", "Purchases", name)
end
local Catalog, Ledger, Telemetry, Grants = purchases("Catalog"), purchases("Ledger"), purchases("Telemetry"), purchases("Grants")
local Perks, Luck, Rain, Decree = purchases("Perks"), purchases("Luck"), purchases("Rain"), purchases("Decree")
local Velocity, Risk, Store, Receipts = purchases("Velocity"), purchases("Risk"), purchases("Store"), purchases("Receipts")
local E = Telemetry.Events
local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local LATER = Enum.ProductPurchaseDecision.NotProcessedYet
local perkAsk = Remotes.funcs.PerkAsk.OnServerInvoke

local function perk(player, request)
	advance(0.4) -- a guest's taps, not a script's
	local r
	run(function()
		r = perkAsk(player, request)
	end)
	return r
end

local function deliver(info)
	local r
	run(function()
		r = MarketplaceService.ProcessReceipt(info)
	end)
	return r
end

local function lastBroadcast(op)
	for i = #broadcasts, 1, -1 do
		local b = broadcasts[i]
		if b.remote == "Purchase" and b.message.op == op then
			return b.message, i
		end
	end
	return nil, 0
end

local function countBroadcasts(op)
	local n = 0
	for _, b in broadcasts do
		if b.remote == "Purchase" and b.message.op == op then
			n += 1
		end
	end
	return n
end

local function ledgerStore()
	return H.dataStores[ProductConfig.Settings.LedgerStore]
end

-- The experience's developer products, as Roblox lists them (created by name in Creator Hub).
MarketplaceService.devProducts = {
	{ Name = "Chronos Defiance", ProductId = 5001, PriceInRobux = 49 },
	{ Name = "Emperor's Decree", ProductId = 5002, PriceInRobux = 149 },
	{ Name = "Luck Booster", ProductId = 5003, PriceInRobux = 199 },
	{ Name = "Megalodon Rainmaker", ProductId = 5004, PriceInRobux = 699 },
	{ Name = "VIP Velocity Elite", ProductId = 5005, PriceInRobux = 499 },
	{ Name = "Gilt Purse", ProductId = 5006, PriceInRobux = 49 },
	{ Name = "Double Gilt", ProductId = 5007, PriceInRobux = 399 },
}
run(Catalog.discover)

-- (Build 142) The lean store holds some products back by default (ProductConfig.Held). The
-- sections below test each product's own mechanism, which still works for an owner who turns
-- one back on, so they run with every hold off; section Z checks the holds themselves.
local HELD_DEFAULTS = {}
for key in ProductConfig.Held do
	HELD_DEFAULTS[key] = Config.get("Store.hold." .. key)
	Config.set("Store.hold." .. key, false)
end

---------------------------------------------------------------------------------------------------
-- A. The catalog
---------------------------------------------------------------------------------------------------
do
	local problems = ProductConfig.validate(Grants.names())
	local first = next(problems)
	check("the shipped catalog validates, with a handler for every product", first == nil, first and (first .. ": " .. problems[first]))
	check("the purchase system started with ProcessReceipt", H.Purchases.binding == "ProcessReceipt", H.Purchases.binding)
	local none = ProductConfig.validate({})
	check("a product without a server handler is refused", none.godModeLuck ~= nil and string.find(none.godModeLuck, "handler", 1, true) ~= nil)
	local bad = table.clone(ProductConfig.byKey.godModeLuck)
	bad.Key = "badLuck"
	bad.Name = "Bad Luck"
	bad.Reward = { Type = "Luck", Multiplier = 2, DurationSeconds = 60, Systems = { "gilt", "score" } }
	table.insert(ProductConfig.List, bad)
	ProductConfig.byKey.badLuck = bad
	problems = ProductConfig.validate(Grants.names())
	check("luck can never boost a score", problems.badLuck ~= nil and string.find(problems.badLuck, "never scores", 1, true) ~= nil, problems.badLuck)
	bad.Reward = { Type = "Luck", Multiplier = 9, DurationSeconds = 60, Systems = { "gilt" } }
	problems = ProductConfig.validate(Grants.names())
	check("an absurd multiplier is refused", problems.badLuck ~= nil, problems.badLuck)
	table.remove(ProductConfig.List)
	ProductConfig.byKey.badLuck = nil
	-- The ids AJKR created in Creator Hub, pasted into Config.Products.
	local shipped = H.shippedIds
	local want = {
		megalodonRainmaker = 3716216867, emperorsDecree = 3716216786, chronosDefiance = 3716216641,
		godModeLuck = 3716216448, goldKeyProduct = 3716216232, goldenHour = 3716216027,
		giltPurse3 = 3716215695, giltPurse2 = 3716215587, giltPurse1 = 3716215371, doubleGilt = 3716211503,
	}
	local allThere, seen, distinct = true, {}, true
	for key, id in want do
		allThere = allThere and shipped[key] == id
	end
	for _, id in shipped do
		if id ~= 0 then
			distinct = distinct and not seen[id]
			seen[id] = true
		end
	end
	check("the game ships with AJKR's ten developer product ids, each on its own product", allThere and distinct)
	check("each of the five is found by its name", Catalog.idOf("chronosDefiance") == 5001 and Catalog.idOf("emperorsDecree") == 5002 and Catalog.idOf("godModeLuck") == 5003 and Catalog.idOf("megalodonRainmaker") == 5004 and Catalog.idOf("velocityEliteProduct") == 5005)
	check("a game pass isn't on sale until its id is pasted", Catalog.idOf("velocityElite") == 0 and not Catalog.enabled("velocityElite"))
	check("without the pass, VIP Velocity Elite is sold as its developer product", Store.sellable("velocityElite") == "velocityEliteProduct")
	check("prices are Roblox's", Catalog.price("godModeLuck") == 199 and Catalog.price("megalodonRainmaker") == 699)
	Config.data.Products.godModeLuck = 5002 -- a setup mistake: two products, one id
	check("two products sharing an id: neither is guessed", Catalog.keyForProduct(5002) == nil)
	Config.data.Products.godModeLuck = 0
	check("and fixing it restores both", Catalog.keyForProduct(5002) == "emperorsDecree" and Catalog.keyForProduct(5003) == "godModeLuck")
end

---------------------------------------------------------------------------------------------------
-- B. Receipts
---------------------------------------------------------------------------------------------------
local amy = guest("Amy", 101)
local amyData = profiles[amy].Data
do
	local results = {
		deliver({ PlayerId = "101", ProductId = 5006, PurchaseId = "B-1", CurrencySpent = 49 }),
		deliver({ PlayerId = 101, ProductId = -4, PurchaseId = "B-2", CurrencySpent = 49 }),
		deliver({ PlayerId = 101, ProductId = 5006, PurchaseId = string.rep("x", 101), CurrencySpent = 49 }),
		deliver({ PlayerId = 101, ProductId = 5006, PurchaseId = "B-4", CurrencySpent = 49, CurrencyType = "Tix" }),
		deliver({ PlayerId = 101, ProductId = 5006, PurchaseId = "B-5", CurrencySpent = -1 }),
	}
	local allLater = true
	for _, r in results do
		allLater = allLater and r == LATER
	end
	check("malformed receipts are never granted", allLater and amyData.gilt == 0)
	check("and are logged as validation failures", Telemetry.count(E.Invalid) >= 5, Telemetry.count(E.Invalid))

	local r = receipt(amy, 7777, "U-1", 199)
	check("a receipt for a product the catalog doesn't know stays unresolved", r == LATER and amyData.gilt == 0)
	check("it's noted in the ledger, never granted a default", Ledger.get("U-1") ~= nil and Ledger.get("U-1").reason == "unknown_product" and Ledger.get("U-1").state == "Pending")
	table.insert(MarketplaceService.devProducts, { Name = "Gilt Chest", ProductId = 7777, PriceInRobux = 199 })
	run(Catalog.discover)
	r = receipt(amy, 7777, "U-1", 199)
	check("once the product exists, Roblox's retry grants it", r == GRANTED and amyData.gilt == ProductConfig.byKey.giltPurse2.Reward.Amount, amyData.gilt)
	check("the ledger says Granted", Ledger.get("U-1").state == "Granted" and type(Ledger.get("U-1").grantedAt) == "number")
	r = receipt(amy, 7777, "U-1", 199)
	check("a replayed receipt is acknowledged and grants nothing", r == GRANTED and amyData.gilt == ProductConfig.byKey.giltPurse2.Reward.Amount)
	check("and the replay is logged", Telemetry.count(E.Duplicate, "giltPurse2", "replayed") == 1)
	-- A product renamed in the game is still found under the name it was made with (the Gold Leaf
	-- salute is the Gold Confetti salute now).
	table.insert(MarketplaceService.devProducts, { Name = "Salute: Gold Leaf", ProductId = 7801, PriceInRobux = 75 })
	run(Catalog.discover)
	check("an old product name still sells the renamed salute", Catalog.idOf("salute_goldLeaf") == 7801 and Catalog.keyForProduct(7801) == "salute_goldLeaf", Catalog.idOf("salute_goldLeaf"))
	-- Names as AJKR typed them on a phone in Creator Hub: a curly apostrophe, a space at the end,
	-- and VIP Velocity Elite made as "VIP Velocity Elite Pass".
	do
		local saved = MarketplaceService.devProducts
		MarketplaceService.devProducts = {
			{ Name = "Santa\u{2019}s Season Pass", ProductId = 7802, PriceInRobux = 339 },
			{ Name = "Salute: Santa\u{2019}s Flyover ", ProductId = 7803, PriceInRobux = 149 },
			{ Name = "VIP Velocity Elite Pass", ProductId = 7804, PriceInRobux = 5999 },
			{ Name = "Salute: Encore ", ProductId = 7805, PriceInRobux = 99 },
		}
		run(Catalog.discover)
		check(
			"a curly apostrophe and a space at the end are still the product",
			Catalog.idOf("sleighSeason") == 7802 and Catalog.keyForProduct(7802) == "sleighSeason" and Catalog.idOf("salute_sleigh") == 7803 and Catalog.keyForProduct(7803) == "salute_sleigh" and Catalog.idOf("salute_encore") == 7805,
			Catalog.idOf("sleighSeason") .. " " .. Catalog.idOf("salute_sleigh") .. " " .. Catalog.idOf("salute_encore")
		)
		check("\"VIP Velocity Elite Pass\" sells VIP Velocity Elite", Catalog.idOf("velocityEliteProduct") == 7804 and Catalog.keyForProduct(7804) == "velocityEliteProduct", Catalog.idOf("velocityEliteProduct"))
		check(
			"plain names are unchanged by it",
			ProductConfig.normalName("Emperor's  Decree ") == "emperor's decree" and ProductConfig.normalName("Santa\u{2019}s\u{00A0}Season Pass") == "santa's season pass" and ProductConfig.normalName("Ballroom \u{2013} Shield") == "ballroom - shield"
		)
		MarketplaceService.devProducts = saved
		run(Catalog.discover)
		check("and the house's own list is back", Catalog.idOf("velocityEliteProduct") == 5005 and Catalog.idOf("sleighSeason") == 0)
	end

	r = deliver({ PlayerId = 555, ProductId = 5006, PurchaseId = "A-1", CurrencySpent = 49 })
	check("a buyer who isn't in this server: unresolved (Roblox delivers it when they join)", r == LATER)
	local zed = guest("Zed", 555)
	r = receipt(zed, 5006, "A-1", 49)
	check("and granted once they're here", r == GRANTED and profiles[zed].Data.gilt == PURSE1)

	local ghost = H.newGuest("Ghost", 556)
	ghost.Character = nil
	table.insert(H.guests, ghost)
	r = receipt(ghost, 5006, "P-0", 49)
	check("a buyer whose profile hasn't opened: unresolved", r == LATER)

	-- Two servers: another holds a live claim on the receipt.
	local before = amyData.gilt
	ledgerStore()["p_L-1"] = { v = 1, id = "L-1", state = "Granting", playerId = 101, productId = 5006, key = "giltPurse1", spent = 49, firstSeen = fakeOs.time(), updated = fakeOs.time(), server = "other-server", leaseUntil = fakeOs.time() + 120, attempts = 1 }
	r = receipt(amy, 5006, "L-1", 49)
	check("a receipt another server is granting isn't granted here too", r == LATER and amyData.gilt == before)
	check("and it says why", Telemetry.count(E.Deferred, "giltPurse1", "claimed_elsewhere") == 1)
	-- That server crashed mid-grant: its lease lapses within the wait.
	ledgerStore()["p_L-1"].leaseUntil = fakeOs.time() + 5
	local late
	run(function()
		late = MarketplaceService.ProcessReceipt({ PlayerId = 101, ProductId = 5006, PurchaseId = "L-1", CurrencySpent = 49 })
	end)
	advance(10)
	check("a lapsed claim is taken over and granted once", late == GRANTED and amyData.gilt == before + PURSE1 and ledgerStore()["p_L-1"].state == "Granted" and ledgerStore()["p_L-1"].attempts == 2)
	-- Granted by another server (the ledger says so) but missing from this profile.
	ledgerStore()["p_G-1"] = { v = 1, id = "G-1", state = "Granted", playerId = 101, productId = 5006, key = "giltPurse1", spent = 49, firstSeen = 1, updated = 1, server = "other-server", leaseUntil = 0, attempts = 1, grantedAt = 1 }
	before = amyData.gilt
	r = receipt(amy, 5006, "G-1", 49)
	check("a receipt the ledger already granted is acknowledged, never granted again", r == GRANTED and amyData.gilt == before)
	check("and the mismatch is logged", Telemetry.count(E.Duplicate, "giltPurse1", "ledger_granted") == 1)

	-- A save that doesn't land.
	H.savesWork = false
	before = amyData.gilt
	local stuck
	run(function()
		stuck = MarketplaceService.ProcessReceipt({ PlayerId = 101, ProductId = 5006, PurchaseId = "S-1", CurrencySpent = 49 })
	end)
	advance(ProductConfig.Settings.SaveTimeoutSeconds + 2)
	check("a grant whose save doesn't land isn't acknowledged", stuck == LATER, tostring(stuck))
	check("the reward waits in memory, once", amyData.gilt == before + PURSE1)
	H.savesWork = true
	r = receipt(amy, 5006, "S-1", 49)
	check("Roblox's retry is acknowledged when the save lands, without granting again", r == GRANTED and amyData.gilt == before + PURSE1)
	check("the saved profile holds the reward and its PurchaseId together", table.find(profiles[amy].LastSavedData.receipts, "S-1") ~= nil and profiles[amy].LastSavedData.gilt == amyData.gilt)

	-- A handler that fails halfway: everything it touched is put back.
	local broken = {
		Key = "testBroken",
		Name = "Test Broken",
		ProductType = "DeveloperProduct",
		Id = 9901,
		Handler = "testBroken",
		Pricing = { ReferencePrice = 49, Tier = "Entry", Rationale = "test" },
		Reward = { Type = "Test" },
		Rules = {},
		UX = { DisplayName = "Test", Category = "Test", Line = "Test", Offer = false, Order = 999, Action = "none" },
	}
	table.insert(ProductConfig.List, broken)
	ProductConfig.byKey.testBroken = broken
	local fail = true
	Grants.register("testBroken", function(ctx)
		ctx.data.gilt += 777
		ctx.data.owned.testThing = true
		ctx.data.perks.credits.testCredit = 3
		if fail then
			error("the handler broke")
		end
	end)
	before = amyData.gilt
	r = receipt(amy, 9901, "T-1", 49)
	check("a handler that fails is rolled back completely", r == LATER and amyData.gilt == before and amyData.owned.testThing == nil and amyData.perks.credits.testCredit == nil)
	check("nothing is marked granted", table.find(amyData.receipts, "T-1") == nil)
	check("the ledger records the failure", Ledger.get("T-1").state == "Failed" and string.find(Ledger.get("T-1").reason or "", "the handler broke", 1, true) ~= nil)
	fail = false
	r = receipt(amy, 9901, "T-1", 49)
	check("Roblox's retry grants it once the handler works", r == GRANTED and amyData.gilt == before + 777 and Ledger.get("T-1").state == "Granted")
	table.remove(ProductConfig.List)
	ProductConfig.byKey.testBroken = nil
	amyData.owned.testThing = nil
	amyData.perks.credits.testCredit = nil

	-- The ledger can't be marked Granted: the reward is saved, so Roblox is told; the record
	-- waits in the buyer's outbox until it can be written.
	H.storeFault = function(name, _key, old)
		return name == ProductConfig.Settings.LedgerStore and type(old) == "table" and old.state == "Granting"
	end
	before = amyData.gilt
	r = receipt(amy, 5006, "O-1", 49)
	check("a saved reward is acknowledged even if the ledger can't be marked yet", r == GRANTED and amyData.gilt == before + PURSE1)
	check("the ledger entry waits in the buyer's outbox", #amyData.ledgerOutbox == 1 and ledgerStore()["p_O-1"].state == "Granting")
	H.storeFault = nil
	run(function()
		Receipts.flushOutbox(amy)
	end)
	check("and is marked Granted later", Ledger.get("O-1").state == "Granted" and #amyData.ledgerOutbox == 0)

	-- The ledger is down entirely: nothing is granted until it's back.
	H.storeFault = function(name)
		return name == ProductConfig.Settings.LedgerStore
	end
	before = amyData.gilt
	r = receipt(amy, 5006, "D-1", 49)
	check("with the ledger unavailable, the receipt waits", r == LATER and amyData.gilt == before)
	H.storeFault = nil
	r = receipt(amy, 5006, "D-1", 49)
	check("and is granted when it's back", r == GRANTED and amyData.gilt == before + PURSE1)

	-- A product switched off at start (a broken entry): its receipts wait, never granted from it.
	local off = table.clone(ProductConfig.byKey.giltPurse1)
	off.Key = "brokenPurse"
	off.Name = "Broken Purse"
	off.Id = 9902
	off.Reward = { Type = "Gilt", Amount = -5 }
	table.insert(ProductConfig.List, off)
	ProductConfig.byKey.brokenPurse = off
	Catalog.validate(Grants.names())
	before = amyData.gilt
	r = receipt(amy, 9902, "X-1", 49)
	check("a receipt for a switched-off product waits", r == LATER and amyData.gilt == before and Ledger.get("X-1").reason == "product_disabled")
	table.remove(ProductConfig.List)
	ProductConfig.byKey.brokenPurse = nil
	Catalog.validate(Grants.names())

	-- A PurchaseId too long for a DataStore key (50 characters) is hashed, never refused.
	local long = string.rep("9", 80)
	before = amyData.gilt
	r = receipt(amy, 5006, long, 49)
	local key = Ledger.keyOf(long)
	check("a very long PurchaseId gets a short ledger key and is granted", r == GRANTED and #key <= 50 and amyData.gilt == before + PURSE1 and ledgerStore()[key].id == long, key)
	check("ledger keys don't collide for different ids", Ledger.keyOf(long) ~= Ledger.keyOf(string.rep("9", 79) .. "8"))

	-- Two deliveries of one receipt at once.
	before = amyData.gilt
	local r1, r2
	run(function()
		r1 = MarketplaceService.ProcessReceipt({ PlayerId = 101, ProductId = 5006, PurchaseId = "C-1", CurrencySpent = 49 })
	end)
	run(function()
		r2 = MarketplaceService.ProcessReceipt({ PlayerId = 101, ProductId = 5006, PurchaseId = "C-1", CurrencySpent = 49 })
	end)
	advance(2)
	check("two deliveries at once grant once", amyData.gilt == before + PURSE1 and r1 == GRANTED and r2 == GRANTED, tostring(r1) .. " " .. tostring(r2))

	-- A gift: both profiles are saved, each with its mark, before Roblox is told.
	Config.data.Products.goldKeyGift = 8101
	local gia, tom = guest("Gia", 120), guest("Tom", 121)
	H.askAs(gia, { op = "goldKeyGift", userId = tom.UserId })
	r = receipt(gia, 8101, "GIFT-1", 499)
	check("a gift is saved in both profiles before it's acknowledged", r == GRANTED and table.find(profiles[gia].LastSavedData.receipts, "GIFT-1") ~= nil and table.find(profiles[tom].LastSavedData.receipts, "gift:GIFT-1") ~= nil and profiles[tom].LastSavedData.goldKey == true)
	Config.data.Products.goldKeyGift = 0

	-- Regional pricing (Roblox: "Protect your trades and gifts"): a guest who pays a lower price
	-- level can't gift to one who pays a higher one, and nothing is gifted while Roblox hasn't
	-- said what a guest's level is.
	Config.data.Products.goldKeyGift = 8101
	MarketplaceService.priceLevels[122] = 300 -- pays 30% of the price
	local cheap, full = guest("Cai", 122), guest("Fen", 123)
	advance(0.5)
	local refused = H.askAs(cheap, { op = "goldKeyGift", userId = full.UserId })
	check("a cheaper-region guest can't gift to a full-price guest", refused.ok == false and string.find(refused.why or "", "region", 1, true) ~= nil, refused.why)
	local back = H.askAs(full, { op = "goldKeyGift", userId = cheap.UserId })
	check("the other way round is allowed", back.ok == true and back.prompted == true, back.why)
	-- Bought anyway (a screen can open the window itself): the gift isn't handed over.
	profiles[cheap].Data.pending = { product = "goldKeyGift", item = "", giftTo = full.UserId, at = fakeOs.time() }
	r = receipt(cheap, 8101, "GIFT-R", 150)
	check("a gift paid at a lower level isn't handed over: the buyer keeps it", r == GRANTED and profiles[full].Data.goldKey == false and profiles[cheap].Data.goldKey == true)
	MarketplaceService.priceLevelsDown = true
	local x, y = guest("Gus", 124), guest("Hal", 125)
	advance(0.5)
	local unknown = H.askAs(x, { op = "goldKeyGift", userId = y.UserId })
	check("without Roblox's answer, gifts wait (they fail safe)", unknown.ok == false, unknown.why)
	MarketplaceService.priceLevelsDown = false
	H.advance(1)
	check("and once Roblox answers, they're offered again", H.askAs(x, { op = "goldKeyGift", userId = y.UserId }).ok == true)
	Config.data.Products.goldKeyGift = 0
end

---------------------------------------------------------------------------------------------------
-- C. The risk check
---------------------------------------------------------------------------------------------------
do
	local states = {}
	local told = Risk.onChanged
	Risk.onChanged = function(p, state, reasons)
		table.insert(states, state)
		told(p, state, reasons)
	end
	local rio = guest("Rio", 130)
	local data = profiles[rio].Data
	advance(0.1)
	check("a first visit is Normal", data.risk.state == "Normal" and #data.risk.regions == 1 and data.risk.regions[1].code == "US")
	H.services.LocalizationService.regions[130] = "BR"
	H.loadedSignal:Fire(rio, data)
	advance(0.1)
	local points, reasons = Risk.score(data, fakeOs.time())
	check("another country soon after is one weak signal, not a block", data.risk.state == "Normal" and points == 1 and reasons[1] == "region_hop", points)
	H.services.LocalizationService.regions[130] = "DE"
	H.loadedSignal:Fire(rio, data)
	advance(0.1)
	check("three countries in a day: Review", data.risk.state == "Review" and states[#states] == "Review")
	advance(1.1)
	local ok = Store.prompt(rio, "giltPurse1", "test")
	check("Review changes nothing for the guest", ok == true)
	for i = 1, ProductConfig.Risk.VelocityCount do
		receipt(rio, 5006, "V-" .. i, 49)
	end
	receipt(rio, 5006, "V-odd", 3) -- far from both Roblox's price and the catalog's
	check("a burst of receipts and an odd amount: Restricted", data.risk.state == "Restricted", data.risk.state)
	advance(1.1)
	local allowed, why = Store.prompt(rio, "giltPurse1", "test")
	check("Restricted pauses new purchase prompts, with a neutral message", allowed == false and string.find(why or "", "safe and yours", 1, true) ~= nil, why)
	local before = data.gilt
	check("receipts are still granted while Restricted", receipt(rio, 5006, "V-last", 49) == GRANTED and data.gilt == before + PURSE1)
	check("the change is logged", Telemetry.count(E.Risk) >= 2)
	H.setWallClock(fakeOs.time() + ProductConfig.Risk.RestrictHours * 3600 + 60)
	advance(1.1)
	allowed = Store.prompt(rio, "giltPurse1", "test")
	check("after its hours the restriction lifts", allowed == true and data.risk.state ~= "Restricted", data.risk.state)
	Risk.onChanged = told
end

---------------------------------------------------------------------------------------------------
-- D. The remotes
---------------------------------------------------------------------------------------------------
do
	local flo = guest("Flo", 140)
	advance(5)
	local refused = 0
	for _ = 1, 20 do
		local r
		run(function()
			r = perkAsk(flo, { op = "state" })
		end)
		if type(r) == "table" and r.why == "One moment." then
			refused += 1
		end
	end
	check("a flood of requests is refused after the burst", refused == 20 - Config.data.RemoteLimits.perkAsk.burst, refused)
	check("and logged once, not once per message", Telemetry.count(E.RemoteRejected, "perkAsk", "rate") == 1)
	advance(5)
	check("a nested table is refused", perk(flo, { op = "buy", key = { deeper = { still = true } } }).ok == false)
	local many = { op = "buy" }
	for i = 1, 20 do
		many["k" .. i] = i
	end
	check("too many fields are refused", perk(flo, many).ok == false)
	local before = #prompts
	local r = perk(flo, { op = "buy", key = "giltPurse1", price = 1, amount = 999999, productId = 1, granted = true })
	check("a screen can't set a price, an amount or an id: the server's product is prompted", r.ok and #prompts == before + 1 and prompts[#prompts].id == 5006)
	check("only the offers can be bought by name", perk(flo, { op = "buy", key = "tier99" }).ok == false and perk(flo, { op = "buy", key = "chronosDefiance" }).ok == false and perk(flo, { op = "buy", key = "nonsense" }).ok == false)
	check("a request the house doesn't know is refused", perk(flo, { op = "grant", key = "megalodonRainmaker" }).ok == false)
end

---------------------------------------------------------------------------------------------------
-- E. VIP Velocity Elite
---------------------------------------------------------------------------------------------------
do
	local vic = guest("Vic", 150)
	local data = profiles[vic].Data
	local r = perk(vic, { op = "buy", key = "velocityElite" })
	check("without a pass, the offer prompts the developer product", r.ok and prompts[#prompts].id == 5005 and prompts[#prompts].kind == "product")
	receipt(vic, 5005, "VE-1", 499)
	check("VIP Velocity Elite is granted from its receipt", data.perks.velocity == true and vic:GetAttribute("SpeedPerk") == 1.5 and vic:GetAttribute("VelocityElite") == true)
	check("it isn't offered again once owned", (function()
		for _, o in H.askAs(vic, { op = "offers" }).offers do
			if o.key == "velocityElite" then
				return false
			end
		end
		return true
	end)())
	receipt(vic, 5005, "VE-2", 499)
	check("bought twice, the second becomes Boutique credit", data.credits.tier499 == 1 and lastOp(vic, "notice") ~= nil)
	data.settings.velocitySpeed = "Off"
	Velocity.apply(vic)
	check("the speed can be switched off in Settings (the perk stays)", vic:GetAttribute("SpeedPerk") == nil and vic:GetAttribute("VelocityElite") == true)
	data.settings.velocitySpeed = "On"
	Velocity.apply(vic)
	check("and on again", vic:GetAttribute("SpeedPerk") == 1.5)

	Config.data.Products.velocityElite = 6001
	H.productPrices[6001] = 499
	local studio = H.services.RunService.IsStudio
	H.services.RunService.IsStudio = function()
		return false -- a live server: Roblox's word on ownership
	end
	local wes = guest("Wes", 151)
	advance(0.5)
	r = perk(wes, { op = "buy", key = "velocityElite" })
	check("with its id pasted, the game pass is prompted", r.ok and prompts[#prompts].id == 6001 and prompts[#prompts].kind == "pass")
	MarketplaceService.PromptGamePassPurchaseFinished:Fire(wes, 6001, true)
	advance(40)
	check("a purchase event Roblox's ownership check doesn't confirm grants nothing", profiles[wes].Data.perks.velocity == false)
	H.passOwners["151:6001"] = true
	MarketplaceService.PromptGamePassPurchaseFinished:Fire(wes, 6001, true)
	advance(3)
	MarketplaceService.PromptGamePassPurchaseFinished:Fire(wes, 6001, true)
	advance(3)
	check("the pass is granted once Roblox confirms it, once", profiles[wes].Data.perks.velocity == true and profiles[wes].Data.perks.velocityPass == true and Telemetry.count(E.Granted, "velocityElite") == 1)
	H.passOwners["151:6001"] = nil
	H.loadedSignal:Fire(wes, profiles[wes].Data) -- next visit: Roblox no longer reports the pass (a refund)
	advance(0.5)
	check("a pass Roblox stops reporting (a refund) is taken away and logged", profiles[wes].Data.perks.velocity == false and Telemetry.count(E.Revoked, "velocityElite", "not_owned") == 1 and wes:GetAttribute("SpeedPerk") == nil)
	H.passOwners["152:6001"] = true
	local xan = guest("Xan", 152)
	advance(0.5)
	check("owning the pass is found on arrival", profiles[xan].Data.perks.velocity == true and xan:GetAttribute("SpeedPerk") == 1.5)
	H.services.RunService.IsStudio = studio
	-- In Studio a pass "bought" is a free test purchase Roblox never records as owned: it counts
	-- for that play session, and the next arrival's check takes it away.
	local yul = guest("Yul", 153)
	advance(0.5)
	MarketplaceService.PromptGamePassPurchaseFinished:Fire(yul, 6001, true)
	advance(1)
	check("in Studio, a test purchase of the pass works for that session", profiles[yul].Data.perks.velocity == true)
	H.loadedSignal:Fire(yul, profiles[yul].Data)
	advance(0.5)
	check("and doesn't outlive it (Roblox never recorded it as owned)", profiles[yul].Data.perks.velocity == false)
	local m = Config.data.Movement
	check("speed: 1.5× walking", Speed.resolve(false, nil, 1.5) == m.walkSpeed * 1.5)
	check("speed: the house's event and the perk multiply", Speed.resolve(false, 1.2, 1.5) == math.min(m.maxSpeed, m.walkSpeed * 1.2 * 1.5))
	check("no pay-to-win: the perk doesn't count in Steal a Luxe, the Basement or the Executive Suite", Speed.resolve(true, nil, 1.5, nil, nil, "luxe") == m.tunedRunSpeed and Speed.resolve(false, nil, 1.5, nil, nil, "basement") == m.tunedWalkSpeed and Speed.resolve(true, nil, 1.5, nil, nil, "executive") == m.tunedRunSpeed)
	check("...but does on the island and in the Grand Ballroom", Speed.resolve(false, nil, 1.5, nil, nil, "island") == m.walkSpeed * 1.5 and Speed.resolve(false, nil, 1.5, nil, nil, "gala") == m.walkSpeed * 1.5)
	check("speed: never above the cap", Speed.resolve(true, 3, 1.5) == m.maxSpeed)
	check("speed: nonsense attributes count as nothing", Speed.resolve(false, "fast", -2) == m.walkSpeed)
end

---------------------------------------------------------------------------------------------------
-- F. Chronos Defiance, at a real timed table
---------------------------------------------------------------------------------------------------
do
	local submitted = {}
	H.stubs["ServerScriptService.Server.Boards"] = function()
		return {
			submit = function(player, room, score)
				table.insert(submitted, { player = player, room = room, score = score })
			end,
			submitNightly = function()
				return {}
			end,
			nightlyConnections = function()
				return {}
			end,
			saveNightlyLog = function() end,
		}
	end
	local TableService = module("ServerScriptService", "Server", "TableService")
	TableService.start()
	local model = H.Instance.new("Model")
	model.Name = "TestTable"
	model:SetAttribute("Room", "obsidian")
	model:SetAttribute("TableId", "T-O1")
	local chair = H.Instance.new("Seat")
	chair.Name = "Chair"
	chair.Parent = model
	local ana = H.newGuest("Ana", 160)
	table.insert(H.guests, ana)
	H.newProfile(ana, H.TEMPLATE)
	local data = profiles[ana].Data
	data.best, data.bestRound, data.nightly = {}, {}, { day = -1 }
	H.loadedSignal:Fire(ana, data)
	local tableEvent = Remotes.event("Table")
	local function send(m)
		advance(0.2)
		tableEvent.OnServerEvent:Fire(ana, m)
	end
	local function newest(op, after)
		for i = #ana.inbox, after + 1, -1 do
			if ana.inbox[i].op == op then
				return ana.inbox[i]
			end
		end
		return nil
	end

	local allowed, why = Store.prompt(ana, "chronosDefiance", "test")
	check("a revive can't be bought outside its moment", allowed == false and string.find(why or "", "clock runs out", 1, true) ~= nil, why)
	local seated
	run(function()
		seated = TableService.seat(ana, model, true, "room")
	end)
	advance(1)
	local deal = lastOp(ana, "deal")
	check("seated at an Obsidian table: dealt, the clock running", seated == true and deal ~= nil and deal.clock ~= nil and deal.clock.running == true)
	for i = 1, 2 do
		local p = deal.pieces[i]
		send({ op = "file", uid = p.uid, case = p.case })
	end
	local mark = #ana.inbox
	advance(deal.clock.budget + 1)
	local offer = newest("reviveOffer", mark)
	check("when the clock runs out, a revive is offered", offer ~= nil and math.abs(offer.left - ProductConfig.byKey.chronosDefiance.Rules.WindowSeconds) < 1.5)
	check("with Roblox's price, nothing held, and what it gives", offer ~= nil and offer.price == 49 and offer.held == 0 and offer.add == 15 and offer.boardsCount == false)
	check("the run isn't banked while the offer stands", newest("banked", mark) == nil)
	mark = #ana.inbox
	send({ op = "revive" })
	local update = newest("reviveUpdate", mark)
	check("asking to revive opens Roblox's purchase window", prompts[#prompts].id == 5001 and update ~= nil and update.prompting == true)
	advance(15)
	check("the offer waits while Roblox's window is open", newest("banked", mark) == nil)
	MarketplaceService.PromptProductPurchaseFinished:Fire(160, 5001, true)
	update = newest("reviveUpdate", mark)
	check("bought: the table waits for Roblox's receipt, and says so", update ~= nil and update.waitingReceipt == true)
	mark = #ana.inbox
	receipt(ana, 5001, "REV-1", 49)
	local revived = newest("revived", mark)
	check("the receipt revives the run: +15 seconds", revived ~= nil and revived.clock.running and math.abs(revived.clock.left - 15) < 1.5, revived and revived.clock.left)
	check("one purchase, one revive (the credit is spent)", Perks.credits(data, "revive") == 0)
	local cap = revived and revived.boardScore or -1
	local p3 = deal.pieces[3]
	send({ op = "file", uid = p3.uid, case = p3.case })
	mark = #ana.inbox
	advance(16)
	local banked = newest("banked", mark)
	check("one revive per round: the next time the clock runs out, the run is banked", banked ~= nil and newest("reviveOffer", mark) == nil)
	check("the boards keep the score from before the revive; Gilt counts the whole run", banked ~= nil and banked.boardScore == cap and banked.score > cap and data.best.obsidian == cap, banked and (tostring(banked.score) .. " / " .. tostring(cap)))
	check("and that's the score sent to the board", #submitted >= 1 and submitted[#submitted].score == cap)

	-- The window lapses: banked.
	mark = #ana.inbox
	send({ op = "again" })
	advance(1)
	deal = newest("deal", mark)
	advance(deal.clock.budget + 1)
	check("a new run is offered a revive too", newest("reviveOffer", mark) ~= nil)
	advance(ProductConfig.byKey.chronosDefiance.Rules.WindowSeconds + 1)
	check("the window closes on its own: banked", newest("banked", mark) ~= nil)

	-- Bought, but Roblox's receipt comes after the moment: the revive is kept for the next run.
	mark = #ana.inbox
	send({ op = "again" })
	advance(1)
	deal = newest("deal", mark)
	advance(deal.clock.budget + 1)
	send({ op = "revive" })
	MarketplaceService.PromptProductPurchaseFinished:Fire(160, 5001, true)
	advance(ProductConfig.byKey.chronosDefiance.Rules.ReceiptWaitSeconds + 1)
	check("no receipt within the wait: banked", newest("banked", mark) ~= nil)
	receipt(ana, 5001, "REV-2", 49)
	check("the late receipt is kept as a revive for the next run", Perks.credits(data, "revive") == 1 and string.find(lastOp(ana, "notice") and lastOp(ana, "notice").line or "", "next run", 1, true) ~= nil)
	mark = #ana.inbox
	send({ op = "again" })
	advance(1)
	deal = newest("deal", mark)
	advance(deal.clock.budget + 1)
	offer = newest("reviveOffer", mark)
	check("the next offer shows the revive held", offer ~= nil and offer.held == 1)
	local promptsBefore = #prompts
	send({ op = "revive" })
	check("a revive held is used at once, with no purchase", newest("revived", mark) ~= nil and #prompts == promptsBefore and Perks.credits(data, "revive") == 0)
	mark = #ana.inbox
	advance(16)
	send({ op = "again" })
	advance(1)
	deal = newest("deal", mark)
	advance(deal.clock.budget + 1)
	send({ op = "noRevive" })
	check("declining banks the run at once", newest("banked", mark) ~= nil)
	-- A revive moment away from the tables (the Executive Suite's, when security catches a guest):
	-- while it's open, Chronos Defiance can be bought, and its receipt revives the run there.
	local Revive = purchases("Revive")
	local suite = { open = false, applied = 0, closed = nil }
	table.insert(Revive.windows, {
		open = function(p)
			return p == ana and suite.open
		end,
		apply = function(p)
			if Revive.spendAnywhere(p) then
				suite.applied += 1
				return true
			end
			return false
		end,
		closed = function(_p, bought)
			suite.closed = bought
		end,
	})
	advance(2)
	allowed = Store.prompt(ana, "chronosDefiance", "executive")
	check("away from any moment, Chronos Defiance still isn't for sale", allowed == false)
	suite.open = true
	allowed, why = Store.prompt(ana, "chronosDefiance", "executive")
	check("caught in the Suite: Chronos Defiance can be bought", allowed == true, why)
	MarketplaceService.PromptProductPurchaseFinished:Fire(160, 5001, true)
	check("...the Suite hears the purchase window close (bought)", suite.closed == true)
	receipt(ana, 5001, "REV-SUITE-1", 49)
	check("...and the receipt revives the run there, the credit spent once", suite.applied == 1 and Perks.credits(data, "revive") == 0)
	suite.open = false
	receipt(ana, 5001, "REV-SUITE-1", 49)
	check("...the same receipt twice revives nothing more", suite.applied == 1 and Perks.credits(data, "revive") == 0)
	table.remove(Revive.windows)
	-- Priced by the room: once the Obsidian Room's own revive is in Creator Hub, it's the one sold
	-- here (dearer than the Velvet Room's), its credit spent only here.
	table.insert(MarketplaceService.devProducts, { Name = "Revive: Obsidian Room", ProductId = 7201, PriceInRobux = 59 })
	table.insert(MarketplaceService.devProducts, { Name = "Revive: Velvet Room", ProductId = 7202, PriceInRobux = 29 })
	run(Catalog.discover)
	Perks.add(data, "revive_velvet", 1)
	mark = #ana.inbox
	send({ op = "again" })
	advance(1)
	deal = newest("deal", mark)
	advance(deal.clock.budget + 1)
	offer = newest("reviveOffer", mark)
	check("in the Obsidian Room, its own revive at its own price, the room named", offer ~= nil and offer.price == 59 and offer.room == "The Obsidian Room" and offer.level == 3, offer and offer.price)
	check("a Velvet Room revive held doesn't count here", offer ~= nil and offer.held == 0)
	send({ op = "revive" })
	check("asking opens the Obsidian Room's revive", prompts[#prompts].id == 7201)
	MarketplaceService.PromptProductPurchaseFinished:Fire(160, 7201, true)
	mark = #ana.inbox
	receipt(ana, 7201, "REV-OBS-1", 59)
	check("its receipt revives the run, the Obsidian credit spent and the Velvet one kept", newest("revived", mark) ~= nil and Perks.credits(data, "revive_obsidian") == 0 and Perks.credits(data, "revive_velvet") == 1)
	tableEvent.OnServerEvent:Fire(ana, { op = "leave" })
end

---------------------------------------------------------------------------------------------------
-- G. Emperor's Decree
---------------------------------------------------------------------------------------------------
do
	local dee = guest("Dee", 170)
	local data = profiles[dee].Data
	local info = perk(dee, { op = "decree" })
	check("the decree panel gets the house's lines, the limit and Roblox's price", info.ok and #info.presets == 6 and info.maxLength == 80 and info.price == 149)
	local c = perk(dee, { op = "decreeCompose", text = "  Long   live the rude house  " })
	check("words are tidied and filtered by Roblox before anything is bought", c.ok and c.text == "Long live the #### house", c.text or c.why)
	check("too long is refused", perk(dee, { op = "decreeCompose", text = string.rep("a", 81) }).ok == false)
	check("too short is refused", perk(dee, { op = "decreeCompose", text = "a" }).ok == false)
	check("mostly filtered is refused", perk(dee, { op = "decreeCompose", text = "rude rude rude" }).ok == false)
	check("line breaks and control characters are refused", perk(dee, { op = "decreeCompose", text = "hello\nthere" }).ok == false)
	check("a preset out of range is refused", perk(dee, { op = "decreeCompose", preset = 99 }).ok == false)
	H.services.TextChatService.muted[171] = true
	local mia = guest("Mia", 171)
	local m = perk(mia, { op = "decreeCompose", text = "hello everyone" })
	check("an account that can't chat can't write its own decree", m.ok == false and m.presetsOnly == true)
	check("but can choose one of the house's lines", perk(mia, { op = "decreeCompose", preset = 2 }).ok == true)

	perk(dee, { op = "decreeCompose", text = "Long live the house" })
	local before = countBroadcasts("decree")
	local pr = perk(dee, { op = "decreeProclaim" })
	check("proclaiming without a decree held opens Roblox's purchase", pr.ok and pr.prompted and prompts[#prompts].id == 5002)
	check("nothing is shown before the purchase", countBroadcasts("decree") == before)
	receipt(dee, 5002, "DEC-1", 149)
	advance(0.5)
	local shown = lastBroadcast("decree")
	check("the receipt proclaims it to the whole house", countBroadcasts("decree") == before + 1 and shown.text == "Long live the house" and shown.name == "Dee" and shown.user == "Dee" and shown.seconds == 8)
	check("the decree is spent", Perks.credits(data, "decree") == 0)
	local log = H.dataStores.MaisonNoir_DecreeLog
	local day = log and log["day_" .. os.date("!%Y-%m-%d", fakeOs.time())]
	check("every decree is logged for moderation (who, what, when, which server)", day ~= nil and day[#day].userId == 170 and day[#day].text == "Long live the house" and type(day[#day].server) == "string")
	perk(dee, { op = "decreeCompose", text = "Again and again" })
	local again = perk(dee, { op = "decreeProclaim" })
	check("a guest waits between their own decrees", again.ok == false and string.find(again.why or "", "seconds", 1, true) ~= nil, again.why)

	-- One at a time, with the gap; and the line is short.
	local writers = {}
	for i = 1, 4 do
		local g = guest("Herald" .. i, 172 + i)
		Perks.add(profiles[g].Data, "decree", 1)
		perk(g, { op = "decreeCompose", preset = i })
		writers[i] = g
	end
	advance(30) -- the last decree's time and gap
	local results = {}
	run(function()
		for i, g in writers do
			results[i] = Decree.proclaim(g)
		end
	end)
	check("three may wait their turn; the fourth is told the house is busy", results[1].ok and results[2].ok and results[3].ok and results[4].ok == false and string.find(results[4].why or "", "other decrees", 1, true) ~= nil, results[4].why)
	before = countBroadcasts("decree")
	advance(1)
	check("one plays at once", countBroadcasts("decree") == before + 1)
	local gap = ProductConfig.byKey.emperorsDecree.Reward.DisplaySeconds + ProductConfig.byKey.emperorsDecree.Rules.GlobalGapSeconds
	advance(gap - 2)
	check("the next waits for the gap", countBroadcasts("decree") == before + 1)
	advance(3)
	check("then plays", countBroadcasts("decree") == before + 2)
	check("the fourth still holds their decree", Perks.credits(profiles[writers[4]].Data, "decree") == 1)

	-- Bought with nothing written: kept, ready to write.
	local ivy = guest("Ivy", 180)
	receipt(ivy, 5002, "DEC-2", 149)
	check("a decree bought with nothing written is kept, ready", Perks.credits(profiles[ivy].Data, "decree") == 1 and string.find(lastOp(ivy, "notice").line, "ready", 1, true) ~= nil)
	advance(60)
	perk(ivy, { op = "decreeCompose", preset = 1 })
	local promptsBefore = #prompts
	local used = perk(ivy, { op = "decreeProclaim" })
	check("written later, it's proclaimed without another purchase", used.ok and used.used and #prompts == promptsBefore and Perks.credits(profiles[ivy].Data, "decree") == 0)

	-- The owner proclaims as AJKR, never by their Roblox username.
	advance(60)
	local own = guest("XxxXxxX_77797", Config.data.Admin.ownerUserId)
	Perks.add(profiles[own].Data, "decree", 1)
	perk(own, { op = "decreeCompose", text = "Welcome to my house" })
	local ownBefore = countBroadcasts("decree")
	local mine = perk(own, { op = "decreeProclaim" })
	advance(1)
	local said = lastBroadcast("decree")
	check("the owner's decree is AJKR's, with no username shown", mine.ok and countBroadcasts("decree") == ownBefore + 1 and said.name == "AJKR" and said.user == "AJKR", said and (tostring(said.name) .. " / " .. tostring(said.user)))
end

---------------------------------------------------------------------------------------------------
-- H. God-Mode Luck
---------------------------------------------------------------------------------------------------
do
	local lu = guest("Lu", 190)
	local data = profiles[lu].Data
	local paid
	run(function()
		paid = Gilt.pay(lu, data, 100, "test")
	end)
	check("without Luck, Gilt as usual", paid == 100)
	receipt(lu, 5003, "LUCK-1", 199)
	check("God-Mode Luck: thirty minutes", math.abs(Luck.remaining(lu, data) - 1800) < 2)
	run(function()
		paid = Gilt.pay(lu, data, 100, "test")
	end)
	check("2.5× Gilt", paid == 250, paid)
	local points = data.ledger.points
	LedgerService.add(lu, "filing")
	local boosted = data.ledger.points - points
	check("2.5× Ledger points", boosted == math.floor(module("ReplicatedStorage", "Shared", "Ledger").points("filing") * 2.5 + 0.5), boosted)
	check("the screen is told the time left", lastOp(lu, "perks") ~= nil and lastOp(lu, "perks").luck.remaining > 1700)
	-- Bought again while it runs, with a slow save: the countdown's own writes during the save
	-- must not overwrite the new time.
	H.saveDelay = 4
	local slow
	run(function()
		slow = MarketplaceService.ProcessReceipt({ PlayerId = 190, ProductId = 5003, PurchaseId = "LUCK-2", CurrencySpent = 199 })
	end)
	advance(6)
	H.saveDelay = 0.3
	check("buying again adds its thirty minutes", slow == GRANTED and math.abs(Luck.remaining(lu, data) - 3600) < 9, Luck.remaining(lu, data))
	check("and the saved profile holds the new time", math.abs(profiles[lu].LastSavedData.perks.luck.remaining - 3600) < 9, profiles[lu].LastSavedData.perks.luck.remaining)
	local left = Luck.remaining(lu, data)
	advance(600)
	check("it counts down in play", math.abs(Luck.remaining(lu, data) - (left - 600)) < 2)
	advance(ProductConfig.Settings.LuckWriteSeconds + 1)
	check("the time left is written into the profile as it goes", math.abs(data.perks.luck.remaining - Luck.remaining(lu, data)) < ProductConfig.Settings.LuckWriteSeconds + 2)
	H.PlayersService.PlayerRemoving:Fire(lu)
	local kept = data.perks.luck.remaining
	H.setWallClock(fakeOs.time() + 7200)
	advance(5)
	check("time away isn't spent", data.perks.luck.remaining == kept and Luck.multiplier(lu, "gilt") == 1)
	H.loadedSignal:Fire(lu, data)
	check("back in the house, it runs again", math.abs(Luck.remaining(lu, data) - kept) < 2 and Luck.multiplier(lu, "gilt") == 2.5)
	data.perks.luck.remaining = ProductConfig.byKey.godModeLuck.Rules.MaxSeconds - 60
	H.loadedSignal:Fire(lu, data)
	local ok, why = Store.eligibility.godModeLuck(lu, data)
	check("the house doesn't offer more than six hours held", ok == false and string.find(why or "", "6 hours", 1, true) ~= nil, why)
	receipt(lu, 5003, "LUCK-3", 199) -- bought anyway (a screen can open Roblox's window itself)
	check("but a purchase made anyway is granted in full: paid time is never cut", math.abs(Luck.remaining(lu, data) - (ProductConfig.byKey.godModeLuck.Rules.MaxSeconds - 60 + 1800)) < 3)
	-- Everything at once never passes the cap.
	data.doubleGilt = true
	data.goldKey = true
	local houseBoost = Gilt.boost
	Gilt.boost = function()
		return 2
	end
	run(function()
		paid = Gilt.pay(lu, data, 100, "test")
	end)
	check("every boost together stops at the cap", paid == 100 * ProductConfig.Settings.MaxGiltMultiplier, paid)
	Gilt.boost = houseBoost
	data.doubleGilt = false
	data.goldKey = false
	data.perks.luck.remaining = 30
	H.loadedSignal:Fire(lu, data)
	advance(32)
	check("when it runs out it's gone", Luck.multiplier(lu, "gilt") == 1 and data.perks.luck.remaining == 0 and Telemetry.count(E.Expired, "godModeLuck") == 1)
	check("and the guest is told", string.find(lastOp(lu, "notice").line, "run its course", 1, true) ~= nil)
	run(function()
		paid = Gilt.pay(lu, data, 100, "test")
	end)
	check("Gilt as usual again", paid == 100)
end

---------------------------------------------------------------------------------------------------
-- I. Megalodon Rainmaker
---------------------------------------------------------------------------------------------------
do
	advance(200) -- any earlier sky clears
	local ray, sky = guest("Ray", 200), guest("Sky", 201)
	local rayData, skyData = profiles[ray].Data, profiles[sky].Data
	local others = {}
	for _, p in H.PlayersService.GetPlayers() do
		if profiles[p] and profiles[p].active then
			others[p] = profiles[p].Data.gilt
		end
	end
	local rains = countBroadcasts("rain")
	local savedWithReceipt = nil
	local watch = profiles[ray].OnAfterSave:Connect(function(saved)
		if savedWithReceipt == nil and table.find(saved.receipts, "RAIN-1") then
			savedWithReceipt = saved.gilt
		end
	end)
	receipt(ray, 5004, "RAIN-1", 699)
	watch.Disconnect()
	local rain = lastBroadcast("rain")
	check("the whole house sees who made it rain", countBroadcasts("rain") == rains + 1 and rain.line == "Ray triggered MEGALODON RAIN!" and rain.id == "RAIN-1")
	check("the buyer's own 500 Gilt are saved with the receipt", savedWithReceipt == 500, savedWithReceipt)
	check("the buyer gets their share too", rayData.gilt == 650, rayData.gilt)
	local everyone = true
	for p, g in others do
		if p ~= ray and profiles[p].Data.gilt ~= g + 150 then
			everyone = false
		end
	end
	check("every guest in the house gets 150 Gilt", everyone and skyData.gilt == 150)
	check("each profile remembers the rain", table.find(skyData.perks.rains, "RAIN-1") ~= nil)
	check("each guest's screen hears of their share", lastOp(sky, "rainShare") ~= nil and lastOp(sky, "rainShare").gilt == 150)
	local neo = guest("Neo", 202)
	check("a guest who arrives while it rains gets a share", profiles[neo].Data.gilt == 150)
	H.loadedSignal:Fire(neo, profiles[neo].Data)
	check("rejoining doesn't pay twice", profiles[neo].Data.gilt == 150)
	receipt(ray, 5004, "RAIN-1", 699)
	check("a replayed receipt doesn't rain again", countBroadcasts("rain") == rains + 1 and rayData.gilt == 650)

	receipt(sky, 5004, "RAIN-2", 699)
	check("a second rain waits for the sky to clear", countBroadcasts("rain") == rains + 1 and Perks.credits(skyData, "rain") == 1 and string.find(lastOp(sky, "notice").line, "next in line", 1, true) ~= nil)
	local wait = ProductConfig.byKey.megalodonRainmaker.Reward.DurationSeconds + ProductConfig.byKey.megalodonRainmaker.Rules.ServerGapSeconds
	advance(wait - 5)
	check("not before the gap", countBroadcasts("rain") == rains + 1)
	advance(7)
	check("then it falls, under its own purchase", countBroadcasts("rain") == rains + 2 and lastBroadcast("rain").id == "RAIN-2" and Perks.credits(skyData, "rain") == 0)
	check("a guest gets a share of each rain", profiles[neo].Data.gilt == 300)

	-- The line is short: with rains waiting, the purchase isn't offered.
	-- (Two guests arrive holding rains kept from another house.)
	local una, vin = guest("Una", 203), guest("Vin", 204)
	Perks.add(profiles[una].Data, "rain", 1)
	Perks.add(profiles[vin].Data, "rain", 1)
	H.loadedSignal:Fire(una, profiles[una].Data)
	H.loadedSignal:Fire(vin, profiles[vin].Data)
	local ok, why = Store.eligibility.megalodonRainmaker(neo, profiles[neo].Data)
	check("with rains waiting their turn, another isn't offered", ok == false and string.find(why or "", "waiting their turn", 1, true) ~= nil, why)
	-- A buyer who leaves takes their rain along.
	vin.Parent = nil
	H.PlayersService.PlayerRemoving:Fire(vin)
	advance(wait + 5)
	check("the rain still in the house falls", lastBroadcast("rain").by == "Una")
	advance(wait + 5)
	check("a buyer who left doesn't make it rain here", lastBroadcast("rain").by == "Una" and Perks.credits(profiles[vin].Data, "rain") == 1)
	vin.Parent = H.PlayersService
	H.loadedSignal:Fire(vin, profiles[vin].Data)
	advance(3)
	check("back in a house, their rain falls there", lastBroadcast("rain").by == "Vin" and Perks.credits(profiles[vin].Data, "rain") == 0)

	-- At most MaxRecipients guests share one rain.
	local reward = ProductConfig.byKey.megalodonRainmaker.Reward
	local max = reward.MaxRecipients
	reward.MaxRecipients = 2
	advance(wait + 5)
	local wyn = guest("Wyn", 205)
	Perks.add(profiles[wyn].Data, "rain", 1)
	H.loadedSignal:Fire(wyn, profiles[wyn].Data)
	advance(3)
	local shared = 0
	local id = lastBroadcast("rain").id
	for _, p in H.PlayersService.GetPlayers() do
		if profiles[p] and table.find(profiles[p].Data.perks.rains, id) then
			shared += 1
		end
	end
	check("at most MaxRecipients guests share one rain (the buyer first)", lastBroadcast("rain").by == "Wyn" and shared == 2 and table.find(profiles[wyn].Data.perks.rains, id) ~= nil, shared)
	reward.MaxRecipients = max
end

---------------------------------------------------------------------------------------------------
-- K. AJKR's products, with the ids that ship: all of them on the Offers page, and they work
---------------------------------------------------------------------------------------------------
do
	MarketplaceService.devProducts = {}
	run(Catalog.discover) -- nothing found by name: only the pasted ids
	local livePrices = {
		megalodonRainmaker = 699, emperorsDecree = 249, chronosDefiance = 89, godModeLuck = 399,
		goldKeyProduct = 1999, goldKey = 1999, velocityElite = 299, goldenHour = 250, giltPurse3 = 799, giltPurse2 = 299, giltPurse1 = 97, doubleGilt = 998,
	}
	for key, id in H.shippedIds do
		Config.data.Products[key] = id
		if livePrices[key] then
			H.productPrices[id] = livePrices[key]
		end
	end
	advance(400) -- prices re-read from Roblox
	local zoe = guest("Zoe", 300)
	local view = H.askAs(zoe, { op = "offers" })
	local byKey = {}
	for _, o in view.offers do
		byKey[o.key] = o
	end
	local names = { "doubleGilt", "goldenHour", "godModeLuck", "goldKey", "emperorsDecree", "megalodonRainmaker", "giltPurse1", "giltPurse2", "giltPurse3" }
	local missing = {}
	for _, k in names do
		if not byKey[k] then
			table.insert(missing, k)
		end
	end
	check("every product AJKR made is on the Offers page (that can be bought there)", #missing == 0, table.concat(missing, ", "))
	check("with Roblox's own prices", byKey.godModeLuck and byKey.godModeLuck.price == 399 and byKey.goldKey and byKey.goldKey.price == 1999 and byKey.doubleGilt and byKey.doubleGilt.price == 998)
	check("named as in Creator Hub (Luck Booster)", byKey.godModeLuck and byKey.godModeLuck.name == "Luck Booster")
	-- (Chronos Defiance is only ever offered at a timed table's clock, and no table the house lays
	-- today offers one: a card for it could never be bought, so it isn't shown.)
	check("Chronos Defiance isn't on the Offers page: no table offers a revive today", byKey.chronosDefiance == nil)
	do
		-- The owner is told which products still need making in Creator Hub, by their exact names.
		local pasted = Config.data.Products.gems1
		Config.data.Products.gems1 = 0 -- (as if the Gem Pouch weren't made yet)
		local missing = table.concat(Catalog.missing(), "|")
		Config.data.Products.gems1 = pasted
		check("the owner's list of products still to make names them exactly (Gem Pouch, when it isn't made)", string.find(missing, "Gem Pouch", 1, true) ~= nil)
		check("...never one made already, nor the old rooms' revives", string.find(missing, "Luck Booster", 1, true) == nil and string.find(missing, "Double Gilt", 1, true) == nil and string.find(missing, "Boutique 99", 1, true) == nil and string.find(missing, "Revive:", 1, true) == nil)
	end
	local r = H.askAs(zoe, { op = "offer", key = "godModeLuck" })
	check("buying Luck Booster opens Roblox's window for its id", r.ok and prompts[#prompts].id == 3716216448)
	check("its receipt grants it", receipt(zoe, 3716216448, "LIVE-1", 399) == GRANTED and Luck.remaining(zoe, profiles[zoe].Data) > 1790)
	H.askAs(zoe, { op = "offer", key = "goldKey" })
	check("the Gold Key is sold as AJKR's game pass", prompts[#prompts].id == 2089628601 and prompts[#prompts].kind == "pass")
	H.askAs(zoe, { op = "offer", key = "velocityElite" })
	check("VIP Velocity Elite too, as AJKR's game pass", prompts[#prompts].id == 2081486302 and prompts[#prompts].kind == "pass")
	check("Double Gilt by its id, whatever its name", receipt(zoe, 3716211503, "LIVE-2", 998) == GRANTED and profiles[zoe].Data.doubleGilt == true)
	for key in H.shippedIds do
		Config.data.Products[key] = 0
	end
end

---------------------------------------------------------------------------------------------------
-- J. The analytics schema
---------------------------------------------------------------------------------------------------
do
	local granted
	for _, e in H.customEvents do
		if e.name == E.Granted then
			granted = e
		end
	end
	check("every purchase event carries product, outcome and segment (Roblox's three fields)", granted ~= nil and type(granted.fields) == "table" and #granted.fields == 3 and type(granted.fields[1]) == "string")
	check("segments: new, repeat, patron", Telemetry.segment({}) == "new" and Telemetry.segment({ a = 2 }) == "repeat" and Telemetry.segment({ a = 3, b = 2 }) == "patron")
	local names = {}
	for _, n in E do
		names[n] = true
	end
	local tracked = true
	for _, e in Telemetry.recent() do
		tracked = tracked and names[e.event] == true
	end
	check("only the documented events are logged", tracked)
	check("impressions are counted once per offer in a while, not on every look", (function()
		local kit = guest("Kit", 210)
		H.askAs(kit, { op = "offers" })
		local n = Telemetry.count(E.Impression, "godModeLuck")
		H.askAs(kit, { op = "offers" })
		return Telemetry.count(E.Impression, "godModeLuck") == n and n >= 1
	end)())
end

---------------------------------------------------------------------------------------------------
-- K. The Foyer's grand piano
---------------------------------------------------------------------------------------------------
do
	local Piano = purchases("Piano")
	local Layout = module("ReplicatedStorage", "Shared", "Layout")
	-- The daily free taste is looked at on its own, after the paid sessions.
	local taste = Config.data.Piano.taste
	Config.data.Piano.taste = 0
	local Workspace = H.services.Workspace
	local seat = H.pianoSeat
	local pianoAsk = Remotes.funcs.PianoAsk.OnServerInvoke
	local noteEvent = Remotes.event("PianoNote")
	local function piano(player, request)
		advance(0.4)
		local r
		run(function()
			r = pianoAsk(player, request)
		end)
		return r
	end
	-- A guest standing `away` studs from the bench, with a humanoid the seat can hold.
	local function pianist(name, id, away)
		local g = guest(name, id)
		local h = { Health = 100, Sit = false, SeatPart = nil }
		local root = { Position = Layout.Foyer.pianoSeat.Position + H.Vector3.new(0, 0, away or 3) }
		function root.IsA(_, class)
			return class == "BasePart"
		end
		g.Character = {
			FindFirstChildOfClass = function(_, class)
				return if class == "Humanoid" then h else nil
			end,
			FindFirstChild = function(_, n)
				return if n == "HumanoidRootPart" then root else nil
			end,
		}
		return g, h
	end
	local function notesTo(player)
		local n = 0
		for _, m in player.inbox do
			if m.op == "@PianoNote" then
				n += 1
			end
		end
		return n
	end

	-- The four sessions, as created in Creator Hub by their names.
	for _, p in {
		{ Name = "Piano Session 1 Minute", ProductId = 5101, PriceInRobux = 99 },
		{ Name = "Piano Session 3 Minutes", ProductId = 5103, PriceInRobux = 349 },
		{ Name = "Piano Session 5 Minutes", ProductId = 5105, PriceInRobux = 599 },
		{ Name = "Piano Session 10 Minutes", ProductId = 5110, PriceInRobux = 899 },
	} do
		table.insert(MarketplaceService.devProducts, p)
	end
	run(Catalog.discover)
	local problems = ProductConfig.validate(Grants.names())
	check("the four piano sessions are valid products", problems.pianoSession1 == nil and problems.pianoSession3 == nil and problems.pianoSession5 == nil and problems.pianoSession10 == nil)
	check("each is found by its name in Creator Hub", Catalog.idOf("pianoSession1") == 5101 and Catalog.idOf("pianoSession10") == 5110)
	check("one, three, five and ten minutes", ProductConfig.byKey.pianoSession1.Reward.Seconds == 60 and ProductConfig.byKey.pianoSession3.Reward.Seconds == 180 and ProductConfig.byKey.pianoSession5.Reward.Seconds == 300 and ProductConfig.byKey.pianoSession10.Reward.Seconds == 600)
	check("at AJKR's prices (99, 349, 599, 899)", ProductConfig.byKey.pianoSession1.Pricing.ReferencePrice == 99 and ProductConfig.byKey.pianoSession3.Pricing.ReferencePrice == 349 and ProductConfig.byKey.pianoSession5.Pricing.ReferencePrice == 599 and ProductConfig.byKey.pianoSession10.Pricing.ReferencePrice == 899)
	check("offered at the piano, not in the Boutique's list", ProductConfig.byKey.pianoSession1.UX.Offer == false)

	local ada, adaHum = pianist("Ada", 9300)
	local adaData = profiles[ada].Data
	local ben = pianist("Ben", 9301)
	local r = piano(ada, { op = "sit" })
	check("with no time, sitting down shows the sessions instead", r.ok == false and r.needTime == true and #r.offers == 4)
	check("with Roblox's prices", r.offers[1].price == 99 and r.offers[2].price == 349 and r.offers[3].price == 599 and r.offers[4].price == 899 and r.offers[4].ready == true)
	check("and the piano stays free", Workspace:GetAttribute("PianoPlayer") == nil and seat.Occupant == nil)
	local before = #prompts
	r = piano(ada, { op = "buy", key = "pianoSession3" })
	check("choosing three minutes opens Roblox's purchase window", r.ok == true and #prompts == before + 1 and prompts[#prompts].id == 5103)
	r = piano(ada, { op = "buy", key = "godModeLuck" })
	check("only piano time is sold at the piano", r.ok == false)
	check("a receipt for three minutes is granted", receipt(ada, 5103, "PIANO-1", 349) == GRANTED)
	check("bought at the bench, they sit straight down to play", Workspace:GetAttribute("PianoPlayer") == 9300 and Workspace:GetAttribute("PianoName") == "Ada" and seat.Occupant == adaHum and seat.Disabled == false)
	check("the house knows to rest its music", Piano.player() == ada)
	check("with three minutes on the clock", math.abs(Piano.remaining(ada, adaData) - 180) < 3, Piano.remaining(ada, adaData))

	-- Notes: from the guest at the piano to everyone else in the house.
	local benBefore, adaBefore = notesTo(ben), notesTo(ada)
	run(function()
		noteEvent.OnServerEvent:Fire(ada, 13)
	end)
	local last = ben.inbox[#ben.inbox]
	check("a note played goes to every other guest", notesTo(ben) == benBefore + 1 and last.args[1] == 13 and last.args[2] == 9300)
	check("but not back to the one who played it (they heard it already)", notesTo(ada) == adaBefore)
	run(function()
		noteEvent.OnServerEvent:Fire(ben, 13)
	end)
	check("a guest not at the piano can't play it", notesTo(ada) == adaBefore)
	advance(2)
	local n = notesTo(ben)
	for _, bad in { 0, 38, 1.5, "13", -4 } do
		run(function()
			noteEvent.OnServerEvent:Fire(ada, bad)
		end)
	end
	check("a key that isn't on the piano is refused", notesTo(ben) == n)
	advance(3)
	n = notesTo(ben)
	for _ = 1, 80 do
		run(function()
			noteEvent.OnServerEvent:Fire(ada, 20)
		end)
	end
	local passed = notesTo(ben) - n
	check("a flood of notes is held to the rate", passed <= Config.data.RemoteLimits.pianoNote.burst and passed >= 10, passed)

	-- The clock runs only at the keys.
	local left = Piano.remaining(ada, adaData)
	advance(60)
	check("time runs while they play", math.abs(Piano.remaining(ada, adaData) - (left - 60)) < 2)
	check("and is written into the profile as it goes", math.abs(adaData.perks.piano.seconds - Piano.remaining(ada, adaData)) < 2)
	r = piano(ben, { op = "sit" })
	check("one guest at a time: the next is told who's playing and for how long", r.ok == false and string.find(r.why or "", "Ada is at the piano", 1, true) ~= nil and string.find(r.why or "", "left", 1, true) ~= nil, r.why)
	r = piano(ada, { op = "stand" })
	local kept = adaData.perks.piano.seconds
	check("getting up keeps the rest", r.ok and Workspace:GetAttribute("PianoPlayer") == nil and seat.Occupant == nil and seat.Disabled == true and math.abs(kept - (left - 60)) < 3, kept)
	check("and the guest's screen is told", lastOp(ada, "pianoEnd") ~= nil and lastOp(ada, "pianoEnd").reason == "up")
	advance(120)
	check("time away from the keys isn't spent", adaData.perks.piano.seconds == kept and Piano.remaining(ada, adaData) == kept)

	-- Sitting down with time held; buying more while playing.
	r = piano(ada, { op = "sit" })
	check("with time held, they sit straight down", r.ok == true and Workspace:GetAttribute("PianoPlayer") == 9300)
	local now = Piano.remaining(ada, adaData)
	check("a minute bought while playing goes on the clock at once", receipt(ada, 5101, "PIANO-2", 99) == GRANTED and math.abs(Piano.remaining(ada, adaData) - (now + 60 - 1)) < 3, Piano.remaining(ada, adaData))
	-- Getting off the bench (a jump) ends it too.
	seat.Occupant = nil
	advance(1)
	check("leaving the bench ends playing, and keeps the time", Workspace:GetAttribute("PianoPlayer") == nil and adaData.perks.piano.seconds > 100)

	-- Too far from the bench.
	local far = pianist("Far", 9302, 40)
	profiles[far].Data.perks.piano.seconds = 60
	r = piano(far, { op = "sit" })
	check("a guest across the room can't play it from there", r.ok == false and string.find(r.why or "", "Come to the grand piano", 1, true) ~= nil)

	-- Running out.
	adaData.perks.piano.seconds = 5
	piano(ada, { op = "sit" })
	advance(7)
	check("when the time runs out, they get up", Workspace:GetAttribute("PianoPlayer") == nil and adaData.perks.piano.seconds == 0 and seat.Occupant == nil)
	check("and are thanked", lastOp(ada, "pianoEnd").reason == "time")
	check("logged as expired", Telemetry.count(E.Expired, "piano") >= 1)

	-- The cap on what the house offers, never on what's paid.
	adaData.perks.piano.seconds = Config.data.Piano.maxSeconds - 30
	local ok, why = Store.eligibility.pianoSession1(ada, adaData)
	check("the house doesn't offer more than an hour held", ok == false and string.find(why or "", "60 minutes", 1, true) ~= nil, why)
	receipt(ada, 5101, "PIANO-3", 99)
	check("but a purchase made anyway is granted in full", adaData.perks.piano.seconds == Config.data.Piano.maxSeconds + 30, adaData.perks.piano.seconds)

	-- Leaving the house while playing.
	piano(ada, { op = "sit" })
	advance(10)
	local playing = Piano.remaining(ada, adaData)
	H.PlayersService.PlayerRemoving:Fire(ada)
	check("leaving the house frees the piano and keeps the time", Workspace:GetAttribute("PianoPlayer") == nil and math.abs(adaData.perks.piano.seconds - playing) < 2)

	-- The prompt on the bench.
	local cy = pianist("Cy", 9303)
	run(function()
		seat.prompt.Triggered:Fire(cy)
	end)
	advance(0.5)
	check("the bench's prompt, with no time held, shows the sessions", lastOp(cy, "pianoOffer") ~= nil)
	profiles[cy].Data.perks.piano.seconds = 30
	run(function()
		seat.prompt.Triggered:Fire(cy)
	end)
	advance(0.5)
	check("and with time held, sits them down", Workspace:GetAttribute("PianoPlayer") == 9303)
	piano(cy, { op = "stand" })

	-- AJKR's call: the piano is pay-only. Nobody (the owner, anyone in Studio) gets free time.
	check("the piano is pay-only as shipped: no daily taste", taste == 0)
	check("...and no owner's free sitting", Config.data.Piano.ownerFree == false)
	local dee = pianist("Dee", 9304)
	local deeData = profiles[dee].Data
	Piano.isOwner = function(p)
		return p == dee
	end
	r = piano(dee, { op = "state" })
	check("even the owner (or a Studio tester) is offered no free time", r.free == false and r.taste == nil, r.free)
	r = piano(dee, { op = "sit" })
	check("...and can't sit down without buying time", r.ok == false and r.needTime == true and Workspace:GetAttribute("PianoPlayer") == nil)
	Piano.isOwner = function()
		return false
	end

	-- The switches still work if AJKR ever turns them on.
	taste = 30
	Config.data.Piano.taste = taste
	Config.data.Piano.ownerFree = true
	r = piano(dee, { op = "state" })
	check("a guest with no time is offered today's free taste", r.taste == taste and r.free == false and taste > 0, r.taste)
	r = piano(dee, { op = "sit" })
	check("and sits straight down to play it", r.ok == true and Workspace:GetAttribute("PianoPlayer") == 9304 and math.abs(Piano.remaining(dee, deeData) - taste) < 2, Piano.remaining(dee, deeData))
	check("told it's the house's gift", lastOp(dee, "notice") ~= nil and string.find(lastOp(dee, "notice").line or "", "free every day", 1, true) ~= nil)
	advance(taste + 2)
	check("the taste runs out like any time", Workspace:GetAttribute("PianoPlayer") == nil and deeData.perks.piano.seconds == 0)
	r = piano(dee, { op = "sit" })
	check("once a day: after it, the sessions", r.ok == false and r.needTime == true and r.taste == nil)
	deeData.perks.piano.tasteDay -= 1
	r = piano(dee, { op = "state" })
	check("a new day brings a new taste", r.taste == taste)

	-- The owner plays free, without spending or keeping any time.
	Piano.isOwner = function(p)
		return p == dee
	end
	deeData.perks.piano.seconds = 45
	r = piano(dee, { op = "state" })
	check("the owner is told they play free", r.free == true)
	r = piano(dee, { op = "sit" })
	check("the owner sits down free", r.ok == true and Workspace:GetAttribute("PianoPlayer") == 9304)
	advance(20)
	check("their clock runs on the owner's sitting", (Workspace:GetAttribute("PianoEnds") or 0) > 0)
	piano(dee, { op = "stand" })
	check("and their own time isn't touched", deeData.perks.piano.seconds == 45, deeData.perks.piano.seconds)
	check("nor today's taste", deeData.perks.piano.tasteDay ~= nil)
	Piano.isOwner = function()
		return false
	end
	Config.data.Piano.taste = 0
	Config.data.Piano.ownerFree = false
end

---------------------------------------------------------------------------------------------------
-- L. The Terrace bar: treats for Gilt, the house specials for Robux, the Gold Key's pour
---------------------------------------------------------------------------------------------------
do
	local Bar = purchases("Bar")
	local BarMenu = module("ReplicatedStorage", "Shared", "BarMenu")
	local Layout = module("ReplicatedStorage", "Shared", "Layout")
	local Instance, Vector3, CFrame = H.Instance, H.Vector3, H.CFrame
	local barAsk = Remotes.funcs.BarAsk.OnServerInvoke
	local function bar(player, request)
		advance(0.6)
		local r
		run(function()
			r = barAsk(player, request)
		end)
		return r
	end
	-- A guest with a real body (a hand to hold a treat), `away` studs from the bar.
	local function patron(name, id, away)
		local g = guest(name, id)
		local body = Instance.new("Model")
		body.Name = name
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.CFrame = CFrame.new(Layout.Terrace.bar + Vector3.new(0, 3, -(away or 4)))
		root.Position = root.CFrame.Position -- (Lune keeps the two apart)
		root.Parent = body
		local hand = Instance.new("Part")
		hand.Name = "RightHand"
		hand.Size = Vector3.new(0.3, 0.3, 0.3)
		hand.CFrame = root.CFrame * CFrame.new(1.5, -1, 0)
		hand.Parent = body
		g.Character = body
		g.body = body
		return g
	end
	local function treatOf(g)
		return g.body:FindFirstChild("Treat")
	end

	for _, p in {
		{ Name = "Gold-Leaf Spritz", ProductId = 5201, PriceInRobux = 75 },
		{ Name = "Macaron Tower", ProductId = 5202, PriceInRobux = 149 },
		{ Name = "Grand Platter", ProductId = 5203, PriceInRobux = 299 },
	} do
		table.insert(MarketplaceService.devProducts, p)
	end
	run(Catalog.discover)
	local problems = ProductConfig.validate(Grants.names())
	check("the three house specials are valid products", problems.barGoldSpritz == nil and problems.barMacaronTower == nil and problems.barGrandPlatter == nil, problems.barGoldSpritz)
	check("each names the menu item it serves", BarMenu.byProduct.barGoldSpritz.id == "goldSpritz" and BarMenu.byProduct.barGrandPlatter.share == true)
	check("nothing on the menu is random, alcoholic or paid in two currencies", (function()
		for _, item in BarMenu.Items do
			if (item.gilt ~= nil) == (item.product ~= nil) then
				return false
			end
			local text = string.lower(item.name .. " " .. item.line)
			for _, word in { "wine", "beer", "champagne", "cocktail", "whisky", "vodka", "rum", "gin ", "random", "mystery", "chance" } do
				if string.find(text, word, 1, true) then
					return false
				end
			end
		end
		return true
	end)())

	local ivy = patron("Ivy", 9400)
	local ivyData = profiles[ivy].Data
	local r = bar(ivy, { op = "menu" })
	check("the menu lists every item with its price", r.ok == true and #r.items == #BarMenu.Items)
	local spritz
	for _, i in r.items do
		if i.id == "goldSpritz" then
			spritz = i
		end
	end
	check("a special shows Roblox's live price and its key", spritz ~= nil and spritz.robux == 75 and spritz.ready == true and spritz.key == "barGoldSpritz")

	ivyData.gilt = 10
	r = bar(ivy, { op = "order", id = "lemonade" })
	check("not enough Gilt: refused, and says how much more", r.ok == false and string.find(r.why or "", "225 more", 1, true) ~= nil and treatOf(ivy) == nil, r.why)
	-- (Build 117: 235 Gilt, 7.5 times the earlier 31.)
	ivyData.gilt = 300
	r = bar(ivy, { op = "order", id = "lemonade" })
	check("an order for Gilt is served", r.ok == true and ivyData.gilt == 65 and treatOf(ivy) ~= nil)
	check("into their right hand, welded", treatOf(ivy) ~= nil and treatOf(ivy):GetAttribute("TreatId") == "lemonade" and treatOf(ivy).PrimaryPart:FindFirstChild("TreatGrip") ~= nil)
	r = bar(ivy, { op = "order", id = "goldSpritz" })
	check("a special can't be had for Gilt", r.ok == false and ivyData.gilt == 65)
	r = bar(ivy, { op = "order", id = "champagne" })
	check("something not on the menu is refused", r.ok == false and ivyData.gilt == 65)
	r = bar(ivy, { op = "order", id = "lemonade", price = 1 })
	check("a price sent by the screen is refused outright", r.ok == false and ivyData.gilt == 65)
	local far = patron("Far", 9401, 40)
	profiles[far].Data.gilt = 100
	r = bar(far, { op = "order", id = "lemonade" })
	check("orders only at the bar", r.ok == false and profiles[far].Data.gilt == 100 and treatOf(far) == nil)

	-- Eating: a bite (or a sip) each time the guest clicks, and only then.
	local treat = treatOf(ivy)
	advance(10)
	check("nothing is eaten until the guest clicks", treat:GetAttribute("Sips") == 0 and treat:GetAttribute("Servings") == BarMenu.byId.lemonade.servings)
	r = bar(ivy, { op = "bite" })
	check("a click takes a sip, seen by every screen", r.ok == true and treat:GetAttribute("Sips") == 1 and treat:GetAttribute("Servings") == BarMenu.byId.lemonade.servings - 1)
	r = bar(ivy, { op = "bite" })
	check("...but no faster than a person can swallow (the server keeps time)", r.ok == false and treat:GetAttribute("Sips") == 1)
	check("a guest with nothing in hand can't take a bite", bar(far, { op = "bite" }).ok == false)
	for _ = 1, BarMenu.byId.lemonade.servings do
		advance(Config.data.Bar.biteGap + 0.1)
		bar(ivy, { op = "bite" })
	end
	advance(2)
	check("and when it's finished, it's gone", treatOf(ivy) == nil and Bar.holding(ivy) == nil)
	bar(ivy, { op = "order", id = "fries" })
	r = bar(ivy, { op = "putDown" })
	check("put down at any time", r.ok == true and treatOf(ivy) == nil)

	-- A house special: only from a receipt, kept as a credit, served at once.
	local before = #prompts
	r = bar(ivy, { op = "special", key = "barGoldSpritz" })
	check("asking for a special opens Roblox's purchase window", r.ok == true and r.prompted == true and #prompts == before + 1)
	check("and nothing is served before Roblox says it's bought", treatOf(ivy) == nil)
	r = bar(ivy, { op = "special", key = "notAProduct" })
	check("only the bar's own specials are sold at the bar", r.ok == false)
	local result = receipt(ivy, 5201, "bar-1", 75)
	check("the receipt is granted", result == GRANTED)
	check("and the spritz is served straight away", treatOf(ivy) ~= nil and treatOf(ivy):GetAttribute("TreatId") == "goldSpritz" and Perks.credits(ivyData, "treat:barGoldSpritz") == 0)
	check("glowing", treatOf(ivy).PrimaryPart:FindFirstChild("Glow") ~= nil)
	result = receipt(ivy, 5201, "bar-1", 75)
	check("the same receipt again grants nothing more", result == GRANTED and Perks.credits(ivyData, "treat:barGoldSpritz") == 0)

	-- Bought while away from their body: kept, and served when they ask (or come back).
	local body = ivy.Character
	ivy.Character = nil
	result = receipt(ivy, 5201, "bar-2", 75)
	check("bought with no body to hold it: kept as a credit", result == GRANTED and Perks.credits(ivyData, "treat:barGoldSpritz") == 1)
	ivy.Character = body
	bar(ivy, { op = "putDown" })
	r = bar(ivy, { op = "menu" })
	local waiting = 0
	for _, i in r.items do
		if i.id == "goldSpritz" then
			waiting = i.waiting
		end
	end
	check("the menu says one is waiting", waiting == 1)
	before = #prompts
	r = bar(ivy, { op = "special", key = "barGoldSpritz" })
	check("and serves it without asking for Robux again", r.ok == true and #prompts == before and treatOf(ivy) ~= nil and Perks.credits(ivyData, "treat:barGoldSpritz") == 0)

	-- The Grand Platter: a macaron for each guest close by.
	local jo = patron("Jo", 9402, 6)
	local kit = patron("Kit", 9403, 60)
	result = receipt(ivy, 5203, "bar-3", 299)
	check("the platter is served", result == GRANTED and treatOf(ivy) ~= nil and treatOf(ivy):GetAttribute("TreatId") == "platter")
	check("guests close by are each handed a macaron", treatOf(jo) ~= nil and treatOf(jo):GetAttribute("TreatId") == "sharedMacaron" and lastOp(jo, "notice") ~= nil)
	check("guests far away aren't", treatOf(kit) == nil)
	check("and it never touches anyone's Gilt", profiles[jo].Data.gilt == 0)

	-- The Gold Key's drink on the house, once a day.
	local lu = patron("Lu", 9404)
	local luData = profiles[lu].Data
	luData.goldKey = true
	r = bar(lu, { op = "menu" })
	check("a Gold Key holder sees a drink on the house", r.pour == true)
	r = bar(lu, { op = "order", id = "fries", pour = true })
	check("a drink, not a snack", r.ok == false)
	r = bar(lu, { op = "order", id = "hibiscus", pour = true })
	check("poured free", r.ok == true and r.free == true and luData.gilt == 0 and treatOf(lu) ~= nil)
	r = bar(lu, { op = "order", id = "hibiscus", pour = true })
	check("once a day", r.ok == false)
	r = bar(ivy, { op = "order", id = "hibiscus", pour = true })
	check("only for Gold Key holders", r.ok == false)
end

---------------------------------------------------------------------------------------------------
-- M. Curios, Gems and the Cabinet; trading curios between guests
---------------------------------------------------------------------------------------------------
do
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local CurioList = module("ReplicatedStorage", "Shared", "Curios")
	local TradeService = module("ServerScriptService", "Server", "TradeService")
	TradeService.start()
	local curioAsk = Remotes.funcs.CurioAsk.OnServerInvoke
	local tradeAsk = Remotes.funcs.TradeAsk.OnServerInvoke
	local function curio(player, request)
		advance(0.5)
		local r
		run(function()
			r = curioAsk(player, request)
		end)
		return r
	end
	local function trade(player, request)
		advance(0.5)
		local r
		run(function()
			r = tradeAsk(player, request)
		end)
		return r
	end

	-- The list itself.
	check("every curio has a rarity, a family and says how it's had", (function()
		for _, c in CurioList.List do
			if not CurioList.RarityRank[c.rarity] or c.how == "" or c.name == "" then
				return false
			end
			if c.source == "gems" and not c.gems then
				return false
			end
		end
		return true
	end)())
	check("finds at the tables follow the weights (common often, mythic rarely)", CurioList.pick(0, 0).rarity == "Common" and CurioList.pick(0.99999, 0).rarity == "Mythic")
	check("nothing found at the tables is sold for Gems or Robux", (function()
		for _, c in CurioList.List do
			if c.source == "tables" and c.gems then
				return false
			end
		end
		return true
	end)())

	-- Gem packs: receipts, never anything else.
	for _, p in {
		{ Name = "Gem Pouch", ProductId = 5301, PriceInRobux = 199 },
		{ Name = "Gem Case", ProductId = 5302, PriceInRobux = 799 },
		{ Name = "Gem Trunk", ProductId = 5303, PriceInRobux = 1999 },
	} do
		table.insert(MarketplaceService.devProducts, p)
	end
	run(Catalog.discover)
	local problems = ProductConfig.validate(Grants.names())
	check("the three Gem packs are valid products", problems.gems1 == nil and problems.gems2 == nil and problems.gems3 == nil)
	check("bigger packs give more Gems per Robux", ProductConfig.byKey.gems2.Reward.Amount / 799 > ProductConfig.byKey.gems1.Reward.Amount / 199 and ProductConfig.byKey.gems3.Reward.Amount / 1999 > ProductConfig.byKey.gems2.Reward.Amount / 799)
	local mo = guest("Mo", 9500)
	local moData = profiles[mo].Data
	local r = curio(mo, { op = "state" })
	check("the Cabinet lists curios for Gems and the packs, with Roblox's prices", r.ok == true and #r.cabinet.items >= 3 and r.cabinet.packs[1].robux == 199 and r.cabinet.packs[1].ready == true)
	r = curio(mo, { op = "buy", id = "truffle" })
	check("no Gems: the Cabinet says how many more", r.ok == false and string.find(r.why or "", "60 more", 1, true) ~= nil)
	local before = #prompts
	r = curio(mo, { op = "gems", key = "gems1" })
	check("a Gem pack opens Roblox's purchase window", r.ok == true and #prompts == before + 1 and moData.gems == 0)
	r = curio(mo, { op = "gems", key = "giltPurse1" })
	check("only Gem packs are sold there", r.ok == false)
	local result = receipt(mo, 5301, "gems-1", 199)
	check("the receipt adds the Gems", result == GRANTED and moData.gems == POUCH)
	result = receipt(mo, 5301, "gems-1", 199)
	check("the same receipt twice adds nothing", moData.gems == POUCH)
	r = curio(mo, { op = "buy", id = "truffle" })
	check("the Cabinet sells the exact curio chosen, at its price", r.ok == true and moData.gems == POUCH - 60 and CuriosS.count(moData, "truffle") == 1)
	r = curio(mo, { op = "buy", id = "croissantino" })
	check("a curio found at the tables can't be bought", r.ok == false and moData.gems == POUCH - 60)
	r = curio(mo, { op = "buy", id = "truffle", gems = 0 })
	check("a price from the screen is refused outright", r.ok == false and moData.gems == POUCH - 60)
	r = curio(mo, { op = "fav", id = "truffle", on = true })
	check("a curio can be starred", r.ok == true and moData.curios.favs.truffle == true)
	r = curio(mo, { op = "fav", id = "moonCheese", on = true })
	check("but not one you don't hold", r.ok == false)

	-- Finds after a run.
	CuriosS.random = { NextNumber = function()
		return 0.01
	end }
	local gilt0 = moData.gilt
	local found = CuriosS.afterRun(mo, moData, 3, 0.9, "salon", false)
	check("a banked run can find a curio", found ~= nil and found.rarity == "Common" and CuriosS.count(moData, found.id) == 1)
	check("and it pays a little Gilt", moData.gilt > gilt0 and found.gilt > 0)
	check("the new find is on the Recent shelf", table.find(moData.curios.recent, found.id) ~= nil)
	local inSeason = module("ReplicatedStorage", "Shared", "Rating").term().id == CurioList.LimitedSeason.autumnLeaf
	check("this season's own curio comes with the first run of its season (and never outside it)", CuriosS.count(moData, "autumnLeaf") == (if inSeason then 1 else 0))
	CuriosS.random = { NextNumber = function()
		return 0.99
	end }
	check("not every run finds one", CuriosS.afterRun(mo, moData, 1, 0.5, "salon", false) == nil)
	check("a run with no rounds finds nothing", CurioList.findChance(0, 1) == 0)
	found = CuriosS.afterRun(mo, moData, 3, 1, "midnight", true)
	check("a flawless Midnight run finds the Secret", found ~= nil and found.id == "midnightOwl")
	found = CuriosS.afterRun(mo, moData, 3, 1, "midnight", true)
	check("only once", found == nil or found.id ~= "midnightOwl")
	CuriosS.random = { NextNumber = function()
		return 0.5
	end }

	-- Trading. (Roblox's policy lets these guests trade what they bought: server/Policy.)
	local Policy = module("ServerScriptService", "Server", "Policy")
	Policy.lookup = function(_player)
		return { IsPaidItemTradingAllowed = true }
	end
	local nia = guest("Nia", 9501)
	local niaData = profiles[nia].Data
	CuriosS.give(nia, niaData, "frogKing", 1)
	CuriosS.give(nia, niaData, "firstKey", 1)
	r = trade(mo, { op = "invite", userId = 9501 })
	check("a guest invites another to trade", r.ok == true and lastOp(nia, "tradeInvite") ~= nil)
	r = trade(mo, { op = "invite", userId = 9501 })
	check("not again straight away", r.ok == false)
	r = trade(nia, { op = "accept", userId = 9500 })
	check("the invitation is accepted and the trade opens on both screens", r.ok == true and lastOp(mo, "trade") ~= nil and lastOp(nia, "trade") ~= nil)
	r = trade(nia, { op = "offer", items = { firstKey = 1 } })
	check("a curio that can't be traded can't be offered", r.ok == false)
	r = trade(nia, { op = "offer", items = { frogKing = 2 } })
	check("nor more than you hold", r.ok == false)
	r = trade(nia, { op = "offer", items = { frogKing = 1 } })
	check("an offer from what you hold", r.ok == true)
	local v = r.version
	r = trade(mo, { op = "offer", items = { truffle = 1 } })
	local v2 = r.version
	check("each change makes a new version of the trade", v2 > v)
	r = trade(nia, { op = "ready", version = v })
	check("locking in to an old version is refused", r.ok == false)
	trade(nia, { op = "ready", version = v2 })
	trade(mo, { op = "ready", version = v2 })
	check("both locked in: a countdown", lastOp(mo, "trade").state == "countdown" and lastOp(mo, "trade").countdown > 0)
	r = trade(mo, { op = "confirm", version = v2 })
	check("confirming waits for the countdown", r.ok == false)
	-- A change during the countdown unlocks both.
	r = trade(mo, { op = "offer", items = { truffle = 1, croissantino = 1 } })
	local v3 = r.version
	check("a change during the countdown unlocks both sides", lastOp(nia, "trade").state == "open" and lastOp(nia, "trade").theyReady == false and lastOp(nia, "trade").ready == false)
	check("and the other side sees exactly what changed", lastOp(nia, "trade").theirs.croissantino == 1)
	trade(nia, { op = "ready", version = v3 })
	trade(mo, { op = "ready", version = v3 })
	advance(TradeService.Settings.countdown + 1)
	check("after the countdown, confirming opens", lastOp(mo, "trade").state == "confirm")
	r = trade(mo, { op = "confirm", version = v2 })
	check("a confirmation of an earlier version is refused", r.ok == false)
	trade(mo, { op = "confirm", version = v3 })
	check("one confirmation alone swaps nothing", CuriosS.count(moData, "frogKing") == 0 and CuriosS.count(moData, "truffle") == 1)
	r = trade(nia, { op = "confirm", version = v3 })
	check("both confirm: the trade is done", r.ok == true and lastOp(mo, "tradeEnd").state == "done")
	check("each side has exactly what the other offered", CuriosS.count(moData, "frogKing") == 1 and CuriosS.count(moData, "truffle") == 0 and CuriosS.count(niaData, "truffle") == 1 and CuriosS.count(niaData, "croissantino") == 1 and CuriosS.count(niaData, "frogKing") == 0)
	check("and both keep it in their history", moData.trades[1].with == "Nia" and niaData.trades[1].with == "Mo")
	r = trade(mo, { op = "invite", userId = 9501 })
	check("a short rest before trading again", r.ok == false)

	-- Cancelling, leaving, blocking.
	local oz = guest("Oz", 9502)
	trade(nia, { op = "block", userId = 9502 })
	r = trade(oz, { op = "invite", userId = 9501 })
	check("a blocked guest can't send invitations", r.ok == false)
	advance(TradeService.Settings.cooldown + 1)
	trade(oz, { op = "invite", userId = 9500 })
	trade(mo, { op = "accept", userId = 9502 })
	CuriosS.give(oz, profiles[oz].Data, "gelato", 1)
	trade(oz, { op = "offer", items = { gelato = 1 } })
	r = trade(mo, { op = "cancel" })
	check("either side may cancel, and nothing moves", r.ok == true and lastOp(oz, "tradeEnd").state == "cancelled" and CuriosS.count(profiles[oz].Data, "gelato") == 1)
	r = trade(mo, { op = "report", userId = 9502 })
	check("a guest can be reported (logged for the owner)", r.ok == true and #TradeService.reports == 1)

	-- Paid item trading: a curio bought with Gems changes hands only where Roblox's policy allows it
	-- for both guests. Where it doesn't (or Roblox can't be asked), the curios found at the
	-- tables still trade.
	local asked = 0
	Policy.lookup = function(player)
		asked += 1
		if player.UserId == 9504 then
			error("PolicyService is down")
		end
		return { IsPaidItemTradingAllowed = player.UserId ~= 9503 }
	end
	local pip = guest("Pip", 9503)
	local quin = guest("Quin", 9504)
	CuriosS.give(pip, profiles[pip].Data, "gelato", 1)
	CuriosS.give(pip, profiles[pip].Data, "truffle", 1)
	CuriosS.give(quin, profiles[quin].Data, "caviarTin", 1)
	CuriosS.give(quin, profiles[quin].Data, "teacupo", 1)
	advance(TradeService.Settings.cooldown + 1)
	trade(pip, { op = "invite", userId = 9500 })
	trade(mo, { op = "accept", userId = 9503 })
	r = trade(pip, { op = "offer", items = { truffle = 1 } })
	check("where Roblox doesn't allow paid item trading, a Gem-bought curio can't be offered", r.ok == false and string.find(r.why or "", "Gems", 1, true) ~= nil)
	check("...and the guest's screen is told so (it hides those curios)", lastOp(pip, "trade").paid == false and pip:GetAttribute("PaidTradingAllowed") == false)
	check("Roblox's sharing policy reaches each guest's screen (no answer from Roblox: no sharing)", pip:GetAttribute("ContentSharingAllowed") == false and quin:GetAttribute("ContentSharingAllowed") ~= true)
	r = trade(mo, { op = "offer", items = { croissantino = 1 } })
	check("...nor can the other guest offer one to them", (function()
		local rr = trade(mo, { op = "offer", items = { truffle = 1 } })
		return rr.ok == false
	end)())
	r = trade(pip, { op = "offer", items = { gelato = 1 } })
	check("...but a curio found at the tables still trades", r.ok == true)
	trade(pip, { op = "cancel" })
	advance(TradeService.Settings.cooldown + 1)
	local before2 = asked
	trade(quin, { op = "invite", userId = 9500 })
	trade(mo, { op = "accept", userId = 9504 })
	r = trade(quin, { op = "offer", items = { caviarTin = 1 } })
	check("if Roblox can't be asked, the answer is no (Gem-bought curios stay out)", r.ok == false and asked > before2)
	r = trade(quin, { op = "offer", items = { teacupo = 1 } })
	check("...and the rest trades as ever", r.ok == true)
	trade(quin, { op = "cancel" })
	check("the policy is asked once per guest, then remembered", (function()
		local n = asked
		Policy.paidTradingAllowed(pip)
		Policy.paidTradingAllowed(pip)
		return asked == n
	end)())
end

-- (Build 128) Every brainrot earns Config Brainrots.rateScale times its base figure; the squad's
-- older checks below read the base figures, so they run at a scale of 1 (Build 128's own block,
-- after them, checks the scale).
local SQUAD_SCALE = Config.data.Brainrots.rateScale
Config.data.Brainrots.rateScale = 1
---------------------------------------------------------------------------------------------------
-- M2. The brainrot squad: it earns by the hour, levels up with copies, walks beside you
---------------------------------------------------------------------------------------------------
do
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local BrainrotsS = module("ServerScriptService", "Server", "Brainrots")
	local BrainrotList = module("ReplicatedStorage", "Shared", "Brainrots")
	local CurioList = module("ReplicatedStorage", "Shared", "Curios")
	local curioAsk = Remotes.funcs.CurioAsk.OnServerInvoke
	local function curio(player, request)
		advance(0.5)
		local r
		run(function()
			r = curioAsk(player, request)
		end)
		return r
	end
	local clock = 1800000000
	BrainrotsS.now = function()
		return clock
	end
	local function squad(player)
		return curio(player, { op = "state" }).squad
	end

	-- The numbers.
	check("every brainrot has a rate, a run bonus and a size by its rarity", (function()
		local n = 0
		for _, c in CurioList.List do
			if c.family == "meme" then
				n += 1
				if not BrainrotList.Rate[c.rarity] or not BrainrotList.RunBonus[c.rarity] or not BrainrotList.Height[c.rarity] then
					return false
				end
			end
		end
		return n >= 28
	end)())
	check("stars by copies held: 1, 3, 6, 12, 25", BrainrotList.stars(1) == 1 and BrainrotList.stars(2) == 1 and BrainrotList.stars(3) == 2 and BrainrotList.stars(12) == 4 and BrainrotList.stars(25) == 5 and BrainrotList.nextStar(4) == 6 and BrainrotList.nextStar(30) == nil)
	check("each star half again as much", BrainrotList.rate("croissantino", 1) == 80 and BrainrotList.rate("croissantino", 3) == 120 and BrainrotList.rate("croissantino", 6) == 180)
	check("Gold twice, Diamond three times, Rainbow five times", BrainrotList.rate("croissantino", 1, "gold") == 160 and BrainrotList.rate("croissantino", 1, "diamond") == 240 and BrainrotList.rate("croissantino", 1, "rainbow") == 400)
	check("mutations are rare, the rarest rarest", BrainrotList.roll(0.001, clock) == "rainbow" and BrainrotList.roll(0.01, clock) == "diamond" and BrainrotList.roll(0.05, clock) == "gold" and BrainrotList.roll(0.5, clock) == nil)
	check("a relic or a delicacy is no brainrot", BrainrotList.is("truffle") == false and BrainrotList.rate("truffle", 5) == 0 and BrainrotList.is("dragoDorato") == true)
	check("nothing random is sold: the squad's two products are a fixed number of places and a fixed number of hours", ProductConfig.byKey.brainrotPenthouse.Reward.Type == "BrainrotSlots" and ProductConfig.byKey.brainrotFeast.Reward.Type == "BrainrotFeast")

	-- A first brainrot goes straight into the squad, and walks.
	local zed = guest("Zed", 9650)
	local zData = profiles[zed].Data
	CuriosS.give(zed, zData, "croissantino", 1, "tables")
	local st = squad(zed)
	check("a first brainrot goes straight into the squad and walks beside you", st.ids[1] == "croissantino" and st.walk == "croissantino" and zed:GetAttribute("Brainrot") == "croissantino")
	check("three places, and it earns by the hour", st.slots == 3 and st.rate == 80 and st.held == 0)
	clock += 3600
	check("an hour later, an hour's Gilt in the jar", squad(zed).held == 80)
	clock += 3600 * 20
	st = squad(zed)
	check("the jar holds eight hours, no more (even while away)", st.held == 640 and st.cap == 640)
	local g0 = zData.gilt
	local r = curio(zed, { op = "collect" })
	check("collecting pays the whole jar, as it is", r.ok == true and r.gilt == 640 and zData.gilt == g0 + 640)
	r = curio(zed, { op = "collect" })
	check("an empty jar pays nothing and says why", r.ok == false and r.why ~= nil and zData.gilt == g0 + 640)
	r = curio(zed, { op = "collect", gilt = 99999 })
	check("an amount from the screen is refused outright", r.ok == false and zData.gilt == g0 + 640)

	-- Stars: the jar is settled at the old rate first.
	clock += 3600
	CuriosS.give(zed, zData, "croissantino", 2, "tables")
	clock += 3600
	st = squad(zed)
	check("a third copy: two stars, and the hour before it earned at the old rate", st.rate == 120 and st.held == 200)

	-- Places in the squad.
	for _, id in { "baguettone", "pigeonetto", "fromaggio" } do
		CuriosS.give(zed, zData, id, 1, "tables")
	end
	st = squad(zed)
	check("the squad fills to three, then stops", #st.ids == 3 and table.find(st.ids, "fromaggio") == nil)
	r = curio(zed, { op = "squadAdd", id = "fromaggio" })
	check("a full squad says so", r.ok == false and r.full == true)
	r = curio(zed, { op = "squadAdd", id = "moonCheese" })
	check("only a brainrot you hold", r.ok == false)
	r = curio(zed, { op = "squadRemove", id = "pigeonetto" })
	local r2 = curio(zed, { op = "squadAdd", id = "fromaggio" })
	st = squad(zed)
	check("take one out, put another in", r.ok == true and r2.ok == true and table.find(st.ids, "fromaggio") ~= nil and table.find(st.ids, "pigeonetto") == nil)
	-- (Build 94) Inside Steal a Luxe, the Basement or the Executive Suite the brainrot steps aside;
	-- the guest can call it back in for that visit, and only there.
	r = curio(zed, { op = "summon", on = true })
	check("out in the house, there's nothing to call back: it's already beside you", r.ok == false and zed:GetAttribute("CompanionsIn") == nil)
	zed:SetAttribute("Attraction", "luxe")
	r = curio(zed, { op = "summon", on = true })
	check("in Steal a Luxe: called back in, for this visit", r.ok == true and zed:GetAttribute("CompanionsIn") == "luxe")
	r = curio(zed, { op = "summon", on = false })
	check("...and sent away again", r.ok == true and zed:GetAttribute("CompanionsIn") == nil)
	zed:SetAttribute("Attraction", "gala")
	check("in the Grand Ballroom it never steps aside", curio(zed, { op = "summon", on = true }).ok == false)
	zed:SetAttribute("Attraction", nil)
	r = curio(zed, { op = "walk", id = "fromaggio" })
	check("choose who walks with you (every screen draws it)", r.ok == true and zed:GetAttribute("Brainrot") == "fromaggio" and zed:GetAttribute("BrainrotStars") == 1 and zed:GetAttribute("BrainrotRate") == 80)
	r = curio(zed, { op = "walk", id = "pigeonetto" })
	check("only one from your squad", r.ok == false and zed:GetAttribute("Brainrot") == "fromaggio")

	-- Mutations: from finds at the tables only.
	CuriosS.random = { NextNumber = function()
		return 0.001
	end }
	local found = CuriosS.afterRun(zed, zData, 3, 0.9, "salon", false)
	advance(0.2)
	check("a find can come Rainbow, kept with that brainrot", found ~= nil and found.mut == "rainbow" and zData.curios.squad.mut[found.id] == "rainbow")
	check("...and the reveal says so", (function()
		for _, m in zed.inbox do
			if m.op == "found" and m.id == found.id and m.mut == "rainbow" then
				return true
			end
		end
		return false
	end)())
	CuriosS.random = { NextNumber = function()
		return 0.5
	end }

	-- The walking one's bonus at the table.
	local bonus = BrainrotsS.runBonus(zed, zData, 200)
	check("the one walking with you adds its bonus to a banked run's Gilt", bonus ~= nil and bonus.id == "fromaggio" and bonus.gilt > 0 and math.abs(bonus.share - 0.05) < 1e-9)

	-- A trade that takes one away.
	clock += 1800
	CuriosS.take(zData, "fromaggio", 1)
	st = squad(zed)
	check("a brainrot traded away leaves the squad, and another walks", table.find(st.ids, "fromaggio") == nil and st.walk ~= "fromaggio" and st.walk ~= nil)

	-- The two products.
	for _, p in {
		{ Name = "Brainrot Penthouse", ProductId = 5601, PriceInRobux = 199 },
		{ Name = "Brainrot Feast", ProductId = 5602, PriceInRobux = 39 },
	} do
		table.insert(MarketplaceService.devProducts, p)
	end
	run(Catalog.discover)
	local problems = ProductConfig.validate(Grants.names())
	check("both are valid products", problems.brainrotPenthouse == nil and problems.brainrotFeast == nil)
	st = squad(zed)
	check("the screen is told both prices and what a Feast pays now", st.prices.brainrotPenthouse == 199 and st.prices.brainrotFeast == 39 and st.feast == st.rate * 8)
	local uma = guest("Uma", 9651)
	r = curio(uma, { op = "brainrotBuy", key = "brainrotFeast" })
	check("a Feast needs a squad first", r.ok == false)
	local before = #prompts
	r = curio(zed, { op = "brainrotBuy", key = "brainrotFeast" })
	check("a Feast opens Roblox's purchase window", r.ok == true and #prompts == before + 1)
	local rate = BrainrotsS.rate(zData)
	local g1 = zData.gilt
	local result = receipt(zed, 5602, "feast-1", 39)
	check("the Feast pays eight hours of the squad's Gilt at once", result == GRANTED and rate > 0 and zData.gilt == g1 + rate * 8)
	receipt(zed, 5602, "feast-1", 39)
	check("the same receipt twice pays nothing more", zData.gilt == g1 + rate * 8)
	result = receipt(zed, 5601, "penthouse-1", 199)
	st = squad(zed)
	check("the Penthouse: six places, for good", result == GRANTED and st.slots == 6 and st.wing == true)
	r = curio(zed, { op = "brainrotBuy", key = "brainrotPenthouse" })
	check("and it isn't sold twice", r.ok == false)
	r = curio(zed, { op = "brainrotBuy", key = "gems1" })
	check("the squad sells only its own two", r.ok == false)
	r = curio(zed, { op = "squadAdd", id = "pigeonetto" })
	CuriosS.give(zed, zData, "bananino", 1, "tables")
	check("with the Penthouse, a fourth goes in", r.ok == true and #squad(zed).ids == 4)
	-- The Meme Frenzy: double for a quarter of an hour, then back as it was.
	st = squad(zed)
	local held0, rate0 = st.held, st.rate
	BrainrotsS.frenzy(zed)
	st = squad(zed)
	check("a Meme Takeover's Meme Frenzy: the squad earns double for 15 minutes", st.frenzy == 900 and st.frenzyMult == 2 and lastOp(zed, "frenzy") ~= nil)
	clock += 1800
	st = squad(zed)
	check("...a quarter hour at double, then a quarter hour as usual", math.abs(st.held - (held0 + rate0 * 2 * 0.25 + rate0 * 0.25)) <= 1 and st.frenzy == nil, string.format("%s vs %s", tostring(st.held), tostring(held0 + rate0 * 0.75)))
	-- (Build 88) Boosters: each in the squad, once a day, a quarter of an hour of its ability.
	do
		local BR = module("ReplicatedStorage", "Shared", "Brainrots")
		local ids = squad(zed).ids
		local byKind = {}
		for _, id in ids do
			local kind = BR.ability(id)
			byKind[kind] = byKind[kind] or id
		end
		local anyId = ids[1]
		local kind, pct = BR.ability(anyId)
		r = curio(zed, { op = "boost", id = "moonCheese" })
		check("Build 88: only a brainrot you hold, in your squad, can boost you", r.ok == false)
		r = curio(zed, { op = "boost", id = anyId })
		st = squad(zed)
		local listed = false
		for _, b in st.boosts or {} do
			if b.kind == kind and b.id == anyId and b.pct == pct and b.left == BR.BOOST_SECONDS then
				listed = true
			end
		end
		check("...its booster comes on, for 15 minutes at its rarity's strength, and the screen is told", r.ok == true and r.kind == kind and r.pct == pct and listed and st.boosted[anyId] == true)
		r = curio(zed, { op = "boost", id = anyId })
		check("...once a day each", r.ok == false and r.why ~= nil)
		if kind == "feet" then
			check("...Light Feet: the house's pace reads it", zed:GetAttribute("BoostFeet") == 1 + pct / 100)
		elseif kind == "study" then
			check("...Quick Study: XP comes faster", BrainrotsS.boostOf(zData, "study") == pct)
		else
			check("...Full Jar: the jar fills faster for its quarter hour", st.frenzyMult == 1 + pct / 100 and st.frenzy == BR.BOOST_SECONDS)
		end
		clock += BR.BOOST_SECONDS + 1
		st = squad(zed)
		check("...and it ends on time (nothing listed, nothing left on)", #(st.boosts or {}) == 0 and BrainrotsS.boostOf(zData, kind) == 0)
		BrainrotsS.applyBoosts(zed, zData)
		check("...Light Feet comes off the character with it", zed:GetAttribute("BoostFeet") == nil)
		clock += 86400
		r = curio(zed, { op = "boost", id = anyId })
		check("...and the next day it can again", r.ok == true)
		local Speed = module("ReplicatedStorage", "Shared", "Speed")
		zed:SetAttribute("BoostFeet", 1.2)
		check("Build 88: Light Feet quickens the house's pace, never an attraction's", Speed.perkOf(zed) == 1.2 and Speed.resolve(false, nil, Speed.perkOf(zed), nil, nil, nil) > Speed.resolve(false, nil, nil, nil, nil, nil) and Speed.resolve(false, nil, Speed.perkOf(zed), nil, nil, "luxe") == Speed.resolve(false, nil, nil, nil, nil, "luxe"))
		zed:SetAttribute("BoostFeet", nil)
		local every = true
		for _, id in BR.all() do
			local k, p = BR.ability(id)
			if not BR.Abilities[k] or p <= 0 or p > 60 then
				every = false
			end
		end
		check("Build 88: every brainrot has an ability, never stronger than 60%", every)
	end

	-- (Build 112) Christmas mutations in their season; Admin Abuse mutations from the effects; a
	-- mutation goes with its brainrot in a trade, and counts in the Fortune.
	do
		local summer, december = 1751328000, 1796860800
		check("Build 112: out of season a find comes Gold, Diamond or Rainbow, as ever", BrainrotList.roll(0.001, summer) == "rainbow" and BrainrotList.roll(0.01, summer) == "diamond" and BrainrotList.roll(0.05, summer) == "gold" and BrainrotList.roll(0.5, summer) == nil)
		check("...at Christmas it can come Christmas Star, Candy Cane or Frosted too, the rarest rarest", BrainrotList.roll(0.001, december) == "christmasstar" and BrainrotList.roll(0.006, december) == "rainbow" and BrainrotList.roll(0.012, december) == "candycane" and BrainrotList.roll(0.03, december) == "diamond" and BrainrotList.roll(0.05, december) == "frost" and BrainrotList.roll(0.1, december) == "gold" and BrainrotList.roll(0.5, december) == nil)
		check("...a Christmas Star earns seven times as much, a Candy Cane four, Frosted two and a half", BrainrotList.rate("croissantino", 1, "christmasstar") == 560 and BrainrotList.rate("croissantino", 1, "candycane") == 320 and BrainrotList.rate("croissantino", 1, "frost") == 200)
		check("...and a Christmas Star beats even Rainbow", BrainrotList.better("christmasstar", "rainbow") and not BrainrotList.better("frost", "diamond"))
		Config.set("Advent.enabled", false)
		check("...with the Christmas Calendar off, no Christmas mutations", BrainrotList.roll(0.001, december) == "rainbow")
		Config.set("Advent.enabled", true)
		check("...and an Admin Abuse mutation never comes at the tables", (function()
			for k = 0, 1999 do
				local m = BrainrotList.roll(k / 2000, december)
				if m and BrainrotList.Mutations[m].abuse then
					return false
				end
			end
			return true
		end)())
		check("every effect that brings a mutation brings a real one", (function()
			for _, list in BrainrotList.AbuseMutation do
				for _, m in list do
					if not BrainrotList.Mutations[m] then
						return false
					end
				end
			end
			return #BrainrotList.AbuseAny >= 6
		end)())

		local W = H.services.Workspace
		local ivy = guest("Ivy", 9660)
		local iData = profiles[ivy].Data
		CuriosS.give(ivy, iData, "croissantino", 1, "tables")
		CuriosS.give(ivy, iData, "fromaggio", 1, "tables")
		curio(ivy, { op = "squadAdd", id = "fromaggio" })
		CuriosS.random = { NextNumber = function()
			return 0.001
		end }
		check("Build 112: no Admin Abuse and no effect playing: nothing is caught", next(BrainrotsS.abuseTick()) == nil)
		W:SetAttribute("Fx_blackHole", clock)
		local got = BrainrotsS.abuseTick()[ivy]
		check("a black hole overhead: the brainrots walking with a guest can catch Cosmic", got ~= nil and got.croissantino == "cosmic" and got.fromaggio == "cosmic" and iData.curios.squad.mut.croissantino == "cosmic")
		advance(0.2)
		check("...their screen is told, and by what", (function()
			for _, m in ivy.inbox do
				if m.op == "mutated" and m.id == "croissantino" and m.mut == "cosmic" and m.why == "Black hole" then
					return true
				end
			end
			return false
		end)())
		check("...and they earn four and a half times as much", ivy:GetAttribute("BrainrotRate") == BrainrotList.rate(ivy:GetAttribute("Brainrot"), 1, "cosmic"))
		check("...caught once: a mutation is only ever kept when it's better", BrainrotsS.abuseTick()[ivy] == nil)
		W:SetAttribute("Fx_blackHole", nil)
		local jax = guest("Jax", 9661)
		local jData = profiles[jax].Data
		CuriosS.give(jax, jData, "pigeonetto", 1, "tables")
		jax:SetAttribute("Attraction", "luxe")
		W:SetAttribute("Fx_meteor", clock)
		check("put away inside an attraction, a squad catches nothing", BrainrotsS.abuseTick()[jax] == nil)
		jax:SetAttribute("Attraction", nil)
		check("...out in the house, a meteor shower makes it Molten", (BrainrotsS.abuseTick()[jax] or {}).pigeonetto == "molten")
		W:SetAttribute("Fx_meteor", nil)
		local kit = guest("Kit", 9662)
		CuriosS.give(kit, profiles[kit].Data, "teacupo", 1, "tables")
		CuriosS.random = { NextNumber = function()
			return 0.02
		end }
		W:SetAttribute("AbuseUntil", clock + 600)
		check("Admin Abuse with no effect: a smaller chance (not this time)", BrainrotsS.abuseTick()[kit] == nil)
		W:SetAttribute("AbuseMega", true)
		check("...Mega Abuse doubles it", (BrainrotsS.abuseTick()[kit] or {}).teacupo == "bubbly")
		W:SetAttribute("AbuseMega", nil)
		W:SetAttribute("AbuseUntil", clock - 1)
		check("an Admin Abuse that's over gives nothing", next(BrainrotsS.abuseTick()) == nil)
		W:SetAttribute("AbuseUntil", nil)
		CuriosS.random = { NextNumber = function()
			return 0.5
		end }

		-- Worth more: in the Fortune, and in a trade (the mutation goes with its last copy).
		local FortuneS = module("ServerScriptService", "Server", "Fortune")
		local Rules = module("ReplicatedStorage", "Shared", "Fortune")
		local wc = Rules.RarityWorth[CurioList.byId.croissantino.rarity]
		local wf = Rules.RarityWorth[CurioList.byId.fromaggio.rarity]
		check("Build 112: a mutated brainrot counts for its mutation's multiple in the Fortune", FortuneS.parts(iData).collection == math.floor(wc * 4.5) + math.floor(wf * 4.5), FortuneS.parts(iData).collection)
		local TradeS = module("ServerScriptService", "Server", "TradeService")
		local tradeAsk = Remotes.funcs.TradeAsk.OnServerInvoke
		local function trade(player, request)
			advance(0.5)
			local r
			run(function()
				r = tradeAsk(player, request)
			end)
			return r
		end
		trade(ivy, { op = "invite", userId = 9661 })
		trade(jax, { op = "accept", userId = 9660 })
		trade(ivy, { op = "offer", items = { croissantino = 1 } })
		local v = trade(jax, { op = "offer", items = { pigeonetto = 1 } }).version
		trade(ivy, { op = "ready", version = v })
		trade(jax, { op = "ready", version = v })
		advance(TradeS.Settings.countdown + 1)
		trade(ivy, { op = "confirm", version = v })
		local done = trade(jax, { op = "confirm", version = v })
		check("Build 112: a mutated brainrot traded away takes its mutation with it", done ~= nil and done.ok == true and CuriosS.count(jData, "croissantino") == 1 and BrainrotsS.squadOf(jData).mut.croissantino == "cosmic" and BrainrotsS.squadOf(iData).mut.croissantino == nil)
		check("...both ways", CuriosS.count(iData, "pigeonetto") == 1 and BrainrotsS.squadOf(iData).mut.pigeonetto == "molten" and BrainrotsS.squadOf(jData).mut.pigeonetto == nil)
		check("...and the trade says so", (function()
			for _, t in iData.trades or {} do
				for _, line in t.gave or {} do
					if string.find(line, "Cosmic", 1, true) then
						return true
					end
				end
			end
			return false
		end)())
	end
	BrainrotsS.now = function()
		return os.time()
	end
end

---------------------------------------------------------------------------------------------------
-- M3. The Luxe Lucky Boxes (paid random items: odds shown, policy-gated, a guarantee) and AFK mode
---------------------------------------------------------------------------------------------------
do
	local LB = module("ReplicatedStorage", "Shared", "LuckyBoxes")
	local LBS = module("ServerScriptService", "Server", "LuckyBoxes")
	local Policy = module("ServerScriptService", "Server", "Policy")
	local Afk = module("ServerScriptService", "Server", "Afk")
	Afk.start()
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local BrainrotsS = module("ServerScriptService", "Server", "Brainrots")
	local BrainrotList = module("ReplicatedStorage", "Shared", "Brainrots")
	local CurioList = module("ReplicatedStorage", "Shared", "Curios")
	local curioAsk = Remotes.funcs.CurioAsk.OnServerInvoke
	local function curio(player, request)
		advance(0.5)
		local r
		run(function()
			r = curioAsk(player, request)
		end)
		return r
	end

	-- The odds, as shown: every box adds up to 100%, every entry a brainrot found free at the tables.
	for _, id in LB.Order do
		local total, ok = 0, true
		for _, o in LB.odds(id) do
			total += o.chance
			local c = CurioList.byId[o.id]
			ok = ok and o.chance > 0 and c ~= nil and c.family == "meme" and c.source == "tables" and c.rarity == o.rarity and o.rarity ~= "Secret"
		end
		local tiers = 0
		for _, t in LB.Boxes[id].odds do
			tiers += t.chance
		end
		check(id .. ": the odds of every brainrot add up to 100%, no empty result", math.abs(total - 100) < 1e-9 and math.abs(tiers - 100) < 1e-9, total)
		check(id .. ": only brainrots also found free at the tables, never a Secret", ok)
		local m = LB.Boxes[id].mut
		check(id .. ": its mutation odds and plain add up to 1", math.abs(m.gold + m.diamond + m.rainbow + LB.plain(id) - 1) < 1e-9)
		check(id .. ": each chance is shown exactly", (function()
			for _, o in LB.odds(id) do
				if math.abs(tonumber((LB.percent(o.chance):gsub("%%", ""))) - o.chance) > 1e-9 then
					return false
				end
			end
			return true
		end)())
	end
	check("rarer the dearer: each box's worst is better than the last's", LB.rank(LB.Boxes.velvet.odds[1].rarity) > LB.rank(LB.Boxes.gilded.odds[1].rarity) and LB.rank(LB.Boxes.noir.odds[1].rarity) > LB.rank(LB.Boxes.velvet.odds[1].rarity) and LB.Boxes.noir.price > LB.Boxes.velvet.price and LB.Boxes.velvet.price > LB.Boxes.gilded.price)
	check("a chance is shown as itself", LB.percent(15.5) == "15.5%" and LB.percent(10) == "10%" and LB.percent(0.5) == "0.5%" and LB.percent(7.5) == "7.5%")
	local _, low = LB.pick("gilded", 0, 0)
	local _, high = LB.pick("gilded", 0.99999, 0.99999)
	local _, forced = LB.pick("gilded", 0, 0, true)
	check("the pick follows the odds, ends included", low == "Rare" and high == "Mythic")
	check("a guarantee picks only its rarity or better", forced == "Legendary")
	check("the rolls land as the odds say (20,000 opens)", (function()
		local state = 83
		local rng = { NextNumber = function()
			state = (state * 1103515245 + 12345) % 2147483648
			return state / 2147483648
		end }
		local n = 20000
		local got = {}
		for _ = 1, n do
			local _, r = LB.pick("velvet", rng.NextNumber(), rng.NextNumber())
			got[r] = (got[r] or 0) + 1
		end
		for _, t in LB.Boxes.velvet.odds do
			if math.abs((got[t.rarity] or 0) / n * 100 - t.chance) > 1.5 then
				return false
			end
		end
		return true
	end)())

	-- Roblox's policy: sold only once Roblox says paid random items aren't restricted.
	local lookup = Policy.lookup
	local ann = guest("Ann", 9881)
	local ben = guest("Ben", 9882)
	local cal = guest("Cal", 9883)
	Policy.lookup = function(p)
		if p == ann then
			return { ArePaidRandomItemsRestricted = false, IsPaidItemTradingAllowed = true, IsContentSharingAllowed = true }
		elseif p == ben then
			return { ArePaidRandomItemsRestricted = true, IsPaidItemTradingAllowed = false, IsContentSharingAllowed = false }
		end
		error("PolicyService is down")
	end
	run(Policy.refresh, ann)
	run(Policy.refresh, ben)
	run(Policy.refresh, cal)
	advance(0.2)
	check("allowed: Roblox said paid random items aren't restricted", Policy.paidRandomAllowed(ann) == true and ann:GetAttribute("PaidRandomAllowed") == true)
	check("restricted: never sold", Policy.paidRandomAllowed(ben) == false and ben:GetAttribute("PaidRandomAllowed") == false)
	check("no answer from Roblox: not sold (fail safe)", Policy.paidRandomAllowed(cal) == false and cal:GetAttribute("PaidRandomAllowed") ~= true)
	Policy.lookup = lookup

	check("the boxes are no longer Robux products", ProductConfig.byKey.luckyGilded == nil and ProductConfig.byKey.luckyNoir == nil)
	check("a box's Gems are its old Robux price at the Gem Pouch's rate, and its Gilt far dearer", (function()
		for _, id in LB.Order do
			local b = LB.Boxes[id]
			if math.abs(b.gems - b.price * LB.GEMS_PER_ROBUX) > b.gems * 0.02 or b.gilt < b.gems * 200 then
				return false
			end
		end
		return LB.Boxes.gilded.gems < LB.Boxes.velvet.gems and LB.Boxes.velvet.gems < LB.Boxes.noir.gems
	end)())

	local aData = profiles[ann].Data
	local bData = profiles[ben].Data
	bData.gems = 5000
	local st = curio(ben, { op = "luckyState" })
	check("a restricted guest is told why, and where else brainrots come from", st.ok == true and st.allowed == false and type(st.why) == "string" and st.why:find("Cabinet") ~= nil)
	local r = curio(ben, { op = "luckyOpen", id = "gilded", key = "gems" })
	check("...and can't open a box, even holding the Gems", r.ok == false and r.closed == true and bData.gems == 5000)

	aData.gems = 0
	aData.gilt = 0
	st = curio(ann, { op = "luckyState" })
	check("the showroom shows each box's Gems and Gilt, its odds, its guarantee and the purse", st.allowed == true and #st.boxes == 3 and st.boxes[1].gems == 100 and st.boxes[3].gems == 565 and st.boxes[1].gilt == 234500 and #st.boxes[1].odds == #LB.odds("gilded") and st.boxes[1].pity.at == 20 and st.boxes[1].pity.left == 20 and st.gems == 0)
	r = curio(ann, { op = "luckyOpen", id = "gilded", key = "gems" })
	check("too few Gems: Insufficient Gems, nothing opened", r.ok == false and r.why == "Insufficient Gems" and r.short == 100 and (aData.luckyBoxes == nil or (aData.luckyBoxes.opened.gilded or 0) == 0))
	r = curio(ann, { op = "luckyOpen", id = "diamonds", key = "gems" })
	check("a box that isn't one is refused", r.ok == false)
	aData.gems = 3000
	r = curio(ann, { op = "luckyOpen", id = "gilded", key = "robux" })
	check("...and so is any way to pay but Gems or Gilt", r.ok == false and aData.gems == 3000)

	-- Opening: the server's roll, the box's own price.
	local seq, at = {}, 0
	local realRandom = LBS.random
	LBS.random = { NextNumber = function()
		at += 1
		return seq[((at - 1) % #seq) + 1]
	end }
	seq = { 0.99, 0.99, 0.0001 } -- Mythic, the last of them, Rainbow
	r = curio(ann, { op = "luckyOpen", id = "gilded", key = "gems" })
	local mythics = LB.pool("Mythic")
	check("a box for Gems: its price taken, one brainrot given, the one the roll says", r.ok == true and aData.gems == 2900 and r.gems == 2900 and r.result.id == mythics[#mythics] and CuriosS.count(aData, mythics[#mythics]) == 1)
	check("...told with its rarity, mutation and that it's new", r.result.rarity == "Mythic" and r.result.mut == "rainbow" and r.result.new == true and r.result.pay == "gems" and r.result.price == 100)
	check("...its mutation kept with that brainrot", aData.curios.squad.mut[mythics[#mythics]] == "rainbow")
	r = curio(ann, { op = "luckyOpen", id = "gilded", key = "gems" })
	check("one box at a time", r.ok == false and aData.gems == 2900)
	check("a Mythic resets the Gilded box's guarantee", aData.luckyBoxes.since.gilded == 0)

	-- The guarantee: 19 opens without a Legendary, then the 20th is one.
	seq = { 0, 0, 0.99 } -- Rare, the first of them, plain
	aData.gems = 100 * 19
	for _ = 1, 19 do
		advance(1.2)
		curio(ann, { op = "luckyOpen", id = "gilded", key = "gems" })
	end
	st = curio(ann, { op = "luckyState" })
	check("the counter: 19 opens without a Legendary, so the next one is", aData.luckyBoxes.since.gilded == 19 and st.boxes[1].pity.left == 1 and aData.gems == 0)
	-- That one for Gilt (far dearer).
	aData.gilt = 24999
	advance(1.2)
	r = curio(ann, { op = "luckyOpen", id = "gilded", key = "gilt" })
	check("too little Gilt: Insufficient Gilt", r.ok == false and r.why == "Insufficient Gilt" and aData.gilt == 24999)
	aData.gilt = 239500 -- (Build 117: the box is 234,500 Gilt, 7.5 times the 31,500 of Build 110)
	advance(1.2)
	r = curio(ann, { op = "luckyOpen", id = "gilded", key = "gilt" })
	local got = r
	check("for Gilt: its Gilt taken, and the guarantee kept: a Legendary or better", r.ok == true and aData.gilt == 5000 and r.result.forced == true and LB.rank(r.result.rarity) >= LB.rank("Legendary") and aData.luckyBoxes.since.gilded == 0)
	check("every open gave a brainrot", aData.luckyBoxes.opened.gilded == 21 and #aData.luckyBoxes.log <= 8)
	-- An open that fails gives the price back.
	local open = LBS.open
	LBS.open = function()
		error("a broken box")
	end
	aData.gems = 500
	advance(1.2)
	r = curio(ann, { op = "luckyOpen", id = "velvet", key = "gems" })
	check("a box that won't open takes nothing", r.ok == false and aData.gems == 500)
	LBS.open = open
	st = curio(ann, { op = "luckyState" })
	check("the showroom lists this server's latest real opens", #st.lately == 5 and st.lately[1].name == ann.DisplayName and st.lately[1].id == got.result.id)
	check("a Mythic was told to the others here who may open boxes, never to a restricted guest", (function()
		for _, g in { ben, cal } do
			for _, m in g.inbox do
				if m.op == "luckyPull" then
					return false
				end
			end
		end
		return true
	end)())
	st = curio(ben, { op = "luckyState" })
	check("...and a restricted guest isn't shown the boxes or their opens", #st.lately == 0 and #st.boxes == 0)
	LBS.random = realRandom

	-- AFK mode: out of the game the squad earns a fifth of its rate, for at most twelve hours.
	local clock = 1900000000
	BrainrotsS.now = function()
		return clock
	end
	local dee = guest("Dee", 9884)
	local dData = profiles[dee].Data
	CuriosS.give(dee, dData, "croissantino", 1, "tables")
	BrainrotsS.settle(dData)
	local rate = BrainrotsS.rate(dData)
	local s = BrainrotsS.squadOf(dData)
	check("a brainrot in the squad earns", rate == 80 and #s.ids == 1)
	clock += 3600
	BrainrotsS.settle(dData)
	check("in the game, idle or not: the full rate", math.abs(s.held - 80) < 1e-6, s.held)
	-- They leave (last seen now) and come back ten hours later.
	BrainrotsS.forget(dData)
	clock += 10 * 3600
	BrainrotsS.settle(dData)
	local away = BrainrotsS.away(dData)
	check("away ten hours: a fifth of the rate (160 Gilt), told as AFK mode's", math.abs(s.held - (80 + 160)) < 1e-6 and away ~= nil and math.abs(away.gilt - 160) < 1e-6 and away.seconds == 36000, s.held)
	-- Away two days: twelve hours' worth at most.
	BrainrotsS.forget(dData)
	clock += 48 * 3600
	BrainrotsS.settle(dData)
	check("away two days: twelve hours' worth at most (192 Gilt)", math.abs(s.held - (240 + 192)) < 1e-6, s.held)
	-- The minute it was last seen is what counts: in the game until then, away since.
	clock += 1800
	s.seen = clock -- (the once-a-minute mark while they're here)
	clock += 1800
	BrainrotsS.settle(dData) -- (still here: all in the game)
	local held1 = s.held
	check("still in the game: the full rate", math.abs(held1 - (432 + 80)) < 1e-6, held1)
	BrainrotsS.forget(dData)
	clock += 3600
	BrainrotsS.settle(dData)
	check("an hour away: a fifth of an hour's rate", math.abs(s.held - (held1 + 16)) < 1e-6, s.held)
	check("what AFK mode earns is small next to playing", BrainrotList.offlineRate(1000) == 200 and BrainrotList.OFFLINE_SHARE <= 0.25)
	BrainrotsS.now = function()
		return os.time()
	end

	-- The rejoin that keeps an AFK guest's place: only themselves, at most every few minutes.
	local teleported = {}
	local canTeleport, teleport = Afk.canTeleport, Afk.teleport
	Afk.canTeleport = function()
		return true
	end
	Afk.teleport = function(p)
		table.insert(teleported, p)
		return true, nil
	end
	r = curio(dee, { op = "afkRejoin" })
	check("an AFK guest is rejoined to keep their place", r.ok == true and #teleported == 1 and teleported[1] == dee)
	r = curio(dee, { op = "afkRejoin" })
	check("...at most every few minutes", r.ok == false and #teleported == 1)
	Config.data.Afk.rejoin = false
	r = curio(ann, { op = "afkRejoin" })
	check("...and never when it's switched off", r.ok == false and #teleported == 1)
	Config.data.Afk.rejoin = true
	Afk.canTeleport = function()
		return false
	end
	r = curio(ann, { op = "afkRejoin" })
	check("...nor in Studio", r.ok == false and #teleported == 1)
	Afk.canTeleport, Afk.teleport = canTeleport, teleport
end

---------------------------------------------------------------------------------------------------
-- M4. (Build 128) The squad as a real income: its scale, places bought with Gilt, and the rewards
-- that pay hours of a guest's own earning (Robux Gilt purses, commissions)
---------------------------------------------------------------------------------------------------
Config.data.Brainrots.rateScale = SQUAD_SCALE
do
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local BrainrotsS = module("ServerScriptService", "Server", "Brainrots")
	local BrainrotList = module("ReplicatedStorage", "Shared", "Brainrots")
	local IncomeS = module("ServerScriptService", "Server", "Income")
	local IncomeRules = module("ReplicatedStorage", "Shared", "Income")
	local CollectionS = module("ServerScriptService", "Server", "Collection")
	local ShopS = module("ServerScriptService", "Server", "Shop")
	local curioAsk = Remotes.funcs.CurioAsk.OnServerInvoke
	local function curio(player, request)
		advance(0.5)
		local r
		run(function()
			r = curioAsk(player, request)
		end)
		return r
	end
	IncomeS.squad = function(d)
		return BrainrotsS.rate(d)
	end

	check("Build 128: every brainrot earns twenty times its base figure (Config Brainrots.rateScale)", SQUAD_SCALE == 20 and BrainrotList.rateScale() == 20 and BrainrotList.rate("croissantino", 1) == 80 * 20 and BrainrotList.rate("croissantino", 3, "gold") == 80 * 1.5 * 2 * 20)
	local prices = BrainrotList.placePrices()
	check("six places to buy with Gilt, each dearer than the last", #prices == 6 and prices[1] == 400000 and (function()
		for i = 2, #prices do
			if prices[i] <= prices[i - 1] then
				return false
			end
		end
		return true
	end)())

	local pia = guest("Pia", 9820)
	local pd = profiles[pia].Data
	CuriosS.give(pia, pd, "croissantino", 1, "tables")
	local st = curio(pia, { op = "state" }).squad
	check("the squad's state says the next place's price", st.slots == 3 and st.places == 0 and st.placeNext == prices[1] and st.placeMax == 6 and st.rate == 80 * 20)
	pd.gilt = prices[1] - 1
	local r = curio(pia, { op = "placeBuy" })
	check("a place costs exactly its price: one Gilt short and it says how much more", r.ok == false and r.short == 1 and pd.gilt == prices[1] - 1 and BrainrotsS.slots(pd) == 3)
	pd.gilt = prices[1] + prices[2] + 5
	r = curio(pia, { op = "placeBuy" })
	check("bought: a fourth place, the price taken and nothing more", r.ok == true and r.slots == 4 and pd.gilt == prices[2] + 5 and BrainrotsS.slots(pd) == 4)
	r = curio(pia, { op = "placeBuy" })
	st = curio(pia, { op = "state" }).squad
	check("...and the next, dearer: five places, and the third price next", r.ok == true and pd.gilt == 5 and st.slots == 5 and st.placeNext == prices[3])
	pd.gilt = 0
	r = curio(pia, { op = "placeBuy", price = 1, places = 6 })
	check("a screen can't name its own price or count", r.ok == false and BrainrotsS.slots(pd) == 5)
	BrainrotsS.squadOf(pd).wing = true
	check("the Penthouse's three on top of the places bought: eight", BrainrotsS.slots(pd) == 8)
	BrainrotsS.squadOf(pd).places = 99
	check("a record holding too many is kept to the six there are", BrainrotsS.slots(pd) == 12 and BrainrotsS.squadOf(pd).places == 6)
	pd.gilt = 10 ^ 12
	r = curio(pia, { op = "placeBuy" })
	check("every place bought: no more to buy, nothing taken", r.ok == false and pd.gilt == 10 ^ 12 and curio(pia, { op = "state" }).squad.placeNext == nil)

	-- A guest's own earning: their squad, and their play, measured in spells.
	check("a spell that earned nothing leaves the measure as it was", IncomeRules.blend(1000, 0, 300) == 1000)
	check("the first spell that earned sets it: 10,000 in five minutes is 120,000 an hour", IncomeRules.blend(0, 10000, 300) == 120000)
	check("later spells move it a quarter of the way", IncomeRules.blend(120000, 0 + 5000, 300) == 120000 + (60000 - 120000) * 0.25)
	check("tidy figures: to the hundred, and to the thousand from 100,000", IncomeRules.tidy(12345) == 12300 and IncomeRules.tidy(1234567) == 1235000)
	local quinn = guest("Quinn", 9821)
	local qd = profiles[quinn].Data
	check("a new guest earns nothing an hour yet", IncomeS.hourly(qd) == 0)
	CuriosS.give(quinn, qd, "croissantino", 1, "tables")
	;(qd :: any).income = { play = 300000 }
	check("their earning: the squad's rate and their play's", IncomeS.hourly(qd) == 80 * 20 + 300000)

	-- Robux Gilt purses: hours of your own earning, if more; shown exactly, never less when paid.
	local floor1 = ProductConfig.byKey.giltPurse1.Reward.Amount
	local fresh = guest("Rue", 9822)
	check("a new guest's purse is its own figure", ShopS.purseAmount(fresh, profiles[fresh].Data, "giltPurse1") == floor1)
	local owed = IncomeRules.tidy((80 * 20 + 300000) * 4)
	check("a richer guest's Chest is four hours of their earning", ShopS.purseAmount(quinn, qd, "giltPurse2") == owed)
	local savedProducts = MarketplaceService.devProducts
	MarketplaceService.devProducts = { { Name = "Gilt Purse", ProductId = 5006, PriceInRobux = 49 } }
	run(module("ServerScriptService", "Server", "Purchases", "Catalog").discover)
	local offers = ShopS.offers(quinn, qd)
	MarketplaceService.devProducts = savedProducts
	run(module("ServerScriptService", "Server", "Purchases", "Catalog").discover)
	local shown
	for _, o in offers do
		if o.key == "giltPurse1" then
			shown = o
		end
	end
	local owed1 = IncomeRules.tidy(80 * 20 + 300000)
	check("...and the Boutique says a purse's figure before buying", shown ~= nil and shown.gilt == owed1 and string.find(shown.line, "an hour of your own earning", 1, true) ~= nil, shown and shown.line)
	;(qd :: any).income = { play = 0 }
	check("their earning fell since: the purse still pays what they were shown", ShopS.purseAmount(quinn, qd, "giltPurse2") == owed)

	-- Commissions pay hours of your own earning, if that's more than their Gilt.
	;(qd :: any).income = { play = 1000000 }
	local list = CollectionS.commissions(qd)
	check("the Evening Commission shows half an hour of a rich guest's earning", list[1].gilt == IncomeRules.tidy((1000000 + 80 * 20) * 0.5) and list[4].gilt == IncomeRules.tidy((1000000 + 80 * 20) * 3))
	local rueList = CollectionS.commissions(profiles[fresh].Data)
	check("...and a new guest's its own Gilt", rueList[1].gilt >= 150 and rueList[1].gilt < 100000)
end

---------------------------------------------------------------------------------------------------
-- M5. (Build 129) Gifts for time played, three Evening Commissions and their bonus, the streak's
-- gifts at the house's scale and a broken streak kept for Gems
---------------------------------------------------------------------------------------------------
do
	local PlayGiftsS = module("ServerScriptService", "Server", "PlayGifts")
	local Ladder = module("ReplicatedStorage", "Shared", "PlayGifts")
	local IncomeS = module("ServerScriptService", "Server", "Income")
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local BrainrotsS = module("ServerScriptService", "Server", "Brainrots")
	local LuckyS = module("ServerScriptService", "Server", "LuckyBoxes")
	local CollectionS = module("ServerScriptService", "Server", "Collection")
	local CommissionList = module("ReplicatedStorage", "Shared", "Commissions")
	local StreakS = module("ServerScriptService", "Server", "Streak")
	local clock = 1800000000 + 3600
	PlayGiftsS.now = function()
		return clock
	end
	local xpGiven = 0
	PlayGiftsS.addXp = function(_p, xp)
		xpGiven += xp
		return xp
	end
	PlayGiftsS.overtime = function(player, data, mult, seconds)
		return BrainrotsS.overtime(player, data, mult, seconds, seconds * 4) ~= nil
	end
	PlayGiftsS.openBox = function(player, data, box)
		return LuckyS.open(player, data, box)
	end
	IncomeS.squad = function(d)
		return BrainrotsS.rate(d)
	end

	check("Build 129: eleven gifts, a minute to two hours, each later than the last", Ladder.COUNT == 11 and Ladder.Ladder[1].at == 1 and Ladder.LAST == 120 and (function()
		for i = 2, Ladder.COUNT do
			if Ladder.Ladder[i].at <= Ladder.Ladder[i - 1].at then
				return false
			end
		end
		return true
	end)())
	local tess = guest("Tess", 9830)
	local td = profiles[tess].Data
	CuriosS.give(tess, td, "croissantino", 1, "tables")
	local r = PlayGiftsS.claim(tess, td, 1)
	check("nothing opens before its minute, and it says how long", r.ok == false and r.wait == 60)
	-- The server counts the time itself, a tick at a time.
	PlayGiftsS.count(tess)
	for _ = 1, 12 do
		clock += 5
		PlayGiftsS.count(tess)
	end
	check("a minute counted, from the server's own clock", PlayGiftsS.pageOf(td).seconds == 60 and tess:GetAttribute("PlayGiftSeconds") == 60)
	clock += 3600
	PlayGiftsS.count(tess)
	check("a long stall counts as a tick or so, never an hour", PlayGiftsS.pageOf(td).seconds == 75)
	local before = td.gilt
	r = PlayGiftsS.claim(tess, td, 1)
	check("the first gift: its Gilt (a new guest's floor)", r.ok == true and r.gilt == 20000 and td.gilt == before + 20000 and tess:GetAttribute("PlayGiftTaken") == "1")
	r = PlayGiftsS.claim(tess, td, 1)
	check("...once a day", r.ok == false and td.gilt == before + 20000)
	r = PlayGiftsS.claim(tess, td, 3)
	check("a later one stays shut till its minute", r.ok == false)
	PlayGiftsS.pageOf(td).seconds = 3 * 60
	r = PlayGiftsS.claim(tess, td, 2)
	check("three minutes: the XP", r.ok == true and r.xp == 150 and xpGiven == 150)
	;(td :: any).income = { play = 600000 }
	PlayGiftsS.pageOf(td).seconds = 6 * 60
	local st = PlayGiftsS.state(tess, td)
	local owed = math.max(50000, module("ReplicatedStorage", "Shared", "Income").tidy((600000 + BrainrotsS.rate(td)) * 20 / 60))
	check("a richer guest's purse is twenty minutes of their own earning, shown before it's opened", st.gifts[3].gilt == owed and st.gifts[1].taken == true and st.seconds == 360)
	before = td.gilt
	r = PlayGiftsS.claim(tess, td, 3)
	check("...and paid exactly that", r.ok == true and r.gilt == owed and td.gilt == before + owed)
	PlayGiftsS.pageOf(td).seconds = 10 * 60
	r = PlayGiftsS.claim(tess, td, 4)
	check("ten minutes: Squad Overtime, twice as much for ten minutes", r.ok == true and r.kind == "overtime" and r.mult == 2 and BrainrotsS.squadOf(td).boostMult == 2)
	check("...and, once ever, the house asks to be favourited", r.favourite == true and td.flags.favouriteAsked == true)
	PlayGiftsS.pageOf(td).seconds = 20 * 60
	PlayGiftsS.claim(tess, td, 5)
	local held = 0
	for _, n in td.curios.items do
		held += n
	end
	r = PlayGiftsS.claim(tess, td, 6)
	local after = 0
	for _, n in td.curios.items do
		after += n
	end
	check("twenty minutes: a Gilded Box opened free, a brainrot Rare or better", r.ok == true and r.result ~= nil and after == held + 1 and table.find({ "Rare", "Epic", "Legendary", "Mythic" }, r.result.rarity) ~= nil)
	check("the favourite is never asked again", r.favourite == nil)

	-- A new day starts the ladder again.
	clock += 86400
	PlayGiftsS.count(tess)
	check("midnight: a new day, nothing taken, the minutes from nought", PlayGiftsS.pageOf(td).seconds < 30 and next(PlayGiftsS.pageOf(td).taken) == nil)

	-- The shortcut: every gift left today opens now (each still opened by hand).
	local savedProducts = MarketplaceService.devProducts
	MarketplaceService.devProducts = { { Name = "Open Every Gift Now", ProductId = 5129, PriceInRobux = 99 } }
	run(Catalog.discover)
	st = PlayGiftsS.state(tess, td)
	check("the shortcut is offered while gifts are left, at Roblox's price", st.allPrice == 99)
	r = receipt(tess, 5129, "PG-1", 99)
	check("bought: every minute of today's ladder counted", r == GRANTED and PlayGiftsS.pageOf(td).seconds >= 120 * 60 and Ladder.waiting(PlayGiftsS.takenOf(PlayGiftsS.pageOf(td)), PlayGiftsS.pageOf(td).seconds) == 11)
	st = PlayGiftsS.state(tess, td)
	check("...so it isn't offered again today", st.allPrice == nil)
	MarketplaceService.devProducts = savedProducts
	run(Catalog.discover)

	-- Three Evening Commissions a day, each a different kind, and a bonus for all three.
	local evenings = CommissionList.evenings()
	check("three Evening Commissions, each a different kind of goal, the first the one there always was", #evenings == 3 and evenings[1].id == CommissionList.evening().id and evenings[1].kind ~= evenings[2].kind and evenings[2].kind ~= evenings[3].kind and evenings[1].kind ~= evenings[3].kind)
	local uma = guest("Uma", 9831)
	local ud = profiles[uma].Data
	;(ud :: any).income = { play = 2000000 }
	local list = CollectionS.commissions(ud)
	check("all three listed, then the week's and the season's", #list == 5 and list[1].label == "This evening · 1 of 3" and list[3].label == "This evening · 3 of 3" and list[4].label == "This week")
	before = ud.gilt
	for i = 1, 2 do
		local g = evenings[i]
		CollectionS.event(uma, g.kind, g.room, g.case, g.target)
	end
	local twoPaid = ud.gilt - before
	check("two done: each paid half an hour of her earning (at least)", twoPaid >= 2 * 1000000 and ud.commissions.trioDay == -1)
	CollectionS.event(uma, evenings[3].kind, evenings[3].room, evenings[3].case, evenings[3].target)
	local trio = ud.gilt - before - twoPaid
	check("the third: its own Gilt and the bonus, an hour of her earning more", trio >= 1000000 + 2000000 and ud.commissions.trioDay == CommissionList.day())

	-- The streak: gifts at the house's scale, and a broken one kept for Gems.
	local sclock = 1800000000
	StreakS.now = function()
		return sclock
	end
	local vic = guest("Vic", 9832)
	local vd = profiles[vic].Data
	;(vd :: any).income = { play = 1000000 }
	;(vd :: any).streak = { day = sclock // 86400 - 1, count = 2, best = 2 }
	before = vd.gilt
	StreakS.arrive(vic, vd)
	check("three days in a row: the gift is an hour of his earning now, not 200 Gilt", vd.streak.count == 3 and vd.gilt - before == 1000000)
	sclock += 3 * 86400
	StreakS.arrive(vic, vd)
	check("a day missed: it starts again at one, and the three days can be kept today", vd.streak.count == 1 and vd.streak.lost ~= nil and vd.streak.lost.count == 3)
	local m = lastOp(vic, "streak")
	check("...his screen is told what keeping it costs", m ~= nil and m.lost == 3 and m.restore == StreakS.restorePrice(3) and m.restore == 16)
	vd.gems = 15
	r = StreakS.restore(vic)
	check("a Gem short: kept as it is, and it says so", r.ok == false and r.short == 1 and vd.gems == 15 and vd.streak.count == 1)
	vd.gems = 20
	r = StreakS.restore(vic)
	check("kept: four days in a row, the Gems taken", r.ok == true and vd.streak.count == 4 and vd.gems == 4 and vd.streak.lost == nil and vic:GetAttribute("Streak") == 4)
	r = StreakS.restore(vic)
	check("...once", r.ok == false and vd.gems == 4)
	sclock += 3 * 86400
	StreakS.arrive(vic, vd)
	sclock += 86400
	StreakS.arrive(vic, vd)
	vd.gems = 100
	r = StreakS.restore(vic)
	check("only on the day it broke: the next day it's gone", r.ok == false and vd.gems == 100)
	check("the price grows with the streak, between 10 and 99 Gems", StreakS.restorePrice(2) == 14 and StreakS.restorePrice(200) == 99)
end

---------------------------------------------------------------------------------------------------
-- M6. (Build 130) Ascension: Gilt spent for a lasting multiplier (play Gilt outside the boost cap,
-- and the squad), and the Brainrot Index's share on the squad
---------------------------------------------------------------------------------------------------
do
	local Asc = module("ReplicatedStorage", "Shared", "Ascension")
	local AscS = module("ServerScriptService", "Server", "Ascension")
	local GiltS = module("ServerScriptService", "Server", "Gilt")
	local BrainrotsS = module("ServerScriptService", "Server", "Brainrots")
	local BrainrotList = module("ReplicatedStorage", "Shared", "Brainrots")
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local FortuneRules = module("ReplicatedStorage", "Shared", "Fortune")
	GiltS.ascension = function(p)
		local d = profiles[p] and profiles[p].Data
		return if d then AscS.mult(d) else 1
	end
	BrainrotsS.multiplier = AscS.squadMult

	check("Build 130: twenty levels, each 2.5 times the last, from 5M", Asc.price(1) == 5000000 and Asc.price(2) == 12500000 and Asc.price(3) == 31300000 and Asc.price(20) ~= nil and Asc.price(21) == nil and Asc.price(0) == nil)
	check("...each adds a quarter to everything earned", Asc.mult(0) == 1 and Asc.mult(4) == 2 and Asc.mult(20) == 6 and Asc.mult(99) == 6 and Asc.multText(1.25) == "×1.25" and Asc.multText(2) == "×2")
	local all = #BrainrotList.all()
	local steps = Asc.index()
	check("the Index: steps up to double for the whole set", steps[#steps].at == all and steps[#steps].bonus == 1 and Asc.indexBonus(2) == 0 and Asc.indexBonus(3) == 0.05 and Asc.indexBonus(all) == 1 and Asc.nextIndex(all) == nil and Asc.nextIndex(4).at == 6)

	local wyn = guest("Wyn", 9840)
	local wd = profiles[wyn].Data
	CuriosS.give(wyn, wd, "croissantino", 1, "tables")
	local baseRate = BrainrotsS.rate(wd)
	local q0 = GiltS.quote(wyn, wd, 1000)
	wd.gilt = 4999999
	local r = AscS.ascend(wyn, wd)
	check("a Gilt short: nothing taken, and it says how much more", r.ok == false and r.short == 1 and wd.gilt == 4999999 and AscS.level(wd) == 0)
	wd.gilt = 5000000
	r = AscS.ask(wyn, { op = "ascend", price = 1 })
	check("ascended: the server's price taken (a screen's figure ignored), a level up", r.ok == true and r.level == 1 and r.price == 5000000 and wd.gilt == 0 and AscS.level(wd) == 1)
	check("...on the guest for their screen and nameplate: the level and the next price", wyn:GetAttribute("Ascension") == 1 and wyn:GetAttribute("AscendNext") == 12500000)
	local q1 = GiltS.quote(wyn, wd, 1000)
	check("Gilt from play is a quarter more", q1 == math.floor(q0 * 1.25 + 0.5), q0, q1)
	GiltS.publish(wyn, wd)
	check("...and a screen's quote agrees with the server's", FortuneRules.quoteFor(wyn, 1000) == q1 and wyn:GetAttribute("GiltAscend") == 1.25)
	check("the squad earns a quarter more too", BrainrotsS.rate(wd) == math.floor(baseRate * 1.25 + 0.5), baseRate, BrainrotsS.rate(wd))
	-- The soft cap rises with it: a guest past the day's cap still earns their multiple.
	wd.giltDay = { day = math.floor(os.time() / 86400), earned = 10 ^ 12 }
	local wyx = guest("Wyx", 9841)
	local xd = profiles[wyx].Data
	xd.giltDay = { day = math.floor(os.time() / 86400), earned = 10 ^ 12 }
	check("past the soft cap, still a quarter more than a guest who hasn't ascended", GiltS.quote(wyn, wd, 1000) >= math.floor(GiltS.quote(wyx, xd, 1000) * 1.25) - 1)
	-- The Index: three different brainrots, a twentieth more for the squad.
	local ids = BrainrotList.all()
	CuriosS.give(wyn, wd, ids[#ids], 1, "tables")
	CuriosS.give(wyn, wd, ids[#ids - 1], 1, "tables")
	if AscS.found(wd) < 3 then
		CuriosS.give(wyn, wd, ids[#ids - 2], 1, "tables")
	end
	check("three different brainrots: the Index adds a twentieth to the squad, on top", AscS.found(wd) >= 3 and math.abs(AscS.squadMult(wd) - 1.25 * 1.05) < 1e-9)
	local st = AscS.state(wyn, wd)
	check("its card: where they stand, the next level and the Index", st.level == 1 and st.mult == 1.25 and st.nextMult == 1.5 and st.price == 12500000 and st.found == AscS.found(wd) and st.all == all and st.indexBonus == 0.05 and st.nextIndex.at == 6)
	-- Saved data put right; the top.
	;(wd :: any).ascension = { level = "lots" }
	check("a bad saved level reads as none", AscS.level(wd) == 0)
	;(wd :: any).ascension = { level = 99 }
	wd.gilt = 10 ^ 15
	r = AscS.ascend(wyn, wd)
	check("at the top: nothing higher, nothing taken", AscS.level(wd) == 20 and r.ok == false and wd.gilt == 10 ^ 15 and AscS.state(wyn, wd).price == nil)
	GiltS.ascension = function()
		return 1
	end
	BrainrotsS.multiplier = function()
		return 1
	end
end

---------------------------------------------------------------------------------------------------
-- M7. (Build 131) The Gilded Wheel (odds on it, a free spin a day, one for the Commissions, a pack
-- only where paid random items are allowed) and the Butler (the jar emptied while you play)
---------------------------------------------------------------------------------------------------
do
	local Rules = module("ReplicatedStorage", "Shared", "Wheel")
	local WheelS = module("ServerScriptService", "Server", "Wheel")
	local BrainrotsS = module("ServerScriptService", "Server", "Brainrots")
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local StoreW = purchases("Store")
	check("Build 131: the wheel's chances add up to a hundred, the jackpot two in a hundred", Rules.total() == 100 and Rules.chance(8) == 2 and Rules.Prizes[8].jackpot == true)
	check("...and land where they say", Rules.pick(0) == 1 and Rules.pick(0.2599) == 1 and Rules.pick(0.26) == 2 and Rules.pick(0.85) == 6 and Rules.pick(0.9999) == 8)
	local clock = 1800000000 + 7200
	WheelS.now = function()
		return clock
	end
	WheelS.GAP = 0
	WheelS.allowed = function()
		return false
	end
	local roll = 0
	WheelS.random = { NextNumber = function()
		return roll
	end }
	local xan = guest("Xan", 9850)
	local xd = profiles[xan].Data
	local st = WheelS.state(xan, xd)
	check("a new day: one free spin, every prize with its chance and this guest's own Gilt figure", st.spins == 1 and st.free == true and #st.prizes == 8 and st.prizes[1].chance == 26 and st.prizes[1].gilt == 20000 and st.prizes[8].gilt == 1000000)
	check("...no pack offered where paid random items aren't allowed", st.packPrice == nil)
	local before = xd.gilt
	local r = WheelS.spin(xan, xd)
	check("spun: the server's roll, paid before the screen turns", r.ok == true and r.i == 1 and r.gilt == 20000 and xd.gilt == before + 20000 and r.free == true and r.spins == 0 and xan:GetAttribute("WheelSpins") == 0)
	r = WheelS.spin(xan, xd)
	check("...once a day, and it says when more come", r.ok == false and r.none == true and xd.gilt == before + 20000)
	check("all three Evening Commissions: a spin, once a day", WheelS.earn(xan, xd, "commissions") == true and WheelS.earn(xan, xd, "commissions") == false and WheelS.available(xd) == 1)
	roll = 0.85
	r = WheelS.spin(xan, xd)
	check("a Gilded Box won: opened free, a brainrot", r.ok == true and r.kind == "box" and r.result ~= nil and r.free == false and WheelS.available(xd) == 0)
	clock += 86400
	check("the next day: a free spin again", WheelS.available(xd) == 1 and select(2, WheelS.available(xd)) == true)
	-- The pack.
	r = WheelS.ask(xan, { op = "wheelBuy" })
	check("the pack refused where paid random items aren't allowed", r.ok == false)
	local ok = StoreW.eligibility.wheelSpins5(xan, xd)
	check("...refused by the store too", ok == false)
	WheelS.allowed = function()
		return true
	end
	local savedProducts = MarketplaceService.devProducts
	MarketplaceService.devProducts = { { Name = "Five Wheel Spins", ProductId = 5131, PriceInRobux = 99 }, { Name = "The Butler", ProductId = 5132, PriceInRobux = 199 } }
	run(Catalog.discover)
	st = WheelS.state(xan, xd)
	check("allowed: the pack at Roblox's price", st.packPrice == 99 and st.pack == 5)
	r = receipt(xan, 5131, "WH-1", 99)
	check("bought: five spins kept until spun, with today's free one", r == GRANTED and WheelS.available(xd) == 6)
	-- The Butler.
	CuriosS.give(xan, xd, "croissantino", 1, "tables")
	r = receipt(xan, 5132, "BU-1", 199)
	check("the Butler: yours for good", r == GRANTED and xd.butler == true and StoreW.eligibility.butler(xan, xd) == false)
	local squad = CuriosS.bag(xd).squad
	squad.held = 5000.5
	before = xd.gilt
	local paid = BrainrotsS.butler(xan, xd)
	check("its minute: the jar's whole Gilt paid in, the fraction kept", paid >= 5000 and xd.gilt == before + paid and squad.held < 1)
	check("...an empty jar pays nothing", BrainrotsS.butler(xan, xd) == 0)
	local credits = (xd.credits and xd.credits.tier199) or 0
	r = receipt(xan, 5132, "BU-2", 199)
	check("bought twice: the second becomes Boutique credit", r == GRANTED and ((xd.credits and xd.credits.tier199) or 0) == credits + 1)
	-- (Build 132) Roblox's filter hid "Five Wheel Spins" in Creator Hub: the pack is made as
	-- "Gilded Wheel Pack", the old name still matches, and a hidden name (#s) is reported with its id.
	;(function()
		MarketplaceService.devProducts = { { Name = "Gilded Wheel Pack", ProductId = 5133, PriceInRobux = 99 } }
		run(Catalog.discover)
		check("the pack found under its new name", Catalog.idOf("wheelSpins5") == 5133)
		MarketplaceService.devProducts = { { Name = "five wheel spins", ProductId = 5134, PriceInRobux = 99 } }
		run(Catalog.discover)
		check("...and still under the name it was made with", Catalog.idOf("wheelSpins5") == 5134)
		local said = {}
		local savedReport = Catalog.report
		Catalog.report = function(text: string)
			table.insert(said, text)
		end
		MarketplaceService.devProducts = { { Name = "################", ProductId = 5135, PriceInRobux = 99 } }
		run(Catalog.discover)
		local told = false
		for _, t in said do
			if string.find(t, "5135", 1, true) and string.find(t, "Gilded Wheel Pack", 1, true) then
				told = true
			end
		end
		check("a name hidden by Roblox's filter: the owner is told its id", told and Catalog.idOf("wheelSpins5") == 0)
		local cfgProducts = (module("ReplicatedStorage", "Shared", "Config").data.Products :: any)
		cfgProducts.wheelSpins5 = 5135
		said = {}
		run(Catalog.discover)
		local again = false
		for _, t in said do
			if string.find(t, "5135", 1, true) then
				again = true
			end
		end
		check("...and once its id is pasted in Config.Products: found, and nothing more said", Catalog.idOf("wheelSpins5") == 5135 and not again)
		cfgProducts.wheelSpins5 = 0
		Catalog.report = savedReport
	end)()
	MarketplaceService.devProducts = savedProducts
	run(Catalog.discover)
end

---------------------------------------------------------------------------------------------------
-- N. Suite spectacles: kept safe as a show first, then played at once in your own Suite
---------------------------------------------------------------------------------------------------
do
	local Layout = module("ReplicatedStorage", "Shared", "Layout")
	local ask = Remotes.funcs.SpectacleAsk.OnServerInvoke
	local function show(player, request)
		advance(0.6)
		local r
		run(function()
			r = ask(player, request)
		end)
		return r
	end
	for _, p in {
		{ Name = "Suite Fireworks", ProductId = 5401, PriceInRobux = 199 },
		{ Name = "Meme Takeover", ProductId = 5402, PriceInRobux = 299 },
		{ Name = "Golden Transformation", ProductId = 5403, PriceInRobux = 499 },
	} do
		table.insert(MarketplaceService.devProducts, p)
	end
	run(Catalog.discover)
	local problems = ProductConfig.validate(Grants.names())
	check("the three spectacles are valid products", problems.spectacleFireworks == nil and problems.spectacleMemes == nil and problems.spectacleGolden == nil)
	local pia = guest("Pia", 9600)
	local piaData = profiles[pia].Data
	local r = show(pia, { op = "list" })
	check("the list shows each with Roblox's price and none held", r.ok == true and #r.shows == 3 and r.shows[1].robux == 199 and r.shows[1].held == 0)
	r = show(pia, { op = "play", key = "spectacleFireworks" })
	check("nothing to play before buying", r.ok == false)
	local before = #prompts
	r = show(pia, { op = "buy", key = "spectacleFireworks" })
	check("buying opens Roblox's purchase window", r.ok == true and #prompts == before + 1)
	local function shows(player)
		local n = 0
		for _, m in player.inbox do
			if m.op == "spectacle" then
				n += 1
			end
		end
		return n
	end
	-- Bought away from the Suite (Pia isn't in the house's rooms at all yet).
	check("the receipt keeps the show safe first", receipt(pia, 5401, "show-1", 199) == GRANTED and Perks.credits(piaData, "show:spectacleFireworks") == 1)
	check("away from the Suite, it waits, and says so", shows(pia) == 0 and string.find(lastOp(pia, "notice") and lastOp(pia, "notice").line or "", "step into your Suite", 1, true) ~= nil)
	pia.Character = {
		FindFirstChild = function(_, n)
			return if n == "HumanoidRootPart" then pia.root else nil
		end,
	}
	pia.root.Position = H.Vector3.new(0, 5, -40)
	r = show(pia, { op = "play", key = "spectacleFireworks" })
	check("a show plays only in your Suite", r.ok == false and Perks.credits(piaData, "show:spectacleFireworks") == 1)
	-- Another guest in the house (in their own Suite, even): Pia's show is hers alone.
	local quin = guest("Quin", 9601)
	local quinBefore, castBefore = #quin.inbox, #broadcasts
	pia.root.Position = Layout.Suite.arrival + H.Vector3.new(0, 3, 0)
	advance(1.5)
	check("stepping into the Suite, the show just bought plays at once, and is spent", Perks.credits(piaData, "show:spectacleFireworks") == 0 and shows(pia) == 1)
	-- Bought while that show is still on: it waits for it to end (shows never overlap), then plays.
	r = show(pia, { op = "buy", key = "spectacleMemes" })
	check("bought during a show, it waits for that one to end, and says so", receipt(pia, 5402, "show-m", 299) == GRANTED and Perks.credits(piaData, "show:spectacleMemes") == 1 and shows(pia) == 1 and string.find(lastOp(pia, "notice") and lastOp(pia, "notice").line or "", "show on now ends", 1, true) ~= nil)
	r = show(pia, { op = "play", key = "spectacleMemes" })
	check("the bell won't start a second show over the first", r.ok == false and Perks.credits(piaData, "show:spectacleMemes") == 1)
	advance(48)
	check("...and it plays when the first one ends", Perks.credits(piaData, "show:spectacleMemes") == 0 and shows(pia) == 2)
	do
		-- The Meme Takeover comes in editions, the server's choice, never one seen lately.
		local MemeTakeovers = module("ReplicatedStorage", "Shared", "MemeTakeovers")
		local Spectacles = purchases("Spectacles")
		local memeShow = nil
		for i = #pia.inbox, 1, -1 do
			local m = pia.inbox[i]
			if m.op == "spectacle" and m.key == "spectacleMemes" then
				memeShow = m
				break
			end
		end
		check("the Meme Takeover is sent with its edition, chosen by the server", memeShow ~= nil and type(memeShow.variant) == "string" and MemeTakeovers.byId[memeShow.variant] ~= nil, memeShow and memeShow.variant)
		check("...and the Meme Takeover bought and played sets off the squad's Meme Frenzy", module("ServerScriptService", "Server", "Brainrots").squadOf(piaData).boostUntil ~= nil)
		check("there are many editions, each its own show", #MemeTakeovers.List >= 12)
		local picks = { memeShow and memeShow.variant or "" }
		for _ = 1, 40 do
			local id
			run(function()
				id = Spectacles.memeEdition(pia)
			end)
			table.insert(picks, id)
		end
		local repeated = nil
		for i = 2, #picks do
			for j = math.max(1, i - 6), i - 1 do
				if picks[j] == picks[i] then
					repeated = string.format("%s at %d and %d", picks[i], j, i)
				end
			end
		end
		local distinct = {}
		for _, id in picks do
			distinct[id] = true
		end
		local count = 0
		for _ in distinct do
			count += 1
		end
		check("...never the same twice in a row, nor any of the last six", repeated == nil, repeated)
		check("...and over many shows, every edition comes round", count == #MemeTakeovers.List, count)
		local memes = piaData.perks.shows and piaData.perks.shows.memes
		check("only the last few are kept with the guest's perks", type(memes) == "table" and #memes <= 6)
		check("the other shows have no edition", (function()
			for _, m in pia.inbox do
				if m.op == "spectacle" and m.key ~= "spectacleMemes" and m.variant ~= nil then
					return false
				end
			end
			return true
		end)())
	end
	advance(93)
	-- Bought in the Suite: it plays the moment the purchase is settled (no Play to press).
	r = show(pia, { op = "buy", key = "spectacleFireworks" })
	check("bought in the Suite, it plays at once", receipt(pia, 5401, "show-2", 199) == GRANTED and Perks.credits(piaData, "show:spectacleFireworks") == 0 and shows(pia) == 3)
	local spread = {}
	for i = castBefore + 1, #broadcasts do
		if broadcasts[i].message.op == "spectacle" then
			table.insert(spread, "broadcast")
		end
	end
	for i = quinBefore + 1, #quin.inbox do
		if quin.inbox[i].op == "spectacle" then
			table.insert(spread, "Quin")
		end
	end
	check("the show is the buyer's alone: no other guest is told, nothing is broadcast", #spread == 0, table.concat(spread, ", "))
	r = show(pia, { op = "play", key = "notAShow" })
	check("only the three shows", r.ok == false)
end

---------------------------------------------------------------------------------------------------
-- O. Friend invitations (Roblox's friend referrals): both thanked once, in Gilt, capped
---------------------------------------------------------------------------------------------------
do
	local Referral = module("ServerScriptService", "Server", "Referral")
	local Config = module("ReplicatedStorage", "Shared", "Config")
	local cfg = Config.data.Referral
	local joins = {}
	local published = {}
	local heard = nil
	local now = 1800000000
	Referral.joinData = function(player)
		return joins[player.UserId] or {}
	end
	Referral.publish = function(message)
		table.insert(published, message)
	end
	Referral.subscribe = function(handler)
		heard = handler
	end
	Referral.clock = function()
		return now
	end
	local notices = {}
	Referral.notice = function(player, title, line)
		table.insert(notices, { player = player, title = title, line = line })
	end
	run(Referral.start)
	check("the house listens for friends arriving in other servers", heard ~= nil)

	local ria = guest("Ria", 9701)
	local riaData = profiles[ria].Data
	-- A friend arrives through Ria's invitation, on their first visit.
	local function newFriend(name, id, by, age)
		joins[id] = { ReferredByPlayerId = by }
		local g = guest(name, id)
		g.AccountAge = age or 400
		local data = profiles[g].Data
		data.visits = 0
		data.firstVisit = 0
		return g, data
	end
	local sol, solData = newFriend("Sol", 9702, 9701)
	local gilt0, riaGilt0 = solData.gilt, riaData.gilt
	Referral.arrived(sol, solData)
	check("an invited friend is welcomed with Gilt on their first visit", solData.gilt == gilt0 + cfg.welcomeGilt and solData.referral.by == 9701)
	check("and the guest who invited them, here now, is thanked", riaData.gilt == riaGilt0 + cfg.thankGilt and riaData.referral.total == 1)
	check("both are told why", #notices >= 2 and string.find(notices[#notices].line, "Sol", 1, true) ~= nil)
	Referral.arrived(sol, solData)
	check("the welcome and the thanks are paid once", solData.gilt == gilt0 + cfg.welcomeGilt and riaData.gilt == riaGilt0 + cfg.thankGilt)

	-- Not a first visit, or invited by themselves: nothing.
	joins[9703] = { ReferredByPlayerId = 9701 }
	local old = guest("Old", 9703)
	local oldData = profiles[old].Data
	oldData.visits = 6
	local g3 = oldData.gilt
	Referral.arrived(old, oldData)
	check("a returning guest following an invitation is not paid", oldData.gilt == g3 and oldData.referral.by == 0)
	local selfie, selfieData = newFriend("Selfie", 9704, 9704)
	local g4 = selfieData.gilt
	Referral.arrived(selfie, selfieData)
	check("nobody can invite themselves", selfieData.gilt == g4)
	local weird, weirdData = newFriend("Weird", 9705, -3)
	Referral.arrived(weird, weirdData)
	check("an invitation from nobody is ignored", weirdData.referral.by == 0)

	-- A new Roblox account: welcomed, but the inviter isn't paid for it.
	local riaBefore = riaData.gilt
	local fresh, freshData = newFriend("Fresh", 9706, 9701, 2)
	Referral.arrived(fresh, freshData)
	check("a brand-new account is welcomed", freshData.referral.by == 9701 and freshData.gilt > 0)
	check("but earns its inviter nothing (alt accounts can't farm thanks)", riaData.gilt == riaBefore)

	-- The inviter is in another server: told through Roblox's messages, and thanked there.
	local tam, tamData = newFriend("Tam", 9707, 9799)
	Referral.arrived(tam, tamData)
	check("an inviter elsewhere is told through the house's messages", #published == 1 and published[1].inviter == 9799 and published[1].friend == 9707)
	local uma = guest("Uma", 9799)
	local umaData = profiles[uma].Data
	local umaGilt = umaData.gilt
	heard({ Data = published[1] })
	check("and thanked in the server they're in", umaData.gilt == umaGilt + cfg.thankGilt)
	heard({ Data = published[1] })
	check("once", umaData.gilt == umaGilt + cfg.thankGilt)
	heard({ Data = { inviter = "9799", friend = 1, name = {} } })
	heard("nonsense")
	check("a malformed message changes nothing", umaData.gilt == umaGilt + cfg.thankGilt)

	-- At most dailyThanks a day, then a new day.
	local paid = 1 -- Sol
	for i = 1, cfg.dailyThanks + 2 do
		local f, fd = newFriend("Friend" .. i, 9710 + i, 9701)
		Referral.arrived(f, fd)
	end
	check("thanks for inviting are capped each day", riaData.referral.today == cfg.dailyThanks and riaData.referral.total == cfg.dailyThanks)
	now += 86400
	local f2, fd2 = newFriend("Tomorrow", 9790, 9701)
	local before2 = riaData.gilt
	Referral.arrived(f2, fd2)
	check("and start again the next day", riaData.gilt == before2 + cfg.thankGilt and riaData.referral.today == 1)
	check("only Gilt is given: no Robux items, no random rewards", cfg.welcomeGilt > 0 and cfg.thankGilt > 0 and paid == 1)
end

---------------------------------------------------------------------------------------------------
-- Build 53. Admin Abuse at the sorting tables: golden pieces, picked and paid by the server
---------------------------------------------------------------------------------------------------
do
	local TableService = module("ServerScriptService", "Server", "TableService")
	local model = H.Instance.new("Model")
	model.Name = "GoldTable"
	model:SetAttribute("Room", "salon")
	model:SetAttribute("TableId", "T-G1")
	local chair = H.Instance.new("Seat")
	chair.Name = "Chair"
	chair.Parent = model
	local gus = H.newGuest("Gus", 9700)
	table.insert(H.guests, gus)
	H.newProfile(gus, H.TEMPLATE)
	local gd = profiles[gus].Data
	gd.best, gd.bestRound, gd.nightly = {}, {}, { day = -1 }
	H.loadedSignal:Fire(gus, gd)
	local tableEvent = Remotes.event("Table")
	local function send(m)
		advance(0.3)
		tableEvent.OnServerEvent:Fire(gus, m)
	end
	local function golden(deal)
		local list = {}
		for _, p in deal.pieces do
			if p.golden then
				table.insert(list, p)
			end
		end
		return list
	end
	-- Nothing on in the house: no golden pieces.
	TableService.twist = function()
		return nil
	end
	run(function()
		TableService.seat(gus, model, true, "room")
	end)
	advance(1)
	local deal = lastOp(gus, "deal")
	check("nothing on: no golden pieces at the table", deal ~= nil and #golden(deal) == 0 and deal.twist == nil)
	send({ op = "leave" })
	advance(2)
	-- Admin Abuse on: golden pieces in the deal, chosen here.
	TableService.twist = function()
		return { golden = 2, kind = "abuse" }
	end
	run(function()
		TableService.seat(gus, model, true, "room")
	end)
	advance(1)
	deal = lastOp(gus, "deal")
	local gold = if deal then golden(deal) else {}
	check("Admin Abuse on: the deal holds its golden pieces (the server picks them)", deal ~= nil and #gold == 2 and deal.twist == "abuse")
	local g = gold[1]
	local wrong = nil
	for _, c in deal.cases do
		if c ~= g.case then
			wrong = c
			break
		end
	end
	local before = gd.gilt
	send({ op = "file", uid = g.uid, case = wrong })
	local filed = lastOp(gus, "filed")
	check("a golden piece in the wrong case pays nothing", filed ~= nil and filed.correct == false and filed.golden == nil and gd.gilt == before)
	send({ op = "file", uid = g.uid, case = g.case })
	filed = lastOp(gus, "filed")
	check("in its right case it pays its Gilt at once, and says how much", filed ~= nil and filed.correct == true and type(filed.golden) == "number" and filed.golden >= Config.data.Admin.table.goldenGilt and gd.gilt - before == filed.golden, filed and filed.golden)
	send({ op = "file", uid = g.uid, case = g.case })
	check("and only once", gd.gilt - before == filed.golden)
	local plain = nil
	for _, p in deal.pieces do
		if not p.golden then
			plain = p
			break
		end
	end
	before = gd.gilt
	send({ op = "file", uid = plain.uid, case = plain.case })
	check("an ordinary piece pays nothing extra", lastOp(gus, "filed").golden == nil and gd.gilt == before)
	-- What a guest's screen claims changes nothing: only the server's own pieces are golden.
	send({ op = "file", uid = plain.uid, case = plain.case, golden = true })
	check("a screen can't make a piece golden", lastOp(gus, "filed").golden == nil and gd.gilt == before)
	send({ op = "leave" })
	advance(2)
	TableService.twist = function()
		return nil
	end
end

---------------------------------------------------------------------------------------------------
-- The Ballroom's Robux (Purchases/Sabotage): checked before the purchase window, the receipt's
-- credit spent on what was aimed at, kept when the moment has passed, a held credit spent at once
---------------------------------------------------------------------------------------------------
do
	local Sab = H.Purchases.Sabotage
	local sabGuest = H.guest("Saboteur", 7300)
	local sd = H.profiles[sabGuest].Data
	local allowed, applied, opened, closedNow = true, {}, 0, false
	Sab.can = function(_p, kind, seat)
		if not allowed then
			return false, "That lamp is already out."
		end
		return true, nil
	end
	Sab.apply = function(_p, kind, seat)
		table.insert(applied, { kind = kind, seat = seat })
		return true, nil
	end
	Sab.isClosed = function()
		return closedNow
	end
	Sab.open = function()
		opened += 1
		closedNow = false
		return true, nil
	end
	local told = {}
	Sab.say = function(_p, _t, line)
		table.insert(told, line)
	end
	local okNo, whyNo = Sab.request(sabGuest, "bomb", 4)
	check("Ballroom: not in Creator Hub yet, so not on sale", okNo == false and string.find(tostring(whyNo), "on sale", 1, true) ~= nil, whyNo)
	table.insert(MarketplaceService.devProducts, { Name = "Ballroom: Parcel Bomb", ProductId = 7101, PriceInRobux = 19 })
	table.insert(MarketplaceService.devProducts, { Name = "Open the Ballroom Now", ProductId = 7105, PriceInRobux = 49 })
	run(Catalog.discover)
	allowed = false
	local before = #prompts
	local okOut = Sab.request(sabGuest, "bomb", 4)
	check("Ballroom: a sabotage that can't happen never opens a purchase window", okOut == false and #prompts == before)
	allowed = true
	advance(1.2)
	local okP = Sab.request(sabGuest, "bomb", 4)
	check("Ballroom: a Parcel Bomb aimed at table 4 opens Roblox's purchase window for it", okP == true and #prompts == before + 1 and prompts[#prompts].id == 7101)
	local gctx = Grants.newContext(sabGuest, sd, "ballroomBomb", "sab-1", 19, "Normal")
	check("Ballroom: its receipt grants", Grants.run(gctx) == true)
	Grants.runAfter(gctx)
	check("Ballroom: ...and it's sent at the table aimed at, the credit spent", #applied == 1 and applied[1].kind == "bomb" and applied[1].seat == 4 and Perks.credits(sd, "ballroom_bomb") == 0)
	-- The moment passed (the lamp went out before the receipt came): kept, and said so.
	advance(1.2)
	Sab.request(sabGuest, "bomb", 6)
	allowed = false
	local g2 = Grants.newContext(sabGuest, sd, "ballroomBomb", "sab-2", 19, "Normal")
	Grants.run(g2)
	Grants.runAfter(g2)
	check("Ballroom: a moment passed: the credit is kept, and the guest is told", #applied == 1 and Perks.credits(sd, "ballroom_bomb") == 1 and #told == 1)
	allowed = true
	advance(1.2)
	local promptsHeld = #prompts
	local okHeld = Sab.request(sabGuest, "bomb", 8)
	check("Ballroom: a credit held is spent at once, with no purchase window", okHeld == true and #prompts == promptsHeld and #applied == 2 and applied[2].seat == 8 and Perks.credits(sd, "ballroom_bomb") == 0)
	-- Opening the Ballroom early.
	check("Ballroom: Open Now while it's open is refused before any window", Sab.openNow(sabGuest) == false and opened == 0)
	closedNow = true
	advance(1.2)
	local okOpen = Sab.openNow(sabGuest)
	check("Ballroom: closed, Open Now opens Roblox's purchase window", okOpen == true and prompts[#prompts].id == 7105)
	local g3 = Grants.newContext(sabGuest, sd, "ballroomOpen", "sab-3", 49, "Normal")
	Grants.run(g3)
	Grants.runAfter(g3)
	check("Ballroom: its receipt opens the Ballroom for everyone", opened == 1 and Perks.credits(sd, "ballroom_open") == 0)
	local info = Sab.info(sabGuest)
	check("Ballroom: the panel's prices are Roblox's own", info.prices.bomb == 19 and info.prices.open == 49)
	check("...and one not made in Creator Hub has no price, so nothing offers it (Build 142)", not Catalog.enabled("ballroomShield") and info.prices.shield == 0)
end

---------------------------------------------------------------------------------------------------
-- The Grand Prix's Robux (Purchases/Racing): opening it between its hours for everyone, and the
-- Private Garage (bought once, kept for good, a second one never lost)
---------------------------------------------------------------------------------------------------
do
	local Racing = H.Purchases.Racing
	local racer = H.guest("Racer", 7400)
	local rd = H.profiles[racer].Data
	local closedNow, opened, told = false, {}, {}
	Racing.isClosed = function()
		return closedNow
	end
	Racing.open = function(by)
		table.insert(opened, by)
		closedNow = false
		return true, nil
	end
	Racing.say = function(_p, _t, line)
		table.insert(told, line)
	end
	check("Grand Prix: Open Now while it's open is refused before any window", Racing.openNow(racer) == false)
	closedNow = true
	local okNo, whyNo = Racing.openNow(racer)
	check("Grand Prix: not in Creator Hub yet, so not on sale", okNo == false and string.find(tostring(whyNo), "on sale", 1, true) ~= nil, whyNo)
	table.insert(MarketplaceService.devProducts, { Name = "Open the Grand Prix Now", ProductId = 7401, PriceInRobux = 39 })
	table.insert(MarketplaceService.devProducts, { Name = "The Private Garage", ProductId = 7402, PriceInRobux = 199 })
	run(Catalog.discover)
	advance(1.2)
	local before = #prompts
	local okOpen = Racing.openNow(racer)
	check("Grand Prix: closed, Open Now opens Roblox's purchase window for it", okOpen == true and #prompts == before + 1 and prompts[#prompts].id == 7401)
	check("Grand Prix: the closed card's price is Roblox's own", Racing.info(racer).price == 39 and Racing.info(racer).held == 0)
	local g1 = Grants.newContext(racer, rd, "grandPrixOpen", "gp-1", 39, "Normal")
	check("Grand Prix: its receipt grants", Grants.run(g1) == true)
	Grants.runAfter(g1)
	check("Grand Prix: ...and opens it for everyone, in the buyer's name, the credit spent", #opened == 1 and opened[1] == "Racer" and Perks.credits(rd, "grandPrix_open") == 0, opened[1])
	-- Opened by itself before the receipt came: kept for next time, and said so.
	local g2 = Grants.newContext(racer, rd, "grandPrixOpen", "gp-2", 39, "Normal")
	Grants.run(g2)
	Grants.runAfter(g2)
	check("Grand Prix: already open when the receipt came: the credit is kept, and the guest is told", #opened == 1 and Perks.credits(rd, "grandPrix_open") == 1 and #told == 1)
	closedNow = true
	advance(1.2)
	local promptsHeld = #prompts
	check("Grand Prix: a credit held opens it at once, with no purchase window", Racing.openNow(racer) == true and #prompts == promptsHeld and #opened == 2 and Perks.credits(rd, "grandPrix_open") == 0)

	-- The Private Garage.
	check("Grand Prix: the Private Garage isn't theirs to begin with", Racing.hasGarage(racer) == false)
	advance(1.2)
	local promptsG = #prompts
	check("Grand Prix: Drive on a garage car opens Roblox's window for the Private Garage", Racing.offerGarage(racer) == true and #prompts == promptsG + 1 and prompts[#prompts].id == 7402)
	local g3 = Grants.newContext(racer, rd, "grandPrixGarage", "gp-3", 199, "Normal")
	check("Grand Prix: the Private Garage's receipt grants", Grants.run(g3) == true)
	Grants.runAfter(g3)
	check("Grand Prix: ...and it's theirs for good", Racing.hasGarage(racer) == true and rd.perks.garage == true)
	advance(1.2)
	local okAgain, whyAgain = Racing.offerGarage(racer)
	check("Grand Prix: once theirs, it's never offered again", okAgain == false and whyAgain == "The Private Garage is already yours.", whyAgain)
	local tierBefore = rd.credits.tier199 or 0
	local g4 = Grants.newContext(racer, rd, "grandPrixGarage", "gp-4", 199, "Normal")
	Grants.run(g4)
	Grants.runAfter(g4)
	check("Grand Prix: a second Private Garage becomes Boutique credit, never lost", (rd.credits.tier199 or 0) == tierBefore + 1)
	local offers = H.Shop.offers(racer, rd)
	local listed = false
	for _, o in offers do
		if o.key == "grandPrixGarage" then
			listed = true
		end
	end
	check("Grand Prix: once held, the Private Garage leaves the Shop's offers", listed == false)
end

---------------------------------------------------------------------------------------------------
-- L. Gems come only from Robux: nothing else in the server adds to a Gem balance
---------------------------------------------------------------------------------------------------
do
	local fs = require("@lune/fs")
	-- (The only places a Gem balance may grow, and why.)
	local ALLOWED = {
		["src/server/Curios.luau"] = "a Gem pack's receipt",
		["src/server/AdminService.luau"] = "the owner's own gift",
		["src/server/TradeService.luau"] = "another guest's Gems, in a trade",
		["src/server/Auction.luau"] = "a guest's own bid, returned or refunded",
	}
	local found = {}
	local function scan(dir: string)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				scan(path)
			elseif string.sub(name, -5) == ".luau" then
				local n = 0
				for line in string.gmatch(fs.readFile(path), "[^\n]*") do
					n += 1
					local code = string.gsub(line, "%-%-.*$", "")
					if string.find(code, "gems%s*%+=") or (string.find(code, "%.gems%s*=") and string.find(code, "%+")) then
						table.insert(found, { path = path, line = n })
					end
				end
			end
		end
	end
	scan("src/server")
	local stray, where = {}, {}
	for _, f in found do
		if ALLOWED[f.path] then
			where[f.path] = true
		else
			table.insert(stray, f.path .. ":" .. tostring(f.line))
		end
	end
	check("Gems: nothing in the server adds to a Gem balance but a receipt, the owner's gift, a trade or an auction's own bid", #stray == 0, table.concat(stray, ", "))
	check("...and a Gem pack's receipt still grants them", where["src/server/Curios.luau"] == true)
end

-- (Build 105) Midway Steal and Basement Push: a receipt grants one play, held until it's used.
do
	local Mischief = purchases("Mischief")
	local Perks = purchases("Perks")
	table.insert(MarketplaceService.devProducts, { Name = "Midway Steal", ProductId = 7901, PriceInRobux = 19 })
	table.insert(MarketplaceService.devProducts, { Name = "Basement Push", ProductId = 7902, PriceInRobux = 19 })
	run(Catalog.discover)
	local mo = guest("Mo", 1979)
	check("Mischief: both plays are on sale once made in Creator Hub, at their real price", Mischief.onSale("midway") and Mischief.onSale("push") and Mischief.price("midway") == 19 and Mischief.price("push") == 19)
	local r = receipt(mo, 7901, "M-1", 19)
	check("a Midway Steal receipt grants exactly one play", r == GRANTED and Mischief.held(mo, "midway") == 1 and Mischief.held(mo, "push") == 0)
	r = receipt(mo, 7901, "M-1", 19)
	check("...a replayed receipt grants nothing more", r == GRANTED and Mischief.held(mo, "midway") == 1)
	r = receipt(mo, 7902, "M-2", 19)
	check("a Basement Push receipt grants one push", r == GRANTED and Mischief.held(mo, "push") == 1)
	local ok
	run(function()
		ok = Mischief.spend(mo, "midway")
	end)
	check("a play spent is gone", ok == true and Mischief.held(mo, "midway") == 0)
	run(function()
		ok = Mischief.spend(mo, "midway")
	end)
	check("...and with none held, nothing is spent", ok == false and Mischief.held(mo, "midway") == 0)
	Perks.add(profiles[mo].Data, Mischief.credit("push"), 9)
	local before = #prompts
	run(function()
		Mischief.offer(mo, "push")
	end)
	check("holding the most the house keeps (10), Roblox's window isn't opened for another", #prompts == before and Mischief.held(mo, "push") == 10)
end

---------------------------------------------------------------------------------------------------
-- Z. (Build 142) The lean store: products worth having at launch, and the ones held back
---------------------------------------------------------------------------------------------------
do
	local Mischief = purchases("Mischief")
	local heldN, allOn, allKnown = 0, true, true
	for key, why in ProductConfig.Held do
		heldN += 1
		allOn = allOn and HELD_DEFAULTS[key] == true
		allKnown = allKnown and ProductConfig.byKey[key] ~= nil and type(why) == "string" and #why > 10
	end
	check("Z: eleven products are held back by default, each one switchable in Config", heldN == 11 and allOn, heldN)
	check("...every one a real product, with the reason it's held", allKnown)
	local launchKnown = true
	for _, key in ProductConfig.Launch do
		launchKnown = launchKnown and ProductConfig.byKey[key] ~= nil and ProductConfig.Held[key] == nil
	end
	check("the launch list is real products, none of them held back", launchKnown and #ProductConfig.Launch >= 20 and #ProductConfig.Launch <= 30, #ProductConfig.Launch)
	check("...and it's well under the whole catalogue", #ProductConfig.Launch < #ProductConfig.List / 2, #ProductConfig.List)
	for key, on in HELD_DEFAULTS do
		Config.set("Store.hold." .. key, on)
	end
	local zed = guest("Zed", 2142)
	-- Every held product here has an id (Midway Steal and Basement Push were found by name above).
	local offSale, refused = true, true
	for key in ProductConfig.Held do
		offSale = offSale and not Catalog.enabled(key) and Catalog.held(key) and Catalog.heldWhy(key) == ProductConfig.Held[key]
		local ok = Store.prompt(zed, key, "test")
		refused = refused and ok == false
	end
	check("held back: none is on sale, even made in Creator Hub", offSale)
	check("...and asking for one never opens Roblox's purchase window", refused)
	check("...the plays that take from another guest aren't offered", not Mischief.onSale("midway") and not Mischief.onSale("push"))
	local Sabotage = purchases("Sabotage")
	local zi = Sabotage.info(zed)
	check("...the Ballroom's sabotage has no price on a guest's screen, and they've none to send", zi.prices.bomb == 0 and zi.prices.blackout == 0 and zi.prices.freeze == 0 and zi.prices.shield == 0 and Sabotage.any(zed) == false)
	Perks.add(profiles[zed].Data, "ballroom_bomb", 1)
	check("...but a guest who bought one before still has it to send", Sabotage.any(zed) == true)
	check("...and the Offers page doesn't sell them by name", perk(zed, { op = "buy", key = "ballroomBomb" }).ok == false)
	local r = receipt(zed, 7901, "Z-HELD-1", 19)
	check("a receipt for a held-back product is still granted: a guest who paid always gets it", r == GRANTED and Mischief.held(zed, "midway") == 1)
	local spent
	run(function()
		spent = Mischief.spend(zed, "midway")
	end)
	check("...and a play already held can still be used", spent == true and Mischief.held(zed, "midway") == 0)
	local status = {}
	for _, row in Catalog.status() do
		status[row.key] = row
	end
	check("the owner's status list says why each is held", status.ballroomBomb.enabled == false and string.find(status.ballroomBomb.why or "", "held back", 1, true) ~= nil)
	-- Only launch products are asked for: nothing else needs making in Creator Hub to launch.
	local launch = {}
	for _, key in ProductConfig.Launch do
		launch[ProductConfig.byKey[key].Name] = true
	end
	local onlyLaunch = true
	for _, name in Catalog.missing() do
		onlyLaunch = onlyLaunch and launch[name] == true
	end
	check("the owner is asked to make launch products only", onlyLaunch, table.concat(Catalog.missing(), ", "))
	local laterHeld = false
	for _, name in Catalog.later() do
		for key in ProductConfig.Held do
			laterHeld = laterHeld or ProductConfig.byKey[key].Name == name
		end
	end
	check("...never a held-back one, even as one for later", not laterHeld)
	-- The owner turns one back on, live: it's on sale again at once.
	Config.set("Store.hold.basementPush", false)
	check("turned back on in Config, it's on sale again", Mischief.onSale("push") and Catalog.enabled("basementPush"))
	Config.set("Store.hold.basementPush", true)
	check("...and held again", not Mischief.onSale("push"))
	check("Store.hold can't be set to a non-true/false value", Config.set("Store.hold.basementPush", "yes") == false)
end

H.finish()
